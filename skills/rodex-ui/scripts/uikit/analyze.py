"""Measure a reference image so a UI can be rebuilt from numbers, not guesses.

Every function works in image pixels. `to_udim2` converts a measured pixel
rectangle into Roblox Scale values relative to its parent rectangle, which is
the step that makes a layout resolution-independent. Line profiles turn a
cross-section through a border or button into runs (stroke thicknesses) and
gradient keypoints.
"""

from __future__ import annotations

import math

import numpy as np
from PIL import Image, ImageDraw

from .compare import srgb_to_lab
from .paint import to_hex


def as_array(image: Image.Image) -> np.ndarray:
    return np.asarray(image.convert("RGB"), dtype=np.float32) / 255


# ----------------------------------------------------------------- overlays

def grid_overlay(image: Image.Image, divisions: int = 20, logical: tuple[float, float] | None = None) -> Image.Image:
    """Grid every 1/divisions of the image, labelled with scale and pixel values.

    With `logical` (the ScreenGui's AbsoluteSize), labels also show logical
    pixels, which is what Offset values are measured in.
    """
    base = image.convert("RGB")
    w, h = base.size
    layer = Image.new("RGBA", base.size, (0, 0, 0, 0))
    draw = ImageDraw.Draw(layer)
    for i in range(1, divisions):
        x = round(w * i / divisions)
        y = round(h * i / divisions)
        major = i % 5 == 0
        color = (255, 0, 255, 170) if major else (0, 255, 255, 90)
        draw.line([(x, 0), (x, h)], fill=color, width=1)
        draw.line([(0, y), (w, y)], fill=color, width=1)
        sx = f"{i / divisions:.2f}|{x}"
        sy = f"{i / divisions:.2f}|{y}"
        if logical:
            sx += f"|{logical[0] * i / divisions:.0f}"
            sy += f"|{logical[1] * i / divisions:.0f}"
        for text, pos in ((sx, (x + 2, 2)), (sy, (2, y + 2))):
            box = draw.textbbox(pos, text)
            draw.rectangle(box, fill=(0, 0, 0, 160))
            draw.text(pos, text, fill=(255, 255, 255, 255))
    out = base.convert("RGBA")
    out.alpha_composite(layer)
    return out.convert("RGB")


def zoom(image: Image.Image, rect: tuple[int, int, int, int], factor: int = 8, every: int = 1) -> Image.Image:
    """Nearest-neighbour enlargement of `rect` (x, y, w, h) with a pixel grid.

    Count grid cells to read stroke widths and corner radii exactly. Labels
    give the source pixel coordinate every 10 pixels.
    """
    x, y, w, h = rect
    crop = image.convert("RGB").crop((x, y, x + w, y + h)).resize((w * factor, h * factor), Image.NEAREST)
    draw = ImageDraw.Draw(crop)
    if factor >= 4:
        for i in range(0, w + 1, every):
            color = (255, 0, 255) if (x + i) % 10 == 0 else (90, 90, 90)
            draw.line([(i * factor, 0), (i * factor, h * factor)], fill=color, width=1)
            if (x + i) % 10 == 0:
                draw.text((i * factor + 2, 2), str(x + i), fill=(255, 0, 255))
        for j in range(0, h + 1, every):
            color = (255, 0, 255) if (y + j) % 10 == 0 else (90, 90, 90)
            draw.line([(0, j * factor), (w * factor, j * factor)], fill=color, width=1)
            if (y + j) % 10 == 0:
                draw.text((2, j * factor + 2), str(y + j), fill=(255, 0, 255))
    return crop


# ----------------------------------------------------------------- sampling

def sample(image: Image.Image, points: list[tuple[float, float]], radius: int = 1) -> list[dict]:
    """Median colour in a (2r+1)^2 window around each point (JPEG-noise tolerant)."""
    array = as_array(image)
    h, w = array.shape[:2]
    out = []
    for px, py in points:
        x, y = int(round(px)), int(round(py))
        window = array[max(0, y - radius):min(h, y + radius + 1), max(0, x - radius):min(w, x + radius + 1)]
        color = np.median(window.reshape(-1, 3), axis=0)
        out.append({"x": px, "y": py, "hex": to_hex(color), "rgb": [round(float(c) * 255) for c in color]})
    return out


