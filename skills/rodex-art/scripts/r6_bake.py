"""Bake a smooth R6 animation in Blender from a few key poses.

Each limb is one rigid block that only rotates about its Roblox Motor6D pivot
(shoulder: the arm's inner face, 0.5 studs below its top; hip: the leg's outer
top edge), exactly as the Motor6D does in game. No limb is ever moved out of its
socket, so there is no gap at the shoulder or hip in any frame (see
references/production/r6-animation.md, "Rigid limbs").

Key poses are small sets of controls: torso centre, yaw, pitch and roll, head
yaw and pitch, and per limb a target or direction and a twist. The controls are
interpolated with a monotone cubic (no overshoot, zero speed at turning points),
every frame is solved and keyed, and planted feet stay on the floor.

Run inside Blender (bpy and mathutils available):

    exec(open("/path/to/r6_bake.py").read())
    rig_from_mesh("Roblox_Rig", face="+Y")   # once, for a joined R6 mesh without an armature
    result = bake(SPEC)        # SPEC format: see SPEC_HELP below; bakes at 60 fps by default

The interpolation helpers are pure Python and are unit-tested without Blender.
"""

import math

SPEC_HELP = """
SPEC = {
  "armature": "R6_Armature", "action": "HeavyPunch",
  "keys": {frame: {
      "t": ((x, y, z), yaw, pitch, roll),       # torso centre (world) and degrees; character faces -Y, right is -X
      "h": (yaw, pitch),                        # head, degrees, relative to the torso
      "Right Arm": limb, "Left Arm": limb, "Right Leg": limb, "Left Leg": limb,
      "extend": {"Right Arm": studs}}},         # optional: slides an arm out of its socket along its own
                                                # direction, interpolated (stand punches reaching further)
  "ease_out": [frame, ...],                     # segments starting here leave fast and decelerate (strikes)
  "ease_in": [frame, ...],                      # segments starting here accelerate into the next key (falls, landings)
  "through": [frame, ...],                      # breakdown keys passed at speed (arcs), not stopped at
  "key_fps": 30, "bake_fps": 60,                # key frames are authored at key_fps; one key is baked per bake_fps frame
  "hip_offset": (x, y, z),                      # optional, floating stands only: moves both hip joints in torso
}                                               # space (studs; -y is forward), so whole legs sit forward or up
limb = ("local", (x, y, z), twist)            # arm points at a torso-space target (rides the body)
     | ("world", (x, y, z), twist)            # arm points at a world target; leg: foot toward (x, y), sole centre at z
     | ("reach", direction, twist)            # limb points along a world direction (kicks, flung or dangling limbs;
                                              # stance(forward, side, turn) gives a grounded split-stance leg)
     | ("hang", direction, twist)             # leg points along a torso-space direction and rides the body's lean
                                              # and twist (floating stands: legs forward of the hips read as bent knees);
                                              # hang(forward_deg, side_deg, twist) builds one
twist = degrees about the limb's long axis. Older specs with a bend hint (and a reach length)
still run; the extra values are ignored, because an R6 limb has no elbow or knee to bend.
Arms interpolate in torso space and legs in world space, whatever form a key uses, except a leg
given as "hang", which interpolates in torso space; such a leg uses "hang" on every key of the clip.
A leg keyed at z=0 keeps its foot on the floor at any hip height: lower the torso and the legs splay.
"""

# Standard R6 joints in studs, torso-local (right is -X, up is +Z), from the default Motor6D C0 values:
# Right Shoulder C0 (1, 0.5, 0), Right Hip C0 (1, -1, 0), Neck C0 (0, 1, 0) in Roblox axes.
RIG = {
    "root": "HumanoidRootPart", "torso": "Torso", "head": "Head",
    "pivot": {"Right Arm": (-1.0, 0, 0.5), "Left Arm": (1.0, 0, 0.5),
              "Right Leg": (-1.0, 0, -1.0), "Left Leg": (1.0, 0, -1.0)},
    "centre": {"Right Arm": (-1.5, 0, 0), "Left Arm": (1.5, 0, 0),
               "Right Leg": (-0.5, 0, -2.0), "Left Leg": (0.5, 0, -2.0)},
    "neck": (0, 0, 1.0),
    "torso_rest": (0, 0, 3.0),   # torso centre when standing: the legs reach the floor straight down
}
LIMBS = ("Right Arm", "Left Arm", "Right Leg", "Left Leg")
ARMS = ("Right Arm", "Left Arm")


def classify_island(mn, mx):
    """R6 part for one mesh island from its bounding box (studs, feet at z=0, facing -Y, right is -X).

    Uses the whole box, not the centroid: end-cap planes sit exactly on part boundaries.
    """
    cx, width = (mn[0] + mx[0]) / 2, mx[0] - mn[0]
    if abs(cx) > 1.0:
        return "Right Arm" if cx < 0 else "Left Arm"
    if mx[2] <= 2.001 and width < 1.1:
        return "Right Leg" if cx < 0 else "Left Leg"
    if mn[2] >= 3.85 and width < 1.3:
        return "Head"
    return "Torso"


