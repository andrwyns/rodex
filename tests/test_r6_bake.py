"""Tests for the pure interpolation in skills/rodex-art/scripts/r6_bake.py (no Blender needed)."""

import math
import sys
import unittest
from pathlib import Path

sys.path.insert(0, str(Path(__file__).resolve().parents[1] / "skills" / "rodex-art" / "scripts"))
from r6_bake import (  # noqa: E402
    ROBLOX_JOINTS, _compose, _invert, blender_to_roblox, breathe, check_leg_forms, classify_island, float_loop, hang,
    interpolate, joint_transforms, limb_angles, luau_keyframes, retime, stance,
)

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

class RobloxExportTest(unittest.TestCase):
    IDENTITY = ((1.0, 0.0, 0.0), (0.0, 1.0, 0.0), (0.0, 0.0, 1.0))

    def assertFrameClose(self, a, b):
        for ra, rb in zip(a[0], b[0]):
            for x, y in zip(ra, rb):
                self.assertAlmostEqual(x, y, places=6)
        for x, y in zip(a[1], b[1]):
            self.assertAlmostEqual(x, y, places=6)

    def test_rest_pose_is_identity_for_every_joint(self):
        for transform in joint_transforms({}).values():
            self.assertFrameClose(transform, (self.IDENTITY, (0.0, 0.0, 0.0)))

    def test_joint_table_matches_the_studio_rig(self):
        # CFrame:GetComponents() of each Motor6D on a default R6 rig, printed in Studio on 2026-12-04.
        studio = {
            "Right Arm": ((1, 0.5, 0, 0, 0, 1, 0, 1, 0, -1, 0, 0), (-0.5, 0.5, 0, 0, 0, 1, 0, 1, 0, -1, 0, 0)),
            "Left Arm": ((-1, 0.5, 0, 0, 0, -1, 0, 1, 0, 1, 0, 0), (0.5, 0.5, 0, 0, 0, -1, 0, 1, 0, 1, 0, 0)),
            "Right Leg": ((1, -1, 0, 0, 0, 1, 0, 1, 0, -1, 0, 0), (0.5, 1, 0, 0, 0, 1, 0, 1, 0, -1, 0, 0)),
            "Left Leg": ((-1, -1, 0, 0, 0, -1, 0, 1, 0, 1, 0, 0), (-0.5, 1, 0, 0, 0, -1, 0, 1, 0, 1, 0, 0)),
            "Head": ((0, 1, 0, -1, 0, 0, 0, 0, 1, 0, 1, 0), (0, -0.5, 0, -1, 0, 0, 0, 0, 1, 0, 1, 0)),
            "Torso": ((0, 0, 0, -1, 0, 0, 0, 0, 1, 0, 1, 0), (0, 0, 0, -1, 0, 0, 0, 0, 1, 0, 1, 0)),
        }
        for part, (c0, c1) in studio.items():
            _, p0, r0, p1, r1 = ROBLOX_JOINTS[part]
            self.assertEqual((*p0, *sum(r0, ())), c0, part)
            self.assertEqual((*p1, *sum(r1, ())), c1, part)

    def roblox_transform_for_blender_turn(self, part, pivot, rot):
        offset = [pivot[i] - sum(rot[i][k] * pivot[k] for k in range(3)) for i in range(3)]
        delta = [[*rot[i], offset[i]] for i in range(3)] + [[0, 0, 0, 1]]
        return joint_transforms({part: blender_to_roblox(delta)})[part]

    def expected(self, part, roblox_rot):
        _, _, r0, _, _ = ROBLOX_JOINTS[part]
        c0 = (r0, (0, 0, 0))
        return _compose(_compose(_invert(c0), (roblox_rot, (0, 0, 0))), c0)[0], (0.0, 0.0, 0.0)

    def test_blender_arm_raised_forward_matches_the_roblox_joint_rotation(self):
        # Blender: the rig faces -Y and the right arm pivots at (-1, 0, 3.5); -90 degrees about X swings it
        # forward. In Roblox that is +90 degrees about the torso's X axis, seen through C0.
        got = self.roblox_transform_for_blender_turn("Right Arm", (-1, 0, 3.5), ((1, 0, 0), (0, 0, 1), (0, -1, 0)))
        self.assertFrameClose(got, self.expected("Right Arm", ((1, 0, 0), (0, 0, -1), (0, 1, 0))))

    def test_blender_arms_raised_sideways_match_the_roblox_joint_rotation(self):
        # Blender +90 about Y swings the right arm toward -X (the character's right); Roblox: +90 about Z.
        got = self.roblox_transform_for_blender_turn("Right Arm", (-1, 0, 3.5), ((0, 0, 1), (0, 1, 0), (-1, 0, 0)))
        self.assertFrameClose(got, self.expected("Right Arm", ((0, -1, 0), (1, 0, 0), (0, 0, 1))))
        got = self.roblox_transform_for_blender_turn("Left Arm", (1, 0, 3.5), ((0, 0, -1), (0, 1, 0), (1, 0, 0)))
        self.assertFrameClose(got, self.expected("Left Arm", ((0, 1, 0), (-1, 0, 0), (0, 0, 1))))

    def test_luau_marks_moved_limbs_and_poses_only_listed_parts(self):
        rest = joint_transforms({})
        moved = dict(rest, **{"Right Arm": (self.IDENTITY, (0.0, 0.0, -0.5))})
        src = luau_keyframes([(0, rest), (0.5, moved)], "Stand Punch", parts=("Right Arm", "Torso"))
        self.assertIn('local PARTS = { "Torso", "Right Arm" }', src)
        self.assertIn('SetAttribute("IntendedOffsets", true)', src)
        self.assertIn("{0.5, {0, 0, 0, 1, 0, 0, 0, 1, 0, 0, 0, 1}, {0, 0, -0.5, 1,", src)
        self.assertNotIn("IntendedOffsets", luau_keyframes([(0, rest), (1, rest)], "Idle", "Idle", True))

    def test_luau_rejects_bad_input(self):
        rest = joint_transforms({})
        for kwargs in ({"priority": "High"}, {"name": 'x"; os.exit() --'}, {"frames": [(0.1, rest)]},
                       {"frames": [(0, rest), (0, rest)]}, {"parts": ("Wing",)}):
            args = {"frames": [(0, rest), (1, rest)], "name": "Clip", **kwargs}
            with self.assertRaises(ValueError):
                luau_keyframes(args.pop("frames"), args.pop("name"), **args)



