"""Red Hollow's chapel, its bell, the crypt under it and the things kept there, built headless:

  blender -b --factory-startup -P tools/blender/build_chapel.py -- <project_dir> [piece,piece]

Writes assets/models/town/chapel.glb, one root per piece. "chapel" and "crypt" share one origin:
the middle of the front door sill, ground level, the nave running toward Blender +Y (Godot -Z).
Everything else stands on its own origin.
"""
import os, sys
_here = os.path.dirname(os.path.abspath(__file__))
exec(compile(open(os.path.join(_here, "build_interiors.py"), encoding="utf-8").read().split('@piece("bar")')[0], "build_interiors.py", "exec"))
bpy.context.preferences.edit.use_global_undo = False
ONLY = argv[1].split(",") if len(argv) > 2 else None
exec(open(os.path.join(_here, "_finish.py"), encoding="utf-8").read())
_piece = piece
piece = lambda name: _piece(name) if not ONLY or name in ONLY else (lambda fn: fn)
Rm = lambda a, ax: Matrix.Rotation(a, 3, ax)
P3 = lambda x, y, z: Vector((x, y, z))

M_WHITE = PAINTS["bone"]
M_LIME = pbr("limewash", "clay_plaster", (1.05, .99, .88), .35)
M_SHAKE = M_ROOF_WOOD
M_CRYPT = pbr("crypt_stone", "rock_wall_10", (.62, .57, .52), .45)
M_FLAG = pbr("crypt_flags", "red_sandstone_wall", (.46, .43, .41), .3)
M_TOMB = pbr("tomb_stone", "clay_plaster", (.60, .58, .54), .2)
M_ROCKF = pbr("mine_rock_face", "rock_face_03", (.74, .56, .46), .7)
M_BONE = flat("old_bone", (.25, .185, .115), .8)
M_SOCKET = flat("bone_dark", (.05, .035, .025), .95)
M_SHROUD = pbr("shroud", "rough_linen", (.44, .38, .30), .4)
M_WAX = flat("altar_wax", (.72, .64, .48), .45)
M_WICKB = flat("wick_black", (.03, .025, .02), .9)
M_ALTARC = pbr("altar_cloth", "rough_linen", (.92, .88, .78), .2)
M_REDC = pbr("altar_red", "rough_linen", (.34, .04, .035), .9)
M_ROPE = pbr("bell_hemp", "rough_linen", (.66, .52, .34), .6)
M_SALLY = pbr("sally_wool", "rough_linen", (.42, .06, .05), .9)
M_GOLDL = flat("gilt", (.62, .42, .14), .32, 1.0)
M_IRONW = pbr("wrought_iron", "metal_plate_02", (.10, .095, .09), .3, .8)
M_WOOL = pbr("priest_wool", "rough_linen", (.075, .07, .078), .25)
M_LINING = pbr("coat_lining", "rough_linen", (.17, .05, .05), .8)
M_LINENW = pbr("collar_linen", "rough_linen", (.95, .91, .82), .1)
M_HORN = flat("horn_button", (.06, .045, .035), .25)
M_SOOT = flat("mould_soot", (.018, .014, .012), .95)
M_CLAYM = pbr("mould_clay", "clay_block_wall", (.50, .36, .28), .55)
M_CLAYIN = pbr("mould_clay_in", "clay_plaster", (.20, .14, .11), .5)
M_LEATHER2 = flat("strap_leather", (.09, .045, .025), .7)
M_VOID = flat("void", (.004, .004, .004), 1.0)


def picture(name, fn, w, h, rough=.6, metal=0.0, emit=0.0, alpha=False):
    """A material whose colour is drawn here with numpy: fn(x 0..1, y 0..1 up) -> rgb or rgba."""
    y, x = np.mgrid[0:h, 0:w]; x = (x + .5) / w; y = (y + .5) / h
    c = fn(x, y); px = np.ones((h, w, 4), np.float32); px[..., :c.shape[-1]] = np.clip(c, 0, 1)
    px[..., :3] **= 1 / 2.2
    im = bpy.data.images.new(name, w, h, alpha=alpha); im.pixels.foreach_set(px.ravel()); im.update(); im.pack()
    m = flat(name, (1, 1, 1), rough, metal); nt = m.node_tree
    b = next(n for n in nt.nodes if n.type == "BSDF_PRINCIPLED"); t = nt.nodes.new("ShaderNodeTexImage"); t.image = im
    nt.links.new(t.outputs["Color"], b.inputs["Base Color"])
    if emit:
        nt.links.new(t.outputs["Color"], b.inputs["Emission Color"]); b.inputs["Emission Strength"].default_value = emit
    if alpha:
        nt.links.new(t.outputs["Alpha"], b.inputs["Alpha"]); m.surface_render_method = "BLENDED"
    return m


def fbm(x, y, seed=0, octs=5, f=3):
    rng = np.random.default_rng(seed); s = np.zeros_like(x)
    for o in range(octs):
        for _ in range(5):
            a = rng.random() * math.tau; k = f * 2 ** o * (.7 + .6 * rng.random())
            s += np.sin((x * math.cos(a) + y * math.sin(a)) * k * math.tau + rng.random() * math.tau) / (5 * 1.7 ** o)
    return s


def glass_art(x, y):
    """Four lancets side by side: a bell, a lamp, a rider under a star, a hand on a rope."""
    n = 4; i = np.floor(x * n).astype(int); u = (x * n - i) * 2 - 1; v = y * 3.2
    c = np.zeros(x.shape + (3,)); lead = np.zeros(x.shape)
    cols = np.array([[.05, .11, .34], [.36, .03, .03], [.06, .24, .12], [.52, .30, .05], [.15, .05, .26], [.55, .46, .26]])
    # A field of diamonds with a coloured border.
    a, b = (u * 2.2 + v * 1.8), (u * 2.2 - v * 1.8)
    cell = (np.floor(a) * 7 + np.floor(b) * 13 + i * 5).astype(int) % 11
    c[:] = cols[np.array([0, 0, 4, 0, 2, 0, 5, 0, 4, 0, 2])[cell]]
    lead = np.maximum(lead, (np.minimum(a % 1, 1 - a % 1) < .045) | (np.minimum(b % 1, 1 - b % 1) < .045))
    edge = np.abs(u) > .74; k = (np.floor(v * 3) + (u > 0) + i).astype(int) % 3
    c[edge] = cols[np.array([1, 3, 0])[k]][edge]
    lead = np.maximum(lead, (np.abs(np.abs(u) - .74) < .025) | (edge & (np.minimum(v * 3 % 1, 1 - v * 3 % 1) < .06)))
    def put(d, col, w=.028):        # signed distance below zero is inside
        nonlocal lead
        c[d < 0] = col; lead = np.where(d < -w, 0, lead); lead = np.maximum(lead, np.abs(d) < w)
    cy = 1.62; r = np.hypot(u, v - cy)
    put(r - .62, cols[3] * .8); put(r - .52, cols[1])
    gold, pale, dark = np.array([.72, .46, .08]), np.array([.68, .62, .44]), np.array([.10, .07, .05])
    def bell_d(): h = np.clip((v - cy + .36) / .66, 0, 1); return np.where((v > cy - .36) & (v < cy + .32), np.abs(u) - (.36 - .2 * np.sqrt(h) - .02 * h), .5)
    for q in range(4):
        m = i == q; big = np.full(x.shape, 9.0)
        if q == 0: put(np.where(m, bell_d(), big), gold); put(np.where(m, np.hypot(u, v - cy + .42) - .075, big), pale)
        if q == 1:
            put(np.where(m, np.maximum(np.abs(u) - .2, np.abs(v - cy) - .28), big), pale)
            put(np.where(m, np.hypot(u / .7, (v - cy) / 1.5) - .13, big), np.array([.95, .55, .08]))
        if q == 2:
            put(np.where(m, np.abs(u) + np.abs(v - cy - .24) - .15, big), pale)
            put(np.where(m, np.maximum(np.abs(u) * .9 + (v - cy) * .9, -.42 - (v - cy)), big), dark)
        if q == 3:
            put(np.where(m, np.maximum(np.abs(u) - .05, np.abs(v - cy) - .5), big), gold)
            put(np.where(m, np.hypot(u / 1.4, v - cy + .02) - .14, big), pale)
    for yy, s in ((.45, 0), (2.75, 1)):
        put(np.hypot(u, v - yy) - .3, cols[(3, 0)[s]]); put(np.hypot(u, v - yy) - .17, cols[(1, 3)[s]])
    grain = 1 + .28 * fbm(x * 4, y * 3, 5, 5, 4); c *= grain[..., None] * 1.5
    c[lead > 0] = (.006, .006, .007)
    return c


M_STAINED = picture("stained_glass", glass_art, 1024, 820, .18, 0, .55)


def bronze(x, y):
    n = fbm(x * 2, y * 2, 11, 6, 2); s = fbm(x * 7, y * .5, 12, 5, 3); f = fbm(x * 9, y * 9, 13, 4, 5)
    base = np.array([.33, .20, .10]) * (1 + .25 * n + .12 * f)[..., None]
    v = np.clip((s * .8 + n * .5 - .12) * 2.0, 0, 1)[..., None] * np.clip(1.15 - y, .25, 1)[..., None]
    c = base * (1 - v * .7) + np.array([.13, .25, .20]) * v * .7
    soot = np.clip(.5 - y * 2.2 + .5 * n, 0, .6)[..., None]
    return c * (1 - soot) + np.array([.03, .028, .026]) * soot


M_BRONZE = picture("bell_bronze", bronze, 1024, 1024, .38, .92)


def web(x, y):
    """A corner web: spokes from the corner, sagging threads between them, dust."""
    r = np.hypot(x, y); a = np.arctan2(y, x) / (math.pi / 2); rng = np.random.default_rng(3); al = np.zeros_like(x)
    sp = np.sort(np.concatenate([[0.0, 1.0], rng.uniform(.06, .94, 9)]))
    for q in sp: al = np.maximum(al, np.exp(-((a - q) * r * 560) ** 2 / 2) * (r < .98) * .8)
    j = np.clip(np.searchsorted(sp, a.ravel()) - 1, 0, len(sp) - 2).reshape(a.shape); t = (a - sp[j]) / (sp[j + 1] - sp[j])
    sag = 1 - .16 * np.sin(t * math.pi) * (sp[j + 1] - sp[j]) * 5
    ring = r / sag; k = ring * 15; al = np.maximum(al, np.exp(-((k - np.round(k)) * 19) ** 2) * (ring < .93) * (np.sin(np.round(k) * 9 + j * 2.7) > -.75) * .6)
    al = np.maximum(al, np.clip(fbm(x, y, 8, 5, 3) * .35 - r * .3 + .02, 0, .3))
    return np.dstack([np.full_like(x, .52), np.full_like(x, .50), np.full_like(x, .46), al * np.clip(1.08 - r, 0, 1) ** .4])


M_WEB = picture("cobweb", web, 512, 512, .9, 0, 0, True)
if not ONLY: _w = bpy.data.images["cobweb"]; _w.filepath_raw = os.path.join(PROJ, "assets", "textures", "cobweb.png"); _w.file_format = "PNG"; _w.save()


def grid(B, fn, nu, nv, mat, uvs=(1, 1), smooth=True, skip=None, flip=False, wrap=False):
    pts = [[fn(i / nu, j / nv) for i in range(nu + 1)] for j in range(nv + 1)]
    for j in range(nv):
        for i in range(nu):
            q = [pts[j][i], pts[j][i + 1], pts[j + 1][i + 1], pts[j + 1][i]]
            if q[0] is None or q[1] is None or q[2] is None or q[3] is None or (skip and skip((i + .5) / nu, (j + .5) / nv)): continue
            uv = [(i / nu * uvs[0], j / nv * uvs[1]), ((i + 1) / nu * uvs[0], j / nv * uvs[1]), ((i + 1) / nu * uvs[0], (j + 1) / nv * uvs[1]), (i / nu * uvs[0], (j + 1) / nv * uvs[1])]
            if flip: q.reverse(); uv.reverse()
            try: B.quad(q, uv, mat).smooth = smooth
            except ValueError: pass


NZ = lambda p, s=1.0, o=0.0: noise.noise(Vector((p[0] * s + o, p[1] * s - o, p[2] * s + o * .5)))


# ---------------------------------------------------------------- the chapel
BASE = .35
NW, ND, NY0 = 8.4, 13.2, 2.85        # nave: outside width, depth, front wall
TW, TD = 3.5, 3.0                   # tower: width, depth (its front wall is y = 0)
WALLH, PITCH = 4.6, 1.05
LAN = (.95, 1.25, 2.45)             # lancet: width, sill, height
T = WALL


def arch(u0, u1, v1, n=10):
    """Pointed arch from the left springing to the right: two arcs struck from the far sides."""
    w = u1 - u0; r = w * 1.08; rise = math.sqrt(r * r - (r - w / 2) ** 2); vs = v1 - rise; pts = []
    for k in range(n + 1):
        a = math.acos((r - w / 2) / r) * k / n; pts.append((u0 + r - r * math.cos(a), vs + r * math.sin(a)))
    return pts + [(u0 + u1 - u, v) for u, v in reversed(pts[:-1])], vs


