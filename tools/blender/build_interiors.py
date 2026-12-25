"""Furniture and fittings for Red Hollow's open buildings (saloon, general store, jail), headless:

  blender -b --factory-startup -P tools/blender/build_interiors.py -- <project_dir>

Writes assets/models/town/interiors.glb, one root per piece: origin on the floor, front toward
Blender -Y (Godot +Z). Turned legs, bottles and lamps are lathed; boards carry real wood grain.
Uses the materials and geometry kernel of build_town.py.
"""
import os, sys
_here = os.path.dirname(os.path.abspath(__file__))
exec(compile(open(os.path.join(_here, "build_town.py"), encoding="utf-8").read().split("# ---------------------------------------------------------------- build all")[0], "build_town.py", "exec"))

R = random.Random(1891)
M_OAK = pbr("polished_oak", "old_wood_floor", (0.50, 0.33, 0.22), 0.9)
M_WAL = pbr("walnut", "old_wood_floor", (0.27, 0.17, 0.12), 0.8)
M_PINE = pbr("pine", "raw_plank_wall", (0.80, 0.66, 0.50), 0.8)
M_SACK = pbr("sackcloth", "rough_linen", (0.62, 0.52, 0.38), 0.5)
M_BLANKET = pbr("wool_blanket", "rough_linen", (0.34, 0.16, 0.13), 0.6)
M_RUST = pbr("stove_iron", "metal_plate_02", (0.16, 0.14, 0.13), 0.4, 0.8)
M_FELT = pbr("green_felt", "rough_linen", (0.10, 0.22, 0.13), 0.3)
M_CLOTHS = [pbr("bolt_%d" % i, "rough_linen", c, 0.4) for i, c in enumerate([(0.30, 0.10, 0.09), (0.16, 0.22, 0.32), (0.58, 0.50, 0.38), (0.20, 0.25, 0.17)])]
M_PAPERY = flat("old_paper", (0.55, 0.45, 0.29), 0.9)
M_INK = flat("print_ink", (0.035, 0.028, 0.022), 0.9)
M_IVORY = flat("ivory", (0.62, 0.54, 0.40), 0.35)
M_MIRROR = flat("old_mirror", (0.32, 0.30, 0.27), 0.12, 1.0)
M_CHINA = flat("china", (0.60, 0.57, 0.50), 0.25)
M_TIN = flat("tin", (0.32, 0.31, 0.29), 0.4, 0.9)
M_BOTTLES = [flat("glass_%d" % i, c, 0.08) for i, c in enumerate([(0.09, 0.035, 0.012), (0.02, 0.06, 0.03), (0.16, 0.13, 0.09), (0.03, 0.045, 0.07)])]
M_LABELS = [flat("label_%d" % i, c, 0.85) for i, c in enumerate([(0.50, 0.40, 0.24), (0.36, 0.09, 0.06), (0.10, 0.18, 0.16)])]
M_FLAMEGLASS = flat("lamp_glow_glass", (0.9, 0.6, 0.3), 0.2, 0.0, (1.0, 0.55, 0.22), 3.0)
OUT_ROOTS = []


def lathe(B, prof, at, mat, seg=16, rot=None):
    """Turned piece: (radius, height) pairs bottom to top, smooth shaded."""
    at = Vector(at); rot = rot or Matrix.Identity(3)
    pt = lambda r, z, i: at + rot @ Vector((math.cos(math.tau * i / seg) * r, math.sin(math.tau * i / seg) * r, z))
    vtot = 0.0
    for (r0, z0), (r1, z1) in zip(prof[:-1], prof[1:]):
        step = math.hypot(r1 - r0, z1 - z0)
        for i in range(seg):
            pts = [pt(r0, z0, i), pt(r0, z0, i + 1), pt(r1, z1, i + 1), pt(r1, z1, i)]
            uv = [(vtot * .5, i / seg), (vtot * .5, (i + 1) / seg), ((vtot + step) * .5, (i + 1) / seg), ((vtot + step) * .5, i / seg)]
            if r0 < 1e-5: pts, uv = pts[1:], uv[1:]
            elif r1 < 1e-5: pts, uv = pts[:3], uv[:3]
            B.quad(pts, uv, mat).smooth = True
        vtot += step


def leg(B, x, y, h, mat, r=0.035):
    lathe(B, [(0, 0), (r * .8, 0), (r, .03), (r * .55, .06), (r * .8, h * .3), (r * 1.25, h * .42), (r * .6, h * .5), (r * 1.05, h * .62), (r * .7, h * .74), (r * 1.3, h * .8), (r * 1.3, h)], (x, y, 0), mat, 12)


def bottle(B, x, y, z, k=None):
    k = R.random() if k is None else k
    r, h = .034 + .012 * k, .22 + .1 * R.random()
    g = R.choice(M_BOTTLES)
    lathe(B, [(0, 0), (r * .92, 0), (r, .012), (r, h * .58), (r * .86, h * .66), (r * .38, h * .78), (r * .34, h * .95), (r * .46, h * .955), (r * .46, h), (0, h)], (x, y, z), g, 12)
    lathe(B, [(r * 1.015, h * .16), (r * 1.015, h * .48)], (x, y, z), R.choice(M_LABELS), 12)
    lathe(B, [(r * .3, h), (r * .32, h + .018), (0, h + .02)], (x, y, z), M_PINE, 8)


