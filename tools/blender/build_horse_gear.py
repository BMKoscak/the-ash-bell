"""What the livery sells, cut on the horse himself as he stands:

  blender -b --factory-startup -P tools/blender/build_horse_gear.py -- <project_dir> [preview.jpg]

Writes assets/models/sk/horse/horse_gear.glb: blanket, saddlebags, bedroll, breast_collar, each in the space of the
Horse node (metres, facing -Z), so the game only has to hang them on the right bone of the same pose."""
import os, sys, math, random
argv = sys.argv[sys.argv.index("--") + 1:]
HERE = os.path.dirname(os.path.abspath(__file__))
src = open(os.path.join(HERE, "build_lootables.py"), encoding="utf-8").read()
exec(src[:src.index("def strongbox():")])
from mathutils.bvhtree import BVHTree
# His hide and saddle as he stands, written out of the game by a probe (Blender loses two of his neck bones).
SKIN = {}; ls = iter(open(os.path.join(HERE, "horse_idle.txt")))
for l in ls:
    _, name, nv, nf = l.split(); vs = [tuple(map(float, next(ls).split())) for _ in range(int(nv))]; SKIN[name] = ([Vector((x, -z, y)) for x, y, z in vs], [tuple(map(int, reversed(next(ls).split()))) for _ in range(int(nf))])
def skin(keys):
    vs, ps = [], []
    for name, (v, f) in SKIN.items():
        if any(k in name for k in keys): b = len(vs); vs += v; ps += [tuple(b + i for i in q) for q in f]
    return vs, ps
V, F = skin(["Object_121"]); SV, SF = skin(["Object_115"])
lo = [min(v[i] for v in V) for i in range(3)]; hi = [max(v[i] for v in V) for i in range(3)]; print("HORSE", [round(x, 2) for x in lo], [round(x, 2) for x in hi])
body = BVHTree.FromPolygons(V, F); sad = BVHTree.FromPolygons(SV, SF); both = BVHTree.FromPolygons(V + SV, F + [tuple(i + len(V) for i in p) for p in SF])
M_COLLARL = pbr("collar_leather", "rough_linen", tint=(.20, .10, .055), sat=.6)
M_BLK = pbr("gear_blanket", "rough_linen", tint=(.8, .8, .8), sat=.2)
# Godot (x, y, z) is Blender (x, -z, y)
def hit(tree, y, a, r=1.6, zc=1.18):
    d = Vector((math.sin(a), 0, math.cos(a))); p = tree.ray_cast(Vector((0, y, zc)) + d * r, -d)
    return (p[0], p[1]) if p[0] else (Vector((0, y, zc)) + d * .3, d)
def blanket():
    y0, y1 = .55, -.37           # nose end, tail end (Godot z -0.62 .. 0.30)
    def f(u, v):
        s = (u - .5) * 2; a = s * math.radians(93 - 5 * abs(v - .5)); y = y0 + (y1 - y0) * v; p, n = hit(body, y, a)
        r = .011 + .004 * noise.noise(Vector((u * 9, v * 7, 0))) + .010 * max(0, abs(s) - .75) * (1 + math.sin(v * 16))
        q = sad.ray_cast(p - n * .004, n, .08)       # under the leather, where there is leather
        if q[0]: r = min(r, max(.001, q[3] - .017))
        return p + n * r
    return prop("blanket", [sheet(f, 60, 34, M_BLK, (1, 1), .004)])
def bags():
    o = []
    for s in (-1, 1):
        p, n = hit(both, -.43, s * math.radians(82)); q = Vector((p.x + s * .006, -.43, 1.27))
        def pouch(u, v, s=s, q=q):
            a = math.tau * u; c, k = math.cos(a), math.sin(a); e = lambda t, p: math.copysign(abs(t) ** p, t); w = .17 * (1 - .10 * v ** 2); bulge = .055 * (.55 + .6 * math.sin(math.pi * min(1, .25 + v * .72)))
            return Vector((q.x + s * (.05 + e(k, .55) * bulge), q.y + e(c, .45) * w, q.z - .15 + .30 * (1 - v) + .006 * noise.noise(Vector((u * 8, v * 6, s)))))
        o.append(sheet(pouch, 44, 16, M_HIDE, (1.4, .5), .005))
        o.append(sheet(lambda u, v, q=q, s=s: Vector((q.x + s * (.05 + .062 * min(1, v * 5) - .05 * (1 - min(1, v * 5)) + .004 * math.sin(u * 9)), q.y + (u - .5) * (.352 - .05 * v ** 3), q.z + .155 - .19 * max(0, v - .08) - .02 * math.sin(math.pi * u) * v)), 24, 14, M_HIDE2, (.7, .5), .006))
        for y in (-.085, .085):
            o += [B((.007, .022, .15), (q.x + s * .120, q.y + y, q.z + .035), M_COLLARL, .002), B((.006, .034, .026), (q.x + s * .125, q.y + y, q.z - .012), M_BRASS, .003), B((.008, .016, .010), (q.x + s * .127, q.y + y, q.z - .012), M_SOOT, 0)]
    def yoke(u, v):
        s = (u - .5) * 2; p, n = hit(both, -.43 + (v - .5) * .24, s * math.radians(74)); return p + n * .010
    o.append(sheet(yoke, 40, 8, M_HIDE, (1.6, .5), .006))
    return prop("saddlebags", o)
