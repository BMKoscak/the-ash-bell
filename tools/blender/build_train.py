"""Number Nine: the Tolland & Eastern night train and everything on its line, built headless in Blender:

  blender -b --factory-startup -P tools/blender/build_train.py -- <project_dir> [sheet.png]

Writes assets/models/train/number_nine.glb, one root per piece. The train runs toward Blender +Y
(Godot -Z). z = 0 is the car floor, the top of the rail is RAIL, wheels, rods, doors and the bell are
pieces of their own so the game can move them.
"""
import os, sys
_here = os.path.dirname(os.path.abspath(__file__))
exec(compile(open(os.path.join(_here, "build_interiors.py"), encoding="utf-8").read().split('@piece("bar")')[0], "build_interiors.py", "exec"))
bpy.context.preferences.edit.use_global_undo = False
OUT = os.path.join(PROJ, "assets", "models", "train")
os.makedirs(OUT, exist_ok=True)

RAIL, GAUGE = -1.25, .90            # top of rail, half gauge
HW, IW = 1.86, 1.70                 # outside and inside half widths of a car
Rm = lambda a, ax: Matrix.Rotation(a, 3, ax)

M_WINE = pbr("paint_wine", "distressed_painted_planks", (.46, .11, .09), .6)
M_OCHRE = pbr("paint_freight", "distressed_painted_planks", (.50, .24, .12), .7)
M_IRONB = pbr("engine_iron", "metal_plate_02", (.17, .17, .19), .15, .85)
M_RUSSIA = pbr("russia_iron", "metal_plate_02", (.30, .33, .38), .25, .9)
M_REDW = pbr("wheel_red", "metal_plate_02", (.42, .07, .05), .5, .35)
M_STEEL = flat("bright_steel", (.50, .50, .49), .28, 1.0)
M_GOLD = flat("gold_leaf", (.72, .48, .16), .34, 1.0)
M_PLUSH = pbr("plush_red", "rough_linen", (.44, .05, .06), 1.0)
M_LINEN = pbr("table_linen", "rough_linen", (1.05, 1.0, .92), .1)
M_CURT = pbr("curtain_green", "rough_linen", (.10, .18, .13), .8)
M_TINROOF = pbr("tin_roof", "metal_plate_02", (.20, .19, .19), .3, .5)
M_SNOW = pbr("snow", "clay_plaster", (1.75, 1.82, 1.95), 0.0)
M_BALLAST = pbr("ballast", "rocks_ground_05", (.62, .60, .60), .35)
M_TIE = pbr("tie_wood", "old_wood_floor", (.34, .28, .24), .5)
M_RAIL = pbr("rail_iron", "metal_plate_02", (.36, .30, .27), .6, .8)
M_BEAM = pbr("trestle_timber", "planks_brown_10", (.52, .45, .40), .5)
M_BRICK = pbr("tunnel_stone", "red_sandstone_wall", (.62, .54, .50), .5)
M_COALB = pbr("coal_heap", "rocks_ground_05", (.05, .05, .055), .1); M_LUMP = pbr("coal_lump", "rock_face_03", (.13, .13, .15), .1)
M_AMBERG = flat("amber_glass", (.8, .42, .12), .15, 0, (1.0, .48, .14), 1.1)
M_REDG = flat("signal_glass_red", (.8, .03, .02), .1, 0, (1.0, .05, .02), 5.0)
M_LAMPG = flat("lamp_glass", (.95, .75, .45), .15, 0, (1.0, .62, .28), 3.2)
M_FIREG = flat("firebox_glow", (.9, .3, .05), .6, 0, (1.0, .30, .05), 6.0)
M_BELLM = pbr("cinder_silver", "metal_plate_02", (.62, .55, .52), .3, 1.0)
M_BLACK = flat("dead_black", (.012, .011, .011), .85)
M_CREAMP = pbr("trim_cream", "distressed_painted_planks", (.92, .84, .66), .35)
M_NAVY = pbr("cap_wool", "rough_linen", (.055, .06, .09), .5)
M_PATENT = flat("patent_leather", (.012, .012, .014), .16)
M_PAPERW = flat("telegram_paper", (.74, .64, .42), .85)
M_DOLLC = pbr("doll_cloth", "rough_linen", (.36, .42, .62), .5)
M_SKINP = flat("doll_china", (.78, .60, .50), .3)
M_LEATHER = pbr("leather", "rough_linen", (.20, .11, .065), .7)
FONT = None
for f in ("assets/fonts", "assets/ui/fonts"):
    d = os.path.join(PROJ, f)
    if os.path.isdir(d):
        for n in sorted(os.listdir(d)):
            if n.lower().endswith((".ttf", ".otf")) and ("cinzel" in n.lower() or FONT is None):
                FONT = os.path.join(d, n)
_font = bpy.data.fonts.load(FONT) if FONT else None


def letters(B, txt, at, size, mat, rot=None, depth=.004, align="CENTER"):
    """Raised lettering. Text runs along local +X, reads from local +Z."""
    cu = bpy.data.curves.new("t", "FONT"); cu.body = txt; cu.size = size; cu.extrude = depth; cu.align_x = align; cu.align_y = "CENTER"; cu.resolution_u = 3
    if _font: cu.font = _font
    o = bpy.data.objects.new("t", cu); bpy.context.scene.collection.objects.link(o)
    bpy.context.view_layer.update()
    me = bpy.data.meshes.new_from_object(o.evaluated_get(bpy.context.evaluated_depsgraph_get()))
    R3 = rot or Matrix.Identity(3); at = Vector(at)
    for p in me.polygons:
        try: B.quad([at + R3 @ me.vertices[i].co for i in p.vertices], [(0, 0)] * len(p.vertices), mat)
        except ValueError: pass
    bpy.data.objects.remove(o); bpy.data.meshes.remove(me)


SIDE_R = Matrix(((0, 0, 1), (1, 0, 0), (0, 1, 0)))          # text on the +X face, reading along +Y
SIDE_L = Matrix(((0, 0, -1), (-1, 0, 0), (0, 1, 0)))
def side_rot(s): return SIDE_R if s > 0 else SIDE_L


def sweep(B, prof, y0, y1, mat, cuts=1, smooth=True, flip=False, off=0.0, wob=0.0):
    """A profile in x,z carried along y."""
    d = 0.0
    for (x0, z0), (x1, z1) in zip(prof[:-1], prof[1:]):
        l = math.hypot(x1 - x0, z1 - z0)
        for k in range(cuts):
            a, b = y0 + (y1 - y0) * k / cuts, y0 + (y1 - y0) * (k + 1) / cuts
            w = lambda x, y: wob * noise.noise(Vector((x * 1.7, y * .9, 3))) if wob else 0
            pts = [Vector((x0, a, z0 + w(x0, a))), Vector((x0, b, z0 + w(x0, b))), Vector((x1, b, z1 + w(x1, b))), Vector((x1, a, z1 + w(x1, a)))]
            uv = [(a * .5, d * .5 + off), (b * .5, d * .5 + off), (b * .5, (d + l) * .5 + off), (a * .5, (d + l) * .5 + off)]
            if flip: pts.reverse(); uv.reverse()
            B.quad(pts, uv, mat).smooth = smooth
        d += l


def fill(B, prof, y, mat, up=True):
    pts = [Vector((x, y, z)) for x, z in prof]; uv = [(x * .5, z * .5) for x, z in prof]
    if not up: pts.reverse(); uv.reverse()
    B.quad(pts, uv, mat)


def disc_y(B, x, y, z, prof, mat, seg=24):      # lathe whose axis is +Y
    lathe(B, prof, (x, y, z), mat, seg, Rm(-math.pi / 2, "X"))


def disc_x(B, x, y, z, prof, mat, s=1, seg=24):    # lathe whose axis is +/-X
    lathe(B, prof, (x, y, z), mat, seg, Rm(math.pi / 2 * s, "Y"))


ROOF = [(1.99, 2.40), (1.94, 2.50), (1.62, 2.62), (1.2, 2.71), (.86, 2.76)]
CLER = [(.86, 2.76), (.84, 3.08), (.92, 3.10), (.86, 3.17), (.5, 3.25), (0, 3.28)]
CEIL_P = [(1.70, 2.38), (1.45, 2.50), (1.1, 2.60), (.78, 2.65), (.76, 3.02), (.45, 3.11), (0, 3.14)]
mir = lambda p: [(-x, z) for x, z in p]


