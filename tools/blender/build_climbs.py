"""Things to climb and to sit on, built headless in Blender:

  blender -b --factory-startup -P tools/blender/build_climbs.py -- <project_dir> [preview.jpg]

Writes assets/models/frontier/climbs.glb, one root empty per prop, front toward Godot +Z.
Every ladder has its rungs at 0.30 m steps and 0.36 m behind the spot a man stands on to climb it.
  water_tower   a railroad tank on a timber tower: deck at 4.80, 5.2 square, tank 1.5 in radius;
                the ladder stands at the front, foot spot at Godot z 3.02
  hay_barn      pole barn 7.2 x 6.4, open at the front, loft at 2.70 over the back half, hay door behind;
                ladder foot spot at Godot (2.2, z 0.62)
  staging       mine staging 3.6 x 1.9, deck at 3.00; ladder foot spot at Godot (0.9, z 1.39)
  bar_stool     turned stool, seat at 0.74
  log_seat      a hewn log on two billets, 1.7 long, seat at 0.44
"""
import os, sys, math, random

argv = sys.argv[sys.argv.index("--") + 1:]
HERE = os.path.dirname(os.path.abspath(__file__))
src = open(os.path.join(HERE, "build_cinder_props.py"), encoding="utf-8").read()
exec(src[:src.index("# ---------------------------------------------------------------- props")])
rnd = random.Random(1888)

M_RAW = pbr("climb_pine", "raw_plank_wall", tint=(0.66, 0.56, 0.45), sat=0.8)
M_TIE = pbr("climb_timber", "old_wood_floor", tint=(0.55, 0.47, 0.40), sat=0.7)
M_RED = pbr("climb_red", "distressed_painted_planks", tint=(0.52, 0.15, 0.10), sat=0.6)
M_STAVE = pbr("tank_stave", "planks_brown_10", tint=(0.60, 0.50, 0.42), sat=0.6)
M_ROOF = pbr("climb_roof", "corrugated_iron_02", tint=(0.80, 0.70, 0.62), sat=1.0, metallic=0.3)
M_HAY = pbr("hay", "gravelly_sand", tint=(0.80, 0.70, 0.46), sat=0.55)
M_STRAW = flat("straw", (0.52, 0.43, 0.24), 0.95)
M_STRAW2 = flat("straw_pale", (0.66, 0.58, 0.38), 0.95)


def beam(name, a, b, w, d, mat=M_TIE, seed=0):
    """A squared timber from a to b."""
    a, b = Vector(a), Vector(b)
    v = b - a
    o = block(name, (w, d, v.length), (0, 0, 0), mat, 0.012, warp=0.008, seed=seed, cuts=2)
    o.matrix_world = Matrix.Translation((a + b) / 2) @ v.normalized().to_track_quat("Z", "Y").to_matrix().to_4x4()
    return o


def ladder(x, y, high, rail=0.92, mat=M_RAW):
    """x is its middle, y its plane (Blender), rungs up to the deck and rails on past it for a hold."""
    out = []
    for s in (-1, 1):
        out.append(block("LadderRail", (0.045, 0.085, high + rail), (x + s * 0.27, y, (high + rail) / 2), mat, 0.008, warp=0.006, seed=s + 3, cuts=3))
    k = 1
    while k * 0.30 <= high + 0.01:
        out.append(rod("Rung", (x - 0.285, y, k * 0.30), (x + 0.285, y, k * 0.30), 0.0185 + rnd.uniform(-0.001, 0.001), mat, 10))
        for s in (-1, 1):
            out.append(rod("Nail", (x + s * 0.27, y - 0.046, k * 0.30), (x + s * 0.27, y - 0.041, k * 0.30), 0.006, M_IRON, 6))
        k += 1
    return out


