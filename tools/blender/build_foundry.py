"""The Tolland Bell Works (Chapter VIII), built headless in Blender:

  blender -b --factory-startup -P tools/blender/build_foundry.py -- <project_dir>

Writes assets/models/foundry/foundry.glb, one root per piece, front toward Blender -Y (Godot +Z).
The casting hall is one shell: 26 m wide, 52 m long, eaves at 8.6 m, its floor at z = 0 and its big
door in the -Y end. Anything the game moves (valve wheels, ladle, tank) is a piece of its own.
Surfaces called "molten" get their fire from shaders/molten.gdshader.
"""
import os, sys
_here = os.path.dirname(os.path.abspath(__file__))
exec(compile(open(os.path.join(_here, "build_train.py"), encoding="utf-8").read().split("ROOF = [(1.99")[0], "build_train.py", "exec"))
OUT = os.path.join(PROJ, "assets", "models", "foundry")
os.makedirs(OUT, exist_ok=True)

M_FBRICK = pbr("works_brick", "factory_brick", (.62, .50, .46), .7)
M_SOOT = pbr("sooted_brick", "factory_brick", (.30, .27, .26), .4)
M_FIREB = pbr("fire_brick", "factory_brick", (.78, .56, .40), .7)
M_PLATE = pbr("boiler_plate", "metal_plate_02", (.24, .22, .21), .35, .85)
M_RUSTY = pbr("rusted_plate", "metal_plate_02", (.42, .25, .17), .8, .6)
M_GIRD = pbr("girder_iron", "metal_plate_02", (.17, .15, .145), .3, .8)
M_CORR = pbr("works_roof", "corrugated_iron_02", (.40, .33, .30), .55, .5)
M_CLAY = pbr("mould_clay", "clay_plaster", (.62, .44, .32), .7)
M_SAND = pbr("moulding_sand", "gravelly_sand", (.27, .22, .19), .4)
M_SLAG = pbr("slag", "rock_face_03", (.17, .155, .16), .3)
M_COKE = pbr("coke", "rocks_ground_05", (.13, .125, .13), .1)
M_PIG = pbr("pig_iron", "metal_plate_02", (.30, .29, .30), .15, .8)
M_CINDER = pbr("cinder_silver_cast", "metal_plate_02", (.72, .70, .74), .15, 1.0)
M_MOLT = flat("molten", (.9, .35, .06), .6, 0, (1.0, .36, .06), 6.0)
M_COATG = pbr("office_oak", "old_wood_floor", (.40, .25, .16), .8)
M_GREENL = pbr("desk_leather", "rough_linen", (.09, .17, .12), .6)
M_PANE = flat("window_pane_clear2", (.30, .33, .33), .06)
next(n for n in M_PANE.node_tree.nodes if n.type == "BSDF_PRINCIPLED").inputs["Alpha"].default_value = .25
M_PANE.surface_render_method = "BLENDED"
M_DUSK = flat("window_dusk", (.10, .12, .16), .2, 0, (.26, .34, .50), .55)


def rivets(B, pts, r=.022, mat=None):
    for p, rot in pts: lathe(B, [(r, 0), (r * .8, r * .5), (0, r * .75)], p, mat or M_GIRD, 6, rot)


def ibeam(B, a, b, h=.34, w=.20, mat=None, up=Vector((0, 0, 1))):
    a, b = Vector(a), Vector(b); d = (b - a); L = d.length; X = d.normalized(); Y = up.cross(X)
    if Y.length < .01: Y = Vector((0, 1, 0)).cross(X)
    Y.normalize(); Z = X.cross(Y); R3 = Matrix((X, Y, Z)).transposed(); c = (a + b) / 2; mat = mat or M_GIRD
    B.box(c, (L, .03, h), mat, rot=R3)
    for s in (1, -1): B.box(c + Z * s * h / 2, (L, w, .035), mat, rot=R3)


def heap(B, rx, ry, h, mat, seed=0, lump=.18, n=44, m=16, uv=.55):
    """A tipped pile: steep, lumpy, its foot buried a little."""
    def p(i, j):
        t, a = j / m, math.tau * i / n
        r = t * (1 + .16 * noise.noise(Vector((math.cos(a) * 1.3 + seed, math.sin(a) * 1.3, 0))))
        x, y = rx * r * math.cos(a), ry * r * math.sin(a)
        z = h * (1 - t) ** .82 * (1 + .25 * noise.noise(Vector((x * .5 + seed, y * .5, 1)))) + lump * noise.noise(Vector((x * 2.6 + seed, y * 2.6, 3))) * (1 - .4 * t) - .12 * t
        return Vector((x, y, z))
    for j in range(m):
        for i in range(n):
            q = [p(i, j + 1), p(i + 1, j + 1), p(i + 1, j), p(i, j)] if j else [p(i, 1), p(i + 1, 1), p(0, 0)]
            B.quad(q, [(v.x * uv, v.y * uv) for v in q], mat).smooth = True


