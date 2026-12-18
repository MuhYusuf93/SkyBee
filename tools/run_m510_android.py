"""Run a verified pricing fixture in-place and audit protected application data."""

import argparse
from concurrent.futures import ThreadPoolExecutor
import hashlib
import json
from pathlib import Path
import re
import subprocess
import time

FIXTURE = "com.example.kasir_app.integration"
PROTECTED = ("com.example.kasir_app", "com.example.kasir_app.skybee")
TARGETS = {
    "poco": ("7f0edea0", "peridot"),
    "realme": ("0062112V2210F9B3", "RMX3231"),
    "dv": ("192.168.0.102:5555", "DV8947-KIX"),
}


def run(*command, timeout=180):
    result = subprocess.run(list(map(str, command)), capture_output=True, timeout=timeout)
    if result.returncode:
        detail = None
        if "install" in list(map(str, command)):
            match = re.search(rb"INSTALL_(?:FAILED|PARSE_FAILED)_[A-Z_]+",
                              result.stderr + result.stdout)
            if match:
                detail = match[0].decode()
        suffix = f": {detail}" if detail else ""
        raise RuntimeError(f"{Path(command[0]).name} exited {result.returncode}{suffix}")
    return result.stdout


def digest(path):
    with path.open("rb") as stream:
        return hashlib.file_digest(stream, "sha256").hexdigest()


def signer(tools, apk):
    output = run(tools / "apksigner.bat", "verify", "--print-certs", apk)
    return re.search(rb"certificate SHA-256 digest: ([a-f0-9]{64})", output)[1]