def shell(B, L, paint, windows, name, side_doors=(), number="", glazed=True):
    """A clerestory car body: planked and lettered outside, panelled and cased inside."""
    H = L / 2
    ww, sill, head = .78, .98, 1.94
    for s in (1, -1):
        spans = sorted([(y - ww / 2, y + ww / 2, sill, head, "w") for y in windows] + [(y - .75, y + .75, 0, 2.12, "d") for y in side_doors])
        # Outside: narrow upright boards, broken at each opening.
        y = -H; k = 0
        while y < H - .001:
            y2 = min(H, y + .125); m = (y + y2) / 2
            hit = next((o for o in spans if o[0] - .02 < m < o[1] + .02), None)
            dx = .004 * (k % 2)
            for z0, z1 in ([(-.28, 2.42)] if hit is None else [(-.28, hit[2]), (hit[3], 2.42)] if hit[2] > 0 else [(hit[3], 2.42)]):
                B.box((s * (HW - .025 - dx), m, (z0 + z1) / 2), (.05, y2 - y - .006, z1 - z0), paint, grain=2, uv_off=(k * .13, (k % 14) / 14 + .005))
            y = y2; k += 1
        B.box((s * (HW - .055), 0, 1.07), (.02, L, 2.7), M_BLACK) if not (windows or side_doors) else None
        # Inside: dado, casing, frieze.
        y = -H + .04
        edges = [(-H, -H)] + [(o[0], o[1]) for o in spans] + [(H, H)]
        for (a0, a1), (b0, b1) in zip(edges[:-1], edges[1:]):
            if b0 - a1 > .03: B.box((s * (IW + .02), (a1 + b0) / 2, 1.2), (.04, b0 - a1, 2.4), M_WAL, grain=2, uv_off=(a1, .3))
        for o in spans:
            c = (o[0] + o[1]) / 2; w = o[1] - o[0]
            if o[4] == "w":
                B.box((s * (IW + .02), c, sill / 2), (.04, w, sill), M_WAL, grain=1, uv_off=(c, .1))
                B.box((s * (IW - .012), c, .52), (.03, w - .18, .6), M_OAK, grain=1); B.box((s * (IW - .02), c, .52), (.03, w - .32, .46), M_WAL, grain=1)
                B.box((s * (IW - .035), c, sill), (.12, w + .1, .035), M_OAK)
            B.box((s * (IW + .02), c, (o[3] + 2.4) / 2), (.04, w, 2.4 - o[3]), M_WAL, grain=1)
            for yy in (o[0], o[1]):
                B.box((s * (IW - .012), yy, (o[2] + o[3]) / 2), (.035, .07, o[3] - o[2]), M_OAK)
                B.box((s * (HW + .008), yy, (o[2] + o[3]) / 2), (.03, .07, o[3] - o[2] + .05), M_CREAMP if o[4] == "w" else paint)
                B.box((s * (HW - .08), yy, (o[2] + o[3]) / 2), (.17, .02, o[3] - o[2]), M_OAK)
            for zz in ((o[2], o[3]) if o[4] == "w" else (o[3],)):
                B.box((s * (HW + .008), c, zz), (.04, w + .1, .06), M_CREAMP if o[4] == "w" else paint)
                B.box((s * (HW - .08), c, zz), (.17, w, .02), M_OAK)
            B.box((s * (IW - .012), c, o[3]), (.035, w + .07, .07), M_OAK)
            if o[4] == "w":
                mid = (sill + head) / 2; up = R.random() < .22      # a sash someone put up and never closed
                for z0, z1, x in ((sill, mid + .02, HW - .07), (mid - .02, head, HW - .1)):
                    if up and z0 == sill: z0, z1 = z0 + .3, z1 + .3
                    for zz in (z0 + .025, z1 - .025): B.box((s * x, c, zz), (.03, w - .02, .05), M_OAK)
                    for yy in (o[0] + .03, o[1] - .03): B.box((s * x, yy, (z0 + z1) / 2), (.03, .045, z1 - z0), M_OAK)
                    if glazed: B.box((s * x, c, (z0 + z1) / 2), (.004, w - .06, z1 - z0 - .06), M_CLEAR)
        # Belt rail, letter board, cornice, gold lines.
        for a, b in [(-H, H)]:
            B.box((s * (HW + .012), 0, .86), (.035, L, .05), M_CREAMP) if not side_doors else None
        B.box((s * (HW + .014), 0, 2.03), (.03, L, .035), M_GOLD) if not side_doors else None
        B.box((s * (HW + .01), 0, 2.225), (.03, L, .33), paint, grain=1); B.box((s * (HW + .05), 0, 2.40), (.11, L + .1, .05), M_CREAMP)
        B.box((s * (HW + .012), 0, -.2), (.04, L, .17), M_TRIM_DARK)
        letters(B, name, (s * (HW + .028), 0, 2.215), .25, M_GOLD, side_rot(s))
        if number:
            for yy in (-H + 1.05, H - 1.05): letters(B, number, (s * (HW + .006), yy, .42), .26, M_GOLD, side_rot(s))
        B.box((s * (IW - .015), 0, .06), (.03, L, .12), M_TRIM_DARK); B.box((s * (IW - .02), 0, 2.36), (.06, L, .06), M_OAK); B.box((s * (IW - .01), 0, 2.13), (.02, L, .025), M_GOLD)
    # Roof and clerestory with a row of coloured lights.
    ov = .95
    for m in (lambda p: p, mir):
        fl = m is mir
        sweep(B, m(ROOF), -H - ov, H + ov, M_TINROOF, 6, flip=fl)
        sweep(B, m(CLER[1:]), -H - ov * .55, H + ov * .55, M_TINROOF, 6, flip=fl, off=.4)
        sweep(B, m(CLER[:2]), -H - ov * .5, H + ov * .5, M_TRIM_DARK, 1, False, fl)
        sweep(B, m(CEIL_P), -H, H, M_CREAMP, 6, flip=not fl)
        sweep(B, m([(1.99, 2.40), (1.86, 2.38)]), -H - ov, H + ov, M_TRIM_DARK, 1, False, not fl)
    for s in (1, -1):
        n = int(L / .85)
        for i in range(n):
            y = -H + (i + .5) * L / n
            B.box((s * .855, y, 2.92), (.02, .52, .17), M_AMBERG); B.box((s * .752, y, 2.86), (.02, .52, .17), M_AMBERG)
            for yy in (y - .28, y + .28): B.box((s * .862, yy, 2.92), (.03, .05, .24), M_CREAMP)
    for sy in (1, -1):
        prof = ROOF + CLER[1:]
        full = prof + [(-x, z) for x, z in reversed(prof[:-1])]
        fill(B, [(1.86, 2.10)] + [(min(x, 1.9), z) for x, z in full] + [(-1.86, 2.10)], sy * (H + .02), paint, sy < 0)
        fill(B, [(1.70, 2.10)] + CEIL_P + mir(CEIL_P)[::-1][1:] + [(-1.70, 2.10)], sy * (H - .04), M_WAL, sy > 0)
        rail_end = [(1.99, 2.40), (1.94, 2.50), (1.62, 2.62), (1.2, 2.71), (.86, 2.76), (-.86, 2.76), (-1.2, 2.71), (-1.62, 2.62), (-1.94, 2.50), (-1.99, 2.40)]
        fill(B, rail_end, sy * (H + ov), M_TINROOF, sy < 0); fill(B, rail_end, sy * (H + ov - .02), M_CREAMP, sy > 0)
        for s in (1, -1):
            for j in range(9):
                x = .55 + .145 * (j + .5)
                B.box((s * x, sy * (H - .01), .91), (.137, .06, 2.4), paint, grain=2, uv_off=(j * .2, j / 14 + .005))
                B.box((s * x, sy * (H - .05), 1.05), (.145, .03, 2.1), M_WAL, grain=2, uv_off=(j * .3, .2))
            B.box((s * .57, sy * (H - .02), 1.05), (.08, .14, 2.1), M_OAK)
        B.box((0, sy * (H - .02), 2.12), (1.24, .14, .08), M_OAK)
    # Floor.
    nb = 24
    for i in range(nb):
        x = -IW + (i + .5) * 2 * IW / nb
        B.box((x, 0, -.02), (2 * IW / nb - .004, L, .04), M_FLOOR, uv_off=(i * .37, i * .21))
    underframe(B, L)


def underframe(B, L, plat=True):
    H = L / 2
    for x in (-1.7, -.55, .55, 1.7): B.box((x, 0, -.17), (.16, L, .26), M_TRIM_DARK)
    B.box((0, 0, -.06), (3.5, L, .03), M_BLACK)
    for x in (-1.25, 1.25):
        tube(B, [(x, -H + .4, -.32), (x, -H * .32, -.72), (x, H * .32, -.72), (x, H - .4, -.32)], .022, M_IRON, 8)
        for y in (-H * .32, H * .32): lathe(B, [(.07, -.72), (.05, -.66), (.035, -.5), (.06, -.32)], (x, y, 0), M_IRON, 10)
    for y in (-H * .32, H * .32): B.box((0, y, -.34), (3.3, .2, .16), M_TRIM_DARK)
    lathe(B, [(0, 0), (.19, .02), (.2, .06), (.2, .9), (.19, .94), (0, .96)], (.5, -.5, -.62), M_IRONB, 16, Rm(-math.pi / 2, "X"))
    if plat:
        for sy in (1, -1):
            for i in range(7): B.box((0, sy * (H + .08 + i * .13), -.02), (2.3, .122, .05), M_DECK, uv_off=(i * .3, i * .2))
            B.box((0, sy * (H + .95), -.14), (2.4, .12, .24), M_TRIM_DARK)
            B.box((0, sy * (H + 1.12), -.42), (.2, .5, .2), M_IRONB); disc_x(B, -.1, sy * (H + 1.3), -.42, [(0, 0), (.1, 0), (.1, .2), (0, .2)], M_IRONB, 1, 14)
            for s in (1, -1):
                for k in range(3):
                    B.box((s * (1.28 + .16 * k), sy * (H + .5), -.26 - .24 * k), (.26, .8, .035), M_DECK)
                for yy in (H + .1, H + .9): B.box((s * 1.45, sy * yy, -.46), (.55, .03, .62), M_IRONB, rot=Rm(s * .55, "Y"))
                # Bent railing with a brake wheel on one side.
                tube(B, [(s * 1.12, sy * (H + .92), 0), (s * 1.12, sy * (H + .92), .98), (s * 1.02, sy * (H + .92), 1.04), (s * .5, sy * (H + .92), 1.04), (s * .42, sy * (H + .92), .96), (s * .42, sy * (H + .92), 0)], .02, M_IRON, 8)
                for k in range(4): tube(B, [(s * (.56 + .14 * k), sy * (H + .92), 0), (s * (.56 + .14 * k), sy * (H + .92), 1.03)], .009, M_IRON, 6)
                tube(B, [(s * 1.12, sy * (H + .92), .55), (s * .42, sy * (H + .92), .55)], .01, M_IRON, 6)
                tube(B, [(s * 1.12, sy * (H + .92), .98), (s * 1.12, sy * (H + .92), 2.44)], .02, M_IRON, 8)
                tube(B, [(s * .66, sy * (H + .04), .9), (s * .66, sy * (H + .09), .95), (s * .66, sy * (H + .09), 1.6), (s * .66, sy * (H + .04), 1.65)], .013, M_BRASS, 8)
            lathe(B, [(.02, 0), (.02, 1.18)], (-.8, sy * (H + 1.0), 0), M_IRON, 8)
            lathe(B, [(.2, 1.18), (.225, 1.195), (.2, 1.21), (.185, 1.195), (.2, 1.18)], (-.8, sy * (H + 1.0), 0), M_IRONB, 24)
            for k in range(3):
                r3 = Rm(k * math.pi / 3, "Z"); B.box((-.8, sy * (H + 1.0), 1.195), (.38, .025, .014), M_IRONB, rot=r3)


def roof_snow(B, L):
    H = L / 2; ov = .95
    top = [(1.96, 2.50), (1.93, 2.60), (1.60, 2.74), (1.2, 2.84), (.90, 2.90)]
    cl = [(.93, 3.11), (.90, 3.22), (.5, 3.34), (0, 3.37)]
    for m in (lambda p: p, mir):
        fl = m is mir
        sweep(B, m(top), -H - ov + .03, H + ov - .03, M_SNOW, 40, flip=fl, wob=.05); sweep(B, m(cl), -H - ov * .5, H + ov * .5, M_SNOW, 40, flip=fl, wob=.05)
    for sy in (1, -1):
        for pr in (top + mir(top)[::-1], cl + mir(cl)[::-1][1:]):
            low = [(x, z - .12) for x, z in pr]
            for (a, b, c, d) in zip(pr[:-1], pr[1:], low[1:], low[:-1]):
                y = sy * (H + (ov - .03 if pr[0][0] > 1.5 else ov * .5))
                q = [Vector((p[0], y, p[1])) for p in (a, b, c, d)]
                B.quad(q if sy < 0 else q[::-1], [(p[0], p[1]) for p in (a, b, c, d)], M_SNOW)
    # Icicles and wind-packed snow along the eaves.
    for s in (1, -1):
        y = -H - ov
        while y < H + ov:
            l = R.uniform(.04, .15) if R.random() < .75 else R.uniform(.16, .32)
            lathe(B, [(0, -l), (.004, -l * .8), (.012, -.02), (.014, .02)], (s * 1.965, y, 2.41), M_ICE, 6)
            y += R.uniform(.05, .3)


M_BLOODCORD = flat("cloth_cord", (.10, .05, .03), .9)
M_ICE = flat("ice", (.72, .84, .92), .06)
WIN16 = [-7.0 + 1.4 * i for i in range(11)]


@piece("coach")
def _(B): shell(B, 16, M_WINE, WIN16, "TOLLAND  &  EASTERN", number="42")


@piece("diner")
def _(B): shell(B, 16, M_WINE, WIN16[1:-1], "SILVER  QUEEN", number="7")


@piece("mail")
def _(B): shell(B, 16, M_WINE, [-6.6, -4.9, 6.6], "U. S. MAIL   ·   EXPRESS", side_doors=(2.6,), number="3")


@piece("caboose")
def _(B): shell(B, 9, M_OCHRE, [-3.3, -1.6, 1.6, 3.3], "T. & E.  R. R.", number="19")


