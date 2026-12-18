"""The Red Vein's gallery, built headless in Blender:

  blender -b --factory-startup -P tools/blender/build_mine_kit.py -- <project_dir>

Writes assets/models/mine/mine_kit.glb. Every variant is built directly in the level's own
coordinates (Godot x = Blender x, Godot y = Blender z, Godot z = -Blender y) so it is placed at
the origin, except the repeating pieces (timber_set, lagging_bay, track_section), which are
centred on their own origin.

  rock_shell   - the sculpted gallery: walls and an arched roof, displaced so the rock face
                 bulges, overhangs and splits along strata. Below head height it never comes
                 inside x = +-12.6, so the invisible collision walls stay behind the rock.
  rock_floor   - uneven gravel floor with rubble banking up against both walls, flat under
                 the track.
  end_walls    - rock faces closing the gallery at both ends.
  timber_set   - one support set: two peeled log posts on sill blocks, a log cap, wedges,
                 knee braces with iron straps and bolts.
  lagging_bay  - split-log lagging laid across two caps 4.5 m apart.
  track_section- 1.9 m of narrow-gauge track: two rolled rails (real I profile), a hewn
                 sleeper, tie plates and spikes.
"""
import bpy, bmesh, sys, os, math, random
from mathutils import Vector, Matrix, noise
import numpy as np

argv = sys.argv[sys.argv.index("--") + 1:]
PROJ = argv[0]
TEX = os.path.join(PROJ, "assets", "textures", "pbr")
OUT = os.path.join(PROJ, "assets", "models", "mine")
os.makedirs(OUT, exist_ok=True)
bpy.ops.wm.read_factory_settings(use_empty=True)


def G(x, y, z):
    """Godot coordinates to Blender."""
    return Vector((x, -z, y))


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
    d = nt.nodes.new("ShaderNodeTexImage")
    d.image = _img(os.path.join(TEX, folder, "diff.jpg"), size)
    d.image.name = name + "_diff"
    if tint:
        bake_tint(d.image, tint, sat)
    nt.links.new(d.outputs["Color"], bsdf.inputs["Base Color"])
    r = nt.nodes.new("ShaderNodeTexImage")
    r.image = _img(os.path.join(TEX, folder, "rough.jpg"), size, True)
    nt.links.new(r.outputs["Color"], bsdf.inputs["Roughness"])
    n = nt.nodes.new("ShaderNodeTexImage")
    n.image = _img(os.path.join(TEX, folder, "nor.jpg"), size, True)
    nm = nt.nodes.new("ShaderNodeNormalMap")
    nt.links.new(n.outputs["Color"], nm.inputs["Color"])
    nt.links.new(nm.outputs["Normal"], bsdf.inputs["Normal"])
    bsdf.inputs["Metallic"].default_value = metallic
    bsdf.inputs["Specular IOR Level"].default_value = 0.4
    return m


M_ROCK = pbr("mine_rock", "rock_wall_10", (0.70, 0.56, 0.48), 0.7, size=2048)
M_FLOOR = pbr("mine_floor", "red_mud_stones", (0.62, 0.50, 0.42), 0.7, size=2048)
M_LOG = pbr("mine_log", "old_wood_floor", (0.62, 0.48, 0.38), 0.7)
M_LAG = pbr("mine_lagging", "planks_brown_10", (0.50, 0.40, 0.33), 0.6)
M_IRON = pbr("mine_iron", "metal_plate_02", (0.55, 0.40, 0.32), 0.8, 0.6)
M_RAIL = pbr("mine_rail", "metal_plate_02", (0.62, 0.50, 0.42), 0.6, 0.75)


