"""The people of Red Hollow's streets, and the outlaw dead of the bounty papers, headless:

  blender -b --factory-startup -P tools/blender/build_townsfolk.py -- <project_dir> <which,...> [preview_dir]

Uses the tailoring of build_characters.py on the same two bodies, but gives every one of them a face
of his own (bones of nose, jaw and brow moved), woven cloth, and one thing to know him by.
  living: tull ruskin emmett dobbs jory quill   hester ines nell odette
  dead:   cole (more in build_outlaws.py)
"""
import bpy, bmesh, sys, os, math, random
from mathutils import Vector, Matrix, noise

argv = sys.argv[sys.argv.index("--") + 1:]
PROJ, WHICH = argv[0], argv[1].split(",")
PREV = argv[2] if len(argv) > 2 else None
src = open(os.path.join(PROJ, "tools/blender/build_characters.py"), encoding="utf8").read()
exec(src[:src.rindex("for w in WHICH:")])
_keep, _export, _flat, _cloth = keep_rig, export, flat, cloth

NOW = {"name": "", "face": None, "tones": {}, "weave": (), "after": None}


def bump(x, w):
    return math.exp(-(x / w) ** 2)


def tint_image(im, rgb, sat=1.0):
    import numpy as np
    px = np.empty(im.size[0] * im.size[1] * 4, dtype=np.float32)
    im.pixels.foreach_get(px)
    px = px.reshape(-1, 4)
    grey = px[:, :3] @ np.array([.299, .587, .114], dtype=np.float32)
    px[:, :3] = np.clip((grey[:, None] + (px[:, :3] - grey[:, None]) * sat) * np.array(rgb, dtype=np.float32), 0, 1)
    im.pixels.foreach_set(px.ravel())
    im.update()
    im.pack()


def images_of(m):
    b = next((n for n in m.node_tree.nodes if n.type == "BSDF_PRINCIPLED"), None)
    out = []
    todo = [l.from_node for l in b.inputs["Base Color"].links] if b else []
    while todo:
        n = todo.pop()
        if n.type == "TEX_IMAGE" and n.image:
            out.append(n.image)
        for i in n.inputs:
            todo += [l.from_node for l in i.links]
    return out


def tint_once(o, rgb, sat):
    for m in o.data.materials:
        for im in images_of(m) if m else []:
            if not im.get("done"):
                im["done"] = 1
                tint_image(im, rgb, sat)


def reface(o, f, man):
    """Moves the bone under a scan's skin: jaw and skull width, nose, chin, cheeks, brow."""
    w = o.matrix_world.copy()
    inv = w.inverted()
    if man:
        chin, nose, brow, mid, cy, u = 2.632, 2.735, 2.79, 2.70, .035, 1.0
    else:                                            # the woman's scan is in centimetres
        chin, nose, brow, mid, cy, u = 151.0, 157.5, 161.5, 156.0, 0.0, 56.0
    for v in o.data.vertices:
        c = w @ v.co
        if c.z < chin - .09 * u:
            continue
        front = 1.0 if c.y < cy * u - .05 * u else .35
        c.x *= 1 + f.get("jaw", 0) * bump(c.z - chin, .045 * u) + f.get("skull", 0) * bump(c.z - brow, .07 * u)
        c.y -= f.get("nose", 0) * u * bump(c.x, .018 * u) * bump(c.z - nose, .024 * u) * front
        c.z -= f.get("hook", 0) * u * bump(c.x, .016 * u) * bump(c.z - nose + .015 * u, .016 * u) * front
        c.z -= f.get("chin", 0) * u * bump(c.z - chin, .03 * u) * bump(c.x, .06 * u)
        c.y += f.get("hollow", 0) * u * bump(abs(c.x) - .072 * u, .024 * u) * bump(c.z - mid + .02 * u, .035 * u) * front
        c.y -= f.get("brow", 0) * u * bump(c.z - brow, .014 * u) * bump(c.x, .09 * u) * front
        v.co = inv @ c


def keep_rig(path):
    arm, ms = _keep(path)
    arm.data.pose_position = "REST"        # the scan comes in mid-gesture, and rays would land on that
    if NOW["face"]:
        reface(ms["Object_6"], NOW["face"], "sandoval" in path)
        if NOW["face"].get("skin"):
            tint_once(ms["Object_6"], NOW["face"]["skin"], NOW["face"].get("sat", .9))
    return arm, ms


