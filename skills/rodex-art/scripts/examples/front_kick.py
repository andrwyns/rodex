"""Rear-leg front kick spec for r6_bake.py (40 frames authored at 30 fps, baked at 60 fps; orthodox stance).

Phases follow the kick lessons in references/production/r6-reference-library.md:
weight shift onto the lead foot, chamber, ease-out extension to impact, an
exaggerated impact frame, re-chamber, and the foot set back down. An R6 leg has
no knee, so the chamber is the whole leg swung forward and up about 60 degrees
with the torso leaning back; the kick is the same leg snapped up to waist height.
Run after r6_bake.py in the same Blender namespace: bake(SPEC).
"""

LEAD = ("world", (0.9, -1.15, 0), -10)     # planted support foot (z=0: on the floor)
REAR_STANCE = ("world", (-1.0, 2.0, 0), 35)
GUARD_R = ("local", (-0.55, -1.55, 1.15), 10)
GUARD_L = ("local", (0.45, -1.85, 1.35), -20)
# kicking: right arm swings back and out, left arm stays forward for balance
ARM_BACK = ("local", (-1.9, 1.2, -0.2), 20)
ARM_FWD = ("local", (0.75, -1.8, 1.1), -25)
ARM_DOWN = ("local", (-1.3, -0.5, -0.8), 10)
ARM_OPEN = ("local", (-1.7, 0.9, -0.5), 15)
CHAMBER = ("reach", (0.05, -1, -0.65), 0)     # whole leg swung forward and up: the read of a raised knee
KICK = ("reach", (0.05, -1, 0.12), 0)        # leg straight out of the hip at waist height
KICK_HIGH = ("reach", (0.05, -1, 0.3), 0)    # exaggerated impact for one beat


def pose(t, h, ra, la, rl):
    return {"t": t, "h": h, "Right Arm": ra, "Left Arm": la, "Right Leg": rl, "Left Leg": LEAD}


READY = pose(((0, 0, 2.9), -12, 6, 0), (8, -4), GUARD_R, GUARD_L, REAR_STANCE)
KEYS = {
    0: READY,
    # weight onto the lead foot, rear foot peels off the floor
    6: pose(((0.2, -0.2, 2.88), -6, 4, -5), (4, -4), ARM_DOWN, GUARD_L, ("world", (-0.85, 1.6, 0.3), 25)),
    # chamber: torso leans back and drops slightly (the roll lifts the support hip), leg swings up, arms start to open
    11: pose(((0.25, -0.22, 2.88), 0, -10, -4), (0, 6), ARM_OPEN, ARM_FWD, CHAMBER),
    16: pose(((0.25, -0.2, 2.82), 8, -20, -6), (-6, 14), ARM_BACK, ARM_FWD, KICK),
    18: pose(((0.25, -0.18, 2.8), 10, -26, -7), (-8, 18), ARM_BACK, ARM_FWD, KICK_HIGH),
    # re-chamber before setting the foot down
    23: pose(((0.25, -0.2, 2.86), 2, -8, -4), (0, 4), ARM_OPEN, ARM_FWD, CHAMBER),
    28: pose(((0.1, -0.08, 2.88), -8, 4, -2), (4, -4), ARM_DOWN, GUARD_L, ("world", (-0.9, 1.7, 0.25), 30)),
    32: pose(((0, 0, 2.86), -12, 7, 0), (8, -4), GUARD_R, GUARD_L, REAR_STANCE),   # settle with a small dip
    40: READY,
}
SPEC = {"armature": "R6_Armature", "action": "FrontKick", "keys": KEYS, "ease_out": [11]}
