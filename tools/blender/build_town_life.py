"""What the living town, the side jobs and the bounties need, built headless in Blender:

  blender -b --factory-startup -P tools/blender/build_town_life.py -- <project_dir> [preview.jpg]

Writes assets/models/frontier/town_life.glb: one root empty per prop, origin on the ground, front toward Godot +Z.
  wanted_sheet   a bill on four nails, origin at its middle      smoke_pot     iron pot on three legs, coals in it
  scarecrow      a cross pole in a dead man's coat               gallows       deck at 1.6, steps behind, beam at 4.3
  signal_lamp    railroad lamp: Head turns, Ember is the light   washing_line  4.4 m between posts, Cloth1..5 hang
  oak_plank      a board off a chapel door, a paper nailed on    sawhorses     a carpenter's bench of two horses
  broom, crate, basket, hand_cart, crow, tally_stump
"""
import os, sys, math, random
argv = sys.argv[sys.argv.index("--") + 1:]
HERE = os.path.dirname(os.path.abspath(__file__))
src = open(os.path.join(HERE, "build_lootables.py"), encoding="utf-8").read()
exec(src[:src.index("def strongbox():")])
rnd = random.Random(1891)
M_TIE = pbr("gallows_timber", "old_wood_floor", tint=(.42, .36, .31), sat=.6)
M_STRAW = pbr("straw_stuff", "gravelly_sand", tint=(.74, .60, .34), sat=.9)
M_LINEN = pbr("wash_linen", "rough_linen", tint=(.78, .75, .68), sat=.3)
M_CALICO = pbr("wash_calico", "rough_linen", tint=(.35, .20, .17), sat=.6)
M_DENIM = pbr("wash_denim", "rough_linen", tint=(.16, .20, .27), sat=.7)
M_CROW = flat("crow", (.012, .012, .016), .42)
M_HOT = flat("pot_coals", (.10, .03, .015), .9, 0, (1, .28, .06), 3.0)
M_FLAME = flat("signal_ember", (.9, .4, .1), .4, 0, (1, .42, .10), 9.0)
M_GLAZE = flat("signal_glass", (.9, .75, .5), .04)
M_ROPE = pbr("hemp", "rough_linen", tint=(.50, .40, .27), sat=.7)


def beam(a, b, w, d, mat=M_TIE, seed=0):
    a, b = Vector(a), Vector(b); v = b - a
    o = block("b", (w, d, v.length), (0, 0, 0), mat, .008, warp=.006, seed=seed, cuts=2)
    o.matrix_world = Matrix.Translation((a + b) / 2) @ v.normalized().to_track_quat("Z", "Y").to_matrix().to_4x4(); return o


def paper(w, h, y=0, z=0, seed=1, curl=.02):
    def f(u, v):
        x, q = (u - .5), (v - .5); c = max(0, abs(x) + abs(q) - .62)
        jag = .006 * noise.noise(Vector((u * 18, v * 18, seed))) if u in (0, 1) or v in (0, 1) else 0
        return Vector((x * w + jag, y - .004 - curl * c * 3 - .004 * abs(noise.noise(Vector((u * 5, v * 5, seed)))), z + q * h + jag))
    return sheet(f, 18, 22, M_PAPER, (1, 1), .0012)


def nail(x, y, z): return L([(0, 0), (.007, 0), (.006, .004), (0, .005)], (x, y, z), M_CAST, FRONT, 8)


def wanted_sheet(): return prop("wanted_sheet", [paper(.40, .54)] + [nail(x * .17, -.006, z * .24) for x in (-1, 1) for z in (-1, 1)])


