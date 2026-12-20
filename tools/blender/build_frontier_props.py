"""Red Hollow street props, built headless in Blender:

  blender -b --factory-startup -P tools/blender/build_frontier_props.py -- <project_dir>

Writes assets/models/frontier/frontier_props.glb: one file, one root empty per prop, each with
its origin on the ground at the foot of the prop (Blender Z up; Blender -Y is Godot +Z).
  lamp_post        hewn post, forged iron arm reaching +X, lantern hook at (0.6, 0, 2.75)
  telegraph_pole   cedar pole, crossarm with two green-glass insulators at x = +-0.83, z = 7.98
  fire_barrel      riveted steel drum with vent holes, charred logs inside (coals at z 0.86)
  signal_brazier   iron post on a tripod with an open strap basket; logs named "Kindling"
  bell_frame       dressed-stone plinth and two braced oak posts for the Ash Bell
  ammo_crate       nailed plank crate with iron corner straps and rope handles
"""
import bpy, bmesh, sys, os, math, random
from mathutils import Vector, Matrix, noise
import numpy as np

argv = sys.argv[sys.argv.index("--") + 1:]
PROJ = argv[0]
TEX = os.path.join(PROJ, "assets", "textures", "pbr")
OUT = os.path.join(PROJ, "assets", "models", "frontier")
os.makedirs(OUT, exist_ok=True)
bpy.ops.wm.read_factory_settings(use_empty=True)


# ---------------------------------------------------------------- materials
def _img(path, size, non_color=False):
    im = bpy.data.images.load(path)
    if im.size[0] > size:
        im.scale(size, size)
    if non_color:
        im.colorspace_settings.name = "Non-Color"
    return im


def bake_tint(im, tint, sat=1.0):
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


def pbr(name, folder, tint=None, sat=1.0, metallic=0.0, size=1024):
    m = bpy.data.materials.new(name)
    nt = m.node_tree
    bsdf = next(n for n in nt.nodes if n.type == "BSDF_PRINCIPLED")
    out = os.path.join(TEX, folder)
    d = nt.nodes.new("ShaderNodeTexImage")
    d.image = _img(os.path.join(out, "diff.jpg"), size)
    d.image.name = name + "_diff"
    if tint:
        bake_tint(d.image, tint, sat)
    nt.links.new(d.outputs["Color"], bsdf.inputs["Base Color"])
    r = nt.nodes.new("ShaderNodeTexImage"); r.image = _img(os.path.join(out, "rough.jpg"), size, True)
    nt.links.new(r.outputs["Color"], bsdf.inputs["Roughness"])
    n = nt.nodes.new("ShaderNodeTexImage"); n.image = _img(os.path.join(out, "nor.jpg"), size, True)
    nm = nt.nodes.new("ShaderNodeNormalMap")
    nt.links.new(n.outputs["Color"], nm.inputs["Color"])
    nt.links.new(nm.outputs["Normal"], bsdf.inputs["Normal"])
    bsdf.inputs["Metallic"].default_value = metallic
    bsdf.inputs["Specular IOR Level"].default_value = 0.35
    return m


def flat(name, rgb, rough=0.8, metallic=0.0, alpha=1.0):
    m = bpy.data.materials.new(name)
    b = next(n for n in m.node_tree.nodes if n.type == "BSDF_PRINCIPLED")
    b.inputs["Base Color"].default_value = (*rgb, 1)
    b.inputs["Roughness"].default_value = rough
    b.inputs["Metallic"].default_value = metallic
    return m


