#!/usr/bin/env python3
"""Measure documentation volume, routing overlap and executable evidence.

Token counts are a character heuristic (characters / 4), not a tokenizer.
Use them to compare revisions of this repository, not to predict billing.

    python3 scripts/repo_metrics.py                 # working tree
    python3 scripts/repo_metrics.py --ref 0004d70   # any git revision
"""

from __future__ import annotations

import argparse
import io
import itertools
import json
import re
import subprocess
import sys
import tarfile
import tempfile
from pathlib import Path
from typing import Dict, List, Optional

ROOT = Path(__file__).resolve().parents[1]
STOPWORDS = {
    "a", "an", "and", "or", "the", "of", "to", "in", "for", "on", "with", "when",
    "use", "roblox", "work", "needs", "need", "is", "it", "by", "as", "from", "into",
    "game", "development", "has", "no", "not", "do", "does", "project", "projects",
    "any", "that", "this", "be", "are", "only", "own", "owns", "skill",
}
FENCE = re.compile(r"^\s*```\s*(\w+)?", re.MULTILINE)


def approx_tokens(text: str) -> int:
    return (len(text) + 3) // 4


def frontmatter(text: str) -> Dict[str, str]:
    lines = text.splitlines()
    if not lines or lines[0].strip() != "---":
        return {}
    fields: Dict[str, str] = {}
    for line in lines[1:]:
        if line.strip() == "---":
            break
        if ":" in line:
            key, value = line.split(":", 1)
            fields[key.strip()] = value.strip().strip('"').strip("'")
    return fields


def content_words(text: str) -> set:
    return {w for w in re.findall(r"[a-z][a-z0-9-]+", text.lower()) if w not in STOPWORDS and len(w) > 2}


def count_test_methods(root: Path) -> int:
    total = 0
    for path in (root / "tests").glob("test_*.py") if (root / "tests").exists() else []:
        total += len(re.findall(r"^\s+def test_", path.read_text(encoding="utf-8"), re.MULTILINE))
    for path in root.rglob("*.spec.luau"):
        total += len(re.findall(r"\bit\(\s*\"", path.read_text(encoding="utf-8")))
    return total


def measure(root: Path) -> dict:
    markdown = sorted(p for p in root.rglob("*.md") if not any(part.startswith(".") for part in p.relative_to(root).parts[:-1]))
    skill_markdown = [p for p in markdown if "skills" in p.relative_to(root).parts]
    text_all = {p: p.read_text(encoding="utf-8", errors="replace") for p in markdown}

    skills = []
    for skill_md in sorted((root / "skills").glob("*/SKILL.md")):
        body = skill_md.read_text(encoding="utf-8")
        fields = frontmatter(body)
        references = [p for p in skill_md.parent.rglob("*.md") if p != skill_md]
        skills.append(
            {
                "name": fields.get("name", skill_md.parent.name),
                "description": fields.get("description", ""),
                "description_tokens": approx_tokens(fields.get("description", "")),
                "skill_md_tokens": approx_tokens(body),
                "reference_files": len(references),
                "reference_tokens": sum(approx_tokens(p.read_text(encoding="utf-8")) for p in references),
            }
        )

    overlaps = []
    for left, right in itertools.combinations(skills, 2):
        a, b = content_words(left["description"]), content_words(right["description"])
        shared = sorted(a & b)
        if shared:
            overlaps.append(
                {
                    "pair": [left["name"], right["name"]],
                    "jaccard": round(len(a & b) / len(a | b), 3),
                    "shared_terms": shared,
                }
            )
    overlaps.sort(key=lambda item: -item["jaccard"])

    fences: Dict[str, int] = {}
    for text in text_all.values():
        for match in FENCE.finditer(text):
            language = (match.group(1) or "none").lower()
            fences[language] = fences.get(language, 0) + 1
    # Each fenced block has an opening and closing line; count openings only.
    luau_blocks = 0
    for text in text_all.values():
        in_block = False
        for line in text.splitlines():
            stripped = line.strip()
            if stripped.startswith("```"):
                if not in_block:
                    in_block = True
                    if stripped[3:].strip().lower() in ("lua", "luau"):
                        luau_blocks += 1
                else:
                    in_block = False

    luau_files = sorted(
        p.relative_to(root).as_posix()
        for p in itertools.chain(root.rglob("*.luau"), root.rglob("*.lua"))
        if ".git" not in p.parts
    )
    workflows = sorted(p.name for p in (root / ".github" / "workflows").glob("*.y*ml")) if (root / ".github").exists() else []

    return {
        "markdown_files": len(markdown),
        "markdown_files_under_skills": len(skill_markdown),
        "markdown_words": sum(len(t.split()) for t in text_all.values()),
        "markdown_words_under_skills": sum(len(text_all[p].split()) for p in skill_markdown),
        "approx_tokens_under_skills": sum(approx_tokens(text_all[p]) for p in skill_markdown),
        "skills": skills,
        "always_loaded_description_tokens": sum(s["description_tokens"] for s in skills),
        "description_overlaps": overlaps,
        "fenced_luau_blocks_in_markdown": luau_blocks,
        "luau_source_files": luau_files,
        "automated_test_cases": count_test_methods(root),
        "ci_workflows": workflows,
        "manifests": sorted(
            p.relative_to(root).as_posix()
            for p in itertools.chain(root.glob(".codex-plugin/*.json"), root.glob(".claude-plugin/*.json"))
        ),
    }


def export_ref(ref: str, destination: Path) -> None:
    archive = subprocess.run(
        ["git", "-C", str(ROOT), "archive", "--format=tar", ref],
        check=True,
        capture_output=True,
    ).stdout
    with tarfile.open(fileobj=io.BytesIO(archive)) as tar:
        tar.extractall(destination, filter="data")


def main(argv: Optional[List[str]] = None) -> int:
    parser = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    parser.add_argument("--ref", help="git revision to measure instead of the working tree")
    parser.add_argument("--output", help="write JSON here instead of stdout")
    args = parser.parse_args(argv)

    if args.ref:
        commit = subprocess.run(
            ["git", "-C", str(ROOT), "rev-parse", args.ref], check=True, capture_output=True, text=True
        ).stdout.strip()
        with tempfile.TemporaryDirectory() as temporary:
            export_ref(commit, Path(temporary))
            result = measure(Path(temporary))
        result = {"source": {"git_commit": commit}, **result}
    else:
        result = {"source": {"working_tree": True}, **measure(ROOT)}
    result["token_method"] = "approx: characters / 4"

    payload = json.dumps(result, indent=2) + "\n"
    if args.output:
        Path(args.output).write_text(payload, encoding="utf-8")
    else:
        sys.stdout.write(payload)
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
