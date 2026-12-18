"""Boot Hill grave kit, built headless in Blender:

  blender -b --factory-startup -P tools/blender/build_boot_hill.py -- <project_dir> <polyhaven_src_dir>

Writes assets/models/boot_hill/*.glb. Every grave has its origin at the head of the grave on
the ground; the mound runs toward Blender -Y (Godot +Z). Pieces:
  grave_cairn_a/b/c  dirt mound piled with scanned stones and a plank cross
  grave_board        sunken mound with a plank headboard (a name is added in-game)
  grave_headstone_a/b  mound with a hand-cut sandstone headstone
  grave_open         an open pit with the spoil heap beside it
  grave_cross_fallen a cross lying in the dirt, for set dressing
"""
import bpy, bmesh, sys, os, math, random
from mathutils import Vector, noise, Matrix

argv = sys.argv[sys.argv.index("--") + 1:]
PROJ, SRC = argv[0], argv[1]
TEX = os.path.join(PROJ, "assets", "textures", "pbr")
OUT = os.path.join(PROJ, "assets", "models", "boot_hill")
os.makedirs(OUT, exist_ok=True)

bpy.ops.wm.read_factory_settings(use_empty=True)


# ---------------------------------------------------------------- materials
def _img(path, size=1024, non_color=False):
    im = bpy.data.images.load(path, check_existing=True)
    if im.size[0] > size:
        im.scale(size, size)
    if non_color:
        im.colorspace_settings.name = "Non-Color"
    return im


import numpy as np


def bake_tint(im, tint, sat=1.0):
    """Recolour an image's pixels in place (desaturate toward grey, then multiply)."""
    w, h = im.size
    px = np.empty(w * h * 4, dtype=np.float32)
    im.pixels.foreach_get(px)
    px = px.reshape(-1, 4)
    grey = px[:, :3] @ np.array([0.299, 0.587, 0.114], dtype=np.float32)
    px[:, :3] = grey[:, None] + (px[:, :3] - grey[:, None]) * sat
    px[:, :3] *= np.array(tint, dtype=np.float32)
    im.pixels.foreach_set(px.ravel())
    im.update()
    im.pack()


def pbr(name, folder, tint=None, rough_mul=1.0, size=1024):
    m = bpy.data.materials.new(name)
    nt = m.node_tree
    bsdf = next(n for n in nt.nodes if n.type == "BSDF_PRINCIPLED")
    out = os.path.join(TEX, folder)
    d = nt.nodes.new("ShaderNodeTexImage")
    d.image = bpy.data.images.load(os.path.join(out, "diff.jpg"))
    d.image.name = name + "_diff"
    if d.image.size[0] > size:
        d.image.scale(size, size)
    if tint:
        bake_tint(d.image, tint)
    nt.links.new(d.outputs["Color"], bsdf.inputs["Base Color"])
    r = nt.nodes.new("ShaderNodeTexImage"); r.image = _img(os.path.join(out, "rough.jpg"), size, True)
    nt.links.new(r.outputs["Color"], bsdf.inputs["Roughness"])
    n = nt.nodes.new("ShaderNodeTexImage"); n.image = _img(os.path.join(out, "nor.jpg"), size, True)
    nm = nt.nodes.new("ShaderNodeNormalMap")
    nt.links.new(n.outputs["Color"], nm.inputs["Color"])
    nt.links.new(nm.outputs["Normal"], bsdf.inputs["Normal"])
    bsdf.inputs["Specular IOR Level"].default_value = 0.35
    return m


M_DIRT = pbr("grave_dirt", "dry_ground_rocks", tint=(0.80, 0.66, 0.56))
M_FRESH = pbr("fresh_dirt", "dry_ground_rocks", tint=(0.58, 0.46, 0.38))
M_WOOD = pbr("weathered_board", "planks_brown_10", tint=(0.92, 0.88, 0.84))
M_STONE = pbr("sandstone", "rock_face_03", tint=(1.0, 0.93, 0.86))
M_IRON = bpy.data.materials.new("rusted_iron")
_i = next(n for n in M_IRON.node_tree.nodes if n.type == "BSDF_PRINCIPLED")
_i.inputs["Base Color"].default_value = (0.16, 0.09, 0.055, 1)
_i.inputs["Roughness"].default_value = 0.85
_i.inputs["Metallic"].default_value = 0.6
M_PIT = bpy.data.materials.new("pit_dark")
_b = next(n for n in M_PIT.node_tree.nodes if n.type == "BSDF_PRINCIPLED")
_b.inputs["Base Color"].default_value = (0.035, 0.025, 0.02, 1)
_b.inputs["Roughness"].default_value = 1.0


