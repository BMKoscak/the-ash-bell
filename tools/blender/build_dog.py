"""Deputy, the town dog. Run: blender -b --factory-startup --disable-autoexec -P tools/blender/build_dog.py -- <source.glb> <workspace> [preview dir]
Source: "Dog" by LastDies (sketchfab.com/3d-models/dog-3207e243f9bb42ffa33ee8a2c67eaeb4), CC BY 4.0.
Its 330-bone film rig is folded into 36 bones, and every gait, sit, bark and wag below is written here."""
import bpy, sys, math, os
from mathutils import Vector, Matrix, Quaternion

A = sys.argv[sys.argv.index("--") + 1:]
SRC, WS = A[0], A[1]
SCALE = 25.5
FPS = 30

bpy.ops.wm.read_factory_settings(use_empty=True)
bpy.context.scene.render.fps = FPS
bpy.ops.import_scene.gltf(filepath=SRC)
old = next(o for o in bpy.data.objects if o.type == "ARMATURE")
src = next(o for o in bpy.data.objects if o.type == "MESH" and "Icos" not in o.name)

# Rest space of the source is y up, z ahead. Ours: z up, -y ahead (which Godot reads as +z ahead).
ROT = Matrix(((1, 0, 0), (0, 0, -1), (0, 1, 0)))
M = old.matrix_world.copy()
conv = lambda v: ROT @ (M @ Vector(v)) * SCALE
P = {}
for b in old.data.bones:
    if b.name.startswith("DEF-"):
        P["_".join(b.name[4:].split("_")[:-1])] = conv(b.head_local)
        P["_".join(b.name[4:].split("_")[:-1]) + ":t"] = conv(b.tail_local)

J = {}          # joint: (head, tail, parent)
def joint(n, head, tail, parent): J[n] = (head.copy(), tail.copy(), parent)
base = P["spine.004"]
joint("hips", base, P["spine.005"], None)
joint("spine1", P["spine.005"], P["spine.006"], "hips")
joint("spine2", P["spine.006"], P["spine.007"], "spine1")
joint("spine3", P["spine.007"], P["spine.008"], "spine2")
joint("chest", P["spine.008"], P["spine.009"], "spine3")
joint("neck1", P["spine.009"], P["spine.010"], "chest")
joint("neck2", P["spine.010"], P["spine.011"], "neck1")
joint("head", P["spine.011"], P["nose.002"], "neck2")
joint("jaw", P["jaw"].lerp(P["jaw.L.001"], 0.6), P["chin.001"], "head")
J["jaw"][0].x = 0
joint("tongue", P["tongue.002"], P["tongue"], "jaw")
for s in "LR":
    joint("ear1." + s, P["ear.%s.001" % s].lerp(P["ear.%s" % s], .35), P["ear.%s.003" % s].lerp(P["ear.%s" % s], .4), "head")
tl = [base.lerp(P["spine.003"], .45), P["spine.003"], P["spine.002"], P["spine.001"], P["spine"]]
tl.append(tl[4] + (tl[4] - tl[3]))
tl = [tl[0]] + tl[2:]
for i in range(4): joint("tail%d" % (i + 1), tl[i], tl[i + 1], "tail%d" % i if i else "hips")
for s in "LR":
    joint("thigh." + s, P["thigh." + s], P["shin." + s], "hips")
    joint("shin." + s, P["shin." + s], P["foot." + s], "thigh." + s)
    joint("hock." + s, P["foot." + s], P["toe." + s], "shin." + s)
    joint("paw." + s, P["toe." + s], P["toe." + s] + Vector((0, -.05, -.01)), "hock." + s)
    joint("scapula." + s, P["shoulder." + s], P["front_thigh." + s], "chest")
    joint("arm." + s, P["front_thigh." + s], P["front_shin." + s], "scapula." + s)
    joint("fore." + s, P["front_shin." + s], P["front_foot." + s], "arm." + s)
    joint("wrist." + s, P["front_foot." + s], P["front_toe." + s], "fore." + s)
    joint("hand." + s, P["front_toe." + s], P["front_toe." + s] + Vector((0, -.05, -.01)), "wrist." + s)
