"""Cinder Rest and Choir props, built headless in Blender:

  blender -b --factory-startup -P tools/blender/build_cinder_props.py -- <project_dir>

Writes assets/models/cinder/cinder_props.glb, one root empty per prop, origin on the ground at
the prop's foot (Blender Z up; Blender -Y is Godot +Z, so a prop's front faces Godot +Z).
  town_sign       two hewn posts and a three-plank board, face at Godot +Z, board centre z 1.35
  bell_mould      a clay bell mould broken open along a crack, halves pulled apart
  lectern         a turned post on cross feet with a slanted reading desk (top lip at z 1.12)
  open_book       an open hymnal, pages curving up from the spine
  fork_case       a velvet-lined case on its bench, lid thrown open, the fork's hollow empty
  tuning_fork     bell-metal fork, stem down from the origin (Godot -Y), tines up
  hanging_coat    a priest's black coat draped from a nail (nail at z 1.72), cloth-simulated
  crypt_hatch     iron-banded oak hatch in a stone collar, 2.1 x 2.5, lid closed
  miner_hat       felt miner's cap with a brass carbide lamp at the front
  choir_roll      a roll of names held flat by a rod, curling at the far end
"""
import bpy, bmesh, sys, os, math, random
from mathutils import Vector, Matrix, noise
import numpy as np

argv = sys.argv[sys.argv.index("--") + 1:]
PROJ = argv[0]
TEX = os.path.join(PROJ, "assets", "textures", "pbr")
OUT = os.path.join(PROJ, "assets", "models", "cinder")
os.makedirs(OUT, exist_ok=True)
bpy.ops.wm.read_factory_settings(use_empty=True)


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


def pbr(name, folder, tint=None, sat=1.0, metallic=0.0, size=1024, rough_mul=1.0):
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


def flat(name, rgb, rough=0.8, metallic=0.0, emit=None, emit_strength=0.0):
    m = bpy.data.materials.new(name)
    b = next(n for n in m.node_tree.nodes if n.type == "BSDF_PRINCIPLED")
    b.inputs["Base Color"].default_value = (*rgb, 1)
    b.inputs["Roughness"].default_value = rough
    b.inputs["Metallic"].default_value = metallic
    if emit:
        b.inputs["Emission Color"].default_value = (*emit, 1)
        b.inputs["Emission Strength"].default_value = emit_strength
    return m


M_WOOD = pbr("ash_grey_wood", "planks_brown_10", tint=(0.72, 0.70, 0.68), sat=0.35)
M_OAK = pbr("old_oak", "old_wood_floor", tint=(0.62, 0.52, 0.44))
M_CLAY = pbr("fired_clay", "clay_plaster", tint=(0.46, 0.33, 0.27), sat=0.8)
M_STONE = pbr("collar_stone", "red_sandstone_wall", tint=(0.55, 0.52, 0.5), sat=0.4)
M_IRON = pbr("black_iron", "metal_plate_02", tint=(0.2, 0.18, 0.17), sat=0.3, metallic=0.75)
M_BELL = flat("bell_metal", (0.55, 0.33, 0.18), 0.32, 1.0, (1.0, 0.42, 0.12), 0.6)
M_BRASS = flat("brass", (0.72, 0.52, 0.25), 0.35, 1.0)
M_LENS = flat("lamp_lens", (0.9, 0.85, 0.7), 0.05, 0.0, (1.0, 0.8, 0.5), 2.0)
M_PAPER = pbr("old_paper", "rough_linen", tint=(0.92, 0.84, 0.66), sat=0.25)
M_LEATHER = flat("oxblood_leather", (0.16, 0.05, 0.04), 0.55)
M_VELVET = pbr("black_velvet", "rough_linen", tint=(0.07, 0.05, 0.06), sat=0.3)
M_RED_VELVET = pbr("red_velvet", "rough_linen", tint=(0.32, 0.05, 0.05), sat=1.0)
M_COAT = pbr("black_wool", "rough_linen", tint=(0.085, 0.08, 0.09), sat=0.2)
M_COLLAR = flat("clerical_white", (0.86, 0.84, 0.78), 0.6)
M_FELT = pbr("miner_felt", "rough_linen", tint=(0.2, 0.17, 0.14), sat=0.4)
M_INK = flat("ink", (0.04, 0.03, 0.03), 0.7)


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


def box_uv(bm, scale=1.0):
    uvl = bm.loops.layers.uv.verify()
    for f in bm.faces:
        n = f.normal
        for lp in f.loops:
            c = lp.vert.co
            if abs(n.x) > 0.6:
                lp[uvl].uv = (c.y * scale, c.z * scale)
            elif abs(n.y) > 0.6:
                lp[uvl].uv = (c.x * scale, c.z * scale)
            else:
                lp[uvl].uv = (c.x * scale, c.y * scale)


