import contextlib
import io
import json
import sys
from pathlib import Path
from tempfile import TemporaryDirectory
import unittest


ROOT = Path(__file__).resolve().parents[1]
sys.path.insert(0, str(ROOT / "scripts"))

from evaluate_routing import evaluate_predictions, load_cases, main, validate_cases, validate_predictions


SKILLS = ["roblox-debugger", "roblox-performance", "roblox-docs"]
FIXTURES = ROOT / "tests" / "fixtures" / "routing_cases.json"


def write_json(payload):
    temporary = TemporaryDirectory()
    path = Path(temporary.name) / "cases.json"
    path.write_text(json.dumps(payload), encoding="utf-8")
    return temporary, path


def write_named_json(directory: Path, name: str, payload):
    path = directory / name
    path.write_text(json.dumps(payload), encoding="utf-8")
    return path


def load_real_cases():
    return load_cases(FIXTURES)


def perfect_predictions(cases):
    return {
        case["id"]: {"primary": case["expected_primary"], "supporting": []}
        for case in cases
    }


def known_skills():
    return sorted(path.parent.name for path in (ROOT / "skills").glob("*/SKILL.md"))


def safe_wrong_primary(case):
    for skill in known_skills():
        if skill != case["expected_primary"] and skill not in case["forbidden"]:
            return skill
    raise AssertionError(f"no safe wrong primary for {case['id']}")


def accuracy_regression_predictions(cases):
    predictions = perfect_predictions(cases)
    for case in cases[:5]:
        predictions[case["id"]] = {"primary": safe_wrong_primary(case), "supporting": []}
    return predictions


def run_main(*argv):
    stdout = io.StringIO()
    with contextlib.redirect_stdout(stdout):
        exit_code = main(list(argv))
    return exit_code, stdout.getvalue()