def tumbler(B, x, y, z):
    lathe(B, [(0, .004), (.026, .004), (.026, 0), (.031, .075), (.028, .075), (.024, .012), (0, .012)], (x, y, z), M_BOTTLES[2], 12)


def tin(B, x, y, z, r=.04, h=.11):
    lathe(B, [(0, 0), (r, 0), (r * 1.04, .005), (r, .01), (r, h - .01), (r * 1.04, h - .005), (r, h), (0, h - .003)], (x, y, z), M_TIN, 14)
    lathe(B, [(r * 1.01, .015), (r * 1.01, h - .015)], (x, y, z), R.choice(M_LABELS), 14)


def jar(B, x, y, z):
    r = .055
    lathe(B, [(0, 0), (r, 0), (r * 1.05, .02), (r * 1.05, .13), (r * .7, .16), (r * .72, .17)], (x, y, z), M_BOTTLES[2], 14)
    lathe(B, [(r * .8, .17), (r * .8, .19), (r * .2, .2), (r * .25, .215), (0, .22)], (x, y, z), M_BRASS, 12)


def sack(B, x, y, z=0.0, h=.62, w=.24, seed=0):
    n, m = 20, 14
    def p(i, j):
        t, a = j / m, math.tau * i / n
        r = w * (1 - .16 * (2 * t - .75) ** 4 - (.62 * max(0, t - .84) / .16)) * (1 + .1 * noise.noise(Vector((math.cos(a) * 1.4 + seed, math.sin(a) * 1.4, t * 3))))
        return Vector((x + r * 1.12 * math.cos(a), y + r * .86 * math.sin(a), z + h * t))
    for j in range(m):
        for i in range(n):
            B.quad([p(i, j), p(i + 1, j), p(i + 1, j + 1), p(i, j + 1)], [(i / n * 1.5, j / m * .7), ((i + 1) / n * 1.5, j / m * .7), ((i + 1) / n * 1.5, (j + 1) / m * .7), (i / n * 1.5, (j + 1) / m * .7)], M_SACK).smooth = True


def piece(name):
    def deco(fn):
        B = Builder(name + "_mesh")
        fn(B)
        o = B.finish()
        root = bpy.data.objects.new(name, None)
        bpy.context.scene.collection.objects.link(root)
        o.parent = root
        root.location = (len(OUT_ROOTS) * 6.0, 0, 0)
        OUT_ROOTS.append(root)
        print("PIECE", name, len(o.data.polygons))
        return fn
    return deco


def panel_front(B, x0, x1, y, z0, z1, n, mat, out=-1):
    """Raised-and-fielded panels along a counter front."""
    w = (x1 - x0) / n
    for i in range(n):
        a, b = x0 + w * i, x0 + w * (i + 1)
        for c, s in (((a + b) / 2, (w, .05, .1)),):
            B.box((c, y, z0 + .05), s, mat); B.box((c, y, z1 - .05), s, mat)
        B.box((a + .045, y, (z0 + z1) / 2), (.09, .052, z1 - z0), mat)
        B.box((b - .045, y, (z0 + z1) / 2), (.09, .052, z1 - z0), mat)
        B.box(((a + b) / 2, y - out * .018, (z0 + z1) / 2), (w - .16, .02, z1 - z0 - .18), mat, grain=2)
        B.box(((a + b) / 2, y - out * .002, (z0 + z1) / 2), (w - .3, .03, z1 - z0 - .34), mat, grain=2)


@piece("bar")
def _(B):
    L = 5.6
    B.box((0, .3, .5), (L, .56, .98), M_WAL)
    panel_front(B, -L / 2, L / 2, -.02, .12, .98, 7, M_OAK)
    B.box((0, -.04, .06), (L + .04, .1, .12), M_WAL)
    for z, w, t in ((1.0, .74, .03), (1.035, .82, .045), (1.075, .78, .035)):
        B.box((0, .24, z), (L + .16, w, t), M_OAK, uv_off=(z, z))
    for i in range(8):
        x = -L / 2 + L * i / 7
        lathe(B, [(.045, .12), (.05, .2), (.03, .25), (.042, .6), (.03, .82), (.055, .88), (.055, .98)], (x, -.07, 0), M_WAL, 12)
    tube(B, [(-L / 2 + .05, -.22, .2), (L / 2 - .05, -.22, .2)], .022, M_BRASS, 12)
    for i in range(6):
        x = -L / 2 + .2 + (L - .4) * i / 5
        tube(B, [(x, -.22, .2), (x, -.03, .2)], .012, M_BRASS, 8); lathe(B, [(.03, -.03), (.034, 0), (.03, .03)], (x, -.22, .2), M_BRASS, 10)
    for i in range(5):
        tumbler(B, -2.1 + i * .95 + R.uniform(-.2, .2), .02 + R.uniform(0, .2), 1.093)
    for x in (-1.6, .7, 2.2): bottle(B, x, .3, 1.093)


