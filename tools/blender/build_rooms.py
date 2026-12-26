"""The Grand Hotel you can walk into, Wren's gunsmith and telegraph shop, the train depot, and the
furniture for them and for the older rooms, built headless:

  blender -b --factory-startup -P tools/blender/build_rooms.py -- <project_dir> [piece,piece out.png]

Writes assets/models/town/rooms.glb. The three buildings follow build_town.py (origin on the ground
at the middle, front toward Blender -Y), the furniture build_interiors.py (origin on the floor).
The depot's ridge runs along its depth: its "right" side is the platform, its "left" the town.
"""
import os, sys
_here = os.path.dirname(os.path.abspath(__file__))
exec(compile(open(os.path.join(_here, "build_chapel.py"), encoding="utf-8").read().split("def lancet(")[0].replace("__file__", repr(os.path.join(_here, "build_chapel.py"))), "build_chapel.py", "exec"))

R = random.Random(1866)
M_PANEL = M_WAL


def damask(name, base, ink, n=1024, k=4):
    """Printed paper: an ogee trellis with a sprig in every eye, faded unevenly."""
    def fn(x, y):
        X, Y = x * k, y * k * .75
        row = np.floor(Y); u = (X + .5 * (row % 2)) % 1 - .5; v = Y % 1 - .5
        soft = lambda d, w=.02: 1 / (1 + np.exp(np.clip(d / w, -40, 40)))
        leaf = lambda cu, cv, a, ru, rv: ((((u - cu) * math.cos(a) + (v - cv) * math.sin(a)) / ru) ** 2 + ((-(u - cu) * math.sin(a) + (v - cv) * math.cos(a)) / rv) ** 2) - 1
        d = np.minimum.reduce([leaf(0, .10, 0, .055, .16), leaf(-.09, .02, .75, .035, .11), leaf(.09, .02, -.75, .035, .11), leaf(-.07, -.11, 1.2, .025, .08), leaf(.07, -.11, -1.2, .025, .08), leaf(0, -.16, 0, .012, .12), leaf(0, .33, 0, .02, .02)])
        m = soft(d, .09)
        w = .25 + .235 * np.cos(v * math.tau)            # the trellis swells round each sprig
        for s in (-1, 1): m = np.maximum(m, .75 * soft(np.abs(u - s * w) - .012, .004)); m = np.maximum(m, .4 * soft(np.abs(u - s * (w - .035)) - .004, .003))
        g = 1 + .10 * fbm(x, y, 5, 5, 2) - .14 * np.clip(fbm(x, y, 9, 3, 1), 0, 1); m = m * (.86 + .14 * fbm(x, y, 7, 4, 20))
        return (np.array(base) + (np.array(ink) - np.array(base)) * np.clip(m, 0, 1)[..., None]) * g[..., None]
    return picture(name, fn, n, n, .85)


M_HOTELP = damask("hotel_paper", (.060, .085, .060), (.155, .145, .075))
M_BEDP = damask("bedroom_paper", (.40, .34, .25), (.27, .17, .13), k=5)
PAINTS["slate"] = pbr("paint_slate", "distressed_painted_planks", (.40, .52, .58), .45)
PAINTS["depot"] = pbr("paint_depot", "distressed_painted_planks", (.62, .50, .34), .55)
M_WALLS.update({"hotel": M_HOTELP, "hotel_up": M_BEDP, "gunsmith": M_BOARDS, "depot": M_PLASTER})
M_GLASSC = M_CLEAR
M_STEEL = flat("gun_blue", (.045, .05, .06), .28, .95)
M_NICKEL = flat("nickel", (.55, .53, .49), .25, 1.0)
M_REDL = pbr("oxblood_leather", "rough_linen", (.25, .055, .04), .7)
M_QUILT = M_CLOTHS
M_BRICK = pbr("hearth_brick", "clay_block_wall", (.55, .32, .24), .8)


def rug_art(x, y):
    u, v = np.abs(x - .5) * 2, np.abs(y - .5) * 2; e = np.maximum(u, v); c = np.zeros(x.shape + (3,)); c[:] = (.20, .035, .03)
    band = lambda a, b: ((e > a) & (e < b))[..., None]
    c = np.where(band(.80, .95), np.array((.05, .06, .10)), c); c = np.where(band(.77, .80), np.array((.42, .30, .14)), c); c = np.where(band(.95, 1.1), np.array((.32, .22, .11)), c)
    zig = (np.abs(((x * 14) % 1) - .5) * 2 + np.abs(((y * 10) % 1) - .5) * 2); c = np.where(((e > .82) & (e < .93) & (np.abs(zig - 1) < .18))[..., None], np.array((.46, .32, .15)), c)
    d = u * .9 + v; c = np.where((np.abs(d - .55) < .035)[..., None] & (e < .75)[..., None], np.array((.46, .32, .15)), c); c = np.where((d < .32)[..., None], np.array((.05, .06, .10)), c)
    pet = np.cos(np.arctan2(y - .5, x - .5) * 8) * .08 + .2; c = np.where((np.hypot(u, v) < pet)[..., None], np.array((.46, .32, .15)), c)
    return c * (1 + .16 * fbm(x, y, 3, 5, 6))[..., None] * (.82 + .18 * np.sin(y * 512 * 3.1) ** 2)[..., None]


M_RUG = picture("hotel_rug", rug_art, 640, 420, .95)


def paint_art(kind):
    def fn(x, y):
        n = fbm(x, y, 21 + kind, 6, 2.2); c = np.zeros(x.shape + (3,)); h = .44 + .05 * np.sin(x * 9 + kind) + .03 * n
        sky = np.array((.42, .27, .13)) + (np.array((.10, .13, .17)) - np.array((.42, .27, .13))) * np.clip((y - h) * 1.8, 0, 1)[..., None]
        sky = sky + (np.exp(-(((x - .62) / .16) ** 2 + ((y - h - .05) / .12) ** 2)))[..., None] * np.array((.45, .28, .08)); sky *= (1 + .13 * n)[..., None]
        mesa = (y < h + .14 * ((x > .1) & (x < .34)) + .09 * ((x > .72) & (x < .9)))[..., None]; c = np.where(mesa, np.array((.12, .055, .04)) * (1 + .3 * n)[..., None], sky)
        c = np.where((y < h - .06)[..., None], np.array((.18, .11, .055)) * (.7 + 1.1 * y + .22 * fbm(x, y * 4, 3, 5, 5))[..., None], c)
        for (px, s) in ((.42, .09), (.52, .07), (.31, .055)):    # riders, small against all that country
            c = np.where(((((x - px) / (s * .55)) ** 2 + ((y - h + .10 - s * .4) / (s * .34)) ** 2 < 1) | ((np.abs(x - px) < s * .1) & (np.abs(y - h + .10 - s * .95) < s * .4)) | ((np.abs(np.abs(x - px) - s * .34) < s * .06) & (np.abs(y - h + .10 + s * .1) < s * .4)))[..., None], np.array((.02, .014, .01)), c)
        return c * (.75 + .25 * np.clip(np.minimum(np.minimum(x, 1 - x), np.minimum(y, 1 - y)) * 12, 0, 1))[..., None]
    return fn


M_PICS = [picture("oil_painting_%d" % k, paint_art(k), 512, 340, .5) for k in range(2)]


def board_art(x, y):
    """The arrivals board: chalk columns on black, mostly rubbed out."""
    c = np.ones(x.shape + (3,)) * .028 * (1 + .5 * fbm(x, y, 4, 5, 2) + .3 * fbm(x, y * 6, 8, 3, 2))[..., None]
    rng = np.random.default_rng(1868); chalk = np.zeros_like(x)
    for r in range(8):
        yy = .80 - r * .088
        for (a, b) in ((.05, .30), (.36, .58), (.64, .76), (.82, .95)):
            q = a
            while q < b * (.75 + .25 * rng.random()):
                w = .006 + .012 * rng.random(); hgt = .012 + .016 * rng.random(); chalk = np.maximum(chalk, ((np.abs(x - q) < .0022) & (np.abs(y - yy) < hgt)) * 1.0); chalk = np.maximum(chalk, ((x > q) & (x < q + w) & (np.abs(y - yy - rng.uniform(-1, 1) * hgt) < .004)) * 1.0); q += w + .007
        if r in (2, 3, 5, 6): chalk *= np.where(np.abs(y - yy) < .04, .3 + .4 * rng.random(), 1)
    for v in (.33, .61, .79): chalk = np.maximum(chalk, (np.abs(x - v) < .0015) * .5)
    chalk = np.maximum(chalk, ((np.abs(y - .865) < .002) & (x > .04) & (x < .96)) * .6)
    return c + (chalk * (.32 + .12 * fbm(x, y, 2, 4, 18)))[..., None] * np.array((1, .96, .88))


M_BOARDC = picture("arrivals_board", board_art, 768, 512, .95)