# ---------------------------------------------------------------- scanned stones
def load_stones():
    stones = []
    for n in ["namaqualand_stones_01", "namaqualand_rocks_01"]:
        before = set(bpy.data.objects)
        bpy.ops.import_scene.gltf(filepath=os.path.join(SRC, n, n + ".gltf"))
        for o in set(bpy.data.objects) - before:
            if o.type != "MESH":
                continue
            o.parent = None
            # Light enough to pile two dozen on a grave; the normal map keeps the detail.
            mod = o.modifiers.new("dec", "DECIMATE")
            mod.ratio = min(1.0, 700.0 / max(1, len(o.data.polygons)))
            bpy.context.view_layer.objects.active = o
            bpy.ops.object.modifier_apply(modifier="dec")
            o.location = (0, 0, 0); o.rotation_euler = (0, 0, 0)
            bpy.ops.object.transform_apply(location=True, rotation=True, scale=True)
            # Centre each stone on its own bottom so it can sit on a surface.
            me = o.data
            zs = [v.co.z for v in me.vertices]
            cx = sum(v.co.x for v in me.vertices) / len(me.vertices)
            cy = sum(v.co.y for v in me.vertices) / len(me.vertices)
            for v in me.vertices:
                v.co.x -= cx; v.co.y -= cy; v.co.z -= min(zs)
            o.hide_set(True); o.hide_render = True
            stones.append(o)
            for slot in o.material_slots:
                for nd in slot.material.node_tree.nodes:
                    if nd.type == "TEX_IMAGE" and nd.image and nd.image.size[0] > 1024:
                        nd.image.scale(1024, 1024)
                if not slot.material.get("tinted"):
                    for nd in slot.material.node_tree.nodes:
                        if nd.type == "TEX_IMAGE" and nd.image and "diff" in nd.image.name:
                            bake_tint(nd.image, (1.0, 0.86, 0.72), sat=0.3)
                    slot.material["tinted"] = True
        for o in set(bpy.data.objects) - before:
            if o.type != "MESH":
                bpy.data.objects.remove(o)
    return stones


STONES = load_stones()


# ---------------------------------------------------------------- helpers
def new_obj(name, bm, mat=None):
    me = bpy.data.meshes.new(name)
    bm.to_mesh(me); bm.free()
    o = bpy.data.objects.new(name, me)
    bpy.context.scene.collection.objects.link(o)
    if mat:
        me.materials.append(mat)
    for p in me.polygons:
        p.use_smooth = True
    return o


def mound_height(x, y, L, W, H, seed):
    """Super-elliptic grave mound centred at (0, -L/2) with lumpy noise and a sunken skirt."""
    u = x / (W * 0.5)
    v = (y + L * 0.5) / (L * 0.5)
    r = (abs(u) ** 3.2 + abs(v) ** 3.2) ** (1.0 / 3.2)
    r += noise.noise(Vector((x * 2.2 + seed * 1.7, y * 2.2, 3.3))) * 0.13
    base = H * max(0.0, 1.0 - r * r) ** 1.35
    lump = noise.noise(Vector((x * 3.1 + seed, y * 3.1, seed * 0.37))) * 0.045
    lump += noise.noise(Vector((x * 9.0 - seed, y * 9.0, seed))) * 0.009
    skirt = -0.05 * min(1.0, max(0.0, (r - 1.0) / 0.25))
    return base + lump * min(1.0, 1.4 - r * 0.4) + skirt


def make_mound(name, L=2.05, W=0.95, H=0.3, seed=1.0, mat=None, res=34):
    bm = bmesh.new()
    uvl = bm.loops.layers.uv.new("UVMap")
    ext_x, ext_y = W * 0.5 * 1.3, L * 0.5 * 1.3
    grid = {}
    for j in range(res + 1):
        for i in range(res + 1):
            x = -ext_x + 2 * ext_x * i / res
            y = -L * 0.5 - ext_y + 2 * ext_y * j / res
            grid[i, j] = bm.verts.new((x, y, mound_height(x, y, L, W, H, seed)))
    for j in range(res):
        for i in range(res):
            f = bm.faces.new((grid[i, j], grid[i + 1, j], grid[i + 1, j + 1], grid[i, j + 1]))
            for lp in f.loops:
                lp[uvl].uv = (lp.vert.co.x / 1.3 + seed * 0.17, lp.vert.co.y / 1.3)
    return new_obj(name, bm, mat or M_DIRT)


