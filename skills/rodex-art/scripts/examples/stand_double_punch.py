"""Floating stand double punch for r6_bake.py: rear cross, then lead punch (40 frames at 30 fps, baked at 60).

Approved by the user on 2026-12-03; references/production/r6-animation.md ("Floating stand attacks:
the approved recipe") explains each value. Copy it for new stand attacks and change the moves only.

Legs: one held pose, 28 and 16 degrees behind vertical (trailing away from the target), as world
directions that follow a fifth of the torso's turn. hip_offset moves both hip joints 0.5 studs forward
and 0.4 up, so the whole legs sit in front and higher.
Arms: each load turns the torso 44-52 degrees away while the punching arm stays horizontal and points
forward, so the shoulder goes back and the fist still faces the target. Each hit turns about 50 degrees
through and lunges about 0.85 studs, the arm on the target line with "extend" sliding it 0.6 studs out
of its shoulder. Two frames later it bounces back (extend 0.35), then re-extends (0.55) and holds. The
fist lands about 4.3 studs ahead (target origin at y = -4.8). The second punch loads from the first
one's turn.
Run after r6_bake.py in the same Blender namespace (it uses stance): bake(SPEC).
"""
Z = 3.45


def legs(yaw=0.0):
    """Trailing floating legs fixed in world space; they follow a fifth of the torso's turn so they barely move."""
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
