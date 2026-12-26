"""Rigs and assembles the undead from the project's CC-BY bodies, headless:

  blender -b --factory-startup -P tools/blender/build_characters.py -- <project_dir> <which,...>

  foreman     zombie_miner (velesi) given a Mixamo-named skeleton       -> actors/foreman.glb
  drover      cowboy_western (ALTEREGO) reduced, rigged, with the miner's skull under his own
              hat                                                       -> actors/husk_drover.glb
  outlaw      gunnar_gunslinger (tegnemaskin) with the skull under his hat   -> actors/husk_outlaw.glb
  undertaker  sandoval's black suit on its own skeleton, the skull, a stovepipe hat with a crape
              band, and long frock-coat skirts modelled here            -> actors/undertaker.glb

  choir       hooded habit, mantle and cowl modelled here on sandoval's rig  -> actors/choir.glb
  mara        .Fuse Woman (Leonardo Carvalho) dressed for 1891                -> actors/mara.glb
  regalia     masks and crowns for the Hollow Choir, modelled here      -> actors/regalia.glb

Skeletons are laid out from joint positions given as fractions of body height, then skinned by
bone heat on a watertight voxel copy, whose weights are carried back to the real mesh.
"""
import bpy, bmesh, sys, os, math
from mathutils import Vector, Matrix

argv = sys.argv[sys.argv.index("--") + 1:]
PROJ, WHICH = argv[0], argv[1].split(",")
SK = os.path.join(PROJ, "assets/models/sk/")
OUT = os.path.join(PROJ, "assets/models/actors/")
os.makedirs(OUT, exist_ok=True)
TRIS = 30000

MINER = dict(Hips=(0, .02, .47), Spine=(0, .025, .53), Spine1=(0, .03, .60), Spine2=(0, .03, .68), Neck=(0, .0, .79), Head=(0, -.03, .85), Top=(0, -.04, 1.0),
             Shoulder=(.035, .02, .765), Arm=(.155, .03, .75), ForeArm=(.225, .06, .575), Hand=(.268, .045, .425), HandEnd=(.28, .03, .30),
             UpLeg=(.085, .02, .46), Leg=(.115, .005, .27), Foot=(.13, .012, .07), ToeBase=(.15, -.07, .02), ToeEnd=(.155, -.11, .02))
COWBOY = dict(Hips=(-.01, .01, .48), Spine=(-.005, .01, .55), Spine1=(0, .015, .62), Spine2=(0, .02, .69), Neck=(0, .035, .82), Head=(0, .02, .87), Top=(0, .0, 1.0),
              Shoulder=(.035, .035, .79), Arm=(.13, .035, .785), ForeArm=(.295, .04, .775), Hand=(.435, .02, .765), HandEnd=(.53, .015, .76),
              UpLeg=(.075, .01, .47), Leg=(.112, .035, .28), Foot=(.143, .04, .07), ToeBase=(.165, -.04, .02), ToeEnd=(.17, -.08, .02))


def reset():
    bpy.ops.wm.read_factory_settings(use_empty=True)


def activate(o, *also):
    bpy.ops.object.select_all(action="DESELECT")
    for x in also:
        x.select_set(True)
    o.select_set(True)
    bpy.context.view_layer.objects.active = o


def bring(path):
    before = set(bpy.data.objects)
    bpy.ops.import_scene.gltf(filepath=path)
    return [o for o in bpy.data.objects if o not in before]


def one_mesh(objs, name, min_faces=100):
    """Joins the meshes, applies transforms, puts the feet at z 0; returns (object, height)."""
    ms = [o for o in objs if o.type == "MESH" and len(o.data.polygons) >= min_faces]
    for m in ms:
        w = m.matrix_world.copy()
        m.parent = None
        m.matrix_world = w
    for o in objs:
        if o not in ms:
            bpy.data.objects.remove(o)
    activate(ms[0], *ms)
    if len(ms) > 1:
        bpy.ops.object.join()
    o = bpy.context.view_layer.objects.active
    bpy.ops.object.transform_apply(location=True, rotation=True, scale=True)
    o.name = name
    zs = [v.co.z for v in o.data.vertices]
    lo, h = min(zs), max(zs) - min(zs)
    o.data.transform(Matrix.Translation((0, 0, -lo)))
    return o, h


def decimate(o, tris):
    n = len(o.data.polygons)
    if n <= tris:
        return
    activate(o)
    m = o.modifiers.new("d", "DECIMATE")
    m.ratio = tris / n
    bpy.ops.object.modifier_apply(modifier=m.name)


def skeleton(j, h):
    ad = bpy.data.armatures.new("Armature")
    arm = bpy.data.objects.new("Armature", ad)
    bpy.context.collection.objects.link(arm)
    activate(arm)
    bpy.ops.object.mode_set(mode="EDIT")
    P = lambda k, s=1: Vector((j[k][0] * s, j[k][1], j[k][2])) * h
    eb = {}

    def bone(name, a, b, parent=None):
        e = ad.edit_bones.new("mixamorig:" + name)
        e.head, e.tail = a, b
        if parent:
            e.parent = eb[parent]
        eb[name] = e
    bone("Hips", P("Hips"), P("Spine"))
    bone("Spine", P("Spine"), P("Spine1"), "Hips")
    bone("Spine1", P("Spine1"), P("Spine2"), "Spine")
    bone("Spine2", P("Spine2"), P("Neck"), "Spine1")
    bone("Neck", P("Neck"), P("Head"), "Spine2")
    bone("Head", P("Head"), P("Top"), "Neck")
    for side, s in (("Left", 1), ("Right", -1)):
        bone(side + "Shoulder", P("Shoulder", s), P("Arm", s), "Spine2")
        bone(side + "Arm", P("Arm", s), P("ForeArm", s), side + "Shoulder")
        bone(side + "ForeArm", P("ForeArm", s), P("Hand", s), side + "Arm")
        bone(side + "Hand", P("Hand", s), P("HandEnd", s), side + "ForeArm")
        bone(side + "UpLeg", P("UpLeg", s), P("Leg", s), "Hips")
        bone(side + "Leg", P("Leg", s), P("Foot", s), side + "UpLeg")
        bone(side + "Foot", P("Foot", s), P("ToeBase", s), side + "Leg")
        bone(side + "ToeBase", P("ToeBase", s), P("ToeEnd", s), side + "Foot")
    bpy.ops.object.mode_set(mode="OBJECT")
    return arm


def skin(o, arm, h):
    proxy = o.copy()
    proxy.data = o.data.copy()
    bpy.context.collection.objects.link(proxy)
    activate(proxy)
    proxy.data.remesh_voxel_size = h * 0.0075
    bpy.ops.object.voxel_remesh()
    decimate(proxy, 40000)
    activate(arm, proxy)
    bpy.ops.object.parent_set(type="ARMATURE_AUTO")
    bare = sum(1 for v in proxy.data.vertices if not v.groups)
    print("SKIN proxy verts", len(proxy.data.vertices), "without weight", bare)
    o.vertex_groups.clear()
    for g in proxy.vertex_groups:
        o.vertex_groups.new(name=g.name)
    activate(o)
    m = o.modifiers.new("t", "DATA_TRANSFER")
    m.object = proxy
    m.use_vert_data = True
    m.data_types_verts = {"VGROUP_WEIGHTS"}
    m.vert_mapping = "POLYINTERP_NEAREST"
    bpy.ops.object.modifier_apply(modifier=m.name)
    bpy.data.objects.remove(proxy)
    activate(o)
    bpy.ops.object.mode_set(mode="WEIGHT_PAINT")
    bpy.ops.object.vertex_group_smooth(group_select_mode="ALL", factor=0.5, repeat=3)
    bpy.ops.object.vertex_group_limit_total(limit=4)
    bpy.ops.object.vertex_group_normalize_all(lock_active=False)
    bpy.ops.object.mode_set(mode="OBJECT")
    bind(o, arm)


def bind(o, arm):
    o.parent = arm
    if not any(x.type == "ARMATURE" for x in o.modifiers):
        o.modifiers.new("Armature", "ARMATURE").object = arm


def rigid(o, arm, bone):
    o.vertex_groups.clear()
    o.vertex_groups.new(name=bone).add(range(len(o.data.vertices)), 1.0, "REPLACE")
    bind(o, arm)


def cut(o, keep):
    """Deletes faces whose centre fails keep(centre)."""
    bm = bmesh.new()
    bm.from_mesh(o.data)
    bmesh.ops.delete(bm, geom=[f for f in bm.faces if not keep(f.calc_center_median())], context="FACES")
    bm.to_mesh(o.data)
    bm.free()


def skull(scale_to, at, tris=4500, top=None):
    """The dead miner's head from the collar up: `scale_to` = chin-to-crown metres, `at` = base of the skull."""
    o, h = one_mesh(bring(SK + "zombie_miner.glb"), "Skull")
    cut(o, lambda c: c.z > .815 * h and abs(c.x) < .085 * h and c.y < .055 * h and (c.z > .885 * h or (abs(c.x) < .053 * h and c.y < .032 * h)))
    decimate(o, tris)
    s = scale_to / (.15 * h)
    o.data.transform(Matrix.Translation(at) @ Matrix.Scale(s, 4) @ Matrix.Translation((0, .03 * h, -.85 * h)))
    if top:   # what a hat hides, so the crown never pokes through it
        bm = bmesh.new()
        bm.from_mesh(o.data)
        bmesh.ops.bisect_plane(bm, geom=bm.verts[:] + bm.edges[:] + bm.faces[:], plane_co=(0, 0, top), plane_no=(0, 0, 1), clear_outer=True)
        bm.to_mesh(o.data)
        bm.free()
    return o


def flat(name, rgb, rough, metal=0.0):
    m = bpy.data.materials.new(name)
    m.use_nodes = True
    b = next(n for n in m.node_tree.nodes if n.type == "BSDF_PRINCIPLED")
    b.inputs["Base Color"].default_value = (*rgb, 1)
    b.inputs["Roughness"].default_value = rough
    b.inputs["Metallic"].default_value = metal
    return m


def lathe(name, prof, mat, seg=48, squash=1.0):
    vs, fs = [], []
    for r, z in prof:
        for i in range(seg):
            a = math.tau * i / seg
            vs.append((r * math.cos(a) * squash, r * math.sin(a), z))
    for k in range(len(prof) - 1):
        for i in range(seg):
            n = (i + 1) % seg
            fs.append((k * seg + i, k * seg + n, (k + 1) * seg + n, (k + 1) * seg + i))
    me = bpy.data.meshes.new(name)
    me.from_pydata(vs, [], fs)
    me.materials.append(mat)
    for p in me.polygons:
        p.use_smooth = True
    uv = me.uv_layers.new(name="UVMap")
    for p in me.polygons:
        for li in p.loop_indices:
            v = me.vertices[me.loops[li].vertex_index].co
            uv.data[li].uv = (math.atan2(v.y, v.x) / math.tau, v.z)
    o = bpy.data.objects.new(name, me)
    bpy.context.collection.objects.link(o)
    return o


def gather():
    """Joins the strands, links and buttons that share a name, a parent and a material: every loose piece is a draw call a frame."""
    sets = {}
    for o in [o for o in bpy.data.objects if o.type == "MESH"]:
        key = (o.name.split(".")[0], o.parent.name if o.parent else "", o.parent_bone, tuple(m.name if m else "" for m in o.data.materials))
        sets.setdefault(key, []).append(o)
    for same in sets.values():
        if len(same) > 1:
            bpy.ops.object.select_all(action="DESELECT")
            for o in same:
                if o.data.users > 1:
                    o.data = o.data.copy()
                o.select_set(True)
            bpy.context.view_layer.objects.active = same[0]
            bpy.ops.object.join()


