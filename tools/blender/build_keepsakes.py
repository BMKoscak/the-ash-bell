"""Small things to pick up and turn over, built headless in Blender:

  blender -b --factory-startup -P tools/blender/build_keepsakes.py -- <project_dir> <plates dir> [preview.jpg]

The plates come from keepsake_plates.py. Writes assets/models/hero/keepsakes.glb, one root per piece, real size, origin at its
middle, face toward Godot +Z, up +Y. Moving parts are named children:
  pocket_watch Lid | photograph | harmonica | bullet_mould Half | wanted_poster | music_box Lid, Cylinder, Key | wedding_ring
  miners_tag | locket Lid | compass Lid, Needle | toy_horse | rosary | tin_star | dice
Playing cards are made by the game from plates/cards.jpg (scripts/world/card_table.gd).
"""
import os, sys, math, random
argv = sys.argv[sys.argv.index("--") + 1:]
HERE = os.path.dirname(os.path.abspath(__file__))
src = open(os.path.join(HERE, "build_lootables.py"), encoding="utf-8").read()
exec(src[src.index("import os, sys"):src.index("def strongbox")])
PL = argv[1]; rnd = random.Random(14)


def pic(name, rough=.8, metal=0.0):
    m = bpy.data.materials.new("plate_" + name); b = next(n for n in m.node_tree.nodes if n.type == "BSDF_PRINCIPLED")
    t = m.node_tree.nodes.new("ShaderNodeTexImage"); t.image = bpy.data.images.load(os.path.join(PL, name + ".jpg")); m.node_tree.links.new(t.outputs["Color"], b.inputs["Base Color"])
    b.inputs["Roughness"].default_value = rough; b.inputs["Metallic"].default_value = metal; return m


def card(w, h, mat, u0, u1, y, s, curl=0.0, nu=10, nv=14, wear=0.0, z0=0.0):
    """A sheet facing -y (s=-1) or +y (s=1), carrying the slice u0..u1 of its picture."""
    bm = bmesh.new(); uvl = bm.loops.layers.uv.new("UVMap")
    def P(i, j):
        u, v = i / nu - .5, j / nv - .5; e = wear * noise.noise(Vector((u * 5, v * 7, 3)))
        return Vector((u * w * (1 + e * .3 * (abs(v) > .45)), y + curl * (u * u * 4 + v * v * 2.2) + e, z0 + v * h))
    g = [[bm.verts.new(P(i, j)) for i in range(nu + 1)] for j in range(nv + 1)]
    for j in range(nv):
        for i in range(nu):
            q = [(i, j), (i + 1, j), (i + 1, j + 1), (i, j + 1)]
            if s > 0: q.reverse()
            f = bm.faces.new([g[b][a] for a, b in q])
            for lp, (a, b) in zip(f.loops, q): lp[uvl].uv = (u0 + (u1 - u0) * ((a / nu) if s < 0 else 1 - a / nu), b / nv)
    return new_obj("card", bm, mat)


def disc(r, mat, y, s, seg=48, u=(0, 1), at=(0, 0)):
    bm = bmesh.new(); uvl = bm.loops.layers.uv.new("UVMap"); vs = [bm.verts.new((at[0] + math.cos(math.tau * i / seg) * r, y, at[1] + math.sin(math.tau * i / seg) * r)) for i in range(seg)]
    f = bm.faces.new(vs if s < 0 else vs[::-1])
    for lp in f.loops: X = (lp.vert.co.x - at[0]) / r * .5 + .5; X = X if s < 0 else 1 - X; lp[uvl].uv = (u[0] + (u[1] - u[0]) * X, (lp.vert.co.z - at[1]) / r * .5 + .5)
    return new_obj("disc", bm, mat, False)


def chain(pts, r, wire, mat):
    """Links along a path, every other one turned."""
    o = []; pts = [Vector(p) for p in pts]; d = 0; step = r * 2.5
    for a, b in zip(pts, pts[1:]):
        L0 = (b - a).length; t = (b - a).normalized(); s = t.orthogonal().normalized(); n = t.cross(s)
        while d < L0:
            c = a + t * d; q = s if len(o) % 2 else n; o.append(tube([c + t * math.cos(k * math.tau / 10) * r * 1.45 + q * math.sin(k * math.tau / 10) * r for k in range(10)], wire, mat, 5, True)); d += step
        d -= L0
    return o

F = FRONT
M_BRASS = pic("brass", .3, .88)       # the kit's brass is pitted sheet metal: blotchy this close
M_NICKEL = pic("nickel", .28, .9)