M_WOOD = pbr("weathered_wood", "planks_brown_10", tint=(0.90, 0.85, 0.80))
M_OAK = pbr("dark_oak", "planks_brown_10", tint=(0.62, 0.52, 0.44))
M_STONE = pbr("dressed_sandstone", "red_sandstone_wall", tint=(0.95, 0.88, 0.80), sat=0.7)
M_STEEL = pbr("rusted_steel", "metal_plate_02", tint=(0.78, 0.52, 0.36), sat=0.9, metallic=0.45)
M_IRON = pbr("forged_iron", "metal_plate_02", tint=(0.20, 0.17, 0.15), sat=0.3, metallic=0.7)
M_CHAR = pbr("charred_log", "planks_brown_10", tint=(0.13, 0.10, 0.08), sat=0.4)
M_ROPE = flat("hemp_rope", (0.36, 0.28, 0.18), 0.95)
M_GLASS = flat("insulator_glass", (0.20, 0.42, 0.30), 0.08, 0.0, 0.82)

BANDS = (0.085, 0.285, 0.485, 0.685)


# ---------------------------------------------------------------- helpers
def new_obj(name, bm, mat, smooth=True):
    me = bpy.data.meshes.new(name)
    bm.to_mesh(me); bm.free()
    o = bpy.data.objects.new(name, me)
    bpy.context.scene.collection.objects.link(o)
    me.materials.append(mat)
    for p in me.polygons:
        p.use_smooth = smooth
    return o


def timber(name, length, w, t, seed, mat=M_WOOD, axis="Z", chamfer=0.012, band=None):
    """A hewn square timber along +axis from 0 to length: chamfered, slightly warped, wood grain
    running along its length, one board band of the plank texture."""
    bm = bmesh.new()
    bmesh.ops.create_cube(bm, size=1.0)
    bmesh.ops.scale(bm, vec=(w, t, length), verts=bm.verts)
    bmesh.ops.translate(bm, vec=(0, 0, length / 2), verts=bm.verts)
    bmesh.ops.subdivide_edges(bm, edges=[e for e in bm.edges if abs((e.verts[0].co - e.verts[1].co).z) > 0.5 * length],
                              cuts=max(2, int(length * 4)))
    bmesh.ops.bevel(bm, geom=[e for e in bm.edges if len(e.link_faces) == 2 and e.calc_face_angle(0) > 1.0],
                    offset=chamfer, segments=1, affect="EDGES")
    rnd = random.Random(seed)
    for v in bm.verts:
        z = v.co.z / max(length, 0.01)
        v.co.x += math.sin(z * 2.6 + seed) * 0.004 + noise.noise(Vector((v.co.x * 9, v.co.y * 9, v.co.z * 3 + seed))) * 0.003
        v.co.y += math.sin(z * 1.9 + seed * 2) * 0.004
    v0 = BANDS[seed % 4] if band is None else band
    uvl = bm.loops.layers.uv.new("UVMap")
    for f in bm.faces:
        n = f.normal
        for lp in f.loops:
            c = lp.vert.co
            if abs(n.x) > 0.6:
                uv = (c.z / 2.0, v0 + (c.y / t + 0.5) * 0.15)
            elif abs(n.y) > 0.6:
                uv = (c.z / 2.0 + 0.37, v0 + (c.x / w + 0.5) * 0.15)
            else:
                uv = (c.x + 0.5, v0 + (c.y / t + 0.5) * 0.05)
            lp[uvl].uv = uv
    o = new_obj(name, bm, mat)
    if axis == "X":
        o.rotation_euler = (0, math.pi / 2, 0)
    elif axis == "Y":
        o.rotation_euler = (-math.pi / 2, 0, 0)
    return o


