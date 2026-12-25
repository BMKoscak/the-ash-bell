"""The Long Night: everything Red Hollow puts out for Christmas Eve, built headless in Blender:

  blender -b --factory-startup -P tools/blender/build_winter_props.py -- <project_dir>

Writes assets/models/town/winter.glb (one root empty per prop) and data/winter_tree.json, the places on
the tree where candles stand and keepsakes hang (Godot space, y up).
"""
import os, sys, math, random, json

argv = sys.argv[sys.argv.index("--") + 1:]
HERE = os.path.dirname(os.path.abspath(__file__))
src = open(os.path.join(HERE, "build_cinder_props.py"), encoding="utf-8").read()
exec(src[:src.index("# ---------------------------------------------------------------- props")])

import bpy, bmesh
import numpy as np
from mathutils import Vector, Matrix, noise

PROJECT = argv[0]
rnd = random.Random(1891)


# ---------------------------------------------------------------- needle texture
def paint_sprig(snow, size=1024):
    """A fir spray seen from above: stem up the middle, side twigs, needles. RGBA with a hard alpha."""
    r = np.random.default_rng(7 if snow else 3)
    img = np.zeros((size, size, 4), dtype=np.float32)
    img[..., :3] = (0.045, 0.085, 0.04) if not snow else (0.34, 0.40, 0.42)

    def stroke(x0, y0, x1, y1, w0, w1, c0, c1):
        n = int(max(abs(x1 - x0), abs(y1 - y0)) * size * 1.3) + 2
        for k in range(n):
            t = k / (n - 1)
            x, y, w = x0 + (x1 - x0) * t, y0 + (y1 - y0) * t, (w0 + (w1 - w0) * t) * size
            ix0, ix1 = int(max(0, x * size - w)), int(min(size - 1, x * size + w)) + 1
            iy0, iy1 = int(max(0, y * size - w)), int(min(size - 1, y * size + w)) + 1
            c = [c0[i] + (c1[i] - c0[i]) * t for i in range(3)]
            img[iy0:iy1, ix0:ix1, :3] = c
            img[iy0:iy1, ix0:ix1, 3] = 1.0

    def needles(x0, y0, x1, y1, length, step):
        L = math.hypot(x1 - x0, y1 - y0)
        a = math.atan2(y1 - y0, x1 - x0)
        for k in range(int(L / step)):
            t = k * step / L
            px, py = x0 + (x1 - x0) * t, y0 + (y1 - y0) * t
            taper = 1.0 - 0.45 * t
            for s in (-1, 1):
                b = a + s * (0.95 + r.uniform(-0.22, 0.22))
                l = length * taper * r.uniform(0.75, 1.1)
                g = r.uniform(0.7, 1.25)
                base = (0.030 * g, 0.075 * g, 0.036 * g)
                tip = (0.085 * g, 0.165 * g, 0.075 * g)
                if snow and r.random() < 0.62:
                    base, tip = (0.42, 0.50, 0.52), (0.93, 0.96, 1.0)
                stroke(px, py, px + math.cos(b) * l, py + math.sin(b) * l, 0.0020, 0.0011, base, tip)

    stem = (0.10, 0.065, 0.04)
    for k in range(13):
        t = 0.06 + k * 0.068
        for s in (-1, 1):
            l = 0.44 * (1.0 - t) ** 0.72 * r.uniform(0.85, 1.05)
            a = math.pi / 2 - s * (0.86 - 0.25 * t)
            x1, y1 = 0.5 + math.cos(a) * l, t + math.sin(a) * l
            needles(0.5, t, x1, min(0.985, y1), 0.050, 0.0065)
            stroke(0.5, t, x1, min(0.985, y1), 0.0032, 0.0016, stem, stem)
    needles(0.5, 0.02, 0.5, 0.95, 0.055, 0.0065)
    stroke(0.5, 0.0, 0.5, 0.95, 0.0065, 0.002, stem, stem)
    im = bpy.data.images.new("fir_snow" if snow else "fir_green", size, size, alpha=True)
    im.pixels.foreach_set(np.clip(img, 0, 1).ravel())
    im.update()
    im.pack()
    return im


def sprig_mat(snow):
    m = bpy.data.materials.new("fir_snow" if snow else "fir_green")
    nt = m.node_tree
    b = next(n for n in nt.nodes if n.type == "BSDF_PRINCIPLED")
    t = nt.nodes.new("ShaderNodeTexImage")
    t.image = paint_sprig(snow)
    nt.links.new(t.outputs["Color"], b.inputs["Base Color"])
    mt = nt.nodes.new("ShaderNodeMath")     # rounds alpha, which glTF exports as MASK
    mt.operation = "ROUND"
    nt.links.new(t.outputs["Alpha"], mt.inputs[0])
    nt.links.new(mt.outputs[0], b.inputs["Alpha"])
    b.inputs["Roughness"].default_value = 0.72
    b.inputs["Specular IOR Level"].default_value = 0.25
    m.use_backface_culling = False
    return m


M_FIR, M_FIRSNOW = sprig_mat(False), sprig_mat(True)
M_SNOW = pbr("snow", "clay_plaster", tint=(1.75, 1.82, 1.95), sat=0.0)
M_BARK = pbr("fir_bark", "old_wood_floor", tint=(0.34, 0.26, 0.2), sat=0.7)
M_RIBBON = pbr("red_ribbon", "rough_linen", tint=(0.62, 0.045, 0.04), sat=1.1)
M_BERRY = flat("holly_berry", (0.55, 0.02, 0.02), 0.25)
M_TIN = pbr("tin", "metal_plate_02", tint=(0.86, 0.84, 0.78), sat=0.2, metallic=0.9, rough_mul=0.6)
M_WAX = flat("candle_wax", (0.88, 0.82, 0.68), 0.45)
M_WICK = flat("wick", (0.03, 0.025, 0.02), 0.9)
M_IVORY = flat("ivory", (0.86, 0.80, 0.66), 0.3)
M_ORANGE = flat("orange_flesh", (0.72, 0.25, 0.035), 0.4)
M_PEEL = flat("orange_peel", (0.62, 0.17, 0.02), 0.6)
M_PITH = flat("orange_pith", (0.85, 0.62, 0.32), 0.7)
M_COAL = flat("coal", (0.02, 0.02, 0.022), 0.45)
M_CARROT = pbr("carrot", "clay_plaster", tint=(1.05, 0.36, 0.06), sat=0.6)
M_KRAFT = pbr("kraft_paper", "rough_linen", tint=(0.62, 0.44, 0.27), sat=0.5)
M_TWINE = flat("twine", (0.55, 0.44, 0.28), 0.95)
M_SACK = pbr("sackcloth", "rough_linen", tint=(0.52, 0.42, 0.29), sat=0.6)
M_RED = pbr("sleigh_paint", "distressed_painted_planks", tint=(0.62, 0.10, 0.08), sat=1.0)
M_CREAM = pbr("cream_paper", "rough_linen", tint=(0.95, 0.88, 0.72), sat=0.3)
M_ICE = flat("ice", (0.72, 0.84, 0.92), 0.06)


