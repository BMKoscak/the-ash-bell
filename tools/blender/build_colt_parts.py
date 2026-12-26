"""Parts for Wren's bench, built on the scanned Colt so every one sits where the real one does.

  blender -b --factory-startup -P tools/blender/build_colt_parts.py -- <project_dir> [preview.png]

1. Splits Barrel, FrontSight, Grips and GripFrame off the Frame of colt_hero.glb (once).
2. Writes assets/models/hero/colt_parts.glb: one root empty per part, named slot__id, in the
   Colt's own space (hammer and cylinder parts about their own pins). No textures; the game
   gives each material its finish by name.
Blender axes: barrel +Y, up +Z, the gun's right side +X.
"""
import bpy, bmesh, sys, os, math, random
from mathutils import Vector, Matrix

argv = sys.argv[sys.argv.index("--") + 1:]
HERO = os.path.join(argv[0], "assets/models/hero")
SHOT = argv[1] if len(argv) > 1 else ""
BORE = Vector((0, 0, .1139)); R = .0096; TIP = .2252; ROOT_Y = .0507
random.seed(5)
bpy.ops.wm.read_factory_settings(use_empty=True)
bpy.ops.import_scene.gltf(filepath=os.path.join(HERO, "colt_hero.glb"))
D = bpy.data.objects; COL = bpy.context.scene.collection


def only(o):
    bpy.ops.object.select_all(action="DESELECT")
    for x in (o if isinstance(o, list) else [o]): x.select_set(True)
    bpy.context.view_layer.objects.active = o[0] if isinstance(o, list) else o


def join(name, objs):
    only(objs)
    if len(objs) > 1: bpy.ops.object.join()
    o = bpy.context.view_layer.objects.active; o.name = o.data.name = name
    return o


if "Barrel" not in D:
    f = D["Frame"]; root = f.parent; only(f)
    bpy.ops.object.mode_set(mode="EDIT"); bpy.ops.mesh.select_all(action="SELECT"); bpy.ops.mesh.separate(type="LOOSE"); bpy.ops.object.mode_set(mode="OBJECT")
    g = {}
    for o in list(bpy.context.selected_objects):
        vs = [o.matrix_world @ v.co for v in o.data.vertices]
        lo = Vector([min(v[i] for v in vs) for i in range(3)]); hi = Vector([max(v[i] for v in vs) for i in range(3)])
        if lo.y > .0493 and abs(lo.x + hi.x) < .002 and hi.z > .1195 and hi.x < .0098 and lo.z > .1035: k = "FrontSight" if lo.z > .1195 and lo.y > .15 else "Barrel"
        elif hi.y > .18 and hi.z < .1236: k = "Barrel"
        elif lo.y > .18: k = "FrontSight"
        elif hi.y < -.029 and hi.z < .0825 and lo.z < .06 and max(abs(lo.x), abs(hi.x)) > .0040: k = "Grips"
        elif lo.z < .0655 and lo.y < -.02 and hi.z < .088: k = "GripFrame"
        else: k = "Frame"
        g.setdefault(k, []).append(o)
    for k, v in g.items():
        print("SPLIT", k, len(v)); o = join(k, v); o.parent = root
    bpy.ops.object.select_all(action="SELECT")
    bpy.ops.export_scene.gltf(filepath=os.path.join(HERO, "colt_hero.glb"), export_format="GLB", use_selection=True)
    print("RE-EXPORTED")

MATS = {}
def mat(n, c=(.5, .5, .5), m=1., r=.35, e=0):
    if n not in MATS:
        x = bpy.data.materials.new(n); x.use_nodes = True
        b = next(q for q in x.node_tree.nodes if q.type == "BSDF_PRINCIPLED")
        b.inputs["Base Color"].default_value = (*c, 1); b.inputs["Metallic"].default_value = m; b.inputs["Roughness"].default_value = r
        if e: b.inputs["Emission Color"].default_value = (*c, 1); b.inputs["Emission Strength"].default_value = e
        MATS[n] = x
    return MATS[n]
