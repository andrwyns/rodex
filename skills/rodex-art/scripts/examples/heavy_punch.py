"""Heavy punch spec for r6_bake.py (53 frames authored at 30 fps, baked at 60 fps; right hand, orthodox stance).

Phases follow references/production/r6-animation.md: guard, two-stage load with
the fist cocked back at chest height, held tremble, a 4-frame ease-out release into
a straight shoulder-height arm, recoil, a short hold and a dip back to guard.
Limbs are rigid and only rotate at the shoulder and hip; depth comes from the torso
twisting, leaning and dipping (2.76-2.9 studs, where the legs still look planted).
Run after r6_bake.py in the same Blender namespace: bake(SPEC).
"""

FWD = (0.12, -1, -0.04)        # toward the target, angled slightly to the centre line
HIT = ("reach", FWD, -90)
RECOIL = ("reach", (0.16, -1, -0.2), -80)
GUARD_TIGHT = ("local", (0.45, -1.05, 1.45), -10)
# planted feet: z=0 keeps them on the floor; x, y give the direction each leg splays toward
LEGS = {"Left Leg": ("world", (0.9, -1.15, 0), -10),
        "Right Leg": ("world", (-1.0, 2.0, 0), 35)}


def pose(t, h, right, left):
    return {"t": t, "h": h, "Right Arm": right, "Left Arm": left, **LEGS}


READY = pose(((0, 0, 2.9), -12, 6, 0), (8, -4),
             ("local", (-0.55, -1.55, 1.15), 10),
             ("local", (0.45, -1.85, 1.35), -20))
CHAMBER_T, CHAMBER_FIST = ((0, 0.08, 2.81), -46, 6, -6), (-1.35, 1.0, 0.6)   # arm swung back past the ribs
LEAD_OUT = ("local", (0.1, -2.3, 1.25), -30)

KEYS = {
    0: READY,
    6: pose(((0, 0.04, 2.85), -28, 4, -3), (22, -5),
            ("local", (-1.4, -0.4, 0.2), 60),
            ("local", (0.3, -2.05, 1.3), -25)),
    13: pose(CHAMBER_T, (40, -7), ("local", CHAMBER_FIST, 95), LEAD_OUT),
    19: pose(((0, 0.1, 2.8), -52, 5, -7), (45, -7),
             ("local", (-1.4, 1.1, 0.62), 100), LEAD_OUT),
    23: pose(((0, -0.15, 2.76), 28, 16, 8), (-22, -8), HIT, GUARD_TIGHT),
    26: pose(((0, -0.11, 2.79), 22, 13, 6), (-18, -7), RECOIL,
             ("local", (0.45, -1.1, 1.42), -10)),
    29: pose(((0, -0.14, 2.77), 26, 15, 7), (-20, -8), ("reach", FWD, -88), GUARD_TIGHT),
    37: pose(((0, -0.12, 2.78), 30, 14, 6), (-18, -7),
             ("reach", FWD, -85), ("local", (0.5, -1.1, 1.4), -12)),
    45: pose(((0, -0.04, 2.83), 8, 9, 2), (0, -5),
             ("local", (-0.65, -1.6, 1.0), 15),
             ("local", (0.45, -1.8, 1.25), -18)),
    53: READY,
}
# held tremble: small alternating offsets that the monotone cubic turns into a smooth shake
for f, s in ((14.5, 1), (16, -1), (17.5, 0.6)):
    (c, y, p, r) = CHAMBER_T
    fist = tuple(v + d * s for v, d in zip(CHAMBER_FIST, (0.03, 0.03, 0.04)))
    KEYS[f] = pose(((c[0], c[1] + 0.02, c[2] - 0.01 * s), y - 2 - 1.5 * s, p + 0.6 * s, r + 1.0 * s),
                   (40, -7), ("local", fist, 95 + 5 * s), LEAD_OUT)

SPEC = {"armature": "R6_Armature", "action": "HeavyPunch", "keys": KEYS, "ease_out": [19]}
