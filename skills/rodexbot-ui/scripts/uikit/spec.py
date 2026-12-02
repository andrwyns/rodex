"""StyleKit specs: convert captures to specs, extract style tokens, build via Lune.

A spec is the JSON form of a `roblox/src/shared/StyleKit.luau` node tree:
`{"tokens": {...}, "styles": {...}, "root": node}`. `capture_to_spec` turns a
captured UI into an explicit spec (every writable property, every child),
which is how the StyleKit builder and the layout simulation are checked
against real Studio captures. `extract_tokens` summarises the style a capture
uses (palette, stroke tiers, gradients, fonts, radii) so the same look can be
reapplied to new screens.
"""

from __future__ import annotations

import json
import re
import shutil
import subprocess
from collections import Counter, defaultdict
from pathlib import Path

from .tree import GUI_OBJECTS, Node, Tree, decode

REPO = Path(__file__).resolve().parents[4]
TYPES_FILE = REPO / "roblox" / "src" / "shared" / "StyleKitTypes.luau"
SKIP = {"Parent", "Name", "Archivable", "AbsolutePosition", "AbsoluteSize", "AbsoluteRotation"}


def load_types(path: Path = TYPES_FILE) -> tuple[dict[str, str], dict[str, dict[str, str]]]:
    """Parses StyleKitTypes.luau into (superclass, properties)."""
    text = path.read_text()
    superclass = dict(re.findall(r'^\t\t(\w+) = "(\w+)",$', text.split("properties = {")[0], re.M))
    properties: dict[str, dict[str, str]] = {}
    current = None
    for line in text.split("properties = {", 1)[1].splitlines():
        match = re.match(r"^\t\t(\w+) = \{$", line)
        if match:
            current = properties.setdefault(match.group(1), {})
            continue
        match = re.match(r'^\t\t\t(\w+) = "([\w.]+)",$', line)
        if match and current is not None:
            current[match.group(1)] = match.group(2)
    return superclass, properties


def property_types(cls: str, types=None) -> dict[str, str]:
    superclass, properties = types or load_types()
    result: dict[str, str] = {}
    current = cls
    while current:
        for name, kind in properties.get(current, {}).items():
            result.setdefault(name, kind)
        current = superclass.get(current)
    return result


def _hex(color) -> str:
    return "#" + "".join(f"{max(0, min(255, round(c * 255))):02x}" for c in color)


def to_spec_value(kind: str, raw):
    """Capture value -> spec JSON value for a StyleKit property type."""
    value = decode(raw)
    if value is None:
        return None
    if kind == "Color3":
        return _hex(value)
    if kind == "UDim":
        return [round(value[0], 6), round(value[1], 4)]
    if kind == "UDim2":
        return [round(value[0][0], 6), round(value[0][1], 4), round(value[1][0], 6), round(value[1][1], 4)]
    if kind == "Vector2":
        return [round(value[0], 6), round(value[1], 6)]
    if kind == "Rect":
        return [round(v, 4) for v in value]
    if kind == "ColorSequence":
        return [[round(t, 6), _hex(c)] for t, c in value]
    if kind == "NumberSequence":
        return [[round(t, 6), round(v, 6)] for t, v in value]
    if kind == "Font":
        family = value["family"]
        short = re.fullmatch(r"rbxasset://fonts/families/(\w+)\.json", family)
        return {"family": short.group(1) if short else family, "weight": value["weight"], "style": value["style"]}
    if kind.startswith("Enum."):
        return value
    if kind in ("Float32", "Float64"):
        return round(float(value), 6)
    if kind in ("Int32", "Int64"):
        return int(value)
    if kind in ("Bool", "String", "ContentId"):
        return value
    return None


def capture_to_spec(tree: Tree, root: Node | None = None, types=None) -> dict:
    """Explicit spec for `root` (default: first root) with every writable property."""
    types = types or load_types()
    root = root or tree.roots[0]

    def convert(node: Node) -> dict:
        out: dict = {"class": node.cls, "name": node.name}
        for name, kind in sorted(property_types(node.cls, types).items()):
            if name in SKIP or name not in node.raw or kind in ("Ref", "Content"):
                continue
            value = to_spec_value(kind, node.raw[name])
            if value is not None:
                out[name] = value
        if node.children:
            out["children"] = [convert(child) for child in node.children]
        return out

    return {"format": "rodexbot.ui-spec/1", "tokens": {}, "styles": {}, "root": convert(root)}