def rcube(S, mat, r, seg=4):
    bm = bmesh.new(); bmesh.ops.create_cube(bm, size=S)
    bmesh.ops.bevel(bm, geom=bm.edges[:], offset=r, segments=seg, profile=.5, affect="EDGES"); box_uv(bm, 1.0)
    o = new_obj("cube", bm, mat, True); o.data.set_sharp_from_angle(angle=math.radians(50)); return o


def pocket_watch():
    R = .0245; bow = R + .0115
    o = [L([(0, .0066), (.016, .0062), (.022, .0045), (R, .001), (R + .0004, -.001), (R - .0004, -.0032), (.0232, -.0036)], (0, 0, 0), M_BRASS, (-90, 0, 0), 56), disc(.0226, pic("watch_dial", .5), -.0022, -1), L([(.0222, 0), (.0236, .0006), (.0236, .0018), (.0226, .002)], (0, -.0020, 0), M_BRASS, F, 56)]
    o += [L([(0, 0), (.0026, 0), (.0026, .003), (.0042, .0035), (.0042, .0075), (.003, .0085), (0, .0087)], (0, 0, R - .0005), M_BRASS, seg=20), tube([(math.sin(a) * .0068, 0, bow + math.cos(a) * -.0062) for a in [math.tau * i / 22 for i in range(22)]], .0011, M_BRASS, 8, True)]
    for a, l, w in ((95, .0118, .0013), (60, .0178, .0009)):       # ten past three
        t = math.radians(a); o.append(B((w, .0004, l), (math.sin(t) * l * .42, -.0030, math.cos(t) * l * .42), M_CAST, .0002, (0, a, 0)))
    o += [L([(0, 0), (.0013, 0), (.0011, .0006), (0, .0007)], (0, -.0030, 0), M_BRASS, F, 14), B((.0004, .0003, .0036), (0, -.0026, -.0078), M_CAST, 0, (0, 40, 0))] + chain([(0, .001, bow + .005), (.012, .004, bow + .012), (.028, .008, bow + .004), (.036, .010, bow - .022), (.032, .010, bow - .045)], .0017, .00045, M_BRASS)
    lid = [L([(0, .0046), (.014, .0044), (.021, .0030), (R, .0006), (R + .0004, 0), (R - .001, .0002)], (0, -.0034, 0), M_BRASS, F, 56), disc(.0232, pic("watch_lid", .34, .85), -.0036, 1)]
    lid += [tube([(math.cos(a) * r, -.0034 - .0047 * (1 - (r / R) ** 3), math.sin(a) * r) for a in [math.tau * i / 48 for i in range(48)]], .00028, M_GOLD, 5, True) for r in (.012, .0165)]
    for i in range(16): a = math.tau * i / 16; lid.append(tube([(math.cos(a) * .0125, -.0081, math.sin(a) * .0125), (math.cos(a + .2) * .0145, -.0079, math.sin(a + .2) * .0145), (math.cos(a + .39) * .0162, -.0074, math.sin(a + .39) * .0162)], .00025, M_GOLD, 4))
    return prop("pocket_watch", o, [pivot("Lid", (-R, -.0034, 0), lid)])


def photograph():
    w, h = .108, .1626; m = pic("photo", .55)
    return prop("photograph", [card(w, h, m, 0, .5, -.0006, -1, .0035), card(w, h, m, .5, 1, .0006, 1, .0035)] + [tube([(sx * w / 2 * u, .0035 * (u * u * 1 + v * v * .55) , h / 2 * v) for u, v in e], .0007, M_PAPER, 5) for sx, e in ((1, [(1, -1 + k / 5) for k in range(11)]), (-1, [(1, -1 + k / 5) for k in range(11)]))] + [tube([(w / 2 * (-1 + k / 5), .0035 * ((-1 + k / 5) ** 2 + .55), s * h / 2) for k in range(11)], .0007, M_PAPER, 5) for s in (-1, 1)])


def wanted_poster():
    m = pic("poster", .9); w, h = .200, .300
    return prop("wanted_poster", [card(w, h, m, 0, .5, -.0003, -1, .012, 18, 26, .0035), card(w, h, m, .5, 1, .0003, 1, .012, 18, 26, .0035)])