def smoke_pot():
    o = [L([(0, .20), (.17, .21), (.235, .30), (.25, .42), (.215, .52), (.235, .545), (.215, .55), (.19, .50), (.215, .40), (.16, .27), (0, .25)], (0, 0, 0), M_CAST, seg=30)]
    for i in range(3):
        a = math.tau * i / 3; o.append(tube([(math.cos(a) * .15, math.sin(a) * .15, .24), (math.cos(a) * .24, math.sin(a) * .24, .12), (math.cos(a) * .27, math.sin(a) * .27, 0)], [.017, .015, .011], M_CAST, 8))
    o += [tube([(-.23, 0, .50), (-.24, 0, .66), (0, 0, .78), (.24, 0, .66), (.23, 0, .50)], .008, M_CAST, 8)]
    for i in range(16):
        a, r = rnd.uniform(0, 6.28), rnd.uniform(0, .17); o.append(B((rnd.uniform(.05, .09),) * 3, (math.cos(a) * r, math.sin(a) * r, .45 + rnd.uniform(-.02, .03)), M_SOOT if i % 3 else M_HOT, .012, (rnd.uniform(0, 90),) * 3, warp=.02, seed=i, cuts=1))
    return prop("smoke_pot", o)


def scarecrow():
    o = [beam((0, .05, -.2), (.02, .05, 2.0), .07, .06, M_WOOD, 3), beam((-.92, .02, 1.52), (.92, .03, 1.46), .05, .05, M_WOOD, 5)]
    def body(u, v):           # a coat hanging off the arms, stuffed at the chest and ragged at the hem
        a = math.tau * u; t = 1 - v; w = .26 + .07 * math.sin(math.pi * min(1, t * 1.6)) + .10 * max(0, t - .55); d = .15 + .05 * math.sin(math.pi * min(1, t * 1.5)) + .06 * max(0, t - .5)
        fold = 1 + .10 * math.sin(a * 7 + 3) * t; z = 1.56 - .92 * t - (.07 * abs(noise.noise(Vector((a * 3, 1, 0)))) + .04 * math.sin(a * 11) if v == 0 else 0)
        return Vector((math.cos(a) * w * fold, .03 + math.sin(a) * d * fold, z))
    o.append(sheet(body, 56, 20, M_DUSTER, (2, 1.4), .008))
    o.append(sheet(lambda u, v: Vector((math.cos(math.tau * u) * .24 * (1 - v), .03 + math.sin(math.tau * u) * .14 * (1 - v), 1.555 + .055 * math.sin(v * 1.57))), 40, 5, M_DUSTER, (1, .3)))
    for s in (-1, 1):
        def arm(u, v, s=s):
            a = math.tau * u; r = .085 - .015 * v + .012 * math.sin(a * 5 + v * 9); return Vector((s * (.20 + .60 * v), .03 + math.cos(a) * r * .9, 1.49 - .02 * v + math.sin(a) * r - .05 * max(0, -math.sin(a)) * v))
        o.append(sheet(arm, 24, 14, M_DUSTER, (.6, .7), .006))
        for i in range(26): o.append(tube([(s * .78, .03 + rnd.uniform(-.03, .03), 1.47 + rnd.uniform(-.04, .03)), (s * rnd.uniform(.88, 1.02), .03 + rnd.uniform(-.08, .08), 1.45 + rnd.uniform(-.14, .06))], [.0035, .002], M_STRAW, 4))
    for i in range(46): a = rnd.uniform(0, 6.28); o.append(tube([(math.cos(a) * .22, .03 + math.sin(a) * .13, .68), (math.cos(a) * rnd.uniform(.22, .36), .03 + math.sin(a) * rnd.uniform(.14, .26), rnd.uniform(.40, .56))], [.0035, .002], M_STRAW, 4))
    def head(u, v):
        a, b = math.tau * u, math.pi * v; r = .135 * (1 + .05 * math.sin(a * 3 + 1) * math.sin(b)) ; neck = max(0, v - .80) * .5
        return Vector((math.cos(a) * math.sin(b) * r * (.92 + neck * 2), .02 + math.sin(a) * math.sin(b) * r, 1.755 + math.cos(b) * .165))
    o.append(sheet(head, 36, 20, M_SACK, (.8, .5), .004))
    o += [tube([(-.075, -.117, 1.79), (-.035, -.132, 1.745)], .006, M_SOOT, 6), tube([(-.035, -.128, 1.79), (-.075, -.121, 1.745)], .006, M_SOOT, 6), tube([(.035, -.128, 1.79), (.075, -.121, 1.745)], .006, M_SOOT, 6), tube([(.075, -.117, 1.79), (.035, -.132, 1.745)], .006, M_SOOT, 6)]
    o.append(tube([(-.07, -.112, 1.675), (-.03, -.125, 1.655), (.02, -.126, 1.66), (.07, -.112, 1.685)], .0045, M_SOOT, 6))
    o += [tube([(x, -.128 + abs(x) * .16, 1.645), (x, -.128 + abs(x) * .16, 1.685)], .003, M_SOOT, 5) for x in (-.05, -.02, .01, .04)]
    o.append(tube([(math.cos(a) * .088, .02 + math.sin(a) * .088, 1.605 + .008 * math.sin(a * 3)) for a in [math.tau * i / 20 for i in range(20)]], .009, M_ROPE, 7, True))
    hat = L([(0, .125), (.05, .135), (.105, .11), (.125, .04), (.135, 0), (.25, .012), (.265, .02), (.25, .024), (.14, .012)], (0, .02, 1.84), M_FELT, (-7, 5, 0), 40)
    for v in hat.data.vertices: r = math.hypot(v.co.x, v.co.y); v.co.z += max(0, r - .15) * .28 * math.sin(3 * math.atan2(v.co.y, v.co.x) + 1)
    return prop("scarecrow", o + [hat])


