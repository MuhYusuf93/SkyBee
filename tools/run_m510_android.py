"""Run a verified M5.10 fixture in-place and restore the prior fixture APK."""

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

    def packages():
        return set(adb("shell", "pm", "list", "packages", "--user", 0,
                       "com.example.kasir_app").decode().splitlines())

    def apk_path():
        output = adb("shell", "pm", "path", "--user", 0, FIXTURE).strip()
        return re.fullmatch(rb"package:(/data/app/\S+/base\.apk)", output)[1].decode()

    def apk_hash():
        return adb("shell", "sha256sum", apk_path()).split()[0].decode()

    def uid():
        state = adb("shell", "dumpsys", "package", FIXTURE)
        return re.search(rb"\b(?:appId|userId)=(\d+)", state)[1]

    def fingerprints(package):
        names = set(adb("shell", "run-as", package, "--user", 0, "ls", "-1")
                    .decode().splitlines())
        directories = sorted(names & {"databases", "no_backup", "files", "shared_prefs"})
        if not directories:
            return set()
        output = adb("shell", "run-as", package, "--user", 0, "find", *directories,
                     "-type", "f", "-exec", "sha256sum", "{}", "+").decode()
        return {line for line in output.splitlines() if not re.search(
            r"androidx\.work\.workdb(?:-wal|-shm|-journal)?$|"
            r"/(?:database|backup-work|printer-output)\.gate$|"
            r" files/profileInstalled$| files/profileinstaller_profileWrittenFor_lastUpdateTime\.dat$", line)}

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
        protected = {name: fingerprints(name) for name in PROTECTED if f"package:{name}" in listed}
        report["beforeFileCount"] = len(before)
        report["candidateSha256"] = digest(args.apk)
        report["priorApkSha256"] = before_apk
        try:
            result = adb("install", "-r", "--user", 0, "--no-incremental", args.apk, timeout=300)
            assert b"Success" in result
            assert apk_hash() == report["candidateSha256"]
            assert uid() == before_uid and before == fingerprints(FIXTURE)
            adb("shell", "am", "start", "--user", 0, "-n", f"{FIXTURE}/{activity}")
            deadline = time.monotonic() + 180
            while time.monotonic() < deadline:
                state = subprocess.run([str(args.adb), "-s", serial, "shell", "pidof", FIXTURE],
                                       capture_output=True, timeout=10)
                pids = state.stdout.split()
                if len(pids) == 1 and pids[0].isdigit():
                    log = adb("logcat", "-d", "--pid", pids[0].decode(), "-s", "flutter:I",
                              timeout=20).decode(errors="replace")
                    for line in log.splitlines():
                        if "listening on http" not in line:
                            captured[line] = None
                    transcript = "\n".join(captured)
                    if "Some tests failed." in transcript:
                        raise AssertionError("Android fixture assertion failed")
                    if "All tests passed!" in transcript:
                        facts = re.search(r"M510_PRICING_RESULT (\{[^\n]+\})", transcript)
                        assert facts, "Missing fixture facts"
                        report["facts"] = json.loads(facts[1])
                        break
                time.sleep(2)
            else:
                raise TimeoutError("No terminal Android fixture result")
        finally:
            adb("shell", "am", "force-stop", "--user", 0, FIXTURE)
            if apk_hash() != before_apk:
                result = adb("install", "-r", "-d", "--user", 0, "--no-incremental", original,
                             timeout=300)
                assert b"Success" in result
            report["priorApkRestored"] = apk_hash() == before_apk
            report["priorFixtureFilesMatch"] = before <= fingerprints(FIXTURE)
            report["uidUnchanged"] = uid() == before_uid
            report["protected"] = {
                name: {"files": len(hashes), "match": hashes <= fingerprints(name)}
                for name, hashes in protected.items()
            }
            assert report["priorApkRestored"] and report["priorFixtureFilesMatch"]
            assert report["uidUnchanged"] and packages() == listed
            assert all(entry["match"] for entry in report["protected"].values())
        report["pass"] = True
    except Exception as exc:
        report["failure"] = repr(exc)
    finally:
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
    parser.add_argument("devices", nargs="+", choices=TARGETS)
    args = parser.parse_args()
    args.output.mkdir(parents=True, exist_ok=True)
    tools = args.sdk / "build-tools" / "36.0.0"
    badging = run(tools / "aapt.exe", "dump", "badging", args.apk)
    identity = (f"package: name='{FIXTURE}' versionCode='{args.version_code}' "
                "versionName='0.5.10'")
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