SCAN = lambda: mat("scan_steel", (.45, .47, .5)); STEEL = lambda: mat("plain_steel", (.45, .47, .5)); BRASS = lambda: mat("brass", (.78, .52, .2), 1, .28)
BRONZE = lambda: mat("bell_bronze", (.42, .25, .11), 1, .38); EMBER = lambda: mat("ember", (1, .25, .04), 0, .4, 6); GRIP = lambda: mat("grip", (.3, .15, .07), 0, .5)
LEATHER = lambda: mat("leather", (.13, .06, .03), 0, .75); CLOTH = lambda: mat("bandana", (.32, .03, .025), 0, .9); BONE = lambda: mat("bone", (.75, .68, .54), 0, .5)
SILVER = lambda: mat("silver", (.85, .85, .83), 1, .25); DARK = lambda: mat("bore", (.01, .01, .01), .6, .6); FEATHER = lambda: mat("feather", (.02, .02, .03), .1, .45)

ROOTS = []
def part(name, objs):
    r = D.new(name, None); COL.objects.link(r)
    for o in objs: o.parent = r
    ROOTS.append(r); return r

def obj(name, bm, m, smooth=True, bev=0):
    me = bpy.data.meshes.new(name); bmesh.ops.recalc_face_normals(bm, faces=bm.faces); bm.to_mesh(me); bm.free()
    o = D.new(name, me); COL.objects.link(o); me.materials.append(m)
    if bev:
        b = o.modifiers.new("b", "BEVEL"); b.width = bev; b.segments = 2; b.limit_method = "ANGLE"; b.angle_limit = math.radians(35)
    if smooth:
        for p in me.polygons: p.use_smooth = True
        only(o)
        try: bpy.ops.object.shade_smooth_by_angle(angle=math.radians(38))
        except Exception: pass
    return o

def lathe(name, prof, m, seg=40, axis="Y", at=(0, 0, 0), closed=True):
    """prof: (radius, along) pairs, turned round `axis` through `at`."""
    bm = bmesh.new(); rings = []
    for r, a in prof:
        ring = []
        for k in range(seg):
            t = math.tau * k / seg; c, s = r * math.cos(t), r * math.sin(t)
            p = {"Y": (c, a, s), "Z": (c, s, a), "X": (a, c, s)}[axis]
            ring.append(bm.verts.new(Vector(p) + Vector(at)))
        rings.append(ring)
    for a, b in zip(rings, rings[1:]):
        for k in range(seg): bm.faces.new((a[k], a[(k + 1) % seg], b[(k + 1) % seg], b[k]))
    if closed:
        bm.faces.new(rings[0]); bm.faces.new(rings[-1][::-1])
    bmesh.ops.remove_doubles(bm, verts=bm.verts, dist=1e-6)
    return obj(name, bm, m)

def tube(name, pts, r, m, seg=8, loop=False, flat=1.):
    bm = bmesh.new(); rings = []; n = len(pts)
    for i, p in enumerate(pts):
        p = Vector(p); a = Vector(pts[(i - 1) % n if loop else max(0, i - 1)]); b = Vector(pts[(i + 1) % n if loop else min(n - 1, i + 1)])
        d = (b - a).normalized(); u = d.cross(Vector((0, 1, 0))); u = u.normalized() if u.length > .05 else d.cross(Vector((1, 0, 0))).normalized(); w = d.cross(u)
        rr = r(i / max(1, n - 1)) if callable(r) else r
        rings.append([bm.verts.new(p + u * math.cos(math.tau * k / seg) * rr * flat + w * math.sin(math.tau * k / seg) * rr) for k in range(seg)])
    for i in range(n if loop else n - 1):
        a, b = rings[i], rings[(i + 1) % n]
        for k in range(seg): bm.faces.new((a[k], a[(k + 1) % seg], b[(k + 1) % seg], b[k]))
    if not loop: bm.faces.new(rings[0]); bm.faces.new(rings[-1][::-1])
    return obj(name, bm, m)

def box(name, lo, hi, m, bev=.0002):
    bm = bmesh.new(); bmesh.ops.create_cube(bm, size=1)
    for v in bm.verts: v.co = Vector([(lo[i] + hi[i]) / 2 + v.co[i] * (hi[i] - lo[i]) for i in range(3)])
    return obj(name, bm, m, True, bev)

def prism(name, outline, x0, x1, m, bev=.0003):
    """outline in (y, z), extruded from x0 to x1."""
    bm = bmesh.new(); a = [bm.verts.new((x0, y, z)) for y, z in outline]; b = [bm.verts.new((x1, y, z)) for y, z in outline]; n = len(outline)
    bm.faces.new(a); bm.faces.new(b[::-1])
    for k in range(n): bm.faces.new((a[k], b[k], b[(k + 1) % n], a[(k + 1) % n]))
    return obj(name, bm, m, True, bev)