def pole(name, h, r0, r1, seed, mat=M_WOOD, seg=14):
    """A round, slightly crooked pole from z=0 to h, grain along its length."""
    bm = bmesh.new()
    uvl = bm.loops.layers.uv.new("UVMap")
    rings = max(4, int(h * 3))
    verts = []
    for j in range(rings + 1):
        z = h * j / rings
        r = r0 + (r1 - r0) * j / rings
        off = Vector((math.sin(j * 0.7 + seed) * 0.012, math.cos(j * 0.5 + seed) * 0.010, 0))
        ring = []
        for i in range(seg):
            a = 2 * math.pi * i / seg
            rr = r * (1 + noise.noise(Vector((math.cos(a) * 2, math.sin(a) * 2, z * 4 + seed))) * 0.06)
            ring.append(bm.verts.new((math.cos(a) * rr + off.x, math.sin(a) * rr + off.y, z)))
        verts.append(ring)
    v0 = BANDS[seed % 4]
    for j in range(rings):
        for i in range(seg):
            i2 = (i + 1) % seg
            f = bm.faces.new((verts[j][i], verts[j][i2], verts[j + 1][i2], verts[j + 1][i]))
            for lp, (jj, ii) in zip(f.loops, [(j, i), (j, i + 1), (j + 1, i + 1), (j + 1, i)]):
                lp[uvl].uv = (h * jj / rings / 2.0, v0 + ii / seg * 0.15)
    top = bm.faces.new(verts[-1])
    for lp in top.loops:
        lp[uvl].uv = (lp.vert.co.x * 2 + 0.5, lp.vert.co.y * 2 + 0.5)
    return new_obj(name, bm, mat)


def tube(name, pts, r, mat=M_IRON, seg=8):
    """Forged bar through a list of points (round, `r` radius), joined at the bends with balls."""
    bm = bmesh.new()
    for a, b in zip(pts[:-1], pts[1:]):
        a, b = Vector(a), Vector(b)
        d = b - a
        geom = bmesh.ops.create_cone(bm, cap_ends=True, segments=seg, radius1=r, radius2=r, depth=d.length)
        q = d.normalized().to_track_quat("Z", "Y")
        bmesh.ops.transform(bm, matrix=Matrix.Translation((a + b) / 2) @ q.to_matrix().to_4x4(), verts=geom["verts"])
    for p in pts[1:-1]:
        g = bmesh.ops.create_uvsphere(bm, u_segments=seg, v_segments=5, radius=r * 1.05)
        bmesh.ops.translate(bm, vec=Vector(p), verts=g["verts"])
    uvl = bm.loops.layers.uv.new("UVMap")
    for f in bm.faces:
        for lp in f.loops:
            c = lp.vert.co
            lp[uvl].uv = ((c.x + c.z) * 3, (c.y + c.z) * 3)
    return new_obj(name, bm, mat)


def strap(name, w, h, t, mat=M_IRON):
    bm = bmesh.new()
    bmesh.ops.create_cube(bm, size=1.0)
    bmesh.ops.scale(bm, vec=(w, t, h), verts=bm.verts)
    uvl = bm.loops.layers.uv.new("UVMap")
    for f in bm.faces:
        for lp in f.loops:
            c = lp.vert.co
            lp[uvl].uv = (c.x * 2 + c.y, c.z * 2)
    return new_obj(name, bm, mat, smooth=False)


def rivet(name, at, r=0.008, mat=M_IRON):
    bm = bmesh.new()
    bmesh.ops.create_uvsphere(bm, u_segments=8, v_segments=4, radius=r)
    o = new_obj(name, bm, mat)
    o.location = at
    o.scale = (1, 1, 0.55)
    return o


def log(name, length, r, seed, mat=M_CHAR):
    o = pole(name, length, r, r * 0.9, seed, mat, seg=9)
    return o


KIT = []


def export(name, objs):
    root = bpy.data.objects.new(name, None)
    bpy.context.scene.collection.objects.link(root)
    for o in objs:
        if o.parent is None:
            o.parent = root
    root.location = (len(KIT) * 5.0, 0, 0)
    KIT.append(root)
    print("BUILT", name)


def group(name, objs):
    e = bpy.data.objects.new(name, None)
    bpy.context.scene.collection.objects.link(e)
    for o in objs:
        o.parent = e
    return e


