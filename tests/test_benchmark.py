"""Offline tests for the benchmark runner: prompts, statistics, reports, blinding."""

import json
import os
import sys
import tempfile
import unittest
from argparse import Namespace
from pathlib import Path

ROOT = Path(__file__).resolve().parents[1]
sys.path.insert(0, str(ROOT / "benchmark" / "harness"))

import routing  # noqa: E402
import run_benchmark as rb  # noqa: E402
import score  # noqa: E402


def fake_record(task, condition, trial, value, changed=None, human=None):
    criteria = [
        {"id": "C1", "category": "functional", "points": 2, "status": "pass" if value >= 0.5 else "fail",
         "earned": 2 if value >= 0.5 else 0, "description": "works"},
        {"id": "H1", "category": "maintainability", "points": 2, "status": "pending_human", "earned": 0,
         "description": "readable"},
    ]
    record = {
        "run_id": f"{task[:3]}-{condition}-{trial}", "task": task, "condition": condition, "trial": trial,
        "duration_s": 1.0, "usage": {"cost_usd": 0.1}, "live": False,
        "score": {"machine_score": value, "categories": {"functional": {"score": value, "earned": 0, "possible": 2}},
                  "criteria": criteria, "changed_files": changed or []},
    }
    if human:
        record["human"] = human
    return record


def write_results(directory, records):
    runs = Path(directory) / "runs"
    runs.mkdir(parents=True, exist_ok=True)
    for record in records:
        (runs / f"{record['run_id']}.json").write_text(json.dumps(record))


class PromptTests(unittest.TestCase):
    def test_prompt_is_condition_independent_and_neutral(self):
        for task in rb.all_tasks("all"):
            prompt = rb.build_prompt(task)
            self.assertNotIn("rodex", prompt.lower(), task["id"])
            self.assertIn(task["constraints"][0], prompt)

    def test_every_task_has_valid_criteria(self):
        categories = set(score.RUBRIC["weights"])
        for task in rb.all_tasks("all"):
            ids = [c["id"] for c in task["criteria"]]
            self.assertEqual(len(ids), len(set(ids)), task["id"])
            for criterion in task["criteria"]:
                self.assertIn(criterion["category"], categories)
                self.assertIn(criterion["method"], score.RUBRIC["methods"])
                for gate in criterion.get("gate", []):
                    self.assertIn(gate, ids)

    def test_redaction_removes_secret_values(self):
        os.environ["ANTHROPIC_API_KEY"] = "sk-test-1234567890"
        try:
            self.assertNotIn("sk-test-1234567890", rb.redact("key=sk-test-1234567890"))
        finally:
            del os.environ["ANTHROPIC_API_KEY"]

    def test_exported_plugin_never_contains_the_benchmark(self):
        with tempfile.TemporaryDirectory() as temporary:
            rb.export_plugin("HEAD", Path(temporary) / "plugin")
            self.assertFalse((Path(temporary) / "plugin" / "benchmark").exists())
            self.assertTrue((Path(temporary) / "plugin" / "skills").exists())


class RevisionTests(unittest.TestCase):
    def test_codex_setup_installs_the_exported_plugin(self):
        for name in ("rodex", "rodexbot"):
            with self.subTest(name=name), tempfile.TemporaryDirectory() as temporary:
                base = Path(temporary)
                manifest = base / "export" / ".codex-plugin" / "plugin.json"
                manifest.parent.mkdir(parents=True)
                manifest.write_text(json.dumps({"name": name}))
                adapter = rb.AGENTS["codex"]
                values = rb.prepare_agent_home(adapter, base / "run", Namespace(codex_home_source=None), base / "export")
                setup = rb.fill(adapter["treatment_setup"], values)
                self.assertEqual(setup[-1], ["codex", "plugin", "add", f"{name}@personal"])
                marketplace = Path(setup[0][-1])
                entry, = json.loads((marketplace / ".agents/plugins/marketplace.json").read_text())["plugins"]
                self.assertEqual(entry["name"], name)
                installed = marketplace / entry["source"]["path"] / ".codex-plugin/plugin.json"
                self.assertEqual(manifest.read_bytes(), installed.read_bytes())

    def test_historical_routing_roles_match_current_gold(self):
        case = {"kind": "positive", "primary": ["rodex"], "allowed": ["rodex-qa"], "forbidden": ["rodex-ui"]}
        for name in ("rodex", "rodexbot"):
            with self.subTest(name=name):
                hit = routing.judge(case, [name, f"{name}-qa"])
                self.assertTrue(hit["correct"])
                self.assertEqual(hit["extra"], 0)
                miss = routing.judge(case, [name, f"{name}-ui"])
                self.assertTrue(miss["forbidden"])
                self.assertFalse(miss["correct"])

    def test_external_replies_are_scored_against_the_gold_cases(self):
        cases = json.loads(routing.CASES.read_text(encoding="utf-8"))["cases"]
        first = next(case for case in cases if case["kind"] == "positive")
        second = next(case for case in cases if case["kind"] == "positive" and case["id"] != first["id"])
        with tempfile.TemporaryDirectory() as tmp:
            prompts = Path(tmp) / "prompts.json"
            routing.cmd_prompts(Namespace(ref=["HEAD"], out=str(prompts)))
            entries = json.loads(prompts.read_text(encoding="utf-8"))["prompts"]
            self.assertEqual(len(entries), len(cases))
            self.assertIn(first["prompt"], entries[0]["prompt"] + "".join(e["prompt"] for e in entries))
            replies = Path(tmp) / "replies.json"
            replies.write_text(json.dumps({"replies": [
                {"ref": "HEAD", "id": first["id"], "loaded": first["primary"] + ["not-a-skill"]},
                {"ref": "HEAD", "id": second["id"], "loaded": second["forbidden"][:1]},
            ]}), encoding="utf-8")
            out = Path(tmp) / "report.json"
            routing.cmd_score(Namespace(replies=str(replies), label="test", out=str(out)))
            report = json.loads(out.read_text(encoding="utf-8"))["refs"]["HEAD"]
            self.assertEqual(report["summary"]["correct_rate"], 0.5)
            self.assertEqual(report["results"][0]["loaded"], first["primary"])
            self.assertEqual(len(report["missing_cases"]), len(cases) - 2)


