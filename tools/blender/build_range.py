"""Wren's shooting range, built headless in Blender:

  blender -b --factory-startup -P tools/blender/build_range.py -- <project_dir> [preview.png]

Writes assets/models/frontier/range.glb, one root empty per prop, front toward Godot +Z.
  plate_husk    boiler-plate cut to a man's outline; child `Plate` hinges back at the foot
  plate_runner  the same on a trolley that runs on a rail; child `Plate`
  gong          a round of saw-steel on two chains from an A-frame; child `Swing` hangs from the bar
  bottle_rail   a split rail on forked posts, 4 m, top at z 1.02
  bottle        an empty, origin at its foot
  shard_a..c    what is left of one
  stall         the firing line: a plank counter on barrels, with a roof on four posts
  slate         a schoolroom slate on an easel, face to Godot +Z, writing area 0.86 x 0.62 at z 1.28
  butt          four metres of stacked sleepers with earth heaped behind
  runner_rail   five metres of light rail on ties
"""
import os, sys, math, random

argv = sys.argv[sys.argv.index("--") + 1:]
HERE = os.path.dirname(os.path.abspath(__file__))
src = open(os.path.join(HERE, "build_cinder_props.py"), encoding="utf-8").read()
exec(src[:src.index("# ---------------------------------------------------------------- props")])
rnd = random.Random(1887)

M_PLATE = pbr("boiler_plate", "metal_plate_02", tint=(0.62, 0.50, 0.42), sat=0.8, metallic=0.55)
M_WHITE = pbr("limewash", "distressed_painted_planks", tint=(0.92, 0.89, 0.82), sat=0.2)
M_RED = pbr("barn_red", "distressed_painted_planks", tint=(0.55, 0.13, 0.09), sat=0.6)
M_RAW = pbr("raw_pine", "raw_plank_wall", tint=(0.72, 0.60, 0.47), sat=0.8)
M_TIE = pbr("old_sleeper", "old_wood_floor", tint=(0.55, 0.47, 0.40), sat=0.7)
M_EARTH = pbr("range_earth", "dry_ground_rocks", tint=(0.62, 0.50, 0.40), sat=0.9)
M_ROOF = pbr("range_roof", "corrugated_iron_02", tint=(0.85, 0.74, 0.66), sat=1.0, metallic=0.3)
M_SLATE = pbr("slate_board", "clay_plaster", tint=(0.085, 0.095, 0.09), sat=0.2)
M_GLASS = flat("bottle_glass", (0.03, 0.10, 0.045), 0.05)


def child(name, objs, at=(0, 0, 0)):
    """A named pivot inside a prop: its meshes are joined so it moves as one."""
    e = bpy.data.objects.new(name, None)
    bpy.context.scene.collection.objects.link(e)
    e.location = at
    for o in objs:
        o.parent = e
        o.matrix_parent_inverse = Matrix.Translation(-Vector(at))
    return e


def outline_plate(name, pts, thick, mat, y=0.0):
    bm = bmesh.new()
    vs = [bm.verts.new((x, y - thick / 2, z)) for x, z in pts]
    f = bm.faces.new(vs)
    r = bmesh.ops.extrude_face_region(bm, geom=[f])
    bmesh.ops.translate(bm, vec=(0, thick, 0), verts=[v for v in r["geom"] if isinstance(v, bmesh.types.BMVert)])
    bmesh.ops.recalc_face_normals(bm, faces=bm.faces[:])
    bmesh.ops.bevel(bm, geom=[e for e in bm.edges if e.calc_face_angle(0) > 1.2], offset=0.003, segments=1, affect="EDGES")
    bmesh.ops.triangulate(bm, faces=[f for f in bm.faces if len(f.verts) > 4])
    box_uv(bm, 1.0)
    return new_obj(name, bm, mat, False)


def man():
    """Half an outline, mirrored: hat, head, sloping shoulders, coat to the knee."""
    half = [(0.17, 0.0), (0.20, 0.30), (0.24, 0.62), (0.235, 0.86), (0.255, 1.02), (0.25, 1.17), (0.20, 1.25), (0.09, 1.30), (0.075, 1.35),
            (0.10, 1.40), (0.115, 1.47), (0.112, 1.53), (0.22, 1.545), (0.225, 1.565), (0.115, 1.585), (0.105, 1.68), (0.05, 1.71)]
    return half + [(-x, z) for x, z in reversed(half)]