def rig_from_mesh(mesh_name, face="+Y", armature="R6_Armature"):
    """Build the R6 armature bake() expects around a joined R6 mesh, with rigid per-part weights.

    The mesh is moved so its feet sit at z=0 centred on the origin and turned to face -Y.
    `face` is the axis the face points along before the turn (check the face decal).
    Assumes 1 Blender unit = 1 stud and standard R6 part sizes.
    """
    import bmesh
    import bpy
    from mathutils import Matrix, Vector

    o = bpy.data.objects[mesh_name]
    me = o.data
    bpy.context.view_layer.update()   # matrix_world is stale after a transform set in the same script
    me.transform(o.matrix_world)
    o.matrix_world = Matrix.Identity(4)
    turn = {"-Y": 0, "+X": -90, "+Y": 180, "-X": 90}[face]
    me.transform(Matrix.Rotation(math.radians(turn), 4, "Z"))
    xs = [v.co for v in me.vertices]
    lo = Vector([min(p[i] for p in xs) for i in range(3)])
    hi = Vector([max(p[i] for p in xs) for i in range(3)])
    me.transform(Matrix.Translation((-(lo.x + hi.x) / 2, -(lo.y + hi.y) / 2, -lo.z)))
    me.update()

    arm = bpy.data.armatures.new(armature)
    ao = bpy.data.objects.new(armature, arm)
    o.users_collection[0].objects.link(ao)
    if bpy.context.object and bpy.context.object.mode != "OBJECT":
        bpy.ops.object.mode_set(mode="OBJECT")
    for x in bpy.context.selected_objects:
        x.select_set(False)
    bpy.context.view_layer.objects.active = ao
    ao.select_set(True)
    bpy.ops.object.mode_set(mode="EDIT")
    # bone heads sit on the Motor6D pivots, so rotating a bone by hand turns the part about its real joint
    bones = (("HumanoidRootPart", (0, 0, 3), (0, 0, 3.6), None), ("Torso", (0, 0, 3), (0, 0, 4), "HumanoidRootPart"),
             ("Head", (0, 0, 4), (0, 0, 5), "Torso"),
             ("Right Arm", (-1, 0, 3.5), (-1, 0, 1.5), "Torso"), ("Left Arm", (1, 0, 3.5), (1, 0, 1.5), "Torso"),
             ("Right Leg", (-1, 0, 2), (-1, 0, 0), "Torso"), ("Left Leg", (1, 0, 2), (1, 0, 0), "Torso"))
    for n, h, t, p in bones:
        b = arm.edit_bones.new(n)
        b.head, b.tail, b.roll = h, t, 0
        if p:
            b.parent = arm.edit_bones[p]
    bpy.ops.object.mode_set(mode="OBJECT")

    bm = bmesh.new()
    bm.from_mesh(me)
    bm.verts.ensure_lookup_table()
    seen, groups = set(), {}
    for v in bm.verts:
        if v.index in seen:
            continue
        stack, comp = [v], []
        seen.add(v.index)
        while stack:
            x = stack.pop()
            comp.append(x.index)
            for e in x.link_edges:
                y = e.other_vert(x)
                if y.index not in seen:
                    seen.add(y.index)
                    stack.append(y)
        pts = [bm.verts[i].co for i in comp]
        mn = [min(p[i] for p in pts) for i in range(3)]
        mx = [max(p[i] for p in pts) for i in range(3)]
        groups.setdefault(classify_island(mn, mx), []).extend(comp)
    bm.free()
    o.vertex_groups.clear()
    for n, ids in groups.items():
        o.vertex_groups.new(name=n).add(ids, 1.0, "REPLACE")
    o.parent = ao
    o.modifiers.new("Armature", "ARMATURE").object = ao
    for pb in ao.pose.bones:
        pb.rotation_mode = "QUATERNION"
        # R6 limbs and the head only rotate; locking G keeps hand posing from pulling them out of the socket
        pb.lock_location = (pb.name not in ("HumanoidRootPart", "Torso"),) * 3
    return {n: len(ids) for n, ids in groups.items()}


def copy_rig(prefix, location, yaw, armature="R6_Armature"):
    """Add a second R6 rig (a target, a stand) sharing the mesh and bones, placed and turned in world space.

    bake() poses in armature space, so a spec for the copy is written as if it faced -Y at the origin;
    yaw=180 at (0, -d, 0) makes it face a rig at the origin. Returns the new armature's name.
    """
    import bpy

    src = bpy.data.objects[armature]
    mesh = next(c for c in src.children if c.type == "MESH")
    ao = src.copy()
    ao.animation_data_clear()
    ao.name = prefix + "_Armature"
    mo = mesh.copy()
    mo.name = prefix + "_Rig"
    for col in src.users_collection:
        col.objects.link(ao)
        col.objects.link(mo)
    ao.location, ao.rotation_euler = location, (0, 0, math.radians(yaw))
    mo.parent = ao
    mo.matrix_parent_inverse.identity()
    mo.location = mo.rotation_euler = (0, 0, 0)
    for md in mo.modifiers:
        if md.type == "ARMATURE":
            md.object = ao
    return ao.name