# ---------------------------------------------------------------- helpers
def raw(name, verts, faces, uvs, mat, smooth=True):
    me = bpy.data.meshes.new(name)
    me.from_pydata(verts, [], faces)
    uv = me.uv_layers.new(name="UVMap")
    for p in me.polygons:
        p.use_smooth = smooth
        for li in p.loop_indices:
            uv.data[li].uv = uvs[me.loops[li].vertex_index]
    me.materials.append(mat)
    o = bpy.data.objects.new(name, me)
    bpy.context.scene.collection.objects.link(o)
    return o


class Sprays:
    """Collects bent needle cards into two meshes: bare fir and snowed-on fir."""
    def __init__(self):
        self.v = {0: [], 1: []}; self.f = {0: [], 1: []}; self.u = {0: [], 1: []}

    def add(self, at, out, up, length, width, droop, snow, seg=4):
        k = 1 if snow else 0
        out, up = out.normalized(), up.normalized()
        side = out.cross(up).normalized()
        base = len(self.v[k])
        p, d = Vector(at), out.copy()
        for i in range(seg + 1):
            t = i / seg
            crown = up * (width * 0.10 * math.sin(math.pi * min(1, t + 0.1)))
            for s in (-1, 0, 1):
                fold = Vector((0, 0, 0)) if s == 0 else -up * width * 0.12
                self.v[k].append(tuple(p + side * (s * width * 0.5) + fold + crown))
                self.u[k].append((0.5 + s * 0.5, t))
            d = (d - up * (droop / seg)).normalized()
            p = p + d * (length / seg)
        for i in range(seg):
            for j in range(2):
                a = base + i * 3 + j
                self.f[k].append((a, a + 1, a + 4, a + 3))

    def objects(self):
        return [raw("FirSnow" if k else "Fir", self.v[k], self.f[k], self.u[k], M_FIRSNOW if k else M_FIR) for k in (0, 1) if self.v[k]]


def ribbon(name, pts, width, across, mat=M_RIBBON, thick=0.004):
    """A flat band through pts; `across` is the width direction."""
    a = Vector(across).normalized() * width * 0.5
    v, f, u = [], [], []
    for i, p in enumerate(pts):
        p = Vector(p)
        v += [tuple(p - a), tuple(p + a)]
        u += [(0, i * 0.25), (0.3, i * 0.25)]
    for i in range(len(pts) - 1):
        f.append((i * 2, i * 2 + 1, i * 2 + 3, i * 2 + 2))
    o = raw(name, v, f, u, mat)
    m = o.modifiers.new("t", "SOLIDIFY"); m.thickness = thick; m.offset = 0
    apply_mods(o)
    return o


def bow(at, s=1.0):
    """Two loops, two tails and a knot, facing -Y."""
    x, y, z = at
    parts = []
    for side in (-1, 1):
        loop = [(x + side * s * px, y - s * py, z + s * pz) for px, py, pz in
                ((0.0, 0.02, 0.0), (0.05, 0.045, 0.03), (0.11, 0.05, 0.05), (0.15, 0.03, 0.035), (0.155, 0.0, 0.005), (0.12, -0.005, -0.01), (0.06, 0.01, -0.005), (0.0, 0.02, 0.0))]
        parts.append(ribbon("BowLoop", loop, 0.055 * s, (0, 0.25, 1), thick=0.003 * s))
        tail = [(x + side * s * px, y - s * py, z - s * pz) for px, py, pz in ((0.0, 0.02, 0.0), (0.025, 0.035, 0.07), (0.05, 0.028, 0.15), (0.062, 0.035, 0.24))]
        parts.append(ribbon("BowTail", tail, 0.05 * s, (1, 0, 0.2 * side), thick=0.003 * s))
    parts.append(ball("BowKnot", (x, y - 0.028 * s, z), (0.026 * s, 0.02 * s, 0.03 * s), M_RIBBON, 0.1, 2, 3))
    return parts


def ball(name, at, r, mat, rough=0.0, sub=3, seed=0, uv=2.0):
    bm = bmesh.new()
    bmesh.ops.create_icosphere(bm, subdivisions=sub, radius=1.0)
    rad = r if isinstance(r, (tuple, list)) else (r, r, r)
    for v in bm.verts:
        n = v.co.normalized()
        k = 1.0
        if rough:
            q = n * 1.7 + Vector((seed * 3.1, seed, 0))
            k += rough * (noise.noise(q) + 0.45 * noise.noise(q * 2.7) + 0.2 * noise.noise(q * 6.1))
        v.co = Vector((n.x * rad[0] * k, n.y * rad[1] * k, n.z * rad[2] * k))
    bm.normal_update()
    box_uv(bm, uv)
    o = new_obj(name, bm, mat)
    o.location = at
    return o


def bent(name, pts, radii, mat, seg=8):
    """A tapering limb through pts."""
    rings, v, f, u = [], [], [], []
    for i, p in enumerate(pts):
        p = Vector(p)
        d = (Vector(pts[min(i + 1, len(pts) - 1)]) - Vector(pts[max(i - 1, 0)])).normalized()
        a = d.orthogonal().normalized(); b = d.cross(a)
        for k in range(seg):
            t = math.tau * k / seg
            v.append(tuple(p + (a * math.cos(t) + b * math.sin(t)) * radii[i])); u.append((k / seg, i * 0.4))
    for i in range(len(pts) - 1):
        for k in range(seg):
            f.append((i * seg + k, i * seg + (k + 1) % seg, (i + 1) * seg + (k + 1) % seg, (i + 1) * seg + k))
    f.append(tuple(range(seg))[::-1]); f.append(tuple((len(pts) - 1) * seg + k for k in range(seg)))
    return raw(name, v, f, u, mat)