def gallows():
    H = 1.6; o = []
    for x in (-1.7, 0, 1.7):
        for y in (-1.2, 1.2): o.append(beam((x, y, -.3), (x, y, H - .1), .18, .18, M_TIE, int(x * 3 + y)))
    for y in (-1.2, 1.2): o.append(beam((-1.85, y, H - .14), (1.85, y, H - .14), .16, .16, M_TIE, 4)); o.append(beam((-1.7, y, .15), (0, y, H - .3), .11, .05, M_TIE, 8)); o.append(beam((1.7, y, .15), (0, y, H - .3), .11, .05, M_TIE, 9))
    n = 18
    for i in range(n):
        x = -1.85 + (i + .5) * 3.7 / n
        if abs(x) < .42:       # the trap: hangs open
            for s in (-1, 1): o.append(B((3.7 / n - .01, 1.0, .045), (x, s * .92, H - .02), M_TIE, .005, warp=.004, seed=i, cuts=2))
        else: o.append(B((3.7 / n - .012, 2.75 + rnd.uniform(-.04, .04), .045), (x, 0, H - .02 + rnd.uniform(-.004, .004)), M_TIE, .005, (0, 0, rnd.uniform(-.4, .4)), warp=.004, seed=i, cuts=2))
    o += [B((.82, .04, .82), (0, .42, H - .45), M_TIE, .006, (6, 0, 0), warp=.004, cuts=2)] + [B((.05, .012, .9), (s * .3, .395, H - .44), M_IRON, .003, (6, 0, 0)) for s in (-1, 1)]
    for s in (-1, 1): o.append(beam((s * 1.55, .1, H), (s * 1.55, .1, 4.4), .19, .19, M_TIE, 11 + s)); o.append(beam((s * 1.5, .1, 3.5), (s * .75, .1, 4.25), .12, .10, M_TIE, 13)); o.append(beam((s * 1.55, .1, 2.6), (s * 1.55, 1.15, H + .05), .11, .10, M_TIE, 15))
    o.append(beam((-1.95, .1, 4.3), (1.95, .1, 4.3), .22, .22, M_TIE, 17))
    for x in (-.55, .55):
        for k in range(4): o.append(tube([(x + (k - 1.5) * .030 + math.cos(a) * .001, .1 + math.cos(a) * .135, 4.3 + math.sin(a) * .135) for a in [math.tau * i / 16 for i in range(16)]], .014, M_ROPE, 7, True))
        end = 2.86 if x < 0 else 3.55
        o.append(tube([(x + .012 * math.sin(i * .9), .1, 4.18 - (4.18 - end) * i / 9) for i in range(10)], .014, M_ROPE, 8))
        if x < 0:
            o += [L([(0, 0), (.028, .005), (.032, .05), (.030, .20), (.02, .22), (0, .22)], (x, .1, end - .20), M_ROPE, seg=12)]
            o.append(tube([(x + math.sin(a) * .115, .1 + math.sin(a) * .02, end - .36 + math.cos(a) * .165) for a in [math.tau * i / 26 for i in range(26)]], .0135, M_ROPE, 8, True))
        else: o += [tube([(x, .1, end), (x + rnd.uniform(-.05, .05), .1 + rnd.uniform(-.05, .05), end - .10)], [.005, .002], M_ROPE, 4) for _ in range(9)]
    for i in range(7):         # the thirteen steps, seven of them left
        z = H - (i + 1) * H / 8; o.append(B((.95, .27, .05), (0, 1.38 + i * .25, z + .1), M_TIE, .005, (0, 0, rnd.uniform(-1, 1)), warp=.004, seed=i, cuts=2))
    for s in (-1, 1): o.append(beam((s * .45, 1.3, H - .1), (s * .45, 3.15, -.05), .06, .22, M_TIE, 21)); o.append(beam((s * .50, 1.35, H + .85), (s * .50, 3.1, .85), .07, .05, M_TIE, 22)); o.append(beam((s * .5, 1.35, H - .1), (s * .5, 1.35, H + .9), .08, .08, M_TIE, 23)); o.append(beam((s * .5, 3.1, -.1), (s * .5, 3.1, .9), .08, .08, M_TIE, 24))
    return prop("gallows", o)


