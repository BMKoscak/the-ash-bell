"""Saltwell and what lies under it (Chapters IX and X), built headless in Blender:

  blender -b --factory-startup -P tools/blender/build_salt.py -- <project_dir>

Writes assets/models/salt/salt.glb, one root per piece, front toward Blender -Y (Godot +Z).
Pieces that swing or turn have their origin at the pivot: great_bell and its clapper at the crown,
swing_seat at the bar it hangs from.
"""
import os
_here = os.path.dirname(os.path.abspath(__file__))
exec(compile(open(os.path.join(_here, "build_foundry.py"), encoding="utf-8").read().split("HX, HL, EAVE, RIDGE")[0], "build_foundry.py", "exec"))
OUT = os.path.join(PROJ, "assets", "models", "salt")
os.makedirs(OUT, exist_ok=True)
noise = __import__("mathutils").noise

M_SALT = pbr("salt", "clay_plaster", (1.25, 1.22, 1.18), 0.0)
M_SALTR = pbr("salt_rock", "rock_face_03", (1.55, 1.48, 1.42), 0.0)
M_CUT = pbr("cut_stone", "red_sandstone_wall", (.70, .69, .72), .3)
M_STONEUP = pbr("standing_stone", "rock_face_03", (.62, .60, .63), .2)
M_GBELL = pbr("great_bell_bronze", "metal_plate_02", (.42, .34, .24), .45, 1.0)
M_OLDW = pbr("old_oak", "planks_brown_10", (.34, .28, .24), .7)
M_POST = pbr("post_paint", "distressed_painted_planks", (.70, .70, .66), .4)
M_BLOODCORD = flat("rope_cord", (.30, .23, .15), .95)
STAND = Matrix(((1, 0, 0), (0, 0, -1), (0, 1, 0)))


def rough_lathe(B, prof, mat, seg, amp, freq=1.6, seed=0, squash=(1, 1), uv=.5):
    """A turned shape knocked about: for rock and salt that grew."""
    def p(j, i):
        r, z = prof[j]; a = math.tau * i / seg; x, y = math.cos(a), math.sin(a)
        k = 1 + amp * noise.noise(Vector((x * freq + seed, y * freq, z * freq * .8))) + amp * .5 * noise.noise(Vector((x * freq * 3 + seed, y * freq * 3, z * freq * 2.6)))
        return Vector((x * r * k * squash[0], y * r * k * squash[1], z))
    for j in range(len(prof) - 1):
        for i in range(seg):
            q = [p(j, i), p(j, i + 1), p(j + 1, i + 1), p(j + 1, i)]
            if prof[j + 1][0] == 0: q = q[:3]
            elif prof[j][0] == 0: q = [q[0], q[2], q[3]]
            B.quad(q, [((v.x + v.y) * uv, v.z * uv) for v in q], mat).smooth = True


# ------------------------------------------------------------------ Saltwell, above ground

@piece("street_lamp")
def _(B):
    B.box((0, 0, .10), (.34, .34, .2), M_CUT); B.box((0, 0, 1.45), (.11, .11, 2.5), M_POST)
    for z in (.32, 2.5): B.box((0, 0, z), (.17, .17, .07), M_POST)
    tube(B, [(0, 0, 2.66), (0, 0, 2.78)], .03, M_GIRD, 8); B.box((0, 0, 2.79), (.26, .26, .03), M_GIRD)
    for x in (1, -1):
        for y in (1, -1): B.box((x * .13, y * .13, 2.99), (.018, .018, .38), M_GIRD, rot=Rm(x * .10, "Y") @ Rm(-y * .10, "X"))
    lathe(B, [(.235, 3.18), (.20, 3.22), (.07, 3.34), (.06, 3.40), (.03, 3.43), (0, 3.44)], (0, 0, 0), M_GIRD, 4)
    lathe(B, [(0, 2.81), (.05, 2.83), (.075, 2.92), (.06, 3.02), (.03, 3.10), (0, 3.12)], (0, 0, 0), M_LAMPG, 14)


@piece("town_arch")
def _(B):
    for s in (1, -1):
        B.box((s * 4.4, 0, 2.6), (.26, .26, 5.2), M_POST); B.box((s * 4.4, 0, .15), (.5, .5, .3), M_CUT)
        B.box((s * 3.9, 0, 4.35), (.12, .12, 1.4), M_POST, rot=Rm(s * .78, "Y"))
    B.box((0, 0, 5.05), (9.6, .2, .24), M_POST); B.box((0, 0, 5.95), (6.4, .08, 1.35), M_CREAMP); [B.box((0, 0, z), (6.6, .14, .09), M_POST) for z in (5.27, 6.65)]
    letters(B, "SALTWELL", (0, -.045, 6.10), .78, M_INK, STAND, .012); letters(B, "POPULATION 206", (0, -.045, 5.49), .27, M_INK, STAND, .01)
    BACK = Matrix.Rotation(math.pi, 3, "Z") @ STAND; letters(B, "COME BACK SOON", (0, .045, 5.86), .56, M_INK, BACK, .012)
    B.box((0, 0, 6.78), (6.9, .36, .05), M_POST)