def block(name, size, at=(0, 0, 0), mat=M_WOOD, bevel=0.01, rot=(0, 0, 0), warp=0.0, seed=0, uv=1.0, cuts=0):
    """A bevelled block (the bevel catches light the way real edges do)."""
    bm = bmesh.new()
    bmesh.ops.create_cube(bm, size=1.0)
    bmesh.ops.scale(bm, vec=size, verts=bm.verts)
    if cuts:
        bmesh.ops.subdivide_edges(bm, edges=bm.edges[:], cuts=cuts, use_grid_fill=True)
    if bevel > 0:
        bmesh.ops.bevel(bm, geom=[e for e in bm.edges if e.is_manifold and e.calc_face_angle(0) > 1.0], offset=bevel, segments=2, affect="EDGES")
    if warp:
        for v in bm.verts:
            v.co += Vector((noise.noise(v.co * 3 + Vector((seed, 0, 0))), noise.noise(v.co * 3 + Vector((0, seed, 0))), 0)) * warp
    box_uv(bm, uv)
    o = new_obj(name, bm, mat)
    o.location = at
    o.rotation_euler = [math.radians(a) for a in rot]
    return o


def lathe(name, profile, mat, seg=32, at=(0, 0, 0), arc=2 * math.pi, closed=False):
    """Revolve (radius, z) points about Z."""
    bm = bmesh.new()
    uvl = bm.loops.layers.uv.new("UVMap")
    rings = []
    n = seg if arc >= 2 * math.pi - 1e-4 else seg + 1
    for r, z in profile:
        ring = []
        for i in range(n):
            a = arc * i / seg
            ring.append(bm.verts.new((math.cos(a) * r, math.sin(a) * r, z)))
        rings.append(ring)
    full = n == seg
    for j in range(len(rings) - 1):
        for i in range(seg if full else n - 1):
            i2 = (i + 1) % n
            f = bm.faces.new((rings[j][i], rings[j][i2], rings[j + 1][i2], rings[j + 1][i]))
            for lp, (jj, ii) in zip(f.loops, [(j, i), (j, i + 1), (j + 1, i + 1), (j + 1, i)]):
                lp[uvl].uv = (ii / seg * 2.0, jj / len(rings))
    if closed and full:
        bm.faces.new(list(reversed(rings[0])))
        bm.faces.new(rings[-1])
    bmesh.ops.recalc_face_normals(bm, faces=bm.faces[:])
    o = new_obj(name, bm, mat)
    o.location = at
    return o


def rod(name, a, b, r, mat, seg=12):
    a, b = Vector(a), Vector(b)
    bm = bmesh.new()
    d = b - a
    g = bmesh.ops.create_cone(bm, cap_ends=True, segments=seg, radius1=r, radius2=r, depth=d.length)
    q = d.normalized().to_track_quat("Z", "Y")
    bmesh.ops.transform(bm, matrix=Matrix.Translation((a + b) / 2) @ q.to_matrix().to_4x4(), verts=g["verts"])
    box_uv(bm, 4.0)
    return new_obj(name, bm, mat)


def group(name, objs):
    root = bpy.data.objects.new(name, None)
    bpy.context.scene.collection.objects.link(root)
    for o in objs:
        o.parent = root
    return root


def apply_mods(o):
    bpy.context.view_layer.objects.active = o
    for m in list(o.modifiers):
        try:
            bpy.ops.object.modifier_apply(modifier=m.name)
        except Exception as e:
            print("modifier apply failed", o.name, m.name, e)


# ---------------------------------------------------------------- props
def town_sign():
    parts = []
    for i, x in enumerate((-0.86, 0.86)):
        parts.append(block("SignPost%d" % i, (0.11, 0.11, 1.8), (x, 0, 0.9), M_WOOD, 0.012, (0, 2.0 * (1 if x > 0 else -1), 0), 0.006, i, 0.7, cuts=3))
    for k, z in enumerate((1.14, 1.35, 1.56)):
        parts.append(block("SignPlank%d" % k, (2.0, 0.045, 0.2), (0, -0.07, z), M_WOOD, 0.008, (0, -3.0 + k * 0.7, 0), 0.004, 10 + k, 0.8, cuts=4))
    for x in (-0.86, 0.86):
        for z in (1.2, 1.5):
            parts.append(rod("Nail", (x, -0.1, z), (x, -0.08, z), 0.008, M_IRON, 6))
    return group("town_sign", parts)


