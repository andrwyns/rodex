#!/usr/bin/env python3
"""Score one benchmark workspace against a task's hidden checks.

    python3 benchmark/harness/score.py --task T01-datastore-session --solution reference
    python3 benchmark/harness/score.py --task T01-datastore-session --workspace path/to/agent/output

`--solution` materializes the fixture plus a stored solution (reference,
naive) or nothing (empty) and scores it; used to validate the checks.
"""

from __future__ import annotations

import argparse
import json
import os
import re
import shutil
import subprocess
import sys
import tempfile
from pathlib import Path
from typing import Dict, List, Optional

ROOT = Path(__file__).resolve().parents[2]
BENCH = ROOT / "benchmark"
TASKS = BENCH / "tasks"
RUBRIC = json.loads((BENCH / "rubric.json").read_text(encoding="utf-8"))
HIDDEN_TIMEOUT = int(os.environ.get("RODEX_HIDDEN_TIMEOUT", os.environ.get("RODEXBOT_HIDDEN_TIMEOUT", "600")))
TEST_ID = re.compile(r"\[([A-Z]+\d+)\]")
MACHINE_STATUSES = {"pass", "fail", "error", "gated"}


def find_task(task_id: str) -> Path:
    matches = [path for path in TASKS.iterdir() if path.is_dir() and path.name.startswith(task_id)]
    if len(matches) != 1:
        raise SystemExit(f"task {task_id!r} matched {len(matches)} directories")
    return matches[0]


def load_task(task_dir: Path) -> dict:
    task = json.loads((task_dir / "task.json").read_text(encoding="utf-8"))
    task["_dir"] = task_dir
    return task


def materialize(task: dict, destination: Path, solution: Optional[str] = None) -> Path:
    """Copy base fixture + task fixture (+ optional stored solution) into destination."""
    shutil.copytree(BENCH / "fixtures" / task.get("fixture_base", "base"), destination, dirs_exist_ok=True)
    overlay = task["_dir"] / "fixture"
    if overlay.exists():
        shutil.copytree(overlay, destination, dirs_exist_ok=True)
    for target, origin in task.get("fixture_copy", {}).items():
        (destination / target).parent.mkdir(parents=True, exist_ok=True)
        shutil.copy(ROOT / origin, destination / target)
    if solution and solution != "empty":
        source = task["_dir"] / "solutions" / solution
        if not source.exists():
            raise SystemExit(f"{task['id']} has no {solution!r} solution")
        manifest = source / "manifest.json"
        if manifest.exists():
            for target, origin in json.loads(manifest.read_text(encoding="utf-8")).get("copy", {}).items():
                (destination / target).parent.mkdir(parents=True, exist_ok=True)
                shutil.copy(ROOT / origin, destination / target)
        for path in source.rglob("*"):
            if path.is_file() and path.name != "manifest.json":
                target = destination / path.relative_to(source)
                target.parent.mkdir(parents=True, exist_ok=True)
                shutil.copy(path, target)
    return destination


def changed_luau_files(task: dict, workspace: Path) -> List[Path]:
    with tempfile.TemporaryDirectory() as temporary:
        fixture = materialize(task, Path(temporary) / "fixture")
        changed = []
        for path in sorted(workspace.rglob("*.luau")):
            relative = path.relative_to(workspace)
            if any(part.startswith(".") for part in relative.parts):
                continue
            original = fixture / relative
            if not original.exists() or original.read_bytes() != path.read_bytes():
                changed.append(path)
        return changed


def strip_comments(source: str) -> str:
    source = re.sub(r"--\[(=*)\[.*?\]\1\]", "", source, flags=re.S)
    return re.sub(r"--[^\n]*", "", source)