def export(name):
    gather()
    for i in bpy.data.images:
        if max(i.size) > 2048:
            i.scale(2048, 2048)
    bpy.ops.export_scene.gltf(filepath=OUT + name + ".glb", export_format="GLB", export_yup=True, export_image_format="JPEG",
                              export_jpeg_quality=88, export_animations=False, export_apply=False)
    print("EXPORTED", name, os.path.getsize(OUT + name + ".glb") // 1024, "KB", sum(len(o.data.polygons) for o in bpy.data.objects if o.type == "MESH"), "faces")


def foreman():
    reset()
    o, h = one_mesh(bring(SK + "zombie_miner.glb"), "Foreman")
    arm = skeleton(MINER, h)
    skin(o, arm, h)
    export("foreman")


def drover():
    reset()
    body, h = one_mesh(bring(SK + "cowboy_western.glb"), "Drover")
    decimate(body, 38000)   # the jacket is a thin double shell: much fewer and it tears
    hat = body.copy()
    hat.data = body.data.copy()
    hat.name = "Hat"
    bpy.context.collection.objects.link(hat)
    # The brim starts at 0.925 h; below it the living face goes, the collar and bandana stay.
    head = lambda c: (c.z > .855 * h and abs(c.x) < .075 * h) or c.z > .872 * h
    is_hat = lambda c: c.z > .945 * h or (c.z > .912 * h and (abs(c.x) > .058 * h or c.y < -.07 * h or c.y > .085 * h))
    cut(hat, lambda c: is_hat(c))
    cut(body, lambda c: not (head(c) or is_hat(c)))
    # A sweat-dark band closes the crown above the brim, where the cut runs through his brow.
    band = lathe("Hat band", [(.069 * h, .915 * h), (.0715 * h, .918 * h), (.069 * h, .952 * h), (.066 * h, .955 * h)], flat("sweat_band", (.035, .018, .010), .7), 48, .86)
    band.data.transform(Matrix.Translation((0, .008 * h, 0)))
    arm = skeleton(COWBOY, h)
    skin(body, arm, h)
    rigid(hat, arm, "mixamorig:Head")
    rigid(band, arm, "mixamorig:Head")
    sk = skull(.142 * h, Vector((0, .02 * h, .862 * h)), top=.922 * h)
    rigid(sk, arm, "mixamorig:Head")
    export("husk_drover")


def keep_rig(path):
    """Imports a body with its own skeleton; returns (armature, {mesh name: object})."""
    objs = bring(path)
    arm = next(o for o in objs if o.type == "ARMATURE")
    ms = {}
    for o in objs:
        if o.type == "MESH":
            if len(o.data.polygons) <= 80:
                bpy.data.objects.remove(o)
            else:
                ms[o.name] = o
    bpy.context.view_layer.update()
    return arm, ms


def bone(arm, stem):
    return next(b.name for b in arm.data.bones if b.name.split("_")[0].endswith(":" + stem) or b.name.rsplit("_", 1)[0] == stem)


def attach(o, arm, name):
    rigid(o, arm, name)
    o.matrix_parent_inverse = arm.matrix_world.inverted()


def cut_world(o, keep):
    w = o.matrix_world.copy()
    cut(o, lambda c: keep(w @ c))


def solid(o, t):
    activate(o)
    m = o.modifiers.new("s", "SOLIDIFY")
    m.thickness = t
    m.offset = 0
    bpy.ops.object.modifier_apply(modifier=m.name)


def sheet(name, fn, nu, nv, mat):
    """A smooth grid from fn(u 0..1, v 0..1) -> (x, y, z)."""
    vs = [fn(i / nu, k / nv) for k in range(nv + 1) for i in range(nu + 1)]
    w = nu + 1
    fs = [(k * w + i, k * w + i + 1, (k + 1) * w + i + 1, (k + 1) * w + i) for k in range(nv) for i in range(nu)]
    me = bpy.data.meshes.new(name)
    me.from_pydata(vs, [], fs)
    me.materials.append(mat)
    uv = me.uv_layers.new(name="UVMap")
    for p in me.polygons:
        p.use_smooth = True
        for li in p.loop_indices:
            vi = me.loops[li].vertex_index
            uv.data[li].uv = ((vi % w) / nu * 3, (vi // w) / nv * 3)
    o = bpy.data.objects.new(name, me)
    bpy.context.collection.objects.link(o)
    return o


def undertaker():
    reset()
    arm, ms = keep_rig(SK + "sandoval.glb")
    for n in ("Object_7", "Object_8", "Object_11", "Object_13"):   # his glasses, moustache, hair and low hat
        bpy.data.objects.remove(ms[n])
    cut_world(ms["Object_6"], lambda c: c.z < 2.60)
    head = bone(arm, "Head")
    attach(skull(.40, Vector((0, .055, 2.655)), top=2.825), arm, head)
    felt = flat("beaver_felt", (.012, .011, .013), .55)
    crape = flat("mourning_crape", (.004, .004, .005), .95)
    wool = flat("black_wool", (.016, .015, .018), .92)
    for n in ("Object_10", "Object_12"):   # his patched suit becomes plain mourning cloth
        ms[n].data.materials.clear()
        ms[n].data.materials.append(wool)
    tilt = Matrix.Translation((0, .01, 2.835)) @ Matrix.Rotation(math.radians(-3), 4, "X")
    crown = lathe("Stovepipe", [(.335, .035), (.325, .008), (.27, -.008), (.185, 0), (.182, .012), (.176, .10), (.174, .22), (.180, .33), (.192, .42), (.186, .432), (.0, .438)], felt, 56, .9)
    solid(crown, .008)
    band = lathe("Crape", [(.186, .012), (.189, .02), (.183, .125), (.180, .13)], crape, 56, .9)
    tail = sheet("Crape tail", lambda u, v: ((u - .5) * (.11 + .05 * v) + .03 * math.sin(v * 5), .185 + .06 * math.sin(v * 1.6) + .012 * math.sin(u * 14), .11 - .52 * v), 10, 18, crape)
    solid(tail, .005)
    for o in (crown, band, tail):
        o.data.transform(tilt)
        attach(o, arm, head)
    # High stiff collar standing round the neck, open at the throat.
    col = sheet("Collar", lambda u, v: ((.155 + .05 * v) * math.sin((u - .5) * 5.0), .075 + (.13 + .05 * v) * math.cos((u - .5) * 5.0), 2.50 + .20 * v - .05 * abs(u - .5) * 2), 30, 6, wool)
    solid(col, .012)
    attach(col, arm, bone(arm, "Spine2"))

    # Frock-coat skirts: cut away in front, folds deepening toward the hem, carried by hips and thighs.
    def skirt(u, v):
        a = (u - .5) * math.radians(300)
        r = 1 + .055 * v * math.sin(u * 46) + .03 * v * math.sin(u * 19 + 1)
        return ((.292 + .17 * v) * r * math.sin(a), .01 + (.262 + .17 * v) * r * math.cos(a), 1.74 - (1.02 - .1 * abs(u - .5)) * v)
    coat = sheet("Frock skirts", skirt, 72, 22, wool)
    solid(coat, .014)
    hips, left, right = (bone(arm, n) for n in ("Hips", "LeftUpLeg", "RightUpLeg"))
    for g in (hips, left, right):
        coat.vertex_groups.new(name=g)
    for v in coat.data.vertices:
        d = max(0.0, min(1.0, (1.62 - v.co.z) / .8)) * .62
        l = max(0.0, min(1.0, .5 + v.co.x / .36))
        for g, w in ((hips, 1 - d), (left, d * l), (right, d * (1 - l))):
            coat.vertex_groups[g].add([v.index], w, "REPLACE")
    bind(coat, arm)
    coat.matrix_parent_inverse = arm.matrix_world.inverted()
    export("undertaker")


def conductor():
    """Ambrose Vail of Number Nine: the undertaker's frame in railway blue-black, frost on his shoulders."""
    reset()
    arm, ms = keep_rig(SK + "sandoval.glb")
    for n in ("Object_7", "Object_8", "Object_11", "Object_13"):
        bpy.data.objects.remove(ms[n])
    cut_world(ms["Object_6"], lambda c: c.z < 2.60)
    head, chest, hips = bone(arm, "Head"), bone(arm, "Spine2"), bone(arm, "Hips")
    attach(skull(.40, Vector((0, .055, 2.655)), top=2.825), arm, head)
    wool = flat("conductor_wool", (.020, .024, .040), .9)
    navy = flat("cap_wool", (.022, .026, .044), .85)
    gold = flat("gold_braid", (.72, .48, .16), .34, 1.0)
    brass = flat("uniform_brass", (.66, .48, .20), .3, 1.0)
    patent = flat("patent_leather", (.012, .012, .014), .16)
    frost = flat("frost", (.78, .84, .92), .7)
    for n in ("Object_10", "Object_12"):
        ms[n].data.materials.clear()
        ms[n].data.materials.append(wool)
    # The cap: a stiff pillbox, two gold cords, a patent peak and a brass plate.
    tilt = Matrix.Translation((0, .015, 2.80)) @ Matrix.Rotation(math.radians(-4), 4, "X")
    cap = [lathe("Cap", [(.186, .0), (.189, .05), (.190, .17), (.198, .185), (.194, .195), (0, .205)], navy, 56, .92)]
    for z in (.02, .15):
        cap.append(lathe("Cord", [(.1885, z - .007), (.195, z), (.1885, z + .007)], gold, 56, .92))
    cap.append(sheet("Peak", lambda u, v: ((.186 + .105 * v * max(0, math.cos((u - .5) * 2.75)) ** .6) * math.sin((u - .5) * 2.3) * .92, -(.186 + .105 * v * max(0, math.cos((u - .5) * 2.75)) ** .6) * math.cos((u - .5) * 2.3), .008 - .04 * v), 26, 6, patent))
    solid(cap[-1], .006)
    cap.append(sheet("Plate", lambda u, v: ((u - .5) * .17, -.192 + .05 * (u - .5) ** 2 * 4 * .35, .055 + .065 * v), 10, 2, brass))
    solid(cap[-1], .006)
    cap.append(lathe("Frost cap", [(.192, .19), (.17, .205), (.10, .216), (0, .222)], frost, 40, .92))
    for o in cap:
        o.data.transform(tilt)
        attach(o, arm, head)
    col = sheet("Collar", lambda u, v: ((.150 + .035 * v) * math.sin((u - .5) * 5.6), .07 + (.13 + .03 * v) * math.cos((u - .5) * 5.6), 2.50 + .13 * v - .03 * abs(u - .5) * 2), 30, 5, wool)
    solid(col, .012)
    attach(col, arm, chest)

    # Greatcoat: double breasted over the chest, skirts to the shin, all moving with him.
    def skirt(u, v):
        a = (u - .5) * math.radians(338)
        r = 1 + .05 * v * math.sin(u * 40) + .025 * v * math.sin(u * 17 + 1)
        return ((.300 + .20 * v) * r * math.sin(a), .01 + (.270 + .20 * v) * r * math.cos(a), 1.78 - (1.18 - .05 * abs(u - .5)) * v)
    coat = sheet("Greatcoat skirts", skirt, 80, 26, wool)
    solid(coat, .016)
    left, right = bone(arm, "LeftUpLeg"), bone(arm, "RightUpLeg")
    for g in (hips, left, right):
        coat.vertex_groups.new(name=g)
    for v in coat.data.vertices:
        d = max(0.0, min(1.0, (1.62 - v.co.z) / .8)) * .62
        l = max(0.0, min(1.0, .5 + v.co.x / .36))
        for g, w in ((hips, 1 - d), (left, d * l), (right, d * (1 - l))):
            coat.vertex_groups[g].add([v.index], w, "REPLACE")
    bind(coat, arm)
    coat.matrix_parent_inverse = arm.matrix_world.inverted()

    # Find the front of the real coat by ray, so buttons and chain lie on the cloth.
    bpy.context.view_layer.update()
    dg = bpy.context.evaluated_depsgraph_get()
    body = [ms[n] for n in ("Object_10", "Object_12")]
    def front(x, z):
        best = None
        for o in body:
            e = o.evaluated_get(dg); inv = o.matrix_world.inverted()
            hit, loc, nor, _i = e.ray_cast(inv @ Vector((x, start, z)), (inv.to_3x3() @ Vector((0, 1, 0))).normalized())
            if hit:
                w = o.matrix_world @ loc
                if best is None or w.y < best.y:
                    best = w
        return best or Vector((x, miss, z))
    for s in (-1, 1):
        for k in range(5):
            p = front(s * (.075 + .012 * k), 1.86 + k * .125)
            b = lathe("Button", [(0, 0), (.021, 0), (.021, .006), (.013, .012), (0, .013)], brass, 14)
            b.data.transform(Matrix.Translation(p + Vector((0, .003, 0))) @ Matrix.Rotation(math.radians(90), 4, "X"))
            attach(b, arm, chest if k > 1 else bone(arm, "Spine1"))
    pts = [front(-.12 + .24 * t, 1.93 - .07 * math.sin(t * math.pi)) + Vector((0, -.012, 0)) for t in [i / 22 for i in range(23)]]
    for i, p in enumerate(pts):
        l = lathe("Link", [(.004, -.007), (.010, 0), (.004, .007)], gold, 8)
        l.data.transform(Matrix.Translation(p) @ Matrix.Rotation((i % 2) * 1.57, 4, "Y"))
        attach(l, arm, bone(arm, "Spine1"))
    # Frost lying along the shoulders.
    for s in (-1, 1):
        def sh(u, v, s=s):
            x = s * (.13 + .24 * u)
            y = -.06 + .20 * v
            best = None
            for o in body:
                e = o.evaluated_get(dg); inv = o.matrix_world.inverted()
                hit, loc, nor, _i = e.ray_cast(inv @ Vector((x, y, 2.9)), (inv.to_3x3() @ Vector((0, 0, -1))).normalized())
                if hit:
                    w = o.matrix_world @ loc
                    if best is None or w.z > best.z:
                        best = w
            z = best.z if best and best.z > 2.1 else 2.30
            return (x, y, z + .016 * min(1, 5 * min(u, 1 - u, v, 1 - v)) - .004)
        f = sheet("Shoulder frost", sh, 14, 10, frost)
        attach(f, arm, bone(arm, ("LeftShoulder" if s > 0 else "RightShoulder")))
    export("conductor")


def opaque():
    """The bodies come flagged as see-through; nobody here is."""
    for m in bpy.data.materials:
        b = next((n for n in m.node_tree.nodes if n.type == "BSDF_PRINCIPLED"), None) if m.node_tree else None
        if b:
            for l in list(b.inputs["Alpha"].links):
                m.node_tree.links.remove(l)
            b.inputs["Alpha"].default_value = 1.0
        m.surface_render_method = "DITHERED"


def molten_mat():
    m = flat("molten", (.9, .35, .06), .6)
    b = next(n for n in m.node_tree.nodes if n.type == "BSDF_PRINCIPLED")
    b.inputs["Emission Color"].default_value = (1.0, .36, .06, 1)
    b.inputs["Emission Strength"].default_value = 6.0
    return m


def smelter():
    """Tolland's best moulder, cast into his own furnace: a crucible for a back, slag for a skin."""
    reset()
    o, h = one_mesh(bring(SK + "zombie_miner.glb"), "Smelter")
    arm = skeleton(MINER, h)
    skin(o, arm, h)
    B = "mixamorig:"
    iron = flat("crucible_iron", (.045, .040, .038), .62, .75)
    slag = flat("slag_crust", (.035, .030, .030), .92, .1)
    hide = flat("moulder_apron", (.055, .032, .020), .85)
    molt = molten_mat()
    from mathutils import noise as N

    def put(ob, at, rot=None, sc=1.0):
        ob.data.transform(Matrix.Translation(Vector(at) * h) @ (rot or Matrix.Identity(4)) @ Matrix.Scale(h * sc, 4))
        return ob

    def crust(name, r, stretch, seed, mat=slag, rough=.36):
        """A lump of slag: a ball pushed about until nothing round is left of it."""
        def f(u, v):
            a, b = u * math.tau, (v - .5) * math.pi
            d = Vector((math.cos(a) * math.cos(b), math.sin(a) * math.cos(b), math.sin(b)))
            k = r * (1 + rough * N.noise(d * 1.7 + Vector((seed, 0, 0))) + rough * .6 * abs(N.noise(d * 4.1 + Vector((0, seed, 0)))) + (rough * .35 * N.noise(d * 9 + Vector((seed, seed, 0))) if mat is slag else 0))
            return tuple(d[i] * k * stretch[i] for i in range(3))
        return sheet(name, f, 40, 26, mat)
    RX = lambda d: Matrix.Rotation(math.radians(d), 4, "X")
    RY = lambda d: Matrix.Rotation(math.radians(d), 4, "Y")
    # The crucible on his back, tipped, brimming, strapped with bar iron.
    tip = RX(-14)
    pot = [lathe("Crucible", [(0, 0), (.075, .002), (.105, .02), (.150, .20), (.158, .205), (.160, .225), (.146, .228), (.134, .205), (.128, .15)], iron, 36),
           lathe("Melt", [(.137, .200), (.06, .204), (0, .205)], molt, 36)]
    pot += [lathe("Hoop", [(r, z - .008), (r + .006, z), (r, z + .008)], iron, 36) for r, z in ((.118, .06), (.136, .13))]
    for i in range(5):
        a = -2.4 + i * 1.15
        pot.append(sheet("Spill", lambda u, v, a=a, i=i: ((.161 + .004 * math.sin(v * 9 + i) - .045 * v) * math.cos(a + (u - .5) * (.22 - .12 * v)), (.161 + .004 * math.sin(v * 9 + i) - .045 * v) * math.sin(a + (u - .5) * (.22 - .12 * v)), .222 - (.10 + .03 * (i % 3)) * v), 5, 10, molt))
    for q in pot:
        rigid(put(q, (0, .155, .625), tip), arm, B + "Spine2")
    # Furnace door let into the chest, and the fire behind it.
    grate = [sheet("Fire", lambda u, v: ((u - .5) * .105, .012 * math.sin(u * math.pi), (v - .5) * .11), 8, 8, molt)]
    for k in range(5):
        grate.append(lathe("Bar", [(.0045, -.058), (.0045, .058)], iron, 8))
        grate[-1].data.transform(Matrix.Translation(((k - 2) * .024, -.006, 0)))
    for z in (-.060, .060):
        grate.append(lathe("Rail", [(.010, -.068), (.010, .068)], iron, 10))
        grate[-1].data.transform(Matrix.Translation((0, -.004, z)) @ RY(90))
    for x in (-.064, .064):
        grate.append(lathe("Stile", [(.010, -.068), (.010, .068)], iron, 10))
        grate[-1].data.transform(Matrix.Translation((x, -.004, 0)))
    for q in grate:
        rigid(put(q, (0, -.072, .665), RX(6)), arm, B + "Spine2")
    # Slag over the shoulders, down the back and along the left arm; the right fist is one great casting.
    J = MINER
    for i, (x, y, z, r, st, bn) in enumerate(((.125, .035, .775, .062, (1.2, 1.1, .75), "LeftShoulder"), (-.13, .03, .78, .075, (1.2, 1.1, .85), "RightShoulder"),
            (.185, .045, .69, .046, (.95, .95, 1.35), "LeftArm"), (-.185, .045, .69, .055, (.95, .95, 1.35), "RightArm"), (-.24, .05, .52, .052, (.9, .9, 1.5), "RightForeArm"),
            (.245, .05, .51, .036, (.9, .9, 1.4), "LeftForeArm"), (0, .075, .56, .075, (1.35, .7, .9), "Spine"), (.115, .0, .30, .045, (.9, 1, 1.2), "LeftLeg"), (-.115, .0, .30, .045, (.9, 1, 1.2), "RightLeg"))):
        rigid(put(crust("Slag", r, st, i * 3.7 + 1), (x, y, z)), arm, B + bn)
        rigid(put(crust("Slag fire", r * .93, st, i * 3.7 + 1, molt, .20), (x, y, z)), arm, B + bn)
    maul = [crust("Maul", .088, (1.0, 1.0, 1.25), 44.0), crust("Maul fire", .082, (1.0, 1.0, 1.25), 44.0, molt, .15),
            lathe("Maul rim", [(.088, -.085), (.104, -.08), (.106, -.045), (.092, -.035)], iron, 28), lathe("Maul rim", [(.082, .045), (.094, .05), (.094, .07), (.080, .075)], iron, 28)]
    for q in maul:
        rigid(put(q, (-.275, .04, .37), RY(6)), arm, B + "RightHand")
    # A moulder's visor riveted over what is left of the face: one slot, and light in it.
    hv = [v.co / h for v in o.data.vertices if v.co.z > .895 * h and abs(v.co.x) < .12 * h and v.co.y < .08 * h]
    cx, wide = (min(v.x for v in hv) + max(v.x for v in hv)) / 2, (max(v.x for v in hv) - min(v.x for v in hv)) / 2
    fy, by = min(v.y for v in hv), max(v.y for v in hv)
    print("HEAD", cx, wide, fy, by)
    deep = (by - fy) * .62
    vis = [sheet("Visor", lambda u, v: ((wide + .008) * math.sin((u - .5) * 3.1), -(deep + .012) * math.cos((u - .5) * 3.1) - .010 * math.sin(v * math.pi), (v - .5) * .125), 26, 14, iron)]
    cut(vis[0], lambda c: not (abs(c.z - .012) < .008 and abs(c.x) < .045))
    solid(vis[0], .006)
    vis.append(sheet("Slot", lambda u, v: ((wide - .002) * math.sin((u - .5) * 2.4), -(deep + .006) * math.cos((u - .5) * 2.4), .012 + (v - .5) * .022), 14, 2, molt))
    for q in vis:
        rigid(put(q, (cx, fy + deep, .905), RX(4)), arm, B + "Head")
    # Leather apron, burnt through at the hem.
    ap = sheet("Apron", lambda u, v: ((u - .5) * (.20 + .05 * v), -.085 - .020 * math.cos((u - .5) * 3) - .018 * v + .006 * math.sin(u * 21) * v, .60 - (.30 + .03 * math.sin(u * 17)) * v), 26, 22, hide)
    solid(ap, .004)
    put(ap, (0, 0, 0))
    for g in ("Hips", "LeftUpLeg", "RightUpLeg"):
        ap.vertex_groups.new(name=B + g)
    for v in ap.data.vertices:
        d = max(0.0, min(1.0, (.50 - v.co.z / h) / .2)) * .6
        l = max(0.0, min(1.0, .5 + v.co.x / h / .2))
        for g, w in (("Hips", 1 - d), ("LeftUpLeg", d * l), ("RightUpLeg", d * (1 - l))):
            ap.vertex_groups[B + g].add([v.index], w, "REPLACE")
    bind(ap, arm)
    export("smelter")


def suit_skirt(arm, name, mat, a_deg, z0, z1, r0, r1, thick=.014, shorten=.05):
    """Coat skirts carried by the hips and thighs, as the Conductor's are."""
    def f(u, v):
        a = (u - .5) * math.radians(a_deg)
        r = 1 + .05 * v * math.sin(u * 41) + .028 * v * math.sin(u * 17 + 1)
        return ((r0[0] + r1 * v) * r * math.sin(a), .01 + (r0[1] + r1 * v) * r * math.cos(a), z0 - (z0 - z1 - shorten * abs(u - .5)) * v)
    c = sheet(name, f, 80, 26, mat)
    solid(c, thick)
    hips, left, right = (bone(arm, n) for n in ("Hips", "LeftUpLeg", "RightUpLeg"))
    for g in (hips, left, right):
        c.vertex_groups.new(name=g)
    for v in c.data.vertices:
        d = max(0.0, min(1.0, (1.62 - v.co.z) / .8)) * .62
        l = max(0.0, min(1.0, .5 + v.co.x / .36))
        for g, w in ((hips, 1 - d), (left, d * l), (right, d * (1 - l))):
            c.vertex_groups[g].add([v.index], w, "REPLACE")
    bind(c, arm)
    c.matrix_parent_inverse = arm.matrix_world.inverted()


def caster(objs, start=-3, miss=-.25):
    """A ray onto the clothes from in front or above: (x, z) -> the nearest point of cloth."""
    bpy.context.view_layer.update()
    dg = bpy.context.evaluated_depsgraph_get()

    def front(x, z):
        best = None
        for o in objs:
            e, inv = o.evaluated_get(dg), o.matrix_world.inverted()
            hit, loc, _n, _i = e.ray_cast(inv @ Vector((x, start, z)), (inv.to_3x3() @ Vector((0, 1, 0))).normalized())
            if hit:
                w = o.matrix_world @ loc
                if best is None or w.y < best.y:
                    best = w
        return best or Vector((x, miss, z))
    return front


def hair(name, mat, fn, n, seg=7):
    """Locks of hair: n strips, each fn(k, t) -> (centre, half width vector)."""
    out = []
    for k in range(n):
        o = sheet(name, lambda u, v, k=k: tuple(fn(k, v)[0] + fn(k, v)[1] * (u - .5) * 2 + Vector((0, -.004 * math.sin(u * math.pi), 0))), 3, seg, mat)
        solid(o, .003)
        out.append(o)
    return out


def mayor():
    """Amos Pell, mayor of Saltwell: morning coat, tall hat, the sash and the medal."""
    reset()
    arm, ms = keep_rig(SK + "sandoval.glb")
    for n in ("Object_7", "Object_8", "Object_11", "Object_13"):
        bpy.data.objects.remove(ms[n])
    opaque()
    cut_world(ms["Object_6"], lambda c: c.z < 2.845)
    head, chest = bone(arm, "Head"), bone(arm, "Spine2")
    dove = flat("dove_wool", (.21, .20, .19), .9)
    felt = flat("salt_felt", (.30, .285, .26), .7)
    ribbon = flat("sash_silk", (.30, .035, .030), .42)
    gold = flat("medal_gold", (.72, .50, .20), .32, 1.0)
    white = flat("salt_linen", (.74, .71, .66), .8)
    for n in ("Object_10", "Object_12"):
        ms[n].data.materials.clear()
        ms[n].data.materials.append(dove)
    tilt = Matrix.Translation((0, .015, 2.835)) @ Matrix.Rotation(math.radians(-5), 4, "X")
    hat = [lathe("Top hat", [(.305, .040), (.298, .010), (.25, -.004), (.185, 0), (.180, .012), (.176, .10), (.172, .20), (.180, .29), (.190, .325), (.184, .335), (0, .340)], felt, 56, .9),
           lathe("Hat ribbon", [(.183, .010), (.186, .016), (.181, .075), (.177, .08)], ribbon, 56, .9)]
    solid(hat[0], .008)
    for o in hat:
        o.data.transform(tilt)
        attach(o, arm, head)
    face = caster([ms["Object_6"]])
    white_hair = flat("white_hair", (.60, .58, .54), .75)

    def chop(k, t):
        """Mutton chops: brushed down the cheek and out past the jaw, the chin shaved."""
        s, i = (1 if k % 2 else -1), k // 2
        row, x = i // 9, .52 + .44 * (i % 9) / 8
        z = 2.615 + .150 * x ** 1.7 + .022 * row
        p = face(s * x * .128, z)
        y = -.125 * math.sqrt(1 - (x * .93) ** 2) + .035
        c = Vector((s * (x * .130 + .030 * t + .004 * math.sin(i * 2.4 + t * 5)), min(p.y, y) if p.y > -.24 else y, z)) + Vector((0, -.010 - .02 * math.sin(t * 2.2), -.105 * t * (1.1 - .3 * abs(x - .75))))
        return c, Vector((.0115 * (1 - .6 * t), 0, 0))
    for o in hair("Whiskers", white_hair, chop, 54):
        attach(o, arm, head)
    col = sheet("Wing collar", lambda u, v: ((.140 + .02 * v) * math.sin((u - .5) * 5.4), .068 + (.125 + .02 * v) * math.cos((u - .5) * 5.4), 2.49 + .13 * v), 30, 5, white)
    solid(col, .008)
    attach(col, arm, chest)
    suit_skirt(arm, "Morning coat", dove, 262, 1.76, .92, (.296, .264), .13, shorten=.35)
    front = caster([ms["Object_10"], ms["Object_12"]])
    pts = [(-.21 + .42 * t, 2.36 - .60 * t) for t in [i / 26 for i in range(27)]]
    sash = sheet("Sash", lambda u, v: tuple(front(pts[round(u * 26)][0] + (v - .5) * .055, pts[round(u * 26)][1] + (v - .5) * .085) + Vector((0, -.014, 0))), 26, 5, ribbon)
    solid(sash, .006)
    for g in (chest, bone(arm, "Spine1")):
        sash.vertex_groups.new(name=g)
    for v in sash.data.vertices:
        k = max(0.0, min(1.0, (v.co.z - 1.85) / .3))
        sash.vertex_groups[chest].add([v.index], k, "REPLACE")
        sash.vertex_groups[bone(arm, "Spine1")].add([v.index], 1 - k, "REPLACE")
    bind(sash, arm)
    sash.matrix_parent_inverse = arm.matrix_world.inverted()
    p = front(.13, 2.17)
    for prof in ([(0, 0), (.045, 0), (.050, .006), (.044, .012), (.036, .010), (0, .014)], [(.052, .002), (.058, .006), (.052, .010)]):
        m = lathe("Medal", prof, gold, 32)
        m.data.transform(Matrix.Translation(p + Vector((0, -.004, 0))) @ Matrix.Rotation(math.radians(90), 4, "X"))
        attach(m, arm, chest)
    export("mayor")


def bellwright(name="bellwright"):
    """Josiah Harlan, bell founder, a hundred and twenty years late: a grey coat, white hair, a tricorne.
    The same years on another man (eli_old) leave the same beard, under his own black hat and coat."""
    own = name == "eli_old"
    reset()
    arm, ms = keep_rig(SK + "sandoval.glb")
    for n in ("Object_7", "Object_8", "Object_11", "Object_13"):
        bpy.data.objects.remove(ms[n])
    opaque()
    cut_world(ms["Object_6"], lambda c: c.z < 2.83)
    head, neck, chest = bone(arm, "Head"), bone(arm, "Neck"), bone(arm, "Spine2")
    grey = flat("black_duster" if own else "grey_broadcloth", (.026, .023, .021) if own else (.050, .053, .062), .93)
    lining = flat("coat_lining", (.085, .075, .062), .9)
    felt = flat("tricorne_felt", (.050, .050, .054), .85)
    lace = flat("tarnished_lace", (.34, .31, .25), .5, .7)
    white = flat("white_hair", (.62, .61, .58), .75)
    metal = flat("cinder_silver", (.62, .60, .64), .28, 1.0)
    for n in ("Object_10", "Object_12"):
        ms[n].data.materials.clear()
        ms[n].data.materials.append(grey)
    # Tricorne: a round brim turned up on three sides.
    def brim(u, v):
        a = u * math.tau
        k = .5 + .5 * math.cos(3 * (a - math.pi / 2 - math.pi))        # 1 at the three points
        r = .172 + v * (.075 + .125 * k)
        return (r * math.cos(a) * .93, r * math.sin(a), .004 + (1 - k) * .115 * v ** .8 + .018 * k * v)
    hat = [sheet("Brim", brim, 72, 7, felt), lathe("Crown", [(.176, -.012), (.176, .02), (.170, .085), (.145, .125), (.08, .142), (0, .145)], felt, 48, .93)]
    hat.append(sheet("Lace", lambda u, v: tuple(Vector(brim(u, .93 + .07 * v)) + Vector((0, 0, .004))), 72, 1, lace))
    if own:
        for o in hat:
            bpy.data.objects.remove(o)
        felt = flat("eli_felt", (.020, .017, .015), .9)
        hat = [lathe("Hat", [(.330, -.02), (.322, -.010), (.255, .006), (.186, 0), (.182, .012), (.176, .08), (.170, .135), (.135, .160), (.07, .150), (0, .142)], felt, 52, .93),
               lathe("Hat band", [(.186, .006), (.189, .012), (.185, .045), (.182, .05)], flat("hat_band", (.10, .06, .035), .7), 52, .93)]
    for o in (hat[:1] if own else (hat[0], hat[2])):
        solid(o, .007)
    tilt = Matrix.Translation((0, .02, 2.815)) @ Matrix.Rotation(math.radians(-6), 4, "X")
    for o in hat:
        o.data.transform(tilt)
        attach(o, arm, head)
    # Long white hair behind the ears, and a founder's beard down to the third button.
    face = caster([ms["Object_6"]])
    rnd = __import__("random").Random(1771)
    jit = [[rnd.uniform(-1, 1) for _ in range(4)] for _ in range(260)]

    def lock(k, t):
        j = jit[k]
        a = math.radians(-20 + 220 * (k + .5) / 46 + j[0] * 3)      # round the back of the head, ear to ear
        r = .165 + .030 * t + .012 * j[1] * t + .010 * math.sin(t * 6 + j[2] * 3)
        c = Vector((math.cos(a) * r * .92, .055 + math.sin(a) * r, 2.80 - (.44 + .07 * j[3]) * t))
        return c, Vector((-math.sin(a), math.cos(a), 0)) * (.017 * (1 - .55 * t))
    for o in hair("Hair", white, lock, 46):
        attach(o, arm, head)

    def jaw(x, row):
        """A point along the jaw, ear (-1) to ear (1), row 0 at its lower edge."""
        z = 2.632 + .125 * abs(x) ** 1.6 + .020 * row
        p = face(x * .125, z)
        y = -.125 * math.sqrt(max(0, 1 - (x * .93) ** 2)) + .035          # where cloth or neck is hit instead of him
        return Vector((x * .128, min(p.y, y) if p.y > -.24 else y, z))

    def whisker(k, t):
        j = jit[60 + k]
        row, x = k // 28, ((k % 28) + .5) / 28 * 2 - 1
        p = jaw(x, row)
        fall = (.40 + .05 * j[0]) * (1 - .62 * abs(x) ** 1.2) * (.82 + .06 * row)
        c = p + Vector((-x * .070 * t + .007 * math.sin(t * 7 + j[1] * 3), -.010 - .012 * row * (1 - t) - .055 * math.sin(t * 1.9) * (1 - .6 * abs(x)), -fall * t))
        return c, Vector((.0125 * (1 - .72 * t), 0, 0))
    for o in hair("Beard", white, whisker, 112, 9):
        attach(o, arm, head)

    def tash(k, t):
        s = 1 if k % 2 else -1
        j = jit[200 + k]
        i = k // 2
        p = face(s * .012, 2.708)
        return Vector((s * (.008 + .062 * t), p.y - .010 + .050 * t * t - .003 * (i % 3), p.z + .010 - .0045 * i - .050 * t ** 1.6 + .003 * j[0])), Vector((0, .002, .0070 * (1 - .6 * t)))
    for o in hair("Moustache", white, tash, 12, 6):
        attach(o, arm, head)
    # The coat: caped at the shoulder, skirts to the boot.
    col = sheet("Coat collar", lambda u, v: ((.155 + .07 * v) * math.sin((u - .5) * 5.2), .075 + (.14 + .06 * v) * math.cos((u - .5) * 5.2), 2.48 + .17 * v - .06 * abs(u - .5) * 2), 34, 6, grey)
    solid(col, .014)
    attach(col, arm, chest)

    def cape(u, v):
        a = (u - .5) * math.radians(318)
        r = 1 + .035 * v * math.sin(u * 44) + .02 * v * math.sin(u * 15)
        return ((.17 + .245 * min(1, v * 1.9) ** .7 + .03 * v) * r * math.sin(a), .035 + (.15 + .125 * min(1, v * 1.9) ** .7 + .05 * v) * r * math.cos(a), 2.485 - .075 * v - .44 * max(0, v - .22) * (1 - .10 * math.cos(a)))
    cp = sheet("Cape", cape, 84, 18, grey)
    solid(cp, .012)
    la, ra = bone(arm, "LeftArm"), bone(arm, "RightArm")
    for g in (chest, la, ra):
        cp.vertex_groups.new(name=g)
    for v in cp.data.vertices:
        d = max(0.0, min(1.0, (abs(v.co.x) - .20) / .20)) * .55 * max(0.0, min(1.0, (2.42 - v.co.z) / .2))
        cp.vertex_groups[chest].add([v.index], 1 - d, "REPLACE")
        cp.vertex_groups[la if v.co.x > 0 else ra].add([v.index], d, "REPLACE")
    bind(cp, arm)
    cp.matrix_parent_inverse = arm.matrix_world.inverted()
    suit_skirt(arm, "Greatcoat", grey, 330, 1.80, .42, (.302, .272), .23, .018)
    front = caster([ms["Object_10"], ms["Object_12"]])
    for k in range(7):
        p = front(-.075, 1.86 + k * .085)
        b = lathe("Button", [(0, 0), (.020, 0), (.020, .006), (.010, .012), (0, .013)], metal, 16)
        b.data.transform(Matrix.Translation(p + Vector((0, .003, 0))) @ Matrix.Rotation(math.radians(90), 4, "X"))
        attach(b, arm, chest if k > 2 else bone(arm, "Spine1"))
    export(name)


def eli_old(): bellwright("eli_old")


def gent(name, coat, trouser, hat, hat_rgb, hair_rgb, beard, skirt=True, chain=False):
    """A man of 1880 on the black-suited body: his own cloth, his own hat, his own whiskers."""
    reset()
    arm, ms = keep_rig(SK + "sandoval.glb")
    for n in ("Object_7", "Object_8", "Object_11", "Object_13"):
        bpy.data.objects.remove(ms[n])
    opaque()
    cut_world(ms["Object_6"], lambda c: c.z < (2.845 if hat != "none" else 9))
    head, chest = bone(arm, "Head"), bone(arm, "Spine2")
    cm, tm, hm = flat(name + "_coat", coat, .92), flat(name + "_trouser", trouser, .92), flat(name + "_hat", hat_rgb, .8)
    hr, linen, gold = flat(name + "_hair", hair_rgb, .72), flat("salt_linen", (.62, .59, .53), .85), flat("watch_gold", (.72, .50, .20), .32, 1.0)
    for n, m in (("Object_10", tm), ("Object_12", cm)):
        ms[n].data.materials.clear()
        ms[n].data.materials.append(m)
    tilt = Matrix.Translation((0, .015, 2.862 if hat == "shade" else 2.815)) @ Matrix.Rotation(math.radians(-5), 4, "X")
    P = {"bowler": [(.262, .030), (.258, .012), (.215, -.002), (.186, 0), (.183, .02), (.180, .085), (.160, .145), (.115, .185), (.06, .203), (0, .208)],
         "slouch": [(.330, -.02), (.322, -.010), (.255, .006), (.186, 0), (.182, .012), (.176, .08), (.170, .135), (.135, .160), (.07, .150), (0, .142)],
         "cap": [(.190, -.010), (.196, .02), (.232, .055), (.222, .085), (.12, .108), (0, .112)], "shade": [(.176, -.012), (.180, -.008), (.180, .022), (.176, .026)]}
    if hat != "none":
        o = [lathe("Hat", P[hat], hm, 52, .93)]
        solid(o[0], .008)
        if hat in ("cap", "shade"):
            o.append(sheet("Peak", lambda u, v: ((.182 + .115 * v * max(0, math.cos((u - .5) * 2.75)) ** .6) * math.sin((u - .5) * 2.3) * .92, -(.182 + .115 * v * max(0, math.cos((u - .5) * 2.75)) ** .6) * math.cos((u - .5) * 2.3), .004 - .035 * v), 26, 6, hm))
            solid(o[-1], .005)
        elif hat != "none":
            o.append(lathe("Hat band", [(.186, .006), (.189, .012), (.185, .045), (.182, .05)], flat("hat_band", tuple(k * .3 for k in hat_rgb), .7), 52, .93))
        for q in o:
            q.data.transform(tilt)
            attach(q, arm, head)
    face = caster([ms["Object_6"]])
    rnd = __import__("random").Random(sum(map(ord, name)))
    jit = [[rnd.uniform(-1, 1) for _ in range(4)] for _ in range(260)]

    more = [[rnd.uniform(-1, 1) for _ in range(4)] for _ in range(280)]

    def crop(k, t):
        """Hair cut at the collar, brushed back from the ears; over the crown too when he wears no hat."""
        j, i, row = jit[k], k % 34, k // 34
        a = math.radians(-22 + 224 * (i + .5) / 34 + j[0] * 3)
        r = (.156 - .035 * row) + .006 * math.sin(t * 3)
        top = 2.795 + .052 * row
        return Vector((math.cos(a) * r * .95, .050 + math.sin(a) * r, top - (.17 + .02 * j[3]) * t)), Vector((-math.sin(a), math.cos(a), 0)) * (.019 * (1 - .35 * t))
    for o in hair("Hair", hr, crop, 34 * (1 if hat != "none" else 2)):
        attach(o, arm, head)
    if hat in ("none", "shade"):
        cr = lathe("Crown hair", [(.158, 2.775), (.160, 2.80), (.146, 2.845), (.110, 2.878), (.055, 2.892), (0, 2.895)], hr, 40, .92)
        cr.data.transform(Matrix.Translation((0, .058, 0)))
        attach(cr, arm, head)

    def tash(k, t):
        """Bristles combed down and out from under the nose, in two layers, ragged along the bottom."""
        s, i, j = (1 if k % 2 else -1), (k // 2) % 12, jit[200 + k]
        q, over = i / 11, k // 24
        x = s * (.0025 + .044 * q + .013 * t * (q + .25))
        z = 2.717 - .010 * q * q - (.036 - .006 * over + .005 * j[0]) * t
        p = face(x, z)
        p.y = max(p.y, -.262)            # a stray hit in front of him once gave a man a foot of moustache
        return Vector((x, p.y - .004 - (.011 + .003 * over) * math.sin(math.pi * min(1, .18 + t * .72)), z)), Vector((.0056 * (1 - .6 * t), 0, 0))
    if beard in ("walrus", "full"):
        for o in hair("Moustache", hr, tash, 48, 6):
            attach(o, arm, head)

    def side(k, t):
        full = beard == "full"
        n = 26 if full else 13
        s, i, j = (1 if k % 2 else -1), k // 2, (more if full else jit)[60 + k]
        lo = 0.0 if full else .50
        row, x = i // n, lo + (.96 - lo) * (i % n) / (n - 1)
        if full:
            x = min(.96, max(0, x + .016 * j[1]))
        z = 2.632 + .125 * x ** 1.6 + (.013 * row + .007 * j[2] if full else .020 * row)
        p = face(s * x * .126, z)
        y = -.125 * math.sqrt(1 - (x * .93) ** 2) + .035
        fall = .11 if beard == "full" else .06
        skin = max(min(p.y, y), -.232 * math.sqrt(1 - (x * .97) ** 2) - .004)      # never further out than a jaw goes
        if full:                      # fine locks, no two alike, drawn in under the chin
            c = Vector((s * (x * .122 + .006 * t - .030 * x * t * t) + .006 * j[3] * t, skin - .006 - (.020 + .004 * j[1]) * math.sin(t * 2.3), z - (fall + .022 * j[0]) * t * (1.15 - .55 * x)))
            return c, Vector((.0066 * (1 - .8 * t), .0022 * j[2], 0))
        return Vector((s * (x * .122 + .008 * t), skin, z)) + Vector((0, -.010 - .016 * math.sin(t * 2.2), -fall * t * (1.1 - .4 * x) + .004 * j[0])), Vector((.0125 * (1 - .55 * t), 0, 0))
    if beard in ("full", "chops"):
        for o in hair("Beard", hr, side, 208 if beard == "full" else 78):
            attach(o, arm, head)
    if beard != "full":
        col = sheet("Collar", lambda u, v: ((.140 + .02 * v) * math.sin((u - .5) * 5.4), .068 + (.125 + .02 * v) * math.cos((u - .5) * 5.4), 2.49 + .10 * v), 30, 5, linen)
        solid(col, .008)
        attach(col, arm, chest)
    if skirt:
        suit_skirt(arm, "Coat skirts", cm, 290, 1.76, 1.06, (.296, .264), .10, shorten=.12)
    if chain:
        front = caster([ms["Object_10"], ms["Object_12"]])
        pts = [front(-.12 + .24 * t, 1.95 - .06 * math.sin(t * math.pi)) + Vector((0, -.012, 0)) for t in [i / 22 for i in range(23)]]
        for i, p in enumerate(pts):
            l = lathe("Link", [(.004, -.007), (.010, 0), (.004, .007)], gold, 8)
            l.data.transform(Matrix.Translation(p) @ Matrix.Rotation((i % 2) * 1.57, 4, "Y"))
            attach(l, arm, bone(arm, "Spine1"))
    export(name)


def tolland(): gent("tolland", (.060, .032, .022), (.045, .040, .036), "bowler", (.028, .020, .016), (.055, .035, .022), "walrus", True, True)
def eli(): gent("eli", (.028, .024, .022), (.045, .040, .036), "slouch", (.022, .018, .016), (.075, .050, .035), "none")
def eli_mid(): gent("eli_mid", (.028, .024, .022), (.045, .040, .036), "slouch", (.022, .018, .016), (.17, .15, .135), "full")
def clerk(): gent("clerk", (.17, .15, .12), (.10, .095, .09), "shade", (.05, .16, .09), (.20, .12, .06), "walrus", False, True)
def townsman(): gent("townsman", (.13, .16, .19), (.16, .13, .10), "bowler", (.12, .10, .085), (.30, .27, .23), "chops")
def barkeep(): gent("barkeep", (.15, .045, .04), (.075, .07, .068), "bowler", (.05, .04, .035), (.10, .055, .03), "walrus", False, True)
def farmer(): gent("farmer", (.19, .13, .08), (.10, .115, .14), "slouch", (.22, .17, .11), (.24, .15, .08), "full", False)


def outlaw():
    reset()
    arm, ms = keep_rig(SK + "gunnar_gunslinger.glb")
    for n in ("Object_43", "Object_44", "Object_11"):   # spectacles and the living face
        bpy.data.objects.remove(ms[n])
    cut_world(ms["Object_10"], lambda c: c.z < 2.58)
    attach(skull(.37, Vector((0, .055, 2.715)), top=2.915), arm, next(b.name for b in arm.data.bones if b.name.startswith("CC_Base_Head")))
    for n, k in (("Object_33", 900), ("Object_35", 1400), ("Object_7", 5200), ("Object_8", 5200), ("Object_9", 6000), ("Object_10", 3600)):
        decimate(ms[n], k)
    export("husk_outlaw")


def cloth(name, tone, hem=0.0, size=1024, seed=3):
    """Coarse homespun: woven threads, slubs and stains, darkening to mud toward v = 0 when hem > 0."""
    import numpy as np
    rng = np.random.default_rng(seed)
    y, x = np.mgrid[0:size, 0:size] / size

    def blotch(cells):
        g = rng.random((cells, cells))
        g = np.pad(g, (0, 1), mode="wrap")
        fx, fy = x * cells, y * cells
        ix, iy = fx.astype(int), fy.astype(int)
        tx, ty = fx - ix, fy - iy
        tx, ty = tx * tx * (3 - 2 * tx), ty * ty * (3 - 2 * ty)
        return (g[iy, ix] * (1 - tx) + g[iy, ix + 1] * tx) * (1 - ty) + (g[iy + 1, ix] * (1 - tx) + g[iy + 1, ix + 1] * tx) * ty
    warp, weft = np.sin(x * math.tau * 150), np.sin(y * math.tau * 150)
    weave = np.where(np.sin(x * math.tau * 75) * np.sin(y * math.tau * 75) > 0, warp, weft)
    slub = blotch(200) * .5 + blotch(64) * .5
    stain = blotch(5) * .5 + blotch(13) * .3 + blotch(37) * .2
    k = .72 + .10 * weave + .16 * (slub - .5) + .55 * (stain - .5)
    if hem:
        k *= 1 - hem * np.clip(1 - y * 2.2 + .5 * (blotch(9) - .5), 0, 1) ** 1.3
    col = np.clip(np.stack([k * tone[0], k * tone[1], k * tone[2], np.ones_like(k)], -1), 0, 1)
    hgt = weave * .5 + slub * 1.4 + blotch(18) * 5
    gx, gy = np.roll(hgt, -1, 1) - np.roll(hgt, 1, 1), np.roll(hgt, -1, 0) - np.roll(hgt, 1, 0)
    n = np.stack([-gx * .55, -gy * .55, np.ones_like(gx)], -1)
    n /= np.linalg.norm(n, axis=-1, keepdims=True)
    nrm = np.concatenate([n * .5 + .5, np.ones((size, size, 1))], -1)
    imgs = []
    for kind, data in (("albedo", col), ("normal", nrm)):
        im = bpy.data.images.new(name + "_" + kind, size, size)
        im.colorspace_settings.name = "sRGB" if kind == "albedo" else "Non-Color"
        im.pixels.foreach_set(data.astype("float32").ravel())
        im.pack()
        imgs.append(im)
    m = flat(name, (1, 1, 1), .93)
    nt = m.node_tree
    b = next(q for q in nt.nodes if q.type == "BSDF_PRINCIPLED")
    t, t2, nm = nt.nodes.new("ShaderNodeTexImage"), nt.nodes.new("ShaderNodeTexImage"), nt.nodes.new("ShaderNodeNormalMap")
    t.image, t2.image = imgs
    nt.links.new(t.outputs["Color"], b.inputs["Base Color"])
    nt.links.new(t2.outputs["Color"], nm.inputs["Color"])
    nt.links.new(nm.outputs["Normal"], b.inputs["Normal"])
    return m


def carry(o, src, arm):
    """Gives a new garment the skin weights of the body part it hangs from."""
    for g in src.vertex_groups:
        o.vertex_groups.new(name=g.name)
    activate(o)
    m = o.modifiers.new("t", "DATA_TRANSFER")
    m.object = src
    m.use_vert_data = True
    m.data_types_verts = {"VGROUP_WEIGHTS"}
    m.vert_mapping = "POLYINTERP_NEAREST"
    bpy.ops.object.modifier_apply(modifier=m.name)
    bind(o, arm)
    o.matrix_parent_inverse = arm.matrix_world.inverted()


def choir_robe():
    reset()
    arm, ms = keep_rig(SK + "sandoval.glb")
    for n in ("Object_7", "Object_8", "Object_11", "Object_13"):
        bpy.data.objects.remove(ms[n])
    cut_world(ms["Object_6"], lambda c: c.z < 2.60)
    wool = cloth("habit_wool", (.80, .76, .72))
    hemmed = cloth("habit_hem", (.80, .76, .72), .78, seed=5)
    trim = flat("stole_brass", (.40, .26, .11), .5, .6)
    void = flat("cowl_dark", (.003, .003, .003), 1.0)
    rope = flat("rope", (.20, .15, .09), .95)
    for n in ("Object_10",):
        ms[n].data.materials.clear()
        ms[n].data.materials.append(wool)
    # The habit itself: his jacket melted smooth, eased out, and its sleeves opened into bells.
    top = ms["Object_12"]
    w = top.matrix_world.copy()
    bm = bmesh.new()
    bm.from_mesh(top.data)
    bm.transform(w)
    bmesh.ops.remove_doubles(bm, verts=bm.verts, dist=.004)
    for _ in range(26):
        bmesh.ops.smooth_vert(bm, verts=bm.verts, factor=.5, use_axis_x=True, use_axis_y=True, use_axis_z=True)
    bm.normal_update()
    for v in bm.verts:
        v.co += v.normal * .035
        a = abs(v.co.x)
        if a > .45:
            k = min(1.0, (a - .45) / .85)
            cy, cz = .125, 2.385
            f = 1 + 1.15 * k ** 1.6
            dy, dz = (v.co.y - cy) * f, (v.co.z - cz) * f
            v.co.y, v.co.z = cy + dy, cz + dz * (1.0 if dz > 0 else 1 + .9 * k ** 2)
    bmesh.ops.bisect_plane(bm, geom=bm.verts[:] + bm.edges[:] + bm.faces[:], plane_co=(0, 0, 1.70), plane_no=(0, 0, -1), clear_outer=True)
    bm.transform(w.inverted())
    bm.to_mesh(top.data)
    bm.free()
    top.data.materials.clear()
    top.data.materials.append(wool)
    activate(top)
    m = top.modifiers.new("ss", "SUBSURF")
    m.levels = 1
    while top.modifiers[0] != m:
        bpy.ops.object.modifier_move_up(modifier=m.name)
    bpy.ops.object.modifier_apply(modifier=m.name)
    bpy.ops.object.mode_set(mode="EDIT")
    bpy.ops.mesh.select_all(action="SELECT")
    bpy.ops.uv.cube_project(cube_size=.55)
    bpy.ops.object.mode_set(mode="OBJECT")
    for p in top.data.polygons:
        p.use_smooth = True

    # Skirts to the ankle, gathered at the rope and heavy with folds.
    def skirt(u, v):
        a = u * math.tau
        fold = .5 * math.sin(a * 13 + .6 * math.sin(a * 3)) + .3 * math.sin(a * 21 + 2) + .2 * math.sin(a * 5)
        r = 1 + (.03 + .10 * v) * fold
        return ((.285 + .165 * v ** .8) * r * math.sin(a), .02 + (.262 + .158 * v ** .8) * r * math.cos(a), 1.80 - (1.60 + .035 * math.sin(a * 7) + .02 * math.sin(a * 17)) * v)
    coat = sheet("Habit skirts", skirt, 80, 14, hemmed)
    uv = coat.data.uv_layers.active.data
    for p in coat.data.polygons:
        for li in p.loop_indices:
            vi = coat.data.loops[li].vertex_index
            uv[li].uv = ((vi % 81) / 80 * 5, .995 - (vi // 81) / 14 * .99)
    solid(coat, .014)
    names = [bone(arm, n) for n in ("Hips", "LeftUpLeg", "RightUpLeg", "LeftLeg", "RightLeg")]
    for g in names:
        coat.vertex_groups.new(name=g)
    for v in coat.data.vertices:
        d = max(0.0, min(1.0, (1.66 - v.co.z) / .75)) * .72
        k = max(0.0, min(1.0, (.98 - v.co.z) / .5)) * .55
        l = max(0.0, min(1.0, .5 + v.co.x / .5))
        for g, q in zip(names, (1 - d, d * l * (1 - k), d * (1 - l) * (1 - k), d * l * k, d * (1 - l) * k)):
            coat.vertex_groups[g].add([v.index], q, "REPLACE")
    bind(coat, arm)
    coat.matrix_parent_inverse = arm.matrix_world.inverted()

    # Shoulder mantle, dagged at the edge.
    def mantle(u, v):
        a = u * math.tau
        s, c = math.sin(a), math.cos(a)
        r = 1 + .05 * v * math.sin(a * 17) + .03 * v * math.sin(a * 7 + 1)
        return ((.17 + .37 * v) * r * s, .05 + (.16 + .19 * v ** .7) * r * c, 2.625 - (.05 + .42 * c * c) * v ** 1.25 - .03 * v ** 6 * abs(math.sin(a * 12)))
    cape = sheet("Mantle", mantle, 64, 8, wool)
    solid(cape, .016)
    carry(cape, top, arm)

    # A deep cowl: arches hinged at the collar, swept from the brow back to the shoulders.
    def cowl(u, v):
        t = math.radians(114 - 122 * v)
        a = math.pi * u
        r = .585 - .30 * v ** 1.5 + .03 * math.sin(math.pi * v)
        r *= 1 + .02 * math.sin(v * 21 + 3 * math.sin(a))
        cx, sx = math.cos(a), max(0.0, math.sin(a)) ** .72
        x = .232 * math.copysign(abs(cx) ** .62, cx) * (1 + .05 * math.sin(v * 9))
        return (x, .055 + r * sx * math.cos(t) * .92, 2.50 + r * sx * math.sin(t))
    hood = sheet("Cowl", cowl, 32, 22, wool)
    solid(hood, .022)
    head = bone(arm, "Head")
    attach(hood, arm, head)
    dark = lathe("Cowl dark", [(.001, -.24), (.09, -.21), (.135, -.10), (.145, .02), (.125, .13), (.07, .20), (.001, .22)], void, 24)
    dark.data.transform(Matrix.Translation((0, .06, 2.77)))
    attach(dark, arm, head)

    # Rope girdle with two knotted ends.
    girdle = lathe("Girdle", [(1.02, -.022), (1.075, -.018), (1.09, 0), (1.075, .018), (1.02, .022)], rope, 64)
    girdle.data.transform(Matrix.Translation((0, .02, 1.79)) @ Matrix.Diagonal((.282, .258, 1, 1)))
    attach(girdle, arm, names[0])
    for x, l in ((.07, .62), (.115, .48)):
        end = lathe("Rope end", [(0, 0), (.017, 0), (.015, -l * .5), (.017, -l + .06), (.030, -l + .04), (.030, -l), (.012, -l - .05), (0, -l - .05)], rope, 10)
        end.data.transform(Matrix.Translation((x, -.285, 1.79)) @ Matrix.Rotation(-.10, 4, "X"))
        attach(end, arm, names[0])

    # The leaders' stole: two brass-edged bands down the breast (hidden on the flock).
    bands = []
    for s_ in (-1, 1):
        for wd, mt, off in ((.062, trim, 0.0), (.050, void, .006)):
            q = sheet("Stole", lambda u, v, s=s_, wd=wd, off=off: (s * (.145 - .02 * v) + (u - .5) * 2 * wd, (-.325 - .03 * min(1, v * 2.4) - .085 * max(0, v - .42)) - off, 2.26 - 1.25 * v), 4, 36, mt)
            solid(q, .008)
            bands.append(q)
    activate(bands[0], *bands)
    bpy.ops.object.join()
    st = bpy.context.view_layer.objects.active
    st.name = "Stole"
    carry(st, top, arm)
    for v in st.data.vertices:      # below the belt it follows the hips, not the jacket hem
        if v.co.z < 1.75:
            for g in v.groups:
                g.weight = 0
            st.vertex_groups[names[0]].add([v.index], 1.0, "REPLACE")
    export("choir")


def wren(): mara("wren")


def mara(who="mara"):
    """Mara in 1891 working dress: high-collared shirtwaist, buttoned vest, long skirt, belt and shawl.
    `wren`: the same cut in a gunsmith's cloth: sleeves rolled, leather apron, hair tied up in a kerchief."""
    W = who == "wren"
    reset()
    arm, ms = keep_rig(SK + "mara/scene.gltf")
    body = ms["Object_6"]
    linen = cloth(who + "_linen", (.50, .56, .60) if W else (.86, .80, .68), seed=11)
    check = cloth(who + "_skirt", (.17, .17, .19) if W else (.30, .20, .16), .45, seed=12)
    vest = cloth(who + "_vest", (.24, .19, .13) if W else (.33, .13, .09), seed=13)
    knit = cloth("mara_shawl", (.24, .30, .29), seed=14)
    hide = flat("mara_leather", (.10, .045, .02), .6)
    brass = flat("mara_brass", (.42, .27, .11), .4, .9)
    ms["Object_7"].data.materials.clear()
    ms["Object_7"].data.materials.append(vest)
    cut_world(ms["Object_7"], lambda c: c.z > 107.5)

    def shell(name, keep, puff, mat, smooth):
        """A garment grown off the skin: the same vertices and weights, pushed out and relaxed."""
        o = body.copy()
        o.data = body.data.copy()
        o.name = name
        bpy.context.collection.objects.link(o)
        w = o.matrix_world.copy()
        bm = bmesh.new()
        bm.from_mesh(o.data)
        bm.transform(w)
        bmesh.ops.delete(bm, geom=[f for f in bm.faces if not keep(f.calc_center_median())], context="FACES")
        bmesh.ops.remove_doubles(bm, verts=bm.verts, dist=.05)
        for _ in range(smooth):
            bmesh.ops.smooth_vert(bm, verts=[v for v in bm.verts if not v.is_boundary], factor=.5, use_axis_x=True, use_axis_y=True, use_axis_z=True)
        bm.normal_update()
        for v in bm.verts:
            v.co += v.normal * puff(v.co)
        bm.transform(w.inverted())
        bm.to_mesh(o.data)
        bm.free()
        o.data.materials.clear()
        o.data.materials.append(mat)
        for p in o.data.polygons:
            p.material_index = 0
            p.use_smooth = True
        activate(o)
        bpy.ops.object.mode_set(mode="EDIT")
        bpy.ops.mesh.select_all(action="SELECT")
        bpy.ops.uv.cube_project(cube_size=26)
        bpy.ops.object.mode_set(mode="OBJECT")
        return o

    def sleeve(c):
        a = abs(c.x)
        wave = .35 * math.sin(a * .55 + c.z * .2)
        cuff = max(0.0, 1 - abs(a - 67) / 4)
        return 1.0 + 1.5 * math.exp(-((a - 26) / 9) ** 2) + 1.7 * math.exp(-((a - 58) / 8) ** 2) * (1 - cuff) + wave
    arms = shell("Sleeves", lambda c: 13 < abs(c.x) < (47 if W else 68.5) and c.z < 153 and (c.z > 112 or abs(c.x) > 30), sleeve, linen, 3)
    shell("Shirtwaist", lambda c: abs(c.x) <= 16.5 and 104 < c.z < 151, lambda c: .22, linen, 2)
    collar = sheet("Collar", lambda u, v: ((5.6 + .5 * v) * math.sin(u * math.tau), 5.0 - 1.9 * v + (5.9 + .3 * v) * math.cos(u * math.tau), 147.0 + 5.6 * v), 40, 5, linen)
    solid(collar, .35)
    carry(collar, body, arm)

    def skirt(u, v):
        a = u * math.tau
        r = 1 + (.012 + .085 * v) * (.6 * math.sin(a * 15 + .7 * math.sin(a * 4)) + .4 * math.sin(a * 9 + 1))
        back = 1 + .22 * v * max(0.0, math.cos(a))
        return ((14.6 + 20 * v ** .75) * r * math.sin(a), 1.2 + (11.6 + 20 * v ** .75) * r * back * math.cos(a), 111 - (105 + 1.2 * math.sin(a * 8)) * v)
    sk = sheet("Skirt", skirt, 128, 30, check)
    uv = sk.data.uv_layers.active.data
    for p in sk.data.polygons:
        for li in p.loop_indices:
            vi = sk.data.loops[li].vertex_index
            uv[li].uv = ((vi % 129) / 128 * 4, .995 - (vi // 129) / 30 * .99)
    solid(sk, .8)
    names = [bone(arm, n) for n in ("Hips", "LeftUpLeg", "RightUpLeg", "LeftLeg", "RightLeg")]
    for g in names:
        sk.vertex_groups.new(name=g)
    for v in sk.data.vertices:
        d = max(0.0, min(1.0, (102 - v.co.z) / 45)) * .7
        k = max(0.0, min(1.0, (62 - v.co.z) / 30)) * .5
        l = max(0.0, min(1.0, .5 + v.co.x / 32))
        for g, q in zip(names, (1 - d, d * l * (1 - k), d * (1 - l) * (1 - k), d * l * k, d * (1 - l) * k)):
            sk.vertex_groups[g].add([v.index], q, "REPLACE")
    bind(sk, arm)
    sk.matrix_parent_inverse = arm.matrix_world.inverted()
    belt = lathe("Belt", [(.97, -2.4), (1.05, -2.3), (1.065, 0), (1.05, 2.3), (.97, 2.4)], hide, 64)
    belt.data.transform(Matrix.Translation((0, 1.2, 110)) @ Matrix.Diagonal((14.9, 12.0, 1, 1)))
    attach(belt, arm, names[0])
    buckle = lathe("Buckle", [(1.5, -.3), (2.5, -.3), (2.6, 0), (2.5, .3), (1.5, .3)], brass, 4)
    buckle.data.transform(Matrix.Translation((0, -11.9, 110)) @ Matrix.Rotation(math.pi / 2, 4, "X") @ Matrix.Rotation(math.pi / 4, 4, "Z"))
    attach(buckle, arm, names[0])

    cut_world(body, lambda c: c.z > 103 or abs(c.x) > 26)   # nothing of the scan's own legs may poke through
    if W:
        work_dress(arm, ms, body, names, brass)
        export("wren")
        return
    # A shawl over the shoulders, points crossed on the breast.
    def shawl(u, v):
        a = (u - .5) * math.radians(330)
        s, c = math.sin(a), math.cos(a)
        r = 1 + .05 * v * math.sin(u * 60) + .025 * math.sin(u * 23 + 5 * v)
        front = max(0.0, -c)
        return ((8.0 + 15.5 * v ** .85) * r * s, 3.2 + (7.6 + 8.2 * v ** .8) * r * c, 149.5 - (3 + 17 * c * c + 10 * front * front) * v ** 1.2)
    sh = sheet("Shawl", shawl, 96, 16, knit)
    solid(sh, .7)
    carry(sh, body, arm)
    # Her hair goes from salon copper to sun-dulled brown.
    for q in ms["Object_8"].data.materials:
        q.name = "mara_hair"
    for o in ms.values():
        if min((o.matrix_world @ v.co).z for v in o.data.vertices) < 6 and max((o.matrix_world @ v.co).z for v in o.data.vertices) < 60:
            o.data.materials.clear()
            o.data.materials.append(hide)      # boots of the same dark leather as the belt
    export("mara")


def work_dress(arm, ms, body, names, brass):
    """Wren: a bib apron of scorched leather, rolled cuffs, hair up under a red kerchief, goggles pushed back."""
    apron = cloth("wren_apron", (.23, .115, .055), .25, seed=21)
    red = cloth("wren_kerchief", (.42, .07, .05), seed=22)
    dark = flat("wren_hair", (.045, .022, .012), .62)
    strap = flat("wren_strap", (.07, .035, .018), .6)
    glass = flat("goggle_glass", (.03, .05, .05), .08)
    # Skirt of the apron, lying on the skirt's own front; then the bib above the belt.
    def lap(u, v):
        a = math.pi + (u - .5) * 2.0
        r = 1 + .012 * math.sin(u * 19 + 3 * v)
        return ((15.8 + 20.4 * v ** .75) * r * math.sin(a), 1.0 + (13.0 + 20.4 * v ** .75) * r * math.cos(a), 113 - 74 * v - 3 * abs(u - .5) * v)
    ap = sheet("Apron", lap, 40, 26, apron)
    solid(ap, .5)
    for g in names:
        ap.vertex_groups.new(name=g)
    for v in ap.data.vertices:
        d = max(0.0, min(1.0, (102 - v.co.z) / 45)) * .7
        k = max(0.0, min(1.0, (62 - v.co.z) / 30)) * .5
        l = max(0.0, min(1.0, .5 + v.co.x / 32))
        for g, q in zip(names, (1 - d, d * l * (1 - k), d * (1 - l) * (1 - k), d * l * k, d * (1 - l) * k)):
            ap.vertex_groups[g].add([v.index], q, "REPLACE")
    bind(ap, arm)
    ap.matrix_parent_inverse = arm.matrix_world.inverted()
    cast = caster([ms["Object_7"], body], -60, -9)
    def bib(u, v):
        x = (u - .5) * (21 - 5 * v)
        z = 112 + 25 * v
        ys = [cast(x + dx, z + dz).y for dx, dz in ((0, 0), (3, 0), (-3, 0), (0, 3), (0, -3)) if cast(x + dx, z + dz) is not None]
        return (x, min(ys + [-9]) - 1.1, z)
    b = sheet("Bib", bib, 18, 16, apron)
    solid(b, .5)
    carry(b, body, arm)
    for s in (-1, 1):
        path = [Vector((s * 7.6, bib(.5 + s * .46, 1)[1] - .2, 136)), Vector((s * 8.4, -8.6, 143)), Vector((s * 8.4, -3.5, 149.5)), Vector((s * 7.6, 2.5, 150.5)), Vector((s * 6, 8.6, 145)), Vector((s * 3, 11.4, 134))]
        def band(u, v, P=path):
            t = v * (len(P) - 1); i = min(int(t), len(P) - 2)
            c = P[i].lerp(P[i + 1], t - i)
            return (c.x + (u - .5) * 2.6, c.y - .2, c.z)
        st = sheet("Apron strap", band, 2, 25, strap)
        solid(st, .4)
        carry(st, body, arm)
        cuff = lathe("Cuff", [(4.1, -2.3), (5.2, -2.1), (5.5, -.8), (5.0, 0), (5.6, .9), (5.3, 2.2), (4.2, 2.4)], ms_linen(), 28)
        arms = [body.matrix_world @ v.co for v in body.data.vertices]
        ring = [p for p in arms if abs(p.x - s * 46.5) < 1.6]
        m = sum(ring, Vector()) / len(ring)
        cuff.data.transform(Matrix.Translation(m) @ Matrix.Rotation(math.pi / 2, 4, "Y"))
        carry(cuff, body, arm)
    # Hair: only what lies above the ears stays, under the kerchief; the rest is a knot at the nape.
    head = bone(arm, "Head")
    hair_o = ms["Object_8"]
    pts = [hair_o.matrix_world @ v.co for v in hair_o.data.vertices]
    top = max(p.z for p in pts)
    skin = [body.matrix_world @ v.co for v in body.data.vertices]
    skull_pts = [p for p in skin if p.z > top - 16 and abs(p.x) < 14]
    lo, hi = Vector((min(p.x for p in skull_pts), min(p.y for p in skull_pts), 0)), Vector((max(p.x for p in skull_pts), max(p.y for p in skull_pts), max(p.z for p in skull_pts)))
    print("HEAD", top, lo, hi)
    bpy.data.objects.remove(hair_o)
    cx, cy, cz = 0, (lo.y + hi.y) / 2, hi.z - 9.2
    rx, ry, rz = (hi.x - lo.x) / 2, (hi.y - lo.y) / 2, 9.2

    def cap(grow, edge_front, edge_back, lump, seed):
        def f(u, v):
            a = u * math.tau
            front = .5 - .5 * math.cos(a)          # 1 at the face (-Y), 0 at the back
            low = edge_back + (edge_front - edge_back) * front ** .8
            e = math.pi / 2 - v * (math.pi / 2 - low)
            w = grow + lump * (math.sin(a * 5 + seed + v * 3) * .5 + .5) * v
            return (cx + (rx + w) * math.sin(a) * math.cos(e), cy + (ry + w) * math.cos(a) * math.cos(e), cz + (rz + w) * math.sin(e))
        return f
    for name, g, ef, eb, lump, mat in (("Kerchief", .75, .42, -.30, .45, red),):
        o = sheet(name, cap(g, ef, eb, lump, 2), 56, 18, mat)
        solid(o, .25)
        attach(o, arm, head)
    back = cy + ry
    knot = lathe("Hair", [(0, -4.4), (2.6, -3.6), (4.1, -1.4), (4.3, .6), (3.2, 2.8), (0, 3.8)], dark, 24)
    knot.data.transform(Matrix.Translation((0, back + 1.6, cz - 3.4)) @ Matrix.Diagonal((.86, .8, .86, 1)))
    attach(knot, arm, head)
    for s in (-1, 1):       # the kerchief's tied ends
        tail = sheet("Kerchief", lambda u, v, s=s: (s * (1 + 3.5 * v) + (u - .5) * (1.4 + 2.6 * v), back + .9 + 2.4 * v - 1.5 * v * v, cz + 1.0 - 6.5 * v + .5 * math.sin(v * 6)), 6, 12, red)
        solid(tail, .2)
        attach(tail, arm, head)
    gz, gy = cz + rz * .72, cy - ry * .78
    for s in (-1, 1):
        g = lathe("Goggles", [(2.2, -.9), (2.6, -.8), (2.6, .7), (2.3, 1.1), (1.9, 1.1), (1.9, .8)], brass, 28)
        p = lathe("Goggle glass", [(0, .85), (1.95, .8)], glass, 28)
        for o in (g, p):
            o.data.transform(Matrix.Translation((s * 2.9, gy - .9, gz)) @ Matrix.Rotation(math.radians(48), 4, "X") @ Matrix.Rotation(s * .28, 4, "Y"))
            attach(o, arm, head)
    ringy = lambda u, v: (cx + (rx + 1.05) * math.sin(u * math.tau) * .985, cy + (ry + 1.05) * math.cos(u * math.tau), cz + rz * (.42 - .28 * math.cos(u * math.tau)) + (v - .5) * 1.5)
    b2 = sheet("Goggle strap", ringy, 56, 2, strap)
    solid(b2, .25)
    attach(b2, arm, head)


def ms_linen():
    return next(m for m in bpy.data.materials if m.name == "wren_linen")


def regalia():
    """What the Hollow Choir wear in their hoods; each origin is the centre of the face, front to -Y."""
    reset()
    bell = flat("bell_metal", (.42, .27, .12), .38, .9)
    dark = flat("blackened_brass", (.10, .075, .045), .5, .85)
    bone_white = flat("bone", (.30, .255, .185), .6)
    wax = flat("tallow", (.80, .72, .55), .45)
    void = flat("eye_dark", (.002, .002, .002), 1.0)

    def face(name, mat, long=1.0, mouth=True):
        """A beaten metal mask: brow, nose, cheeks and a sung-open mouth, with slit eyes cut through."""
        nu, nv = 34, 44

        def f(u, v):
            a, t = (u - .5) * 2.5, (v - .5) * 2
            w = .088 * math.sqrt(max(.02, 1 - (abs(t) ** 2.6) * .72)) * (1 - .16 * max(0, -t))
            x, z = w * math.sin(a) / math.sin(1.25), t * .135 * long
            y = -.100 * math.cos(a * .92) * (1 - .22 * t * t)
            nx, nz = x / .088, z / .135
            y -= .026 * math.exp(-(nx / .15) ** 2) * math.exp(-((nz + .02) / .22) ** 2) * (1 + .6 * max(0, -nz))
            y -= .010 * math.exp(-((nz - .27) / .07) ** 2) * math.exp(-(nx / .75) ** 4)
            y -= .009 * (math.exp(-((nx - .5) / .22) ** 2 - ((nz + .12) / .16) ** 2) + math.exp(-((nx + .5) / .22) ** 2 - ((nz + .12) / .16) ** 2))
            y += .012 * (math.exp(-((nx - .38) / .2) ** 2 - ((nz - .13) / .1) ** 2) + math.exp(-((nx + .38) / .2) ** 2 - ((nz - .13) / .1) ** 2))
            y += .0005 * math.sin(x * 310 + z * 90) * math.sin(z * 270)   # hammer marks
            return (x, y, z)
        o = sheet(name, f, nu, nv, mat)

        def hole(c):
            nx, nz = c.x / .088, c.z / (.135 * long)
            if ((abs(nx) - .38) / .20) ** 2 + ((nz - .13 - .05 * abs(nx)) / .055) ** 2 < 1:
                return True
            return mouth and (nx / .20) ** 2 + ((nz + .50) / .13) ** 2 < 1
        cut(o, lambda c: not hole(c))
        solid(o, .005)
        back = sheet(name + " dark", lambda u, v: tuple(k * .9 for k in f(u, v)), 20, 24, void)
        return [o, back]

    def rod(name, a, b, r, mat, seg=10):
        a, b = Vector(a), Vector(b)
        o = lathe(name, [(0, 0), (r, 0), (r * .92, (b - a).length), (0, (b - a).length)], mat, seg)
        o.data.transform(Matrix.Translation(a) @ (b - a).to_track_quat("Z", "Y").to_matrix().to_4x4())
        return o

    def rivets(mat, n=9):
        out = []
        for i in range(n):
            a = (i / (n - 1) - .5) * 2.2
            o = lathe("Rivet", [(0, .004), (.003, .003), (.0045, 0), (0, -.001)], mat, 8)
            o.data.transform(Matrix.Translation((.080 * math.sin(a) / math.sin(1.25), -.098 * math.cos(a * .92) * .93, .100)) @ Matrix.Rotation(math.pi / 2, 4, "X"))
            out.append(o)
        return out

    def group(name, parts):
        e = bpy.data.objects.new(name, None)
        bpy.context.collection.objects.link(e)
        activate(parts[0], *parts)
        bpy.ops.object.join()
        o = bpy.context.view_layer.objects.active
        o.name = name + "_mesh"
        o.parent = e

    group("mask_choir", face("Mask", bone_white) + rivets(dark))
    # Crowns are worn over the cowl, so each is its own piece.
    # Deacon: bell-metal face under a tall split mitre with a ring of clappers.
    group("mask_deacon", face("Mask", bell) + rivets(dark))
    d = []
    for side in (-1, 1):
        m = sheet("Mitre", lambda u, v, s=side: ((.112 - .02 * v) * math.sin((u - .5) * 3.0) * (1 - .72 * v ** 3), s * ((.112 - .03 * v) * math.cos((u - .5) * 3.0) * (1 - .3 * v)) + .015, .115 + .30 * v), 28, 20, dark)
        solid(m, .005)
        d.append(m)
    d.append(lathe("Mitre band", [(.116, .105), (.121, .108), (.121, .135), (.116, .138)], bell, 40))
    for i in range(7):
        a = math.pi * (1.0 + (i + .5) / 7)
        x, y = .125 * math.cos(a), .125 * math.sin(a) + .01
        d.append(rod("Link", (x, y, .12), (x, y, .092), .0015, bell, 6))
        d.append(lathe("Bell", [(0, .022), (.005, .021), (.008, .010), (.012, 0), (0, .001)], bell, 14))
        d[-1].data.transform(Matrix.Translation((x, y, .070)))
    group("crown_deacon", d)
    # Cantor: a crown of tuning forks standing round the hood, the tallest at the brow.
    group("mask_cantor", face("Mask", bone_white, 1.06))
    c = []
    c.append(lathe("Circlet", [(.112, .100), (.118, .102), (.118, .126), (.112, .128)], bell, 40))
    for i in range(9):
        a = math.pi * (1.0 + i / 8.0)
        x, y, k = .115 * math.cos(a), .115 * math.sin(a) + .01, 1 - abs(i - 4) / 4
        out, h = Vector((x, y - .01, 0)).normalized(), .13 + .16 * k
        base, side = Vector((x, y, .12)), Vector((-out.y, out.x, 0))
        lean = out * .035 + Vector((0, 0, 1))
        c.append(rod("Stem", base, base + lean * .05, .0045, bell))
        for s in (-1, 1):
            c.append(rod("Tine", base + lean * .05 + side * s * .001, base + lean * .068 + side * s * .012, .004, bell))
            c.append(rod("Tine", base + lean * .066 + side * s * .012, base + lean * h + side * s * .012, .0038, bell))
    group("crown_cantor", c)
    # Precentor: a black weeping mask under a wheel of tallow candles.
    p = face("Mask", dark, 1.1)
    for s in (-1, 1):
        for k in range(3):
            x = s * (.030 + .010 * k)
            p.append(rod("Tear", (x, -.104 + .004 * k, .006), (x * 1.05, -.099 + .006 * k, -.045 - .03 * ((k + 1) % 3)), .0018, bell, 6))
    group("mask_precentor", p)
    p = []
    p.append(lathe("Wheel", [(.150, .150), (.160, .150), (.163, .158), (.160, .166), (.150, .166)], dark, 48))
    p.append(lathe("Cap", [(0, .19), (.05, .182), (.095, .15), (.112, .105)], dark, 36))
    for i in range(8):
        a = math.tau * i / 8 + .2
        x, y = math.cos(a), math.sin(a)
        h = .05 + .035 * ((i * 5) % 8) / 8
        p.append(rod("Spoke", (x * .08, y * .08, .162), (x * .155, y * .155, .158), .004, dark))
        q = lathe("Candle", [(0, 0), (.014, 0), (.0125, .012), (.0115, h * .7), (.013, h * .8), (.010, h), (0, h - .003)], wax, 14)
        q.data.transform(Matrix.Translation((x * .157, y * .157, .164)))
        p.append(q)
        p.append(rod("Wick", (x * .157, y * .157, .164 + h - .004), (x * .157, y * .157, .172 + h), .001, void, 5))
        drip = rod("Drip", (x * .166, y * .166, .160), (x * .167, y * .167, .160 - .03 * (1 + i % 3)), .004, wax, 7)
        p.append(drip)
    group("crown_precentor", p)
    export("regalia")


for w in WHICH:
    globals()[w]()