# ---------------------------------------------------------------- mesh helpers
class Mesh:
    def __init__(self, name):
        self.name = name
        self.bm = bmesh.new()
        self.uv = self.bm.loops.layers.uv.new("UVMap")
        self.mats = []

    def mi(self, m):
        if m not in self.mats:
            self.mats.append(m)
        return self.mats.index(m)

    def face(self, vs, uvs, mat, smooth=False):
        f = self.bm.faces.new(vs)
        f.material_index = self.mi(mat)
        f.smooth = smooth
        for lp, uv in zip(f.loops, uvs):
            lp[self.uv].uv = uv
        return f

    def grid(self, P, U, mat, smooth=True):
        """P[i][j] positions, U[i][j] uvs; quads between neighbours."""
        V = [[self.bm.verts.new(p) for p in row] for row in P]
        for i in range(len(P) - 1):
            for j in range(len(P[0]) - 1):
                self.face([V[i][j], V[i + 1][j], V[i + 1][j + 1], V[i][j + 1]],
                          [U[i][j], U[i + 1][j], U[i + 1][j + 1], U[i][j + 1]], mat, smooth)
        return V

    def box(self, c, size, mat, R=None, grain=2):
        c = Vector(c); hx, hy, hz = (s / 2 for s in size)
        R = R or Matrix.Identity(3)
        k = {}
        for ix in (-1, 1):
            for iy in (-1, 1):
                for iz in (-1, 1):
                    k[ix, iy, iz] = self.bm.verts.new(c + R @ Vector((ix * hx, iy * hy, iz * hz)))
        quads = [((1, -1, -1), (1, 1, -1), (1, 1, 1), (1, -1, 1)), ((-1, 1, -1), (-1, -1, -1), (-1, -1, 1), (-1, 1, 1)),
                 ((1, 1, -1), (-1, 1, -1), (-1, 1, 1), (1, 1, 1)), ((-1, -1, -1), (1, -1, -1), (1, -1, 1), (-1, -1, 1)),
                 ((-1, -1, 1), (1, -1, 1), (1, 1, 1), (-1, 1, 1)), ((-1, 1, -1), (1, 1, -1), (1, -1, -1), (-1, -1, -1))]
        h = (hx, hy, hz)
        for q in quads:
            uvs = []
            for key in q:
                loc = [key[a] * h[a] for a in range(3)]
                o = [loc[a] for a in range(3) if a != grain]
                uvs.append((loc[grain] * 0.5, (o[0] + o[1]) * 0.5))
            self.face([k[key] for key in q], uvs, mat)

    def log(self, a, b, r, mat, seg=12, rings=6, seed=0, peel=0.06):
        """Peeled log from a to b: slightly irregular radius, smooth shaded, capped."""
        a, b = Vector(a), Vector(b)
        d = b - a
        L = d.length
        q = d.normalized().to_track_quat("Z", "Y").to_matrix()
        P, U = [], []
        for i in range(rings + 1):
            t = i / rings
            row, urow = [], []
            for j in range(seg + 1):
                ang = 2 * math.pi * j / seg
                rr = r * (1.0 + peel * noise.noise(Vector((math.cos(ang) * 2, math.sin(ang) * 2, t * L * 0.8 + seed))))
                rr *= 1.0 - 0.04 * t
                row.append(a + d * t + q @ Vector((math.cos(ang) * rr, math.sin(ang) * rr, 0)))
                urow.append((j / seg * 2 * math.pi * r * 0.6, t * L * 0.5))
            P.append(row); U.append(urow)
        V = self.grid(P, U, mat, True)
        for idx, sgn in ((0, -1), (rings, 1)):
            ring = V[idx][:-1]
            c = self.bm.verts.new(a if idx == 0 else b)
            for j in range(seg):
                vs = [ring[j], ring[(j + 1) % seg], c] if sgn > 0 else [ring[(j + 1) % seg], ring[j], c]
                self.face(vs, [(0.5 + 0.4 * math.cos(2 * math.pi * j / seg), 0.5), (0.5, 0.6), (0.5, 0.5)], mat)

    def finish(self, parent=None, loc=(0, 0, 0), closed=True, toward=None):
        """closed: parts made of closed pieces get outward normals. toward(face_centre) gives
        the direction an open surface should face; the whole surface flips by majority."""
        me = bpy.data.meshes.new(self.name)
        self.bm.normal_update()
        if closed:
            bmesh.ops.recalc_face_normals(self.bm, faces=self.bm.faces)
        elif toward is not None:
            score = sum(1 if f.normal.dot(toward(f.calc_center_median())) > 0 else -1 for f in self.bm.faces)
            if score < 0:
                bmesh.ops.reverse_faces(self.bm, faces=self.bm.faces[:])
            print("FACING", self.name, score)
        self.bm.normal_update()
        self.bm.to_mesh(me); self.bm.free()
        for m in self.mats:
            me.materials.append(m)
        o = bpy.data.objects.new(self.name, me)
        bpy.context.scene.collection.objects.link(o)
        if parent:
            o.parent = parent
        o.location = loc
        return o


