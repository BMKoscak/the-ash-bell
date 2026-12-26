"""Red Hollow's storefronts, built headless in Blender:

  blender -b --factory-startup -P tools/blender/build_town.py -- <project_dir>

Writes assets/models/town/red_hollow_town.glb with one root per building. Every building has its
origin on the ground at the centre of its footprint, its front toward Blender -Y (Godot +Z),
and an empty "<name>_sign" at the centre of its sign board, facing out.
Real geometry everywhere: overlapping clapboard rows cut around openings, cased windows with
sashes, glass and a dark or lamplit room behind, panelled doors, porches on posts with corbels,
balconies with balustrades, false fronts with bracketed cornices, gable roofs and stovepipes.
"""
import bpy, bmesh, sys, os, math, random
from mathutils import Vector, Matrix, noise
import numpy as np

argv = sys.argv[sys.argv.index("--") + 1:]
PROJ = argv[0]
TEX = os.path.join(PROJ, "assets", "textures", "pbr")
OUT = os.path.join(PROJ, "assets", "models", "town")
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


_shared = {}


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
    # Roughness and normal maps are shared between every tint of one texture.
    for key, sock in (("rough", "Roughness"), ("nor", "Normal")):
        k = folder + key
        if k not in _shared:
            _shared[k] = _img(os.path.join(out, key + ".jpg"), size, True)
        t = nt.nodes.new("ShaderNodeTexImage"); t.image = _shared[k]
        if key == "rough":
            nt.links.new(t.outputs["Color"], bsdf.inputs["Roughness"])
        else:
            nm = nt.nodes.new("ShaderNodeNormalMap")
            nt.links.new(t.outputs["Color"], nm.inputs["Color"])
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


def wallpaper():
    """Saloon paper: dark red damask gone brown, drawn here so it belongs to nobody."""
    n = 512
    y, x = np.mgrid[0:n, 0:n] / n * 2 * math.pi
    lat = np.cos(x * 2) + np.cos(y * 2 + math.pi * (np.sin(x) > 0))
    a = np.cos(x * 4) * np.cos(y * 4) + 0.6 * np.cos(x * 8 + np.sin(y * 4) * 1.6) * np.cos(y * 6) + 0.5 * lat
    motif = 1 / (1 + np.exp(-(a - 0.35) * 9))
    stripe = (np.abs(np.sin(x * 2)) > 0.985) * 0.5
    rng = np.random.default_rng(7)
    grime = np.zeros((n, n))
    for k in range(26):
        fx, fy = rng.integers(-7, 8, 2); grime += np.sin(x * fx + y * fy + rng.random() * 6.28) / (1 + math.hypot(fx, fy))
    grime = 0.5 + 0.22 * grime + 0.18 * (rng.random((n, n)) - 0.5)
    base, ink = np.array([.20, .035, .03]), np.array([.36, .12, .06])
    c = base + (ink - base) * np.clip(motif + stripe, 0, 1)[..., None]
    c *= (0.72 + 0.4 * grime)[..., None]
    px = np.ones((n, n, 4), np.float32); px[..., :3] = np.clip(c, 0, 1) ** (1 / 2.2)
    im = bpy.data.images.new("saloon_paper", n, n); im.pixels.foreach_set(px.ravel()); im.update(); im.pack()
    m = flat("saloon_paper", (1, 1, 1), 0.82)
    nt = m.node_tree; t = nt.nodes.new("ShaderNodeTexImage"); t.image = im
    nt.links.new(t.outputs["Color"], next(n for n in nt.nodes if n.type == "BSDF_PRINCIPLED").inputs["Base Color"])
    return m


M_PAPER = wallpaper()
PAINTS = {
    "oxblood": pbr("paint_oxblood", "distressed_painted_planks", (0.78, 0.42, 0.34), 0.55),
    "bone": pbr("paint_bone", "distressed_painted_planks", (1.0, 0.94, 0.84), 0.25),
    "ochre": pbr("paint_ochre", "distressed_painted_planks", (0.95, 0.74, 0.45), 0.5),
    "sage": pbr("paint_sage", "distressed_painted_planks", (0.70, 0.76, 0.66), 0.35),
    "raw": pbr("raw_siding", "planks_brown_10", (0.92, 0.86, 0.80)),
    "grey": pbr("weathered_grey", "planks_brown_10", (0.74, 0.72, 0.70), 0.35),
}
M_TRIM_DARK = pbr("trim_dark", "planks_brown_10", (0.48, 0.40, 0.34))
M_TRIM_LIGHT = pbr("trim_light", "distressed_painted_planks", (0.92, 0.88, 0.80), 0.2)
M_DECK = pbr("boardwalk", "planks_brown_10", (0.78, 0.70, 0.62))
M_ROOF_IRON = pbr("roof_iron", "corrugated_iron_02", (0.62, 0.46, 0.36), 0.7, 0.5)
M_ROOF_WOOD = pbr("roof_shakes", "old_wood_floor", (0.52, 0.46, 0.42), 0.6)
M_STONE = pbr("foundation_stone", "red_sandstone_wall", (0.85, 0.78, 0.70), 0.7)
M_IRON = flat("black_iron", (0.05, 0.045, 0.04), 0.55, 0.8)
M_BRASS = flat("door_brass", (0.55, 0.40, 0.18), 0.35, 1.0)
M_GLASS = flat("window_glass", (0.025, 0.03, 0.032), 0.04, 0.0)
M_ROOM = flat("dark_room", (0.018, 0.014, 0.011), 1.0)
M_CLEAR = flat("window_pane_clear", (0.30, 0.33, 0.33), 0.04)
next(n for n in M_CLEAR.node_tree.nodes if n.type == "BSDF_PRINCIPLED").inputs["Alpha"].default_value = 0.22
M_CLEAR.surface_render_method = "BLENDED"
M_LIT = flat("lamplit_room", (0.25, 0.12, 0.05), 0.9, 0.0, (1.0, 0.52, 0.22), 2.2)
M_FLOOR = pbr("room_floor", "raw_wooden_floor_01", (0.33, 0.25, 0.19), 0.8)
M_BOARDS = pbr("room_boards", "raw_plank_wall", (0.66, 0.56, 0.47), 0.7)
M_PLASTER = pbr("room_plaster", "clay_plaster", (0.80, 0.72, 0.60), 0.5)
M_SIGN = pbr("sign_board", "distressed_painted_planks", (0.30, 0.24, 0.20), 0.5)


