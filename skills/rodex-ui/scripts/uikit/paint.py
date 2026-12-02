"""Anti-aliased paint primitives on premultiplied float RGBA canvases.

Shapes are signed-distance fields evaluated at pixel centres, so rounded
corners, strokes and rotation share one code path. A canvas is a float32
array (H, W, 4) holding premultiplied RGB and alpha in 0..1.
"""

from __future__ import annotations

import math
from typing import Sequence

import numpy as np
from PIL import Image

Color = tuple[float, float, float]


def new_canvas(width: int, height: int) -> np.ndarray:
    return np.zeros((height, width, 4), dtype=np.float32)


def hex_color(text: str) -> Color:
    text = text.lstrip("#")
    if len(text) != 6:
        raise ValueError(f"expected #rrggbb, got {text!r}")
    return tuple(int(text[i:i + 2], 16) / 255 for i in (0, 2, 4))  # type: ignore[return-value]


def to_hex(color: Sequence[float]) -> str:
    return "#" + "".join(f"{max(0, min(255, round(c * 255))):02x}" for c in color[:3])


class Frame:
    """Local coordinates of a (possibly rotated) rectangle on a canvas.

    `x, y, w, h` are canvas pixels of the unrotated rectangle; `rotation`
    is clockwise degrees about its centre (Roblox's convention on screen).
    """

    def __init__(self, x: float, y: float, w: float, h: float, rotation: float = 0.0, pad: float = 0.0):
        self.x, self.y, self.w, self.h, self.rotation = x, y, w, h, rotation
        cx, cy = x + w / 2, y + h / 2
        if rotation % 360:
            angle = math.radians(rotation)
            half = 0.5 * (abs(w * math.cos(angle)) + abs(h * math.sin(angle))), 0.5 * (
                abs(w * math.sin(angle)) + abs(h * math.cos(angle)))
        else:
            half = (w / 2, h / 2)
        self.bounds = (
            math.floor(cx - half[0] - pad - 1), math.floor(cy - half[1] - pad - 1),
            math.ceil(cx + half[0] + pad + 1), math.ceil(cy + half[1] + pad + 1),
        )

    def clipped(self, canvas_w: int, canvas_h: int, clip=None):
        x0, y0, x1, y1 = self.bounds
        x0, y0 = max(x0, 0), max(y0, 0)
        x1, y1 = min(x1, canvas_w), min(y1, canvas_h)
        if clip is not None:
            x0, y0 = max(x0, math.floor(clip[0])), max(y0, math.floor(clip[1]))
            x1, y1 = min(x1, math.ceil(clip[2])), min(y1, math.ceil(clip[3]))
        if x1 <= x0 or y1 <= y0:
            return None
        return x0, y0, x1, y1

    def local(self, box) -> tuple[np.ndarray, np.ndarray]:
        """Pixel-centre coordinates relative to the rectangle's centre, unrotated."""
        x0, y0, x1, y1 = box
        xs = np.arange(x0, x1, dtype=np.float32) + 0.5 - (self.x + self.w / 2)
        ys = np.arange(y0, y1, dtype=np.float32) + 0.5 - (self.y + self.h / 2)
        px, py = np.meshgrid(xs, ys)
        if self.rotation % 360:
            angle = math.radians(-self.rotation)
            c, s = math.cos(angle), math.sin(angle)
            px, py = px * c - py * s, px * s + py * c
        return px, py


def corner_radii(radii, w: float, h: float) -> tuple[float, float, float, float]:
    """Clamps (top-left, top-right, bottom-right, bottom-left) radii like a renderer must."""
    limit = min(w, h) / 2
    return tuple(max(0.0, min(float(r), limit)) for r in radii)  # type: ignore[return-value]