def brick_wall(B, W, L, top, holes, mat, thick=.5, arch=True):
    """A wall in frame W with arched openings [(u0, u1, v0, v1)], solid in depth, both faces shown."""
    cuts = sorted({0.0, L} | {x for h in holes for x in (h[0], h[1])} | {L * k / 12 for k in range(13)})
    def face(u0, u1, f0, f1, v0a, v0b):
        for n in (0.0, -thick):
            pts = [W.p(u0, v0a, n), W.p(u1, v0b, n), W.p(u1, f1, n), W.p(u0, f0, n)]; uv = [(u0 * .42, v0a * .42), (u1 * .42, v0b * .42), (u1 * .42, f1 * .42), (u0 * .42, f0 * .42)]
            if n: pts.reverse(); uv.reverse()
            B.quad(pts, uv, mat)
    for a, b in zip(cuts[:-1], cuts[1:]):
        if b - a < .001: continue
        m = (a + b) / 2; h = next((h for h in holes if h[0] < m < h[1]), None)
        if h is None: face(a, b, top(a), top(b), 0, 0); continue
        if h[2] > 0: face(a, b, h[2], h[2], 0, 0)
        c, r = (h[0] + h[1]) / 2, (h[1] - h[0]) / 2; k = 8
        rise = (lambda u: h[3] + .42 * r * (math.sqrt(max(0, 1 - ((u - c) / r) ** 2)))) if arch else (lambda u: h[3])
        for i in range(k):
            p, q = a + (b - a) * i / k, a + (b - a) * (i + 1) / k
            face(p, q, top(p), top(q), rise(p), rise(q))
            B.quad([W.p(p, rise(p), -thick), W.p(q, rise(q), -thick), W.p(q, rise(q), 0), W.p(p, rise(p), 0)], [(p * .42, 0), (q * .42, 0), (q * .42, .2), (p * .42, .2)], mat)
    for h in holes:
        for u, s in ((h[0], 1), (h[1], -1)):
            pts = [W.p(u, h[2], 0), W.p(u, h[2], -thick), W.p(u, h[3], -thick), W.p(u, h[3], 0)]; uv = [(0, h[2] * .42), (.2, h[2] * .42), (.2, h[3] * .42), (0, h[3] * .42)]
            if s < 0: pts.reverse(); uv.reverse()
            B.quad(pts, uv, mat)
        if h[2] > 0: W.box(B, h[0] - .1, h[1] + .1, h[2] - .14, h[2], -thick - .05, .08, M_STONE)


def iron_window(B, W, h, thick=.5):
    """Small panes in an iron frame, some of them gone."""
    n = -thick * .45; c, r = (h[0] + h[1]) / 2, (h[1] - h[0]) / 2
    nx, nz = max(3, round((h[1] - h[0]) / .42)), max(4, round((h[3] - h[2]) / .52)); du, dv = (h[1] - h[0]) / nx, (h[3] - h[2]) / nz
    for i in range(nx + 1):
        u = h[0] + i * du; e = h[3] + .42 * r * math.sqrt(max(0, 1 - ((u - c) / r) ** 2)); W.box(B, u - .02, u + .02, h[2], e, n - .02, n + .02, M_GIRD)
    for k in range(nz + 1): W.box(B, h[0], h[1], h[2] + k * dv - .02, h[2] + k * dv + .02, n - .018, n + .018, M_GIRD)
    for i in range(nx):
        for k in range(nz):
            if R.random() < .14: continue
            u, v = h[0] + i * du + .02, h[2] + k * dv + .02
            B.quad([W.p(u, v, n), W.p(u + du - .04, v, n), W.p(u + du - .04, v + dv - .04, n), W.p(u, v + dv - .04, n)], [(0, 0), (1, 0), (1, 1), (0, 1)], M_DUSK)


HX, HL, EAVE, RIDGE = 13.0, 52.0, 8.6, 13.2
Y0, Y1 = -HL / 2, HL / 2
DOOR = 3.1


