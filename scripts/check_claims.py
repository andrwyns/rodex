#!/usr/bin/env python3
"""Track freshness and traceability of Rodexbot's API-sensitive claims.

    python3 scripts/check_claims.py check            # registry health (CI)
    python3 scripts/check_claims.py check --strict   # also fail on stale/unverified/drifted claims
    python3 scripts/check_claims.py scan             # API-sensitive skill lines with no registered claim
    python3 scripts/check_claims.py sources          # are the recorded quotes still in the official docs?

Statuses reported by `check`:
  ok         verified within the review interval and every anchor still present
  stale      verified longer ago than review_interval_days: re-verify by hand
  unverified no verification date: never confirmed against its source
  drifted    an anchor no longer appears in its file: the guidance changed, review the claim
  invalid    the registry entry is malformed (always fails)

Freshness is not correctness. A recent `last_verified` only records that a
maintainer compared the claim with its source on that date. `sources` can
detect that a quoted sentence disappeared from the official docs (a signal
to re-read the page); it never marks a claim verified.
"""

from __future__ import annotations

import argparse
import datetime as dt
import json
import re
import sys
import urllib.request
from pathlib import Path
from typing import Dict, List, Optional

ROOT = Path(__file__).resolve().parents[1]
REGISTRY = ROOT / "docs" / "claims" / "claims.json"
RAW_DOCS = "https://raw.githubusercontent.com/Roblox/creator-docs/main/"
REQUIRED = ("id", "area", "claim", "locations", "sources", "last_verified", "verified_by", "status")
API_TERMS = re.compile(
    r"DataStore|UpdateAsync|SetAsync|GetAsync|BindToClose|ProcessReceipt|BindReceiptHandler|MarketplaceService|"
    r"PromptProductPurchase|GetProductInfo|MessagingService|MemoryStore|TextChatService|FilterStringAsync|"
    r"PolicyService|InvokeClient|UnreliableRemoteEvent|RemoteEvent|RemoteFunction|PathfindingService|ComputeAsync|"
    r"StreamingEnabled|ModelStreamingMode|Open Cloud|PreferredInput|ScreenInsets|SignalBehavior|SetNetworkOwner|"
    r"\b\d+(\.\d+)?\s?(MB|KB|seconds|requests per minute)\b"
)


def normalize(text: str) -> str:
    lines = [re.sub(r"^\s*(--+|#+|//+|\*)\s?", "", line) for line in text.splitlines()]
    return re.sub(r"\s+", " ", " ".join(lines)).strip()


def load(path: Path) -> dict:
    return json.loads(path.read_text(encoding="utf-8"))


def evaluate(registry: dict, root: Path, today: dt.date) -> List[dict]:
    interval = registry.get("review_interval_days", 180)
    cache: Dict[Path, str] = {}
    results = []
    seen = set()
    for claim in registry.get("claims", []):
        problems: List[str] = []
        missing = [key for key in REQUIRED if key not in claim]
        if missing:
            results.append({"id": claim.get("id", "?"), "status": "invalid", "detail": "missing " + ", ".join(missing)})
            continue
        if claim["id"] in seen:
            results.append({"id": claim["id"], "status": "invalid", "detail": "duplicate id"})
            continue
        seen.add(claim["id"])
        if not claim["sources"] or not all(s.get("url", "").startswith("https://") for s in claim["sources"]):
            results.append({"id": claim["id"], "status": "invalid", "detail": "every claim needs at least one https source URL"})
            continue
        for location in claim["locations"]:
            path = root / location["file"]
            if path not in cache:
                cache[path] = normalize(path.read_text(encoding="utf-8")) if path.exists() else ""
            if normalize(location["anchor"]) not in cache[path]:
                problems.append(f"anchor not found in {location['file']}")
        status = "ok"
        detail = ""
        if claim["status"] in ("contradicted", "needs-review"):
            status, detail = "drifted", f"marked {claim['status']}"
        elif problems:
            status, detail = "drifted", "; ".join(problems)
        elif not claim["last_verified"]:
            status, detail = "unverified", "never verified against its source"
        else:
            verified = dt.date.fromisoformat(claim["last_verified"])
            if verified > today:
                status, detail = "invalid", f"last_verified {verified} is in the future"
            else:
                age = (today - verified).days
                if age > interval:
                    status, detail = "stale", f"verified {age} days ago (interval {interval})"
                else:
                    detail = f"verified {age} days ago"
        results.append({"id": claim["id"], "status": status, "detail": detail, "area": claim["area"],
                        "last_verified": claim["last_verified"]})
    return results