def bell_mould():
    prof = [(1.05, 0.0), (1.02, 0.12), (0.92, 0.35), (0.78, 0.7), (0.66, 1.05), (0.6, 1.35), (0.52, 1.55), (0.3, 1.68), (0.02, 1.72)]
    inner = [(r - 0.12, z) for r, z in prof[:-1]]
    halves = []
    for k, (a0, off) in enumerate([(0.0, Vector((0.09, 0.05, 0))), (math.pi, Vector((-0.1, -0.06, 0)))]):
        outer = lathe("MouldOuter%d" % k, prof, M_CLAY, 28, arc=math.pi - 0.08)
        inn = lathe("MouldInner%d" % k, list(reversed(inner)), flat("mould_inside", (0.08, 0.05, 0.04), 0.95, 0.0, (0.9, 0.3, 0.08), 0.35), 28, arc=math.pi - 0.08)
        for o in (outer, inn):
            o.rotation_euler = (0, 0, a0 + 0.04)
            o.location = off
            o.modifiers.new("solid", "SOLIDIFY").thickness = 0.04
            apply_mods(o)
        halves += [outer, inn]
    rnd = random.Random(3)
    for i in range(9):
        a = rnd.uniform(0, math.tau)
        d = rnd.uniform(1.1, 1.8)
        halves.append(block("MouldShard%d" % i, (rnd.uniform(0.08, 0.22), rnd.uniform(0.06, 0.16), rnd.uniform(0.03, 0.07)),
                            (math.cos(a) * d, math.sin(a) * d, 0.02), M_CLAY, 0.01, (rnd.uniform(-20, 20), rnd.uniform(-20, 20), rnd.uniform(0, 180)), 0.01, i))
    return group("bell_mould", halves)


def lectern():
    parts = [lathe("LecternPost", [(0.07, 0.08), (0.06, 0.2), (0.075, 0.24), (0.05, 0.3), (0.045, 0.9), (0.06, 0.94), (0.05, 1.0), (0.0, 1.0)], M_OAK, 16)]
    for i, a in enumerate((0, 90)):
        parts.append(block("LecternFoot%d" % i, (0.62, 0.08, 0.07), (0, 0, 0.04), M_OAK, 0.012, (0, 0, a)))
    parts.append(block("LecternDesk", (0.56, 0.42, 0.035), (0, 0, 1.06), M_OAK, 0.01, (-22, 0, 0)))
    parts.append(block("LecternLip", (0.56, 0.03, 0.05), (0, -0.2, 1.0), M_OAK, 0.008, (-22, 0, 0)))
    return group("lectern", parts)


def open_book(name="open_book", w=0.15, d=0.22):
    parts = []
    for side in (-1, 1):
        bm = bmesh.new()
        nx, ny = 8, 4
        verts = []
        for j in range(ny + 1):
            row = []
            for i in range(nx + 1):
                u = i / nx
                x = side * u * w
                z = 0.022 + math.sin(u * math.pi * 0.9) * 0.012 - u * u * 0.004
                row.append(bm.verts.new((x, (j / ny - 0.5) * d, z)))
            verts.append(row)
        for j in range(ny):
            for i in range(nx):
                q = (verts[j][i], verts[j][i + 1], verts[j + 1][i + 1], verts[j + 1][i])
                bm.faces.new(q if side > 0 else tuple(reversed(q)))
        bmesh.ops.solidify(bm, geom=bm.faces[:], thickness=-0.016)
        box_uv(bm, 3.0)
        parts.append(new_obj("Pages%d" % side, bm, M_PAPER))
        parts.append(block("Cover%d" % side, (w + 0.012, d + 0.014, 0.006), (side * (w / 2 + 0.004), 0, 0.004), M_LEATHER, 0.002, (0, -side * 2.0, 0)))
        for k in range(5):
            parts.append(block("Line", (w * 0.7, 0.002, 0.0004), (side * w * 0.5, -d * 0.35 + k * 0.03, 0.04 + 0.002), M_INK, 0.0))
    parts.append(block("Ribbon", (0.008, 0.18, 0.002), (0.004, 0.04, 0.035), M_RED_VELVET, 0.0))
    return group(name, parts)


def fork_case():
    parts = [block("CaseBench", (0.8, 0.5, 0.66), (0, 0, 0.33), M_OAK, 0.015, warp=0.004, cuts=2)]
    parts.append(block("CaseBody", (0.72, 0.2, 0.09), (0, 0, 0.705), M_VELVET, 0.012))
    parts.append(block("CaseLining", (0.68, 0.16, 0.012), (0, 0, 0.75), M_RED_VELVET, 0.004))
    # The hollow where the fork lay: a dark recess in the lining.
    parts.append(block("ForkHollowStem", (0.2, 0.026, 0.006), (-0.2, 0, 0.756), M_INK, 0.002))
    parts.append(block("ForkHollowTine0", (0.36, 0.018, 0.006), (0.1, 0.028, 0.756), M_INK, 0.002))
    parts.append(block("ForkHollowTine1", (0.36, 0.018, 0.006), (0.1, -0.028, 0.756), M_INK, 0.002))
    parts.append(block("CaseLid", (0.72, 0.2, 0.04), (0, 0.17, 0.83), M_VELVET, 0.012, (-72, 0, 0)))
    parts.append(block("CaseLidLining", (0.68, 0.16, 0.008), (0, 0.15, 0.83), M_RED_VELVET, 0.003, (-72, 0, 0)))
    for x in (-0.3, 0.3):
        parts.append(block("Hinge", (0.05, 0.02, 0.02), (x, 0.1, 0.75), M_BRASS, 0.004))
    parts.append(block("Clasp", (0.04, 0.012, 0.03), (0, -0.105, 0.72), M_BRASS, 0.004))
    return group("fork_case", parts)


