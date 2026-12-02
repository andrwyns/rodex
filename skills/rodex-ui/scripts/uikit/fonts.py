"""Local stand-ins for Roblox font families, for previews only.

Roblox fonts are not available offline. Each family maps to an openly
licensed (OFL or Apache 2.0) font that `uitool.py fonts --fetch` downloads into a cache, or
to a system font. Every substitute is an approximation: glyph widths differ,
so TextScaled sizes and line breaks can differ from Studio. A preview report
lists which substitute was used for each family.
"""

from __future__ import annotations

import os
import urllib.request
from functools import lru_cache
from pathlib import Path

from PIL import ImageFont

GOOGLE = "https://raw.githubusercontent.com/google/fonts/main/ofl/"
GOOGLE_APACHE = "https://raw.githubusercontent.com/google/fonts/main/apache/"

# Roblox family file stem -> (cache file name, download URL or None, note)
FAMILIES = {
    "FredokaOne": ("Fredoka.ttf", GOOGLE + "fredoka/Fredoka%5Bwdth,wght%5D.ttf", "Fredoka variable (Fredoka One's successor)"),
    "ComicNeueAngular": ("ComicNeue-Bold.ttf", GOOGLE + "comicneue/ComicNeue-Bold.ttf", "Comic Neue Bold (Angular cut unavailable)"),
    "ComicNeue": ("ComicNeue-Bold.ttf", GOOGLE + "comicneue/ComicNeue-Bold.ttf", "Comic Neue Bold"),
    "GothamSSm": ("Montserrat.ttf", GOOGLE + "montserrat/Montserrat%5Bwght%5D.ttf", "Montserrat (Gotham is proprietary)"),
    "Montserrat": ("Montserrat.ttf", GOOGLE + "montserrat/Montserrat%5Bwght%5D.ttf", "Montserrat"),
    "SourceSansPro": ("SourceSans3.ttf", GOOGLE + "sourcesans3/SourceSans3%5Bwght%5D.ttf", "Source Sans 3"),
    "LuckiestGuy": ("LuckiestGuy.ttf", GOOGLE_APACHE + "luckiestguy/LuckiestGuy-Regular.ttf", "Luckiest Guy"),
    "Bangers": ("Bangers.ttf", GOOGLE + "bangers/Bangers-Regular.ttf", "Bangers"),
    "Nunito": ("Nunito.ttf", GOOGLE + "nunito/Nunito%5Bwght%5D.ttf", "Nunito"),
    "Roboto": ("Roboto.ttf", GOOGLE + "roboto/Roboto%5Bwdth,wght%5D.ttf", "Roboto"),
    "Oswald": ("Oswald.ttf", GOOGLE + "oswald/Oswald%5Bwght%5D.ttf", "Oswald"),
    "BuilderSans": ("Inter.ttf", None, "Inter (system) for Builder Sans"),
}
SYSTEM_FALLBACKS = [
    "/usr/share/fonts/opentype/inter/Inter-Bold.otf",
    "/usr/share/fonts/truetype/dejavu/DejaVuSans-Bold.ttf",
    "/Library/Fonts/Arial Bold.ttf",
    "C:/Windows/Fonts/arialbd.ttf",
]
WEIGHTS = {"Thin": 100, "ExtraLight": 200, "Light": 300, "Regular": 400, "Medium": 500,
           "SemiBold": 600, "Bold": 700, "ExtraBold": 800, "Heavy": 900}


def cache_dir() -> Path:
    configured = os.environ.get("RODEX_FONT_DIR") or os.environ.get("RODEXBOT_FONT_DIR")
    if configured:
        return Path(configured)
    cache = Path.home() / ".cache"
    current = cache / "rodex" / "fonts"
    previous = cache / "rodexbot" / "fonts"
    return previous if previous.is_dir() and not current.exists() else current


def family_stem(family: str) -> str:
    """'rbxasset://fonts/families/FredokaOne.json' -> 'FredokaOne'."""
    return family.rsplit("/", 1)[-1].removesuffix(".json") if family else ""


def fetch(stems=None, timeout: float = 30) -> list[str]:
    """Downloads substitutes into the cache. Returns a line per family."""
    target = cache_dir()
    target.mkdir(parents=True, exist_ok=True)
    lines = []
    for stem, (file_name, url, note) in FAMILIES.items():
        if stems and stem not in stems:
            continue
        path = target / file_name
        if path.exists() or url is None:
            lines.append(f"{stem:18s} {'cached' if path.exists() else 'system'}  {note}")
            continue
        try:
            with urllib.request.urlopen(url, timeout=timeout) as response:  # noqa: S310 (fixed https URLs)
                path.write_bytes(response.read())
        except OSError as error:
            lines.append(f"{stem:18s} FAILED  {url}: {error}")
            continue
        lines.append(f"{stem:18s} fetched {note}")
    return lines


def _system_font(name: str) -> str | None:
    for directory in ("/usr/share/fonts", "/Library/Fonts", "C:/Windows/Fonts"):
        for candidate in Path(directory).rglob(name) if Path(directory).exists() else []:
            return str(candidate)
    return None


@lru_cache(maxsize=None)
def resolve(family: str) -> tuple[str, str]:
    """Returns (font file path, description) for a Roblox family."""
    stem = family_stem(family)
    entry = FAMILIES.get(stem)
    if entry:
        file_name, _url, note = entry
        cached = cache_dir() / file_name
        if cached.exists():
            return str(cached), note
        if stem == "BuilderSans":
            system = _system_font("Inter-Bold.otf") or _system_font("Inter*.ttf")
            if system:
                return system, note
    for path in SYSTEM_FALLBACKS:
        if Path(path).exists():
            return path, f"fallback {Path(path).name} for {stem or 'default'} (run `uitool.py fonts --fetch`)"
    return "", f"PIL default font for {stem or 'default'}"


@lru_cache(maxsize=4096)
def load(family: str, weight: str, size: int) -> ImageFont.FreeTypeFont | ImageFont.ImageFont:
    path, _ = resolve(family)
    size = max(1, int(size))
    if not path:
        return ImageFont.load_default(size=size)
    font = ImageFont.truetype(path, size)
    try:
        axes = font.get_variation_axes()
    except (OSError, AttributeError):
        return font
    values = []
    for axis in axes:
        name = axis.get("name", b"")
        name = name.decode() if isinstance(name, bytes) else str(name)
        if name.lower() in ("weight", "wght"):
            values.append(max(axis["minimum"], min(axis["maximum"], WEIGHTS.get(weight, 400))))
        else:
            values.append(axis.get("default", axis["minimum"]))
    try:
        font.set_variation_by_axes(values)
    except OSError:
        pass
    return font