# ---------------------------------------------------------------- geometry kernel
class Builder:
    """Collects faces per material into one bmesh; one mesh object per building."""

    def __init__(self, name):
        self.name = name
        self.bm = bmesh.new()
        self.uv = self.bm.loops.layers.uv.new("UVMap")
        self.mats = []

    def mi(self, mat):
        if mat not in self.mats:
            self.mats.append(mat)
        return self.mats.index(mat)

    def quad(self, pts, uvs, mat):
        vs = [self.bm.verts.new(p) for p in pts]
        f = self.bm.faces.new(vs)
        f.material_index = self.mi(mat)
        f.smooth = False
        # The painted-plank scan has its boards standing up; every other wood lies along U.
        upright = mat.name.startswith(("paint_", "trim_light", "sign_board"))
        for lp, uv in zip(f.loops, uvs):
            lp[self.uv].uv = (uv[1], uv[0]) if upright else uv
        return f

    def box(self, c, size, mat, rot=None, grain=None, uv_off=(0.0, 0.0), rough=0.0, seed=0):
        """Axis box `size` centred at `c` (optionally rotated by matrix `rot`). UV grain follows
        the longest axis so wood runs along each member."""
        c = Vector(c); sx, sy, sz = size
        R = rot if rot is not None else Matrix.Identity(3)
        L = max(size)
        g = grain if grain is not None else [sx, sy, sz].index(L)
        hx, hy, hz = sx / 2, sy / 2, sz / 2
        corners = {}
        for ix in (-1, 1):
            for iy in (-1, 1):
                for iz in (-1, 1):
                    p = Vector((ix * hx, iy * hy, iz * hz))
                    if rough:
                        p += Vector((noise.noise(p * 7 + Vector((seed, 0, 0))), noise.noise(p * 7 + Vector((0, seed, 0))), 0)) * rough
                    corners[ix, iy, iz] = c + R @ p
        faces = [((1, -1, -1), (1, 1, -1), (1, 1, 1), (1, -1, 1)), ((-1, 1, -1), (-1, -1, -1), (-1, -1, 1), (-1, 1, 1)),
                 ((1, 1, -1), (-1, 1, -1), (-1, 1, 1), (1, 1, 1)), ((-1, -1, -1), (1, -1, -1), (1, -1, 1), (-1, -1, 1)),
                 ((-1, -1, 1), (1, -1, 1), (1, 1, 1), (-1, 1, 1)), ((-1, 1, -1), (1, 1, -1), (1, -1, -1), (-1, -1, -1))]
        for f in faces:
            pts = [corners[k] for k in f]
            uvs = []
            for k in f:
                loc = [k[0] * hx, k[1] * hy, k[2] * hz]
                a = loc[g]
                others = [loc[i] for i in range(3) if i != g]
                b = others[0] + others[1]
                uvs.append((a * 0.5 + uv_off[0], b * 0.5 + uv_off[1]))
            self.quad(pts, uvs, mat)

    def finish(self):
        me = bpy.data.meshes.new(self.name)
        bmesh.ops.remove_doubles(self.bm, verts=self.bm.verts, dist=0.0005)
        self.bm.to_mesh(me); self.bm.free()
        for m in self.mats:
            me.materials.append(m)
        o = bpy.data.objects.new(self.name, me)
        bpy.context.scene.collection.objects.link(o)
        return o


class Wall:
    """A wall frame: origin O, U along the wall (viewer's right from outside), V up, N out."""

    def __init__(self, O, U, V=(0, 0, 1)):
        self.O, self.U, self.V = Vector(O), Vector(U), Vector(V)
        self.N = self.U.cross(self.V)

    def p(self, u, v, n=0.0):
        return self.O + self.U * u + self.V * v + self.N * n

    def rot(self):
        return Matrix((self.U, self.N, self.V)).transposed()   # local x=U, y=N, z=V

    def box(self, B, u0, u1, v0, v1, n0, n1, mat, **kw):
        c = self.p((u0 + u1) / 2, (v0 + v1) / 2, (n0 + n1) / 2)
        B.box(c, (abs(u1 - u0), abs(n1 - n0), abs(v1 - v0)), mat, rot=self.rot(), **kw)


BOARD = 0.165
LAP = 0.022


def siding(B, W, w, top, openings, mat, rnd, breaks=(), v_start=0.0):
    """Clapboard rows from v_start up to top(u), cut around openings (snapped to rows)."""
    vmax = max(top(u) for u in [0.0, w] + list(breaks))
    rows = int(math.ceil((vmax - v_start) / BOARD))
    cuts = sorted(set([0.0, w] + list(breaks) + [x for o in openings for x in (o[0], o[1])]))
    cuts = [c for c in cuts if 0.0 <= c <= w]
    for k in range(rows):
        v0 = v_start + k * BOARD
        v1 = v0 + BOARD
        # One whole board of the scan per clapboard, never a joint across it.
        painted = mat.name.startswith("paint_")
        pick = rnd.random()
        band = int(pick * 14) / 14 + 0.005 if painted else int(pick * 5) * 0.2 + 0.03
        tall = 0.061 if painted else 0.14
        shift = rnd.random() * 4.0
        # Split further wherever the top line crosses this row, so boards follow the gable.
        segs = []
        for a, b in zip(cuts[:-1], cuts[1:]):
            pts = [a, b]
            ta_, tb_ = top(a), top(b)
            if abs(tb_ - ta_) > 1e-6:
                for lvl in (v0, v1):
                    t = (lvl - ta_) / (tb_ - ta_)
                    if 0.0 < t < 1.0:
                        pts.append(a + (b - a) * t)
            pts.sort()
            segs += list(zip(pts[:-1], pts[1:]))
        for a, b in segs:
            if b - a < 0.005:
                continue
            m = (a + b) / 2
            if top(m) <= v0 + 0.002:
                continue
            if any(o[0] <= m <= o[1] and v1 > o[2] + 0.01 and v0 < o[3] - 0.01 for o in openings):
                continue
            ta, tb = min(v1, top(a)), min(v1, top(b))
            ta, tb = max(ta, v0), max(tb, v0)
            uv = lambda u, v: (u * 0.45 + shift, band + (v - v0) / BOARD * tall)
            B.quad([W.p(a, v0, LAP), W.p(b, v0, LAP), W.p(b, tb, 0.0), W.p(a, ta, 0.0)],
                   [uv(a, v0), uv(b, v0), uv(b, tb), uv(a, ta)], mat)
            B.quad([W.p(a, v0, 0.0), W.p(b, v0, 0.0), W.p(b, v0, LAP), W.p(a, v0, LAP)],
                   [uv(a, v0), uv(b, v0), uv(b, v0 + 0.01), uv(a, v0 + 0.01)], mat)