def deck(x0, x1, y0, y1, z, w=0.20, mat=M_RAW, along_x=True):
    out = []
    a, b = (y0, y1) if along_x else (x0, x1)
    n = max(1, round((b - a) / w))
    w = (b - a) / n
    for i in range(n):
        c = a + (i + 0.5) * w
        over = rnd.uniform(-0.02, 0.03)
        if along_x:
            out.append(block("Deck", (x1 - x0 + over, w - 0.012, 0.045), ((x0 + x1) / 2, c, z - 0.0225 + rnd.uniform(-0.003, 0.0)), mat, 0.006, warp=0.004, seed=i, cuts=2))
        else:
            out.append(block("Deck", (w - 0.012, y1 - y0 + over, 0.045), (c, (y0 + y1) / 2, z - 0.0225 + rnd.uniform(-0.003, 0.0)), mat, 0.006, warp=0.004, seed=i, cuts=2))
    return out


def railing(pts, z, mat=M_RAW):
    out = []
    for a, b in zip(pts[:-1], pts[1:]):
        for h in (0.52, 1.02):
            out.append(beam("Rail", (*a, z + h), (*b, z + h), 0.09, 0.04, mat, int(h * 9)))
    for p in pts:
        out.append(block("RailPost", (0.09, 0.09, 1.08), (*p, z + 0.54), mat, 0.01, warp=0.004, seed=int(p[0] * 7)))
    return out


def water_tower():
    H, half, R = 4.80, 2.6, 1.5
    p = []
    for sx in (-1, 0, 1):
        for sy in (-1, 0, 1):
            if sx == 0 and sy == -1:
                continue       # the ladder's way in
            p.append(beam("Leg", (sx * 1.95, sy * 1.95, 0.15), (sx * 1.7, sy * 1.7, H - 0.36), 0.26, 0.26, M_TIE, sx * 3 + sy))
            p.append(block("Footing", (0.62, 0.62, 0.34), (sx * 1.95, sy * 1.95, 0.05), M_STONE, 0.04, (0, 0, rnd.uniform(-6, 6)), warp=0.03, seed=sx + sy, cuts=2))
    for s in (-1, 1):
        for a, b in (((-1.9, s * 1.98, 0.7), (1.72, s * 1.80, H - 0.6)), ((1.9, s * 1.98, 0.7), (-1.72, s * 1.80, H - 0.6))):
            if s == 1:
                p.append(beam("Brace", a, b, 0.17, 0.07, M_TIE, 5))
            p.append(beam("Brace", (a[1] * 1.0, a[0], a[2]), (b[1] * 1.0, b[0], b[2]), 0.17, 0.07, M_TIE, 6))
        p.append(beam("Cap", (s * 1.7, -2.5, H - 0.29), (s * 1.7, 2.5, H - 0.29), 0.24, 0.20, M_TIE, 7))
    p.append(beam("Cap", (0, -2.5, H - 0.29), (0, 2.5, H - 0.29), 0.24, 0.20, M_TIE, 8))
    for i in range(7):
        y = -2.4 + i * 0.8
        p.append(beam("Joist", (-half, y, H - 0.115), (half, y, H - 0.115), 0.09, 0.14, M_TIE, 9 + i))
    p += deck(-half, half, -half, half, H, 0.217)
    p += railing([(-0.42, -half + 0.06), (-half + 0.06, -half + 0.06), (-half + 0.06, 0), (-half + 0.06, half - 0.06), (0, half - 0.06), (half - 0.06, half - 0.06), (half - 0.06, 0), (half - 0.06, -half + 0.06), (0.42, -half + 0.06)], H)
    p += ladder(0, -half - 0.06, H)
    # The tank: staves, hoops with their lugs, a conical board roof with a hatch.
    n, zt = 40, 3.1
    for i in range(n):
        a = math.tau * i / n
        w = math.tau * R / n
        o = block("Stave", (w - 0.006, 0.055, zt + rnd.uniform(-0.015, 0.015)), (math.cos(a) * R, math.sin(a) * R, H + 0.06 + zt / 2), M_STAVE, 0.007, (0, 0, math.degrees(a) + 90), uv=0.8, warp=0.003, seed=i, cuts=1)
        p.append(o)
    for z in (0.22, 0.62, 1.05, 1.55, 2.12, 2.8):
        p.append(lathe("Hoop", [(R + 0.030, z - 0.032), (R + 0.044, z - 0.030), (R + 0.044, z + 0.030), (R + 0.030, z + 0.032)], M_IRON, 48, (0, 0, H)))
        a = rnd.uniform(0, 6)
        p.append(block("Lug", (0.16, 0.05, 0.07), (math.cos(a) * (R + 0.06), math.sin(a) * (R + 0.06), H + z), M_IRON, 0.008, (0, 0, math.degrees(a) + 90)))
    p.append(lathe("TankRoof", [(R + 0.24, zt - 0.06), (R + 0.25, zt), (0.9, zt + 0.56), (0.12, zt + 1.02), (0.0, zt + 1.05)], M_ROOF, 24, (0, 0, H + 0.02)))
    for i in range(12):
        a = math.tau * i / 12
        p.append(beam("Batten", (math.cos(a) * (R + 0.23), math.sin(a) * (R + 0.23), H + zt + 0.035), (math.cos(a) * 0.14, math.sin(a) * 0.14, H + zt + 1.05), 0.05, 0.03, M_TIE, i))
    p.append(lathe("Finial", [(0.10, 0), (0.12, 0.05), (0.05, 0.12), (0.07, 0.22), (0.0, 0.34)], M_IRON, 14, (0, 0, H + zt + 1.03)))
    # The spout swung up on its chain, on the side the engines stop (Godot +X).
    p.append(lathe("Flange", [(0.0, 0), (0.24, 0.0), (0.24, 0.05), (0.16, 0.07), (0.15, 0.24), (0.0, 0.24)], M_IRON, 20, (R + 0.02, 0, H + 0.45)))
    p[-1].rotation_euler = (0, math.radians(90), 0)
    p.append(rod("Spout", (R + 0.2, 0, H + 0.45), (R + 1.9, 0, H + 1.55), 0.135, M_IRON, 18))
    p.append(rod("SpoutLip", (R + 1.86, 0, H + 1.52), (R + 2.02, 0, H + 1.63), 0.165, M_IRON, 18))
    p.append(rod("Stay", (R + 1.75, 0, H + 1.55), (R * 0.97, 0, H + 2.95), 0.012, M_IRON, 6))
    # A gauge board with its float line down the front.
    p.append(block("Gauge", (0.16, 0.03, 2.4), (0.75, -R * 0.89, H + 1.5), M_COLLAR, 0.004, (0, 0, 27)))
    for i in range(9):
        p.append(block("Mark", (0.09 if i % 2 else 0.14, 0.034, 0.018), (0.755, -R * 0.90, H + 0.5 + i * 0.25), M_INK, 0.0, (0, 0, 27)))
    p.append(rod("Down", (0, 0.2, 0), (0, 0.2, H - 0.1), 0.10, M_IRON, 16))
    return group("water_tower", p)