@piece("swing_frame")
def _(B):
    for s in (1, -1):
        for t in (1, -1): tube(B, [(s * 1.35, t * .85, 0), (s * 1.15, 0, 2.75)], .055, M_POST, 8)
        B.box((s * 1.26, 0, 1.2), (.06, 1.0, .09), M_POST)
    tube(B, [(-1.45, 0, 2.75), (1.45, 0, 2.75)], .065, M_POST, 10)


@piece("swing_seat")   # hangs from the bar; origin on the bar
def _(B):
    for s in (1, -1): tube(B, [(s * .26, 0, 0), (s * .26, .004, -1.1), (s * .26, 0, -2.2)], .012, M_BLOODCORD, 6); lathe(B, [(.028, -.03), (.034, 0), (.028, .03)], (s * .26, 0, 0), M_BLOODCORD, 8)
    B.box((0, 0, -2.21), (.66, .24, .035), M_POST, rough=.004)


@piece("register_stand")
def _(B):
    B.box((0, 0, .5), (.12, .12, 1.0), M_WAL); [B.box((0, 0, .04), (.55 if k else .1, .1 if k else .55, .08), M_WAL) for k in (0, 1)]
    T = Rm(.42, "X"); O = Vector((0, 0, 1.05))
    def slab(c, s, m): B.box(O + T @ Vector(c), s, m, rot=T)
    slab((0, 0, 0), (.74, .52, .03), M_WAL); slab((0, -.26, .025), (.74, .03, .05), M_WAL); slab((0, 0, .030), (.64, .44, .02), M_LEATHER)
    for s in (1, -1): slab((s * .152, .0, .046), (.296, .40, .012), M_PAPERW)
    ink = lambda t, x, y, z, k: letters(B, t, O + T @ Vector((x, y, .0525)), k, M_INK, T, .0004, "LEFT")
    ink("Oct. 7   T. Bright, Laredo", -.285, .135, 0, .022); ink("Oct. 8   Wm. Ashe & wife", -.285, .09, 0, .022); ink("Oct. 9", .02, .125, 0, .030); ink("M. Harlan", .02, .07, 0, .044); ink("Red Hollow", .02, .02, 0, .036)
    tube(B, [O + T @ Vector((.2, -.12, .06)), O + T @ Vector((.33, -.05, .07))], .005, M_GIRD, 6)


for k, (rx, ry, h) in enumerate(((3.4, 2.2, .85), (1.6, 1.2, .5), (5.2, 3.6, 1.7))):
    @piece("salt_drift_%d" % k)
    def _(B, rx=rx, ry=ry, h=h, k=k): heap(B, rx, ry, h, M_SALT, seed=k * 3.1, lump=.10, n=40, m=14, uv=.4)


def crystal(B, at, h, r, tilt, mat, seed):
    R3 = Matrix.Rotation(tilt[0], 3, "X") @ Matrix.Rotation(tilt[1], 3, "Y") @ Matrix.Rotation(seed, 3, "Z"); o = Vector(at)
    lo, hi = [], []
    # A six-sided blade, one pair of faces wide, cut to an off-centre chisel point.
    r *= .72; h *= 1.35; S = 6; tip = o + R3 @ Vector((r * .22, -r * .12, h + r * 1.5))
    for k in range(S): a = math.tau * k / S; x, y = math.cos(a) * r * 1.25, math.sin(a) * r * .8; lo.append(o + R3 @ Vector((x, y, -.1))); hi.append(o + R3 @ Vector((x * .9, y * .9, h - (r * .5 if k in (1, 2) else 0) + (r * .25 if k == 4 else 0))))
    for k in range(S):
        n = (k + 1) % S
        B.quad([lo[k], lo[n], hi[n], hi[k]], [(0, 0), (r * 1.2, 0), (r * 1.2, h), (0, h)], mat); B.quad([hi[k], hi[n], tip], [(0, 0), (r, 0), (r * .5, r * 1.5)], mat)