for nm, L in (("coach_snow", 16), ("caboose_snow", 9)):
    piece(nm)(lambda B, L=L: roof_snow(B, L))


@piece("car_door")        # hinge on the left edge (x 0), 1.02 wide, face toward +Y and -Y
def _(B):
    W, H = 1.04, 2.07
    for x in (.055, W - .055): B.box((x, 0, H / 2), (.11, .045, H), M_OAK)
    for z, h in ((.11, .22), (.86, .12), (H - .06, .12)): B.box((W / 2, 0, z), (W, .045, h), M_OAK)
    B.box((W / 2, 0, .5), (W - .2, .02, .62), M_WAL, grain=2); B.box((W / 2, 0, .5), (W - .34, .036, .46), M_WAL, grain=2)
    B.box((W / 2, 0, 1.44), (W - .2, .006, 1.06), M_CLEAR)
    for x in (.12, W - .12): B.box((x, 0, 1.44), (.02, .05, 1.06), M_BRASS)
    for s in (1, -1): lathe(B, [(.0, 0), (.018, 0), (.014, .03), (.032, .04), (.03, .06), (0, .068)], (W - .055, s * .022, .98), M_BRASS, 12, Rm(-s * math.pi / 2, "X"))
    for z in (.3, 1.75): B.box((0, 0, z), (.03, .06, .12), M_BRASS)


@piece("sliding_door")
def _(B):
    for i in range(10): B.box((-.72 + .16 * i, 0, 1.06), (.152, .04, 2.1), M_WINE, grain=2, uv_off=(i * .3, i / 14))
    for z in (.2, 1.06, 1.92): B.box((0, -.035, z), (1.56, .03, .12), M_TRIM_DARK)
    B.box((0, -.036, 1.06), (.1, .03, 2.1), M_TRIM_DARK, rot=Rm(.62, "Y"))


@piece("truck")
def _(B):
    ax = RAIL + .45
    for s in (1, -1):
        x = s * 1.12
        B.box((x, 0, ax + .3), (.09, 2.1, .1), M_IRONB); B.box((x, 0, ax - .18), (.07, 1.1, .06), M_IRONB)
        for y in (-.8, .8):
            B.box((x, y, ax + .06), (.13, .22, .42), M_IRONB); lathe(B, [(0, 0), (.1, 0), (.1, .05), (.06, .07), (0, .07)], (x + s * .06, y, ax), M_IRONB, 14, Rm(s * math.pi / 2, "Y"))
            tube(B, [(x, y * .85, ax + .24), (x, y * .35, ax - .17)], .025, M_IRONB, 6)
        for y in (-.16, 0, .16):          # coil springs
            tube(B, [(x + .055 * math.cos(t * .9), y + .055 * math.sin(t * .9), ax - .13 + t * .0115) for t in range(33)], .013, M_IRON, 5)
        B.box((x, 0, ax + .26), (.12, .5, .05), M_IRONB)
        for y in (-1.22, 1.22): B.box((s * GAUGE, y * .985 + (.05 if y < 0 else -.05), ax), (.12, .07, .32), M_IRONB)
    B.box((0, 0, ax + .32), (2.4, .34, .16), M_TRIM_DARK); B.box((0, 0, -.42), (.5, .4, .12), M_IRONB)
    for y in (-1.17, 1.17): B.box((0, y, ax), (1.9, .07, .1), M_IRONB)


def wheel(B, x, s, r, mat, spokes=0, w=.12, crank=0.0, weight=False):
    prof = [(r - .09, -w / 2), (r, -w / 2), (r - .012, w / 2 - .02), (r + .03, w / 2 - .02), (r + .03, w / 2), (r - .09, w / 2), (r - .09, -w / 2)]
    prof = [(a, -b) for a, b in prof][::-1]
    disc_x(B, x, 0, 0, [(a, b * s) for a, b in (prof if s > 0 else prof[::-1])], M_STEEL if not spokes else mat, 1, 40)
    disc_x(B, x, 0, 0, [(r + .001, -w / 2 * s), (r - .01, (w / 2 - .02) * s)][::s], M_STEEL, 1, 40)
    if spokes:
        for i in range(spokes):
            a = math.tau * i / spokes; d = Vector((0, math.cos(a), math.sin(a)))
            m = d * (r * .5); B.box((x, m.y, m.z), (.05, r - .14, .055), mat, rot=Matrix((Vector((1, 0, 0)), d, Vector((1, 0, 0)).cross(d))).transposed())
        disc_x(B, x - .08, 0, 0, [(0, 0), (.15, 0), (.16, .02), (.16, .14), (.15, .16), (0, .16)], mat, 1, 24)
        if weight:
            n = 14
            for i in range(n):
                a, b = [math.pi * 1.5 - .62 + 1.24 * (i + k) / n for k in (0, 1)]
                f = lambda t, rr, xx: Vector((xx, math.cos(t) * rr, math.sin(t) * rr)); z0 = r * .62 / 1
                for xx in (x - .03, x + .03): B.quad([f(a, z0, xx), f(b, z0, xx), f(b, r - .08, xx), f(a, r - .08, xx)][::(1 if xx > x else -1)], [(0, 0), (.1, 0), (.1, .1), (0, .1)], mat)
                B.quad([f(a, z0, x - .03), f(b, z0, x - .03), f(b, z0, x + .03), f(a, z0, x + .03)], [(0, 0), (.1, 0), (.1, .1), (0, .1)], mat)
    else:
        disc_x(B, x, 0, 0, [(0, .06 * s), (.09, .06 * s), (.12, .03 * s), (r * .55, .0), (r - .08, .035 * s)][::-s], M_IRONB, 1, 32)
        disc_x(B, x, 0, 0, [(0, -.06 * s), (.09, -.06 * s), (.12, -.03 * s), (r * .55, -.03 * s), (r - .08, -.035 * s)][::s], M_IRONB, 1, 32)
    if crank:
        disc_x(B, x + s * .05, 0, crank, [(0, 0), (.05, 0), (.05, .13 * 1), (0, .13)] if s > 0 else [(0, -.13), (.05, -.13), (.05, 0), (0, 0)], M_STEEL, 1, 16)


@piece("wheelset")       # centre of the axle at the origin
def _(B):
    disc_x(B, -1.15, 0, 0, [(.055, 0), (.055, 2.3)], M_STEEL, 1, 12)
    for s in (1, -1): wheel(B, s * GAUGE, s, .45, M_IRONB)


@piece("driver")          # 1.7 m driving wheels, crank pin straight up on +X, a quarter turn on on -X
def _(B):
    disc_x(B, -1.0, 0, 0, [(.08, 0), (.08, 2.0)], M_STEEL, 1, 14)
    for s in (1, -1): wheel(B, s * GAUGE, s, .85, M_REDW, 15, .14, .30, True)


@piece("side_rod")        # couples two drivers 2.2 m apart; origin on the rear pin
def _(B):
    B.box((0, 1.1, 0), (.045, 1.95, .1), M_STEEL); B.box((0, 1.1, 0), (.052, 1.6, .045), M_REDW)
    for y in (0, 2.2): disc_x(B, -.04, y, 0, [(0, 0), (.1, 0), (.1, .08), (0, .08)], M_STEEL, 1, 20); disc_x(B, -.06, y, 0, [(0, 0), (.04, 0), (.04, .12), (0, .12)], M_BRASS, 1, 14)


@piece("main_rod")        # origin on the crank pin, 2.3 m forward to the crosshead
def _(B):
    B.box((0, 1.15, 0), (.05, 2.2, .085), M_STEEL)
    for y, r in ((0, .11), (2.3, .08)): disc_x(B, -.045, y, 0, [(0, 0), (r, 0), (r, .09), (0, .09)], M_STEEL, 1, 20)


@piece("crosshead")       # slides on the guides; piston rod forward
def _(B):
    B.box((0, 0, 0), (.12, .26, .24), M_STEEL); tube(B, [(0, .1, 0), (0, 1.0, 0)], .032, M_STEEL, 12)