def strands(name, rgb):
    """Hair: dark and light strands running the length of each lock, so it does not read as a slat."""
    import numpy as np
    rng = np.random.default_rng(sum(map(ord, name)))
    w, h = 64, 128
    col = rng.uniform(.45, 1.25, w) * (1 + rng.uniform(-.12, .12, (h, w)))
    px = np.ones((h, w, 4), dtype=np.float32)
    px[..., :3] = np.clip(col[..., None] * np.array(rgb, dtype=np.float32), 0, 1)
    im = bpy.data.images.new(name + "_strands", w, h)
    im.pixels.foreach_set(px.ravel())
    im.pack()
    m = _flat(name + "_strands", (1, 1, 1), .62)
    t = m.node_tree.nodes.new("ShaderNodeTexImage")
    t.image = im
    m.node_tree.links.new(t.outputs["Color"], next(q for q in m.node_tree.nodes if q.type == "BSDF_PRINCIPLED").inputs["Base Color"])
    return m


def flat(name, rgb, rough, metal=0.0):
    """Coats and trousers get a weave, hair its strands; everything else stays as it was."""
    if name.endswith("_hair"):
        return strands(name, rgb)
    if NOW["weave"] and name.endswith(NOW["weave"]):
        return _cloth(name + "_weave", tuple(min(1, c * 1.75) for c in rgb), size=512, seed=sum(map(ord, name)))
    return _flat(name, rgb, rough, metal)


def cloth(name, tone, hem=0.0, size=1024, seed=3):
    for k, t in NOW["tones"].items():
        if name.endswith(k):
            tone = t
    return _cloth(NOW["name"] + "_" + name.split("_")[-1], tone, hem, min(size, 768), seed)


def finer(o, k=7.0):
    """The suit's cloth was unwrapped for one big photograph: a weave has to repeat across it."""
    for l in o.data.uv_layers.active.data:
        l.uv = l.uv * k


def export(name):
    n = NOW["name"] or name
    for q in ("Object_10", "Object_12"):
        if q in bpy.data.objects and any("_weave" in m.name or n + "_" in m.name for m in bpy.data.objects[q].data.materials):
            finer(bpy.data.objects[q])
    arm = next(o for o in bpy.data.objects if o.type == "ARMATURE")
    lift_hats()
    if NOW["after"]:
        NOW["after"](arm)
    for im in bpy.data.images:
        if max(im.size) > 1024:
            im.scale(1024, 1024)
    arm.data.pose_position = "POSE"
    _export(n)
    if PREV:
        shoot(n)


def lift_hats():
    """A brim worn level hid every man's eyes: push his hat back on his head."""
    if not NOW["face"]:
        return
    pivot = Vector((0, .015, 2.815))
    m = Matrix.Translation(pivot + Vector((0, .004, .024))) @ Matrix.Rotation(math.radians(-10), 4, "X") @ Matrix.Translation(-pivot)
    for q in bpy.data.objects:
        if q.type == "MESH" and q.name.split(".")[0] in ("Hat", "Hat band", "Peak") and q.data.vertices and max(v.co.z for v in q.data.vertices) < 3.4:
            q.data.transform(m)


