"""Procedural UI image pieces: original art for what native UI cannot draw.

Build shapes, strokes, gradients and text natively first. Use pieces for
textures and decorations: studded or striped patterns, glows, sun rays, soft
shadows, and bevelled panels whose look UIStroke/UIGradient cannot produce.
Each piece is rendered at `scale` times its logical size (2x by default),
alpha-bled so edges do not darken after upload, and recorded in a manifest
with the ImageLabel settings that use it correctly (ScaleType, SliceCenter,
SliceScale, TileSize, whether it is a white master for ImageColor3).

Piece spec (JSON):

    {"scale": 2, "pieces": [
      {"name": "panel_gold", "type": "panel", "size": [96, 96], "radius": 16,
       "fill": [[0, "#ffe066"], [0.55, "#ffc800"], [0.56, "#ffaa00"], [1, "#e28f00"]],
       "borders": [{"color": "#1d1d1d", "width": 4}, {"color": "#ffffff", "width": 2, "opacity": 0.5}],
       "gloss": {"opacity": 0.3, "height": 0.45}},
      {"name": "studs", "type": "studs", "cell": 24, "count": [4, 2]},
      {"name": "shadow", "type": "shadow", "size": [64, 64], "radius": 12, "blur": 8, "opacity": 0.45}
    ]}

Fills are vertical: time 0 is the top edge. Border widths, radii, blur and
offsets are logical pixels. Keep pieces at or under 512 px per side and minor
pieces under 256 px (Roblox performance guidance); 1024 px is the commonly
reported practical maximum per image.
"""

from __future__ import annotations

import json
import math
from pathlib import Path

import numpy as np
from PIL import Image

from . import paint


def _sequence(fill, t: np.ndarray) -> np.ndarray:
    if isinstance(fill, str):
        return np.broadcast_to(np.float32(paint.hex_color(fill)), t.shape + (3,)).copy()
    points = [(float(time), paint.hex_color(color)) for time, color in fill]
    return paint.evaluate_sequence(points, t)


def _box_blur(alpha: np.ndarray, radius: int) -> np.ndarray:
    if radius <= 0:
        return alpha
    kernel = 2 * radius + 1
    out = alpha
    for _ in range(3):  # three box passes approximate a Gaussian
        padded = np.pad(out, radius, mode="constant")
        summed = padded.cumsum(0).cumsum(1)
        summed = np.pad(summed, ((1, 0), (1, 0)))
        out = (summed[kernel:, kernel:] - summed[:-kernel, kernel:] - summed[kernel:, :-kernel] + summed[:-kernel, :-kernel]) / kernel ** 2
    return out.astype(np.float32)


def bleed(rgba: np.ndarray, passes: int = 16) -> np.ndarray:
    """Copies edge colours into fully transparent pixels.

    Bilinear filtering mixes a transparent pixel's colour into visible edges;
    Roblox documents that transparent pixels become black on upload, which
    shows as dark fringes. Bled colour keeps fringes the edge's own colour.
    """
    rgb = rgba[..., :3].copy()
    known = rgba[..., 3] > 0.0
    if not known.any():
        return rgba
    for _ in range(passes):
        if known.all():
            break
        total = np.zeros_like(rgb)
        count = np.zeros(known.shape, dtype=np.float32)
        for dy in (-1, 0, 1):
            for dx in (-1, 0, 1):
                if dx == 0 and dy == 0:
                    continue
                shifted_known = np.roll(np.roll(known, dy, 0), dx, 1)
                shifted_rgb = np.roll(np.roll(rgb, dy, 0), dx, 1)
                total += shifted_rgb * shifted_known[..., None]
                count += shifted_known
        grow = (~known) & (count > 0)
        rgb[grow] = total[grow] / count[grow][:, None]
        known = known | grow
    rgb[~known] = rgb[known].mean(0)
    out = rgba.copy()
    out[..., :3] = rgb
    return out