def verify_device(role, args, tools, activity, candidate_abis):
    serial, model = TARGETS[role]
    fixture = args.package
    protected_names = (*PROTECTED, FIXTURE) if args.photo_experiment else PROTECTED

    def adb(*command, timeout=180):
        return run(args.adb, "-s", serial, *command, timeout=timeout)

    def packages():
        return set(adb("shell", "pm", "list", "packages", "--user", 0,
                       "com.example.kasir_app").decode().splitlines())

    def apk_path(package=None):
        package = package or fixture
        output = adb("shell", "pm", "path", "--user", 0, package).strip()
        return re.fullmatch(rb"package:(/data/app/\S+/base\.apk)", output)[1].decode()

    def apk_hash():
        return adb("shell", "sha256sum", apk_path()).split()[0].decode()

    def uid(package=None):
        package = package or fixture
        state = adb("shell", "dumpsys", "package", package)
        return re.search(rb"\b(?:appId|userId)=(\d+)", state)[1]

    def fingerprints(package):
        names = set(adb("shell", "run-as", package, "--user", 0, "ls", "-1")
                    .decode().splitlines())
        directories = sorted(names & {"databases", "no_backup", "files", "shared_prefs"})
        if not directories:
            return {}
        output = adb("shell", "run-as", package, "--user", 0, "find", *directories,
                     "-type", "f", "-exec", "sha256sum", "{}", "+").decode()
        hashes = {}
        for line in output.splitlines():
            checksum, path = re.fullmatch(r"([a-f0-9]{64})  (.+)", line).groups()
            if not re.search(
                r"androidx\.work\.workdb(?:-wal|-shm|-journal)?$|"
                r"/(?:database|backup-work|printer-output)\.gate$|"
                r"^files/(?:profileInstalled|profileinstaller_profileWrittenFor_lastUpdateTime\.dat)$",
                path,
            ):
                hashes[path] = checksum
        return hashes

    def protected_state(package):
        processes = adb("shell", "ps", "-A", "-o", "PID,NAME").decode().splitlines()
        return [int(pid) for pid, name in (row.split(maxsplit=1) for row in processes[1:])
                if name == package or name.startswith(f"{package}:")]

    def compare_protected(package, before, pids):
        after = fingerprints(package)
        purged = before.keys() - after.keys()
        added = after.keys() - before.keys()
        modified = {name for name in before.keys() & after.keys()
                    if before[name] != after[name]}
        grouped = {}
        for status, paths in (("removed", purged), ("added", added), ("modified", modified)):
            for path in paths:
                category = path.split("/", 1)[0]
                if category == "databases":
                    category += ":" + ("sidecar" if path.endswith(("-wal", "-shm", "-journal"))
                                       else "main")
                counts = grouped.setdefault(category, {})
                counts[status] = counts.get(status, 0) + 1
        after_pids = protected_state(package)
        return {"files": len(before), "match": not grouped, "changes": grouped,
                "pidsBefore": pids, "pidsAfter": after_pids}

    report = {"device": role, "pass": False}
    captured = {}
    try:
        assert adb("get-state").strip() == b"device"
        assert adb("shell", "getprop", "ro.product.device").strip().decode() == model
        assert adb("shell", "am", "get-current-user").strip() == b"0"
        supported_abis = set(
            adb("shell", "getprop", "ro.product.cpu.abilist").decode().strip().split(",")
        )
        if not supported_abis & candidate_abis:
            raise RuntimeError("Fixture APK ABI is unsupported by this device")
        listed = packages()
        prior_installed = f"package:{fixture}" in listed
        if not prior_installed and not args.photo_experiment:
            raise RuntimeError("The retained integration package is absent")
        original = args.output / f"{role}-prior.apk"
        before_apk = apk_hash() if prior_installed else None
        if prior_installed:
            if not original.is_file() or digest(original) != before_apk:
                adb("pull", apk_path(), original)
            assert digest(original) == before_apk
            assert signer(tools, original) == signer(tools, args.apk)
            adb("shell", "am", "force-stop", "--user", 0, fixture)
        before_uid = uid() if prior_installed else None
        before = fingerprints(fixture) if prior_installed else {}
        protected_pids = {name: protected_state(name) for name in protected_names
                          if f"package:{name}" in listed}
        if args.require_inactive_protected and any(protected_pids.values()):
            report["protectedPidsBefore"] = protected_pids
            raise RuntimeError("Protected app is active; no fixture installed")
        protected = {name: fingerprints(name) for name in protected_pids}
        identities = {name: (uid(name), apk_path(name)) for name in protected_pids}
        assert all(identity[0] != before_uid for identity in identities.values())
        report["beforeFileCount"] = len(before)
        report["candidateSha256"] = digest(args.apk)
        report["priorApkSha256"] = before_apk
        candidate_pid = None
        if args.photo_experiment:
            features = adb("shell", "pm", "list", "features").decode().splitlines()
            report["cameraFeatures"] = sorted(line.removeprefix("feature:") for line in features
                                              if line.startswith("feature:android.hardware.camera"))
            report["deviceFreeBytesBefore"] = int(adb("shell", "df", "-k", "/data")
                                                  .decode().splitlines()[-1].split()[3]) * 1024
            if report["deviceFreeBytesBefore"] < 1024 ** 3:
                raise RuntimeError("Insufficient remaining private device storage for experiment")
        did_install = False
        try:
            result = adb("install", "-r", "--user", 0, "--no-incremental", args.apk, timeout=300)
            assert b"Success" in result
            did_install = True
            assert apk_hash() == report["candidateSha256"]
            if before_uid is None:
                before_uid = uid()
            assert all(identity[0] != before_uid for identity in identities.values())
            assert uid() == before_uid and before == fingerprints(fixture)
            if args.photo_input:
                fixture_hash = digest(args.photo_input)
                if "files/m5132-photos.pack" not in before:
                    command = (
                        f"run-as {fixture} --user 0 sh -c "
                        "'mkdir -p files && cat > files/m5132-photos.pending'"
                    )
                    with args.photo_input.open("rb") as payload:
                        transfer = subprocess.run(
                            [str(args.adb), "-s", serial, "exec-in", command],
                            stdin=payload, stdout=subprocess.DEVNULL,
                            stderr=subprocess.PIPE, timeout=240,
                        )
                    if transfer.returncode != 0:
                        raise RuntimeError("Unable to stage synthetic image input")
                    pending = "files/m5132-photos.pending"
                    staged_hash = adb("shell", "run-as", fixture, "--user", 0,
                                      "sha256sum", pending).split()[0].decode()
                    if staged_hash != fixture_hash:
                        raise RuntimeError("Device synthetic input differs from the verified source")
                    adb("shell", "run-as", fixture, "--user", 0,
                        "mv", pending, "files/m5132-photos.pack")
                else:
                    assert before["files/m5132-photos.pack"] == fixture_hash
                report["photoInputSha256"] = fixture_hash
            adb("shell", "am", "start", "--user", 0, "-n", f"{fixture}/{activity}")
            deadline = time.monotonic() + args.deadline_seconds
            while time.monotonic() < deadline:
                state = subprocess.run([str(args.adb), "-s", serial, "shell", "pidof", fixture],
                                       capture_output=True, timeout=10)
                pids = state.stdout.split()
                if len(pids) == 1 and pids[0].isdigit():
                    candidate_pid = pids[0].decode()
                    log = adb("logcat", "-d", "--pid", candidate_pid, "-s", "flutter:I",
                              timeout=20).decode(errors="replace")
                    for line in log.splitlines():
                        if "listening on http" not in line:
                            captured[line] = None
                    transcript = "\n".join(captured)
                    if args.photo_experiment:
                        report["photoCases"] = dict(
                            (key, json.loads(value))
                            for key, value in re.findall(r"M5132_CASE ([\w-]+) (\{[^\n]+\})", transcript)
                        )
                    if ("Some tests failed." in transcript or
                            (args.photo_experiment and "EXCEPTION CAUGHT BY FLUTTER TEST FRAMEWORK" in transcript)):
                        raise AssertionError("Android fixture assertion failed")
                    if "All tests passed!" in transcript:
                        facts = re.search(re.escape(args.result_marker) + r" (\{[^\n]+\})", transcript)
                        assert facts, "Missing fixture facts"
                        cases = re.findall(r"M510_BACKUP_CASE (\w+) (\{[^\n]+\})", transcript)
                        if cases and '"cases":{' in facts[1]:
                            # Older backup fixture APK repeats all cases on a
                            # line that Flutter can wrap after 1,024 characters.
                            assert len(cases) == 4
                            report["facts"] = {"profile": '"profile":true' in facts[1]}
                        else:
                            report["facts"] = json.loads(facts[1])
                        if cases:
                            assert len(cases) == report["facts"].get("caseCount", 4)
                            report["facts"]["cases"] = {
                                label: json.loads(data) for label, data in cases
                            }
                        samples = re.findall(r"M510_SAMPLE (\{[^\n]+\})", transcript)
                        if samples:
                            report["samples"] = list(map(json.loads, samples))
                            assert len(samples) == report["facts"]["samples"]
                        if args.photo_experiment:
                            assert report["photoCases"]
                        break
                time.sleep(2)
            else:
                raise TimeoutError("No terminal Android fixture result")
        finally:
            if candidate_pid is not None:
                # Match the tested PID only. The package's older runs can
                # contain unrelated exits and their diagnostics are private.
                try:
                    history = adb("shell", "dumpsys", "activity", "exit-info", fixture)
                    reasons = re.findall(
                        rb"\bpid=" + candidate_pid.encode() + rb"\b[^\n]*\breason=(\d+)",
                        history,
                    )
                    report["candidateExitReasonsBeforeCleanup"] = [int(reason) for reason in reasons]
                except (RuntimeError, subprocess.TimeoutExpired):
                    report["candidateExitReasonsBeforeCleanup"] = None
                try:
                    events = adb("logcat", "-d", "-b", "events", "-s", "am_anr:I",
                                 timeout=15)
                    match_app = (rb"\[\d+," + candidate_pid.encode() + rb"," +
                                 re.escape(fixture.encode()) + rb",")
                    report["candidateAnrEventsBeforeCleanup"] = len(re.findall(match_app, events))
                except (RuntimeError, subprocess.TimeoutExpired):
                    report["candidateAnrEventsBeforeCleanup"] = None
            if did_install or prior_installed:
                adb("shell", "am", "force-stop", "--user", 0, fixture)
            if prior_installed and not args.retain_candidate and apk_hash() != before_apk:
                result = adb("install", "-r", "-d", "--user", 0, "--no-incremental", original,
                             timeout=300)
                assert b"Success" in result
            final_apk = apk_hash() if did_install or prior_installed else None
            report["priorApkRestored"] = final_apk == before_apk
            report["candidateRetained"] = final_apk == report["candidateSha256"]
            report["priorFixtureFilesMatch"] = before.items() <= fingerprints(fixture).items()
            report["uidUnchanged"] = uid() == before_uid
            report["protected"] = {
                name: compare_protected(name, hashes, protected_pids[name])
                for name, hashes in protected.items()
            }
            report["protectedIdentitiesUnchanged"] = all(
                identity == (uid(name), apk_path(name))
                for name, identity in identities.items()
            )
            assert report["candidateRetained" if args.retain_candidate else "priorApkRestored"]
            assert report["priorFixtureFilesMatch"]
            assert report["uidUnchanged"] and packages() == listed | {f"package:{fixture}"}
            assert report["protectedIdentitiesUnchanged"]
            assert all(entry["match"] for entry in report["protected"].values())
        report["pass"] = True
    except Exception as exc:
        report["failure"] = repr(exc)
    finally:
        if args.photo_experiment and "photoCases" not in report:
            report["photoCases"] = dict(
                (key, json.loads(value))
                for key, value in re.findall(r"M5132_CASE ([\w-]+) (\{[^\n]+\})", "\n".join(captured))
            )
        (args.output / f"{role}-fixture.log").write_text("\n".join(captured), encoding="utf-8")
        (args.output / f"{role}-fixture.json").write_text(json.dumps(report, indent=2), encoding="utf-8")
        print(json.dumps(report), flush=True)
    return report["pass"]


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--apk", type=Path, required=True)
    parser.add_argument("--sdk", type=Path, required=True)
    parser.add_argument("--output", type=Path, required=True)
    parser.add_argument("--adb", type=Path, required=True)
    parser.add_argument("--version-code", type=int, default=49)
    parser.add_argument("--version-name", default="0.5.10")
    parser.add_argument("--result-marker", default="M510_PRICING_RESULT")
    parser.add_argument("--deadline-seconds", type=int, default=180)
    parser.add_argument("--require-inactive-protected", action="store_true")
    parser.add_argument("--photo-experiment", action="store_true")
    parser.add_argument("--photo-input", type=Path)
    parser.add_argument("--retain-candidate", action="store_true",
                        help="Leave the verified integration APK installed in-place without a downgrade")
    parser.add_argument("devices", nargs="+", choices=TARGETS)
    args = parser.parse_args()
    if args.photo_experiment and not args.retain_candidate:
        parser.error("Keep the dedicated photo sandbox in place; do not downgrade or delete it.")
    if args.photo_input and (
        not args.photo_experiment or not args.photo_input.is_file()
        or args.photo_input.stat().st_size > 70 * 1024 * 1024
    ):
        parser.error("Only bounded synthetic input may be staged in the photo sandbox.")
    args.package = "com.example.kasir_app.photoexperiment" if args.photo_experiment else FIXTURE
    args.output.mkdir(parents=True, exist_ok=True)
    tools = args.sdk / "build-tools" / "36.0.0"
    badging = run(tools / "aapt.exe", "dump", "badging", args.apk)
    identity = (f"package: name='{args.package}' versionCode='{args.version_code}' "
                f"versionName='{args.version_name}'")
    assert identity.encode() in badging
    activity = re.search(rb"launchable-activity: name='([^']+)'", badging)[1].decode()
    assert activity == "com.example.kasir_app.IntegrationActivity"
    native_code = re.search(rb"^native-code: (.+)$", badging, re.MULTILINE)
    assert native_code is not None, "Missing fixture APK native code"
    candidate_abis = set(re.findall(r"'([^']+)'", native_code[1].decode()))
    with ThreadPoolExecutor(max_workers=len(args.devices)) as pool:
        results = list(pool.map(
            lambda role: verify_device(role, args, tools, activity, candidate_abis),
            args.devices,
        ))
    raise SystemExit(0 if all(results) else 1)


if __name__ == "__main__":
    main()
