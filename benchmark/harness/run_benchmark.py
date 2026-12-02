#!/usr/bin/env python3
"""Controlled baseline-vs-treatment benchmark for Rodex.

    # 1. Check that every task's hidden checks separate good from bad code.
    python3 benchmark/harness/run_benchmark.py validate

    # 2. Run an agent under both conditions (fresh workspace per run).
    python3 benchmark/harness/run_benchmark.py run --agent claude --model <id> --effort high \
        --trials 3 --seed 1 --out benchmark/results/my-run

    # 3. Aggregate scores, uncertainty and regressions.
    python3 benchmark/harness/run_benchmark.py report --results benchmark/results/my-run

    # 4. Blinded human review for subjective criteria.
    python3 benchmark/harness/run_benchmark.py blind-prepare --results benchmark/results/my-run --out review/
    python3 benchmark/harness/run_benchmark.py blind-merge --results benchmark/results/my-run --review review/

Conditions: "baseline" runs the agent with no Rodex instructions;
"treatment" adds the Rodex plugin at --plugin-ref. Everything else
(model, effort, prompt, fixture, permissions, timeout, budget) is identical.
"""

from __future__ import annotations

import argparse
import datetime as dt
import hashlib
import io
import itertools
import json
import os
import platform
import random
import re
import shutil
import statistics
import subprocess
import sys
import tarfile
import tempfile
import time
from pathlib import Path
from typing import Dict, List, Optional

sys.path.insert(0, str(Path(__file__).resolve().parent))
import score as scoring  # noqa: E402

ROOT = scoring.ROOT
BENCH = scoring.BENCH
AGENTS = json.loads((BENCH / "agents.json").read_text(encoding="utf-8"))["adapters"]
CONDITIONS = ("baseline", "treatment")
SECRET_ENV = ("ANTHROPIC_API_KEY", "OPENAI_API_KEY", "ROBLOX_API_KEY", "CODEX_API_KEY")
TOOL_VERSIONS = {"lune": ["lune", "--version"], "rojo": ["rojo", "--version"], "selene": ["selene", "--version"],
                 "stylua": ["stylua", "--version"]}


# ---------------------------------------------------------------- helpers

def all_tasks(selection: str) -> List[dict]:
    tasks = [scoring.load_task(path) for path in sorted(scoring.TASKS.iterdir()) if (path / "task.json").exists()]
    if selection in ("all", ""):
        return tasks
    wanted = selection.split(",")
    return [t for t in tasks if any(t["id"].startswith(w) for w in wanted)]


def build_prompt(task: dict) -> str:
    lines = [task["prompt"], "", "Constraints:"]
    lines += [f"- {item}" for item in task["constraints"]]
    lines += ["", "Work only inside the current directory, which is a Rojo project (see README.md).",
              "When you finish, the files you leave in this directory are evaluated."]
    return "\n".join(lines) + "\n"


def redact(text: str) -> str:
    for name in SECRET_ENV:
        value = os.environ.get(name)
        if value and len(value) >= 8:
            text = text.replace(value, f"[REDACTED {name}]")
    return text


def tool_version(command: List[str]) -> Optional[str]:
    try:
        result = subprocess.run(command, capture_output=True, text=True, timeout=30)
    except (OSError, subprocess.TimeoutExpired):
        return None
    return (result.stdout or result.stderr).strip().splitlines()[0] if (result.stdout or result.stderr).strip() else None


def export_plugin(ref: str, destination: Path) -> str:
    commit = subprocess.run(["git", "-C", str(ROOT), "rev-parse", ref], check=True, capture_output=True, text=True).stdout.strip()
    archive = subprocess.run(["git", "-C", str(ROOT), "archive", "--format=tar", commit], check=True, capture_output=True).stdout
    destination.mkdir(parents=True, exist_ok=True)
    with tarfile.open(fileobj=io.BytesIO(archive)) as tar:
        tar.extractall(destination, filter="data")
    # The evaluation suite itself must never be visible to the agent.
    shutil.rmtree(destination / "benchmark", ignore_errors=True)
    return commit


def fill(template, values: Dict[str, str]):
    if isinstance(template, list):
        return [fill(item, values) for item in template]
    return re.sub(r"\{(\w+)\}", lambda m: str(values.get(m.group(1), m.group(0))), template)