@piece("hall_shell")
def _(B):
    slope = lambda u: EAVE + (RIDGE - EAVE) * (1 - abs(u - HX) / HX)
    front, back = Wall((-HX, Y0, 0), (1, 0, 0)), Wall((HX, Y1, 0), (-1, 0, 0))
    west, east = Wall((-HX, Y1, 0), (0, -1, 0)), Wall((HX, Y0, 0), (0, 1, 0))
    fh = [(HX - DOOR, HX + DOOR, 0, 4.7), (2.6, 5.6, 2.2, 5.6), (20.4, 23.4, 2.2, 5.6)]
    brick_wall(B, front, HX * 2, slope, fh, M_FBRICK); [iron_window(B, front, h) for h in fh[1:]]
    brick_wall(B, back, HX * 2, slope, [], M_SOOT)
    side = [(2.2 + 6.5 * k, 5.4 + 6.5 * k, 2.6, 6.2) for k in range(8)]
    for W in (west, east):
        brick_wall(B, W, HL, lambda u: EAVE, side, M_FBRICK); [iron_window(B, W, h) for h in side]
        for k in range(9):
            u = .55 + 6.36 * k
            W.box(B, u - .45, u + .45, 0, EAVE - .5, 0, .34, M_FBRICK, grain=0); W.box(B, u - .55, u + .55, EAVE - .5, EAVE - .3, -.02, .42, M_STONE)
            W.box(B, u - .38, u + .38, 0, EAVE - .9, -.95, -.5, M_SOOT, grain=0)
        W.box(B, 0, HL, EAVE - .3, EAVE, -.5, .22, M_STONE)
    for u in (HX - DOOR - .5, HX + DOOR + .1): front.box(B, u, u + .4, 0, 4.7, -.55, .12, M_STONE)
    # Door: the leaf is run back along the wall on its rail.
    front.box(B, HX - DOOR - .2, HX + 3 * DOOR + .5, 6.35, 6.5, .14, .24, M_GIRD)
    for i in range(16): front.box(B, HX + DOOR + .5 + i * .385, HX + DOOR + .5 + i * .385 + .375, .1, 6.1, .16, .24, M_RUSTY if i % 5 == 0 else M_TRIM_DARK, grain=2, uv_off=(i * .17, i * .11))
    for v in (.9, 3.1, 5.3): front.box(B, HX + DOOR + .5, HX + 3 * DOOR + .45, v, v + .2, .24, .29, M_GIRD)
    # Trusses, purlins, sheets, and the lantern roof the smoke leaves by.
    for k in range(9):
        y = Y0 + .55 + 6.36 * k
        for s in (1, -1):
            ibeam(B, (s * (HX - .5), y, EAVE - .1), (0, y, RIDGE - .25), .30, .18)
            ibeam(B, (s * (HX - .5), y, EAVE - .1), (0, y, EAVE + .55), .20, .14)
            for f in (.33, .66): x = s * (HX - .5) * (1 - f); ibeam(B, (x, y, EAVE - .1 + (RIDGE - EAVE - .15) * f), (x * .84, y, EAVE - .1 + .65 * f), .12, .10)
        ibeam(B, (0, y, EAVE + .55), (0, y, RIDGE - .25), .14, .12, up=Vector((1, 0, 0)))
    for s in (1, -1):
        for f in (.08, .36, .64, .9): x = s * HX * (1 - f); ibeam(B, (x, Y0, EAVE + (RIDGE - EAVE) * f - .02), (x, Y1, EAVE + (RIDGE - EAVE) * f - .02), .16, .10)
        for k in range(26):
            a, b = Y0 - .4 + k * 2.03, Y0 - .4 + (k + 1) * 2.03 + .04
            if R.random() < .05: continue
            x0, z0, x1, z1 = s * (HX + .7), EAVE - .15, s * 1.5, RIDGE - .46; o = .012 * (k % 2)
            pts = [(x0, a, z0 + o), (x0, b, z0 + o), (x1, b, z1 + o), (x1, a, z1 + o)]; uv = [(0, a * .5), (0, b * .5), (6, b * .5), (6, a * .5)]
            for up in (1, -1): q = pts if (s > 0) == (up > 0) else pts[::-1]; w = uv if (s > 0) == (up > 0) else uv[::-1]; B.quad([Vector(p) + Vector((0, 0, .02 * up)) for p in q], w, M_CORR)
        for k in range(26):
            a = Y0 + k * 2; B.box((s * 1.5, a + 1, RIDGE + .25), (.05, 1.7, .08), M_GIRD, rot=Rm(.5 * s, "Y")); B.box((s * 1.5, a, RIDGE + .15), (.08, .08, 1.3), M_GIRD)
        pts = [(s * 2.1, Y0, RIDGE + .62), (s * 2.1, Y1, RIDGE + .62), (0, Y1, RIDGE + 1.25), (0, Y0, RIDGE + 1.25)]
        for up in (1, -1): B.quad([Vector(p) + Vector((0, 0, .02 * up)) for p in (pts if (s > 0) == (up > 0) else pts[::-1])], [(0, 0), (0, 26), (1, 26), (1, 0)], M_CORR)
        # Crane rails on brackets down both walls.
        ibeam(B, (s * 11.75, Y0 + .6, 7.2), (s * 11.75, Y1 - .6, 7.2), .42, .28)
        for k in range(9): ibeam(B, (s * 12.4, Y0 + .55 + 6.36 * k, 6.9), (s * 11.6, Y0 + .55 + 6.36 * k, 6.9), .25, .2)


@piece("hall_sign")
def _(B):
    B.box((0, 0, 0), (9.2, .10, 1.25), M_SIGN); [B.box((0, -.02, z), (9.4, .14, .08), M_GIRD) for z in (.62, -.62)]
    letters(B, "TOLLAND BELL WORKS", (0, -.06, .12), .62, M_CREAMP, Matrix(((1, 0, 0), (0, 0, -1), (0, 1, 0))), .012)
    letters(B, "FOUNDERS IN BRONZE & SILVER", (0, -.06, -.36), .24, M_CREAMP, Matrix(((1, 0, 0), (0, 0, -1), (0, 1, 0))), .01)


@piece("hall_floor")
def _(B):
    n, m = 52, 104
    def p(i, j):
        x, y = -HX + .3 + (2 * HX - .6) * i / n, Y0 + HL * j / m
        return Vector((x, y, .035 * noise.noise(Vector((x * .8, y * .8, 0))) + .02 * noise.noise(Vector((x * 2.7, y * 2.7, 4)))))
    for i in range(n):
        for j in range(m): q = [p(i, j), p(i + 1, j), p(i + 1, j + 1), p(i, j + 1)]; B.quad(q, [(v.x * .4, v.y * .4) for v in q], M_SAND).smooth = True


@piece("runner_4")     # 4 m of casting channel, along Y: brick lips and metal running between
def _(B):
    for s in (1, -1):
        for k in range(8): B.box((s * .50, -1.75 + k * .5, .07), (.24, .485, .24), M_FIREB, rough=.02, seed=k + s, uv_off=(k * .3, 0))
        B.box((s * .40, 0, .02), (.06, 4, .10), M_SLAG)
    B.box((0, 0, -.06), (.8, 4, .1), M_SLAG)


@piece("runner_4_molten")
def _(B):
    for k in range(8):
        for i in range(3):
            x0, x1, a, b = -.37 + i * .2467, -.37 + (i + 1) * .2467, -2 + k * .5, -1.5 + k * .5
            B.quad([(x0, a, .085), (x1, a, .085), (x1, b, .085), (x0, b, .085)], [(x0, a), (x1, a), (x1, b), (x0, b)], M_MOLT)