def scan(src, name, fn=None, m=None):
    """A copy of a scanned piece in the Colt's space, every vertex passed through fn."""
    o = D[src].copy(); o.data = D[src].data.copy(); COL.objects.link(o); o.name = o.data.name = name
    mw = D[src].matrix_world.copy(); o.parent = None; o.matrix_world = Matrix()
    me = o.data
    for v in me.vertices:
        p = mw @ v.co; v.co = fn(p) if fn else p
    me.update(); me.materials.clear(); me.materials.append(m or SCAN())
    if fn and me.has_custom_normals:
        only(o)
        try: bpy.ops.mesh.customdata_custom_splitnormals_clear()
        except Exception: pass
        try: bpy.ops.object.shade_smooth_by_angle(angle=math.radians(32))
        except Exception: pass
    return o

def about(o, pivot):
    for v in o.data.vertices: v.co = v.co - Vector(pivot)
    return o

bpy.context.view_layer.update()
CYL = D["Cylinder"].matrix_world.translation.copy(); HAM = D["Hammer"].matrix_world.translation.copy()

# ------------------------------------------------------------------ barrels
slide = lambda d: (lambda p: Vector((p.x, p.y + d, p.z)) if p.y > .15 else p)
part("barrel__sheriff", [scan("Barrel", "BarrelShort", slide(-.055))])
part("barrel__long", [scan("Barrel", "BarrelLong", slide(.055)),
     lathe("Band", [(R, .1505), (R + .0011, .1510), (R + .0011, .1545), (R, .1550)], STEEL(), at=BORE)])

def bored(name, prof, m): return [lathe(name, prof, m, 48, at=BORE, closed=False), lathe("Bore", [(.0058, TIP - .001), (.0058, TIP - .03), (.0001, TIP - .03)], DARK(), 24, at=BORE, closed=False)]
def octagon():
    bm = bmesh.new(); rr = R * 1.02 / math.cos(math.pi / 8); rings = []
    for y, k in ((ROOT_Y, 1), (TIP - .0012, 1), (TIP, .93)):
        rings.append([bm.verts.new((rr * k * math.cos(math.tau * (q + .5) / 8), y, BORE.z + rr * k * math.sin(math.tau * (q + .5) / 8))) for q in range(8)])
    inner = [bm.verts.new((.0058 * math.cos(math.tau * (q + .5) / 8), TIP - .0004, BORE.z + .0058 * math.sin(math.tau * (q + .5) / 8))) for q in range(8)]
    rings.append(inner)
    for a, b in zip(rings, rings[1:]):
        for k in range(8): bm.faces.new((a[k], a[(k + 1) % 8], b[(k + 1) % 8], b[k]))
    return obj("BarrelOct", bm, STEEL(), True, .00035)
part("barrel__octagon", [octagon(), bored("X", [(.0058, TIP), (.0057, TIP)], DARK())[1]])
pr = [(R, ROOT_Y), (R, .148), (R + .0012, .1488), (R + .0018, .1500), (R + .0012, .1512), (R - .0004, .1522), (R - .0008, .19), (R - .0004, .2050), (R + .0010, .2065), (R + .0010, .2080), (R, .2092), (R + .0014, .2170), (R + .0036, .2236), (R + .0040, TIP), (R + .0026, TIP + .0006), (.0058, TIP - .003)]
part("barrel__bell", bored("BarrelBell", pr, BRONZE()))

# ------------------------------------------------------------------ cylinders (about the cylinder's own middle)
y0, y1 = -.0212, .0212      # rear, front of the drum as built below, relative to CYL
def band(name, a, b, r, m): return lathe(name, [(r - .0010, a), (r, a + .0004), (r, b - .0004), (r - .0010, b)], m, 72, closed=False)
def at_cyl(o): return o
C = lambda n: about(scan("Cylinder", n), CYL)
vs = [v.co for v in C("tmp").data.vertices]; cy0, cy1 = min(v.y for v in vs), max(v.y for v in vs); D.remove(D["tmp"]); print("CYL", cy0, cy1)
part("cylinder__unfluted", [lathe("Sleeve", [(.0183, cy0 + .0140), (.0204, cy0 + .0143), (.0204, cy1 - .0010), (.0194, cy1 - .0002), (.0183, cy1 - .0002)], STEEL(), 72, closed=False)])
def studs(m, r, y, rad, n=6, off=.5, out=.0002):
    res = []
    for k in range(n):
        a = math.tau * (k + off) / n; o = lathe("Dimple", [(rad, 0), (rad, .0004), (rad * .8, .0007), (.0001, .0007)], m, 14, "Z")
        o.data.transform(Matrix.Rotation(math.pi / 2 - a, 4, "Y") @ Matrix.Translation((0, 0, r + out - .0004))); o.data.transform(Matrix.Translation((0, y, 0))); res.append(o)
    return res