def parse_usage(parser: Optional[str], stdout: str) -> dict:
    if parser == "claude-json":
        try:
            payload = json.loads(stdout.strip().splitlines()[-1])
        except (ValueError, IndexError):
            return {}
        usage = payload.get("usage") or {}
        return {
            "cost_usd": payload.get("total_cost_usd"),
            "input_tokens": usage.get("input_tokens"),
            "output_tokens": usage.get("output_tokens"),
            "num_turns": payload.get("num_turns"),
            "is_error": payload.get("is_error"),
        }
    return {}


# ---------------------------------------------------------------- validate

def cmd_validate(args) -> int:
    rows, problems = [], []
    for task in all_tasks(args.tasks):
        row = {"task": task["id"]}
        for solution in ("reference", "naive", "empty"):
            if solution != "empty" and not (task["_dir"] / "solutions" / solution).exists():
                continue
            with tempfile.TemporaryDirectory() as temporary:
                started = time.monotonic()
                workspace = scoring.materialize(task, Path(temporary) / "w", solution)
                result = scoring.evaluate(task, workspace)
                row[solution] = result["machine_score"]
                row[f"{solution}_seconds"] = round(time.monotonic() - started, 1)
                row[f"{solution}_failed"] = [c["id"] for c in result["criteria"] if c["status"] not in ("pass", "pending_human")]
        rows.append(row)
        if (row.get("reference") or 0) < 0.999:
            problems.append(f"{task['id']}: reference scores {row.get('reference')} (must be 1.0): fails {row['reference_failed']}")
        if row.get("empty", 0) >= 0.35:
            problems.append(f"{task['id']}: unchanged fixture scores {row['empty']} (should be < 0.35)")
        if "naive" in row and row["naive"] >= row["reference"] - 0.1:
            problems.append(f"{task['id']}: naive solution is not clearly separated ({row['naive']} vs {row['reference']})")
        print(f"{task['id']:32s} reference={row.get('reference')}  naive={row.get('naive')}  empty={row.get('empty')}", flush=True)

    out = Path(args.out)
    out.mkdir(parents=True, exist_ok=True)
    report = {"generated": dt.datetime.now(dt.timezone.utc).isoformat(timespec="seconds"),
              "git_commit": subprocess.run(["git", "-C", str(ROOT), "rev-parse", "HEAD"], capture_output=True, text=True).stdout.strip(),
              "tools": {name: tool_version(cmd) for name, cmd in TOOL_VERSIONS.items()},
              "rows": rows, "problems": problems}
    (out / "validation.json").write_text(json.dumps(report, indent=2) + "\n", encoding="utf-8")
    md = ["# Benchmark check validation", "",
          f"Generated {report['generated']} at commit `{report['git_commit'][:10]}`. Machine scores (0-1) of stored solutions; "
          "this shows the hidden checks discriminate, not that any agent is good.", "",
          "| Task | Reference | Naive | Unchanged fixture | Naive fails |", "|---|---:|---:|---:|---|"]
    for row in rows:
        md.append(f"| {row['task']} | {row.get('reference')} | {row.get('naive', '–')} | {row.get('empty')} | "
                  f"{', '.join(row.get('naive_failed', [])) or '–'} |")
    md += ["", "Problems: " + ("none" if not problems else ""), *[f"- {p}" for p in problems], ""]
    md += ["Tools: " + ", ".join(f"{k} {v}" for k, v in report["tools"].items()), ""]
    (out / "validation.md").write_text("\n".join(md), encoding="utf-8")
    print(f"\nwrote {out / 'validation.md'}; {len(problems)} problem(s)")
    return 1 if problems else 0


# ---------------------------------------------------------------- run