def retime(spec, pairs):
    """Copy of spec with every key frame (and the ease_out, ease_in and through lists) moved through a
    piecewise-linear map given as (old frame, new frame) pairs. Pose slowly, then retime to game speed;
    retime an attacker and its target with the same pairs and their contacts stay in sync."""
    pairs = sorted(pairs)

    def m(f):
        if f <= pairs[0][0]:
            return pairs[0][1] + f - pairs[0][0]
        for (a, b), (c, d) in zip(pairs, pairs[1:]):
            if f <= c:
                return b + (d - b) * (f - a) / (c - a)
        return pairs[-1][1] + f - pairs[-1][0]

    out = dict(spec, keys={round(m(f), 3): k for f, k in spec["keys"].items()})
    for name in ("ease_out", "ease_in", "through"):
        if name in spec:
            out[name] = [round(m(f), 3) for f in spec[name]]
    return out


def breathe(pose, armature, action, frames=90, chest=1.5, arms=0.06, head=1.0, overlap=6, rise=0.0, sway=0.0):
    """Idle loop that holds one pose and only breathes: the chest lifts and tilts back slightly, the
    arms float out a little and the head settles a few frames later. Nothing drifts from the pose, so
    the stance reads the same on every frame. Feet keyed at z=0 stay planted. `frames` is at 30 fps.
    The closing key equals the opening key, so the clip loops without a seam. `rise` (studs) bobs the
    torso: use it for floating stands only, since a rigid leg cannot keep a planted foot still while
    the hip moves up and down. `sway` (degrees) turns the torso a little on the inhale, so a floating
    stand drifts in the air instead of only bobbing."""
    def lift(limb, s):
        form, *a = limb
        if form != "local":
            return limb
        x, y, z = a[0]
        return (form, (x + math.copysign(arms * s, x), y, z + arms * s * 0.5), *a[1:])

    def inhale(s, h):
        (c, yaw, pitch, roll) = pose["t"]
        k = dict(pose, t=((c[0], c[1], c[2] + rise * s), yaw + sway * s, pitch - chest * s, roll), h=(pose["h"][0], pose["h"][1] + head * h))
        for n in ARMS:
            k[n] = lift(pose[n], s)
        return k

    half = frames / 2
    keys = {0: pose, half: inhale(1, 0.4), half + overlap: inhale(0.85, 1), frames: pose}
    return {"armature": armature, "action": action, "keys": keys}


def float_loop(pose, armature, action, frames=72, bob=0.2, sway=6.0, chest=4.0, arms=0.18, legs=6.0,
               head=3.0, samples=8):
    """Looping idle for a floating character: one pose that keeps moving. The body bobs `bob` studs and
    turns `sway` degrees, the chest pitches `chest` degrees, the arms drift out and up by `arms` studs
    (local arm targets only), the legs flutter `legs` degrees fore and aft in opposite phase (reach
    legs only) and the head follows a quarter cycle late. Every channel is a sine wave with its own
    phase, so the parts never move in unison, and the closing key equals the opening key. Keys are
    sampled `samples` times per loop and passed through without stopping. `frames` is at 30 fps."""
    def wave(i, phase):
        return math.sin(2 * math.pi * i / samples + phase)

    def arm(limb, i, side):
        form, *a = limb
        if form != "local":
            return limb
        x, y, z = a[0]
        out, up = arms * wave(i, side), arms * 0.6 * wave(i, side + math.pi / 2)
        return (form, (x + math.copysign(out, x), y, z + up), *a[1:])

    def leg(limb, i, phase):
        form, *a = limb
        if form != "reach":
            return limb
        x, y, z = a[0]
        r = math.radians(legs * wave(i, phase))   # tilt about the world X axis: forward and back
        return (form, (x, y * math.cos(r) - z * math.sin(r), y * math.sin(r) + z * math.cos(r)), *a[1:])

    keys = {}
    for i in range(samples + 1):
        j = i % samples                             # the last key repeats the first: a seamless loop
        (c, yaw, pitch, roll) = pose["t"]
        k = dict(pose, t=((c[0], c[1], c[2] + bob * wave(j, 0)), yaw + sway * wave(j, 1.3),
                          pitch - chest * wave(j, 0.4), roll + sway * 0.3 * wave(j, 2.1)),
                 h=(pose["h"][0] - sway * 0.5 * wave(j, 1.3 - math.pi / 2),
                    pose["h"][1] + head * wave(j, -math.pi / 2)))
        k["Right Arm"], k["Left Arm"] = arm(pose["Right Arm"], j, 0.8), arm(pose["Left Arm"], j, 2.4)
        k["Right Leg"], k["Left Leg"] = leg(pose["Right Leg"], j, 0.2), leg(pose["Left Leg"], j, 0.2 + math.pi)
        keys[round(frames * i / samples, 3)] = k
    return {"armature": armature, "action": action, "keys": keys,
            "through": [f for f in keys if 0 < f < frames]}


