"""Floating stand double punch for r6_bake.py: rear cross, then lead punch (40 frames at 30 fps, baked at 60).

Both hip joints are moved 0.5 studs forward and 0.4 up (hip_offset), so the whole legs sit further
in front and higher. The legs trail back, away from the target, straight R6 legs 28 and 16 degrees
behind vertical with the body leaning slightly toward the target, given as world directions that follow a fifth of the torso's turn, so they barely move while
the arms and torso work. Each punch pulls the shoulder back with a 44-54 degree torso turn and the body drawn back 0.2-0.3 studs, the arm horizontal while the
arm keeps pointing forward, the fist beside the ribs facing the target. The punch is a short raise to
horizontal plus the torso turning about 50 degrees through and lunging about 0.85 studs, and the arm slides 0.6 studs out
of its shoulder along the punch ("extend"), so the fist lands about 4.3 studs ahead (a target at
y = -4.8). Two frames after contact the arm bounces back and the torso
un-turns a little, then the arm re-extends and holds. The second punch loads from the first one's turn.
Run after r6_bake.py in the same Blender namespace (it uses stance): bake(SPEC).
"""
Z = 3.45


def legs(yaw=0.0):
    """Knees-up floating legs fixed in world space; they follow a fifth of the torso's turn so they barely move."""
    return stance(-28, -5, yaw / 5, 8), stance(-16, 7, yaw / 5, -6)


GUARD_R = ("local", (-0.3, -1.25, 1.75), 15)
GUARD_L = ("local", (0.25, -1.45, 1.7), -15)
PULL_R = ("local", (-1.45, -1.35, 0.5), 5)   # horizontal, forward and a little out; the torso turn takes the shoulder back
PULL_L = ("local", (1.45, -1.35, 0.8), -5)     # higher: the torso pitches more on this load
TIGHT_R = ("local", (-0.35, -1.05, 1.6), 10)
TIGHT_L = ("local", (0.3, -1.0, 1.6), -10)


def pose(t, h, r, l, extend=None):
    rr, ll = legs(t[1])
    return {"t": t, "h": h, "Right Arm": r, "Left Arm": l, "Right Leg": rr, "Left Leg": ll, "extend": extend or {}}


IDLE = pose(((0, 0, Z), -10, 4, 0), (8, 2), GUARD_R, GUARD_L)
KEYS = {
    0: IDLE,
    5: pose(((0, 0.22, Z + 0.04), -44, 2, -4), (34, 2), PULL_R, ("local", (0.45, -1.75, 1.0), -20)),
    7: pose(((0, 0.28, Z + 0.05), -52, 1, -5), (40, 2), ("local", (-1.6, -1.25, 0.5), 5), ("local", (0.45, -1.8, 0.95), -20)),
    10: pose(((0, -0.85, Z - 0.1), 50, 24, 12), (-34, -8), ("reach", (0.08, -1, 0.02), 90), TIGHT_L, {"Right Arm": 0.6}),
    12: pose(((0, -0.72, Z - 0.07), 44, 21, 10), (-22, -6), ("reach", (0.1, -1, -0.14), 70), TIGHT_L, {"Right Arm": 0.35}),
    14: pose(((0, -0.82, Z - 0.1), 48, 23, 11), (-24, -7), ("reach", (0.08, -1, -0.02), 85), TIGHT_L, {"Right Arm": 0.55}),
    17: pose(((0, -0.2, Z), 46, 12, 7), (-34, 0), ("local", (-0.45, -1.7, 1.0), 20), PULL_L),
    19: pose(((0, -0.12, Z + 0.02), 54, 10, 8), (-40, 0), ("local", (-0.45, -1.75, 0.95), 20), ("local", (1.6, -1.25, 0.8), -5)),
    22: pose(((0, -0.9, Z - 0.1), -50, 24, -12), (34, -8), TIGHT_R, ("reach", (-0.08, -1, 0.02), -90), {"Left Arm": 0.6}),
    24: pose(((0, -0.77, Z - 0.07), -44, 21, -10), (22, -6), TIGHT_R, ("reach", (-0.1, -1, -0.14), -70), {"Left Arm": 0.35}),
    26: pose(((0, -0.87, Z - 0.1), -48, 23, -11), (24, -7), TIGHT_R, ("reach", (-0.08, -1, -0.02), -85), {"Left Arm": 0.55}),
    32: pose(((0, -0.2, Z - 0.08), -14, 10, -2), (10, 0), GUARD_R, ("local", (0.35, -1.4, 1.5), -15)),
    40: IDLE,
}
SPEC = {"armature": "R6_Armature", "action": "DoublePunch", "keys": KEYS, "hip_offset": (0, -0.5, 0.4), "ease_out": [7, 10, 19, 22]}