@piece("plate_bridge")
def _(B):
    B.box((0, 0, .235), (1.9, 1.5, .03), M_RUSTY); [B.box((0, y, .21), (1.9, .06, .06), M_GIRD) for y in (-.7, 0, .7)]
    rivets(B, [((x, y, .25), None) for x in (-.8, -.4, 0, .4, .8) for y in (-.66, .66)])


@piece("cupola")       # the furnace: 9 m of riveted shell on four legs, tapped at the front
def _(B):
    for k in range(4): a = math.pi / 4 + k * math.pi / 2; c, s = math.cos(a) * 1.55, math.sin(a) * 1.55; lathe(B, [(.26, 0), (.26, .06), (.15, .1), (.13, 1.3), (.22, 1.4)], (c, s, 0), M_GIRD, 12)
    lathe(B, [(0, 1.32), (1.95, 1.32), (2.02, 1.4), (2.02, 1.62), (1.9, 1.66), (1.9, 5.6), (2.0, 5.64), (2.0, 5.8), (1.86, 5.86), (1.62, 7.4), (1.70, 7.44), (1.70, 7.58), (1.5, 7.62), (1.35, 11.5)], (0, 0, 0), M_PLATE, 40)
    for z in (2.6, 3.7, 4.8):
        lathe(B, [(1.905, z - .09), (1.935, z - .08), (1.935, z + .08), (1.905, z + .09)], (0, 0, 0), M_RUSTY, 40)
        rivets(B, [((1.93 * math.cos(a), 1.93 * math.sin(a), z), Matrix.Rotation(a, 3, "Z") @ Rm(math.pi / 2, "Y")) for a in [math.tau * i / 30 for i in range(30)]])
    # Bustle pipe and the blast nozzles off it.
    ring = [(2.62 * math.cos(math.tau * i / 40), 2.62 * math.sin(math.tau * i / 40), 3.15) for i in range(41)]; tube(B, ring, .27, M_RUSTY, 14)
    for i in range(8):
        a = math.tau * (i + .5) / 8; c, s = math.cos(a), math.sin(a)
        tube(B, [(c * 2.62, s * 2.62, 3.0), (c * 2.55, s * 2.55, 2.45), (c * 2.25, s * 2.25, 2.12), (c * 1.85, s * 1.85, 2.05)], .10, M_GIRD, 10)
        lathe(B, [(0, 0), (.09, .01), (.09, .05), (0, .055)], (c * 2.42, s * 2.42, 2.2), M_MOLT, 10, Matrix.Rotation(a, 3, "Z") @ Rm(math.pi / 2, "Y"))
    # Tap hole, spout and breast door.
    B.box((0, -1.93, 1.95), (1.05, .2, .85), M_FIREB); B.box((0, -2.04, 1.95), (.46, .04, .4), M_MOLT); [B.box((s * .58, -1.98, 1.95), (.1, .26, .95), M_GIRD) for s in (1, -1)]
    for s in (1, -1): B.box((s * .30, -2.75, 1.50), (.14, 1.7, .3), M_FIREB, rot=Rm(.14, "X"))
    B.box((0, -2.75, 1.36), (.7, 1.7, .1), M_PLATE, rot=Rm(.14, "X"))
    B.box((0, -2.75, 1.50), (.46, 1.72, .02), M_MOLT, rot=Rm(.14, "X"))
    # Charging deck at the shoulder.
    for a, b, c, d in ((-3.6, 3.6, 1.95, 3.7), (-3.6, 3.6, -3.7, -1.95), (-3.6, -1.95, -1.95, 1.95), (1.95, 3.6, -1.95, 1.95)): B.box(((a + b) / 2, (c + d) / 2, 5.7), (b - a, d - c, .06), M_RUSTY)
    for z in (6.2, 6.7): tube(B, [(-3.6, -3.7, z), (3.6, -3.7, z)], .025, M_GIRD, 6); [tube(B, [(s * 3.6, -3.7, z), (s * 3.6, 3.7, z)], .025, M_GIRD, 6) for s in (1, -1)]
    for x in (-3.6, -1.8, 0, 1.8, 3.6): tube(B, [(x, -3.7, 5.7), (x, -3.7, 6.7)], .025, M_GIRD, 6)
    for s in (1, -1): ibeam(B, (s * 3.5, -3.6, 5.55), (s * 3.5, 3.6, 5.55)); [ibeam(B, (s * 3.5, y, 0), (s * 3.5, y, 5.5), .2, .2) for y in (-3.6, 3.6)]


@piece("blast_main")   # 6 m of riveted air pipe along Y, on wall brackets
def _(B):
    tube(B, [(0, -3, 0), (0, 0, 0), (0, 3, 0)], .30, M_RUSTY, 18)
    for y in (-2.96, 0, 2.96): lathe(B, [(.30, -.05), (.39, -.04), (.39, .04), (.30, .05)], (0, y, 0), M_GIRD, 18, Rm(math.pi / 2, "X"))
    for y in (-1.5, 1.5): B.box((.30, y, -.32), (.6, .1, .1), M_GIRD); B.box((.42, y, -.16), (.1, .1, .4), M_GIRD)