def _over(dest: np.ndarray, color: np.ndarray, alpha: np.ndarray) -> None:
    """Straight-alpha source-over into a straight RGBA float image."""
    a = alpha[..., None]
    out_a = a + dest[..., 3:] * (1 - a)
    rgb = (color * a + dest[..., :3] * dest[..., 3:] * (1 - a)) / np.maximum(out_a, 1e-6)
    dest[..., :3] = np.where(out_a > 1e-6, rgb, dest[..., :3])
    dest[..., 3:] = out_a


def _shape_sdf(w: float, h: float, radius: float, margin: float):
    W, H = int(math.ceil(w + 2 * margin)), int(math.ceil(h + 2 * margin))
    frame = paint.Frame(margin, margin, w, h)
    px, py = frame.local((0, 0, W, H))
    return W, H, px, py


def render_panel(spec: dict, scale: float) -> tuple[np.ndarray, dict]:
    w, h = (v * scale for v in spec["size"])
    radius = spec.get("radius", 12) * scale
    if spec.get("type") == "pill":
        radius = min(w, h) / 2
    borders = spec.get("borders", [])
    border_total = sum(b["width"] for b in borders) * scale
    shadow = spec.get("shadow")
    margin = border_total
    if shadow:
        margin += (shadow.get("blur", 6) * 2 + max(abs(v) for v in shadow.get("offset", [0, 4]))) * scale
    margin = math.ceil(margin + 1)
    W, H, px, py = _shape_sdf(w, h, radius, margin)
    image = np.zeros((H, W, 4), dtype=np.float32)
    radii = (radius,) * 4
    outer_sdf = paint.rounded_sdf(px, py, w, h, radii) - border_total
    if shadow:
        sx, sy = (v * scale for v in shadow.get("offset", [0, 4]))
        frame = paint.Frame(margin + sx, margin + sy, w, h)
        spx, spy = frame.local((0, 0, W, H))
        shadow_alpha = paint.coverage_inside(paint.rounded_sdf(spx, spy, w, h, radii) - border_total)
        shadow_alpha = _box_blur(shadow_alpha, int(round(shadow.get("blur", 6) * scale / 2)))
        _over(image, np.float32(paint.hex_color(shadow.get("color", "#000000"))), shadow_alpha * shadow.get("opacity", 0.4))
    inside = paint.coverage_inside(paint.rounded_sdf(px, py, w, h, radii))
    t = np.clip((py + h / 2) / max(h, 1e-6), 0, 1)
    fill = spec.get("fill", "#ffffff")
    _over(image, _sequence(fill, t), inside * (1 - spec.get("transparency", 0)))
    gloss = spec.get("gloss")
    if gloss:
        depth = gloss.get("height", 0.45)
        fade = np.clip(1 - t / max(depth, 1e-6), 0, 1) ** gloss.get("falloff", 1.5)
        inner = paint.coverage_inside(paint.rounded_sdf(px, py, w, h, radii) + gloss.get("inset", 2) * scale)
        _over(image, np.float32([1, 1, 1]), inner * fade * gloss.get("opacity", 0.3))
    # Borders: the first is outermost; each ring sits outside the shape.
    offset = border_total
    distance = paint.rounded_sdf(px, py, w, h, radii)
    for border in borders:
        width = border["width"] * scale
        ring = paint.coverage_band(distance, offset - width, offset)
        _over(image, np.float32(paint.hex_color(border["color"])), ring * border.get("opacity", 1.0))
        offset -= width
    for inner_border in spec.get("innerBorders", []):
        width = inner_border["width"] * scale
        ring = paint.coverage_band(distance, -width - inner_border.get("inset", 0) * scale, -inner_border.get("inset", 0) * scale)
        _over(image, np.float32(paint.hex_color(inner_border["color"])), ring * inner_border.get("opacity", 1.0))
    edge = int(math.ceil(margin + radius + 1))  # margin already includes borders and shadow
    x0, x1 = edge, W - edge
    y0, y1 = edge, H - edge
    # A pill's radius uses its whole height: slice through a 2 px middle band
    # so it still stretches along its length.
    if x1 - x0 < 2:
        x0, x1 = W // 2 - 1, W // 2 + 1
    if y1 - y0 < 2:
        y0, y1 = H // 2 - 1, H // 2 + 1
    use = {"ScaleType": "Slice", "SliceCenter": [x0, y0, x1, y1], "SliceScale": round(1 / scale, 4)}
    use["note"] = (f"art extends {margin / scale:.1f} logical px beyond the shape on each side (borders/shadow); "
                   "size the ImageLabel that much larger than the shape or set the shape's Size to include it")
    return image, use