def pwall(B, a, b, z0, h, ops, mats, t=.12):
    """An inside partition from a to b (x, y), papered both sides, cut for doors (centre, width)."""
    a, b = Vector((*a, z0)), Vector((*b, z0)); w = (b - a).length; U = (b - a) / w; W = Wall(a, U)
    cuts = [(c - d / 2, c + d / 2, 0, 2.15) for c, d in ops]; us = sorted({0.0, w} | {x for o in cuts for x in o[:2]})
    for s, mat in ((1, mats[0]), (-1, mats[1])):
        n = s * t / 2; k = .9 if mat not in (M_PLASTER, M_BOARDS) else .45
        for p, q in zip(us[:-1], us[1:]):
            m = (p + q) / 2; door = any(o[0] < m < o[1] for o in cuts)
            for c, d in ((0, .9), (.9, h)) if not door else ((2.15, h),):
                low = d <= .9; pts = [(p, c), (q, c), (q, d), (p, d)]
                if s < 0: pts.reverse()
                B.quad([W.p(u, v, n) for u, v in pts], [((v * .5, u * .5) if low else (u * k, v * k)) for u, v in pts], M_BOARDS if low else mat)
            for v0, v1, e in ((0, .16, .025), (.9, .97, .035), (h - .1, h, .035)):
                if not door or v0 > 2: W.box(B, p, q, v0, v1, n if s > 0 else n - e, n + e if s > 0 else n, M_TRIM_DARK)
    for o in cuts:
        for u0, u1 in ((o[0] - .1, o[0]), (o[1], o[1] + .1)): W.box(B, u0, u1, 0, 2.15, -t / 2 - .03, t / 2 + .03, M_TRIM_DARK)
        W.box(B, o[0] - .13, o[1] + .13, 2.15, 2.28, -t / 2 - .035, t / 2 + .035, M_TRIM_DARK)
    return W


def room_door(B, W, c, w, shut, num=None, back=1):
    """A four-panel door in a partition: shut in its frame, or stood open against the wall."""
    if shut: put = lambda u0, u1, v0, v1, n0, n1, m: W.box(B, c + u0, c + u1, v0, v1, n0, n1, m)
    else:
        H = Wall(W.p(c - w / 2 + .02, 0, back * .07), -W.N * -back * .97 - W.U * .24); H.U.normalize(); H.N = H.U.cross(H.V)
        put = lambda u0, u1, v0, v1, n0, n1, m: H.box(B, u0 + w / 2, u1 + w / 2, v0, v1, n0, n1, m)
    put(-w / 2 + .008, w / 2 - .008, .012, 2.14, -.022, .022, M_OAK)
    for u0, u1 in ((-w / 2 + .11, -.04), (.04, w / 2 - .11)):
        for v0, v1 in ((.2, .85), (1.05, 1.98)):
            for s in (-1, 1): put(u0, u1, v0, v1, min(s * .022, s * .034), max(s * .022, s * .034), M_WAL)
    for s in (-1, 1): put(w / 2 - .1, w / 2 - .05, .95, 1.0, min(s * .022, s * .075), max(s * .022, s * .075), M_BRASS)
    if num:
        for s in (-1, 1): put(-.04, .04, 1.55, 1.63, min(s * .022, s * .04), max(s * .022, s * .04), M_BRASS)


# ---------------------------------------------------------------- the buildings
def add_to(root, name, fn):
    B = Builder(name); fn(B); o = B.finish(); o.parent = root; return o


def reg(root):
    root.location = (0, 0, 0); OUT_ROOTS.append(root); print("PIECE", root.name, sum(len(o.data.polygons) for o in root.children_recursive if o.type == "MESH"))


want = lambda n: not ONLY or n in ONLY
FL = .32 + .02
UPF = .32 + STOREY + .02
UPH = STOREY + .13 - .02
STAIR = (5.33, 6.78)

if want("hotel"):
    root = building(dict(name="hotel", room="hotel", upper=True, hole=(5.28, 6.82, -3.05, -.05), W=14.0, D=11.0, storeys=2, false_front=9.8, paint="sage", trim="light", porch=2.3,
        balcony=True, doors=[("glazed", .5, 1.6)], front_windows=[[.18, .34, .66, .82], [.1, .28, .5, .7, .92]], side_windows={"left": [(0, .22, .85), (1, .28, .85), (1, .78, .85)], "right": [(1, .84, .85)]}, shutters=True, lit=.5, seed=14))

    def _(B):
        x0, x1 = STAIR; n = 17; rise = (UPF - FL) / n; run = .25; y0 = -4.3
        for k in range(n):
            y = y0 + k * run; z = FL + (k + 1) * rise
            B.box(((x0 + x1) / 2, y + run / 2 - .015, z - .02), (x1 - x0, run + .03, .04), M_OAK, uv_off=(k * .37, k * .21)); B.box(((x0 + x1) / 2, y + .012, z - rise / 2 - .02), (x1 - x0, .02, rise), M_WAL)
            B.box(((x0 + x1) / 2 , y + run / 2 - .02, z + .003), (.74, run + .02, .008), M_REDC, grain=0); B.box(((x0 + x1) / 2, y + .001, z - rise / 2 - .015), (.74, .008, rise), M_REDC, grain=0)
            tube(B, [((x0 + x1) / 2 - .4, y + run + .0, z + .014), ((x0 + x1) / 2 + .4, y + run, z + .014)], .007, M_BRASS, 6)
            # Panelled string under the open side, then the balusters.
            B.box((x0 - .02, y + run / 2, (FL + z) / 2), (.04, run + .002, z - FL), M_WAL, grain=2)
            for q in (.06, .185): lathe(B, [(.012, 0), (.02, .05), (.011, .14), (.021, .34), (.011, .6), (.017, .72), (.012, .84)], (x0 + .035, y + q, z), M_OAK, 8)
        for t in range(5):      # stiles and a rail break up the long side under the stair
            y = y0 + .75 + t * .82; h = (y - y0) / run * rise - .05; B.box((x0 - .05, y, FL + h / 2), (.03, .1, h), M_OAK, grain=2)
            if t: B.box((x0 - .045, y - .41, FL + min(h * .5, .9)), (.025, .74, .08), M_OAK, grain=1)
        B.box((x0 - .05, y0 + n * run / 2, FL + .08), (.03, n * run, .16), M_OAK, grain=1)
        a, b = Vector((x0 + .035, y0 + .1, FL + rise + .86)), Vector((x0 + .035, y0 + n * run - .1, UPF + .86)); d = b - a
        for t in range(12): B.box(a + d * ((t + .5) / 12), (.07, d.length / 12 + .004, .06), M_WAL, rot=d.to_track_quat("Y", "Z").to_matrix(), grain=1)
        for (y, z, h) in ((y0 + .04, FL, 1.22), (y0 + n * run - .02, UPF, 1.06)):
            B.box((x0 + .035, y, z + h / 2), (.13, .13, h), M_WAL); lathe(B, [(.09, 0), (.09, .03), (.05, .05), (.075, .1), (.06, .16), (0, .19)], (x0 + .035, y, z + h), M_OAK, 14)
        zf = UPF; f, k = M_BEDP, M_HOTELP
        W = pwall(B, (-6.82, -.06), (5.3, -.06), zf, UPH, [(2.5, 1.05), (8.4, 1.0)], (f, k))      # rooms on the street | corridor
        room_door(B, W, 2.5, 1.05, False, 4, 1); room_door(B, W, 8.4, 1.0, True, 5)
        W = pwall(B, (6.82, 1.56), (-6.82, 1.56), zf, UPH, [(3.4, 1.0), (10.3, 1.05)], (f, k))
        room_door(B, W, 3.4, 1.0, True, 7); room_door(B, W, 10.3, 1.05, False, 6, 1)
        pwall(B, (-1.55, -5.32), (-1.55, -.12), zf, UPH, [], (f, f)); pwall(B, (5.24, -5.32), (5.24, -.12), zf, UPH, [], (k, f)); pwall(B, (0, 1.62), (0, 5.32), zf, UPH, [], (f, f))
    add_to(root, "hotel_room_stairs", _); reg(root)

if want("gunsmith"):
    root = building(dict(name="gunsmith", room="gunsmith", W=8.4, D=8.6, storeys=1, false_front=5.9, paint="slate", trim="light", porch=2.3, doors=[("glazed", .24, 1.3)], front_windows=[[.68]], win_w=2.7, panes=(4, 2),
        side_windows={"left": [(0, .3, .85)], "right": [(0, .5, .85)]}, back_door=False, roof="iron", lit=.8, seed=21))

    def _(B):
        # The show window: a stepped shelf inside the glass, and a rifle hung out over the porch for a sign.
        for z, d in ((.62, .5), (.8, .26)): B.box((1.51, -4.3 + .2 + d / 2, z + .32), (2.7, d, .03), M_WAL)
        B.box((1.51, -4.3 + .7, .32 + .31), (2.7, .03, .62), M_BOARDS, grain=2)
    add_to(root, "gunsmith_room_window", _)

    def _(B):
        z, y = 3.35, -7.05; rx = Matrix.Rotation(math.pi / 2, 3, "Y")
        for x in (-.95, .75): tube(B, [(x, y, z + .18), (x, y, z + .42)], .008, M_IRON, 6)
        B.box((-1.0, y, z - .02), (.62, .07, .2), M_TRIM_DARK, rot=Matrix.Rotation(.12, 3, "Y")); B.box((-.55, y, z + .05), (.36, .08, .15), M_IRON); B.box((-.1, y, z + .06), (.62, .075, .09), M_TRIM_DARK)
        tube(B, [(-.4, y, z + .1), (1.45, y, z + .1)], .03, M_IRON, 12); tube(B, [(-.4, y, z + .03), (1.25, y, z + .03)], .022, M_IRON, 12); tube(B, [(-.62, y, z - .02), (-.6, y, z - .15), (-.42, y, z - .16), (-.4, y, z - .02)], .012, M_IRON, 8)
    add_to(root, "gunsmith_trade_sign", _); reg(root)