def snap(v0, v1, v_start=0.0):
    a = v_start + math.floor((v0 - v_start) / BOARD + 0.001) * BOARD
    b = v_start + math.ceil((v1 - v_start) / BOARD - 0.001) * BOARD
    return a, b


def window(B, W, u, v0, w, h, trim, lit, shutters=None, panes=(2, 2), rnd=None, clear=False):
    """Cased double-hung window centred at u, sill at v0. Returns its opening rect."""
    u0, u1 = u - w / 2, u + w / 2
    sv0, sv1 = snap(v0, v0 + h)
    # Room behind the glass, the jambs, then the casing proud of the siding.
    deep = -WALL if clear else -0.74
    if not clear:
        W.box(B, u0, u1, sv0, sv1, -0.75, -0.74, M_LIT if lit else M_ROOM)
    jamb = trim if clear else M_ROOM
    for (a, b) in ((u0 - 0.01, u0), (u1, u1 + 0.01)):
        W.box(B, a, b, sv0, sv1, deep, 0.0, jamb)
    W.box(B, u0, u1, sv1 - 0.01, sv1, deep, 0.0, jamb)
    W.box(B, u0, u1, sv0, sv0 + 0.01, deep, 0.0, jamb)
    if clear:
        inner_casing(B, W, u0, u1, sv0, sv1, True)
    cw = 0.11
    W.box(B, u0 - cw, u0, sv0 - 0.02, sv1 + 0.02, 0.0, 0.045, trim)
    W.box(B, u1, u1 + cw, sv0 - 0.02, sv1 + 0.02, 0.0, 0.045, trim)
    W.box(B, u0 - cw - 0.03, u1 + cw + 0.03, sv1, sv1 + 0.16, 0.0, 0.05, trim)
    W.box(B, u0 - cw - 0.06, u1 + cw + 0.06, sv1 + 0.16, sv1 + 0.2, 0.0, 0.085, trim)
    W.box(B, u0 - cw - 0.05, u1 + cw + 0.05, sv0 - 0.06, sv0, -0.02, 0.09, trim)
    # Two sashes, each with muntins; glass sits behind.
    W.box(B, u0, u1, sv0, sv1, -0.09, -0.085, M_CLEAR if clear else M_GLASS)
    mid = (sv0 + sv1) / 2
    fr = 0.045
    for (a, b) in ((sv0, mid), (mid, sv1)):
        off = -0.05 if a == sv0 else -0.035
        W.box(B, u0, u1, a, a + fr, off - 0.03, off, trim)
        W.box(B, u0, u1, b - fr, b, off - 0.03, off, trim)
        W.box(B, u0, u0 + fr, a, b, off - 0.03, off, trim)
        W.box(B, u1 - fr, u1, a, b, off - 0.03, off, trim)
        for i in range(1, panes[0]):
            x = u0 + (u1 - u0) * i / panes[0]
            W.box(B, x - 0.012, x + 0.012, a, b, off - 0.025, off - 0.005, trim)
        for j in range(1, panes[1]):
            y = a + (b - a) * j / panes[1]
            W.box(B, u0, u1, y - 0.012, y + 0.012, off - 0.025, off - 0.005, trim)
    if shutters:
        for side in (-1, 1):
            su0 = u0 - cw - 0.02 - w / 2 if side < 0 else u1 + cw + 0.02
            ang = (rnd.random() - 0.5) * 0.0
            for k in range(int(h / 0.09)):
                vv = sv0 + 0.03 + k * 0.09
                W.box(B, su0, su0 + w / 2, vv, vv + 0.07, 0.03, 0.05, shutters)
            W.box(B, su0, su0 + 0.04, sv0, sv1, 0.02, 0.06, shutters)
            W.box(B, su0 + w / 2 - 0.04, su0 + w / 2, sv0, sv1, 0.02, 0.06, shutters)
    return (u0 - 0.0, u1 + 0.0, sv0, sv1)


WALL = 0.18      # outside boards to inside boards


def inner_casing(B, W, u0, u1, v0, v1, sill):
    n0, n1 = -WALL - 0.03, -WALL
    W.box(B, u0 - 0.1, u0, v0, v1, n0, n1, M_TRIM_DARK)
    W.box(B, u1, u1 + 0.1, v0, v1, n0, n1, M_TRIM_DARK)
    W.box(B, u0 - 0.13, u1 + 0.13, v1, v1 + 0.12, n0 - 0.01, n1, M_TRIM_DARK)
    if sill:
        W.box(B, u0 - 0.14, u1 + 0.14, v0 - 0.05, v0, n0 - 0.07, n1, M_TRIM_DARK)


def inner_wall(B, W, w, h, openings, mat, rnd, rail=1.0):
    """The room side of a wall: boards to a chair rail, `mat` above it, cut around openings."""
    n = -WALL
    lo, hi = WALL, w - WALL
    us = sorted(set([lo, hi] + [min(hi, max(lo, x)) for o in openings for x in (o[0], o[1])]))
    vs = sorted(set([0.0, rail, h] + [min(h, max(0.0, x)) for o in openings for x in (o[2], o[3])]))
    for a, b in zip(us[:-1], us[1:]):
        for c, d in zip(vs[:-1], vs[1:]):
            mu, mv = (a + b) / 2, (c + d) / 2
            if b - a < 0.002 or d - c < 0.002 or any(o[0] < mu < o[1] and o[2] < mv < o[3] for o in openings):
                continue
            low = mv < rail
            uv = (lambda u, v: (v * 0.5, u * 0.5)) if low else (lambda u, v: (u * (0.9 if mat is M_PAPER else 0.45), v * (0.9 if mat is M_PAPER else 0.45)))
            B.quad([W.p(b, c, n), W.p(a, c, n), W.p(a, d, n), W.p(b, d, n)], [uv(b, c), uv(a, c), uv(a, d), uv(b, d)], M_BOARDS if low else mat)
        mid = (a + b) / 2
        for v0, v1, t in ((0.0, 0.16, 0.025), (rail, rail + 0.07, 0.035), (h - 0.12, h, 0.04)):
            if not any(o[0] < mid < o[1] and o[2] < v1 and o[3] > v0 for o in openings):
                W.box(B, a, b, v0, v1, n - t, n, M_TRIM_DARK)


