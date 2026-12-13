#!/usr/bin/env python3
"""Type-check Roblox Luau sources with the stock `luau-analyze` CLI.

The stock analyzer has no Roblox API definitions, so this wrapper copies the
sources to a temporary directory and prepends one line declaring Roblox
engine types (Instance, Player, ...) as `any`. Engine globals come from the
project's .luaurc "globals" list. Requires of Instance paths cannot be
resolved, so cross-module types are `any` too.

What this checks: Luau syntax, strict-mode inference inside each module,
arity and nil-safety of local code, misuse of the module's own types.
What it cannot check: Roblox API member names or signatures (the Lune
harness's api-index checks member names at test time).

    python3 scripts/luau_typecheck.py roblox/src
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
ENGINE_TYPES = [
    "Instance", "Player", "Players", "Model", "BasePart", "Part", "Humanoid", "Folder", "RemoteEvent",
    "RemoteFunction", "UnreliableRemoteEvent", "BindableEvent", "RBXScriptConnection", "RBXScriptSignal",
    "GlobalDataStore", "DataStore", "DataStoreKeyInfo", "Path", "ScreenGui", "Frame", "TextButton", "TextLabel",
    "ImageButton", "ScrollingFrame", "GuiObject", "Camera", "Workspace", "Tween", "Sound", "Attachment",
    "ProximityPrompt", "Tool", "Random", "Vector3", "Vector2", "CFrame", "Color3", "UDim", "UDim2",
    "EnumItem", "RaycastResult", "RaycastParams", "OverlapParams", "TweenInfo", "DateTime", "InputObject",
    "PathWaypoint", "ModuleScript", "Script", "LocalScript", "ColorSequence", "NumberSequence",
    "ColorSequenceKeypoint", "NumberSequenceKeypoint", "Font", "Rect",
    "NumberRange", "Motor6D", "Pose", "Keyframe", "KeyframeSequence", "KeyframeMarker", "AnimationTrack",
    "Animator", "Animation",
    "ParticleEmitter", "Beam", "PointLight",
]
PRELUDE = " ".join(f"type {name} = any;" for name in ENGINE_TYPES) + "\n"
# Diagnostics caused only by the missing Roblox definitions, not by the code.
ENVIRONMENT_LIMITS = [
    re.compile(r"Unknown require: unsupported path"),
    re.compile(r"Unknown type '(Enum|[A-Z]\w*)\.[\w.]+'"),
    re.compile(r"Unknown type '(" + "|".join(ENGINE_TYPES) + r")'"),
]
LINE = re.compile(r"^(?P<path>[^:]+):(?P<line>\d+):(?P<col>[\d-]+): (?P<rest>.*)$")


def main() -> int:
    parser = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    parser.add_argument("paths", nargs="+", help="files or directories to check")
    parser.add_argument("--analyzer", default="luau-analyze")
    parser.add_argument("--luaurc", default=str(ROOT / "roblox" / ".luaurc"))
    parser.add_argument("--solver", choices=("new", "old"), default="new", help="Luau type solver")
    args = parser.parse_args()

    if shutil.which(args.analyzer) is None:
        print(f"{args.analyzer} not found; see docs/VALIDATION.md for installation", file=sys.stderr)
        return 2

    files = []
    for raw in args.paths:
        path = Path(raw).resolve()
        files.extend(sorted(path.rglob("*.luau")) if path.is_dir() else [path])
    files = [f for f in files if not f.name.endswith(".spec.luau")]

    with tempfile.TemporaryDirectory() as temporary:
        temp = Path(temporary)
        shutil.copy(args.luaurc, temp / ".luaurc")
        mapping = {}
        for index, source in enumerate(files):
            target = temp / f"{index:03d}_{source.name}"
            text = source.read_text(encoding="utf-8")
            lines = text.split("\n", 1)
            # Keep a leading --!mode directive on line 1 so it still applies.
            if lines[0].startswith("--!"):
                text = lines[0] + "\n" + PRELUDE + (lines[1] if len(lines) > 1 else "")
                offset_after = 1
            else:
                text = PRELUDE + text
                offset_after = 0
            target.write_text(text, encoding="utf-8")
            mapping[target.name] = (source, offset_after)
        result = subprocess.run(
            [args.analyzer, "--formatter=plain", f"--solver={args.solver}", *sorted(mapping)], cwd=temp, capture_output=True, text=True
        )
    problems = 0
    skipped = 0
    for line in (result.stdout + result.stderr).splitlines():
        match = LINE.match(line.strip())
        if not match:
            if line.strip():
                print(line)
            continue
        if any(pattern.search(match["rest"]) for pattern in ENVIRONMENT_LIMITS):
            skipped += 1
            continue
        name = Path(match["path"]).name
        source, offset_after = mapping.get(name, (Path(name), 0))
        number = int(match["line"])
        number = number - 1 if number > offset_after else number
        problems += 1
        try:
            shown = source.relative_to(ROOT)
        except ValueError:
            shown = source
        print(f"{shown}:{number}:{match['col']}: {match['rest']}")
    print(f"{problems} problem(s) in {len(files)} file(s); {skipped} diagnostic(s) skipped as missing-Roblox-definition limits")
    return 1 if problems else 0


if __name__ == "__main__":
    sys.exit(main())