def hang(forward, side=0.0, twist=0.0):
    """A "hang" leg key: the leg turned `forward` degrees ahead of the torso's long axis (the character
    faces -Y) and `side` degrees toward +X (the character's left). Straight R6 legs held forward of the
    hips read as bent knees on a floating body."""
    f, s = math.radians(forward), math.radians(side)
    return ("hang", (math.sin(s), -math.sin(f) * math.cos(s), -math.cos(f) * math.cos(s)), twist)


def stance(forward, side=0.0, turn=0.0, twist=0.0):
    """A grounded stance leg as a "reach" key: the leg `forward` degrees ahead of vertical (toward -Y,
    negative for a rear leg) and `side` degrees toward +X (the character's left), the whole direction
    turned `turn` degrees about Z so the stance can follow the hips into a hit. A fixed angle keeps the
    split-stance triangle as the torso lowers; a foot placed far to the side of a low torso cannot be
    reached at a natural angle, because the hip pivot sits on the leg's outer top edge."""
    f, s, t = (math.radians(a) for a in (forward, side, turn))
    x, y = math.tan(s), -math.tan(f)
    return ("reach", (x * math.cos(t) - y * math.sin(t), x * math.sin(t) + y * math.cos(t), -1.0), twist)


def check_leg_forms(keys):
    """A "hang" leg is interpolated in torso space and the other forms in world space, so one leg
    cannot mix them within a clip. Raises ValueError naming the leg."""
    for n in LIMBS[2:]:
        forms = {k[n][0] == "hang" for k in keys.values()}
        if len(forms) > 1:
            raise ValueError(n + " mixes 'hang' with other forms; use 'hang' on every key of the clip")


def monotone_slopes(xs, ys, through=()):
    """Fritsch-Carlson style slopes: zero at turning points, harmonic mean elsewhere, zero at the ends.

    Keys listed in `through` are breakdowns on an arc (a shin swinging under the knee): they keep the
    central-difference slope so the limb passes through at speed instead of stopping at the low point.
    """
    m = [0.0] * len(xs)
    for j in range(1, len(xs) - 1):
        if xs[j] in through:
            m[j] = (ys[j + 1] - ys[j - 1]) / (xs[j + 1] - xs[j - 1])
            continue
        d0 = (ys[j] - ys[j - 1]) / (xs[j] - xs[j - 1])
        d1 = (ys[j + 1] - ys[j]) / (xs[j + 1] - xs[j])
        m[j] = 0.0 if d0 * d1 <= 0 else 2 / (1 / d0 + 1 / d1)
    return m


def interpolate(xs, ys, x, ease_out=(), through=(), ease_in=()):
    """Value at x of the monotone cubic through (xs, ys).

    Segments starting at an ease_out key use 1-(1-t)^2; those starting at an ease_in key use t^2,
    which arrives at full speed (a body hitting the floor), where the cubic would settle softly.
    """
    if x <= xs[0]:
        return ys[0]
    if x >= xs[-1]:
        return ys[-1]
    i = max(j for j in range(len(xs) - 1) if xs[j] <= x)
    x0, x1, y0, y1 = xs[i], xs[i + 1], ys[i], ys[i + 1]
    t = (x - x0) / (x1 - x0)
    if x0 in ease_in:
        return y0 + (y1 - y0) * t * t
    if x0 in ease_out:
        return y0 + (y1 - y0) * (1 - (1 - t) ** 2)
    m = monotone_slopes(xs, ys, through)
    h = x1 - x0
    return ((2 * t**3 - 3 * t**2 + 1) * y0 + (t**3 - 2 * t**2 + t) * h * m[i]
            + (-2 * t**3 + 3 * t**2) * y1 + (t**3 - t**2) * h * m[i + 1])