def group(name, loc=(0, 0, 0)):
    e = bpy.data.objects.new(name, None)
    bpy.context.scene.collection.objects.link(e)
    e.location = loc
    return e


# ---------------------------------------------------------------- rock shell
Z0, Z1 = 39.0, -53.4          # gallery length in Godot z
WALL_X, SPRING, CROWN = 13.0, 3.4, 10.6


def section(s):
    """Cross-section of the gallery, s from 0 (left floor) to 1 (right floor).
    Returns (x, y) and the inward normal (towards the tunnel's centre)."""
    wall = SPRING + 0.35
    arch = math.pi * 0.5 * (WALL_X + (CROWN - SPRING)) * 0.5 * 1.18
    total = wall * 2 + arch
    d = s * total
    if d < wall:
        return Vector((-WALL_X, -0.35 + d)), Vector((1, 0))
    if d > wall + arch:
        return Vector((WALL_X, -0.35 + (total - d))), Vector((-1, 0))
    t = math.pi * (1.0 - (d - wall) / arch)
    p = Vector((WALL_X * math.cos(t), SPRING + (CROWN - SPRING) * math.sin(t)))
    n = Vector((-(CROWN - SPRING) * math.cos(t), -WALL_X * math.sin(t))).normalized()
    return p, n


def rock_offset(p3, height):
    """Inward displacement in metres. Never more than 0.35 below 3 m so the face stays
    outside the collision walls; above that the rock may bulge well into the gallery."""
    q = p3 * 0.22
    big = noise.fractal(q, 1.0, 2.1, 4)
    strata = noise.noise(Vector((q.x * 0.3, q.y * 3.2, q.z * 0.3)))
    ridge = 1.0 - abs(noise.noise(q * 2.3 + Vector((7, 3, 1))))
    f = 0.5 + 0.38 * big + 0.18 * strata + 0.22 * (ridge - 0.5)
    lo, hi = -1.4, 0.35
    if height > 3.0:
        hi = 0.35 + min(1.0, (height - 3.0) / 1.5) * 0.9
    return lo + (hi - lo) * max(0.0, min(1.0, f))


def build_shell():
    m = Mesh("rock_shell_mesh")
    ns = 150
    zs = [Z0 + (Z1 - Z0) * i / 330 for i in range(331)]
    P, U = [], []
    for z in zs:
        row, urow = [], []
        arc = 0.0
        prev = None
        for j in range(ns + 1):
            (xy, n) = section(j / ns)
            if prev is not None:
                arc += (xy - prev).length
            prev = xy
            p3 = Vector((xy.x, xy.y, z))
            off = rock_offset(p3, xy.y)
            q = xy + n * off
            row.append(G(q.x, q.y, z))
            urow.append((z / 3.2, arc / 3.2))
        P.append(row); U.append(urow)
    m.grid(P, U, M_ROCK, True)
    return m.finish(closed=False, toward=lambda c: Vector((0.0, c.y, 5.0)) - c)