def lancet(B, RB, W, u, v0, w, h, art, trim):
    u0, u1 = u - w / 2, u + w / 2; v0, v1 = snap(v0, v0 + h); pts, vs = arch(u0, u1, v1 - .02)
    for n, mat, BB, flip in ((.012, trim, B, False), (-T - .004, M_LIME, RB, True)):
        for (a, va), (b, vb) in zip(pts[:-1], pts[1:]):
            q = [W.p(a, va, n), W.p(b, vb, n), W.p(b, v1, n), W.p(a, v1, n)]
            if (q[2] - q[1]).length < 1e-4: q.pop(2)
            elif (q[3] - q[0]).length < 1e-4: q.pop(3)
            uv = [(p.dot(W.U) * .5, p.z * .5) for p in q]
            if len(q) > 2: BB.quad(q[::-1] if flip else q, uv[::-1] if flip else uv, mat)
    out = [(u0, v0)] + pts + [(u1, v0)]
    for BB, n0, n1, wd, m in ((B, 0, .06, .1, trim), (RB, -T, -T - .05, .09, M_TRIM_DARK)):     # moulding round the opening
        for (a, va), (b, vb) in zip(out[:-1], out[1:]):
            d = Vector((b - a, vb - va)); l = d.length; d /= l; o = Vector((-d.y, d.x)); c = Vector((a + b, va + vb)) / 2 + o * wd / 2
            R3 = Matrix((W.U * d.x + W.V * d.y, W.N, W.U * o.x + W.V * o.y)).transposed()
            BB.box(W.p(c.x, c.y, (n0 + n1) / 2), (l + .02, abs(n1 - n0), wd), m, rot=R3)
    for (a, va), (b, vb) in zip(out[:-1], out[1:]):        # the reveal
        RB.quad([W.p(a, va, .02), W.p(a, va, -T), W.p(b, vb, -T), W.p(b, vb, .02)], [(0, va), (.1, va), (.1, vb + .2), (0, vb + .2)], M_LIME)
    W.box(B, u0 - .15, u1 + .15, v0 - .07, v0, -.02, .12, trim); W.box(RB, u0 - .12, u1 + .12, v0 - .05, v0, -T - .1, -T, M_TRIM_DARK)
    f = lambda a, v: ((art + .5 + (a - u) / w * .98) / 4, (v - v0) / (v1 - v0))
    for (a, va), (b, vb) in zip(pts[:-1], pts[1:]):
        q = [(a, v0), (b, v0), (b, vb), (a, va)]
        B.quad([W.p(x, z, -.08) for x, z in q], [f(x, z) for x, z in q], M_STAINED); RB.quad([W.p(x, z, -.081) for x, z in q][::-1], [f(x, z) for x, z in q][::-1], M_STAINED)
    for k in range(1, 5):          # saddle bars
        z = v0 + (v1 - v0) * k / 5; W.box(RB, u0, u1, z - .008, z + .008, -.1, -.085, M_IRON)
    return (u0, u1, v0, v1)


def lining(RB, W, w, h, openings, wains=1.15, top=None):
    """Tongue-and-groove to the rail, limewash above, cut round the openings."""
    n = -T; us = sorted(set([0, w] + [x for o in openings for x in o[:2]] + ([w / 2] if top else []))); vs = sorted(set([0, wains, h] + [min(h, x) for o in openings for x in o[2:4]]))
    hit = lambda u, v: any(o[0] < u < o[1] and o[2] < v < o[3] for o in openings)
    for a, b in zip(us[:-1], us[1:]):
        for c, d in zip(vs[:-1], vs[1:]):
            if hit((a + b) / 2, (c + d) / 2): continue
            if d <= wains + .001:
                k = a
                while k < b - .001:
                    e = min(b, k + .13); W.box(RB, k + .002, e - .002, c, d, n - .02, n, M_WAL, grain=2, uv_off=(k * 1.7, k * .37)); k = e
            else:
                m = max(1, int((b - a) / 1.2)); q = max(1, int((d - c) / 1.0))
                for i in range(m):
                    for j in range(q):
                        A, C, D, E = a + (b - a) * i / m, a + (b - a) * (i + 1) / m, c + (d - c) * j / q, c + (d - c) * (j + 1) / q
                        RB.quad([W.p(C, D, n), W.p(A, D, n), W.p(A, E, n), W.p(C, E, n)], [(C * .4, D * .4), (A * .4, D * .4), (A * .4, E * .4), (C * .4, E * .4)], M_LIME)
        for z0, z1, t in ((0, .18, .045), (wains, wains + .08, .06)):
            if not hit((a + b) / 2, (z0 + z1) / 2): W.box(RB, a, b, z0, z1, n - t, n, M_TRIM_DARK)
        if top:
            q = [W.p(b, h, n), W.p(a, h, n), W.p(a, top(a), n), W.p(b, top(b), n)]
            if top(a) - h < .001: q.pop(2)
            elif top(b) - h < .001: q.pop(3)
            RB.quad(q, [(p.x * .4, p.z * .4) for p in q], M_LIME)