def splat(r, x, z, y, mat, seg=36):
    bm = bmesh.new()
    ring = []
    for i in range(seg):
        a = math.tau * i / seg
        k = r * (1.0 + 0.012 * math.sin(a * 5 + x * 9))
        ring.append(bm.verts.new((x + math.cos(a) * k, y, z + math.sin(a) * k)))
    bm.faces.new(list(reversed(ring)))
    bm.normal_update()
    if bm.faces[:][0].normal.y > 0:
        bm.faces[:][0].normal_flip()
    box_uv(bm, 1.0)
    return new_obj("Paint", bm, mat, False)


def plate_parts():
    p = [outline_plate("Man", man(), 0.012, M_WHITE)]
    p.append(splat(0.155, 0, 0.98, -0.0075, M_RED))
    p.append(splat(0.062, 0, 0.98, -0.0085, M_WHITE))
    p.append(splat(0.060, 0, 1.45, -0.0075, M_RED))
    for x in (-0.12, 0.12):
        p.append(block("Strap", (0.035, 0.016, 0.42), (x, 0.013, 0.21), M_IRON, 0.003))
        for z in (0.08, 0.32):
            p.append(lathe("Bolt", [(0.0, 0.010), (0.008, 0.009), (0.013, 0.0)], M_IRON, 10, at=(0, 0, 0)))
            p[-1].rotation_euler = (math.pi / 2, 0, 0)
            p[-1].location = (x, -0.006, z)
    return p


def plate_husk():
    z = 0.16
    pl = child("PlateSwing", [_up(o, z) for o in plate_parts()], (0, 0, z))
    parts = [pl, rod("Hinge", (-0.24, 0, z), (0.24, 0, z), 0.012, M_IRON)]
    for s in (-1, 1):
        parts.append(block("Foot", (0.07, 0.72, 0.07), (s * 0.23, 0.06, 0.035), M_TIE, 0.008, seed=s, warp=0.004, cuts=2))
        parts.append(rod("Prop", (s * 0.23, 0.0, 0.05), (s * 0.23, 0, z + 0.02), 0.016, M_IRON))
        parts.append(rod("Brace", (s * 0.23, 0.30, 0.06), (s * 0.23, 0.01, z), 0.010, M_IRON))
    parts.append(block("Cross", (0.56, 0.09, 0.05), (0, 0.33, 0.085), M_TIE, 0.008))
    return group("plate_husk", parts)


def _up(o, z):
    o.location.z += z
    return o


def plate_runner():
    z = 0.24
    pl = child("PlateSwing", [_up(o, z) for o in plate_parts()], (0, 0, z))
    parts = [pl, rod("Hinge", (-0.24, 0, z), (0.24, 0, z), 0.012, M_IRON), block("Bed", (0.62, 0.30, 0.05), (0, 0.0, 0.175), M_TIE, 0.006)]
    for sx in (-1, 1):
        for sy in (-1, 1):
            w = lathe("Wheel", [(0.0, -0.016), (0.062, -0.016), (0.078, -0.016), (0.078, -0.008), (0.062, -0.006), (0.060, 0.016), (0.0, 0.016)], M_IRON, 24)
            w.rotation_euler = (math.pi / 2, 0, 0)
            w.location = (sx * 0.21, sy * 0.135, 0.128)
            parts.append(w)
        parts.append(rod("Axle", (sx * 0.21, -0.15, 0.128), (sx * 0.21, 0.15, 0.128), 0.010, M_IRON))
    return group("plate_runner", parts)