part("cylinder__racer", [join("Studs", studs(DARK(), .0199, cy1 - .006, .0021) + studs(DARK(), .0199, cy1 - .0125, .0017)), band("Ring", cy1 - .0018, cy1 - .0002, .0201, SILVER())])
kn = [box("k", (-.0003, cy0 + .0130, .0199), (.0003, cy0 + .0158, .02055), BRASS(), 0) for _ in range(60)]
for i, o in enumerate(kn): o.data.transform(Matrix.Rotation(math.tau * i / 60, 4, "Y"))
part("cylinder__loader", [band("Ring", cy0 + .0125, cy0 + .0163, .0202, BRASS()), join("Knurl", kn)])
bars = [box("e", (-.0009, cy1 - .021, .0193), (.0009, cy1 - .003, .02012), EMBER(), .0003) for _ in range(6)]
for i, o in enumerate(bars): o.data.transform(Matrix.Rotation(math.tau * (i + .5) / 6, 4, "Y"))
part("cylinder__foundry", [band("Ring", cy1 - .0024, cy1 - .0002, .0202, BRONZE()), join("Embers", bars)])

# ------------------------------------------------------------------ hammers (about the hammer pin)
def spur(fn):  # t: 0 at the neck of the spur, 1 at its tip
    def f(p):
        t = max(0, min(1, (-.030 - p.y) / .0165)) * (1 if p.z > .100 else 0); return fn(p.copy(), t)
    return f
def ribs(n, w, m, fn=None):
    hv = [D["Hammer"].matrix_world @ v.co for v in D["Hammer"].data.vertices]; out = []
    for i in range(n):
        y = -.0345 - i * .0019; near = [v for v in hv if abs(v.y - y) < .0018 and v.z > .100]
        if not near: continue
        z = max(v.z for v in near); o = box("Rib", (-w, y - .0005, z - .0004), (w, y + .0005, z + .0005), m, .00015)
        if fn:
            for v in o.data.vertices: q = fn(v.co.copy()); v.co = Vector((v.co.x, q.y, q.z))
        out.append(o)
    return join("Knurl", out)
part("hammer__slick", [about(scan("Hammer", "Blade", None, mat("polished")), HAM), about(ribs(6, .0030, SILVER()), HAM)])
wide = spur(lambda p, t: Vector((p.x * (1 + 1.5 * min(1, t * 1.6)), p.y - .003 * t, p.z + .001 * t)))
part("hammer__fanning", [about(scan("Hammer", "Blade", wide), HAM), about(ribs(6, .0066, STEEL(), wide), HAM)])
low = spur(lambda p, t: Vector((p.x * (1 + .8 * t), p.y + .002 * t, p.z - .0125 * t ** 1.2)))
part("hammer__bisley", [about(scan("Hammer", "Blade", low), HAM), about(ribs(5, .0044, STEEL(), low), HAM)])
horn = spur(lambda p, t: Vector((p.x * (1 + .5 * t), p.y - .004 * t, p.z + .009 * t * t)))
part("hammer__choir", [about(scan("Hammer", "Blade", horn, BONE()), HAM), about(ribs(4, .0032, EMBER(), horn), HAM)])