@piece("blast_valve")  # stands on the floor, wheel spindle at (0, -.55, 1.32) toward -Y
def _(B):
    lathe(B, [(0, 0), (.42, 0), (.42, .06), (.30, .08), (.30, .62), (.42, .7), (.52, .95), (.52, 1.6), (.42, 1.85), (.30, 1.95), (.30, 2.7), (.40, 2.72), (.40, 2.8), (.30, 2.82), (.30, 3.6)], (0, 0, 0), M_RUSTY, 24)
    for z in (.95, 1.6): rivets(B, [((.52 * math.cos(a), .52 * math.sin(a), z), Matrix.Rotation(a, 3, "Z") @ Rm(math.pi / 2, "Y")) for a in [math.tau * i / 16 for i in range(16)]], .03)
    lathe(B, [(.26, 0), (.26, .05), (.12, .08), (.10, .22), (.05, .24), (.05, .30)], (0, -.45, 1.32), M_GIRD, 16, Rm(math.pi / 2, "X"))
    lathe(B, [(.13, 0), (.15, .02), (.15, .05), (.12, .07)], (.28, -.44, 1.9), M_BRASS, 18, Rm(math.pi / 2, "X")); lathe(B, [(.12, .055), (0, .056)], (.28, -.44, 1.9), M_IVORY, 18, Rm(math.pi / 2, "X"))


@piece("valve_hand")  # origin on its spindle, turning about Y
def _(B):
    ring = [(.36 * math.cos(math.tau * i / 28), 0, .36 * math.sin(math.tau * i / 28)) for i in range(29)]; tube(B, ring, .032, M_REDW, 10)
    for k in range(5): a = math.tau * k / 5; tube(B, [(0, .02, 0), (.18 * math.cos(a), .03, .18 * math.sin(a)), (.35 * math.cos(a), 0, .35 * math.sin(a))], .02, M_REDW, 8)
    lathe(B, [(0, -.05), (.06, -.045), (.07, 0), (.06, .05), (0, .055)], (0, .01, 0), M_REDW, 14, Rm(math.pi / 2, "X"))


@piece("quench_tank")  # hangs from the crane rail: origin at the middle of its bottom
def _(B):
    lathe(B, [(0, 0), (.88, .0), (.95, .06), (.95, 1.25), (1.02, 1.28), (1.02, 1.36), (.90, 1.36), (.90, 1.2), (0, 1.19)], (0, 0, 0), M_RUSTY, 30)
    for z in (.12, .66, 1.18): lathe(B, [(.95, z - .04), (.985, z - .035), (.985, z + .035), (.95, z + .04)], (0, 0, 0), M_GIRD, 30); rivets(B, [((.985 * math.cos(a), .985 * math.sin(a), z), Matrix.Rotation(a, 3, "Z") @ Rm(math.pi / 2, "Y")) for a in [math.tau * i / 20 for i in range(20)]])
    for s in (1, -1):
        for t in (1, -1): tube(B, [(s * .72, t * .62, 1.3), (s * .72, t * .62, 3.4)], .022, M_GIRD, 8)
    lathe(B, [(.16, 0), (.16, -.12), (.24, -.2), (.24, -.24), (0, -.22)], (0, 0, 0), M_BRASS, 16)
    # Painted band, so it reads as water from across the hall.
    lathe(B, [(.956, .30), (.956, .52)], (0, 0, 0), M_CREAMP, 30)
    for k in range(3):
        for i, t in enumerate("WATER"): a = k * 2.094 - 1.571 + (i - 2) * .165; letters(B, t, (.958 * math.cos(a), .958 * math.sin(a), .41), .19, M_NAVY, Matrix.Rotation(a + 1.571, 3, "Z") @ Matrix(((1, 0, 0), (0, 0, -1), (0, 1, 0))), .003)


@piece("crane")        # the travelling bridge, origin at floor level under its middle
def _(B):
    for s in (1, -1):
        ibeam(B, (-11.6, s * .75, 7.75), (11.6, s * .75, 7.75), .62, .30)
        for x in (-11.75, 11.75): disc_y(B, x, s * .95 - .06, 7.62, [(0, 0), (.24, 0), (.27, .03), (.24, .1), (0, .12)], M_PLATE, 16)
    for x in (-11.4, 11.4): B.box((x, 0, 7.75), (.3, 1.9, .5), M_GIRD)
    B.box((1.2, 0, 8.15), (1.5, 1.3, .25), M_PLATE); disc_x(B, .7, 0, 8.5, [(0, 0), (.3, 0), (.3, .06), (.2, .08), (.2, .9), (.3, .92), (.3, .98), (0, 1.0)], M_RUSTY, 1, 20)


@piece("great_ladle")  # swings from the crane: origin at its hook, 4.6 m above the lip
def _(B):
    for s in (1, -1):
        for k in range(22): lathe(B, [(.028, -.10), (.055, -.05), (.055, .05), (.028, .10)], (s * .05 * 0, 0, -.1 - k * .11), M_GIRD, 8) if s > 0 else None
    tube(B, [(-1.15, 0, -3.9), (-1.12, 0, -2.8), (0, 0, -2.5), (1.12, 0, -2.8), (1.15, 0, -3.9)], .07, M_GIRD, 10)
    lathe(B, [(0, -5.5), (.72, -5.5), (.80, -5.42), (.98, -3.6), (1.06, -3.58), (1.06, -3.46), (.90, -3.46), (.86, -3.75)], (0, 0, 0), M_PLATE, 32)
    lathe(B, [(.88, -3.72), (0, -3.70)], (0, 0, 0), M_MOLT, 32)
    for z in (-5.1, -4.3): lathe(B, [(.85 if z < -5 else .91, z - .05), (.90 if z < -5 else .97, z), (.86 if z < -5 else .93, z + .05)], (0, 0, 0), M_GIRD, 32)
    for s in (1, -1): disc_x(B, s * .95, 0, -3.95, [(0, 0), (.13, 0), (.13, .24), (0, .25)], M_GIRD, s, 14)