def harmonica():
    W = .102; o = [B((W - .004, .024, .0062), (0, .0, 0), M_WAL2, .0008)]
    for k in range(11): o.append(B((.0012, .012, .0054), (-W / 2 + .013 + k * .0076, -.0076, 0), M_PINE, 0))
    for k in range(10): o.append(B((.0062, .0004, .0046), (-W / 2 + .0168 + k * .0076, -.0122, 0), M_SOOT, 0))
    for s in (-1, 1):
        def f(u, v, s=s):
            x = -W / 2 + W * u; y = .0125 - .0245 * v; e = min(1, min(u, 1 - u) * 9) ** .5; q = math.sin(math.pi * min(1, v * .86 + .10)) ** .5
            return Vector((x, y, s * (.0032 + .0062 * e * q)))
        o += [sheet(f, 34, 14, M_NICKEL, (.1, .025), .0005), B((W, .025, .0007), (0, 0, s * .0033), M_BRASS, .0002)] + [L([(0, 0), (.0017, 0), (.0014, .0008), (0, .001)], (x, .001, s * .0036), M_BRASS, (0 if s > 0 else 180, 0, 0), 12) for x in (-W / 2 + .0035, W / 2 - .0035)]
        for i in range(12): t = (i - 5.5) * .006; o.append(tube([(t, .004, s * .0095), (t + .0022, .001, s * .0098), (t, -.002, s * .0097)], .00025, M_CAST, 4))
    return prop("harmonica", o)


def bullet_mould():
    """Tong mould for two round balls and a conical; the halves part on a pin."""
    def half(s, cut):
        o = [B((.034, .0135, .030), (0, s * .0069, .030), M_CAST, .0012)]
        o += [B((.020, .0085, .022), (0, s * .0060, .008), M_CAST, .002)]
        o += [tube([(0, s * .006, .000), (0, s * .010, -.022), (0, s * .020, -.045)], [.0052, .0042, .0036], M_CAST, 10), L([(0, 0), (.005, 0), (.0085, .008), (.0092, .035), (.0078, .066), (.009, .074), (.006, .080), (0, .081)], (0, s * .020, -.045), M_WAL2, (180 + s * 10, 0, 0), 20), L([(.0055, -.002), (.0066, 0), (.0066, .006), (.0055, .008)], (0, s * .0195, -.043), M_BRASS, (180 + s * 10, 0, 0), 18)]
        if cut:      # the cavities show when it opens
            for x, r in ((-.0085, .0057), (.0085, .0057)):
                o += [L([(r * math.cos(a), -r * math.sin(a)) for a in [math.pi / 2 * i / 6 for i in range(7)]], (x, s * .00005, .030), M_STEEL, (-90 * s, 0, 0), 24), L([(r, 0), (r + .0008, .0001)], (x, 0, .030), M_STEEL, (90 * s, 0, 0), 24), B((.0034, .0004, .0092), (x, 0, .0405), M_STEEL, 0)]
        return o
    pin = [L([(0, 0), (.0046, 0), (.0046, .0022), (0, .003)], (0, -.0125, .004), M_STEEL, F, 16), L([(0, 0), (.0046, 0), (.0046, .0022), (0, .003)], (0, .0125, .004), M_STEEL, (-90, 0, 0), 16)]
    turn_ = Matrix.Rotation(math.pi / 2, 4, "Z")
    A = join(half(-1, True), "a"); C = join(half(1, True), "c"); P = join(pin, "p")
    for x in (A, C, P): x.data.transform(turn_)
    ball = L([(.0056 * math.cos(a), .0056 * math.sin(a)) for a in [-math.pi / 2 + math.pi * i / 10 for i in range(11)]], (-.0, -.0085, .030), flat("lead", (.20, .20, .22), .5, .7), seg=22)
    return prop("bullet_mould", [A, ball], [pivot("Half", (0, 0, .004), [C, P])])