@piece("salt_crystals")
def _(B):
    rnd = __import__("random").Random(5)
    for k in range(46):
        a, d = rnd.uniform(0, math.tau), rnd.uniform(0, .75) ** .8; s = 1.2 - d
        crystal(B, (math.cos(a) * d, math.sin(a) * d * .8, 0), rnd.uniform(.12, .62) * s, rnd.uniform(.05, .17) * s, (-math.sin(a) * d * .7 + rnd.uniform(-.2, .2), math.cos(a) * d * .7 + rnd.uniform(-.2, .2)), M_SALT, rnd.uniform(0, 1.5))


# ------------------------------------------------------------------ the Great Bell, below

BELL_P = [(0, 0), (.20, 0), (.24, .04), (.24, .10), (.42, .06), (.55, -.08), (.60, -.28), (.62, -.55), (.68, -.88), (.80, -1.20), (.97, -1.44), (1.04, -1.56), (1.03, -1.62), (.93, -1.60), (.84, -1.42), (.62, -1.05), (.52, -.60), (.48, -.25), (0, -.10)]
GS = 3.3
@piece("great_bell")   # crown at the origin, lip 5.3 m below, 6.9 m across
def _(B):
    lathe(B, [(r * GS, z * GS) for r, z in BELL_P], (0, 0, 0), M_GBELL, 96)
    for z, r in ((-.20, .59), (-.25, .60), (-.93, .705), (-1.02, .74), (-1.30, .875), (-1.36, .915), (-1.50, 1.00)): lathe(B, [(r * GS - .03, z * GS - .05), (r * GS + .05, z * GS), (r * GS - .03, z * GS + .05)], (0, 0, 0), M_GBELL, 96)
    for k in range(8): a = math.tau * k / 8; c, s = math.cos(a), math.sin(a); tube(B, [(c * .5, s * .5, .0), (c * .82, s * .82, .5), (c * .45, s * .45, .95), (0, 0, 1.05)], .13, M_GBELL, 10)
    def ring(text, rr, z, size, lean, step, depth, start):
        for k, t in enumerate(text):
            if t == " ": continue
            a = start + (k - (len(text) - 1) / 2) * step
            letters(B, t, (rr * math.cos(a), rr * math.sin(a), z), size, M_GBELL, Matrix.Rotation(a + 1.571, 3, "Z") @ Rm(lean, "X") @ STAND, depth)
    for q in range(3): ring("RUTH", 2.13, -2.45, .92, -.13, .30, .09, -1.571 + q * math.tau / 3)
    ring("SHE ONLY SLEEPS  *  J HARLAN MADE ME  *  ANNO 1771  *  ", 2.79, -4.02, .34, -.42, math.tau / 55, .05, -1.571)
    for k in range(12):
        a = math.tau * k / 12 + .13; o = Vector((2.02 * math.cos(a), 2.02 * math.sin(a), -1.25))
        tube(B, [o, o + Vector((math.cos(a) * .02, math.sin(a) * .02, -.45))], .05, M_GBELL, 8)


@piece("great_clapper")
def _(B): lathe(B, [(0, -5.35), (.18, -5.32), (.40, -5.10), (.46, -4.82), (.36, -4.52), (.17, -4.25), (.10, -3.2), (.08, -1.0), (.08, -.3), (0, -.28)], (0, 0, 0), M_GIRD, 28)


@piece("great_yoke")   # the headstock: turns with the bell
def _(B):
    B.box((0, 0, 1.0), (7.6, 1.05, 1.0), M_OLDW, rough=.03); B.box((0, 0, 1.72), (4.4, .85, .6), M_OLDW, rough=.03)
    for x in (-2.6, -1.1, 1.1, 2.6): B.box((x, 0, 1.0), (.2, 1.13, 1.08), M_GIRD); [rivets(B, [((x, s * -.57, z), Rm(s * math.pi / 2, "X")) for z in (.7, 1.0, 1.3)], .05) for s in (1, -1)]
    for s in (1, -1): disc_x(B, s * 3.8, 0, 1.0, [(0, 0), (.24, 0), (.24, .75), (.17, .8), (0, .8)], M_GIRD, s, 20)