if want("depot"):
    # 7 m through, 15 m long. Right side (+X): platform. Left side (-X): toward the town.
    root = building(dict(name="depot", room="depot", W=7.0, D=15.0, storeys=1, false_front=None, pitch=.46, paint="depot", trim="light", porch=0.0, doors=[], front_windows=[[.5]], win_w=1.3, back_door=False,
        side_doors={"right": [("panel", .36, 1.6)], "left": [("panel", .64, 1.4)]}, side_windows={"right": [(0, .16, 1.0), (0, .56, 1.0), (0, .75, 1.0), (0, .9, 1.0)], "left": [(0, .12, 1.0), (0, .3, 1.0), (0, .47, 1.0), (0, .88, 1.0)]}, roof="wood", stovepipe=True, lit=.8, seed=22))

    def _(B):
        # Office partition with its ticket window: waiting room y < 2.4, office behind.
        W = pwall(B, (3.32, 2.4), (-3.32, 2.4), FL, 3.1, [(5.75, .95)], (M_PLASTER, M_PLASTER)); room_door(B, W, 5.75, .95, False, None, 1)
    add_to(root, "depot_room_wall", _)

    def _(B):
        # Platform deck 4.4 m deep, its canopy on braced posts, the steps and the edge timbers.
        L = 19.0; x0, x1 = 3.5, 7.9; z = .32
        n = int(L / .19)
        for k in range(n): B.box(((x0 + x1) / 2, -L / 2 + L * (k + .5) / n, z - .02), (x1 - x0, L / n - .008, .045), M_DECK, uv_off=(R.random() * 3, BOARD_BANDS[k % 4]))
        B.box((x1 - .06, 0, z / 2 - .03), (.14, L, z - .02), M_TRIM_DARK); B.box((x1 - .16, 0, z + .006), (.3, L, .012), PAINTS["bone"], grain=1)
        for y in (-L / 2 + .05, L / 2 - .05): B.box(((x0 + x1) / 2, y, z / 2 - .03), (x1 - x0, .12, z - .02), M_TRIM_DARK)
        roof_plane(B, (x1 - .4, 8.3, 3.05), (x1 - .4, -8.3, 3.05), (x0 - .1, -8.3, 3.78), (x0 - .1, 8.3, 3.78), M_ROOF_WOOD, .07)
        for k in range(6):
            y = -7.6 + k * 3.04
            B.box((x1 - 1.1, y, 1.68), (.16, .16, 2.75), M_TRIM_LIGHT); B.box((x1 - 1.1, y, .5), (.24, .24, .36), M_TRIM_LIGHT); B.box(((x0 + x1) / 2 - .35, y, 3.26), (x1 - x0 - .5, .1, .16), M_TRIM_DARK, rot=Matrix.Rotation(.166, 3, "Y"))
            for s in (-1, 1): B.box((x1 - 1.1, y + s * .32, 2.72), (.08, .08, .82), M_TRIM_LIGHT, rot=Matrix.Rotation(s * -.8, 3, "X"))
            B.box((x1 - 1.42, y, 2.74), (.08, .08, .8), M_TRIM_LIGHT, rot=Matrix.Rotation(-.8, 3, "Y"))
        B.box((x1 - 1.1, 0, 3.08), (.14, 16.4, .16), M_TRIM_DARK)
        for k in range(82): y = -8.2 + k * .2; B.box((x1 - .4, y + .1, 2.93), (.02, .17, .2), M_TRIM_LIGHT, grain=2); B.box((x1 - .4, y + .1, 2.80), (.02, .1, .1), M_TRIM_LIGHT, rot=Matrix.Rotation(math.pi / 4, 3, "X"))
        # Plank ramps: one up to the town door, one at each end of the platform for the freight barrows.
        for k in range(9): B.box((-3.56 - .16 * k, -2.1, .335 - .036 * k), (.155, 2.0, .04), M_DECK, rot=Matrix.Rotation(-.22, 3, "Y"), uv_off=(k * .3, k * .2))
        for s in (-1, 1):
            B.box((-4.15, -2.1 + s * .93, .14), (1.25, .08, .26), M_TRIM_DARK, rot=Matrix.Rotation(-.22, 3, "Y"))
            for k in range(9): B.box((5.9, s * (9.56 + .16 * k), .305 - .036 * k), (2.0, .155, .04), M_DECK, rot=Matrix.Rotation(s * -.22, 3, "X"), uv_off=(k * .3, k * .2))
    add_to(root, "depot_platform", _); reg(root)


# ---------------------------------------------------------------- furniture
def slab(B, c, s, mat, r=.03, seed=0, soft=.0):
    """A stuffed cushion: a box with rounded, slightly sunk faces."""
    c = Vector(c); hx, hy, hz = (v / 2 for v in s); n, m = 14, 10
    def p(u, v):
        a, e = u * math.tau, (v - .5) * math.pi; sg = lambda t, k: math.copysign(abs(t) ** k, t)
        q = Vector((sg(math.cos(a), .28) * sg(math.cos(e), .3) * hx, sg(math.sin(a), .28) * sg(math.cos(e), .3) * hy, sg(math.sin(e), .45) * hz)); return c + q * (1 + soft * noise.noise(q * 5 + Vector((seed, 0, 0))))
    grid(B, p, 28, 10, mat, (max(s) * 2, 1), wrap=False)


def rifle(B, at, rot, wood=None, L=1.05):
    """Lever rifle, muzzle toward local +X, origin at the receiver."""
    wood = wood or M_OAK; at = Vector(at); q = lambda x, y, z: at + rot @ Vector((x, y, z)); bx = lambda c, s, m, a=0: B.box(q(*c), s, m, rot=rot @ Matrix.Rotation(a, 3, "Y"))
    bx((-.31, 0, -.045), (.27, .036, .105), wood, .10); bx((-.15, 0, -.012), (.12, .032, .055), wood, .16); bx((-.445, 0, -.058), (.012, .038, .115), M_BRASS, .10); bx((0, 0, 0), (.2, .036, .07), M_STEEL); bx((.21, 0, -.004), (.23, .038, .046), wood)
    tube(B, [q(.1, 0, .018), q(L - .3, 0, .018)], .0095, M_STEEL, 10); tube(B, [q(.1, 0, -.008), q(L - .42, 0, -.008)], .008, M_STEEL, 8); tube(B, [q(-.02, 0, -.035), q(-.02, 0, -.085), q(-.12, 0, -.095), q(-.13, 0, -.05)], .005, M_STEEL, 6)
    bx((L - .32, 0, .034), (.012, .004, .014), M_BRASS); bx((-.09, 0, .045), (.02, .01, .03), M_STEEL, -.5)


def pistol(B, at, rot, grip=None, L=.14):
    """Single-action revolver on its side for shelves and walls, muzzle toward local +X."""
    at = Vector(at); q = lambda x, y, z: at + rot @ Vector((x, y, z)); bx = lambda c, s, m, a=0: B.box(q(*c), s, m, rot=rot @ Matrix.Rotation(a, 3, "Y"))
    tube(B, [q(.03, 0, .012), q(.03 + L, 0, .012)], .0075, M_STEEL, 10); tube(B, [q(.03, 0, -.004), q(.03 + L * .8, 0, -.004)], .0045, M_STEEL, 8)
    lathe(B, [(0, -.021), (.0195, -.021), (.0205, 0), (.0195, .021), (0, .021)], q(.005, 0, .004), M_STEEL, 12, rot @ Matrix.Rotation(math.pi / 2, 3, "Y"))
    bx((.005, 0, .028), (.06, .012, .008), M_STEEL); bx((-.03, 0, .006), (.022, .016, .046), M_STEEL); bx((-.058, 0, -.036), (.034, .026, .085), grip or M_IVORY, .42); bx((-.042, 0, .034), (.008, .008, .022), M_STEEL, -.6)
    tube(B, [q(-.012, 0, -.018), q(-.004, 0, -.042), q(-.028, 0, -.045), q(-.036, 0, -.025)], .003, M_BRASS, 6)


FLAT = Matrix.Rotation(math.pi / 2, 3, "X")