def extract_tokens(tree: Tree, root: Node | None = None) -> dict:
    """Summarises the visual language of a capture: what to reuse for new screens."""
    nodes = [n for n in tree.nodes if root is None or n is root or n.path.startswith(root.path + ".")]
    colors: Counter = Counter()
    roles: dict[str, set] = defaultdict(set)
    for node in nodes:
        for prop in ("BackgroundColor3", "TextColor3", "ImageColor3", "Color"):
            raw = node.raw.get(prop)
            if isinstance(raw, dict) and raw.get("type") == "Color3":
                if prop == "BackgroundColor3" and float(node.get("BackgroundTransparency", 0) or 0) >= 1:
                    continue
                if prop == "TextColor3" and not node.get("Text"):
                    continue
                if prop == "ImageColor3" and not node.image_id():
                    continue
                color = _hex(decode(raw))
                colors[color] += 1
                roles[color].add(f"{node.cls}.{prop}")
    strokes: Counter = Counter()
    for node in nodes:
        if node.cls != "UIStroke":
            continue
        owner = node.parent
        on_text = owner is not None and owner.cls in ("TextLabel", "TextButton", "TextBox") and node.get("ApplyStrokeMode") == "Contextual"
        strokes[(
            "text" if on_text else "border",
            _hex(node.get("Color") or (0, 0, 0)),
            round(float(node.get("Thickness", 1)), 4),
            node.get("StrokeSizingMode", "FixedSize"),
            node.get("BorderStrokePosition", "Outer"),
            round(float(node.get("Transparency", 0) or 0), 3),
            node.child_of_class("UIGradient") is not None,
        )] += 1
    gradients: Counter = Counter()
    examples: dict = {}
    for node in nodes:
        if node.cls != "UIGradient":
            continue
        key = json.dumps({
            "rotation": round(float(node.get("Rotation", 0) or 0), 2),
            "color": [[round(t, 4), _hex(c)] for t, c in node.get("Color") or []],
            "transparency": [[round(t, 4), round(v, 3)] for t, v in node.get("Transparency") or []],
        }, sort_keys=True)
        gradients[key] += 1
        examples.setdefault(key, node.parent.path if node.parent else node.path)
    fonts: Counter = Counter()
    for node in nodes:
        face = node.get("FontFace")
        if face and node.get("Text"):
            fonts[(face["family"].rsplit("/", 1)[-1].removesuffix(".json"), face["weight"])] += 1
    corners: Counter = Counter()
    for node in nodes:
        if node.cls == "UICorner":
            radius = node.get("CornerRadius") or (0, 0)
            corners[(round(radius[0], 4), round(radius[1], 2))] += 1
    return {
        "palette": [{"hex": c, "uses": n, "roles": sorted(roles[c])} for c, n in colors.most_common()],
        "strokes": [
            {"on": k[0], "color": k[1], "thickness": k[2], "sizing": k[3], "position": k[4],
             "transparency": k[5], "gradient": k[6], "uses": n}
            for k, n in strokes.most_common()
        ],
        "gradients": [dict(json.loads(k), uses=n, example=examples[k]) for k, n in gradients.most_common()],
        "fonts": [{"family": f, "weight": w, "uses": n} for (f, w), n in fonts.most_common()],
        "corners": [{"scale": s, "offset": o, "uses": n} for (s, o), n in corners.most_common()],
        "counts": dict(Counter(n.cls for n in nodes).most_common()),
    }


def lune_build(spec_path: Path, out_path: Path, viewport=(1058, 789), inset: int = 0) -> subprocess.CompletedProcess:
    """Runs roblox/tests/stylekit_build.luau (requires `lune` on PATH)."""
    lune = shutil.which("lune")
    if lune is None:
        raise RuntimeError("lune not found; install it with scripts/install_luau_tools.sh or rokit")
    command = [lune, "run", "roblox/tests/stylekit_build", str(Path(spec_path).resolve()), str(Path(out_path).resolve()),
               "--viewport", f"{viewport[0]}x{viewport[1]}", "--inset", str(inset)]
    return subprocess.run(command, cwd=REPO, capture_output=True, text=True, check=False)


def compare_layout(expected: Tree, actual: Tree, tolerance: float = 1.0) -> dict:
    """Matches nodes by child-index position and compares absolute rectangles."""
    def by_position(tree: Tree) -> dict[str, Node]:
        result = {}
        for index, root in enumerate(tree.roots):
            stack = [(root, str(index))]
            while stack:
                node, key = stack.pop()
                result[key] = node
                for index, child in enumerate(node.children, 1):
                    stack.append((child, f"{key}/{index}"))
        return result

    left, right = by_position(expected), by_position(actual)
    rows = []
    for key, node in left.items():
        other = right.get(key)
        if other is None or not node.is_gui or other.cls != node.cls:
            continue
        a, b = node.rect, other.rect
        error = max(abs(a[i] - b[i]) for i in range(4))
        rows.append({"path": node.path, "class": node.cls, "error": round(error, 2), "expected": [round(v, 1) for v in a],
                     "actual": [round(v, 1) for v in b]})
    missing = [k for k, n in left.items() if k not in right]
    expected_gui = sum(node.is_gui for node in left.values())
    within = sum(r["error"] <= tolerance for r in rows)
    rows.sort(key=lambda r: -r["error"])
    return {
        "gui_objects": expected_gui,
        "within_tolerance": within,
        "tolerance_px": tolerance,
        "fraction": round(within / max(expected_gui, 1), 3),
        "missing_nodes": len(missing),
        "worst": rows[:15],
    }


def is_gui(node: Node) -> bool:
    return node.cls in GUI_OBJECTS
