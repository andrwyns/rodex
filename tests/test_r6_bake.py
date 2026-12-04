"""Tests for the pure interpolation in skills/rodex-art/scripts/r6_bake.py (no Blender needed)."""

import math
import sys
import unittest
from pathlib import Path

sys.path.insert(0, str(Path(__file__).resolve().parents[1] / "skills" / "rodex-art" / "scripts"))
from r6_bake import breathe, check_leg_forms, classify_island, hang, float_loop, interpolate, limb_angles, retime, stance  # noqa: E402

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



class ClassifyIslandTest(unittest.TestCase):
    def test_blocks_and_end_caps(self):
        cases = [
            (((-2, -0.5, 2), (-1, 0.5, 4)), "Right Arm"),
            (((1.07, -0.43, 4), (1.93, 0.43, 4)), "Left Arm"),            # arm top cap on the torso's top plane
            (((-1, -0.5, 0), (0, 0.5, 2)), "Right Leg"),
            (((0.07, -0.43, 2), (0.93, 0.43, 2)), "Left Leg"),            # leg top cap on the torso's bottom plane
            (((-0.93, -0.43, 2), (0.93, 0.43, 2)), "Torso"),              # torso bottom cap spans both legs
            (((-1, -0.5, 2), (1, 0.5, 4)), "Torso"),
            (((-0.3, -0.3, 3.9), (0.3, 0.3, 3.9)), "Head"),               # head underside cap
            (((-0.6, -0.6, 3.9), (0.6, 0.6, 5.1)), "Head"),
        ]
        for (mn, mx), part in cases:
            self.assertEqual(classify_island(mn, mx), part, (mn, mx))


class EaseInAndRetimeTest(unittest.TestCase):
    def test_ease_in_accelerates_into_the_key(self):
        xs, ys = [0, 4], [6.0, 0.0]
        steps = [interpolate(xs, ys, x, ease_in={0}) for x in (0, 1, 2, 3, 4)]
        drops = [a - b for a, b in zip(steps, steps[1:])]
        self.assertAlmostEqual(steps[-1], 0.0)
        self.assertTrue(drops == sorted(drops) and drops[0] < drops[-1])

    def test_retime_maps_keys_and_lists_together(self):
        spec = {"keys": {0: "a", 10: "b", 20: "c", 30: "d"}, "ease_out": [10], "through": [20]}
        out = retime(spec, [(0, 0), (10, 5), (30, 15)])
        self.assertEqual(sorted(out["keys"]), [0, 5, 10, 15])
        self.assertEqual(out["keys"][10], "c")
        self.assertEqual(out["ease_out"], [5])
        self.assertEqual(out["through"], [10])
        self.assertEqual(spec["ease_out"], [10])


class BreatheTest(unittest.TestCase):
    POSE = {"t": ((0, 0, 2.97), 10, 2, 0), "h": (-8, -2),
            "Right Arm": ("local", (-1.3, -0.45, -1.4), 5), "Left Arm": ("reach", (1, 0, -1), 0),
            "Right Leg": ("world", (-0.9, -0.2, 0), 0), "Left Leg": ("world", (0.9, 0.15, 0), 0)}

    def test_loops_on_the_same_pose_and_keeps_the_legs(self):
        spec = breathe(self.POSE, "R6_Armature", "Idle", frames=90)
        keys = spec["keys"]
        self.assertIs(keys[0], self.POSE)
        self.assertIs(keys[90], self.POSE)
        for k in keys.values():
            self.assertEqual(k["Right Leg"], self.POSE["Right Leg"])
            self.assertEqual(k["Left Arm"], self.POSE["Left Arm"])      # a reach arm stays on its line
            self.assertEqual(k["t"][0], self.POSE["t"][0])               # a planted character does not bob

    def test_inhale_is_small_and_only_moves_chest_arms_and_head(self):
        k = breathe(self.POSE, "R6_Armature", "Idle")["keys"][45]
        self.assertAlmostEqual(k["t"][2], self.POSE["t"][2] - 1.5)
        x, y, z = k["Right Arm"][1]
        self.assertLess(x, -1.3)                                         # floats outward
        self.assertLess(abs(x + 1.3) + abs(z + 1.4), 0.1)

    def test_rise_bobs_a_floating_stand(self):
        k = breathe(self.POSE, "R6_Armature", "Stand", rise=0.08)["keys"][45]
        self.assertAlmostEqual(k["t"][0][2], 2.97 + 0.08)


