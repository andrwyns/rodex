"""Rear-leg front kick spec for r6_bake.py (40 frames authored at 30 fps, baked at 60 fps; orthodox stance).

Phases follow the kick lessons in references/production/r6-reference-library.md:
weight shift onto the lead foot, knee chamber with the shin tucked under it,
ease-out extension to impact, an exaggerated impact frame, re-chamber, and the
foot set back down. The torso leans away from the kick and the arms swing out.
Run after r6_bake.py in the same Blender namespace: bake(SPEC).
"""

LEG_REACH = 0.7 + 2.0          # implied thigh + block: a fully straight leg
LEAD = ("world", (0.9, -1.15, 0), (0.35, -1, 0), -10)     # planted support foot
REAR_STANCE = ("world", (-1.0, 2.0, 0), (-0.2, -1, 0), 35)
GUARD_R = ("local", (-0.55, -1.55, 1.15), (-0.4, 0.3, -1), 10)
GUARD_L = ("local", (0.45, -1.85, 1.35), (0.45, 0.2, -1), -20)
# kicking: right arm swings back and out, left arm stays forward for balance
ARM_BACK = ("local", (-1.9, 1.2, -0.2), (-0.4, 0.6, -0.7), 20)
ARM_FWD = ("local", (0.75, -1.8, 1.1), (0.8, 0.2, -1), -25)
CHAMBER = ("world", (-0.25, 0.25, 0.85), (0, -1, 0.8), 0)   # knee up and forward, shin tucked back
# A target moving in a straight line past the shoulder or hip comes closer than |block - upper|
# and the joint flips. These via poses swing the hand down and the foot around the knee instead.
ARM_DOWN = ("local", (-1.3, -0.5, -0.8), (-0.3, 1, -0.2), 10)
ARM_OPEN = ("local", (-1.7, 0.9, -0.5), (-0.4, 0.6, -0.7), 15)
SHIN_DOWN = ("world", (-0.15, -1.56, 0.37), (0, -1, 0.6), 0)   # breakdown: shin hanging under the high knee
SHIN_SWING = ("world", (-0.15, -2.4, 0.86), (0, -0.6, 1), 0)  # knee still high, shin halfway out


def pose(t, h, ra, la, rl):
    return {"t": t, "h": h, "Right Arm": ra, "Left Arm": la, "Right Leg": rl, "Left Leg": LEAD}


READY = pose(((0, 0, 2.5), -12, 6, 0), (8, -4), GUARD_R, GUARD_L, REAR_STANCE)
KEYS = {
    0: READY,
    # weight onto the lead foot, rear heel peels off the floor
    6: pose(((0.3, -0.35, 2.45), -6, 4, -5), (4, -4), ARM_DOWN, GUARD_L,
            ("world", (-0.85, 1.6, 0.3), (-0.1, -1, 0.3), 25)),
    # chamber: torso rises and leans back, knee comes up, arms start to open
    11: pose(((0.35, -0.4, 2.6), 0, -10, -4), (0, 6),
             ARM_OPEN, ARM_FWD, CHAMBER),
    13: pose(((0.35, -0.41, 2.59), 2, -13, -5), (-2, 8), ARM_OPEN, ARM_FWD, SHIN_DOWN),
    14.5: pose(((0.35, -0.42, 2.58), 4, -15, -5), (-3, 10), ARM_OPEN, ARM_FWD, SHIN_SWING),
    # impact: leg straight out of the hip at waist height, torso leaning away
    16: pose(((0.35, -0.45, 2.55), 8, -20, -6), (-6, 14), ARM_BACK, ARM_FWD,
             ("reach", (0.05, -1, 0.12), LEG_REACH - 0.005, (0, -0.2, 1), 0)),
    # exaggerated impact: a little higher and further back for one beat
    18: pose(((0.35, -0.5, 2.55), 10, -26, -7), (-8, 18), ARM_BACK, ARM_FWD,
             ("reach", (0.05, -1, 0.28), LEG_REACH - 0.003, (0, -0.2, 1), 0)),
    20: pose(((0.35, -0.45, 2.57), 5, -16, -5), (-4, 10), ARM_BACK, ARM_FWD, SHIN_SWING),
    21.5: pose(((0.35, -0.42, 2.56), 3, -12, -4), (-2, 7), ARM_OPEN, ARM_FWD, SHIN_DOWN),
    # re-chamber before setting the foot down
    24: pose(((0.35, -0.4, 2.55), 2, -8, -4), (0, 4),
             ARM_OPEN, ARM_FWD, CHAMBER),
    28: pose(((0.15, -0.15, 2.42), -8, 4, -2), (4, -4), ARM_DOWN, GUARD_L,
             ("world", (-0.9, 1.7, 0.25), (-0.15, -1, 0.3), 30)),
    32: pose(((0, 0, 2.44), -12, 7, 0), (8, -4), GUARD_R, GUARD_L, REAR_STANCE),   # settle with a small dip
    40: READY,
}
SPEC = {"armature": "R6_Armature", "action": "FrontKick", "keys": KEYS, "ease_out": [], "through": [13, 21.5]}
