"""Exercise Dropbox gates on real local NTFS with an isolated fake sync provider."""

import hashlib
from pathlib import Path
import subprocess
import tempfile
import unittest
from unittest.mock import patch

from dropbox_apk_archive import DropboxArchive
from dropbox_cloud_files import DropboxDesktop, DropboxError
from hybrid_apk_archive import GateError, HybridArchive, sanitized
from test_hybrid_apk_archive import LEGACY


class FakeDropbox:
    def __init__(self, root, ntfs):
        self.root, self.ntfs = root, ntfs
        self.synced = True
        self.change_identity = False
        self.round_trips = 0

    def scoped_path(self, path, *, create_parents=False):
        if not path.is_relative_to(self.root):
            raise DropboxError("Outside fake sync root")
        if create_parents:
            path.parent.mkdir(parents=True, exist_ok=True)
        return path

    def outside_sync(self, path):
        path = self.ntfs.safe_path(path)
        if path.is_relative_to(self.root):
            raise DropboxError("Inside fake sync root")
        return path

    def metadata(self, path):
        return dict(identity="different" if self.change_identity else str(path), modified=1, size=path.stat().st_size,
                    synced=self.synced, allocated=0)

    def online_only(self, observation):
        return observation["synced"] and observation["allocated"] == 0

    def verify_download(self, path, sha, size):
        if not self.synced or hashlib.sha256(path.read_bytes()).hexdigest() != sha or path.stat().st_size != size:
            raise DropboxError("Fake provider verification failed")
        return self.metadata(path)

    def dehydrate(self, path, size):
        return self.metadata(path)

    def round_trip(self, path, sha, size):
        self.round_trips += 1
        state = self.verify_download(path, sha, size)
        return dict(synced=state, beforeHydrate=state, hydrated=state, final=state, method="mock")