def hay(name, w, d, h, at, seed, straws=60):
    bm = bmesh.new()
    uvl = bm.loops.layers.uv.new("UVMap")
    nx, ny = 26, 18
    g = []
    for j in range(ny + 1):
        row = []
        for i in range(nx + 1):
            u, v = i / nx * 2 - 1, j / ny * 2 - 1
            k = max(0.0, 1 - (abs(u) ** 2.6 + abs(v) ** 2.6))
            q = Vector((u * 2.2 + seed, v * 2.2, 3))
            row.append(bm.verts.new((u * w / 2 * (1 + 0.05 * noise.noise(q * 2)), v * d / 2 * (1 + 0.05 * noise.noise(q * 3)), h * k ** 0.55 * (1 + 0.30 * noise.noise(q)) + 0.03 * noise.noise(q * 6))))
        g.append(row)
    for j in range(ny):
        for i in range(nx):
            f = bm.faces.new((g[j][i], g[j][i + 1], g[j + 1][i + 1], g[j + 1][i]))
            for lp in f.loops:
                lp[uvl].uv = (lp.vert.co.x * 1.3 + lp.vert.co.z, lp.vert.co.y * 1.3 + lp.vert.co.z)
    tops = [v.co.copy() for r in g for v in r if v.co.z > 0.05]
    out = [new_obj(name, bm, M_HAY)]
    out[0].location = at
    bm = bmesh.new()
    r2 = random.Random(seed)
    for i in range(straws * 34):      # stalks lying over it every way, thin blades
        c = r2.choice(tops) + Vector((r2.uniform(-0.05, 0.05), r2.uniform(-0.05, 0.05), 0))
        dr = Vector((r2.uniform(-1, 1), r2.uniform(-1, 1), r2.uniform(-0.45, 0.35))).normalized() * r2.uniform(0.10, 0.34)
        s = dr.cross(Vector((0, 0, 1))).normalized() * r2.uniform(0.0025, 0.0045)
        bm.faces.new([bm.verts.new(c + e) for e in (-s, s, dr + s * 0.5, dr - s * 0.5)])
    o = new_obj(name + "Straw", bm, M_STRAW, False)
    o.data.materials.append(M_STRAW2)
    for f in o.data.polygons:
        f.material_index = f.index % 2
    o.location = at
    M_STRAW2.use_backface_culling = False
    M_STRAW.use_backface_culling = False
    out.append(o)
    return out


