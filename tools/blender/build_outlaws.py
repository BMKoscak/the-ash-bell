"""The outlaw dead of the bounty papers, each to be known across a field; headless:

  blender -b --factory-startup -P tools/blender/build_outlaws.py -- <project_dir> <which,...> [preview_dir]

  teague       oilskin to the boot, a scarf to the eyes, smoke tins on a strap
  hollow       a sack for a face and straw in his cuffs: he stands among scarecrows
  loomis_cal, loomis_roy   brothers in red and blue, half of one chain on each wrist
  kate         buried in white, a wide pale hat, hair that went on growing
  ketteridge   two halves of a boiler and a feed bucket with a slot cut in it
  boone        the hangman: hood, thirteen turns of rope, a caped black coat
"""
import os, sys
_here = os.path.join(sys.argv[sys.argv.index("--") + 1], "tools/blender/build_townsfolk.py")
exec(open(_here, encoding="utf8").read())


def teague():
    person("teague")
    arm, ms, _c = dead("teague", (.27, .235, .14), (.10, .095, .085), "flat", (.055, .05, .045), (330, .55, .17))
    front = caster([ms["Object_10"], ms["Object_12"]])

    def scarf(u, v):
        a = (u - .5) * math.tau
        c = max(0.0, math.cos(a))
        r = .168 + .014 * math.sin(v * 5) + .008 * math.sin(u * 37) * v
        return (r * math.sin(a), .040 - (r + .085 * c * (1 - .55 * v)) * math.cos(a), 2.752 - .22 * v - .13 * v * c ** 2 - .03 * (1 - c) * (1 - v))
    o = sheet("Face scarf", scarf, 48, 10, _cloth("teague_scarf", (.20, .06, .05), 0, 256, 4))
    solid(o, .010)
    on(arm, o, "Head")
    tin, hide = _flat("smoke_tin", (.30, .29, .27), .45, .9), _flat("strap_hide", (.07, .038, .02), .6)
    pts = [(-.20, 2.40), (-.05, 2.16), (.10, 1.95), (.20, 1.82)]
    on(arm, strap("Bandolier", hide, pts, .06, .008, front, .018), "Spine1")
    for i in range(4):
        q = (.16 + i * .23) * 3
        k = min(int(q), 2)
        c = Vector(pts[k]).lerp(Vector(pts[k + 1]), q - k)
        p = front(c.x, c.y)
        for prof, m in (([(0, -.06), (.034, -.06), (.036, -.055), (.036, .050), (.034, .056), (.012, .058), (.012, .075), (0, .076)], tin), ([(.037, -.012), (.039, -.010), (.039, .010), (.037, .012)], hide)):
            j = lathe("Tin", prof, m, 18)
            j.data.transform(Matrix.Translation(p + Vector((0, -.052, 0))) @ Matrix.Rotation(math.radians(28), 4, "Y"))
            on(arm, j, "Spine2" if c.y > 2.1 else "Spine1")
    export("teague")


def straw_tufts(arm, mat, at, r0, stem, n, long, spread, seed, side=0):
    """Straw standing out of a collar (side 0) or a cuff (side +1 / -1 along the arm)."""
    def f(k, t):
        q = random.Random(seed * 1000 + k)
        r = [q.uniform(-1, 1) for _ in range(5)]
        a = math.tau * k / n + r[0] * .3
        if side == 0:
            d, w = Vector((math.cos(a), math.sin(a), 0)), Vector((-math.sin(a), math.cos(a), .3 * r[3]))
            way = d * spread + Vector((0, 0, -1 + .3 * r[1]))
        else:
            d, w = Vector((0, math.cos(a), math.sin(a))), Vector((.3 * r[3], -math.sin(a), math.cos(a)))
            way = Vector((side, 0, -.25)) + d * spread
        c = Vector(at) + d * r0 + way * long * (.75 + .35 * r[2]) * t + Vector((0, 0, -.05 * t * t))
        return c, w * (.006 * (1 - .6 * t))
    for o in hair("Straw", mat, f, n, 4):
        on(arm, o, stem)


def wrist(arm, side):
    return arm.matrix_world @ arm.data.bones[bone(arm, side + "Hand")].head_local