def upstairs_wall(B, W, w, openings, mat, rnd):
    up = Wall(W.O + W.V * STOREY, W.U)
    inner_wall(B, up, w, STOREY + 0.13, [(a, b, c - STOREY, d - STOREY) for a, b, c, d in openings if c > STOREY], mat, rnd, 0.9)


def around(iw, idp, hole):
    """The floor in rectangles, leaving the stairwell out."""
    x0, x1, y0, y1 = hole
    r = [(-iw / 2, x0, -idp / 2, idp / 2), (x0, x1, -idp / 2, y0), (x0, x1, y1, idp / 2), (x1, iw / 2, -idp / 2, idp / 2)]
    return [q for q in r if q[1] - q[0] > 0.02 and q[3] - q[2] > 0.02]


def doorway(B, W, u, w, h, trim, leaf, kind, v0=0.0):
    """An open way in: jambs through the wall and the leaves folded back inside. Batwings are
    separate swinging nodes, so this leaves their place empty."""
    u0, u1 = u - w / 2, u + w / 2
    sv1 = snap(v0, v0 + h)[1]
    for (a, b) in ((u0 - 0.01, u0), (u1, u1 + 0.01)):
        W.box(B, a, b, v0, sv1, -WALL, 0.0, trim)
    W.box(B, u0, u1, sv1 - 0.01, sv1, -WALL, 0.0, trim)
    W.box(B, u0, u1, v0 - 0.03, v0 + 0.012, -WALL, 0.06, M_TRIM_DARK)
    cw = 0.13
    W.box(B, u0 - cw, u0, v0, sv1 + 0.02, 0.0, 0.05, trim)
    W.box(B, u1, u1 + cw, v0, sv1 + 0.02, 0.0, 0.05, trim)
    W.box(B, u0 - cw - 0.04, u1 + cw + 0.04, sv1, sv1 + 0.2, 0.0, 0.06, trim)
    W.box(B, u0 - cw - 0.07, u1 + cw + 0.07, sv1 + 0.2, sv1 + 0.24, 0.0, 0.1, trim)
    inner_casing(B, W, u0, u1, v0, sv1, False)
    if kind != "batwing":
        leaves = 2 if w > 1.3 else 1
        lw = w / leaves - 0.02
        for i in range(leaves):
            # Folded flat against the inside wall, clear of the casing.
            a = u0 - 0.12 - lw if i == 0 else u1 + 0.12
            n1 = -WALL - 0.06
            W.box(B, a, a + lw, v0 + 0.015, sv1 - 0.02, n1 - 0.045, n1, leaf)
            for pv0, pv1 in ((v0 + 0.15, v0 + 0.85), (v0 + 1.0, sv1 - 0.2)):
                W.box(B, a + 0.1, a + lw - 0.1, pv0, pv1, n1 - 0.06, n1 - 0.045, M_GLASS if kind == "glazed" and pv0 > v0 + 0.5 else leaf)
            kx = a + 0.07 if i == 0 else a + lw - 0.07
            W.box(B, kx - 0.02, kx + 0.02, v0 + 1.0, v0 + 1.04, n1 - 0.1, n1 - 0.045, M_BRASS)
    return (u0, u1, v0, sv1)


def door(B, W, u, w, h, trim, leaf, kind="panel", v0=0.0):
    u0, u1 = u - w / 2, u + w / 2
    sv0, sv1 = snap(v0, v0 + h)
    sv0 = v0
    deep = -0.13 if kind == "shut" else -0.89      # shut: a real room behind it, so no dark box
    W.box(B, u0, u1, sv0, sv1, deep - 0.01, deep, M_ROOM)
    for (a, b) in ((u0 - 0.01, u0), (u1, u1 + 0.01)):
        W.box(B, a, b, sv0, sv1, deep, 0.0, M_ROOM)
    W.box(B, u0, u1, sv1 - 0.01, sv1, deep, 0.0, M_ROOM)
    cw = 0.13
    W.box(B, u0 - cw, u0, sv0, sv1 + 0.02, 0.0, 0.05, trim)
    W.box(B, u1, u1 + cw, sv0, sv1 + 0.02, 0.0, 0.05, trim)
    W.box(B, u0 - cw - 0.04, u1 + cw + 0.04, sv1, sv1 + 0.2, 0.0, 0.06, trim)
    W.box(B, u0 - cw - 0.07, u1 + cw + 0.07, sv1 + 0.2, sv1 + 0.24, 0.0, 0.1, trim)
    if kind == "batwing":
        for side in (-1, 1):
            a, b = (u0, u - 0.02) if side < 0 else (u + 0.02, u1)
            W.box(B, a, b, sv0 + 0.45, sv0 + 1.55, -0.06, -0.03, leaf)
            for k in range(6):
                vv = sv0 + 0.62 + k * 0.14
                W.box(B, a + 0.05, b - 0.05, vv, vv + 0.09, -0.03, -0.015, trim)
        return (u0, u1, sv0, sv1)
    leaves = 2 if w > 1.3 else 1
    for i in range(leaves):
        a = u0 + (u1 - u0) * i / leaves
        b = u0 + (u1 - u0) * (i + 1) / leaves
        W.box(B, a + 0.005, b - 0.005, sv0, sv1, -0.07, -0.03, leaf)
        # Raised panels: two low, a glazed or solid upper.
        pw = (b - a) - 0.2
        for (pv0, pv1) in ((sv0 + 0.15, sv0 + 0.85), (sv0 + 1.0, sv1 - 0.15)):
            W.box(B, a + 0.1, a + 0.1 + pw, pv0, pv1, -0.03, -0.012, leaf if pv1 - pv0 < 0.8 or kind != "glazed" else M_GLASS)
        kx = b - 0.09 if i == 0 else a + 0.09
        W.box(B, kx - 0.02, kx + 0.02, sv0 + 1.0, sv0 + 1.04, -0.03, 0.02, M_BRASS)
    return (u0, u1, sv0, sv1)