# ---------------------------------------------------------------- lamp post
parts = []
post = timber("lamp_post_post", 3.4, 0.15, 0.15, 3)
post.location = (0, 0, -0.4)
parts.append(post)
# Forged arm with a scroll under it, reaching +X, and the hook the lantern hangs from.
parts.append(tube("lamp_post_arm", [(0.05, 0, 2.86), (0.45, 0, 2.86), (0.62, 0, 2.83)], 0.016))
scroll = [(0.07, 0, 2.40), (0.40, 0, 2.84)]
parts.append(tube("lamp_post_scroll", scroll, 0.014))
parts.append(tube("lamp_post_hook", [(0.62, 0, 2.83), (0.62, 0, 2.74), (0.64, 0, 2.71), (0.66, 0, 2.735)], 0.007))
for z in (2.30, 2.86):
    b = strap("lamp_post_collar", 0.17, 0.04, 0.17)
    b.location = (0, 0, z)
    parts.append(b)
for z in (2.30, 2.86):
    parts.append(rivet("lamp_post_rivet", (0.086, 0, z)))
export("lamp_post", parts)

# ---------------------------------------------------------------- telegraph pole
parts = [pole("telegraph_pole_pole", 9.2, 0.135, 0.10, 5)]
parts[0].location = (0, 0, -1.0)
arm = timber("telegraph_crossarm", 2.5, 0.10, 0.12, 6, axis="X")
arm.location = (-1.25, 0.12, 7.75)
parts.append(arm)
for s in (-1, 1):
    parts.append(tube("telegraph_brace", [(0, 0.07, 7.15), (s * 0.55, 0.11, 7.70)], 0.012))
    pin = tube("telegraph_pin", [(s * 0.83, 0.12, 7.80), (s * 0.83, 0.12, 7.92)], 0.012, M_OAK)
    parts.append(pin)
    bm = bmesh.new()
    # A beehive insulator: stacked rings, widest at the skirt.
    prof = [(0.040, 0.0), (0.042, 0.02), (0.033, 0.03), (0.034, 0.06), (0.028, 0.085), (0.018, 0.105), (0.0, 0.11)]
    rings = []
    for (r, z) in prof:
        rings.append([bm.verts.new((math.cos(2 * math.pi * i / 16) * r, math.sin(2 * math.pi * i / 16) * r, z)) for i in range(16)])
    for a, b in zip(rings[:-1], rings[1:]):
        for i in range(16):
            bm.faces.new((a[i], a[(i + 1) % 16], b[(i + 1) % 16], b[i]))
    bm.faces.new(list(reversed(rings[0])))
    uvl = bm.loops.layers.uv.new("UVMap")
    ins = new_obj("telegraph_insulator", bm, M_GLASS)
    ins.location = (s * 0.83, 0.12, 7.90)
    parts.append(ins)
for k in range(4):
    st = tube("telegraph_step", [(0, -0.12, 2.6 + k * 0.45), (0, -0.25, 2.6 + k * 0.45)], 0.009)
    st.rotation_euler = (0, 0, (k % 2) * math.pi)
    parts.append(st)
export("telegraph_pole", parts)