@piece("backbar")
def _(B):
    L = 5.2
    B.box((0, 0, .45), (L, .46, .9), M_WAL)
    panel_front(B, -L / 2, L / 2, -.25, .05, .9, 6, M_OAK)
    B.box((0, -.02, .92), (L + .08, .54, .05), M_OAK)
    B.box((0, .2, 1.75), (L, .04, 1.62), M_WAL)
    B.box((0, .172, 1.68), (1.9, .012, 1.14), M_MIRROR)
    for x, w in ((-.99, .09), (.99, .09)): B.box((x, .16, 1.68), (w, .06, 1.3), M_OAK)
    for z in (1.07, 2.29): B.box((0, .16, z), (2.07, .06, .09), M_OAK)
    for x in (-L / 2 + .08, -1.12, 1.12, L / 2 - .08):
        lathe(B, [(.06, .95), (.07, 1.0), (.04, 1.05), (.055, 1.2), (.046, 1.9), (.06, 2.2), (.04, 2.26), (.075, 2.33), (.075, 2.38)], (x, .02, 0), M_OAK, 14)
    B.box((0, .06, 2.43), (L + .1, .36, .1), M_OAK); B.box((0, .03, 2.51), (L + .22, .44, .06), M_WAL)
    for sgn in (-1, 1):
        for z in (1.28, 1.64, 2.0):
            B.box((sgn * 1.83, .06, z), (1.36, .24, .03), M_OAK)
            x = -.6
            while x < .62:
                bottle(B, sgn * 1.83 + x, .05 + R.uniform(-.04, .05), z + .015); x += R.uniform(.1, .2)
    for i in range(14): bottle(B, -2.4 + i * .36 + R.uniform(-.05, .05), R.uniform(-.1, .1), .945)


@piece("piano")
def _(B):
    W = 1.5
    B.box((0, .22, .62), (W, .42, 1.24), M_WAL); B.box((0, .2, 1.26), (W + .08, .52, .05), M_WAL)
    for x in (-W / 2 + .05, W / 2 - .05):
        B.box((x, -.12, .66), (.1, .4, .2), M_WAL); B.box((x, -.12, .05), (.12, .44, .1), M_WAL)
        leg(B, x, -.27, .58, M_WAL, .045)
    B.box((0, -.13, .63), (W - .1, .36, .06), M_WAL); B.box((0, .02, .84), (W - .2, .03, .16), M_WAL)
    n = 36; kw = (W - .24) / n
    for i in range(n):
        x = -W / 2 + .12 + kw * (i + .5)
        if i in (7, 22): continue
        B.box((x, -.2, .67 - (.012 if i in (12, 29) else 0)), (kw * .92, .19, .022), M_IVORY)
        if i % 7 not in (2, 6): B.box((x + kw / 2, -.165, .69), (kw * .5, .12, .02), M_INK)
    for x in (-.42, .42):
        B.box((x, -.002, 1.0), (.56, .02, .34), M_OAK, grain=2)
        tube(B, [(x, -.01, 1.02), (x, -.12, 1.02)], .01, M_BRASS, 8); lathe(B, [(.03, 0), (.035, .012), (.012, .02), (.012, .1), (.008, .1)], (x, -.12, 1.02), M_IVORY, 10)
    B.box((0, -.015, 1.0), (.3, .012, .24), M_PAPERY); B.box((0, -.023, 1.0), (.005, .006, .24), M_INK)
    for k in range(5): B.box((-.075, -.0225, .92 + k * .036), (.12, .002, .004), M_INK); B.box((.075, -.0225, .92 + k * .036), (.12, .002, .004), M_INK)
    for x in (-.09, .09): B.box((x, -.06, .07), (.06, .14, .014), M_BRASS)


@piece("poker_table")
def _(B):
    lathe(B, [(0, .72), (.62, .72), (.66, .735), (.67, .76), (.65, .78), (.58, .782)], (0, 0, 0), M_OAK, 40)
    lathe(B, [(.585, .776), (0, .777)], (0, 0, 0), M_FELT, 40)
    lathe(B, [(.05, .06), (.09, .1), (.06, .2), (.1, .34), (.05, .44), (.07, .6), (.16, .72)], (0, 0, 0), M_WAL, 18)
    for i in range(4):
        a = math.tau * i / 4 + .4; r3 = Matrix.Rotation(a, 3, "Z")
        B.box(r3 @ Vector((.2, 0, .13)), (.36, .055, .07), M_WAL, rot=r3 @ Matrix.Rotation(.32, 3, "Y")); lathe(B, [(0, 0), (.035, 0), (.04, .035), (.03, .07)], r3 @ Vector((.37, 0, 0)), M_WAL, 10)
    for k in range(4):
        a0 = math.tau * k / 4 + .7
        for c in range(5):
            a = a0 + (c - 2) * .055
            B.box((math.cos(a) * .43, math.sin(a) * .43, .781 + c * .0008), (.088, .062, .0008), M_PAPERY, rot=Matrix.Rotation(a + (c - 2) * .1, 3, "Z"))
        for c in range(R.randint(2, 6)): lathe(B, [(0, 0), (.018, 0), (.018, .0035), (0, .0035)], (math.cos(a0 + .4) * .33, math.sin(a0 + .4) * .33, .778 + c * .0037), R.choice(M_LABELS), 14)
        tumbler(B, math.cos(a0 - .36) * .5, math.sin(a0 - .36) * .5, .782)
    bottle(B, .06, .08, .778)


@piece("chair")
def _(B):
    B.box((0, 0, .45), (.42, .41, .035), M_OAK)
    for x in (-.17, .17):
        leg(B, x, -.16, .44, M_OAK, .022)
        tube(B, [(x, .17, 0), (x, .18, .45), (x * 1.04, .235, .95)], .019, M_OAK, 10)
        tube(B, [(x, -.16, .2), (x, .17, .2)], .011, M_OAK, 8)
    tube(B, [(-.17, -.16, .26), (.17, -.16, .26)], .011, M_OAK, 8)
    for z, y in ((.9, .228), (.76, .213)): B.box((0, y, z), (.36, .02, .085), M_OAK, rot=Matrix.Rotation(-.1, 3, "X"))
    for x in (-.1, -.033, .033, .1): tube(B, [(x, .185, .47), (x, .21, .73)], .009, M_OAK, 8)