def roof_plane(B, p0, p1, p2, p3, mat, thick=0.07):
    """A roof slab from four top corners (eave-left, eave-right, ridge-right, ridge-left)."""
    p0, p1, p2, p3 = map(Vector, (p0, p1, p2, p3))
    n = (p1 - p0).cross(p3 - p0).normalized()
    if n.z < 0:
        n = -n
    L = (p1 - p0).length
    S = (p3 - p0).length
    uv = [(0, 0), (L / 2.0, 0), (L / 2.0, S / 2.0), (0, S / 2.0)]
    B.quad([p0, p1, p2, p3], uv, mat)
    d = n * -thick
    B.quad([p3 + d, p2 + d, p1 + d, p0 + d], uv, mat)
    for a, b in ((p0, p1), (p1, p2), (p2, p3), (p3, p0)):
        B.quad([a, b, b + d, a + d], [(0, 0), ((b - a).length / 2, 0), ((b - a).length / 2, 0.04), (0, 0.04)], M_TRIM_DARK)


def tube(B, pts, r, mat, seg=10):
    for a, b in zip(pts[:-1], pts[1:]):
        a, b = Vector(a), Vector(b)
        d = b - a
        q = d.normalized().to_track_quat("Z", "Y").to_matrix()
        ring = lambda c, i: c + q @ Vector((math.cos(2 * math.pi * i / seg) * r, math.sin(2 * math.pi * i / seg) * r, 0))
        for i in range(seg):
            B.quad([ring(a, i), ring(a, i + 1), ring(b, i + 1), ring(b, i)], [(i / seg, 0), ((i + 1) / seg, 0), ((i + 1) / seg, d.length), (i / seg, d.length)], mat)
        cap = [ring(b, i) for i in range(seg)]
        vs = [B.bm.verts.new(p) for p in cap]
        f = B.bm.faces.new(vs); f.material_index = B.mi(mat)


# ---------------------------------------------------------------- one building
STOREY = 3.3
CEIL = 3.12
M_WALLS = {"saloon": M_PAPER, "store": M_BOARDS, "jail": M_PLASTER}


