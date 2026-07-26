#!/usr/bin/env python3
"""Search a local Roblox Creator Documentation checkout."""

from __future__ import annotations

import argparse
import subprocess
import sys
from pathlib import Path


def parse_args() -> argparse.Namespace:
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("query", help="Literal text or ripgrep regular expression")
    parser.add_argument("--root", default=".", help="Creator-docs checkout root")
    parser.add_argument("--api", action="store_true", help="Search Engine API reference only")
    parser.add_argument("--paths", action="store_true", help="Print matching paths only")
    parser.add_argument("--max-count", type=int, default=20, help="Maximum matches per file")
    return parser.parse_args()


def main() -> int:
    args = parse_args()
    root = Path(args.root).resolve()
    content = root / "content" / "en-us"
    if not content.is_dir():
        print(f"Not a Creator Documentation checkout: {root}", file=sys.stderr)
        return 2

    target = content / "reference" / "engine" if args.api else content
    command = ["rg", "--smart-case", "--glob", "!*.png", "--glob", "!*.jpg"]
    if args.paths:
        command.append("--files-with-matches")
    else:
        command.extend(["--line-number", "--max-count", str(args.max_count)])
    command.extend([args.query, str(target)])

    result = subprocess.run(command, check=False)
    return 0 if result.returncode in (0, 1) else result.returncode


if __name__ == "__main__":
    sys.exit(main())