@piece("great_frame")  # two leaning towers; the headstock's pins ride at z = 11
def _(B):
    for s in (1, -1):
        x = s * 4.35
        for t in (1, -1):
            B.box((x, t * 1.9, 5.4), (.62, .62, 11.5), M_OLDW, rot=Rm(t * .30, "X"), rough=.02)
            B.box((x, t * 3.55, .25), (1.3, 1.3, .9), M_CUT, rough=.03, seed=int(t + s * 2))
        for z, w in ((2.2, 5.9), (5.0, 4.2), (7.8, 2.6)): B.box((x, 0, z), (.42, w, .42), M_OLDW, rough=.02); [B.box((x + s * .02, q * w * .44, z), (.52, .12, .56), M_GIRD) for q in (1, -1)]
        for t in (1, -1): B.box((x + s * .1, 0, 3.6), (.2, 4.9, .3), M_OLDW, rot=Rm(t * .58, "X"))
        B.box((x, 0, 10.75), (.9, 1.5, .6), M_OLDW); lathe(B, [(.36, -.45), (.40, -.4), (.40, .4), (.36, .45)], (x, 0, 11.0), M_GIRD, 20, Rm(math.pi / 2, "Y"))
    B.box((0, 3.5, .4), (8.4, .5, .5), M_OLDW); B.box((0, -3.5, .4), (8.4, .5, .5), M_OLDW)


@piece("bell_crack")   # the split, laid just off the metal; shown when the round goes home
def _(B):
    rnd = __import__("random").Random(11); prof = [(r * GS, z * GS) for r, z in BELL_P[4:12]]
    def on(a, t):
        t = max(0, min(.999, t)) * (len(prof) - 1); i = int(t); f = t - i; r = prof[i][0] * (1 - f) + prof[i + 1][0] * f + .10; z = prof[i][1] * (1 - f) + prof[i + 1][1] * f
        return Vector((r * math.cos(a), r * math.sin(a), z))
    def run(a, t, dt, n, w):
        for k in range(n):
            a2, t2 = a + rnd.uniform(-.075, .075), t - dt * rnd.uniform(.6, 1.3); w2 = w * (1 - (k + 1) / n) + .003
            B.quad([on(a - w, t), on(a + w, t), on(a2 + w2, t2), on(a2 - w2, t2)], [(0, 0), (1, 0), (1, 1), (0, 1)], M_BLACK)
            if n > 6 and k in (3, 6, 9): run(a2, t2, dt * .55, 5, w2 * .7)
            a, t, w = a2, t2, w2
    run(-1.571 + .55, 1.0, .068, 14, .030)


@piece("dais")         # 34 m of floor cut in rings round the bell
def _(B):
    rings = [0, 3.2, 5.6, 8.2, 11.0, 14.0, 17.4]
    for j in range(6):
        r0, r1 = rings[j], rings[j + 1]; n = 10 + 8 * j; top = .02 + .012 * (j % 2)
        for k in range(n):
            a0, a1 = math.tau * (k + .06 / max(1, r1)) / n + j * .2, math.tau * (k + 1 - .06 / max(1, r1)) / n + j * .2; z = top + R.uniform(-.012, .012); q = []
            m = 4
            for i in range(m):
                p, w = a0 + (a1 - a0) * i / m, a0 + (a1 - a0) * (i + 1) / m
                f = [(r0 + .03, p), (r1 - .03, p), (r1 - .03, w), (r0 + .03, w)]; v = [Vector((r * math.cos(a), r * math.sin(a), z)) for r, a in f]
                B.quad(v, [(u.x * .3 + k * .37, u.y * .3 + j * .21) for u in v], M_CUT)
    lathe(B, [(17.4, -.01), (0, -.012)], (0, 0, 0), M_BLACK, 64)


@piece("shelter")      # a standing slab with room behind it for one
def _(B):
    n, m = 14, 12
    def p(u, v, f):
        w = 1.0 * (1 - .20 * v ** 3); x = (u * 2 - 1) * w; z = v * 3.5 - .25
        return Vector((x + .09 * noise.noise(Vector((z * 1.1, f, 2))), f * (.34 - .10 * v) + .13 * noise.noise(Vector((x * 1.4, z * 1.2, f * 3))), z + .28 * noise.noise(Vector((x * 1.2, 5, 0))) * v))
    for i in range(n):
        for j in range(m):
            for f in (1, -1): q = [p(i / n, j / m, f), p((i + 1) / n, j / m, f), p((i + 1) / n, (j + 1) / m, f), p(i / n, (j + 1) / m, f)]; q = q if f < 0 else q[::-1]; B.quad(q, [(v.x * .4 + f, v.z * .4) for v in q], M_STONEUP).smooth = True
    for j in range(m):
        for u, s in ((0, 1), (1, -1)): q = [p(u, j / m, 1), p(u, j / m, -1), p(u, (j + 1) / m, -1), p(u, (j + 1) / m, 1)][::s]; B.quad(q, [(v.y * .4, v.z * .4) for v in q], M_STONEUP).smooth = True
    for i in range(n): q = [p(i / n, 1, -1), p((i + 1) / n, 1, -1), p((i + 1) / n, 1, 1), p(i / n, 1, 1)]; B.quad(q, [(v.x * .4, v.y * .4) for v in q], M_SALT).smooth = True
    heap(B, 1.45, .95, .42, M_SALT, seed=2, lump=.08, n=30, m=8, uv=.4)