def signal_lamp():
    base = [B((.42, .42, .06), (0, 0, .03), M_OAK, .008), L([(0, .06), (.15, .06), (.14, .09), (.05, .12), (.045, .30), (.09, .33), (.09, .36), (0, .36)], (0, 0, 0), M_CAST, seg=26)]
    base += [L([(0, 0), (.012, 0), (.012, .02), (0, .02)], (x * .16, y * .16, .055), M_IRON, seg=8) for x in (-1, 1) for y in (-1, 1)]
    h = [L([(.10, .36), (.17, .37), (.175, .40), (.17, .43), (.17, .78), (.185, .79), (.18, .82), (.10, .90), (.07, .91), (.07, .96), (.10, .97), (.05, 1.02), (0, 1.03)], (0, 0, 0), M_CAST, seg=36), tube([(-.12, 0, .90), (-.13, 0, 1.08), (0, 0, 1.17), (.13, 0, 1.08), (.12, 0, .90)], .008, M_IRON, 8)]
    h += [L([(.095, 0), (.125, 0), (.13, .02), (.13, .10), (.145, .11), (.145, .125), (.118, .125), (.112, .02), (.095, .02)], (0, -.135, .60), M_BRASS, FRONT, 34), L([(0, .062), (.04, .058), (.075, .040), (.108, 0)], (0, -.215, .60), M_GLAZE, FRONT, 34)]
    h += [L([(r, .05 - r * .3), (r + .010, .058 - r * .3), (r + .014, .05 - r * .3)], (0, -.218, .60), M_GLAZE, FRONT, 30) for r in (.03, .055, .08)]
    h += [B((.09, .012, .16), (0, .172, .58), M_BRASS, .003), knob((.02, .180, .60), .008)]
    ember = pivot("Ember", (0, -.12, .60), [sheet(lambda u, v: Vector((math.cos(math.tau * u) * math.sin(math.pi * v) * .045 * (1 + .2 * noise.noise(Vector((u * 8, v * 8, 2)))), -.12 + math.sin(math.tau * u) * math.sin(math.pi * v) * .045, .60 + math.cos(math.pi * v) * .055)), 18, 12, M_FLAME, (.2, .2))])
    return prop("signal_lamp", base, [pivot("Head", (0, 0, .36), h, [ember])])