# ------------------------------------------------------------------ grips: vertex colour = how far in from the edge of the panel
def panels(name, fn=None):
    o = scan("Grips", name, None, GRIP()); me = o.data
    bm = bmesh.new(); bm.from_mesh(me); long = [e for e in bm.edges if e.calc_length() > .004]; bmesh.ops.subdivide_edges(bm, edges=long, cuts=2, use_grid_fill=True); bmesh.ops.triangulate(bm, faces=bm.faces); bm.to_mesh(me); bm.free()
    pts = [v.co.copy() for v in me.vertices]; zs = [p.z for p in pts]; z0, z1 = min(zs), max(zs); N = 48; lo = [9] * N; hi = [-9] * N
    for p in pts:
        i = min(N - 1, int((p.z - z0) / (z1 - z0) * N)); lo[i] = min(lo[i], p.y); hi[i] = max(hi[i], p.y)
    for i in range(N):
        if lo[i] > 5: lo[i] = lo[i - 1]; hi[i] = hi[i - 1]
    attr = me.color_attributes.new("inset", "FLOAT_COLOR", "POINT") if "inset" not in me.color_attributes else me.color_attributes["inset"]
    for v, p in zip(me.vertices, pts):
        i = min(N - 1, int((p.z - z0) / (z1 - z0) * N)); d = min(p.y - lo[i], hi[i] - p.y, p.z - z0, z1 - p.z); side = 1 if abs(p.x) > .0062 else 0
        attr.data[v.index].color = (max(0, min(1, d / .008)) * side, 0, 0, 1); v.co = fn(p) if fn else p
    me.color_attributes.active_color = attr; me.update()
    only(o)
    try: bpy.ops.mesh.customdata_custom_splitnormals_clear(); bpy.ops.object.shade_smooth_by_angle(angle=math.radians(40))
    except Exception: pass
    return o
def bird(p):
    t = max(0, min(1, (.050 - p.z) / .044)); back = max(0, min(1, (-.055 - p.y) / .045)); front = 1 - back
    return Vector((p.x * (1 - .10 * t * back), p.y + .017 * t * t * back - .006 * t * t * front, p.z + .009 * t * t * back + .007 * t * t * front))
part("grip__stock", [panels("Panels"), scan("GripFrame", "Strap")])
part("grip__checkered", [panels("PanelsCheckered"), scan("GripFrame", "Strap")])
part("grip__birdshead", [panels("Panels", bird), scan("GripFrame", "Strap", bird)])
cap = panels("Cap"); bm = bmesh.new(); bm.from_mesh(cap.data); bmesh.ops.bisect_plane(bm, geom=bm.verts[:] + bm.edges[:] + bm.faces[:], plane_co=(0, 0, .0235), plane_no=(0, .22, 1), clear_outer=True)
bm.normal_update(); [setattr(v, "co", v.co + Vector((math.copysign(.0009, v.co.x) if abs(v.co.x) > .0045 else 0, (-.0008 if v.co.y < -.075 else .0006), -.0004))) for v in bm.verts]; bm.to_mesh(cap.data); bm.free(); cap.data.materials.clear(); cap.data.materials.append(BRASS())
yb = -.078; ring = tube("Ring", [(0, yb + .0062 * math.cos(a), .0005 + .0062 * math.sin(a)) for a in [math.tau * k / 28 for k in range(28)]], .0011, BRASS(), 10, True)
part("grip__weighted", [panels("Panels"), scan("GripFrame", "Strap"), cap, lathe("Stud", [(.0030, .0092), (.0032, .0062), (.0018, .0050), (.0018, .0040), (.0001, .0036)], BRASS(), 20, "Z", (0, yb, 0)), ring])

# ------------------------------------------------------------------ sights (the front ones ride the end of the barrel)
Z = BORE.z + R
front = [(.1985, Z - .001), (.1995, Z + .0040), (.2030, Z + .0058), (.2085, Z + .0060), (.2125, Z + .0045), (.2135, Z - .001)]
part("sight__bead", [prism("Blade", front, -.0007, .0007, STEEL()), lathe("Bead", [(.0001, -.0014), (.0009, -.0010), (.0014, 0), (.0009, .0010), (.0001, .0014)], BRASS(), 20, at=(0, .1995, Z + .0052))])
tall = [(.1960, Z - .001), (.1980, Z + .0008), (.2010, Z + .0060), (.2050, Z + .0066), (.2150, Z + .0010), (.2170, Z - .001)]
part("sight__target", [prism("Ramp", tall, -.0010, .0010, STEEL())])
part("sight__ember", [prism("Blade", front, -.0012, .0012, STEEL()), tube("Pin", [(0, .1978, Z + .0048), (0, .2060, Z + .0052)], .0008, EMBER(), 12), lathe("Collar", [(.0008, .1984), (.0012, .1986), (.0012, .1996), (.0008, .1998)], BRASS(), 16, at=(0, 0, Z + .0048), closed=False)])
T = .1287   # top strap
buck = [(-.0050, 0), (-.0056, .0050), (-.0036, .0066), (-.0014, .0052), (-.0007, .0034), (.0007, .0034), (.0014, .0052), (.0036, .0066), (.0056, .0050), (.0050, 0)]
bm = bmesh.new(); a = [bm.verts.new((x, -.0125, T - .0006 + z)) for x, z in buck]; b = [bm.verts.new((x, -.0112, T - .0006 + z)) for x, z in buck]
bm.faces.new(a); bm.faces.new(b[::-1]); [bm.faces.new((a[k], b[k], b[(k + 1) % 10], a[(k + 1) % 10])) for k in range(10)]
rear = obj("Buckhorn", bm, STEEL(), True, .0002)
part("rear__target", [rear, box("Leaf", (-.0032, -.0125, T - .0006), (.0032, .016, T + .0008), STEEL(), .0003)] + studs(SILVER(), 0, 0, .0012, 1)[:0])

