"""Offline preview renderer for capture-format instance trees.

This approximates Roblox's 2D renderer well enough to compare a build with a
reference image: backgrounds, UICorner, UIStroke (border and text), UIGradient,
ImageLabel scale types, text with TextScaled, ClipsDescendants, CanvasGroup and
ZIndex ordering. Positions come from the captured `Absolute*` properties.

It is not the engine. Fonts are substitutes, images need local copies of the
assets (`--assets`), scroll bars and rich-text styling are not drawn, and a
rotated parent does not rotate its children. Everything the preview could not
draw is listed in the report and masked out of comparisons.
"""

from __future__ import annotations

import math
import re
from dataclasses import dataclass, field
from pathlib import Path

import numpy as np
from PIL import Image, ImageDraw

from . import fonts, paint
from .tree import IMAGE_CLASSES, LAYER_COLLECTORS, TEXT_CLASSES, Node, Tree, visible

ASSET_ID = re.compile(r"(\d{3,})")
# "pixel" or "uv": the space in which a rotated linear gradient is projected.
GRADIENT_SPACE = "pixel"


@dataclass
class Report:
    painted: int = 0
    missing_assets: dict[str, list[str]] = field(default_factory=dict)
    fonts: dict[str, str] = field(default_factory=dict)
    notes: set[str] = field(default_factory=set)

    def as_dict(self) -> dict:
        return {
            "painted": self.painted,
            "missing_assets": {k: sorted(set(v)) for k, v in sorted(self.missing_assets.items())},
            "fonts": dict(sorted(self.fonts.items())),
            "notes": sorted(self.notes),
        }


class AssetStore:
    """Local image files for asset IDs: `<dir>/<id>.png|jpg|webp`, or a JSON map."""

    def __init__(self, sources=()):
        self.paths: dict[str, Path] = {}
        for source in sources or ():
            source = Path(source)
            if source.is_dir():
                for path in source.iterdir():
                    match = ASSET_ID.fullmatch(path.stem)
                    if match and path.suffix.lower() in (".png", ".jpg", ".jpeg", ".webp"):
                        self.paths[match.group(1)] = path
            elif source.suffix == ".json":
                import json

                for key, value in json.loads(source.read_text()).items():
                    match = ASSET_ID.search(str(key))
                    if match:
                        self.paths[match.group(1)] = (source.parent / value).resolve()
        self._cache: dict[str, Image.Image | None] = {}

    def get(self, content: str) -> Image.Image | None:
        match = ASSET_ID.search(content or "")
        if not match:
            return None
        key = match.group(1)
        if key not in self._cache:
            path = self.paths.get(key)
            self._cache[key] = Image.open(path).convert("RGBA") if path and path.exists() else None
        return self._cache[key]


def udim_px(udim, reference: float, scale: float) -> float:
    """Logical UDim against a canvas-pixel reference length."""
    return float(udim[0]) * reference + float(udim[1]) * scale


def stroke_thickness(stroke: Node, owner: Node, scale: float) -> float:
    """UIStroke thickness in canvas pixels.

    ScaledSize border thickness is a fraction of the owner's smaller absolute
    axis; FixedSize is logical pixels. Text outlines scale with font size
    instead (handled in `_paint_text`).
    """
    thickness = float(stroke.get("Thickness", 1) or 0)
    if stroke.get("StrokeSizingMode", "FixedSize") == "ScaledSize":
        w, h = owner.rect[2], owner.rect[3]
        return thickness * min(w, h) * scale
    return thickness * scale