@piece("stove")
def _(B):
    lathe(B, [(0, .2), (.2, .2), (.24, .24), (.25, .3), (.22, .34), (.3, .46), (.325, .62), (.3, .78), (.21, .9), (.24, .93), (.25, .97), (.2, 1.0), (.1, 1.04), (.11, 1.06), (0, 1.09)], (0, 0, 0), M_RUST, 26)
    for z in (.44, .8): lathe(B, [(.29 if z < .5 else .287, z - .012), (.318 if z < .5 else .3, z), (.29, z + .012)], (0, 0, 0), M_IRON, 26)
    for i in range(3):
        a = math.tau * i / 3 + .5; c, s = math.cos(a), math.sin(a); tube(B, [(c * .2, s * .2, .24), (c * .28, s * .28, .1), (c * .32, s * .32, 0)], .022, M_IRON, 8)
    B.box((0, -.31, .62), (.2, .04, .17), M_IRON); B.box((0, -.332, .64), (.14, .006, .05), M_FLAMEGLASS); tube(B, [(.075, -.35, .56), (.075, -.35, .68)], .009, M_TIN, 8)
    tube(B, [(0, .1, 1.0), (0, .1, 2.3), (0, .1, 3.1)], .075, M_IRON, 16)
    for z in (1.5, 2.3): lathe(B, [(.076, -.015), (.086, 0), (.076, .015)], (0, .1, z), M_IRON, 16)
    B.box((0, 0, .015), (.95, .95, .03), M_STONE)


@piece("goods_shelf")
def _(B):
    W, H = 2.2, 2.35
    for x in (-W / 2, 0, W / 2): B.box((x, 0, H / 2), (.04, .36, H), M_PINE)
    B.box((0, .175, H / 2), (W, .015, H), M_PINE, grain=2); B.box((0, -.01, H + .03), (W + .12, .44, .06), M_TRIM_DARK)
    for i, z in enumerate((.12, .58, 1.0, 1.4, 1.8)):
        B.box((0, 0, z), (W, .36, .028), M_PINE, uv_off=(i * .7, i * .2)); B.box((0, -.182, z), (W, .012, .045), M_PINE)
        for bay in (-1, 1):
            x0 = bay * W / 4 - W / 4 + .08; x1 = x0 + W / 2 - .16; kind = (i * 2 + bay) % 5; x = x0
            if kind == 0:
                while x < x1 - .02:
                    for r in range(2):
                        tin(B, x + .03, -.07, z + .014 + r * .112)
                    tin(B, x + .03, .05, z + .014); x += .095
            elif kind == 1:
                for r in range(3):
                    lathe(B, [(0, 0), (.055, 0), (.055, .7), (0, .7)], (x0 + .05, -.03 + .02 * r, z + .07 + r * .095), M_CLOTHS[(i + r) % 4], 14, Matrix.Rotation(math.pi / 2, 3, "Y"))
            elif kind == 2:
                while x < x1: jar(B, x + .05, R.uniform(-.06, .02), z + .014); x += .15
            elif kind == 3:
                while x < x1: bottle(B, x + .04, R.uniform(-.08, .04), z + .014); x += R.uniform(.1, .14)
            else:
                while x < x1 - .1:
                    w = R.uniform(.12, .2); h = R.uniform(.1, .24)
                    B.box((x + w / 2, -.02, z + .014 + h / 2), (w, .24, h), R.choice(M_LABELS + [M_PAPERY])); B.box((x + w / 2, -.142, z + .014 + h / 2), (w * .7, .004, h * .5), M_PAPERY); x += w + .02


@piece("counter")
def _(B):
    L = 3.2
    B.box((0, .22, .45), (L, .5, .88), M_PINE); panel_front(B, -L / 2, L / 2, -.05, .06, .9, 5, M_PINE)
    B.box((0, .16, .925), (L + .12, .72, .05), M_OAK)
    # Balance scale, register box, a jar row and paper roll.
    lathe(B, [(0, 0), (.1, 0), (.1, .02), (.03, .04), (.018, .1), (.022, .28), (0, .3)], (-.5, .12, .95), M_BRASS, 16)
    B.box((-.5, .12, 1.23), (.44, .014, .018), M_BRASS)
    for s in (-1, 1):
        x = -.5 + s * .21
        for a in range(3): tube(B, [(x, .12, 1.23), (x + .07 * math.cos(a * 2.1), .12 + .07 * math.sin(a * 2.1), 1.04)], .0025, M_BRASS, 5)
        lathe(B, [(0, 0), (.05, .004), (.08, .022), (.078, .024), (.05, .009), (0, .006)], (x, .12, 1.02), M_BRASS, 18)
    for x in (.55, .74, .93, 1.12): jar(B, x, .05, .95)
    lathe(B, [(0, 0), (.06, 0), (.06, .5), (0, .5)], (-1.45, .28, 1.03), M_PAPERY, 16, Matrix.Rotation(math.pi / 2, 3, "Y")); B.box((-1.2, .28, .96), (.56, .12, .02), M_IRON)