def candle(at, h=0.10, r=0.011, holder=True):
    x, y, z = at
    parts = [lathe("Candle", [(0, z), (r, z), (r * 1.04, z + h * 0.3), (r * 0.95, z + h * 0.93), (r * 0.6, z + h), (0, z + h * 0.97)], M_WAX, 10, at=(x, y, 0))]
    parts.append(rod("Wick", (x, y, z + h * 0.96), (x + 0.001, y, z + h * 1.10), 0.0014, M_WICK, 5))
    if holder:
        parts.append(lathe("Pan", [(0, z - 0.004), (r * 2.3, z - 0.003), (r * 2.7, z + 0.006), (r * 2.5, z + 0.007), (r * 2.1, z + 0.0), (0, z)], M_TIN, 14, at=(x, y, 0)))
    return parts


def tin_star(name, r, thick, mat=M_TIN, at=(0, 0, 0)):
    """Five points, folded ridges, facing -Y."""
    v = [(0, -thick, 0), (0, thick, 0)]
    for i in range(10):
        a = math.pi / 2 + math.tau * i / 10
        q = r if i % 2 == 0 else r * 0.42
        v.append((math.cos(a) * q, 0, math.sin(a) * q))
    f = []
    for i in range(10):
        a, b = 2 + i, 2 + (i + 1) % 10
        f += [(0, a, b), (1, b, a)]
    o = raw(name, v, f, [(p[0] / r + 0.5, p[2] / r + 0.5) for p in v], mat, smooth=False)
    o.location = at
    return o


# ---------------------------------------------------------------- the tree
TREE_H, TREE_R = 7.4, 2.35


def tree_radius(z):
    t = max(0.0, min(1.0, (z - 0.75) / (TREE_H - 0.75)))
    return TREE_R * (1.0 - t) ** 0.86


def pine_tree():
    s = Sprays()
    parts = [bent("Trunk", [(0, 0, -0.4), (0.02, 0, 1.0), (-0.03, 0.02, 3.0), (0.02, -0.02, 5.2), (0, 0, TREE_H)], [0.17, 0.145, 0.105, 0.06, 0.012], M_BARK, 12)]
    z, k = 0.72, 0
    while z < TREE_H - 0.12:
        t = (z - 0.72) / (TREE_H - 0.72)
        R = tree_radius(z)
        n = max(5, int(12 * (1 - t) + 4))
        for i in range(n):
            a = math.tau * (i + 0.5 * (k % 2)) / n + rnd.uniform(-0.12, 0.12)
            L = max(0.22, R * rnd.uniform(0.86, 1.08))
            lift = 0.10 + 0.75 * t ** 1.4 + rnd.uniform(-0.08, 0.08)
            out = Vector((math.cos(a), math.sin(a), lift)).normalized()
            up = Vector((-math.cos(a) * lift, -math.sin(a) * lift, 1)).normalized()
            at = Vector((0, 0, z + rnd.uniform(-0.05, 0.05))) + Vector((math.cos(a), math.sin(a), 0)) * 0.03
            W = L * rnd.uniform(0.66, 0.8) if L > 0.5 else L * 0.9
            snow = rnd.random() < 0.50
            s.add(at, out, up, L, W, 0.30 + 0.25 * (1 - t), snow, 5)
            if L > 0.55:
                # Tipped cards either side fill the gaps, so it reads as a full tree from every side.
                side = out.cross(up)
                s.add(at + out * L * 0.18, (out + side * 0.42).normalized(), (up + side * 0.55).normalized(), L * 0.72, W * 0.72, 0.4, rnd.random() < 0.38, 3)
                s.add(at + out * L * 0.18, (out - side * 0.42).normalized(), (up - side * 0.55).normalized(), L * 0.72, W * 0.72, 0.4, rnd.random() < 0.38, 3)
        z += 0.245 * (1 - 0.45 * t)
        k += 1
    parts += s.objects()
    # Banked snow and stones hold the butt of the trunk.
    parts.append(ball("Bank", (0, 0, -0.08), (1.25, 1.2, 0.32), M_SNOW, 0.22, 4, 5, 1.0))
    # Candles climb the tree in a spiral, keepsakes hang at reach height on the street side.
    spots = {"candles": [], "keepsakes": [], "star": [0, TREE_H + 0.16, 0]}
    N = 84
    for i in range(N):
        t = i / (N - 1)
        z = 1.05 + (TREE_H - 1.7) * t ** 1.12
        a = math.tau * 9.0 * t + rnd.uniform(-0.1, 0.1)
        r = tree_radius(z) * 0.90
        x, y = math.cos(a) * r, math.sin(a) * r
        parts += candle((x, y, z), 0.115, 0.012)
        spots["candles"].append([round(x, 3), round(z + 0.135, 3), round(-y, 3)])
    for i in range(6):
        a = math.radians(-90 + (i - 2.5) * 24)      # Blender -Y is Godot +Z
        z = 1.62 + 0.28 * (i % 2)
        r = tree_radius(z) * 0.99
        spots["keepsakes"].append([round(math.cos(a) * r, 3), round(z, 3), round(-math.sin(a) * r, 3)])
    json.dump(spots, open(os.path.join(PROJECT, "data", "winter_tree.json"), "w"))
    # Ribbon wound the other way round.
    pts = []
    for i in range(170):
        t = i / 169
        z = 1.0 + (TREE_H - 1.9) * t
        a = -math.tau * 5.0 * t
        r = tree_radius(z) * 0.93
        pts.append((math.cos(a) * r, math.sin(a) * r, z + 0.09 * math.sin(i * 1.1)))
    parts.append(ribbon("Ribbon", pts, 0.085, (0, 0, 1)))
    return group("pine_tree", parts)


