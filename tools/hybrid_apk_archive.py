"""Manage SkyBee APK availability offline. MEGA transfers are manual."""

import argparse
import csv
import importlib
import json
import os
from pathlib import Path, PurePosixPath
import re
import subprocess
import sys
import uuid


SHA = re.compile(r"[a-f0-9]{64}\Z")
ALIAS = re.compile(r"[a-z][a-z0-9-]{0,47}\Z")
BATCH = re.compile(r"[A-Z][A-Z0-9-]{0,31}\Z")
PUBLIC_ROOTS = {"main", "photo-experiment"}
PUBLIC_PATH = re.compile(r"(?:build|docs/evidence)/[a-zA-Z0-9_./+\-]+\Z")
PRIVATE_WORDS = re.compile(r"secret|token|auth|credential|keystore|password|recovery.key|private|serial|@", re.I)
ROLES = {"accepted-release", "rollback", "migration-baseline", "benchmark", "experimental", "diagnostic", "fixture"}


class GateError(ValueError):
    """A prerequisite was missing or unsafe."""


def require(condition, message):
    if not condition:
        raise GateError(message)


def relative_path(value):
    path = PurePosixPath(value)
    require(value == path.as_posix() and not path.is_absolute() and all(
        item not in {"..", "."} and not item.endswith((" ", "."))
        and not re.search(r'[\\:<>"|?*\x00-\x1f]', item)
        and not re.fullmatch(r"(?:CON|PRN|AUX|NUL|COM[0-9¹²³]|LPT[0-9¹²³])(?:\..*)?", item, re.I)
        for item in path.parts
    ), "Use a normalized, safe relative path")
    require(path.suffix.lower() == ".apk", "Expected an APK path")
    return path


def read_json(path):
    return json.loads(path.read_text(encoding="utf-8-sig"))


def canonical_locator(sha):
    require(SHA.fullmatch(sha), "Specify a full lowercase SHA-256")
    return f"SkyBee/APK-Archive/sha256/{sha[:2]}/{sha}.apk"


def build_process_gate():
    script = ("Get-CimInstance Win32_Process -ErrorAction Stop | Where-Object "
              "{ $_.Name -match '^(dart|dartaotruntime|aapt2|ninja|cmake|qemu-system.*|emulator)\\.exe$' "
              "-or ($_.Name -match '^javaw?\\.exe$' -and $_.CommandLine -match 'gradle|kotlin|aapt') } "
              "| Select-Object -ExpandProperty Name")
    active = subprocess.check_output(["powershell.exe", "-NoProfile", "-Command", script], text=True).strip()
    require(not active, "Build, analyzer, Gradle or emulator process is present. Retry when idle.")


def ignored_build_output(root, relative):
    if not (root / ".git").exists():
        return False
    check = subprocess.run(["git", "-C", str(root), "check-ignore", "--quiet", "--", relative],
                           env=dict(os.environ, GIT_OPTIONAL_LOCKS="0"), check=False)
    return check.returncode == 0