def tuning_fork():
    parts = [lathe("ForkStem", [(0.0, -0.18), (0.018, -0.175), (0.014, -0.16), (0.012, -0.02), (0.016, 0.0), (0.0, 0.01)], M_BELL, 14, closed=True)]
    # The yoke: a U bent from a round bar, then two long tines.
    pts = []
    for i in range(13):
        a = math.pi * i / 12
        pts.append(Vector((math.cos(a) * 0.032, 0, 0.04 - math.sin(a) * 0.032)))
    for a, b in zip(pts[:-1], pts[1:]):
        parts.append(rod("Yoke", a, b, 0.011, M_BELL, 10))
    for x in (-0.032, 0.032):
        parts.append(rod("Tine", (x, 0, 0.04), (x, 0, 0.36), 0.0105, M_BELL, 10))
    return group("tuning_fork", parts)


def hanging_coat():
    """A coat cut as a body tube with two sleeves, pinned at the shoulders and dropped on a
    nail with Blender's cloth solver."""
    bm = bmesh.new()
    rings_body, seg = 14, 20
    body = []
    for j in range(rings_body + 1):
        t = j / rings_body
        z = 1.66 - t * 1.02
        rx = 0.2 + 0.09 * t
        ry = 0.09 + 0.05 * t
        ring = [bm.verts.new((math.cos(2 * math.pi * i / seg) * rx, math.sin(2 * math.pi * i / seg) * ry, z)) for i in range(seg)]
        body.append(ring)
    for j in range(rings_body):
        for i in range(seg):
            i2 = (i + 1) % seg
            bm.faces.new((body[j][i], body[j][i2], body[j + 1][i2], body[j + 1][i]))
    top = bm.faces.new(list(reversed(body[0])))
    for side in (-1, 1):
        sl = []
        for j in range(10):
            t = j / 9
            cx = side * (0.24 + 0.02 * t)
            z = 1.6 - t * 0.66
            r = 0.06 + 0.012 * t
            sl.append([bm.verts.new((cx + math.cos(2 * math.pi * i / 10) * r, math.sin(2 * math.pi * i / 10) * r, z)) for i in range(10)])
        for j in range(9):
            for i in range(10):
                i2 = (i + 1) % 10
                bm.faces.new((sl[j][i], sl[j][i2], sl[j + 1][i2], sl[j + 1][i]))
        bm.faces.new(list(reversed(sl[0])))
    bmesh.ops.recalc_face_normals(bm, faces=bm.faces[:])
    bmesh.ops.subdivide_edges(bm, edges=bm.edges[:], cuts=1, use_grid_fill=True)
    box_uv(bm, 2.0)
    o = new_obj("CoatCloth", bm, M_COAT)
    pin = o.vertex_groups.new(name="pin")
    pin.add([v.index for v in o.data.vertices if v.co.z > 1.58], 1.0, "REPLACE")
    cl = o.modifiers.new("cloth", "CLOTH")
    cl.settings.vertex_group_mass = "pin"
    cl.settings.quality = 6
    cl.settings.mass = 0.4
    cl.settings.tension_stiffness = 18
    cl.settings.compression_stiffness = 18
    cl.settings.bending_stiffness = 2.0
    cl.collision_settings.use_self_collision = False
    sc = bpy.context.scene
    sc.frame_start = 1
    sc.frame_end = 50
    cl.point_cache.frame_end = 50
    try:
        for f in range(1, 46):
            sc.frame_set(f)
        bpy.context.view_layer.objects.active = o
        o.select_set(True)
        bpy.ops.object.modifier_apply(modifier="cloth")
        print("coat cloth applied")
    except Exception as e:
        print("cloth failed, keeping rest pose", e)
        o.modifiers.clear()
    sm = o.modifiers.new("solid", "SOLIDIFY"); sm.thickness = 0.012
    o.modifiers.new("smooth", "SUBSURF").levels = 1
    apply_mods(o)
    parts = [o]
    parts.append(block("ClericalCollar", (0.09, 0.03, 0.045), (0, -0.095, 1.66), M_COLLAR, 0.008))
    parts.append(rod("Nail", (0, 0.05, 1.72), (0, -0.04, 1.73), 0.007, M_IRON, 6))
    return group("hanging_coat", parts)