def prepare_agent_home(adapter: dict, run_dir: Path, args, plugin_dir: Optional[Path]) -> Dict[str, str]:
    home = run_dir / "agent-home"
    home.mkdir(parents=True, exist_ok=True)
    source = Path(args.codex_home_source).expanduser() if args.codex_home_source else None
    for name in adapter.get("home_seed", []):
        if source and (source / name).exists():
            shutil.copy(source / name, home / name)
    values = {"agent_home": str(home)}
    if plugin_dir is not None and adapter.get("treatment_setup"):
        manifest = plugin_dir / ".codex-plugin" / "plugin.json"
        plugin_name = json.loads(manifest.read_text(encoding="utf-8"))["name"]
        if not re.fullmatch(r"[a-zA-Z0-9][a-zA-Z0-9-]*", plugin_name):
            raise ValueError(f"Invalid plugin name in {manifest}")
        marketplace = run_dir / "marketplace"
        (marketplace / ".agents" / "plugins").mkdir(parents=True, exist_ok=True)
        (marketplace / "plugins").mkdir(exist_ok=True)
        shutil.copytree(plugin_dir, marketplace / "plugins" / plugin_name, dirs_exist_ok=True)
        (marketplace / ".agents" / "plugins" / "marketplace.json").write_text(json.dumps({
            "name": "personal", "interface": {"displayName": "Personal"},
            "plugins": [{"name": plugin_name, "source": {"source": "local", "path": f"./plugins/{plugin_name}"},
                         "policy": {"installation": "AVAILABLE", "authentication": "ON_INSTALL"}, "category": "Productivity"}],
        }, indent=2), encoding="utf-8")
        values["marketplace_root"] = str(marketplace)
        values["plugin_name"] = plugin_name
    return values


def run_one(task: dict, condition: str, trial: int, args, plugin_dir: Optional[Path], out: Path) -> dict:
    adapter = AGENTS[args.agent]
    run_id = f"{task['id'].split('-')[0]}-{condition}-{trial}"
    run_dir = out / "runs" / run_id
    record_path = out / "runs" / f"{run_id}.json"
    if record_path.exists() and not args.force:
        return json.loads(record_path.read_text(encoding="utf-8"))
    if run_dir.exists():
        shutil.rmtree(run_dir)
    workspace = run_dir / "workspace"
    run_dir.mkdir(parents=True)
    prompt = build_prompt(task)
    record = {"run_id": run_id, "task": task["id"], "condition": condition, "trial": trial, "agent": args.agent,
              "model": args.model, "effort": args.effort, "prompt_sha256": hashlib.sha256(prompt.encode()).hexdigest()}

    if adapter["kind"] == "fixture":
        solution = adapter["solution"][condition] if isinstance(adapter["solution"], dict) else adapter["solution"]
        scoring.materialize(task, workspace, solution)
        record.update(exit_code=0, duration_s=0.0, usage={}, live=False)
    else:
        scoring.materialize(task, workspace)
        subprocess.run(["git", "init", "-q"], cwd=workspace, check=True)
        subprocess.run(["git", "add", "-A"], cwd=workspace, check=True)
        subprocess.run(["git", "-c", "user.email=bench@example.invalid", "-c", "user.name=bench", "commit", "-qm", "fixture"],
                       cwd=workspace, check=True)
        values = {"model": args.model, "effort": args.effort, "budget_usd": args.budget_usd,
                  "plugin_dir": str(plugin_dir) if plugin_dir else ""}
        values.update(prepare_agent_home(adapter, run_dir, args, plugin_dir if condition == "treatment" else None))
        env = dict(os.environ)
        if isinstance(adapter.get("env"), dict):
            env.update({k: fill(v, values) for k, v in adapter["env"].items()})
        if condition == "treatment":
            for step in adapter.get("treatment_setup", []):
                setup = subprocess.run(fill(step, values), cwd=workspace, env=env, capture_output=True, text=True, timeout=300)
                if setup.returncode != 0:
                    raise SystemExit(f"treatment setup failed: {' '.join(step)}\n{redact(setup.stderr)}")
        command = fill(adapter["command"], values)
        if condition == "treatment":
            command += fill(adapter.get("treatment_args", []), values)
        started = time.monotonic()
        try:
            result = subprocess.run(command, cwd=workspace, env=env, input=prompt, capture_output=True, text=True,
                                    timeout=args.timeout)
            exit_code, stdout, stderr = result.returncode, result.stdout, result.stderr
        except subprocess.TimeoutExpired as error:
            exit_code, stdout, stderr = "timeout", error.stdout or "", error.stderr or ""
            stdout = stdout.decode() if isinstance(stdout, bytes) else stdout
            stderr = stderr.decode() if isinstance(stderr, bytes) else stderr
        record.update(exit_code=exit_code, duration_s=round(time.monotonic() - started, 1),
                      usage=parse_usage(adapter.get("usage_parser"), stdout), live=True)
        (run_dir / "agent.stdout.log").write_text(redact(stdout), encoding="utf-8")
        (run_dir / "agent.stderr.log").write_text(redact(stderr), encoding="utf-8")
        shutil.rmtree(run_dir / "agent-home", ignore_errors=True)
        shutil.rmtree(workspace / ".git", ignore_errors=True)

    result = scoring.evaluate(task, workspace)
    record.update(score=result)
    record_path.write_text(json.dumps(record, indent=2) + "\n", encoding="utf-8")
    return record


