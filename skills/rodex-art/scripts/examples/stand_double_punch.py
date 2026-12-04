"""Floating stand double punch for r6_bake.py: rear cross, then lead punch (40 frames at 30 fps, baked at 60).

Both hip joints are moved 0.5 studs forward and 0.4 up (hip_offset), so the whole legs sit further
in front and higher. The legs trail back, away from the target, straight R6 legs 28 and 16 degrees
behind vertical with the body leaning slightly toward the target, given as world directions that follow a third of the torso's turn, so they barely move while
the arms and torso work. Each punch pulls the shoulder back with a 32-36 degree torso turn while the
arm keeps pointing forward, the fist beside the ribs facing the target. The punch is a short raise to
horizontal plus the torso turning through. Two frames after contact the arm bounces back and the torso
un-turns a little, then the arm re-extends and holds. The second punch loads from the first one's turn.
Run after r6_bake.py in the same Blender namespace (it uses stance): bake(SPEC).
"""
Z = 3.45


def legs(yaw=0.0):
    """Knees-up floating legs fixed in world space; they follow a third of the torso's turn so they barely move."""
    return stance(-28, -5, yaw / 3, 8), stance(-16, 7, yaw / 3, -6)


GUARD_R = ("local", (-0.3, -1.25, 1.75), 15)
GUARD_L = ("local", (0.25, -1.45, 1.7), -15)
PULL_R = ("local", (-1.05, -1.45, 0.1), 5)     # fist still forward; the torso turn takes the shoulder back
PULL_L = ("local", (1.05, -1.45, 0.1), -5)
TIGHT_R = ("local", (-0.35, -1.05, 1.6), 10)
TIGHT_L = ("local", (0.3, -1.0, 1.6), -10)


def pose(t, h, r, l):
    rr, ll = legs(t[1])
    return {"t": t, "h": h, "Right Arm": r, "Left Arm": l, "Right Leg": rr, "Left Leg": ll}


IDLE = pose(((0, 0, Z), -10, 4, 0), (8, 2), GUARD_R, GUARD_L)
KEYS = {
    0: IDLE,
    5: pose(((0, 0.12, Z + 0.03), -32, 6, -3), (26, 2), PULL_R, ("local", (0.45, -1.7, 1.0), -20)),
    7: pose(((0, 0.14, Z + 0.03), -36, 7, -4), (30, 2), ("local", (-1.05, -1.35, 0.0), 5), ("local", (0.45, -1.75, 0.95), -20)),
    10: pose(((0, -0.25, Z - 0.06), 26, 20, 9), (-18, -6), ("reach", (0.1, -1, 0.02), 90), TIGHT_L),
    12: pose(((0, -0.18, Z - 0.04), 22, 18, 8), (-15, -5), ("reach", (0.12, -1, -0.14), 70), TIGHT_L),
    14: pose(((0, -0.24, Z - 0.06), 25, 19, 9), (-17, -6), ("reach", (0.1, -1, -0.02), 85), TIGHT_L),
    17: pose(((0, -0.05, Z), 34, 12, 6), (-26, 0), ("local", (-0.45, -1.7, 1.0), 20), PULL_L),
    19: pose(((0, -0.03, Z), 38, 11, 7), (-30, 0), ("local", (-0.45, -1.75, 0.95), 20), ("local", (1.05, -1.35, 0.0), -5)),
    22: pose(((0, -0.3, Z - 0.06), -26, 20, -9), (18, -6), TIGHT_R, ("reach", (-0.1, -1, 0.02), -90)),
    24: pose(((0, -0.23, Z - 0.04), -22, 18, -8), (15, -5), TIGHT_R, ("reach", (-0.12, -1, -0.14), -70)),
    26: pose(((0, -0.29, Z - 0.06), -25, 19, -9), (17, -6), TIGHT_R, ("reach", (-0.1, -1, -0.02), -85)),
    32: pose(((0, -0.08, Z - 0.08), -12, 10, -2), (10, 0), GUARD_R, ("local", (0.35, -1.4, 1.5), -15)),
    40: IDLE,
}
SPEC = {"armature": "R6_Armature", "action": "DoublePunch", "keys": KEYS, "hip_offset": (0, -0.5, 0.4), "ease_out": [7, 10, 19, 22]}