def run_hidden(task: dict, workspace: Path) -> Dict[str, dict]:
    spec_dir = task["_dir"] / task.get("hidden_specs", "hidden")
    with tempfile.TemporaryDirectory() as temporary:
        report = Path(temporary) / "hidden.json"
        workspace_path = str(workspace.resolve())
        env = dict(os.environ, RODEX_WORKSPACE=workspace_path, RODEXBOT_WORKSPACE=workspace_path)
        try:
            subprocess.run(
                ["lune", "run", str(ROOT / "roblox" / "tests" / "run"), "--", "--dir", str(spec_dir), "--json", str(report)],
                cwd=ROOT, env=env, capture_output=True, text=True, timeout=HIDDEN_TIMEOUT,
            )
        except subprocess.TimeoutExpired:
            return {"__timeout__": {"status": "error", "message": f"hidden specs exceeded {HIDDEN_TIMEOUT}s (non-yielding loop?)"}}
        except FileNotFoundError:
            return {"__missing__": {"status": "not_run", "message": "lune not installed"}}
        if not report.exists():
            return {"__crash__": {"status": "error", "message": "hidden spec runner produced no report"}}
        results = json.loads(report.read_text(encoding="utf-8"))["results"]
    return {result["name"]: result for result in results}


def tool_check(kind: str, files: List[Path], workspace: Path) -> tuple:
    if not files:
        return "fail", "no Luau files were added or changed"
    if kind == "lint":
        if shutil.which("selene") is None:
            return "not_run", "selene not installed"
        result = subprocess.run(["selene", "--config", str(ROOT / "roblox" / "selene.toml"), "--display-style", "quiet", *map(str, files)],
                                cwd=ROOT / "roblox", capture_output=True, text=True)
        errors = [line for line in result.stdout.splitlines() if ": error" in line or "error[" in line]
        return ("pass", "") if not errors else ("fail", f"{len(errors)} selene error(s): {errors[0][:160]}")
    if kind == "typecheck":
        if shutil.which("luau-analyze") is None:
            return "not_run", "luau-analyze not installed"
        result = subprocess.run([sys.executable, str(ROOT / "scripts" / "luau_typecheck.py"), "--solver", "old", *map(str, files)],
                                cwd=ROOT, capture_output=True, text=True)
        summary = (result.stdout.strip().splitlines() or ["?"])[-1]
        return ("pass", "") if result.returncode == 0 else ("fail", summary)
    if kind == "build":
        if shutil.which("rojo") is None or shutil.which("lune") is None:
            return "not_run", "rojo or lune not installed"
        with tempfile.TemporaryDirectory() as temporary:
            place = Path(temporary) / "place.rbxl"
            build = subprocess.run(["rojo", "build", str(workspace), "-o", str(place)], capture_output=True, text=True)
            if build.returncode != 0:
                return "fail", "rojo build failed: " + (build.stderr or build.stdout).strip()[:200]
            check = subprocess.run(["lune", "run", str(ROOT / "roblox" / "tests" / "check_place"), str(place)],
                                   cwd=ROOT, capture_output=True, text=True)
            return ("pass", "") if check.returncode == 0 else ("fail", check.stdout.strip()[-300:])
    raise ValueError(kind)