def hay_barn():
    W, D, L = 3.6, 3.2, 2.70       # half width, half depth, loft
    p = []
    eave, peak = 4.1, 5.7
    for x in (-W, 0, W):
        for y in (-D, 0, D):
            if x == 0 and y == -D:
                continue
            tall = L - 0.02 if x == 0 and y == D else (eave if x else peak - 0.1)
            p.append(block("Post", (0.20, 0.20, tall), (x, y, tall / 2), M_TIE, 0.016, warp=0.012, seed=int(x * 3 + y), cuts=3))
    for y in (-D, 0, D):
        if y == D:
            for s in (-1, 1):
                p.append(beam("Tie", (s * W, y, eave - 0.1), (s * 0.85, y, eave - 0.1), 0.18, 0.16, M_TIE, 3))
            p.append(beam("Lintel", (-0.9, y + 0.06, L + 2.0), (0.9, y + 0.06, L + 2.0), 0.16, 0.10, M_TIE, 3))
        else:
            p.append(beam("Tie", (-W, y, eave - 0.1), (W, y, eave - 0.1), 0.18, 0.16, M_TIE, 3))
        for s in (-1, 1):
            p.append(beam("Rafter", (s * (W + 0.42), y, eave - 0.18), (0, y, peak), 0.10, 0.16, M_TIE, 4))
            p.append(beam("Knee", (s * W, y, eave - 0.95), (s * (W - 0.85), y, eave - 0.18), 0.10, 0.10, M_TIE, 5))
    for s in (-1, 1):
        p.append(beam("Plate", (s * W, -D - 0.3, eave), (s * W, D + 0.3, eave), 0.16, 0.16, M_TIE, 6))
        # iron in sheets, with a true wave to it
        run = math.hypot(W + 0.55, peak - eave + 0.22)
        bm = bmesh.new()
        uvl = bm.loops.layers.uv.new("UVMap")
        nx, ny = 150, 6
        g = []
        for j in range(ny + 1):
            t = j / ny
            row = []
            for i in range(nx + 1):
                y = -D - 0.45 + (2 * D + 0.9) * i / nx
                x = s * (W + 0.55) * (1 - t)
                z = (eave - 0.10) + (peak + 0.12 - eave + 0.10) * t + 0.014 * math.sin(y * math.tau / 0.12) + 0.03 * noise.noise(Vector((y * 0.7, t * 3, s)))
                row.append(bm.verts.new((x, y, z)))
            g.append(row)
        for j in range(ny):
            for i in range(nx):
                f = bm.faces.new((g[j][i], g[j][i + 1], g[j + 1][i + 1], g[j + 1][i]))
                for lp in f.loops:
                    lp[uvl].uv = (lp.vert.co.y * 0.5, lp.vert.co.z * 0.6)
        bmesh.ops.recalc_face_normals(bm, faces=bm.faces[:])
        o = new_obj("RoofIron", bm, M_ROOF)
        o.modifiers.new("solid", "SOLIDIFY").thickness = 0.006
        apply_mods(o)
        p.append(o)
        # side boards with gaps the light comes through
        n = 26
        for i in range(n):
            y = -D + (i + 0.5) * 2 * D / n
            p.append(block("Side", (0.028, 2 * D / n - rnd.uniform(0.012, 0.035), eave - 0.1), (s * (W + 0.11), y, eave / 2), M_RED, 0.004, warp=0.006, seed=i, uv=0.7, cuts=2))
    n = 28
    for i in range(n):
        x = -W + (i + 0.5) * 2 * W / n
        top = eave + (peak - eave) * (1 - abs(x) / W) - 0.05
        w = 2 * W / n - rnd.uniform(0.012, 0.03)
        if abs(x) < 0.75:        # the hay door in the back gable
            p.append(block("Back", (w, 0.028, L + 0.1), (x, D + 0.11, (L + 0.1) / 2), M_RED, 0.004, warp=0.006, seed=i, uv=0.7, cuts=2))
            p.append(block("Back", (w, 0.028, top - L - 1.95), (x, D + 0.11, (top + L + 1.95) / 2), M_RED, 0.004, seed=i, uv=0.7))
        else:
            p.append(block("Back", (w, 0.028, top), (x, D + 0.11, top / 2), M_RED, 0.004, warp=0.006, seed=i, uv=0.7, cuts=2))
    for s in (-1, 1):
        p.append(block("DoorPost", (0.10, 0.10, 2.0), (s * 0.80, D + 0.06, L + 1.0), M_TIE, 0.01))
    p.append(beam("DoorBar", (-0.8, D + 0.04, L + 0.62), (0.8, D + 0.04, L + 0.62), 0.09, 0.05, M_RAW, 2))
    p.append(beam("HayBeam", (0, D - 0.6, peak - 0.22), (0, D + 1.2, peak - 0.22), 0.14, 0.18, M_TIE, 8))
    p.append(lathe("Block", [(0.0, 0), (0.10, 0.01), (0.07, 0.04), (0.10, 0.07), (0.0, 0.08)], M_IRON, 18, (0, D + 1.0, peak - 0.5)))
    p[-1].rotation_euler = (0, math.radians(90), 0)
    p.append(rod("HayLine", (0.04, D + 1.09, peak - 0.52), (0.04, D + 1.09, L - 0.7), 0.012, M_STRAW, 6))
    # the loft
    for i in range(7):
        x = -W + 0.12 + i * (2 * W - 0.24) / 6
        p.append(beam("Joist", (x, 0.0, L - 0.125), (x, D, L - 0.125), 0.08, 0.16, M_TIE, i))
    p.append(beam("Girt", (-W, 0.0, L - 0.30), (W, 0.0, L - 0.30), 0.18, 0.20, M_TIE, 9))
    p += deck(-W + 0.06, W - 0.06, -0.10, D, L, 0.206)
    p += railing([(-W + 0.2, -0.04), (-1.0, -0.04), (1.74, -0.04)], L)
    p += ladder(2.2, -0.20, L)
    p += hay("HayLoft", 3.0, 2.4, 1.05, (-1.9, 1.75, L - 0.01), 3)
    p += hay("HayFloor", 3.2, 2.6, 1.15, (-1.7, 1.6, 0.0), 11)
    p += hay("HaySpill", 1.3, 1.0, 0.16, (0.6, 0.3, 0.0), 21, 30)
    # a fork stood in the hay, a lantern hook, a coil of rope on a nail
    p.append(rod("ForkHaft", (-0.75, 0.95, 0.35), (-0.25, 0.25, 1.75), 0.016, M_RAW, 10))
    for s in (-1, 0, 1):
        p.append(rod("ForkTine", (-0.75 + s * 0.05, 0.95 + s * 0.03, 0.37), (-0.86 + s * 0.05, 1.10 + s * 0.03, 0.05), 0.006, M_IRON, 6))
    for k in range(4):
        p.append(lathe("Coil", [(0.17 + k * 0.004, -0.012), (0.185 + k * 0.004, 0), (0.17 + k * 0.004, 0.012), (0.155 + k * 0.004, 0)], M_STRAW, 24, (W - 0.13 - k * 0.018, -1.6, 1.55), closed=False))
        p[-1].rotation_euler = (0, math.radians(90), 0)
    return group("hay_barn", p)