def building(spec):
    rnd = random.Random(spec["seed"])
    name = spec["name"]
    Wd, D = spec["W"], spec["D"]
    storeys = spec.get("storeys", 1)
    base = 0.32
    wall_h = storeys * STOREY + 0.25
    pitch = spec.get("pitch", 0.28)
    ridge = wall_h + (Wd / 2) * pitch
    ff = spec.get("false_front")
    Hf = max(ff, ridge + 0.35) if ff else None
    paint = PAINTS[spec["paint"]]
    trim = M_TRIM_LIGHT if spec.get("trim", "light") == "light" else M_TRIM_DARK
    leaf = M_TRIM_DARK
    roof_mat = M_ROOF_IRON if spec.get("roof", "iron") == "iron" else M_ROOF_WOOD
    B = Builder(name + "_mesh")
    O = Vector((0, 0, base))

    # Stone footing and a sill beam.
    B.box((0, 0, base / 2 - 0.06), (Wd + 0.12, D + 0.12, base + 0.12), M_STONE, rough=0.0)
    front = Wall(O + Vector((-Wd / 2, -D / 2, 0)), (1, 0, 0))
    right = Wall(O + Vector((Wd / 2, -D / 2, 0)), (0, 1, 0))
    left = Wall(O + Vector((-Wd / 2, D / 2, 0)), (0, -1, 0))
    back = Wall(O + Vector((Wd / 2, D / 2, 0)), (-1, 0, 0))

    # ---- front openings
    room = spec.get("room")
    upper = room and spec.get("upper")          # the rooms go up a floor: clear glass there too
    hole = spec.get("hole")                      # stairwell: x0, x1, y0, y1
    RB = Builder(name + "_room")     # indoors is its own mesh: the weather only gets at the outside
    fo = []
    lit_p = spec.get("lit", 0.5)
    doors = spec.get("doors", [("panel", 0.5, 1.2)])
    for (kind, uf, dw) in doors:
        fo.append((doorway if room else door)(B, front, Wd * uf, dw, 2.35, trim, leaf, kind))
    for s in range(storeys):
        v = s * STOREY + 0.95
        xs = spec.get("front_windows", [[0.18, 0.82]] * storeys)[s]
        for uf in xs:
            fo.append(window(B, front, Wd * uf, v, spec.get("win_w", 1.0), 1.55, trim, rnd.random() < lit_p,
                             M_TRIM_DARK if spec.get("shutters") else None, spec.get("panes", (2, 2)), rnd, bool(room) and (s == 0 or bool(upper))))
    if spec.get("big_door"):
        fo.append(door(B, front, Wd / 2, spec["big_door"][0], spec["big_door"][1], trim, leaf, "panel"))

    if Hf:
        ftop = lambda u: Hf
        fbreaks = ()
    else:
        ftop = lambda u: wall_h + pitch * (Wd / 2 - abs(u - Wd / 2))
        fbreaks = (Wd / 2,)
    siding(B, front, Wd, ftop, fo, paint, rnd, fbreaks)
    btop = lambda u: wall_h + pitch * (Wd / 2 - abs(u - Wd / 2))
    bo = [door(B, back, Wd * 0.3, 0.95, 2.2, trim, leaf, "shut" if room else "panel")] if spec.get("back_door", True) else []
    if room and bo:
        u0, u1, v0, v1 = bo[0]
        inner_casing(RB, back, u0, u1, v0, v1, False)
        back.box(RB, u0, u1, v0, v1, -WALL - 0.01, -WALL + 0.03, leaf, grain=2)
        for a, b in ((v0 + 0.15, v0 + 0.85), (v0 + 1.0, v1 - 0.15)):
            back.box(RB, u0 + 0.12, u1 - 0.12, a, b, -WALL - 0.025, -WALL, leaf, grain=2)
        back.box(RB, u0 + 0.06, u0 + 0.1, v0 + 1.0, v0 + 1.05, -WALL - 0.07, -WALL, M_BRASS)
    for s in range(storeys):
        bo.append(window(B, back, Wd * 0.7, s * STOREY + 0.95, 0.9, 1.4, trim, rnd.random() < lit_p * 0.6, None, (2, 2), rnd, bool(room) and (s == 0 or bool(upper))))
    siding(B, back, Wd, btop, bo, paint, rnd, (Wd / 2,))
    for side in (left, right):
        so = []
        n_side = max(1, int(D / 3.6))
        which = "left" if side is left else "right"
        for (kind, uf, dw) in spec.get("side_doors", {}).get(which, []):
            so.append(doorway(B, side, D * uf, dw, 2.35, trim, leaf, kind))
        if "side_windows" in spec:
            for (s, uf, ww) in spec["side_windows"].get(which, []):
                so.append(window(B, side, D * uf, s * STOREY + 1.0, ww, 1.45, trim, False, None, (2, 2), rnd, True))
        for s in range(0 if "side_windows" in spec else storeys):
            for k in range(n_side):
                uf = (k + 0.5) / n_side
                if rnd.random() < 0.8:
                    so.append(window(B, side, D * uf, s * STOREY + 1.0, 0.85, 1.45, trim, rnd.random() < lit_p * 0.7, None, (2, 2), rnd, bool(room) and s == 0))
        siding(B, side, D, lambda u: wall_h, so, paint, rnd)
        if room:
            inner_wall(RB, side, D, CEIL, so, M_WALLS[room], rnd)
            if upper: upstairs_wall(RB, side, D, so, M_WALLS[room + "_up"], rnd)
    if room:
        inner_wall(RB, front, Wd, CEIL, fo, M_WALLS[room], rnd)
        inner_wall(RB, back, Wd, CEIL, bo, M_WALLS[room], rnd)
        if upper:
            upstairs_wall(RB, front, Wd, fo, M_WALLS[room + "_up"], rnd)
            upstairs_wall(RB, back, Wd, bo, M_WALLS[room + "_up"], rnd)
        # Floorboards, a beamed ceiling and its boards.
        iw, idp = Wd - WALL * 2, D - WALL * 2
        nb = int(iw / 0.19)
        for k in range(nb):
            x = -iw / 2 + iw * (k + 0.5) / nb
            RB.box((x, 0, base + 0.005), (iw / nb - 0.006, idp, 0.03), M_FLOOR, uv_off=(rnd.random() * 3, rnd.random()))
        zc = base + CEIL
        for (x0, x1, y0, y1) in (around(iw, idp, hole) if hole else [(-iw / 2, iw / 2, -idp / 2, idp / 2)]):
            RB.quad([(x0, y1, zc), (x1, y1, zc), (x1, y0, zc), (x0, y0, zc)],
                    [((x0 + iw / 2) / 2, 0), ((x1 + iw / 2) / 2, 0), ((x1 + iw / 2) / 2, (y1 - y0) / 2), ((x0 + iw / 2) / 2, (y1 - y0) / 2)], M_BOARDS)
        if upper:
            zf = base + STOREY
            for (x0, x1, y0, y1) in around(iw, idp, hole):
                n = max(1, int((y1 - y0) / 0.19))
                for k in range(n):
                    RB.box(((x0 + x1) / 2, y0 + (y1 - y0) * (k + 0.5) / n, zf + 0.005), (x1 - x0, (y1 - y0) / n - 0.006, 0.03), M_FLOOR, uv_off=(rnd.random() * 3, rnd.random()))
            hx0, hx1, hy0, hy1 = hole
            for c, sz in ((((hx0 + hx1) / 2, hy0 + 0.02, zf - 0.09), (hx1 - hx0, 0.04, 0.22)), (((hx0 + hx1) / 2, hy1 - 0.02, zf - 0.09), (hx1 - hx0, 0.04, 0.22)), ((hx0 + 0.02, (hy0 + hy1) / 2, zf - 0.09), (0.04, hy1 - hy0, 0.22))):
                RB.box(c, sz, M_TRIM_DARK)
            zt = base + wall_h - 0.12
            RB.quad([(-iw / 2, idp / 2, zt), (iw / 2, idp / 2, zt), (iw / 2, -idp / 2, zt), (-iw / 2, -idp / 2, zt)], [(0, 0), (iw / 2, 0), (iw / 2, idp / 2), (0, idp / 2)], M_BOARDS)
        for k in range(int(idp / 1.5)):
            y = -idp / 2 + 0.75 + k * 1.5
            if hole and hole[2] < y < hole[3]:
                RB.box(((-iw / 2 + hole[0]) / 2, y, zc - 0.09), (hole[0] + iw / 2, 0.14, 0.18), M_TRIM_DARK, uv_off=(rnd.random() * 3, 0))
                continue
            RB.box((0, y, zc - 0.09), (iw, 0.14, 0.18), M_TRIM_DARK, uv_off=(rnd.random() * 3, 0))
    # Corner boards and frieze.
    for (x, y) in ((-Wd / 2, -D / 2), (Wd / 2, -D / 2), (-Wd / 2, D / 2), (Wd / 2, D / 2)):
        top = (Hf if (ff and y < 0) else wall_h)
        B.box((x, y, base + top / 2), (0.16, 0.16, top), trim)
    for side in (left, right):
        side.box(B, -0.02, D + 0.02, wall_h - 0.24, wall_h, 0.0, 0.045, trim)

    # ---- roof
    ev = 0.4
    ez = base + wall_h - ev * pitch
    rz = base + ridge
    y0, y1 = -D / 2 - (0.0 if Hf else 0.35), D / 2 + 0.35
    roof_plane(B, (-Wd / 2 - ev, y0, ez), (-Wd / 2 - ev, y1, ez), (0, y1, rz), (0, y0, rz), roof_mat)
    roof_plane(B, (Wd / 2 + ev, y1, ez), (Wd / 2 + ev, y0, ez), (0, y0, rz), (0, y1, rz), roof_mat)
    B.box((0, (y0 + y1) / 2, rz + 0.04), (0.22, y1 - y0, 0.08), M_TRIM_DARK)
    if spec.get("stovepipe", True):
        sx = Wd * 0.22
        sz = base + wall_h + (Wd / 2 - sx) * pitch
        tube(B, [(sx, D * 0.2, sz - 0.2), (sx, D * 0.2, sz + 1.3)], 0.09, M_IRON)
        tube(B, [(sx, D * 0.2, sz + 1.3), (sx, D * 0.2, sz + 1.42)], 0.16, M_IRON)

    # ---- false front: back face, cornice with brackets, sign board
    sign_c = None
    if Hf:
        bf = Wall(O + Vector((Wd / 2, -D / 2 + 0.03, 0)), (-1, 0, 0))
        roofline = lambda u: wall_h + pitch * (Wd / 2 - abs(u - Wd / 2))
        # Raw boards above the roof only, cut by the roof line from below.
        for k in range(int((Hf - wall_h) / BOARD) + 2):
            v0 = wall_h + k * BOARD
            if v0 >= Hf:
                break
            v1 = min(Hf, v0 + BOARD)
            pts_u = [0.0, Wd / 2, Wd]
            for a, b in zip(pts_u[:-1], pts_u[1:]):
                la, lb = max(v0, min(v1, roofline(a))), max(v0, min(v1, roofline(b)))
                if la >= v1 - 0.001 and lb >= v1 - 0.001:
                    continue
                B.quad([bf.p(a, la, 0), bf.p(b, lb, 0), bf.p(b, v1, 0), bf.p(a, v1, 0)],
                       [(a * 0.45, la * 0.7), (b * 0.45, lb * 0.7), (b * 0.45, v1 * 0.7), (a * 0.45, v1 * 0.7)], PAINTS["raw"])
        front.box(B, -0.2, Wd + 0.2, Hf - 0.26, Hf - 0.04, 0.0, 0.26, trim)
        front.box(B, -0.26, Wd + 0.26, Hf - 0.04, Hf + 0.03, -0.02, 0.34, trim)
        front.box(B, -0.06, Wd + 0.06, Hf - 0.48, Hf - 0.26, 0.0, 0.06, trim)
        nb = max(3, int(Wd / 1.1))
        for k in range(nb + 1):
            u = 0.05 + (Wd - 0.1) * k / nb
            front.box(B, u - 0.05, u + 0.05, Hf - 0.5, Hf - 0.26, 0.06, 0.24, trim)
        top_win = (storeys - 1) * STOREY + 0.95 + 1.75
        sv0 = max(top_win + 0.2, Hf - 0.55 - 1.25)
        sv1 = Hf - 0.6
        sw = min(Wd * 0.78, 9.0)
        su0, su1 = Wd / 2 - sw / 2, Wd / 2 + sw / 2
        front.box(B, su0, su1, sv0, sv1, 0.0, 0.05, M_SIGN)
        for (a, b, c, d) in ((su0 - 0.08, su1 + 0.08, sv0 - 0.08, sv0), (su0 - 0.08, su1 + 0.08, sv1, sv1 + 0.08),
                             (su0 - 0.08, su0, sv0, sv1), (su1, su1 + 0.08, sv0, sv1)):
            front.box(B, a, b, c, d, 0.0, 0.08, trim)
        sign_c = front.p(Wd / 2, (sv0 + sv1) / 2, 0.052)
        sign_size = (sw, sv1 - sv0)
    else:
        # Gable front: barge boards and a sign board over the door.
        gv = wall_h + 0.2
        sw = min(Wd * 0.6, 6.0)
        front.box(B, Wd / 2 - sw / 2, Wd / 2 + sw / 2, gv, gv + 0.8, 0.0, 0.05, M_SIGN)
        sign_c = front.p(Wd / 2, gv + 0.4, 0.052)
        sign_size = (sw, 0.8)

    # ---- porch, boardwalk and balcony
    P = spec.get("porch", 0.0)
    if P > 0:
        deck_z = 0.22
        ny = int(P / 0.145)
        for k in range(ny):
            y = -D / 2 - 0.08 - k * 0.145
            B.box((0, y, deck_z - 0.02), (Wd + 0.3, 0.135, 0.04), M_DECK, uv_off=(rnd.random() * 3, BOARD_BANDS[k % 4]))
        for x in (-Wd / 2, 0, Wd / 2):
            B.box((x, -D / 2 - P / 2, deck_z / 2 - 0.03), (0.12, P, deck_z - 0.06), M_TRIM_DARK)
        B.box((0, -D / 2 - P + 0.04, deck_z / 2 - 0.02), (Wd + 0.3, 0.06, deck_z), M_TRIM_DARK)
        ph = STOREY + base - 0.1
        n_posts = (int(round(Wd / 3.2)) | 1) + 1      # an even count, so none stands before the door
        py = -D / 2 - P + 0.12
        for k in range(n_posts):
            x = -Wd / 2 + 0.1 + (Wd - 0.2) * k / (n_posts - 1)
            B.box((x, py, (deck_z + ph) / 2), (0.15, 0.15, ph - deck_z), M_TRIM_DARK if spec.get("trim") == "dark" else trim)
            for s in (-1, 1):
                if (k == 0 and s < 0) or (k == n_posts - 1 and s > 0):
                    continue
                R = Matrix.Rotation(s * 0.75, 3, "Y")
                B.box((x + s * 0.2, py, ph - 0.22), (0.07, 0.07, 0.48), trim, rot=R)
        B.box((0, py, ph + 0.1), (Wd + 0.3, 0.18, 0.2), M_TRIM_DARK)
        if spec.get("balcony") and storeys > 1:
            bz = ph + 0.2
            B.box((0, -D / 2 - P / 2, bz + 0.04), (Wd + 0.3, P + 0.05, 0.08), M_DECK)
            rail_y = py
            for k in range(n_posts):
                x = -Wd / 2 + 0.1 + (Wd - 0.2) * k / (n_posts - 1)
                B.box((x, rail_y, bz + 0.55), (0.12, 0.12, 1.0), trim)
            B.box((0, rail_y, bz + 1.02), (Wd + 0.2, 0.1, 0.06), trim)
            B.box((0, rail_y, bz + 0.18), (Wd + 0.2, 0.08, 0.05), trim)
            nbal = int(Wd / 0.16)
            for k in range(nbal):
                x = -Wd / 2 + 0.1 + (Wd - 0.2) * (k + 0.5) / nbal
                B.box((x, rail_y, bz + 0.6), (0.035, 0.035, 0.8), trim)
            for x in (-Wd / 2 - 0.08, Wd / 2 + 0.08):
                B.box((x, -D / 2 - P / 2, bz + 1.02), (0.08, P, 0.06), trim)
                B.box((x, -D / 2 - P / 2, bz + 0.18), (0.06, P, 0.05), trim)
                for k in range(int(P / 0.16)):
                    B.box((x, -D / 2 - 0.1 - k * 0.16, bz + 0.6), (0.035, 0.035, 0.8), trim)
        else:
            # Shed awning: iron or plank, falling toward the street.
            roof_plane(B, (-Wd / 2 - 0.15, -D / 2 - P - 0.25, ph + 0.12), (Wd / 2 + 0.15, -D / 2 - P - 0.25, ph + 0.12),
                       (Wd / 2 + 0.15, -D / 2, ph + 0.55), (-Wd / 2 - 0.15, -D / 2, ph + 0.55), roof_mat, 0.05)
        # Steps down off the boardwalk at each end.
        for x in (-Wd / 2 - 0.35, Wd / 2 + 0.35):
            B.box((x, -D / 2 - P / 2, 0.06), (0.5, min(P, 1.4), 0.12), M_DECK)

    o = B.finish()
    root = bpy.data.objects.new(name, None)
    bpy.context.scene.collection.objects.link(root)
    o.parent = root
    if room:
        ro = RB.finish()
        ro.parent = root
    if room == "saloon":
        for side in (-1, 1):
            hinge = bpy.data.objects.new("swing_left" if side < 0 else "swing_right", None)
            bpy.context.scene.collection.objects.link(hinge)
            hinge.parent = root
            u = Wd * doors[0][1] + side * (doors[0][2] / 2 - 0.02)
            hinge.location = front.p(u, 0.42, -WALL / 2)
            L = Builder(hinge.name + "_leaf")
            lw = doors[0][2] / 2 - 0.05
            c = -side * lw / 2
            # A louvred leaf with a scooped top rail.
            for x in (-side * 0.035, -side * (lw - 0.035)):
                L.box((x, 0, 0.6), (0.07, 0.04, 1.2), M_TRIM_DARK)
            for z in (0.05, 0.6, 1.08):
                L.box((c, 0, z), (lw, 0.036, 0.09), M_TRIM_DARK)
            for k in range(12):
                z = 0.14 + (k % 6) * 0.075 + (0.5 if k >= 6 else 0.0)
                L.box((c, 0, z), (lw - 0.12, 0.012, 0.075), M_TRIM_LIGHT, rot=Matrix.Rotation(0.6, 3, "X"))
            for z in (0.2, 1.0):
                L.box((side * 0.0, 0, z), (0.05, 0.055, 0.12), M_BRASS)
            leaf_o = L.finish()
            leaf_o.parent = hinge
    anchor = bpy.data.objects.new(name + "_sign", None)
    bpy.context.scene.collection.objects.link(anchor)
    anchor.parent = root
    anchor.location = sign_c
    anchor["sign_w"] = sign_size[0]
    anchor["sign_h"] = sign_size[1]
    print("BUILT", name, "faces", len(o.data.polygons), "wall_h", round(wall_h + base, 2), "front", -D / 2 - P)
    return root