def runner_rail():
    parts = []
    for s in (-1, 1):
        parts.append(block("RailHead", (5.2, 0.030, 0.018), (0, s * 0.135, 0.056), M_IRON, 0.004))
        parts.append(block("RailWeb", (5.2, 0.010, 0.04), (0, s * 0.135, 0.03), M_IRON, 0.0))
    for i in range(9):
        parts.append(block("Tie", (0.10, 0.52, 0.06), (-2.4 + i * 0.6, rnd.uniform(-0.02, 0.02), -0.012), M_TIE, 0.008, (0, 0, rnd.uniform(-4, 4))))
    for s in (-1, 1):
        parts.append(block("Stop", (0.08, 0.36, 0.20), (s * 2.6, 0, 0.09), M_TIE, 0.01))
    return group("runner_rail", parts)


def chain(a, b, n):
    out = []
    a, b = Vector(a), Vector(b)
    for i in range(n):
        p = a.lerp(b, (i + 0.5) / n)
        l = (b - a).length / n
        bpy.ops.mesh.primitive_torus_add(major_radius=l * 0.56, minor_radius=0.0032, major_segments=12, minor_segments=6, location=p)
        o = bpy.context.object
        o.scale = (0.62, 1.0, 1.0) if i % 2 else (1.0, 0.62, 1.0)
        o.rotation_euler = (math.pi / 2, 0, 0) if i % 2 else (0, math.pi / 2, 0)
        o.scale = (0.6, 1, 1) if i % 2 else (1, 0.6, 1)
        o.data.materials.append(M_IRON)
        for f in o.data.polygons:
            f.use_smooth = True
        out.append(o)
    return out


def gong():
    top = 1.92
    disc = lathe("Disc", [(0.0, -0.007), (0.268, -0.007), (0.275, -0.003), (0.275, 0.003), (0.268, 0.007), (0.0, 0.007)], M_PLATE, 48)
    disc.rotation_euler = (math.pi / 2, 0, 0)
    disc.location = (0, 0, 1.18)
    sw = [disc, splat(0.20, 0, 1.18, -0.0085, M_WHITE, 32), splat(0.14, 0, 1.18, -0.0095, M_RED, 32), splat(0.065, 0, 1.18, -0.0105, M_WHITE, 24)]
    for s in (-1, 1):
        sw += chain((s * 0.17, 0, 1.39), (s * 0.17, 0, top - 0.04), 11)
    parts = [child("Swing", sw, (0, 0, top))]
    parts.append(rod("Bar", (-0.62, 0, top), (0.62, 0, top), 0.035, M_RAW, 14))
    for s in (-1, 1):
        for d in (-1, 1):
            parts.append(rod("Leg", (s * 0.64, d * 0.42, 0.0), (s * 0.54, -d * 0.03, top + 0.13), 0.034, M_RAW, 12))
        for k in range(5):
            parts.append(lathe("Lash", [(0.045, -0.008), (0.052, 0.0), (0.045, 0.008)], M_PAPER, 14, at=(s * 0.55, 0, top - 0.03 + k * 0.015)))
    return group("gong", parts)


def bottle_rail():
    parts = [block("Rail", (4.0, 0.17, 0.06), (0, 0, 0.99), M_RAW, 0.012, warp=0.012, seed=3, cuts=5)]
    for x in (-1.7, 0.05, 1.75):
        parts.append(rod("Post", (x, 0.02, -0.35), (x + rnd.uniform(-0.03, 0.03), 0.0, 0.97), 0.062, M_TIE, 12))
    return group("bottle_rail", parts)


def bottle():
    r = 0.038
    prof = [(0.0, 0.008), (r * 0.7, 0.002), (r * 0.95, 0.0), (r, 0.010), (r, 0.150), (r * 0.94, 0.168), (r * 0.60, 0.198), (r * 0.36, 0.218),
            (r * 0.33, 0.262), (r * 0.44, 0.265), (r * 0.44, 0.282), (r * 0.30, 0.284), (r * 0.28, 0.262)]
    lab = lathe("Label", [(r + 0.0004, 0.052), (r + 0.0010, 0.053), (r + 0.0010, 0.122), (r + 0.0004, 0.123)], M_PAPER, 24, arc=math.radians(200))
    return group("bottle", [lathe("Glass", prof, M_GLASS, 24), lab])