@piece("sacks")
def _(B):
    for i, (x, y, z) in enumerate(((-.36, 0, 0), (.16, .05, 0), (.62, -.08, 0), (-.1, .42, 0))): sack(B, x, y, z, R.uniform(.52, .66), R.uniform(.21, .26), i * 3.1)


@piece("desk")
def _(B):
    B.box((0, 0, .76), (1.5, .78, .045), M_OAK); B.box((0, 0, .79), (1.2, .5, .008), M_BLANKET)
    for s in (-1, 1):
        B.box((s * .54, .02, .38), (.38, .68, .7), M_OAK)
        for k in range(3):
            z = .17 + k * .22; B.box((s * .54, .365, z), (.32, .02, .19), M_WAL); lathe(B, [(.012, 0), (.02, .015), (0, .025)], (s * .54, .375, z), M_BRASS, 10, Matrix.Rotation(-math.pi / 2, 3, "X"))
    B.box((0, -.33, .5), (.72, .02, .46), M_OAK)
    for k in range(4): B.box((.2 + R.uniform(-.05, .05), R.uniform(-.1, .1), .797 + k * .002), (.21, .3, .0015), M_PAPERY, rot=Matrix.Rotation(R.uniform(-.5, .5), 3, "Z"))
    B.box((-.3, .05, .82), (.24, .32, .05), M_BLANKET); B.box((-.3, .05, .82), (.225, .325, .04), M_PAPERY)
    lathe(B, [(0, 0), (.03, 0), (.035, .02), (.02, .045), (.014, .05)], (.52, .1, .79), M_BOTTLES[3], 12); tube(B, [(.52, .1, .83), (.57, .13, 1.0)], .003, M_IVORY, 6)
    lathe(B, [(0, 0), (.035, 0), (.04, .09), (.036, .09), (.031, .01), (0, .01)], (.58, -.2, .79), M_TIN, 14)


@piece("gun_rack")
def _(B):
    B.box((0, 0, 1.45), (1.5, .03, 1.1), M_WAL); B.box((0, -.07, 1.02), (1.5, .16, .05), M_OAK); B.box((0, -.06, 1.72), (1.5, .1, .05), M_OAK)
    for i in range(5):
        x = -.58 + i * .29
        if i == 3: continue
        # Lever rifle: butt, wrist, receiver, barrel over tube magazine, lever loop.
        B.box((x, -.08, 1.17), (.034, .11, .24), M_OAK, rot=Matrix.Rotation(.1, 3, "X")); B.box((x, -.075, 1.31), (.03, .055, .1), M_OAK)
        B.box((x, -.072, 1.41), (.034, .06, .16), M_IRON); B.box((x, -.075, 1.58), (.034, .042, .2), M_OAK)
        tube(B, [(x, -.064, 1.48), (x, -.064, 2.08)], .0095, M_IRON, 10); tube(B, [(x, -.09, 1.48), (x, -.09, 2.0)], .008, M_IRON, 10)
        tube(B, [(x, -.1, 1.4), (x, -.14, 1.36), (x, -.14, 1.27), (x, -.105, 1.26)], .005, M_IRON, 6)


@piece("cell")
def _(B):
    # Bars 3.4 m wide with the door standing open at its right end.
    H, W = 3.05, 3.4
    for z in (.06, 1.1, 2.1, H - .05): B.box((-.5, 0, z), (W - 1.0, .05, .07), M_RUST)
    B.box((W / 2 - .5, 0, H - .05), (1.0, .05, .07), M_RUST); B.box((W / 2 - .5, 0, 2.2), (1.0, .05, .07), M_RUST)
    n = 20
    for i in range(n + 1): tube(B, [(-W / 2 + (W - 1.0) * i / n, 0, 0), (-W / 2 + (W - 1.0) * i / n, 0, H)], .013, M_RUST, 8)
    for i in range(8): tube(B, [(W / 2 - .95 + .12 * i, 0, 2.2), (W / 2 - .95 + .12 * i, 0, H)], .013, M_RUST, 8)
    B.box((W / 2, 0, H / 2), (.07, .07, H), M_RUST); B.box((W / 2 - 1.0, 0, H / 2), (.07, .07, H), M_RUST)


@piece("cell_door")
def _(B):
    for z in (.1, 1.05, 2.1): B.box((.46, 0, z), (.92, .04, .07), M_RUST)
    for i in range(9): tube(B, [(.03 + i * .108, 0, .08), (.03 + i * .108, 0, 2.12)], .013, M_RUST, 8)
    B.box((.85, 0, 1.05), (.14, .09, .2), M_RUST); lathe(B, [(.02, 0), (.02, .012), (0, .012)], (.85, -.045, 1.05), M_BRASS, 12, Matrix.Rotation(math.pi / 2, 3, "X"))


@piece("bunk")
def _(B):
    B.box((0, 0, .42), (1.95, .75, .05), M_PINE)
    for x in (-.92, .92):
        for y in (-.32, .32): B.box((x, y, .21), (.07, .07, .42), M_PINE)
    n, m = 26, 10
    def p(i, j):
        u, v = i / n, j / m
        edge = min(1, 8 * min(v, 1 - v), 10 * min(u, 1 - u)); return Vector((-.93 + 1.86 * u, -.36 + .72 * v, .45 + .11 * edge ** .4 + .022 * noise.noise(Vector((u * 7, v * 3, 1)))))
    for i in range(n):
        for j in range(m): B.quad([p(i, j), p(i + 1, j), p(i + 1, j + 1), p(i, j + 1)], [(i / n * 1.6, j / m * .7), ((i + 1) / n * 1.6, j / m * .7), ((i + 1) / n * 1.6, (j + 1) / m * .7), (i / n * 1.6, (j + 1) / m * .7)], M_BLANKET if i > 6 else M_SACK).smooth = True