def shoot(name):
    """Whole figure, face, and back of whoever was just built."""
    for m in bpy.data.materials:
        m.surface_render_method = "DITHERED"
    next(o for o in bpy.data.objects if o.type == "ARMATURE").data.pose_position = "REST"
    pts = [o.matrix_world @ Vector(c) for o in bpy.data.objects if o.type == "MESH" for c in o.bound_box]
    h = max(p.z for p in pts)
    sc = bpy.context.scene
    cam = bpy.data.objects.new("Cam", bpy.data.cameras.new("Cam"))
    sc.collection.objects.link(cam)
    cam.data.lens, cam.data.clip_end, cam.data.clip_start = 50, 9000, h * .01
    sc.camera = cam
    for e, rot in ((3.2, (.9, .1, .5)), (1.2, (1.1, 0, -1.2))):
        l = bpy.data.objects.new("Sun", bpy.data.lights.new("Sun", "SUN"))
        l.data.energy, l.rotation_euler = e, rot
        sc.collection.objects.link(l)
    w = bpy.data.worlds.new("W")
    sc.world = w
    bg = next(n for n in w.node_tree.nodes if n.type == "BACKGROUND")
    bg.inputs[0].default_value, bg.inputs[1].default_value = (.5, .55, .62, 1), .7
    for e in ("BLENDER_EEVEE_NEXT", "BLENDER_EEVEE"):
        try:
            sc.render.engine = e
            break
        except TypeError:
            pass
    sc.render.image_settings.file_format = "JPEG"
    for tag, a, d, at, res in (("a", .45, 2.7, .52, (560, 900)), ("b", .3, .78, .9, (900, 900)), ("c", 3.6, 2.7, .52, (560, 900))):
        cam.location = (math.sin(a) * h * d, -math.cos(a) * h * d, h * (at + .05))
        cam.rotation_euler = (Vector((0, 0, h * at)) - cam.location).to_track_quat("-Z", "Y").to_euler()
        sc.render.resolution_x, sc.render.resolution_y = res
        sc.render.filepath = os.path.join(PREV, name + "_" + tag + ".jpg")
        bpy.ops.render.render(write_still=True)


def person(name, face=None, tones=None, weave=("_coat", "_trouser"), after=None):
    NOW.update(name=name, face=face, tones=tones or {}, weave=weave, after=after)


# ---------------------------------------------------------------- pieces worn over the clothes
def on(arm, o, stem):
    attach(o, arm, bone(arm, stem))
    return o


def strap(name, mat, pts, width, thick, front, out=.014):
    """A band laid on the clothes through (x, z) points, seen from the front."""
    def at(t):
        t *= len(pts) - 1
        i = min(int(t), len(pts) - 2)
        a, b = Vector((*pts[i], 0)), Vector((*pts[i + 1], 0))
        return a.lerp(b, t - i), (b - a).normalized()

    def f(u, v):
        c, d = at(u)
        q = c + Vector((-d.y, d.x, 0)) * (v - .5) * width
        return tuple(front(q.x, q.y) + Vector((0, -out, 0)))
    o = sheet(name, f, 26, 3, mat)
    solid(o, thick)
    return o


def hang(arm, o, top=1.62, drop=.7, most=.55):
    """Cloth below the belt follows the hips and, lower down, the thighs."""
    names = [bone(arm, n) for n in ("Hips", "LeftUpLeg", "RightUpLeg")]
    for g in names:
        o.vertex_groups.new(name=g)
    for v in o.data.vertices:
        d = max(0.0, min(1.0, (top - v.co.z) / drop)) * most
        l = max(0.0, min(1.0, .5 + v.co.x / .36))
        for g, w in zip(names, (1 - d, d * l, d * (1 - l))):
            o.vertex_groups[g].add([v.index], w, "REPLACE")
    bind(o, arm)
    o.matrix_parent_inverse = arm.matrix_world.inverted()


def leather_apron(arm, ms, mat, strap_mat, hem=1.02):
    front = caster([ms["Object_10"], ms["Object_12"]])

    def lap(u, v):
        x = (u - .5) * (.46 + .10 * v)
        z = 1.80 - (1.80 - hem) * v
        y = min(front(max(-.2, min(.2, x)), max(1.45, z)).y, -.20) - .03 - .035 * v - .01 * math.sin(u * 17) * v
        return (x, y + 1.15 * x * x, z - .02 * math.sin(u * 9))
    o = sheet("Apron", lap, 26, 18, mat)
    solid(o, .008)
    hang(arm, o)

    def bib(u, v):
        x, z = (u - .5) * (.36 - .10 * v), 1.79 + .46 * v
        return (x, min(front(x, z).y, front(x + .03, z).y, front(x - .03, z).y) - .022, z)
    b = sheet("Bib", bib, 14, 14, mat)
    solid(b, .008)
    on(arm, b, "Spine1")
    for s in (-1, 1):
        on(arm, strap("Apron strap", strap_mat, [(s * .11, 2.22), (s * .13, 2.36), (s * .15, 2.46)], .035, .006, front), "Spine2")