def shard(name, seed):
    rr = random.Random(seed)
    bm = bmesh.new()
    n = 5
    pts = [(math.cos(math.tau * i / n) * rr.uniform(0.012, 0.03), math.sin(math.tau * i / n) * rr.uniform(0.012, 0.03)) for i in range(n)]
    top = [bm.verts.new((x, y, 0.0015 - (x * x) * 9)) for x, y in pts]
    bot = [bm.verts.new((x, y, -0.0015 - (x * x) * 9)) for x, y in pts]
    bm.faces.new(top)
    bm.faces.new(list(reversed(bot)))
    for i in range(n):
        bm.faces.new((bot[i], bot[(i + 1) % n], top[(i + 1) % n], top[i]))
    bm.normal_update()
    box_uv(bm, 4)
    return group(name, [new_obj("Shard", bm, M_GLASS, False)])


def barrel(x, y):
    prof = [(0.0, 0.0), (0.235, 0.0), (0.262, 0.16), (0.288, 0.40), (0.262, 0.64), (0.235, 0.82), (0.222, 0.82), (0.222, 0.79), (0.0, 0.79)]
    out = [lathe("Barrel", prof, M_OAK, 26, at=(x, y, 0))]
    for z, r in ((0.06, 0.247), (0.23, 0.274), (0.57, 0.274), (0.76, 0.247)):
        out.append(lathe("Hoop", [(r, z - 0.022), (r + 0.007, z - 0.02), (r + 0.007, z + 0.02), (r, z + 0.022)], M_IRON, 26, at=(x, y, 0)))
    return out


def stall():
    parts = []
    for x in (-1.75, 0.0, 1.75):
        parts += barrel(x, -0.02)
    for i in range(3):
        parts.append(block("Plank", (4.5, 0.205, 0.045), (rnd.uniform(-0.03, 0.03), -0.21 + i * 0.212, 0.845), M_RAW, 0.006, warp=0.006, seed=i, cuts=4))
    h = 2.55
    for x in (-2.35, 2.35):
        for y, zz in ((-0.45, h - 0.12), (1.75, h + 0.22)):
            parts.append(block("Post", (0.115, 0.115, zz + 0.35), (x, y, (zz - 0.35) / 2), M_TIE, 0.012, warp=0.006, seed=int(x * 3 + y)))
        parts.append(block("Side", (0.09, 2.5, 0.12), (x, 0.65, h + 0.05), M_TIE, 0.01, (8.8, 0, 0)))
    for y, zz in ((-0.45, h - 0.08), (1.75, h + 0.26)):
        parts.append(block("Beam", (5.0, 0.10, 0.13), (0, y, zz), M_TIE, 0.01))
    # Corrugated roof: one real wave of iron, laid to the slope.
    bm = bmesh.new()
    uvl = bm.loops.layers.uv.new("UVMap")
    nx, ny = 260, 5
    g = [[bm.verts.new((-2.62 + 5.24 * i / nx, -0.82 + 2.95 * j / ny, 0.017 * math.sin(i * math.tau / 7.0) + h + 0.055 + (2.95 * j / ny) * 0.154)) for i in range(nx + 1)] for j in range(ny + 1)]
    for j in range(ny):
        for i in range(nx):
            f = bm.faces.new((g[j][i], g[j][i + 1], g[j + 1][i + 1], g[j + 1][i]))
            for lp in f.loops:
                lp[uvl].uv = (lp.vert.co.x * 0.4, lp.vert.co.y * 0.4)
    r = bmesh.ops.extrude_face_region(bm, geom=bm.faces[:])
    bmesh.ops.translate(bm, vec=(0, 0, 0.004), verts=[v for v in r["geom"] if isinstance(v, bmesh.types.BMVert)])
    bmesh.ops.recalc_face_normals(bm, faces=bm.faces[:])
    parts.append(new_obj("RoofIron", bm, M_ROOF))
    for i in range(3):       # ear cotton, a box of shells and a rag left on the planks
        parts.append(block("Box", (0.13, 0.075, 0.042), (-1.0 + i * 0.16, 0.12 + i * 0.03, 0.89), M_PAPER, 0.002, (0, 0, rnd.uniform(-30, 30))))
    return group("stall", parts)


