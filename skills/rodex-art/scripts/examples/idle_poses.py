"""Two held idle poses for r6_bake.py, each looping as one pose that only breathes (90 frames at 30 fps).

SPEC: a player stance with the left hand on the hip, the pose from the AUT spec renders.
An R6 arm cannot bend, so "hand on hip" is the whole arm turned out about 25 degrees from the
shoulder and slightly back, its fist resting by the hip; it stays in its socket.
STAND_SPEC: a floating stand (on a second rig, see copy_rig) with a raised guard, the other
arm low across the body and straight legs held forward of the hips, one further than the other,
so they read as bent knees, bobbing gently. The torso leans back slightly, as in a flying pose.
Run after r6_bake.py in the same Blender namespace (it uses hang): bake(SPEC); bake(STAND_SPEC).
"""

PLAYER = {
    "t": ((0, 0, 2.97), 10, 2, 0), "h": (-8, -2),
    "Right Arm": ("local", (-1.3, -0.45, -1.4), 5),        # relaxed, a little forward
    "Left Arm": ("local", (1.85, 0.3, -1.3), 25),          # hand on hip: turned out and slightly back
    "Right Leg": ("world", (-0.9, -0.2, 0), 0),            # feet a little apart; z=0 keeps them planted
    "Left Leg": ("world", (0.9, 0.15, 0), 0),
}
STAND = {
    "t": ((0, 0, 3.6), -15, -4, 0), "h": (12, 2),
    "Right Arm": ("local", (-0.6, -1.7, 1.3), 10),         # raised guard
    "Left Arm": ("local", (0.3, -1.6, -0.2), -20),         # low, across the body
    "Right Leg": hang(32, -4),                             # forward of the hips: no floor under a stand
    "Left Leg": hang(20, 6),
}
SPEC = breathe(PLAYER, "R6_Armature", "IdleHandOnHip")
STAND_SPEC = breathe(STAND, "R6_Armature", "StandIdle", frames=72, chest=2, rise=0.08)
