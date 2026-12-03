"""Tests for the pure interpolation in skills/rodex-art/scripts/r6_bake.py (no Blender needed)."""

import sys
import unittest
from pathlib import Path

sys.path.insert(0, str(Path(__file__).resolve().parents[1] / "skills" / "rodex-art" / "scripts"))
from r6_bake import interpolate  # noqa: E402

XS = [0, 6, 13, 19, 23, 26]
YS = [0.0, -20.0, -45.0, -52.0, 28.0, 22.0]


class InterpolateTest(unittest.TestCase):
    def test_passes_through_keys_and_clamps_outside(self):
        for x, y in zip(XS, YS):
            self.assertAlmostEqual(interpolate(XS, YS, x), y)
        self.assertEqual(interpolate(XS, YS, -5), YS[0])
        self.assertEqual(interpolate(XS, YS, 99), YS[-1])

    def test_no_overshoot_between_keys(self):
        for i in range(len(XS) - 1):
            lo, hi = sorted(YS[i:i + 2])
            for s in range(1, 20):
                x = XS[i] + (XS[i + 1] - XS[i]) * s / 20
                self.assertTrue(lo - 1e-9 <= interpolate(XS, YS, x) <= hi + 1e-9, x)

    def test_turning_point_has_zero_speed(self):
        # 19 is the deepest load (minimum); the curve flattens there from both sides
        before = interpolate(XS, YS, 19) - interpolate(XS, YS, 18.9)
        self.assertLess(abs(before), 0.05)

    def test_ease_out_leaves_fast_and_settles(self):
        steps = [interpolate(XS, YS, x, {19}) for x in (19, 20, 21, 22, 23)]
        deltas = [b - a for a, b in zip(steps, steps[1:])]
        self.assertTrue(all(d > 0 for d in deltas))
        self.assertTrue(deltas == sorted(deltas, reverse=True))

    def test_through_key_keeps_speed_at_the_low_point(self):
        xs, ys = [0, 2, 4], [2.0, 0.0, 1.0]
        stopped = interpolate(xs, ys, 2.01) - interpolate(xs, ys, 2)
        passing = interpolate(xs, ys, 2.01, through={2}) - interpolate(xs, ys, 2, through={2})
        self.assertLess(abs(stopped), 1e-3)
        self.assertGreater(abs(passing), 10 * abs(stopped))


if __name__ == "__main__":
    unittest.main()
