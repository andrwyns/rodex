"""Tests for the pure parts of skills/rodex-art/scripts/pet_build.py (no Blender needed)."""

import sys
import unittest
from pathlib import Path

import numpy as np

sys.path.insert(0, str(Path(__file__).resolve().parents[1] / "skills" / "rodex-art" / "scripts"))
from pet_build import exposed_faces, horse_voxels, inset_tile, stud_tile, to_rgba  # noqa: E402


class TextureTileTest(unittest.TestCase):
    def test_inset_tile_shades_top_left_and_lights_bottom_right(self):
        tile = inset_tile((100, 100, 100))
        self.assertEqual(tile.shape, (64, 64, 3))
        self.assertEqual(tile[2, 2, 0], 100)
        self.assertLess(tile[11, 32, 0], 100)
        self.assertGreater(tile[52, 32, 0], 100)

    def test_stud_tile_is_normalised_with_a_raised_centre(self):
        tile = stud_tile()
        self.assertLessEqual(tile.max(), 1.0)
        self.assertGreaterEqual(tile.min(), 0.0)
        self.assertGreater(tile[32, 32], tile[2, 2])

    def test_to_rgba_keeps_srgb_bytes_without_a_second_gamma(self):
        rgba = to_rgba(np.full((1, 1, 3), 128.0))
        self.assertAlmostEqual(rgba[0, 0, 0], 128 / 255)
        self.assertEqual(rgba[0, 0, 3], 1.0)


class VoxelTest(unittest.TestCase):
    def test_culling_removes_shared_faces(self):
        self.assertEqual(len(list(exposed_faces({(0, 0, 0): "coat"}))), 6)
        self.assertEqual(len(list(exposed_faces({(0, 0, 0): "coat", (1, 0, 0): "coat"}))), 10)

    def test_horse_layout_matches_the_documented_build(self):
        vox = horse_voxels()
        self.assertEqual(len(vox), 382)
        self.assertEqual(min(z for _, _, z in vox), 0)
        self.assertEqual({y for _, y, _ in vox}, {0, 1, 2, 3})
        self.assertEqual(2 * len(list(exposed_faces(vox))), 1076)


if __name__ == "__main__":
    unittest.main()