@piece("bell_mould")   # the clay cope of a tower bell, banded with iron, waiting in the sand
def _(B):
    lathe(B, [(1.18, 0), (1.20, .1), (1.08, .5), (.92, .95), (.80, 1.35), (.60, 1.62), (.30, 1.74), (.28, 1.95), (.40, 2.02), (.22, 2.06), (.14, 1.96)], (0, 0, 0), M_CLAY, 36)
    for z, r in ((.18, 1.185), (.62, 1.05), (1.06, .89), (1.42, .775)): lathe(B, [(r, z - .045), (r + .035, z - .04), (r + .03, z + .04), (r - .01, z + .045)], (0, 0, 0), M_GIRD, 36)
    for k in range(6): a = math.tau * k / 6; c, s = math.cos(a), math.sin(a); tube(B, [(c * 1.22, s * 1.22, .05), (c * 1.10, s * 1.10, .55), (c * .86, s * .86, 1.25), (c * .55, s * .55, 1.72)], .022, M_GIRD, 8)
    lathe(B, [(.14, 1.99), (0, 1.99)], (0, 0, 0), M_MOLT, 16)


BELL_P = [(0, 0), (.20, 0), (.24, .04), (.24, .10), (.42, .06), (.55, -.08), (.60, -.28), (.62, -.55), (.68, -.88), (.80, -1.20), (.97, -1.44), (1.04, -1.56), (1.03, -1.62), (.93, -1.60), (.84, -1.42), (.62, -1.05), (.52, -.60), (.48, -.25), (0, -.10)]


@piece("tower_bell")   # one of the three: cinder silver, still rough from the sand; origin at the crown
def _(B):
    lathe(B, [(r, z) for r, z in BELL_P], (0, 0, 0), M_CINDER, 48)
    for z, r in ((-.20, .59), (-.26, .605), (-.98, .73), (-1.06, .76), (-1.36, .915)): lathe(B, [(r - .01, z - .02), (r + .02, z), (r - .01, z + .02)], (0, 0, 0), M_CINDER, 48)
    for k in range(6): a = math.tau * k / 6; c, s = math.cos(a), math.sin(a); tube(B, [(c * .16, s * .16, .02), (c * .24, s * .24, .16), (c * .14, s * .14, .30), (0, 0, .34)], .045, M_CINDER, 8)
    lathe(B, [(0, -1.5), (.10, -1.48), (.13, -1.38), (.05, -1.2), (.03, -.3)], (0, 0, 0), M_GIRD, 14)
    for k, t in enumerate("RED HOLLOW 1891"): a = -1.571 + (k - 7) * .115; letters(B, t, (.70 * math.cos(a), .70 * math.sin(a), -.68), .16, M_CINDER, Matrix.Rotation(a + 1.571, 3, "Z") @ Rm(-.10, "X") @ Matrix(((1, 0, 0), (0, 0, -1), (0, 1, 0))), .02) if t != " " else None


@piece("bell_cradle")
def _(B):
    for s in (1, -1): B.box((s * .9, 0, .12), (.22, 2.6, .24), M_BEAM); B.box((s * .9, .0, 1.1), (.2, .24, 2.2), M_BEAM); [B.box((s * .9, t * .65, .72), (.14, .14, 1.55), M_BEAM, rot=Rm(t * .72, "X")) for t in (1, -1)]
    B.box((0, 0, 2.28), (2.4, .28, .28), M_BEAM); [B.box((s * .9, 0, 2.28), (.05, .34, .34), M_GIRD) for s in (1, -1)]


@piece("casting_pit")  # brick kerb of a pit, 3.4 m across
def _(B):
    for k in range(30): a = math.tau * k / 30; B.box((1.75 * math.cos(a), 1.75 * math.sin(a), .10), (.34, .355, .28), M_FIREB, rot=Matrix.Rotation(a, 3, "Z"), rough=.02, seed=k)
    lathe(B, [(1.6, .2), (1.56, .02), (0, .0)], (0, 0, 0), M_SAND, 30)


@piece("flask_stack")
def _(B):
    for i, (x, y, z, r) in enumerate(((0, 0, 0, .04), (.02, .03, .44, -.05), (1.35, .1, 0, .12), (1.32, .05, .44, .08), (.1, 0, .88, .16))):
        R3 = Rm(r, "Z"); c = Vector((x, y, z))
        for s in (1, -1): B.box(c + R3 @ Vector((0, s * .42, .21)), (1.1, .06, .42), M_RUSTY, rot=R3); B.box(c + R3 @ Vector((s * .55, 0, .21)), (.06, .9, .42), M_RUSTY, rot=R3); tube(B, [c + R3 @ Vector((s * .58, -.14, .25)), c + R3 @ Vector((s * .70, 0, .25)), c + R3 @ Vector((s * .58, .14, .25))], .018, M_GIRD, 6)
        B.box(c + R3 @ Vector((0, 0, .36)), (1.05, .8, .06), M_SAND, rot=R3)


@piece("pig_stack")
def _(B):
    for z in range(4):
        for k in range(6 - z % 2):
            c = ((k - 2.5 + .5 * (z % 2)) * .22, 0, .07 + z * .135) if z % 2 == 0 else (0, (k - 2) * .24, .07 + z * .135)
            B.box(c, (.15, 1.25, .12) if z % 2 == 0 else (1.35, .15, .12), M_PIG, rough=.02, seed=k + z * 7, uv_off=(k * .2, z * .3))


@piece("slag_heap")
def _(B): heap(B, 4.6, 3.6, 3.0, M_SLAG, 2, .42)