BOARD_V = (0.085, 0.285, 0.485, 0.685)


def board(name, length, width, thick, seed, v0):
    v0 = BOARD_V[int(v0 * 10) % 4]
    """A single weathered plank along +X, warped and chipped a little, one board of the texture."""
    bm = bmesh.new()
    bmesh.ops.create_cube(bm, size=1.0)
    bmesh.ops.scale(bm, vec=(length, width, thick), verts=bm.verts)
    bmesh.ops.subdivide_edges(bm, edges=[e for e in bm.edges if abs((e.verts[0].co - e.verts[1].co).x) > 0.5 * length], cuts=6)
    bmesh.ops.bevel(bm, geom=[e for e in bm.edges if len(e.link_faces) == 2 and e.calc_face_angle(0) > 1.0],
                    offset=0.004, segments=1, affect="EDGES")
    rnd = random.Random(seed)
    for v in bm.verts:
        t = v.co.x / length
        v.co.y += math.sin(t * 3.0 + seed) * 0.002 + (rnd.random() - 0.5) * 0.002
        v.co.z += math.sin(t * 2.0 + seed * 2) * 0.003
    # The cut ends are rough: knock a corner off one of them.
    for v in bm.verts:
        if v.co.x > length * 0.49 and v.co.y > width * 0.3:
            v.co.x -= 0.012 + rnd.random() * 0.01
    uvl = bm.loops.layers.uv.new("UVMap")
    for f in bm.faces:
        n = f.normal
        for lp in f.loops:
            c = lp.vert.co
            if abs(n.z) > 0.6:
                uv = (c.x / 2.0, v0 + (c.y / width + 0.5) * 0.15)
            elif abs(n.y) > 0.6:
                uv = (c.x / 2.0, v0 + (c.z / thick + 0.5) * 0.03)
            else:
                uv = (c.y / 2.0 + 0.5, v0 + (c.z / thick + 0.5) * 0.03)
            lp[uvl].uv = uv
    return new_obj(name, bm, M_WOOD)


def nail(name, at):
    bm = bmesh.new()
    bmesh.ops.create_cone(bm, cap_ends=True, segments=8, radius1=0.006, radius2=0.006, depth=0.004)
    o = new_obj(name, bm, M_IRON)
    o.location = at
    return o


def make_cross(prefix, height=1.05, arm=0.52, seed=1, lean=(0.0, 0.0), board_text=False):
    """Two nailed planks, upright buried 0.25 m. Returns the root empty."""
    root = bpy.data.objects.new(prefix, None)
    bpy.context.scene.collection.objects.link(root)
    up = board(prefix + "_upright", height, 0.085, 0.024, seed, 0.02 + (seed % 4) * 0.2)
    up.matrix_world = Matrix(((0, 1, 0, 0), (0, 0, 1, 0), (1, 0, 0, height * 0.5 - 0.25), (0, 0, 0, 1)))
    up.parent = root
    cy = height - 0.25 - 0.26
    bar = board(prefix + "_bar", arm, 0.075, 0.022, seed + 7, 0.22 + (seed % 3) * 0.2)
    bar.rotation_euler = (math.pi / 2, 0, 0)
    bar.location = (0, -0.024, cy)
    bar.parent = root
    for dx in (-0.018, 0.018):
        n = nail(prefix + "_nail", (dx, -0.036, cy))
        n.rotation_euler = (math.pi / 2, 0, 0)
        n.parent = root
    root.rotation_euler = (lean[0], lean[1], 0)
    return root


def make_headboard(prefix, seed):
    root = bpy.data.objects.new(prefix, None)
    bpy.context.scene.collection.objects.link(root)
    for k, z in enumerate((0.30, 0.48)):
        b = board(prefix + "_plank%d" % k, 0.62, 0.19, 0.026, seed + k, 0.4 + k * 0.17)
        b.rotation_euler = (math.pi / 2, 0, 0)
        b.location = (0, 0, z)
        b.parent = root
    for sx in (-0.27, 0.27):
        s = board(prefix + "_stake", 0.95, 0.06, 0.04, seed + 9, 0.62)
        s.rotation_euler = (0, -math.pi / 2, 0)
        s.location = (sx, -0.03, 0.22)
        s.parent = root
        for z in (0.30, 0.48):
            nail(prefix + "_nail", (sx, 0.017, z)).parent = root
    return root