BOARD_BANDS = (0.085, 0.285, 0.485, 0.685)

SPECS = [
    dict(name="saloon", room="saloon", W=14.0, D=10.0, storeys=2, false_front=9.6, paint="oxblood", trim="light", porch=2.3,
         balcony=True, doors=[("batwing", 0.5, 1.5)], front_windows=[[0.2, 0.8], [0.14, 0.38, 0.62, 0.86]], lit=0.7, seed=11),
    dict(name="general_store", room="store", W=11.0, D=10.0, storeys=1, false_front=6.4, paint="ochre", trim="dark", porch=2.3,
         doors=[("glazed", 0.5, 1.6)], front_windows=[[0.17, 0.83]], win_w=1.9, panes=(4, 2), lit=0.6, seed=12),
    dict(name="sheriff", room="jail", W=9.0, D=9.0, storeys=1, false_front=5.6, paint="bone", trim="dark", porch=2.3,
         doors=[("panel", 0.42, 1.3)], front_windows=[[0.8]], shutters=True, lit=0.8, seed=13),
    dict(name="hotel", W=14.0, D=11.0, storeys=2, false_front=9.8, paint="sage", trim="light", porch=2.3,
         balcony=True, doors=[("glazed", 0.5, 1.5)], front_windows=[[0.18, 0.34, 0.66, 0.82], [0.12, 0.31, 0.5, 0.69, 0.88]],
         shutters=True, lit=0.5, seed=14),
    dict(name="bank", W=9.0, D=10.0, storeys=1, false_front=6.2, paint="grey", trim="light", porch=0.0,
         doors=[("glazed", 0.5, 1.3)], front_windows=[[0.17, 0.83]], win_w=1.2, roof="wood", lit=0.3, seed=15),
    dict(name="barber", W=6.0, D=8.0, storeys=1, false_front=5.0, paint="bone", trim="dark", porch=1.6,
         doors=[("glazed", 0.3, 1.0)], front_windows=[[0.72]], win_w=1.6, panes=(3, 2), roof="wood", lit=0.6, seed=16),
    dict(name="blacksmith", W=8.0, D=8.0, storeys=1, false_front=None, pitch=0.5, paint="raw", trim="dark", porch=0.0,
         doors=[], front_windows=[[]], big_door=(3.6, 2.9), roof="iron", lit=0.0, seed=17),
    dict(name="livery", W=11.0, D=13.0, storeys=1, false_front=None, pitch=0.62, paint="raw", trim="dark", porch=0.0,
         doors=[], front_windows=[[0.12, 0.88]], big_door=(3.4, 3.0), roof="wood", lit=0.2, seed=18),
]

# ---------------------------------------------------------------- build all
roots = [building(s) for s in SPECS]
for i, r in enumerate(roots):
    r.location = (i * 20.0, 0, 0)

bpy.ops.object.select_all(action="SELECT")
bpy.ops.export_scene.gltf(filepath=os.path.join(OUT, "red_hollow_town.glb"), export_format="GLB",
                          use_selection=True, export_image_format="JPEG", export_jpeg_quality=85,
                          export_apply=True, export_extras=True)
print("EXPORTED", len(roots))