for n, (h, t, p) in J.items(): print("J %-10s %s %s %s" % (n, tuple(round(x, 3) for x in h), tuple(round(x, 3) for x in t), p))

def target(name):
    n = "_".join(name[4:].split("_")[:-1]); s = n[-1] if n.endswith((".L", ".R")) else (".L" in n and "L" or ".R" in n and "R" or "")
    if n.startswith("spine"):
        return {"spine": "tail4", "spine.001": "tail3", "spine.002": "tail2", "spine.003": "tail1", "spine.004": "hips", "spine.005": "spine1", "spine.006": "spine2",
                "spine.007": "spine3", "spine.008": "chest", "spine.009": "neck1", "spine.010": "neck2", "spine.011": "head"}[n]
    if n.startswith("pelvis"): return "hips"
    if n.startswith("breast"): return "chest"
    if n.startswith("front_thigh"): return "arm." + s
    if n.startswith("front_shin"): return "fore." + s
    if n.startswith("front_foot"): return "wrist." + s
    if n.startswith(("front_toe", "f_")): return "hand." + s
    if n.startswith("shoulder"): return "scapula." + s
    if n.startswith("thigh"): return "thigh." + s
    if n.startswith("shin"): return "shin." + s
    if n.startswith("foot"): return "hock." + s
    if n.startswith(("toe", "r_")): return "paw." + s
    if n.startswith("ear"): return "ear1." + s
    if n.startswith("tongue"): return "tongue"
    if n.startswith(("jaw", "chin", "lip.B")) and not n.startswith("jaw.L") and not n.startswith("jaw.R"): return "jaw"
    if n.startswith("cheek.B"): return "jaw*"     # the corner of the mouth, half with the jaw
    return "head"

# ---- mesh with folded weights
me = src.data.copy()
W = src.matrix_world.copy()
names = {g.index: g.name for g in src.vertex_groups}
weights = []
for v in src.data.vertices:
    d = {}
    for g in v.groups:
        nm = names[g.group]
        if g.weight <= 0 or not nm.startswith("DEF-"): continue
        t = target(nm)
        if t == "jaw*":
            d["jaw"] = d.get("jaw", 0) + g.weight * .5; d["head"] = d.get("head", 0) + g.weight * .5
        else: d[t] = d.get(t, 0) + g.weight
    top = sorted(d.items(), key=lambda k: -k[1])[:4]; tot = sum(w for _, w in top) or 1
    weights.append([(k, w / tot) for k, w in top])
for v in me.vertices: v.co = conv(v.co)
# The seams of the texture cut the skin into separate vertices: weld them, then let the joints of the
# limbs share their pull with the skin around them, or the thigh lifts off the rump when it swings.
import bmesh
from mathutils import kdtree
kd = kdtree.KDTree(len(me.vertices)); [kd.insert(v.co, v.index) for v in me.vertices]; kd.balance()
bm = bmesh.new(); bm.from_mesh(me); bmesh.ops.remove_doubles(bm, verts=bm.verts, dist=.0002); bm.verts.ensure_lookup_table()
weights = [dict(weights[kd.find(v.co)[1]]) for v in bm.verts]
FACE = {"head", "jaw", "tongue", "ear1.L", "ear1.R"}
near = [[e.other_vert(v).index for e in v.link_edges] for v in bm.verts]
for step in range(14):
    new = []
    for i, d in enumerate(weights):
        if FACE & set(d) or bm.verts[i].co.z < (.16 if step < 5 else .27): new.append(d); continue
        o = {k: w * .5 for k, w in d.items()}
        for j in near[i]:
            for k, w in weights[j].items(): o[k] = o.get(k, 0) + w * .5 / len(near[i])
        new.append(o)
    weights = new