class StatisticsTests(unittest.TestCase):
    def test_consistent_improvement_is_detected(self):
        diffs = [0.2, 0.3, 0.25, 0.1, 0.4, 0.35, 0.2, 0.15]
        low, high = rb.bootstrap_ci(diffs)
        self.assertGreater(low, 0)
        self.assertLess(rb.sign_flip_p(diffs), 0.05)

    def test_no_difference_is_not_significant(self):
        self.assertEqual(rb.sign_flip_p([0.0] * 8), 1.0)
        low, high = rb.bootstrap_ci([0.1, -0.1, 0.05, -0.05, 0.0, 0.02, -0.02, 0.0])
        self.assertLess(low, 0)
        self.assertGreater(high, 0)

    def test_report_refuses_uncertainty_with_too_little_data(self):
        with tempfile.TemporaryDirectory() as temporary:
            records = [fake_record("T01-x", c, 1, 0.5 if c == "baseline" else 0.9) for c in rb.CONDITIONS]
            write_results(temporary, records)
            rb.cmd_report(Namespace(results=temporary, seed=0))
            report = json.loads((Path(temporary) / "report.json").read_text())
            self.assertIn("insufficient data", report["summary"]["verdict"])
            self.assertNotIn("bootstrap_95ci", report["summary"])
            self.assertIn("No live agent runs", (Path(temporary) / "report.md").read_text())

    def test_report_flags_criterion_regressions(self):
        with tempfile.TemporaryDirectory() as temporary:
            records = []
            for trial in (1, 2):
                records.append(fake_record("T01-x", "baseline", trial, 0.9))
                records.append(fake_record("T01-x", "treatment", trial, 0.1))
            write_results(temporary, records)
            rb.cmd_report(Namespace(results=temporary, seed=0))
            report = json.loads((Path(temporary) / "report.json").read_text())
            self.assertEqual(report["tasks"][0]["regressions"], ["C1"])


class BlindingTests(unittest.TestCase):
    def test_packets_hide_condition_and_merge_validates_scores(self):
        with tempfile.TemporaryDirectory() as temporary:
            results = Path(temporary) / "results"
            task = rb.all_tasks("T01")[0]
            records = [fake_record(task["id"], c, 1, 0.8, changed=["src/server/PlayerData.luau"]) for c in rb.CONDITIONS]
            write_results(results, records)
            for record in records:
                code = results / "runs" / record["run_id"] / "workspace" / "src" / "server"
                code.mkdir(parents=True)
                (code / "PlayerData.luau").write_text("-- Rodex, formerly Rodexbot\nreturn {}\n")
            review = Path(temporary) / "review"
            rb.cmd_blind_prepare(Namespace(results=str(results), out=str(review), seed=3))
            packets = [p for p in review.iterdir() if p.is_dir()]
            self.assertEqual(len(packets), 2)
            self.assertFalse((review / "blinding-key.json").exists())
            for packet in packets:
                text = (packet / "code" / "src" / "server" / "PlayerData.luau").read_text()
                self.assertIn("-- [REDACTED], formerly [REDACTED]", text)
                self.assertFalse(any(c in packet.name for c in ("baseline", "treatment")))
            first = packets[0] / "scores.json"
            data = json.loads(first.read_text())
            data["criteria"]["H1"]["score"] = 5
            first.write_text(json.dumps(data))
            with self.assertRaises(SystemExit):
                rb.cmd_blind_merge(Namespace(results=str(results), review=str(review)))
            data["criteria"]["H1"]["score"] = 2
            first.write_text(json.dumps(data))
            rb.cmd_blind_merge(Namespace(results=str(results), review=str(review)))
            merged = [json.loads(p.read_text()) for p in (results / "runs").glob("*.json")]
            self.assertEqual(sum(1 for r in merged if r.get("human")), 1)


class ScoringTests(unittest.TestCase):
    def test_comments_do_not_trigger_forbidden_patterns(self):
        source = "-- never call :SetAsync( here\n--[[ :SetAsync( ]]\nlocal x = store:UpdateAsync(k, f)\n"
        self.assertNotIn(":SetAsync(", score.strip_comments(source))

    def test_category_weights_are_renormalized_over_scored_categories(self):
        task = {"id": "T", "criteria": []}
        criteria = [
            {"id": "C1", "category": "functional", "points": 1, "status": "pass", "earned": 1},
            {"id": "C2", "category": "security", "points": 1, "status": "fail", "earned": 0},
            {"id": "C3", "category": "performance", "points": 1, "status": "not_run", "earned": 0},
        ]
        result = score.summarize(task, criteria, [], Path("."))
        self.assertAlmostEqual(result["machine_score"], 0.30 / (0.30 + 0.25), places=4)
        self.assertEqual(result["excluded"], ["C3"])


if __name__ == "__main__":
    unittest.main()