@piece("posters")
def _(B):
    for i, (x, z, r) in enumerate(((-.62, 1.6, .04), (-.1, 1.75, -.03), (.42, 1.55, .06), (.05, 1.18, -.08))):
        rot = Matrix.Rotation(r, 3, "Y"); at = lambda a, b, o=0.0: Vector((x, -.004 - o, z)) + rot @ Vector((a, 0, b))
        B.box(at(0, 0), (.34, .002, .46), M_PAPERY, rot=rot); B.box(at(0, .175, .002), (.26, .001, .055), M_INK, rot=rot); B.box(at(0, .01, .002), (.18, .001, .2), M_LABELS[0], rot=rot)
        # A face in block print: hat, head, coat.
        B.box(at(0, .055, .003), (.15, .001, .012), M_INK, rot=rot); B.box(at(0, .08, .003), (.08, .001, .045), M_INK, rot=rot); B.box(at(0, .018, .003), (.06, .001, .06), M_INK, rot=rot); B.box(at(0, -.055, .003), (.14, .001, .07), M_INK, rot=rot)
        for k in range(3): B.box(at(0, -.13 - k * .028, .002), (.24 - k * .05, .001, .011), M_INK, rot=rot)
        lathe(B, [(.006, 0), (.006, .004), (0, .005)], at(0, .215, .002), M_IRON, 8, Matrix.Rotation(math.pi / 2, 3, "X"))


@piece("spittoon")
def _(B):
    lathe(B, [(0, 0), (.09, 0), (.12, .04), (.13, .09), (.1, .14), (.06, .17), (.075, .2), (.14, .235), (.142, .24), (.07, .21), (.05, .17), (.05, .05), (0, .05)], (0, 0, 0), M_BRASS, 24)


@piece("wheel_lamp")
def _(B):
    # A wagon wheel hung flat on chains with four oil lamps; origin at the ceiling.
    d = 0.95; seg = 40
    for i in range(seg):
        a, b = math.tau * i / seg, math.tau * (i + 1) / seg; m = (a + b) / 2
        B.box((math.cos(m) * .62, math.sin(m) * .62, -d), (.075, math.tau * .62 / seg * 1.05, .06), M_WAL, rot=Matrix.Rotation(m, 3, "Z"), grain=1); B.box((math.cos(m) * .662, math.sin(m) * .662, -d), (.01, math.tau * .66 / seg * 1.05, .066), M_IRON, rot=Matrix.Rotation(m, 3, "Z"), grain=1)
    lathe(B, [(0, -.1), (.06, -.1), (.085, -.05), (.085, .05), (.06, .1), (0, .1)], (0, 0, -d), M_WAL, 16)
    for i in range(10): a = math.tau * i / 10; tube(B, [(math.cos(a) * .07, math.sin(a) * .07, -d), (math.cos(a) * .59, math.sin(a) * .59, -d)], .019, M_WAL, 8)
    for i in range(4):
        a = math.tau * i / 4 + .3; c, s = math.cos(a), math.sin(a)
        tube(B, [(c * .6, s * .6, -d), (c * .02, s * .02, -.1)], .007, M_IRON, 6)
        a += .4; c, s = math.cos(a) * .62, math.sin(a) * .62
        lathe(B, [(0, 0), (.045, 0), (.05, .02), (.03, .05), (.02, .06)], (c, s, -d + .03), M_BRASS, 14); lathe(B, [(.022, 0), (.036, .04), (.024, .1), (.02, .14)], (c, s, -d + .09), M_FLAMEGLASS, 14)
    tube(B, [(0, 0, 0), (0, 0, -.1)], .02, M_IRON, 10)


# ---------------------------------------------------------------- yard pieces for the frontier sites
M_BARK = pbr("bark", "old_wood_floor", (0.24, 0.18, 0.14), 1.2)
M_HAY = pbr("hay", "rough_linen", (0.62, 0.47, 0.22), 1.6)
M_LEATHER = pbr("saddle_leather", "rough_linen", (0.23, 0.11, 0.06), 0.35)
M_LINEN = pbr("washed_linen", "rough_linen", (0.66, 0.62, 0.54), 0.4)
M_LINEN.use_backface_culling = False


def log(B, a, b, r, n=12):
    """A cut length of timber: bark round the side, pale rings at the ends."""
    a, b = Vector(a), Vector(b); d = b - a; L = d.length
    rot = d.to_track_quat("Z", "Y").to_matrix(); k = R.uniform(0, 9)
    ring = lambda z, f=1.0: [a + rot @ Vector((math.cos(math.tau * i / n) * r * f * (1 + .09 * math.sin(i * 2.3 + k)), math.sin(math.tau * i / n) * r * f * (1 + .09 * math.sin(i * 2.3 + k)), z)) for i in range(n)]
    p, q = ring(0), ring(L)
    for i in range(n):
        j = (i + 1) % n
        B.quad([p[i], p[j], q[j], q[i]], [(0, i / n * .8), (0, (i + 1) / n * .8), (L, (i + 1) / n * .8), (L, i / n * .8)], M_BARK).smooth = True
        B.quad([a, p[j], p[i]], [(.5, .5), (.6, .5), (.6, .6)], M_PINE); B.quad([a + d, q[i], q[j]], [(.5, .5), (.6, .5), (.6, .6)], M_PINE)