# ---------------------------------------------------------------- fire barrel
def drum(name, r=0.30, h=0.88, holes=10, seed=1):
    bm = bmesh.new()
    seg = 28
    prof = [(r, 0.0), (r + 0.006, 0.012), (r, 0.03)]
    for zz in (0.28, 0.60):
        prof += [(r, zz - 0.02), (r + 0.012, zz), (r, zz + 0.02)]
    prof += [(r, h - 0.03), (r + 0.008, h - 0.012), (r + 0.004, h), (r - 0.008, h), (r - 0.008, 0.03)]
    rnd = random.Random(seed)
    rings = []
    for (rr, z) in prof:
        ring = []
        for i in range(seg):
            a = 2 * math.pi * i / seg
            dent = 1.0 + noise.noise(Vector((math.cos(a) * 1.5 + seed, math.sin(a) * 1.5, z * 3))) * 0.025
            ring.append(bm.verts.new((math.cos(a) * rr * dent, math.sin(a) * rr * dent, z)))
        rings.append(ring)
    uvl = bm.loops.layers.uv.new("UVMap")
    for j, (a, b) in enumerate(zip(rings[:-1], rings[1:])):
        for i in range(seg):
            f = bm.faces.new((a[i], a[(i + 1) % seg], b[(i + 1) % seg], b[i]))
            for lp, (ii, jj) in zip(f.loops, [(i, j), (i + 1, j), (i + 1, j + 1), (i, j + 1)]):
                lp[uvl].uv = (ii / seg * 2.0, prof[min(jj, len(prof) - 1)][1] * 1.1)
    bm.faces.new(list(reversed(rings[0])))
    o = new_obj(name, bm, M_STEEL)
    # Punched vent holes round the bottom: the fire draws through them.
    for i in range(holes):
        a = 2 * math.pi * (i + 0.5) / holes
        hb = bmesh.new()
        bmesh.ops.create_cone(hb, cap_ends=True, segments=10, radius1=0.026, radius2=0.026, depth=0.2)
        hole = new_obj("hole", hb, M_STEEL)
        hole.location = (math.cos(a) * r, math.sin(a) * r, 0.14)
        hole.rotation_euler = (0, math.pi / 2, a)
        mod = o.modifiers.new("hole", "BOOLEAN")
        mod.operation = "DIFFERENCE"
        mod.object = hole
        bpy.context.view_layer.objects.active = o
        bpy.ops.object.modifier_apply(modifier="hole")
        bpy.data.objects.remove(hole)
    return o


parts = [drum("fire_barrel_drum", seed=2)]
for k in range(5):
    lg = log("fire_barrel_log", 0.42, 0.035 + 0.01 * (k % 2), 30 + k)
    a = k * 1.3
    lg.location = (math.cos(a) * 0.16, math.sin(a) * 0.16, 0.58)
    lg.rotation_euler = (1.05 + 0.08 * k, 0, a + math.pi / 2)
    parts.append(lg)
export("fire_barrel", parts)

# ---------------------------------------------------------------- signal brazier (forged iron cresset cauldron)
def _lathe_z(name, profile, mat, seg=24):
    bm = bmesh.new()
    uvl = bm.loops.layers.uv.new("UVMap")
    rings = []
    for (rr, z) in profile:
        ring = [bm.verts.new((math.cos(2 * math.pi * i / seg) * rr, math.sin(2 * math.pi * i / seg) * rr, z)) for i in range(seg)]
        rings.append(ring)
    for j in range(len(rings) - 1):
        for i in range(seg):
            i2 = (i + 1) % seg
            f = bm.faces.new((rings[j][i], rings[j][i2], rings[j + 1][i2], rings[j + 1][i]))
            for lp, (ii, jj) in zip(f.loops, [(i, j), (i + 1, j), (i + 1, j + 1), (i, j + 1)]):
                lp[uvl].uv = (ii / seg * 2.0, jj / max(1, len(rings) - 1) * 1.5)
    bmesh.ops.recalc_face_normals(bm, faces=bm.faces[:])
    return new_obj(name, bm, mat)

