"""Three floating stand idle poses for r6_bake.py, one per rig (loops of 72, 84 and 66 frames at 30 fps).

Each stand holds one pose that breathes, bobs 0.1 studs and drifts 3 degrees of torso turn
(breathe(..., rise=0.1, sway=3)), so it floats rather than standing still. The legs follow the approved
stand recipe in references/production/r6-animation.md: straight legs trailing back, given as world
directions, with both hips moved 0.5 studs forward and 0.4 up. The torso sits 4.3 studs up, at
shoulder height beside a user. Poses: arms crossed over the chest leaning back; both fists raised at
head height with one shoulder forward; one arm out to the side with the other across the chest.
Run after r6_bake.py in the same Blender namespace: for each spec in SPECS, copy_rig() a rig named
after spec["armature"], then bake(spec). Add a Cycles modifier to the curves to loop them in Blender.
"""
Z = 4.3                      # shoulder height beside a user, clearly off the floor
HIPS = (0, -0.5, 0.4)


def legs(rear, front, yaw, side=(-5, 7), twist=(8, -6)):
    return stance(-rear, side[0], yaw / 5, twist[0]), stance(-front, side[1], yaw / 5, twist[1])


def stand(t, h, right, left, leg_pair):
    return {"t": t, "h": h, "Right Arm": right, "Left Arm": left, "Right Leg": leg_pair[0], "Left Leg": leg_pair[1]}


# 1. Arms crossed: both arms folded across the chest, body leaning back, chin up.
CROSSED = stand(((0, 0, Z), -10, -6, 0), (6, 6),
                ("local", (0.45, -1.3, 0.25), 20), ("local", (-0.45, -1.55, 0.5), -20), legs(28, 16, -10))
# 2. Fists up: both fists raised in front at head height and turned in, one shoulder forward.
FISTS_UP = stand(((0, 0, Z), 20, -8, 2), (-12, 4),
                 ("local", (-0.45, -1.5, 1.95), 25), ("local", (0.4, -1.65, 1.8), -25), legs(20, 34, 20, (-8, 6)))
# 3. Arm out: right arm out to the side near horizontal, left arm across the chest, body twisted.
ARM_OUT = stand(((0, 0, Z), -20, 2, 4), (15, 0),
                ("local", (-2.85, -0.75, 0.6), 0), ("local", (-0.3, -1.2, 0.65), -30), legs(24, 12, -20, (-4, 10)))

SPECS = []
for name, pose, frames in (("StandCrossed", CROSSED, 72), ("StandFistsUp", FISTS_UP, 84), ("StandArmOut", ARM_OUT, 66)):
    spec = breathe(pose, name + "_Armature", name + "Idle", frames=frames, chest=2, rise=0.1, sway=3)
    spec["hip_offset"] = HIPS
    SPECS.append(spec)
