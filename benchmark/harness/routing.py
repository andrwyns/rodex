#!/usr/bin/env python3
"""Routing evaluation: do requests load the right Rodex skills?

    # Deterministic lexical proxy (no model; runs anywhere). Compares description sets.
    python3 benchmark/harness/routing.py proxy --ref 0004d70 --ref HEAD

    # Live: ask a real model to choose skills from the catalog for every case.
    python3 benchmark/harness/routing.py live --agent claude --model <id> --ref HEAD --trials 3

    # External: write the live prompts, collect replies elsewhere, then score them.
    python3 benchmark/harness/routing.py prompts --ref HEAD --out prompts.json
    python3 benchmark/harness/routing.py score --replies replies.json --label <who answered>

The proxy ranks skills by BM25 similarity between the request and each
skill's name + description and "loads" the best match. It is a regression
signal for description wording, NOT a measurement of how Codex or Claude
Code route: those decide with a language model, which is what `live`
measures (it shows the model the same name/description catalog the agent
sees and asks which skills it would load). Neither mode exercises the
harness's internal skill loader.
"""

from __future__ import annotations

import argparse
import io
import json
import math
import re
import shutil
import statistics
import subprocess
import sys
import tarfile
from collections import Counter
from pathlib import Path
from typing import Dict, List

ROOT = Path(__file__).resolve().parents[2]
sys.path.insert(0, str(ROOT / "scripts"))
from repo_metrics import frontmatter  # noqa: E402

CASES = ROOT / "benchmark" / "routing" / "cases.json"
OUT = ROOT / "benchmark" / "results" / "routing"
STOP = set("a an and or the of to in for on with when use is it by as from into be are not this that its their your our we my".split())


def skills_at(ref: str) -> Dict[str, str]:
    archive = subprocess.run(["git", "-C", str(ROOT), "archive", "--format=tar", ref, "skills"],
                             check=True, capture_output=True).stdout
    catalog = {}
    with tarfile.open(fileobj=io.BytesIO(archive)) as tar:
        for member in tar.getmembers():
            if member.name.endswith("/SKILL.md") and member.name.count("/") == 2:
                text = tar.extractfile(member).read().decode("utf-8")
                fields = frontmatter(text)
                catalog[fields["name"]] = fields["description"]
    return catalog


def tokens(text: str) -> List[str]:
    return [t for t in re.findall(r"[a-z][a-z0-9]+", text.lower()) if t not in STOP]


def bm25_rank(query: str, catalog: Dict[str, str], k1: float = 1.2, b: float = 0.75) -> List[tuple]:
    docs = {name: tokens(name.replace("-", " ") + " " + text) for name, text in catalog.items()}
    average = statistics.fmean(len(d) for d in docs.values())
    frequency = Counter(term for d in docs.values() for term in set(d))
    n = len(docs)
    scores = []
    for name, doc in docs.items():
        counts = Counter(doc)
        total = 0.0
        for term in tokens(query):
            if term in counts:
                idf = math.log(1 + (n - frequency[term] + 0.5) / (frequency[term] + 0.5))
                tf = counts[term]
                total += idf * tf * (k1 + 1) / (tf + k1 * (1 - b + b * len(doc) / average))
        scores.append((total, name))
    return sorted(scores, reverse=True)


def judge(case: dict, loaded: List[str]) -> dict:
    # Compare role identities while keeping the original revision's names in reports.
    loaded_set = {re.sub(r"^rodexbot(?=-|$)", "rodex", name) for name in loaded}
    if case["kind"] == "negative":
        return {"correct": not loaded_set, "primary_hit": None, "extra": len(loaded_set), "forbidden": bool(loaded_set)}
    hit = bool(loaded_set & set(case["primary"]))
    extra = loaded_set - set(case["primary"]) - set(case["allowed"])
    forbidden = bool(loaded_set & set(case["forbidden"]))
    return {"correct": hit and not forbidden, "primary_hit": hit, "extra": len(extra), "forbidden": forbidden}