def build_floor():
    m = Mesh("rock_floor_mesh")
    xs = [-12.9 + 25.8 * i / 104 for i in range(105)]
    zs = [Z0 + (Z1 - Z0) * i / 300 for i in range(301)]
    P, U = [], []
    for z in zs:
        row, urow = [], []
        for x in xs:
            ax = abs(x)
            h = -0.035 + 0.05 * (0.5 + 0.5 * noise.fractal(Vector((x * 0.6, z * 0.6, 3.0)), 1.0, 2.0, 3))
            if ax < 1.5:
                h = -0.035 + (h + 0.035) * max(0.0, (ax - 1.15) / 0.35) * 1.0
            bank = max(0.0, (ax - 10.6) / 2.3)
            h += bank * bank * (0.7 + 0.6 * (0.5 + 0.5 * noise.noise(Vector((x * 0.4, z * 0.35, 9.0)))))
            row.append(G(x, h, z))
            urow.append((x / 2.6, z / 2.6))
        P.append(row); U.append(urow)
    m.grid(P, U, M_FLOOR, True)
    return m.finish(closed=False, toward=lambda c: Vector((0, 0, 1)))


def build_end_walls():
    objs = []
    for z_face, sgn in ((Z1 + 0.35, 1.0), (Z0 - 0.35, -1.0)):
        m = Mesh("end_wall_%s_mesh" % ("deep" if sgn > 0 else "entry"))
        xs = [-13.6 + 27.2 * i / 90 for i in range(91)]
        ys = [-0.4 + 11.6 * i / 40 for i in range(41)]
        P, U = [], []
        for y in ys:
            row, urow = [], []
            for x in xs:
                off = min(rock_offset(Vector((x, y, z_face * 3.0)), y), 0.3)
                row.append(G(x, y, z_face + sgn * off))
                urow.append((x / 3.2, y / 3.2))
            P.append(row); U.append(urow)
        m.grid(P, U, M_ROCK, True)
        target = G(0.0, 5.0, z_face + sgn * 10.0)
        objs.append(m.finish(closed=False, toward=lambda c, t=target: t - c))
    return objs


# ---------------------------------------------------------------- timber
POST_X, CAP_Y = 9.0, 7.35


def build_timber_set():
    root = group("timber_set")
    m = Mesh("timber_set_mesh")
    rnd = random.Random(4)
    for sx in (-1, 1):
        x = sx * POST_X
        m.box(G(x, 0.12, 0), (0.62, 0.48, 0.26), M_LOG, grain=0)                       # sill block
        m.log(G(x + sx * 0.06, 0.2, 0), G(x, CAP_Y - 0.2, 0), 0.24, M_LOG, seed=sx * 3)
        # knee brace from post to cap, with an iron strap at each end
        a, b = G(x, CAP_Y - 2.3, 0), G(x - sx * 1.9, CAP_Y - 0.18, 0)
        m.log(a, b, 0.12, M_LOG, seg=10, rings=3, seed=sx * 7)
        for p in (a.lerp(b, 0.08), a.lerp(b, 0.92)):
            m.box(p, (0.3, 0.27, 0.05), M_IRON, R=(b - a).normalized().to_track_quat("Z", "Y").to_matrix(), grain=0)
        for h in (0.9, CAP_Y - 0.75):
            m.box(G(x, h, 0), (0.54, 0.54, 0.07), M_IRON, grain=0)                    # band
            m.box(G(x, h, -0.27), (0.06, 0.06, 0.06), M_IRON)                         # bolt head
        # wedges driven between post top and cap
        for dz in (-0.16, 0.16):
            m.box(G(x, CAP_Y - 0.17, dz), (0.42, 0.08, 0.12), M_LAG, grain=0)
    m.log(G(-POST_X - 0.9, CAP_Y, 0), G(POST_X + 0.9, CAP_Y, 0), 0.26, M_LOG, seg=14, rings=8, seed=11)
    m.finish(root)
    return root


