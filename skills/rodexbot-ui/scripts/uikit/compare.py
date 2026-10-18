"""Compare a preview render with a reference screenshot.

`scored` covers only pixels the preview fully owns: where the render is opaque
and no unavailable image asset was drawn. `all_opaque_ui` also includes pixels
under missing images, so it shows how much those images matter. Colour error is CIE76 delta E in Lab
(about 2.3 is a just-noticeable difference; under 10 reads as the same colour
at a glance). Structure is SSIM on luminance. Both are reported for the whole
scored area and per visible node, so the worst regions can be fixed first.
"""

from __future__ import annotations

import numpy as np
from PIL import Image, ImageDraw

from .tree import Node


def srgb_to_lab(rgb: np.ndarray) -> np.ndarray:
    """(…, 3) sRGB 0..1 -> CIE Lab (D65)."""
    linear = np.where(rgb <= 0.04045, rgb / 12.92, ((rgb + 0.055) / 1.055) ** 2.4)
    matrix = np.array([[0.4124564, 0.3575761, 0.1804375],
                       [0.2126729, 0.7151522, 0.0721750],
                       [0.0193339, 0.1191920, 0.9503041]], dtype=np.float32)
    xyz = linear @ matrix.T / np.array([0.95047, 1.0, 1.08883], dtype=np.float32)
    f = np.where(xyz > 216 / 24389, np.cbrt(xyz), (24389 / 27 * xyz + 16) / 116)
    return np.stack([116 * f[..., 1] - 16, 500 * (f[..., 0] - f[..., 1]), 200 * (f[..., 1] - f[..., 2])], axis=-1)


def delta_e(a: np.ndarray, b: np.ndarray) -> np.ndarray:
    return np.linalg.norm(srgb_to_lab(a) - srgb_to_lab(b), axis=-1)


def _box_blur(image: np.ndarray, radius: int) -> np.ndarray:
    kernel = 2 * radius + 1
    padded = np.pad(image, radius, mode="edge")
    summed = padded.cumsum(0).cumsum(1)
    summed = np.pad(summed, ((1, 0), (1, 0)))
    return (summed[kernel:, kernel:] - summed[:-kernel, kernel:] - summed[kernel:, :-kernel] + summed[:-kernel, :-kernel]) / kernel ** 2


def ssim_map(a: np.ndarray, b: np.ndarray, radius: int = 3) -> np.ndarray:
    """SSIM on luminance (0..1) with a box window."""
    c1, c2 = 0.01 ** 2, 0.03 ** 2
    mu_a, mu_b = _box_blur(a, radius), _box_blur(b, radius)
    var_a = _box_blur(a * a, radius) - mu_a ** 2
    var_b = _box_blur(b * b, radius) - mu_b ** 2
    cov = _box_blur(a * b, radius) - mu_a * mu_b
    return ((2 * mu_a * mu_b + c1) * (2 * cov + c2)) / ((mu_a ** 2 + mu_b ** 2 + c1) * (var_a + var_b + c2))


def luminance(rgb: np.ndarray) -> np.ndarray:
    return rgb @ np.array([0.2126, 0.7152, 0.0722], dtype=np.float32)


