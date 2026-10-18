"""Instance trees in Rodexbot's capture format.

The capture format is the JSON written by the Studio capture in
`references/simulator-ui/*.json` and by `roblox/src/shared/StyleKit.luau`'s
`serialize`: a flat list of nodes, each with `id`, `parent`, `class`, `name`
and typed `properties`. GuiObjects carry `AbsolutePosition`, `AbsoluteSize`
and `AbsoluteRotation` in logical (ScreenGui) pixels, so painting does not
need to re-run layout.

Values are decoded into small Python types:

    Color3 -> (r, g, b) floats 0..1      UDim  -> (scale, offset)
    UDim2  -> ((sx, ox), (sy, oy))       Vector2 -> (x, y)
    Rect   -> (minx, miny, maxx, maxy)   EnumItem -> "Name" (last segment)
    ColorSequence  -> [(time, (r, g, b)), ...]
    NumberSequence -> [(time, value), ...]
    Font   -> {"family": ..., "weight": "Bold", "style": "Normal"}
    Content / asset strings -> "rbxassetid://123" or "" when empty
"""

from __future__ import annotations

import json
import re
from dataclasses import dataclass, field
from pathlib import Path
from typing import Any

GUI_OBJECTS = {
    "Frame", "TextLabel", "TextButton", "TextBox", "ImageLabel", "ImageButton",
    "ScrollingFrame", "CanvasGroup", "VideoFrame", "ViewportFrame",
}
TEXT_CLASSES = {"TextLabel", "TextButton", "TextBox"}
IMAGE_CLASSES = {"ImageLabel", "ImageButton"}
LAYER_COLLECTORS = {"ScreenGui", "SurfaceGui", "BillboardGui"}

_CONTENT_URI = re.compile(r"Uri=([^,}\s]+)")


def decode(value: Any) -> Any:
    """Decodes one typed capture value."""
    if not isinstance(value, dict) or "type" not in value:
        return value
    kind = value["type"]
    if kind == "Color3":
        return (float(value["r"]), float(value["g"]), float(value["b"]))
    if kind == "UDim":
        return (float(value["scale"]), float(value["offset"]))
    if kind == "UDim2":
        return (tuple(map(float, value["x"])), tuple(map(float, value["y"])))
    if kind == "Vector2":
        return (float(value["x"]), float(value["y"]))
    if kind == "Rect":
        return (float(value["min"]["x"]), float(value["min"]["y"]), float(value["max"]["x"]), float(value["max"]["y"]))
    if kind == "EnumItem":
        return str(value["value"]).rsplit(".", 1)[-1]
    if kind == "ColorSequence":
        return [(float(k["time"]), decode(k["value"])) for k in value["keypoints"]]
    if kind == "NumberSequence":
        return [(float(k["time"]), float(k["value"])) for k in value["keypoints"]]
    if kind == "Font":
        return {
            "family": value.get("family", ""),
            "weight": str(value.get("weight", "Regular")).rsplit(".", 1)[-1],
            "style": str(value.get("style", "Normal")).rsplit(".", 1)[-1],
        }
    if kind == "Content":
        found = _CONTENT_URI.search(str(value.get("value", "")))
        return found.group(1) if found else ""
    if kind == "nil":
        return None
    return value


@dataclass
class Node:
    id: str
    cls: str
    name: str
    path: str
    raw: dict
    parent: "Node | None" = None
    children: list["Node"] = field(default_factory=list)
    order: int = 0

    def get(self, name: str, default: Any = None) -> Any:
        if name not in self.raw:
            return default
        return decode(self.raw[name])

    def child_of_class(self, cls: str) -> "Node | None":
        for child in self.children:
            if child.cls == cls:
                return child
        return None

    def children_of_class(self, cls: str) -> list["Node"]:
        return [child for child in self.children if child.cls == cls]

    @property
    def is_gui(self) -> bool:
        return self.cls in GUI_OBJECTS

    @property
    def rect(self) -> tuple[float, float, float, float]:
        """Absolute (x, y, width, height) in logical pixels."""
        position = self.get("AbsolutePosition") or (0.0, 0.0)
        size = self.get("AbsoluteSize") or (0.0, 0.0)
        return (position[0], position[1], size[0], size[1])

    def image_id(self) -> str:
        image = self.get("Image")
        if image:
            return str(image)
        return str(self.get("ImageContent") or "")


@dataclass
class Tree:
    nodes: list[Node]
    by_id: dict[str, Node]
    by_path: dict[str, list[Node]]
    roots: list[Node]

    def find(self, path_or_id: str) -> list[Node]:
        if path_or_id in self.by_id:
            return [self.by_id[path_or_id]]
        return list(self.by_path.get(path_or_id, []))


def load(source: str | Path | dict) -> Tree:
    """Loads a capture-format document from a path or an already parsed dict."""
    data = source if isinstance(source, dict) else json.loads(Path(source).read_text())
    nodes: list[Node] = []
    by_id: dict[str, Node] = {}
    by_path: dict[str, list[Node]] = {}
    for index, item in enumerate(data["nodes"]):
        node = Node(
            id=str(item["id"]), cls=item["class"], name=item.get("name", item["class"]),
            path=item.get("path", item.get("name", "")), raw=item.get("properties", {}), order=index,
        )
        if node.id in by_id:
            raise ValueError(f"duplicate node id {node.id}")
        nodes.append(node)
        by_id[node.id] = node
        by_path.setdefault(node.path, []).append(node)
    roots = []
    for item, node in zip(data["nodes"], nodes):
        parent = by_id.get(str(item.get("parent")))
        if parent is None:
            roots.append(node)
        else:
            node.parent = parent
            parent.children.append(node)
    return Tree(nodes=nodes, by_id=by_id, by_path=by_path, roots=roots)


def visible(node: Node) -> bool:
    """True when the node and every ancestor would render."""
    current: Node | None = node
    while current is not None:
        if current.cls in LAYER_COLLECTORS and current.get("Enabled", True) is False:
            return False
        if current.is_gui and current.get("Visible", True) is False:
            return False
        current = current.parent
    return True


def apply_overrides(tree: Tree, show: list[str] = (), hide: list[str] = ()) -> None:
    """Forces Visible (or ScreenGui Enabled) for preview states, e.g. a hidden tab."""
    for selector, value in [(s, True) for s in show] + [(h, False) for h in hide]:
        matches = tree.find(selector)
        if not matches:
            raise KeyError(f"no node matches {selector!r}")
        for node in matches:
            key = "Enabled" if node.cls in LAYER_COLLECTORS else "Visible"
            node.raw[key] = value