def tree_star():
    parts = [tin_star("Star", 0.34, 0.065, M_TIN)]
    parts.append(rod("Socket", (0, 0, -0.36), (0, 0, -0.10), 0.022, M_TIN, 12))
    return group("tree_star", parts)


# ---------------------------------------------------------------- keepsakes
def loop(z=0.0, s=1.0):
    return ribbon("Hanger", [(0, 0, z), (0.014 * s, 0, z + 0.03 * s), (0.010 * s, 0, z + 0.075 * s), (0, 0, z + 0.09 * s), (-0.010 * s, 0, z + 0.075 * s), (-0.014 * s, 0, z + 0.03 * s), (0, 0, z)], 0.008 * s, (0, 1, 0), thick=0.0015)


def keep_wren():
    o = tin_star("GunStar", 0.075, 0.012, pbr("blued_steel", "metal_plate_02", tint=(0.32, 0.36, 0.46), sat=0.3, metallic=0.95, rough_mul=0.7))
    o.scale = (1.0, 1.0, 0.92); o.rotation_euler = (0, 0.09, 0)
    return group("keep_wren", [o, loop(0.07)])


def keep_sheriff():
    parts = [rod("Shank", (0, 0, -0.09), (0, 0, 0.03), 0.0065, M_BRASS, 14), rod("Collar", (0, 0, 0.022), (0, 0, 0.032), 0.011, M_BRASS, 14)]
    ring = [(math.cos(math.tau * i / 24) * 0.028, 0, 0.058 + math.sin(math.tau * i / 24) * 0.026) for i in range(25)]
    parts.append(bent("Bow", ring, [0.0055] * 25, M_BRASS, 8))
    for z, w in ((-0.083, 0.030), (-0.066, 0.022)):
        parts.append(block("Bit", (w, 0.006, 0.012), (w / 2 + 0.003, 0, z), M_BRASS, 0.0015))
    return group("keep_sheriff", parts + [loop(0.082)])


def keep_piano():
    parts = [block("IvoryHead", (0.030, 0.010, 0.062), (0, 0, -0.055), M_IVORY, 0.002), block("IvoryTail", (0.017, 0.010, 0.085), (-0.0065, 0, 0.018), M_IVORY, 0.002),
             block("KeyWood", (0.028, 0.013, 0.062), (0, 0.011, -0.055), M_OAK, 0.001), block("KeyWoodTail", (0.016, 0.013, 0.085), (-0.0065, 0.011, 0.018), M_OAK, 0.001)]
    parts += bow((-0.006, -0.004, 0.045), 0.26)
    return group("keep_piano", parts + [loop(0.058)])


def keep_child():
    parts = [lathe("Peel", [(0.046, -0.005), (0.050, -0.003), (0.050, 0.003), (0.046, 0.005), (0.044, 0.0), (0.046, -0.005)], M_PEEL, 36),
             lathe("Pith", [(0, -0.0032), (0.0455, -0.0032), (0.0455, 0.0032), (0, 0.0032)], M_PITH, 36)]
    for i in range(9):
        a0, a1 = math.tau * (i + 0.09) / 9, math.tau * (i + 0.91) / 9
        am = (a0 + a1) / 2
        ps = [(math.cos(am) * 0.007, math.sin(am) * 0.007)] + [(math.cos(a0 + (a1 - a0) * k / 5) * 0.041, math.sin(a0 + (a1 - a0) * k / 5) * 0.041) for k in range(6)]
        v = [(x, y, z) for z in (-0.0048, 0.0048) for x, y in ps]
        n = len(ps)
        f = [tuple(range(n))[::-1], tuple(range(n, 2 * n))] + [(k, (k + 1) % n, n + (k + 1) % n, n + k) for k in range(n)]
        parts.append(raw("Segment", v, f, [(p[0] * 10, p[1] * 10) for p in v], M_ORANGE, smooth=False))
    for o in parts:
        o.rotation_euler = (math.pi / 2, 0, 0)
    return group("keep_child", parts + [loop(0.048)])


def keep_sandoval():
    parts = candle((0, 0, -0.045), 0.085, 0.013)
    ring = [(0, math.cos(math.tau * i / 16) * 0.012 + 0.043, math.sin(math.tau * i / 16) * 0.012 - 0.038) for i in range(17)]
    parts.append(bent("Handle", ring, [0.0022] * 17, M_TIN, 6))
    for i, m in enumerate((M_WAX, M_WAX, M_WAX)):
        a = i * 2.2 + 0.4
        parts.append(bent("Drip", [(math.cos(a) * 0.0125, math.sin(a) * 0.0125, 0.032), (math.cos(a) * 0.0145, math.sin(a) * 0.0145, 0.012), (math.cos(a) * 0.0138, math.sin(a) * 0.0138, -0.008 - 0.01 * i)], [0.0022, 0.0032, 0.0040], m, 6))
    return group("keep_sandoval", parts + [ribbon("Wrap", [(math.cos(math.tau * i / 16) * 0.0148, math.sin(math.tau * i / 16) * 0.0148, -0.022) for i in range(17)], 0.008, (0, 0, 1), thick=0.0012)])


def keep_mara():
    parts = [lathe("BellWood", [(0, 0.040), (0.012, 0.038), (0.019, 0.026), (0.022, 0.0), (0.026, -0.022), (0.036, -0.038), (0.038, -0.043), (0.034, -0.043), (0.022, -0.020), (0.017, 0.020), (0, 0.030)], M_OAK, 28)]
    parts.append(rod("Clapper", (0, 0, 0.02), (0.003, 0, -0.045), 0.0022, M_IRON, 8))
    parts.append(ball("ClapperBall", (0.003, 0, -0.048), 0.0075, M_IRON, 0, 2))
    parts += bow((0, -0.012, 0.046), 0.30)
    return group("keep_mara", parts + [loop(0.052)])