@piece("locomotive")
def _(B):
    bz, br = 1.28, .70
    cab0, cab1, sb0, sb1 = -.2, 2.1, 6.5, 7.75
    # Boiler: wagon-top firebox, lagged barrel with brass bands, smokebox and its door.
    disc_y(B, 0, cab1 - .1, bz, [(0, 0), (br + .14, 0), (br + .14, 1.35), (br, 2.0), (br, sb0 - cab1 + .1)], M_RUSSIA, 44)
    disc_y(B, 0, sb0, bz, [(br + .02, 0), (br + .02, sb1 - sb0)], M_IRONB, 44)
    disc_y(B, 0, sb1, bz, [(br + .02, 0), (br + .05, .03), (br + .02, .07), (.6, .08), (.58, .12), (.3, .17), (0, .19)], M_IRONB, 44)
    for i in range(18):
        a = math.tau * i / 18; lathe(B, [(.022, 0), (.02, .02), (0, .026)], (math.cos(a) * .65, sb1 + .075, bz + math.sin(a) * .65), M_IRONB, 8, Rm(-math.pi / 2, "X"))
    for a in (.4, 2.2, 3.6, 5.3): B.box((math.cos(a) * .5, sb1 + .12, bz + math.sin(a) * .5), (.05, .06, .16), M_STEEL, rot=Rm(a, "Y"))
    disc_y(B, 0, sb1 + .17, bz, [(0, 0), (.11, 0), (.11, .02), (0, .03)], M_BRASS, 20)
    letters(B, "9", (0, sb1 + .20, bz), .17, M_BLACK, Matrix(((-1, 0, 0), (0, 0, 1), (0, 1, 0))))
    for y, r in ((2.02, br + .145), (3.3, br + .145), (4.5, br + .005), (5.5, br + .005), (6.48, br + .025)):
        disc_y(B, 0, y, bz, [(r, 0), (r + .012, .008), (r + .012, .06), (r, .068)], M_BRASS, 44)
    # Diamond stack, sand dome, steam dome, whistle, safety valve.
    T = bz + br - .04
    lathe(B, [(.36, 0), (.3, .06), (.235, .14), (.23, .75), (.25, .8), (.62, 1.22), (.64, 1.26), (.62, 1.3), (.38, 1.62), (.4, 1.66), (.36, 1.7), (.33, 1.66), (.3, 1.5), (0, 1.45)], (0, 7.1, T), M_IRONB, 36)
    for z in (.77, 1.26): lathe(B, [((.25 if z < 1 else .642), z - .02), ((.27 if z < 1 else .655), z), ((.25 if z < 1 else .642), z + .02)], (0, 7.1, T), M_BRASS, 36)
    lathe(B, [(.42, 0), (.36, .05), (.31, .1), (.31, .46), (.35, .5), (.31, .54), (.24, .66), (.1, .73), (.09, .8), (0, .82)], (0, 5.95, T), M_REDW, 32)
    for z in (.1, .5): lathe(B, [(.312, z - .02), (.36, z), (.312, z + .02)], (0, 5.95, T), M_BRASS, 32)
    lathe(B, [(.46, 0), (.40, .05), (.34, .12), (.34, .56), (.38, .6), (.34, .65), (.3, .76), (.14, .85), (0, .86)], (0, 3.0, T + .1), M_BRASS, 36)
    lathe(B, [(.02, .8), (.02, .98), (.05, 1.0), (.05, 1.16), (.055, 1.17), (.02, 1.2), (0, 1.22)], (0, 2.86, T + .1), M_BRASS, 14)
    for x in (-.07, .07): lathe(B, [(.03, .8), (.03, .96), (.045, .97), (.045, 1.03), (0, 1.04)], (x, 3.14, T + .1), M_BRASS, 12)
    # The bell's yoke stands between the domes; the bell itself is another piece.
    for s in (1, -1):
        tube(B, [(s * .42, 4.45, T - .04), (s * .36, 4.45, T + .34), (s * .3, 4.45, T + .62)], .034, M_BRASS, 12); lathe(B, [(0, 0), (.06, 0), (.045, .05), (0, .08)], (s * .30, 4.45, T + .62), M_BRASS, 14)
        B.box((s * .42, 4.45, T - .05), (.18, .3, .06), M_IRONB)
    # Headlamp in its box, on a bracket, with painted sides.
    B.box((0, 7.55, T + .22), (.5, .55, .04), M_IRONB); tube(B, [(0, 7.55, T - .02), (0, 7.55, T + .22)], .06, M_IRONB, 10)
    B.box((0, 7.55, T + .56), (.52, .5, .62), M_WINE, grain=2); B.box((0, 7.55, T + .9), (.62, .6, .06), M_BRASS); lathe(B, [(.14, .92), (.14, 1.02), (.18, 1.04), (.05, 1.14), (0, 1.15)], (0, 7.55, T), M_BRASS, 16)
    disc_y(B, 0, 7.80, T + .56, [(.24, 0), (.26, .02), (.26, .07), (.235, .08)], M_BRASS, 28); disc_y(B, 0, 7.81, T + .56, [(0, 0), (.235, 0), (.2, .05), (0, .06)][::1], M_LAMPG, 28)
    for s in (1, -1): letters(B, "9", (s * .262, 7.55, T + .56), .3, M_GOLD, side_rot(s))
    # Frames, cylinders, steam chests, guides, running boards, handrails, sandpipes.
    for s in (1, -1):
        B.box((s * .62, 4.0, -.12), (.1, 8.2, .26), M_IRONB)
        disc_y(B, s * 1.22, 6.45, -.40, [(0, 0), (.26, 0), (.3, .02), (.3, .06), (.265, .08), (.265, .92), (.3, .94), (.3, .98), (.26, 1.0), (.1, 1.03), (0, 1.03)], M_RUSSIA, 30)
        for y in (6.5, 7.42): disc_y(B, s * 1.22, y, -.40, [(.302, -.02), (.31, 0), (.302, .02)], M_BRASS, 30)
        B.box((s * 1.18, 6.95, -.02), (.5, .72, .26), M_IRONB); B.box((s * 1.18, 6.95, .13), (.54, .76, .04), M_BRASS)
        B.box((s * .85, 6.95, .1), (.5, .5, .5), M_IRONB); tube(B, [(s * .55, 7.1, bz - .35), (s * .95, 7.05, .5), (s * 1.1, 6.95, .12)], .11, M_IRONB, 14)
        for dz in (-.16, .16): B.box((s * 1.22, 5.85, -.40 + dz), (.09, 1.25, .045), M_STEEL)
        B.box((s * 1.22, 5.25, -.40), (.07, .06, .5), M_IRONB)
        for i in range(12): B.box((s * 1.36, 2.35 + i * .42, .40), (.66, .412, .045), M_DECK, grain=0, uv_off=(i * .3, i * .1))
        B.box((s * 1.69, 4.66, .36), (.04, 5.05, .13), M_BRASS); B.box((s * 1.05, 4.66, .33), (.06, 5.05, .1), M_IRONB)
        for y in (2.6, 3.9, 5.2, 6.5):
            tube(B, [(s * 1.05, y, .35), (s * .68, y, .1)], .03, M_IRONB, 8)
            tube(B, [(s * .72, y, bz + .34), (s * .86, y, bz + .42)], .014, M_BRASS, 8)
        tube(B, [(s * .87, 2.15, bz + .43), (s * .87, 7.4, bz + .43)], .02, M_BRASS, 10)
        tube(B, [(s * .3, 5.95, T + .06), (s * .74, 5.7, bz - .1), (s * .93, 5.35, -.2), (s * .93, 5.3, -.75)], .024, M_IRONB, 8)
        n = 16                      # splashers over the drivers
        for cy in (2.9, 5.1):
            for i in range(n):
                a, b = [math.pi * .12 + math.pi * .76 * (i + k) / n for k in (0, 1)]
                f = lambda t, x: Vector((x, cy + math.cos(t) * .94, -.40 + math.sin(t) * .94))
                B.quad([f(a, s * .98), f(b, s * .98), f(b, s * .74), f(a, s * .74)][::s], [(0, i * .1), (0, i * .1 + .1), (.2, i * .1 + .1), (.2, i * .1)], M_REDW).smooth = True
    B.box((0, 4.0, -.3), (1.2, 7.6, .08), M_BLACK)
    # Pilot deck and cowcatcher.
    B.box((0, 8.25, -.18), (2.5, .9, .1), M_DECK); B.box((0, 8.7, -.28), (2.7, .16, .3), M_REDW)
    letters(B, "TOLLAND & EASTERN", (0, 8.785, -.27), .13, M_GOLD, Matrix(((-1, 0, 0), (0, 0, 1), (0, 1, 0))))
    for i in range(17):
        t = (i - 8) / 8; bx = t * 1.3; tipx = t * 1.12
        tip = Vector((tipx, 8.85 + 1.15 * (1 - abs(t)) + .12, RAIL + .12)); topp = Vector((bx * .8, 8.74, -.36)); d = tip - topp
        B.box((topp + tip) / 2, (.085, .05, d.length), M_REDW, rot=d.normalized().to_track_quat("Z", "X").to_matrix(), grain=2)
    for s in (1, -1): B.box((s * .56, 9.42, RAIL + .12), (1.6, .09, .1), M_IRONB, rot=Rm(-s * .80, "Z"))
    # Cab: walnut panels, arched windows, a front door out to each running board.
    cw = 1.62
    for i in range(20): B.box((-cw + .08 + i * .1621, 1.0 - .05, -.02), (.158, 2.3, .05), M_FLOOR, uv_off=(i * .3, .2 * i))
    for s in (1, -1):
        B.box((s * cw, .95, .5), (.06, 2.2, 1.0), M_WINE, grain=2, uv_off=(.2, .215)); B.box((s * (cw - .04), .95, .5), (.03, 2.2, 1.0), M_WAL, grain=1)
        B.box((s * cw, .95, 1.03), (.16, 2.24, .05), M_OAK); B.box((s * cw, .95, 2.2), (.07, 2.3, .22), M_WINE, grain=1)
        for y in (-.12, .95, 2.02): B.box((s * cw, y, 1.6), (.08, .12, 1.12), M_OAK)
        letters(B, "No. 9", (s * (cw + .032), .95, .56), .34, M_GOLD, side_rot(s))
        for z in (.12, .92): B.box((s * (cw + .034), .95, z), (.008, 2.0, .02), M_GOLD)
        # Front bulkhead: window over the boiler shoulder, doorway outboard.
        B.box((s * .86, 2.06, 2.05), (1.5, .06, .52), M_WINE, grain=0)
        B.box((s * 1.56, 2.06, 1.02), (.12, .07, 2.05), M_OAK); B.box((s * .92, 2.06, .9), (.1, .07, 1.8), M_OAK)
        B.box((s * 1.24, 2.06, 1.82), (.58, .06, .06), M_OAK)
        B.box((s * 1.26, .06, .46), (.62, .5, .05), M_LEATHER); B.box((s * 1.26, .06, .22), (.56, .46, .44), M_WAL)
        tube(B, [(s * cw, -.24, 1.0), (s * cw, -.3, .9), (s * cw, -.3, -.5)], .02, M_BRASS, 8)
    B.box((0, 2.06, 2.16), (1.9, .06, .3), M_WINE, grain=0)
    ro = [(1.86, 2.28), (1.8, 2.36), (1.2, 2.58), (.5, 2.70), (0, 2.72)]; ri = [(1.8, 2.27), (1.2, 2.5), (.5, 2.62), (0, 2.64)]
    for m in (lambda p: p, mir):
        fl = m is mir; sweep(B, m(ro), -.95, 2.4, M_TINROOF, 3, flip=fl); sweep(B, m(ri), -.93, 2.38, M_WAL, 3, flip=not fl)
    for y, u in ((-.95, True), (2.4, False)): fill(B, ro + mir(ro)[::-1][1:], y, M_OAK, u)
    fill(B, [(1.6, 2.2)] + ri + mir(ri)[::-1][1:] + [(-1.6, 2.2)], 2.05, M_WAL, True)
    # Backhead: firebox door, gauges, try cocks, throttle, reverser, brake valve.
    disc_y(B, 0, 1.62, bz - .1, [(0, 0), (.74, 0), (.8, .05), (.82, .5)], M_IRONB, 40)
    B.box((0, 1.75, .2), (1.2, .4, .5), M_IRONB)
    B.box((0, 1.6, .55), (.66, .06, .5), M_IRONB); B.box((0, 1.575, .55), (.42, .03, .30), M_FIREG)
    for s in (1, -1):
        B.box((s * (.33 + .0), 1.55, .55), (.24, .04, .42), M_IRONB, rot=Rm(s * .55, "Z"))
    for x, z, r in ((0, 1.72, .15), (-.34, 1.58, .1), (.34, 1.58, .1)):
        disc_y(B, x, 1.56, z, [(0, 0), (r * .85, 0), (r, -.01), (r, .06)], M_BRASS, 24); disc_y(B, x, 1.553, z, [(r * .82, 0), (0, 0)][::-1], M_CHINA, 24)
        B.box((x + r * .2, 1.548, z + r * .2), (r * .75, .004, .008), M_BLACK, rot=Rm(-.8, "Y"))
    for i in range(3): tube(B, [(.52, 1.58, 1.0 + i * .13), (.52, 1.44, 1.0 + i * .13), (.52, 1.42, .95 + i * .13)], .013, M_BRASS, 8)
    tube(B, [(-.5, 1.6, .95), (-.5, 1.53, .97), (-.5, 1.53, 1.35), (-.5, 1.6, 1.37)], .02, M_CLEAR, 10)
    tube(B, [(0, 1.6, 1.36), (0, 1.38, 1.36), (.55, 1.2, 1.38)], .018, M_STEEL, 8)
    B.box((1.0, 1.1, .5), (.05, .5, .04), M_STEEL); tube(B, [(.98, 1.1, 0), (.98, .92, 1.0)], .02, M_STEEL, 8)
    for i in range(5): tube(B, [(-.6 + .3 * i, 1.63, 1.85), (-.6 + .3 * i, 1.66, 2.1)], .012, M_BRASS, 6)
    # Cab lamp.
    lathe(B, [(.05, 2.44), (.06, 2.40), (.045, 2.3), (.06, 2.2), (.03, 2.14)], (0, .4, 0), M_LAMPG, 14); tube(B, [(0, .4, 2.44), (0, .4, 2.64)], .008, M_BRASS, 6)


@piece("brake_valve")     # brass handle on a stand; the lever is its own piece
def _(B):
    lathe(B, [(.09, 0), (.07, .03), (.04, .06), (.035, .84), (.06, .88), (.085, .9), (.085, .99), (.05, 1.0), (0, 1.0)], (0, 0, 0), M_BRASS, 20)
    tube(B, [(.0, .05, .9), (0, .3, .85), (0, .34, 0)], .02, M_BRASS, 8)