def neckerchief(arm, mat):
    """A cotton square knotted at the throat."""
    def f(u, v):
        a = (u - .5) * math.tau
        c = max(0.0, math.cos(a))
        r = .150 + .07 * v + .012 * math.sin(u * 41) * v
        return (r * 1.02 * math.sin(a), .055 - r * .98 * math.cos(a) - .03 * v * c, 2.565 - (.075 + .13 * c ** 3) * v + .010 * math.sin(u * 30))
    o = sheet("Neckerchief", f, 48, 8, mat)
    solid(o, .009)
    on(arm, o, "Spine2")


def braces(arm, ms, mat):
    front = caster([ms["Object_10"], ms["Object_12"]])
    for s in (-1, 1):
        on(arm, strap("Braces", mat, [(s * .10, 1.80), (s * .115, 2.05), (s * .14, 2.30), (s * .15, 2.45)], .036, .006, front, .012), "Spine1")


def body_of():
    return {o.name: o for o in bpy.data.objects if o.type == "MESH" and o.name.startswith("Object_")}


# ---------------------------------------------------------------- the living
def tull():
    def more(arm):
        leather_apron(arm, body_of(), _cloth("tull_apron", (.30, .19, .11), .5, 512, 31), _flat("tull_strap", (.06, .035, .02), .6))
        p = lathe("Pencil", [(0, 0), (.007, .004), (.007, .13), (0, .15)], _flat("tull_pencil", (.45, .12, .05), .5), 8)
        p.data.transform(Matrix.Translation((.150, .02, 2.76)) @ Matrix.Rotation(math.radians(-72), 4, "X"))
        on(arm, p, "Head")
    person("tull", dict(jaw=-.05, nose=.030, hook=.012, chin=.02, hollow=.018, skin=(1.0, .92, .86)), after=more)
    gent("tull", (.20, .19, .165), (.10, .085, .07), "cap", (.12, .115, .105), (.24, .225, .20), "full", False)


def ruskin():
    def more(arm):
        braces(arm, body_of(), _flat("ruskin_braces", (.12, .03, .025), .6))
    person("ruskin", dict(jaw=.10, skull=.03, nose=-.008, chin=-.01, skin=(1.05, .90, .84)), after=more)
    gent("ruskin", (.075, .095, .085), (.085, .08, .075), "cap", (.030, .034, .045), (.17, .085, .035), "chops", False, True)


def emmett():
    """Sweeps the store porch: young, in braces and a pale hat."""
    def more(arm):
        braces(arm, body_of(), _flat("emmett_braces", (.05, .035, .025), .65))
    person("emmett", dict(jaw=-.09, skull=.02, nose=-.012, chin=-.012, brow=-.006, skin=(1.08, .98, .92)), after=more)
    gent("emmett", (.34, .33, .30), (.12, .10, .075), "slouch", (.36, .285, .165), (.21, .125, .055), "none", False)


def dobbs():
    """Drives the freight cart."""
    def more(arm):
        neckerchief(arm, _cloth("dobbs_scarf", (.45, .10, .07), 0, 512, 9))
    person("dobbs", dict(jaw=.13, skull=.04, nose=.012, brow=.010, chin=.012, skin=(.86, .74, .66)), after=more)
    gent("dobbs", (.145, .105, .065), (.07, .075, .085), "slouch", (.075, .055, .040), (.055, .035, .025), "walrus", True)


def jory():
    """Carries for the store: a big quiet man in a flat cap."""
    def more(arm):
        neckerchief(arm, _cloth("jory_scarf", (.14, .20, .30), 0, 512, 10))
    person("jory", dict(jaw=.08, skull=.05, nose=-.004, brow=.012, skin=(.62, .50, .44)), after=more)
    gent("jory", (.095, .11, .13), (.13, .10, .07), "cap", (.055, .050, .045), (.018, .015, .013), "chops", False)


def quill():
    """Old, thin, always by the fire."""
    def more(arm):
        neckerchief(arm, _cloth("quill_muffler", (.36, .33, .26), 0, 512, 12))
    person("quill", dict(jaw=-.10, skull=-.02, nose=.034, hook=.018, chin=.03, hollow=.028, skin=(1.05, .86, .80)), after=more)
    gent("quill", (.055, .050, .060), (.075, .065, .055), "bowler", (.045, .035, .032), (.33, .315, .29), "walrus", True)