class Renderer:
    def __init__(self, tree: Tree, scale: float = 1.0, assets: AssetStore | None = None, placeholders: bool = True):
        self.tree = tree
        self.scale = scale
        self.assets = assets or AssetStore()
        self.placeholders = placeholders
        self.report = Report()

    # ----------------------------------------------------------------- geometry
    def frame_of(self, node: Node, pad: float = 0.0) -> paint.Frame:
        x, y, w, h = node.rect
        s = self.scale
        return paint.Frame(x * s, y * s, w * s, h * s, float(node.get("AbsoluteRotation", 0) or 0), pad)

    def radii(self, node: Node, frame: paint.Frame) -> tuple[float, float, float, float]:
        corner = node.child_of_class("UICorner")
        if corner is None:
            return (0.0, 0.0, 0.0, 0.0)
        base = min(frame.w, frame.h)
        names = ("TopLeftRadius", "TopRightRadius", "BottomRightRadius", "BottomLeftRadius")
        fallback = corner.get("CornerRadius", (0.0, 8.0))
        return tuple(udim_px(corner.get(n, fallback) or fallback, base, self.scale) for n in names)  # type: ignore[return-value]

    def gradient_field(self, gradient: Node | None, frame: paint.Frame, px: np.ndarray, py: np.ndarray):
        """Colour multiplier (h, w, 3) and transparency (h, w) of a UIGradient.

        Linear: the sequence runs along `Rotation` (clockwise from left to
        right) and its ends snap to the element's edges, so t spans the
        element's projection onto that direction. `GRADIENT_SPACE` selects
        whether that projection is taken in pixels or in normalised UV space.
        """
        if gradient is None or gradient.get("Enabled", True) is False:
            return None, None
        kind = gradient.get("Type", "Linear")
        offset = gradient.get("Offset") or (0.0, 0.0)
        w, h = max(frame.w, 1e-6), max(frame.h, 1e-6)
        x = px - offset[0] * w
        y = py - offset[1] * h
        gradient_scale = max(float(gradient.get("Scale", 1) or 1), 0.001)
        angle = math.radians(float(gradient.get("Rotation", 0) or 0))
        c, s = math.cos(angle), math.sin(angle)
        if kind == "Radial":
            t = np.hypot(x, y) / ((w + h) / 4 * gradient_scale)
        elif kind == "Elliptical":
            t = np.hypot(x / (w / 2), y / (h / 2)) / gradient_scale
        elif kind == "Conical":
            t = ((np.degrees(np.arctan2(y, x)) - math.degrees(angle)) % 360) / 360
        else:
            if kind != "Linear":
                self.report.notes.add(f"UIGradient Type {kind} previewed as Linear")
            if GRADIENT_SPACE == "uv":
                x, y, w, h = x / w, y / h, 1.0, 1.0
            extent = abs(w * c) + abs(h * s)
            t = (x * c + y * s) / (extent * gradient_scale) + 0.5
        mode = gradient.get("TileMode", "Clamp")
        if mode == "Repeat":
            t = t % 1.0
        elif mode == "Mirror":
            t = 1 - np.abs((t % 2.0) - 1)
        else:
            t = np.clip(t, 0, 1)
        colors = gradient.get("Color") or [(0, (1, 1, 1)), (1, (1, 1, 1))]
        transparency = gradient.get("Transparency") or [(0, 0.0), (1, 0.0)]
        return paint.evaluate_sequence(colors, t), paint.evaluate_sequence(transparency, t)

    # ------------------------------------------------------------------- render
    def render(self, roots: list[Node] | None = None, width: int | None = None, height: int | None = None):
        roots = roots or [r for r in self.tree.roots if r.cls in LAYER_COLLECTORS]
        if width is None or height is None:
            sizes = [r.get("AbsoluteSize") or (0, 0) for r in roots]
            width = width or math.ceil(max(s[0] for s in sizes) * self.scale)
            height = height or math.ceil(max(s[1] for s in sizes) * self.scale)
        canvas = paint.new_canvas(width, height)
        unknown = np.zeros((height, width), dtype=bool)
        self.unknown = unknown
        clip = (0.0, 0.0, float(width), float(height))
        for root in sorted(roots, key=lambda r: (r.get("DisplayOrder", 0) or 0, r.order)):
            if root.get("Enabled", True) is False:
                continue
            gui_children = self._ordered([c for c in root.children if c.is_gui])
            if root.get("ZIndexBehavior", "Sibling") == "Global":
                self._draw_global(canvas, root, clip)
            else:
                for child in gui_children:
                    self._draw(canvas, child, clip)
        return canvas, unknown

    @staticmethod
    def _ordered(nodes: list[Node]) -> list[Node]:
        return sorted(nodes, key=lambda n: (n.get("ZIndex", 1) or 0, n.order))

    def _child_clip(self, node: Node, clip):
        if node.cls in ("ScrollingFrame", "CanvasGroup") or node.get("ClipsDescendants", False):
            if node.get("AbsoluteRotation", 0):
                self.report.notes.add("clipping by a rotated object uses its unrotated rectangle")
            f = self.frame_of(node)
            return (max(clip[0], f.x), max(clip[1], f.y), min(clip[2], f.x + f.w), min(clip[3], f.y + f.h))
        return clip

    def _draw(self, canvas: np.ndarray, node: Node, clip) -> None:
        if node.get("Visible", True) is False:
            return
        if node.cls == "CanvasGroup":
            self._draw_canvas_group(canvas, node, clip)
            return
        self._paint(canvas, node, clip)
        child_clip = self._child_clip(node, clip)
        if node.cls == "ScrollingFrame":
            self.report.notes.add("scroll bars are not drawn")
        for child in self._ordered([c for c in node.children if c.is_gui]):
            self._draw(canvas, child, child_clip)

    def _draw_global(self, canvas: np.ndarray, root: Node, clip) -> None:
        items: list[tuple[Node, tuple]] = []

        def collect(node: Node, current_clip):
            for child in node.children:
                if child.is_gui and child.get("Visible", True) is not False:
                    items.append((child, current_clip))
                    collect(child, self._child_clip(child, current_clip))

        collect(root, clip)
        if any(n.cls == "CanvasGroup" for n, _ in items):
            self.report.notes.add("CanvasGroup under ZIndexBehavior.Global is drawn without grouping")
        for node, node_clip in sorted(items, key=lambda item: (item[0].get("ZIndex", 1) or 0, item[0].order)):
            self._paint(canvas, node, node_clip)

    def _draw_canvas_group(self, canvas: np.ndarray, node: Node, clip) -> None:
        layer = paint.new_canvas(canvas.shape[1], canvas.shape[0])
        self._paint(layer, node, clip)
        inner = self._child_clip(node, clip)
        for child in self._ordered([c for c in node.children if c.is_gui]):
            self._draw(layer, child, inner)
        frame = self.frame_of(node)
        mask = np.zeros(canvas.shape[:2], dtype=np.float32)
        box = frame.clipped(canvas.shape[1], canvas.shape[0], clip)
        if box is None:
            return
        px, py = frame.local(box)
        mask[box[1]:box[3], box[0]:box[2]] = paint.coverage_inside(
            paint.rounded_sdf(px, py, frame.w, frame.h, self.radii(node, frame)))
        opacity = 1.0 - float(node.get("GroupTransparency", 0) or 0)
        tint = node.get("GroupColor3") or (1.0, 1.0, 1.0)
        paint.composite_canvas(canvas, layer, opacity, tint, mask)

    # -------------------------------------------------------------------- paint
    def _paint(self, canvas: np.ndarray, node: Node, clip) -> None:
        if not node.is_gui:
            return
        self.report.painted += 1
        frame = self.frame_of(node)
        strokes = [s for s in node.children_of_class("UIStroke") if s.get("Enabled", True) is not False]
        border_strokes = [s for s in strokes if s.get("ApplyStrokeMode", "Contextual") == "Border"
                          or node.cls not in TEXT_CLASSES]
        text_strokes = [s for s in strokes if s not in border_strokes]
        pad = max([stroke_thickness(s, node, self.scale) for s in border_strokes] + [0]) + 2
        box = paint.Frame(frame.x, frame.y, frame.w, frame.h, frame.rotation, pad).clipped(
            canvas.shape[1], canvas.shape[0], clip)
        if box is None:
            return
        px, py = frame.local(box)
        radii = self.radii(node, frame)
        sdf = paint.rounded_sdf(px, py, frame.w, frame.h, radii)
        inside = paint.coverage_inside(sdf)
        gradient = next((g for g in node.children_of_class("UIGradient") if g.get("Enabled", True) is not False), None)
        g_color, g_alpha = self.gradient_field(gradient, frame, px, py)

        background_t = float(node.get("BackgroundTransparency", 0) or 0)
        if background_t < 1:
            color = np.float32(node.get("BackgroundColor3") or (0.64, 0.64, 0.64))
            alpha = inside * (1 - background_t)
            if g_color is not None:
                color = color * g_color
                alpha = alpha * (1 - g_alpha)
            paint.composite(canvas, box, color, alpha)
            size = int(node.get("BorderSizePixel", 0) or 0)
            if size > 0 and node.child_of_class("UICorner") is None:
                ring = paint.coverage_band(paint.rounded_sdf(px, py, frame.w, frame.h, radii, miter=True), 0, size * self.scale)
                paint.composite(canvas, box, np.float32(node.get("BorderColor3") or (0.1, 0.16, 0.2)), ring * (1 - background_t))

        if node.cls in IMAGE_CLASSES:
            self._paint_image(canvas, node, frame, box, inside, g_color, g_alpha)
        if node.cls in TEXT_CLASSES:
            self._paint_text(canvas, node, frame, box, text_strokes, g_color, g_alpha, px, py)

        ordered = sorted(border_strokes, key=lambda s: (s.get("ZIndex", 1) or 0, s.order))
        for stroke in ordered:
            self._paint_border_stroke(canvas, node, stroke, frame, box, px, py, radii)

    def _paint_border_stroke(self, canvas, node, stroke, frame, box, px, py, radii) -> None:
        thickness = stroke_thickness(stroke, node, self.scale)
        if thickness <= 0:
            return
        offset = stroke.get("BorderOffset") or (0.0, 0.0)
        shift = udim_px(offset, min(frame.w, frame.h), self.scale)
        position = stroke.get("BorderStrokePosition", "Outer")
        low, high = {"Inner": (-thickness, 0.0), "Center": (-thickness / 2, thickness / 2)}.get(position, (0.0, thickness))
        miter = stroke.get("LineJoinMode", "Round") == "Miter"
        if stroke.get("LineJoinMode", "Round") == "Bevel":
            self.report.notes.add("UIStroke LineJoinMode.Bevel previewed as Round")
        distance = paint.rounded_sdf(px, py, frame.w, frame.h, radii, miter=miter) - shift
        alpha = paint.coverage_band(distance, low, high) * (1 - float(stroke.get("Transparency", 0) or 0))
        color = np.float32(stroke.get("Color") or (0, 0, 0))
        gradient = stroke.child_of_class("UIGradient")
        g_color, g_alpha = self.gradient_field(gradient, frame, px, py)
        if g_color is not None:
            color = color * g_color
            alpha = alpha * (1 - g_alpha)
        paint.composite(canvas, box, color, alpha)

    # -------------------------------------------------------------------- image
    def _paint_image(self, canvas, node, frame, box, inside, g_color, g_alpha) -> None:
        content = node.image_id()
        transparency = float(node.get("ImageTransparency", 0) or 0)
        if not content or transparency >= 1:
            return
        source = self.assets.get(content)
        w, h = max(1, round(frame.w)), max(1, round(frame.h))
        if source is None:
            self.report.missing_assets.setdefault(content, []).append(node.path)
            self._mark_unknown(box, inside)
            if self.placeholders:
                # An outline only, so the missing image does not tint what is under it.
                distance = paint.rounded_sdf(*frame.local(box), frame.w, frame.h, self.radii(node, frame))
                paint.composite(canvas, box, np.float32([1, 0, 1]), paint.coverage_band(distance, -1.5, 0) * 0.8)
            return
        offset = node.get("ImageRectOffset") or (0, 0)
        rect_size = node.get("ImageRectSize") or (0, 0)
        if rect_size[0] > 0 and rect_size[1] > 0:
            source = source.crop((int(offset[0]), int(offset[1]), int(offset[0] + rect_size[0]), int(offset[1] + rect_size[1])))
        resample = Image.NEAREST if node.get("ResampleMode", "Default") == "Pixelated" else Image.BILINEAR
        layer = self._place_image(node, source, w, h, resample)
        if frame.rotation % 360:
            layer = layer.rotate(-frame.rotation, resample=Image.BICUBIC, expand=True)
        rgb, alpha = paint.image_to_straight(layer)
        # Position the layer centred on the frame, then crop to the paint box.
        cx, cy = frame.x + frame.w / 2, frame.y + frame.h / 2
        left, top = round(cx - layer.width / 2), round(cy - layer.height / 2)
        full = np.zeros((box[3] - box[1], box[2] - box[0], 4), dtype=np.float32)
        sx0, sy0 = max(box[0] - left, 0), max(box[1] - top, 0)
        sx1, sy1 = min(box[2] - left, layer.width), min(box[3] - top, layer.height)
        if sx1 <= sx0 or sy1 <= sy0:
            return
        dx0, dy0 = left + sx0 - box[0], top + sy0 - box[1]
        full[dy0:dy0 + sy1 - sy0, dx0:dx0 + sx1 - sx0, :3] = rgb[sy0:sy1, sx0:sx1]
        full[dy0:dy0 + sy1 - sy0, dx0:dx0 + sx1 - sx0, 3] = alpha[sy0:sy1, sx0:sx1]
        color = full[..., :3] * np.float32(node.get("ImageColor3") or (1, 1, 1))
        a = full[..., 3] * inside * (1 - transparency)
        if g_color is not None:
            color = color * g_color
            a = a * (1 - g_alpha)
        paint.composite(canvas, box, color, a)

    def _place_image(self, node: Node, source: Image.Image, w: int, h: int, resample) -> Image.Image:
        mode = node.get("ScaleType", "Stretch")
        out = Image.new("RGBA", (w, h), (0, 0, 0, 0))
        sw, sh = source.size
        if mode == "Fit" or mode == "Crop":
            factor = min(w / sw, h / sh) if mode == "Fit" else max(w / sw, h / sh)
            tw, th = max(1, round(sw * factor)), max(1, round(sh * factor))
            scaled = source.resize((tw, th), resample)
            out.alpha_composite(scaled, ((w - tw) // 2, (h - th) // 2)) if mode == "Fit" else out.paste(
                scaled.crop(((tw - w) // 2, (th - h) // 2, (tw - w) // 2 + w, (th - h) // 2 + h)), (0, 0))
            return out
        if mode == "Tile":
            tile = node.get("TileSize") or ((1.0, 0.0), (1.0, 0.0))
            tw = max(1, round(udim_px(tile[0], w, self.scale)))
            th = max(1, round(udim_px(tile[1], h, self.scale)))
            cell = source.resize((tw, th), resample)
            for y in range(0, h, th):
                for x in range(0, w, tw):
                    out.paste(cell, (x, y))
            return out
        if mode == "Slice":
            center = node.get("SliceCenter") or (0, 0, 0, 0)
            if center[2] - center[0] > 0 and center[3] - center[1] > 0:
                return nine_slice(source, center, w, h, float(node.get("SliceScale", 1) or 1) * self.scale, resample)
        return source.resize((w, h), resample)

    def _mark_unknown(self, box, coverage) -> None:
        region = self.unknown[box[1]:box[3], box[0]:box[2]]
        region |= coverage > 0.5

    # --------------------------------------------------------------------- text
    def _paint_text(self, canvas, node, frame, box, strokes, g_color, g_alpha, px, py) -> None:
        text = str(node.get("Text", "") or "")
        transparency = float(node.get("TextTransparency", 0) or 0)
        # UIStroke opacity is independent of TextTransparency, so a label with
        # invisible text can still draw a "hollow" outline layer.
        if not text or (transparency >= 1 and not strokes):
            return
        if "\ue002" in text:
            # Roblox fonts draw U+E002 as the Robux icon; substitutes have no such glyph.
            self.report.notes.add("U+E002 (Robux icon glyph) previewed as R$")
            text = text.replace("\ue002", "R$")
        if node.get("RichText"):
            if re.search(r"<[^>]+>", text):
                self.report.notes.add("rich-text tags are stripped in previews")
            text = re.sub(r"<[^>]+>", "", text)
            text = text.replace("&lt;", "<").replace("&gt;", ">").replace("&amp;", "&").replace("&quot;", '"').replace("&apos;", "'")
        if frame.rotation % 360:
            self.report.notes.add("rotated text is drawn unrotated")
        s = self.scale
        face = node.get("FontFace") or {"family": "", "weight": "Regular", "style": "Normal"}
        path, note = fonts.resolve(face["family"])
        self.report.fonts[fonts.family_stem(face["family"]) or "default"] = note
        padding = node.child_of_class("UIPadding")
        left = top = right = bottom = 0.0
        if padding is not None:
            left = udim_px(padding.get("PaddingLeft") or (0, 0), frame.w, s)
            right = udim_px(padding.get("PaddingRight") or (0, 0), frame.w, s)
            top = udim_px(padding.get("PaddingTop") or (0, 0), frame.h, s)
            bottom = udim_px(padding.get("PaddingBottom") or (0, 0), frame.h, s)
        bw, bh = frame.w - left - right, frame.h - top - bottom
        if bw <= 1 or bh <= 1:
            return
        line_height = float(node.get("LineHeight", 1) or 1)
        wrap = bool(node.get("TextWrapped")) or bool(node.get("TextScaled"))
        if node.get("TextScaled"):
            constraint = node.child_of_class("UITextSizeConstraint")
            high = int(constraint.get("MaxTextSize", 100)) if constraint else 100
            low = int(constraint.get("MinTextSize", 1)) if constraint else 1
            size = fit_text_size(text, face, bw, bh, s, line_height, low, min(high, 100))
        else:
            size = int(node.get("TextSize", 14) or 14)
        font = fonts.load(face["family"], face["weight"], max(1, round(size * s)))
        lines = wrap_lines(text, font, bw) if wrap else text.split("\n")
        mask_w, mask_h = box[2] - box[0], box[3] - box[1]
        fill_mask = Image.new("L", (mask_w, mask_h), 0)
        line_px = size * s * line_height
        block = line_px * len(lines)
        y_align = node.get("TextYAlignment", "Center")
        x_align = node.get("TextXAlignment", "Center")
        y0 = frame.y + top + {"Top": 0.0, "Bottom": bh - block}.get(y_align, (bh - block) / 2)
        positions = []
        for index, line in enumerate(lines):
            width = font.getlength(line)
            x = frame.x + left + {"Left": 0.0, "Right": bw - width}.get(x_align, (bw - width) / 2)
            y = y0 + line_px * (index + 0.5)
            positions.append((x - box[0], y - box[1], line))
        draw = ImageDraw.Draw(fill_mask)
        for x, y, line in positions:
            draw.text((x, y), line, fill=255, font=font, anchor="lm")
        fill = np.asarray(fill_mask, dtype=np.float32) / 255
        for stroke in sorted(strokes, key=lambda st: (st.get("ZIndex", 1) or 0, st.order)):
            if stroke.get("StrokeSizingMode", "FixedSize") == "ScaledSize":
                # On text, ScaledSize is relative to the font size.
                width = max(1, round(float(stroke.get("Thickness", 1) or 0) * size * s))
            else:
                width = max(1, round(stroke_thickness(stroke, node, s)))
            stroke_mask = Image.new("L", (mask_w, mask_h), 0)
            sdraw = ImageDraw.Draw(stroke_mask)
            for x, y, line in positions:
                sdraw.text((x, y), line, fill=255, font=font, anchor="lm", stroke_width=width, stroke_fill=255)
            alpha = np.asarray(stroke_mask, dtype=np.float32) / 255 * (1 - float(stroke.get("Transparency", 0) or 0))
            color = np.float32(stroke.get("Color") or (0, 0, 0))
            sg_color, sg_alpha = self.gradient_field(stroke.child_of_class("UIGradient"), frame, px, py)
            if sg_color is not None:
                color = color * sg_color
                alpha = alpha * (1 - sg_alpha)
            paint.composite(canvas, box, color, alpha)
        color = np.float32(node.get("TextColor3") or (0.1, 0.1, 0.1))
        alpha = fill * (1 - transparency)
        if g_color is not None:
            color = color * g_color
            alpha = alpha * (1 - g_alpha)
        paint.composite(canvas, box, color, alpha)


def wrap_lines(text: str, font, width: float) -> list[str]:
    lines: list[str] = []
    for paragraph in text.split("\n"):
        words = paragraph.split(" ")
        current = ""
        for word in words:
            candidate = word if not current else current + " " + word
            if current and font.getlength(candidate) > width:
                lines.append(current)
                current = word
            else:
                current = candidate
        lines.append(current)
    return lines


def fit_text_size(text, face, width, height, scale, line_height, low=1, high=100) -> int:
    """Largest integer TextSize whose wrapped text fits, as TextScaled does."""
    def fits(size: int) -> bool:
        font = fonts.load(face["family"], face["weight"], max(1, round(size * scale)))
        lines = wrap_lines(text, font, width)
        widest = max(font.getlength(line) for line in lines)
        if widest > width:
            return False
        return len(lines) * size * scale * line_height <= height + 0.5

    best = low
    lo, hi = low, high
    while lo <= hi:
        mid = (lo + hi) // 2
        if fits(mid):
            best, lo = mid, mid + 1
        else:
            hi = mid - 1
    return best


def nine_slice(source: Image.Image, center, w: int, h: int, slice_scale: float, resample) -> Image.Image:
    """Corners keep their size (times SliceScale), edges stretch one way, the centre both."""
    sw, sh = source.size
    x0, y0, x1, y1 = (int(round(v)) for v in center)
    left, top, right, bottom = x0, y0, sw - x1, sh - y1
    dl, dt, dr, db = (round(v * slice_scale) for v in (left, top, right, bottom))
    total_x, total_y = dl + dr, dt + db
    if total_x > w:
        factor = w / total_x
        dl, dr = round(dl * factor), w - round(dl * factor)
    if total_y > h:
        factor = h / total_y
        dt, db = round(dt * factor), h - round(dt * factor)
    out = Image.new("RGBA", (w, h), (0, 0, 0, 0))
    src_x = [0, x0, x1, sw]
    src_y = [0, y0, y1, sh]
    dst_x = [0, dl, w - dr, w]
    dst_y = [0, dt, h - db, h]
    for i in range(3):
        for j in range(3):
            sx0, sx1, sy0, sy1 = src_x[i], src_x[i + 1], src_y[j], src_y[j + 1]
            tx0, tx1, ty0, ty1 = dst_x[i], dst_x[i + 1], dst_y[j], dst_y[j + 1]
            if sx1 <= sx0 or sy1 <= sy0 or tx1 <= tx0 or ty1 <= ty0:
                continue
            out.paste(source.crop((sx0, sy0, sx1, sy1)).resize((tx1 - tx0, ty1 - ty0), resample), (tx0, ty0))
    return out


def render_tree(tree: Tree, scale: float = 1.0, assets: AssetStore | None = None, size=None, placeholders=True):
    renderer = Renderer(tree, scale, assets, placeholders)
    canvas, unknown = renderer.render(width=size[0] if size else None, height=size[1] if size else None)
    return canvas, unknown, renderer.report


def visible_gui_nodes(tree: Tree) -> list[Node]:
    return [n for n in tree.nodes if n.is_gui and visible(n)]


def load_image(path: str | Path) -> Image.Image:
    return Image.open(path).convert("RGB")