# ------------------------------------------------------------------ charms: hung from their own top at the origin
thong = lambda n=.016: tube("Thong", [(0, 0, 0), (.0004, 0, -n * .5), (0, 0, -n)], .0007, LEATHER(), 8)
loop_ = lambda z, m, r=.0022: tube("Loop", [(r * math.cos(a), 0, z + r * math.sin(a)) for a in [math.tau * k / 20 for k in range(20)]], .0005, m, 8, True)
part("charm__bell", [thong(), loop_(-.0175, BRASS()), lathe("Bell", [(.0001, -.0190), (.0022, -.0192), (.0036, -.0205), (.0042, -.0235), (.0048, -.0265), (.0062, -.0290), (.0065, -.0300), (.0058, -.0300), (.0040, -.0262), (.0001, -.0215)], BRONZE(), 32, "Z"), lathe("Clapper", [(.0005, -.022), (.0005, -.0295), (.0015, -.0305), (.0015, -.0318), (.0001, -.0328)], STEEL(), 14, "Z")])
coin = lathe("Coin", [(.0001, -.0005), (.0072, -.0005), (.0074, -.0008), (.0082, -.0008), (.0084, 0), (.0082, .0008), (.0074, .0008), (.0072, .0005), (.0001, .0005)], SILVER(), 44, "Y", (0, 0, -.0268))
star = lambda r, k=.40, n=5: [((r if i % 2 == 0 else r * k) * math.sin(math.pi * i / n), (r if i % 2 == 0 else r * k) * math.cos(math.pi * i / n)) for i in range(2 * n)]
def plate(name, pts, c, th, m, bev=.0003):
    o = prism(name, pts, -th, th, m, bev); o.data.transform(Matrix.Translation(c) @ Matrix.Rotation(math.pi / 2, 4, "Z")); return o
part("charm__coin", [thong(), loop_(-.0172, SILVER()), coin, plate("Relief", star(.0052), (0, 0, -.0268), .0010, SILVER())])
tips = [lathe("Ball", [(.0001, -.0011), (.0009, -.0007), (.0012, 0), (.0009, .0007), (.0001, .0011)], SILVER(), 14, "Y", (.0098 * math.sin(math.tau * k / 5), 0, -.0285 + .0098 * math.cos(math.tau * k / 5))) for k in range(5)]
part("charm__star", [thong(), loop_(-.0172, SILVER()), plate("Star", star(.0092, .44), (0, 0, -.0285), .0007, SILVER()), join("Tips", tips)])
bm = bmesh.new(); prev = None; L = .044; n = 40
for i in range(n + 1):
    t = i / n; z = -.016 - L * t; bend = .006 * t * t; w = .0058 * math.sin(math.pi * min(1, t * 1.02 + .02) ** .72) ** .8 if 0 < t < 1 else .0002
    j = 1 + (.10 if i % 5 == 0 and i > 6 else 0) * random.random()
    row = [bm.verts.new((bend - w * j, .0016 * t, z + w * .55)), bm.verts.new((bend, -.0004, z)), bm.verts.new((bend + w * .72 / j, .0016 * t, z + w * .45))]
    if prev: [bm.faces.new((prev[k], prev[k + 1], row[k + 1], row[k])) for k in (0, 1)]
    prev = row