@piece("brake_lever")
def _(B):
    lathe(B, [(0, 0), (.035, 0), (.035, .05), (0, .055)], (0, 0, 0), M_BRASS, 14); tube(B, [(0, 0, .03), (0, -.3, .06)], .013, M_BRASS, 8); lathe(B, [(0, 0), (.022, .01), (.026, .06), (.018, .11), (0, .12)], (0, -.27, .055), M_WAL, 12, Rm(math.pi / 2, "X"))


@piece("engine_bell")     # hangs from its trunnion at the origin
def _(B):
    lathe(B, [(.30, -.50), (.292, -.47), (.25, -.40), (.205, -.28), (.185, -.16), (.17, -.08), (.12, -.035), (.05, -.02), (.05, .03), (0, .035)], (0, 0, 0), M_BELLM, 44)
    lathe(B, [(0, -.06), (.1, -.07), (.15, -.12), (.17, -.28), (.22, -.40), (.262, -.48), (.30, -.50)][::1], (0, 0, 0), M_BLACK, 44)
    for z, r in ((-.43, .272), (-.40, .254), (-.12, .182)): lathe(B, [(r, z - .008), (r + .01, z), (r, z + .008)], (0, 0, 0), M_BELLM, 44)
    for i in range(3):      # the Mark: a ring with three notches
        a = -math.pi / 2 + (i - 1) * .22; d = Vector((math.cos(a), math.sin(a), 0)); B.box(d * .197 + Vector((0, 0, -.27)), (.02, .012, .07), M_BLACK, rot=Rm(a + math.pi / 2, "Z"))
    disc_x(B, -.3, 0, 0, [(.028, 0), (.028, .6)], M_BRASS, 1, 14); tube(B, [(0, 0, -.06), (0, 0, -.42)], .014, M_IRON, 8); lathe(B, [(0, -.52), (.04, -.5), (.05, -.46), (.03, -.41), (0, -.4)], (0, 0, 0), M_IRON, 14)
    B.box((.33, -.07, 0), (.03, .2, .03), M_BRASS)


@piece("tender")          # 5.4 m: water tank round a coal bunker with a shovelled path down the middle
def _(B):
    H = 2.7; W = 1.62
    B.box((0, 0, -.14), (3.3, 2 * H, .2), M_IRONB)
    for i in range(6): B.box((-.5 + .2 * i, 0, -.02), (.195, 2 * H, .05), M_DECK, uv_off=(i * .4, i * .2))
    for s in (1, -1):
        B.box((s * 1.12, 0, .62), (1.02, 2 * H, 1.26), M_WINE, grain=1, uv_off=(0, .29)); B.box((s * 1.12, 0, 1.27), (1.10, 2 * H + .06, .05), M_IRONB)
        for z in (.1, 1.12): B.box((s * (W + .015), 0, z), (.012, 2 * H - .2, .02), M_GOLD)
        for y in (-H + .1, H - .1): B.box((s * (W + .015), y, .61), (.012, .02, 1.02), M_GOLD)
        letters(B, "TOLLAND & EASTERN", (s * (W + .016), 0, .62), .36, M_GOLD, side_rot(s))
        for k in range(9): lathe(B, [(.016, 0), (.014, .012), (0, .016)], (s * W, -H + .35 + k * .6, 1.2), M_IRONB, 8, Rm(s * math.pi / 2, "Y"))
        nu, nv = 14, 44
        def p(i, j):
            u, v = i / nu, j / nv; x = .60 + 1.0 * u; y = -H + .15 + (2 * H - .3) * v
            h = 1.28 + .62 * math.sin(u * math.pi) ** .7 * (.45 + .55 * math.sin(v * math.pi)) + .17 * noise.noise(Vector((x * 5, y * 5, s * 9))) + .1 * noise.noise(Vector((x * 11, y * 11, s)))
            return Vector((s * x, y, max(1.26, h) if 0 < i < nu else 1.26))
        for i in range(nu):
            for j in range(nv):
                q = [p(i, j), p(i + 1, j), p(i + 1, j + 1), p(i, j + 1)]
                B.quad(q[::s], [(v.x * 1.1, v.y * 1.1) for v in q][::s], M_COALB)
        # The heap itself is only what shows between them: coal is lumps, split along flat faces.
        def lump(c, r):
            rot = Rm(R.uniform(0, 6.3), "Z") @ Rm(R.uniform(-1, 1), "X") @ Rm(R.uniform(-1, 1), "Y")
            t = [c + rot @ Vector((x * r * R.uniform(.55, 1.15), y * r * R.uniform(.55, 1.25), z * r * R.uniform(.45, .95))) for z in (-1, 1) for x, y in ((-1, -1), (1, -1), (1, 1), (-1, 1))]
            o = R.random() * 3
            for f in ((3, 2, 1, 0), (4, 5, 6, 7), (0, 1, 5, 4), (1, 2, 6, 5), (2, 3, 7, 6), (3, 0, 4, 7)): B.quad([t[a] for a in f], [(o, o), (o + r * 1.5, o), (o + r * 1.5, o + r * 1.5), (o, o + r * 1.5)], M_LUMP)
        for i in range(1, nu):
            for j in range(nv + 1):
                if R.random() < .12: continue
                c = (p(i, j) + p(i, min(j + 1, nv))) / 2; c.z += .01; c.x += R.uniform(-.03, .03); c.y += R.uniform(-.05, .05)
                lump(c, R.choice((.045, .055, .065, .08, .10)))
        for k in range(26):       # lumps spilled along the path
            c = Vector((s * (.36 + .22 * R.random()), R.uniform(-H, H), .02)); r = R.uniform(.03, .08)
            lump(c, r * .6)
    lathe(B, [(.3, 1.27), (.3, 1.34), (.33, 1.35), (.33, 1.38), (0, 1.42)], (-1.1, -H + .5, 0), M_IRONB, 24)


@piece("flatcar")
def _(B):
    n = 44
    for i in range(n): B.box((0, -8 + (i + .5) * 16 / n, -.03), (3.5, 16 / n - .008, .06), M_DECK, uv_off=(i * .37, i * .2))
    for s in (1, -1):
        B.box((s * 1.72, 0, -.19), (.16, 16, .30), M_OCHRE, grain=1, uv_off=(0, .36))
        for k in range(9): B.box((s * 1.83, -7.2 + k * 1.8, -.17), (.08, .16, .2), M_IRONB)
        letters(B, "TOLLAND & EASTERN   ·   ORE", (s * 1.803, 0, -.19), .19, M_CREAMP, side_rot(s))
    underframe(B, 16, False)
    for sy in (1, -1): B.box((0, sy * 7.95, -.17), (3.5, .14, .3), M_OCHRE, grain=0); B.box((0, sy * 8.25, -.42), (.2, .6, .2), M_IRONB)


@piece("gangplank")       # iron plate laid between two cars
def _(B): B.box((0, 0, .015), (1.3, 1.5, .02), M_IRONB); [B.box((x, 0, .03), (.03, 1.5, .012), M_IRONB) for x in (-.6, -.3, 0, .3, .6)]


@piece("ore_crate")
def _(B):
    for s in (1, -1):
        for k in range(4):
            B.box((s * .52, 0, .14 + .25 * k), (.035, 1.5, .235), M_PINE, uv_off=(k * .3, k * .2)); B.box((0, s * .75, .14 + .25 * k), (1.08, .035, .235), M_PINE, uv_off=(k * .5, k * .13))
        for t in (1, -1): B.box((s * .545, t * .68, .52), (.03, .1, 1.04), M_TRIM_DARK); B.box((s * .47, t * .775, .52), (.1, .03, 1.04), M_TRIM_DARK)
    for k in range(6): B.box((-.45 + .18 * k, 0, 1.05), (.172, 1.54, .035), M_PINE, uv_off=(k * .7, k * .2))
    for y in (-.4, .4): B.box((0, y, .53), (1.13, .035, 1.09), M_IRON)
    for s in (1, -1): letters(B, "TOLLAND FOUNDRY", (s * .541, 0, .62), .115, M_BLACK, side_rot(s), .001); letters(B, "CINDER SILVER", (s * .541, 0, .42), .085, M_BLACK, side_rot(s), .001)


# ---------------------------------------------------------------- furnishings
@piece("seat")            # a walk-over seat for two, 0.95 wide against the wall at +X, facing +Y
def _(B):
    W = .92
    for x in (.05, W - .05):
        tube(B, [(x, -.2, 0), (x, -.14, .22), (x, -.2, .40)], .02, M_IRON, 8); tube(B, [(x, .24, 0), (x, .14, .22), (x, .22, .40)], .02, M_IRON, 8); B.box((x, .02, .012), (.05, .56, .024), M_IRON)
    B.box((W / 2, .02, .385), (W, .5, .05), M_WAL)
    def cushion(c, rot, sx, sy, t):
        n, m = 12, 8
        def p(i, j):
            u, v = i / n, j / m; e = min(1, 6 * min(u, 1 - u), 6 * min(v, 1 - v)) ** .5
            return Vector(c) + rot @ Vector(((u - .5) * sx, (v - .5) * sy, t * (.35 + .65 * e) - .012 * abs(math.sin(u * math.pi * 6))))
        for i in range(n):
            for j in range(m): B.quad([p(i, j), p(i + 1, j), p(i + 1, j + 1), p(i, j + 1)], [(i / n * .7, j / m * .4), ((i + 1) / n * .7, j / m * .4), ((i + 1) / n * .7, (j + 1) / m * .4), (i / n * .7, (j + 1) / m * .4)], M_PLUSH).smooth = True
    cushion((W / 2, .03, .41), Matrix.Identity(3), W - .04, .47, .1)
    back = Rm(math.radians(78), "X")
    cushion((W / 2, -.25, .78), Rm(math.radians(-102 + 180), "X") @ Rm(math.pi, "Y"), W - .06, .46, .07); cushion((W / 2, -.25, .78), back @ Matrix.Identity(3), W - .06, .46, .05)
    B.box((W / 2, -.25, .78), (W - .02, .05, .5), M_WAL, rot=Rm(math.radians(8), "X"))
    tube(B, [(.02, -.30, 1.03), (W - .02, -.30, 1.03)], .02, M_BRASS, 10)
    for x in (.015, W - .015): tube(B, [(x, -.24, .62), (x, .0, .66), (x, .2, .62), (x, .24, .55), (x, .2, .40)], .016, M_IRON, 8)


@piece("luggage_rack")    # along the wall at +X, 1.3 long
def _(B):
    for y in (-.6, .6): tube(B, [(.36, y, -.1), (.2, y, -.04), (0, y, .05)], .012, M_BRASS, 8)
    for k in range(5): tube(B, [(.32 - k * .075, -.65, -.05 + k * .022), (.32 - k * .075, .65, -.05 + k * .022)], .008, M_BRASS, 6)
    tube(B, [(0, -.65, .05), (0, -.65, .14), (0, .65, .14), (0, .65, .05)], .008, M_BRASS, 6)