# ---------------------------------------------------------------- dressing
def garland():
    """Two metres of fir rope hung in a swag along X, top line at z 0, with a bow in the middle."""
    s = Sprays()
    n = 58
    line = [Vector((-1.0 + 2.0 * i / n, 0, -0.34 * (1 - (2 * i / n - 1) ** 2))) for i in range(n + 1)]
    for i in range(n):
        d = (line[i + 1] - line[i]).normalized()
        for k in range(3):
            a = rnd.uniform(0, math.tau)
            q = Vector((0, math.cos(a), math.sin(a)))
            if q.y > 0.55:
                q.y = -q.y
            out = (d * rnd.choice((-1, 1)) * 0.75 + q * 0.75).normalized()
            s.add(line[i], out, (q + Vector((0, 0, 0.3))).normalized(), rnd.uniform(0.13, 0.20), rnd.uniform(0.09, 0.13), 0.35, q.z > 0.2 and rnd.random() < 0.8, 2)
    parts = s.objects()
    for i in range(16):
        p = line[rnd.randrange(3, n - 3)]
        a = rnd.uniform(2.6, 5.4)
        for j in range(3):
            parts.append(ball("Berry", (p.x + rnd.uniform(-0.018, 0.018), math.cos(a) * 0.05 - 0.045, p.z + math.sin(a) * 0.045 + rnd.uniform(-0.014, 0.014)), 0.0095, M_BERRY, 0, 1))
    parts += bow((0, -0.09, -0.33), 1.0)
    return group("garland", parts)


def wreath():
    """Facing -Y, 0.72 m across, centred on the origin."""
    s = Sprays()
    for i in range(150):
        a = math.tau * i / 150 + rnd.uniform(-0.05, 0.05)
        c = Vector((math.cos(a), 0, math.sin(a))) * 0.27
        tan = Vector((-math.sin(a), 0, math.cos(a)))
        b = rnd.uniform(0, math.tau)
        q = Vector((math.cos(a) * math.cos(b), -abs(math.sin(b)), math.sin(a) * math.cos(b)))
        s.add(c, (tan * 0.85 + q * 0.6).normalized(), q, rnd.uniform(0.15, 0.21), rnd.uniform(0.10, 0.14), 0.4, q.z > 0.25 and rnd.random() < 0.75, 2)
    parts = s.objects()
    for i in range(9):
        a = math.tau * i / 9 + 0.3
        for j in range(3):
            parts.append(ball("Berry", (math.cos(a) * 0.27 + rnd.uniform(-0.02, 0.02), -0.10, math.sin(a) * 0.27 + rnd.uniform(-0.02, 0.02)), 0.011, M_BERRY, 0, 2))
    parts += bow((0, -0.10, -0.25), 1.15)
    return group("wreath", parts)


def snowman():
    parts = [ball("SnowBase", (0, 0, 0.40), (0.52, 0.50, 0.46), M_SNOW, 0.10, 5, 1), ball("SnowChest", (0.02, 0, 1.02), (0.37, 0.36, 0.34), M_SNOW, 0.09, 5, 2),
             ball("SnowHead", (0.01, -0.02, 1.50), (0.245, 0.24, 0.235), M_SNOW, 0.07, 5, 3), ball("SnowSkirt", (0, 0, 0.02), (0.78, 0.74, 0.14), M_SNOW, 0.25, 4, 4)]
    for x in (-0.085, 0.095):
        parts.append(ball("Eye", (x, -0.235, 1.555), (0.026, 0.018, 0.028), M_COAL, 0.25, 2, x * 40))
    for i in range(6):
        a = math.radians(-58 + i * 23)
        parts.append(ball("Smile", (0.005 + math.sin(a) * 0.105, -0.232 + abs(i - 2.5) * 0.006, 1.485 - math.cos(a) * 0.070), 0.0125, M_COAL, 0.25, 2, i))
    parts.append(bent("Nose", [(0.005, -0.22, 1.505), (0.01, -0.33, 1.50), (0.02, -0.43, 1.485)], [0.032, 0.020, 0.004], M_CARROT, 10))
    for i in range(3):
        parts.append(ball("Button", (0.02, -0.352 + abs(i - 1) * 0.022, 1.16 - i * 0.13), (0.022, 0.014, 0.022), M_COAL, 0.25, 2, i + 9))
    for sx in (-1, 1):
        sh = (sx * 0.31, 0, 1.13)
        el = (sx * 0.58, -0.05, 1.20 if sx > 0 else 0.98)
        ha = (sx * 0.80, -0.12, 1.42 if sx > 0 else 0.80)
        parts.append(bent("Arm", [sh, el, ha], [0.017, 0.013, 0.008], M_BARK, 7))
        for k in (-1, 0, 1):
            d = Vector(ha) - Vector(el)
            tip = Vector(ha) + d.normalized() * 0.10 + Vector((k * 0.045, 0.03 * k, 0.03 * abs(k)))
            parts.append(bent("Twig", [ha, tuple(tip)], [0.007, 0.003], M_BARK, 5))
    # Red bandana knotted at the side.
    ring = [(0.015 + math.cos(math.tau * i / 28) * 0.235, -0.01 + math.sin(math.tau * i / 28) * 0.235, 1.305 + 0.018 * math.sin(i * 2.3)) for i in range(29)]
    parts.append(ribbon("Bandana", ring, 0.095, (0, 0, 1), thick=0.02))
    for k in (0, 1):
        parts.append(ribbon("BandanaTail", [(0.17 + k * 0.03, -0.17, 1.30), (0.20 + k * 0.05, -0.27, 1.22), (0.19 + k * 0.07, -0.33, 1.09)], 0.075, (1, 0.6, 0.1), thick=0.008))
    parts.append(tin_star("Badge", 0.058, 0.010, M_TIN, (-0.15, -0.345, 1.10)))
    # His hat: a proper creased Stetson with the brim rolled at the sides.
    felt = M_FELT
    v, f, u = [], [], []
    seg, rows = 40, []
    prof = [(0.375, 0.0), (0.33, -0.004), (0.215, 0.0), (0.196, 0.025), (0.185, 0.11), (0.165, 0.185), (0.12, 0.215), (0.05, 0.205), (0.0, 0.20)]
    for j, (r, h) in enumerate(prof):
        for i in range(seg):
            a = math.tau * i / seg
            x, y, z = math.cos(a) * r * 0.94, math.sin(a) * r * 1.08, h
            if j < 3:
                z += 0.115 * abs(math.cos(a)) ** 2.2 * ((r - 0.215) / 0.16) - 0.03 * abs(math.sin(a)) ** 3 * ((r - 0.215) / 0.16)
            if j >= 5:
                z -= 0.055 * max(0.0, 1 - abs(x) / 0.06) * (1 if j < 8 else 1)
                x *= 1 - 0.16 * max(0.0, -math.sin(a))
            v.append((x, y, z)); u.append((i / seg * 3, j * 0.2))
    for j in range(len(prof) - 1):
        for i in range(seg):
            f.append((j * seg + i, j * seg + (i + 1) % seg, (j + 1) * seg + (i + 1) % seg, (j + 1) * seg + i))
    hat = raw("Hat", v, f, u, felt)
    m = hat.modifiers.new("t", "SOLIDIFY"); m.thickness = 0.008
    m = hat.modifiers.new("s", "SUBSURF"); m.levels = 1
    apply_mods(hat)
    hat.location = (0.015, -0.01, 1.665); hat.rotation_euler = (0.10, 0.13, 0.1)
    parts.append(hat)
    band = ribbon("HatBand", [(math.cos(math.tau * i / 32) * 0.193 * 0.94, math.sin(math.tau * i / 32) * 0.193 * 1.08, 0.035) for i in range(33)], 0.03, (0, 0, 1), M_LEATHER, 0.006)
    band.location, band.rotation_euler = hat.location, hat.rotation_euler
    parts.append(band)
    parts.append(ball("HatSnow", (0.02, 0.02, 1.86), (0.13, 0.15, 0.035), M_SNOW, 0.3, 3, 8))
    return group("snowman", parts)


