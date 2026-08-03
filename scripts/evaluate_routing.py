#!/usr/bin/env python3
"""Validate routing fixtures and score optional model-generated predictions."""

from __future__ import annotations

import argparse
import json
from pathlib import Path
from typing import Any, Dict, Iterable, List, Mapping, Sequence


REPORT_VERSION = 1
PRIMARY_ACCURACY_DROP_THRESHOLD = 0.05
FORBIDDEN_TRIGGER_RISE_THRESHOLD = 0.02
SUPPORTING_PRECISION_DROP_THRESHOLD = 0.05
REQUIRED_CASE_FIELDS = {
    "id",
    "prompt",
    "expected_primary",
    "allowed_supporting",
    "forbidden",
    "tags",
}


def load_cases(path: Path) -> List[Dict[str, Any]]:
    """Load the case list from a versioned JSON fixture file."""

    payload = json.loads(path.read_text(encoding="utf-8"))
    if not isinstance(payload, dict) or payload.get("version") != 1:
        raise ValueError("fixture file must be an object with version 1")
    cases = payload.get("cases")
    if not isinstance(cases, list):
        raise ValueError("fixture file must contain a cases list")
    return cases


def _skill_list(value: Any, field: str, case_id: str, errors: List[str]) -> List[str]:
    if not isinstance(value, list) or any(not isinstance(item, str) for item in value):
        errors.append(f"{case_id}: {field} must be a list of skill names")
        return []
    if len(value) != len(set(value)):
        errors.append(f"{case_id}: {field} contains duplicate skill names")
    return value


def validate_cases(cases: Sequence[Mapping[str, Any]], known_skills: Iterable[str]) -> List[str]:
    """Return fixture errors, including full positive and boundary coverage."""

    known = set(known_skills)
    errors: List[str] = []
    seen_ids = set()
    positive_counts = {skill: 0 for skill in known}
    boundary_counts = {skill: 0 for skill in known}

    for index, case in enumerate(cases):
        if not isinstance(case, Mapping):
            errors.append(f"case {index}: must be an object")
            continue

        missing = REQUIRED_CASE_FIELDS - set(case)
        if missing:
            errors.append(f"case {index}: missing fields {sorted(missing)}")
        case_id = case.get("id")
        if not isinstance(case_id, str) or not case_id.strip():
            errors.append(f"case {index}: id must be a non-empty string")
            case_id = f"case {index}"
        elif case_id in seen_ids:
            errors.append(f"{case_id}: duplicate case id")
        seen_ids.add(case_id)

        prompt = case.get("prompt")
        if not isinstance(prompt, str) or not prompt.strip():
            errors.append(f"{case_id}: prompt must be a non-empty string")

        expected = case.get("expected_primary")
        if not isinstance(expected, str) or not expected:
            errors.append(f"{case_id}: expected_primary must be a skill name")
        elif expected not in known:
            errors.append(f"{case_id}: unknown skill {expected} in expected_primary")
        else:
            positive_counts[expected] += 1

        allowed = _skill_list(case.get("allowed_supporting"), "allowed_supporting", case_id, errors)
        forbidden = _skill_list(case.get("forbidden"), "forbidden", case_id, errors)
        tags = case.get("tags")
        if not isinstance(tags, list) or any(not isinstance(tag, str) for tag in tags):
            errors.append(f"{case_id}: tags must be a list of strings")

        for field, skills in (("allowed_supporting", allowed), ("forbidden", forbidden)):
            for skill in skills:
                if skill not in known:
                    errors.append(f"{case_id}: unknown skill {skill} in {field}")
        overlap = set(allowed) & set(forbidden)
        if overlap:
            errors.append(f"{case_id}: skill appears in both allowed_supporting and forbidden: {sorted(overlap)}")
        if expected in set(forbidden):
            errors.append(f"{case_id}: expected_primary cannot be forbidden")
        for skill in forbidden:
            if skill in boundary_counts:
                boundary_counts[skill] += 1

    for skill in sorted(known):
        if positive_counts[skill] == 0:
            errors.append(f"{skill}: missing positive coverage")
        if boundary_counts[skill] == 0:
            errors.append(f"{skill}: missing boundary coverage")
    return sorted(set(errors))