def bake(spec, rig=RIG):
    """Build spec["action"] on spec["armature"], one key per frame.

    Returns the frame range, each bone's largest per-frame rotation ("pops") and, per leg, the largest
    distance between the sole centre and a planted target's height ("contact", studs).
    """
    import bpy
    from mathutils import Matrix, Quaternion, Vector

    R = math.radians
    ao = bpy.data.objects[spec["armature"]]
    sc = bpy.context.scene
    ad = ao.animation_data_create()
    old = bpy.data.actions.get(spec["action"])
    if old:
        bpy.data.actions.remove(old)
    act = bpy.data.actions.new(spec["action"])
    act.use_fake_user = True
    ad.action = act
    for pb in ao.pose.bones:
        pb.matrix_basis = Matrix.Identity(4)

    pivot = {n: Vector(v) for n, v in rig["pivot"].items()}
    centre = {n: Vector(v) for n, v in rig["centre"].items()}
    torso_rest = Vector(rig["torso_rest"])
    down = Vector((0, 0, -1))

    def rest(n):
        return ao.data.bones[n].matrix_local

    def setm(n, M):
        ao.pose.bones[n].matrix = M
        bpy.context.view_layer.update()

    def torso_matrix(c, yaw, pitch, roll):
        return (Matrix.Translation(Vector(c)) @ Matrix.Rotation(R(yaw), 4, "Z")
                @ Matrix.Rotation(R(pitch), 4, "X") @ Matrix.Rotation(R(roll), 4, "Y"))

    def swing(d, twist):
        """Rotation taking the rest limb axis (straight down) to d, then twisting about d."""
        if d.dot(down) < -0.9999:      # straight up: rotation_difference is undefined, go via the front
            d = (d + Vector((0, -1e-3, 0))).normalized()
        return Quaternion(d, twist) @ down.rotation_difference(d)

    def limb_delta(n, pw, q):
        """World transform that turns limb n rigidly about its pivot (world pw) by rotation q."""
        return (Matrix.Translation(pw) @ q.to_matrix().to_4x4()
                @ Matrix.Translation(-(torso_rest + pivot[n])))

    def sole(n):
        return centre[n] - pivot[n] + Vector((0, 0, -1.0))   # centre of the foot's underside, pivot-relative

    def leg_rotation(n, pw, target, twist, aim_weight):
        """Legs: rotate in the vertical plane toward the target so the centre of the sole sits at the
        target height (planted feet stay on the floor at any hip height; a tilted foot's back edge dips
        into the floor by half its depth times the tilt, as it does in game). aim_weight 1 points the leg
        straight at the target instead (kicks, airborne legs given as a reach)."""
        v = target - pw
        h = Vector((v.x, v.y, 0))
        h = h.normalized() if h.length > 1e-4 else Vector((math.copysign(1, pivot[n].x), 0, 0))
        def d(th):
            return down * math.cos(th) + h * math.sin(th)
        def low(th):
            q = swing(d(th), twist)
            return pw.z + (q @ sole(n)).z
        aim = math.atan2(h.dot(v), -v.z)
        lo, hi = 0.0, math.radians(170)
        a = min(max(aim, lo), hi)
        f = lambda th: low(th) - target.z
        # the solution closest to the aim angle: with the hip pivot on the leg's outer edge, a sideways
        # splay has two solutions near vertical
        best, step = None, math.radians(0.5)
        for k in range(1, 341):
            for x0, x1 in ((a + (k - 1) * step, a + k * step), (a - (k - 1) * step, a - k * step)):
                if lo <= min(x0, x1) and max(x0, x1) <= hi and f(x0) * f(x1) <= 0:
                    for _ in range(30):
                        m = (x0 + x1) / 2
                        x0, x1 = (x0, m) if f(x0) * f(m) <= 0 else (m, x1)
                    best = (x0 + x1) / 2
                    break
            if best is not None or (a - k * step < lo and a + k * step > hi):
                break
        if best is None:   # out of reach: as close to the target height as the leg gets
            best = min((lo + i * step for i in range(341)), key=lambda t: abs(f(t)))
        th = best + (aim - best) * aim_weight
        return swing(d(th), twist), low(th)

    # Flatten every key into one control vector. Arms are stored as torso-local points two studs from
    # the shoulder along the arm (so a swing interpolates on a sphere around the joint); legs as world
    # targets plus an aim weight (0 for a foot placed at a height, 1 for a leg given as a reach).
    frames = sorted(spec["keys"])
    check_leg_forms(spec["keys"])
    # Optional torso-space offset of both hip joints (floating stands only: the legs leave their sockets).
    hip = Vector(spec.get("hip_offset", (0, 0, 0)))
    offset = {n: (Vector() if n in ARMS else hip) for n in LIMBS}
    def controls(k):
        c, yaw, pitch, roll = k["t"]
        T = torso_matrix(c, yaw, pitch, roll)
        v = [*c, yaw, pitch, roll, *k["h"]]
        for n in LIMBS:
            form, *a = k[n]
            pw = T @ (pivot[n] + offset[n])
            # a[0] is the target or direction and a[-1] the twist; a bend hint from older specs is ignored
            if form == "hang":   # torso-space direction, stored as a torso-local point like an arm
                p, w = pivot[n] + offset[n] + Vector(a[0]).normalized() * 2.0, 2.0
            elif form == "reach":
                p, w = pw + Vector(a[0]).normalized() * 2.0, 1.0
            else:
                p, w = (T @ Vector(a[0]) if form == "local" else Vector(a[0])), 0.0
            if n in ARMS:
                p = T.inverted() @ p
                p = pivot[n] + (p - pivot[n]).normalized() * 2.0
            v += [*p, a[-1], w]
        return v + [k.get("extend", {}).get(n, 0.0) for n in ARMS]
    C = [controls(spec["keys"][f]) for f in frames]
    ease = set(spec.get("ease_out", ()))
    through = set(spec.get("through", ()))
    ease_in = set(spec.get("ease_in", ()))

    # Keys are authored in key_fps frames; sampling at bake_fps gives the engine more points along each arc.
    scale = spec.get("bake_fps", 60) / spec.get("key_fps", 30)
    sc.render.fps, sc.render.fps_base = int(spec.get("bake_fps", 60)), 1.0
    first, last = round(frames[0] * scale), round(frames[-1] * scale)
    lastq, contact = {}, {}
    for f in range(first, last + 1):
        v = [interpolate(frames, [c[ch] for c in C], f / scale, ease, through, ease_in) for ch in range(len(C[0]))]
        sc.frame_set(f)
        T = torso_matrix(v[0:3], *v[3:6])
        Tq = T.to_quaternion()
        setm(rig["root"], rest(rig["root"]))
        setm(rig["torso"], T @ Matrix.Translation(-torso_rest) @ rest(rig["torso"]))
        setm(rig["head"], T @ Matrix.Translation(Vector(rig["neck"])) @ Matrix.Rotation(R(v[6]), 4, "Z")
             @ Matrix.Rotation(R(v[7]), 4, "X") @ Matrix.Translation(-(torso_rest + Vector(rig["neck"])))
             @ rest(rig["head"]))
        for i, n in enumerate(LIMBS):
            o = 8 + 5 * i
            p, tw, w = Vector(v[o:o + 3]), R(v[o + 3]), v[o + 4]
            pw = T @ (pivot[n] + offset[n])
            if n in ARMS or w > 1.5:
                d = (p - pivot[n] - offset[n]).normalized()
                q = Tq @ swing(d, tw)
                if n in ARMS:   # "extend": slide the arm out of its socket along its own direction (punch reach)
                    pw = pw + T.to_3x3() @ d * v[8 + 5 * len(LIMBS) + ARMS.index(n)]
            else:
                q, low = leg_rotation(n, pw, p, tw, w)
                if p.z <= 0.01 and w < 0.5:
                    contact[n] = round(max(contact.get(n, 0), abs(low - p.z)), 3)
            setm(n, limb_delta(n, pw, q) @ rest(n))
        for pb in ao.pose.bones:
            q = pb.rotation_quaternion
            if pb.name in lastq and q.dot(lastq[pb.name]) < 0:
                pb.rotation_quaternion = -q   # keep the short way round between frames
            lastq[pb.name] = pb.rotation_quaternion.copy()
            pb.keyframe_insert("location", frame=f)
            pb.keyframe_insert("rotation_quaternion", frame=f)
    sc.frame_start, sc.frame_end = first, last
    sc.frame_set(first)
    return {"frames": [first, last], "fps": sc.render.fps, "pops": pop_report(ao, first, last), "contact": contact}