@piece("car_lamp")        # hangs from the origin
def _(B):
    tube(B, [(0, 0, 0), (0, 0, -.2)], .012, M_BRASS, 8); lathe(B, [(0, 0), (.09, 0), (.08, -.02), (.02, -.04)][::-1], (0, 0, 0), M_BRASS, 20)
    lathe(B, [(.02, -.2), (.1, -.24), (.17, -.30), (.165, -.31), (.05, -.25)], (0, 0, 0), M_BRASS, 28)
    lathe(B, [(.03, -.56), (.055, -.53), (.06, -.48), (.045, -.42), (.035, -.32)], (0, 0, 0), M_LAMPG, 18)
    lathe(B, [(0, -.68), (.02, -.67), (.075, -.63), (.085, -.58), (.05, -.555), (.03, -.55)], (0, 0, 0), M_BRASS, 22)
    for a in (0, math.pi): tube(B, [(math.cos(a) * .15, 0, -.30), (math.cos(a) * .16, 0, -.45), (math.cos(a) * .085, 0, -.58)], .007, M_BRASS, 6)


@piece("curtain")         # drawn to one side of a window, wall at +X, hanging from z 1.98
def _(B):
    n, m = 26, 10
    def p(i, j):
        u, v = i / n, j / m; w = .34 * (1 - .55 * math.sin(min(1, v * 1.5) * math.pi / 2) * (1 if v < .66 else 1 - (v - .66) * .9))
        return Vector((-.03 + .022 * math.sin(u * 30) * (1 - .3 * v), -.4 + u * w, 1.98 - .98 * v))
    for i in range(n):
        for j in range(m): B.quad([p(i, j), p(i, j + 1), p(i + 1, j + 1), p(i + 1, j)], [(i / n * .6, j / m), (i / n * .6, (j + 1) / m), ((i + 1) / n * .6, (j + 1) / m), ((i + 1) / n * .6, j / m)], M_CURT).smooth = True
    tube(B, [(-.03, -.43, 1.99), (-.03, .43, 1.99)], .009, M_BRASS, 8); B.box((-.03, -.33, 1.33), (.06, .17, .03), M_GOLD)


@piece("dining_table")    # against the wall at +X, laid for a Christmas supper nobody finished
def _(B):
    B.box((.46, 0, .72), (.94, .78, .035), M_OAK); tube(B, [(.16, 0, 0), (.16, 0, .7)], .03, M_IRON, 10); B.box((.16, 0, .015), (.3, .4, .03), M_IRON)
    n, m = 24, 20
    def p(i, j):
        x, y = -.04 + 1.0 * i / n, -.47 + .94 * j / m; ox, oy = max(0, .02 - x), max(0, abs(y) - .39); d = ox + oy
        return Vector((x + ox * .8, y - math.copysign(oy * .75, y), .742 - (d * 3.3 if d else 0) + .008 * math.sin(x * 40 + y * 30) * min(1, d * 20)))
    for i in range(n):
        for j in range(m): B.quad([p(i, j), p(i + 1, j), p(i + 1, j + 1), p(i, j + 1)], [(i / n, j / m), ((i + 1) / n, j / m), ((i + 1) / n, (j + 1) / m), (i / n, (j + 1) / m)], M_LINEN).smooth = True
    for y in (-.2, .2):
        lathe(B, [(0, 0), (.07, 0), (.12, .014), (.125, .018), (.115, .016), (.07, .006), (0, .006)], (.3, y, .744), M_CHINA, 28); lathe(B, [(.0, .006), (.05, .012), (.045, .035), (.02, .045), (0, .045)], (.29, y, .744), M_LEATHER, 12)
        for dy in (-.16, .16): B.box((.3, y + dy, .747), (.17, .012, .004), M_TIN)
        lathe(B, [(0, 0), (.034, 0), (.032, .004), (.006, .01), (.006, .07), (.03, .1), (.036, .14), (.031, .17), (.029, .17), (.033, .14), (.027, .105), (0, .08)], (.55, y * .8, .744), M_BOTTLES[2], 16)
    lathe(B, [(0, 0), (.05, 0), (.05, .01), (.015, .025), (.012, .1), (.024, .12), (.024, .13), (.011, .132), (.0105, .2), (0, .202)], (.72, 0, .744), M_BRASS, 16)
    bottle(B, .8, .22, .744)


@piece("dining_chair")
def _(B):
    B.box((0, 0, .45), (.42, .42, .03), M_WAL); B.box((0, 0, .48), (.38, .38, .04), M_PLUSH)
    for x in (-.17, .17):
        leg(B, x, .16, .44, M_WAL, .021); tube(B, [(x, -.17, 0), (x, -.18, .45), (x * 1.02, -.24, 1.0)], .019, M_WAL, 10)
    for z, h in ((.94, .11), (.62, .05)): B.box((0, -.225 if z > .8 else -.2, z), (.37, .025, h), M_WAL)
    B.box((0, -.215, .78), (.2, .03, .24), M_PLUSH)


@piece("mail_rack")       # pigeonholes over a sorting table, wall at +X
def _(B):
    L = 3.2
    B.box((.35, 0, .84), (.7, L, .05), M_OAK)
    for y in (-1.5, 0, 1.5):
        B.box((.12, y, .41), (.06, .06, .82), M_OAK); B.box((.62, y, .41), (.06, .06, .82), M_OAK)
    B.box((.62, 0, 1.52), (.02, L, 1.2), M_PINE)
    for k in range(7): B.box((.46, 0, .92 + k * .2), (.32, L, .014), M_PINE)
    for k in range(17): B.box((.46, -L / 2 + k * .2, 1.52), (.32, .012, 1.2), M_PINE)
    for a in range(16):
        for b in range(6):
            if R.random() < .62:
                for c in range(R.randint(1, 5)): B.box((.42 + R.uniform(-.05, .05), -L / 2 + .1 + a * .2 + R.uniform(-.02, .02), .932 + b * .2 + c * .009), (.2, .13, .006), R.choice([M_PAPERY, M_CHINA, M_LINEN, M_PAPERW]), rot=Rm(R.uniform(-.2, .2), "Z"))
    for k in range(18): B.box((.2 + R.uniform(-.15, .15), R.uniform(-1.4, 1.4), .87 + k * .0008), (.2, .13, .003), R.choice([M_PAPERY, M_CHINA, M_LINEN]), rot=Rm(R.uniform(0, 3), "Z"))


@piece("mail_sack")
def _(B):
    sack(B, 0, 0, 0, .82, .29, 4); letters(B, "U.S. MAIL", (0, -.262, .42), .09, M_BLACK, Matrix(((1, 0, 0), (0, 0, -1), (0, 1, 0))), .002)


@piece("strongbox")       # lid is its own piece
def _(B):
    B.box((0, 0, .26), (.86, .56, .48), M_IRONB)
    for x in (-.36, 0, .36): B.box((x, 0, .26), (.07, .585, .5), M_IRON)
    for z in (.04, .47): B.box((0, 0, z), (.885, .585, .05), M_IRON)
    B.box((0, -.292, .36), (.15, .02, .17), M_BRASS); lathe(B, [(0, 0), (.02, 0), (0, .004)], (0, -.303, .35), M_BLACK, 10, Rm(math.pi / 2, "X"))
    letters(B, "S. TOLLAND", (0, -.296, .17), .075, M_GOLD, Matrix(((1, 0, 0), (0, 0, -1), (0, 1, 0))), .002)


@piece("strongbox_lid")   # hinge at the origin, box in front (-Y)
def _(B):
    B.box((0, -.28, .03), (.89, .59, .06), M_IRONB)
    for x in (-.36, 0, .36): B.box((x, -.28, .035), (.07, .60, .075), M_IRON)


@piece("conductor_desk")  # wall at +Y, worked from -Y
def _(B):
    B.box((0, 0, .74), (1.1, .56, .04), M_OAK)
    for x in (-.4, .4): B.box((x, .02, .37), (.28, .48, .72), M_WAL); [B.box((x, -.23, .14 + k * .22), (.24, .02, .19), M_OAK, grain=0) for k in range(3)]; [lathe(B, [(.0, 0), (.012, 0), (.018, .02), (0, .025)], (x, -.24, .14 + k * .22), M_BRASS, 10, Rm(math.pi / 2, "X")) for k in range(3)]
    B.box((0, .2, 1.0), (1.1, .16, .5), M_WAL)
    for k in range(6): B.box((-.45 + .18 * k, .115, 1.05), (.014, .02, .36), M_OAK)
    B.box((0, .115, 1.24), (1.1, .03, .03), M_OAK); B.box((0, .115, .98), (1.1, .03, .02), M_OAK)
    B.box((-.08, -.08, .764), (.34, .25, .008), M_LEATHER); B.box((-.16, -.08, .773), (.155, .23, .012), M_PAPERW); B.box((0, -.08, .773), (.155, .23, .012), M_PAPERW)
    for k in range(11):
        for x in (-.16, 0): B.box((x, .015 - k * .019, .7795), (.12 * R.uniform(.6, 1), .0035, .0008), M_INK)
    lathe(B, [(0, 0), (.03, 0), (.034, .02), (.03, .045), (.014, .05), (.014, .062)], (.2, .03, .762), M_BOTTLES[3], 14)


@piece("ticket_punch")    # nickel nippers cast in cinder silver, 16 cm
def _(B):
    for s in (1, -1): tube(B, [(0, .0, 0), (s * .018, -.03, 0), (s * .03, -.07, 0), (s * .024, -.11, 0), (s * .03, -.13, 0)], .006, M_BELLM, 10); tube(B, [(0, 0, 0), (s * .010, .025, 0), (s * .006, .05, 0)], .007, M_BELLM, 10)
    lathe(B, [(0, -.011), (.012, -.011), (.012, .011), (0, .011)], (0, 0, 0), M_BRASS, 14); lathe(B, [(.011, -.012), (.014, 0), (.011, .012)], (0, .052, 0), M_BELLM, 14)


@piece("ticket")          # a strip of pasteboard, 4 x 10 cm
def _(B):
    B.box((0, 0, 0), (.045, .11, .0015), M_PAPERW)
    for s in (1, -1):
        rr = Matrix.Identity(3) if s > 0 else Rm(math.pi, "Y")
        letters(B, "No. 9", (0, .034, s * .0009), .014, M_INK, rr, .0002); letters(B, "DEC 24 1888", (0, .016, s * .0009), .0062, M_INK, rr, .0002); letters(B, "ONE PASSAGE", (0, -.036, s * .0009), .006, M_INK, rr, .0002)


@piece("telegram")
def _(B):
    n = 8
    f = lambda i, y: Vector((-.1 + .2 * i / n, y, .004 + .006 * math.sin(i / n * 7)))
    for i in range(n): B.quad([f(i, -.07), f(i + 1, -.07), f(i + 1, .07), f(i, .07)], [(0, 0)] * 4, M_PAPERW)
    letters(B, "WESTERN UNION", (0, .054, .013), .013, M_INK, None, .0002)
    for k, t in enumerate(("TRESTLE OUT AT COFFIN CREEK", "HOLD NO NINE AT TANK STOP", "ALL HANDS OFF")): letters(B, t, (0, .022 - k * .021, .013), .0098, M_INK, None, .0002)


