"""Evaluate isolated M5.13.2 reports. Runner success and E07 are separate."""
import argparse
import json
import math
from pathlib import Path
import statistics


SEARCH = {"quickUs": 1_000_000, "deepUs": 2_000_000}
PHOTO = {"coldUs": 1_500_000, "warmUs": 500_000}
TRANSACTION = ("scanUs", "commitUs")


def stats(rows, field):
    values = sorted(row[field] for row in rows if field in row)
    if not values:
        return {"samples": 0}
    return {
        "samples": len(values),
        "medianUs": statistics.median(values),
        "p95Us": values[math.ceil(len(values) * 0.95) - 1],
    }


def summarize(report, condition):
    facts = report.get("facts", {})
    rows = report.get("samples", [])
    photos = report.get("thumbnailSamples", [])
    metrics = {field: stats(rows, field) for field in (*SEARCH, *TRANSACTION)}
    photo_metrics = {field: stats(photos, field) for field in PHOTO}
    classes = sorted({row["queryClass"] for row in rows if "queryClass" in row})
    per_class = {
        kind: {
            field: stats([row for row in rows if row.get("queryClass") == kind], field)
            for field in SEARCH
        }
        for kind in classes
    }
    search_count = facts.get("searchSamplesPerCondition", 0)
    transaction_count = len(rows)
    photo_count = facts.get("thumbnailSamples", 0)
    comparable = (
        facts.get("methodology") in (2, 3)
        and facts.get("catalogSize") == 10_000
        and facts.get("liveContexts") == 1
        and facts.get("samplesByCondition") == {condition: transaction_count}
        and search_count >= 24
        and transaction_count >= 50
        and {row.get("sample") for row in rows} == set(range(transaction_count))
        and all(row.get("condition") == condition for row in rows)
        and all(metrics[field]["samples"] == search_count for field in SEARCH)
        and all(metrics[field]["samples"] == transaction_count for field in TRANSACTION)
        and all(
            per_class.get(kind, {}).get("quickUs", {}).get("samples", 0) >= 8
            for kind in ("exactName", "exactAlias", "partialName")
        )
        and (condition != "B" or facts.get("retainedOff") is True)
    )
    complete_photos = condition != "D" or (
        photo_count >= 20
        and len(photos) == photo_count
        and {row.get("sample") for row in photos} == set(range(photo_count))
        and all(metric["samples"] == photo_count for metric in photo_metrics.values())
    )
    return {
        "runnerPass": report.get("pass", False),
        "methodology": facts.get("methodology"),
        "comparableWorkload": comparable,
        "matched": comparable and complete_photos,
        "apkSha256": report.get("candidateSha256"),
        "metrics": metrics,
        "queryClasses": per_class,
        "thresholds": {
            field: metrics[field].get("p95Us", math.inf) <= limit
            for field, limit in SEARCH.items()
        },
        "photoMetrics": photo_metrics if condition == "D" else {},
        "photoThresholds": {
            field: photo_metrics[field].get("p95Us", math.inf) <= limit
            for field, limit in PHOTO.items()
        } if condition == "D" else {},
        "photoTimeouts": {
            state: sum(bool(row.get(f"{state}Timeout")) for row in photos)
            for state in ("cold", "warm")
        } if condition == "D" else {},
        "failure": report.get("failure"),
    }


def evaluate(sources):
    conditions = {}
    for condition, path in sources.items():
        report = json.loads(path.read_text(encoding="utf-8"))
        if conditions and report.get("device") != device:
            raise ValueError("Evidence from different devices cannot be compared")
        device = report.get("device")
        conditions[condition] = summarize(report, condition)

    overhead = {}
    if "A" in conditions and conditions["A"]["comparableWorkload"]:
        for condition in ("B", "D"):
            if (
                condition not in conditions
                or not conditions[condition]["comparableWorkload"]
                or conditions[condition]["methodology"] != conditions["A"]["methodology"]
            ):
                continue
            diffs = {}
            for field in TRANSACTION:
                baseline = conditions["A"]["metrics"][field]["p95Us"]
                candidate = conditions[condition]["metrics"][field]["p95Us"]
                diffs[field] = {
                    "percent": (candidate / baseline - 1) * 100,
                    "within10Percent": candidate * 10 <= baseline * 11,
                }
            overhead[condition] = diffs
    return {
        "device": device,
        "conditions": conditions,
        "overheadVsCorrectedA": overhead,
        "matchedNumericPass": (
            set(conditions) == {"A", "B", "D"}
            and set(overhead) == {"B", "D"}
            and all(row["runnerPass"] and row["matched"] for row in conditions.values())
            and all(all(conditions[condition]["thresholds"].values()) for condition in ("B", "D"))
            and all(conditions["D"]["photoThresholds"].values())
            and all(
                entry["within10Percent"]
                for metrics in overhead.values()
                for entry in metrics.values()
            )
        ),
    }


if __name__ == "__main__":
    parser = argparse.ArgumentParser(description=__doc__)
    for condition in ("A", "B", "D"):
        parser.add_argument(f"--{condition}", type=Path)
    args = parser.parse_args()
    sources = {key: value for key, value in vars(args).items() if value is not None}
    if not sources:
        parser.error("Supply at least one Android runner report")
    print(json.dumps(evaluate(sources), indent=2, ensure_ascii=False))