class DropboxArchiveTests(unittest.TestCase):
    def setUp(self):
        tmp = tempfile.TemporaryDirectory(prefix="skybee-dropbox-mock-")
        self.addCleanup(tmp.cleanup)
        root = Path(tmp.name)
        archive = root / "archive"
        archive.mkdir()
        self.hybrid = HybridArchive(archive, LEGACY)
        self.hybrid.archive.initialize()
        cloud = root / "fake Dropbox"
        cloud.mkdir()
        self.provider = FakeDropbox(cloud, self.hybrid.ntfs)
        self.storage = DropboxArchive(self.hybrid, self.provider)
        for target in ("dropbox_apk_archive.DropboxArchive.health", "dropbox_apk_archive.build_process_gate"):
            mock = patch(target)
            mock.start()
            self.addCleanup(mock.stop)
        self.repo = root / "worktree ü"
        self.source = self.repo / "build" / "historic.apk"
        self.source.parent.mkdir(parents=True)
        subprocess.run(["git", "init", "-q", str(self.repo)], check=True)
        (self.repo / ".gitignore").write_text("/build/\n", encoding="utf-8")
        self.content = b"exact synthetic APK bytes"
        self.source.write_bytes(self.content)
        self.sha = hashlib.sha256(self.content).hexdigest()
        self.review = dict(roots={"main": str(self.repo)}, objects={self.sha: dict(size=len(self.content),
            tier="T3", role="fixture", milestones=["M5.16.1"], cloudApproved=True, privacyReview="synthetic",
            publish=True, paths=[dict(root="main", path="build/historic.apk", keepLocal=False, publish=True)])})

    def plan(self):
        self.hybrid.enroll(self.review)
        return self.storage.plan("DBX-01", [self.sha])

    def verified(self):
        self.plan()
        return self.storage.verify("DBX-01")

    def test_copy_is_not_release_and_pending_is_repeatable(self):
        self.plan()
        self.provider.synced = False
        with self.assertRaises(DropboxError):
            self.storage.verify("DBX-01")
        self.assertTrue(self.storage.path(self.sha).exists())
        with self.assertRaises(GateError):
            self.storage.release("DBX-01")
        self.assertTrue(self.source.exists())
        self.provider.synced = True
        self.assertEqual(self.storage.verify("DBX-01")["phase"], "verified")

    def test_collision_never_overwrites_provider_file(self):
        self.plan()
        cloud_file = self.storage.path(self.sha, create_parents=True)
        cloud_file.write_bytes(b"x" * len(self.content))
        with self.assertRaises(DropboxError):
            self.storage.verify("DBX-01")
        self.assertEqual(cloud_file.read_bytes(), b"x" * len(self.content))
        self.assertTrue(self.source.exists())

    def test_protected_and_sync_scope(self):
        self.review["objects"][self.sha].update(tier="T1", cloudApproved=False)
        self.hybrid.enroll(self.review)
        with self.assertRaises(GateError):
            self.storage.plan("DBX-01", [self.sha])
        with self.assertRaises(DropboxError):
            self.storage.restore(self.sha, self.provider.root / "direct.apk", "session")

    def test_release_rejects_locked_changed_and_unavailable(self):
        self.verified()
        self.provider.synced = False
        with self.assertRaises(GateError):
            self.storage.release("DBX-01")
        self.provider.synced = True
        self.provider.change_identity = True
        with self.assertRaises(GateError):
            self.storage.release("DBX-01")
        self.provider.change_identity = False
        ntfs = self.hybrid.ntfs
        with ntfs.handle(self.source, ntfs.READ, 1), self.assertRaises(OSError):
            self.storage.release("DBX-01")
        self.assertTrue(self.source.exists())

    def test_crash_after_disposition_and_reconcile_keep_remote(self):
        self.verified()
        with patch.object(self.storage, "source_released", side_effect=RuntimeError("mock interruption")):
            with self.assertRaises(RuntimeError):
                self.storage.release("DBX-01")
        self.assertFalse(self.source.exists())
        self.assertEqual(self.storage.reconcile()["DBX-01"], "committed")
        self.assertEqual(self.storage.release("DBX-01")["phase"], "committed")
        self.assertTrue(self.storage.path(self.sha).exists())

    def test_resume_uses_independent_stage_and_still_requires_round_trip(self):
        self.plan()
        state, config = self.storage.state()
        staging = self.hybrid.archive.root / "dropbox-staging"
        staging.mkdir()
        stage = staging / "copy-mock.tmp"
        stage.write_bytes(self.content)
        info = self.hybrid.checked(stage, self.sha, len(self.content))
        config["batches"]["DBX-01"]["objects"][self.sha]["uploadStage"] = dict(path=str(stage), identity=info["id"])
        self.hybrid.save(state)
        with patch.object(self.storage, "upload_copy", side_effect=AssertionError("stage should be resumed")):
            self.storage.verify("DBX-01")
        self.assertEqual(self.provider.round_trips, 1)
        self.assertTrue(self.source.exists())
        self.assertFalse(stage.exists())

    def test_restore_target_conflict_and_space_failure_leave_provider_untouched(self):
        self.verified()
        target = self.source.with_name("occupied.apk")
        target.write_bytes(b"different")
        with self.assertRaises(GateError):
            self.storage.restore(self.sha, target, "session", from_dropbox=True)
        self.assertEqual(target.read_bytes(), b"different")
        with patch.object(self.hybrid.legacy, "require_space", side_effect=OSError("mock disk full")):
            with self.assertRaises(OSError):
                self.storage.restore(self.sha, target.with_name("unwritten.apk"), "session", from_dropbox=True)
        self.assertEqual(self.storage.path(self.sha).read_bytes(), self.content)

    def test_provider_receipts_and_restored_leases(self):
        self.verified()
        target = self.source.with_name("working.apk")
        self.assertEqual(self.storage.restore(self.sha, target, None, True, True), "would-hydrate-and-restore")
        self.assertEqual(self.storage.restore(self.sha, target, "owner-session", from_dropbox=True), "restored")
        with self.assertRaises(GateError):
            self.storage.release("DBX-01")
        with self.assertRaises(GateError):
            self.storage.discard(target, "other-session")
        self.assertGreater(self.storage.discard(target, "owner-session"), 0)
        self.storage.release("DBX-01")
        self.assertEqual(self.storage.restore(self.sha, self.source, "same-path"), "restored")
        self.assertEqual(self.source.read_bytes(), self.content)
        self.storage.discard(self.source, "same-path")
        public = sanitized(self.hybrid.entries(self.hybrid.read()))["objects"][0]
        self.assertEqual(public["providers"][0]["provider"], "Dropbox")
        self.assertNotIn("fake Dropbox", str(public))
        self.assertNotIn("locator", str(public))


class DropboxProviderTests(unittest.TestCase):
    def test_placeholder_replacement_waits_without_hashing(self):
        adapter = DropboxDesktop.__new__(DropboxDesktop)
        adapter.timeout = 5
        transient = FileNotFoundError("Dropbox is replacing the placeholder")
        transient.winerror = 2
        observation = dict(synced=True, size=64)
        with patch.object(adapter, "metadata", side_effect=[transient, observation]), patch("dropbox_cloud_files.time.sleep"):
            actual = adapter.wait_synced(Path("sample.apk"), 64)
        self.assertEqual(actual, observation)


if __name__ == "__main__":
    unittest.main()