parts = []
# Stepped stone-and-iron plinth base (z 0.0..0.24).
parts.append(_lathe_z("brazier_plinth_stone", [(0.58, 0.0), (0.56, 0.14), (0.48, 0.16), (0.44, 0.24), (0.02, 0.24)], M_STONE, 8))
parts.append(_lathe_z("brazier_plinth_iron", [(0.30, 0.22), (0.28, 0.30), (0.14, 0.34), (0.02, 0.34)], M_IRON, 16))
# Heavy fluted/banded central forged column.
parts.append(_lathe_z("brazier_column", [
    (0.11, 0.30), (0.085, 0.38), (0.072, 1.0), (0.095, 1.04), (0.095, 1.10),
    (0.068, 1.14), (0.065, 1.80), (0.10, 1.86), (0.13, 1.92), (0.24, 1.98)
], M_IRON, 16))
# Three heavy splayed forged tripod legs with scroll collar bands.
for k in range(3):
    a = 2 * math.pi * k / 3
    ca, sa = math.cos(a), math.sin(a)
    parts.append(tube("brazier_leg", [(ca * 0.10, sa * 0.10, 1.06), (ca * 0.26, sa * 0.26, 0.62), (ca * 0.44, sa * 0.44, 0.22)], 0.032, M_IRON, 10))
    parts.append(tube("brazier_brace", [(ca * 0.08, sa * 0.08, 1.82), (ca * 0.38, sa * 0.38, 2.08)], 0.022, M_IRON, 8))
    parts.append(rivet("brazier_leg_rivet", (ca * 0.44, sa * 0.44, 0.24)))
for z, rr in [(0.62, 0.26), (1.06, 0.115), (1.86, 0.11)]:
    pts = [(math.cos(2 * math.pi * i / 18) * rr, math.sin(2 * math.pi * i / 18) * rr, z) for i in range(19)]
    parts.append(tube("brazier_collar", pts, 0.018, M_IRON, 8))
# Heavy flared hammered-iron cresset cauldron bowl (z 1.94..2.46).
parts.append(_lathe_z("brazier_bowl_outer", [
    (0.18, 1.94), (0.28, 2.00), (0.40, 2.12), (0.48, 2.28), (0.52, 2.42),
    (0.55, 2.46), (0.50, 2.48), (0.45, 2.42), (0.41, 2.28), (0.33, 2.14), (0.20, 2.02), (0.02, 2.00)
], M_STEEL, 24))
# Riveted forged iron rim bands & cast ember-vent ribs around the cauldron.
for z, r in ((2.12, 0.41), (2.43, 0.535)):
    pts = [(math.cos(2 * math.pi * i / 24) * r, math.sin(2 * math.pi * i / 24) * r, z) for i in range(25)]
    parts.append(tube("brazier_rim", pts, 0.020, M_IRON, 8))
for k in range(12):
    a = 2 * math.pi * k / 12
    ca, sa = math.cos(a), math.sin(a)
    parts.append(rivet("brazier_rivet", (ca * 0.545, sa * 0.545, 2.43)))
    if k % 2 == 0:
        parts.append(tube("brazier_rib", [(ca * 0.25, sa * 0.25, 1.99), (ca * 0.41, sa * 0.41, 2.12), (ca * 0.53, sa * 0.53, 2.44)], 0.016, M_IRON, 8))
# Thick charred fuel logs piled inside the bowl (kept in group "Kindling" for Chapter3).
kind = []
for k in range(7):
    lg = log("Kindling_log", 0.56, 0.052, 50 + k, M_CHAR)
    a = k * 0.9
    lg.location = (math.cos(a) * 0.08, math.sin(a) * 0.08, 2.12)
    lg.rotation_euler = (1.02 - 0.06 * k, 0, a)
    kind.append(lg)
parts.append(group("Kindling", kind))
export("signal_brazier", parts)

