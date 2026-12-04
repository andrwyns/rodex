"""Target reactions for m1_combo.py (posed on the same 62 frames, retimed with its M1_TIMING), baked on a second rig.

Place the target first so the jab and cross land at full extension, then bake both:
    exec(open("r6_bake.py").read()); exec(open("examples/m1_combo.py").read()); bake(SPEC)
    copy_rig("Target", (0, -4.75, 0), 180)
    exec(open("examples/m1_combo_target.py").read()); bake(SPEC)

Keys are in the target's own space (it faces -Y toward the attacker; +Y is away). Each
reaction starts on the attacker's contact frame and snaps out with ease-out: the jab knocks
the head back, the cross twists the torso the other way and pushes it back, then the
target stumbles forward doubled over, which brings its chin onto the uppercut's path. The
uppercut launches it up and back through a backward rotation; it lands on its back with
a small bounce. Contact frames on the posing timeline (30 fps): jab 6.5, cross 15, uppercut 25.75.
"""


STAND_R = ("world", (-0.55, 0.05, 0), 0)
STAND_L = ("world", (0.55, -0.05, 0), 0)
HANG_R = ("local", (-1.25, -0.35, -1.35), 0)
HANG_L = ("local", (1.25, -0.35, -1.35), 0)
FWD_R = ("local", (-1.2, -0.9, -1.2), 0)        # arms hanging forward while doubled over
FWD_L = ("local", (1.2, -0.9, -1.2), 0)


def pose(t, h, ra=HANG_R, la=HANG_L, rl=STAND_R, ll=STAND_L):
    return {"t": t, "h": h, "Right Arm": ra, "Left Arm": la, "Right Leg": rl, "Left Leg": ll}


def dangle(dx, dy, dz):
    """Airborne legs: straight from the hips along a direction, not pinned to the floor."""
    return (("reach", (-dx, dy, dz), 0), ("reach", (dx, dy, dz), 0))


def arms(x, y, z):
    return ("local", (-x, y, z), 0), ("local", (x, y, z), 0)


def fling(dx, dy, dz):
    """Arms along a world direction, flung by the launch."""
    return (("reach", (-dx, dy, dz), 0), ("reach", (dx, dy, dz), 0))


IDLE = pose(((0, 0.0, 2.95), 0, 3, 0), (0, -2))
# lying on its back: torso centre 0.61, since the 1.2-stud-deep head sets the height
FLAT_L = dangle(0.15, -1, 0.0)
FLAT_A = (("reach", (-1, 0.15, 0), 0), ("reach", (1, 0.15, 0), 0))

KEYS = {
    0: IDLE,
    6.5: pose(((0, 0.0, 2.96), 0, 3, 0), (0, -2)),
    # jab lands on the right side: head snaps back, right shoulder pushed back, arms flinch
    8: pose(((0, 0.22, 2.925), -12, -12, -4), (-8, -20), *arms(1.33, -0.1, -0.95)),
    11: pose(((0, 0.1, 2.94), -4, -4, -1), (-2, -6)),
    15: pose(((0, -0.12, 2.95), 0, 2, 0), (0, -2)),   # steps back in after the jab, into the cross
    # cross: a bigger snap that twists the other way and pushes the body back
    16.5: pose(((0, 0.4, 2.84), 14, -20, 6), (10, -28), *arms(1.6, 0.45, -0.55)),
    19: pose(((0, 0.3, 2.84), 6, -5, 2), (4, -8)),
    # stun: stumbles forward doubled over, which puts the chin on the uppercut's path
    22: pose(((0, -0.75, 2.825), 0, 35, 0), (0, -15), FWD_R, FWD_L),
    24: pose(((0, -0.78, 2.815), 2, 37, 1), (-2, -15), FWD_R, FWD_L),
    25.75: pose(((0, -0.8, 2.815), 0, 36, 0), (0, -14), FWD_R, FWD_L),
    # uppercut: launched up and back, rotating backwards, limbs trailing the motion
    27.5: pose(((0, -0.2, 3.15), 0, -30, 0), (0, -35), *fling(1, 0.5, -0.7), *dangle(0.12, -0.35, -1)),
    31: pose(((0, 0.7, 4.65), 0, -50, 0), (0, -25), *fling(1, 0.6, 0.6), *dangle(0.15, -0.5, -1)),
    38: pose(((0, 1.7, 5.35), 0, -80, 0), (0, -15), *fling(1, 0.5, 0.9), *dangle(0.2, -0.9, -0.6)),
    45: pose(((0, 2.8, 3.05), 0, -95, 0), (0, -10), *fling(1, 0.4, 0.5), *dangle(0.2, -1, -0.3)),
    # lands on its back, bounces once, settles; the chin tucks, since a head tipped back goes through the floor
    49: pose(((0, 3.4, 0.63), 0, -90, 0), (0, 8), *FLAT_A, *FLAT_L),
    52: pose(((0, 3.6, 0.9), 0, -86, 0), (0, 0), *FLAT_A, *dangle(0.2, -1, 0.15)),
    55: pose(((0, 3.7, 0.61), 0, -90, 0), (0, 8), *FLAT_A, *FLAT_L),
    62: pose(((0, 3.7, 0.61), 0, -90, 0), (0, 8), *FLAT_A, *FLAT_L),
}
# bake with: bake(SPEC)
# Same timing map as the attacker (M1_TIMING from m1_combo.py). The fall into the landing uses
# ease_in so the body hits the floor at speed; a cubic would slow it to a stop and look like a hang.
SPEC = retime({"armature": "Target_Armature", "action": "M1ComboTarget", "keys": KEYS,
               "ease_out": [6.5, 15, 25.75], "through": [31, 38], "ease_in": [45]}, M1_TIMING)
