"""Build one Roblox pet per style family in Blender: voxel, stud box and faceted.

Run headless from the repository root:

  blender -b --factory-startup -P skills/rodex-art/scripts/pet_build.py -- OUTDIR

It builds three pets with the construction rules in
references/production/pet-models.md, renders four views of each and a mutation
lineup into OUTDIR/renders, exports one FBX per pet into OUTDIR/export and
writes OUTDIR/stats.json (triangles, parts, size, materials).

1. voxel_horse      Voxel stud art: unit cubes, one inset tile per exposed face,
                    colours from a 4x2 palette atlas, hidden faces culled.
2. stud_capybara    Chunky stud boxes: bevelled boxes, a tiled stud texture at one
                    world-space density, face-plate eyes, one colour per part.
3. faceted_shark    Faceted low poly: lofted octagonal hull, flat shading, an open
                    octagon mouth with a tooth ring, constant-thickness fins.

The texture tiles, the horse voxel layout and face culling are plain Python and
numpy, unit-tested without Blender in tests/test_pet_build.py.
"""
import math, os, sys, json
import numpy as np

try:
    import bpy, bmesh
    from mathutils import Vector, Matrix
except ImportError:
    bpy = None

OUT = '/tmp/pet_build'
scene = None

# ---------------------------------------------------------------- textures

def srgb_to_linear(c):
    c = c / 255.0
    return np.where(c <= 0.04045, c / 12.92, ((c + 0.055) / 1.055) ** 2.4)

def make_image(name, rgba_float, path):
    h, w, _ = rgba_float.shape
    img = bpy.data.images.new(name, w, h, alpha=True)
    img.pixels = rgba_float[::-1].reshape(-1)  # Blender rows start at the bottom
    img.filepath_raw = path
    img.file_format = 'PNG'
    img.save()
    return img

def inset_tile(rgb, size=64):
    """Snipe-style voxel face: flat colour with a recessed square outline."""
    t = np.ones((size, size, 3)) * np.array(rgb, float)
    a, b, w = size // 6, size - size // 6, max(2, size // 20)
    dark, light = 0.72, 1.12
    t[a:a + w, a:b] *= dark          # top edge of the recess (shadowed)
    t[a:b, a:a + w] *= dark          # left edge
    t[b - w:b, a:b] *= light         # bottom edge (lit)
    t[a:b, b - w:b] *= light         # right edge
    return np.clip(t, 0, 255)

