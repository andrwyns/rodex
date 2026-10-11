#!/usr/bin/env python3
"""Verify that the Luau unit specs detect deliberate defects.

Each mutant in a mutations.json file replaces one exact snippet in a source
file, runs the matching specs with Lune, and must make at least one test
fail. A surviving mutant means the specs do not cover that behavior.

    python3 scripts/mutation_check.py                       # roblox/tests/mutations.json
    python3 scripts/mutation_check.py --project roblox --only PurchaseService
"""

from __future__ import annotations

import argparse
import json
import subprocess
import sys
from pathlib import Path

ROOT = Path(__file__).resolve().parents[1]


def main() -> int:
    parser = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    parser.add_argument("--project", default="roblox", help="project directory containing tests/run.luau")
    parser.add_argument("--mutations", help="mutations JSON (default: <project>/tests/mutations.json)")
    parser.add_argument("--only", help="run mutants whose filter or name contains this text")
    args = parser.parse_args()

    project = (ROOT / args.project).resolve()
    spec = json.loads(Path(args.mutations or project / "tests" / "mutations.json").read_text(encoding="utf-8"))
    survivors, errors, killed = [], [], 0
    for mutant in spec["mutants"]:
        if args.only and args.only not in mutant["filter"] and args.only not in mutant["name"]:
            continue
        path = project / mutant["file"]
        original = path.read_text(encoding="utf-8")
        if original.count(mutant["find"]) != 1:
            errors.append(f"{mutant['name']}: snippet not found exactly once in {mutant['file']}")
            continue
        try:
            path.write_text(original.replace(mutant["find"], mutant["replace"], 1), encoding="utf-8")
            result = subprocess.run(
                ["lune", "run", str(project / "tests" / "run"), "--", "--filter", mutant["filter"]],
                cwd=ROOT, capture_output=True, text=True, timeout=900,
            )
        finally:
            path.write_text(original, encoding="utf-8")
        summary = (result.stdout.strip().splitlines() or ["(no output)"])[-1]
        if result.returncode == 0:
            survivors.append(mutant["name"])
            print(f"SURVIVED  {mutant['name']}  ({summary})")
        else:
            killed += 1
            print(f"killed    {mutant['name']}  ({summary})")

    print(f"\n{killed} killed, {len(survivors)} survived, {len(errors)} invalid")
    for error in errors:
        print(f"INVALID   {error}")
    return 1 if survivors or errors else 0


if __name__ == "__main__":
    sys.exit(main())