def limb_angles(head, tail, target=(0.0, -1.0)):
    """Angles of one limb from its world head (joint) and tail (far end), in degrees:
    off_line, the horizontal angle from the target direction (x, y), and elevation above horizontal
    (arms: is the pulled-back fist still facing the target, is the arm horizontal); forward, the
    fore-aft angle from straight down, positive toward the target (legs: forward or trailing)."""
    d = [t - h for h, t in zip(head, tail)]
    n = math.sqrt(sum(c * c for c in d)) or 1.0
    d = [c / n for c in d]
    flat = math.hypot(d[0], d[1])
    tl = math.hypot(*target) or 1.0
    cos = (d[0] * target[0] + d[1] * target[1]) / (flat * tl) if flat > 1e-6 else 1.0
    along = (d[0] * target[0] + d[1] * target[1]) / tl
    return {"off_line": round(math.degrees(math.acos(max(-1.0, min(1.0, cos)))), 1),
            "elevation": round(math.degrees(math.asin(max(-1.0, min(1.0, d[2])))), 1),
            "forward": round(math.degrees(math.atan2(along, -d[2])), 1)}


def pose_report(armature, frames, target=(0.0, -1.0)):
    """limb_angles for every limb on each listed baked frame: use it to check pull-backs, hits and
    leg holds against the recipe numbers before rendering."""
    import bpy
    ao, sc = bpy.data.objects[armature], bpy.context.scene
    out = {}
    for f in frames:
        sc.frame_set(f)
        out[f] = {n: limb_angles(ao.matrix_world @ ao.pose.bones[n].head, ao.matrix_world @ ao.pose.bones[n].tail, target)
                  for n in LIMBS}
    return out


