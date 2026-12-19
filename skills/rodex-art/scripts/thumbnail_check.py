#!/usr/bin/env python3
"""Export a finished Roblox thumbnail at 1920x1080 and check how it reads at phone size.

  python3 thumbnail_check.py cake-throw-v1.png --layout launch

Writes <name>-1920x1080.jpg for upload and <name>-check.jpg, a sheet with the bottom strip
shaded and the image at 160x90 beside the bundled examples. Prints four measurements against
the ranges of 53 popular thumbnails studied on 2026-12-18. The ranges describe those images;
they do not predict clicks. Needs Pillow and numpy.
"""
import argparse
import sys
from pathlib import Path

import numpy as np
from PIL import Image, ImageDraw, ImageFont, ImageOps

EXAMPLES = Path(__file__).resolve().parents[1] / "references/production/images/thumbnails"
MAX_BYTES = 3_000_000
METRICS = ("saturation", "brightness", "contrast", "busyness")
TYPICAL = ((0.42, 0.76), (0.53, 0.91), (42.0, 68.4), (17.6, 38.3))  # 10th to 90th percentile
LAYOUTS = {  # lowest to highest value seen in each layout
    "before-after": ((0.39, 0.79), (0.60, 0.82), (58, 87), (29.8, 72.6)),
    "biome-steps": ((0.70, 0.71), (0.84, 0.87), (54, 60), (23.6, 33.5)),
    "carry-chase": ((0.49, 0.81), (0.74, 0.86), (51, 70), (23.4, 35.3)),
    "cozy-scene": ((0.43, 0.53), (0.57, 0.85), (55, 64), (20.6, 24.5)),
    "duel": ((0.15, 0.15), (0.78, 0.78), (44, 44), (12.7, 12.7)),
    "first-person": ((0.28, 0.76), (0.66, 0.94), (28, 66), (19.1, 40.6)),
    "hero-portrait": ((0.42, 0.82), (0.46, 0.92), (47, 76), (19.8, 39.7)),
    "horror": ((0.31, 0.66), (0.16, 0.33), (48, 50), (12.3, 18.6)),
    "launch": ((0.64, 0.82), (0.44, 0.89), (36, 66), (16.5, 31.1)),
    "recipe": ((0.58, 0.70), (0.93, 0.94), (46, 61), (23.8, 44.5)),
    "reveal": ((0.52, 0.64), (0.71, 0.83), (62, 81), (32.2, 35.0)),
    "reward-foreground": ((0.68, 0.68), (0.74, 0.74), (66, 66), (29.9, 29.9)),
    "ride": ((0.55, 0.73), (0.79, 0.94), (30, 61), (12.1, 35.5)),
    "tug-of-war": ((0.39, 0.72), (0.73, 0.91), (42, 63), (17.4, 38.5)),
    "upgrade-ladder": ((0.47, 0.61), (0.39, 0.52), (49, 58), (29.0, 34.3)),
    "world-vista": ((0.68, 0.68), (0.62, 0.62), (42, 42), (20.2, 20.2)),
}


def measure(image):
    """Saturation and brightness (0 to 1), contrast (luma deviation), busyness (mean step between pixels at 160x90)."""
    image = image.convert("RGB").resize((768, 432), Image.LANCZOS)
    hsv = np.asarray(image.convert("HSV")).astype(float) / 255
    gray = image.convert("L")
    small = np.asarray(gray.resize((160, 90))).astype(float)
    steps = np.abs(np.diff(small, axis=1))[:-1] + np.abs(np.diff(small, axis=0))[:, :-1]
    return (hsv[..., 1].mean(), hsv[..., 2].mean(), np.asarray(gray).astype(float).std(), steps.mean())


def within(value, index, layout):
    """True when the value fits the typical range or the range seen in the same layout."""
    return any(low <= value <= high for low, high in (TYPICAL[index], LAYOUTS[layout][index]))


def check_sheet(image, layout):
    sheet = Image.new("RGB", (1000, 400), "#191b1f")
    draw = ImageDraw.Draw(sheet)
    font = ImageFont.load_default(13)
    large = image.resize((640, 360))
    ImageDraw.Draw(large, "RGBA").rectangle((0, 317, 640, 360), fill=(0, 0, 0, 130))
    sheet.paste(large, (10, 30))
    draw.text((10, 8), "Shaded strip: Roblox may cover it. Right: phone size, yours first.", fill="white", font=font)
    examples = sorted(EXAMPLES.glob("*.jpg"), key=lambda p: (not p.stem.startswith(layout), p.stem))[:5]
    for index, (label, tile) in enumerate([("YOURS", image)] + [(p.stem, Image.open(p)) for p in examples]):
        x, y = 662 + index % 2 * 168, 30 + index // 2 * 118
        sheet.paste(tile.convert("RGB").resize((160, 90), Image.LANCZOS), (x, y + 16))
        draw.text((x, y), label[:24], fill="#ffd400" if index == 0 else "white", font=font)
    return sheet


def run(source, layout):
    image = ImageOps.fit(Image.open(source).convert("RGB"), (1920, 1080), Image.LANCZOS)
    export = source.with_name(source.stem + "-1920x1080.jpg")
    image.save(export, quality=92)
    if export.stat().st_size >= MAX_BYTES:
        sys.exit(f"{export} is over Roblox's 3 MB limit; save it again at a lower JPEG quality")
    sheet = source.with_name(source.stem + "-check.jpg")
    check_sheet(image, layout).save(sheet, quality=90)
    print(f"export {export}\ncheck  {sheet}")
    for index, value in enumerate(measure(image)):
        low, high = TYPICAL[index]
        seen_low, seen_high = LAYOUTS[layout][index]
        print(f"{METRICS[index]:10} {value:6.2f}  typical {low:g} to {high:g}, {layout} {seen_low:g} to {seen_high:g}"
              f"  {'ok' if within(value, index, layout) else 'OUTSIDE'}")
    return export, sheet


if __name__ == "__main__":
    parser = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    parser.add_argument("image", type=Path)
    parser.add_argument("--layout", required=True, choices=sorted(LAYOUTS))
    arguments = parser.parse_args()
    run(arguments.image, arguments.layout)