def render_studs(spec: dict, scale: float) -> tuple[np.ndarray, dict]:
    cell = spec.get("cell", 24) * scale
    cols, rows = spec.get("count", [4, 1])
    W, H = int(round(cell * cols)), int(round(cell * rows))
    ys, xs = np.mgrid[0:H, 0:W].astype(np.float32) + 0.5
    cx = (xs % cell) - cell / 2
    cy = (ys % cell) - cell / 2
    stud = spec.get("stud", 0.62) * cell / 2
    base = np.float32(paint.hex_color(spec.get("color", "#ffffff")))
    shade = spec.get("shade", 0.28)
    image = np.zeros((H, W, 4), dtype=np.float32)
    if spec.get("background", True):
        image[..., :3] = base * (1 - shade * 0.35)
        image[..., 3] = spec.get("backgroundOpacity", 1.0)
    # Shadow of each stud (offset away from the light), then the stud with a lit rim.
    sx, sy = (v * cell for v in spec.get("shadowOffset", [0.05, 0.05]))
    square = spec.get("shape", "round") == "square"

    def distance(x, y):
        return (np.maximum(np.abs(x), np.abs(y)) if square else np.hypot(x, y)) - stud

    _over(image, base * (1 - shade * 1.6), paint.coverage_inside(distance(cx - sx, cy - sy)) * spec.get("shadowOpacity", 0.9))
    d = distance(cx, cy)
    lx, ly = -np.sign(sx) if sx else -1.0, -np.sign(sy) if sy else -1.0
    toward = (cx * lx + cy * ly) / (2 * stud + 1e-6)
    light = np.clip(0.5 + toward * 0.5, 0, 1)
    color = base[None, None, :] * (1 - shade + shade * light[..., None])
    _over(image, color, paint.coverage_inside(d) * spec.get("studOpacity", 1.0))
    rim = paint.coverage_band(d, -cell * 0.06, 0) * np.clip(toward, 0, 1)
    _over(image, np.float32([1, 1, 1]), rim * spec.get("rimOpacity", 0.6))
    tile = [0, cell / scale, 0, cell / scale]
    return image, {"ScaleType": "Tile", "TileSize": [0, cols * cell / scale, 0, rows * cell / scale],
                   "TileSizeOneCell": tile, "tintable": True,
                   "note": "white master: tint with ImageColor3 and fade with ImageTransparency (the capture uses 0.5)"}


def render_stripes(spec: dict, scale: float) -> tuple[np.ndarray, dict]:
    w, h = (int(round(v * scale)) for v in spec.get("size", [64, 64]))
    period = spec.get("period", 16) * scale
    width = spec.get("width", 8) * scale
    ys, xs = np.mgrid[0:h, 0:w].astype(np.float32) + 0.5
    phase = (xs + ys) % period  # 45 degrees; tileable when size is a multiple of period
    alpha = paint.coverage_band(phase, 0, width) * spec.get("opacity", 0.35)
    image = np.zeros((h, w, 4), dtype=np.float32)
    _over(image, np.float32(paint.hex_color(spec.get("color", "#ffffff"))), alpha)
    return image, {"ScaleType": "Tile", "TileSize": [0, w / scale, 0, h / scale], "tintable": True}