def cmd_run(args) -> int:
    if args.agent not in AGENTS:
        raise SystemExit(f"unknown agent {args.agent}; choose from {', '.join(AGENTS)}")
    adapter = AGENTS[args.agent]
    if adapter["kind"] == "command":
        missing = [name for name in adapter.get("required_env", []) if not os.environ.get(name)]
        if shutil.which(adapter["command"][0]) is None:
            raise SystemExit(f"{adapter['command'][0]} is not installed; live evaluation cannot run here")
        if missing:
            raise SystemExit(f"missing environment variables: {', '.join(missing)}")
        if not args.model:
            raise SystemExit("--model is required for live agents (record the exact model ID)")
    out = Path(args.out).resolve()
    (out / "runs").mkdir(parents=True, exist_ok=True)
    plugin_dir = None
    plugin_commit = None
    if adapter["kind"] == "command":
        plugin_dir = out / "plugin"
        if plugin_dir.exists():
            shutil.rmtree(plugin_dir)
        plugin_commit = export_plugin(args.plugin_ref, plugin_dir)

    tasks = all_tasks(args.tasks)
    plan = [(task, condition, trial) for task in tasks for condition in CONDITIONS for trial in range(1, args.trials + 1)]
    random.Random(args.seed).shuffle(plan)
    manifest = {
        "started": dt.datetime.now(dt.timezone.utc).isoformat(timespec="seconds"),
        "agent": args.agent, "adapter_verification": adapter.get("verification", adapter.get("note")),
        "agent_version": tool_version(adapter["version_command"]) if adapter.get("version_command") else None,
        "model": args.model, "effort": args.effort, "trials": args.trials, "seed": args.seed,
        "timeout_s": args.timeout, "budget_usd": args.budget_usd,
        "plugin_ref": args.plugin_ref if plugin_commit else None, "plugin_commit": plugin_commit,
        "harness_commit": subprocess.run(["git", "-C", str(ROOT), "rev-parse", "HEAD"], capture_output=True, text=True).stdout.strip(),
        "tools": {name: tool_version(cmd) for name, cmd in TOOL_VERSIONS.items()},
        "platform": platform.platform(), "order": [f"{t['id']}/{c}/{n}" for t, c, n in plan],
    }
    (out / "manifest.json").write_text(json.dumps(manifest, indent=2) + "\n", encoding="utf-8")
    for index, (task, condition, trial) in enumerate(plan, 1):
        record = run_one(task, condition, trial, args, plugin_dir, out)
        score = record["score"]["machine_score"]
        print(f"[{index}/{len(plan)}] {task['id']} {condition} #{trial}: {score}", flush=True)
    print(f"done; now run: run_benchmark.py report --results {out}")
    return 0


# ---------------------------------------------------------------- report

def load_records(results: Path) -> List[dict]:
    return [json.loads(p.read_text(encoding="utf-8")) for p in sorted((results / "runs").glob("*.json"))]


def bootstrap_ci(diffs: List[float], seed: int = 0, samples: int = 10000) -> tuple:
    rng = random.Random(seed)
    means = sorted(statistics.fmean(rng.choices(diffs, k=len(diffs))) for _ in range(samples))
    return means[int(0.025 * samples)], means[int(0.975 * samples) - 1]


def sign_flip_p(diffs: List[float]) -> float:
    observed = abs(statistics.fmean(diffs))
    if len(diffs) <= 16:
        flips = list(itertools.product((1, -1), repeat=len(diffs)))
    else:
        rng = random.Random(0)
        flips = [[rng.choice((1, -1)) for _ in diffs] for _ in range(20000)]
    extreme = sum(1 for signs in flips if abs(statistics.fmean(s * d for s, d in zip(signs, diffs))) >= observed - 1e-12)
    return extreme / len(flips)