def validate_predictions(
    cases: Sequence[Mapping[str, Any]], predictions: Mapping[str, Any], known_skills: Iterable[str]
) -> List[str]:
    """Validate the optional case-id to prediction mapping."""

    case_ids = {case["id"] for case in cases if isinstance(case.get("id"), str)}
    known = set(known_skills)
    errors: List[str] = []
    for case_id, prediction in predictions.items():
        if case_id not in case_ids:
            errors.append(f"prediction references unknown case {case_id}")
            continue
        if not isinstance(prediction, Mapping):
            errors.append(f"prediction {case_id}: must be an object")
            continue
        primary = prediction.get("primary")
        if primary not in known:
            errors.append(f"prediction {case_id}: unknown primary skill {primary}")
        supporting = prediction.get("supporting", [])
        if not isinstance(supporting, list) or any(skill not in known for skill in supporting):
            errors.append(f"prediction {case_id}: supporting must contain known skills")
    return sorted(set(errors))


def evaluate_predictions(cases: Sequence[Mapping[str, Any]], predictions: Mapping[str, Any]) -> Dict[str, Any]:
    """Score primary accuracy, forbidden selection, and supporting precision."""

    scored = [case for case in cases if case.get("id") in predictions]
    if not scored:
        return {
            "cases_total": len(cases),
            "cases_scored": 0,
            "missing_predictions": len(cases),
            "primary_accuracy": None,
            "forbidden_trigger_rate": None,
            "supporting_precision": None,
        }

    primary_hits = 0
    forbidden_hits = 0
    supporting_total = 0
    supporting_allowed = 0
    for case in scored:
        prediction = predictions[case["id"]]
        primary = prediction.get("primary")
        supporting = prediction.get("supporting", [])
        if primary == case["expected_primary"]:
            primary_hits += 1
        if primary in case["forbidden"] or set(supporting) & set(case["forbidden"]):
            forbidden_hits += 1
        supporting_total += len(supporting)
        supporting_allowed += sum(skill in case["allowed_supporting"] for skill in supporting)

    return {
        "cases_total": len(cases),
        "cases_scored": len(scored),
        "missing_predictions": len(cases) - len(scored),
        "primary_accuracy": primary_hits / len(scored),
        "forbidden_trigger_rate": forbidden_hits / len(scored),
        "supporting_precision": (
            supporting_allowed / supporting_total if supporting_total else 1.0
        ),
    }


def build_report(cases: Sequence[Mapping[str, Any]], predictions: Mapping[str, Any]) -> Dict[str, Any]:
    """Return the versioned evaluation report."""

    return {"version": REPORT_VERSION, **evaluate_predictions(cases, predictions)}


def _is_number(value: Any) -> bool:
    return isinstance(value, (int, float)) and not isinstance(value, bool)


def validate_report(report: Any, label: str = "report") -> List[str]:
    """Validate report or baseline schema."""

    if not isinstance(report, Mapping):
        return [f"{label} file must be an object with version {REPORT_VERSION}"]

    errors: List[str] = []
    if report.get("version") != REPORT_VERSION:
        errors.append(f"{label} file must declare version {REPORT_VERSION}")

    for field in ("cases_total", "cases_scored", "missing_predictions"):
        value = report.get(field)
        if not isinstance(value, int) or isinstance(value, bool) or value < 0:
            errors.append(f"{label} field {field} must be a non-negative integer")

    cases_total = report.get("cases_total")
    cases_scored = report.get("cases_scored")
    missing_predictions = report.get("missing_predictions")
    if (
        isinstance(cases_total, int)
        and isinstance(cases_scored, int)
        and isinstance(missing_predictions, int)
        and cases_scored + missing_predictions != cases_total
    ):
        errors.append(f"{label} fields cases_scored + missing_predictions must equal cases_total")

    for field in ("primary_accuracy", "forbidden_trigger_rate", "supporting_precision"):
        value = report.get(field)
        if value is None:
            continue
        if not _is_number(value) or not 0.0 <= float(value) <= 1.0:
            errors.append(f"{label} field {field} must be null or a number between 0.0 and 1.0")

    if cases_scored == 0:
        for field in ("primary_accuracy", "forbidden_trigger_rate", "supporting_precision"):
            if report.get(field) is not None:
                errors.append(f"{label} field {field} must be null when cases_scored is 0")
    elif isinstance(cases_scored, int) and cases_scored > 0:
        for field in ("primary_accuracy", "forbidden_trigger_rate", "supporting_precision"):
            if report.get(field) is None:
                errors.append(f"{label} field {field} must be numeric when cases_scored is greater than 0")

    return sorted(set(errors))