def make_headstone(prefix, seed, w=0.5, h=0.78, t=0.12):
    """Hand-cut sandstone with a rounded top, softened and chipped edges."""
    bm = bmesh.new()
    segs = 14
    pts = []
    r = w * 0.5
    pts.append((-r, -0.25)); pts.append((r, -0.25))
    for k in range(segs + 1):
        a = k / segs * math.pi
        pts.append((math.cos(a) * r, h - r + math.sin(a) * r * 0.72))
    face_verts = [bm.verts.new((x, -t * 0.5, z)) for x, z in pts]
    f = bm.faces.new(face_verts)
    ext = bmesh.ops.extrude_face_region(bm, geom=[f])
    for v in [e for e in ext["geom"] if isinstance(e, bmesh.types.BMVert)]:
        v.co.y += t
    bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
    bmesh.ops.triangulate(bm, faces=[f for f in bm.faces if len(f.verts) > 4])
    bmesh.ops.subdivide_edges(bm, edges=bm.edges[:], cuts=3, use_grid_fill=True)
    rnd = random.Random(seed)
    for v in bm.verts:
        d = noise.noise(Vector((v.co.x * 6 + seed, v.co.y * 6, v.co.z * 6))) * 0.012
        v.co += v.normal * d
    # Weather: a lean and a lost corner.
    for v in bm.verts:
        if v.co.z > h * 0.7 and v.co.x > r * 0.45 and rnd.random() < 0.9:
            v.co.z -= 0.035
    uvl = bm.loops.layers.uv.new("UVMap")
    for fc in bm.faces:
        n = fc.normal
        for lp in fc.loops:
            c = lp.vert.co
            lp[uvl].uv = (c.x * 0.9 + seed, c.z * 0.9) if abs(n.y) > 0.5 else (c.y * 0.9 + seed, c.z * 0.9)
    o = new_obj(prefix, bm, M_STONE)
    o.data.polygons.foreach_set("use_smooth", [False] * len(o.data.polygons))
    return o


def _drop(prefix, x, y, s, L, W, H, seed, rnd):
    src = rnd.choice(STONES)
    o = bpy.data.objects.new(prefix + "_stone", src.data)
    bpy.context.scene.collection.objects.link(o)
    z = mound_height(x, y, L, W, H, seed)
    o.location = (x, y, z - 0.04 * s)
    o.rotation_euler = (rnd.uniform(-0.3, 0.3), rnd.uniform(-0.3, 0.3), rnd.uniform(0, 6.3))
    o.scale = (s, s, s * rnd.uniform(0.75, 1.05))
    return o


def pile_stones(prefix, L, W, H, seed, count, scale=(1.3, 1.9), kerb=True):
    rnd = random.Random(seed)
    placed = []
    objs = []
    if kerb:
        # Bigger stones set end to end around the grave, the way they were laid by hand.
        steps = int((L + W) * 2.0 / 0.26)
        for k in range(steps):
            a = k / steps * math.tau
            c, sn = math.cos(a), math.sin(a)
            u = math.copysign(abs(c) ** (2 / 3.2), c); v = math.copysign(abs(sn) ** (2 / 3.2), sn)
            x, y = u * W * 0.5 * 0.98, -L * 0.5 + v * L * 0.5 * 0.98
            s = rnd.uniform(1.6, 2.2)
            placed.append((Vector((x, y)), 0.09 * s))
            objs.append(_drop(prefix, x, y, s, L, W, H, seed, rnd))
    tries = 0
    fill = 0
    while fill < count and tries < count * 40:
        tries += 1
        u = rnd.uniform(-0.85, 0.85); v = rnd.uniform(-0.9, 0.9)
        if abs(u) ** 3 + abs(v) ** 3 > 0.8:
            continue
        x, y = u * W * 0.5, -L * 0.5 + v * L * 0.5
        s = rnd.uniform(*scale)
        rad = 0.09 * s
        if any((Vector((x, y)) - p).length < (rad + q) * 0.8 for p, q in placed):
            continue
        placed.append((Vector((x, y)), rad))
        objs.append(_drop(prefix, x, y, s, L, W, H, seed, rnd))
        fill += 1
    return objs


KIT = []