def slate():
    parts = [block("Board", (0.98, 0.022, 0.72), (0, 0, 1.28), M_SLATE, 0.002, (-6, 0, 0))]
    for s in (-1, 1):
        parts.append(block("FrameV", (0.055, 0.04, 0.82), (s * 0.50, 0, 1.28), M_RAW, 0.006, (-6, 0, 0)))
        parts.append(rod("Leg", (s * 0.50, -0.10, 0.0), (s * 0.24, 0.10, 1.95), 0.022, M_RAW, 10))
    for s in (-1, 1):
        parts.append(block("FrameH", (1.06, 0.04, 0.055), (0, s * 0.040, 1.28 + s * 0.385), M_RAW, 0.006, (-6, 0, 0)))
    parts.append(rod("Back", (0, 0.72, 0.0), (0, 0.10, 1.90), 0.022, M_RAW, 10))
    parts.append(block("Ledge", (0.9, 0.09, 0.02), (0, -0.075, 0.875), M_RAW, 0.004))
    for i in range(3):
        parts.append(rod("Chalk", (-0.2 + i * 0.12, -0.09, 0.892), (-0.15 + i * 0.12, -0.075, 0.892), 0.006, M_COLLAR, 8))
    return group("slate", parts)


def butt():
    parts = []
    for row in range(8):
        off = 0.5 * (row % 2)
        for i in range(2):
            ln = 2.02
            parts.append(block("Sleeper", (ln, 0.24, 0.20), (-1.02 + i * 2.04 + rnd.uniform(-0.03, 0.03), rnd.uniform(-0.02, 0.02) + row * 0.012, 0.10 + row * 0.202), M_TIE, 0.018, (0, 0, rnd.uniform(-0.8, 0.8)), warp=0.010, seed=row * 7 + i, cuts=3))
    for x in (-1.95, 0.0, 1.95):
        parts.append(block("Stake", (0.13, 0.13, 2.3), (x, -0.19, 0.85), M_TIE, 0.015, (-1.5, 0, 0), warp=0.008, seed=int(x * 5)))
    bm = bmesh.new()
    uvl = bm.loops.layers.uv.new("UVMap")
    nx, ny = 34, 18
    g = []
    for j in range(ny + 1):
        v = j / ny
        row = []
        for i in range(nx + 1):
            x = -2.7 + 5.4 * i / nx
            side = max(0.0, 1.0 - max(0.0, abs(x) - 1.7) / 1.0)
            y = 0.08 + v * 2.6
            z = 1.62 * side * (1 - v) ** 0.85 + noise.noise(Vector((x * 1.4, y * 1.4, 1))) * 0.13 * (1 - v * 0.4) - 0.12 * v - 0.06 * (1 - side)
            row.append(bm.verts.new((x, y, z)))
        g.append(row)
    for j in range(ny):
        for i in range(nx):
            f = bm.faces.new((g[j][i], g[j][i + 1], g[j + 1][i + 1], g[j + 1][i]))
            for lp in f.loops:
                lp[uvl].uv = (lp.vert.co.x * 0.45, lp.vert.co.y * 0.45)
    parts.append(new_obj("Earth", bm, M_EARTH))
    return group("butt", parts)


roots = [plate_husk(), plate_runner(), runner_rail(), gong(), bottle_rail(), bottle(), shard("shard_a", 1), shard("shard_b", 2), shard("shard_c", 5), stall(), slate(), butt()]
bpy.ops.export_scene.gltf(filepath=os.path.join(argv[0], "assets", "models", "frontier", "range.glb"), export_format="GLB",
                          export_apply=True, export_yup=True, export_image_format="JPEG")
print("EXPORTED", len(roots))
exec(open(os.path.join(HERE, "_preview.py"), encoding="utf-8").read())
preview(roots, argv, {"stall": (0, 5.5), "butt": (0, 9), "plate_husk": (-1.8, 2), "plate_runner": (-3.2, 2), "gong": (0.2, 2), "slate": (2.0, 2), "bottle_rail": (0, 0.4),
                      "runner_rail": (0, -0.6), "bottle": (0, -1.2), "shard_a": (0.3, -1.2), "shard_b": (0.4, -1.2), "shard_c": (0.5, -1.2)}, (0, -8.5, 4.2), (0, 3, 1.0))