def hollow():
    person("hollow")
    arm, ms, coat = dead("hollow", (.24, .20, .17), (.24, .19, .12), None, skirts=(286, .86, .16), face=False)
    sack = _cloth("hollow_sack", (.66, .58, .43), 0, 768, 17)
    void, thread, rope = _flat("sack_dark", (.004, .003, .003), 1.0), _flat("sack_thread", (.05, .035, .025), .9), _flat("rope", (.25, .19, .11), .95)

    def bag(u, v):
        a, e = u * math.tau, -1.35 + v * 2.9
        d = Vector((math.sin(a) * math.cos(e), -math.cos(a) * math.cos(e), math.sin(e)))
        k = 1 + .10 * noise.noise(d * 2.3 + Vector((4, 0, 0))) + .035 * noise.noise(d * 7)
        pinch = 1 - .38 * max(0, -d.z) ** 2
        return (d.x * .172 * k * pinch, .035 + d.y * .188 * k * pinch, 2.795 + d.z * .215 * k)
    head = sheet("Sack", bag, 72, 44, sack)

    def eye(c):
        return c.y < 0 and any(((c.x - x) / w) ** 2 + ((c.z - z) / h) ** 2 < 1 for x, z, w, h in ((-.066, 2.822, .032, .023), (.070, 2.812, .028, .027)))
    cut(head, lambda c: not eye(c))
    solid(head, .008)
    on(arm, head, "Head")
    inner = lathe("Sack dark", [(.001, -.17), (.09, -.13), (.135, -.03), (.140, .05), (.10, .14), (.001, .17)], void, 24)
    inner.data.transform(Matrix.Translation((0, .035, 2.80)))
    on(arm, inner, "Head")
    skin = caster([head])
    for i in range(9):          # a mouth sewn shut
        x = -.072 + .018 * i
        p = skin(x, 2.722 - .020 * math.cos(x * 24) + .004 * (i % 2))
        st = lathe("Stitch", [(0, -.019), (.0035, -.017), (.0035, .017), (0, .019)], thread, 6)
        st.data.transform(Matrix.Translation(p + Vector((0, -.004, 0))) @ Matrix.Rotation(.35 * (1 if i % 2 else -1), 4, "Y"))
        on(arm, st, "Head")
    for k in range(2):
        r = lathe("Neck rope", [(.128, -.012), (.142, -.006), (.142, .006), (.128, .012)], rope, 36)
        r.data.transform(Matrix.Translation((0, .045, 2.585 + .022 * k)) @ Matrix.Rotation(.08 * (k * 2 - 1), 4, "Y"))
        on(arm, r, "Neck")
    straw = _flat("straw", (.56, .42, .17), .85)
    prof = [(.36, -.05), (.33, -.03), (.29, -.01), (.25, .0), (.21, .008), (.178, .012), (.172, .03), (.165, .08), (.155, .13), (.13, .17), (.105, .20), (.04, .235), (0, .24)]
    hat = lathe("Straw hat", prof, _cloth("hollow_hat", (.60, .45, .20), 0, 512, 19), 72, .94)
    cut(hat, lambda c: not (math.hypot(c.x, c.y) > .25 and noise.noise(Vector((c.x * 9, c.y * 9, 1.7))) > .22))
    for v in hat.data.vertices:
        r, a = math.hypot(v.co.x, v.co.y), math.atan2(v.co.y, v.co.x)
        v.co.z += max(0, r - .2) * (.16 * math.sin(2 * a + 1) + .12 * math.sin(5 * a) - .22)
    solid(hat, .009)
    hat.data.transform(Matrix.Translation((0, .045, 2.905)) @ Matrix.Rotation(math.radians(-9), 4, "X") @ Matrix.Rotation(math.radians(5), 4, "Y"))
    on(arm, hat, "Head")
    straw_tufts(arm, straw, (0, .05, 2.57), .13, "Spine2", 44, .17, .75, 3)
    for s, side in ((1, "Left"), (-1, "Right")):
        w = wrist(arm, side)
        straw_tufts(arm, straw, w, .055, side + "ForeArm", 26, .15, .35, 5 + s, 1 if w.x > 0 else -1)
    patch = _cloth("hollow_patch", (.46, .15, .10), 0, 256, 23)
    front = caster([ms["Object_10"], ms["Object_12"]])
    for x, z, w, h in ((-.12, 2.12, .11, .12), (.13, 1.93, .10, .09)):
        q = sheet("Patch", lambda u, v: tuple(front(x + (u - .5) * w, z + (v - .5) * h) + Vector((0, -.010, 0))), 8, 8, patch)
        solid(q, .005)
        on(arm, q, "Spine1")
    export("hollow")