def head_box(ms):
    """Middle and half-size of her skull, and the top of her hair, in the scan's centimetres."""
    t = max((ms["Object_8"].matrix_world @ v.co).z for v in ms["Object_8"].data.vertices)
    skin = [ms["Object_6"].matrix_world @ v.co for v in ms["Object_6"].data.vertices]
    sk = [p for p in skin if p.z > t - 16 and abs(p.x) < 14]
    xs, ys, top = [p.x for p in sk], [p.y for p in sk], max(p.z for p in sk)
    C = Vector((0, (min(ys) + max(ys)) / 2, top - 9.2))
    R = Vector(((max(xs) - min(xs)) / 2, (max(ys) - min(ys)) / 2, 9.2))
    print("HEAD", NOW["name"], t, C, R)
    return C, R, t


def lady(name, face, linen, skirt, vest, shawl, hair_rgb, hat):
    def dress(arm):
        ms = body_of()
        for m in ms["Object_8"].data.materials:
            m.name = name + "_hair"
        tint_once(ms["Object_8"], hair_rgb, .25)
        NOW["hair"] = hair_rgb
        C, R, _t = head_box(ms)
        hat(arm, ms["Object_8"], C, R)
    face["skin"] = tuple(a * b for a, b in zip(face["skin"], (.78, .74, .72)))      # matte, so a lamp can't blow it out
    person(name, face, {"_linen": linen, "_skirt": skirt, "_vest": vest, "_shawl": shawl}, (), dress)
    mara("mara")


def coif(arm, C, R, mat, front=.42, back=-.55, grow=.75, name="Hair", lines=0.0):
    """A close cover over the skull: 1 at the face, lower behind. Combed hair, or the cloth over it."""
    def f(u, v):
        a = u * math.tau
        face = .5 - .5 * math.cos(a)
        e = math.pi / 2 - v * (math.pi / 2 - (back + (front - back) * face ** .8))
        w = grow + .35 * (math.sin(a * 5 + 2 + v * 3) * .5 + .5) * v + lines * math.sin(a * 46) * v
        return (C.x + (R.x + w) * math.sin(a) * math.cos(e), C.y + (R.y + w) * math.cos(a) * math.cos(e), C.z + (R.z + w) * math.sin(e))
    o = sheet(name, f, 184 if lines else 60, 20, mat)
    solid(o, .22)
    on(arm, o, "Head")


def bun(arm, C, R, mat, low=3.4, big=1.0):
    k = lathe("Hair", [(0, -4.4), (2.6, -3.6), (4.1, -1.4), (4.3, .6), (3.2, 2.8), (0, 3.8)], mat, 48)
    for v in k.data.vertices:                # coiled, not turned
        a = math.atan2(v.co.y, v.co.x)
        s = big * (1 + .05 * math.sin(a * 2 + v.co.z * 2.2) + .025 * math.sin(a * 11 + v.co.z * 3))
        v.co = Vector((v.co.x * s, v.co.y * s, v.co.z * big))
    k.data.transform(Matrix.Translation((0, C.y + R.y + 1.6, C.z - low)) @ Matrix.Diagonal((.86, .8, .86, 1)))
    on(arm, k, "Head")


def pinned_up(arm, hair_o, C, R):
    """The scan's loose hair keeps its parting; what fell past the jaw is pinned behind."""
    cut_world(hair_o, lambda c: c.z > C.z + 1.5 or (c.y < C.y - R.y * .35 and c.z > C.z - 3.5))
    m = _cloth("comb", tuple(k * .35 for k in NOW["hair"]), 0, 512, 51)
    coif(arm, C, R, m, .42, -.6, .5, "Hair", .10)
    bun(arm, C, R, m, 3.0)