def roll():
    p, n = hit(both, -.235, 0); z = p.z + .080
    def f(u, v):
        a = math.tau * u; x = (v - .5) * .66; r = .080 * (1 + .025 * math.sin(a * 2 + x * 4)) * (1 - .10 * (1 if min(abs(x - .19), abs(x + .19)) < .02 else 0)); return Vector((x, -.235 + math.cos(a) * r, z - .10 * abs(x) ** 1.8 + math.sin(a) * r))
    o = [sheet(f, 34, 44, M_DUSTER, (.6, .9), .006)]
    for s in (-1, 1):
        o.append(sheet(lambda u, v, s=s: Vector((s * .33, 0, 0)) + Vector((s * .002, -.235 + math.cos(u * 6 * math.pi) * .080 * (1 - u * .92) + .005 * v, z - .10 * .33 ** 1.8 + math.sin(u * 6 * math.pi) * .080 * (1 - u * .92) )), 90, 1, M_DUSTER, (1, .1), .010))
        o.append(tube([(s * .19, -.235 + math.cos(a) * .080, z - .005 + math.sin(a) * .080) for a in [math.tau * i / 24 for i in range(24)]], .010, M_COLLARL, 7, True)); o.append(B((.03, .012, .03), (s * .19, -.317, z), M_BRASS, .003))
    return prop("bedroll", o)
def collar():
    pts = []
    for i in range(41):           # round the front of the chest from one side of the saddle to the other
        t = (i / 40 - .5) * 2; a = t * math.radians(118); z = 1.16 + .24 * abs(t) ** 2.0; c = Vector((0, .55, z)); d = Vector((math.sin(a), math.cos(a), 0)); h = body.ray_cast(c + d * 1.2, -d)
        p, n = (h[0], h[1]) if h[0] else (c + d * .3, d); pts.append((p, n))
    P = [sum((pts[max(0, min(40, i + k))][0] for k in (-2, -1, 0, 1, 2)), Vector()) / 5 for i in range(41)]
    o = [sheet(lambda u, v: P[round(u * 40)] + pts[round(u * 40)][1] * .014 + Vector((0, 0, (v - .5) * .046)), 40, 2, M_COLLARL, (2.4, .1), .007)]
    for i in range(4, 37, 4):
        p, n = P[i], pts[i][1]; c = L([(0, .010), (.010, .009), (.019, .005), (.024, 0), (0, 0)], (0, 0, 0), M_SILVER, seg=18); c.matrix_world = Matrix.Translation(p + n * .017) @ n.to_track_quat("Z", "Y").to_matrix().to_4x4(); o.append(c)
    p, n = P[20], pts[20][1]
    o.append(sheet(lambda u, v: p + n * .013 + Vector(((u - .5) * .034, -.10 * v ** 1.5, -.24 * v)), 2, 10, M_COLLARL, (.1, .6), .006))
    return prop("breast_collar", o)
roots = [blanket(), bags(), roll(), collar()]
bpy.ops.object.select_all(action="DESELECT")
for r in roots:
    r.select_set(True)
    for c in r.children_recursive: c.select_set(True)
bpy.ops.export_scene.gltf(filepath=os.path.join(argv[0], "assets/models/sk/horse/horse_gear.glb"), export_format="GLB", use_selection=True, export_animations=False, export_apply=True, export_yup=True, export_image_format="JPEG", export_jpeg_quality=86)
print("EXPORTED", [r.name for r in roots])
if len(argv) > 1:
    for vs, ps, m in ((V, F, flat("hide", (.30, .16, .09), .7)), (SV, SF, flat("sad", (.10, .05, .03), .6))):
        me = bpy.data.meshes.new("x"); me.from_pydata(vs, [], ps); me.materials.append(m); COL.objects.link(bpy.data.objects.new("x", me))
    exec(open(os.path.join(HERE, "_preview.py"), encoding="utf-8").read())
    preview([], argv, {}, (3.0, 2.0, 2.2), (0, 0, 1.2), 42)
    c = bpy.context.scene.camera; c.location = (-2.6, -2.2, 2.3); c.rotation_euler = (Vector((0, -.1, 1.25)) - c.location).to_track_quat("-Z", "Y").to_euler(); bpy.context.scene.render.filepath = argv[1].replace(".jpg", "2.jpg"); bpy.ops.render.render(write_still=True)