class ClipSpecTest(unittest.TestCase):
    def test_pose_round_trip_including_slide_split(self):
        from r6_bake import _transform_error, pose_from_transform, transform_from_pose
        poses = {"Torso": {"forward": 25, "tilt": -10, "yaw": 40, "offset": (0.2, -0.6, -1.4)},
                 "Head": {"forward": -15, "tilt": 8, "yaw": -35},
                 "Right Arm": {"forward": 120, "out": 30, "twist": -45, "offset": (1.2, 0.9, -0.8)},
                 "Left Leg": {"forward": -40, "out": 12, "twist": 9, "slide": 0.5}}
        for part, pose in poses.items():
            t = transform_from_pose(part, pose)
            back = pose_from_transform(part, t, 6, 6)
            deg, studs = _transform_error(transform_from_pose(part, back), t)
            self.assertLess(deg, 1e-3, part)
            self.assertLess(studs, 1e-4, part)
        long_offset = pose_from_transform("Right Arm", transform_from_pose("Right Arm", poses["Right Arm"]), 6, 6)
        self.assertIn("slide", long_offset)

    def test_ease_endpoints_and_shapes(self):
        from r6_bake import ease
        for style, direction in (("Linear", "In"), ("CubicV2", "In"), ("CubicV2", "Out"), ("CubicV2", "InOut")):
            self.assertAlmostEqual(ease(style, direction, 0), 0)
            self.assertAlmostEqual(ease(style, direction, 1), 1)
        self.assertLess(ease("CubicV2", "In", 0.5), 0.5)
        self.assertGreater(ease("CubicV2", "Out", 0.5), 0.5)
        self.assertEqual(ease("Constant", "In", 0.99), 0)

    def test_fit_spec_adds_breakdowns_until_within_tolerance(self):
        from r6_bake import ROBLOX_PARTS, _transform_error, fit_spec, spec_transform, transform_from_pose
        frames = []
        for f in range(31):  # an arm swing that is not an ease between its two end keys
            swing = 90 * math.sin(math.pi * f / 30)
            frames.append({p: transform_from_pose(p, {"forward": swing} if p == "Right Arm" else {})
                           for p in ROBLOX_PARTS})
        spec, report = fit_spec("Swing", frames, [0, 30], fps=30)
        self.assertTrue(report["added"])
        self.assertLessEqual(report["max_deg"], 3.0)
        for f in range(31):
            deg, _ = _transform_error(spec_transform(spec, "Right Arm", f / 30), frames[f]["Right Arm"])
            self.assertLessEqual(deg, 3.0 + 1e-6)

    def test_luau_spec_writes_fields_and_empty_poses(self):
        from r6_bake import luau_spec
        spec = {"name": "T", "priority": "Action", "looped": False, "intendedOffsets": True, "keys": [
            {"time": 0, "name": "f0", "easing": "Linear", "direction": "In", "poses": {"Torso": {}}},
            {"time": 0.5, "name": "f30", "easing": "CubicV2", "direction": "Out",
             "poses": {"Torso": {"forward": 10, "offset": (0, -0.5, 0)}}}]}
        src = luau_spec(spec, "header")
        self.assertIn('["Torso"] = {},', src)
        self.assertIn("forward = 10, offset = Vector3.new(0, -0.5, 0)", src)
        self.assertIn("intendedOffsets = true", src)
        self.assertTrue(src.startswith("-- header\nreturn {"))


if __name__ == "__main__":
    unittest.main()