@piece("pocket_watch")    # stopped at eleven fifty-nine
def _(B):
    lathe(B, [(0, 0), (.02, .001), (.026, .006), (.026, .010), (.023, .013)], (0, 0, 0), M_GOLD, 32); lathe(B, [(.0225, .0115), (0, .0115)], (0, 0, 0), M_CHINA, 32)
    for i in range(12):
        a = math.tau * i / 12; B.box((math.sin(a) * .0185, math.cos(a) * .0185, .0118), (.0012, .004, .0004), M_INK, rot=Rm(-a, "Z"))
    for a, l, w in ((math.radians(-.5), .011, .0018), (math.radians(-6), .016, .0011)): B.box((math.sin(a) * l / 2, math.cos(a) * l / 2, .0125), (w, l, .0004), M_INK, rot=Rm(-a, "Z"))
    lathe(B, [(.004, 0), (.005, .006), (0, .008)], (0, .026, .007), M_GOLD, 10, Rm(-math.pi / 2, "X"))
    for k in range(16): B.box((0.002 * math.sin(k * 2), .04 + k * .0075, .007), (.004, .008, .002) if k % 2 else (.002, .008, .004), M_GOLD)


@piece("doll")            # rag doll sitting, 34 cm
def _(B):
    lathe(B, [(.10, 0), (.105, .02), (.07, .1), (.045, .17), (.028, .19)], (0, 0, 0), M_DOLLC, 18); lathe(B, [(0, .185), (.03, .19), (.048, .225), (.046, .26), (.025, .29), (0, .295)], (0, 0, 0), M_SKINP, 18)
    lathe(B, [(.05, .235), (.053, .26), (.03, .295), (0, .302)], (0, .008, 0), M_WAL, 16)
    for s in (1, -1):
        tube(B, [(s * .04, 0, .16), (s * .085, -.03, .11), (s * .08, -.06, .07)], .012, M_DOLLC, 8); tube(B, [(s * .04, -.05, .02), (s * .045, -.17, .015)], .015, M_LINEN, 8); B.box((s * .045, -.185, .02), (.025, .03, .04), M_BLACK); B.box((s * .017, -.045, .245), (.008, .004, .008), M_BLACK)


@piece("carpet_bag")
def _(B):
    n, m = 18, 10
    def p(i, j):
        a = math.tau * i / n; v = j / m; k = 1 - .45 * v ** 2
        c, s = math.cos(a), math.sin(a); return Vector((math.copysign(abs(c) ** .6, c) * .27, math.copysign(abs(s) ** .6, s) * .13 * k, v * .3))
    for i in range(n):
        for j in range(m): B.quad([p(i, j), p(i + 1, j), p(i + 1, j + 1), p(i, j + 1)], [(i / n * 1.4, j / m * .4), ((i + 1) / n * 1.4, j / m * .4), ((i + 1) / n * 1.4, (j + 1) / m * .4), (i / n * 1.4, (j + 1) / m * .4)], M_BLANKET).smooth = True
    B.quad([p(i, m) for i in range(n)], [(0, 0)] * n, M_BLANKET); B.box((0, 0, .305), (.52, .03, .03), M_LEATHER)
    for s in (1, -1): tube(B, [(-.1, s * .02, .31), (-.08, s * .03, .38), (.08, s * .03, .38), (.1, s * .02, .31)], .009, M_LEATHER, 8)


@piece("signal_lantern")  # conductor's red lamp, hangs from its bail at the origin
def _(B):
    tube(B, [(.075 * math.cos(t), 0, -.10 + .10 * math.sin(t)) for t in [math.pi * k / 14 for k in range(15)]], .004, M_BRASS, 8)
    lathe(B, [(.0, -.09), (.04, -.095), (.05, -.12), (.075, -.13), (.072, -.14)], (0, 0, 0), M_BRASS, 24); lathe(B, [(.045, -.275), (.06, -.25), (.064, -.21), (.055, -.16), (.045, -.14)], (0, 0, 0), M_REDG, 24)
    lathe(B, [(0, -.33), (.075, -.33), (.078, -.31), (.07, -.285), (.05, -.275)], (0, 0, 0), M_BRASS, 24)
    for k in range(6): a = math.tau * k / 6; tube(B, [(math.cos(a) * .072, math.sin(a) * .072, -.13), (math.cos(a) * .078, math.sin(a) * .078, -.21), (math.cos(a) * .073, math.sin(a) * .073, -.29)], .003, M_BRASS, 6)
    for z in (-.18, -.235): lathe(B, [(.077, z - .003), (.08, z), (.077, z + .003)], (0, 0, 0), M_BRASS, 24)


@piece("brake_club")      # hickory, grip at the origin, 0.9 m up
def _(B): lathe(B, [(0, -.14), (.026, -.135), (.028, -.1), (.021, -.02), (.022, .2), (.03, .5), (.036, .72), (.034, .77), (0, .785)], (0, 0, 0), M_OAK, 16); lathe(B, [(.0365, .60), (.039, .62), (.039, .72), (.037, .74)], (0, 0, 0), M_IRON, 16)


@piece("speaking_tube")   # brass mouthpiece on the wall at +X
def _(B): tube(B, [(.0, 0, 1.0), (0, 0, .1), (-.03, 0, 0), (-.1, 0, -.01)], .018, M_BRASS, 12); lathe(B, [(.016, 0), (.02, .03), (.05, .07), (.055, .075), (.046, .07), (.014, .035)], (-.09, 0, -.01), M_BRASS, 22, Rm(-math.pi / 2, "Y")); B.box((.005, 0, .3), (.02, .12, .05), M_BRASS)


@piece("telephone")       # Wren's wall telephone, wall at +Y
def _(B):
    B.box((0, -.02, 0), (.24, .04, .66), M_OAK); B.box((0, -.09, .12), (.2, .13, .24), M_WAL); B.box((0, -.1, -.17), (.21, .17, .2), M_OAK); B.box((0, -.13, -.055), (.24, .24, .02), M_OAK, rot=Rm(.35, "X"))
    for s in (1, -1): lathe(B, [(0, .035), (.03, .03), (.042, .012), (.044, 0)][::-1], (s * .05, -.04, .29), M_BRASS, 18, Rm(math.pi / 2, "X"))
    lathe(B, [(.02, 0), (.022, .06), (.04, .1), (.045, .105), (.034, .1), (0, .06)], (0, -.155, .10), M_BLACK, 20, Rm(math.pi / 2, "X"))
    tube(B, [(.1, -.09, .14), (.15, -.09, .14), (.15, -.09, .09)], .006, M_TIN, 8); tube(B, [(-.1, -.09, .17), (-.135, -.09, .17), (-.135, -.12, .19)], .006, M_BRASS, 8)
    lathe(B, [(.012, -.1), (.016, -.09), (.018, .02), (.03, .05), (.034, .055), (0, .05)][::1], (-.135, -.12, .1), M_BLACK, 16)
    tube(B, [(-.135, -.12, .0), (-.17, -.12, -.12), (-.13, -.1, -.24), (-.07, -.1, -.2)], .005, M_BLOODCORD, 6)


# ---------------------------------------------------------------- the line
def track_bed(B, L, ballast=True, seed=1):
    rr = random.Random(seed); n = int(L / .62)
    for i in range(n):
        y = -L / 2 + (i + .5) * L / n
        B.box((rr.uniform(-.04, .04), y, RAIL - .235), (2.9, .24, .17), M_TIE, rot=Rm(rr.uniform(-.03, .03), "Z"), uv_off=(rr.random() * 3, rr.random()), rough=.012, seed=i)
        for s in (1, -1): B.box((s * GAUGE, y, RAIL - .147), (.24, .17, .012), M_RAIL)
    for s in (1, -1):
        pr = [(-.075, 0), (-.07, .02), (-.016, .035), (-.016, .095), (-.036, .105), (-.036, .14), (.036, .14), (.036, .105), (.016, .095), (.016, .035), (.07, .02), (.075, 0)]
        sweep(B, [(s * GAUGE + x, RAIL - .14 + z) for x, z in pr[::-1]], -L / 2, L / 2, M_RAIL, 1, False, flip=True)
        sweep(B, [(s * GAUGE + x, RAIL + .0008) for x in (.032, -.032)], -L / 2, L / 2, M_STEEL, 1, False, flip=True)
    if ballast:
        pr = [(-3.0, RAIL - .95), (-2.35, RAIL - .5), (-1.75, RAIL - .24), (-1.3, RAIL - .20), (-.6, RAIL - .22), (0, RAIL - .20), (.6, RAIL - .22), (1.3, RAIL - .20), (1.75, RAIL - .24), (2.35, RAIL - .5), (3.0, RAIL - .95)]
        m = int(L / .35)
        def p(i, j):
            x, z = pr[i]; y = -L / 2 + L * j / m; yy = y if 0 < j < m else 0       # the ends match so sections butt together
            return Vector((x, y, z + (.05 * noise.noise(Vector((x * 3, yy * 3, 7))) if 0 < i < len(pr) - 1 else 0)))
        for i in range(len(pr) - 1):
            for j in range(m):
                q = [p(i, j), p(i + 1, j), p(i + 1, j + 1), p(i, j + 1)]; B.quad(q, [(v.x * .5, v.y * .5) for v in q], M_BALLAST).smooth = True


@piece("track_20")
def _(B): track_bed(B, 20)


def bent(B, y, H, cut=None):
    top = RAIL - .9; bot = top - H
    B.box((0, y, top + .15), (4.0, .36, .32), M_BEAM)
    for s in (1, -1):
        for x0, sl in ((.55, .05), (1.5, .16)):
            a, b = Vector((s * x0, y, top)), Vector((s * (x0 + H * sl), y, bot)); d = b - a
            B.box((a + b) / 2, (.32, .32, d.length), M_BEAM, rot=(-d).normalized().to_track_quat("Z", "Y").to_matrix(), grain=2, uv_off=(s, x0))
    for k in range(3):
        z = top - H * (k + 1) / 3.2; w = 1.5 + (top - z) * .16
        B.box((0, y, z), (2 * w + .5, .44, .24), M_BEAM)
        z2 = z + H / 3.2 - .2; w2 = 1.5 + (top - z2) * .16
        for s in (1, -1):
            a, b = Vector((-s * w, y + s * .2, z)), Vector((s * w2, y + s * .2, z2)); d = b - a
            B.box((a + b) / 2, (d.length, .1, .22), M_BEAM, rot=Rm(-math.atan2(d.z, d.x), "Y"))


@piece("trestle_20")      # deck and four bents, 14 m tall
def _(B):
    track_bed(B, 20, False, 4)
    for x in (-.95, -.6, .6, .95): B.box((x, 0, RAIL - .52), (.3, 20, .4), M_BEAM, uv_off=(x, x))
    for s in (1, -1): B.box((s * 1.55, 0, RAIL - .08), (.18, 20, .16), M_BEAM)
    for y in (-7.5, -2.5, 2.5, 7.5): bent(B, y, 14)
    for y in (-5, 0, 5):
        for z0, z1 in ((-3.4, -7.6), (-8.4, -13)):
            for s in (1, -1): B.box((s * (1.6 + abs(z0 + z1) / 2 * .13), y, (z0 + z1) / 2), (.12, 6.4, .24), M_BEAM, rot=Rm(s * .68, "X"))