def bonnet(col, ribbon):
    def f(arm, hair_o, C, R):
        m, r = _cloth("bonnet", col, 0, 512, 41), _cloth("ribbon", ribbon, 0, 256, 42)
        coif(arm, C, R, _cloth("comb", tuple(k * .35 for k in NOW["hair"]), 0, 512, 51), .50, -.5, .55, "Hair", .10)
        bpy.data.objects.remove(hair_o)

        def shell(u, v):
            """Arches over the head, from the nape forward to a brim that shades the face."""
            a = (u - .5) * math.radians(236)
            t = v / .8
            if t < 1:
                y, s = C.y + R.y * 1.20 * math.cos(.25 + t * 1.75), math.sin(.25 + t * 1.45) * (1.24 + .025 * math.sin(u * 66) * (1 - t))
            else:
                q = (t - 1) / .25
                y, s = C.y + R.y * 1.20 * math.cos(2.0) - 5.4 * q * (.5 + .5 * max(0, math.cos(a))), math.sin(1.70) * (1.24 + .16 * q)
            return (C.x + R.x * s * math.sin(a), y, C.z + .5 + R.z * .97 * s * math.cos(a))
        o = sheet("Bonnet", shell, 60, 34, m)
        solid(o, .35)
        on(arm, o, "Head")
        frill = sheet("Curtain", lambda u, v: (C.x + (R.x * 1.12 + 1.2 * v) * math.sin((u - .5) * 3.4), C.y + (R.y * .92 + 2.2 * v) * math.cos((u - .5) * 3.4) + .5 * math.sin(u * 50) * v, C.z - 1.6 - 6.4 * v), 48, 7, m)
        solid(frill, .3)
        on(arm, frill, "Head")
        for s in (-1, 1):
            tie = sheet("Tie", lambda u, v, s=s: (C.x + s * (R.x * 1.16 * (1 - v) ** .6 + .4) + (u - .5) * 1.5, C.y - R.y * (.35 + .42 * v), C.z - 2.5 - 9.6 * v), 3, 14, r)
            loop = sheet("Bow", lambda u, v, s=s: (C.x + s * 3.6 * math.sin(v * math.pi), C.y - R.y * .80 - .9 * math.sin(v * math.pi) + .4 * v, C.z - 12.2 + (u - .5) * 1.7 + 1.5 * math.sin(v * math.tau)), 4, 16, r)
            for q in (tie, loop):
                solid(q, .2)
                on(arm, q, "Head")
    return f


def straw_hat(col, band):
    def f(arm, hair_o, C, R):
        m = _cloth("straw", col, 0, 512, 44)
        pinned_up(arm, hair_o, C, R)
        cut_world(hair_o, lambda c: c.z < C.z + 5.6)
        k = R.x * 1.18
        prof = [(2.45, -.7), (2.40, -.3), (1.9, .25), (1.45, .45), (1.05, .2), (1.02, .6), (1.0, 2.4), (.95, 4.8), (.78, 6.0), (.4, 6.4), (0, 6.45)]
        o = lathe("Hat", [(r * k, z) for r, z in prof], m, 60, .92)
        for v in o.data.vertices:
            r = math.hypot(v.co.x, v.co.y) / k
            v.co.z += max(0, r - 1.2) * (.8 * math.sin(math.atan2(v.co.y, v.co.x) * 2 + .8) - .4)
        solid(o, .35)
        q = lathe("Hat band", [(1.05 * k, .5), (1.07 * k, .7), (1.05 * k, 2.3), (1.02 * k, 2.4)], _flat("straw_band", band, .7), 60, .92)
        for p in (o, q):
            p.data.transform(Matrix.Translation((C.x, C.y + 1.6, C.z + 5.4)) @ Matrix.Rotation(math.radians(-16), 4, "X"))
            on(arm, p, "Head")
    return f


def mob_cap(col):
    def f(arm, hair_o, C, R):
        bpy.data.objects.remove(hair_o)
        dark = _cloth("comb", tuple(k * .35 for k in NOW["hair"]), 0, 512, 51)
        coif(arm, C, R, dark, .40, -.55, .45, "Hair", .10)
        bun(arm, C, R, dark, 4.4, .85)

        def g(u, v):
            a = u * math.tau
            face = .5 - .5 * math.cos(a)
            low = -.30 + .98 * face ** .8
            e = math.pi / 2 - min(v / .88, 1) * (math.pi / 2 - low)
            frill = max(0, v - .88) / .12
            crumple = noise.noise(Vector((math.sin(a) * 2.6, math.cos(a) * 2.6, v * 4.0)))
            w = 1.0 + 1.5 * math.sin(min(v / .88, 1) * math.pi) ** .8 * (1 + .22 * math.sin(a * 17 + v * 3)) + .9 * crumple * math.sin(min(v / .88, 1) * math.pi) + frill * (1.5 + .8 * math.sin(a * 34))
            return (C.x + (R.x + w) * math.sin(a) * math.cos(e), C.y + (R.y + w) * math.cos(a) * math.cos(e), C.z + (R.z + w * .9) * math.sin(e) - 1.0 * frill)
        o = sheet("Cap", g, 170, 26, _cloth("cap", col, 0, 512, 46))
        solid(o, .22)
        on(arm, o, "Head")
    return f