def pop_report(ao, start, end):
    """Largest rotation of each bone between consecutive baked frames (degrees) and the frame it ends on."""
    import bpy
    sc = bpy.context.scene
    prev, out = {}, {}
    for f in range(start, end + 1):
        sc.frame_set(f)
        for pb in ao.pose.bones:
            q = pb.matrix.to_quaternion()
            if pb.name in prev:
                a = math.degrees(q.rotation_difference(prev[pb.name]).angle) % 360
                a = min(a, 360 - a)
                if a >= out.get(pb.name, (0, 0))[0]:
                    out[pb.name] = (round(a, 1), f)
            prev[pb.name] = q
    sc.frame_set(start)
    return out


# Default R6 Motor6D values in Roblox axes (x right, y up, z back), read from a rig made by
# Players:CreateHumanoidModelFromDescription(..., Enum.HumanoidRigType.R6) in Studio on 2026-12-04.
# Each entry: parent part, C0 position, C0 rotation rows, C1 position, C1 rotation rows.
_TURN_RIGHT = ((0, 0, 1), (0, 1, 0), (-1, 0, 0))
_TURN_LEFT = ((0, 0, -1), (0, 1, 0), (1, 0, 0))
_UPRIGHT = ((-1, 0, 0), (0, 0, 1), (0, 1, 0))
ROBLOX_JOINTS = {
    "Torso": ("HumanoidRootPart", (0, 0, 0), _UPRIGHT, (0, 0, 0), _UPRIGHT),
    "Head": ("Torso", (0, 1, 0), _UPRIGHT, (0, -0.5, 0), _UPRIGHT),
    "Right Arm": ("Torso", (1, 0.5, 0), _TURN_RIGHT, (-0.5, 0.5, 0), _TURN_RIGHT),
    "Left Arm": ("Torso", (-1, 0.5, 0), _TURN_LEFT, (0.5, 0.5, 0), _TURN_LEFT),
    "Right Leg": ("Torso", (1, -1, 0), _TURN_RIGHT, (0.5, 1, 0), _TURN_RIGHT),
    "Left Leg": ("Torso", (-1, -1, 0), _TURN_LEFT, (-0.5, 1, 0), _TURN_LEFT),
}
# Part centres of a standing R6 rig with its feet at y = 0, in Roblox axes.
ROBLOX_REST = {"HumanoidRootPart": (0, 3, 0), "Torso": (0, 3, 0), "Head": (0, 4.5, 0),
               "Right Arm": (1.5, 3, 0), "Left Arm": (-1.5, 3, 0), "Right Leg": (0.5, 1, 0), "Left Leg": (-0.5, 1, 0)}
ROBLOX_PARTS = ("Torso", "Head", "Right Arm", "Left Arm", "Right Leg", "Left Leg")
PRIORITIES = ("Core", "Idle", "Movement", "Action", "Action2", "Action3", "Action4")


def _affine(position, rows):
    return (tuple(tuple(float(v) for v in r) for r in rows), tuple(float(v) for v in position))


def _compose(a, b):
    (ra, pa), (rb, pb) = a, b
    rot = tuple(tuple(sum(ra[i][k] * rb[k][j] for k in range(3)) for j in range(3)) for i in range(3))
    pos = tuple(sum(ra[i][k] * pb[k] for k in range(3)) + pa[i] for i in range(3))
    return rot, pos


def _invert(a):
    r, p = a
    rt = tuple(tuple(r[j][i] for j in range(3)) for i in range(3))
    return rt, tuple(-sum(rt[i][k] * p[k] for k in range(3)) for i in range(3))


def blender_to_roblox(delta):
    """Convert a 4x4 armature-space transform (rows; Rodex rigs face -Y with right at -X, Z up) to
    Roblox axes (face -Z, right +X, Y up): Roblox (x, y, z) = Blender (-x, z, y)."""
    perm = ((-1, 0, 0), (0, 0, 1), (0, 1, 0))
    p = (tuple(perm), (0.0, 0.0, 0.0))
    m = _affine([row[3] for row in delta[:3]], [row[:3] for row in delta[:3]])
    return _compose(_compose(p, m), p)


def joint_transforms(deltas, offsets_tolerance=1e-4):
    """Pose.CFrame (the Motor6D Transform) for every R6 part from rest-to-posed deltas in Roblox axes.

    `deltas` maps a part name to the affine (rotation rows, position) that moves the part from its
    standing rest pose to its posed frame; a missing part stays at rest. Uses
    Transform = C0^-1 * Part0^-1 * Part1 * C1, so playback reproduces each part frame exactly.
    Limb and head positions below the tolerance are zeroed so their keys stay rotation-only.
    """
    frames = {}
    for name, centre in ROBLOX_REST.items():
        rest = _affine(centre, ((1, 0, 0), (0, 1, 0), (0, 0, 1)))
        frames[name] = _compose(deltas[name], rest) if name in deltas else rest
    out = {}
    for name in ROBLOX_PARTS:
        parent, p0, r0, p1, r1 = ROBLOX_JOINTS[name]
        rel = _compose(_invert(frames[parent]), frames[name])
        rot, pos = _compose(_compose(_invert(_affine(p0, r0)), rel), _affine(p1, r1))
        if name != "Torso" and math.sqrt(sum(v * v for v in pos)) < offsets_tolerance:
            pos = (0.0, 0.0, 0.0)
        out[name] = rot, pos
    return out