def palette(image: Image.Image, rect=None, k: int = 8, max_samples: int = 40000, seed: int = 7) -> list[dict]:
    """Dominant colours by k-means in Lab space, largest share first."""
    array = as_array(image)
    if rect:
        x, y, w, h = rect
        array = array[y:y + h, x:x + w]
    pixels = array.reshape(-1, 3)
    rng = np.random.default_rng(seed)
    if len(pixels) > max_samples:
        pixels = pixels[rng.choice(len(pixels), max_samples, replace=False)]
    lab = srgb_to_lab(pixels)
    k = max(1, min(k, len(lab)))
    centres = [lab[rng.integers(len(lab))]]
    for _ in range(1, k):  # k-means++ initialisation
        distance = np.min([np.sum((lab - c) ** 2, axis=1) for c in centres], axis=0)
        total = distance.sum()
        centres.append(lab[rng.choice(len(lab), p=distance / total)] if total > 0 else lab[rng.integers(len(lab))])
    centres = np.array(centres)
    for _ in range(25):
        labels = np.argmin(((lab[:, None, :] - centres[None]) ** 2).sum(-1), axis=1)
        moved = np.array([lab[labels == i].mean(0) if np.any(labels == i) else centres[i] for i in range(k)])
        if np.allclose(moved, centres, atol=0.05):
            break
        centres = moved
    result = []
    for i in range(k):
        members = labels == i
        if not np.any(members):
            continue
        rgb = np.median(pixels[members], axis=0)
        spread = float(np.sqrt(((lab[members] - centres[i]) ** 2).sum(-1)).mean())
        result.append({"hex": to_hex(rgb), "share": round(float(members.mean()), 4), "spread_delta_e": round(spread, 1)})
    return sorted(result, key=lambda c: -c["share"])


# ---------------------------------------------------------------- profiles

def line_samples(image: Image.Image, start, end, step: float = 1.0) -> tuple[np.ndarray, np.ndarray]:
    """Bilinear colour samples every `step` pixels from start to end (inclusive)."""
    array = as_array(image)
    h, w = array.shape[:2]
    (x0, y0), (x1, y1) = start, end
    length = math.hypot(x1 - x0, y1 - y0)
    count = max(2, int(length / step) + 1)
    t = np.linspace(0, 1, count)
    xs = np.clip(x0 + (x1 - x0) * t, 0, w - 1.001)
    ys = np.clip(y0 + (y1 - y0) * t, 0, h - 1.001)
    xi, yi = np.floor(xs).astype(int), np.floor(ys).astype(int)
    fx, fy = (xs - xi)[:, None], (ys - yi)[:, None]
    colors = (array[yi, xi] * (1 - fx) * (1 - fy) + array[yi, xi + 1] * fx * (1 - fy)
              + array[yi + 1, xi] * (1 - fx) * fy + array[yi + 1, xi + 1] * fx * fy)
    return t * length, colors


def runs(image: Image.Image, start, end, threshold: float = 12.0, min_length: float = 1.0) -> list[dict]:
    """Splits a line into runs of similar colour: borders, strokes, fills.

    A new run starts when a sample differs from the current run's mean by more
    than `threshold` delta E. Run lengths are in image pixels; divide by the
    image-to-logical scale for Offset values, or by the owner's smaller side
    for ScaledSize stroke thickness.
    """
    distance, colors = line_samples(image, start, end)
    lab = srgb_to_lab(colors)
    segments: list[list[int]] = [[0]]
    for i in range(1, len(lab)):
        current = segments[-1]
        mean = lab[current].mean(0)
        if np.linalg.norm(lab[i] - mean) > threshold:
            segments.append([i])
        else:
            current.append(i)
    step = distance[1] - distance[0] if len(distance) > 1 else 1.0
    out = []
    for segment in segments:
        begin, finish = distance[segment[0]], distance[segment[-1]] + step
        if finish - begin < min_length and out:
            continue
        out.append({
            "start": round(float(begin), 1), "end": round(float(finish), 1), "length": round(float(finish - begin), 1),
            "hex": to_hex(np.median(colors[segment], axis=0)),
        })
    return out