class HybridArchive:
    """Add a local availability ledger alongside the immutable CAS version records."""

    def __init__(self, root, legacy_tools=None):
        root = Path(root).absolute()
        sys.path.insert(0, str(legacy_tools or root / "tools"))
        self.legacy = importlib.import_module("apk_archive")
        self.ntfs = self.legacy.ntfs
        self.archive = self.legacy.Archive(root)
        self.file = root / "manifests" / "hybrid-availability.json"
        self.staging = root / "manual-downloads"

    def read(self):
        if not self.file.exists():
            return {"schema": 1, "roots": {}, "objects": {}, "batches": {}, "restores": {}}
        state = self.legacy.read_json(self.ntfs.safe_path(self.file))
        require(state.get("schema") == 1 and all(isinstance(state.get(key), dict)
                for key in ("roots", "objects", "batches", "restores")), "Unsupported hybrid manifest")
        return state

    def save(self, state):
        state["updatedAt"] = self.legacy.now()
        self.legacy.write_json(self.file, state, replace=True)

    def resolve(self, state, mapping, require_parent=True):
        alias = mapping["root"]
        require(ALIAS.fullmatch(alias) and alias in state["roots"], "Unknown root alias")
        root = Path(state["roots"][alias])
        path = root.joinpath(*relative_path(mapping["path"]).parts)
        return self.ntfs.safe_path(path) if require_parent else path

    def files(self, state, sha):
        obj = state["objects"][sha]
        return [(self.resolve(state, link), link) for link in obj["paths"]]

    def inspect(self, handle, path, sha, size):
        info = self.ntfs.metadata(handle, path)
        require(info["size"] == size and self.ntfs.digest(handle) == sha,
                f"SHA-256 or byte length differs: {path}")
        return info

    def checked(self, path, sha, size):
        with self.ntfs.handle(self.ntfs.safe_path(path), self.ntfs.READ, 1) as handle:
            return self.inspect(handle, path, sha, size)

    def legacy_records(self):
        if any(self.archive.records.glob("*.json")):
            return self.archive.read_records()
        return []

    def enroll(self, review):
        """Merge an explicitly reviewed private inventory subset without replacing mappings."""
        state = self.read()
        for alias, value in review["roots"].items():
            require(ALIAS.fullmatch(alias), "Invalid root alias")
            root = Path(value)
            self.ntfs.safe_path(root / ".archive-root")
            require(alias not in state["roots"] or state["roots"][alias] == str(root),
                    "Existing alias points to a different directory")
            state["roots"][alias] = str(root)
        for sha, obj in review["objects"].items():
            canonical_locator(sha)
            require(sha not in state["objects"], "Existing object cannot be replaced by enrollment")
            require(obj.get("tier") in {"T0", "T1", "T2", "T3"} and obj.get("role") in ROLES,
                    "Retention tier or role is invalid")
            require(type(obj.get("size")) is int and obj["size"] > 0 and obj.get("paths"), "Empty object")
            if obj.get("cloudApproved"):
                require(obj["tier"] in {"T2", "T3"} and obj.get("privacyReview"),
                        "Cloud candidates need a documented privacy review")
            for mapping in obj["paths"]:
                path = self.resolve(state, mapping)
                self.checked(path, sha, obj["size"])
                require(mapping.get("keepLocal") is True or mapping.get("keepLocal") is False,
                        "Each path needs an explicit retention flag")
            state["objects"][sha] = obj
        for sha, aliases in review.get("retainedAliases", {}).items():
            obj = state["objects"][sha]
            present = {self.ntfs.norm(self.resolve(state, link, require_parent=False)) for link in obj["paths"]}
            for mapping in aliases:
                path = self.resolve(state, mapping)
                if self.ntfs.norm(path) in present:
                    continue
                self.checked(path, sha, obj["size"])
                obj["paths"].append(dict(root=mapping["root"], path=mapping["path"], keepLocal=True, publish=False))
                present.add(self.ntfs.norm(path))
        if review.get("legacyPublic"):
            main = state["roots"].get("main")
            require(main, "The legacy public paths require a reviewed main root")
            records = {(r.sha256, r.relative) for r in self.legacy_records() if r.worktree == main}
            pairs = {(row["sha256"], row["path"]) for row in review["legacyPublic"]}
            require(pairs <= records, "A reviewed public path is missing from the legacy records")
            published = state.setdefault("legacyPublic", [])
            for sha, path in sorted(pairs):
                row = dict(sha256=sha, path=path)
                if row not in published:
                    published.append(row)
        self.save(state)

    def relocate(self, alias, directory):
        state = self.read()
        require(alias in state["roots"], "Unknown root alias")
        require(not any(b["phase"] != "committed" for b in state["batches"].values())
                and not any(r["phase"] != "discarded" for r in state["restores"].values()),
                "Finish pending operations before moving a root")
        self.ntfs.safe_path(directory / ".archive-root")
        state["roots"][alias] = str(directory)
        for sha, obj in state["objects"].items():
            for link in obj["paths"]:
                if link["root"] == alias and (link["keepLocal"] or not self.cloud(state, sha)):
                    self.checked(self.resolve(state, link), sha, obj["size"])
        self.save(state)

    def plan(self, batch_id, sha):
        require(BATCH.fullmatch(batch_id) and SHA.fullmatch(sha), "Invalid batch or object ID")
        state = self.read()
        require(batch_id not in state["batches"], "Batch ID already used")
        require(sha in state["objects"], "Object has no private review")
        require(not any(b["sha256"] == sha and b["phase"] != "committed" for b in state["batches"].values()),
                "Object already has a pending batch")
        require(not self.cloud(state, sha), "Object already has a verified cloud copy")
        obj = state["objects"][sha]
        require(obj.get("cloudApproved") is True and obj["tier"] in {"T2", "T3"}, "Object must stay local")
        mappings = self.files(state, sha)
        paths = {path: link for path, link in mappings if link["keepLocal"] is False}
        require(paths and len({self.ntfs.norm(p) for p in paths}) == len(paths), "Invalid release whitelist")
        batch = dict(sha256=sha, size=obj["size"], phase="planned", locator=canonical_locator(sha),
                     paths={}, allocation=0, source=str(next(iter(paths))), plannedAt=self.legacy.now())
        for path, link in paths.items():
            require(not path.is_relative_to(self.archive.root) and link["path"].startswith("build/")
                    and ignored_build_output(Path(state["roots"][link["root"]]), link["path"]),
                    "Release only reviewed build output paths. Canonical legacy blobs stay local.")
            info = self.checked(path, sha, obj["size"])
            require(info["links"] == 1 and info["attrs"] in {32, 128}
                    and self.ntfs.streams(path) == ["::$DATA"], "Ineligible NTFS output")
            batch["paths"][str(path)] = dict(info, phase="planned")
            batch["allocation"] += info["allocated"]
        self.staging.mkdir(exist_ok=True)
        directory = self.staging / batch_id
        self.ntfs.safe_path(directory.parent / ".download-root")
        directory.mkdir(exist_ok=True)
        batch["download"] = str(self.ntfs.safe_path(directory / (sha + ".apk")))
        require(not os.path.lexists(batch["download"]), "Download destination already exists")
        state["batches"][batch_id] = batch
        self.save(state)
        self.archive.log("hybrid-planned", hybridBatch=batch_id, sha256=sha)
        return batch

    def verify(self, batch_id):
        state = self.read()
        batch = state["batches"][batch_id]
        require(batch["phase"] in {"planned", "verified"}, "Batch is past the verification step")
        sha, size = batch["sha256"], batch["size"]
        source = self.checked(Path(batch["source"]), sha, size)
        info = self.checked(Path(batch["download"]), sha, size)
        require(info["id"] not in {row["id"] for row in batch["paths"].values()}
                and info["links"] == 1 and source["id"] == batch["paths"][batch["source"]]["id"],
                "Download must have an independent identity and the upload source must match")
        receipt = dict(time=self.legacy.now(), method="manual-download-sha256", info=info)
        batch.update(phase="verified", verification=receipt)
        state["objects"][sha]["cloud"] = dict(locator=batch["locator"], batch=batch_id, time=receipt["time"],
                                              method=receipt["method"], status="verified")
        self.save(state)
        self.archive.log("hybrid-verified", hybridBatch=batch_id, sha256=sha)
        return receipt

    def cloud(self, state, sha):
        value = state["objects"].get(sha, {}).get("cloud")
        return value if value and value["status"] == "verified" else None

    def unavailable(self, sha):
        state = self.read()
        state["objects"][sha]["cloud"]["status"] = "unavailable"
        self.save(state)
        self.archive.log("hybrid-cloud-unavailable", sha256=sha)

    def release(self, batch_id, approval):
        require(batch_id == approval, "Supply the owner's exact approved batch ID")
        state = self.read()
        batch = state["batches"][batch_id]
        if batch["phase"] == "committed":
            return batch
        sha, size = batch["sha256"], batch["size"]
        require(batch["phase"] in {"verified", "releasing"} and self.cloud(state, sha),
                "An exact verified cloud round trip is required")
        build_process_gate()
        download = Path(batch["download"])
        # Keep the verified independent download open throughout the release.
        with self.ntfs.handle(self.ntfs.safe_path(download), self.ntfs.READ, 1) as receipt:
            info = self.inspect(receipt, download, sha, size)
            require(info == batch["verification"]["info"], "Verified download changed")
            for value, item in batch["paths"].items():
                path = Path(value)
                permitted = [p for p, link in self.files(state, sha) if link["keepLocal"] is False
                             and ignored_build_output(Path(state["roots"][link["root"]]), link["path"])]
                obj = state["objects"][sha]
                require(path in permitted and obj["cloudApproved"] and obj["tier"] in {"T2", "T3"},
                        "Whitelist or protection changed")
                if item["phase"] == "released":
                    continue
                require(os.path.lexists(path), "Path missing. Run reconcile before resuming.")
                streams = self.ntfs.streams(self.ntfs.safe_path(path))
                with self.ntfs.handle(path, self.ntfs.READ | self.ntfs.DELETE, 0) as local:
                    actual = self.inspect(local, path, sha, size)
                    require(all(actual[k] == item[k] for k in actual) and streams == ["::$DATA"]
                            and self.ntfs.filesystem(local) == "NTFS", "Release path or NTFS identity changed")
                    batch["phase"], item["phase"] = "releasing", "intent"
                    self.save(state)
                    self.archive.log("hybrid-release-intent", hybridBatch=batch_id, path=value, identity=item["id"])
                    self.ntfs.dispose(local)
                self.finish_release(state, batch_id, value)
        self.finish_batch(state, batch_id)
        return batch

    def finish_release(self, state, batch_id, value):
        require(not os.path.lexists(value), "Release intent is still on disk")
        state["batches"][batch_id]["paths"][value]["phase"] = "released"
        self.save(state)
        self.archive.log("hybrid-released", hybridBatch=batch_id, path=value)

    def finish_batch(self, state, batch_id):
        batch = state["batches"][batch_id]
        if all(row["phase"] == "released" for row in batch["paths"].values()):
            batch.update(phase="committed", committedAt=self.legacy.now())
            self.save(state)
            self.archive.log("hybrid-committed", hybridBatch=batch_id, allocated=batch["allocation"])

    def discard_download(self, batch_id):
        state = self.read()
        batch = state["batches"][batch_id]
        require(batch["phase"] == "committed" and self.cloud(state, batch["sha256"]),
                "Keep the verification download until release commits and cloud remains verified")
        if batch.get("downloadDisposition") == "discarded":
            return 0
        expected = self.staging / batch_id / (batch["sha256"] + ".apk")
        path = self.ntfs.safe_path(Path(batch["download"]))
        require(path == expected, "Unexpected staging file")
        if os.path.lexists(path):
            with self.ntfs.handle(path, self.ntfs.READ | self.ntfs.DELETE, 0) as handle:
                info = self.inspect(handle, path, batch["sha256"], batch["size"])
                require(info == batch["verification"]["info"], "Verification download identity changed")
                batch["downloadDisposition"] = "intent"
                self.save(state)
                self.ntfs.dispose(handle)
        require(batch.get("downloadDisposition") == "intent" and not os.path.lexists(path),
                "Download cleanup was not proved")
        batch["downloadDisposition"] = "discarded"
        self.save(state)
        self.archive.log("hybrid-download-discarded", hybridBatch=batch_id)
        return batch["verification"]["info"]["allocated"]

    def reconcile(self):
        """Reconcile durable intents only. Never retry a deletion implicitly."""
        state = self.read()
        for batch_id, batch in state["batches"].items():
            if batch["phase"] != "releasing":
                continue
            for value, item in batch["paths"].items():
                if item["phase"] == "intent" and not os.path.lexists(value):
                    self.finish_release(state, batch_id, value)
            self.finish_batch(state, batch_id)
        for path, item in state["restores"].items():
            if item["phase"] != "intent":
                continue
            target = Path(path)
            stage = self.ntfs.safe_path(Path(item["stage"]))
            require(stage.parent == target.parent and re.fullmatch(r"\.hybrid-[a-f0-9]{32}\.tmp", stage.name),
                    "Unsafe restore stage")
            if os.path.lexists(stage):
                with self.ntfs.handle(stage, self.ntfs.READ | self.ntfs.DELETE, 0) as handle:
                    require(self.ntfs.metadata(handle, stage)["id"] == item.get("id"), "Restore stage ownership unproven")
                    self.ntfs.dispose(handle)
            if os.path.lexists(target):
                info = self.checked(target, item["sha256"], item["size"])
                require(info["id"] == item.get("id"), "Restore destination identity differs")
                item["phase"] = "held"
            else:
                item["phase"] = "discarded"
            self.save(state)
            self.archive.log("hybrid-restore-recovered", path=path, sha256=item["sha256"])
        return state

    def restore(self, sha, destination, download=None, session=None, dry_run=False):
        state = self.read()
        require(SHA.fullmatch(sha), "Specify a full lowercase SHA-256")
        if sha not in state["objects"]:
            require(download is None, "Legacy records restore from their local CAS blob")
            rec = self.archive.select(sha=sha)[0]
            return self.archive.restore(rec, destination, dry_run=dry_run)
        obj = state["objects"][sha]
        target = self.ntfs.safe_path(destination)
        require(target.suffix.lower() == ".apk" and not target.is_relative_to(self.archive.root), "Invalid restore destination")
        local_sources = [self.resolve(state, link, require_parent=False) for link in obj["paths"]]
        local_sources = [path for path in local_sources if path.is_file()]
        cloud = self.cloud(state, sha)
        if download is not None:
            expected = self.staging / cloud["batch"] / (sha + ".apk") if cloud else None
            require(download == expected, "Use the specified non-synced download path for an available cloud object")
        source = download if download is not None else (local_sources[0] if local_sources else None)
        require(source is not None, "Local APK absent. A verified object needs its manually downloaded copy.")
        require(source != target or source in local_sources, "Download and restore paths must differ")
        size = obj["size"]
        with self.ntfs.handle(self.ntfs.safe_path(source), self.ntfs.READ, 1) as handle:
            info = self.inspect(handle, source, sha, size)
            if os.path.lexists(target):
                self.checked(target, sha, size)
                return "already-identical"
            self.legacy.require_space(target.parent, size)
            if dry_run:
                return "would-restore"
            require(bool(session), "Record the session using this restored APK")
            key = str(target)
            require(state["restores"].get(key, {}).get("phase", "discarded") == "discarded",
                    "Reconcile the previous restore first")
            stage = target.with_name(".hybrid-" + uuid.uuid4().hex + ".tmp")
            item = dict(phase="intent", stage=str(stage), sha256=sha, size=size, session=session, source=str(source))
            state["restores"][key] = item
            self.save(state)
            def opened(identity):
                require(identity != info["id"], "Restore must be an independent copy")
                item["id"] = identity
                self.save(state)
            self.legacy.copy_stage(handle, stage, size, sha, opened)
            os.rename(stage, target)
            item["phase"] = "held"
            self.save(state)
            self.archive.log("hybrid-restored", path=key, sha256=sha, session=session)
            return "restored"

    def discard_restore(self, path, session):
        state = self.read()
        key = str(self.ntfs.safe_path(path))
        item = state["restores"][key]
        require(item["session"] == session and item["phase"] in {"held", "discard-intent"}
                and self.cloud(state, item["sha256"]), "Restore is protected, unowned, or has no verified cloud copy")
        build_process_gate()
        if os.path.lexists(path):
            with self.ntfs.handle(path, self.ntfs.READ | self.ntfs.DELETE, 0) as handle:
                info = self.inspect(handle, path, item["sha256"], item["size"])
                require(info["id"] == item["id"] and info["links"] == 1, "Restore identity changed")
                item["phase"], item["allocated"] = "discard-intent", info["allocated"]
                self.save(state)
                self.ntfs.dispose(handle)
        require(item["phase"] == "discard-intent" and not os.path.lexists(path), "Discard was not proved")
        item["phase"] = "discarded"
        self.save(state)
        self.archive.log("hybrid-restore-discarded", path=key, sha256=item["sha256"], allocated=item["allocated"])
        return item["allocated"]

    def entries(self, state):
        entries = {}
        published = {(row["sha256"], row["path"]) for row in state.get("legacyPublic", [])}
        for rec in self.legacy_records():
            entry = entries.setdefault(rec.sha256, dict(sha256=rec.sha256, size=rec.size, tier="T3", role="fixture",
                paths=[], milestones=set(), availability="LOCAL_ARCHIVED", legacy=True, apk=rec.apk))
            require(entry["size"] == rec.size, "Conflicting legacy APK sizes")
            public = rec.worktree == state["roots"].get("main") and (rec.sha256, rec.relative) in published
            entry["paths"].append(dict(path=rec.relative, absolute=rec.original, milestone=rec.milestone,
                                       evidence=rec.evidence, root="main" if public else None, publish=public))
            entry["publish"] = entry.get("publish", False) or public
            entry["legacyCategory"] = "B"
            entry["milestones"].add(rec.milestone)
        for sha, obj in state["objects"].items():
            paths = [dict(link, absolute=str(self.resolve(state, link, require_parent=False))) for link in obj["paths"]]
            local = False
            for link in paths:
                path = Path(link["absolute"])
                if not path.is_file():
                    continue
                try:
                    self.checked(path, sha, obj["size"])
                except (OSError, ValueError):
                    continue
                local = True
                break
            cloud = self.cloud(state, sha)
            dropbox = state.get("dropbox", {}).get("identities", {}).get(sha)
            dropbox_verified = dropbox and dropbox.get("status") == "verified"
            providers = []
            if dropbox_verified:
                providers.append(dict(provider="Dropbox", locator=dropbox["locator"], verifiedAt=dropbox["verifiedAt"],
                                      status="DROPBOX_VERIFIED", cacheAtVerification="DROPBOX_ONLINE_ONLY"))
            if cloud:
                providers.append(dict(provider="MEGA", locator=cloud["locator"], verifiedAt=cloud["time"], status="MEGA_VERIFIED"))
            pending = any(b["sha256"] == sha and b["phase"] == "planned" for b in state["batches"].values())
            pending = pending or any(sha in b["objects"] and b["phase"] == "planned"
                                     for b in state.get("dropbox", {}).get("batches", {}).values())
            active = any(r["sha256"] == sha and r["phase"] == "held" for r in state["restores"].values())
            active = active or any(r["sha256"] == sha and r["phase"] == "held"
                                   for r in state.get("dropbox", {}).get("leases", {}).values())
            status = ("TEMP_RESTORED" if active else "LOCAL_AND_CLOUD" if providers and local
                      else "CLOUD_VERIFIED" if providers else "CLOUD_UNAVAILABLE" if obj.get("cloud") or dropbox
                      else "CLOUD_PENDING" if pending else "LOCAL_ACTIVE" if local else "LOCAL_MISSING")
            previous = entries.get(sha, {})
            entries[sha] = dict(obj, sha256=sha, paths=[*previous.get("paths", []), *paths], availability=status, providers=providers,
                                milestones=set(obj.get("milestones", [])) | previous.get("milestones", set()))
        return [dict(entry, milestones=sorted(entry["milestones"])) for _, entry in sorted(entries.items())]