@piece("coke_heap")
def _(B): heap(B, 2.9, 2.4, 1.7, M_COKE, 5, .22)


@piece("sand_heap")
def _(B): heap(B, 1.7, 1.4, .95, M_SAND, 9, .05)


@piece("chimney")      # 26 m of stack behind the hall
def _(B):
    B.box((0, 0, 2.2), (3.4, 3.4, 4.4), M_FBRICK, grain=0); B.box((0, 0, 4.5), (3.7, 3.7, .3), M_STONE)
    lathe(B, [(1.45, 4.6), (1.42, 5), (.98, 24.2), (1.12, 24.4), (1.22, 24.9), (1.22, 25.6), (1.04, 26.0), (.8, 26.0), (.8, 24)], (0, 0, 0), M_FBRICK, 24)
    for z in (9, 14, 19): r = 1.42 - (z - 5) * .0229; lathe(B, [(r, z - .08), (r + .04, z - .07), (r + .04, z + .07), (r, z + .08)], (0, 0, 0), M_GIRD, 24)


@piece("yard_wall")    # 8 m bay
def _(B):
    B.box((0, 0, 1.35), (8, .34, 2.7), M_FBRICK, grain=0); B.box((0, 0, 2.77), (8.05, .5, .14), M_STONE)
    B.box((0, 0, 1.5), (.62, .56, 3.0), M_FBRICK, grain=0); B.box((0, 0, 3.06), (.76, .7, .14), M_STONE)
    lathe(B, [(0, 0)] + [(.0, .001)], (0, 0, 0), M_STONE, 3)


@piece("gate_post")
def _(B):
    B.box((0, 0, 1.9), (.9, .9, 3.8), M_FBRICK, grain=0); B.box((0, 0, 3.9), (1.1, 1.1, .2), M_STONE); lathe(B, [(.3, 4.0), (.16, 4.1), (.34, 4.35), (.36, 4.55), (.22, 4.78), (0, 4.86)], (0, 0, 0), M_STONE, 20)


@piece("gate_leaf")    # origin on its hinge, 2.6 m wide toward +X
def _(B):
    for z in (.25, 1.6, 2.75): B.box((1.3, 0, z), (2.6, .05, .08), M_GIRD)
    for k in range(14): x = .06 + k * .19; tube(B, [(x, 0, .1), (x, 0, 3.0)], .017, M_GIRD, 6); lathe(B, [(.035, 0), (.045, .03), (0, .16)], (x, 0, 3.0), M_GIRD, 6)
    for x in (0, 2.58): B.box((x, 0, 1.5), (.07, .07, 3.0), M_GIRD)


@piece("speaking_tube")  # brass mouthpiece on a wall plate, its pipe running up
def _(B):
    B.box((0, .02, 0), (.24, .04, .34), M_COATG); tube(B, [(0, -.06, 2.6), (0, -.06, .3), (0, -.07, .08), (0, -.12, .0), (0, -.2, .0)], .028, M_BRASS, 12)
    lathe(B, [(.028, 0), (.034, .03), (.05, .07), (.095, .11), (.10, .115), (.088, .108), (.03, .06)], (0, -.18, 0), M_BRASS, 22, Rm(math.pi / 2, "X"))
    for z in (.6, 1.5, 2.4): B.box((0, -.03, z), (.10, .07, .03), M_BRASS)


@piece("office")       # Tolland's glass box on its gantry: deck at z 4.2, 8 x 4.6 m, glass toward -Y
def _(B):
    D = 4.2
    B.box((0, 0, D - .06), (8.4, 6.4, .10), M_FLOOR)
    for y in (-3.1, 0, 3.0): ibeam(B, (-4.2, y, D - .26), (4.2, y, D - .26))
    for x in (-4.0, 4.0):
        for y in (-3.1, 3.0): ibeam(B, (x, y, 0), (x, y, D - .4), .24, .24)
    # Room: back and side panelling, glazed front with a door at the east end.
    y0, y1 = -1.9, 3.0
    B.box((0, y1, D + 1.45), (8, .1, 2.9), M_BOARDS, grain=2); B.box((-4, .55, D + 1.45), (.1, 4.9, 2.9), M_BOARDS, grain=2); B.box((4, .55, D + 1.45), (.1, 4.9, 2.9), M_BOARDS, grain=2)
    B.box((0, .55, D + 2.95), (8.4, 5.3, .1), M_COATG); B.box((0, y0, D + 2.72), (8, .14, .36), M_COATG)
    for a, b in ((-4, 2.6), (3.8, 4)): B.box(((a + b) / 2, y0, D + .42), (b - a, .1, .84), M_COATG)
    for k in range(10): x = -4 + k * .733; B.box((x, y0, D + 1.68), (.05, .09, 1.7), M_COATG)
    for z in (.86, 1.42, 1.98): B.box((-.7, y0, D + z), (6.6, .07, .04), M_COATG)
    B.quad([(-4, y0, D + .86), (2.6, y0, D + .86), (2.6, y0, D + 2.55), (-4, y0, D + 2.55)], [(0, 0), (1, 0), (1, 1), (0, 1)], M_PANE)
    B.box((3.72, y0 + .55, D + 1.1), (.05, 1.05, 2.2), M_COATG)
    letters(B, "S. TOLLAND", (-1.0, y0 - .02, D + 1.7), .30, M_GOLD, Matrix(((1, 0, 0), (0, 0, -1), (0, 1, 0))), .002)
    # Gantry rail, open at the west end where the stair comes up from the hall.
    for z in (.5, 1.0): tube(B, [(-3.0, -3.15, D + z), (4.2, -3.15, D + z), (4.2, -1.9, D + z)], .024, M_GIRD, 8); tube(B, [(-4.2, -3.15, D + z), (-4.2, -1.9, D + z)], .024, M_GIRD, 8)
    for x in [-3.0 + .9 * k for k in range(9)]: tube(B, [(x, -3.15, D), (x, -3.15, D + 1.0)], .022, M_GIRD, 8)
    n = 21
    for k in range(n): B.box((-3.6, -3.2 - .15 - k * .30, D - .1 - k * .2), (1.15, .32, .04), M_RUSTY)
    for x in (-4.17, -3.03):
        ibeam(B, (x, -3.2, D - .15), (x, -3.2 - n * .30, .02), .24, .10); tube(B, [(x, -3.2, D + .95), (x, -3.2 - n * .3, 1.1)], .022, M_GIRD, 8)
        for k in range(0, n, 4): tube(B, [(x, -3.3 - k * .3, D - .1 - k * .2), (x, -3.3 - k * .3, D + .9 - k * .2)], .02, M_GIRD, 6)