@piece("trestle_broken")  # the last standing span; it ends in the air at +Y 0
def _(B):
    track_L = 14
    for i in range(22):
        y = -track_L + .3 + i * .62
        B.box((0, y, RAIL - .235), (2.9, .24, .17), M_TIE, rot=Rm(R.uniform(-.05, .05) * (1 + (i > 17) * 4), "Z"), uv_off=(i, 0), rough=.012, seed=i)
    for x in (-.95, -.6, .6, .95):
        e = R.uniform(-1.2, .2); B.box((x, (-track_L + e) / 2, RAIL - .52), (.3, track_L + e, .4), M_BEAM, uv_off=(x, x))
    for s in (1, -1):      # rails twisted out over the drop
        pts = [Vector((s * GAUGE, -track_L, RAIL - .07)), Vector((s * GAUGE, 0, RAIL - .07)), Vector((s * GAUGE + .05, 1.4, RAIL - .16)), Vector((s * GAUGE + .2 * s, 2.8, RAIL - .55)), Vector((s * GAUGE + .55 * s, 4.0, RAIL - 1.3 - (s > 0) * .5))]
        tube(B, pts, .06, M_RAIL, 6)
    for y in (-11.5, -6.5, -1.5): bent(B, y, 14)
    for k in range(9):
        a = Vector((R.uniform(-1.6, 1.6), R.uniform(-.8, .6), RAIL - .6 - R.uniform(0, 1.6))); d = Vector((R.uniform(-.4, .4), R.uniform(.2, .9), R.uniform(-1.6, -.2))) * R.uniform(.8, 1.8)
        B.box(a + d / 2, (.16, .16, d.length), M_BEAM, rot=d.normalized().to_track_quat("Z", "Y").to_matrix(), grain=2)


TUN = [(-3.0, RAIL - 1.0), (-3.0, 1.4)] + [(-3.0 * math.cos(math.pi * i / 16), 1.4 + 2.9 * math.sin(math.pi * i / 16)) for i in range(1, 16)] + [(3.0, 1.4), (3.0, RAIL - 1.0)]


@piece("tunnel_20")
def _(B):
    n = 10
    def p(i, j, x, z):
        y = -10 + 2 * j; k = .0 if j in (0, n) else 1
        a = .22 * noise.noise(Vector((x * .9, y * .8, z * .9))) * k; return Vector((x * (1 + a * .25), y, z + a * .5))
    d = 0
    for i in range(len(TUN) - 1):
        (x0, z0), (x1, z1) = TUN[i], TUN[i + 1]; l = math.hypot(x1 - x0, z1 - z0)
        for j in range(n): B.quad([p(i, j, x0, z0), p(i, j, x1, z1), p(i, j + 1, x1, z1), p(i, j + 1, x0, z0)][::-1], [(j, d * .5), (j, (d + l) * .5), (j + 1, (d + l) * .5), (j + 1, d * .5)][::-1], M_BRICK)
        d += l
    for y in (-7.5, -2.5, 2.5, 7.5):
        for s in (1, -1): B.box((s * 2.8, y, .1), (.28, .3, 4.0), M_BEAM)
        for i in range(8):
            a, b = [math.pi * (i + k) / 8 for k in (0, 1)]; pa, pb = Vector((2.82 * math.cos(a), y, 1.6 + 2.45 * math.sin(a))), Vector((2.82 * math.cos(b), y, 1.6 + 2.45 * math.sin(b))); dd = pb - pa
            B.box((pa + pb) / 2, (dd.length + .1, .28, .26), M_BEAM, rot=Rm(-math.atan2(dd.z, dd.x), "Y"))


@piece("tunnel_portal")
def _(B):
    ins = TUN; outer = [(x * 1.0 + math.copysign(.75, x) if x else 0, z if z < 0 else z + .75 * max(0, (z - 1.0) / 3.3)) for x, z in TUN]
    for y, f in ((-.5, 1), (.5, -1)):
        for i in range(len(ins) - 1):
            q = [ins[i], ins[i + 1], outer[i + 1], outer[i]]; B.quad([Vector((x, y, z)) for x, z in q][::f], [(x * .5, z * .5) for x, z in q][::f], M_BRICK)
    sweep(B, outer, -.5, .5, M_BRICK, 1, False); sweep(B, ins, -.5, .5, M_BRICK, 1, False, True)
    B.box((0, 0, 4.75), (1.3, 1.1, .9), M_STONE); letters(B, "1884", (0, -.56, 4.75), .34, M_BLACK, Matrix(((1, 0, 0), (0, 0, -1), (0, 1, 0))), .004); letters(B, "1884", (0, .56, 4.75), .34, M_BLACK, Matrix(((-1, 0, 0), (0, 0, 1), (0, 1, 0))), .004)


@piece("halt")            # Red Hollow halt: platform along the track on the +X side, shelter behind. Deck top z 0
def _(B):
    L = 15
    n = 50
    for i in range(n): B.box((4.2, -L / 2 + (i + .5) * L / n, -.03), (4.3, L / n - .01, .06), M_DECK, uv_off=(i * .37, i * .2))
    for x in (2.2, 4.2, 6.2):
        B.box((x, 0, -.2), (.2, L, .26), M_TRIM_DARK)
        for k in range(7): B.box((x, -L / 2 + .4 + k * 2.36, -.95), (.24, .24, 1.4), M_BEAM)
    # Shelter: back wall, two ends, shingled roof on posts, a bench, the station board.
    W = Wall((6.25, -3.2, 0), (0, 1, 0))
    for k in range(17): B.box((6.2, 0, .08 + k * .155), (.05, 6.4, .15), PAINTS["bone"], uv_off=(k * .2, k / 14))
    B.box((6.235, 0, 1.33), (.02, 6.4, 2.66), M_TRIM_DARK)      # tarred sheathing: no daylight between the boards
    for sy in (1, -1):
        B.box((5.5, sy * 3.215, 1.33), (1.4, .02, 2.66), M_TRIM_DARK)
        for k in range(17): B.box((5.5, sy * 3.18, .08 + k * .155), (1.4, .05, .15), PAINTS["bone"], uv_off=(k * .3, k / 14))
        B.box((4.82, sy * 3.18, 1.35), (.12, .12, 2.7), M_TRIM_DARK); B.box((4.0, sy * 3.1, 1.3), (.13, .13, 2.6), M_TRIM_DARK)
        B.box((4.0, sy * 2.75, 2.3), (.09, .9, .09), M_TRIM_DARK, rot=Rm(sy * .8, "X"))
    B.box((4.0, 0, 2.62), (.14, 7.0, .16), M_TRIM_DARK)
    for j in range(9):
        t = j / 9; x = 3.55 + 3.1 * t; z = 2.62 + .5 * t
        B.box((x + .17, 0, z + .1), (.42, 7.3, .045), M_ROOF_WOOD, rot=Rm(-.16 - .05, "Y"), uv_off=(j * .3, j * .2))
    B.box((5.1, 0, 2.70), (3.0, 7.0, .04), M_TRIM_DARK, rot=Rm(-.16, "Y"))
    for y in (-.9, .9): B.box((5.85, y, .22), (.4, .08, .44), M_OAK)
    B.box((5.85, 0, .46), (.46, 2.3, .05), M_OAK); B.box((6.1, 0, .78), (.05, 2.3, .3), M_OAK)
    B.box((3.94, 0, 2.28), (.05, 2.9, .44), M_SIGN); letters(B, "RED HOLLOW", (3.905, 0, 2.28), .3, M_CREAMP, SIDE_L)
    for s in (1, -1): B.box((3.9, s * 1.42, 2.28), (.05, .05, .5), M_CREAMP)
    for sy in (1, -1):
        for k in range(5): B.box((4.2, sy * (L / 2 + .15 + k * .28), -.2 - k * .26), (1.6, .3, .06), M_DECK)
        for s in (1, -1): B.box((4.2 + s * .84, sy * (L / 2 + .7), -.72), (.08, 1.9, .24), M_TRIM_DARK, rot=Rm(-sy * .75, "X"))


@piece("halt_snow")
def _(B):
    n, m = 26, 60
    def p(i, j):
        x, y = 2.15 + 4.1 * i / n, -7.4 + 14.8 * j / m
        cl = min(1, max(0, 1 - (x - 2.2) / 1.2) * 1.0 + (abs(y) > 3.4) * .8 + (.6 if x < 3.9 else 0)); h = .015 + .085 * cl * (.6 + .5 * noise.noise(Vector((x * 1.2, y * .8, 2))))
        if i in (0, n) or j in (0, m): h = .0
        return Vector((x, y, h))
    for i in range(n):
        for j in range(m): q = [p(i, j), p(i + 1, j), p(i + 1, j + 1), p(i, j + 1)]; B.quad(q, [(v.x * .5, v.y * .5) for v in q], M_SNOW).smooth = True
    def r(i, j):
        t, y = i / 12, -3.72 + 7.44 * j / 30; e = min(1, 8 * min(t, 1 - t), 10 * min(j / 30, 1 - j / 30)); return Vector((3.42 + 3.4 * t, y, 2.68 + .55 * t + .05 + (.13 + .04 * noise.noise(Vector((t * 4, y, 5)))) * e ** .5))
    for i in range(12):
        for j in range(30): q = [r(i, j), r(i + 1, j), r(i + 1, j + 1), r(i, j + 1)]; B.quad(q, [(v.x * .5, v.y * .5) for v in q], M_SNOW).smooth = True


@piece("semaphore")
def _(B):
    lathe(B, [(.13, -1.6), (.12, 0), (.08, 5.6), (.1, 5.62), (0, 5.9)], (0, 0, 0), M_TRIM_LIGHT, 14)
    B.box((-.75, 0, 5.1), (1.3, .04, .24), M_REDW, rot=Rm(0, "Y")); B.box((-1.15, -.022, 5.1), (.12, .01, .24), M_CREAMP); lathe(B, [(0, 0), (.1, .01), (.1, .12), (0, .13)], (.14, -.06, 5.08), M_REDG, 18, Rm(math.pi / 2, "X"))
    for k in range(16): B.box((0, .16, -1.0 + k * .36), (.3, .03, .03), M_IRON)


@piece("conductor_cap")   # sits on the head: origin at the crown of the skull, front toward -Y
def _(B):
    lathe(B, [(.106, -.045), (.108, -.02), (.108, .045), (.113, .05)], (0, 0, 0), M_NAVY, 40); lathe(B, [(.113, .05), (.111, .056), (.0, .064)], (0, .0, 0), M_NAVY, 40)
    for z in (-.035, .035): lathe(B, [(.1085, z - .004), (.111, z), (.1085, z + .004)], (0, 0, 0), M_GOLD, 40)
    n = 20
    for i in range(n):
        a, b = [-math.pi / 2 + math.radians(-68 + 136 * (i + k) / n) for k in (0, 1)]; q = lambda t, r, z: Vector((math.cos(t) * r, math.sin(t) * r, z)); d = lambda t: .058 * math.cos((t + math.pi / 2) * 1.25) ** .6
        for z, f in ((-.040, 1), (-.046, -1)): B.quad([q(a, .107, z), q(b, .107, z), q(b, .107 + d(b), z - .022 * d(b) / .058), q(a, .107 + d(a), z - .022 * d(a) / .058)][::-f], [(0, 0)] * 4, M_PATENT).smooth = True
    B.box((0, -.112, .002), (.09, .006, .03), M_BRASS); letters(B, "CONDUCTOR", (0, -.1155, .002), .0135, M_BLACK, Matrix(((1, 0, 0), (0, 0, -1), (0, 1, 0))), .0006)


for r in OUT_ROOTS: r.location = (0, 0, 0)
bpy.ops.object.select_all(action="SELECT")
P = os.path.join(OUT, "number_nine.glb")
bpy.ops.export_scene.gltf(filepath=P, export_format="GLB", use_selection=True, export_image_format="JPEG", export_jpeg_quality=82, export_apply=True)
print("EXPORTED", len(OUT_ROOTS), os.path.getsize(P) // 1024, "KB")