def crypt_collar():
    """Sloped Bilco-style stone cellar bulkhead with 6 solid coursed stone stairs stepping down
    into a pitch-black recessed north cellar throat (Blender +Y = Godot -Z)."""
    rnd = random.Random(11)
    parts = []
    # Back wall (Blender +Y = Godot -Z, against the chapel foundation), height 0.92 m.
    for course in range(4):
        z0 = course * 0.22
        x = -1.35
        while x < 1.32:
            ln = min(rnd.uniform(0.36, 0.60), 1.35 - x)
            parts.append(block("BackStone", (ln - 0.012, 0.32, 0.21),
                               (x + ln * 0.5, 1.40, z0 + 0.105), M_STONE, 0.024, warp=0.012, seed=rnd.randint(0, 999), uv=1.3, cuts=1))
            x += ln
    parts.append(block("BackCap", (2.86, 0.42, 0.08), (0.0, 1.40, 0.92), M_STONE, 0.02, warp=0.01, seed=1, uv=1.0, cuts=3))
    # Sloping east/west cheek walls from h=0.92 m at y=+1.30 down to h=0.24 m at y=-1.25.
    slope_dy = 2.55
    slope_dh = 0.92 - 0.24
    slope_deg = math.degrees(math.atan2(slope_dh, slope_dy))
    slope_len = math.hypot(slope_dy, slope_dh) + 0.18
    for sx in (-1.20, 1.20):
        for seg in range(5):
            y = -1.25 + seg * 0.51
            t = (seg + 0.5) / 5.0
            h = 0.24 + t * slope_dh
            parts.append(block("Cheek", (0.32, 0.50, h), (sx, y + 0.255, h * 0.5), M_STONE, 0.024, warp=0.012, seed=rnd.randint(0, 999), uv=1.3, cuts=1))
        cap = block("SideCap", (0.40, slope_len, 0.08), (sx, 0.025, 0.58), M_STONE, 0.018, rot=(slope_deg, 0, 0), uv=1.0, cuts=2)
        parts.append(cap)
    # Low stone threshold sill at the open south entry (Godot +Z).
    parts.append(block("Threshold", (2.76, 0.34, 0.14), (0.0, -1.34, 0.06), M_STONE, 0.02, warp=0.01, seed=7, uv=1.2, cuts=2))
    # Recessed pitch-black cellar interior walls & north throat void (no glowing floor disc).
    m_void = flat("crypt_throat_void", (0.008, 0.007, 0.008), 1.0)
    parts.append(block("ThroatBack", (2.10, 0.06, 0.88), (0.0, 1.20, 0.44), m_void, 0.0))
    for sx in (-1.03, 1.03):
        parts.append(block("WellLiner", (0.04, 2.38, 0.46), (sx, 0.02, 0.23), m_void, 0.0))
    # 6 solid full-height coursed stone stairs descending from south entry (y=-1.04) toward north throat.
    for k in range(6):
        sy = -1.04 + k * 0.36
        sh = max(0.06, 0.22 - k * 0.032)
        parts.append(block("SolidStep%d" % k, (2.06, 0.38, sh), (0.0, sy, sh * 0.5),
                           M_STONE, 0.018, warp=0.008, seed=20 + k, uv=1.2, cuts=2))
        if k > 0:
            # Shadowed mortar lip line beneath each riser for crisp depth reading.
            parts.append(block("RiserLine%d" % k, (2.04, 0.04, 0.03), (0.0, sy - 0.18, sh - 0.015), m_void, 0.0))
    # Iron sill plate & anchor bolts on the cheeks.
    for sx in (-1.06, 1.06):
        for y in (-0.9, 0.0, 0.9):
            z_top = 0.24 + ((y + 1.25) / slope_dy) * slope_dh
            parts.append(block("HingePlate", (0.08, 0.16, 0.018), (sx, y, z_top + 0.02), M_IRON, 0.003))
    return group("crypt_collar", parts)


def crypt_door():
    """One iron-bound oak door leaf, 1.1 x 2.6, hinge edge on the origin, leaf running to -X."""
    rnd = random.Random(5)
    parts = []
    n = 4
    w = 1.1 / n
    for k in range(n):
        parts.append(block("Plank%d" % k, (w - 0.008, 2.6, 0.075), (-w / 2 - k * w, 0, 0), M_OAK, 0.01,
                           (rnd.uniform(-0.4, 0.4), 0, 0), 0.004, k, 0.8, cuts=3))
    for y in (-0.9, 0.0, 0.9):
        parts.append(block("Band", (1.12, 0.09, 0.012), (-0.55, y, 0.045), M_IRON, 0.003))
        for k in range(n):
            parts.append(lathe("Rivet", [(0.0, 0.0), (0.014, 0.0), (0.01, 0.01), (0.0, 0.013)], M_IRON, 8, at=(-w / 2 - k * w, y, 0.05)))
        parts.append(lathe("Knuckle", [(0.0, -0.05), (0.022, -0.05), (0.022, 0.05), (0.0, 0.05)], M_IRON, 10, at=(0.0, y, 0.0)))
        parts[-1].rotation_euler = (math.radians(90), 0, 0)
    ring = [Vector((-0.95 + math.cos(a) * 0.07, 0.0 + math.sin(a) * 0.07, 0.07)) for a in [i * math.tau / 16 for i in range(17)]]
    for a, b in zip(ring[:-1], ring[1:]):
        parts.append(rod("Ring", a, b, 0.011, M_IRON, 8))
    return group("crypt_door", parts)


