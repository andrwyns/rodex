"""Grounded double punch for r6_bake.py: rear cross, then lead punch (42 frames at 30 fps, baked at 60).

Built from the punch and showcase references in references/production/r6-reference-library.md.
The feet never step. Both legs hold a split-stance triangle: the rear leg 24 degrees back and the lead
leg 22 degrees forward, each splayed 24 degrees out, so the front view is an A and the profile is a
split. On each hit the stance turns 16-20 degrees with the hips and the lead leg pushes a few degrees
further, so the legs do not cross into an X. The guard is compact, both fists at the face and the head
tucked. Each pull-back runs in two stages, low and out to the side, which avoids a twist flip at the
top of the arc. The release eases out over three frames into a hit with the torso turned about 30
degrees through, pitched 24-27 degrees in, tilted 12-13 degrees to the side and about 0.12 studs lower.
The fist then holds the line for five frames while the body keeps settling. The second punch loads from
the first one's twist, and the body dips below idle before it rises into the idle pose on the last key,
so the clip chains into a combo.
Run after r6_bake.py in the same Blender namespace (it uses stance): bake(SPEC).
"""


def legs(turn=0.0, push=0.0):
    """Rear (right) and lead (left) stance legs, turned with the hips; push swings the lead leg further."""
    return stance(-24 - push * 0.5, -24, turn, 12), stance(22 + push, 24, turn, -10)


GUARD_R = ("local", (-0.3, -1.25, 1.75), 15)
GUARD_L = ("local", (0.25, -1.45, 1.7), -15)
Z = 2.98                    # standing height for this stance: the feet sit on the floor at the idle pose


def pose(t, h, right, left, leg_pair=None):
    rear, lead = leg_pair or legs()
    return {"t": t, "h": h, "Right Arm": right, "Left Arm": left, "Right Leg": rear, "Left Leg": lead}


IDLE = pose(((0, 0, Z), -15, 12, 0), (10, 4), GUARD_R, GUARD_L)
KEYS = {
    0: IDLE,
    # cross load, stage 1: the torso turns away and the rear fist drops low and out by the hip
    4: pose(((0, 0.05, Z - 0.03), -34, 8, -4), (24, 4), ("local", (-1.45, -0.2, 0.55), 40),
            ("local", (0.35, -1.6, 1.5), -15), legs(-6)),
    # stage 2: the deepest load, the fist behind the body and the back almost toward the target
    8: pose(((0, 0.08, Z - 0.05), -48, 6, -6), (34, 6), ("local", (-1.5, 0.55, 0.35), 45),
            ("local", (0.45, -1.75, 1.4), -15), legs(-10)),
    # cross hit: the torso turns through, pitches in, tips to the side and drops; the lead leg pushes
    11: pose(((0, -0.15, Z - 0.12), 30, 24, 12), (-20, -12), ("reach", (0.1, -1, 0.03), 90),
             ("local", (0.3, -1.0, 1.6), -10), legs(18, 6)),
    # follow-through: the fist holds the line while the body keeps settling
    16: pose(((0, -0.18, Z - 0.14), 34, 27, 13), (-22, -14), ("reach", (0.1, -1, -0.02), 85),
             ("local", (0.35, -0.95, 1.55), -10), legs(20, 6)),
    # lead load: the rear fist returns to the guard and the lead fist drops out by the hip
    19: pose(((0, -0.08, Z - 0.07), 38, 16, 8), (-26, -6), ("local", (-0.4, -1.2, 1.6), 10),
             ("local", (1.4, -0.45, 0.75), -25), legs(16)),
    # lead hit: the twist unwinds the other way
    22: pose(((0, -0.15, Z - 0.12), -32, 24, -12), (20, -12), ("local", (-0.3, -1.0, 1.6), 10),
             ("reach", (-0.1, -1, 0.03), -90), legs(-16, 6)),
    27: pose(((0, -0.18, Z - 0.14), -36, 27, -13), (22, -14), ("local", (-0.32, -0.95, 1.55), 10),
             ("reach", (-0.1, -1, -0.02), -85), legs(-18, 6)),
    # recover: dip below idle, then rise into the idle pose
    34: pose(((0, -0.05, Z - 0.08), -22, 16, -4), (14, 2), GUARD_R, ("local", (0.4, -1.5, 1.4), -20), legs(-6)),
    42: IDLE,
}
SPEC = {"armature": "R6_Armature", "action": "DoublePunch", "keys": KEYS, "ease_out": [8, 19]}