def export(name, objs):
    """Group one variant under an empty; everything goes out together in one kit file."""
    root = bpy.data.objects.new(name, None)
    bpy.context.scene.collection.objects.link(root)
    for o in objs:
        o.hide_set(False)
        o.parent = root
    root.location = (len(KIT) * 4.0, 0, 0)
    KIT.append(root)
    print("BUILT", name)


def write_kit():
    for st in STONES:
        st.hide_set(False)
        bpy.data.objects.remove(st)
    bpy.ops.object.select_all(action="SELECT")
    bpy.ops.export_scene.gltf(filepath=os.path.join(OUT, "boot_hill_kit.glb"), export_format="GLB",
                              use_selection=True, export_image_format="JPEG", export_jpeg_quality=85,
                              export_apply=True)
    print("EXPORTED kit", len(KIT))


# ---------------------------------------------------------------- the kit
for k, (seed, n_st, lean) in enumerate([(3.0, 26, (0.06, 0.03)), (8.0, 18, (-0.04, -0.09)), (13.0, 30, (0.12, 0.0))]):
    L, W, H = 2.0 + k * 0.08, 0.92, 0.26 + k * 0.03
    mound = make_mound("grave_mound", L, W, H, seed)
    stones = pile_stones("grave", L, W, H, seed, n_st)
    cross = make_cross("grave_cross", 1.0 + 0.08 * k, 0.48 + 0.04 * k, int(seed), lean)
    cross.location = (0, 0.06, 0)
    export("grave_cairn_" + "abc"[k], [mound, cross] + stones)

mound = make_mound("grave_mound", 1.95, 0.85, 0.13, 21.0)
hb = make_headboard("grave_headboard", 21)
hb.location = (0, 0.05, 0); hb.rotation_euler = (0.07, 0.04, 0)
export("grave_board", [mound, hb] + pile_stones("grave", 1.95, 0.85, 0.13, 21.0, 7, (1.0, 1.5), False))

for k, seed in enumerate((31, 37)):
    mound = make_mound("grave_mound", 1.9, 0.9, 0.2, seed)
    hs = make_headstone("grave_headstone", seed, 0.46 + 0.06 * k, 0.72 + 0.1 * k)
    hs.location = (0, 0.09, 0); hs.rotation_euler = (-0.05 - 0.05 * k, 0.03, 0.02)
    export("grave_headstone_" + "ab"[k], [mound, hs] + pile_stones("grave", 1.9, 0.9, 0.2, seed, 10, (1.0, 1.6), k == 0))

# Open grave: a pit cut into the ground (walls in fresh dirt, the bottom dark) and the spoil heap.
bm = bmesh.new()
uvl = bm.loops.layers.uv.new("UVMap")
pw, pl, depth = 0.85, 2.0, 1.25
rim = [(-pw / 2, 0), (pw / 2, 0), (pw / 2, -pl), (-pw / 2, -pl)]
top = [bm.verts.new((x, y, 0.01)) for x, y in rim]
bot = [bm.verts.new((x * 0.92, y * 0.97 - 0.03, -depth)) for x, y in rim]
for i in range(4):
    j = (i + 1) % 4
    f = bm.faces.new((top[j], top[i], bot[i], bot[j]))
    for lp in f.loops:
        c = lp.vert.co
        lp[uvl].uv = ((c.x + c.y) / 1.2, c.z / 1.2)
bmesh.ops.subdivide_edges(bm, edges=bm.edges[:], cuts=4, use_grid_fill=True)
for v in bm.verts:
    if -depth + 0.05 < v.co.z < -0.02:
        v.co.x += noise.noise(Vector((v.co.x * 5, v.co.y * 5, v.co.z * 5))) * 0.04
walls = new_obj("grave_pit_walls", bm, M_FRESH)
bm = bmesh.new()
bmesh.ops.create_grid(bm, x_segments=1, y_segments=1, size=0.5)
bmesh.ops.scale(bm, vec=(pw * 0.92, pl, 1), verts=bm.verts)
bmesh.ops.translate(bm, vec=(0, -pl / 2, -depth + 0.02), verts=bm.verts)
floor = new_obj("grave_pit_floor", bm, M_PIT)
heap = make_mound("grave_spoil", 2.2, 1.25, 0.55, 44.0, M_FRESH)
heap.location = (pw / 2 + 0.75, 0.1, 0)
export("grave_open", [walls, floor, heap] + [o for o in pile_stones("grave", 2.2, 1.25, 0.55, 44.0, 8, (0.9, 1.3), False)
                                             if not o.parent and (o.location.__setattr__("x", o.location.x + pw / 2 + 0.75) or True)])