def crypt_step():
    return group("crypt_step", [block("Step", (2.0, 0.4, 0.12), (0, 0, 0), M_STONE, 0.02, warp=0.012, seed=3, uv=1.2, cuts=2)])


def miner_hat():
    parts = [lathe("HatCrown", [(0.0, 0.13), (0.06, 0.128), (0.095, 0.11), (0.108, 0.06), (0.112, 0.0), (0.0, 0.0)], M_FELT, 24)]
    parts.append(lathe("HatBrim", [(0.112, 0.0), (0.19, -0.012), (0.2, -0.02), (0.195, -0.026), (0.11, -0.014)], M_FELT, 28, closed=False))
    parts.append(lathe("HatBand", [(0.113, 0.0), (0.114, 0.025), (0.0, 0.025)], M_LEATHER, 24))
    lamp = [lathe("LampBody", [(0.0, 0.0), (0.022, 0.0), (0.026, 0.05), (0.02, 0.07), (0.0, 0.07)], M_BRASS, 14, closed=True)]
    lamp.append(lathe("LampReflector", [(0.02, 0.0), (0.046, 0.026), (0.048, 0.03), (0.0, 0.03)], M_BRASS, 18))
    lamp.append(lathe("LampLens", [(0.0, 0.0), (0.04, 0.0), (0.0, 0.004)], M_LENS, 16))
    lamp[1].location = (0, 0, 0.06)
    lamp[2].location = (0, 0, 0.087)
    lg = group("Lamp", lamp)
    lg.rotation_euler = (math.radians(90), 0, 0)
    lg.location = (0, -0.11, 0.05)
    parts.append(lg)
    return group("miner_hat", parts)


def choir_roll():
    bm = bmesh.new()
    nx, ny = 10, 6
    verts = []
    for j in range(ny + 1):
        row = []
        for i in range(nx + 1):
            u = i / nx
            y = (u - 0.5) * 0.56
            z = 0.004 + (max(0.0, u - 0.82) ** 2) * 2.2
            if u > 0.82:
                y = 0.18 + math.sin((u - 0.82) / 0.18 * 2.4) * 0.05
            row.append(bm.verts.new(((j / ny - 0.5) * 0.4, y, z)))
        verts.append(row)
    for j in range(ny):
        for i in range(nx):
            bm.faces.new((verts[j][i], verts[j][i + 1], verts[j + 1][i + 1], verts[j + 1][i]))
    bmesh.ops.solidify(bm, geom=bm.faces[:], thickness=0.002)
    box_uv(bm, 2.0)
    parts = [new_obj("RollSheet", bm, M_PAPER)]
    for k in range(12):
        parts.append(block("Name%d" % k, (0.14 + (k * 37 % 9) * 0.012, 0.004, 0.0005), (-0.04, -0.24 + k * 0.032, 0.008), M_INK, 0.0))
    parts.append(rod("RollRod", (-0.22, -0.27, 0.012), (0.22, -0.27, 0.012), 0.011, M_OAK, 10))
    return group("choir_roll", parts)


M_WAX = flat("church_wax", (0.62, 0.54, 0.40), 0.5)
M_WICK = flat("burnt_wick", (0.03, 0.025, 0.02), 0.9)


def candle_cluster():
    """Five church candles of different heights on a pool of spilt wax, with drips running
    down from each lip. Empties Flame0..Flame4 mark where each flame sits."""
    rnd = random.Random(7)
    parts = []
    pool = lathe("WaxPool", [(0.0, 0.006), (0.2, 0.005), (0.26, 0.002), (0.27, 0.0)], M_WAX, 28)
    for v in pool.data.vertices:
        v.co.x *= 1.0 + noise.noise(v.co * 6) * 0.15
        v.co.y *= 1.0 + noise.noise(v.co * 6 + Vector((3, 0, 0))) * 0.15
    parts.append(pool)
    spots = [(-0.1, 0.05), (0.09, 0.07), (0.0, -0.08), (-0.15, -0.09), (0.15, -0.05)]
    for k, (x, y) in enumerate(spots):
        h = rnd.uniform(0.16, 0.42)
        r = rnd.uniform(0.024, 0.034)
        prof = [(0.0, 0.0), (r * 1.25, 0.0), (r * 1.08, 0.015)]
        for j in range(1, 7):
            prof.append((r * (1.0 + rnd.uniform(-0.03, 0.05)), h * j / 7))
        prof += [(r * 1.04, h - 0.004), (r * 0.82, h + 0.006), (r * 0.5, h - 0.008), (0.0, h - 0.01)]
        c = lathe("Candle%d" % k, prof, M_WAX, 16, at=(x, y, 0))
        parts.append(c)
        for d in range(rnd.randint(2, 4)):
            a = rnd.uniform(0, math.tau)
            ln = rnd.uniform(0.04, h * 0.6)
            dr = rnd.uniform(0.005, 0.009)
            parts.append(lathe("Drip", [(0.0, -ln), (dr * 0.8, -ln + dr), (dr, -ln * 0.3), (dr * 1.2, 0.0), (0.0, 0.004)], M_WAX, 8,
                               at=(x + math.cos(a) * r * 1.02, y + math.sin(a) * r * 1.02, h - 0.004)))
        parts.append(rod("Wick", (x, y, h - 0.01), (x + 0.002, y, h + 0.012), 0.0018, M_WICK, 5))
        e = bpy.data.objects.new("Flame%d" % k, None)
        bpy.context.scene.collection.objects.link(e)
        e.location = (x, y, h + 0.03)
        parts.append(e)
    return group("candle_cluster", parts)