def washing_line():
    o = [beam((s * 2.2, 0, -.3), (s * 2.2, 0, 1.95), .10, .10, M_WOOD, 3 + s) for s in (-1, 1)] + [beam((s * 2.2, -.35, 1.82), (s * 2.2, .35, 1.82), .07, .07, M_WOOD, 6 + s) for s in (-1, 1)]
    o += [beam((s * 2.2, 0, 1.0), (s * 2.65, 0, -.05), .06, .06, M_WOOD, 9) for s in (-1, 1)]
    sag = lambda x: 1.86 - .10 * (1 - (x / 2.2) ** 2)
    o.append(tube([(x, 0, sag(x)) for x in [-2.2 + 4.4 * i / 22 for i in range(23)]], .006, M_ROPE, 6))
    kids = []
    for k, (x, w, h, m) in enumerate([(-1.62, .74, .98, M_LINEN), (-.72, .60, .62, M_CALICO), (.10, .70, .92, M_LINEN), (.92, .52, .78, M_DENIM), (1.66, .62, .60, M_LINEN)]):
        c = [sheet(lambda u, v, x=x, w=w, h=h, k=k: Vector((x + (u - .5) * w * (1 - .05 * v), .030 * math.sin(u * 11 + k) * (.25 + v) + .02 * math.sin(v * 5), sag(x) + .006 - h * v - .016 * math.sin(u * math.pi) * (1 - v) + .012 * noise.noise(Vector((u * 6, k, 0))) * v)), 22, 20, m, (1, 1.3), .003)]
        c += [B((.012, .03, .07), (x + s * w * .42, 0, sag(x) - .008), M_WOOD, .002) for s in (-1, 1)]
        kids.append(pivot("Cloth%d" % (k + 1), (x, 0, sag(x)), c))
    return prop("washing_line", o, kids)


def oak_plank():
    o = [B((1.45, .24, .058), (0, 0, .029), M_OAK, .01, warp=.006, seed=4, cuts=3)]
    for i in range(7): o.append(L([(0, .002), (.013, .002), (.012, .005), (0, .009)] if i % 3 else [(0, .0005), (.010, .0005), (.006, .0008)], (-.62 + i * .205, .07 * (-1) ** i, .056), M_IRON if i % 3 else M_SOOT, seg=12))
    p = paper(.21, .27, seed=6); p.data.transform(Matrix.Translation((.16, 0, .064)) @ Matrix.Rotation(math.radians(84), 4, "Z") @ Matrix.Rotation(math.radians(-90), 4, "X"))
    return prop("oak_plank", o + [p] + [L([(0, 0), (.006, 0), (0, .004)], (.16 + x * .11, y * .08, .068), M_CAST, seg=8) for x, y in ((-1, 1), (1, 1), (1, -1))])