bm.to_mesh(me); bm.free()
weights = [sorted(d.items(), key=lambda k: -k[1])[:4] for d in weights]
weights = [[(k, w / sum(x for _, x in d)) for k, w in d] for d in weights]
low = min(v.co.z for v in me.vertices); print("LOW", low)
me.transform(Matrix.Translation((0, 0, -low)))
for n in J: J[n][0].z -= low; J[n][1].z -= low
me.shape_keys and None
arm_d = bpy.data.armatures.new("DogRig"); arm = bpy.data.objects.new("DogRig", arm_d)
sc = bpy.data.scenes.new("dog"); bpy.context.window.scene = sc; sc.render.fps = FPS
sc.collection.objects.link(arm); bpy.context.view_layer.objects.active = arm; arm.select_set(True)
bpy.ops.object.mode_set(mode="EDIT")
for n, (h, t, p) in J.items():
    b = arm_d.edit_bones.new(n); b.head = h; b.tail = t; b.roll = 0
    if p: b.parent = arm_d.edit_bones[p]
bpy.ops.object.mode_set(mode="OBJECT")
dog = bpy.data.objects.new("DogMesh", me); sc.collection.objects.link(dog); dog.parent = arm
dog.vertex_groups.clear()
vg = {n: dog.vertex_groups.new(name=n) for n in J}
for i, ws in enumerate(weights):
    for k, w in ws: vg[k].add([i], w, "REPLACE")
mod = dog.modifiers.new("rig", "ARMATURE"); mod.object = arm
for f in me.polygons: f.use_smooth = True

# ---- posing: every bone gets a turn Q in the dog's own space; positions follow from the parents.
REST = {b.name: b.matrix_local.copy() for b in arm_d.bones}
ORDER = list(J)
H = {n: J[n][0] for n in J}; T = {n: J[n][1] for n in J}
def rx(a): return Matrix.Rotation(a, 3, "X")     # + tips the nose down
def ry(a): return Matrix.Rotation(a, 3, "Y")
def rz(a): return Matrix.Rotation(a, 3, "Z")
def basis(d, side):
    d = d.normalized(); x = (side - d * side.dot(d)).normalized(); return Matrix((x, d, x.cross(d))).transposed()
def turn(a, b, side_a, side_b): return basis(b, side_b) @ basis(a, side_a).transposed()

def solve(p):
    """p: named numbers. Feet are given as offsets from where they stand at rest."""
    g = lambda k, d=0.0: p.get(k, d)
    Q, X = {}, {}
    side = Vector((1, 0, 0))
    Q["hips"] = rz(g("hip_yaw")) @ ry(g("hip_roll")) @ rx(g("hip_pitch"))
    X["hips"] = H["hips"] + Vector((g("sway"), g("fore"), g("lift")))
    def follow(n, extra=None):
        pr = J[n][2]; X[n] = X[pr] + Q[pr] @ (H[n] - H[pr]); Q[n] = Q[pr] @ extra if extra else Q[pr].copy()
    b, y = g("arch") / 4, g("bend") / 4
    for n in ("spine1", "spine2", "spine3", "chest"): follow(n, rz(y) @ rx(b))
    follow("neck1", rz(g("neck_yaw") * .5) @ rx(g("neck") * .6))
    follow("neck2", rz(g("neck_yaw") * .5) @ rx(g("neck") * .4))
    follow("head", rz(g("head_yaw")) @ ry(g("head_roll")) @ rx(g("head")))
    follow("jaw", rx(g("jaw"))); follow("tongue", rx(g("tongue")))
    for s, k in (("L", 1), ("R", -1)): follow("ear1." + s, ry(-k * g("ear")) @ rx(g("ear_back")))
    for i in range(1, 5):
        a = g("tail") * (1.3 if i == 1 else .55) + g("tail_curl") * (0 if i == 1 else 1)
        follow("tail%d" % i, rz(g("wag") * (.6 + .25 * i) + g("wag2") * (i - 1) * .4) @ rx(a))
    for s, k in (("L", 1), ("R", -1)):
        if H["thigh.L"].x < 0: k = -k
        # Hind leg: the foot is set down, the hock leans, thigh and shin bend to meet it.
        toe = H["paw." + s] + Vector((g("h%sx" % s) , g("h%sy" % s), g("h%sz" % s)))
        follow("thigh." + s)
        qh = rx(g("h%sa" % s))
        ank = toe - qh @ (H["paw." + s] - H["hock." + s])
        two_bone(Q, X, "thigh." + s, "shin." + s, "hock." + s, ank, side, Vector((k * g("splay"), -1, 0)))
        X["hock." + s] = X["shin." + s] + Q["shin." + s] @ (H["hock." + s] - H["shin." + s]); Q["hock." + s] = aim(X["hock." + s], toe, "hock." + s, "paw." + s, side)
        X["paw." + s] = X["hock." + s] + Q["hock." + s] @ (H["paw." + s] - H["hock." + s]); Q["paw." + s] = rx(g("h%sp" % s))
        # Foreleg: the shoulder blade swings with the reach.
        toe = H["hand." + s] + Vector((g("f%sx" % s), g("f%sy" % s), g("f%sz" % s)))
        follow("scapula." + s, rx(g("f%ss" % s, -g("f%sy" % s) * .9)))
        follow("arm." + s)
        qh = rx(g("f%sa" % s))
        wr = toe - qh @ (H["hand." + s] - H["wrist." + s])
        two_bone(Q, X, "arm." + s, "fore." + s, "wrist." + s, wr, side, Vector((k * g("elbow"), 1, 0)))
        X["wrist." + s] = X["fore." + s] + Q["fore." + s] @ (H["wrist." + s] - H["fore." + s]); Q["wrist." + s] = aim(X["wrist." + s], toe, "wrist." + s, "hand." + s, side)
        X["hand." + s] = X["wrist." + s] + Q["wrist." + s] @ (H["hand." + s] - H["wrist." + s]); Q["hand." + s] = rx(g("f%sp" % s))
    return Q, X

