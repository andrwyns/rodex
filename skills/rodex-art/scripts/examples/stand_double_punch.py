"""Floating stand double punch for r6_bake.py: lead jab then rear cross (24 frames at 30 fps, baked at 60).

A floating stand has no floor to plant on, so its straight R6 legs are given as torso-space "hang"
directions held forward of the hips. That reads as bent knees, as in a flying pose, and the legs ride the
body's lean. The ready pose leans back slightly with the legs 20-34 degrees forward. On each load the
legs trail a little; on each contact the body pitches 28-33 degrees into the punch and the legs swing
55-75 degrees forward of the torso, so in profile both feet stay at least 15 degrees ahead of the hips.
The leg on the punching side leads.
Run after r6_bake.py in the same Blender namespace (it uses hang): bake(SPEC).
"""

GUARD_R = ("local", (-0.55, -1.55, 1.15), 10)
GUARD_L = ("local", (0.45, -1.85, 1.35), -20)
TIGHT_R = ("local", (-0.5, -1.15, 1.42), 10)
TIGHT_L = ("local", (0.45, -1.1, 1.42), -10)
CHAMBER_R = ("local", (-1.3, -0.95, 1.2), 95)
Z = 3.6                     # floating: the feet hang about 0.6 studs above the floor


def pose(t, h, right, left, right_leg, left_leg):
    return {"t": t, "h": h, "Right Arm": right, "Left Arm": left, "Right Leg": right_leg, "Left Leg": left_leg}


READY = pose(((0, 0, Z), -12, -4, 0), (8, 2), GUARD_R, GUARD_L, hang(34, -3.5), hang(20, 4.5))
KEYS = {
    0: READY,
    # jab load: the body draws back and up, the legs trail a little
    4: pose(((0, 0.12, Z + 0.05), -2, -8, 2), (2, 4), GUARD_R, ("local", (0.55, -1.3, 1.2), -20),
            hang(22, -3.5), hang(14, 4.5)),
    # jab contact: the body pitches in and lunges, the legs swing forward under it (the bent-knee read)
    7: pose(((0, -0.5, Z - 0.1), -36, 28, 8), (22, -18), TIGHT_R, ("reach", (-0.1, -1, -0.02), 90),
            hang(55, -3.5), hang(72, 5)),
    9: pose(((0, -0.45, Z - 0.08), -32, 24, 7), (20, -16), TIGHT_R, ("reach", (-0.12, -1, -0.2), 80),
            hang(52, -3.5), hang(68, 5)),
    # cross load: twist the other way, the legs ease back
    12: pose(((0, -0.2, Z), -42, 8, -5), (35, -6), CHAMBER_R, TIGHT_L, hang(30, -3.5), hang(38, 4.5)),
    # cross contact: the deepest lean, the right leg now leads
    15: pose(((0, -0.8, Z - 0.15), 36, 33, 12), (-24, -21), ("reach", (0.12, -1, -0.04), 90), TIGHT_L,
             hang(75, -6), hang(56, 4.5)),
    17: pose(((0, -0.75, Z - 0.13), 32, 29, 10), (-21, -19), ("reach", (0.12, -1, -0.2), 80), TIGHT_L,
             hang(70, -6), hang(53, 4.5)),
    24: READY,
}
SPEC = {"armature": "R6_Armature", "action": "StandDoublePunch", "keys": KEYS, "ease_out": [4, 12]}