@piece("gun_wall")
def _(B):
    # 3.4 m of pegboard: six long guns level on brass hooks, a row of revolvers, drawers below.
    B.box((0, .02, 1.75), (3.4, .03, 1.7), M_WAL, grain=0)
    for x in (-1.7, 1.7): B.box((x, 0, 1.75), (.08, .08, 1.78), M_OAK)
    for z in (.9, 2.62): B.box((0, 0, z), (3.5, .1, .09), M_OAK)
    for r in range(3):
        for s in (-1, 1):
            z = 2.38 - r * .33; x = s * .82 - .12; rifle(B, (x, -.055, z), Matrix.Identity(3), [M_OAK, M_WAL, M_PINE][(r + s) % 3], 1.05 + .08 * r)
            for h in (-.28, .3): tube(B, [(x + h, .01, z - .055), (x + h, -.085, z - .055), (x + h, -.09, z - .02)], .005, M_BRASS, 6)
    for k in range(7):
        x = -1.38 + k * .46; pistol(B, (x, -.03, 1.27 + .02 * (k % 2)), Matrix.Identity(3), [M_IVORY, M_WAL, M_OAK][k % 3], [.19, .12, .14, .09][k % 4]); tube(B, [(x + .01, .01, 1.3), (x + .01, -.05, 1.3)], .004, M_BRASS, 6)
    B.box((0, -.17, .42), (3.4, .42, .84), M_WAL); B.box((0, -.18, .86), (3.5, .5, .05), M_OAK)
    for i in range(8):
        for j in range(3):
            x, z = -1.49 + i * .4257, .15 + j * .26; B.box((x, -.385, z), (.39, .02, .23), M_OAK); lathe(B, [(.012, 0), (.014, .012), (.02, .02), (0, .028)], (x, -.395, z), M_BRASS, 10, FLAT); B.box((x, -.397, z + .06), (.12, .004, .035), M_PAPERY)
    for k in range(9): B.box((-1.5 + k * .33, -.2 + .05 * (k % 3), .935), (.12, .075, .1), [M_LABELS[0], M_LABELS[1], M_PAPERY][k % 3]); B.box((-1.5 + k * .33, -.24 + .05 * (k % 3), .935), (.09, .005, .04), M_INK)