M_RUST = pbr("rust_iron", "corrugated_iron_02", tint=(0.42, 0.3, 0.24), sat=0.7, metallic=0.6)


def lift_cage():
    """The mine's iron lift cage: riveted angle-iron frame, flat-bar sides, a front of round
    bars, a plate roof, and the winch beam and rope drum above. Centre at origin, Godot +Z front
    (bars at Godot z=+1.8, i.e. Blender y=-1.8)."""
    parts = []
    for x in (-1.45, 1.45):
        for y in (-1.8, 1.8):
            parts.append(block("Corner", (0.12, 0.12, 4.0), (x, y, 2.0), M_RUST, 0.006))
            parts.append(block("CornerFlange", (0.02, 0.16, 4.0), (x + (0.07 if x > 0 else -0.07), y, 2.0), M_RUST, 0.004))
        for z in (0.12, 1.4, 2.7, 3.9):
            parts.append(block("SideRail", (0.06, 3.6, 0.1), (x, 0, z), M_RUST, 0.006))
            for y in (-1.2, -0.4, 0.4, 1.2):
                parts.append(lathe("Rivet", [(0.0, 0.0), (0.02, 0.0), (0.015, 0.012), (0.0, 0.016)], M_IRON, 8, at=(x + (0.035 if x > 0 else -0.035), y, z)))
                parts[-1].rotation_euler = (0, math.radians(90 if x > 0 else -90), 0)
        for y in (-1.2, -0.6, 0.0, 0.6, 1.2):
            parts.append(block("SideBar", (0.035, 0.07, 3.8), (x, y, 1.95), M_RUST, 0.004))
    for x in (-1.1, -0.75, -0.4, 0.0, 0.4, 0.75, 1.1):
        parts.append(rod("FrontBar", (x, -1.8, 0.1), (x, -1.8, 3.9), 0.025, M_RUST, 10))
    for z in (0.12, 3.9):
        parts.append(block("FrontRail", (3.0, 0.08, 0.1), (0, -1.8, z), M_RUST, 0.006))
        parts.append(block("BackRail", (3.0, 0.08, 0.1), (0, 1.8, z), M_RUST, 0.006))
    parts.append(block("Roof", (3.05, 3.75, 0.06), (0, 0, 4.03), M_RUST, 0.01, cuts=4, warp=0.006))
    parts.append(block("Floor", (2.9, 3.55, 0.06), (0, 0, 0.03), M_OAK, 0.01, cuts=3))
    for x in (-1.0, 1.0):
        parts.append(rod("Chain", (x * 0.8, 0, 4.05), (0, 0, 5.9), 0.02, M_IRON, 8))
    parts.append(block("WinchBeam", (5.0, 0.35, 0.3), (0, 0, 6.2), M_OAK, 0.02, warp=0.01, cuts=4))
    drum = lathe("Drum", [(0.0, -2.3), (0.46, -2.3), (0.46, -2.2), (0.38, -2.18), (0.38, 2.18), (0.46, 2.2), (0.46, 2.3), (0.0, 2.3)], M_OAK, 24)
    drum.rotation_euler = (0, math.radians(90), 0)
    drum.location = (0, 0.4, 6.25)
    parts.append(drum)
    for i in range(14):
        parts.append(lathe("RopeTurn", [(0.39, -0.03), (0.42, 0.0), (0.39, 0.03)], flat("hemp", (0.36, 0.29, 0.2), 0.9), 18, at=(-1.4 + i * 0.07, 0.4, 6.25)))
        parts[-1].rotation_euler = (0, math.radians(90), 0)
    return group("lift_cage", parts)


def cage_lever():
    parts = [block("LeverQuadrant", (0.06, 0.4, 0.3), (0, 0, -0.6), M_RUST, 0.01)]
    parts.append(rod("LeverArm", (0, 0, -0.65), (0, 0, 0.7), 0.03, M_RUST, 10))
    parts.append(lathe("LeverKnob", [(0.0, 0.0), (0.05, 0.02), (0.05, 0.12), (0.0, 0.14)], M_OAK, 12, at=(0, 0, 0.7)))
    return group("cage_lever", parts)


