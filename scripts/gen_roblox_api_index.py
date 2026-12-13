#!/usr/bin/env python3
"""Generate the compact Roblox API member index used by the Lune test harness.

The harness uses it to reject misspelled members and to flag deprecated APIs.
Use Studio's -API export with --dump and --version to match a specific build.
Without a local file, the generator downloads the client tracker's API dump:

    python3 scripts/gen_roblox_api_index.py
"""

from __future__ import annotations

import argparse
import json
import urllib.request
from datetime import date
from pathlib import Path

ROOT = Path(__file__).resolve().parents[1]
DEFAULT_URL = "https://raw.githubusercontent.com/MaximumADHD/Roblox-Client-Tracker/roblox/API-Dump.json"
VERSION_URL = "https://raw.githubusercontent.com/MaximumADHD/Roblox-Client-Tracker/roblox/version.txt"
OUTPUT = ROOT / "roblox" / "tests" / "harness" / "api-index.json"

CLASSES = """
Instance PVInstance Model BasePart Part MeshPart FormFactorPart TriangleMeshPart Humanoid Player Players
RemoteEvent RemoteFunction UnreliableRemoteEvent BaseRemoteEvent BindableEvent BindableFunction Folder
ModuleScript Script LocalScript LuaSourceContainer BaseScript DataModel ServiceProvider Workspace WorldRoot
Camera RunService DataStoreService GlobalDataStore DataStore DataStoreKeyInfo MarketplaceService
PathfindingService Path HttpService ContextActionService UserInputService GuiService CollectionService
TweenService Tween TweenBase SoundService ReplicatedStorage ServerStorage ServerScriptService StarterGui
StarterPlayer StarterPlayerScripts StarterCharacterScripts Teams Team ScreenGui LayerCollector
BasePlayerGui PlayerGui Frame GuiObject GuiBase2d GuiBase ScrollingFrame TextButton TextLabel TextBox
ImageButton ImageLabel GuiButton GuiLabel UIListLayout UIGridLayout UIGridStyleLayout UILayout UIComponent
UIBase UIPadding UICorner UIStroke UIScale UIAspectRatioConstraint UISizeConstraint UITextSizeConstraint
UIConstraint UIFlexItem UIGradient Attachment Animator Animation AnimationTrack Sound ParticleEmitter
ProximityPrompt ClickDetector Accessory Tool BackpackItem Backpack SpawnLocation Highlight ObjectValue
IntValue NumberValue StringValue BoolValue ValueBase Configuration MessagingService TextChatService
TextService PolicyService LocalizationService BadgeService Debris PhysicsService Lighting TeleportService
MemoryStoreService TeleportOptions
""".split()


def build(dump: dict, version: str, source: str = DEFAULT_URL) -> dict:
    classes = {entry["Name"]: entry for entry in dump["Classes"]}
    wanted = set()
    for name in CLASSES:
        while name and name in classes and name not in wanted:
            wanted.add(name)
            name = classes[name].get("Superclass")
    index = {}
    for name in sorted(wanted):
        entry = classes[name]
        members = {"Function": {}, "Event": {}, "Callback": {}, "Property": {}}
        for member in entry.get("Members", []):
            kind = member.get("MemberType")
            if kind not in members:
                continue
            tags = member.get("Tags") or []
            flags = [tag for tag in tags if isinstance(tag, str) and tag in ("Deprecated", "Yields", "NotBrowsable", "Hidden")]
            members[kind][member["Name"]] = flags
        index[name] = {
            "superclass": entry.get("Superclass"),
            "service": "Service" in (entry.get("Tags") or []),
            "functions": members["Function"],
            "events": members["Event"],
            "callbacks": members["Callback"],
            "properties": members["Property"],
        }
    return {
        "source": source,
        "engine_version": version,
        "generated": date.today().isoformat(),
        "classes": index,
    }


def main() -> int:
    parser = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    parser.add_argument("--dump", help="local API-Dump.json instead of downloading")
    parser.add_argument("--version", help="engine version label when using --dump")
    args = parser.parse_args()
    if args.dump:
        dump = json.loads(Path(args.dump).read_text(encoding="utf-8"))
        version = args.version or "unknown"
    else:
        dump = json.loads(urllib.request.urlopen(DEFAULT_URL, timeout=60).read())
        version = urllib.request.urlopen(VERSION_URL, timeout=60).read().decode().strip()
    source = "Local Roblox Studio API dump" if args.dump else DEFAULT_URL
    OUTPUT.write_text(json.dumps(build(dump, version, source), indent=1, sort_keys=True) + "\n", encoding="utf-8")
    print(f"wrote {OUTPUT.relative_to(ROOT)}")
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