def stud_tile(size=64):
    """Greyscale Catch and Tame stud: raised square bump, lit top-left, shaded bottom-right."""
    t = np.ones((size, size)) * 0.92
    a, b = size // 5, size - size // 5
    t[a:b, a:b] = 1.0
    bev = max(2, size // 16)
    t[a:a + bev, a:b] = 1.18
    t[a:b, a:a + bev] = 1.12
    t[b - bev:b, a:b] = 0.74
    t[a:b, b - bev:b] = 0.8
    t[b:b + bev, a + bev:b + bev] = 0.82  # drop shadow under the stud
    return np.clip(t, 0, 1.25) / 1.25

def to_rgba(arr_srgb255):
    # Byte images store sRGB: write sRGB/255, not linear, or the colours darken twice.
    c = arr_srgb255 / 255.0
    return np.concatenate([c, np.ones(c.shape[:2] + (1,))], axis=2)

# ---------------------------------------------------------------- materials

def flat_material(name, rgb, emission=0.0, rough=0.6):
    m = bpy.data.materials.new(name)
    m.use_nodes = True
    p = m.node_tree.nodes['Principled BSDF']
    col = tuple(srgb_to_linear(np.array(rgb, float))) + (1,)
    p.inputs['Base Color'].default_value = col
    p.inputs['Roughness'].default_value = rough
    m.diffuse_color = col  # keep viewport and FBX colour in step (see Inbox note on FBX flat colours)
    if emission:
        p.inputs['Emission Color'].default_value = col
        p.inputs['Emission Strength'].default_value = emission
    return m

def image_material(name, img, tint=None):
    m = bpy.data.materials.new(name)
    m.use_nodes = True
    nt = m.node_tree
    p = nt.nodes['Principled BSDF']
    p.inputs['Roughness'].default_value = 0.55
    tex = nt.nodes.new('ShaderNodeTexImage')
    tex.image = img
    tex.interpolation = 'Closest'
    if tint is None:
        nt.links.new(tex.outputs['Color'], p.inputs['Base Color'])
        m.diffuse_color = (0.8, 0.8, 0.8, 1)
    else:
        mul = nt.nodes.new('ShaderNodeMix')
        mul.data_type = 'RGBA'
        mul.blend_type = 'MULTIPLY'
        mul.inputs['Factor'].default_value = 1.0
        col = tuple(srgb_to_linear(np.array(tint, float))) + (1,)
        mul.inputs['A'].default_value = col
        nt.links.new(tex.outputs['Color'], mul.inputs['B'])
        nt.links.new(mul.outputs['Result'], p.inputs['Base Color'])
        m.diffuse_color = col
    return m

def link(obj, coll):
    coll.objects.link(obj)
    return obj

def new_collection(name):
    c = bpy.data.collections.new(name)
    scene.collection.children.link(c)
    return c

# ================================================================ 1. voxel horse

PALETTE = {  # name: sRGB
    'coat': (196, 118, 52), 'white': (242, 240, 232), 'black': (34, 32, 36), 'mane': (92, 54, 32),
    'hoof': (70, 66, 64), 'pink': (230, 150, 150), 'eye': (20, 20, 24), 'spare': (128, 128, 128)}
NAMES = list(PALETTE)

def horse_voxels():
    v = {}
    def box(x0, x1, y0, y1, z0, z1, c):
        for x in range(x0, x1 + 1):
            for y in range(y0, y1 + 1):
                for z in range(z0, z1 + 1):
                    v[(x, y, z)] = c
    for lx in (0, 6):                       # legs: hoof, sock, coat
        for ly in (0, 2):
            box(lx, lx + 1, ly, ly + 1, 0, 0, 'hoof')
            box(lx, lx + 1, ly, ly + 1, 1, 2, 'white')
            box(lx, lx + 1, ly, ly + 1, 3, 5, 'coat')
    box(0, 8, 0, 3, 6, 9, 'coat')           # barrel: 9 long, 4 wide, 4 tall
    box(8, 9, 0, 3, 10, 11, 'coat')         # short neck, one step up
    box(9, 13, 0, 3, 11, 14, 'coat')        # head block, as wide as the barrel
    box(13, 14, 0, 3, 9, 11, 'coat')        # muzzle drops below the brow line
    box(15, 15, 0, 3, 9, 11, 'black')       # nose plate
    box(14, 14, 0, 3, 9, 9, 'white')        # mouth line
    box(10, 14, 1, 2, 14, 14, 'white')      # blaze over the forehead
    box(15, 15, 1, 2, 11, 11, 'white')      # blaze reaching the nose
    box(12, 13, 0, 0, 13, 13, 'eye')        # two-voxel eye bars on both cheeks
    box(12, 13, 3, 3, 13, 13, 'eye')
    box(10, 10, 0, 0, 15, 15, 'mane')       # ears
    box(10, 10, 3, 3, 15, 15, 'mane')
    box(8, 9, 1, 2, 12, 12, 'mane')         # mane strip along the neck top
    box(-1, -1, 1, 2, 7, 9, 'mane')         # tail
    box(-2, -2, 1, 2, 5, 7, 'mane')
    return v

VOXEL_DIRS = [((1, 0, 0), [(1, 0, 0), (1, 1, 0), (1, 1, 1), (1, 0, 1)]),
              ((-1, 0, 0), [(0, 1, 0), (0, 0, 0), (0, 0, 1), (0, 1, 1)]),
              ((0, 1, 0), [(1, 1, 0), (0, 1, 0), (0, 1, 1), (1, 1, 1)]),
              ((0, -1, 0), [(0, 0, 0), (1, 0, 0), (1, 0, 1), (0, 0, 1)]),
              ((0, 0, 1), [(0, 0, 1), (1, 0, 1), (1, 1, 1), (0, 1, 1)]),
              ((0, 0, -1), [(0, 1, 0), (1, 1, 0), (1, 0, 0), (0, 0, 0)])]

def exposed_faces(vox):
    """Yield (voxel, colour, corners) for every face whose neighbour is empty; hidden faces are culled."""
    for (x, y, z), c in vox.items():
        for n, corners in VOXEL_DIRS:
            if (x + n[0], y + n[1], z + n[2]) not in vox:
                yield (x, y, z), c, corners

def build_voxel_mesh(name, vox, unit=0.5, atlas_cols=4, atlas_rows=2):
    bm = bmesh.new()
    uvl = bm.loops.layers.uv.new('UVMap')
    pad = 0.004
    for (x, y, z), c, corners in exposed_faces(vox):
        i = NAMES.index(c)
        u0, v0 = (i % atlas_cols) / atlas_cols, 1 - (i // atlas_cols + 1) / atlas_rows
        du, dv = 1 / atlas_cols, 1 / atlas_rows
        tile_uv = [(u0 + pad, v0 + pad), (u0 + du - pad, v0 + pad), (u0 + du - pad, v0 + dv - pad), (u0 + pad, v0 + dv - pad)]
        verts = [bm.verts.new(((x + cx) * unit, (y + cy) * unit, (z + cz) * unit)) for cx, cy, cz in corners]
        f = bm.faces.new(verts)
        for loop, uv in zip(f.loops, tile_uv):
            loop[uvl].uv = uv
    bmesh.ops.remove_doubles(bm, verts=bm.verts, dist=1e-5)  # weld shared corners; per-face UVs survive as loop data
    me = bpy.data.meshes.new(name)
    bm.to_mesh(me)
    bm.free()
    for p in me.polygons:
        p.use_smooth = False
    return bpy.data.objects.new(name, me)

def build_horse(coll, offset):
    atlas = np.zeros((128, 256, 3))
    for i, n in enumerate(NAMES):
        r, c = divmod(i, 4)
        atlas[r * 64:(r + 1) * 64, c * 64:(c + 1) * 64] = inset_tile(PALETTE[n])
    img = make_image('horse_atlas', to_rgba(atlas), os.path.join(OUT, 'textures', 'voxel_horse_atlas.png'))
    vox = horse_voxels()
    ob = link(build_voxel_mesh('VoxelHorse', vox), coll)
    ob.data.materials.append(image_material('VoxelHorseAtlas', img))
    # centre on the floor: x/y centred, feet on z=0
    xs = [k[0] for k in vox]; ys = [k[1] for k in vox]
    ob.location = Vector(offset) - Vector(((min(xs) + max(xs) + 1) * 0.25, (min(ys) + max(ys) + 1) * 0.25, 0))
    return [ob], {'voxels': len(vox)}

# ================================================================ 2. stud capybara

def box_uv_project(me, density):
    """Planar UVs per face from world-scale positions so the stud grid keeps one size on every part."""
    uv = me.uv_layers.new(name='UVMap')
    for p in me.polygons:
        n = p.normal
        ax = max(range(3), key=lambda k: abs(n[k]))
        a, b = [(1, 2), (0, 2), (0, 1)][ax]
        for li in p.loop_indices:
            co = me.vertices[me.loops[li].vertex_index].co
            uv.data[li].uv = (co[a] * density, co[b] * density)

def chunky_box(name, size, loc, mat, coll, bevel=0.06, density=None):
    me = bpy.data.meshes.new(name)
    bm = bmesh.new()
    bmesh.ops.create_cube(bm, size=1.0)
    bmesh.ops.scale(bm, vec=Vector(size), verts=bm.verts)
    if bevel:
        bmesh.ops.bevel(bm, geom=bm.edges[:], offset=bevel, segments=1, affect='EDGES', profile=0.5)
    bmesh.ops.translate(bm, vec=Vector(loc), verts=bm.verts)
    bm.to_mesh(me)
    bm.free()
    for p in me.polygons:
        p.use_smooth = False
    if density:
        box_uv_project(me, density)
    ob = link(bpy.data.objects.new(name, me), coll)
    ob.data.materials.append(mat)
    return ob

def build_capybara(coll, offset):
    stud = stud_tile()
    img = make_image('stud_tile', np.concatenate([np.repeat(stud[..., None], 3, 2), np.ones(stud.shape + (1,))], 2),
                     os.path.join(OUT, 'textures', 'stud_tile_grey.png'))
    img.colorspace_settings.name = 'Non-Color'
    fur = image_material('CapyFur', img, tint=(150, 86, 46))
    snout = image_material('CapySnout', img, tint=(112, 62, 34))
    white = flat_material('EyeWhite', (245, 245, 245))
    black = flat_material('EyePupil', (22, 22, 26))
    nose = flat_material('Nose', (58, 34, 26))
    D = 4.0  # studs per unit: 0.25 units per stud, the Koala/Capybara grid
    ox, oy, oz = offset
    parts = []
    P = lambda n, s, l, m, bev=0.06, dens=D: parts.append(chunky_box(n, s, (ox + l[0], oy + l[1], oz + l[2]), m, coll, bev, dens))
    P('Body', (2.6, 1.6, 1.4), (0, 0, 1.25), fur, 0.12)
    P('Head', (1.3, 1.3, 1.15), (1.45, 0, 1.75), fur, 0.1)
    P('Snout', (0.55, 1.05, 0.7), (2.3, 0, 1.55), snout, 0.08)
    for sx in (-0.85, 0.85):            # legs: short boxes, wider than they are deep
        for sy in (-0.5, 0.5):
            P(f'Leg_{sx}_{sy}', (0.5, 0.45, 0.6), (sx, sy, 0.3), fur, 0.05)
    for sy in (-0.42, 0.42):            # ears: small slabs on the head corners
        P(f'Ear_{sy}', (0.25, 0.3, 0.22), (1.2, sy, 2.42), snout, 0.03)
    for sy in (-0.66, 0.66):            # face-plate eyes: white slab proud of the cheek, black inner slab
        s = 1 if sy > 0 else -1
        P(f'EyeWhite_{sy}', (0.34, 0.06, 0.42), (1.75, sy, 1.95), white, 0.0, None)
        P(f'Pupil_{sy}', (0.18, 0.05, 0.28), (1.82, sy + 0.035 * s, 1.92), black, 0.0, None)
    P('Nose', (0.08, 0.5, 0.16), (2.6, 0, 1.75), nose, 0.0, None)
    return parts, {}

# ================================================================ 3. faceted shark

def build_shark(coll, offset):
    body = flat_material('SharkBody', (62, 110, 112), rough=0.7)
    belly = flat_material('SharkMouth', (24, 30, 34), rough=0.9)
    teeth = flat_material('SharkTeeth', (236, 244, 244), emission=0.25)
    eye = flat_material('SharkEye', (14, 16, 18))
    ox, oy, oz = offset
    sides = 8
    # cross-sections along x: (x, half-width, half-height, z-centre)
    stations = [(-3.2, 0.10, 0.12, 1.55), (-2.4, 0.42, 0.48, 1.5), (-1.2, 0.95, 0.95, 1.45),
                (0.2, 1.15, 1.10, 1.4), (1.4, 1.12, 1.08, 1.4), (2.1, 1.0, 0.98, 1.4)]
    bm = bmesh.new()
    rings = []
    for x, hw, hh, zc in stations:
        ring = []
        for k in range(sides):
            a = 2 * math.pi * (k + 0.5) / sides
            ring.append(bm.verts.new((ox + x, oy + hw * math.cos(a), oz + zc + hh * math.sin(a))))
        rings.append(ring)
    for r0, r1 in zip(rings, rings[1:]):
        for k in range(sides):
            bm.faces.new((r0[k], r0[(k + 1) % sides], r1[(k + 1) % sides], r1[k]))
    bm.faces.new(list(reversed(rings[0])))           # tail cap
    front = bm.faces.new(rings[-1])                  # mouth cap
    ins = bmesh.ops.inset_individual(bm, faces=[front], thickness=0.18, depth=0)
    bmesh.ops.translate(bm, vec=Vector((-0.55, 0, 0)), verts=list(front.verts))  # push the mouth back: open gullet
    front.material_index = 1
    me = bpy.data.meshes.new('SharkHull')
    bm.to_mesh(me)
    bm.free()
    hull = link(bpy.data.objects.new('SharkHull', me), coll)
    hull.data.materials.append(body)
    hull.data.materials.append(belly)
    for p in me.polygons:
        p.use_smooth = False
    parts = [hull]
    # tooth ring: one triangular prism per rim segment, pointing into the mouth
    x_rim, hw, hh, zc = stations[-1]
    for k in range(sides * 2):
        a = 2 * math.pi * k / (sides * 2)
        rim = Vector((ox + x_rim - 0.02, oy + 0.86 * hw * math.cos(a), oz + zc + 0.86 * hh * math.sin(a)))
        tip = Vector((ox + x_rim - 0.12, oy + 0.55 * hw * math.cos(a), oz + zc + 0.55 * hh * math.sin(a)))
        side = Vector((0, -math.sin(a), math.cos(a))) * 0.11
        tbm = bmesh.new()
        v = [tbm.verts.new(rim + side), tbm.verts.new(rim - side), tbm.verts.new(tip),
             tbm.verts.new(rim + side + Vector((-0.08, 0, 0))), tbm.verts.new(rim - side + Vector((-0.08, 0, 0)))]
        for f in ((0, 1, 2), (3, 2, 4), (0, 2, 3), (1, 4, 2), (0, 3, 4, 1)):
            tbm.faces.new([v[i] for i in f])
        bmesh.ops.recalc_face_normals(tbm, faces=tbm.faces)
        tme = bpy.data.meshes.new(f'Tooth{k}')
        tbm.to_mesh(tme)
        tbm.free()
        t = link(bpy.data.objects.new(f'Tooth{k}', tme), coll)
        t.data.materials.append(teeth)
        parts.append(t)
    # fins: flat wedges (constant thickness), Bloop style
    def fin(name, pts, thick, axis):
        fbm = bmesh.new()
        base = [fbm.verts.new(Vector(p) + Vector(offset)) for p in pts]
        f = fbm.faces.new(base)
        ext = bmesh.ops.extrude_face_region(fbm, geom=[f])
        moved = [e for e in ext['geom'] if isinstance(e, bmesh.types.BMVert)]
        bmesh.ops.translate(fbm, vec=Vector(axis) * thick, verts=moved)
        bmesh.ops.translate(fbm, vec=-Vector(axis) * thick / 2, verts=fbm.verts)
        bmesh.ops.recalc_face_normals(fbm, faces=fbm.faces)
        fme = bpy.data.meshes.new(name)
        fbm.to_mesh(fme)
        fbm.free()
        o = link(bpy.data.objects.new(name, fme), coll)
        o.data.materials.append(body)
        parts.append(o)
    fin('Dorsal', [(-0.6, 0, 2.3), (0.5, 0, 2.3), (-0.5, 0, 3.25)], 0.16, (0, 1, 0))
    fin('TailUpper', [(-3.1, 0, 1.55), (-2.7, 0, 1.6), (-3.9, 0, 2.6)], 0.14, (0, 1, 0))
    fin('TailLower', [(-3.1, 0, 1.5), (-2.7, 0, 1.45), (-3.7, 0, 0.75)], 0.14, (0, 1, 0))
    fin('PecL', [(0.2, 0.9, 0.9), (0.9, 0.9, 0.9), (-0.4, 2.0, 0.35)], 0.12, (0, 0, 1))
    fin('PecR', [(0.2, -0.9, 0.9), (0.9, -0.9, 0.9), (-0.4, -2.0, 0.35)], 0.12, (0, 0, 1))
    for sy in (-1, 1):  # square eye plates on the hull sides, just behind the mouth
        e = chunky_box(f'Eye{sy}', (0.34, 0.05, 0.34), (ox + 1.45, oy + sy * 1.08, oz + 1.85), eye, coll, 0.0)
        e.rotation_euler = (0, 0, 0)
        parts.append(e)
    return parts, {}

# ================================================================ scene, render, export

def main():
    global OUT, scene
    OUT = sys.argv[sys.argv.index('--') + 1] if '--' in sys.argv else OUT
    for d in ('renders', 'export', 'textures'):
        os.makedirs(os.path.join(OUT, d), exist_ok=True)
    bpy.ops.wm.read_factory_settings(use_empty=True)
    scene = bpy.context.scene

    pets = [('voxel_horse', build_horse, (0, 0, 0)), ('stud_capybara', build_capybara, (0, 0, 0)), ('faceted_shark', build_shark, (0, 0, 0))]

    world = bpy.data.worlds.new('World')
    scene.world = world
    world.use_nodes = True
    world.node_tree.nodes['Background'].inputs['Color'].default_value = (0.62, 0.78, 0.95, 1)
    world.node_tree.nodes['Background'].inputs['Strength'].default_value = 0.9
    sun = bpy.data.objects.new('Sun', bpy.data.lights.new('Sun', 'SUN'))
    sun.data.energy = 3.2
    sun.rotation_euler = (math.radians(50), math.radians(10), math.radians(-40))
    scene.collection.objects.link(sun)
    floor = bpy.data.objects.new('Floor', bpy.data.meshes.new('Floor'))
    fbm = bmesh.new(); bmesh.ops.create_grid(fbm, x_segments=1, y_segments=1, size=30); fbm.to_mesh(floor.data); fbm.free()
    floor.data.materials.append(flat_material('Grass', (88, 196, 92)))
    scene.collection.objects.link(floor)

    for engine in ('BLENDER_EEVEE', 'BLENDER_EEVEE_NEXT'):
        try:
            scene.render.engine = engine
            break
        except TypeError:
            continue
    scene.render.resolution_x, scene.render.resolution_y = 800, 600
    scene.render.film_transparent = False
    scene.view_settings.view_transform = 'Standard'
    cam = bpy.data.objects.new('Cam', bpy.data.cameras.new('Cam'))
    cam.data.lens = 50
    scene.collection.objects.link(cam)
    scene.camera = cam

    def bounds(objs):
        bpy.context.view_layer.update()
        pts = [o.matrix_world @ Vector(c) for o in objs for c in o.bound_box]
        lo = Vector((min(p.x for p in pts), min(p.y for p in pts), min(p.z for p in pts)))
        hi = Vector((max(p.x for p in pts), max(p.y for p in pts), max(p.z for p in pts)))
        return lo, hi

    VIEWS = [('front34', 35, 18), ('side', 90, 8), ('front', 0, 8), ('back34', 215, 22)]
    stats = {}
    for key, fn, off in pets:
        coll = new_collection(key)
        objs, extra = fn(coll, off)
        for other in bpy.data.collections:
            other.hide_render = other.name != key
        lo, hi = bounds(objs)
        centre, size = (lo + hi) / 2, hi - lo
        radius = max(size) * 1.35
        for vname, az, el in VIEWS:
            a, e = math.radians(az), math.radians(el)
            # azimuth 0 looks at the pet's face (+x side)
            cam.location = centre + Vector((math.cos(a) * math.cos(e), math.sin(a) * math.cos(e), math.sin(e))) * radius * 1.6
            cam.rotation_euler = (centre - cam.location).to_track_quat('-Z', 'Y').to_euler()
            scene.render.filepath = os.path.join(OUT, 'renders', f'{key}_{vname}.png')
            bpy.ops.render.render(write_still=True)
        tris = sum(sum(len(p.vertices) - 2 for p in o.data.polygons) for o in objs)
        stats[key] = dict(extra, parts=len(objs), triangles=tris,
                          size_units=[round(v, 3) for v in size],
                          materials=sorted({m.name for o in objs for m in o.data.materials}))
        bpy.ops.object.select_all(action='DESELECT')
        for o in objs:
            o.select_set(True)
        bpy.context.view_layer.objects.active = objs[0]
        bpy.ops.export_scene.fbx(filepath=os.path.join(OUT, 'export', f'{key}.fbx'), use_selection=True,
                                 apply_scale_options='FBX_SCALE_UNITS', path_mode='COPY', embed_textures=True)

    # ---- mutation lineup: one mesh, five material treatments, two size tiers
    def variant_material(kind, base_tint):
        img = bpy.data.images['stud_tile']
        tint = {'Normal': base_tint, 'Gold': (255, 196, 40), 'Albino': (246, 242, 236),
                'Glass': (150, 220, 255), 'Neon': (120, 255, 140)}[kind]
        m = image_material(f'Mut_{kind}', img, tint=tint)
        p = m.node_tree.nodes['Principled BSDF']
        if kind == 'Gold':
            p.inputs['Metallic'].default_value = 0.85
            p.inputs['Roughness'].default_value = 0.3
        if kind == 'Glass':
            p.inputs['Alpha'].default_value = 0.45
            m.surface_render_method = 'BLENDED'
        if kind == 'Neon':
            p.inputs['Emission Color'].default_value = tuple(srgb_to_linear(np.array(tint, float))) + (1,)
            p.inputs['Emission Strength'].default_value = 1.2
        return m

    src = bpy.data.collections['stud_capybara']
    lineup = new_collection('mutation_lineup')
    for c in bpy.data.collections:
        c.hide_render = c.name != 'mutation_lineup'
    kinds = ['Normal', 'Gold', 'Albino', 'Glass', 'Neon', 'Normal']
    lineup_objs = []
    for i, kind in enumerate(kinds):
        scale = 1.6 if i == len(kinds) - 1 else 1.0      # last one: the same pet one size tier up
        mat = variant_material(kind, (150, 86, 46))
        for o in src.objects:
            c = o.copy()
            lineup.objects.link(c)
            c.matrix_world = Matrix.Translation(Vector((0, (i - 2.5) * 3.1 + (0.8 if scale > 1 else 0), 0))) @ Matrix.Scale(scale, 4) @ o.matrix_world
            if c.data.materials and c.data.materials[0].name in ('CapyFur', 'CapySnout'):
                c.material_slots[0].link = 'OBJECT'
                c.material_slots[0].material = mat
            lineup_objs.append(c)
    lo, hi = bounds(lineup_objs)
    centre = (lo + hi) / 2
    scene.render.resolution_x, scene.render.resolution_y = 1600, 600
    # orthographic three-quarter view so every pet in the row is framed at the same size
    cam.data.type = 'ORTHO'
    cam.data.ortho_scale = (hi.y - lo.y) * 1.12
    cam.location = centre + Vector((14.0, 3.0, 6.0))
    cam.rotation_euler = (centre - cam.location).to_track_quat('-Z', 'Y').to_euler()
    scene.render.filepath = os.path.join(OUT, 'renders', 'mutation_lineup.png')
    bpy.ops.render.render(write_still=True)

    for c in bpy.data.collections:
        c.hide_render = False
    bpy.ops.wm.save_as_mainfile(filepath=os.path.join(OUT, 'pet_proof.blend'))
    json.dump(stats, open(os.path.join(OUT, 'stats.json'), 'w'), indent=1)
    print('PROOF_STATS', json.dumps(stats))


if __name__ == '__main__' and bpy is not None:
    main()