@piece("woodpile")
def _(B):
    for x in (-1.12, 1.12): log(B, (x, 0, 0), (x + R.uniform(-.05, .05), 0, 1.15), .05)
    z = .1
    for row in range(6):
        x = -1.0 + (.09 if row % 2 else 0)
        while x < 1.02 - row * .03:
            r = R.uniform(.07, .1); y = R.uniform(-.04, .04); log(B, (x, -.26 + y, z), (x + R.uniform(-.02, .02), .26 + y, z + R.uniform(-.01, .01)), r); x += r * 2.02
        z += .165
    # Chopping block out front, the split wood round it.
    log(B, (.5, -1.15, 0), (.5, -1.15, .46), .24, 18)
    for i in range(7):
        a = R.uniform(0, 6.3); c = Vector((.5 + math.cos(a) * R.uniform(.45, .8), -1.15 + math.sin(a) * R.uniform(.4, .7), .05)); d = Vector((math.cos(a * 3), math.sin(a * 3), 0)) * .2; log(B, c - d, c + d, .045, 7)


@piece("haystack")
def _(B):
    n, m = 36, 16
    def p(i, j):
        t, a = j / m, math.tau * i / n
        r = 1.45 * (1 - t ** 2.4) ** .6 * (1 + .05 * math.sin(a * 9 + t * 21) + .16 * noise.noise(Vector((math.cos(a) * 2, math.sin(a) * 2, t * 4))))
        return Vector((math.cos(a) * r, math.sin(a) * r, 1.75 * t))
    for j in range(m):
        for i in range(n):
            B.quad([p(i, j), p(i + 1, j), p(i + 1, j + 1), p(i, j + 1)], [(i / n * 5, j / m * 1.4), ((i + 1) / n * 5, j / m * 1.4), ((i + 1) / n * 5, (j + 1) / m * 1.4), (i / n * 5, (j + 1) / m * 1.4)], M_HAY).smooth = True
    for i in range(420):   # loose straw standing out of it
        a, t = R.uniform(0, math.tau), R.random() ** 1.4 * .93; c = p(a / math.tau * n, t * m)
        d = Vector((math.cos(a + R.uniform(-1.2, 1.2)), math.sin(a + R.uniform(-1.2, 1.2)), R.uniform(-.9, .5))) * R.uniform(.1, .26); w = Vector((-math.sin(a), math.cos(a), .3)) * .005
        B.quad([c - w, c + w, c + d + w * .4, c + d - w * .4], [(0, 0), (0, .02), (.3, .02), (.3, 0)], M_HAY)
    tube(B, [(.5, -1.5, 0), (.62, -.7, 1.45)], .017, M_PINE, 8)
    for x in (-.07, 0, .07): tube(B, [(.5, -1.5, .3), (.5 + x, -1.52, .22), (.49 + x * 1.1, -1.6, 0)], .006, M_IRON, 6)


@piece("wash_line")
def _(B):
    for x in (-2.4, 2.4):
        log(B, (x, 0, 0), (x * 1.02, 0, 2.1), .05); B.box((x * 1.02, 0, 2.0), (.06, .7, .06), M_PINE)
    sag = lambda x: 1.98 - .16 * (1 - (x / 2.45) ** 2)
    tube(B, [(-2.45 + 4.9 * i / 14, 0, sag(-2.45 + 4.9 * i / 14)) for i in range(15)], .006, M_LINEN, 5)
    for x0, w, h, mat in ((-2.0, 1.15, 1.3, M_LINEN), (-.6, .8, .75, M_CLOTHS[1]), (.45, .6, .95, M_LINEN), (1.3, .75, .6, M_BLANKET)):
        n, m = 14, 10
        def p(i, j):
            u, v = i / n, j / m; x = x0 + w * u
            return Vector((x, .05 * math.sin(u * 13 + x0) * v + .1 * v * v, sag(x) - h * v + .03 * math.sin(u * 7) * v))
        for i in range(n):
            for j in range(m):
                q = [p(i, j), p(i, j + 1), p(i + 1, j + 1), p(i + 1, j)]; uv = [(i / n * w, j / m * h), (i / n * w, (j + 1) / m * h), ((i + 1) / n * w, (j + 1) / m * h), ((i + 1) / n * w, j / m * h)]
                B.quad(q, uv, mat).smooth = True
        for x in (x0 + .05, x0 + w - .05): B.box((x, -.004, sag(x) + .01), (.014, .02, .09), M_PINE)


@piece("cook_tripod")
def _(B):
    for i in range(3): a = math.tau * i / 3 + .3; tube(B, [(math.cos(a) * .72, math.sin(a) * .72, 0), (-math.cos(a) * .05, -math.sin(a) * .05, 1.5)], .017, M_IRON, 8)
    tube(B, [(0, 0, 1.4), (0, 0, .82)], .006, M_IRON, 6)
    lathe(B, [(0, .32), (.12, .325), (.2, .39), (.225, .48), (.2, .58), (.18, .6), (.21, .625), (.2, .63), (.17, .6), (.19, .5), (0, .45)], (0, 0, 0), M_RUST, 22)
    tube(B, [(-.2, 0, .6), (-.14, 0, .75), (0, 0, .82), (.14, 0, .75), (.2, 0, .6)], .007, M_IRON, 6)