fe = obj("Vane", bm, FEATHER()); s = fe.modifiers.new("s", "SOLIDIFY"); s.thickness = .00015
part("charm__feather", [thong(), lathe("Bead", [(.0010, -.0145), (.0020, -.0152), (.0020, -.0168), (.0010, -.0175)], SILVER(), 16, "Z"), fe, tube("Quill", [(.006 * (i / 12) ** 2, -.0006, -.013 - (L + .001) * i / 12) for i in range(13)], lambda t: .0006 * (1 - .75 * t), BONE(), 8)])
part("charm__bullet", [thong(), loop_(-.0172, BRASS()), lathe("Case", [(.0001, -.0190), (.0052, -.0190), (.0056, -.0195), (.0056, -.0205), (.0049, -.0212), (.0053, -.0220), (.0053, -.0400), (.0001, -.0400)], BRASS(), 28, "Z"), lathe("Ball", [(.0050, -.0400), (.0050, -.0420), (.0040, -.0460), (.0022, -.0482), (.0001, -.0486)], mat("lead", (.2, .2, .21), .6, .5), 28, "Z")])

# ------------------------------------------------------------------ wraps, round the barrel and ejector tube together
def hull(off, n=40):
    cs = [(0, BORE.z, R + off), (.0091, .1053, .0054 + off)]; pts = []
    for k in range(n):
        a = math.tau * k / n; d = (math.cos(a), math.sin(a)); pts.append(max(((c[0] * d[0] + c[1] * d[1] + c[2]), (c[0] + d[0] * c[2], c[1] + d[1] * c[2])) for c in cs)[1])
    return pts
def coil(name, y, turns, pitch, r, m, off, flat=1., seg=8, wob=0):
    h = hull(off); n = len(h); return tube(name, [(h[i % n][0], y + pitch * i / n + wob * math.sin(i * 1.7), h[i % n][1]) for i in range(int(turns * n) + 1)], r, m, seg, False, flat)
def strip(name, y, w, m, off, amp):
    h = hull(off); n = len(h); bm = bmesh.new(); W = 7; rows = [[bm.verts.new((h[i][0], y + w * (j / (W - 1) - .5) * (1 - .10 * math.sin(i * .9)) + amp * math.sin(i * .31), h[i][1])) for j in range(W)] for i in range(n)]
    c = Vector((.004, 0, .110))
    for i, row in enumerate(rows):
        for j, v in enumerate(row):
            q = Vector((v.co.x, 0, v.co.z)) - c; q = q.normalized() * (.0005 * math.sin(j * 2.4 + i * .22) + .0004 * math.sin(i * .8 + j)); v.co += q
    for i in range(n):
        for j in range(W - 1): bm.faces.new((rows[i][j], rows[(i + 1) % n][j], rows[(i + 1) % n][j + 1], rows[i][j + 1]))
    o = obj(name, bm, m); s = o.modifiers.new("s", "SOLIDIFY"); s.thickness = .0008; return o
def tail(name, x, y, ln, w, m, tw):
    bm = bmesh.new(); prev = None
    for i in range(15):
        t = i / 14; ww = w * (1 - .35 * t); a = tw * t; row = [bm.verts.new((x + .003 * math.sin(t * 5 + k) * t + math.sin(a) * ww * k, y + math.cos(a) * ww * k, -ln * t + (.004 * abs(k) if i == 14 else 0))) for k in (-1, -.33, .33, 1)]
        if prev: [bm.faces.new((prev[k], prev[k + 1], row[k + 1], row[k])) for k in range(3)]
        prev = row
    o = obj(name, bm, m); s = o.modifiers.new("s", "SOLIDIFY"); s.thickness = .0006; return o
KNOT = Vector((.0091, .068, .0992))
part("wrap__cord", [coil("Cord", .057, 7, .0023, .0011, LEATHER(), .0010), tube("Tie", [(KNOT.x - .002, .0725, KNOT.z + .001), (KNOT.x, .0650, KNOT.z - .0012), (KNOT.x + .002, .0580, KNOT.z + .001)], .0012, LEATHER())])
part("wrap__bandana", [strip("Band", .066, .017, CLOTH(), .0010, .0004), lathe("Knot", [(.0001, -.0044), (.0030, -.0036), (.0044, 0), (.0030, .0036), (.0001, .0044)], CLOTH(), 14, "Y", KNOT)])
beads = []
h = hull(.0016, 26)
for tn in range(2):
    for i, (x, z) in enumerate(h): beads.append(lathe("B", [(.0001, -.0015), (.0011, -.0010), (.0015, 0), (.0011, .0010), (.0001, .0015)], BONE() if i % 9 else SILVER(), 10, "Y", (x, .0600 + tn * .0060 + .0060 * i / 26, z)))
