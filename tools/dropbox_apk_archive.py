"""SkyBee's Dropbox provider for the existing local hybrid APK ledger."""

import argparse
import hashlib
import json
import os
from pathlib import Path
import shutil
import subprocess
import sys
import uuid

from dropbox_cloud_files import DropboxDesktop, DropboxError, discover_roots
from hybrid_apk_archive import BATCH, SHA, HybridArchive, build_process_gate, ignored_build_output, read_json, require


B01 = "e77c6e69e583b7273a24f0a205dacc6ffa3d03dba144d017611df164b262431c"


class DropboxArchive:
    """Record independent Dropbox receipts and resume intent without implicit deletion."""

    def __init__(self, hybrid, provider):
        self.hybrid = hybrid
        self.archive = hybrid.archive
        self.ntfs = hybrid.ntfs
        self.provider = provider

    def state(self):
        state = self.hybrid.read()
        config = state.setdefault("dropbox", dict(schema=1, root=str(self.provider.root), identities={}, batches={}, leases={}))
        require(config["schema"] == 1 and config["root"] == str(self.provider.root), "Dropbox root changed. Review before migration.")
        return state, config

    def write(self, state, phase, **fields):
        self.hybrid.save(state)
        self.archive.log("dropbox-" + phase, **fields)

    def path(self, sha, locator=None, **options):
        require(SHA.fullmatch(sha), "Specify a complete SHA-256")
        canonical = f"SkyBee/APK-Archive/blobs/sha256/{sha[:2]}/{sha}.apk"
        relative = locator or canonical
        require(relative == canonical or sha == B01 and relative in self.provider.pilot_paths,
                "Unexpected Dropbox object locator")
        return self.provider.scoped_path(self.provider.root / relative, **options)

    def health(self):
        command = "@(Get-Process Dropbox -ErrorAction SilentlyContinue).Count"
        active = subprocess.check_output(["powershell.exe", "-NoProfile", "-NonInteractive", "-Command", command], text=True).strip()
        require(active.isdecimal() and int(active) > 0, "Dropbox desktop client is not running")
        return dict(root=str(self.provider.root), rootIdentity=self.provider.root_id, clientProcesses=int(active))

    def fixture(self):
        self.health()
        data = b"SkyBee Dropbox archive lifecycle fixture v1\n" * 64
        sha = hashlib.sha256(data).hexdigest()
        target = self.provider.scoped_path(self.provider.root / "SkyBee" / "APK-Archive" / "checks" / (sha + ".apk"),
                                           create_parents=True)
        directory = self.archive.root / "dropbox-staging"
        self.provider.outside_sync(directory)
        directory.mkdir(exist_ok=True)
        source = self.provider.outside_sync(directory / ("fixture-" + sha + ".apk"))
        if not source.exists():
            with source.open("xb") as handle:
                handle.write(data)
                handle.flush()
                os.fsync(handle.fileno())
        if not target.exists():
            self.upload_copy(source, target, sha, len(data))
        return dict(sha256=sha, size=len(data), **self.provider.round_trip(target, sha, len(data)))

    def upload_copy(self, source, target, sha, size, on_stage=None):
        """Copy independently outside sync and publish the complete file with a no-overwrite move-in."""
        staging = self.archive.root / "dropbox-staging"
        self.provider.outside_sync(staging)
        staging.mkdir(exist_ok=True)
        stage = self.provider.outside_sync(staging / ("copy-" + uuid.uuid4().hex + ".tmp"))
        source = self.provider.outside_sync(source)
        self.hybrid.legacy.require_space(staging, size)
        require(staging.drive.casefold() == target.drive.casefold(), "Atomic publication requires Dropbox and staging on the same drive")
        def opened(identity):
            if on_stage:
                on_stage(dict(path=str(stage), identity=identity))

        with self.ntfs.handle(source, self.ntfs.READ, 1) as handle:
            self.hybrid.inspect(handle, source, sha, size)
            self.hybrid.legacy.copy_stage(handle, stage, size, sha, opened)
        try:
            os.rename(stage, target)
        finally:
            # This stage lives in the checked non-synced staging directory.
            stage.unlink(missing_ok=True)

    def record_receipt(self, state, config, sha, path, size, facts):
        location = dict(locator=path.relative_to(self.provider.root).as_posix(), size=size, status="verified",
                        verifiedAt=self.hybrid.legacy.now(), receipt=facts)
        config["identities"][sha] = location
        self.write(state, "verified", sha256=sha, location=location["locator"], method=facts["method"])
        return location

    def adopt_b01(self, existing):
        self.health()
        state, config = self.state()
        obj = state["objects"][B01]
        require(self.hybrid.cloud(state, B01), "The independent legacy B01 receipt must be present")
        locator = existing or config["identities"].get(B01, {}).get("locator")
        require(locator, "Specify the approved, existing Dropbox-relative B01 path")
        path = self.path(B01, locator)
        size = obj["size"]
        facts = self.provider.round_trip(path, B01, size)
        return self.record_receipt(state, config, B01, path, size, facts)

    def inventory(self):
        _, config = self.state()
        objects = {}
        for sha, copy in config["identities"].items():
            try:
                live = self.provider.metadata(self.path(sha, copy["locator"]))
                objects[sha] = dict(lastVerifiedAt=copy["verifiedAt"], status=copy["status"],
                                    onlineOnly=bool(self.provider.online_only(live)), live=live)
            except (ValueError, OSError) as error:
                objects[sha] = dict(lastVerifiedAt=copy["verifiedAt"], status="metadata-unavailable", error=str(error))
        return objects

    def reattach(self):
        """Retain historical receipts while requiring fresh proof at a relocated root."""
        self.health()
        state = self.hybrid.read()
        config = state["dropbox"]
        require(not any(batch["phase"] != "committed" for batch in config["batches"].values())
                and not any(lease["phase"] != "discarded" for lease in config["leases"].values()),
                "Finish the pending transactions and leases before changing Dropbox roots")
        require(config["root"] != str(self.provider.root), "Dropbox root is already set")
        config.setdefault("previousRoots", []).append(config["root"])
        config["root"] = str(self.provider.root)
        for copy in config["identities"].values():
            copy["status"] = "reverification-required"
        self.write(state, "root-reattached", objects=len(config["identities"]))

    def refresh(self, sha):
        self.health()
        state, config = self.state()
        current = config["identities"][sha]
        require(not any(lease["sha256"] == sha and lease["phase"] != "discarded" for lease in config["leases"].values()),
                "Finish the restore lease before refreshing this object")
        path = self.path(sha, current["locator"])
        try:
            facts = self.provider.round_trip(path, sha, current["size"])
        except (DropboxError, OSError, subprocess.SubprocessError):
            current["status"] = "verification-failed"
            self.write(state, "refresh-failed", sha256=sha)
            raise
        config.setdefault("previousReceipts", {}).setdefault(sha, []).append(current)
        return self.record_receipt(state, config, sha, path, current["size"], facts)

    def permitted_sources(self, state, sha):
        obj = state["objects"][sha]
        require(obj.get("cloudApproved") is True and obj["tier"] in {"T2", "T3"} and obj.get("privacyReview"),
                "Object was not approved by the retention and privacy review")
        sources = {}
        for path, link in self.hybrid.files(state, sha):
            if link["keepLocal"]:
                continue
            require(link["path"].startswith("build/")
                    and ignored_build_output(Path(state["roots"][link["root"]]), link["path"]),
                    "Only reviewed, Git-ignored build outputs can be released")
            sources[str(self.provider.outside_sync(path))] = link
        return sources

    def plan(self, batch, shas):
        self.health()
        require(BATCH.fullmatch(batch) and shas and len(set(shas)) == len(shas), "Invalid batch or duplicate object")
        state, config = self.state()
        require(batch not in config["batches"], "Batch ID is already in the ledger")
        items = {}
        planned_bytes = 0
        for sha in shas:
            require(SHA.fullmatch(sha), "Specify complete SHA-256 values")
            require(not any(sha in b["objects"] and b["phase"] != "committed" for b in config["batches"].values()),
                    "Object already belongs to a pending Dropbox batch")
            require(not any(value["sha256"] == sha and value["phase"] != "discarded" for value in config["leases"].values()),
                    "Object has an active restore lease")
            obj = state["objects"][sha]
            source_paths = self.permitted_sources(state, sha)
            require(source_paths, "No reviewed source paths to release")
            current = config["identities"].get(sha, {})
            # Record the intended relative target without touching Dropbox at plan time.
            locator = current.get("locator") or f"SkyBee/APK-Archive/blobs/sha256/{sha[:2]}/{sha}.apk"
            checked = {}
            for value in source_paths:
                path = Path(value)
                with self.ntfs.handle(path, self.ntfs.READ, 1) as handle:
                    info = self.hybrid.inspect(handle, path, sha, obj["size"])
                    info["permissions"] = self.ntfs.permissions(handle)
                require(info["links"] == 1 and info["attrs"] in {32, 128}
                        and self.ntfs.streams(path) == ["::$DATA"], "Source requires an independent ordinary NTFS file")
                checked[value] = dict(info, phase="planned")
            planned_bytes += sum(item["allocated"] for item in checked.values())
            items[sha] = dict(phase="planned", size=obj["size"], locator=locator, sources=checked)
        plan = dict(phase="planned", objects=items, allocationPlanned=planned_bytes, createdAt=self.hybrid.legacy.now())
        config["batches"][batch] = plan
        self.write(state, "planned", dropboxBatch=batch, objects=len(items))
        return plan

    def verify(self, batch):
        self.health()
        state, config = self.state()
        plan = config["batches"][batch]
        require(plan["phase"] in {"planned", "verified"}, "Dropbox batch is already releasing or committed")
        pending = {sha: item for sha, item in plan["objects"].items() if item["phase"] != "verified"}
        require(sum(item["size"] for item in pending.values()) <= 1024**3,
                "Keep a Dropbox verification wave below 1 GiB of staged payload")
        require(shutil.disk_usage(self.archive.root).free >= sum(item["size"] for item in pending.values()) + 1024**3,
                "Insufficient free space for the complete Dropbox wave and hydration")
        for sha, item in pending.items():
            path = self.path(sha, item["locator"], create_parents=True)
            def record_stage(value):
                item["uploadStage"] = value
                self.write(state, "upload-stage", dropboxBatch=batch, sha256=sha, stage=value)

            old_stage = item.get("uploadStage")
            if old_stage and os.path.lexists(old_stage["path"]) and not os.path.lexists(path):
                stage = self.provider.outside_sync(Path(old_stage["path"]))
                require(stage.parent == self.archive.root / "dropbox-staging", "Unexpected interrupted publication stage")
                info = self.hybrid.checked(stage, sha, item["size"])
                require(info["id"] == old_stage["identity"], "Interrupted publication stage ownership is uncertain")
                os.rename(stage, path)
                self.write(state, "copy-reconciled", dropboxBatch=batch, sha256=sha)
            if not os.path.lexists(path):
                self.upload_copy(Path(next(iter(item["sources"]))), path, sha, item["size"], record_stage)
                self.write(state, "copy-complete", dropboxBatch=batch, sha256=sha)
        for sha, item in pending.items():
            path = self.path(sha, item["locator"])
            try:
                facts = self.provider.round_trip(path, sha, item["size"])
                self.record_receipt(state, config, sha, path, item["size"], facts)
            except (DropboxError, OSError, subprocess.SubprocessError) as error:
                item["lastError"] = str(error)
                self.write(state, "verification-pending", dropboxBatch=batch, sha256=sha)
                raise
            item.pop("lastError", None)
            item["phase"] = "verified"
            self.write(state, "object-ready", dropboxBatch=batch, sha256=sha)
        plan["phase"] = "verified"
        self.write(state, "batch-ready", dropboxBatch=batch)
        return plan

    def online_receipt(self, config, sha, item):
        copy = config["identities"][sha]
        require(copy["status"] == "verified" and copy["locator"] == item["locator"], "No valid Dropbox verification receipt")
        path = self.path(sha, copy["locator"])
        live = self.provider.metadata(path)
        expected = copy["receipt"]["final"]
        require(self.provider.online_only(live) and all(live[k] == expected[k] for k in ("identity", "modified", "size")),
                "The verified Dropbox object changed or is not online-only")

    def source_released(self, state, batch, item, value):
        require(not os.path.lexists(value), "Source still exists after NTFS disposition")
        item["sources"][value]["phase"] = "released"
        self.write(state, "source-released", dropboxBatch=batch, path=value)

    def finish(self, state, plan, batch):
        if not all(source["phase"] == "released" for item in plan["objects"].values() for source in item["sources"].values()):
            return
        plan.update(phase="committed", committedAt=self.hybrid.legacy.now(), allocationReleased=plan["allocationPlanned"])
        self.write(state, "committed", dropboxBatch=batch, allocated=plan["allocationReleased"])

    def release(self, batch):
        self.health()
        state, config = self.state()
        plan = config["batches"][batch]
        if plan["phase"] == "committed":
            return plan
        require(plan["phase"] in {"verified", "releasing"}, "Dropbox verification has not completed")
        build_process_gate()
        for sha, item in plan["objects"].items():
            self.online_receipt(config, sha, item)
            require(not any(lease["sha256"] == sha and lease["phase"] != "discarded" for lease in config["leases"].values()),
                    "APK is held by a restore lease")
            permitted = self.permitted_sources(state, sha)
            for value, expected in item["sources"].items():
                if expected["phase"] == "released":
                    continue
                require(value in permitted and os.path.lexists(value), "Source is no longer a permitted path. Reconcile before resuming.")
                path = self.provider.outside_sync(Path(value))
                streams = self.ntfs.streams(path)
                with self.ntfs.handle(path, self.ntfs.READ | self.ntfs.DELETE, 0) as handle:
                    actual = self.hybrid.inspect(handle, path, sha, item["size"])
                    require(all(actual[key] == expected[key] for key in actual) and streams == ["::$DATA"]
                            and self.ntfs.filesystem(handle) == "NTFS", "Release source identity or streams changed")
                    require("permissions" not in expected or self.ntfs.permissions(handle) == expected["permissions"],
                            "Release source ACL changed")
                    self.online_receipt(config, sha, item)
                    plan["phase"], expected["phase"] = "releasing", "intent"
                    self.write(state, "release-intent", dropboxBatch=batch, path=value, identity=actual["id"])
                    self.ntfs.dispose(handle)
                self.source_released(state, batch, item, value)
        self.finish(state, plan, batch)
        return plan

    def restore(self, sha, destination, session, dry_run=False, from_dropbox=False):
        state, config = self.state()
        target = self.provider.outside_sync(destination)
        require(target.suffix.lower() == ".apk" and not target.is_relative_to(self.archive.root), "Invalid destination")
        if sha not in config["identities"]:
            return self.hybrid.restore(sha, target, session=session, dry_run=dry_run)
        location = config["identities"][sha]
        path = self.path(sha, location["locator"])
        size = location["size"]
        if os.path.lexists(target):
            self.hybrid.checked(target, sha, size)
            return "already-identical"
        self.hybrid.legacy.require_space(target.parent, size)
        sources = []
        mappings = () if from_dropbox else state["objects"][sha]["paths"]
        for mapping in mappings:
            source = self.hybrid.resolve(state, mapping, require_parent=False)
            if source.is_file():
                try:
                    self.hybrid.checked(self.provider.outside_sync(source), sha, size)
                except (ValueError, OSError):
                    continue
                sources.append(source)
                break
        cloud = not sources
        if cloud:
            require(location["status"] == "verified", "Dropbox object is unavailable or unverified")
        if dry_run:
            return "would-hydrate-and-restore" if cloud else "would-restore-local"
        require(session and config["leases"].get(str(target), {}).get("phase", "discarded") == "discarded", "Restore needs a fresh lease and a session")
        if cloud:
            require(shutil.disk_usage(target.parent).free >= 2 * size + 512 * 1024 * 1024,
                    "Insufficient space for hydration and an independent restore")
            observed = self.provider.verify_download(path, sha, size)
            expected = location["receipt"]["final"]
            require(all(observed[k] == expected[k] for k in ("identity", "modified", "size")), "Dropbox object changed since verification")
        stage = target.with_name(".skybee-dropbox-" + uuid.uuid4().hex + ".tmp")
        record = dict(phase="intent", sha256=sha, size=size, session=session, stage=str(stage), source="dropbox" if cloud else "local")
        config["leases"][str(target)] = record
        self.write(state, "restore-intent", path=str(target), sha256=sha)

        def opened(identity):
            record["id"] = identity
            self.hybrid.save(state)

        with self.ntfs.handle(path if cloud else sources[0], self.ntfs.READ, 1) as handle:
            self.hybrid.legacy.copy_stage(handle, stage, size, sha, opened)
        original = next((batch["objects"][sha]["sources"][str(target)] for batch in config["batches"].values()
                         if sha in batch["objects"] and str(target) in batch["objects"][sha]["sources"]), None)
        if original is None:
            original = next((batch["paths"][str(target)] for batch in state["batches"].values()
                             if batch["sha256"] == sha and str(target) in batch["paths"]), None)
        if original:
            self.ntfs.dates(stage, original["created"], original["modified"])
            self.ntfs.attributes(stage, original["attrs"])
            restored = self.ntfs.memento(stage)
            required = ("created", "modified", "attrs", "permissions")
            require(all(key not in original or restored[key] == original[key] for key in required),
                    "Original path cannot reproduce the recorded Windows file metadata")
        os.rename(stage, target)
        record["phase"] = "held"
        self.write(state, "restored", path=str(target), sha256=sha, session=session)
        if cloud:
            self.provider.dehydrate(path, size)
        return "restored"

    def discard(self, path, session):
        state, config = self.state()
        path = self.provider.outside_sync(path)
        lease = config["leases"][str(path)]
        require(lease["session"] == session and lease["phase"] in {"held", "discard-intent"}, "Restore lease belongs to another session")
        cloud = config["identities"][lease["sha256"]]
        self.online_receipt(config, lease["sha256"], cloud)
        build_process_gate()
        if os.path.lexists(path):
            require(self.ntfs.streams(path) == ["::$DATA"], "Restore has an extra stream")
            with self.ntfs.handle(path, self.ntfs.READ | self.ntfs.DELETE, 0) as handle:
                info = self.hybrid.inspect(handle, path, lease["sha256"], lease["size"])
                require(info["id"] == lease["id"] and info["links"] == 1, "Restore identity has changed")
                lease.update(phase="discard-intent", allocation=info["allocated"])
                self.write(state, "restore-discard-intent", path=str(path))
                self.ntfs.dispose(handle)
        require(lease["phase"] == "discard-intent" and not os.path.lexists(path), "Restore discard not proved")
        lease["phase"] = "discarded"
        self.write(state, "restore-discarded", path=str(path), allocated=lease["allocation"])
        return lease["allocation"]

    def reconcile(self):
        state, config = self.state()
        for batch, plan in config["batches"].items():
            if plan["phase"] != "releasing":
                continue
            for sha, item in plan["objects"].items():
                self.online_receipt(config, sha, item)
                for value, source in item["sources"].items():
                    if source["phase"] == "intent" and not os.path.lexists(value):
                        self.source_released(state, batch, item, value)
            self.finish(state, plan, batch)
        for value, lease in config["leases"].items():
            if lease["phase"] == "discard-intent" and not os.path.lexists(value):
                lease["phase"] = "discarded"
                self.write(state, "restore-discard-reconciled", path=value)
            elif lease["phase"] == "intent":
                target = self.provider.outside_sync(Path(value))
                stage = self.provider.outside_sync(Path(lease["stage"]))
                require(stage.parent == target.parent and stage.name.startswith(".skybee-dropbox-"), "Unsafe restore stage")
                if os.path.lexists(target):
                    info = self.hybrid.checked(target, lease["sha256"], lease["size"])
                    require(lease.get("id") == info["id"], "Interrupted restore target ownership is uncertain")
                    lease["phase"] = "held"
                    self.write(state, "restore-reconciled", path=value)
                elif not os.path.lexists(stage):
                    lease["phase"] = "discarded"
                    self.write(state, "restore-intent-reconciled", path=value)
                else:
                    # Preserve an interrupted stage for review; never delete on implicit recovery.
                    self.archive.log("dropbox-restore-stage-retained", path=str(stage), sha256=lease["sha256"])
        return {key: value["phase"] for key, value in config["batches"].items()}


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--archive", type=Path, required=True)
    parser.add_argument("--root", type=Path, help="Configured Dropbox sync root; auto-detected when unique")
    parser.add_argument("--timeout", type=int, default=240, help="Bounded time in seconds for a sync or download check")
    commands = parser.add_subparsers(dest="command", required=True)
    for name in ("health", "fixture", "adopt-b01", "plan", "verify", "release", "restore", "discard", "reconcile", "status",
                 "inventory", "online-only", "reattach", "refresh"):
        command = commands.add_parser(name)
        if name in {"plan", "verify", "release"}:
            command.add_argument("batch")
        if name == "plan":
            command.add_argument("sha", nargs="+")
        if name == "adopt-b01":
            command.add_argument("--existing", type=Path, help="Approved Dropbox-relative B01 path")
        if name in {"online-only", "restore", "refresh"}:
            command.add_argument("--sha", required=True)
        if name in {"restore", "discard"}:
            command.add_argument("--to", required=True, type=Path)
            command.add_argument("--session", required=name == "discard")
        if name == "restore":
            command.add_argument("--dry-run", action="store_true")
            command.add_argument("--from-dropbox", action="store_true", help="Verify Dropbox via an independent restore even when a local source exists")
    args = parser.parse_args()
    hybrid = HybridArchive(args.archive)
    roots = discover_roots()
    require(args.root or len(roots) == 1, "Specify the approved root when Dropbox discovery is ambiguous")
    require(5 <= args.timeout <= 1800, "Specify a timeout from 5 to 1800 seconds")
    known_b01 = hybrid.read().get("dropbox", {}).get("identities", {}).get(B01, {}).get("locator")
    pilot_paths = {known_b01} if known_b01 else set()
    existing = getattr(args, "existing", None)
    if existing:
        require(not existing.is_absolute() and not existing.drive and ".." not in existing.parts
                and existing.name == "skybee-66.apk", "Specify a normalized Dropbox-relative B01 APK path")
        require(not known_b01 or known_b01 == existing.as_posix(), "The verified B01 locator already exists")
        pilot_paths.add(existing.as_posix())
    provider = DropboxDesktop(hybrid.ntfs, args.root or next(iter(roots)), args.timeout, pilot_paths)
    lifecycle = DropboxArchive(hybrid, provider)
    if args.command == "health":
        output = lifecycle.health()
    elif args.command == "status":
        output = lifecycle.state()[1]
    elif args.command == "inventory":
        output = lifecycle.inventory()
    elif args.command == "restore" and args.dry_run:
        output = lifecycle.restore(args.sha, args.to, args.session, True, args.from_dropbox)
    else:
        with lifecycle.archive.locked():
            lifecycle.archive.repair_journal()
            if args.command == "online-only":
                _, config = lifecycle.state()
                require(not any(l["sha256"] == args.sha and l["phase"] != "discarded" for l in config["leases"].values()),
                        "APK is held by a restore lease")
                copy = config["identities"][args.sha]
                output = provider.dehydrate(lifecycle.path(args.sha, copy["locator"]), copy["size"])
            else:
                call = dict(fixture=lifecycle.fixture, plan=lambda: lifecycle.plan(args.batch, args.sha),
                            verify=lambda: lifecycle.verify(args.batch), release=lambda: lifecycle.release(args.batch),
                            restore=lambda: lifecycle.restore(args.sha, args.to, args.session, from_dropbox=args.from_dropbox),
                            discard=lambda: lifecycle.discard(args.to, args.session), reconcile=lifecycle.reconcile,
                            reattach=lifecycle.reattach, refresh=lambda: lifecycle.refresh(args.sha))
                call["adopt-b01"] = lambda: lifecycle.adopt_b01(existing.as_posix() if existing else None)
                output = call[args.command]()
    print(json.dumps(output, ensure_ascii=True, indent=2))


if __name__ == "__main__":
    try:
        main()
    except (ValueError, KeyError, OSError, ImportError, subprocess.SubprocessError) as error:
        print(error, file=sys.stderr)
        sys.exit(1)