def chapel():
    rnd = random.Random(33); B = Builder("chapel_mesh"); RB = Builder("chapel_room"); trim, leaf = M_TRIM_DARK, M_TRIM_DARK
    H, X, yb = WALLH, NW / 2, NY0 + ND; tx = TW / 2; O = lambda x, y: (x, y, BASE)
    # Coursed stone footing, walked round in blocks so it reads as laid stone.
    def footing(x0, y0, x1, y1):
        n = max(1, int(math.hypot(x1 - x0, y1 - y0) / .62)); d = Vector((x1 - x0, y1 - y0, 0)); a = math.atan2(d.y, d.x)
        for r in range(2):
            for k in range(n + r):
                t = (k + .5 - r * .5) / n; t = min(1 - .25 / n, max(.25 / n, t)); L = d.length / n * (.5 if r and k in (0, n) else 1)
                B.box((x0 + d.x * t, y0 + d.y * t, .0 + .19 * r - .02), (L - .02, .3 + rnd.uniform(0, .05), .19), M_STONE, rot=Rm(a, "Z"), uv_off=(rnd.random() * 3, rnd.random() * 3), rough=.012, seed=k)
    for q in ((-X, NY0, -X, yb), (X, NY0, X, yb), (-X, yb, X, yb), (-X, NY0, -tx, NY0), (tx, NY0, X, NY0), (-tx, 0, -tx, NY0), (tx, 0, tx, NY0), (-tx, 0, -.85, 0), (.85, 0, tx, 0)): footing(*q)
    # Nave walls.
    right, left = Wall(O(X, NY0), (0, 1, 0)), Wall(O(-X, yb), (0, -1, 0)); wys = [1.95, 5.0, 8.05, 11.2]
    for s, W in ((1, right), (-1, left)):
        us = wys if s > 0 else [ND - y for y in wys]
        ops = [lancet(B, RB, W, u, LAN[1], LAN[0], LAN[2], (k * 3 + (s > 0)) % 4, trim) for k, u in enumerate(us)]
        siding(B, W, ND, lambda u: H, ops, M_WHITE, rnd); lining(RB, W, ND, H, ops)
        W.box(B, -.02, ND + .02, H - .28, H, 0, .05, trim)
        for u in (0, ND): W.box(B, u - .09, u + .09, 0, H, -.02, .06, trim)
    gable = lambda w: (lambda u: H + PITCH * (w / 2 - abs(u - w / 2)))
    back = Wall(O(X, yb), (-1, 0, 0)); ops = [lancet(B, RB, back, X + dx, v, w, h, a, trim) for dx, v, w, h, a in ((0, 2.35, 1.5, 3.6, 0), (-2.2, 1.9, .8, 2.3, 1), (2.2, 1.9, .8, 2.3, 3))]
    siding(B, back, NW, gable(NW), ops, M_WHITE, rnd, (X,)); lining(RB, back, NW, H, ops, top=lambda u: gable(NW)(u) - .12)
    front = Wall(O(-X, NY0), (1, 0, 0)); fo = [(X - tx, X + tx, -1, 9)]
    siding(B, front, NW, gable(NW), fo, M_WHITE, rnd, (X,))
    ao = [(X - 1.0, X + 1.0, 0, 3.1)]; lining(RB, front, NW, H, ao, top=lambda u: gable(NW)(u) - .12)
    for x0, x1 in ((-1.13, -1.0), (1.0, 1.13)): RB.box(((x0 + x1) / 2, NY0 + T / 2 + .03, BASE + 1.55), (.13, T + .1, 3.1), M_TRIM_DARK)
    RB.box((0, NY0 + T / 2 + .03, BASE + 3.18), (2.4, T + .1, .17), M_TRIM_DARK)
    for x in (-X, X): B.box((x, NY0, BASE + H / 2), (.2, .2, H), trim); B.box((x, yb, BASE + H / 2), (.2, .2, H), trim)
    # Tower, belfry and spire.
    TH, BH = 9.2, 2.5
    tf, tr, tl, tbk = Wall((-tx, 0, BASE), (1, 0, 0)), Wall((tx, 0, BASE), (0, 1, 0)), Wall((-tx, TD, BASE), (0, -1, 0)), Wall((tx, TD, BASE), (-1, 0, 0))
    dop = (tx - .82, tx + .82, 0, snap(0, 2.6)[1])
    ops = [dop, lancet(B, RB, tf, tx, 4.55, .95, 2.0, 0, trim)]
    siding(B, tf, TW, lambda u: TH, ops, M_WHITE, rnd); lining(RB, tf, TW, TH, ops, 1.15)
    for W in (tr, tl): siding(B, W, TD, lambda u: TH, [], M_WHITE, rnd); lining(RB, W, TD, TH, [])
    siding(B, tbk, TW, lambda u: TH, [(0, TW, 0, H + .4)], M_WHITE, rnd); lining(RB, tbk, TW, TH, [(tx - 1.0, tx + 1.0, 0, 3.1)])
    for x in (-tx, tx):
        for y in (0, TD): B.box((x, y, BASE + TH / 2), (.2, .2, TH), trim)
    # Door surround: pilasters, a pointed hood and a carved bell.
    v = dop[3]
    for s in (-1, 1): tf.box(B, tx + s * .92 - .1, tx + s * .92 + .1, 0, v + .05, 0, .1, trim); tf.box(B, tx + s * .92 - .14, tx + s * .92 + .14, v - .05, v + .08, 0, .15, trim); tf.box(B, tx + s * .82 - .01, tx + s * .82 + .01, 0, v, -T, .02, trim)
    tf.box(B, tx - .82, tx + .82, v - .01, v + .03, -T, .05, trim)
    pts, _ = arch(tx - 1.06, tx + 1.06, v + 1.35)
    for (a, va), (b, vb) in zip(pts[:-1], pts[1:]):
        d = Vector((b - a, vb - va)); l = d.length; d /= l; R3 = Matrix((tf.U * d.x + tf.V * d.y, tf.N, tf.U * -d.y + tf.V * d.x)).transposed()
        va2, vb2 = max(va, v), max(vb, v)
        if vb2 > v + .01 or va2 > v + .01:
            B.box(tf.p((a + b) / 2, (va + vb) / 2 + .02, .09), (l + .03, .18, .13), trim, rot=R3)
            q = [tf.p(a, v, .03), tf.p(b, v, .03), tf.p(b, vb2, .03), tf.p(a, va2, .03)]
            if va2 <= v: q.pop(3)
            elif vb2 <= v: q.pop(2)
            B.quad(q, [(p.x * .5, p.z * .5) for p in q], M_SIGN)
    prof = [(.27, 0), (.25, .05), (.2, .16), (.165, .3), (.14, .38), (.06, .43), (0, .44)]
    for (r0, z0), (r1, z1) in zip(prof[:-1], prof[1:]): B.quad([tf.p(tx - r0, v + .32 + z0, .06), tf.p(tx + r0, v + .32 + z0, .06), tf.p(tx + r1, v + .32 + z1, .06), tf.p(tx - r1, v + .32 + z1, .06)] if r1 else [tf.p(tx - r0, v + .32 + z0, .06), tf.p(tx + r0, v + .32 + z0, .06), tf.p(tx, v + .32 + z1, .06)], [(0, 0), (.1, 0), (.1, .1), (0, .1)][:4 if r1 else 3], M_GOLDL)
    # Steps up to the sill.
    for k in range(2): B.box((0, -.3 - .32 * k, .115 - .115 * k), (2.5 + .5 * k, .36, .23 - .0 * k), M_STONE, uv_off=(k * .7, 0), rough=.015, seed=k)
    B.box((0, .02, BASE - .03), (1.7, .5, .09), M_TRIM_DARK)
    z0 = BASE + TH
    B.box((0, TD / 2, z0 + .06), (TW + .5, TD + .5, .16), trim); B.box((0, TD / 2, z0 - .1), (TW + .3, TD + .3, .16), trim)
    hw, hd = tx - .1, TD / 2 - .1; cy = TD / 2
    for sx in (-1, 1):
        for sy in (-1, 1): B.box((sx * hw, cy + sy * hd, z0 + BH / 2 + .1), (.34, .34, BH), M_WHITE, grain=2); B.box((sx * hw, cy + sy * hd, z0 + BH - .12), (.44, .44, .12), trim)
    for W, w in ((Wall((-hw, cy - hd - .12, z0 + .14), (1, 0, 0)), 2 * hw), (Wall((hw + .12, cy - hd, z0 + .14), (0, 1, 0)), 2 * hd), (Wall((-hw - .12, cy + hd, z0 + .14), (0, -1, 0)), 2 * hd), (Wall((hw, cy + hd + .12, z0 + .14), (-1, 0, 0)), 2 * hw)):
        pts, vs = arch(.17, w - .17, BH - .2)
        for (a, va), (b, vb) in zip(pts[:-1], pts[1:]):
            for n0, fl in ((0, 0), (-.24, 1)):
                q = [W.p(a, va, n0), W.p(b, vb, n0), W.p(b, BH, n0), W.p(a, BH, n0)]; B.quad(q[::-1] if fl else q, [(p.x * .4, p.z * .4) for p in (q[::-1] if fl else q)], M_WHITE)
            B.quad([W.p(b, vb, 0), W.p(a, va, 0), W.p(a, va, -.24), W.p(b, vb, -.24)], [(0, 0), (.1, 0), (.1, .1), (0, .1)], trim)
        W.box(B, 0, w, .62, .70, -.17, -.07, trim)
        for k in range(int(w / .17)): u = .2 + (w - .4) * (k + .5) / int(w / .17); W.box(B, u - .025, u + .025, 0, .64, -.145, -.095, trim, grain=2)
    zt = z0 + BH + .14
    B.box((0, cy, zt + .05), (TW + .7, TD + .7, .13), trim); B.box((0, cy, zt - .08), (TW + .4, TD + .4, .14), trim)
    B.quad([P3(-hw - .2, cy + hd + .2, zt - .16), P3(hw + .2, cy + hd + .2, zt - .16), P3(hw + .2, cy - hd - .2, zt - .16), P3(-hw - .2, cy - hd - .2, zt - .16)], [(0, 0), (1.5, 0), (1.5, 1.5), (0, 1.5)], M_BOARDS)
    # A shingled spire flared at the eaves, eight courses of real edges.
    N = 26; SH = 6.2; half = lambda t: ((1 - t) ** 1.12) * (TW / 2 + .3) + .35 * max(0, .14 - t)
    for k in range(N):
        t0, t1 = k / N, (k + 1) / N; a, b = half(t0) + .02, half(t1) + .045; za, zb = zt + .1 + SH * t0, zt + .1 + SH * t1; r = (TD + .6) / (TW + .6)
        c0 = [P3(-a, cy - a * r, za), P3(a, cy - a * r, za), P3(a, cy + a * r, za), P3(-a, cy + a * r, za)]; c1 = [P3(-b, cy - b * r, zb), P3(b, cy - b * r, zb), P3(b, cy + b * r, zb), P3(-b, cy + b * r, zb)]
        o = rnd.random() * 3
        for i in range(4):
            j = (i + 1) % 4; l = (c0[j] - c0[i]).length; B.quad([c0[i], c0[j], c1[j], c1[i]], [(o, k * .17), (o + l * .5, k * .17), (o + l * .5, k * .17 + .14), (o, k * .17 + .14)], M_SHAKE)
    zt += SH + .05
    lathe(B, [(.1, 0), (.12, .06), (.05, .12), (.09, .2), (.09, .24), (.03, .3), (.025, .5)], (0, cy, zt), M_IRON, 12)
    B.box((0, cy, zt + .95), (.055, .055, 1.0), M_IRON); B.box((0, cy, zt + 1.1), (.6, .05, .055), M_IRON)
    # Nave roof with shingle courses, and the boarded ceiling under it.
    ev = .5; sl = math.hypot(1, PITCH); rz = BASE + H + X * PITCH + .08; y0, y1 = NY0 - .4, yb + .4; L = (X + ev) * sl; nc = 20
    for s in (-1, 1):
        for k in range(nc):
            a, b = L * k / nc, L * (k + 1) / nc + .03; f = lambda d, lift: (s * (X + ev - d / sl), BASE + H - ev * PITCH + .1 + d * PITCH / sl + lift)
            (xa, za), (xb, zb) = f(a, .035), f(b, 0); o = rnd.random() * 4
            for m in range(4):
                ya, yc = y0 + (y1 - y0) * m / 4, y0 + (y1 - y0) * (m + 1) / 4
                q = [P3(xa, ya, za), P3(xa, yc, za), P3(xb, yc, zb), P3(xb, ya, zb)]; uv = [(o + ya * .5, k * .17), (o + yc * .5, k * .17), (o + yc * .5, k * .17 + .15), (o + ya * .5, k * .17 + .15)]
                if s < 0: q.reverse(); uv.reverse()
                B.quad(q, uv, M_SHAKE); e = [P3(xa, ya, za - .04), P3(xa, yc, za - .04), P3(xa, yc, za), P3(xa, ya, za)]; B.quad(e if s > 0 else e[::-1], [(0, 0), (1, 0), (1, .02), (0, .02)], M_SHAKE)
        for y in (y0 + .03, y1 - .03):
            c = P3(s * (X + ev) / 2, y, (rz + BASE + H - ev * PITCH) / 2 - .06); B.box(c, (L + .04, .09, .26), trim, rot=Rm(s * math.atan(PITCH), "Y"))
        # soffit seen from outside, ceiling boards seen from inside
        for xa, xb, BB, mt, dz in ((X + ev, X, B, M_BOARDS, -.02), (X - T, .0, RB, M_BOARDS, -.1)):
            za, zb = BASE + H + (X - xa) * PITCH + dz, BASE + H + (X - xb) * PITCH + dz
            for m in range(6):
                ya, yc = y0 + (y1 - y0) * m / 6, y0 + (y1 - y0) * (m + 1) / 6
                q = [P3(s * xa, yc, za), P3(s * xa, ya, za), P3(s * xb, ya, zb), P3(s * xb, yc, zb)]; d = math.hypot(xa - xb, zb - za); uv = [(yc * .45, 0), (ya * .45, 0), (ya * .45, d * .45), (yc * .45, d * .45)]
                if s < 0: q.reverse(); uv.reverse()
                BB.quad(q, uv, mt)
    B.box((0, (y0 + y1) / 2, rz + .06), (.3, y1 - y0, .1), trim)
    # Scissor trusses with iron straps.
    ang = math.atan(PITCH)
    for k in range(5):
        y = NY0 + 1.3 + k * 2.65; zw = BASE + H
        for s in (-1, 1):
            Lr = (X - T) * sl; RB.box((s * (X - T) / 2, y, zw + (X - T) * PITCH / 2 + .03), (Lr, .16, .22), M_TRIM_DARK, rot=Rm(s * ang, "Y"), uv_off=(k * .7, 0))
            a, b = P3(s * (X - T), y, zw - .15), P3(-s * 1.45, y, zw + 2.55); d = b - a; RB.box((a + b) / 2, (d.length, .12, .17), M_TRIM_DARK, rot=Rm(-math.atan2(d.z, d.x), "Y"), uv_off=(k * .4, .3))
            a, b = P3(s * (X - T - .02), y, zw - 1.25), P3(s * (X - T - .85), y, zw - .02); d = b - a; RB.box((a + b) / 2, (d.length, .11, .15), M_TRIM_DARK, rot=Rm(-math.atan2(d.z, d.x), "Y"))
            RB.box((s * (X - T - .05), y, zw - .75), (.12, .16, 1.3), M_TRIM_DARK, grain=2)
        RB.box((0, y, zw + 1.72), (.16, .17, .3), M_IRON); tube(RB, [(0, y, zw + 1.6), (0, y, zw + 3.6)], .018, M_IRON, 8)
    # Floors: nave boards (left out over the crypt mouth), tower boards, the raised chancel.
    def boards(x0, x1, ya, yb_, z, w=.19):
        n = int(round((x1 - x0) / w))
        for i in range(n):
            x = x0 + (x1 - x0) * (i + .5) / n; y = ya
            while y < yb_ - .001:
                e = min(yb_, y + rnd.uniform(2.2, 3.6)); e = yb_ if yb_ - e < .5 else e
                segs = [(y, e)] if abs(x) > SX + .02 else [(a, b) for a, b in ((y, min(e, SY0)), (max(y, SY1), e)) if b - a > .01]
                for a, b in segs: RB.box((x, (a + b) / 2, z), ((x1 - x0) / n - .005, b - a - .004, .04), M_FLOOR, uv_off=(rnd.random() * 4, rnd.random()))
                y = e
    boards(-X + T, X - T, NY0, CH0, BASE - .02); boards(-tx + T, tx - T, .05, NY0, BASE - .021)
    boards(-X + T, X - T, CH0 + .3, yb - T, BASE + .28)
    for k in range(2): RB.box((0, CH0 + .15 + .15 * k, BASE + .07 + .14 * k - .02), (NW - 2 * T, .32, .15), M_OAK, uv_off=(k, k * .3))
    for x0, x1, a, b in ((-X, -SX, NY0, yb), (SX, X, NY0, yb), (-SX, SX, 0, SY0), (-SX, SX, SY1, yb), (-tx, -SX, 0, NY0), (SX, tx, 0, NY0)): RB.quad([P3(x0, a, BASE - .05), P3(x1, a, BASE - .05), P3(x1, b, BASE - .05), P3(x0, b, BASE - .05)], [(0, 0)] * 4, M_VOID)
    # Curb of dressed stone round the crypt mouth, cut with letters worn past reading.
    for x in (-SX - .11, SX + .11): RB.box((x, (SY0 + SY1) / 2, BASE + .012), (.22, SY1 - SY0 + .44, .075), M_TOMB, uv_off=(x, 0), rough=.006)
    for y in (SY0 - .11, SY1 + .11): RB.box((0, y, BASE + .012), (SX * 2, .22, .075), M_TOMB, uv_off=(y, .5), rough=.006)
    # Altar rail either side of the middle.
    for s in (-1, 1):
        a, b = 1.05, X - T - .1
        RB.box((s * (a + b) / 2, CH0 + .5, BASE + 1.05), (b - a + .1, .2, .06), M_OAK); RB.box((s * (a + b) / 2, CH0 + .5, BASE + .36), (b - a, .12, .06), M_OAK)
        for k in range(9): lathe(RB, [(.03, 0), (.045, .03), (.022, .08), (.04, .24), (.02, .42), (.034, .5), (.034, .62)], (s * (a + (b - a) * k / 8), CH0 + .5, BASE + .39), M_OAK, 10)
    # Bell frame in the belfry: two beams and trestles the headstock turns on.
    for s in (-1, 1):
        RB.box((s * .82, cy, BELL_Z - .1), (.2, TD - .5, .24), M_TRIM_DARK)
        for sy in (-1, 1): a, b = P3(s * .82, cy + sy * 1.15, z0 + .1), P3(s * .82, cy + sy * .3, BELL_Z - .2); d = b - a; RB.box((a + b) / 2, (.15, .15, d.length), M_TRIM_DARK, rot=Rm(-math.atan2(d.y, d.z), "X"))
        RB.box((s * .82, cy, BELL_Z - .02), (.16, .2, .09), M_BRASS)
    # Belfry floor with a well the bell can be seen through.
    for y, d in ((cy - 1.17, .5), (cy + 1.17, .5)): RB.box((0, y, z0 + .08), (TW - .3, d, .08), M_DECK)
    for x in (-1.32, 1.32): RB.box((x, cy, z0 + .08), (.7, 1.9, .08), M_DECK, grain=1)
    # Ladder up the tower wall.
    for y in (cy + .12, cy + .54): RB.box((-tx + T + .1, y, BASE + 4.6), (.06, .06, 9.3), M_TRIM_DARK)
    for k in range(30): RB.box((-tx + T + .1, cy + .33, BASE + .3 + k * .3), (.045, .44, .045), M_OAK)
    # Hymn board and the way of the cross as small dark panels.
    for s in (-1, 1):
        for k in range(3):
            y = NY0 + (wys[k] + wys[k + 1]) / 2; x = s * (X - T - .03); RB.box((x, y, BASE + 2.25), (.05, .42, .56), M_OAK); RB.box((x - s * .02, y, BASE + 2.25), (.04, .32, .46), M_GOLDL); RB.box((x - s * .03, y, BASE + 2.25), (.035, .28, .42), M_SIGN)
    root = bpy.data.objects.new("chapel", None); bpy.context.scene.collection.objects.link(root)
    for b in (B, RB): b.finish().parent = root
    for s in (-1, 1):
        h = bpy.data.objects.new("door_l" if s < 0 else "door_r", None); bpy.context.scene.collection.objects.link(h); h.parent = root; h.location = (s * .81, .1, BASE + .02)
        D = Builder(h.name + "_leaf"); w = .795; c = -s * w / 2; hh = dop[3] - .04
        for k in range(5): D.box((-s * (w * (k + .5) / 5), 0, hh / 2), (w / 5 - .004, .06, hh), M_OAK, grain=2, uv_off=(k * .31 + s, k * .17))
        for z in (.35, 1.25, hh - .32):
            D.box((c, -.036, z), (w - .06, .02, .09), M_IRONW); D.box((c, .04, z), (w - .04, .04, .15), M_TRIM_DARK)
            for k in range(5): lathe(D, [(.016, 0), (.012, .01), (0, .013)], (-s * (.1 + .15 * k), -.045, z), M_IRON, 8, Rm(math.pi / 2, "X"))
            lathe(D, [(.028, -.07), (.028, .07)], (0, -.03, z), M_IRON, 10)
        for sy in (-1, 1): ring = [(-s * (w - .1) + .06 * math.cos(t * math.tau / 14), sy * .055, 1.12 + .06 * math.sin(t * math.tau / 14)) for t in range(15)]; tube(D, ring, .009, M_IRON, 6); D.box((-s * (w - .1), sy * .036, 1.18), (.07, .02, .12), M_IRON)
        D.finish().parent = h
    print("PIECE chapel"); root.location = (len(OUT_ROOTS) * 6.0, 0, 0); OUT_ROOTS.append(root)


# ---------------------------------------------------------------- the crypt: stair, passage, ossuary, door
SX, SY0, SY1 = .74, 8.3, 11.55        # crypt mouth in the nave floor
CH0 = 12.5                          # chancel step
BELL_Z = BASE + 9.2 + 1.75
RISE, RUN, STEPS = .2, .29, 25
FL = BASE - RISE * STEPS            # passage floor
SYB = SY0 + RUN * STEPS             # foot of the stair
PW = 1.3                            # half width of the passage
PATH = [(0, SYB), (0, SYB + 9.0), (4.6, SYB + 16.5), (4.6, SYB + 24.0)]          # centre line
OSS = (4.6, SYB + 28.6, 4.3)        # ossuary: centre and radius
END = (4.6, SYB + 41.0)
if __name__ != "x": print("LAYOUT floor %.3f stair foot %.3f end %.3f" % (FL, SYB, END[1]))


