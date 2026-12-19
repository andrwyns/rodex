"""Tests for skills/rodex-art/scripts/thumbnail_check.py."""

import contextlib
import io
import re
import sys
import tempfile
import unittest
from pathlib import Path

from PIL import Image

ART = Path(__file__).resolve().parents[1] / "skills" / "rodex-art"
sys.path.insert(0, str(ART / "scripts"))
from thumbnail_check import EXAMPLES, LAYOUTS, MAX_BYTES, measure, run, within  # noqa: E402


class ThumbnailCheckTest(unittest.TestCase):
    def test_flat_color_has_no_contrast_or_busyness(self):
        saturation, brightness, contrast, busyness = measure(Image.new("RGB", (320, 180), (255, 0, 0)))
        self.assertAlmostEqual(saturation, 1.0)
        self.assertAlmostEqual(brightness, 1.0)
        self.assertEqual((contrast, busyness), (0.0, 0.0))

    def test_dark_image_passes_only_for_a_dark_layout(self):
        self.assertTrue(within(0.2, 1, "horror"))
        self.assertFalse(within(0.2, 1, "launch"))

    def test_run_exports_upload_size_and_check_sheet(self):
        with tempfile.TemporaryDirectory() as folder, contextlib.redirect_stdout(io.StringIO()):
            source = Path(folder) / "test.png"
            Image.new("RGB", (1672, 941), (40, 160, 240)).save(source)
            export, sheet = run(source, "launch")
            with Image.open(export) as image:
                self.assertEqual(image.size, (1920, 1080))
            self.assertLess(export.stat().st_size, MAX_BYTES)
            self.assertTrue(sheet.exists())

    def test_guide_layouts_and_examples_match_the_script(self):
        guide = (ART / "references" / "production" / "thumbnails.md").read_text(encoding="utf-8")
        section = guide.split("## Layouts", 1)[1].split("\n## ", 1)[0]
        self.assertEqual(set(re.findall(r"^### (\S+)$", section, re.M)), set(LAYOUTS))
        for example in EXAMPLES.glob("*.jpg"):
            self.assertIn(example.name, guide)
            self.assertTrue(any(example.stem.startswith(layout) for layout in LAYOUTS))


if __name__ == "__main__":
    unittest.main()