def parcel(w, d, h, at, yaw, paper, tie):
    x, y, z = at
    root = [block("Paper", (w, d, h), (0, 0, h / 2), paper, 0.012, uv=2.0, cuts=2, warp=0.012, seed=int(w * 100))]
    root.append(ribbon("TieA", [(-w / 2 - 0.004, 0, 0.0), (-w / 2 - 0.006, 0, h * 0.5), (-w / 2 + 0.004, 0, h + 0.006), (0, 0, h + 0.010), (w / 2 - 0.004, 0, h + 0.006), (w / 2 + 0.006, 0, h * 0.5), (w / 2 + 0.004, 0, 0.0)], 0.030, (0, 1, 0), tie, 0.003))
    root.append(ribbon("TieB", [(0, -d / 2 - 0.004, 0.0), (0, -d / 2 - 0.006, h * 0.5), (0, -d / 2 + 0.004, h + 0.006), (0, 0, h + 0.011), (0, d / 2 - 0.004, h + 0.006), (0, d / 2 + 0.006, h * 0.5), (0, d / 2 + 0.004, 0.0)], 0.030, (1, 0, 0), tie, 0.003))
    b = bow((0, 0, 0), 0.75)
    for o in b:
        o.data.transform(Matrix.Translation((0, 0, h + 0.03)) @ Matrix.Rotation(math.radians(-68), 4, "X"))
        if tie is not M_RIBBON:
            o.data.materials[0] = tie
    root += b
    for o in root:
        o.data.transform(Matrix.Translation(o.location)); o.location = (0, 0, 0)
        o.data.transform(Matrix.Translation((x, y, z)) @ Matrix.Rotation(yaw, 4, "Z"))
    return root


def presents():
    parts = parcel(0.46, 0.34, 0.24, (0, 0, 0), 0.2, M_KRAFT, M_RIBBON)
    parts += parcel(0.30, 0.28, 0.20, (0.02, 0.01, 0.245), -0.35, M_CREAM, M_RIBBON)
    parts += parcel(0.26, 0.40, 0.15, (0.47, -0.10, 0), 0.7, M_RED_VELVET, M_CREAM)
    parts += parcel(0.22, 0.22, 0.22, (-0.40, -0.18, 0), 0.5, M_CREAM, M_TWINE)
    parts += parcel(0.34, 0.20, 0.10, (0.12, -0.40, 0), -0.2, M_KRAFT, M_TWINE)
    return group("presents", parts)


