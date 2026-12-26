"""Extract synthetic facts from retained, guarded Android profile runs."""

import argparse
import json
from pathlib import Path
import re
from statistics import median


DEVICES = ("dv", "realme", "poco")
LABELS = (
    "M5163_RUNTIME_COLD", "M5163_RUNTIME_WARM", "M5163_RUNTIME_RSS", "M5163_RUNTIME_FRAME",
    "M5163_RUNTIME_RESULT", "M5163_REPORT_QUERY", "M5163_REPORT_PLAN", "M5163_REPORT_HISTORY",
    "M5163_REPORT_LEASE", "M5163_REPORT_EXPORT", "M5162_PERF_RESULT", "M5163_RECEIVING",
    "M5163_CASHIER_FRAME_PHASE", "M5163_CASHIER_FRAME_BATCH", "M510_PRICING_RESULT",
    "M5163_L10N_RESULT", "M5163_STATUS_RESULT", "M5163_REFINEMENT_RESULT",
)
CHECKOUT_METRICS = ("barcode", "quick", "scoped", "checkout", "feedback")


def nearest(samples, percent):
    ordered = sorted(samples)
    return ordered[(len(ordered) * percent + 99) // 100 - 1]


def distribution(samples, *, p95_minimum=20):
    if not samples:
        return {"n": 0}
    result = {"n": len(samples), "min": min(samples), "median": median(samples),
              "p50": nearest(samples, 50), "max": max(samples)}
    if len(samples) >= p95_minimum:
        result["p95"] = nearest(samples, 95)
    return result


def evidence(path, device, source):
    local = json.loads((path / f"{device}-fixture.json").read_text(encoding="utf-8"))
    log = (path / f"{device}-fixture.log").read_text(encoding="utf-8")
    result = {"source": source, "device": device, "package": "com.example.kasir_app.integration"}
    for key in ("pass", "candidateSha256", "priorFixtureFilesMatch", "uidUnchanged",
                "protectedIdentitiesUnchanged", "candidateExitReasonsBeforeCleanup",
                "candidateAnrEventsBeforeCleanup", "restarts", "resumedSameProcess", "androidLaunch",
                "pidReadTimeouts", "logcatTimeouts"):
        if key in local:
            result[key] = local[key]
    result["protectedPackages"] = {
        package: {"fileCount": facts["files"], "fingerprintsMatch": facts["match"]}
        for package, facts in local.get("protected", {}).items()
    }
    if "facts" in local:
        facts = local["facts"]
        result["facts"] = {key: facts[key] for key in ("profile", "suites", "languages") if key in facts}
    failed_tests = re.findall(r"\+\d+(?: -\d+)?: ([^\n]+) \[E\]", log)
    terminal = re.findall(r"\+(\d+)(?: -(\d+))?: (?:All tests passed!|Some tests failed\.)", log)
    if terminal:
        passed, failed = terminal[-1]
        result["testSummary"] = {"passed": int(passed), "failed": int(failed or 0)}
    if failed_tests:
        result["failedTests"] = failed_tests
    for label in LABELS:
        samples = [json.loads(value) for value in re.findall(r"\b" + label + r" (\{[^\n]+\})", log)]
        if samples:
            result[label] = samples
    raw = {
        key: json.loads(values) for key, values in re.findall(r"M5163_PERF_RAW (\w+) (\[[^\n]+\])", log)
    }
    if raw:
        result["performanceSamplesUs"] = raw
    if result.get("M5163_RUNTIME_COLD"):
        cold = result["M5163_RUNTIME_COLD"]
        result["startupUs"] = {
            field: distribution([sample[field] for sample in cold])
            for field in ("firstFrameworkFrameUs", "cashierVisibleUs", "cashierReadyUs")
        }
    if result.get("M5163_RUNTIME_FRAME"):
        frames = result["M5163_RUNTIME_FRAME"]
        runtime = result["M5163_RUNTIME_RESULT"][0]
        budget = 1000000 / runtime["refreshHz"]
        result["frameCapture"] = {"recorded": len(frames), "observed": runtime["frames"],
                                  "complete": len(frames) == runtime["frames"]}
        result["frameUs"] = {
            field: distribution([sample[field] for sample in frames])
            for field in ("buildUs", "rasterUs", "totalUs")
        }
        result["frameBudget"] = {
            "us": budget,
            "buildUs": {"count": runtime["buildOverBudget"], "frames": runtime["frames"]},
            "rasterUs": {"count": runtime["rasterOverBudget"], "frames": runtime["frames"]},
            "totalUs": {"count": sum(f["totalUs"] > budget for f in frames), "frames": len(frames)},
        }
    if result.get("M5163_CASHIER_FRAME_PHASE"):
        result["cashierFrames"] = {}
        for phase in result["M5163_CASHIER_FRAME_PHASE"]:
            key = phase["phase"]
            values = [item for batch in result.get("M5163_CASHIER_FRAME_BATCH", [])
                      if batch["phase"] == key for item in batch["values"]]
            budget = 1000000 / phase["displayHz"]
            result["cashierFrames"][key] = {
                "recorded": len(values), "observed": phase["frames"], "budgetUs": budget,
                **{label: {**distribution([frame[index] for frame in values]),
                           "overBudget": sum(frame[index] > budget for frame in values)}
                   for index, label in enumerate(("buildUs", "rasterUs", "totalUs"), start=1)},
            }
    if "M5162_PERF_RESULT" in result:
        summary = result["M5162_PERF_RESULT"][0]
        assert summary["warmups"] == 2 and summary["catalog"] == 10001 and summary["schema"] == 84
        limits = dict.fromkeys(CHECKOUT_METRICS[:-2], 800 if device == "poco" else 1000)
        limits.update(checkout=1000 if device == "poco" else 1200, feedback=200)
        gates = {}
        for key, limit in limits.items():
            values = raw.get(key, [])
            if not values:
                gates[key] = {"limitUs": limit * 1000, "n": 0, "pass": None}
                continue
            assert summary[key] == [len(values), nearest(values, 50), nearest(values, 95), max(values)]
            metric = nearest(values, 95) if len(values) >= 20 else max(values)
            gates[key] = {"limitUs": limit * 1000, **distribution(values), "pass": metric <= limit * 1000}
        if "M5163_RECEIVING" in result:
            values = result["M5163_RECEIVING"][0]["samplesUs"]
            assert len(values) == 20
            limit = 1000000 if device == "poco" else 1200000
            gates["receiving"] = {"limitUs": limit, **distribution(values), "pass": nearest(values, 95) <= limit}
        result["profileGates"] = gates
    return result


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("run", type=Path)
    parser.add_argument("device", choices=DEVICES)
    parser.add_argument("source", help="Git source hash used for the fixture")
    parser.add_argument("output", type=Path)
    args = parser.parse_args()
    outcome = evidence(args.run, args.device, args.source)
    args.output.write_text(json.dumps(outcome, indent=2) + "\n", encoding="utf-8")
    return 0 if outcome["pass"] and all(fact["pass"] is True for fact in outcome.get("profileGates", {}).values()) else 1


if __name__ == "__main__":
    raise SystemExit(main())