class RoutingEvaluationTests(unittest.TestCase):
    def test_valid_cases_load_and_validate(self):
        temporary, path = write_json(
            {
                "version": 1,
                "cases": [
                    {
                        "id": "debugger-positive",
                        "prompt": "Why does this RemoteEvent error at runtime?",
                        "expected_primary": "roblox-debugger",
                        "allowed_supporting": ["roblox-docs"],
                        "forbidden": ["roblox-performance"],
                        "tags": ["positive"],
                    },
                    {
                        "id": "performance-positive",
                        "prompt": "Profile a frame-rate drop on mobile.",
                        "expected_primary": "roblox-performance",
                        "allowed_supporting": ["roblox-docs"],
                        "forbidden": ["roblox-debugger"],
                        "tags": ["positive"],
                    },
                    {
                        "id": "docs-positive",
                        "prompt": "Find the current API signature for RemoteEvent.",
                        "expected_primary": "roblox-docs",
                        "allowed_supporting": [],
                        "forbidden": ["roblox-debugger"],
                        "tags": ["positive"],
                    },
                    {
                        "id": "debugger-boundary",
                        "prompt": "The profiler shows a frame-time spike.",
                        "expected_primary": "roblox-performance",
                        "allowed_supporting": [],
                        "forbidden": ["roblox-debugger"],
                        "tags": ["boundary"],
                    },
                    {
                        "id": "performance-boundary",
                        "prompt": "An error appears when the server starts.",
                        "expected_primary": "roblox-debugger",
                        "allowed_supporting": [],
                        "forbidden": ["roblox-performance"],
                        "tags": ["boundary"],
                    },
                    {
                        "id": "docs-boundary",
                        "prompt": "A runtime bug needs a reproduction.",
                        "expected_primary": "roblox-debugger",
                        "allowed_supporting": [],
                        "forbidden": ["roblox-docs"],
                        "tags": ["boundary"],
                    },
                ],
            }
        )
        self.addCleanup(temporary.cleanup)

        cases = load_cases(path)

        self.assertEqual(validate_cases(cases, SKILLS), [])

    def test_unknown_skill_and_duplicate_id_are_reported(self):
        temporary, path = write_json(
            {
                "version": 1,
                "cases": [
                    {
                        "id": "duplicate",
                        "prompt": "One",
                        "expected_primary": "roblox-unknown",
                        "allowed_supporting": [],
                        "forbidden": [],
                        "tags": ["positive"],
                    },
                    {
                        "id": "duplicate",
                        "prompt": "Two",
                        "expected_primary": "roblox-debugger",
                        "allowed_supporting": [],
                        "forbidden": [],
                        "tags": ["positive"],
                    },
                ],
            }
        )
        self.addCleanup(temporary.cleanup)

        errors = validate_cases(load_cases(path), SKILLS)

        self.assertTrue(any("duplicate case id" in error for error in errors))
        self.assertTrue(any("unknown skill" in error for error in errors))

    def test_coverage_requires_positive_and_boundary_case_per_skill(self):
        cases = [
            {
                "id": "debugger-positive",
                "prompt": "A runtime error.",
                "expected_primary": "roblox-debugger",
                "allowed_supporting": [],
                "forbidden": [],
                "tags": ["positive"],
            }
        ]

        errors = validate_cases(cases, SKILLS)

        self.assertTrue(any("roblox-performance" in error and "positive" in error for error in errors))
        self.assertTrue(any("roblox-debugger" in error and "boundary" in error for error in errors))

    def test_prediction_scores_accuracy_forbidden_and_supporting_precision(self):
        cases = [
            {
                "id": "one",
                "prompt": "One",
                "expected_primary": "roblox-debugger",
                "allowed_supporting": ["roblox-docs"],
                "forbidden": ["roblox-performance"],
                "tags": ["positive"],
            },
            {
                "id": "two",
                "prompt": "Two",
                "expected_primary": "roblox-performance",
                "allowed_supporting": [],
                "forbidden": ["roblox-debugger"],
                "tags": ["boundary"],
            },
        ]
        predictions = {
            "one": {"primary": "roblox-debugger", "supporting": ["roblox-docs"]},
            "two": {"primary": "roblox-debugger", "supporting": ["roblox-docs"]},
        }

        report = evaluate_predictions(cases, predictions)

        self.assertEqual(report["cases_scored"], 2)
        self.assertEqual(report["primary_accuracy"], 0.5)
        self.assertEqual(report["forbidden_trigger_rate"], 0.5)
        self.assertEqual(report["supporting_precision"], 0.5)

    def test_prediction_validation_rejects_missing_primary(self):
        cases = load_real_cases()

        errors = validate_predictions(
            cases,
            {
                cases[0]["id"]: {"supporting": []},
            },
            known_skills(),
        )

        self.assertTrue(any("unknown primary skill None" in error for error in errors))

    def test_cli_writes_report_file_with_versioned_metrics(self):
        cases = load_real_cases()
        expected_report = {
            "version": 1,
            **evaluate_predictions(cases, perfect_predictions(cases)),
        }

        with TemporaryDirectory() as directory_name:
            directory = Path(directory_name)
            predictions_path = write_named_json(directory, "predictions.json", perfect_predictions(cases))
            report_path = directory / "report.json"

            exit_code, stdout = run_main(
                "--fixtures",
                str(FIXTURES),
                "--predictions",
                str(predictions_path),
                "--report",
                str(report_path),
            )

            self.assertEqual(exit_code, 0)
            self.assertEqual(json.loads(report_path.read_text(encoding="utf-8")), expected_report)
            self.assertEqual(
                report_path.read_text(encoding="utf-8"),
                json.dumps(expected_report, indent=2, sort_keys=True),
            )
            self.assertIn('"version": 1', stdout)

    def test_cli_accepts_baseline_when_metrics_stay_within_threshold(self):
        cases = load_real_cases()
        baseline = {
            "version": 1,
            **evaluate_predictions(cases, perfect_predictions(cases)),
        }

        with TemporaryDirectory() as directory_name:
            directory = Path(directory_name)
            predictions_path = write_named_json(directory, "predictions.json", perfect_predictions(cases))
            baseline_path = write_named_json(directory, "baseline.json", baseline)

            exit_code, _ = run_main(
                "--fixtures",
                str(FIXTURES),
                "--predictions",
                str(predictions_path),
                "--baseline",
                str(baseline_path),
            )

            self.assertEqual(exit_code, 0)

    def test_cli_fails_when_primary_accuracy_drops_past_threshold(self):
        cases = load_real_cases()
        baseline = {
            "version": 1,
            **evaluate_predictions(cases, perfect_predictions(cases)),
        }

        with TemporaryDirectory() as directory_name:
            directory = Path(directory_name)
            predictions_path = write_named_json(
                directory,
                "predictions.json",
                accuracy_regression_predictions(cases),
            )
            baseline_path = write_named_json(directory, "baseline.json", baseline)

            exit_code, stdout = run_main(
                "--fixtures",
                str(FIXTURES),
                "--predictions",
                str(predictions_path),
                "--baseline",
                str(baseline_path),
            )

            self.assertEqual(exit_code, 1)
            self.assertIn("primary_accuracy", stdout)
            self.assertIn("0.05", stdout)

    def test_cli_rejects_malformed_baseline_file(self):
        cases = load_real_cases()

        with TemporaryDirectory() as directory_name:
            directory = Path(directory_name)
            predictions_path = write_named_json(directory, "predictions.json", perfect_predictions(cases))
            baseline_path = write_named_json(
                directory,
                "baseline.json",
                {
                    "version": 1,
                    "cases_total": 84,
                    "primary_accuracy": "bad",
                },
            )

            exit_code, stdout = run_main(
                "--fixtures",
                str(FIXTURES),
                "--predictions",
                str(predictions_path),
                "--baseline",
                str(baseline_path),
            )

            self.assertEqual(exit_code, 1)
            self.assertIn("baseline", stdout.lower())


if __name__ == "__main__":
    unittest.main()