def _sculpt_skull(tris):
    """A human skull as a signed distance field (units: half the skull's width is about .8), meshed
    with surface nets and decimated. Face toward -Y, crown up. Returns verts, faces, dark flags."""
    n = 84; ax = np.linspace(-1.75, 1.75, n); x, y, z = np.meshgrid(ax, ax, ax, indexing="ij"); X = np.abs(x)
    def ell(c, r): q = np.sqrt(((X - c[0]) / r[0]) ** 2 + ((y - c[1]) / r[1]) ** 2 + ((z - c[2]) / r[2]) ** 2); return (q - 1) * min(r)
    def cap(a, b, ra, rb):
        a, b = np.array(a, float), np.array(b, float); d = b - a; t = np.clip(((X - a[0]) * d[0] + (y - a[1]) * d[1] + (z - a[2]) * d[2]) / d.dot(d), 0, 1)
        return np.sqrt((X - a[0] - t * d[0]) ** 2 + (y - a[1] - t * d[1]) ** 2 + (z - a[2] - t * d[2]) ** 2) - (ra + (rb - ra) * t)
    def U(a, b, k): h = np.clip(.5 + .5 * (b - a) / k, 0, 1); return b * (1 - h) + a * h - k * h * (1 - h)
    def S(a, b, k): h = np.clip(.5 - .5 * (a + b) / k, 0, 1); return a * (1 - h) - b * h + k * h * (1 - h)
    d = ell((0, .14, .32), (.80, .92, .78)); d = U(d, ell((0, -.42, .42), (.62, .52, .56)), .25)
    d = U(d, ell((0, -.62, -.42), (.40, .34, .52)), .18)                    # upper jaw
    d = U(d, cap((.12, -.92, .17), (.52, -.74, .17), .10, .09), .10)         # brow
    d = U(d, cap((.34, -.80, -.32), (.62, -.58, -.30), .13, .10), .10); d = U(d, cap((.62, -.58, -.30), (.70, .05, -.22), .085, .06), .07)      # cheekbone and arch
    d = U(d, cap((0, -.90, .06), (0, -1.02, -.16), .07, .055), .06)          # nasal bone
    d = U(d, cap((.50, .06, -.42), (.46, -.18, -.98), .11, .10), .10); d = U(d, cap((.46, -.18, -.98), (.10, -.88, -1.12), .115, .13), .10)     # lower jaw
    d = U(d, cap((0, -.93, -1.13), (.12, -.88, -1.12), .13, .13), .05); d = U(d, cap((0, -.93, -.90), (.24, -.76, -.90), .075, .07), .05)
    d = S(d, ell((.80, -.42, .08), (.20, .40, .30)), .14)                    # temples
    sock = ell((.325, -.92, -.075), (.215, .34, .195)); nose = np.minimum(ell((.05, -1.02, -.36), (.075, .30, .15)), ell((.09, -1.02, -.44), (.06, .3, .07)))
    d = S(d, sock, .05); d = S(d, nose, .03); d = S(d, ell((.62, -.30, -.52), (.13, .34, .30)), .08)
    d = S(d, ell((0, -.30, -.80), (.30, .50, .24)), .06); mouth = np.maximum(np.abs(z + .765 + .04 * y) - .014, np.abs(y + .9) - .35); d = S(d, np.maximum(mouth, X - .33), .015)
    tooth = np.maximum(np.maximum(np.abs(((X + .055) % .11) - .055) - .012, np.abs(z + .765) - .125), np.maximum(-(np.hypot(X, y + .45) - .47), X - .31)); d = S(d, tooth, .012)
    s_ = d < 0; c = np.zeros((n - 1,) * 3, int); P = np.zeros((n - 1,) * 3 + (3,)); W = np.zeros((n - 1,) * 3); g = lambda i, j, k: (slice(i, n - 1 + i), slice(j, n - 1 + j), slice(k, n - 1 + k)); I = np.stack(np.meshgrid(*[np.arange(n - 1)] * 3, indexing="ij"), -1).astype(float)
    for axis in range(3):
        for o1 in (0, 1):
            for o2 in (0, 1):
                a = [0, 0, 0]; oth = [q for q in range(3) if q != axis]; a[oth[0]], a[oth[1]] = o1, o2; b_ = list(a); b_[axis] = 1; da, db = d[g(*a)], d[g(*b_)]; m = (da < 0) != (db < 0); t = np.where(m, da / np.where(m, da - db, 1), 0)
                p = I + np.array(a); p = p + np.eye(3)[axis] * t[..., None]; P += p * m[..., None]; W += m
    act = W > 0; ids = -np.ones(act.shape, int); ids[act] = np.arange(act.sum()); V = P[act] / W[act][:, None] * (ax[1] - ax[0]) + ax[0]; F = []
    for axis in range(3):
        u, v = [q for q in range(3) if q != axis]; sl = [slice(1, n - 1)] * 3; sl[axis] = slice(0, n - 1); lo = s_[tuple(sl)]; sh = list(sl); sh[axis] = slice(1, n); hi = s_[tuple(sh)]
        idx = np.argwhere(lo != hi) + np.array([0 if q == axis else 1 for q in range(3)]); inside = lo[lo != hi]
        for (i, ins) in zip(idx, inside):
            q = []
            for du, dv in ((0, 0), (1, 0), (1, 1), (0, 1)): e = i.copy(); e[u] -= du; e[v] -= dv; q.append(ids[tuple(e)])
            F.append(q if (ins == (axis != 1)) else q[::-1])
    me = bpy.data.meshes.new("skull"); me.from_pydata(V.tolist(), [], F); o = bpy.data.objects.new("skull", me); bpy.context.scene.collection.objects.link(o)
    mo = o.modifiers.new("s", "SMOOTH"); mo.iterations = 1; mo.factor = .4; mo = o.modifiers.new("d", "DECIMATE"); mo.ratio = tris / (2.0 * len(F)); bpy.context.view_layer.update()
    m2 = bpy.data.meshes.new_from_object(o.evaluated_get(bpy.context.evaluated_depsgraph_get())); vs = [v.co.copy() for v in m2.vertices]; fs = [tuple(p.vertices) for p in m2.polygons]
    dark = []
    for f in fs:
        c = sum((vs[i] for i in f), Vector()) / len(f); cx = abs(c.x); sk = ((cx - .325) / .215) ** 2 + ((c.y + .92) / .34) ** 2 + ((c.z + .075) / .195) ** 2; ns = ((cx - .05) / .09) ** 2 + ((c.y + 1.0) / .3) ** 2 + ((c.z + .38) / .17) ** 2
        dark.append((sk < 1.06 and c.y > -.86) or (ns < 1.05 and c.y > -.94))
    bpy.data.objects.remove(o); return vs, fs, dark


_SKULLS = {}


def skull(B, at, yaw=0.0, tilt=0.0, r=.082, tris=900):
    if tris not in _SKULLS: _SKULLS[tris] = _sculpt_skull(tris)
    vs, fs, dark = _SKULLS[tris]; R3 = Rm(yaw, "Z") @ Rm(tilt, "X"); at = Vector(at); w = [at + R3 @ (v * r) for v in vs]
    for f, k in zip(fs, dark):
        try: B.quad([w[i] for i in f], [(vs[i].x * .1, vs[i].z * .1) for i in f], M_SOCKET if k else M_BONE).smooth = True
        except ValueError: pass


def bone(B, a, b, r=.013):
    a, b = Vector(a), Vector(b); tube(B, [a, a.lerp(b, .15), a.lerp(b, .85), b], r, M_BONE, 7)
    for p in (a, b):
        q = (b - a).cross(Vector((0, 0, 1))).normalized() * r * .8 if abs((b - a).normalized().z) < .95 else Vector((r * .8, 0, 0))
        for s in (-1, 1): lathe(B, [(0, -r * 1.25), (r * 1.1, -r * .5), (r * 1.1, r * .5), (0, r * 1.25)], p + q * s, M_BONE, 8)


def knuckle(B, a, b, r):
    """The end of a long bone in a stack: two condyles and a stub of shaft running back."""
    a, b = Vector(a), Vector(b); d = (b - a).normalized(); q = d.cross(Vector((0, 0, 1))).normalized() * r * .7; R3 = d.to_track_quat("Z", "Y").to_matrix()
    for s in (-1, 1): lathe(B, [(r * .95, -r * .9), (r * .8, r * .35), (0, r * .8)], b + q * s, M_BONE, 6, R3)


def laid_out(B, O3, R3, rnd, shroud):
    """One of the old dead on a shelf, head at local -X, feet at +X, 1.6 m."""
    T3 = lambda x, y, z: O3 + R3 @ Vector((x, y, z))
    if shroud:
        def f(u, v):
            a = v * math.pi; x = -.8 + 1.6 * u; w = .12 + .13 * math.exp(-((u - .3) / .22) ** 2) + .05 * math.exp(-((u - .06) / .06) ** 2); h = .13 + .08 * math.exp(-((u - .07) / .06) ** 2) + .05 * math.exp(-((u - .32) / .14) ** 2) + .07 * math.exp(-((u - .97) / .035) ** 2)
            f_ = 1 + .10 * math.sin(u * 46 + v * 7) * math.sin(a) + .16 * NZ((u * 7, v * 5, 2), 1, O3.x + O3.y)
            return T3(x, math.cos(a) * w * f_ * (1 if u > .02 else .4), math.sin(a) * h * f_ * (1 if .012 < u < .99 else .15) + .005)
        grid(B, f, 44, 12, M_SHROUD, (1.6, .5), flip=True)
        for u in (.2, .45, .72): pts = [T3(-.8 + 1.6 * u, math.cos(t / 9 * math.pi) * .25, math.sin(t / 9 * math.pi) * .2 + .01) for t in range(10)]; tube(B, pts, .008, M_ROPE, 5)
        return
    skull(B, T3(-.74, 0, .1), math.atan2((R3 @ Vector((0, -1, 0))).y, (R3 @ Vector((0, -1, 0))).x) + math.pi / 2 + rnd.uniform(-.4, .4), -rnd.uniform(.2, .9))
    for k in range(9):
        x = -.5 + k * .045; w = .11 + .035 * math.sin(k / 8 * math.pi)
        tube(B, [T3(x, math.cos(t / 7 * math.pi) * w, .02 + math.sin(t / 7 * math.pi) * .13) for t in range(8)], .006, M_BONE, 5)
    tube(B, [T3(-.62 + .055 * k, 0, .04 + .01 * (k % 2)) for k in range(12)], .016, M_BONE, 6)
    for s in (-1, 1):
        bone(B, T3(-.5, s * .16, .05), T3(-.2, s * .2, .025)); bone(B, T3(-.19, s * .2, .03), T3(-.04, s * .06, .1), .009)
        bone(B, T3(.06, s * .08, .05), T3(.44, s * .1, .035), .017); bone(B, T3(.45, s * .1, .035), T3(.8, s * .09, .03), .013)
        lathe(B, [(0, 0), (.07, .01), (.085, .05), (.05, .09)], T3(.03, s * .06, .02), M_BONE, 9)