def loomis(name, vest, trouser, side):
    person(name)
    arm, ms, _c = dead(name, vest, trouser, "bowler", (.06, .05, .045))
    iron = _flat("cuff_iron", (.14, .13, .12), .5, .9)
    w = wrist(arm, side)
    s = 1 if w.x > 0 else -1
    cuff = lathe("Cuff", [(.062, -.022), (.076, -.022), (.080, 0), (.076, .022), (.062, .022)], iron, 28)
    cuff.data.transform(Matrix.Translation(w) @ Matrix.Rotation(math.pi / 2, 4, "Y"))
    on(arm, cuff, side + "ForeArm")
    for i in range(7):          # hangs along the hand, so it falls when the arm does
        l = lathe("Link", [(.016, -.006), (.022, -.004), (.022, .004), (.016, .006)], iron, 14)
        l.data.transform(Matrix.Translation(w + Vector((s * (.03 + i * .040), 0, -.085))) @ Matrix.Diagonal((1.35, 1, 1, 1)) @ Matrix.Rotation(math.pi / 2 * (i % 2), 4, "X"))
        on(arm, l, side + "ForeArm")
    rope = _flat("rope", (.17, .12, .07), .95)
    for k in range(3):
        r = lathe("Noose", [(.150, -.014), (.166, -.007), (.166, .007), (.150, .014)], rope, 36)
        r.data.transform(Matrix.Translation((0, .05, 2.53 + .024 * k)) @ Matrix.Rotation(.10 * (k - 1), 4, "X"))
        on(arm, r, "Neck")
    front = caster([ms["Object_10"], ms["Object_12"]])
    tail = sheet("Rope end", lambda u, v: tuple(front(.05 + .02 * math.sin(v * 5), 2.46 - .40 * v) + Vector(((u - .5) * .030, -.020, 0))), 3, 16, rope)
    solid(tail, .018)
    on(arm, tail, "Spine2")
    brass = _flat("vest_brass", (.50, .36, .15), .4, 1.0)
    for k in range(5):
        b = lathe("Button", [(0, 0), (.014, 0), (.014, .005), (0, .009)], brass, 12)
        b.data.transform(Matrix.Translation(front(-.01, 1.86 + .10 * k) + Vector((0, -.002, 0))) @ Matrix.Rotation(math.pi / 2, 4, "X"))
        on(arm, b, "Spine1")
    export(name)


def loomis_cal(): loomis("loomis_cal", (.40, .085, .06), (.17, .16, .15), "Left")
def loomis_roy(): loomis("loomis_roy", (.10, .17, .33), (.17, .16, .15), "Right")