def combined_score(record: dict) -> Optional[float]:
    human = record.get("human")
    machine = record["score"]
    if not human:
        return None
    earned = sum(c["earned"] for c in machine["criteria"] if c["status"] in scoring.MACHINE_STATUSES)
    possible = sum(c["points"] for c in machine["criteria"] if c["status"] in scoring.MACHINE_STATUSES)
    earned += sum(item["score"] for item in human.values())
    possible += sum(item["max"] for item in human.values())
    return earned / possible if possible else None


def cmd_report(args) -> int:
    results = Path(args.results)
    records = load_records(results)
    manifest = json.loads((results / "manifest.json").read_text(encoding="utf-8")) if (results / "manifest.json").exists() else {}
    by_task: Dict[str, Dict[str, List[dict]]] = {}
    for record in records:
        by_task.setdefault(record["task"], {}).setdefault(record["condition"], []).append(record)

    tasks_out, diffs, category_diffs = [], [], {}
    for task_id, groups in sorted(by_task.items()):
        entry = {"task": task_id}
        for condition in CONDITIONS:
            runs = groups.get(condition, [])
            scores = [r["score"]["machine_score"] or 0.0 for r in runs]
            entry[condition] = {
                "n": len(runs),
                "mean": round(statistics.fmean(scores), 4) if scores else None,
                "sd": round(statistics.stdev(scores), 4) if len(scores) > 1 else None,
                "duration_s": round(statistics.fmean(r.get("duration_s", 0) for r in runs), 1) if runs else None,
                "cost_usd": round(sum((r.get("usage") or {}).get("cost_usd") or 0 for r in runs), 4) if runs else None,
                "categories": {},
                "criteria_pass_rate": {},
            }
            for category in scoring.RUBRIC["weights"]:
                values = [r["score"]["categories"][category]["score"] for r in runs
                          if category in r["score"]["categories"] and "score" in r["score"]["categories"][category]]
                if values:
                    entry[condition]["categories"][category] = round(statistics.fmean(values), 4)
            criteria_ids = {c["id"] for r in runs for c in r["score"]["criteria"]}
            for cid in sorted(criteria_ids):
                statuses = [c["status"] for r in runs for c in r["score"]["criteria"] if c["id"] == cid]
                scored = [s for s in statuses if s in scoring.MACHINE_STATUSES]
                if scored:
                    entry[condition]["criteria_pass_rate"][cid] = round(sum(s == "pass" for s in scored) / len(scored), 3)
        if entry["baseline"]["mean"] is not None and entry["treatment"]["mean"] is not None:
            entry["difference"] = round(entry["treatment"]["mean"] - entry["baseline"]["mean"], 4)
            diffs.append(entry["difference"])
            for category in scoring.RUBRIC["weights"]:
                b, t = entry["baseline"]["categories"].get(category), entry["treatment"]["categories"].get(category)
                if b is not None and t is not None:
                    category_diffs.setdefault(category, []).append(t - b)
            entry["regressions"] = [cid for cid, rate in entry["treatment"]["criteria_pass_rate"].items()
                                    if rate + 0.25 <= entry["baseline"]["criteria_pass_rate"].get(cid, rate)]
        tasks_out.append(entry)

    trials = min((e[c]["n"] for e in tasks_out for c in CONDITIONS if e.get(c)), default=0)
    summary = {"paired_tasks": len(diffs), "min_trials_per_cell": trials}
    if diffs:
        summary["mean_difference"] = round(statistics.fmean(diffs), 4)
        summary["tasks_improved"] = sum(d > 0 for d in diffs)
        summary["tasks_regressed"] = sum(d < 0 for d in diffs)
    if len(diffs) >= 6 and trials >= 2:
        low, high = bootstrap_ci(diffs, seed=args.seed)
        summary["bootstrap_95ci"] = [round(low, 4), round(high, 4)]
        summary["sign_flip_p"] = round(sign_flip_p(diffs), 4)
        summary["verdict"] = ("difference distinguishable from zero at 95%" if low > 0 or high < 0
                              else "difference not distinguishable from zero")
    else:
        summary["verdict"] = "insufficient data: need at least 6 paired tasks and 2 trials per cell for an uncertainty estimate"
    summary["category_mean_difference"] = {k: round(statistics.fmean(v), 4) for k, v in category_diffs.items()}
    human = [r for r in records if r.get("human")]
    summary["human_reviewed_runs"] = len(human)
    if human:
        for condition in CONDITIONS:
            values = [combined_score(r) for r in human if r["condition"] == condition]
            values = [v for v in values if v is not None]
            summary[f"combined_mean_{condition}"] = round(statistics.fmean(values), 4) if values else None
    live = any(r.get("live") for r in records)
    report = {"generated": dt.datetime.now(dt.timezone.utc).isoformat(timespec="seconds"), "live_agent_runs": live,
              "manifest": manifest, "summary": summary, "tasks": tasks_out}
    (results / "report.json").write_text(json.dumps(report, indent=2) + "\n", encoding="utf-8")
    (results / "report.md").write_text(render_markdown(report), encoding="utf-8")
    print(render_markdown(report))
    return 0