def compare(canvas: np.ndarray, unknown: np.ndarray, reference: Image.Image, nodes: list[Node] = (), scale: float = 1.0,
            opaque: float = 0.98, top: int = 12) -> dict:
    """Returns metrics; `canvas` is premultiplied RGBA at the reference's size."""
    height, width = canvas.shape[:2]
    if reference.size != (width, height):
        reference = reference.resize((width, height), Image.BICUBIC)
    ref = np.asarray(reference.convert("RGB"), dtype=np.float32) / 255
    alpha = canvas[..., 3]
    rgb = np.where(alpha[..., None] > 1e-6, canvas[..., :3] / np.maximum(alpha[..., None], 1e-6), 0)
    scored = (alpha >= opaque) & ~unknown
    covered = alpha > 0.02
    de = delta_e(np.clip(rgb, 0, 1), ref)
    ssim = ssim_map(luminance(np.clip(rgb, 0, 1)), luminance(ref))

    def summary(mask: np.ndarray) -> dict:
        count = int(mask.sum())
        if count == 0:
            return {"pixels": 0}
        values = de[mask]
        return {
            "pixels": count,
            "delta_e_mean": round(float(values.mean()), 2),
            "delta_e_median": round(float(np.median(values)), 2),
            "within_10": round(float((values < 10).mean()), 3),
            "ssim_mean": round(float(ssim[mask].mean()), 3),
        }

    regions = []
    for node in nodes:
        x, y, w, h = (v * scale for v in node.rect)
        x0, y0 = max(int(x), 0), max(int(y), 0)
        x1, y1 = min(int(x + w), width), min(int(y + h), height)
        if x1 - x0 < 2 or y1 - y0 < 2:
            continue
        mask = scored[y0:y1, x0:x1]
        if mask.sum() < 16:
            continue
        values = de[y0:y1, x0:x1][mask]
        regions.append({"id": node.id, "path": node.path, "class": node.cls,
                        "delta_e_mean": round(float(values.mean()), 2), "pixels": int(mask.sum())})
    regions.sort(key=lambda r: -r["delta_e_mean"])
    return {
        "size": [width, height],
        "coverage": {
            "ui_pixels": int(covered.sum()),
            "scored_pixels": int(scored.sum()),
            "unknown_asset_pixels": int((unknown & covered).sum()),
            "scored_fraction_of_ui": round(float(scored.sum() / max(covered.sum(), 1)), 3),
        },
        "scored": summary(scored),
        "all_opaque_ui": summary((alpha >= opaque)),
        "worst_regions": regions[:top],
        "_maps": {"delta_e": de, "scored": scored},
    }


def diff_sheet(canvas: np.ndarray, reference: Image.Image, result: dict, backdrop=None) -> Image.Image:
    """Reference | render over reference | delta E heat map (white = not scored)."""
    height, width = canvas.shape[:2]
    reference = reference.convert("RGB").resize((width, height))
    ref = np.asarray(reference, dtype=np.float32) / 255
    alpha = canvas[..., 3:]
    over = canvas[..., :3] + ref * (1 - alpha)
    de = result["_maps"]["delta_e"]
    scored = result["_maps"]["scored"]
    level = np.clip(de / 30, 0, 1)
    heat = np.stack([level, 1 - np.abs(level - 0.5) * 2, 1 - level], axis=-1) * 0.85
    heat = np.where(scored[..., None], heat, 1.0)
    panels = [ref, over, heat]
    sheet = Image.new("RGB", (width * 3 + 20, height + 28), (255, 255, 255))
    draw = ImageDraw.Draw(sheet)
    for index, (panel, label) in enumerate(zip(panels, ("reference", "preview over reference", "delta E (blue 0 .. red 30+)"))):
        image = Image.fromarray(np.clip(panel * 255 + 0.5, 0, 255).astype(np.uint8), "RGB")
        sheet.paste(image, (index * (width + 10), 28))
        draw.text((index * (width + 10) + 4, 6), label, fill=(0, 0, 0))
    return sheet


def compare_images(a: Image.Image, b: Image.Image, size: tuple[int, int] | None = None) -> dict:
    """Image-to-image comparison, e.g. a Studio screen capture against the reference.

    Both images are resized to `size` (default: the reference `b`'s size).
    Crop them to the same UI region first; viewport differences otherwise
    dominate the score.
    """
    size = size or b.size
    left = np.asarray(a.convert("RGB").resize(size, Image.BICUBIC), dtype=np.float32) / 255
    right = np.asarray(b.convert("RGB").resize(size, Image.BICUBIC), dtype=np.float32) / 255
    de = delta_e(left, right)
    ssim = ssim_map(luminance(left), luminance(right))
    return {
        "size": list(size),
        "delta_e_mean": round(float(de.mean()), 2),
        "delta_e_median": round(float(np.median(de)), 2),
        "within_10": round(float((de < 10).mean()), 3),
        "ssim_mean": round(float(ssim.mean()), 3),
        "_maps": {"delta_e": de, "scored": np.ones(de.shape, dtype=bool), "left": left},
    }