def sleigh():
    """One-horse sleigh, dash toward -Y, 2.3 m long."""
    parts = []
    for sx in (-1, 1):
        x = sx * 0.46
        run = [(x, 1.12, 0.06), (x, 0.9, 0.028), (x, 0.0, 0.025), (x, -0.85, 0.03), (x, -1.12, 0.10), (x, -1.32, 0.27), (x, -1.36, 0.46), (x, -1.26, 0.60), (x, -1.14, 0.58), (x, -1.12, 0.49)]
        parts.append(bent("Runner", run, [0.018] * len(run), M_IRON, 8))
        for y in (0.68, 0.05, -0.55):
            parts.append(bent("Stanchion", [(x, y, 0.03), (x * 0.97, y + 0.02, 0.20), (x * 0.86, y, 0.36)], [0.017, 0.013, 0.016], M_IRON, 8))
        parts.append(rod("Bench", (x * 0.86, 0.95, 0.36), (x * 0.86, -0.85, 0.36), 0.026, M_RED, 10))
    for y in (0.68, 0.05, -0.55):
        parts.append(rod("Cross", (-0.42, y, 0.355), (0.42, y, 0.355), 0.022, M_RED, 10))
    # The tub: swept side panels rising to the back and curling over the dash.
    prof = [(-1.02, 0.86, 0.40, 0.30), (-0.86, 0.66, 0.41, 0.34), (-0.60, 0.50, 0.42, 0.37), (-0.25, 0.54, 0.425, 0.38), (0.15, 0.74, 0.43, 0.38), (0.55, 1.00, 0.44, 0.38), (0.86, 1.20, 0.45, 0.42), (1.02, 1.28, 0.46, 0.60)]
    for sx in (-1, 1):
        v, f, u = [], [], []
        for i, (y, top, half, low) in enumerate(prof):
            for k in range(4):
                t = k / 3
                z = low + (top - low) * t
                v.append((sx * (half + 0.055 * t * t), y, z)); u.append((y * 0.8, z * 0.8))
        for i in range(len(prof) - 1):
            for k in range(3):
                a = i * 4 + k
                f.append((a, a + 1, a + 5, a + 4))
        o = raw("Side", v, f, u, M_RED)
        m = o.modifiers.new("t", "SOLIDIFY"); m.thickness = 0.028; m.offset = 0
        m = o.modifiers.new("s", "SUBSURF"); m.levels = 1
        apply_mods(o); parts.append(o)
        parts.append(bent("Rail", [(sx * (p[2] + 0.055), p[0], p[1] + 0.008) for p in prof], [0.017] * len(prof), M_BRASS, 8))
    def panel(name, pts, half, mat):
        v, f, u = [], [], []
        for i, (y, z) in enumerate(pts):
            for k, x in enumerate((-half, 0, half)):
                v.append((x, y, z)); u.append((x * 0.8, i * 0.2))
        for i in range(len(pts) - 1):
            for k in range(2):
                a = i * 3 + k; f.append((a, a + 1, a + 4, a + 3))
        o = raw(name, v, f, u, mat)
        m = o.modifiers.new("t", "SOLIDIFY"); m.thickness = 0.028; m.offset = 0
        apply_mods(o); return o
    parts.append(panel("Dash", [(-0.55, 0.39), (-0.80, 0.40), (-0.96, 0.52), (-1.02, 0.70), (-1.02, 0.84), (-1.08, 0.95), (-1.18, 0.98)], 0.44, M_RED))
    parts.append(panel("Floor", [(-0.60, 0.385), (0.30, 0.385), (0.95, 0.40)], 0.43, M_WOOD))
    parts.append(panel("Back", [(0.93, 0.42), (1.00, 0.70), (1.05, 1.00), (1.09, 1.26)], 0.47, M_RED))
    seat = block("Seat", (0.86, 0.50, 0.14), (0, 0.64, 0.72), M_RED_VELVET, 0.05, uv=2.0, cuts=2)
    parts.append(seat)
    parts.append(block("SeatBox", (0.84, 0.44, 0.28), (0, 0.66, 0.52), M_RED, 0.008))
    parts.append(block("SeatBack", (0.84, 0.13, 0.44), (0, 0.92, 0.98), M_RED_VELVET, 0.05, rot=(-8, 0, 0), uv=2.0, cuts=2))
    # A full sack and parcels on the floor, snow lying where nobody has sat.
    sack = ball("Sack", (0.02, 0.62, 1.02), (0.30, 0.26, 0.30), M_SACK, 0.20, 4, 6, 2.5)
    parts.append(sack)
    parts.append(bent("SackNeck", [(0.03, 0.60, 1.25), (0.05, 0.57, 1.33), (0.09, 0.52, 1.42)], [0.11, 0.055, 0.10], M_SACK, 14))
    parts.append(ribbon("SackTie", [(0.05 + math.cos(math.tau * i / 14) * 0.064, 0.57 + math.sin(math.tau * i / 14) * 0.064, 1.33) for i in range(15)], 0.03, (0, 0, 1), M_RIBBON, 0.006))
    parts += parcel(0.30, 0.26, 0.22, (-0.18, -0.12, 0.40), 0.3, M_KRAFT, M_RIBBON)
    parts += parcel(0.24, 0.24, 0.16, (0.17, -0.22, 0.40), -0.4, M_CREAM, M_RIBBON)
    parts.append(ball("SnowBack", (0, 1.08, 1.27), (0.44, 0.06, 0.035), M_SNOW, 0.35, 3, 2))
    parts.append(ball("SnowDash", (0, -1.12, 0.985), (0.40, 0.09, 0.03), M_SNOW, 0.35, 3, 7))
    for sx in (-1, 1):
        pole = [(sx * 0.36, -0.85, 0.36), (sx * 0.42, -1.35, 0.42), (sx * 0.38, -2.1, 0.62), (sx * 0.33, -2.9, 0.80)]
        parts.append(bent("Shaft", pole, [0.022, 0.022, 0.020, 0.015], M_RED, 8))
    return group("sleigh", parts)


def rocket_rack():
    """A trough of seven black-powder rockets on sticks, leaning back, front toward -Y."""
    parts = []
    for y, z in ((-0.12, 0.62), (0.16, 0.30)):
        parts.append(block("Rail", (1.9, 0.045, 0.10), (0, y, z), M_WOOD, 0.006, warp=0.004, uv=1.5))
    for sx in (-1, 1):
        parts.append(block("Leg", (0.07, 0.07, 0.86), (sx * 0.9, -0.10, 0.40), M_WOOD, 0.006, (0, 0, 0), uv=1.5))
        parts.append(block("LegBack", (0.07, 0.07, 0.72), (sx * 0.9, 0.24, 0.30), M_WOOD, 0.006, (-24, 0, 0), uv=1.5))
    cols = [M_RIBBON, M_CREAM, M_RED_VELVET, M_CREAM, M_RIBBON, M_CREAM, M_RED_VELVET]
    for i in range(7):
        x = -0.72 + i * 0.24
        big = 1.25 if i == 3 else 1.0
        d = Vector((rnd.uniform(-0.03, 0.03), -0.24, 1.0)).normalized()
        foot = Vector((x, 0.16, 0.05))
        parts.append(rod("Stick", tuple(foot), tuple(foot + d * 1.32), 0.008, M_WOOD, 6))
        base = foot + d * 0.98 + Vector((0, -0.045 * big, 0))
        q = d.to_track_quat("Z", "Y").to_matrix().to_4x4()
        r, L = 0.036 * big, 0.36 * big
        tube = lathe("Rocket", [(0, 0), (r * 0.8, 0), (r, 0.008), (r, L), (r * 0.9, L)], cols[i], 20)
        band = lathe("Band", [(r * 1.01, L * 0.42), (r * 1.05, L * 0.43), (r * 1.05, L * 0.57), (r * 1.01, L * 0.58)], M_BRASS if i == 3 else (M_CREAM if cols[i] is not M_CREAM else M_RIBBON), 20)
        cone = lathe("Cone", [(r * 1.18, L), (r * 1.12, L + 0.004), (r * 0.55, L + 0.075 * big), (0, L + 0.15 * big)], M_RIBBON if cols[i] is M_CREAM else M_CREAM, 20)
        for o in (tube, band, cone):
            o.data.transform(Matrix.Translation(base) @ q); parts.append(o)
        parts.append(bent("Fuse", [tuple(base), tuple(base + Vector((0.01, -0.03, -0.05))), tuple(base + Vector((-0.01, -0.02, -0.12)))], [0.0035, 0.0032, 0.003], M_TWINE, 5))
    parts.append(block("Board", (0.62, 0.022, 0.24), (0, -0.155, 0.44), M_CREAM, 0.004, (6, 0, 0), uv=2.0))
    curve = bpy.data.curves.new("Year", "FONT"); curve.body = "1892"; curve.size = 0.24; curve.align_x = "CENTER"; curve.align_y = "CENTER"; curve.extrude = 0.002
    t = bpy.data.objects.new("Year", curve); bpy.context.scene.collection.objects.link(t)
    bpy.context.view_layer.objects.active = t
    bpy.ops.object.select_all(action="DESELECT"); t.select_set(True)
    bpy.ops.object.convert(target="MESH")
    t = bpy.context.view_layer.objects.active
    t.data.materials.clear(); t.data.materials.append(M_RIBBON)
    t.data.transform(Matrix.Translation((0, -0.170, 0.44)) @ Matrix.Rotation(math.radians(96), 4, "X"))
    parts.append(t)
    return group("rocket_rack", parts)