fallen = make_cross("fallen_cross", 1.0, 0.5, 51)
fallen.rotation_euler = (math.pi / 2 - 0.05, 0, 0.4)
fallen.location = (0, 0, 0.05)
export("grave_cross_fallen", [fallen])


def upright(name, h, w, t, seed, v, x=0.0, y=0.0, lean=(0.0, 0.0), sink=0.3):
    """A post or picket standing on the ground, buried `sink` metres, wide face toward -Y."""
    o = board(name, h + sink, w, t, seed, v)
    o.matrix_world = Matrix(((0, 1, 0, x), (0, 0, 1, y), (1, 0, 0, (h - sink) * 0.5), (0, 0, 0, 1)))
    o.rotation_euler.x += lean[0]
    o.rotation_euler.y += lean[1]
    return o


def rail(name, length, h, w, t, seed, v, y=0.0, x=0.0):
    o = board(name, length, w, t, seed, v)
    o.rotation_euler = (math.pi / 2, 0, 0)
    o.location = (x, y, h)
    return o


# A 2 m run of picket fence: two posts, two rails, pickets (one leaning, one missing).
rnd = random.Random(61)
parts = [upright("fence_post", 1.15, 0.09, 0.09, 61, 0.0, -1.0), upright("fence_post", 1.12, 0.09, 0.09, 62, 0.2, 1.0)]
parts += [rail("fence_rail", 2.08, z, 0.075, 0.03, 63 + k, 0.4 + k * 0.2, y=-0.06) for k, z in enumerate((0.3, 0.8))]
for k in range(12):
    if k == 8:
        continue
    x = -0.9 + k * 0.164
    parts.append(upright("fence_picket", 1.0 + rnd.uniform(-0.07, 0.05), 0.085, 0.02, 70 + k, rnd.random(), x, -0.085,
                         (rnd.uniform(-0.03, 0.03), 0.18 if k == 4 else rnd.uniform(-0.04, 0.04)), 0.12))
export("fence_section", parts)

# The gate: two heavy posts, a crossbeam and the name board hanging on chains.
parts = [upright("gate_post", 2.6, 0.16, 0.16, 81, 0.0, -1.6, 0, (0, 0.02)), upright("gate_post", 2.6, 0.16, 0.16, 82, 0.4, 1.6)]
parts.append(rail("gate_beam", 3.7, 2.55, 0.16, 0.16, 83, 0.6))
for k, z in enumerate((2.02, 2.24)):
    parts.append(rail("gate_board", 2.1, z, 0.22, 0.03, 84 + k, 0.2 + k * 0.4, y=0.0))
for x in (-0.8, 0.8):
    for k in range(3):
        bm = bmesh.new()
        bmesh.ops.create_cone(bm, cap_ends=True, segments=6, radius1=0.008, radius2=0.008, depth=0.07)
        link = new_obj("gate_chain", bm, M_IRON)
        link.location = (x, 0, 2.37 + k * 0.06)
        link.rotation_euler = (0, 0, k * 1.57)
        parts.append(link)
export("boot_hill_gate", parts)

# A spade: ash haft with a D-grip and a dished, rusted blade.
haft = upright("shovel_haft", 1.0, 0.035, 0.035, 91, 0.6, sink=0.0)
haft.location.z += 0.3
bm = bmesh.new()
bmesh.ops.create_grid(bm, x_segments=8, y_segments=8, size=0.5)
for v in bm.verts:
    u, w = v.co.x, v.co.y + 0.5
    v.co = Vector((u * (0.21 - 0.05 * (1 - w) ** 3), 0.015 * (1 - (2 * u) ** 2), w * 0.3))
    if w < 0.15:
        v.co.x *= 0.5 + w * 3.3
bmesh.ops.solidify(bm, geom=bm.faces[:], thickness=0.004)
M_BLADE = pbr("rusted_blade", "metal_plate_02", tint=(0.62, 0.42, 0.30))
next(n for n in M_BLADE.node_tree.nodes if n.type == "BSDF_PRINCIPLED").inputs["Metallic"].default_value = 0.55
blade = new_obj("shovel_blade", bm, M_BLADE)
grip = rail("shovel_grip", 0.13, 1.33, 0.03, 0.03, 92, 0.7)
export("shovel", [haft, blade, grip])

write_kit()
print("DONE")