def staging():
    X, Y, H = 1.8, 0.95, 3.0
    p = []
    for sx in (-1, 1):
        for sy in (-1, 1):
            p.append(beam("Prop", (sx * (X - 0.12), sy * (Y - 0.12), 0), (sx * (X - 0.12), sy * (Y - 0.12), H - 0.2), 0.17, 0.17, M_TIE, sx + sy * 2))
        p.append(beam("Ledger", (sx * (X - 0.12), -Y, H - 0.13), (sx * (X - 0.12), Y, H - 0.13), 0.13, 0.16, M_TIE, 3))
        p.append(beam("Brace", (sx * (X - 0.02), -Y + 0.1, 0.35), (sx * (X - 0.02), Y - 0.1, H - 0.4), 0.05, 0.14, M_RAW, 4))
    p.append(beam("BraceB", (-X + 0.1, Y - 0.02, 0.35), (X - 0.1, Y - 0.02, H - 0.4), 0.05, 0.14, M_RAW, 5))
    p += deck(-X, X, -Y, Y, H, 0.236)
    p += railing([(-X + 0.06, Y - 0.06), (-X + 0.06, -Y + 0.06), (0.46, -Y + 0.06)], H)
    p += railing([(1.34, -Y + 0.06), (X - 0.06, -Y + 0.06), (X - 0.06, Y - 0.06)], H)
    p += ladder(0.9, -Y - 0.08, H)
    # what the last shift left: drill steels, a hammer, a powder keg
    for i in range(4):
        p.append(rod("Steel", (-1.62 + i * 0.05, 0.60, H + 0.01), (-1.50 + i * 0.06, 0.80, H + 1.25 - i * 0.12), 0.014, M_IRON, 8))
    p.append(lathe("Keg", [(0.0, 0), (0.13, 0), (0.155, 0.10), (0.165, 0.20), (0.155, 0.30), (0.13, 0.40), (0.12, 0.40), (0.12, 0.385), (0.0, 0.385)], M_STAVE, 22, (-1.05, 0.55, H)))
    for z in (0.07, 0.33):
        p.append(lathe("KegHoop", [(0.150, z - 0.014), (0.162, z - 0.012), (0.162, z + 0.012), (0.150, z + 0.014)], M_IRON, 22, (-1.05, 0.55, H)))
    p.append(rod("HammerHaft", (-0.55, 0.62, H + 0.03), (0.15, 0.50, H + 0.03), 0.017, M_RAW, 10))
    p.append(block("HammerHead", (0.07, 0.19, 0.075), (-0.55, 0.62, H + 0.045), M_IRON, 0.012, (0, 0, -10)))
    return group("staging", p)


