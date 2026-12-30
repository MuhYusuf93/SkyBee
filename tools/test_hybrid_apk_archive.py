"""Exercise offline archive gates with synthetic NTFS files and mock downloads."""

import hashlib
import os
from pathlib import Path
import subprocess
import sys
import tempfile
import unittest
from unittest.mock import patch

from hybrid_apk_archive import GateError, HybridArchive, relative_path, sanitized


LEGACY = Path(os.environ.get("SKYBEE_LEGACY_ARCHIVE_TOOLS", Path(__file__).resolve().parents[2]
                             / "SkyBee-Preservasi-Lokal" / "APK-Archive" / "tools"))


class HybridTests(unittest.TestCase):
    def setUp(self):
        temp = tempfile.TemporaryDirectory(prefix="skybee-hybrid-mock-")
        self.addCleanup(temp.cleanup)
        root = Path(temp.name)
        archive = root / "archive"
        archive.mkdir()
        self.hybrid = HybridArchive(archive, LEGACY)
        self.hybrid.archive.initialize()
        gate = patch("hybrid_apk_archive.build_process_gate")
        gate.start()
        self.addCleanup(gate.stop)
        self.checkout = root / "work tree ü"
        self.source = self.checkout / "build" / "history.apk"
        self.source.parent.mkdir(parents=True)
        subprocess.run(["git", "init", "-q", str(self.checkout)], check=True)
        (self.checkout / ".gitignore").write_text("/build/\n", encoding="utf-8")
        self.binary = b"synthetic APK bytes for offline archive tests"
        self.sha = hashlib.sha256(self.binary).hexdigest()
        self.source.write_bytes(self.binary)
        self.review = dict(roots={"main": str(self.checkout)}, objects={self.sha: dict(size=len(self.binary),
            tier="T2", role="fixture", cloudApproved=True, privacyReview="synthetic", publish=True,
            milestones=["M5.15.2"], paths=[dict(root="main", path="build/history.apk", keepLocal=False, publish=True)])})

    def plan(self):
        self.hybrid.enroll(self.review)
        return self.hybrid.plan("B01", self.sha)

    def verified(self):
        batch = self.plan()
        Path(batch["download"]).write_bytes(self.binary)
        self.hybrid.verify("B01")
        return batch

    def test_upload_declaration_without_hash_is_not_authorization(self):
        self.plan()
        with self.assertRaises(GateError):
            self.hybrid.release("B01", "B01")
        self.assertTrue(self.source.is_file())

    def test_same_size_wrong_download_hash(self):
        batch = self.plan()
        Path(batch["download"]).write_bytes(b"x" * len(self.binary))
        with self.assertRaises(GateError):
            self.hybrid.verify("B01")
        self.assertTrue(self.source.is_file())

    def test_hardlinked_download_is_not_independent(self):
        batch = self.plan()
        os.link(self.source, batch["download"])
        with self.assertRaises(GateError):
            self.hybrid.verify("B01")

    def test_protected_path_stays_local(self):
        obj = self.review["objects"][self.sha]
        obj.update(tier="T1", cloudApproved=False)
        self.hybrid.enroll(self.review)
        with self.assertRaises(GateError):
            self.hybrid.plan("B01", self.sha)

    def test_whitelist_and_cloud_unavailable(self):
        self.verified()
        with self.assertRaises(GateError):
            self.hybrid.release("B01", "B02")
        self.hybrid.unavailable(self.sha)
        with self.assertRaises(GateError):
            self.hybrid.release("B01", "B01")
        self.assertTrue(self.source.is_file())

    def test_changed_identity_and_locked_file(self):
        self.verified()
        ntfs = self.hybrid.ntfs
        with ntfs.handle(self.source, ntfs.READ, 1), self.assertRaises(OSError):
            self.hybrid.release("B01", "B01")
        moved = self.source.with_suffix(".old")
        self.source.rename(moved)
        self.source.write_bytes(self.binary)
        with self.assertRaises(GateError):
            self.hybrid.release("B01", "B01")
        self.assertTrue(self.source.is_file())

    def test_release_restore_collision_and_discard(self):
        batch = self.verified()
        download = Path(batch["download"])
        with patch.object(self.hybrid.ntfs, "dispose", side_effect=PermissionError("mock denial")):
            with self.assertRaises(PermissionError):
                self.hybrid.release("B01", "B01")
        self.assertTrue(self.source.is_file())
        self.assertEqual(self.hybrid.release("B01", "B01")["phase"], "committed")
        self.assertEqual(self.hybrid.release("B01", "B01")["phase"], "committed")
        self.assertFalse(self.source.exists())
        self.assertEqual(self.hybrid.entries(self.hybrid.read())[0]["availability"], "CLOUD_VERIFIED")
        collision = self.source.with_name("collision.apk")
        collision.write_bytes(b"existing")
        with self.assertRaises(GateError):
            self.hybrid.restore(self.sha, collision, download, "accepted-test")
        with patch.object(self.hybrid.legacy, "require_space", side_effect=OSError("mock disk full")):
            with self.assertRaises(OSError):
                self.hybrid.restore(self.sha, self.source, download, "accepted-test")
        self.assertEqual(self.hybrid.restore(self.sha, self.source, download, "accepted-test"), "restored")
        self.assertEqual(self.source.read_bytes(), self.binary)
        with self.assertRaises(GateError):
            self.hybrid.discard_restore(self.source, "other-session")
        self.hybrid.discard_restore(self.source, "accepted-test")
        self.hybrid.discard_download("B01")
        self.assertFalse(download.exists())

    def test_interruption_after_disposition(self):
        self.verified()
        with patch.object(self.hybrid, "finish_release", side_effect=RuntimeError("mock crash")):
            with self.assertRaises(RuntimeError):
                self.hybrid.release("B01", "B01")
        self.assertFalse(self.source.exists())
        state = self.hybrid.reconcile()
        self.assertEqual(state["batches"]["B01"]["phase"], "committed")
        self.assertEqual(state["objects"][self.sha]["paths"][0]["path"], "build/history.apk")

    def test_interrupted_restore_stage(self):
        batch = self.verified()
        download = Path(batch["download"])
        self.hybrid.release("B01", "B01")
        with patch("hybrid_apk_archive.os.rename", side_effect=PermissionError("mock collision")):
            # Atomic state replacement uses os.replace, so only the final APK rename fails.
            with self.assertRaises(PermissionError):
                self.hybrid.restore(self.sha, self.source, download, "session")
        self.assertFalse(self.source.exists())
        self.assertEqual(self.hybrid.reconcile()["restores"][str(self.source)]["phase"], "discarded")

    def test_catalog_privacy_and_root_relocation(self):
        self.plan()
        state = self.hybrid.read()
        public = sanitized(self.hybrid.entries(state))
        self.assertEqual(public["objects"][0]["paths"], [{"root": "main", "path": "build/history.apk"}])
        self.assertNotIn("work tree", str(public))
        state["objects"][self.sha]["paths"][0]["path"] = "build/secret-token.apk"
        with self.assertRaises(GateError):
            sanitized(self.hybrid.entries(state))
        for value in ("../escape.apk", "C:/escape.apk", "build/../escape.apk", "build/CON.apk", "build/escape.apk:stream"):
            with self.subTest(value=value), self.assertRaises(GateError):
                relative_path(value)
        with self.assertRaises(GateError):
            self.hybrid.relocate("main", self.checkout)

    def test_concurrent_mutation_lock(self):
        with self.hybrid.archive.locked(), self.assertRaises(self.hybrid.legacy.ArchiveError):
            with self.hybrid.archive.locked():
                self.fail("Concurrent writer acquired the lock")


if __name__ == "__main__":
    unittest.main(argv=sys.argv)