def crypt():
    rnd = random.Random(9); B = Builder("crypt_mesh"); BB = Builder("crypt_bones"); WB = Builder("crypt_webs")
    wob = lambda p, a=.05: Vector((NZ(p, 1.1, 1) * a, NZ(p, 1.1, 5) * a, NZ(p, 1.3, 9) * a * .5))
    # Stair: worn treads between rubble walls, under stepping lintels.
    for k in range(STEPS):
        y, z = SY0 + RUN * (k + .5), BASE - RISE * (k + 1)
        def tread(u, v, k=k, y=y, z=z): x = (u - .5) * 2 * (SX + .02); w = math.exp(-(x / .3) ** 2) * .022; return P3(x, y - RUN / 2 - .02 + v * (RUN + .02), z - w * (1 - v * .4) + .006 * NZ((x * 4, y * 4, z), 1))
        grid(B, tread, 10, 2, M_FLAG, (.8, .16), False)
        def riser(u, v, k=k, y=y, z=z): x = (u - .5) * 2 * (SX + .02); return P3(x, y - RUN / 2 - .02 * (v > .9), z - RISE - .01 + v * (RISE + .01) - (math.exp(-(x / .3) ** 2) * .022 if v > .9 else 0))
        grid(B, riser, 10, 2, M_FLAG, (.8, .1), False)
    slope = RISE / RUN; roof = lambda y: BASE - .02 if y <= SY1 else max(FL + 2.55, BASE - .16 - (y - SY1) * slope * 1.12)
    yT = SYB + .3
    for s in (-1, 1):
        def wall(u, v, s=s):
            y = SY0 - .01 + (yT - SY0) * u; lo = max(FL - .05, BASE - (y - SY0 + .3) * slope - .25); hi = roof(y) + .02; z = lo + (hi - lo) * v
            edge = min(1, (BASE - z) * 6, u * 12) if y < SY1 + .2 else 1; p = P3(s * (SX + .04), y, z); q = wob(p * 2.2, .055) * max(0, edge); return p + Vector((q.x + .02 * s, 0, 0))
        n = 60
        pts = grid(B, lambda u, v: wall(u, v), n, 14, M_CRYPT, ((yT - SY0) * .5, 1.35), True, None, s > 0)
    grid(B, lambda u, v: P3((u - .5) * 2 * (SX + .08), SY0 - .01, BASE - .3 + .3 * v), 4, 2, M_CRYPT, (.7, .15), False)
    def ceil(u, v): y = SY1 - .02 + (yT - SY1) * v; x = (u - .5) * 2 * (SX + .1); return P3(x, y, roof(max(y, SY1 + .001)) + .16 * (1 - (x / (SX + .1)) ** 2) * min(1, (y - SY1) * 1.2)) + wob((x * 2, y * 2, 3), .03)
    grid(B, ceil, 8, 34, M_CRYPT, (.8, 2.6), True, None, True)
    B.box((0, SY1 + .06, BASE - .16), (SX * 2 + .1, .2, .26), M_TOMB, rough=.01)
    grid(B, lambda u, v: P3((u - .5) * 2 * (SX + .1), SY1 - .02, BASE - .3 + .3 * v), 2, 1, M_TOMB, (.8, .15), False)
    # Passage: a barrel vault carried along the path.
    def smooth_path(n):
        pts = [Vector(p) for p in PATH]; out = []
        for (a, b, c, d) in zip([pts[0]] + pts[:-2], pts[:-1], pts[1:], pts[2:] + [pts[-1]]):
            for i in range(n):
                t = i / n; out.append(.5 * ((2 * b) + (c - a) * t + (2 * a - 5 * b + 4 * c - d) * t * t + (-a + 3 * b - 3 * c + d) * t ** 3))
        out.append(pts[-1]); return out
    C = smooth_path(26); C += [Vector((4.6, C[-1].y + .4))]
    S = [0.0]
    for a, b in zip(C[:-1], C[1:]): S.append(S[-1] + (b - a).length)
    def frame(i): a, b = C[max(0, i - 1)], C[min(len(C) - 1, i + 1)]; t = (b - a).normalized(); return t, Vector((t.y, -t.x))
    SPR, TOP = 1.55, 2.5
    prof = [(1.0, 0.0)] + [(1.0, SPR * k / 7) for k in range(1, 8)] + [(math.cos(a), SPR + (TOP - SPR) * math.sin(a)) for a in [math.pi * k / 16 for k in range(1, 16)]] + [(-1.0, SPR * k / 7) for k in range(7, 0, -1)] + [(-1.0, 0.0)]
    plen = [0.0]
    for (a, b), (c, d) in zip(prof[:-1], prof[1:]): plen.append(plen[-1] + math.hypot((c - a) * PW, d - b))
    NICH = {}
    for i, s in enumerate(S):
        for side in (1, -1):
            NICH[(i, side)] = None
    bays = [q for q in range(2, int(S[-1] / 2.6))]
    def in_niche(s, side, z):
        k = round(s / 2.6); near = abs(s - k * 2.6 - 1.3 * 0) < .92; return k >= 1 and k * 2.6 < S[-1] - 1.2 and near and ((.42 < z < 1.0) or (1.12 < z < 1.72)) and not (k % 4 == 2 and side > 0)
    def V(i, j):
        t, r = frame(i); x, z = prof[j]; p = Vector((C[i].x + r.x * x * PW, C[i].y + r.y * x * PW, FL + z)); d = wob(p * 1.7, .085); return p + (Vector((d.x, d.y, d.z)) if 0 < j < len(prof) - 1 else Vector((d.x, d.y, 0)) * .5)
    # refine along the length so the niches cut cleanly
    for i in range(len(C) - 1):
        for j in range(len(prof) - 1):
            sm = (S[i] + S[i + 1]) / 2; zm = (prof[j][1] + prof[j + 1][1]) / 2; side = 1 if prof[j][0] > 0 else -1
            if abs(prof[j][0]) == 1.0 and abs(prof[j + 1][0]) == 1.0 and in_niche(sm, side, zm): continue
            B.quad([V(i, j + 1), V(i + 1, j + 1), V(i + 1, j), V(i, j)], [(S[i] * .5, plen[j + 1] * .5), (S[i + 1] * .5, plen[j + 1] * .5), (S[i + 1] * .5, plen[j] * .5), (S[i] * .5, plen[j] * .5)], M_CRYPT).smooth = True
    def at(s):
        i = max(0, min(len(S) - 2, next((k for k in range(len(S) - 1) if S[k + 1] >= s), len(S) - 2))); t = (s - S[i]) / (S[i + 1] - S[i]); c = C[i].lerp(C[i + 1], t); return c, *frame(i if t < .5 else i + 1)
    for k in range(1, 30):
        s = k * 2.6
        if s >= S[-1] - 1.2: break
        for side in (1, -1):
            if k % 4 == 2 and side > 0: continue
            c, t, r = at(s); R3 = Matrix(((t.x * 1, -r.x * side, 0), (t.y * 1, -r.y * side, 0), (0, 0, 1)))
            if R3.determinant() < 0: R3 = Matrix(((-t.x, -r.x * side, 0), (-t.y, -r.y * side, 0), (0, 0, 1)))
            for z0, z1 in ((.42, 1.0), (1.12, 1.72)):
                O3 = Vector((c.x + r.x * side * (PW + .33), c.y + r.y * side * (PW + .33), FL + z0 - .02))
                L, D, H = 1.0, .42, z1 - z0 + .06       # an open box: shelf, back, head, ends
                q = lambda x, y, z: O3 + R3 @ Vector((x, y, z))
                for P4, sc in (([q(-L, D, 0), q(L, D, 0), q(L, -D, 0), q(-L, -D, 0)], 1), ([q(-L, -D, 0), q(L, -D, 0), q(L, -D, H), q(-L, -D, H)], 1), ([q(-L, -D, H), q(L, -D, H), q(L, D, H), q(-L, D, H)], 1), ([q(-L, D, 0), q(-L, -D, 0), q(-L, -D, H), q(-L, D, H)], 1), ([q(L, -D, 0), q(L, D, 0), q(L, D, H), q(L, -D, H)], 1)):
                    B.quad(P4, [(0, 0), (1.0, 0), (1.0, .4), (0, .4)] if P4[0] != P4[1] else [(0, 0)] * 4, M_CRYPT)
                B.box(q(0, D + .03, -.035), (2.1, .14, .09), M_TOMB, rot=R3, rough=.012, seed=k, uv_off=(k * .3, side))
                B.box(q(0, D + .02, H + .03), (2.1, .12, .1), M_TOMB, rot=R3, rough=.012, seed=k + 9, uv_off=(k * .4, side + .3))
                for e in (-1, 1): B.box(q(e * 1.0, D + .02, H / 2), (.12, .12, H + .05), M_TOMB, rot=R3, rough=.012, seed=k + e)
                what = rnd.random()
                if what < .38: laid_out(BB, q(0, -.02, .012), R3, rnd, False)
                elif what < .75: laid_out(BB, q(0, -.02, .012), R3, rnd, True)
                else:
                    for m in range(rnd.randint(5, 9)): skull(BB, q(-.8 + .2 * m + rnd.uniform(-.04, .04), rnd.uniform(-.12, .15), .075), math.atan2(r.y * -side, r.x * -side) + math.pi / 2 + rnd.uniform(-.5, .5), rnd.uniform(-.1, .1))
                if rnd.random() < .6:
                    e = rnd.choice((-1, 1)); w = rnd.uniform(.35, .55); a = q(e * .96, D - .02, H - .01); WB.quad([a, a + R3 @ Vector((-e * w, 0, 0)), a + R3 @ Vector((-e * w, .05, -w)), a + Vector((0, 0, -w))], [(0, 0), (1, 0), (1, 1), (0, 1)], M_WEB)
        c, t, r = at(s - 1.3)       # a rib of dressed stone between bays
        for j in range(len(prof) - 1):
            (x0, z0), (x1, z1) = prof[j], prof[j + 1]; p0 = Vector((x0 * (PW - .02), z0)); p1 = Vector((x1 * (PW - .02), z1)); d = p1 - p0; l = d.length; d /= l; nrm = Vector((-d.y, d.x))
            U3 = Vector((r.x * d.x, r.y * d.x, d.y)); N3 = Vector((r.x * nrm.x, r.y * nrm.x, nrm.y)); T3_ = Vector((t.x, t.y, 0)); m = (p0 + p1) / 2 + nrm * .02
            if j % 2 == 0 or 7 <= j: B.box(Vector((c.x + r.x * m.x, c.y + r.y * m.x, FL + m.y)), (l + .012, .3, .2), M_TOMB, rot=Matrix((U3, T3_, N3)).transposed(), uv_off=(j * .3, k * .2), rough=.01, seed=j + k)
            elif j % 2 == 1: B.box(Vector((c.x + r.x * m.x, c.y + r.y * m.x, FL + m.y)), (l + .012, .3, .18), M_TOMB, rot=Matrix((U3, T3_, N3)).transposed(), uv_off=(j * .3, k * .5), rough=.01, seed=j)
        for e in (-1, 1):
            if rnd.random() < .75:
                w = rnd.uniform(.6, 1.0); a = Vector((c.x + r.x * e * PW * .86, c.y + r.y * e * PW * .86, FL + 2.02)) + Vector((t.x, t.y, 0)) * .16
                WB.quad([a, a - Vector((r.x, r.y, 0)) * e * w, a - Vector((r.x, r.y, 0)) * e * w + Vector((0, 0, -w * .9)), a + Vector((0, 0, -w * .9))], [(0, 0), (1, 0), (1, 1), (0, 1)], M_WEB)
    # Flagstone floor, one slab at a time.
    def flags(cx, cy_, hx, hy, ok):
        y = -hy
        while y < hy:
            h = rnd.uniform(.45, .7); x = -hx - rnd.random() * .3
            while x < hx:
                w = rnd.uniform(.5, .95); p = Vector((cx + x + w / 2, cy_ + y + h / 2))
                if ok(p): B.box((p.x, p.y, FL - .05 + rnd.uniform(-.008, .008)), (w - .02, h - .02, .1), M_FLAG, rot=Rm(rnd.uniform(-.006, .006), "X") @ Rm(rnd.uniform(-.006, .006), "Y"), uv_off=(rnd.random() * 4, rnd.random() * 4), rough=.012, seed=int(p.x * 9 + p.y * 7))
                x += w
            y += h
    near = lambda p: min((p - c).length for c in C) < PW + .35
    flags(2.3, SYB + 12.2, 4.6, 12.8, near); flags(OSS[0], OSS[1], OSS[2] + .3, OSS[2] + .3, lambda p: math.hypot(p.x - OSS[0], p.y - OSS[1]) < OSS[2] + .25)
    B.quad([P3(-3, SYB - .1, FL - .09), P3(10, SYB - .1, FL - .09), P3(10, END[1] + 2, FL - .09), P3(-3, END[1] + 2, FL - .09)], [(0, 0), (6, 0), (6, 20), (0, 20)], M_FLAG)
    # Collar where the stair meets the vault.
    for s in (-1, 1): B.box((s * (SX + PW + .2) / 2 + s * .06, SYB + .28, FL + 1.3), (PW - SX + .3, .3, 2.8), M_CRYPT, rough=.02, grain=2)
    B.box((0, SYB + .28, FL + 2.72), (3.2, .3, .5), M_CRYPT, rough=.02)
    # The ossuary: a round room walled with skulls, a tomb in the middle, a dome.
    ox, oy, orad = OSS; ohalf = math.asin((PW + .12) / orad)
    door_at = lambda a: min(abs((a - b + math.pi) % math.tau - math.pi) for b in (-math.pi / 2, math.pi / 2)) < ohalf
    n = 72
    for j, (z0, z1) in enumerate([(k * .27, (k + 1) * .27) for k in range(10)]):
        for i in range(n):
            a0, a1 = math.tau * i / n - math.pi, math.tau * (i + 1) / n - math.pi
            if door_at((a0 + a1) / 2) and z0 < 2.4: continue
            f = lambda a, z: Vector((ox + math.cos(a) * orad, oy + math.sin(a) * orad, FL + z)) + wob((math.cos(a) * 6, math.sin(a) * 6, z * 2), .07)
            B.quad([f(a1, z0), f(a0, z0), f(a0, z1), f(a1, z1)], [(a1 * 2.1, z0 * .5), (a0 * 2.1, z0 * .5), (a0 * 2.1, z1 * .5), (a1 * 2.1, z1 * .5)], M_CRYPT).smooth = True
    grid(B, lambda u, v: Vector((ox + math.cos(u * math.tau) * orad * math.cos(v * 1.52), oy + math.sin(u * math.tau) * orad * math.cos(v * 1.52), FL + 2.69 + 1.55 * math.sin(v * 1.52))) + wob((math.cos(u * math.tau) * 5, math.sin(u * math.tau) * 5, v * 6), .1), 48, 12, M_CRYPT, (13, 3), True, None, True)
    for k in range(8):       # ribs up the dome from pilasters
        a = math.tau * (k + .5) / 8; c, s = math.cos(a), math.sin(a)
        for m in range(6): B.box((ox + c * (orad - .08), oy + s * (orad - .08), FL + .2 + m * .43), (.3, .36, .42), M_TOMB, rot=Rm(a, "Z"), rough=.012, seed=m + k, uv_off=(m * .4, k * .3))
        for m in range(9):
            e0, e1 = m / 9 * 1.45, (m + 1) / 9 * 1.45; p0, p1 = [Vector((ox + c * (orad - .1) * math.cos(e), oy + s * (orad - .1) * math.cos(e), FL + 2.69 + 1.46 * math.sin(e))) for e in (e0, e1)]; d = (p1 - p0); X3 = d.normalized(); Y3 = Vector((-s, c, 0)); B.box((p0 + p1) / 2, (d.length + .03, .28, .22), M_TOMB, rot=Matrix((X3, Y3, X3.cross(Y3))).transposed(), rough=.01, seed=m)
    for row in range(4):     # courses of skulls on stone sills, long bones stacked between
        z = .32 + row * .56
        for k in range(8):
            a0 = math.tau * (k + .5) / 8 + .075; a1 = math.tau * (k + 1.5) / 8 - .075; m = int((a1 - a0) * orad / .185)
            if door_at((a0 + a1) / 2): continue
            for i in range(m):
                a = a0 + (a1 - a0) * (i + .5) / m; rr = orad - .13; skull(BB, (ox + math.cos(a) * rr, oy + math.sin(a) * rr, FL + z + rnd.uniform(-.006, .006)), a - math.pi / 2 + rnd.uniform(-.14, .14), rnd.uniform(-.12, .1), rnd.uniform(.077, .088), 420)
                for h in range(4): b = (ox + math.cos(a + rnd.uniform(-.015, .015)) * (orad + .12), oy + math.sin(a) * (orad + .12)); e = (ox + math.cos(a) * (orad - .17), oy + math.sin(a) * (orad - .17)); zz = FL + z + .12 + h * .075; knuckle(BB, (*b, zz), (*e, zz), .032)
                if row < 3:
                    a_ = a + (a1 - a0) / m / 2
                    for h in range(4): b = (ox + math.cos(a_) * (orad + .12), oy + math.sin(a_) * (orad + .12)); e = (ox + math.cos(a_) * (orad - .165), oy + math.sin(a_) * (orad - .165)); zz = FL + z + .16 + h * .075; knuckle(BB, (*b, zz), (*e, zz), .03)
            for i in range(4): a, b = a0 + (a1 - a0) * i / 4, a0 + (a1 - a0) * (i + 1) / 4; c = (a + b) / 2; B.box((ox + math.cos(c) * (orad - .12), oy + math.sin(c) * (orad - .12), FL + z - .115), (.32, (b - a) * orad + .02, .07), M_TOMB, rot=Rm(c, "Z"), rough=.008, seed=i)
    # The founder's tomb: a chest, a lid cut with a bell, candles burned to stubs.
    B.box((ox, oy, FL + .09), (1.5, 2.6, .18), M_TOMB, rough=.012); B.box((ox, oy, FL + .5), (1.0, 2.1, .68), M_TOMB, rough=.008); B.box((ox, oy, FL + .9), (1.22, 2.32, .13), M_TOMB, rough=.008)
    for s in (-1, 1):
        for k in range(4): B.box((ox + s * .51, oy - .78 + .52 * k, FL + .5), (.05, .34, .5), M_FLAG, rough=.006)
    for r0, r1, z0, z1 in ((.36, .33, 0, .1), (.33, .26, .1, .3), (.26, .2, .3, .62), (.2, .07, .62, .78)): B.quad([P3(ox - r0, oy - .45 + z0, FL + .972), P3(ox + r0, oy - .45 + z0, FL + .972), P3(ox + r1, oy - .45 + z1, FL + .972), P3(ox - r1, oy - .45 + z1, FL + .972)], [(0, 0), (.1, 0), (.1, .1), (0, .1)], M_BRONZE)
    # From the ossuary to the last door: rough-cut rock, older than the vault.
    y0, y1 = oy + orad - .35, END[1] + 1.5; n = 34
    def rough(u, v):
        y = y0 + (y1 - y0) * v; a = math.pi * (1.25 * u - .125); x, z = math.cos(a) * 1.42, .9 + math.sin(a) * 1.65; p = P3(ox + x, y, FL + max(-.05, z)); return p + Vector((NZ(p, .9, 3) * .34 + NZ(p, 2.7, 8) * .1, 0, (NZ(p, .9, 13) * .3 + NZ(p, 2.7, 1) * .09) * (z > .2)))
    grid(B, rough, 26, n, M_ROCKF, (2.6, 4.5), True, None, False)
    def cfloor(u, v): x, y = (u - .5) * 3.6, y0 - .2 + (y1 - y0 + .2) * v; return P3(ox + x, y, FL + .012 + .07 * (NZ((x, y, 0), 1.3, 2) + .5) * min(1, v * 9) + .22 * max(0, abs(x) - 1.0) ** 1.5)
    grid(B, cfloor, 16, 60, M_ROCKF, (1.6, 6), True, None, False)
    for y in (y0 + .1,):
        for s in (-1, 1): B.box((ox + s * (PW + .17), y, FL + 1.25), (.36, .5, 2.55), M_TOMB, grain=2, rough=.015)
        B.box((ox, y, FL + 2.62), (3.3, .5, .4), M_TOMB, rough=.015)
    yq = oy - orad + .3
    for s in (-1, 1): B.box((ox + s * (PW + .17), yq, FL + 1.25), (.36, .5, 2.55), M_TOMB, grain=2, rough=.015)
    B.box((ox, yq, FL + 2.62), (3.3, .5, .4), M_TOMB, rough=.015)
    # The last doorway, a great cut stone lintel; the leaf itself is "crypt_gate".
    for s in (-1, 1): B.box((ox + s * 1.08, END[1], FL + 1.15), (.75, .6, 2.4), M_TOMB, grain=2, rough=.02)
    B.box((ox, END[1], FL + 2.62), (3.4, .62, .7), M_TOMB, rough=.02)
    letters3(B, "CINDER REST", (ox, END[1] - .32, FL + 2.6), .24)
    for k in range(26):      # fallen stone and stray bones along the walls
        s = rnd.uniform(1, S[-1] - 1); c, t, r = at(s); e = rnd.choice((-1, 1)); p = Vector((c.x + r.x * e * rnd.uniform(.9, 1.15), c.y + r.y * e * rnd.uniform(.9, 1.15), FL + .02)); w = rnd.uniform(.06, .2)
        if rnd.random() < .6: B.box(p + Vector((0, 0, w * .25)), (w * 1.3, w, w * .7), M_CRYPT, rot=Rm(rnd.random() * 6, "Z") @ Rm(rnd.uniform(-.4, .4), "X"), rough=.05, seed=k)
        else: bone(BB, p, p + Vector((rnd.uniform(-.3, .3), rnd.uniform(-.3, .3), .012)), .014)
    root = bpy.data.objects.new("crypt", None); bpy.context.scene.collection.objects.link(root)
    for b in (B, BB, WB): o = b.finish(); o.parent = root; print("PIECE", o.name, len(o.data.polygons))
    root.location = (len(OUT_ROOTS) * 6.0, 0, 0); OUT_ROOTS.append(root)