def sanitized(entries):
    """Project approved fields only. Private roots and locators never enter public output."""
    records = []
    for entry in entries:
        if not entry.get("publish"):
            continue
        links = []
        for link in entry["paths"]:
            if not link.get("publish"):
                continue
            path = link["path"]
            relative_path(path)
            require(link.get("root") in PUBLIC_ROOTS and PUBLIC_PATH.fullmatch(path) and not PRIVATE_WORDS.search(path),
                    "Public path has not passed the sanitation policy")
            links.append(dict(root=link["root"], path=path))
        require(bool(links), "A public object must have at least one reviewed public path")
        apk = entry.get("apk", {})
        package = apk.get("package")
        require(package is None or re.fullmatch(r"com\.example\.kasir_app(?:\.[a-z]+)?", package), "Unexpected package")
        require(SHA.fullmatch(entry["sha256"]) and entry["tier"] in {"T0", "T1", "T2", "T3"}
                and entry["role"] in ROLES and all(re.fullmatch(r"M[0-9.]+", m) for m in entry["milestones"]),
                "Invalid public object metadata")
        version = str(apk.get("versionName", ""))
        code = str(apk.get("versionCode", ""))
        cloud = entry.get("cloud", {})
        providers = [dict(provider=location["provider"], objectId=entry["sha256"], status=location["status"],
                          verifiedAt=location["verifiedAt"],
                          cacheAtVerification="DROPBOX_ONLINE_ONLY" if location["provider"] == "Dropbox" else None)
                     for location in entry.get("providers", [])
                     if location["provider"] in {"Dropbox", "MEGA"}
                     and location["status"] in {"DROPBOX_VERIFIED", "MEGA_VERIFIED"}
                     and re.fullmatch(r"\d{4}-\d{2}-\d{2}T[0-9:.+Z-]+", location["verifiedAt"])]
        evidence = [path for path in entry.get("evidence", []) if isinstance(path, str)
                    and re.fullmatch(r"docs/[a-zA-Z0-9_./-]+", path) and ".." not in PurePosixPath(path).parts
                    and not PRIVATE_WORDS.search(path)]
        legacy_time = cloud.get("time", "")
        verification = max((location["verifiedAt"] for location in providers), default=None)
        if not verification and cloud.get("status") == "verified" and re.fullmatch(r"\d{4}-\d{2}-\d{2}T[0-9:.+Z-]+", legacy_time):
            verification = legacy_time
        records.append(dict(sha256=entry["sha256"], size=entry["size"], paths=links, tier=entry["tier"],
                            role=entry["role"], milestones=entry["milestones"], availability=entry["availability"],
                            package=package, versionName=version if re.fullmatch(r"[0-9.]+", version) else None,
                            versionCode=int(code) if code.isdecimal() else None,
                            schema=apk.get("schema") if type(apk.get("schema")) is int else None,
                            sourceCommit=apk.get("sourceCommit") if re.fullmatch(r"[0-9a-f]{40}", str(apk.get("sourceCommit"))) else None,
                            abi=[abi for abi in apk.get("abis", apk.get("nativeAbi", []))
                                 if abi in {"arm64-v8a", "armeabi-v7a", "x86", "x86_64"}],
                            legacyCategory=entry.get("legacyCategory") if entry.get("legacyCategory") in {"A", "B", "C", "D", "E"} else None,
                            providers=providers, evidence=evidence,
                            cloudObjectId=entry["sha256"] if providers or cloud.get("status") == "verified" else None,
                            cloudVerifiedAt=verification))
    return {"schema": 2, "scope": "reviewed metadata; last-known offline availability", "objects": records}


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--archive", type=Path, required=True)
    commands = parser.add_subparsers(dest="command", required=True)
    for name in ("enroll", "relocate", "plan", "verify-download", "release", "discard-download", "cloud-unavailable", "reconcile", "find",
                 "restore", "discard-restore", "export", "prepare"):
        command = commands.add_parser(name)
        if name in {"plan", "verify-download", "release", "discard-download"}:
            command.add_argument("batch")
        if name in {"plan", "cloud-unavailable", "find", "restore"}:
            command.add_argument("--sha", required=name != "find")
        if name in {"find", "prepare"}:
            command.add_argument("--milestone")
            command.add_argument("--role", choices=sorted(ROLES))
            command.add_argument("--path")
            command.add_argument("--version")
        if name == "prepare":
            command.add_argument("--scenario", choices=("product-photos", "m518"))
        if name in {"restore", "discard-restore"}:
            command.add_argument("--to", type=Path, required=True)
            command.add_argument("--session")
        if name == "enroll":
            command.add_argument("review", type=Path)
        elif name == "relocate":
            command.add_argument("alias")
            command.add_argument("directory", type=Path)
        elif name == "release":
            command.add_argument("--approve", required=True)
        elif name == "restore":
            command.add_argument("--download", type=Path)
            command.add_argument("--dry-run", action="store_true")
        elif name == "export":
            command.add_argument("--format", choices=("json", "csv"), default="json")
    args = parser.parse_args()
    hybrid = HybridArchive(args.archive)
    action = args.command
    if action in {"export", "find", "prepare"}:
        state = hybrid.read()
        entries = hybrid.entries(state)
        if action == "export":
            data = sanitized(entries)
            data["snapshotAt"] = state.get("updatedAt")
            if args.format == "csv":
                writer = csv.writer(sys.stdout, lineterminator="\n")
                writer.writerow(("SHA-256", "Bytes", "Tier", "Role", "Root", "Path", "Availability", "Providers"))
                for row in data["objects"]:
                    for path in row["paths"]:
                        writer.writerow((row["sha256"], row["size"], row["tier"], row["role"], path["root"], path["path"],
                                         row["availability"], ", ".join(p["provider"] for p in row["providers"])))
                return
        else:
            wanted_path = args.path.replace("\\", "/").casefold() if args.path else None
            selected = [e for e in entries if (not getattr(args, "sha", None) or e["sha256"] == args.sha.lower())
                        and (not args.role or e["role"] == args.role)
                        and (not args.version or str(e.get("apk", {}).get("versionCode")) == args.version)
                        and (not args.milestone or args.milestone.casefold() in {m.casefold() for m in e["milestones"]})
                        and (not wanted_path or any(wanted_path in {p["path"].casefold(), p["absolute"].replace("\\", "/").casefold()}
                                                    for p in e["paths"]))]
            if action == "prepare":
                if args.scenario:
                    required = {"accepted-release"}
                    conditional = {"rollback", "experimental"} if args.scenario == "product-photos" else {"rollback", "migration-baseline"}
                    selected = [dict(entry, priority="Wajib sebagai baseline" if entry["role"] in required else "Bersyarat")
                                for entry in selected if entry["role"] in required | conditional]
                data = dict(objects=selected, otherObjects="Tidak diperlukan berdasarkan skenario ini" if args.scenario else None,
                    instruction=("Periksa kebutuhan exact-binary. Ambil objek Dropbox secara otomatis bila hash diperlukan."
                    if any(e["availability"] in {"CLOUD_VERIFIED", "CLOUD_UNAVAILABLE", "LOCAL_MISSING"} for e in selected)
                    else "Tidak ada APK historis yang perlu diunduh sebelum memulai pekerjaan ini."))
            else:
                data = selected
    elif action == "restore" and args.dry_run:
        data = hybrid.restore(args.sha, args.to, args.download, args.session, True)
    else:
        with hybrid.archive.locked():
            hybrid.archive.repair_journal()
            handlers = {
                "enroll": lambda: hybrid.enroll(read_json(args.review)),
                "relocate": lambda: hybrid.relocate(args.alias, args.directory),
                "plan": lambda: hybrid.plan(args.batch, args.sha),
                "verify-download": lambda: hybrid.verify(args.batch),
                "release": lambda: hybrid.release(args.batch, args.approve),
                "discard-download": lambda: hybrid.discard_download(args.batch),
                "cloud-unavailable": lambda: hybrid.unavailable(args.sha),
                "reconcile": hybrid.reconcile,
                "restore": lambda: hybrid.restore(args.sha, args.to, args.download, args.session, args.dry_run),
                "discard-restore": lambda: hybrid.discard_restore(args.to, args.session),
            }
            data = handlers[action]()
    print(json.dumps(data, ensure_ascii=True, indent=2))


if __name__ == "__main__":
    try:
        main()
    except (ImportError, OSError, ValueError, KeyError, subprocess.SubprocessError) as error:
        print(error, file=sys.stderr)
        sys.exit(1)