@piece("bedroll")
def _(B):
    n, m = 26, 10
    def p(i, j):
        u, v = i / n, j / m; e = min(1, 7 * min(v, 1 - v), 9 * min(u, 1 - u)); return Vector((-.95 + 1.9 * u, -.37 + .74 * v + .03 * math.sin(u * 5), .012 + .075 * e ** .5 + .025 * noise.noise(Vector((u * 8, v * 4, 3)))))
    for i in range(n):
        for j in range(m): B.quad([p(i, j), p(i + 1, j), p(i + 1, j + 1), p(i, j + 1)], [(i / n * 1.6, j / m * .7), ((i + 1) / n * 1.6, j / m * .7), ((i + 1) / n * 1.6, (j + 1) / m * .7), (i / n * 1.6, (j + 1) / m * .7)], M_BLANKET if i > 7 else M_SACK).smooth = True
    lathe(B, [(0, 0), (.1, .01), (.12, .05), (.12, .58), (.1, .62), (0, .63)], (-.78, .315, .15), M_SACK, 16, Matrix.Rotation(math.pi / 2, 3, "X"))
    for y in (.12, -.12): lathe(B, [(.122, -.012), (.126, 0), (.122, .012)], (-.78, y, .15), M_LEATHER, 16, Matrix.Rotation(math.pi / 2, 3, "X"))


@piece("trunk")
def _(B):
    B.box((0, 0, .22), (.86, .48, .4), M_WAL)
    n = 10
    for i in range(n):
        a, b = math.pi * i / n, math.pi * (i + 1) / n; f = lambda t, x: Vector((x, -math.cos(t) * .24, .43 + math.sin(t) * .14))
        B.quad([f(a, -.43), f(a, .43), f(b, .43), f(b, -.43)], [(0, i * .06), (.86, i * .06), (.86, i * .06 + .06), (0, i * .06 + .06)], M_LEATHER).smooth = True
        for x in (-.43, .43): B.quad([Vector((x, 0, .43)), f(a, x), f(b, x)], [(0, 0), (.1, 0), (.1, .1)], M_WAL)
        for x in (-.26, .26): B.box(f((a + b) / 2, x), (.05, .08, .012), M_PINE, rot=Matrix.Rotation(-(a + b) / 2 + math.pi / 2, 3, "X"))
    for x in (-.26, .26): B.box((x, 0, .22), (.05, .5, .41), M_PINE)
    for x in (-.42, .42):
        for y in (-.235, .235): B.box((x, y, .22), (.04, .03, .42), M_IRON)
    B.box((0, -.247, .4), (.09, .016, .11), M_BRASS); lathe(B, [(.02, 0), (.02, .012), (0, .012)], (0, -.255, .39), M_IRON, 10, Matrix.Rotation(math.pi / 2, 3, "X"))


@piece("saddle_rail")
def _(B):
    for x in (-1.3, 1.3): log(B, (x, 0, 0), (x, 0, 1.12), .07)
    log(B, (-1.5, 0, 1.08), (1.5, 0, 1.08), .055)
    n, m = 18, 14   # stock saddle: seat dipping between horn and cantle, skirts down each side
    def p(i, j, x0=-.35):
        u, v = i / n * 2 - 1, j / m * 2 - 1; side = abs(v)
        top = 1.17 + .22 * max(0, u) ** 2 + .13 * max(0, -u) ** 3 + .02 * (1 - u * u)
        return Vector((x0 + u * .27 * (1 + .3 * side), v * .36 * (1 - .35 * side ** 3) , top - .62 * side ** 2.2 - .02))
    for i in range(n):
        for j in range(m): B.quad([p(i, j), p(i + 1, j), p(i + 1, j + 1), p(i, j + 1)], [(i / n * .6, j / m), ((i + 1) / n * .6, j / m), ((i + 1) / n * .6, (j + 1) / m), (i / n * .6, (j + 1) / m)], M_LEATHER).smooth = True
    lathe(B, [(.028, 0), (.02, .06), (.022, .09), (.045, .1), (.045, .115), (0, .12)], (-.6, 0, 1.24), M_LEATHER, 14)
    for y in (-.31, .31):
        tube(B, [(-.33, y, .85), (-.33, y * 1.12, .42)], .017, M_LEATHER, 6)
        tube(B, [(-.33, y * 1.12, .42), (-.41, y * 1.14, .34), (-.41, y * 1.14, .25), (-.25, y * 1.14, .25), (-.25, y * 1.14, .34), (-.33, y * 1.12, .42)], .012, M_PINE, 6)
    for k in range(4): tube(B, [(.6 + .13 * math.cos(t / 14 * math.tau) * 1.0, -.07 - k * .008, .95 - .2 * math.sin(t / 14 * math.tau) - k * .01) for t in range(15)], .008, M_SACK, 5)


for r in OUT_ROOTS: r.location = (0, 0, 0)
bpy.ops.object.select_all(action="SELECT")
bpy.ops.export_scene.gltf(filepath=os.path.join(OUT, "interiors.glb"), export_format="GLB", use_selection=True, export_image_format="JPEG", export_jpeg_quality=82, export_apply=True)
print("EXPORTED interiors", os.path.getsize(os.path.join(OUT, "interiors.glb")) // 1024, "KB")