def compare_reports(report: Mapping[str, Any], baseline: Mapping[str, Any]) -> List[str]:
    """Return regression failures relative to the committed baseline."""

    failures: List[str] = []
    if report["cases_total"] != baseline["cases_total"]:
        failures.append(
            f"cases_total mismatch: report={report['cases_total']} baseline={baseline['cases_total']}"
        )
        return failures

    primary_accuracy = report["primary_accuracy"]
    baseline_primary = baseline["primary_accuracy"]
    if primary_accuracy is not None and baseline_primary is not None:
        drop = baseline_primary - primary_accuracy
        if drop > PRIMARY_ACCURACY_DROP_THRESHOLD:
            failures.append(
                "primary_accuracy regressed "
                f"by {drop:.6f} (threshold {PRIMARY_ACCURACY_DROP_THRESHOLD:.2f})"
            )

    forbidden_rate = report["forbidden_trigger_rate"]
    baseline_forbidden = baseline["forbidden_trigger_rate"]
    if forbidden_rate is not None and baseline_forbidden is not None:
        rise = forbidden_rate - baseline_forbidden
        if rise > FORBIDDEN_TRIGGER_RISE_THRESHOLD:
            failures.append(
                "forbidden_trigger_rate regressed "
                f"by {rise:.6f} (threshold {FORBIDDEN_TRIGGER_RISE_THRESHOLD:.2f})"
            )

    baseline_complete = baseline["cases_scored"] == baseline["cases_total"] and baseline["missing_predictions"] == 0
    if baseline_complete:
        supporting_precision = report["supporting_precision"]
        baseline_supporting = baseline["supporting_precision"]
        if supporting_precision is not None and baseline_supporting is not None:
            drop = baseline_supporting - supporting_precision
            if drop > SUPPORTING_PRECISION_DROP_THRESHOLD:
                failures.append(
                    "supporting_precision regressed "
                    f"by {drop:.6f} (threshold {SUPPORTING_PRECISION_DROP_THRESHOLD:.2f})"
                )

    return failures


def _load_json_object(path: Path, label: str) -> Mapping[str, Any]:
    payload = json.loads(path.read_text(encoding="utf-8"))
    if not isinstance(payload, dict):
        raise ValueError(f"{label} file must be an object keyed by case id" if label == "predictions" else f"{label} file must be an object with version {REPORT_VERSION}")
    return payload


def _known_skills(root: Path) -> List[str]:
    return sorted(path.parent.name for path in (root / "skills").glob("*/SKILL.md"))


def main(argv: Sequence[str] | None = None) -> int:
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--fixtures", required=True, type=Path)
    parser.add_argument("--predictions", type=Path)
    parser.add_argument("--report", type=Path)
    parser.add_argument("--baseline", type=Path)
    parser.add_argument("--validate-only", action="store_true")
    args = parser.parse_args(argv)

    root = Path(__file__).resolve().parents[1]
    try:
        cases = load_cases(args.fixtures)
    except (OSError, ValueError, json.JSONDecodeError) as error:
        print(f"ERROR: {error}")
        return 1

    known_skills = _known_skills(root)
    errors = validate_cases(cases, known_skills)
    if errors:
        for error in errors:
            print(f"ERROR: {error}")
        return 1

    if args.validate_only or args.predictions is None:
        print(f"OK: {len(cases)} routing cases validated")
        return 0

    try:
        predictions = _load_json_object(args.predictions, "predictions")
    except (OSError, ValueError, json.JSONDecodeError) as error:
        print(f"ERROR: {error}")
        return 1
    prediction_errors = validate_predictions(cases, predictions, known_skills)
    if prediction_errors:
        for error in prediction_errors:
            print(f"ERROR: {error}")
        return 1

    report = build_report(cases, predictions)
    report_json = json.dumps(report, indent=2, sort_keys=True)

    if args.report is not None:
        try:
            args.report.write_text(report_json, encoding="utf-8")
        except OSError as error:
            print(f"ERROR: {error}")
            return 1

    if args.baseline is not None:
        try:
            baseline = _load_json_object(args.baseline, "baseline")
        except (OSError, ValueError, json.JSONDecodeError) as error:
            print(f"ERROR: {error}")
            return 1
        baseline_errors = validate_report(baseline, "baseline")
        if baseline_errors:
            for error in baseline_errors:
                print(f"ERROR: {error}")
            return 1
        failures = compare_reports(report, baseline)
        if failures:
            print(report_json)
            for failure in failures:
                print(f"ERROR: {failure}")
            return 1

    print(report_json)
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
