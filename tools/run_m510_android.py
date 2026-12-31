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
        raise RuntimeError(f"{Path(command[0]).name} exited {result.returncode}")
    return result.stdout


def digest(path):
    with path.open("rb") as stream:
        return hashlib.file_digest(stream, "sha256").hexdigest()


def signer(tools, apk):
    output = run(tools / "apksigner.bat", "verify", "--print-certs", apk)
    return re.search(rb"certificate SHA-256 digest: ([a-f0-9]{64})", output)[1]


def verify_device(role, args, tools, activity, candidate_abis):
    serial, model = TARGETS[role]

    def adb(*command, timeout=180):
        return run(args.adb, "-s", serial, *command, timeout=timeout)

    def launch(phase):
        command = ["shell", "am", "start", "--user", 0, "-n", f"{FIXTURE}/{activity}"]
        if args.read_iware_identity or args.query_iware_tspl:
            command.extend(["--ez", "m5164_read_iware_identity", "true"])
        if args.query_iware_tspl:
            command.extend(["--ez", "m5164_query_iware_tspl", "true"])
        if args.m5164_continuous_probe:
            command.extend(["--ez", "m5164_confirmed_continuous_probe", "true"])
        if args.m5164_gap_stage:
            command.extend(["--es", "m5164_gap_stage", args.m5164_gap_stage])
        if not args.startup_timing:
            adb(*command)
            return
        command.insert(3, "-W")
        output = adb(*command).decode(errors="replace")
        timings = {key: int(value) for key, value in re.findall(r"^(ThisTime|TotalTime|WaitTime): (\d+)\s*$", output, re.M)}
        if state := re.search(r"^LaunchState: ([A-Z_]+)\s*$", output, re.M):
            timings["LaunchState"] = state[1]
        report.setdefault("androidLaunch", []).append({"phase": phase, **timings})

    def packages():
        return set(adb("shell", "pm", "list", "packages", "--user", 0,
                       "com.example.kasir_app").decode().splitlines())

    def apk_path(package=FIXTURE):
        output = adb("shell", "pm", "path", "--user", 0, package).strip()
        return re.fullmatch(rb"package:(/data/app/\S+/base\.apk)", output)[1].decode()

    def apk_hash():
        return adb("shell", "sha256sum", apk_path()).split()[0].decode()

    def uid(package=FIXTURE):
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

    def exit_reasons(pid):
        history = adb("shell", "dumpsys", "activity", "exit-info", FIXTURE,
                      timeout=25)
        matches = re.findall(
            rb"\bpid=" + pid.encode() + rb"\b(?:(?!ApplicationExitInfo)[\s\S])*?\breason=(\d+)",
            history,
        )
        return [int(reason) for reason in matches]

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
        assert f"package:{FIXTURE}" in listed
        original = args.output / f"{role}-prior.apk"
        before_apk = apk_hash()
        if not original.is_file() or digest(original) != before_apk:
            adb("pull", apk_path(), original)
        assert digest(original) == before_apk
        assert signer(tools, original) == signer(tools, args.apk)
        adb("shell", "am", "force-stop", "--user", 0, FIXTURE)
        before_uid = uid()
        before = fingerprints(FIXTURE)
        protected_pids = {name: protected_state(name) for name in PROTECTED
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
        restart_index = 0
        restart_pids = []
        resume_pid = None
        try:
            result = adb("install", "-r", "--user", 0, "--no-incremental", args.apk, timeout=300)
            assert b"Success" in result
            assert apk_hash() == report["candidateSha256"]
            assert uid() == before_uid and before == fingerprints(FIXTURE)
            if args.install_only:
                report["installOnly"] = True
            else:
                launch("initial")
            deadline = time.monotonic() + args.deadline_seconds
            previous_logcat_failed = False
            while not args.install_only and time.monotonic() < deadline:
                try:
                    state = subprocess.run([str(args.adb), "-s", serial, "shell", "pidof", FIXTURE],
                                           capture_output=True, timeout=25)
                except subprocess.TimeoutExpired:
                    # The test has already started. Retain its data and use
                    # the existing session deadline before treating a slow
                    # single LAN status read as an interrupted run.
                    report["pidReadTimeouts"] = report.get("pidReadTimeouts", 0) + 1
                    time.sleep(2)
                    continue
                pids = state.stdout.split()
                if state.returncode and state.stderr.startswith(b"adb:"):
                    report["deviceDisconnected"] = True
                    raise RuntimeError("ADB connection interrupted during fixture")
                if len(pids) == 1 and pids[0].isdigit():
                    candidate_pid = pids[0].decode()
                    try:
                        log = adb("logcat", "-d", "--pid", candidate_pid, "-s", "flutter:I",
                                  timeout=30).decode(errors="replace")
                    except subprocess.TimeoutExpired:
                        # ARM32 SQLCipher setup can briefly stall logcat. Keep
                        # the fixture running within the existing total deadline.
                        report["logcatTimeouts"] = report.get("logcatTimeouts", 0) + 1
                        time.sleep(2)
                        continue
                    except RuntimeError:
                        # A single log dump can fail even though the fixture is
                        # still running. Recheck the existing process once.
                        if previous_logcat_failed:
                            raise RuntimeError("Consecutive fixture logcat reads failed") from None
                        previous_logcat_failed = True
                        report["logcatReadRetries"] = report.get("logcatReadRetries", 0) + 1
                        time.sleep(2)
                        continue
                    previous_logcat_failed = False
                    for line in log.splitlines():
                        if "listening on http" not in line:
                            captured[line] = None
                    transcript = "\n".join(captured)
                    if "Some tests failed." in transcript:
                        raise AssertionError("Android fixture assertion failed")
                    if restart_index < len(args.restart_marker):
                        marker = args.restart_marker[restart_index]
                        if marker in log and candidate_pid not in restart_pids:
                            restart_pids.append(candidate_pid)
                            adb("shell", "am", "force-stop", "--user", 0, FIXTURE)
                            launch("cold")
                            restart_index += 1
                            continue
                    if args.resume_marker and resume_pid is None and args.resume_marker in log:
                        resume_pid = candidate_pid
                        launch("resume")
                        continue
                    if "All tests passed!" in transcript:
                        assert restart_index == len(args.restart_marker), "Missing fixture restart"
                        if args.resume_marker:
                            assert resume_pid == candidate_pid, "Warm resume changed the fixture PID"
                            report["resumedSameProcess"] = True
                        if restart_pids:
                            assert candidate_pid not in restart_pids
                            report["restarts"] = len(restart_pids)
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
                        photos = re.findall(r"M5132_THUMBNAIL_SAMPLE (\{[^\n]+\})", transcript)
                        if photos:
                            report["thumbnailSamples"] = list(map(json.loads, photos))
                        if report["facts"].get("methodology") in (2, 3):
                            assert len(photos) == report["facts"]["thumbnailSamples"]
                        break
                elif candidate_pid is not None and candidate_pid not in restart_pids:
                    reasons = exit_reasons(candidate_pid)
                    if reasons:
                        raise RuntimeError(f"Fixture exited before result (Android reason {reasons[0]})")
                time.sleep(2)
            else:
                if not args.install_only:
                    raise TimeoutError("No terminal Android fixture result")
        finally:
            if candidate_pid is not None:
                # Match the tested PID only. The package's older runs can
                # contain unrelated exits and their diagnostics are private.
                try:
                    report["candidateExitReasonsBeforeCleanup"] = exit_reasons(candidate_pid)
                except (RuntimeError, subprocess.TimeoutExpired):
                    report["candidateExitReasonsBeforeCleanup"] = None
                try:
                    events = adb("logcat", "-d", "-b", "events", "-s", "am_anr:I",
                                 timeout=15)
                    match_app = (rb"\[\d+," + candidate_pid.encode() + rb"," +
                                 re.escape(FIXTURE.encode()) + rb",")
                    report["candidateAnrEventsBeforeCleanup"] = len(re.findall(match_app, events))
                except (RuntimeError, subprocess.TimeoutExpired):
                    report["candidateAnrEventsBeforeCleanup"] = None
            adb("shell", "am", "force-stop", "--user", 0, FIXTURE)
            if not args.retain_candidate and apk_hash() != before_apk:
                result = adb("install", "-r", "-d", "--user", 0, "--no-incremental", original,
                             timeout=300)
                assert b"Success" in result
            final_apk = apk_hash()
            report["priorApkRestored"] = final_apk == before_apk
            report["candidateRetained"] = final_apk == report["candidateSha256"]
            report["priorFixtureFilesMatch"] = before.items() <= fingerprints(FIXTURE).items()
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
            assert report["uidUnchanged"] and packages() == listed
            assert report["protectedIdentitiesUnchanged"]
            assert all(entry["match"] for entry in report["protected"].values())
        report["pass"] = True
    except Exception as exc:
        report["failure"] = repr(exc)
    finally:
        transcript = "\n".join(captured)
        if not report["pass"]:
            for marker, key in (("M510_SAMPLE", "samples"),
                                ("M5132_THUMBNAIL_SAMPLE", "thumbnailSamples"),
                                ("M5132_BENCH_FAILURE", "benchmarkFailures")):
                entries = re.findall(re.escape(marker) + r" (\{[^\n]+\})", transcript)
                if entries:
                    report[key] = []
                    for entry in entries:
                        try:
                            report[key].append(json.loads(entry))
                        except json.JSONDecodeError:
                            report.setdefault("malformedEvidence", []).append(entry)
        (args.output / f"{role}-fixture.log").write_text(transcript, encoding="utf-8")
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
    parser.add_argument("--restart-marker", action="append", default=[],
                        help="Restart only the isolated fixture at each ordered marker")
    parser.add_argument("--resume-marker", help="Bring the backgrounded fixture task back once")
    parser.add_argument("--startup-timing", action="store_true", help="Collect Android activity launch timing alongside fixture timings")
    parser.add_argument("--deadline-seconds", type=int, default=180)
    parser.add_argument("--require-inactive-protected", action="store_true")
    printer_probe = parser.add_mutually_exclusive_group()
    printer_probe.add_argument("--read-iware-identity", action="store_true",
                               help="Enable the read-only ESC/POS identity fixture on Poco F6")
    printer_probe.add_argument("--query-iware-tspl", action="store_true",
                               help="Enable the read-only TSPL status fixture on Poco F6")
    printer_probe.add_argument("--m5164-continuous-probe", action="store_true",
                               help="Arm one short raster after confirmed continuous paper")
    printer_probe.add_argument("--m5164-gap-stage", choices=("one", "scan", "three"),
                               help="Arm one gap job after paper confirmation, or scan only")
    parser.add_argument("--retain-candidate", action="store_true",
                        help="Leave the verified integration APK installed in-place without a downgrade")
    parser.add_argument("--install-only", action="store_true",
                        help="Verify and retain an isolated manual fixture without launching it")
    parser.add_argument("devices", nargs="+", choices=TARGETS)
    args = parser.parse_args()
    if (args.read_iware_identity or args.query_iware_tspl or args.m5164_continuous_probe
            or args.m5164_gap_stage):
        if (args.devices != ["poco"] or not args.require_inactive_protected or args.install_only
                or args.restart_marker or args.resume_marker):
            parser.error("Printer probes require a single Poco F6 launch and inactive protected packages")
    if args.install_only and not (args.retain_candidate and args.require_inactive_protected):
        parser.error("--install-only requires --retain-candidate and --require-inactive-protected")
    args.output.mkdir(parents=True, exist_ok=True)
    tools = args.sdk / "build-tools" / "36.0.0"
    badging = run(tools / "aapt.exe", "dump", "badging", args.apk)
    identity = (f"package: name='{FIXTURE}' versionCode='{args.version_code}' "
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