def aim(frm, to, a, b, side): return turn(H[b] - H[a], to - frm, side, side)

def two_bone(Q, X, a, b, c, goal, side, pole):
    l1, l2 = (H[b] - H[a]).length, (H[c] - H[b]).length
    d = goal - X[a]; L = min(max(d.length, abs(l1 - l2) + .002), (l1 + l2) * .9985); u = d.normalized()
    ca = (l1 * l1 + L * L - l2 * l2) / (2 * l1 * L); sa = math.sqrt(max(0, 1 - ca * ca))
    w = (pole - u * pole.dot(u)).normalized()
    knee = X[a] + (u * ca + w * sa) * l1; end = X[a] + u * L
    n0 = side
    n1 = w.cross(u); n1 = n1 if n1.dot(side) > 0 else -n1
    Q[a] = turn(H[b] - H[a], knee - X[a], n0, n1); X[b] = knee
    Q[b] = turn(H[c] - H[b], end - knee, n0, n1)

def write(p, frame):
    Q, X = solve(p)
    glob = {n: Matrix.Translation(X[n]) @ (Q[n] @ REST[n].to_3x3()).to_4x4() for n in ORDER}
    for n in ORDER:
        pr = J[n][2]; pb = arm.pose.bones[n]
        loc = REST[n] if not pr else REST[pr].inverted() @ REST[n]
        cur = glob[n] if not pr else glob[pr].inverted() @ glob[n]
        m = loc.inverted() @ cur
        pb.rotation_mode = "QUATERNION"; q = m.to_quaternion()
        if n in LAST and LAST[n].dot(q) < 0: q.negate()
        LAST[n] = q.copy(); pb.rotation_quaternion = q
        pb.keyframe_insert("rotation_quaternion", frame=frame)
        if n == "hips" or m.translation.length > 1e-4:
            pb.location = m.translation; pb.keyframe_insert("location", frame=frame)
LAST = {}

S = lambda x: math.sin(x * math.tau)
C = lambda x: math.cos(x * math.tau)
ease = lambda x: (lambda t: t * t * (3 - 2 * t))(min(1, max(0, x)))
def mix(a, b, w): return {k: a.get(k, DEF.get(k, 0.0)) * (1 - w) + b.get(k, DEF.get(k, 0.0)) * w for k in set(a) | set(b)}
DEF = {}

STAND = {"tail": .15, "neck": -.10, "head": .08, "arch": .0, "jaw": 0.0}