def bar_stool():
    S = 0.74
    p = [lathe("Seat", [(0.0, S - 0.05), (0.15, S - 0.05), (0.178, S - 0.035), (0.182, S - 0.015), (0.172, S), (0.12, S - 0.006), (0.0, S - 0.012)], M_OAK, 32)]
    for i in range(4):
        a = math.tau * (i + 0.5) / 4
        leg = lathe("Leg", [(0.014, 0), (0.017, 0.02), (0.015, 0.12), (0.021, 0.20), (0.016, 0.24), (0.019, 0.42), (0.023, 0.52), (0.016, 0.56), (0.018, 0.71), (0.0, 0.71)], M_OAK, 14, (math.cos(a) * 0.205, math.sin(a) * 0.205, 0))
        lean = math.atan2(0.205 - 0.115, 0.7)
        leg.rotation_euler = Vector((-math.cos(a) * math.sin(lean), -math.sin(a) * math.sin(lean), math.cos(lean))).to_track_quat("Z", "Y").to_euler()
        p.append(leg)
    for z, r in ((0.23, 0.176), (0.40, 0.154)):
        q = [Vector((math.cos(math.tau * (i + 0.5) / 4) * r, math.sin(math.tau * (i + 0.5) / 4) * r, z + (0.03 if i % 2 else 0))) for i in range(4)]
        for i in range(4):
            a, b = q[i].copy(), q[(i + 1) % 4].copy()
            b.z = a.z
            p.append(rod("Stretcher", a, b, 0.0105, M_OAK, 10))
    return group("bar_stool", p)