def little_hat(col, feather):
    def f(arm, hair_o, C, R):
        pinned_up(arm, hair_o, C, R)
        k, q = R.x, _flat("feather", feather, .8)
        o = lathe("Hat", [(1.42 * k, .1), (1.40 * k, .5), (1.0 * k, .5), (.86 * k, .5), (.84 * k, 2.6), (.80 * k, 4.6), (.4 * k, 5.0), (0, 5.0)], _cloth("velvet", col, 0, 512, 48), 52, .9)
        solid(o, .35)
        o.data.transform(Matrix.Translation((C.x + .8, C.y - 1.0, C.z + 8.8)) @ Matrix.Rotation(math.radians(13), 4, "X") @ Matrix.Rotation(math.radians(-6), 4, "Y"))
        on(arm, o, "Head")
        for i in range(3):
            fe = sheet("Feather", lambda u, v, i=i: (C.x + 5.6 + .6 * i + (u - .5) * 3.0 * math.sin(.25 + v * 2.7), C.y - 3 + 11 * v + i, C.z + 10 + 6.0 * math.sin(v * 2.2) + i * .8 - .8 * abs(u - .5)), 6, 16, q)
            solid(fe, .08)
            on(arm, fe, "Head")
    return f


def hester():
    lady("hester", dict(jaw=-.06, nose=.012, hollow=.010, chin=.008, skin=(1.0, .95, .93)), (.17, .16, .175), (.12, .115, .13), (.10, .095, .11), (.16, .15, .17), (.55, .40, .32), bonnet((.13, .125, .14), (.10, .10, .11)))


def ines():
    lady("ines", dict(jaw=.05, skull=.02, nose=.006, brow=.006, skin=(1.04, .90, .80), sat=1.0), (.78, .66, .48), (.24, .15, .10), (.16, .22, .20), (.52, .27, .11), (.10, .08, .08), straw_hat((.62, .47, .27), (.25, .06, .04)))


def nell():
    """The washing is hers."""
    lady("nell", dict(jaw=.10, skull=.03, nose=-.010, chin=-.010, skin=(1.05, .90, .85)), (.52, .58, .66), (.26, .28, .34), (.40, .37, .32), (.44, .42, .38), (.75, .42, .22), mob_cap((.60, .55, .47)))


def odette():
    """Sings at the saloon; out for the air."""
    lady("odette", dict(jaw=-.08, nose=-.006, hollow=.006, skin=(1.02, .98, .96)), (.60, .50, .42), (.22, .06, .10), (.18, .05, .085), (.12, .10, .11), (.20, .14, .12), little_hat((.15, .04, .07), (.05, .10, .08)))


# ---------------------------------------------------------------- the dead
HATS = {"slouch": [(.330, -.02), (.322, -.010), (.255, .006), (.186, 0), (.182, .012), (.176, .08), (.170, .135), (.135, .160), (.07, .150), (0, .142)],
        "flat": [(.385, .000), (.378, .012), (.26, .010), (.188, .0), (.184, .012), (.182, .10), (.176, .118), (.09, .122), (0, .122)],
        "bowler": [(.262, .030), (.258, .012), (.215, -.002), (.186, 0), (.183, .02), (.180, .085), (.160, .145), (.115, .185), (.06, .203), (0, .208)]}