def gait(t, off, duty, stride, lift, stand, knuckle):
    """One leg through a stride. off: when it lands. Returns fore/aft, height, lean of the last joint, toe curl."""
    u = (t - off) % 1.0
    if u < duty:
        w = u / duty; y = (w - .5) * stride; roll = ease((w - .62) / .38)
        return y, stand + roll * .012, -roll * knuckle * .7, roll * .5
    w = (u - duty) / (1 - duty); y = (.5 - ease(w)) * stride
    h = math.sin(math.pi * min(1, w * 1.08) ** .8) if w < .925 else 0
    fold = math.sin(math.pi * w ** .7)
    return y, h * lift + (1 - w) * .012 * (1 - ease(w * 3)), -knuckle * (1 - w) * .7 - fold * knuckle, .5 * (1 - w) + fold * .9

def legs(p, t, offs, duty, stride, lift, knuckle=.6):
    for k, o in offs.items():
        front = k[0] == "f"
        y, z, a, c = gait(t, o, duty, stride, lift * (1 if front else .8), 0, knuckle * (1 if front else .55))
        p[k + "y"], p[k + "z"], p[k + "p"] = y, z, c
        p[k + "a"] = a if front else -a * .1 + ease(z / lift) * -.30
        if front: p[k + "a"] = -a * 1.1
    return p

def walk(t):
    p = dict(STAND); legs(p, t, {"hL": 0, "fL": .25, "hR": .5, "fR": .75}, .64, .40, .055)
    p.update(lift=-.012 + .006 * C(t * 2 + .1), sway=.008 * S(t + .2), hip_yaw=.05 * S(t), hip_roll=.03 * S(t + .1), bend=-.09 * S(t), arch=.02 * S(t * 2),
             neck=-.02 + .05 * S(t * 2 + .1), head=.06 - .04 * S(t * 2 + .1), wag=.16 * S(t), wag2=-.10 * S(t + .15), tail=.10, head_yaw=.02 * S(t), ear=.03 * S(t * 2))
    return p
def trot(t):
    p = dict(STAND); legs(p, t, {"hL": 0, "fR": .0, "hR": .5, "fL": .5}, .46, .52, .085, .8)
    p.update(lift=-.006 + .018 * -C(t * 2 + .06), hip_yaw=.03 * S(t), bend=-.05 * S(t), arch=.03 * S(t * 2 + .1), neck=-.10 + .03 * S(t * 2), head=.12 - .03 * S(t * 2),
             tail=.30 + .05 * S(t * 2), tail_curl=.08, wag=.06 * S(t), jaw=.10 + .03 * S(t * 2), tongue=.02, ear=.10 * -C(t * 2 + .2), ear_back=.1)
    return p
def run(t):
    p = dict(STAND); legs(p, t, {"hL": .0, "hR": .10, "fL": .42, "fR": .54}, .27, .72, .13, 1.0)
    a = C(t - .32)      # stretched when the hind legs have pushed, gathered when they come under
    p.update(lift=-.02 + .035 * S(t * 2 - .05), hip_pitch=.16 * S(t - .12), arch=.42 * -a + .12, fore=.02 * a, neck=.10 + .16 * S(t + .3), head=.02 - .14 * S(t + .3),
             tail=.18 + .2 * S(t + .1), tail_curl=.05, jaw=.20, tongue=.04, ear=.16 * S(t + .2), ear_back=.35)
    return p
def idle(t):
    br = S(t * 3)
    p = dict(STAND); look = .30 * (ease((t - .12) / .07) - ease((t - .40) / .08)) - .36 * (ease((t - .55) / .06) - ease((t - .86) / .08))
    p.update(lift=.002 * br - .003, sway=.010 * S(t), hip_roll=.02 * S(t), arch=.012 * br, neck=-.12 + .012 * br, neck_yaw=look * .6, head_yaw=look, head=.10 + .02 * br, head_roll=look * .12,
             jaw=.13 + .05 * S(t * 12), tongue=.02 + .04 * S(t * 12), wag=.20 * S(t * 4), wag2=.10 * S(t * 4 - .1), tail=.12 + .04 * S(t), ear=.04 * S(t * 2))
    return p