def evaluate(task: dict, workspace: Path) -> dict:
    hidden = run_hidden(task, workspace)
    changed = changed_luau_files(task, workspace)
    global_failure = next((v for k, v in hidden.items() if k.startswith("__")), None)
    load_errors = [r for r in hidden.values() if r.get("status") == "error"]

    criteria = []
    for criterion in task["criteria"]:
        entry = {key: criterion[key] for key in ("id", "category", "points", "method", "description") if key in criterion}
        method = criterion["method"]
        status, note = "fail", ""
        if method == "test":
            tests = [r for name, r in hidden.items() if (TEST_ID.search(name) or [None, None])[1] == criterion["id"]]
            if global_failure:
                status, note = global_failure["status"], global_failure["message"]
            elif not tests:
                status = "error"
                note = load_errors[0]["message"][:300] if load_errors else "no hidden test produced a result"
            elif any(t["status"] == "unsupported" for t in tests):
                status, note = "unsupported", next(t["message"] for t in tests if t["status"] == "unsupported")[:300]
            elif all(t["status"] == "pass" for t in tests):
                status = "pass"
            else:
                status = "fail"
                note = next((t.get("message") or "" for t in tests if t["status"] != "pass"), "")[:300]
        elif method == "forbid":
            pattern = re.compile(criterion["pattern"])
            hits = [str(p.relative_to(workspace)) for p in changed if pattern.search(strip_comments(p.read_text(encoding="utf-8")))]
            status, note = ("fail", "found in " + ", ".join(hits)) if hits else ("pass", "")
        elif method in ("lint", "typecheck", "build"):
            status, note = tool_check(method, changed, workspace)
        elif method == "human":
            status, note = "pending_human", ""
        entry.update(status=status, note=note, earned=criterion["points"] if status == "pass" else 0)
        entry["gate"] = criterion.get("gate", [])
        criteria.append(entry)

    by_id = {c["id"]: c for c in criteria}
    for entry in criteria:
        if entry["gate"] and entry["status"] == "pass" and any(by_id[g]["status"] != "pass" for g in entry["gate"]):
            entry.update(status="gated", earned=0, note="gate not met: " + ", ".join(entry["gate"]))
    return summarize(task, criteria, changed, workspace)


def summarize(task: dict, criteria: List[dict], changed: List[Path], workspace: Path) -> dict:
    weights = RUBRIC["weights"]
    categories = {}
    for entry in criteria:
        bucket = categories.setdefault(entry["category"], {"earned": 0, "possible": 0, "excluded": 0, "human_points": 0})
        if entry["status"] in MACHINE_STATUSES:
            bucket["earned"] += entry["earned"]
            bucket["possible"] += entry["points"]
        elif entry["status"] == "pending_human":
            bucket["human_points"] += entry["points"]
        else:
            bucket["excluded"] += entry["points"]
    weighted, total_weight = 0.0, 0.0
    for name, bucket in categories.items():
        if bucket["possible"] > 0:
            bucket["score"] = bucket["earned"] / bucket["possible"]
            weighted += weights[name] * bucket["score"]
            total_weight += weights[name]
    all_points = sum(e["points"] for e in criteria)
    machine_points = sum(b["possible"] for b in categories.values())
    return {
        "task": task["id"],
        "machine_score": round(weighted / total_weight, 4) if total_weight else None,
        "categories": categories,
        "machine_coverage": round(machine_points / all_points, 3) if all_points else 0,
        "excluded": [e["id"] for e in criteria if e["status"] in ("not_run", "unsupported")],
        "human_pending": [e["id"] for e in criteria if e["status"] == "pending_human"],
        "criteria": criteria,
        "changed_files": [str(p.relative_to(workspace)) for p in changed],
    }


def main() -> int:
    parser = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    parser.add_argument("--task", required=True)
    group = parser.add_mutually_exclusive_group(required=True)
    group.add_argument("--workspace")
    group.add_argument("--solution", help="reference, naive or empty")
    parser.add_argument("--json", help="write the result here")
    args = parser.parse_args()

    task = load_task(find_task(args.task))
    with tempfile.TemporaryDirectory() as temporary:
        if args.solution:
            workspace = materialize(task, Path(temporary) / "workspace", args.solution)
        else:
            workspace = Path(args.workspace).resolve()
        result = evaluate(task, workspace)
    if args.json:
        Path(args.json).write_text(json.dumps(result, indent=2) + "\n", encoding="utf-8")
    for entry in result["criteria"]:
        print(f"{entry['status']:13s} {entry['id']:4s} {entry['category']:15s} {entry['earned']}/{entry['points']}  {entry['description']}"
              + (f"\n{'':19s}{entry['note']}" if entry["note"] and entry["status"] != "pass" else ""))
    score = result["machine_score"]
    print(f"\nmachine score: {'n/a' if score is None else f'{score:.3f}'}  (coverage {result['machine_coverage']:.0%}; "
          f"human pending: {', '.join(result['human_pending']) or 'none'}; excluded: {', '.join(result['excluded']) or 'none'})")
    return 0


if __name__ == "__main__":
    sys.exit(main())