FONT = bpy.data.fonts.load(os.path.join(PROJ, "assets", "fonts", "Rye-Regular.ttf"))


def letters3(B, txt, at, size, mat=None, depth=.012, rot=None):
    cu = bpy.data.curves.new("t", "FONT"); cu.body = txt; cu.size = size; cu.extrude = depth; cu.align_x = "CENTER"; cu.align_y = "CENTER"; cu.resolution_u = 2; cu.font = FONT
    o = bpy.data.objects.new("t", cu); bpy.context.scene.collection.objects.link(o); bpy.context.view_layer.update()
    me = bpy.data.meshes.new_from_object(o.evaluated_get(bpy.context.evaluated_depsgraph_get())); R3 = rot or Rm(math.pi / 2, "X")
    for p in me.polygons:
        try: B.quad([Vector(at) + R3 @ me.vertices[i].co for i in p.vertices], [(0, 0)] * len(p.vertices), mat or M_SOOT)
        except ValueError: pass
    bpy.data.objects.remove(o); bpy.data.meshes.remove(me)


if not ONLY or "chapel" in ONLY: chapel()
if not ONLY or "crypt" in ONLY: crypt()


@piece("crypt_slab")          # fills the crypt mouth: origin at its middle, top face z 0
def _(B):
    L = SY1 - SY0
    def top(u, v): x, y = (u - .5) * (SX * 2 - .02), (v - .5) * (L - .02); return P3(x, y, .012 * NZ((x * 2, y * 2, 1), 1) - .014 * math.exp(-((abs(x) - SX) / .03) ** 2) - .014 * math.exp(-((abs(y) - L / 2) / .03) ** 2))
    grid(B, top, 18, 34, M_TOMB, (.75, 1.45)); B.box((0, 0, -.11), (SX * 2 - .02, L - .02, .19), M_TOMB)
    prof = [(.40, 0), (.37, .08), (.29, .24), (.24, .46), (.20, .62), (.10, .72), (.03, .74)]
    for (r0, z0), (r1, z1) in zip(prof[:-1], prof[1:]):
        for s in (-1, 1): a, b = P3(s * r0, -.4 + z0, .012), P3(s * r1, -.4 + z1, .012); d = b - a; B.box((a + b) / 2, (d.length + .02, .035, .02), M_FLAG, rot=Rm(math.atan2(d.y, d.x), "Z"))
    B.box((0, -.4, .012), (.82, .035, .02), M_FLAG); lathe(B, [(.07, 0), (.07, .02), (0, .022)], (0, -.5, 0), M_FLAG, 14)
    letters3(B, "HARLAN", (0, .75, .006), .24, M_SOOT, .008, Matrix.Identity(3)); letters3(B, "1702", (0, -.95, .006), .2, M_SOOT, .008, Matrix.Identity(3))
    for y in (-1.22, 1.22): B.box((0, y, .008), (1.1, .03, .018), M_FLAG)
    for sx in (-1, 1):
        for sy in (-1, 1): c = P3(sx * .56, sy * 1.35, .02); lathe(B, [(.05, -.01), (.05, .008), (0, .012)], c, M_IRONW, 12); tube(B, [c + P3(.055 * math.cos(t * math.tau / 12), .055 * math.sin(t * math.tau / 12), .012) for t in range(13)], .009, M_IRONW, 6)


@piece("crypt_gate")          # hinge on x 0, leaf toward +X
def _(B):
    W, H = 1.42, 2.28
    for k in range(6): B.box((W * (k + .5) / 6, 0, H / 2), (W / 6 - .006, .09, H), M_OAK, grain=2, uv_off=(k * .37, k * .21), rough=.004, seed=k)
    for z in (.3, 1.14, H - .3):
        B.box((W / 2, -.055, z), (W - .04, .025, .12), M_IRONW)
        for k in range(8): lathe(B, [(.02, 0), (.016, .012), (0, .017)], (.1 + .175 * k, -.067, z), M_IRONW, 8, Rm(math.pi / 2, "X"))
    tube(B, [(W - .16 + .08 * math.cos(t * math.tau / 16), -.085, 1.02 + .08 * math.sin(t * math.tau / 16)) for t in range(17)], .012, M_IRONW, 7)


@piece("crypt_torch")         # iron basket on a bracket, wall at y 0 (behind), basket mouth z 0
def _(B):
    B.box((0, -.01, -.24), (.09, .02, .3), M_IRONW)
    tube(B, [(0, -.02, -.32), (0, -.13, -.32), (0, -.2, -.24), (0, -.2, -.16)], .014, M_IRONW, 8)
    for z, r in ((-.16, .045), (-.08, .066), (0, .085)): tube(B, [(r * math.cos(t * math.tau / 14), -.2 + r * math.sin(t * math.tau / 14), z) for t in range(15)], .008, M_IRONW, 6)
    for k in range(8): a = math.tau * k / 8; tube(B, [(.045 * math.cos(a), -.2 + .045 * math.sin(a), -.16), (.066 * math.cos(a), -.2 + .066 * math.sin(a), -.08), (.085 * math.cos(a), -.2 + .085 * math.sin(a), 0)], .007, M_IRONW, 5)
    for k in range(5): a = k * 1.9; B.box((.025 * math.cos(a), -.2 + .025 * math.sin(a), -.05), (.03, .03, .16), M_SOOT, rot=Rm(.25 * math.cos(a), "Y") @ Rm(.25 * math.sin(a), "X"))


@piece("pew")
def _(B):
    L = 2.35
    for x in (-L / 2, L / 2):
        pts = [(-.28, 0), (.24, 0), (.24, .42), (.2, .48), (.26, .9), (.23, .96), (.17, .95), (.12, .52), (-.2, .5), (-.28, .44)]
        for s in (-1, 1): q = [P3(x + s * .028, y, z) for y, z in pts]; B.quad(q if s > 0 else q[::-1], [(z * .5, y * .5) for y, z in (pts if s > 0 else pts[::-1])], M_OAK)
        for (a, b), (c, d) in zip(pts, pts[1:] + pts[:1]): B.quad([P3(x - .028, a, b), P3(x - .028, c, d), P3(x + .028, c, d), P3(x + .028, a, b)], [(0, 0), (.2, 0), (.2, .03), (0, .03)], M_OAK)
    B.box((0, -.04, .45), (L, .42, .035), M_OAK, rot=Rm(.05, "X"))
    for k in range(3): B.box((0, .175 + .022 * k, .58 + .125 * k), (L, .025, .118), M_OAK, rot=Rm(-.18, "X"), uv_off=(k * .3, k * .21))
    B.box((0, .245, .965), (L + .06, .06, .035), M_WAL); B.box((0, .28, .7), (L - .1, .02, .02), M_WAL); B.box((0, .31, .62), (L - .1, .1, .015), M_WAL); B.box((0, .12, .22), (L, .03, .14), M_WAL)
    for x, a in ((-.7, .2), (.35, -.3)): B.box((x, .315, .69), (.11, .035, .15), R.choice([M_INK, M_REDC]), rot=Rm(a * .2, "Y"))


@piece("altar")
def _(B):
    B.box((0, 0, .5), (2.2, .72, .96), M_WAL); panel_front(B, -1.1, 1.1, -.385, .05, .96, 4, M_OAK); B.box((0, 0, 1.0), (2.4, .86, .06), M_OAK)
    def cloth(u, v):
        x = (u - .5) * 2.52; t = v * 1.5; y = -.45 if t < .42 else -.45 + min(.9, t - .42); z = 1.036 - max(0, .42 - t) if t < .42 else 1.036 - max(0, t - 1.32); f = max(0, .42 - t); return P3(x, y - f * .05 * (1 + math.sin(x * 17)) - (.0 if t > .42 else .012), z)
    grid(B, cloth, 60, 36, M_ALTARC, (1.2, .75)); 
    grid(B, lambda u, v: P3((u - .5) * .52, *( (-.512 - .008 * math.sin(u * 14), .52 + v * .52) if v < .97 else (-.44, 1.042))), 14, 12, M_REDC, (.25, .3))
    for r0, r1, z0, z1 in ((.13, .11, 0, .06), (.11, .08, .06, .16), (.08, .03, .16, .24)): B.quad([P3(-r0, -.524, .66 + z0), P3(r0, -.524, .66 + z0), P3(r1, -.524, .66 + z1), P3(-r1, -.524, .66 + z1)], [(0, 0), (.1, 0), (.1, .1), (0, .1)], M_GOLDL)
    B.box((0, .34, 1.12), (2.1, .2, .17), M_OAK); lathe(B, [(.12, 0), (.13, .02), (.05, .05), (.03, .1), (.05, .14), (.02, .18)], (0, .34, 1.205), M_GOLDL, 14)
    B.box((0, .34, 1.72), (.045, .035, .85), M_GOLDL); B.box((0, .34, 1.88), (.44, .034, .045), M_GOLDL)
    B.box((-.55, -.1, 1.12), (.36, .3, .025), M_OAK, rot=Rm(.5, "X")); B.box((-.55, -.12, 1.15), (.30, .24, .05), M_REDC, rot=Rm(.5, "X"))
    lathe(B, [(.06, 0), (.062, .01), (.015, .04), (.018, .09), (.055, .13), (.062, .2), (.057, .2), (.05, .14), (0, .12)], (.45, -.08, 1.04), M_GOLDL, 18)