part("wrap__rosary", [join("Beads", beads)])
# what hangs from each wrap, about its own top
part("tail__cord", [tail("T1", .001, .001, .030, .0009, LEATHER(), .8), tail("T2", -.001, -.001, .024, .0009, LEATHER(), -1.)])
part("tail__bandana", [tail("T1", .0015, .003, .040, .0062, CLOTH(), .9), tail("T2", -.0015, -.003, .031, .0055, CLOTH(), -.7)])
hb = [lathe("B", [(.0001, -.0015), (.0011, -.0010), (.0015, 0), (.0011, .0010), (.0001, .0015)], BONE(), 10, "Z", (0, 0, -.0025 - k * .0034)) for k in range(5)]
part("tail__rosary", [join("Beads", hb), box("Cross", (-.0010, -.0007, -.0360), (.0010, .0007, -.0185), SILVER()), box("Arm", (-.0048, -.0007, -.0250), (.0048, .0007, -.0230), SILVER())])

if SHOT:
    sc = bpy.context.scene; keep = ["Frame", "Trigger", "LoadingGate", "Ejector", "Cylinder", "Hammer"]
    for e in ("BLENDER_EEVEE_NEXT", "BLENDER_EEVEE"):
        try: sc.render.engine = e; break
        except TypeError: pass
    w = bpy.data.worlds.new("w"); sc.world = w; w.use_nodes = True; bg = next(q for q in w.node_tree.nodes if q.type == "BACKGROUND"); bg.inputs[0].default_value = (.5, .53, .6, 1); bg.inputs[1].default_value = .7
    for rot, en in (((.7, .4, .5), 4), ((1.2, -.5, 2.2), 2)):
        s = D.new("sun", bpy.data.lights.new("sun", "SUN")); s.data.energy = en; s.rotation_euler = rot; COL.objects.link(s)
    cam = D.new("c", bpy.data.cameras.new("c")); COL.objects.link(cam); sc.camera = cam; cam.data.type = "ORTHO"; cam.data.ortho_scale = .40; cam.data.clip_start = .01; cam.location = (.8, .05, .30); cam.rotation_euler = (Vector((0, .06, .070)) - cam.location).to_track_quat("-Z", "Y").to_euler()
    sc.render.resolution_x, sc.render.resolution_y = 1000, 520
    LOOKS = [("barrel__sheriff", "cylinder__unfluted", "hammer__slick", "grip__checkered", "sight__bead", "wrap__cord", "charm__bell", ""), ("barrel__long", "cylinder__racer", "hammer__fanning", "grip__birdshead", "sight__target", "wrap__bandana", "charm__feather", "rear__target"), ("barrel__octagon", "cylinder__loader", "hammer__bisley", "grip__weighted", "sight__ember", "wrap__rosary", "charm__star", ""), ("barrel__bell", "cylinder__foundry", "hammer__choir", "grip__stock", "sight__bead", "", "charm__coin", "")]
    for i, lk in enumerate(LOOKS):
        dy = {"barrel__sheriff": -.055, "barrel__long": .055}.get(lk[0], 0)
        for r in ROOTS:
            on = r.name in lk or (r.name.startswith("tail__") and r.name[6:] == lk[5][6:] and lk[5]); r.location = {"c": CYL if r.name[:3] == "cyl" else Vector((0, .050, .0655)), "h": HAM, "s": Vector((0, dy, 0)), "t": KNOT}.get(r.name[0], Vector())
            for c in r.children: c.hide_render = not on
            if r.name.startswith("charm"): r.rotation_euler.z = 1.1
        for o in D:
            if o.parent and o.parent.name == "ColtHero": o.hide_render = o.name in ("Barrel", "Grips", "GripFrame", "FrontSight", "Hammer")
        sc.render.filepath = SHOT.replace(".png", "_%d.png" % i); bpy.ops.render.render(write_still=True)
for r in ROOTS: r.location = (0, 0, 0); r.rotation_euler = (0, 0, 0)
bpy.ops.object.select_all(action="DESELECT")
for r in ROOTS:
    r.select_set(True)
    for c in r.children: c.select_set(True); c.hide_render = False
P = os.path.join(HERO, "colt_parts.glb"); kw = {}
props = bpy.ops.export_scene.gltf.get_rna_type().properties.keys()
if "export_vertex_color" in props: kw["export_vertex_color"] = "ACTIVE"
bpy.ops.export_scene.gltf(filepath=P, export_format="GLB", use_selection=True, export_apply=True, **kw)
print("PARTS", len(ROOTS), os.path.getsize(P) // 1024, "KB")