def summarize(results: List[dict]) -> dict:
    positives = [r for r in results if r["kind"] != "negative"]
    negatives = [r for r in results if r["kind"] == "negative" and r["judgement"]["correct"] is not None]
    summary = {
        "cases": len(results),
        "primary_hit_rate": round(statistics.fmean(r["judgement"]["primary_hit"] for r in positives), 3) if positives else None,
        "forbidden_load_rate": round(statistics.fmean(r["judgement"]["forbidden"] for r in positives), 3) if positives else None,
        "mean_extra_skills": round(statistics.fmean(r["judgement"]["extra"] for r in positives), 3) if positives else None,
        "correct_rate": round(statistics.fmean(r["judgement"]["correct"] for r in positives), 3) if positives else None,
    }
    if negatives:
        summary["negative_correct_rate"] = round(statistics.fmean(r["judgement"]["correct"] for r in negatives), 3)
    return summary


def cmd_proxy(args) -> int:
    cases = json.loads(CASES.read_text(encoding="utf-8"))["cases"]
    OUT.mkdir(parents=True, exist_ok=True)
    report = {"mode": "proxy (BM25 top-1; not model routing)", "refs": {}}
    for ref in args.ref:
        catalog = skills_at(ref)
        results = []
        for case in cases:
            if case["kind"] == "negative":
                # A lexical ranker always has a best match; it cannot judge project context.
                results.append({"id": case["id"], "kind": case["kind"], "loaded": None,
                                "judgement": {"correct": None, "primary_hit": None, "extra": 0, "forbidden": False}})
                continue
            ranking = bm25_rank(case["prompt"], catalog)
            loaded = [ranking[0][1]] if ranking[0][0] > 0 else []
            results.append({"id": case["id"], "kind": case["kind"], "loaded": loaded, "judgement": judge(case, loaded)})
        commit = subprocess.run(["git", "-C", str(ROOT), "rev-parse", "--short", ref], capture_output=True, text=True).stdout.strip()
        report["refs"][ref] = {"commit": commit, "summary": summarize(results), "results": results,
                               "description_tokens": sum((len(d) + 3) // 4 for d in catalog.values())}
        s = report["refs"][ref]["summary"]
        print(f"{ref:10s} ({commit}) proxy primary-hit {s['primary_hit_rate']}, forbidden {s['forbidden_load_rate']}, "
              f"correct {s['correct_rate']}; descriptions ~{report['refs'][ref]['description_tokens']} tokens")
    (OUT / "proxy.json").write_text(json.dumps(report, indent=2) + "\n", encoding="utf-8")
    misses = {ref: [r["id"] for r in data["results"] if r["judgement"]["correct"] is False] for ref, data in report["refs"].items()}
    for ref, ids in misses.items():
        print(f"{ref}: proxy misses {', '.join(ids) or 'none'}")
    return 0


LIVE_PROMPT = """You are choosing which skills a coding agent should load before answering a request.
Project context: {context}

Available skills (name: description):
{catalog}

User request:
\"\"\"{prompt}\"\"\"

Load only the skills the request needs; load none if none apply.
Reply with only a JSON array of skill names, for example ["name"] or []."""


def ask(agent: str, model: str, prompt: str) -> str:
    if agent == "claude":
        command = ["claude", "--bare", "-p", "--output-format", "json", "--model", model, "--max-budget-usd", "0.5"]
    elif agent == "codex":
        command = ["codex", "exec", "--model", model, "--skip-git-repo-check", "-"]  # UNVERIFIED flags
    else:
        raise SystemExit(f"unknown agent {agent}")
    if shutil.which(command[0]) is None:
        raise SystemExit(f"{command[0]} is not installed; live routing cannot run here")
    result = subprocess.run(command, input=prompt, capture_output=True, text=True, timeout=300)
    text = result.stdout
    if agent == "claude":
        try:
            text = json.loads(text.strip().splitlines()[-1]).get("result", "")
        except (ValueError, IndexError):
            pass
    return text


def cmd_live(args) -> int:
    cases = json.loads(CASES.read_text(encoding="utf-8"))["cases"]
    OUT.mkdir(parents=True, exist_ok=True)
    report = {"mode": "live", "agent": args.agent, "model": args.model, "trials": args.trials, "refs": {}}
    for ref in args.ref:
        catalog = skills_at(ref)
        listing = "\n".join(f"- {name}: {text}" for name, text in sorted(catalog.items()))
        results = []
        for case in cases:
            for trial in range(args.trials):
                reply = ask(args.agent, args.model, LIVE_PROMPT.format(context=case["context"], catalog=listing, prompt=case["prompt"]))
                match = re.search(r"\[[^\[\]]*\]", reply)
                try:
                    loaded = [name for name in json.loads(match.group(0)) if name in catalog] if match else None
                except ValueError:
                    loaded = None
                judgement = judge(case, loaded) if loaded is not None else {"correct": False, "primary_hit": False, "extra": 0, "forbidden": False, "unparseable": True}
                results.append({"id": case["id"], "kind": case["kind"], "trial": trial, "loaded": loaded, "judgement": judgement})
        report["refs"][ref] = {"summary": summarize(results), "results": results}
        print(ref, report["refs"][ref]["summary"])
    (OUT / f"live-{args.agent}.json").write_text(json.dumps(report, indent=2) + "\n", encoding="utf-8")
    return 0


def cmd_prompts(args) -> int:
    cases = json.loads(CASES.read_text(encoding="utf-8"))["cases"]
    entries = []
    for ref in args.ref:
        catalog = skills_at(ref)
        listing = "\n".join(f"- {name}: {text}" for name, text in sorted(catalog.items()))
        for case in cases:
            entries.append({"ref": ref, "id": case["id"],
                            "prompt": LIVE_PROMPT.format(context=case["context"], catalog=listing, prompt=case["prompt"])})
    Path(args.out).write_text(json.dumps({"prompts": entries}, indent=2) + "\n", encoding="utf-8")
    print(f"wrote {len(entries)} prompts to {args.out}")
    return 0


def cmd_score(args) -> int:
    cases = {case["id"]: case for case in json.loads(CASES.read_text(encoding="utf-8"))["cases"]}
    replies = json.loads(Path(args.replies).read_text(encoding="utf-8"))["replies"]
    report = {"mode": "external", "label": args.label, "refs": {}}
    by_ref: Dict[str, List[dict]] = {}
    for reply in replies:
        case = cases[reply["id"]]
        catalog = skills_at(reply["ref"])
        loaded = reply.get("loaded")
        if isinstance(loaded, list):
            loaded = [name for name in loaded if name in catalog]
            judgement = judge(case, loaded)
        else:
            loaded = None
            judgement = {"correct": False, "primary_hit": False, "extra": 0, "forbidden": False, "unparseable": True}
        by_ref.setdefault(reply["ref"], []).append({"id": case["id"], "kind": case["kind"], "trial": reply.get("trial", 0),
                                                    "loaded": loaded, "judgement": judgement})
    for ref, results in by_ref.items():
        missing = sorted(set(cases) - {r["id"] for r in results})
        report["refs"][ref] = {"summary": summarize(results), "missing_cases": missing, "results": results}
        print(ref, report["refs"][ref]["summary"], f"missing {len(missing)}")
    out = Path(args.out) if args.out else OUT / f"external-{re.sub(r'[^a-z0-9]+', '-', args.label.lower()).strip('-')}.json"
    out.parent.mkdir(parents=True, exist_ok=True)
    out.write_text(json.dumps(report, indent=2) + "\n", encoding="utf-8")
    return 0


def main() -> int:
    parser = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    sub = parser.add_subparsers(dest="command", required=True)
    proxy = sub.add_parser("proxy")
    proxy.add_argument("--ref", action="append", default=None)
    live = sub.add_parser("live")
    live.add_argument("--agent", required=True, choices=("claude", "codex"))
    live.add_argument("--model", required=True)
    live.add_argument("--ref", action="append", default=None)
    live.add_argument("--trials", type=int, default=3)
    prompts = sub.add_parser("prompts")
    prompts.add_argument("--ref", action="append", default=None)
    prompts.add_argument("--out", required=True)
    score = sub.add_parser("score")
    score.add_argument("--replies", required=True)
    score.add_argument("--label", required=True)
    score.add_argument("--out")
    args = parser.parse_args()
    if hasattr(args, "ref"):
        args.ref = args.ref or ["HEAD"]
    return {"proxy": cmd_proxy, "live": cmd_live, "prompts": cmd_prompts, "score": cmd_score}[args.command](args)


if __name__ == "__main__":
    sys.exit(main())