def sawhorses():
    o = []
    for s in (-1, 1):
        o.append(beam((s * .62, -.42, .74), (s * .62, .42, .74), .10, .09, M_WOOD, 3 + s))
        for y in (-1, 1):
            for x in (-1, 1): o.append(beam((s * .62 + x * .03, y * .34, .72), (s * .62 + x * .20, y * .42, 0), .06, .04, M_WOOD, 5 + y))
            o.append(beam((s * .62 - .12, y * .38, .36), (s * .62 + .12, y * .38, .36), .05, .025, M_WOOD, 8))
    o += [B((1.9, .22, .035), (rnd.uniform(-.02, .02), y, .808), M_PINE, .004, (0, 0, rnd.uniform(-.6, .6)), warp=.004, seed=i, cuts=2) for i, y in enumerate((-.24, 0, .24))]
    def curl(a0, at):
        return tube([(at[0] + math.cos(a0 + i * .7) * (.016 + i * .0012), at[1] + i * .003, at[2] + .016 + math.sin(a0 + i * .7) * (.016 + i * .0012)) for i in range(12)], [.0035] * 12, M_PINE, 5)
    o += [curl(rnd.uniform(0, 6), (rnd.uniform(-.8, .8), rnd.uniform(-.5, .5), 0 if i % 3 else .826)) for i in range(30)]
    o += [B((.24, .07, .055), (-.55, -.05, .853), M_WAL2, .006), B((.055, .05, .06), (-.52, -.05, .90), M_WAL, .010, (0, -18, 0)), B((.045, .075, .003), (-.55, -.05, .885), M_STEEL, 0, (0, -45, 0))]
    return prop("sawhorses", o)


def broom():
    o = [tube([(0, 0, .30), (.004, 0, .8), (0, 0, 1.42)], [.013, .0125, .012], M_PINE, 10)] + [tube([(math.cos(a) * .012, math.sin(a) * .010, .36), (math.cos(a) * .05 * r, math.sin(a) * .028 * r, .20), (math.cos(a) * .115 * r + .006 * rnd.random(), math.sin(a) * .045 * r, rnd.uniform(0, .02))], [.003, .003, .002], M_STRAW, 4) for a, r in [(rnd.uniform(0, 6.28), rnd.uniform(.25, 1)) for _ in range(150)]]
    return prop("broom", o + [tube([(math.cos(a) * .022, math.sin(a) * .018, z) for a in [math.tau * i / 12 for i in range(12)]], .003, M_RED_VELVET, 5, True) for z in (.31, .325, .34)])


def crate():
    o = [B((.50, .02, .085), (0, s * .19, .05 + i * .098), M_PINE, .003, (0, 0, 0), warp=.002, seed=i) for i in range(3) for s in (-1, 1)] + [B((.02, .36, .085), (s * .24, 0, .05 + i * .098), M_PINE, .003, warp=.002, seed=i) for i in range(3) for s in (-1, 1)]
    o += [B((.035, .035, .29), (x * .215, y * .165, .145), M_WOOD, .003) for x in (-1, 1) for y in (-1, 1)] + [B((.48, .36, .015), (0, 0, .012), M_PINE, 0), sheet(lambda u, v: Vector(((u - .5) * .44, (v - .5) * .33, .235 + .03 * noise.noise(Vector((u * 5, v * 5, 1))))), 14, 10, M_SACK, (.5, .4))]
    o += [L([(0, 0), (.036, 0), (.036, .11), (.014, .15), (.014, .19), (0, .19)], (x, y, .20), M_GLAZE if i % 2 else M_CLAY, seg=14) for i, (x, y) in enumerate(((-.13, .06), (-.03, -.07), (.09, .05), (.16, -.06)))]
    return prop("crate", o)


def basket():
    o = [sheet(lambda u, v: Vector((math.cos(math.tau * u) * (.20 + .06 * v) * (1 + .012 * math.sin(u * 140) * (1 if int(v * 11.99) % 2 else -1)), math.sin(math.tau * u) * (.15 + .05 * v) * (1 + .012 * math.sin(u * 140)), .26 * v)), 120, 12, M_STRAW, (2, .4), .006), tube([(math.cos(a) * .262, math.sin(a) * .202, .262) for a in [math.tau * i / 30 for i in range(30)]], .010, M_STRAW, 7, True)]
    o += [sheet(lambda u, v, k=k, m=0: Vector(((u - .5) * .30 + k * .03, (v - .5) * .24 - k * .02, .24 + k * .035 + .035 * noise.noise(Vector((u * 5, v * 5, k))))), 16, 14, (M_LINEN, M_CALICO, M_LINEN)[k], (.6, .5), .006) for k in range(3)]
    return prop("basket", o)