SIT = {"lift": -.262, "fore": -.075, "hip_pitch": -.80, "arch": .34, "neck": .26, "head": .30, "tail": .40, "tail_curl": -.10,
       "hLy": -.27, "hRy": -.27, "hLz": .0, "hRz": .0, "hLa": -1.32, "hRa": -1.32, "hLx": .035, "hRx": -.035, "splay": .55,
       "fLy": .045, "fRy": .045, "fLs": .20, "fRs": .20}
def sit(t):
    br = S(t * 3); p = dict(SIT); look = .34 * (ease((t - .10) / .07) - ease((t - .45) / .08)) - .28 * (ease((t - .60) / .06) - ease((t - .88) / .08))
    p.update(arch=SIT["arch"] + .012 * br, neck=SIT["neck"] + .01 * br, neck_yaw=look * .5, head_yaw=look, head_roll=look * .3, jaw=.13 + .05 * S(t * 12), tongue=.02 + .04 * S(t * 12),
             wag=.34 * S(t * 5), wag2=.12 * S(t * 5 - .1), ear=.03 * S(t * 2))
    return p
def sit_down(t):
    a = idle(0); b = sit(0); w = ease(t); p = mix(a, b, w)
    for s, o in (("L", .15), ("R", .42)):      # the hind feet shuffle in under him one after the other
        u = ease((t - o) / .30); p["h%sy" % s] = SIT["hLy"] * u; p["h%sz" % s] = .035 * math.sin(math.pi * u) ; p["h%sa" % s] = -1.32 * ease((t - o) / .55)
    p["neck"] -= .15 * math.sin(math.pi * t); return p
def bark(t):
    k = math.exp(-((t - .30) / .10) ** 2); r = math.exp(-((t - .10) / .09) ** 2)
    p = guard(0); p["head"] = p["head"] - .30 * k + .12 * r; p["neck"] = p["neck"] - .16 * k + .10 * r; p["jaw"] = .62 * k + .04; p["tongue"] = -.06 * k; p["lift"] += .020 * k - .014 * r; p["fore"] = -.030 * k + .016 * r
    p["fLz"] = .018 * k; p["fRz"] = .018 * k; p["ear"] = .3 * k; p["arch"] = p.get("arch", 0) - .1 * k; return p
def guard(t):
    br = S(t * 4); p = dict(STAND); p.update(lift=-.022 + .002 * br, fore=.012, arch=-.06, neck=.26 + .012 * br, head=-.16, tail=.52, tail_curl=.10, wag=.05 * S(t * 6), fLy=-.05, fRy=-.03, fLx=.015, fRx=-.015, hLy=.035, hRy=.06, ear_back=.22, jaw=.10 + .02 * S(t * 8))
    return p
def petted(t):
    p = dict(STAND); lean = S(t); p.update(sway=.014 * lean, hip_yaw=.10 * S(t * 4), bend=-.14 * S(t * 4), neck=-.30 + .03 * S(t * 2), head=.06 + .04 * S(t * 2), head_roll=.13 * lean, ear_back=.38, ear=-.05, jaw=.16 + .04 * S(t * 8), tongue=.02,
             wag=.52 * S(t * 4 - .1), wag2=.30 * S(t * 4 - .25), tail=.26, lift=-.004)
    return p
def sniff(t):
    p = dict(STAND); p.update(neck=.92 + .03 * S(t * 2), head=-.34 + .05 * S(t * 10), arch=.20, lift=-.045, fore=.0, neck_yaw=.22 * S(t), head_yaw=.10 * S(t + .1), fLy=-.07, fRy=.03, tail=.05, wag=.2 * S(t * 4), wag2=.1 * S(t * 4 - .1)); return p
LIE = {"lift": -.312, "fore": .02, "hip_pitch": -.10, "arch": -.02, "neck": -.02, "head": .12, "tail": .06, "tail_curl": -.03, "hLy": -.20, "hRy": -.20, "hLa": -1.4, "hRa": -1.4, "hLx": .06, "hRx": -.06, "splay": 1.3,
       "fLy": -.20, "fRy": -.20, "fLa": -1.2, "fRa": -1.2, "fLz": .0, "fRz": .0, "fLs": .5, "fRs": .5, "elbow": .1}