@piece("salt_spike")
def _(B): rough_lathe(B, [(.95, -.2), (.80, .15), (.55, .7), (.38, 1.5), (.24, 2.4), (.12, 3.2), (0, 3.7)], M_SALTR, 22, .28, 1.5, 1)


@piece("salt_fang")    # hangs; origin at the roof
def _(B):
    for x, y, k in ((0, 0, 1), (.9, .3, .55), (-.6, .7, .7), (-.3, -.8, .42)): rough_lathe(B, [(0, -5.6 * k), (.10 * k, -4.6 * k), (.24 * k, -3.0 * k), (.42 * k, -1.4 * k), (.75 * k, .1), (.95 * k, .5)], M_SALTR, 18, .3, 1.4, k * 7) if (x, y) == (0, 0) else tube(B, [(x, y, .4), (x, y, -1.2 * k), (x + .05, y, -3.2 * k)], .16 * k, M_SALTR, 9)


@piece("salt_column")  # floor to roof, for the edge of the hall
def _(B): rough_lathe(B, [(2.4, -.3), (1.9, .5), (1.35, 2.0), (1.05, 5.0), (1.0, 9.0), (1.25, 12.5), (1.9, 15.5), (2.8, 17.5)], M_SALTR, 28, .30, 1.2, 4)


@piece("gallery_6")    # six metres of passage cut through salt, walls and roof, along Y
def _(B):
    n, m = 26, 14
    def p(i, j):
        t = i / n; a = math.pi * (t * 1.16 - .08); y = -3.0 + 6.0 * j / m; e = 0 if j in (0, m) else 1
        r = 1 + e * .10 * noise.noise(Vector((math.cos(a) * 2, math.sin(a) * 2, y * .8))) + e * .05 * noise.noise(Vector((math.cos(a) * 6, math.sin(a) * 6, y * 2.2)))
        return Vector((math.cos(a) * 2.35 * r, y, math.sin(a) * 3.7 * r))
    for i in range(n):
        for j in range(m): q = [p(i, j), p(i, j + 1), p(i + 1, j + 1), p(i + 1, j)][::-1]; B.quad(q, [((i + (1 if v in (q[0], q[1]) else 0)) * .2, v.y * .35) for v in q], M_SALTR).smooth = True


@piece("cut_step")
def _(B): B.box((0, 0, -.11), (4.4, .56, .22), M_CUT, rough=.02); B.box((0, -.05, .004), (1.3, .40, .012), M_SALT, rough=.01)


@piece("pilgrim_lamp")
def _(B):
    lathe(B, [(.085, 0), (.09, .02), (.05, .035)], (0, 0, 0), M_GIRD, 14); lathe(B, [(.05, .035), (.072, .09), (.066, .17), (.045, .21)], (0, 0, 0), M_LAMPG, 14); lathe(B, [(.05, .21), (.075, .225), (.03, .27), (0, .28)], (0, 0, 0), M_GIRD, 14)
    for k in range(4): a = math.tau * k / 4; tube(B, [(.085 * math.cos(a), .085 * math.sin(a), .01), (.09 * math.cos(a), .09 * math.sin(a), .12), (.07 * math.cos(a), .07 * math.sin(a), .225)], .004, M_GIRD, 5)
    tube(B, [(.06, 0, .25), (.07, 0, .34), (0, 0, .39), (-.07, 0, .34), (-.06, 0, .25)], .005, M_GIRD, 5)


@piece("bell_rope")    # 8 m of rope from the headstock down to a man's hand, worn pale at the end
def _(B): tube(B, [(0, 0, 0), (.02, .01, -3), (-.01, 0, -6), (0, 0, -8.6)], .035, M_BLOODCORD, 8); lathe(B, [(.035, -8.9), (.06, -8.7), (.06, -7.9), (.035, -7.8)], (0, 0, 0), M_LINEN, 10); lathe(B, [(0, -9.12), (.07, -9.06), (.06, -8.92), (.02, -8.86)], (0, 0, 0), M_BLOODCORD, 10)


for r in OUT_ROOTS: r.location = (0, 0, 0)
bpy.ops.object.select_all(action="SELECT")
P = os.path.join(OUT, "salt.glb")
bpy.ops.export_scene.gltf(filepath=P, export_format="GLB", use_selection=True, export_image_format="JPEG", export_jpeg_quality=82, export_apply=True)
print("EXPORTED", len(OUT_ROOTS), os.path.getsize(P) // 1024, "KB")