def hand_cart():
    o = [B((.10, 1.7, .03), (-.42 + i * .105, 0, .62), M_WOOD, .004, warp=.003, seed=i, cuts=2) for i in range(9)]
    for s in (-1, 1):
        o += [beam((s * .49, -1.55, .72), (s * .49, .88, .58), .06, .07, M_OAK, 4), B((.03, 1.7, .20), (s * .485, 0, .74), M_WOOD, .004, warp=.003, seed=s)]
        w = [tube([(s * .60, math.cos(a) * .46, .46 + math.sin(a) * .46) for a in [math.tau * i / 36 for i in range(36)]], .030, M_OAK, 8, True), tube([(s * .60, math.cos(a) * .487, .46 + math.sin(a) * .487) for a in [math.tau * i / 36 for i in range(36)]], .012, M_IRON, 6, True), L([(0, -.06), (.055, -.06), (.065, 0), (.055, .07), (.03, .09), (0, .09)], (s * .60, 0, .46), M_OAK, (0, 90, 0), 18)]
        w += [beam((s * .60, math.cos(a) * .05, .46 + math.sin(a) * .05), (s * .60, math.cos(a) * .45, .46 + math.sin(a) * .45), .035, .025, M_OAK, i) for i, a in enumerate([math.tau * i / 10 for i in range(10)])]
        o += w
    o += [tube([(-.62, 0, .46), (.62, 0, .46)], .022, M_IRON, 10), B((.96, .06, .10), (0, 0, .54), M_OAK, .006), tube([(-.49, -1.5, .72), (.49, -1.5, .72)], .018, M_OAK, 10)]
    for i in range(4):
        def sack(u, v, i=i):
            a, b = math.tau * u, math.pi * v; return Vector(((-.22 if i % 2 else .22) + math.cos(a) * .19 * math.sin(b) ** .6 * (1 + .05 * noise.noise(Vector((u * 7, v * 7, i)))), (-.35 if i < 2 else .30) + math.sin(a) * .28 * math.sin(b) ** .6, .77 + math.cos(b) * .13))
        o.append(sheet(sack, 26, 16, M_SACK, (.7, .6)))
    return prop("hand_cart", o)


def crow():
    def f(u, v):
        t = v; r = .055 * math.sin(math.pi * min(1, t * 1.02)) ** .7 * (1.0 if t < .6 else 1 - (t - .6) * 1.3) + .001; a = math.tau * u
        return Vector((math.cos(a) * r, -.11 + .30 * t, .13 + math.sin(a) * r * .95 - .05 * t))
    def hd(u, v): a, b = math.tau * u, math.pi * v; return Vector((math.cos(a) * math.sin(b) * .034, -.115 + math.sin(a) * math.sin(b) * .042, .19 + math.cos(b) * .034))
    o = [sheet(f, 18, 16, M_CROW), sheet(hd, 16, 10, M_CROW), L([(.013, 0), (.009, .03), (0, .058)], (0, -.150, .188), M_CROW, (97, 0, 0), 8), sheet(lambda u, v: Vector(((u - .5) * (.05 + .03 * v), .12 + .15 * v, .075 - .02 * v)), 4, 4, M_CROW, thick=.006)]
    o += [tube([(s * .018, .01, .09), (s * .02, -.005, .04), (s * .02, .0, .0)], .0035, M_SOOT, 5) for s in (-1, 1)]
    wings = []
    for s in (-1, 1): wings.append(pivot("WingL" if s < 0 else "WingR", (s * .03, -.03, .155), [sheet(lambda u, v, s=s: Vector((s * (.035 + .30 * v), -.06 + .17 * u * (1 - .35 * v) + .06 * v + (.012 * math.sin(v * 40) if u == 1 else 0), .158 + .025 * math.sin(v * 3) * (1 - u))), 6, 16, M_CROW, thick=.004)]))
    return prop("crow", o, wings)