def candle(B, at, r, h):
    lathe(B, [(r * 1.05, 0), (r, h * .4), (r * .97, h - .012), (r * .7, h - .003), (r * .25, h - .015), (0, h - .015)], at, M_WAX, 12); lathe(B, [(.003, h - .02), (.002, h + .02), (0, h + .022)], at, M_WICKB, 6)
    for k in range(3): a = R.random() * 6.28; l = R.uniform(.2, .6) * h; lathe(B, [(0, -l), (.006, -l * .9), (.004, -l * .2), (0, 0)], (at[0] + math.cos(a) * r, at[1] + math.sin(a) * r, at[2] + h - .01), M_WAX, 6)


@piece("candle_stand")        # seven-branched floor stand; flames at z 1.5 and stepping up
def _(B):
    for k in range(3): a = k * math.tau / 3 + .5; tube(B, [(0, 0, .16), (.12 * math.cos(a), .12 * math.sin(a), .1), (.24 * math.cos(a), .24 * math.sin(a), .015)], .013, M_IRONW, 7)
    lathe(B, [(.03, .1), (.04, .15), (.016, .2), (.016, .7), (.03, .73), (.016, .76), (.016, 1.3)], (0, 0, 0), M_IRONW, 10)
    for k in range(-3, 4):
        x = k * .15; z = 1.32 + .05 * (3 - abs(k))
        if k: tube(B, [(0, 0, .95 + .05 * abs(3 - abs(k)))] + [(x * math.sin(t / 8 * math.pi / 2), 0, .95 + .05 * abs(3 - abs(k)) + (z - .95 - .05 * abs(3 - abs(k))) * (1 - math.cos(t / 8 * math.pi / 2))) for t in range(1, 9)], .009, M_IRONW, 6)
        lathe(B, [(.012, -.03), (.04, 0), (.042, .012), (.016, .01), (.016, .03)], (x, 0, z), M_IRONW, 12); candle(B, (x, 0, z + .015), .014, [.11, .15, .13, .17, .12, .14, .1][k + 3])


@piece("candles_wax")         # a puddle of candles stood on a floor or sill
def _(B):
    rr = random.Random(4); lathe(B, [(.2, 0), (.17, .008), (0, .012)], (0, 0, 0), M_WAX, 18)
    for x, y, h in ((0, 0, .22), (.09, .03, .15), (-.08, .05, .18), (.03, -.09, .1), (-.06, -.07, .13), (.12, -.05, .07), (-.13, -.01, .08)): candle(B, (x, y, .005), rr.uniform(.018, .028), h)


@piece("font")
def _(B): lathe(B, [(.3, 0), (.32, .05), (.26, .1), (.13, .16), (.11, .5), (.15, .58), (.3, .68), (.38, .82), (.4, .92), (.36, .93), (.32, .86), (.2, .8), (0, .78)], (0, 0, 0), M_TOMB, 8); lathe(B, [(.335, .88), (0, .881)], (0, 0, 0), M_BOTTLES[3], 24)


@piece("pulpit")
def _(B):
    n = 6
    for k in range(5):
        a0, a1 = math.tau * k / n - math.pi / 2 + .52, math.tau * (k + 1) / n - math.pi / 2 + .52; p0, p1 = [P3(.62 * math.cos(a), .62 * math.sin(a), 0) for a in (a0, a1)]; d = p1 - p0; c = (p0 + p1) / 2; R3 = Rm(math.atan2(d.y, d.x), "Z")
        B.box(c + P3(0, 0, .95), (d.length, .05, 1.0), M_WAL, rot=R3); B.box(c + P3(0, 0, .95) + c.normalized() * .03, (d.length - .2, .03, .72), M_OAK, rot=R3); B.box(c + P3(0, 0, 1.47), (d.length + .08, .14, .06), M_OAK, rot=R3); B.box(c + P3(0, 0, .46), (d.length + .06, .1, .08), M_OAK, rot=R3)
    lathe(B, [(.34, 0), (.36, .06), (.14, .14), (.12, .3), (.56, .44), (.6, .5), (0, .5)], (0, 0, 0), M_WAL, 6)
    B.box((0, -.42, 1.58), (.5, .4, .03), M_OAK, rot=Rm(.45, "X")); B.box((0, -.43, 1.61), (.4, .3, .05), M_REDC, rot=Rm(.45, "X"))


# ---------------------------------------------------------------- the bell itself: origins on the axle
BELL = [(.625, -1.30), (.632, -1.265), (.60, -1.20), (.545, -1.10), (.492, -.96), (.452, -.80), (.424, -.64), (.402, -.50), (.386, -.42), (.36, -.36), (.29, -.315), (.16, -.29), (0, -.28)]
BIN = [(.555, -1.295), (.548, -1.235), (.49, -1.10), (.44, -.96), (.40, -.80), (.375, -.64), (.355, -.50), (.33, -.42), (.24, -.37), (0, -.355)]


@piece("chapel_bell")
def _(B):
    def tab(pr, z):
        for (r0, z0), (r1, z1) in zip(pr[:-1], pr[1:]):
            if z0 <= z <= z1: return r0 + (r1 - r0) * (z - z0) / (z1 - z0)
        return pr[-1][0]
    fine = [(tab(BELL, z) + sum(b for q, b in ((-1.17, .012), (-1.135, .008), (-.56, .009), (-.53, .009), (-.44, .008)) if abs(z - q) < .011), z) for z in [-1.30 + 1.02 * k / 92 for k in range(93)]]
    def shell(pr, inside):
        n = 64; tot = len(pr) - 1
        for j in range(tot):
            for i in range(n):
                f = lambda i, j: P3(math.cos(math.tau * i / n) * pr[j][0], math.sin(math.tau * i / n) * pr[j][0], pr[j][1]); q = [f(i, j), f(i + 1, j), f(i + 1, j + 1), f(i, j + 1)]; uv = [(i / n, j / tot), ((i + 1) / n, j / tot), ((i + 1) / n, (j + 1) / tot), (i / n, (j + 1) / tot)]
                if pr[j + 1][0] < 1e-5: q, uv = q[:3], uv[:3]
                if inside: q.reverse(); uv.reverse()
                B.quad(q, uv, M_BRONZE).smooth = True
    shell(fine, False); shell(BIN, True); shell([BIN[0], BELL[0]], False)
    # A line of raised lettering round the shoulder.
    txt = "RUNG  FOR  THE  LIVING  ·  RUNG  FOR  THE  DEAD  ·  "
    for k, ch in enumerate(txt):
        if ch == " ": continue
        a = math.tau * k / len(txt); r = tab(BELL, -.485) + .002; R3 = Matrix((Vector((-math.sin(a), math.cos(a), 0)), Vector((0, 0, 1)), Vector((math.cos(a), math.sin(a), 0)))).transposed(); letters3(B, ch, (r * math.cos(a), r * math.sin(a), -.487), .062, M_BRONZE, .004, R3)
    for k in range(4):      # crown loops up to the headstock
        a = k * math.pi / 2 + .4; c, s = math.cos(a), math.sin(a); tube(B, [(.15 * c, .15 * s, -.3), (.17 * c, .17 * s, -.22), (.12 * c, .12 * s, -.13), (.04 * c, .04 * s, -.1)], .03, M_BRONZE, 10)


@piece("chapel_clapper")      # origin at its own pivot, .33 under the axle; ball centre .86 below that
def _(B):
    lathe(B, [(0, -1.03), (.024, -1.02), (.03, -.97), (.026, -.93), (.05, -.915), (.082, -.885), (.09, -.86), (.082, -.83), (.045, -.80), (.024, -.76), (.018, -.4), (.022, -.1), (.02, -.04)], (0, 0, 0), M_IRONW, 20)
    tube(B, [(.045 * math.cos(t * math.tau / 14), 0, .0 + .045 * math.sin(t * math.tau / 14)) for t in range(15)], .015, M_IRONW, 8); B.box((0, 0, .02), (.14, .05, .05), M_LEATHER2)


@piece("chapel_headstock")    # yoke, straps, gudgeons and the rope wheel, turning about X
def _(B):
    B.box((0, 0, .06), (1.36, .2, .26), M_OAK, rough=.004); B.box((0, 0, .22), (.8, .17, .12), M_OAK)
    for x in (-.28, .28): B.box((x, 0, .07), (.055, .225, .46), M_IRONW)
    for s in (-1, 1): lathe(B, [(.05, 0), (.05, .02), (.03, .02), (.03, .17), (0, .17)], (s * .67, 0, 0), M_IRONW, 14, Rm(s * math.pi / 2, "Y"))
    x, r = .58, .72; n = 40
    for i in range(n):
        a0, a1 = math.tau * i / n, math.tau * (i + 1) / n; p = lambda a, rr: P3(x, rr * math.cos(a), rr * math.sin(a)); a = (a0 + a1) / 2; R3 = Matrix((Vector((1, 0, 0)), Vector((0, -math.sin(a), math.cos(a))), Vector((0, math.cos(a), math.sin(a))))).transposed()
        for dx in (-.035, .035): B.box(p(a, r) + Vector((dx, 0, 0)), (.018, math.tau * r / n + .006, .1), M_OAK, rot=R3)
        B.box(p(a, r - .025), (.06, math.tau * r / n + .006, .03), M_OAK, rot=R3)
    for k in range(4): a = k * math.pi / 4; B.box((x, 0, 0), (.045, .06, 2 * r - .06), M_OAK, rot=Rm(a, "X"))


@piece("chapel_rope")         # hangs from z 0 to -10.4, a striped sally at hand height
def _(B):
    r = .015; L = 10.4; n = 210
    for s in range(3):
        pts = [(r * .62 * math.cos(k * .9 + s * math.tau / 3), r * .62 * math.sin(k * .9 + s * math.tau / 3), -L * k / n) for k in range(n + 1)]; tube(B, pts, r * .62, M_ROPE, 5)
    for k in range(10): z = -L + .4 + .07 * k; lathe(B, [(.02, z), (.036, z + .015), (.036, z + .055), (.02, z + .07)], (0, 0, 0), M_SALLY if k % 3 else M_LINENW, 12)
    lathe(B, [(.0, -L - .05), (.03, -L - .03), (.036, -L), (.02, -L + .05)], (0, 0, 0), M_ROPE, 10)