def music_box():
    W, D, H = .110, .075, .042; o = box5(W, D, H, (0, 0, -H / 2), .0045, M_WAL2, M_WAL) + [B((W + .005, D + .005, .004), (0, 0, -H / 2 + .001), M_WAL, .0012), B((W - .010, D - .010, .0012), (0, 0, -.004), M_BRASS, 0)]
    for z0 in (-.010, .010): o.append(B((W - .016, .0006, .0007), (0, -D / 2 - .0002, z0), M_GOLD, 0))
    for x0 in (-W / 2 + .008, W / 2 - .008): o.append(B((.0007, .0006, .0207), (x0, -D / 2 - .0002, 0), M_GOLD, 0))
    o += [L([(0, 0), (.0062, 0), (.0056, .0009), (0, .0011)], (0, -D / 2, .004), M_BRASS, F, 28), B((.0016, .0006, .0040), (0, -D / 2 - .0012, .0035), M_SOOT, 0)]
    o += [B((.052, .020, .0012), (-.006, .0205, .0052), M_STEEL, 0)] + [B((.0011, .0165, .0009), (-.031 + k * .00178, .0035, .0052), M_STEEL, 0) for k in range(29)] + [B((.006, .012, .010), (x, -.0115, .002), M_BRASS, .001) for x in (-.040, .030)] + [L([(0, 0), (.011, 0), (.011, .009), (0, .0095)], (.040, .014, -.003), M_BRASS, seg=26)]
    cyl = [L([(0, 0), (.0075, 0), (.0075, .062), (0, .062)], (-.036, -.0115, .0055), M_BRASS, (0, 90, 0), 30)]
    for i in range(120): a = rnd.uniform(0, 6.28); x = -.031 + rnd.randrange(29) * .00178; cyl.append(B((.0005, .0005, .0012), (x, -.0115 + math.cos(a) * .0079, .0055 + math.sin(a) * .0079), M_STEEL, 0, (math.degrees(a) - 90, 0, 0)))
    key = [tube([(0, D / 2, -.010), (0, D / 2 + .012, -.010)], .0014, M_BRASS, 8), tube([(.007 * math.cos(a) * (1.1 if math.cos(a) > 0 else 1.1), D / 2 + .013, -.010 + .0042 * math.sin(a)) for a in [math.tau * i / 20 for i in range(20)]], .0013, M_BRASS, 7, True)]
    z = H / 2; lid = [B((W + .004, D + .004, .007), (0, 0, z + .0042), M_WAL2, .002), B((W - .012, D - .012, .0012), (0, 0, z + .0003), M_RED_VELVET, 0)]
    lid += [tube([(x0 + sx * .010 * math.cos(a) * (1 - a / 9), sy * (D / 2 - .012) + .006 * math.sin(a) * (1 - a / 9), z + .0080) for a in [k * .5 for k in range(16)]], .0005, M_GOLD, 5) for sx in (-1, 1) for sy in (-1, 1) for x0 in (sx * .036,)] + [B((W - .016, .0008, .0006), (0, s * (D / 2 - .006), z + .0078), M_GOLD, 0) for s in (-1, 1)]
    return prop("music_box", o, [pivot("Lid", (0, D / 2, z), lid), pivot("Cylinder", (0, -.0115, .0055), cyl), pivot("Key", (0, D / 2, -.010), key)])


def wedding_ring():
    R = .0098; seg = 72; m = pic("ring", .22, 1.0); bm = bmesh.new(); uvl = bm.loops.layers.uv.new("UVMap")
    g = [[bm.verts.new((math.cos(a) * R, y, math.sin(a) * R)) for y in (-.0026, .0026)] for a in [math.tau * i / seg for i in range(seg)]]
    for i in range(seg):
        f = bm.faces.new((g[i][0], g[i][1], g[(i + 1) % seg][1], g[(i + 1) % seg][0]))
        for lp, uv in zip(f.loops, ((i, 0), (i, 1), (i + 1, 1), (i + 1, 0))): lp[uvl].uv = (uv[0] / seg, uv[1])
    bm.normal_update()
    if bm.faces[:][0].normal.dot(Vector((-1, 0, 0))) < 0: bmesh.ops.reverse_faces(bm, faces=bm.faces[:])
    gold = flat("wedding_gold", (.86, .60, .24), .16, 1.0)
    return prop("wedding_ring", [new_obj("in", bm, m), L([(R, -.0026), (R + .0008, -.0027), (R + .0018, -.0015), (R + .0021, 0), (R + .0018, .0015), (R + .0008, .0027), (R, .0026)], (0, 0, 0), gold, F, seg)])


def miners_tag():
    R = .021; m = pic("tag", .42, .8); ed = [L([(R - .0002, -.0009), (R + .0007, -.0007), (R + .0007, .0007), (R - .0002, .0009)], (0, 0, 0), M_BRASS, F, 48)]
    c = [disc(R, m, -.0009, -1, 48, (0, .5)), disc(R, m, .0009, 1, 48, (.5, 1))] + ed + [L([(.0016, -.0012), (.0027, -.0012), (.0027, .0012), (.0016, .0012)], (0, 0, R - .0045), M_BRASS, F, 18), disc(.0016, M_SOOT, -.0011, -1, 14, at=(0, R - .0045)), disc(.0016, M_SOOT, .0011, 1, 14, at=(0, R - .0045)), tube([(math.cos(a) * .0055, math.sin(a) * .0016, R - .0045 + .0062 + math.sin(a) * .0066) for a in [math.tau * i / 22 for i in range(22)]], .0007, M_STEEL, 7, True)]
    c += [tube([(0, 0, R + .008), (.010, .002, R + .020), (.024, .005, R + .016), (.036, .006, R - .004), (.030, .006, R - .028)], .0011, M_HIDE, 7)]
    return prop("miners_tag", c)