def tally_stump():
    o = [L([(0, .46), (.20, .46), (.215, .44), (.21, .2), (.24, .06), (.30, -.08)], (0, 0, 0), M_WOOD, seg=22)]
    for v in o[0].data.vertices: v.co.x *= 1 + .08 * noise.noise(v.co * 4); v.co.y *= 1 + .08 * noise.noise(v.co * 4 + Vector((5, 0, 0)))
    return prop("tally_stump", o)


def dandy_brush():
    """Back up, bristles down, the length across the hand."""
    M_BRIS = pbr("bristle", "rough_linen", tint=(.30, .22, .13), sat=.8)
    def back(u, v):
        a, b = math.tau * u, math.pi * v; c, s = math.cos(a), math.sin(a)
        return Vector((.092 * abs(c) ** .6 * (1 if c > 0 else -1) * math.sin(b) ** .35, .032 * abs(s) ** .7 * (1 if s > 0 else -1) * math.sin(b) ** .35, .030 + .011 * math.cos(b)))
    o = [sheet(back, 40, 14, M_WOOD)]
    for i in range(15):
        for k in range(5):
            x, y = (i - 7) * .0112 + rnd.uniform(-.002, .002), (k - 2) * .0105 + rnd.uniform(-.002, .002)
            o.append(L([(.0046, 0), (.0052, .012), (.0058, .024), (0, .025)], (x, y, .024), M_BRIS, (180 + rnd.uniform(-7, 7), rnd.uniform(-7, 7), 0), 7))
    return prop("dandy_brush", o)


def apple():
    M_APPLE = pbr("winter_apple", "rough_linen", tint=(.42, .07, .04), sat=1.3, rough=.45) if "rough" in pbr.__code__.co_varnames else flat("winter_apple", (.34, .035, .022), .36)
    def f(u, v):
        a, b = math.tau * u, math.pi * v; r = .036 * (1 + .05 * math.cos(5 * a) * (v - .3)) * (1 - .10 * v)
        dip = .014 * math.exp(-(math.sin(b) / .35) ** 2)
        return Vector((math.cos(a) * math.sin(b) * r, math.sin(a) * math.sin(b) * r, .036 + math.cos(b) * (.034 - dip)))
    return prop("apple", [sheet(f, 28, 20, M_APPLE), tube([(0, 0, .054), (.002, .001, .066), (.006, .002, .078)], [.0016, .0018, .0022], M_WOOD, 6)])


roots = [dandy_brush(), apple(), wanted_sheet(), smoke_pot(), scarecrow(), gallows(), signal_lamp(), washing_line(), oak_plank(), sawhorses(), broom(), crate(), basket(), hand_cart(), crow(), tally_stump()]
bpy.ops.export_scene.gltf(filepath=os.path.join(argv[0], "assets", "models", "frontier", "town_life.glb"), export_format="GLB", export_apply=True, export_yup=True, export_image_format="JPEG", export_jpeg_quality=84)
print("EXPORTED", len(roots), {r.name: sum(len(o.data.polygons) for o in r.children_recursive if o.type == "MESH") for r in roots})
exec(open(os.path.join(HERE, "_preview.py"), encoding="utf-8").read())
preview(roots, argv, {"dandy_brush": (.2, -5.2, 1.6), "apple": (-.2, -5.2, 1.6), "wanted_sheet": (-4.6, -2.4, 1), "smoke_pot": (-3.6, -2), "scarecrow": (-2.2, -.6), "gallows": (3.6, 4), "signal_lamp": (-.6, -2), "washing_line": (-3.4, 2.5), "oak_plank": (.6, -2.6), "sawhorses": (.6, -.8), "broom": (2.0, -2), "crate": (2.6, -2.4), "basket": (3.4, -2.4), "hand_cart": (4.4, -1), "crow": (-1.4, -3.2, .3), "tally_stump": (-1.4, -3.2)}, (0, -9.5, 3.4), (.2, 1, 1.4), 30)
