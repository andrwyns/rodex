"""Heavy punch spec for r6_bake.py (53 frames authored at 30 fps, baked at 60 fps; right hand, orthodox stance).

Phases follow references/production/r6-animation.md: guard, two-stage load with
the fist at chest height, held tremble, a 4-frame ease-out release into a straight
shoulder-height arm, recoil, a short hold and a dip back to guard.
Run after r6_bake.py in the same Blender namespace: bake(SPEC).
"""

ARM_REACH = 0.9 + 2.0          # implied upper arm + block: a fully straight arm
FWD = (0.12, -1, -0.04)        # toward the target, angled slightly to the centre line
HIT = ("reach", FWD, ARM_REACH - 0.002, (-0.4, 0, -1), -90)
GUARD_TIGHT = ("local", (0.45, -1.05, 1.45), (0.3, 0.3, -1), -10)
# planted feet: lead (left) foot forward, rear foot back; z=0 keeps them on the floor
LEGS = {"Left Leg": ("world", (0.9, -1.15, 0), (0.35, -1, 0), -10),
        "Right Leg": ("world", (-1.0, 2.0, 0), (-0.2, -1, 0), 35)}


def pose(t, h, right, left):
    return {"t": t, "h": h, "Right Arm": right, "Left Arm": left, **LEGS}


READY = pose(((0, 0, 2.5), -12, 6, 0), (8, -4),
             ("local", (-0.55, -1.55, 1.15), (-0.4, 0.3, -1), 10),
             ("local", (0.45, -1.85, 1.35), (0.45, 0.2, -1), -20))
CHAMBER_T, CHAMBER_FIST = ((0, 0.15, 2.32), -46, 6, -6), (-1.35, -1.0, 1.2)
LEAD_OUT = ("local", (0.1, -2.3, 1.25), (0.6, 0, -1), -30)

KEYS = {
    0: READY,
    6: pose(((0, 0.08, 2.4), -28, 4, -3), (22, -5),
            ("local", (-1.3, -1.2, 1.15), (-0.3, 1, -0.3), 60),
            ("local", (0.3, -2.05, 1.3), (0.5, 0.1, -1), -25)),
    13: pose(CHAMBER_T, (40, -7), ("local", CHAMBER_FIST, (-0.2, 1, -0.25), 95), LEAD_OUT),
    19: pose(((0, 0.2, 2.3), -52, 5, -7), (45, -7),
             ("local", (-1.4, -0.95, 1.22), (-0.2, 1, -0.2), 100), LEAD_OUT),
    23: pose(((0, -0.3, 2.22), 28, 16, 8), (-22, -8), HIT, GUARD_TIGHT),
    26: pose(((0, -0.22, 2.27), 22, 13, 6), (-18, -7),
             ("reach", FWD, ARM_REACH - 0.45, (-0.4, 0, -1), -80),
             ("local", (0.45, -1.1, 1.42), (0.3, 0.3, -1), -10)),
    29: pose(((0, -0.28, 2.24), 26, 15, 7), (-20, -8),
             ("reach", FWD, ARM_REACH - 0.006, (-0.4, 0, -1), -88), GUARD_TIGHT),
    37: pose(((0, -0.25, 2.26), 30, 14, 6), (-18, -7),
             ("reach", FWD, ARM_REACH - 0.01, (-0.4, 0, -1), -85),
             ("local", (0.5, -1.1, 1.4), (0.35, 0.3, -1), -12)),
    45: pose(((0, -0.08, 2.36), 8, 9, 2), (0, -5),
             ("local", (-0.65, -1.6, 1.0), (-0.4, 0.3, -1), 15),
             ("local", (0.45, -1.8, 1.25), (0.45, 0.2, -1), -18)),
    53: READY,
}
# held tremble: small alternating offsets that the monotone cubic turns into a smooth shake
for f, s in ((14.5, 1), (16, -1), (17.5, 0.6)):
    (c, y, p, r) = CHAMBER_T
    fist = tuple(v + d * s for v, d in zip(CHAMBER_FIST, (0.03, 0.03, 0.04)))
    KEYS[f] = pose(((c[0], c[1] + 0.02, c[2] - 0.01 * s), y - 2 - 1.5 * s, p + 0.6 * s, r + 1.0 * s),
                   (40, -7), ("local", fist, (-0.2, 1, -0.25), 95 + 5 * s), LEAD_OUT)

SPEC = {"armature": "R6_Armature", "action": "HeavyPunch", "keys": KEYS, "ease_out": [19]}