def build_lagging_bay():
    root = group("lagging_bay")
    m = Mesh("lagging_bay_mesh")
    rnd = random.Random(9)
    x = -POST_X - 0.6
    while x < POST_X + 0.6:
        w = rnd.uniform(0.2, 0.3)
        y = CAP_Y + 0.27 + rnd.uniform(0.0, 0.04)
        # Split logs, flat face down, slightly crooked.
        L = 4.5 + 0.5
        m.box(G(x + w / 2, y + 0.045, 0), (w - 0.02, L, 0.09), M_LAG, R=Matrix.Rotation(rnd.uniform(-0.02, 0.02), 3, "Z") @ Matrix.Rotation(rnd.uniform(-0.015, 0.015), 3, "X"), grain=1)
        x += w + rnd.uniform(0.02, 0.08)
    m.finish(root)
    return root


# ---------------------------------------------------------------- track
GAUGE = 1.48
RAIL_H = 0.11


def rail_profile():
    """Flat-bottom rail section (x across, y up), counter-clockwise."""
    b, wb, h = 0.085, 0.012, RAIL_H
    web = 0.016
    head_w, head_h = 0.048, 0.032
    pts = [(-b / 2, 0), (b / 2, 0), (b / 2, wb), (web / 2 + 0.012, wb + 0.01), (web / 2, wb + 0.02),
           (web / 2, h - head_h - 0.006), (head_w / 2, h - head_h), (head_w / 2, h - 0.004), (head_w / 2 - 0.004, h),
           (-head_w / 2 + 0.004, h), (-head_w / 2, h - 0.004), (-head_w / 2, h - head_h), (-web / 2, h - head_h - 0.006),
           (-web / 2, wb + 0.02), (-web / 2 - 0.012, wb + 0.01), (-b / 2, wb)]
    return pts


def build_track():
    root = group("track_section")
    m = Mesh("track_section_mesh")
    L = 1.9
    sleeper_top = 0.06
    m.box(G(0, sleeper_top - 0.07, 0), (2.3, 0.22, 0.14), M_LOG, R=Matrix.Rotation(0.02, 3, "Z"), grain=0)
    prof = rail_profile()
    for sx in (-1, 1):
        cx = sx * GAUGE / 2
        y0 = sleeper_top + 0.012
        a = [m.bm.verts.new(G(cx + px, y0 + py, L / 2)) for px, py in prof]
        b = [m.bm.verts.new(G(cx + px, y0 + py, -L / 2)) for px, py in prof]
        n = len(prof)
        per = 0.0
        for i in range(n):
            j = (i + 1) % n
            seg = math.dist(prof[i], prof[j])
            m.face([a[i], a[j], b[j], b[i]], [(per * 4, 0), ((per + seg) * 4, 0), ((per + seg) * 4, L), (per * 4, L)], M_RAIL)
            per += seg
        # tie plate and four spikes
        m.box(G(cx, sleeper_top + 0.006, 0), (0.2, 0.16, 0.012), M_IRON, grain=0)
        for dx in (-0.06, 0.06):
            for dz in (-0.05, 0.05):
                m.box(G(cx + dx, sleeper_top + 0.03, dz), (0.022, 0.022, 0.04), M_IRON)
                m.box(G(cx + dx * 0.8, sleeper_top + 0.052, dz), (0.04, 0.024, 0.012), M_IRON)
    m.finish(root)
    return root


# ---------------------------------------------------------------- build and export
roots = []
for name, fn in (("rock_shell", build_shell), ("rock_floor", build_floor), ("end_walls", build_end_walls)):
    r = group(name)
    objs = fn()
    for o in (objs if isinstance(objs, list) else [objs]):
        o.parent = r
        print("BUILT", name, o.name, len(o.data.polygons))
    roots.append(r)
for fn in (build_timber_set, build_lagging_bay, build_track):
    r = fn()
    roots.append(r)
    print("BUILT", r.name, sum(len(c.data.polygons) for c in r.children))

bpy.ops.object.select_all(action="SELECT")
bpy.ops.export_scene.gltf(filepath=os.path.join(OUT, "mine_kit.glb"), export_format="GLB", use_selection=True,
                          export_image_format="JPEG", export_jpeg_quality=85, export_apply=True)
print("EXPORTED", len(roots))