def rounded_sdf(px: np.ndarray, py: np.ndarray, w: float, h: float, radii, miter: bool = False) -> np.ndarray:
    """Signed distance to a rounded rectangle centred at 0 (negative inside)."""
    tl, tr, br, bl = corner_radii(radii, w, h)
    r = np.where(px < 0, np.where(py < 0, tl, bl), np.where(py < 0, tr, br)).astype(np.float32)
    qx = np.abs(px) - w / 2 + r
    qy = np.abs(py) - h / 2 + r
    outside = np.hypot(np.maximum(qx, 0), np.maximum(qy, 0))
    if miter:
        outside = np.maximum(np.maximum(qx, 0), np.maximum(qy, 0))
    return np.minimum(np.maximum(qx, qy), 0) + outside - r


def coverage_band(distance: np.ndarray, low: float, high: float) -> np.ndarray:
    """Anti-aliased coverage of pixels whose distance lies in [low, high]."""
    return np.clip(np.minimum(distance - low, high - distance) + 0.5, 0.0, 1.0).astype(np.float32)


def coverage_inside(distance: np.ndarray) -> np.ndarray:
    return np.clip(0.5 - distance, 0.0, 1.0).astype(np.float32)


def evaluate_sequence(keypoints, t: np.ndarray) -> np.ndarray:
    """Piecewise-linear ColorSequence/NumberSequence evaluation at times `t`."""
    points = sorted(keypoints, key=lambda k: k[0])
    times = np.array([p[0] for p in points], dtype=np.float32)
    values = np.array([p[1] for p in points], dtype=np.float32)
    if values.ndim == 1:
        return np.interp(t, times, values).astype(np.float32)
    return np.stack([np.interp(t, times, values[:, c]) for c in range(values.shape[1])], axis=-1).astype(np.float32)


def composite(canvas: np.ndarray, box, color: np.ndarray, alpha: np.ndarray, clip_mask: np.ndarray | None = None) -> None:
    """Source-over of straight `color` (h, w, 3) or (3,) with `alpha` (h, w) into `canvas`."""
    x0, y0, x1, y1 = box
    if clip_mask is not None:
        alpha = alpha * clip_mask[y0:y1, x0:x1]
    region = canvas[y0:y1, x0:x1]
    a = alpha[..., None]
    source = np.broadcast_to(np.asarray(color, dtype=np.float32), region[..., :3].shape) * a
    region[..., :3] = source + region[..., :3] * (1 - a)
    region[..., 3:] = a + region[..., 3:] * (1 - a)


def composite_canvas(dest: np.ndarray, src: np.ndarray, opacity: float = 1.0, tint: Color = (1, 1, 1),
                     mask: np.ndarray | None = None) -> None:
    """Source-over of a premultiplied canvas onto another (CanvasGroup)."""
    factor = opacity if mask is None else opacity * mask[..., None]
    rgb = src[..., :3] * np.asarray(tint, dtype=np.float32) * factor
    alpha = src[..., 3:] * factor
    dest[..., :3] = rgb + dest[..., :3] * (1 - alpha)
    dest[..., 3:] = alpha + dest[..., 3:] * (1 - alpha)


def to_image(canvas: np.ndarray, backdrop: Color | None = None) -> Image.Image:
    alpha = canvas[..., 3:]
    if backdrop is not None:
        rgb = canvas[..., :3] + np.asarray(backdrop, dtype=np.float32) * (1 - alpha)
        return Image.fromarray(np.clip(rgb * 255 + 0.5, 0, 255).astype(np.uint8), "RGB")
    straight = np.where(alpha > 1e-6, canvas[..., :3] / np.maximum(alpha, 1e-6), 0)
    rgba = np.concatenate([straight, alpha], axis=-1)
    return Image.fromarray(np.clip(rgba * 255 + 0.5, 0, 255).astype(np.uint8), "RGBA")


def image_to_straight(image: Image.Image) -> tuple[np.ndarray, np.ndarray]:
    array = np.asarray(image.convert("RGBA"), dtype=np.float32) / 255
    return array[..., :3], array[..., 3]