def render_glow(spec: dict, scale: float) -> tuple[np.ndarray, dict]:
    w, h = (int(round(v * scale)) for v in spec.get("size", [128, 128]))
    ys, xs = np.mgrid[0:h, 0:w].astype(np.float32) + 0.5
    r = np.hypot((xs - w / 2) / (w / 2), (ys - h / 2) / (h / 2))
    alpha = np.clip(1 - r, 0, 1) ** spec.get("falloff", 2.0) * spec.get("opacity", 1.0)
    image = np.zeros((h, w, 4), dtype=np.float32)
    _over(image, np.float32(paint.hex_color(spec.get("color", "#ffffff"))), alpha)
    return image, {"ScaleType": "Stretch", "tintable": True}


def render_rays(spec: dict, scale: float) -> tuple[np.ndarray, dict]:
    w, h = (int(round(v * scale)) for v in spec.get("size", [256, 256]))
    ys, xs = np.mgrid[0:h, 0:w].astype(np.float32) + 0.5
    angle = np.arctan2(ys - h / 2, xs - w / 2)
    count = spec.get("count", 12)
    wave = (np.cos(angle * count) + 1) / 2
    r = np.hypot((xs - w / 2) / (w / 2), (ys - h / 2) / (h / 2))
    alpha = np.clip((wave - 0.5) * 6, 0, 1) * np.clip(1 - r, 0, 1) ** 0.8 * spec.get("opacity", 0.6)
    image = np.zeros((h, w, 4), dtype=np.float32)
    _over(image, np.float32(paint.hex_color(spec.get("color", "#ffffff"))), alpha)
    return image, {"ScaleType": "Stretch", "tintable": True, "note": "rotate with a looping Rotation tween for a spinning burst"}


def render_shadow(spec: dict, scale: float) -> tuple[np.ndarray, dict]:
    shadow = {"offset": [0, 0], "blur": spec.get("blur", 8), "opacity": spec.get("opacity", 0.45),
              "color": spec.get("color", "#000000")}
    image, use = render_panel({"size": spec.get("size", [64, 64]), "radius": spec.get("radius", 12), "fill": "#000000",
                               "transparency": 1.0, "shadow": shadow}, scale)
    use["note"] = "place behind the element (lower ZIndex), slightly offset; prefer UIShadow where it is available"
    return image, use


RENDERERS = {
    "panel": render_panel, "pill": render_panel, "studs": render_studs, "stripes": render_stripes,
    "glow": render_glow, "rays": render_rays, "shadow": render_shadow,
}


def build(spec: dict, out_dir: Path) -> dict:
    """Renders every piece in `spec` to PNGs and writes manifest.json."""
    out_dir = Path(out_dir)
    out_dir.mkdir(parents=True, exist_ok=True)
    scale = float(spec.get("scale", 2))
    manifest = {"scale": scale, "pieces": {}}
    for piece in spec["pieces"]:
        kind = piece.get("type", "panel")
        if kind not in RENDERERS:
            raise ValueError(f"unknown piece type {kind!r}; choose from {sorted(RENDERERS)}")
        image, use = RENDERERS[kind](piece, scale)
        image = bleed(np.clip(image, 0, 1))
        h, w = image.shape[:2]
        if max(w, h) > 1024:
            raise ValueError(f"{piece['name']}: {w}x{h} exceeds 1024 px; lower `scale` or split the piece")
        name = piece["name"]
        path = out_dir / f"{name}.png"
        Image.fromarray(np.clip(image * 255 + 0.5, 0, 255).astype(np.uint8), "RGBA").save(path)
        manifest["pieces"][name] = {"file": path.name, "type": kind, "pixels": [w, h],
                                    "logical": [round(w / scale, 2), round(h / scale, 2)], "use": use}
    (out_dir / "manifest.json").write_text(json.dumps(manifest, indent=2) + "\n")
    return manifest