def log_seat():
    bm = bmesh.new()
    uvl = bm.loops.layers.uv.new("UVMap")
    R, LN, nx, na = 0.20, 1.7, 40, 28
    rings = []
    for i in range(nx + 1):
        x = -LN / 2 + LN * i / nx
        ring = []
        for k in range(na):
            a = math.tau * k / na
            r = R * (1 + 0.07 * noise.noise(Vector((x * 1.4, math.cos(a), math.sin(a)))) + 0.035 * noise.noise(Vector((x * 3, math.cos(a) * 7, math.sin(a) * 7))))
            z = min(math.sin(a) * r, 0.135 + 0.008 * noise.noise(Vector((x * 5, math.cos(a) * 3, 0))))     # the adze took the top off
            ring.append(bm.verts.new((x, math.cos(a) * r, z)))
        rings.append(ring)
    for i in range(nx):
        for k in range(na):
            k2 = (k + 1) % na
            f = bm.faces.new((rings[i][k], rings[i][k2], rings[i + 1][k2], rings[i + 1][k]))
            for lp, (ii, kk) in zip(f.loops, ((i, k), (i, k + 1), (i + 1, k + 1), (i + 1, k))):
                lp[uvl].uv = (kk / na * 1.2, ii / nx * 1.7)
    for ring, flip in ((rings[0], True), (rings[-1], False)):
        f = bm.faces.new(ring if not flip else list(reversed(ring)))
        for lp in f.loops:
            lp[uvl].uv = (lp.vert.co.y, lp.vert.co.z)
    bmesh.ops.recalc_face_normals(bm, faces=bm.faces[:])
    p = [new_obj("Log", bm, M_TIE)]
    p[0].location.z = 0.305
    for s in (-1, 1):
        p.append(rod("Billet", (s * 0.55, -0.30, 0.065), (s * 0.58, 0.30, 0.065), 0.075, M_TIE, 14))
    return group("log_seat", p)


def join(root):
    """One mesh per material: forty staves are forty draws otherwise."""
    by = {}
    for o in list(root.children):
        by.setdefault(o.data.materials[0].name, []).append(o)
    bpy.context.view_layer.update()
    for m, objs in by.items():
        bpy.ops.object.select_all(action="DESELECT")
        for o in objs:
            o.select_set(True)
        bpy.context.view_layer.objects.active = objs[0]
        bpy.ops.object.transform_apply(location=True, rotation=True, scale=True)
        if len(objs) > 1:
            bpy.ops.object.join()
        bpy.context.view_layer.objects.active.name = "%s %s" % (root.name, m)
    return root


roots = [join(r) for r in (water_tower(), hay_barn(), staging(), bar_stool(), log_seat())]
for r in roots:
    print(r.name, sum(len(o.data.polygons) for o in r.children), "faces", len(r.children), "meshes")
bpy.ops.export_scene.gltf(filepath=os.path.join(argv[0], "assets", "models", "frontier", "climbs.glb"), export_format="GLB",
                          export_apply=True, export_yup=True, export_image_format="JPEG")
print("EXPORTED", len(roots))
exec(open(os.path.join(HERE, "_preview.py"), encoding="utf-8").read())
preview(roots, argv, {"water_tower": (-7, 4), "hay_barn": (2.5, 3), "staging": (9.5, 2), "bar_stool": (-1.6, -4.5), "log_seat": (0.3, -4.8)}, (1.5, -15, 5.0), (1.2, 2, 2.9), 26)