# ---------------------------------------------------------------- bell frame
parts = []
rnd = random.Random(9)
for (x, y, w, d) in [(-0.62, -0.38, 0.62, 0.78), (0.0, -0.38, 0.62, 0.78), (0.62, -0.38, 0.62, 0.78),
                     (-0.62, 0.38, 0.62, 0.78), (0.0, 0.38, 0.62, 0.78), (0.62, 0.38, 0.62, 0.78)]:
    bm = bmesh.new()
    bmesh.ops.create_cube(bm, size=1.0)
    bmesh.ops.scale(bm, vec=(w - 0.02, d - 0.02, 0.38), verts=bm.verts)
    bmesh.ops.subdivide_edges(bm, edges=bm.edges[:], cuts=3, use_grid_fill=True)
    bmesh.ops.bevel(bm, geom=[e for e in bm.edges if len(e.link_faces) == 2 and e.calc_face_angle(0) > 1.0],
                    offset=0.025, segments=2, affect="EDGES")
    seed = rnd.random() * 10
    for v in bm.verts:
        v.co += v.normal * noise.noise(Vector((v.co.x * 6 + seed, v.co.y * 6, v.co.z * 6))) * 0.012
    uvl = bm.loops.layers.uv.new("UVMap")
    for f in bm.faces:
        n = f.normal
        for lp in f.loops:
            c = lp.vert.co
            uv = (c.x + seed, c.y) if abs(n.z) > 0.6 else ((c.x + c.y) + seed, c.z)
            lp[uvl].uv = (uv[0] * 0.8, uv[1] * 0.8)
    blk = new_obj("bell_plinth_block", bm, M_STONE)
    blk.location = (x, y, 0.19)
    blk.rotation_euler = (0, 0, (rnd.random() - 0.5) * 0.03)
    parts.append(blk)
for s in (-1, 1):
    p = timber("bell_post", 2.45, 0.18, 0.18, 11 + s, M_OAK)
    p.location = (s * 0.88, 0, 0.38)
    parts.append(p)
    br = timber("bell_brace", 0.95, 0.10, 0.10, 14 + s, M_OAK)
    br.location = (s * 0.36, 0, 0.40)
    br.rotation_euler = (0, s * 0.62, 0)
    parts.append(br)
    for z in (0.62, 2.55):
        st = strap("bell_post_strap", 0.20, 0.05, 0.20)
        st.location = (s * 0.88, 0, z)
        parts.append(st)
export("bell_frame", parts)

# ---------------------------------------------------------------- ammo crate
parts = []
W, D, H = 0.82, 0.72, 0.62
rows = 4
for side in (-1, 1):
    for k in range(rows):
        b = timber("crate_side", W, H / rows - 0.006, 0.022, 20 + k + side * 7, axis="X", chamfer=0.004)
        b.location = (-W / 2, side * (D / 2 - 0.011), k * H / rows + H / rows / 2)
        parts.append(b)
    for k in range(rows):
        b = timber("crate_end", D - 0.044, 0.022, H / rows - 0.006, 40 + k + side * 3, axis="Y", chamfer=0.004)
        b.location = (side * (W / 2 - 0.011), -(D - 0.044) / 2, k * H / rows + H / rows / 2)
        parts.append(b)
for k in range(4):
    b = timber("crate_lid", W + 0.02, 0.025, D / 4 - 0.004, 60 + k, axis="X", chamfer=0.004)
    b.location = (-(W + 0.02) / 2, -D / 2 + D / 8 + k * D / 4, H + 0.0125)
    parts.append(b)
for sx in (-1, 1):
    for sy in (-1, 1):
        st = strap("crate_corner", 0.07, H + 0.03, 0.07)
        st.location = (sx * (W / 2 - 0.01), sy * (D / 2 - 0.01), H / 2)
        parts.append(st)
for sx in (-1, 1):
    pts = [(sx * (W / 2 + 0.02), -0.12, 0.42), (sx * (W / 2 + 0.06), -0.06, 0.36), (sx * (W / 2 + 0.06), 0.06, 0.36), (sx * (W / 2 + 0.02), 0.12, 0.42)]
    parts.append(tube("crate_rope", pts, 0.012, M_ROPE))
export("ammo_crate", parts)


# ---------------------------------------------------------------- write
bpy.ops.object.select_all(action="SELECT")
bpy.ops.export_scene.gltf(filepath=os.path.join(OUT, "frontier_props.glb"), export_format="GLB",
                          use_selection=True, export_image_format="JPEG", export_jpeg_quality=85,
                          export_apply=True)
print("EXPORTED", len(KIT))