def dead(name, coat, trouser, hat=None, hat_rgb=(.03, .03, .03), skirts=None, face=True):
    """A buried man in his own clothes: bare skull, cloth gone at the edges."""
    reset()
    arm, ms = _keep(SK + "sandoval.glb")
    arm.data.pose_position = "REST"
    for n in ("Object_7", "Object_8", "Object_11", "Object_13"):
        bpy.data.objects.remove(ms.pop(n))
    opaque()
    cut_world(ms["Object_6"], lambda c: c.z < 2.60)
    tint_once(ms["Object_6"], (.52, .50, .44), .35)       # hands of a man a year in the ground
    cm, tm = _cloth(name + "_coat", coat, .5, 768, sum(map(ord, name))), _cloth(name + "_trouser", trouser, .5, 512, 7 + sum(map(ord, name)))
    for n, m in (("Object_10", tm), ("Object_12", cm)):
        ms[n].data.materials.clear()
        ms[n].data.materials.append(m)
    head = bone(arm, "Head")
    if face:
        attach(skull(.40, Vector((0, .055, 2.655)), top=2.84 if hat else None), arm, head)
    if hat:
        o = lathe("Hat", HATS[hat], _cloth(name + "_felt", hat_rgb, 0, 256, 5), 52, .93)
        for v in o.data.vertices:                # a brim that has been slept on
            r = math.hypot(v.co.x, v.co.y)
            v.co.z += max(0, r - .20) * .22 * math.sin(3 * math.atan2(v.co.y, v.co.x) + len(name))
        solid(o, .008)
        b = lathe("Hat band", [(.186, .006), (.189, .012), (.185, .045), (.182, .05)], _flat("hat_band", tuple(k * .3 for k in hat_rgb), .7), 52, .93)
        for q in (o, b):
            q.data.transform(Matrix.Translation((0, .015, 2.83)) @ Matrix.Rotation(math.radians(-5), 4, "X"))
            attach(q, arm, head)
    if skirts:
        a, z1, flare = skirts
        suit_skirt(arm, "Coat skirts", cm, a, 1.76, z1, (.296, .264), flare, shorten=.12)
        cut(bpy.data.objects["Coat skirts"], lambda c: c.z > z1 + .05 + .13 * max(0, noise.noise(Vector((c.x * 5.5, c.y * 5.5, 3.1)))) + .05 * math.sin(math.atan2(c.y, c.x) * 23))
    col = sheet("Collar", lambda u, v: ((.150 + .04 * v) * math.sin((u - .5) * 5.2), .072 + (.13 + .04 * v) * math.cos((u - .5) * 5.2), 2.49 + .14 * v - .04 * abs(u - .5) * 2), 30, 5, cm)
    solid(col, .012)
    on(arm, col, "Spine2")
    return arm, ms, cm


def cole():
    """Deputy Nathan Cole: vest, gun belt, and the star, which comes off."""
    person("cole")
    arm, ms, _c = dead("cole", (.13, .12, .115), (.16, .13, .10), "slouch", (.10, .085, .07))
    front = caster([ms["Object_10"], ms["Object_12"]])
    tin = _flat("deputy_tin", (.74, .70, .60), .28, 1.0)
    bm = bmesh.new()
    c0, ring = bm.verts.new((0, 0, .010)), []
    for i in range(10):
        a, r = math.tau * i / 10 + math.pi / 2, (.058 if i % 2 == 0 else .025)
        ring.append(bm.verts.new((r * math.cos(a), r * math.sin(a), 0)))
    for i in range(10):
        bm.faces.new((c0, ring[i], ring[(i + 1) % 10]))
    bm.faces.new(list(reversed(ring)))
    me = bpy.data.meshes.new("Star")
    bm.to_mesh(me)
    bm.free()
    me.materials.append(tin)
    star = bpy.data.objects.new("Star", me)
    bpy.context.collection.objects.link(star)
    parts = []
    for i in range(5):
        a = math.tau * i / 5 + math.pi / 2
        k = lathe("StarTip", [(0, -.004), (.007, 0), (.005, .006), (0, .008)], tin, 10)
        k.data.transform(Matrix.Translation((.060 * math.cos(a), .060 * math.sin(a), 0)))
        parts.append(k)
    activate(star, *parts)
    bpy.ops.object.join()
    star.data.transform(Matrix.Translation(front(.135, 2.20) + Vector((0, -.012, 0))) @ Matrix.Rotation(math.radians(90), 4, "X"))
    on(arm, star, "Spine2")
    neckerchief(arm, _cloth("cole_scarf", (.20, .22, .30), 0, 256, 3))
    b = lathe("Belt", [(1.0, -.03), (1.05, -.03), (1.06, 0), (1.05, .03), (1.0, .03)], _flat("gun_belt", (.075, .038, .018), .55), 56)
    b.data.transform(Matrix.Translation((0, .01, 1.70)) @ Matrix.Diagonal((.290, .262, 1, 1)))
    on(arm, b, "Hips")
    export("cole")


if os.path.basename(__file__) == "build_townsfolk.py":      # build_outlaws.py borrows all of this
    for w in WHICH:
        globals()[w]()