def ketteridge():
    person("ketteridge")
    arm, ms, _c = dead("ketteridge", (.22, .14, .08), (.09, .085, .08), face=False)
    iron, rust = _cloth("boiler_iron", (.23, .165, .13), .3, 768, 51), _flat("rivet_iron", (.20, .15, .12), .55, .8)
    b = next(q for q in iron.node_tree.nodes if q.type == "BSDF_PRINCIPLED")
    b.inputs["Metallic"].default_value, b.inputs["Roughness"].default_value = .75, .55

    def plate(s):
        def f(u, v):
            a, z = (u - .5) * 2.55, 1.74 + .72 * v
            dent = .018 * noise.noise(Vector((a * 2, z * 5, s * 3)))
            return ((.335 + .012 * math.sin(v * 7) + dent) * math.sin(a), .03 + s * ((.285 if s > 0 else .335) + dent) * math.cos(a), z - (.07 * bump(a, .35) * (v - .8) * 5 if v > .8 else 0))
        o = sheet("Plate back" if s > 0 else "Plate front", f, 34, 22, iron)
        solid(o, .016)
        on(arm, o, "Spine1")
        for v in (.06, .94):
            for i in range(13):
                p = Vector(f(.04 + .92 * i / 12, v))
                n = Vector((p.x, p.y - .03, 0)).normalized()
                k = lathe("Rivet", [(0, .014), (.008, .012), (.013, .004), (.013, -.004)], rust, 9)
                k.data.transform(Matrix.Translation(p + n * .008) @ n.to_track_quat("Z", "Y").to_matrix().to_4x4())
                on(arm, k, "Spine1")
    plate(-1)
    plate(1)
    hide = _flat("boiler_strap", (.085, .045, .022), .65)
    for s in (-1, 1):
        o = sheet("Shoulder strap", lambda u, v, s=s: (s * (.205 + (u - .5) * .075), .03 - .275 * math.cos(v * math.pi), 2.44 + .085 * math.sin(v * math.pi)), 4, 20, hide)
        solid(o, .012)
        on(arm, o, "Spine2")
    prof = [(.168 + .026 * i / 26, -.17 + .32 * i / 26) for i in range(27)] + [(.196, .158), (.194, .165), (.10, .168), (0, .17)]
    helm = lathe("Bucket", prof, iron, 90, .95)
    cut(helm, lambda c: not (c.y < 0 and abs(c.x) < .115 and abs(c.z - .015) < .014))
    solid(helm, .009)
    helm.data.transform(Matrix.Translation((0, .03, 2.80)))
    on(arm, helm, "Head")
    for z, r in ((2.655, .178), (2.95, .192)):
        h = lathe("Bucket hoop", [(r, -.012), (r + .012, -.010), (r + .012, .010), (r, .012)], rust, 56, .95)
        h.data.transform(Matrix.Translation((0, .03, z)))
        on(arm, h, "Head")
    q = lathe("Bucket dark", [(.001, -.15), (.13, -.14), (.150, .10), (.001, .12)], _flat("bucket_dark", (.003, .003, .003), 1.0), 30)
    q.data.transform(Matrix.Translation((0, .035, 2.80)))
    on(arm, q, "Head")
    export("ketteridge")


def boone():
    person("boone")
    arm, ms, coat = dead("boone", (.085, .070, .075), (.06, .055, .055), None, skirts=(326, .44, .24), face=False)
    black, void, rope = _cloth("boone_hood", (.115, .095, .10), 0, 768, 61), _flat("hood_dark", (.002, .002, .002), 1.0), _flat("rope", (.21, .15, .085), .95)

    def hood(u, v):
        a, e = u * math.tau, -1.45 + v * 3.02
        d = Vector((math.sin(a) * math.cos(e), -math.cos(a) * math.cos(e), math.sin(e)))
        fold = 1 + .05 * math.sin(a * 9 + 2 * v) * max(0, -d.z + .2) + .06 * noise.noise(d * 2.6)
        up = max(0, d.z) ** 3
        return (d.x * .178 * fold * (1 - .25 * up), .035 + d.y * .19 * fold * (1 - .3 * up) + .06 * up, 2.79 + d.z * .235 + .045 * up)
    h = sheet("Hood", hood, 80, 48, black)
    cut(h, lambda c: not (c.y < 0 and any(((c.x - s * .062) / .030) ** 2 + ((c.z - 2.82) / .019) ** 2 < 1 for s in (-1, 1))))
    solid(h, .008)
    on(arm, h, "Head")
    inner = lathe("Hood dark", [(.001, -.18), (.09, -.15), (.142, -.03), (.145, .05), (.10, .15), (.001, .18)], void, 24)
    inner.data.transform(Matrix.Translation((0, .035, 2.80)))
    on(arm, inner, "Head")
    for k in range(2):
        r = lathe("Noose", [(.142, -.015), (.160, -.008), (.160, .008), (.142, .015)], rope, 40)
        r.data.transform(Matrix.Translation((0, .045, 2.565 + .026 * k)) @ Matrix.Rotation(.07 * (k * 2 - 1), 4, "Y"))
        on(arm, r, "Neck")

    def cape(u, v):
        a = (u - .5) * math.radians(322)
        r = 1 + .04 * v * math.sin(u * 40) + .025 * v * math.sin(u * 13)
        k = min(1, v * 1.9) ** .7
        return ((.17 + .255 * k + .03 * v) * r * math.sin(a), .035 + (.15 + .135 * k + .05 * v) * r * math.cos(a), 2.485 - .075 * v - .50 * max(0, v - .22) * (1 - .10 * math.cos(a)))
    cp = sheet("Cape", cape, 84, 18, coat)
    solid(cp, .012)
    chest, la, ra = bone(arm, "Spine2"), bone(arm, "LeftArm"), bone(arm, "RightArm")
    for g in (chest, la, ra):
        cp.vertex_groups.new(name=g)
    for v in cp.data.vertices:
        d = max(0.0, min(1.0, (abs(v.co.x) - .20) / .20)) * .55 * max(0.0, min(1.0, (2.42 - v.co.z) / .2))
        cp.vertex_groups[chest].add([v.index], 1 - d, "REPLACE")
        cp.vertex_groups[la if v.co.x > 0 else ra].add([v.index], d, "REPLACE")
    bind(cp, arm)
    cp.matrix_parent_inverse = arm.matrix_world.inverted()
    front = caster([ms["Object_10"], ms["Object_12"], cp])
    for i in range(9):          # the thirteen turns, near enough
        r = lathe("Knot", [(.016, -.012), (.030, -.007), (.030, .007), (.016, .012)], rope, 16)
        r.data.transform(Matrix.Translation(front(.04, 2.44) + Vector((0, -.03, -.021 * i))) @ Matrix.Rotation(.12, 4, "X"))
        on(arm, r, "Spine2")
    tail = sheet("Rope end", lambda u, v: tuple(front(.04 - .03 * v, 2.26 - .62 * v) + Vector(((u - .5) * .034, -.030, 0))), 3, 22, rope)
    solid(tail, .022)
    on(arm, tail, "Spine1")
    export("boone")