def lie(t):
    br = S(t * 2); p = dict(LIE); down = .5; p.update(lift=LIE["lift"] + .004 * br, arch=LIE["arch"] + .02 * br, neck=.42 + .01 * br, head=-.06, wag=.12 * S(t), ear=.02 * S(t), ear_back=.05); return p
def lie_down(t): return mix(sit(0), lie(0), ease(t))
def paw(t):
    u = ease(t / .22) - ease((t - .78) / .22); p = sit(0); p["fRy"] = p["fRy"] - .20 * u; p["fRz"] = .26 * u + .02 * u * S(t * 3); p["fRa"] = .7 * u; p["fRp"] = .25 * u; p["sway"] = .012 * u; p["head_roll"] = -.12 * u; p["jaw"] = .14; p["wag"] = .3 * S(t * 4); return p

CLIPS = {"idle": (idle, 150, 1), "walk": (walk, 26, 1), "trot": (trot, 15, 1), "run": (run, 12, 1), "sit_down": (sit_down, 26, 0), "sit": (sit, 150, 1), "bark": (bark, 15, 0), "guard": (guard, 60, 1),
         "petted": (petted, 60, 1), "sniff": (sniff, 90, 1), "lie_down": (lie_down, 32, 0), "lie": (lie, 120, 1), "paw": (paw, 66, 0)}
arm.animation_data_create()
for name, (fn, n, _) in CLIPS.items():
    act = bpy.data.actions.new(name); arm.animation_data.action = act; LAST.clear()
    for f in range(n + 1): write(fn(f / n), f)
    tr = arm.animation_data.nla_tracks.new(); tr.name = name; tr.strips.new(name, 0, act); tr.mute = True
    act.use_fake_user = True
arm.animation_data.action = None

out = os.path.join(WS, "assets/models/animals/dog.glb")
for o in list(bpy.data.objects):
    if o not in (arm, dog): bpy.data.objects.remove(o)
for s in list(bpy.data.scenes):
    if s != sc: bpy.data.scenes.remove(s)
for a in list(bpy.data.actions):
    if a.name not in CLIPS: bpy.data.actions.remove(a)
for tr in arm.animation_data.nla_tracks: tr.mute = False
bpy.ops.export_scene.gltf(filepath=out, export_format="GLB", export_yup=True, export_animation_mode="NLA_TRACKS", export_image_format="JPEG", export_force_sampling=True, export_optimize_animation_size=True)
print("WROTE", out, os.path.getsize(out))

if len(A) > 2:
    for tr in arm.animation_data.nla_tracks: tr.mute = True
    cam = bpy.data.objects.new("C", bpy.data.cameras.new("C")); sc.collection.objects.link(cam); sc.camera = cam
    sc.render.engine = "BLENDER_WORKBENCH"; sc.display.shading.color_type = "TEXTURE"; sc.render.resolution_x = 400; sc.render.resolution_y = 300; sc.display.shading.show_cavity = True
    w = sc.world = bpy.data.worlds.new("w"); w.color = (.5, .5, .5)
    bpy.ops.mesh.primitive_plane_add(size=3)
    only = A[3].split(",") if len(A) > 3 else list(CLIPS)
    for name in only:
        fn, n, _ = CLIPS[name]; arm.animation_data.action = bpy.data.actions[name]
        if hasattr(arm.animation_data, "action_slot") and bpy.data.actions[name].slots: arm.animation_data.action_slot = bpy.data.actions[name].slots[0]
        for i in range(6):
            sc.frame_set(round(n * i / (6 if name in ("walk", "trot", "run") else 5)))
            c = Vector((0, 0, .32)); p = c + Vector((1.0, -.28, .12)).normalized() * 2.3; cam.location = p; cam.rotation_euler = (c - p).to_track_quat("-Z", "Y").to_euler(); cam.data.lens = 50
            sc.render.filepath = "%s/dog_%s_%d.png" % (A[2], name, i); bpy.ops.render.render(write_still=True)
