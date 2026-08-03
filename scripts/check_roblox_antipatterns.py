#!/usr/bin/env python3
"""Run conservative, advisory checks against Roblox Luau source files."""

from __future__ import annotations

import argparse
import re
from dataclasses import dataclass
from pathlib import Path
from typing import Iterable, List, Sequence


SUPPRESSION_PREFIX = "roblox-lint: ignore"
REMOTE_HANDLER = re.compile(r"\.(?:OnServerEvent|OnServerInvoke)\s*(?::\s*Connect\s*\(\s*function|=\s*function)")
VALIDATION_CALL = re.compile(
    r"\b(?:typeof|type|assert|IsA|FindFirstChild|Validate|validate|check)\s*\(|math\.clamp\s*\("
)
PROFILE_LOAD = re.compile(r"\bLoadProfileAsync\s*\(")
PROFILE_RELEASE = re.compile(r"(?:[:.]Release)\s*\(")
CONNECTION = re.compile(r"[:.]Connect\s*\(")
LIFECYCLE = re.compile(r"function\s+[\w.]+:(?:Destroy|Cleanup|Stop|Shutdown)\s*\(")
DISCONNECT = re.compile(r"(?:[:.]Disconnect)\s*\(")


@dataclass(frozen=True)
class Finding:
    path: str
    line: int
    rule: str
    message: str


def _suppressed(lines: Sequence[str], index: int, rule: str) -> bool:
    candidates = [lines[index]]
    if index:
        candidates.append(lines[index - 1])
    return any(f"{SUPPRESSION_PREFIX} {rule}" in line for line in candidates)


def _handler_has_validation(lines: Sequence[str], start: int) -> bool:
    window = lines[start : min(len(lines), start + 41)]
    return any(VALIDATION_CALL.search(line) for line in window)


def scan_text(text: str, path: str = "<memory>") -> List[Finding]:
    """Return findings for one Luau source text."""

    lines = text.splitlines()
    findings: List[Finding] = []

    for index, line in enumerate(lines):
        if REMOTE_HANDLER.search(line) and not _suppressed(lines, index, "remote-validation"):
            if not _handler_has_validation(lines, index):
                findings.append(
                    Finding(
                        path,
                        index + 1,
                        "remote-validation",
                        "server remote handler has no recognizable argument-validation call",
                    )
                )

    profile_lines = [index for index, line in enumerate(lines) if PROFILE_LOAD.search(line)]
    if profile_lines and not PROFILE_RELEASE.search(text):
        index = profile_lines[0]
        if not _suppressed(lines, index, "profile-release"):
            findings.append(
                Finding(
                    path,
                    index + 1,
                    "profile-release",
                    "profile load has no recognizable Release call in this file",
                )
            )

    connection_lines = [index for index, line in enumerate(lines) if CONNECTION.search(line)]
    has_lifecycle = any(LIFECYCLE.search(line) for line in lines)
    if connection_lines and has_lifecycle and not DISCONNECT.search(text):
        index = connection_lines[0]
        if not _suppressed(lines, index, "connection-cleanup"):
            findings.append(
                Finding(
                    path,
                    index + 1,
                    "connection-cleanup",
                    "lifecycle-managed connection has no recognizable Disconnect call",
                )
            )

    return findings


def _source_paths(target: Path) -> Iterable[Path]:
    if target.is_file():
        yield target
        return
    yield from sorted(
        path for path in target.rglob("*") if path.is_file() and path.suffix in {".lua", ".luau"}
    )


def scan_path(target: Path) -> List[Finding]:
    findings: List[Finding] = []
    for path in _source_paths(target):
        try:
            text = path.read_text(encoding="utf-8")
        except OSError as error:
            findings.append(Finding(str(path), 1, "read-error", str(error)))
            continue
        findings.extend(scan_text(text, str(path)))
    return findings


def main(argv: Sequence[str] | None = None) -> int:
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--fixtures", required=True, type=Path, help="Luau file or directory to scan")
    parser.add_argument("--strict", action="store_true", help="return non-zero when findings exist")
    args = parser.parse_args(argv)

    findings = scan_path(args.fixtures)
    for finding in findings:
        print(f"{finding.path}:{finding.line} [{finding.rule}] {finding.message}")
    if not findings:
        print("OK: no anti-pattern findings")
    elif not args.strict:
        print(f"ADVISORY: {len(findings)} anti-pattern finding(s)")
    return 1 if findings and args.strict else 0


if __name__ == "__main__":
    raise SystemExit(main())