def kate():
    def dress(arm):
        ms = body_of()
        C, R, t = head_box(ms)
        cut_world(ms["Object_6"], lambda c: c.z < C.z - 14)
        bpy.data.objects.remove(ms["Object_8"])
        sk = skull(21.5, Vector((0, C.y + 1.0, C.z - 10.5)), top=C.z + 4.5)
        on(arm, sk, "Head")
        k = R.x
        o = lathe("Hat", [(2.45 * k, -.3), (2.4 * k, .3), (2.0 * k, .8), (1.6 * k, .9), (1.06 * k, .4), (1.02 * k, 1.0), (1.0 * k, 5.6), (.92 * k, 8.0), (.5 * k, 7.6), (0, 7.2)], _cloth("kate_felt", (.74, .70, .62), 0, 512, 71), 60, .93)
        for v in o.data.vertices:
            r, a = math.hypot(v.co.x, v.co.y) / k, math.atan2(v.co.y, v.co.x)
            v.co.z += max(0, r - 1.2) * (3.2 * abs(math.cos(a)) - .8)
        solid(o, .4)
        b = lathe("Hat band", [(1.05 * k, 1.0), (1.07 * k, 1.3), (1.05 * k, 3.4), (1.03 * k, 3.6)], _flat("kate_band", (.10, .04, .04), .6), 60, .93)
        for q in (o, b):
            q.data.transform(Matrix.Translation((0, C.y + .6, C.z + 3.4)) @ Matrix.Rotation(math.radians(-6), 4, "X"))
            on(arm, q, "Head")
        rnd = random.Random(8)
        J = [[rnd.uniform(-1, 1) for _ in range(4)] for _ in range(70)]

        def lock(i, v):
            j = J[i]
            a = math.radians(-38 + 256 * (i + .5) / 60 + j[0] * 3)
            r = R.x * .98 + 2.6 * v + .8 * j[1] * v + .6 * math.sin(v * 6 + j[2] * 3)
            return Vector((math.cos(a) * r, C.y + .6 + math.sin(a) * r * 1.05, C.z + 3.5 - (36 + 9 * j[3]) * v)), Vector((-math.sin(a), math.cos(a), 0)) * (1.05 * (1 - .75 * v))
        for q in hair("Hair", _flat("kate_hair", (.50, .46, .37), .7), lock, 60, 12):
            on(arm, q, "Head")
    person("kate", dict(skin=(.52, .51, .47), sat=.25), {"_linen": (.72, .68, .60), "_skirt": (.66, .61, .52), "_vest": (.50, .44, .36), "_shawl": (.60, .55, .47)}, (), dress)
    mara("mara")


for w in WHICH:
    globals()[w]()