def locket():
    a, b = .0125, .0160; m = pic("locket", .45, .25); el = lambda s, y, k=1.0: [(math.cos(t) * a * k, y, math.sin(t) * b * k) for t in [math.tau * i / 40 for i in range(40)]]
    def shell(s): 
        f = lambda u, v: Vector((math.cos(math.tau * u) * a * math.sin(v * math.pi / 2), s * .0042 * math.cos(v * math.pi / 2) ** .7, math.sin(math.tau * u) * b * math.sin(v * math.pi / 2)))
        return sheet(f, 44, 12, M_BRASS, (.05, .03))
    def face(y, s, u0):
        bm = bmesh.new(); uvl = bm.loops.layers.uv.new("UVMap"); vs = [bm.verts.new((math.cos(t) * a * .90, y, math.sin(t) * b * .90)) for t in [math.tau * i / 40 for i in range(40)]]; q = bm.faces.new(vs if s < 0 else vs[::-1])
        for lp in q.loops: X = lp.vert.co.x / b * .5; lp[uvl].uv = (u0 + (.25 + X * .5 if s < 0 else .25 - X * .5), .5 + lp.vert.co.z / b * .5)
        return new_obj("face", bm, m, False)
    o = [shell(1), face(-.0002, -1, 0), tube(el(1, 0), .0007, M_BRASS, 7, True), tube([(math.cos(t) * .0032, 0, b + .003 + math.sin(t) * .0032) for t in [math.tau * i / 16 for i in range(16)]], .0006, M_BRASS, 6, True)] + chain([(0, 0, b + .006), (.010, .002, b + .016), (.026, .005, b + .012), (.034, .006, b - .012), (.026, .006, b - .034), (.010, .005, b - .046)], .0011, .0003, M_BRASS)
    lid = [shell(-1), face(-.0006, 1, .5), tube(el(-1, -.0008), .0006, M_BRASS, 7, True)] + [tube([(math.cos(t) * r * .8, -.0044 + .0016 * (r / .006) ** 2, math.sin(t) * r) for t in [math.tau * i / 20 for i in range(20)]], .00025, M_GOLD, 5, True) for r in (.004, .006)]
    return prop("locket", o, [pivot("Lid", (-a, -.0004, 0), lid)])


def compass():
    R = .027; o = [L([(0, .0085), (.022, .0085), (R - .001, .0065), (R, .003), (R, -.0045), (R - .0012, -.0052), (R - .0024, -.0046), (R - .0024, -.0005)], (0, 0, 0), M_BRASS, (-90, 0, 0), 56), disc(R - .0022, pic("compass", .6), -.0006, -1), L([(0, 0), (.0012, 0), (.0006, .0026), (0, .003)], (0, -.0006, 0), M_BRASS, F, 12), tube([(math.sin(a) * .0055, 0, R + .0045 - math.cos(a) * .0052) for a in [math.tau * i / 20 for i in range(20)]], .0009, M_BRASS, 7, True)]
    bm = bmesh.new(); y = -.0034
    for sg in (1, -1):
        p = [bm.verts.new(q) for q in ((-.0017, y, 0), (.0017, y, 0), (0, y - .0003, sg * .0195))]; bm.faces.new(p if sg > 0 else [p[1], p[0], p[2]])
    box_uv(bm, 1); nd = new_obj("n", bm, flat("blued_steel", (.03, .06, .16), .25, .9), False); s = nd.modifiers.new("t", "SOLIDIFY"); s.thickness = .0005
    red = B((.0022, .0007, .0050), (0, y - .0002, .0135), flat("needle_red", (.55, .05, .03), .5), 0, (0, 45, 0))
    lid = [L([(0, .0030), (.020, .0028), (R - .001, .0012), (R, 0), (R - .0016, .0002), (.020, .0018), (0, .0020)], (0, -.0054, 0), M_BRASS, F, 56)]
    return prop("compass", o, [pivot("Needle", (0, y, 0), [nd, red, L([(0, 0), (.0021, 0), (.0015, .0010), (0, .0012)], (0, y - .0002, 0), M_BRASS, F, 16)]), pivot("Lid", (-R, -.0054, 0), lid)])