class HangLegTest(unittest.TestCase):
    def test_hang_points_forward_of_the_torso_axis(self):
        form, (x, y, z), twist = hang(30, 0, 5)
        self.assertEqual((form, twist), ("hang", 5))
        self.assertAlmostEqual(x, 0)
        self.assertAlmostEqual(y, -0.5)                                  # the character faces -Y
        self.assertAlmostEqual(z, -math.cos(math.radians(30)))
        self.assertGreater(hang(0, 10)[1][0], 0)                         # side is toward +X

    def test_a_leg_cannot_mix_hang_with_world_forms(self):
        base = {"Right Leg": hang(20), "Left Leg": hang(10)}
        check_leg_forms({0: base, 4: base})
        mixed = {0: base, 4: dict(base, **{"Left Leg": ("reach", (0, 0, -1), 0)})}
        with self.assertRaisesRegex(ValueError, "Left Leg"):
            check_leg_forms(mixed)


class StanceLegTest(unittest.TestCase):
    def test_stance_angles_from_vertical(self):
        form, (x, y, z), twist = stance(24, -24, 0, 12)
        self.assertEqual((form, twist, z), ("reach", 12, -1.0))
        self.assertAlmostEqual(math.degrees(math.atan(-y)), 24)          # forward is toward -Y
        self.assertAlmostEqual(math.degrees(math.atan(x)), -24)          # negative side is toward -X

    def test_turn_rotates_about_z(self):
        _, (x, y, _), _ = stance(30, 0, 90)
        self.assertAlmostEqual(x, math.tan(math.radians(30)))            # -Y turned 90 degrees is +X
        self.assertAlmostEqual(y, 0)

class HipOffsetDocTest(unittest.TestCase):
    def test_spec_help_documents_hip_offset(self):
        import r6_bake
        self.assertIn('"hip_offset"', r6_bake.SPEC_HELP)
        self.assertIn('"extend"', r6_bake.SPEC_HELP)

class LimbAnglesTest(unittest.TestCase):
    def test_horizontal_arm_on_the_target_line(self):
        a = limb_angles((0, 0, 4), (0, -2, 4))
        self.assertEqual((a["off_line"], a["elevation"], a["forward"]), (0.0, 0.0, 90.0))

    def test_leg_trailing_back(self):
        t = math.radians(28)
        a = limb_angles((0, 0, 2), (0, 2 * math.sin(t), 2 - 2 * math.cos(t)))
        self.assertAlmostEqual(a["forward"], -28.0)

class FloatLoopTest(unittest.TestCase):
    POSE = {"t": ((0, 0, 4.3), -10, -6, 0), "h": (6, 6),
            "Right Arm": ("local", (-0.5, -1.3, 0.3), 20), "Left Arm": ("local", (0.5, -1.5, 0.5), -20),
            "Right Leg": stance(-28, -5), "Left Leg": stance(-16, 7)}

    def test_loop_closes_and_passes_through(self):
        spec = float_loop(self.POSE, "A", "Idle", frames=72)
        keys = spec["keys"]
        self.assertEqual(keys[0], keys[72])
        self.assertEqual(sorted(spec["through"]), [f for f in sorted(keys) if 0 < f < 72])

    def test_parts_move_by_the_given_amounts(self):
        keys = float_loop(self.POSE, "A", "Idle", bob=0.2, legs=6)["keys"]
        zs = [k["t"][0][2] for k in keys.values()]
        self.assertAlmostEqual(max(zs) - 4.3, 0.2, places=3)
        tilt = [math.degrees(math.atan2(-k["Left Leg"][1][1], -k["Left Leg"][1][2])) for k in keys.values()]
        self.assertAlmostEqual(max(tilt) - min(tilt), 12, delta=0.5)

if __name__ == "__main__":
    unittest.main()