@piece("desk")
def _(B):
    for s in (1, -1):
        B.box((s * .72, 0, .38), (.46, .86, .72), M_COATG)
        for k in range(3): B.box((s * .72, -.44, .17 + k * .23), (.38, .02, .19), M_WAL); lathe(B, [(.018, 0), (.022, .012), (0, .02)], (s * .72, -.45, .17 + k * .23), M_BRASS, 10, Rm(math.pi / 2, "X"))
    B.box((0, 0, .77), (2.05, 1.0, .06), M_WAL); B.box((0, 0, .803), (1.5, .72, .006), M_GREENL)
    for k in range(5): B.box((-.72 + .01 * k, .22, .83 + k * .045), (.34, .26, .04), M_CLOTHS[k % 4], rot=Rm(.1 * k, "Z"))
    B.box((.35, -.1, .81), (.24, .33, .004), M_PAPERY, rot=Rm(.2, "Z")); lathe(B, [(.04, 0), (.045, .03), (.02, .05)], (.72, .1, .8), M_BOTTLES[3], 14)
    lathe(B, [(.10, 0), (.10, .02), (.02, .04), (.02, .26), (.05, .30), (.04, .33)], (-.35, .25, .8), M_BRASS, 16); lathe(B, [(.16, .30), (.15, .40), (.05, .48), (.04, .47), (.13, .39), (.14, .30)], (-.35, .25, .8), M_BOTTLES[1], 20); lathe(B, [(.0, .31), (.035, .33), (.03, .41), (0, .45)], (-.35, .25, .8), M_LAMPG, 12)


@piece("order_ledger")   # the open order book, readable from above
def _(B):
    B.box((0, 0, .012), (.62, .42, .024), M_LEATHER)
    for s in (1, -1):
        for i in range(8):
            f = lambda t: .030 + .020 * min(1, t * 9) - .012 * max(0, t - .9) * 10
            a, b = i / 8, (i + 1) / 8; B.quad([(s * a * .29, -.19, f(a)), (s * b * .29, -.19, f(b)), (s * b * .29, .19, f(b)), (s * a * .29, .19, f(a))][::s], [(0, 0)] * 4, M_PAPERW).smooth = True
    flatr = Matrix.Identity(3)
    for k, t in enumerate(("Cinder Rest", "Red Hollow", "Coffin Creek", "Red Hollow, three", "Saltwell, one")): letters(B, t, (-.25, .13 - k * .052, .0503), .030, M_INK, flatr, .0004, "LEFT")
    for k, t in enumerate(("The Great Bell", "to be recast", "No charge. Family.", "J. Harlan")): letters(B, t, (.035, .10 - k * .066, .0503), .029, M_INK, flatr, .0004, "LEFT")


@piece("filing_cabinet")
def _(B):
    B.box((0, 0, .95), (1.3, .5, 1.9), M_COATG)
    for i in range(4):
        for j in range(8): B.box((-.48 + i * .32, -.255, .17 + j * .225), (.29, .02, .195), M_WAL); B.box((-.48 + i * .32, -.268, .19 + j * .225), (.10, .008, .05), M_BRASS)


@piece("work_lamp")      # gas mantle in a cage, hung from the trusses; origin at its hook
def _(B):
    tube(B, [(0, 0, 0), (0, 0, -1.2)], .012, M_GIRD, 6); lathe(B, [(.04, -1.2), (.10, -1.24), (.34, -1.42), (.36, -1.44), (.33, -1.43), (.08, -1.27)], (0, 0, 0), M_PLATE, 22)
    lathe(B, [(0, -1.62), (.05, -1.60), (.085, -1.5), (.07, -1.38), (.04, -1.3)], (0, 0, 0), M_LAMPG, 14)
    for k in range(6): a = math.tau * k / 6; tube(B, [(.10 * math.cos(a), .10 * math.sin(a), -1.34), (.13 * math.cos(a), .13 * math.sin(a), -1.5), (.03 * math.cos(a), .03 * math.sin(a), -1.68)], .005, M_GIRD, 5)


for r in OUT_ROOTS: r.location = (0, 0, 0)
bpy.ops.object.select_all(action="SELECT")
P = os.path.join(OUT, "foundry.glb")
bpy.ops.export_scene.gltf(filepath=P, export_format="GLB", use_selection=True, export_image_format="JPEG", export_jpeg_quality=82, export_apply=True)
print("EXPORTED", len(OUT_ROOTS), os.path.getsize(P) // 1024, "KB")