def toy_horse():
    """Whittled from one billet of pine and rubbed by a small hand. Metaballs, then knife facets."""
    mb = bpy.data.metaballs.new("mb"); mb.resolution = .0022; mb.render_resolution = .0022; mb.threshold = .35; ob = bpy.data.objects.new("mb", mb); COL.objects.link(ob)
    def limb(a, b, ra, rb, n=7):
        for i in range(n): t = i / (n - 1); e = mb.elements.new(); e.co = Vector(a).lerp(Vector(b), t); e.radius = (ra + (rb - ra) * t) * 1.55
    limb((.026, 0, .010), (-.022, 0, .012), .0125, .0115); limb((.026, 0, .014), (.043, 0, .036), .0100, .0068); limb((.041, 0, .038), (.060, 0, .030), .0066, .0040); limb((.041, .0032, .044), (.040, .0036, .049), .0020, .0014, 3); limb((.041, -.0032, .044), (.040, -.0036, .049), .0020, .0014, 3)
    for x, dx in ((.024, .003), (-.022, -.003)):
        for s in (-1, 1): limb((x, s * .0062, .004), (x + dx, s * .0072, -.020), .0062, .0036); limb((x + dx, s * .0072, -.020), (x + dx * 1.2, s * .0072, -.040), .0034, .0032)
    limb((-.032, 0, .014), (-.042, 0, -.012), .0040, .0030)
    bpy.context.view_layer.update(); me = bpy.data.meshes.new_from_object(ob.evaluated_get(bpy.context.evaluated_depsgraph_get())); bpy.data.objects.remove(ob)
    bm = bmesh.new(); bm.from_mesh(me)
    seen, parts_ = set(), []       # crumbs the field leaves loose are dropped
    for v in bm.verts:
        if v in seen: continue
        isle, todo = [], [v]; seen.add(v)
        while todo:
            a = todo.pop(); isle.append(a)
            for e in a.link_edges:
                b = e.other_vert(a)
                if b not in seen: seen.add(b); todo.append(b)
        parts_.append(isle)
    bmesh.ops.delete(bm, geom=[v for p in sorted(parts_, key=len)[:-1] for v in p], context="VERTS")
    for _ in range(3): bmesh.ops.smooth_vert(bm, verts=bm.verts[:], factor=.5, use_axis_x=True, use_axis_y=True, use_axis_z=True)
    bmesh.ops.triangulate(bm, faces=bm.faces[:])
    for v in bm.verts: v.co += v.normal * .00035 * noise.noise(v.co * 190)
    box_uv(bm, 3.0); h = new_obj("horse", bm, pbr("whittled_pine", "raw_plank_wall", tint=(0.60, 0.40, 0.25), sat=0.9), True); d = h.modifiers.new("f", "DECIMATE"); d.ratio = .55; h.data.set_sharp_from_angle(angle=math.radians(28))
    pl = [B((.088, .032, .007), (0, 0, -.0455), M_PINE, .0015)]
    m = pic("horse", .85); bm = bmesh.new(); uvl = bm.loops.layers.uv.new("UVMap"); f = bm.faces.new([bm.verts.new(p) for p in ((-.038, .013, -.0491), (.038, .013, -.0491), (.038, -.013, -.0491), (-.038, -.013, -.0491))])
    for lp, uv in zip(f.loops, ((0, 0), (1, 0), (1, 1), (0, 1))): lp[uvl].uv = uv
    bm.normal_update()
    if f.normal.z > 0: bmesh.ops.reverse_faces(bm, faces=[f])
    eyes = [L([(0, 0), (.0011, 0), (0, .0007)], (.0465, s * .0060, .0385), M_SOOT, (-90 * s, 0, 0), 10) for s in (-1, 1)]
    return prop("toy_horse", [h, new_obj("name", bm, m, False)] + pl + eyes)


