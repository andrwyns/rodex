"""Three-hit M1 chain spec for r6_bake.py (posed on 62 frames, retimed to 40 at 30 fps, baked at 60 fps; orthodox stance).

Battlegrounds-style chain from references/production/r6-reference-library.md: a lead
jab and a rear cross that alternate arms and torso twist, short loads and 3-frame
strikes, then an uppercut finisher with the largest pose and a held follow-through.
The strikes lean 28-33 degrees into the target with the head counter-pitched; the uppercut
sinks deep, rises above standing height and arches back with the off arm flung behind.
Before the uppercut the stance shuffles one stud forward (lead foot, then rear) so the
finisher reaches a target that the jab and cross reached at full extension; it steps back after.
Run after r6_bake.py in the same Blender namespace (it uses retime): bake(SPEC).
"""

FWD_R = (0.12, -1, -0.04)        # rear hand: toward the target, angled to the centre line
FWD_L = (-0.1, -1, -0.02)        # lead hand
LEAD = ("world", (0.9, -1.15, 0), -10)
REAR = ("world", (-1.0, 2.0, 0), 35)
REAR_UP = ("world", (-0.75, 0.8, 0.2), 30)    # heel off, drawn in under the rising body
REAR_STEP = ("world", (-0.85, 1.4, 0.5), 32)  # foot lifted mid-step so it does not slide along the floor
REAR_BACK = ("world", (-0.95, 1.5, 0.4), 34)  # lifted on the way back to the stance
LEAD_LIFT = ("world", (0.9, -1.65, 0.4), -10)   # shuffle forward: lead foot lifts first
LEAD_IN = ("world", (0.9, -2.15, 0), -10)          # lead foot planted one stud further on
REAR_LIFT = ("world", (-0.95, 1.5, 0.4), 34)     # then the rear foot follows
REAR_IN = ("world", (-1.0, 1.0, 0), 35)
LEAD_BACK = ("world", (0.9, -1.7, 0.4), -10)    # stepping back to the original stance
GUARD_R = ("local", (-0.55, -1.55, 1.15), 10)
GUARD_L = ("local", (0.45, -1.85, 1.35), -20)
TIGHT_R = ("local", (-0.5, -1.15, 1.42), 10)
TIGHT_L = ("local", (0.45, -1.1, 1.42), -10)
CHAMBER_R = ("local", (-1.3, -0.95, 1.2), 95)
LOW_R = ("local", (-0.95, -0.75, -0.45), 20)       # uppercut load: fist by the hip
MID_R = ("local", (-0.55, -1.45, 0.9), 0)         # breakdown in front of the chin
# uppercut contact: the rigid arm driven up and forward from the shoulder, fist above the forehead
UPPER_R = ("local", (-0.35, -1.1, 1.9), -20)
COUNTER_L = ("local", (1.55, 1.6, 0.1), -10)       # off arm flung back and out as counterweight
DOWN_L = ("local", (1.3, -0.55, -0.65), -10)       # breakdown: off hand swings down past the hip


def pose(t, h, right, left, rear=REAR, lead=LEAD):
    return {"t": t, "h": h, "Right Arm": right, "Left Arm": left, "Left Leg": lead, "Right Leg": rear}


def shift(limb, dy=-1.0):
    """The same world-space foot key, moved dy studs along the facing axis (the shuffle forward)."""
    form, (x, y, z), tw = limb
    return (form, (x, y + dy, z), tw)


READY = pose(((0, 0.0, 2.9), -12, 6, 0), (8, -4), GUARD_R, GUARD_L)
KEYS = {
    0: READY,
    # hit 1, lead jab: a small load away, then the left shoulder drives forward
    4: pose(((0, 0.05, 2.875), -2, 6, 2), (2, -4), GUARD_R,
            ("local", (0.55, -1.3, 1.2), -20)),
    7: pose(((0, -0.34, 2.8), -36, 28, 8), (22, -18), TIGHT_R,
            ("reach", FWD_L, 90)),
    9: pose(((0, -0.3, 2.81), -32, 24, 7), (20, -16), TIGHT_R,
            ("reach", (-0.12, -1, -0.2), 80)),          # recoil: the arm drops a little as it comes back
    # hit 2, rear cross: the jab's twist is already the load for the right side
    12: pose(((0, -0.05, 2.85), -42, 6, -5), (35, -6), CHAMBER_R, TIGHT_L),
    15: pose(((0, -0.56, 2.68), 36, 33, 12), (-24, -21),
             ("reach", FWD_R, -90), TIGHT_L),
    17: pose(((0, -0.5, 2.7), 32, 29, 11), (-22, -18),
             ("reach", (0.16, -1, -0.2), -80), TIGHT_L),
    # hit 3, uppercut finisher: shuffle a stud forward to close the distance (lead foot, then rear),
    # sink and coil, a short held load, then drive up through the legs into the target's chin
    20: pose(((0, -0.75, 2.71), -30, 24, -6), (30, -8), LOW_R, TIGHT_L, REAR, lead=LEAD_LIFT),
    22: pose(((0, -1.2, 2.66), -36, 28, -8), (32, -10), LOW_R, TIGHT_L, REAR_LIFT, lead=LEAD_IN),
    24: pose(((0, -1.31, 2.64), -40, 30, -9), (34, -11), LOW_R, TIGHT_L, REAR_IN, lead=LEAD_IN),
    26: pose(((0, -1.4, 2.875), -8, 8, 2), (10, 6), MID_R, DOWN_L, shift(REAR_STEP), lead=LEAD_IN),
    29: pose(((0, -1.5, 2.92), 24, -22, 10), (-10, 18), UPPER_R, COUNTER_L, shift(REAR_UP), lead=LEAD_IN),
    32: pose(((0, -1.55, 2.9), 28, -27, 11), (-10, 22),
             ("local", (-0.3, -0.95, 2.2), -15), COUNTER_L, shift(REAR_UP), lead=LEAD_IN),
    # held follow-through (0.5 s) while the target is in the air, then step back and dip to guard;
    # the off hand returns low past the hip, since a straight path from behind the shoulder flips the elbow
    46: pose(((0, -1.52, 2.9), 26, -23, 10), (-10, 20),
             ("local", (-0.32, -1.0, 2.1), -18),
             ("local", (1.5, 1.45, 0.0), -10), shift(REAR_UP), lead=LEAD_IN),
    54: pose(((0, -0.7, 2.84), 0, 9, 2), (4, -4),
             ("local", (-0.7, -1.5, 1.0), 15), DOWN_L, REAR_BACK, lead=LEAD_BACK),
    62: READY,
}
# The keys above are posed on a slow 62-frame timeline. M1_TIMING retimes them to fight speed
# (40 frames, 1.33 s): the jab strikes in 2 frames, the cross (with the biggest torso turn) and the uppercut in 2.5, loads and recoils shrink, and the uppercut's held
# follow-through becomes a 4.5-frame accent that flows into the recovery. Each pair is
# (posing frame, game frame); m1_combo_target.py uses the same map so the contacts stay in sync.
M1_TIMING = [(0, 0), (4, 3), (7, 5), (9, 6.5), (12, 8.5), (15, 11), (17, 12.5), (20, 14), (22, 15.5),
             (24, 17), (26, 18.5), (29, 21), (32, 23), (46, 27), (54, 33), (62, 40)]
SPEC = retime({"armature": "R6_Armature", "action": "M1Combo", "keys": KEYS,
               "ease_out": [4, 12, 26], "through": [26]}, M1_TIMING)