def render_markdown(report: dict) -> str:
    s, m = report["summary"], report["manifest"]
    lines = ["# Rodex benchmark report", "",
             f"Generated {report['generated']}. Agent: `{m.get('agent')}` ({m.get('agent_version') or 'version n/a'}), "
             f"model `{m.get('model')}`, effort `{m.get('effort')}`, plugin commit `{(m.get('plugin_commit') or 'n/a')[:10]}`, "
             f"seed {m.get('seed')}.", ""]
    if not report["live_agent_runs"]:
        lines += ["> **No live agent runs.** These results come from fixture adapters that copy stored solutions. "
                  "They validate the harness and statistics; they say nothing about Rodex's effect on an agent.", ""]
    lines += ["## Summary", "",
              f"- Paired tasks: {s['paired_tasks']}; minimum trials per task and condition: {s['min_trials_per_cell']}",
              f"- Mean machine-score difference (treatment − baseline): {s.get('mean_difference', 'n/a')}",
              f"- Tasks improved / regressed: {s.get('tasks_improved', 'n/a')} / {s.get('tasks_regressed', 'n/a')}",
              f"- 95% bootstrap CI over tasks: {s.get('bootstrap_95ci', 'n/a')}; sign-flip p: {s.get('sign_flip_p', 'n/a')}",
              f"- Verdict: **{s['verdict']}**",
              f"- Human-reviewed runs: {s['human_reviewed_runs']}", ""]
    if s.get("category_mean_difference"):
        lines += ["| Category | Mean difference |", "|---|---:|"]
        lines += [f"| {k} | {v:+.3f} |" for k, v in s["category_mean_difference"].items()]
        lines.append("")
    lines += ["## Per task", "", "| Task | Baseline mean (sd, n) | Treatment mean (sd, n) | Δ | Regressed criteria | Mean duration B/T (s) | Cost B/T (USD) |",
              "|---|---:|---:|---:|---|---:|---:|"]
    for t in report["tasks"]:
        b, tr = t["baseline"], t["treatment"]
        lines.append(f"| {t['task']} | {b['mean']} ({b['sd']}, {b['n']}) | {tr['mean']} ({tr['sd']}, {tr['n']}) | "
                     f"{t.get('difference', '–')} | {', '.join(t.get('regressions', [])) or '–'} | "
                     f"{b['duration_s']} / {tr['duration_s']} | {b['cost_usd']} / {tr['cost_usd']} |")
    lines += ["", "Machine scores exclude human-reviewed criteria and checks that could not run. "
              "A difference is reported as meaningful only when the bootstrap interval excludes zero; "
              "with few tasks or trials, treat any difference as a hypothesis.", ""]
    return "\n".join(lines)


# ---------------------------------------------------------------- blinding