def rosary():
    o = []; bead = flat("jet_bead", (.018, .014, .014), .22); red = M_WAL
    pts = [Vector((math.sin(a) * .040 * (1 + .10 * math.cos(2 * a)), .002 * math.sin(3 * a), .030 + math.cos(a) * .050)) for a in [math.pi + math.tau * i / 59 for i in range(60)]]
    o.append(tube(pts[:-1], .0004, M_STEEL, 5, True))
    for i in range(1, 59):
        big = i % 11 == 0; r = .0034 if big else .0025; cs = i == 33
        o.append(L([(r * math.cos(t), r * math.sin(t)) for t in [-math.pi / 2 + math.pi * k / 8 for k in range(9)]], pts[i], M_SILVER if cs else (red if big else bead), (rnd.uniform(0, 90), 0, 0), 14))
    j = pts[0]; o.append(L([(0, -.0008), (.0052, -.0006), (.0056, 0), (.0052, .0006), (0, .0008)], j, M_STEEL, F, 20)); z = j.z - .008
    for k in range(4): o.append(L([(.0027 * math.cos(t), .0027 * math.sin(t)) for t in [-math.pi / 2 + math.pi * q / 8 for q in range(9)]], (0, 0, z), bead, seg=14)); z -= .0068
    o.append(tube([(0, 0, j.z - .004), (0, 0, z)], .0004, M_STEEL, 5)); z -= .001
    o += [B((.0050, .0030, .034), (0, 0, z - .017), M_WAL2, .0008), B((.021, .0030, .0050), (0, 0, z - .0105), M_WAL2, .0008)] + [L([(.0026, -.0018), (.0031, 0), (.0026, .0018)], p, M_STEEL, r, 14) for p, r in (((0, 0, z - .0335), (0, 0, 0)), ((-.0100, 0, z - .0105), (0, 90, 0)), ((.0100, 0, z - .0105), (0, 90, 0)))]
    o += [tube([(-.0065, -.0022, z - .0085), (0, -.0024, z - .0095), (.0065, -.0022, z - .0085)], .0008, M_STEEL, 6), tube([(0, -.0024, z - .009), (0, -.0026, z - .018), (.0006, -.0022, z - .025)], [.0014, .0012, .0008], M_STEEL, 7), L([(0, -.0016), (.0014, -.0006), (.0014, .0008), (0, .0018)], (0, -.0026, z - .0068), M_STEEL, seg=10)]
    return prop("rosary", o)


def tin_star():
    m = pic("star", .42, .75); R, r = .030, .0135; P = []
    for i in range(10): a = math.pi / 2 + math.tau * i / 10; q = R if i % 2 == 0 else r; P.append((math.cos(a) * q, math.sin(a) * q))
    o = []; N = 9
    for s in (-1, 1):
        bm = bmesh.new(); uvl = bm.loops.layers.uv.new("UVMap"); made = {}
        def V(x, z):
            k = (round(x, 6), round(z, 6))
            if k not in made:
                edge = .0006; rise = (.0018 if s < 0 else .0002) * max(0, 1 - math.hypot(x, z) / R)
                dent = .0042 * math.exp(-(math.hypot(x - .0085, z - .0105) / .0036) ** 2)       # where a ball struck it
                made[k] = bm.verts.new((x, s * (edge + rise) + dent, z))
            return made[k]
        def face(pts):
            f = bm.faces.new([V(*p) for p in (pts if s < 0 else pts[::-1])])
            for lp in f.loops: X = lp.vert.co.x / R * .5; lp[uvl].uv = ((.25 + X * .5) if s < 0 else (.75 - X * .5), .5 + lp.vert.co.z / R * .5)
        for i in range(10):
            A, C = P[i], P[(i + 1) % 10]; g = lambda a, c: ((A[0] * a + C[0] * c) / N, (A[1] * a + C[1] * c) / N)
            for a in range(N):
                for c in range(N - a):
                    face([g(a, c), g(a + 1, c), g(a, c + 1)])
                    if a + c < N - 1: face([g(a + 1, c), g(a + 1, c + 1), g(a, c + 1)])
        o.append(new_obj("star", bm, m, True))
    o += [tube([(x, 0, z) for x, z in P], .0007, M_STEEL, 6, True)] + [L([(0, 0), (.0030, .0004), (.0034, .0020), (.0020, .0040), (0, .0045)], (math.cos(math.pi / 2 + math.tau * i / 5) * (R + .001), .0018, math.sin(math.pi / 2 + math.tau * i / 5) * (R + .001)), M_STEEL, F, 16) for i in range(5)]
    o += [tube([(-.014, .0010, -.004), (-.014, .0042, -.004), (.013, .0048, -.004), (.014, .0014, -.004)], .0006, M_STEEL, 6), B((.004, .002, .004), (-.014, .0018, -.004), M_STEEL, .0004)]
    return prop("tin_star", o)


