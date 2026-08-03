import json
import sys
from pathlib import Path
from tempfile import TemporaryDirectory
import unittest


ROOT = Path(__file__).resolve().parents[1]
sys.path.insert(0, str(ROOT / "scripts"))

from evaluate_routing import evaluate_predictions, load_cases, validate_cases


SKILLS = ["roblox-debugger", "roblox-performance", "roblox-docs"]


def write_json(payload):
    temporary = TemporaryDirectory()
    path = Path(temporary.name) / "cases.json"
    path.write_text(json.dumps(payload), encoding="utf-8")
    return temporary, path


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


if __name__ == "__main__":
    unittest.main()