def drift(name, L, W, H, seed):
    """Wind-packed snow against a wall: the high side is +Y, the edges run out to nothing."""
    nx, ny = 28, 12
    v, f, u = [], [], []
    for j in range(ny + 1):
        for i in range(nx + 1):
            s, t = i / nx, j / ny
            x, y = (s - 0.5) * L, (t - 1.0) * W
            e = math.sin(math.pi * s) ** 0.55
            h = H * e * t ** 1.7 * (0.8 + 0.5 * noise.noise(Vector((x * 0.9, y * 0.9, seed)))) + 0.03 * e * noise.noise(Vector((x * 3, y * 3, seed)))
            edge = min(s, 1 - s, t * 0.8)
            v.append((x, y + 0.12 * noise.noise(Vector((x * 1.3, seed, 0))) * (1 - t), h - 0.05 * max(0.0, 1 - edge * 14)))
            u.append((x * 0.7, y * 0.7))
    for j in range(ny):
        for i in range(nx):
            a = j * (nx + 1) + i
            f.append((a, a + 1, a + nx + 2, a + nx + 1))
    return group(name, [raw("Drift", v, f, u, M_SNOW)])


def icicles():
    """Two metres of eave ice along X, hanging from z 0."""
    parts = []
    x = -1.0
    while x < 1.0:
        l = rnd.uniform(0.05, 0.16) if rnd.random() < 0.72 else rnd.uniform(0.18, 0.36)
        r = 0.008 + l * 0.055
        pr = [(0, -l)] + [(r * (k / 7) ** 0.8 * (1 + 0.10 * math.sin(k * 2.4 + x * 9)), -l + l * k / 7) for k in range(1, 8)]
        parts.append(lathe("Icicle", pr, M_ICE, 7, at=(x, rnd.uniform(-0.012, 0.012), 0)))
        x += r * rnd.uniform(1.5, 4.2)
    return group("icicles", parts)


def window_candle():
    return group("window_candle", candle((0, 0, 0.012), 0.16, 0.017))


roots = [pine_tree(), tree_star(), keep_wren(), keep_sheriff(), keep_piano(), keep_child(), keep_sandoval(), keep_mara(), garland(), wreath(),
         snowman(), presents(), sleigh(), rocket_rack(), drift("drift_a", 4.2, 1.5, 0.52, 1.0), drift("drift_b", 2.6, 1.0, 0.34, 7.0), icicles(), window_candle()]

# One mesh per material inside each prop keeps the draw count down.
for root in roots:
    by = {}
    for o in list(root.children):
        by.setdefault(o.data.materials[0].name, []).append(o)
    for mat, objs in by.items():
        bpy.ops.object.select_all(action="DESELECT")
        for o in objs:
            o.select_set(True)
        bpy.context.view_layer.objects.active = objs[0]
        bpy.ops.object.transform_apply(location=True, rotation=True, scale=True)
        if len(objs) > 1:
            bpy.ops.object.join()
        bpy.context.view_layer.objects.active.name = root.name + "_" + mat
    print(root.name, sum(len(o.data.polygons) for o in root.children), "faces", len(root.children), "materials")

OUT = os.path.join(PROJECT, "assets", "models", "town", "winter.glb")
bpy.ops.export_scene.gltf(filepath=OUT, export_format="GLB", export_apply=True, export_yup=True, export_image_format="AUTO")

if len(argv) > 1:     # a contact sheet to look at
    for i, root in enumerate(roots):
        root.location = ((i % 9) * 3.0, (i // 9) * 7.0, 0)
        if root.name.startswith(("keep_", "window", "tree_star")):
            root.scale = (6, 6, 6) if root.name != "tree_star" else (2, 2, 2)
            root.location.z = 1.2
        if root.name in ("garland", "icicles", "wreath"):
            root.location.z = 1.4
    sc = bpy.context.scene
    cam = bpy.data.objects.new("Cam", bpy.data.cameras.new("Cam")); sc.collection.objects.link(cam); sc.camera = cam
    cam.location = (12, -19, 9); cam.rotation_euler = ((Vector((12, 3.5, 1.6)) - cam.location).to_track_quat("-Z", "Y")).to_euler(); cam.data.angle = 1.25
    sun = bpy.data.objects.new("Sun", bpy.data.lights.new("Sun", "SUN")); sun.data.energy = 3; sun.rotation_euler = (0.9, 0.2, 0.5); sc.collection.objects.link(sun)
    sc.world = bpy.data.worlds.new("W"); sc.world.color = (0.28, 0.3, 0.34)
    bpy.ops.mesh.primitive_plane_add(size=120, location=(0, 0, -0.01))
    bpy.context.object.data.materials.append(flat("ground", (0.2, 0.12, 0.08), 0.9))
    sc.render.resolution_x, sc.render.resolution_y = 1900, 1000
    try:
        sc.render.engine = "BLENDER_EEVEE"
    except TypeError:
        sc.render.engine = "BLENDER_EEVEE_NEXT"
    sc.render.filepath = argv[1]
    bpy.ops.render.render(write_still=True)
print("EXPORTED", len(roots))