def workbench():
    """Wren's bench: a two-plank oak top on squared legs with a stretcher, a vise at one end."""
    parts = []
    for k in range(3):
        parts.append(block("Top%d" % k, (2.4, 0.3, 0.08), (0, -0.3 + k * 0.3, 0.72), M_OAK, 0.012, (random.uniform(-0.3, 0.3), 0, 0), 0.003, k, 0.7, cuts=4))
    for x in (-1.05, 1.05):
        for y in (-0.36, 0.36):
            parts.append(block("Leg", (0.09, 0.09, 0.68), (x, y, 0.34), M_OAK, 0.01, warp=0.003, seed=int(x * 10 + y * 10)))
        parts.append(block("EndRail", (0.06, 0.72, 0.08), (x, 0, 0.18), M_OAK, 0.008))
    parts.append(block("Stretcher", (2.1, 0.06, 0.08), (0, 0, 0.18), M_OAK, 0.008))
    parts.append(block("ViseJaw", (0.08, 0.32, 0.14), (1.24, 0, 0.66), M_OAK, 0.01))
    parts.append(rod("ViseScrew", (1.18, 0, 0.64), (1.4, 0, 0.64), 0.018, M_IRON, 10))
    parts.append(rod("ViseHandle", (1.4, -0.16, 0.64), (1.4, 0.16, 0.64), 0.012, M_IRON, 8))
    return group("workbench", parts)


def stair_step():
    return group("stair_step", [block("Step", (3.2, 0.56, 0.22), (0, 0, 0), M_STONE, 0.022, warp=0.012, seed=8, uv=1.1, cuts=3)])


def stair_arch():
    """Curved stone barrel-vault arch ring spanning X=-1.9..+1.9, height 4.1 m, depth 2.6 m along Y."""
    parts = []
    segs = 11
    rad = 1.92
    for i in range(segs):
        a = math.pi * float(i + 0.5) / float(segs)
        x = math.cos(a) * rad
        z = math.sin(a) * rad
        deg = math.degrees(a) - 90.0
        parts.append(block("Voussoir", (0.64, 2.7, 0.42), (x, 0.0, z), M_STONE, 0.025, rot=(0.0, deg, 0.0), warp=0.012, seed=i + 40, uv=1.0, cuts=2))
    # Side masonry piers under the springline.
    for sx in (-1.92, 1.92):
        parts.append(block("Pier", (0.56, 2.7, 2.4), (sx, 0.0, -1.2), M_STONE, 0.025, warp=0.015, seed=int((sx + 3) * 10), uv=0.9, cuts=2))
    bpy.ops.object.select_all(action="DESELECT")
    for o in parts:
        o.select_set(True)
    bpy.context.view_layer.objects.active = parts[0]
    bpy.ops.object.join()
    w = bpy.context.view_layer.objects.active
    w.name = "StairArch"
    return group("stair_arch", [w])


def stair_wall():
    """A 21 m run of coursed rough stone, 13 m tall and 0.6 thick, for the crypt stair."""
    rnd = random.Random(21)
    bm_parts = []
    z = 0.0
    while z < 13.0:
        ch = rnd.uniform(0.32, 0.48)
        y = -10.5 + rnd.uniform(0, 0.4)
        while y < 10.5:
            ln = min(rnd.uniform(0.5, 1.1), 10.5 - y)
            bm_parts.append(block("WallStone", (0.6 + rnd.uniform(-0.04, 0.06), ln - 0.02, ch - 0.02), (rnd.uniform(-0.02, 0.02), y + ln / 2, z + ch / 2 - 6.5),
                                  M_STONE, 0.04, warp=0.02, seed=rnd.randint(0, 9999), uv=0.9))
            y += ln
        z += ch
    # Join into one mesh so the wall is one draw.
    bpy.ops.object.select_all(action="DESELECT")
    for o in bm_parts:
        o.select_set(True)
    bpy.context.view_layer.objects.active = bm_parts[0]
    bpy.ops.object.join()
    w = bpy.context.view_layer.objects.active
    w.name = "StairWall"
    return group("stair_wall", [w])


def oak_beam():
    return group("oak_beam", [block("Beam", (2.5, 0.24, 0.24), (0, 0, 0), M_OAK, 0.02, warp=0.008, seed=4, uv=0.8, cuts=5)])


roots = [lift_cage(), cage_lever(), workbench(), stair_step(), stair_arch(), stair_wall(), oak_beam(), candle_cluster(), town_sign(), bell_mould(), lectern(), open_book(), fork_case(), tuning_fork(), hanging_coat(), crypt_collar(), crypt_door(), crypt_step(), miner_hat(), choir_roll()]
for i, r in enumerate(roots):
    r.location.x = 0   # each prop sits at its own origin; Godot picks them by name
bpy.ops.export_scene.gltf(filepath=os.path.join(OUT, "cinder_props.glb"), export_format="GLB",
                          export_apply=True, export_yup=True, export_image_format="JPEG")
print("EXPORTED", len(roots))