@piece("gun_counter")
def _(B):
    # Glass-topped case, 3 m, revolvers on felt inside.
    L = 3.0
    B.box((0, .2, .36), (L, .6, .72), M_WAL); panel_front(B, -L / 2, L / 2, -.12, .05, .72, 5, M_OAK); B.box((0, .2, .735), (L - .06, .56, .02), M_FELT)
    for x in (-L / 2 + .025, 0, L / 2 - .025):
        for y in (-.085, .485): B.box((x, y, .86), (.04, .04, .26), M_OAK)
    for y in (-.09, .49): B.box((0, y, .985), (L, .05, .035), M_OAK); B.box((0, y, .745), (L, .05, .035), M_OAK)
    for x in (-L / 2 + .02, L / 2 - .02): B.box((x, .2, .985), (.05, .6, .035), M_OAK)
    B.box((0, .2, .985), (L - .08, .54, .008), M_GLASSC); B.box((0, -.1, .86), (L - .08, .006, .22), M_GLASSC)
    for k in range(8): pistol(B, (-1.25 + k * .35, .2 + .1 * (-1) ** k, .765), Matrix.Rotation(.5 + .2 * (k % 3), 3, "Z") @ FLAT, [M_IVORY, M_WAL, M_OAK][k % 3], [.14, .19, .1][k % 3])
    # On the glass: a till, cartridges stood in a block, the ledger.
    B.box((1.1, .3, 1.09), (.42, .34, .18), M_BRASS); B.box((1.1, .36, 1.27), (.38, .16, .2), M_BRASS); B.box((1.1, .275, 1.3), (.28, .01, .09), M_IVORY)
    for i in range(12):
        x, y = 1.1 - .16 + (i % 6) * .064, .16 + (i // 6) * .05; tube(B, [(x, y, 1.16), (x, y - .03, 1.2)], .004, M_NICKEL, 6); lathe(B, [(0, 0), (.014, 0), (.014, .006), (0, .007)], (x, y - .03, 1.2), M_IVORY, 10)
    B.box((-.35, .2, 1.015), (.32, .1, .045), M_PINE)
    for i in range(12): lathe(B, [(.0057, 0), (.0057, .02), (.005, .026), (.003, .034), (0, .037)], (-.49 + (i % 6) * .056, .18 + (i // 6) * .04, 1.035), M_BRASS, 8)


@piece("smith_bench")
def _(B):
    # Wren's bench: maple top on heavy legs, vise at the left, tool rail behind. Clear felt mat in the middle.
    L, D = 2.3, .8
    B.box((0, 0, .87), (L, D, .08), M_OAK); B.box((0, -D / 2 + .02, .79), (L - .1, .04, .1), M_WAL)
    for x in (-L / 2 + .1, L / 2 - .1):
        for y in (-.3, .3): B.box((x, y, .42), (.1, .1, .83), M_WAL)
        B.box((x, 0, .2), (.06, .6, .1), M_WAL)
    B.box((0, .1, .2), (L - .2, .5, .03), M_PINE); B.box((.0, 0, .914), (.72, .46, .008), M_FELT)
    B.box((0, D / 2 - .02, 1.28), (L, .03, .75), M_BOARDS, grain=0); B.box((0, D / 2 - .08, 1.05), (L, .1, .025), M_OAK)
    for k in range(13):      # files, drivers, punches in the rail; a hammer or two
        x = -L / 2 + .14 + k * .155; h = .16 + .1 * R.random()
        lathe(B, [(.009, 0), (.014, .02), (.012, .07), (.006, .085), (.004, .09), (.004, h), (0, h + .004)], (x, D / 2 - .08, 1.06), [M_OAK, M_PINE, M_REDL][k % 3], 8)
    for (x, r) in ((-.62, .2), (.2, -.15), (.75, .1)):
        rot = Matrix.Rotation(r, 3, "Y"); at = Vector((x, D / 2 - .045, 1.45)); B.box(at, (.022, .018, .26), M_PINE, rot=rot); B.box(at + rot @ Vector((0, -.005, .13)), (.1, .026, .028), M_IRON, rot=rot)
    # Vise.
    B.box((-.88, -.22, .97), (.16, .2, .12), M_RUST); B.box((-.88, -.3, 1.05), (.17, .05, .09), M_IRON); B.box((-.88, -.38, 1.05), (.17, .05, .09), M_IRON); tube(B, [(-.88, -.2, .97), (-.88, -.52, .97)], .018, M_NICKEL, 10); tube(B, [(-.98, -.5, .97), (-.78, -.5, .97)], .008, M_NICKEL, 8)
    # Oil lamp with a tin reflector, parts tray, oil can, brushes, a magnifier on a stalk.
    lathe(B, [(0, 0), (.07, 0), (.075, .02), (.03, .05), (.055, .09), (.058, .13), (.03, .16), (.032, .18)], (.62, .2, .91), M_BRASS, 18); lathe(B, [(.022, 0), (.04, .05), (.026, .13), (.021, .2)], (.62, .2, 1.09), M_FLAMEGLASS, 16)
    B.box((.72, -.2, .925), (.34, .22, .012), M_TIN)
    for k in range(11): lathe(B, [(0, 0), (.007 + .004 * R.random(), 0), (.006, .008 + .01 * R.random()), (0, .012)], (.6 + .24 * R.random(), -.28 + .16 * R.random(), .932), R.choice([M_STEEL, M_BRASS, M_NICKEL]), 8)
    lathe(B, [(0, 0), (.035, 0), (.035, .04), (.006, .075), (.004, .17), (0, .172)], (-.52, .16, .91), M_BRASS, 14)
    tube(B, [(.42, .22, .91), (.42, .2, 1.18), (.3, .08, 1.26)], .006, M_BRASS, 8); lathe(B, [(.05, -.004), (.056, 0), (.05, .004)], (.26, .04, 1.26), M_BRASS, 20, Matrix.Rotation(.7, 3, "X")); lathe(B, [(0, .001), (.05, 0)], (.26, .04, 1.26), M_GLASSC, 20, Matrix.Rotation(.7, 3, "X"))


@piece("treadle_lathe")
def _(B):
    for x in (-.55, .55):
        for y in (-.18, .18): tube(B, [(x, y * 1.4, 0), (x, y, .45), (x, y * .6, .9)], .025, M_IRON, 8)
        B.box((x, 0, .9), (.1, .3, .05), M_IRON)
    B.box((0, 0, .95), (1.4, .18, .07), M_RUST); B.box((-.5, 0, 1.08), (.2, .16, .22), M_RUST); B.box((.48, 0, 1.06), (.13, .12, .18), M_RUST)
    rx = Matrix.Rotation(math.pi / 2, 3, "Y"); lathe(B, [(0, 0), (.05, 0), (.055, .03), (.02, .05), (.012, .12)], (-.4, 0, 1.12), M_NICKEL, 14, rx); tube(B, [(-.3, 0, 1.12), (.42, 0, 1.12)], .014, M_STEEL, 10); lathe(B, [(.012, 0), (.02, .06), (.055, .07), (.055, .09), (0, .1)], (.55, 0, 1.12), M_NICKEL, 14, rx); B.box((.05, -.06, 1.03), (.12, .16, .08), M_IRON)
    for i in range(24):
        a, b = math.tau * i / 24, math.tau * (i + 1) / 24; m = (a + b) / 2; B.box((-.62, math.cos(m) * .3, .48 + math.sin(m) * .3), (.05, .036, .083), M_IRON, rot=Matrix.Rotation(m, 3, "X"))
    for i in range(6): a = math.tau * i / 6; tube(B, [(-.62, 0, .48), (-.62, math.cos(a) * .29, .48 + math.sin(a) * .29)], .011, M_IRON, 6)
    B.box((0, -.1, .08), (.9, .28, .025), M_PINE, rot=Matrix.Rotation(.12, 3, "X")); lathe(B, [(.07, 0), (.07, .02)], (-.63, 0, 1.12), M_IRON, 14, rx); tube(B, [(-.62, .06, 1.12), (-.62, .29, .5)], .005, M_LEATHER2, 5); tube(B, [(-.62, -.06, 1.12), (-.62, -.29, .5)], .005, M_LEATHER2, 5)
    for k in range(26): a = k * 1.9; r = .1 + .25 * R.random(); tube(B, [(math.cos(a) * r, math.sin(a) * r - .1, .004), (math.cos(a + .4) * r, math.sin(a + .4) * r - .1, .018), (math.cos(a + .8) * r * .9, math.sin(a + .8) * r - .1, .004)], .002, M_NICKEL, 4)


def key_and_sounder(B, x, y, z):
    B.box((x, y, z + .009), (.16, .09, .018), M_WAL); B.box((x, y, z + .035), (.13, .012, .012), M_BRASS); lathe(B, [(.005, 0), (.02, .012), (.02, .018), (0, .022)], (x - .06, y, z + .038), M_INK, 12); lathe(B, [(.012, 0), (.012, .025)], (x + .015, y, z + .018), M_BRASS, 10); lathe(B, [(.008, 0), (.008, .035), (0, .036)], (x + .055, y, z + .018), M_BRASS, 8)
    B.box((x + .24, y + .02, z + .009), (.18, .11, .018), M_WAL)
    for s in (-1, 1): lathe(B, [(0, 0), (.022, 0), (.022, .05), (0, .051)], (x + .24 + s * .028, y + .02, z + .018), M_REDL, 14)
    B.box((x + .24, y + .02, z + .083), (.15, .014, .01), M_BRASS); B.box((x + .17, y + .02, z + .05), (.012, .03, .07), M_BRASS)


@piece("telegraph_desk")
def _(B):
    B.box((0, 0, .76), (1.5, .72, .045), M_OAK)
    for x in (-.68, .68):
        for y in (-.3, .3): leg(B, x, y, .74, M_OAK, .035)
    B.box((0, -.02, .69), (1.36, .6, .09), M_OAK); B.box((0, .3, 1.12), (1.5, .24, .03), M_OAK); B.box((0, .41, 1.0), (1.5, .02, .48), M_OAK, grain=0)
    for i in range(7): B.box((-.75 + i * .25, .3, .95), (.015, .23, .33), M_OAK)
    for i in range(6):
        for k in range(R.randint(1, 5)): B.box((-.625 + i * .25, .27, .79 + k * .006), (.2, .19, .003), M_PAPERY, rot=Matrix.Rotation(R.uniform(-.08, .08), 3, "Z"))
    key_and_sounder(B, -.18, -.12, .783); B.box((.42, -.14, .785), (.22, .3, .004), M_PAPERY, rot=Matrix.Rotation(-.15, 3, "Z"))
    for k in range(6): B.box((.42, -.03 - k * .035, .789), (.15 - .02 * (k % 3), .003, .001), M_INK, rot=Matrix.Rotation(-.15, 3, "Z"))
    for k in range(3): lathe(B, [(0, 0), (.055, 0), (.055, .12), (.05, .13), (0, .13)], (.3 + k * .15, .3, 1.135), M_BOTTLES[3], 14); lathe(B, [(.02, .13), (.02, .15), (0, .151)], (.3 + k * .15, .3, 1.135), M_NICKEL, 10)
    tube(B, [(-.3, -.08, .79), (-.45, .2, .79), (-.5, .4, .85), (-.5, .42, 2.4)], .004, M_INK, 5); tube(B, [(.06, -.06, .79), (.25, .15, .8), (.3, .28, 1.14)], .004, M_REDL, 5)
    lathe(B, [(0, 0), (.07, 0), (.075, .02), (.03, .05), (.055, .09), (.058, .13), (.03, .16), (.032, .18)], (-.52, .3, 1.135), M_BRASS, 18); lathe(B, [(.022, 0), (.04, .05), (.026, .13), (.021, .2)], (-.52, .3, 1.315), M_FLAMEGLASS, 16)


@piece("wall_clock")
def _(B):
    lathe(B, [(0, .06), (.15, .06), (.15, .07), (.19, .075), (.2, .05), (.2, 0)], (0, 0, 0), M_WAL, 32, FLAT); lathe(B, [(0, .072), (.148, .071)], (0, 0, 0), M_IVORY, 32, FLAT)
    for k in range(12): a = math.tau * k / 12; B.box((math.sin(a) * .125, -.0735, math.cos(a) * .125), (.006, .002, .024 if k % 3 else .034), M_INK, rot=Matrix.Rotation(a, 3, "Y"))
    for a, l in ((-1.15, .08), (.62, .115)): B.box((math.sin(a) * l / 2, -.076, math.cos(a) * l / 2), (.007, .002, l), M_INK, rot=Matrix.Rotation(a, 3, "Y"))
    B.box((0, -.03, -.34), (.2, .07, .36), M_WAL); B.box((0, -.067, -.34), (.13, .006, .26), M_GLASSC); lathe(B, [(0, 0), (.035, .002), (.035, .008), (0, .01)], (.02, -.06, -.4), M_BRASS, 16, FLAT); tube(B, [(.0, -.055, -.2), (.02, -.055, -.38)], .003, M_BRASS, 5); B.box((0, -.03, -.55), (.12, .06, .06), M_OAK)


@piece("reception")
def _(B):
    # Hotel desk, 3.2 m with a return, a register on a slope, a bell, a brass lamp.
    L = 3.2
    B.box((0, .25, .52), (L, .5, 1.02), M_WAL); panel_front(B, -L / 2, L / 2, -.03, .1, 1.0, 5, M_OAK); B.box((0, -.05, .05), (L + .05, .1, .1), M_WAL)
    for z, w, t in ((1.04, .66, .03), (1.075, .74, .04)): B.box((0, .22, z), (L + .14, w, t), M_OAK, uv_off=(z, z))
    for i in range(6): lathe(B, [(.045, .1), (.05, .18), (.03, .24), (.044, .6), (.03, .84), (.055, .92), (.055, 1.0)], (-L / 2 + L * i / 5, -.08, 0), M_WAL, 12)
    B.box((-.3, .12, 1.12), (.66, .44, .05), M_OAK, rot=Matrix.Rotation(.18, 3, "X"))
    for s in (-1, 1): B.box((-.3 + s * .15, .11, 1.155), (.29, .38, .02), M_PAPERY, rot=Matrix.Rotation(.18, 3, "X"))
    B.box((-.3, .11, 1.148), (.63, .4, .012), M_REDL, rot=Matrix.Rotation(.18, 3, "X"))
    for s in (-1, 1):
        for k in range(8): B.box((-.3 + s * .15, .25 - k * .04, 1.1925 - k * .0073), (.2 - .05 * R.random(), .003, .001), M_INK, rot=Matrix.Rotation(.18, 3, "X"))
    lathe(B, [(0, 0), (.055, 0), (.055, .012), (.012, .018), (.012, .03), (.045, .034), (.038, .058), (.015, .068), (.006, .07), (.007, .08), (0, .083)], (.35, .02, 1.095), M_BRASS, 20)
    lathe(B, [(0, 0), (.08, 0), (.085, .02), (.025, .05), (.02, .16), (.06, .2), (.065, .25), (.03, .28), (.032, .3)], (1.15, .25, 1.095), M_BRASS, 20); lathe(B, [(.022, 0), (.04, .05), (.026, .13), (.021, .22)], (1.15, .25, 1.395), M_FLAMEGLASS, 16); lathe(B, [(.03, .18), (.08, .16), (.15, .06), (.155, .05)], (1.15, .25, 1.395), M_BOTTLES[1], 20)
    lathe(B, [(0, 0), (.03, 0), (.035, .02), (.02, .045), (.014, .05)], (.12, .2, 1.095), M_BOTTLES[3], 12); tube(B, [(.12, .2, 1.13), (.17, .23, 1.31)], .003, M_IVORY, 6)


@piece("key_rack")
def _(B):
    B.box((0, 0, 1.65), (1.9, .03, 1.2), M_WAL, grain=0)
    for z in (1.05, 2.25): B.box((0, -.07, z), (2.0, .18, .05), M_OAK)
    for i in range(6): B.box((-.95 + i * .38, -.07, 1.65), (.025, .15, 1.2), M_OAK)
    for j in range(1, 4): B.box((0, -.07, 1.05 + j * .3), (1.9, .15, .02), M_OAK)
    for i in range(5):
        for j in range(4):
            x, z = -.76 + i * .38, 1.2 + j * .3; tube(B, [(x, -.01, z + .08), (x, -.13, z + .08)], .004, M_BRASS, 6)
            if (i * 3 + j) % 4: tube(B, [(x, -.12, z + .08), (x, -.125, z - .02)], .004, M_IRON, 6); lathe(B, [(0, 0), (.022, .001), (.022, .006), (0, .007)], (x, -.125, z - .045), M_BRASS, 12, FLAT)
            if (i + j * 2) % 3 == 0: B.box((x + .05, -.06, z - .05), (.16, .005, .1), M_PAPERY, rot=Matrix.Rotation(.25, 3, "Y"))


@piece("settee")
def _(B):
    for x in (-.8, .8):
        for y in (-.28, .26): leg(B, x, y, .26, M_WAL, .03)
    B.box((0, 0, .29), (1.75, .66, .07), M_WAL)
    for x in (-.42, .42): slab(B, (x, -.04, .41), (.84, .62, .2), M_REDL, seed=x)
    for x in (-.55, 0, .55): slab(B, (x, .29, .73), (.57, .15, .52), M_REDL, seed=x + 3)
    for t in range(16):
        u = (t - 7.5) / 7.5; v = (t - 6.5) / 7.5
        if t < 15: B.box((u * .86 + .057, .31, 1.0 + .1 * math.cos((u + v) / 2 * math.pi / 2)), (.122, .07, .06), M_WAL, rot=Matrix.Rotation(.2 * math.sin((u + v) / 2 * math.pi / 2), 3, "Y"))
    for s in (-1, 1):
        slab(B, (s * .86, -.02, .6), (.13, .6, .2), M_REDL, seed=s); lathe(B, [(.03, 0), (.04, .1), (.025, .16), (.05, .26), (.03, .3)], (s * .86, -.31, .32), M_WAL, 12); lathe(B, [(0, 0), (.055, .01), (.055, .05), (0, .06)], (s * .86, -.32, .64), M_WAL, 14, FLAT)


@piece("armchair")
def _(B):
    for x in (-.3, .3):
        for y in (-.27, .27): leg(B, x, y, .24, M_WAL, .028)
    B.box((0, 0, .27), (.72, .64, .07), M_WAL); slab(B, (0, -.05, .4), (.6, .6, .22), M_REDL); slab(B, (0, .27, .78), (.66, .16, .78), M_REDL, seed=4)
    for s in (-1, 1): slab(B, (s * .34, -.02, .58), (.13, .58, .22), M_REDL, seed=s); B.box((s * .34, -.32, .44), (.07, .05, .34), M_WAL); slab(B, (s * .3, .16, .98), (.1, .26, .4), M_REDL, seed=s + 7)


@piece("hotel_bed")
def _(B):
    # Brass bedstead, head at +Y.
    W, L = 1.35, 2.0
    for y, h in ((L / 2, 1.35), (-L / 2, .85)):
        for x in (-W / 2, W / 2): tube(B, [(x, y, 0), (x, y, h)], .022, M_BRASS, 12); lathe(B, [(.02, 0), (.04, .02), (.042, .05), (.02, .08), (0, .085)], (x, y, h), M_BRASS, 14)
        for z in (.42, h - .06): tube(B, [(-W / 2, y, z), (W / 2, y, z)], .015, M_BRASS, 10)
        for k in range(7): x = -W / 2 + W * (k + 1) / 8; tube(B, [(x, y, .42), (x, y, h - .06)], .009, M_BRASS, 8)
    for x in (-W / 2, W / 2): B.box((x, 0, .4), (.04, L, .09), M_IRON)
    slab(B, (0, 0, .5), (W + .02, L - .04, .26), M_LINENW, seed=2)
    def q(u, v):
        x = (u - .5) * (W + .30); y = -L / 2 + .03 + v * 1.36; over = max(0, abs(x) - W / 2 - .01); z = .645 + .02 * noise.noise(Vector((x * 4, y * 4, 1))) + .012 * abs(math.sin(x * 9)) * abs(math.sin(y * 9)) - over * 2.0; return Vector((x - math.copysign(over * .75, x), y, z))
    nx, ny = 11, 9
    for i in range(nx):
        for j in range(ny):
            m = M_QUILT[(i * 2 + j * 3 + (i * j) % 3) % 4]
            for a in range(3):
                for b in range(3): P = [q((i + (a + s) / 3) / nx, (j + (b + t) / 3) / ny) for s, t in ((0, 0), (1, 0), (1, 1), (0, 1))]; B.quad(P, [(p.x, p.y) for p in P], m).smooth = True
    for s in (-1, 1): slab(B, (s * .33, L / 2 - .27, .7), (.6, .4, .16), M_LINENW, seed=s + 5, soft=.1)


@piece("washstand")
def _(B):
    B.box((0, 0, .42), (.8, .42, .62), M_OAK); B.box((0, 0, .75), (.88, .48, .035), M_TOMB)
    for s in (-1, 1):
        B.box((s * .195, -.215, .35), (.35, .02, .42), M_WAL, grain=2); lathe(B, [(.012, 0), (.02, .015), (0, .025)], (s * .05, -.225, .4), M_BRASS, 10, FLAT)
        for y in (-.17, .17): B.box((s * .37, y, .06), (.06, .06, .12), M_WAL)
    B.box((0, -.215, .645), (.74, .02, .12), M_WAL); lathe(B, [(.012, 0), (.02, .015), (0, .025)], (0, -.225, .645), M_BRASS, 10, FLAT)
    lathe(B, [(0, 0), (.08, 0), (.09, .02), (.19, .1), (.2, .115), (.18, .105), (.08, .03), (0, .025)], (-.12, -.02, .768), M_CHINA, 26); lathe(B, [(0, 0), (.06, 0), (.095, .07), (.09, .14), (.045, .2), (.06, .25), (.05, .25), (.035, .2), (0, .19)], (.24, .04, .768), M_CHINA, 20); tube(B, [(.3, .04, .99), (.37, .04, .95), (.33, .04, .84)], .009, M_CHINA, 8)
    for x in (-.3, .3): tube(B, [(x, .2, .76), (x, .2, 1.5)], .014, M_WAL, 8)
    B.box((0, .2, 1.28), (.54, .03, .66), M_WAL); B.box((0, .183, 1.28), (.45, .006, .57), M_MIRROR); tube(B, [(-.44, -.1, .62), (-.52, -.1, .62), (-.52, .12, .62), (-.44, .12, .62)], .008, M_BRASS, 6); B.box((-.52, .01, .48), (.012, .2, .3), M_LINENW)


@piece("wardrobe")
def _(B):
    B.box((0, 0, 1.05), (1.2, .55, 1.9), M_WAL, grain=2); B.box((0, -.01, 2.05), (1.32, .64, .1), M_OAK); B.box((0, -.01, .07), (1.28, .62, .14), M_OAK); B.box((0, -.01, 2.13), (1.2, .5, .06), M_WAL)
    for s in (-1, 1): B.box((s * .29, -.285, 1.12), (.55, .02, 1.7), M_OAK, grain=2); B.box((s * .29, -.3, 1.4), (.4, .015, .95), M_WAL, grain=2); B.box((s * .29, -.3, .58), (.4, .015, .4), M_WAL, grain=2); lathe(B, [(.014, 0), (.02, .02), (0, .03)], (s * .05, -.3, 1.1), M_BRASS, 10, FLAT)


@piece("rug")
def _(B):
    n = 24
    f = lambda u, v: Vector(((u - .5) * 3.0, (v - .5) * 2.0, .012 + .004 * noise.noise(Vector((u * 9, v * 6, 2)))))
    grid(B, f, n, 14, M_RUG, (1, 1))
    for s in (-1, 1):
        for k in range(66): y = -.98 + k * .03; B.box((s * 1.53, y, .008), (.07, .007, .004), M_LINENW, rot=Matrix.Rotation(R.uniform(-.25, .25), 3, "Z"))


@piece("fireplace")
def _(B):
    # Brick chimney breast against the wall (+Y behind); the fire goes at (0, .05, .2).
    for s in (-1, 1): B.box((s * .68, .22, .62), (.42, .5, 1.24), M_BRICK, grain=0)
    B.box((0, .22, 1.12), (.96, .5, .28), M_BRICK); B.box((0, .27, 2.2), (1.3, .4, 1.9), M_BRICK); B.box((0, .42, .5), (.96, .08, 1.0), M_SOOT); B.box((0, .02, .03), (2.0, .95, .06), M_TOMB)
    B.box((0, .1, 1.32), (1.95, .62, .07), M_WAL); B.box((0, .08, 1.26), (1.85, .55, .05), M_OAK)
    for s in (-1, 1): B.box((s * .8, -.07, .64), (.17, .06, 1.2), M_WAL, grain=2); B.box((s * .8, -.13, 1.17), (.14, .1, .14), M_WAL)
    for s in (-1, 1): tube(B, [(s * .26, -.06, .06), (s * .26, -.06, .34)], .014, M_IRON, 8); tube(B, [(s * .26, -.06, .16), (s * .26, .3, .16)], .012, M_IRON, 8); lathe(B, [(0, 0), (.028, .02), (.02, .05), (0, .06)], (s * .26, -.06, .34), M_BRASS, 12)
    for (y, z, r) in ((.0, .23, .06), (.17, .22, .07), (.08, .34, .05)): lathe(B, [(0, 0), (r, 0), (r * 1.03, .3), (r * .95, .7), (0, .7)], (-.35, y, z), M_SOOT if z < .3 else M_TRIM_DARK, 12, Matrix.Rotation(math.pi / 2, 3, "Y"))
    lathe(B, [(0, 0), (.07, 0), (.075, .015), (.02, .04), (.05, .08), (.06, .16), (.03, .2), (0, .2)], (-.72, .06, 1.355), M_CHINA, 18); B.box((.05, .08, 1.45), (.26, .12, .2), M_WAL); lathe(B, [(0, .001), (.07, 0)], (.05, .015, 1.46), M_IVORY, 20, FLAT)
    for x in (.62, .74): lathe(B, [(0, 0), (.04, 0), (.012, .02), (.01, .14), (.025, .16)], (x, .06, 1.355), M_BRASS, 14)


def frame(B, w, h, pic):
    B.quad([(-w / 2, -.03, -h / 2), (w / 2, -.03, -h / 2), (w / 2, -.03, h / 2), (-w / 2, -.03, h / 2)], [(0, 0), (1, 0), (1, 1), (0, 1)], pic)
    for k, (t, d, m) in enumerate(((.075, .05, M_GOLDL), (.03, .062, M_WAL))):
        o = t / 2 + k * .075
        for s in (-1, 1): B.box((s * (w / 2 + o), -d / 2, 0), (t, d, h + 2 * o + t), m); B.box((0, -d / 2, s * (h / 2 + o)), (w + 2 * o + t, d, t), m)


@piece("painting_a")
def _(B): frame(B, 1.15, .76, M_PICS[0])


if not ONLY or "painting_b" in ONLY:
    piece("painting_b")(lambda B: frame(B, .8, .54, M_PICS[1]))


@piece("elk_head")
def _(B):
    M_FUR = pbr("elk_fur", "rough_linen", (.20, .115, .06), .8) if "elk_fur" not in bpy.data.materials else bpy.data.materials["elk_fur"]
    lathe(B, [(0, 0), (.24, 0), (.26, .02), (.24, .04), (0, .04)], (0, 0, 0), M_WAL, 24, FLAT @ Matrix.Diagonal((1, 1.35, 1)).to_3x3())
    sec = [((0, -.03, -.12), .20, .27), ((0, -.16, -.05), .17, .24), ((0, -.30, .06), .14, .19), ((0, -.42, .16), .125, .15), ((0, -.52, .19), .125, .135), ((0, -.64, .15), .10, .115), ((0, -.76, .085), .072, .085), ((0, -.86, .035), .062, .068), ((0, -.92, .01), .045, .048), ((0, -.94, 0), .002, .002)]
    ang = [.6, .75, .8, .6, .2, -.3, -.5, -.5, -.5, -.5]
    def p(u, v):
        t = v * (len(sec) - 1); i = min(int(t), len(sec) - 2); f = t - i; c = Vector(sec[i][0]).lerp(Vector(sec[i + 1][0]), f); a = sec[i][1] * (1 - f) + sec[i + 1][1] * f; b = sec[i][2] * (1 - f) + sec[i + 1][2] * f; th = u * math.tau; return c + Rm(ang[i] * (1 - f) + ang[i + 1] * f, "X") @ Vector((math.cos(th) * a, 0, math.sin(th) * b))
    grid(B, p, 22, 36, M_FUR, (1.2, 1.6), wrap=False)
    for s in (-1, 1):
        lathe(B, [(0, 0), (.016, .004), (.0, .014)], (s * .112, -.55, .215), M_INK, 12, Rm(s * 1.35, "Y")); lathe(B, [(.012, 0), (.045, .06), (.04, .13), (0, .2)], (s * .10, -.44, .28), M_FUR, 10, Rm(s * 1.15, "Y"))
        main = [Vector((s * .055, -.43, .29)), Vector((s * .2, -.33, .50)), Vector((s * .42, -.24, .72)), Vector((s * .56, -.28, .98)), Vector((s * .55, -.40, 1.22)), Vector((s * .46, -.50, 1.38))]
        for k, (a, b) in enumerate(zip(main[:-1], main[1:])): tube(B, [a, b], .024 - k * .0035, M_BONE, 9)
        for (i, d) in ((0, (s * .05, -.30, .10)), (1, (s * .10, -.30, .12)), (2, (s * .16, -.26, .16)), (3, (s * .2, -.14, .2)), (4, (s * .17, .08, .16))): a = main[i] if i else main[0].lerp(main[1], .25); b = a + Vector(d); c = b + Vector((0, 0, .08)); tube(B, [a, a.lerp(b, .6)], .014, M_BONE, 8); tube(B, [a.lerp(b, .6), b], .01, M_BONE, 8); tube(B, [b, c], .005, M_BONE, 6)


@piece("cash_register")
def _(B):
    B.box((0, 0, .09), (.46, .4, .18), M_BRASS); B.box((0, -.205, .07), (.4, .01, .1), M_WAL); lathe(B, [(.01, 0), (.018, .015), (0, .02)], (0, -.21, .07), M_BRASS, 10, FLAT); B.box((0, .06, .33), (.42, .24, .3), M_BRASS); B.box((0, .06, .52), (.36, .16, .09), M_BRASS); B.box((0, -.024, .53), (.28, .006, .05), M_IVORY)
    for r in range(3):
        for k in range(7): x = -.16 + k * .053; y, z = -.13 - r * .025, .27 - r * .035; tube(B, [(x, y + .07, z), (x, y, z + .02)], .004, M_NICKEL, 6); lathe(B, [(0, 0), (.013, 0), (.013, .005), (0, .006)], (x, y, z + .02), M_IVORY, 10)
    tube(B, [(.23, .06, .32), (.27, .06, .32), (.27, -.06, .4)], .008, M_NICKEL, 8); lathe(B, [(0, 0), (.02, .015), (0, .04)], (.27, -.06, .4), M_WAL, 10)


@piece("ladder")
def _(B):
    for x in (-.24, .24): B.box((x, .35, 1.25), (.05, .035, 2.6), M_PINE, rot=Matrix.Rotation(-.27, 3, "X"))
    for k in range(8): z = .25 + k * .29; tube(B, [(-.24, .02 + z * .275, z), (.24, .02 + z * .275, z)], .015, M_PINE, 8)


@piece("hanging_goods")
def _(B):
    # From the ceiling beam: lanterns, pans, coils of rope, boots by their laces.
    tube(B, [(-1.4, 0, -.1), (1.4, 0, -.1)], .018, M_IRON, 8)
    for k in range(9):
        x = -1.25 + k * .31; d = .16 + .1 * (k * 7 % 3); tube(B, [(x, 0, -.1), (x, 0, -.1 - d)], .004, M_IRON, 5); z = -.1 - d
        if k % 4 == 0: lathe(B, [(0, 0), (.075, 0), (.08, .03), (.05, .05), (.045, .17), (.06, .19), (.03, .25), (0, .26)], (x, 0, z - .27), M_TIN, 14); lathe(B, [(.048, .06), (.056, .11), (.048, .165)], (x, 0, z - .27), M_GLASSC, 14)
        elif k % 4 == 1: lathe(B, [(0, 0), (.1, .002), (.12, .04), (.115, .04), (.095, .008), (0, .006)], (x, 0, z - .16), M_IRON, 18, Matrix.Rotation(math.pi / 2, 3, "Y")); B.box((x, 0, z - .01), (.012, .03, .16), M_IRON)
        elif k % 4 == 2:
            for t in range(3): tube(B, [Vector((x + .012 * t, math.sin(a * math.tau / 14) * .11, z - .13 + math.cos(a * math.tau / 14) * .13)) for a in range(15)], .009, M_ROPE, 6)
        else:
            for s in (-1, 1): slab(B, (x, s * .05, z - .14), (.1, .085, .26), M_LEATHER2, seed=k); slab(B, (x - .06, s * .05, z - .25), (.24, .085, .08), M_LEATHER2, seed=k)


@piece("coffee_pot")
def _(B):
    lathe(B, [(0, 0), (.08, 0), (.085, .01), (.055, .17), (.058, .18), (.02, .2), (.008, .21), (.014, .23), (0, .24)], (0, 0, 0), M_TIN, 18); tube(B, [(.06, 0, .1), (.1, 0, .15), (.115, 0, .19)], .012, M_TIN, 8); tube(B, [(-.06, 0, .16), (-.11, 0, .15), (-.11, 0, .07), (-.075, 0, .05)], .007, M_TIN, 8)


@piece("wait_bench")
def _(B):
    # Depot bench, back to back, slatted, 2.2 m.
    for x in (-1.05, 0, 1.05):
        B.box((x, 0, .24), (.06, .85, .05), M_IRON); tube(B, [(x, -.4, 0), (x, -.42, .42)], .02, M_IRON, 8); tube(B, [(x, .4, 0), (x, .42, .42)], .02, M_IRON, 8)
        for s in (-1, 1): tube(B, [(x, s * .42, .42), (x, s * .44, .64), (x, s * .1, .66)], .014, M_IRON, 8)
        tube(B, [(x, 0, .2), (x, 0, 1.0)], .022, M_IRON, 8)
    for s in (-1, 1):
        for k in range(5): B.box((0, s * (.1 + k * .078), .435 + .004 * k), (2.2, .068, .025), M_OAK, uv_off=(k * .4, k * .3))
        for k in range(4): B.box((0, s * (.075 - k * .012), .58 + k * .115), (2.2, .02, .085), M_OAK, uv_off=(k * .7, k * .3), rot=Matrix.Rotation(s * .1, 3, "X"))


@piece("ticket_window")
def _(B):
    # Set against the waiting-room face of the partition: counter shelf, arched brass grille, sign board.
    B.box((0, -.16, 1.04), (1.5, .36, .05), M_OAK)
    for x in (-.6, .6): B.box((x, -.12, .88), (.06, .24, .26), M_WAL)
    B.box((0, -.02, 1.6), (1.3, .04, 1.05), M_ROOM)
    for x in (-.68, .68): B.box((x, -.04, 1.62), (.12, .1, 1.16), M_WAL)
    B.box((0, -.05, 2.24), (1.56, .13, .12), M_WAL)
    for k in range(13): x = -.6 + k * .1; tube(B, [(x, -.055, 1.24 if abs(x) < .25 else 1.07), (x, -.055, 2.18)], .0065, M_BRASS, 8)
    for z in (1.24, 1.62, 2.0): tube(B, [(-.62, -.055, z), (.62, -.055, z)], .006, M_BRASS, 8)
    for k in range(6): x = -.5 + k * .2; lathe(B, [(.028, -.004), (.034, 0), (.028, .004)], (x, -.057, 1.81), M_BRASS, 14, FLAT)
    for k in range(4): B.box((.42, -.2, 1.07 + k * .003), (.16, .07, .002), M_PAPERY, rot=Matrix.Rotation(R.uniform(-.4, .4), 3, "Z"))


@piece("arrivals_board")
def _(B): frame(B, 1.8, 1.2, M_BOARDC)


@piece("station_sign")
def _(B):
    B.box((0, 0, 0), (2.9, .05, .5), PAINTS["bone"], grain=1)
    for z in (-.27, .27): B.box((0, -.01, z), (3.0, .08, .06), M_TRIM_DARK)
    for x in (-1.47, 1.47): B.box((x, -.01, 0), (.06, .08, .6), M_TRIM_DARK)


@piece("baggage_scale")
def _(B):
    B.box((0, 0, .12), (.6, .8, .08), M_RUST); B.box((0, 0, .04), (.5, .7, .08), M_IRON); B.box((0, .42, .7), (.1, .08, 1.2), M_RUST); tube(B, [(-.28, .42, 1.25), (.3, .42, 1.25)], .012, M_BRASS, 8); lathe(B, [(0, 0), (.04, 0), (.04, .03), (0, .035)], (-.24, .42, 1.12), M_BRASS, 14); tube(B, [(-.24, .42, 1.15), (-.24, .42, 1.25)], .004, M_BRASS, 6)


@piece("baggage")
def _(B):
    # What fourteen people left in a hurry: trunks, a carpet bag, a hatbox, a birdcage.
    B.box((-.35, 0, .24), (.95, .5, .46), M_LEATHER2)
    for x in (-.65, -.05): B.box((x, 0, .245), (.05, .52, .48), M_BRASS)
    B.box((-.35, 0, .36), (.97, .52, .02), M_IRON); B.box((-.35, -.26, .33), (.08, .02, .1), M_BRASS); B.box((.45, .06, .19), (.62, .42, .36), M_WAL)
    for z in (.1, .28): B.box((.45, .06, z), (.64, .44, .035), M_OAK)
    slab(B, (-.3, .0, .63), (.55, .26, .32), M_CLOTHS[0], seed=8, soft=.08); tube(B, [(-.42, 0, .77), (-.4, 0, .87), (-.2, 0, .87), (-.18, 0, .77)], .011, M_LEATHER2, 8); lathe(B, [(0, 0), (.17, 0), (.17, .2), (.178, .2), (.178, .25), (0, .255)], (.45, .06, .37), M_LABELS[1], 24)
    c = Vector((1.02, .1, 0)); lathe(B, [(0, 0), (.16, 0), (.16, .025), (0, .026)], c, M_BRASS, 20)
    for k in range(14): a = math.tau * k / 14; tube(B, [c + Vector((math.cos(a) * .155, math.sin(a) * .155, .02)), c + Vector((math.cos(a) * .155, math.sin(a) * .155, .3)), c + Vector((math.cos(a) * .1, math.sin(a) * .1, .41)), c + Vector((0, 0, .45))], .0028, M_BRASS, 5)


@piece("track_spur")
def _(B):
    # 12 m of old narrow-gauge spur along X: split sleepers half sunk, rust-red rail.
    for k in range(20): x = -5.7 + k * .6; B.box((x, R.uniform(-.06, .06), .03), (.21, 1.9 + R.uniform(-.1, .12), .15), M_TRIM_DARK, rot=Matrix.Rotation(R.uniform(-.04, .04), 3, "Z"), uv_off=(k * .3, k * .17), rough=.02, seed=k)
    for s in (-1, 1):
        y = s * .56; B.box((0, y, .118), (12, .11, .016), M_RUST); B.box((0, y, .155), (12, .02, .07), M_RUST); B.box((0, y, .2), (12, .056, .032), M_RUST)
        for k in range(20): B.box((-5.7 + k * .6, y + .07, .12), (.03, .03, .03), M_IRON); B.box((-5.7 + k * .6, y - .07, .12), (.03, .03, .03), M_IRON)


@piece("buffer_stop")
def _(B):
    for y in (-.56, .56): B.box((0, y, .6), (.24, .24, 1.3), M_TRIM_DARK, rough=.02, seed=2); B.box((-.55, y, .5), (.18, .18, 1.3), M_TRIM_DARK, rot=Matrix.Rotation(.85, 3, "Y"))
    B.box((.14, 0, 1.0), (.24, 2.3, .34), M_TRIM_DARK, rough=.02, seed=5); B.box((.27, 0, 1.0), (.02, 1.5, .22), PAINTS["oxblood"], grain=1)
    for y in (-.56, .56): lathe(B, [(0, 0), (.06, 0), (.06, .02), (0, .03)], (.26, y, 1.0), M_IRON, 10, Matrix.Rotation(math.pi / 2, 3, "Y"))
    lathe(B, [(0, 0), (.08, 0), (.085, .16), (.05, .22), (.05, .26), (0, .27)], (.1, 0, 1.17), M_IRON, 14); lathe(B, [(0, 0), (.05, .001), (.045, .02), (0, .03)], (.18, 0, 1.26), M_REDL, 14, Matrix.Rotation(math.pi / 2, 3, "Y"))


@piece("signal_mast")
def _(B):
    B.box((0, 0, 2.6), (.16, .16, 5.2), M_TRIM_LIGHT); lathe(B, [(.12, 0), (.05, .1), (.06, .18), (0, .35)], (0, 0, 5.2), M_IRON, 12); B.box((.55, -.1, 4.7), (1.1, .03, .24), PAINTS["oxblood"], rot=Matrix.Rotation(.5, 3, "Y")); B.box((.86, -.118, 4.53), (.09, .01, .24), M_TRIM_LIGHT, rot=Matrix.Rotation(.5, 3, "Y"))
    for k in range(13): tube(B, [(-.2, .14, .5 + k * .33), (.2, .14, .5 + k * .33)], .011, M_IRON, 6)
    for x in (-.2, .2): tube(B, [(x, .14, .2), (x, .14, 4.6)], .012, M_IRON, 6)
    B.box((-.14, -.1, 4.5), (.14, .14, .2), M_IRON); lathe(B, [(0, .002), (.05, 0)], (-.14, -.172, 4.52), M_FLAMEGLASS, 14, FLAT)


@piece("roulette")
def _(B):
    B.box((.7, 0, .78), (2.3, 1.05, .06), M_OAK); B.box((.95, 0, .812), (1.6, .9, .006), M_FELT)
    for x in (-.35, 1.75):
        for y in (-.42, .42): leg(B, x, y, .76, M_WAL, .045)
    lathe(B, [(.40, 0), (.42, .09), (.37, .1), (.33, .03), (.3, .02), (.12, .05), (.05, .06), (.03, .11), (.045, .13), (0, .16)], (-.02, 0, .81), M_WAL, 38)
    for k in range(38): a = math.tau * k / 38; B.box((-.02 + math.cos(a) * .285, math.sin(a) * .285, .838), (.05, .034, .006), M_REDC if k % 2 else M_INK, rot=Matrix.Rotation(a, 3, "Z"))
    for k in range(4): a = math.tau * k / 4; tube(B, [(-.02, 0, .93), (-.02 + math.cos(a) * .1, math.sin(a) * .1, .93)], .006, M_BRASS, 6)
    for i in range(12):
        for j in range(3): x, y = .35 + i * .105, -.12 + j * .14; B.box((x, y, .8165), (.094, .126, .001), M_REDC if (i + j) % 2 else M_INK)
    for k in range(9): x, y = .4 + R.random() * 1.1, -.12 + .3 * R.random(); [lathe(B, [(0, 0), (.018, 0), (.018, .0035), (0, .0035)], (x, y, .8175 + c * .0037), R.choice(M_LABELS), 14) for c in range(R.randint(1, 6))]


finish_kit("rooms.glb")
