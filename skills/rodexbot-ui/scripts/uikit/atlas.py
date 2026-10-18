"""Sprite sheets: pack small images into one upload and address them by rect.

Roblox recommends sprite sheets for many small UI images: one asset, with
each ImageLabel showing part of it through ImageRectOffset and ImageRectSize.
Each sprite is padded and its edge pixels are extruded into the padding, so
bilinear filtering at the sprite border samples the sprite's own colours.
"""

from __future__ import annotations

import json
from pathlib import Path

from PIL import Image


def pack(paths: list[Path], max_size: int = 1024, padding: int = 2) -> tuple[Image.Image, dict]:
    images = [(Path(p).stem, Image.open(p).convert("RGBA")) for p in paths]
    names = [name for name, _ in images]
    if len(set(names)) != len(names):
        raise ValueError("sprite names (file stems) must be unique")
    images.sort(key=lambda item: (-item[1].height, -item[1].width, item[0]))
    placements: dict[str, tuple[int, int]] = {}
    x = y = shelf = 0
    width_used = 0
    for name, image in images:
        w, h = image.width + 2 * padding, image.height + 2 * padding
        if w > max_size or h > max_size:
            raise ValueError(f"{name} ({image.width}x{image.height}) does not fit in {max_size}x{max_size}")
        if x + w > max_size:
            x, y, shelf = 0, y + shelf, 0
        if y + h > max_size:
            raise ValueError(f"sprites do not fit in {max_size}x{max_size}; split them into several sheets")
        placements[name] = (x + padding, y + padding)
        x += w
        shelf = max(shelf, h)
        width_used = max(width_used, x)
    height_used = y + shelf
    sheet = Image.new("RGBA", (width_used, height_used), (0, 0, 0, 0))
    rects = {}
    for name, image in images:
        px, py = placements[name]
        # Extrude edges into the padding, then paste the sprite.
        for dx in range(-padding, padding + 1):
            for dy in range(-padding, padding + 1):
                if dx or dy:
                    sheet.paste(image, (px + dx, py + dy))
        sheet.paste(image, (px, py))
        rects[name] = {"ImageRectOffset": [px, py], "ImageRectSize": [image.width, image.height]}
    return sheet, {"size": [width_used, height_used], "padding": padding, "sprites": dict(sorted(rects.items()))}


def write(paths: list[Path], out_png: Path, out_json: Path, max_size: int = 1024, padding: int = 2) -> dict:
    sheet, data = pack(paths, max_size, padding)
    sheet.save(out_png)
    data["file"] = Path(out_png).name
    Path(out_json).write_text(json.dumps(data, indent=2) + "\n")
    return data