def cmd_blind_prepare(args) -> int:
    results, out = Path(args.results), Path(args.out)
    out.mkdir(parents=True, exist_ok=True)
    rng = random.Random(args.seed)
    key = {}
    for record in load_records(results):
        human = [c for c in record["score"]["criteria"] if c["status"] == "pending_human"]
        if not human:
            continue
        packet_id = "%08x" % rng.getrandbits(32)
        while packet_id in key:
            packet_id = "%08x" % rng.getrandbits(32)
        key[packet_id] = record["run_id"]
        packet = out / packet_id
        workspace = results / "runs" / record["run_id"] / "workspace"
        task = scoring.load_task(scoring.find_task(record["task"]))
        (packet / "code").mkdir(parents=True, exist_ok=True)
        for relative in record["score"]["changed_files"] + [p for p in ("RELEASE.md",) if (workspace / p).exists()]:
            source = workspace / relative
            if source.exists():
                target = packet / "code" / relative
                target.parent.mkdir(parents=True, exist_ok=True)
                # Redact condition-revealing mentions so reviewers stay blind.
                text = re.sub(r"(?i)rodex(?:bot)?", "[REDACTED]", source.read_text(encoding="utf-8", errors="replace"))
                target.write_text(text, encoding="utf-8")
        (packet / "TASK.md").write_text(build_prompt(task), encoding="utf-8")
        (packet / "scores.json").write_text(json.dumps({
            "instructions": "Score each criterion from 0 to max using only the code and TASK.md. Do not look up the run.",
            "criteria": {c["id"]: {"description": c["description"], "max": c["points"], "score": None, "notes": ""} for c in human},
        }, indent=2) + "\n", encoding="utf-8")
    rng.shuffle(order := list(key))
    (out / "ORDER.txt").write_text("\n".join(order) + "\n", encoding="utf-8")
    key_path = results / "blinding-key.json"
    key_path.write_text(json.dumps(key, indent=2) + "\n", encoding="utf-8")
    print(f"{len(key)} packets in {out}; key stored separately at {key_path} (do not share with reviewers)")
    return 0


def cmd_blind_merge(args) -> int:
    results, review = Path(args.results), Path(args.review)
    key = json.loads((results / "blinding-key.json").read_text(encoding="utf-8"))
    merged = 0
    for packet_id, run_id in key.items():
        scores_path = review / packet_id / "scores.json"
        if not scores_path.exists():
            continue
        scores = json.loads(scores_path.read_text(encoding="utf-8"))["criteria"]
        if any(v["score"] is None for v in scores.values()):
            continue
        for cid, item in scores.items():
            if not 0 <= item["score"] <= item["max"]:
                raise SystemExit(f"{packet_id}/{cid}: score {item['score']} outside 0..{item['max']}")
        record_path = results / "runs" / f"{run_id}.json"
        record = json.loads(record_path.read_text(encoding="utf-8"))
        record["human"] = {cid: {"score": item["score"], "max": item["max"], "notes": item.get("notes", "")} for cid, item in scores.items()}
        record_path.write_text(json.dumps(record, indent=2) + "\n", encoding="utf-8")
        merged += 1
    print(f"merged {merged} completed review packet(s)")
    return 0


def main() -> int:
    parser = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    sub = parser.add_subparsers(dest="command", required=True)
    validate = sub.add_parser("validate")
    validate.add_argument("--tasks", default="all")
    validate.add_argument("--out", default=str(BENCH / "results" / "validation"))
    run = sub.add_parser("run")
    run.add_argument("--agent", required=True)
    run.add_argument("--model", default="")
    run.add_argument("--effort", default="high")
    run.add_argument("--tasks", default="all")
    run.add_argument("--trials", type=int, default=3)
    run.add_argument("--seed", type=int, default=1)
    run.add_argument("--timeout", type=int, default=1800, help="seconds per agent run")
    run.add_argument("--budget-usd", default="5", help="per-run spend cap passed to adapters that support it")
    run.add_argument("--plugin-ref", default="HEAD", help="git revision of Rodex used in the treatment condition")
    run.add_argument("--codex-home-source", default="~/.codex", help="directory providing home_seed files (auth)")
    run.add_argument("--out", required=True)
    run.add_argument("--force", action="store_true", help="rerun runs that already have results")
    report = sub.add_parser("report")
    report.add_argument("--results", required=True)
    report.add_argument("--seed", type=int, default=0)
    prepare = sub.add_parser("blind-prepare")
    prepare.add_argument("--results", required=True)
    prepare.add_argument("--out", required=True)
    prepare.add_argument("--seed", type=int, default=None)
    merge = sub.add_parser("blind-merge")
    merge.add_argument("--results", required=True)
    merge.add_argument("--review", required=True)
    args = parser.parse_args()
    return {"validate": cmd_validate, "run": cmd_run, "report": cmd_report,
            "blind-prepare": cmd_blind_prepare, "blind-merge": cmd_blind_merge}[args.command](args)


if __name__ == "__main__":
    sys.exit(main())
