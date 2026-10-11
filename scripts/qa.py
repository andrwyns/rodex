#!/usr/bin/env python3
"""One entry point for Rodexbot's Roblox QA checks.

    python3 scripts/qa.py doctor        # tool versions vs. pins
    python3 scripts/qa.py all           # every local check below
    python3 scripts/qa.py fmt [--fix]   # StyLua
    python3 scripts/qa.py lint          # selene (Roblox std)
    python3 scripts/qa.py types         # luau-analyze, strict, both solvers
    python3 scripts/qa.py test          # Lune unit + integration specs
    python3 scripts/qa.py build         # rojo build + placement checks
    python3 scripts/qa.py mutation      # specs must catch seeded defects
    python3 scripts/qa.py cloud         # engine specs via Open Cloud (credentials)

Each check prints PASS, FAIL or SKIP. A missing tool is SKIP with the
install hint; `--strict` turns SKIP into failure (CI uses it).
"""

from __future__ import annotations

import argparse
import re
import shutil
import subprocess
import sys
import tempfile
from pathlib import Path

ROOT = Path(__file__).resolve().parents[1]
PROJECT = ROOT / "roblox"
PINS = {"rojo": "7.7.0", "stylua": "2.5.2", "selene": "0.31.0", "lune": "0.10.5"}
INSTALL_HINT = "install with `rokit install` in roblox/ or scripts/install_luau_tools.sh"
LUAU_DIRS = ["roblox/src", "roblox/tests", "benchmark/tasks", "benchmark/harness"]


class Skip(Exception):
    pass


def need(tool: str) -> str:
    path = shutil.which(tool)
    if path is None:
        raise Skip(f"{tool} not found; {INSTALL_HINT}")
    return path


def run(command, cwd=ROOT) -> int:
    print("$ " + " ".join(str(part) for part in command), flush=True)
    return subprocess.run(command, cwd=cwd).returncode


def existing(dirs):
    return [d for d in dirs if (ROOT / d).exists()]


def check_doctor(_args) -> int:
    status = 0
    for tool, pin in PINS.items():
        path = shutil.which(tool)
        if path is None:
            print(f"  {tool:13s} missing (pinned {pin})")
            status = 1
            continue
        output = subprocess.run([tool, "--version"], capture_output=True, text=True).stdout
        found = re.search(r"\d+\.\d+\.\d+", output)
        version = found.group(0) if found else "?"
        mark = "ok" if version == pin else f"MISMATCH (pinned {pin})"
        print(f"  {tool:13s} {version:10s} {mark}")
        status |= 0 if version == pin else 1
    print(f"  {'luau-analyze':13s} {'present' if shutil.which('luau-analyze') else 'missing'} (pinned 0.736, no --version flag)")
    return status


def check_fmt(args) -> int:
    need("stylua")
    targets = existing(LUAU_DIRS)
    return run(["stylua", *targets] if args.fix else ["stylua", "--check", *targets])


def check_lint(_args) -> int:
    need("selene")
    return run(["selene", "src", "tests/unit", "tests/engine"], cwd=PROJECT)


def check_types(_args) -> int:
    need("luau-analyze")
    status = 0
    for solver in ("old", "new"):
        status |= run([sys.executable, "scripts/luau_typecheck.py", "--solver", solver, "roblox/src"])
    return status


def check_test(_args) -> int:
    need("lune")
    return run(["lune", "run", "roblox/tests/run"])


def check_build(_args) -> int:
    need("rojo")
    need("lune")
    status = 0
    with tempfile.TemporaryDirectory() as temporary:
        for project in ("default.project.json", "test.project.json"):
            place = Path(temporary) / (project.split(".")[0] + ".rbxl")
            status |= run(["rojo", "build", f"roblox/{project}", "-o", str(place)])
            if status == 0:
                status |= run(["lune", "run", "roblox/tests/check_place", str(place), "--require-script"])
    return status


def check_mutation(_args) -> int:
    need("lune")
    return run([sys.executable, "scripts/mutation_check.py"])


def check_cloud(_args) -> int:
    need("rojo")
    return run([sys.executable, "scripts/roblox_cloud_test.py"])


CHECKS = {
    "doctor": check_doctor,
    "fmt": check_fmt,
    "lint": check_lint,
    "types": check_types,
    "test": check_test,
    "build": check_build,
    "mutation": check_mutation,
    "cloud": check_cloud,
}
LOCAL = ["fmt", "lint", "types", "test", "build", "mutation"]


def main() -> int:
    parser = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    parser.add_argument("check", choices=[*CHECKS, "all"])
    parser.add_argument("--fix", action="store_true", help="fmt: rewrite files instead of checking")
    parser.add_argument("--strict", action="store_true", help="treat missing tools as failures")
    args = parser.parse_args()

    names = LOCAL if args.check == "all" else [args.check]
    summary = []
    for name in names:
        try:
            code = CHECKS[name](args)
            summary.append((name, "PASS" if code == 0 else "FAIL", ""))
        except Skip as skip:
            summary.append((name, "SKIP", str(skip)))
    print()
    for name, verdict, note in summary:
        print(f"{verdict:4s}  {name}" + (f"  ({note})" if note else ""))
    failed = any(v == "FAIL" or (v == "SKIP" and args.strict) for _, v, _ in summary)
    return 1 if failed else 0


if __name__ == "__main__":
    sys.exit(main())