def cmd_check(args) -> int:
    registry = load(Path(args.registry))
    today = dt.date.fromisoformat(args.today) if args.today else dt.date.today()
    results = evaluate(registry, ROOT, today)
    counts: Dict[str, int] = {}
    for result in results:
        counts[result["status"]] = counts.get(result["status"], 0) + 1
        if result["status"] != "ok" or args.verbose:
            print(f"{result['status']:10s} {result['id']}: {result['detail']}")
    print(", ".join(f"{count} {status}" for status, count in sorted(counts.items())) + f" ({len(results)} claims, as of {today})")
    if counts.get("invalid"):
        return 1
    if args.strict and any(counts.get(s) for s in ("stale", "unverified", "drifted")):
        return 1
    return 0


def uncovered_lines(registry: dict, root: Path) -> List[tuple]:
    anchors = [normalize(loc["anchor"]) for claim in registry["claims"] for loc in claim["locations"]]
    found = []
    for path in sorted((root / "skills").rglob("*.md")):
        text = path.read_text(encoding="utf-8")
        in_fence = False
        for number, line in enumerate(text.splitlines(), 1):
            if line.lstrip().startswith("```"):
                in_fence = not in_fence
                continue
            if in_fence or not API_TERMS.search(line):
                continue
            normalized = normalize(line)
            if any(anchor in normalized or normalized in anchor for anchor in anchors if len(normalized) > 20):
                continue
            found.append((path.relative_to(root).as_posix(), number, line.strip()))
    return found


def cmd_scan(args) -> int:
    registry = load(Path(args.registry))
    found = uncovered_lines(registry, ROOT)
    per_file: Dict[str, int] = {}
    for file, number, line in found:
        per_file[file] = per_file.get(file, 0) + 1
        if args.verbose:
            print(f"{file}:{number}: {line[:140]}")
    for file, count in sorted(per_file.items(), key=lambda item: -item[1]):
        print(f"{count:4d}  {file}")
    print(f"{len(found)} API-sensitive skill line(s) without a registered claim "
          "(heuristic: candidates for review, not errors)")
    if args.max is not None and len(found) > args.max:
        print(f"FAIL: more than {args.max} uncovered lines")
        return 1
    return 0


def fetch(path: str, docs_root: Optional[Path]) -> Optional[str]:
    if docs_root:
        local = docs_root / path
        return local.read_text(encoding="utf-8") if local.exists() else None
    try:
        return urllib.request.urlopen(RAW_DOCS + path, timeout=60).read().decode("utf-8")
    except Exception:  # network or 404
        return None


def cmd_sources(args) -> int:
    registry = load(Path(args.registry))
    docs_root = Path(args.docs_root) if args.docs_root else None
    cache: Dict[str, Optional[str]] = {}
    missing = 0
    checked = 0
    for claim in registry["claims"]:
        for source in claim["sources"]:
            if not source.get("docs_source") or not source.get("quote"):
                print(f"manual     {claim['id']}: no machine-checkable quote; re-read {source['url']}")
                continue
            path = source["docs_source"]
            if path not in cache:
                cache[path] = fetch(path, docs_root)
            text = cache[path]
            checked += 1
            if text is None:
                print(f"unreachable {claim['id']}: could not read {path}")
                missing += 1
            elif normalize(source["quote"]) not in normalize(text):
                print(f"changed    {claim['id']}: quote no longer in {path}; re-verify by hand")
                missing += 1
            elif args.verbose:
                print(f"present    {claim['id']}: {path}")
    print(f"{checked - missing}/{checked} recorded quotes still present in the official source")
    return 1 if missing else 0


def main() -> int:
    parser = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    parser.add_argument("--registry", default=str(REGISTRY))
    sub = parser.add_subparsers(dest="command", required=True)
    check = sub.add_parser("check")
    check.add_argument("--today", help="evaluate as of this ISO date (tests, planning)")
    check.add_argument("--strict", action="store_true")
    check.add_argument("--verbose", action="store_true")
    scan = sub.add_parser("scan")
    scan.add_argument("--verbose", action="store_true")
    scan.add_argument("--max", type=int, help="fail when more uncovered lines are found")
    sources = sub.add_parser("sources")
    sources.add_argument("--docs-root", help="local creator-docs checkout instead of fetching from GitHub")
    sources.add_argument("--verbose", action="store_true")
    args = parser.parse_args()
    return {"check": cmd_check, "scan": cmd_scan, "sources": cmd_sources}[args.command](args)


if __name__ == "__main__":
    sys.exit(main())