def dice():
    o = []; S = .0135; SP = {1: [(0, 0)], 2: [(-1, 1), (1, -1)], 3: [(-1, 1), (0, 0), (1, -1)], 4: [(-1, -1), (-1, 1), (1, -1), (1, 1)], 5: [(-1, -1), (-1, 1), (1, -1), (1, 1), (0, 0)], 6: [(-1, y) for y in (-1, 0, 1)] + [(1, y) for y in (-1, 0, 1)]}
    for k, (at, rot) in enumerate((((-.010, 0, 0), (0, 0, 18)), ((.0105, .003, 0), (0, 0, -33)))):
        q = [rcube(S, M_IVORY, .0022)]
        for n, (ax, sg) in ((6, (2, 1)), (6 if k else 1, (2, -1)), (2, (0, 1)), (5, (0, -1)), (3, (1, 1)), (4, (1, -1))):       # one of them has two sixes
            for a, b in SP[n]:
                p = [0, 0, 0]; p[ax] = sg * (S / 2 + .00004); e = [i for i in range(3) if i != ax]; p[e[0]] = a * S * .26; p[e[1]] = b * S * .26
                q.append(L([(0, .00012), (.00125, .00012), (.0014, 0)], p, M_SOOT, {(2, 1): (0, 0, 0), (2, -1): (180, 0, 0), (0, 1): (0, 90, 0), (0, -1): (0, -90, 0), (1, 1): (-90, 0, 0), (1, -1): (90, 0, 0)}[(ax, sg)], 12))
        j = join(q, "die"); j.data.transform(Matrix.Translation(at) @ Matrix.Rotation(math.radians(rot[2]), 4, "Z")); o.append(j)
    return prop("dice", o)


roots = [pocket_watch(), photograph(), wanted_poster(), harmonica(), bullet_mould(), music_box(), wedding_ring(), miners_tag(), locket(), compass(), toy_horse(), rosary(), tin_star(), dice()]
out = os.path.join(argv[0], "assets", "models", "hero", "keepsakes.glb")
bpy.ops.export_scene.gltf(filepath=out, export_format="GLB", export_apply=True, export_yup=True, export_image_format="JPEG", export_jpeg_quality=90)
print("EXPORTED", len(roots), os.path.getsize(out))
if len(argv) > 2:
    mv = {"pocket_watch": ("z", -2.0), "locket": ("z", -2.1), "compass": ("z", -2.2), "music_box": ("x", -1.8), "bullet_mould": ("x", .0)}
    for r in roots:
        for c in r.children_recursive:
            n = c.name.split(".")[0]
            if n == "Lid": setattr(c.rotation_euler, *mv[r.name])
            if n == "Half": c.rotation_euler.y = -1.15
    argv = [argv[0], argv[2]]
    exec(open(os.path.join(HERE, "_preview.py"), encoding="utf-8").read())
    P = {}
    for i, r in enumerate(["photograph", "wanted_poster", "music_box", "harmonica", "toy_horse", "bullet_mould", "rosary", "pocket_watch", "compass", "locket", "miners_tag", "tin_star", "wedding_ring", "dice"]):
        P[r] = (-.33 + .13 * (i % 7) if i < 7 else -.30 + .085 * (i - 7), 0, .40 if i < 7 else .24)
    P["wanted_poster"] = (-.2, .15, .42); P["photograph"] = (-.36, 0, .40)
    preview(roots, argv, P, (0, -1.0, .36), (0, 0, .32), 42)
    sc = bpy.context.scene; sc.render.resolution_x, sc.render.resolution_y = 900, 640
    sc.camera.data.clip_start = .005
    for i, r in enumerate(roots):
        big = r.name in ("wanted_poster", "photograph", "harmonica", "music_box", "toy_horse", "bullet_mould", "rosary"); d = {"wanted_poster": .5, "photograph": .3, "wedding_ring": .05, "dice": .07}.get(r.name, .22 if big else .105)
        for k, dr in enumerate((Vector((.25, -1, .35)), Vector((-.3, 1, .2)))):
            if r.name == "toy_horse" and k: dr = Vector((.1, -.5, -1))
            if r.name == "bullet_mould" and not k: dr = Vector((-1, -.35, .55))
            e = r.location + dr.normalized() * d; sc.camera.location = e; sc.camera.rotation_euler = (r.location - e).to_track_quat("-Z", "Y").to_euler(); sc.camera.data.lens = 40
            sc.render.filepath = argv[1].replace(".jpg", "_%s_%d.jpg" % (r.name, k)); bpy.ops.render.render(write_still=True)