def fit_gradient(image: Image.Image, start, end, tolerance: float = 4.0, max_points: int = 8) -> list[list]:
    """ColorSequence keypoints [[time, '#hex'], ...] approximating a line.

    Douglas-Peucker: keeps the fewest keypoints whose interpolation (per RGB
    component, as ColorSequence blends) stays within `tolerance` delta E of
    the samples. Roblox advises at most 6 colour stops; hard edges appear as
    two close times.
    """
    distance, colors = line_samples(image, start, end, step=0.5)
    lab = srgb_to_lab(colors)
    t = distance / max(distance[-1], 1e-6)
    keep = {0, len(t) - 1}

    def split(a: int, b: int):
        if b - a < 2:
            return
        weights = ((t[a + 1:b] - t[a]) / max(t[b] - t[a], 1e-9))[:, None]
        line = srgb_to_lab(colors[a] * (1 - weights) + colors[b] * weights)
        errors = np.linalg.norm(lab[a + 1:b] - line, axis=1)
        worst = int(np.argmax(errors))
        if errors[worst] > tolerance:
            index = a + 1 + worst
            keep.add(index)
            split(a, index)
            split(index, b)

    split(0, len(t) - 1)
    chosen = sorted(keep)
    while len(chosen) > max_points:
        # Drop the interior point whose removal adds the least error.
        best, best_error = None, None
        for i in range(1, len(chosen) - 1):
            a, m, b = chosen[i - 1], chosen[i], chosen[i + 1]
            weight = (t[m] - t[a]) / max(t[b] - t[a], 1e-9)
            error = np.linalg.norm(lab[m] - srgb_to_lab(colors[a] * (1 - weight) + colors[b] * weight))
            if best_error is None or error < best_error:
                best, best_error = i, error
        chosen.pop(best)
    return [[round(float(t[i]), 4), to_hex(colors[i])] for i in chosen]


# ------------------------------------------------------------------ geometry

def to_udim2(rect, parent, anchor=(0.0, 0.0), offset_scale: float | None = None) -> dict:
    """Pixel rect (x, y, w, h) inside parent rect -> Scale-based Position/Size.

    `anchor` picks the AnchorPoint the Position refers to (use (0.5, 0.5) for
    centred elements). With `offset_scale` (image px per logical px) the same
    geometry is also returned as Offset values for UIScale-based layouts.
    """
    x, y, w, h = rect
    px, py, pw, ph = parent
    ax, ay = anchor
    position = ((x + ax * w - px) / pw, (y + ay * h - py) / ph)
    size = (w / pw, h / ph)
    out = {
        "AnchorPoint": [ax, ay],
        "Position": [round(position[0], 4), 0, round(position[1], 4), 0],
        "Size": [round(size[0], 4), 0, round(size[1], 4), 0],
        "AspectRatio": round(w / h, 4) if h else None,
    }
    if offset_scale:
        out["PositionOffset"] = [0, round((x + ax * w - px) / offset_scale, 1), 0, round((y + ay * h - py) / offset_scale, 1)]
        out["SizeOffset"] = [0, round(w / offset_scale, 1), 0, round(h / offset_scale, 1)]
    return out


def region(image: Image.Image, seed, tolerance: float = 10.0, limit: int = 2_000_000) -> dict:
    """Bounding box of the colour-connected region containing `seed`."""
    lab = srgb_to_lab(as_array(image))
    h, w = lab.shape[:2]
    sx, sy = int(seed[0]), int(seed[1])
    target = lab[sy, sx]
    close = np.linalg.norm(lab - target, axis=-1) <= tolerance
    seen = np.zeros((h, w), dtype=bool)
    stack = [(sx, sy)]
    seen[sy, sx] = True
    count = 0
    x0 = x1 = sx
    y0 = y1 = sy
    while stack and count < limit:
        x, y = stack.pop()
        count += 1
        x0, x1, y0, y1 = min(x0, x), max(x1, x), min(y0, y), max(y1, y)
        for nx, ny in ((x + 1, y), (x - 1, y), (x, y + 1), (x, y - 1)):
            if 0 <= nx < w and 0 <= ny < h and not seen[ny, nx] and close[ny, nx]:
                seen[ny, nx] = True
                stack.append((nx, ny))
    return {"rect": [x0, y0, x1 - x0 + 1, y1 - y0 + 1], "pixels": count, "hex": to_hex(as_array(image)[sy, sx])}