# ---------------------------------------------------------------- Father Sandoval's coat, hung on a peg
@piece("priest_coat")         # wall at y 0, coat in front of it (toward -Y); peg at z 1.74
def _(B):
    def sm(a, b, t): t = min(1, max(0, (t - a) / (b - a))); return t * t * (3 - 2 * t)
    fold = lambda a, d, o: (.55 * math.sin(a * 7 + o) + .3 * math.sin(a * 13 + 2.1 * o + d * 2) + .15 * math.sin(a * 23 + o * 3.7)) * sm(.18, .95, d)
    half = lambda d: .055 + .155 * sm(0, .16, d) + .015 * d + .075 * sm(.35, 1, d)       # half width, d 0 at collar .. 1 at hem
    deep = lambda d: .05 + .055 * sm(0, .14, d) + .045 * sm(.35, 1, d)
    Z = lambda d: 1.70 - 1.16 * d
    gap = lambda d: .05 + .10 * math.exp(-((d - .02) / .16) ** 2) + .16 * sm(.45, 1.0, d)      # front opening, radians either side
    def body(u, v, inset=0.0):
        d = v; g = gap(d); a = -math.pi / 2 + g + (math.tau - 2 * g) * u; w, q = half(d) - inset, deep(d) - inset
        k = 1 + .15 * fold(a, d, 1.0); x, y = math.cos(a) * w * k, math.sin(a) * q * k * (1 if math.sin(a) < 0 else .55); hem = .018 * math.sin(a * 5 + 1) * sm(.8, 1, d)
        return P3(x + .012 * math.sin(d * 9) * d, y - .115, Z(d) - .05 * (1 - abs(math.cos(a))) * 0 - .065 * sm(.0, .2, d) * abs(math.cos(a)) ** 3 * (1 - sm(.1, .5, d)) + hem)
    grid(B, lambda u, v: body(u, v), 120, 90, M_WOOL, (1.6, 1.4), flip=True); grid(B, lambda u, v: body(u, v, .007), 60, 45, M_LINING, (1.6, 1.4))
    for s in (-1, 1):       # sleeves, empty, one cuff turned back
        def sl(u, v, s=s, ins=0.0):
            a = u * math.tau; cx = s * (.185 + .045 * math.sin(v * 1.9)); cz = 1.545 - .70 * v; cy_ = -.125 - .03 * math.sin(v * 2.6) - .012 * v; r = (.068 - .014 * v + .012 * sm(.0, .1, .1 - v)) * (1 + .05 * math.sin(v * 17 + a * 2 + s) * math.sin(v * 3.1) + .1 * fold(a, .3 + v * .5, s * 2.0)) - ins
            flatten = .72 - .1 * v; return P3(cx + math.cos(a) * r * 1.05, cy_ + math.sin(a) * r * flatten, cz + math.cos(a) * s * -.035 * (1 - v) ** 3)
        grid(B, sl, 32, 54, M_WOOL, (.4, .8), flip=True); grid(B, lambda u, v, s=s: sl(u, .8 + v * .2, s, .006), 24, 6, M_LINING, (.4, .2))
        grid(B, lambda u, v, s=s: (lambda p: P3(p.x + (p.x - s * .232) * .13, p.y + (p.y + .16) * .13, p.z))(sl(u, .87 + v * .13, s)), 32, 5, M_WOOL, (.4, .12), flip=True)
        for k in range(3): p = sl(.75, .885 + .035 * k, s); lathe(B, [(0, 0), (.0075, 0), (.0075, .003), (0, .004)], p + P3(0, -.009, 0), M_HORN, 10, Rm(math.pi / 2, "X"))
        # Lapel, folded back off the opening.
        def lap(u, v, s=s): d = .015 + .30 * v; g = gap(d); a = -math.pi / 2 + s * (g + u * (.75 * math.sin(math.pi * min(1, .25 + v * .75)) + .05)); p = body(0, d); w, q = half(d) + .010 + .008 * math.sin(u * 3), deep(d) + .012; return P3(math.cos(a) * w, math.sin(a) * q - .115, Z(d) + .0)
        grid(B, lap, 10, 18, M_WOOL, (.15, .4), flip=s > 0)
        # Pocket flap.
        def flap(u, v, s=s): d = .56 + v * .055; a = -math.pi / 2 + s * (.55 + .55 * u); p = P3(math.cos(a) * (half(d) + .012), math.sin(a) * (deep(d) + .014) - .115, Z(d)); return p
        grid(B, flap, 8, 3, M_WOOL, (.15, .05), flip=s > 0)
    # Stand collar with the white band showing.
    for r, z0, z1, m in ((.068, 1.675, 1.735, M_WOOL), (.060, 1.69, 1.752, M_LINENW)):
        grid(B, lambda u, v: (lambda a: P3(math.cos(a) * r * 1.12, math.sin(a) * r * .8 - .115, z0 + (z1 - z0) * v + .012 * math.sin(a)))(-math.pi / 2 + .28 + u * (math.tau - .56)), 36, 3, m, (.3, .05), flip=True)
    for k in range(7): d = .30 + .062 * k; a = -math.pi / 2 + gap(d) + .10; lathe(B, [(0, 0), (.0105, 0), (.0105, .003), (.004, .005), (0, .005)], (math.cos(a) * half(d) * 1.03, math.sin(a) * (deep(d) + .012) - .115, Z(d)), M_HORN, 12, Rm(math.pi / 2, "X"))
    B.box((0, -.012, 1.79), (.62, .024, .13), M_TRIM_DARK)
    for x in (-.22, 0, .22): lathe(B, [(.02, 0), (.014, .02), (.011, .1), (.022, .115), (.02, .13), (0, .135)], (x, -.02, 1.79), M_OAK, 12, Rm(math.pi / 2, "X") @ Rm(.12, "X"))
    tube(B, [(-.02, -.06, 1.735), (-.012, -.09, 1.79), (.012, -.09, 1.79), (.02, -.06, 1.735)], .003, M_WOOL, 5)
    # Hat on the next peg and a rosary.
    def hat(u, v): a = u * math.tau; r, z = [(.17, 0), (.165, .008), (.09, .012), (.085, .05), (.08, .10), (.05, .115), (0, .112)][min(6, int(v * 6 + .5))]; return P3(.23 + r * math.cos(a), -.10 - z * .8 + r * math.sin(a) * .25, 1.78 + r * math.sin(a) + .0)
    grid(B, hat, 32, 6, M_WOOL, (.6, .3), flip=True)
    tube(B, [(-.22 + .055 * math.sin(t / 24 * math.tau), -.13, 1.70 - .13 * (1 - math.cos(t / 24 * math.tau))) for t in range(25)], .005, M_WAL, 6); B.box((-.22, -.13, 1.39), (.012, .008, .075), M_BRASS); B.box((-.22, -.13, 1.405), (.045, .008, .012), M_BRASS)


# ---------------------------------------------------------------- the founder's bell mould, dug half out of the ash
@piece("bell_mould_broken")
def _(B):
    out = [(1.02, 0), (1.05, .10), (.98, .28), (.86, .55), (.78, .85), (.735, 1.15), (.70, 1.35), (.60, 1.5), (.36, 1.6), (.2, 1.62)]; inn = [(.80, .02), (.79, .14), (.70, .3), (.60, .55), (.54, .85), (.50, 1.15), (.46, 1.32), (.34, 1.42), (.16, 1.46)]
    def tab(pr, t): x = t * (len(pr) - 1); i = min(len(pr) - 2, int(x)); f = x - i; return pr[i][0] + (pr[i + 1][0] - pr[i][0]) * f, pr[i][1] + (pr[i + 1][1] - pr[i][1]) * f
    brk = lambda a, t: 1 - .55 * max(0, 1 - abs(((a - .9 + math.pi) % math.tau) - math.pi) / 1.05) ** .7 + .04 * math.sin(a * 9) + .03 * math.sin(a * 23)       # height left standing round the rim
    def surf(pr, a, t, rough):
        r, z = tab(pr, t); p = P3(math.cos(a) * r, math.sin(a) * r, z); r += rough * (NZ(p, 2.2, 1) * .05 + NZ(p, 6, 4) * .018 + .006 * math.sin(z * 58)); return P3(math.cos(a) * r, math.sin(a) * r, z)
    n, m = 96, 34; crack = lambda a, t: abs(((a - 4.0 - .22 * math.sin(t * 9) - .1 * math.sin(t * 27) + math.pi) % math.tau) - math.pi) < .02 + .05 * t
    top = lambda a: min(1.0, brk(a, 0))
    for i in range(n):
        a0, a1 = math.tau * i / n, math.tau * (i + 1) / n
        for j in range(m):
            t = lambda a, j: top(a) * j / m
            if crack((a0 + a1) / 2, top(a0) * (j + .5) / m): continue
            B.quad([surf(out, a0, t(a0, j), 1), surf(out, a1, t(a1, j), 1), surf(out, a1, t(a1, j + 1), 1), surf(out, a0, t(a0, j + 1), 1)], [(i / n * 3, j / m), ((i + 1) / n * 3, j / m), ((i + 1) / n * 3, (j + 1) / m), (i / n * 3, (j + 1) / m)], M_CLAYM).smooth = True
            B.quad([surf(inn, a1, t(a1, j), .3), surf(inn, a0, t(a0, j), .3), surf(inn, a0, t(a0, j + 1), .3), surf(inn, a1, t(a1, j + 1), .3)], [((i + 1) / n * 3, j / m), (i / n * 3, j / m), (i / n * 3, (j + 1) / m), ((i + 1) / n * 3, (j + 1) / m)], M_CLAYIN).smooth = True
        B.quad([surf(out, a0, top(a0), 1), surf(out, a1, top(a1), 1), surf(inn, a1, top(a1), .3), surf(inn, a0, top(a0), .3)], [(i / n * 3, 0), ((i + 1) / n * 3, 0), ((i + 1) / n * 3, .12), (i / n * 3, .12)], M_CLAYM)
    # Iron bands and their wedges, one sprung loose; the timber cradle; what fell off it.
    for t, gap_ in ((.12, 0), (.42, 0), (.66, .8)):
        pts = []
        for k in range(61):
            a = .5 + (math.tau - .02) * k / 60 
            if t * 1.02 > top(a): 
                if len(pts) > 1: tube(B, pts, .02, M_IRONW, 6)
                pts = []; continue
            r, z = tab(out, t); r += .035 + gap_ * max(0, (k - 50) / 10) ** 2 * .3; pts.append((math.cos(a) * r, math.sin(a) * r, z))
        if len(pts) > 1: tube(B, pts, .02, M_IRONW, 6)
    for a in (0, math.pi / 2, math.pi, 3 * math.pi / 2):
        B.box((1.12 * math.cos(a + .3), 1.12 * math.sin(a + .3), .09), (.22, 1.5, .18), M_TRIM_DARK, rot=Rm(a + .3, "Z"), rough=.02, seed=int(a * 9))
    rr = random.Random(8)
    for k in range(26):
        a = rr.gauss(.9, .55); d = rr.uniform(.95, 1.9); w = rr.uniform(.06, .3); p = P3(math.cos(a) * d, math.sin(a) * d, w * .16); R3 = Rm(rr.random() * 6.28, "Z") @ Rm(rr.uniform(-.5, .5), "X")
        def chip(u, v, w=w, p=p, R3=R3, k=k): x, y = (u - .5) * w * 1.4, (v - .5) * w; e = min(1, 6 * min(u, 1 - u, v, 1 - v) + .15); return p + R3 @ P3(x * (1 + .3 * NZ((u * 3, v * 3, k), 1)), y * (1 + .3 * NZ((u * 3, v * 3, k + 5), 1)), .05 * e + .06 * (x / w) ** 2 * w)
        grid(B, chip, 5, 5, M_CLAYM, (w * .6, w * .6)); grid(B, lambda u, v: chip(u, v) - Vector((0, 0, .055)), 5, 5, M_CLAYIN, (w * .6, w * .6), flip=True)
    def ash(u, v): a = u * math.tau; r = 2.3 * v; h = .24 * math.exp(-((r - 1.05) / .5) ** 2) * (1 + .4 * math.sin(a * 3 + 1)) - .05 * v; return P3(math.cos(a) * r, math.sin(a) * r, h * (r > .3) - .03 * (v > .95) + .02 * NZ((math.cos(a) * r * 3, math.sin(a) * r * 3, 0), 1))
    grid(B, ash, 48, 14, pbr("mould_ash", "rocks_ground_05", (.34, .31, .29), .15), (4, 2.2))


# ---------------------------------------------------------------- the hill the Tolland adit goes into
@piece("mine_hill")           # portal at the origin facing -Y; solid rock all round and behind
def _(B):
    def f(u, v):
        a = math.pi * (1.16 * u - .08); e = v * 1.5; W, D, H = 15.5, 13.0, 12.5
        c = P3(-math.cos(a) * W * math.cos(e) ** .55, 11.0 - math.sin(a) * D * math.cos(e) ** .7, H * math.sin(e) ** .82)
        lay = .28 * math.sin(c.z * 2.1 + NZ(c, .14, 2) * 5); nn = NZ(c, .16, 7) * 3.4 + NZ(c, .42, 3) * 1.5 + NZ(c, 1.05, 9) * .55 + abs(NZ(c, .3, 21)) * -1.6 + lay
        o = (c - P3(0, 9, 3)).normalized(); near = math.exp(-((c.x / 3.2) ** 2 + max(0, c.z - 1.5) ** 2 / 7)); p = c + o * nn * (1 - .92 * near)
        if near > .02 and c.y < 4: p.y = p.y * (1 - near) + (.35 + .25 * NZ(c, 1.0, 4)) * near
        p.z = max(-1.6, p.z - (1.2 if v < .02 else 0)); return p
    hole = lambda u, v: (lambda p: abs(p.x) < 1.25 and p.z < 2.35 and p.y < 5)(f(u, v))
    grid(B, f, 120, 62, M_ROCKF, (13, 6), True, hole)
    def tun(u, v): a = math.pi * u; x, z = math.cos(a) * 1.55, max(0, math.sin(a)) ** .6 * 2.55; y = -.05 + 9 * v; p = P3(x, y, z - .05); return p + P3(NZ(p, .9, 2) * .3 * min(1, v * 6), 0, NZ(p, .9, 6) * .25 * min(1, v * 6))
    grid(B, tun, 18, 16, M_ROCKF, (2.2, 3.6), True, None, False); B.quad([P3(-2, 8.6, -.2), P3(2, 8.6, -.2), P3(2, 8.6, 3.2), P3(-2, 8.6, 3.2)], [(0, 0)] * 4, M_VOID)
    for k in range(5):
        y = .2 + 1.6 * k
        for s in (-1, 1): B.box((s * 1.22, y, 1.12), (.2, .22, 2.3), M_TRIM_DARK, rot=Rm(-s * .05, "Y"), grain=2, rough=.01, seed=k)
        B.box((0, y, 2.32), (2.8, .24, .24), M_TRIM_DARK, rough=.01, seed=k)
    rr = random.Random(5)
    for k in range(34):      # scree at its foot
        a = math.pi * rr.uniform(.02, .98); d = rr.uniform(13.2, 16.5); x, y = -math.cos(a) * d * 1.1, 11.0 - math.sin(a) * d * .98; w = rr.uniform(.3, 1.3)
        if abs(x) < 3: continue
        def st(u, v, w=w, x=x, y=y, k=k): a, e = u * math.tau, (v - .5) * math.pi; q = P3(math.cos(a) * math.cos(e), math.sin(a) * math.cos(e), math.sin(e) * .7); return P3(x, y, w * .2) + q * w * (.6 + .5 * NZ(q, 1.4, k) + .15 * NZ(q, 4, k))
        grid(B, st, 14, 8, M_ROCKF, (w, w * .5))



def gobo():
    """The four lancets as light falls through them: a projector for a spot outside the wall."""
    w, h = 1024, 512; y, x = np.mgrid[0:h, 0:w]; x = (x + .5) / w; y = (y + .5) / h; out = np.zeros((h, w, 4), np.float32); out[..., 3] = 1
    c = glass_art(x, y) ** .75 * 1.5; i = np.floor(x * 4); u = (x * 4 - i) * 2 - 1; v = y
    wide = np.where(v < .55, .36, .36 * np.sqrt(np.clip(1 - ((v - .55) / .33) ** 2, 0, 1))); m = np.clip((wide - np.abs(u)) * 30, 0, 1) * np.clip((v - .1) * 60, 0, 1)
    out[..., :3] = np.clip(c, 0, 1) * m[..., None]
    im = bpy.data.images.new("gobo", w, h); im.pixels.foreach_set(out.ravel()); im.filepath_raw = os.path.join(PROJ, "assets", "textures", "glass_gobo.png"); im.file_format = "PNG"; im.save()


if not ONLY: gobo()

if ONLY and "skulltest" in ONLY:
    @piece("skulltest")
    def _(B):
        skull(B, (0, 0, 0)); skull(B, (.22, 0, 0), .6); skull(B, (.44, 0, 0), 1.5); skull(B, (.66, 0, 0), .2, 0, .082, 420)
finish_kit("chapel.glb")