def luau_keyframes(frames, name, priority="Action", looped=False, parts=ROBLOX_PARTS):
    """Luau source that builds a KeyframeSequence from per-frame joint transforms.

    `frames` is a list of (seconds, joint_transforms(...)). Only `parts` get Poses: a joint without a
    Pose leaves lower-priority tracks (the default walk) in control of it, while an identity Pose
    holds it still. HumanoidRootPart and an unlisted Torso are Weight 0 containers. Any limb or head
    translation marks the clip with IntendedOffsets so the socket audit lists but keeps it.
    Run the result in Studio (command bar or execute_luau); it parents the sequence to ServerStorage.
    """
    if priority not in PRIORITIES:
        raise ValueError(f"priority must be one of {PRIORITIES}")
    if not name or not all(c.isalnum() or c in " _-" for c in name):
        raise ValueError("name may contain only letters, digits, spaces, _ and -")
    parts = [p for p in ROBLOX_PARTS if p in parts]
    if not parts or not frames:
        raise ValueError("need at least one part and one frame")
    times = [t for t, _ in frames]
    if times[0] != 0 or any(b <= a for a, b in zip(times, times[1:])):
        raise ValueError("frame times must start at 0 and increase strictly")
    moved = any(name != "Torso" and any(abs(v) > 0 for v in pose[name][1])
                for _, pose in frames for name in parts)

    def num(v):
        text = f"{v:.5f}".rstrip("0").rstrip(".")
        return "0" if text in ("", "-0") else text

    def cframe(t):
        rot, pos = t
        return "{" + ", ".join(num(v) for v in (*pos, *(v for row in rot for v in row))) + "}"

    rows = ",\n".join("\t{" + num(t) + ", " + ", ".join(cframe(pose[p]) for p in parts) + "}" for t, pose in frames)
    names = ", ".join(f'"{p}"' for p in parts)
    marker = 'sequence:SetAttribute("IntendedOffsets", true)\n' if moved else ""
    return f'''local PARTS = {{ {names} }}
local FRAMES = {{
{rows},
}}
local sequence = Instance.new("KeyframeSequence")
sequence.Name = "{name}"
sequence.Priority = Enum.AnimationPriority.{priority}
sequence.Loop = {"true" if looped else "false"}
{marker}for _, frame in FRAMES do
	local keyframe = Instance.new("Keyframe")
	keyframe.Time = frame[1]
	local root = Instance.new("Pose")
	root.Name = "HumanoidRootPart"
	root.Weight = 0
	root.Parent = keyframe
	local torso = Instance.new("Pose")
	torso.Name = "Torso"
	torso.Weight = 0
	torso.Parent = root
	for index, part in PARTS do
		local pose = if part == "Torso" then torso else Instance.new("Pose")
		pose.Name = part
		pose.Weight = 1
		pose.CFrame = CFrame.new(table.unpack(frame[index + 1]))
		pose.Parent = if part == "Torso" then root else torso
	end
	keyframe.Parent = sequence
end
sequence.Parent = game:GetService("ServerStorage")
return sequence
'''


def export_luau(armature, name, frames=None, priority="Action", looped=False, parts=ROBLOX_PARTS, path=None):
    """Sample a baked R6 action in Blender and return (and optionally write) its KeyframeSequence Luau.

    `frames` is the (first, last) range bake() returned; defaults to the scene range. Every frame
    becomes one Keyframe at frame / scene fps seconds, so the eased curve survives as baked.
    """
    import bpy
    ao, sc = bpy.data.objects[armature], bpy.context.scene
    first, last = frames or (sc.frame_start, sc.frame_end)
    fps = sc.render.fps / sc.render.fps_base
    names = {"Torso": RIG["torso"], "Head": RIG["head"]}
    out = []
    for f in range(first, last + 1):
        sc.frame_set(f)
        deltas = {}
        for part in ROBLOX_PARTS:
            pb = ao.pose.bones[names.get(part, part)]
            m = pb.matrix @ pb.bone.matrix_local.inverted()
            deltas[part] = blender_to_roblox([list(row) for row in m])
        out.append(((f - first) / fps, joint_transforms(deltas)))
    sc.frame_set(first)
    source = luau_keyframes(out, name, priority, looped, parts)
    if path:
        with open(path, "w") as fh:
            fh.write(source)
    return source
