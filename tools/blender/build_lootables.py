"""Things with moving parts, built headless in Blender:

  blender -b --factory-startup -P tools/blender/build_lootables.py -- <project_dir> [preview.jpg]

Writes assets/models/town/lootables.glb, one root empty per prop, origin on the floor, front toward Godot +Z.
Moving parts are named children whose origin is the hinge or the closed place:
  strongbox      Lid, Padlock            chest of iron-bound oak
  safe           Door > Dial, Wheel      floor safe, left-hung
  dresser        Drawer1..3
  clerk_desk     Drawer1..6              the sheriff's and clerks' desk; the drawers are on the sitter's side (-Z)
  cupboard       DoorL, DoorR            shelves inside
  wardrobe       DoorL, DoorR            a rail and two coats inside
  trunk          Lid
  cash_register  Drawer, Flag
  stove          Door                    a pot-bellied stove with a real firebox
  satchel        Flap
  coat_heap      what a dead man leaves: his coat, boots and hat on a spill of ash; Flap is the coat's front
  door_panel, door_glazed (0.78 x 2.42), door_room (1.0 x 2.13)   hinge at the origin, leaf along +X
Slot1.. are empties where the finds lie.
Small pieces: padlock, key_iron, key_brass, coins_few, coins_heap, letters, feed_sack, horse_brush, whisky_glass, playing_card
"""
import os, sys, math, random

argv = sys.argv[sys.argv.index("--") + 1:]
HERE = os.path.dirname(os.path.abspath(__file__))
src = open(os.path.join(HERE, "build_cinder_props.py"), encoding="utf-8").read()
exec(src[:src.index("# ---------------------------------------------------------------- props")])
rnd = random.Random(1886)

_pbr = pbr
def pbr(*a, **k):
    """Colour at 1K, the rest at half that, written back so the scaled pixels are what gets exported."""
    m = _pbr(*a, **k)
    for n in m.node_tree.nodes:
        if n.type == "TEX_IMAGE" and n.image.colorspace_settings.name == "Non-Color" and not n.image.packed_file:
            im = n.image; im.scale(512, 512); px = np.empty(512 * 512 * 4, dtype=np.float32); im.pixels.foreach_get(px); im.pixels.foreach_set(px); im.update(); im.pack()
    return m
M_BRASS = pbr("worn_brass", "metal_plate_02", tint=(1.15, 0.80, 0.38), sat=0.3, metallic=0.92)
M_BOOT = pbr("boot_leather", "rough_linen", tint=(0.13, 0.075, 0.05), sat=0.3)
M_BOOK = pbr("ledger_cloth", "rough_linen", tint=(0.26, 0.07, 0.05), sat=0.6)
M_LEATHER = M_BOOK
M_IRON = pbr("black_iron", "metal_plate_02", tint=(0.2, 0.18, 0.17), sat=0.3, metallic=0.75)
M_PAPER = pbr("old_paper", "rough_linen", tint=(0.92, 0.84, 0.66), sat=0.25)
M_RED_VELVET = pbr("red_velvet", "rough_linen", tint=(0.32, 0.05, 0.05), sat=1.0)
M_FELT = pbr("dead_felt", "rough_linen", tint=(0.2, 0.17, 0.14), sat=0.4)
M_CLAY = pbr("fired_clay", "clay_plaster", tint=(0.46, 0.33, 0.27), sat=0.8)
M_STONE = pbr("collar_stone", "red_sandstone_wall", tint=(0.55, 0.52, 0.5), sat=0.4)
M_WAL = pbr("dark_walnut", "old_wood_floor", tint=(0.36, 0.25, 0.19), sat=0.9)
M_WAL2 = pbr("rubbed_walnut", "old_wood_floor", tint=(0.52, 0.36, 0.26), sat=0.9)
M_PINE = pbr("drawer_pine", "raw_plank_wall", tint=(0.72, 0.58, 0.42), sat=0.9)
M_PAINT = pbr("worn_green_paint", "distressed_painted_planks", tint=(0.34, 0.42, 0.34), sat=0.5)
M_CAST = pbr("cast_iron", "metal_plate_02", tint=(0.13, 0.12, 0.12), sat=0.2, metallic=0.6)
M_SAFE = pbr("safe_enamel", "metal_plate_02", tint=(0.10, 0.13, 0.12), sat=0.3, metallic=0.35)
M_STEEL = pbr("bright_steel", "metal_plate_02", tint=(0.75, 0.73, 0.70), sat=0.2, metallic=0.95)
M_HIDE = pbr("saddle_hide", "rough_linen", tint=(0.33, 0.18, 0.10), sat=0.5)
M_HIDE2 = pbr("trunk_hide", "rough_linen", tint=(0.22, 0.13, 0.09), sat=0.4)
M_DUSTER = pbr("dead_duster", "rough_linen", tint=(0.19, 0.16, 0.13), sat=0.5)
M_ASH = pbr("grey_ash", "gravelly_sand", tint=(0.27, 0.26, 0.26), sat=0.12)
M_SOOT = flat("soot", (0.015, 0.013, 0.012), 0.95)
M_GOLD = flat("gilt_line", (0.55, 0.38, 0.12), 0.4, 0.9)
M_SILVER = flat("coin_silver", (0.66, 0.65, 0.62), 0.28, 1.0)
M_IVORY = flat("old_ivory", (0.78, 0.71, 0.56), 0.45)
M_PANE = flat("door_pane", (0.05, 0.06, 0.06), 0.08)
M_CLOTH = pbr("coat_wool", "rough_linen", tint=(0.12, 0.12, 0.15), sat=0.3)
M_CLOTH2 = pbr("coat_brown", "rough_linen", tint=(0.24, 0.17, 0.12), sat=0.4)
M_SACK = pbr("feed_sack", "rough_linen", tint=(0.68, 0.57, 0.40), sat=0.7)
M_OATS = pbr("oats", "gravelly_sand", tint=(0.80, 0.62, 0.36), sat=1.0)
M_BRISTLE = flat("bristle", (0.09, 0.06, 0.04), 0.9)
M_GLASSC = flat("clear_glass", (0.75, 0.78, 0.76), 0.03)
M_WHISKY = flat("whisky", (0.36, 0.13, 0.025), 0.06)
COL = bpy.context.scene.collection


def join(objs, name):
    """One mesh per moving part: it costs one or two draws instead of twenty."""
    bpy.context.view_layer.update()
    bm = bmesh.new(); mats = []; smooth = []
    me = bpy.data.meshes.new(name)
    dg = bpy.context.evaluated_depsgraph_get()
    for o in objs:
        ev = o.evaluated_get(dg); m2 = bpy.data.meshes.new_from_object(ev)
        m2.transform(o.matrix_world)
        # One UV set, one name: two names leave two sets in the file and half the textures read the empty one.
        uvs = m2.uv_layers
        while len(uvs) > 1: uvs.remove(uvs[-1] if uvs[0].active_render else uvs[0])
        if len(uvs): uvs[0].name = "UVMap"
        else: uvs.new(name="UVMap")
        slot = []
        for m in o.data.materials:
            if m not in mats: mats.append(m)
            slot.append(mats.index(m))
        for p in m2.polygons: p.material_index = slot[p.material_index] if slot else 0
        bm.from_mesh(m2); bpy.data.meshes.remove(m2)
    bm.to_mesh(me); bm.free()
    for m in mats: me.materials.append(m)
    for o in objs: bpy.data.objects.remove(o)
    r = bpy.data.objects.new(name, me); COL.objects.link(r)
    return r


def pivot(name, at, objs, kids=()):
    e = bpy.data.objects.new(name, None); COL.objects.link(e); e.location = at
    if objs:
        m = join(objs, name + "_mesh"); m.parent = e; m.matrix_parent_inverse = Matrix.Translation(-Vector(at))
    for k in kids: k.parent = e; k.location = Vector(k.location) - Vector(at)
    return e


def slot(n, at): return pivot("Slot%d" % n, at, [])


def prop(name, objs, kids=()):
    r = bpy.data.objects.new(name, None); COL.objects.link(r)
    if objs: join(objs, name + "_body").parent = r
    for k in kids: k.parent = r
    return r


def B(size, at, mat, bevel=.006, rot=(0, 0, 0), **k): return block("b", size, at, mat, bevel, rot, **k)
def L(prof, at, mat, rot=(0, 0, 0), seg=20):
    o = lathe("l", prof, mat, seg, at); o.rotation_euler = [math.radians(a) for a in rot]; return o
FRONT = (90, 0, 0)      # a lathe turned to face the front


def tube(pts, r, mat, seg=10, closed=False):
    """A bent rod through the points, swept as one skin."""
    pts = [Vector(p) for p in pts]; n = len(pts); bm = bmesh.new(); uvl = bm.loops.layers.uv.new("UVMap"); rings = []
    up = None
    for i, p in enumerate(pts):
        a = pts[(i - 1) % n] if closed or i else p; b = pts[(i + 1) % n] if closed or i < n - 1 else p
        t = (b - a).normalized()
        if up is None: up = t.orthogonal().normalized()
        up = (up - t * up.dot(t)).normalized(); s = t.cross(up)
        rad = r[i] if isinstance(r, (list, tuple)) else r
        rings.append([bm.verts.new(p + (up * math.cos(math.tau * k / seg) + s * math.sin(math.tau * k / seg)) * rad) for k in range(seg)])
    for i in range(n if closed else n - 1):
        A, C = rings[i], rings[(i + 1) % n]
        for k in range(seg):
            f = bm.faces.new((A[k], A[(k + 1) % seg], C[(k + 1) % seg], C[k]))
            for lp, uv in zip(f.loops, ((k, i), (k + 1, i), (k + 1, i + 1), (k, i + 1))): lp[uvl].uv = (uv[0] / seg * .3, uv[1] * .1)
    if not closed: bm.faces.new(list(reversed(rings[0]))); bm.faces.new(rings[-1])
    bmesh.ops.recalc_face_normals(bm, faces=bm.faces[:])
    return new_obj("t", bm, mat)


def sheet(fn, nu, nv, mat, uv=(1, 1), thick=0.0):
    bm = bmesh.new(); uvl = bm.loops.layers.uv.new("UVMap")
    g = [[bm.verts.new(fn(i / nu, j / nv)) for i in range(nu + 1)] for j in range(nv + 1)]
    for j in range(nv):
        for i in range(nu):
            f = bm.faces.new((g[j][i], g[j][i + 1], g[j + 1][i + 1], g[j + 1][i]))
            for lp, (a, b) in zip(f.loops, ((i, j), (i + 1, j), (i + 1, j + 1), (i, j + 1))): lp[uvl].uv = (a / nu * uv[0], b / nv * uv[1])
    o = new_obj("s", bm, mat)
    if thick:
        s = o.modifiers.new("t", "SOLIDIFY"); s.thickness = thick; s.offset = 0
    return o


def knob(at, r=.014, mat=None): return L([(0, 0), (r * .9, 0), (r * .9, .003), (r * .4, .008), (r * .45, .013), (r, .019), (r * .9, .027), (0, .030)], at, mat or M_BRASS, FRONT, 16)
def bail(x, y, z, w=.05):
    """A drop handle on two rosettes."""
    o = [L([(0, 0), (.013, 0), (.011, .005), (0, .007)], (x + s * w, y, z), M_BRASS, FRONT, 14) for s in (-1, 1)]
    return o + [tube([(x + math.cos(math.pi * (1 + i / 10)) * w, y - .010 - .004 * math.sin(math.pi * i / 10), z + math.sin(math.pi * (1 + i / 10)) * .026) for i in range(11)], .0032, M_BRASS, 8)]
def escutcheon(at): return [L([(0, 0), (.011, 0), (.010, .003), (.004, .003)], at, M_BRASS, FRONT, 16), B((.003, .002, .010), (at[0], at[1] - .0035, at[2] - .003), M_SOOT, 0)]


def box5(w, d, h, at, t, mat, base=None):
    """An open box: four sides and a bottom. `at` is the middle of the underside."""
    x, y, z = at
    return [B((w, t, h), (x, y - d / 2 + t / 2, z + h / 2), mat, .002), B((w, t, h), (x, y + d / 2 - t / 2, z + h / 2), mat, .002),
            B((t, d - 2 * t, h), (x - w / 2 + t / 2, y, z + h / 2), mat, .002), B((t, d - 2 * t, h), (x + w / 2 - t / 2, y, z + h / 2), mat, .002),
            B((w - 2 * t, d - 2 * t, t), (x, y, z + t / 2), base or mat, 0)]


def drawer(name, w, d, h, at, front_mat, y_front=-1, handles=2, lock=False, slotn=None):
    """`at` is the middle of its front face. The pivot is there too: it slides along y."""
    x, y, z = at; s = y_front
    o = [B((w, .02, h), (x, y - s * .01, z), front_mat, .004), B((w - .05, .006, h - .05), (x, y + s * .002, z), front_mat, .003)]
    o += box5(w - .04, d - .02, h - .035, (x, y - s * (.02 + (d - .02) / 2), z - h / 2 + .012), .010, M_PINE)
    hs = []
    if handles == 2 and w > .5: hs = [x - w * .27, x + w * .27]
    else: hs = [x]
    for hx in hs:
        b = bail(0, 0, .012, .042 if w > .5 else .034)
        for q in b:
            m = Matrix.Translation((hx, y + s * .004, z)) @ (Matrix.Identity(4) if s < 0 else Matrix.Rotation(math.pi, 4, "Z"))
            q.matrix_world = m @ q.matrix_world if q.matrix_world != Matrix.Identity(4) else m @ (Matrix.Translation(q.location) @ q.rotation_euler.to_matrix().to_4x4())
        o += b
    if lock: o += escutcheon((x, y - .004, z + h * .26))
    p = pivot(name, (x, y, z), o)
    if slotn:
        k = slot(slotn, (0, 0, 0)); k.parent = p; k.location = (0, -s * d * .32, -h / 2 + .024)
    return p


def lock_obj(at=(0, 0, 0)):
    """A pin padlock hanging from its shackle; origin at the top of the shackle."""
    x, y, z = at
    return [tube([(x + math.cos(a) * .017, y, z - .017 + math.sin(a) * .017) for a in [math.pi * i / 10 for i in range(11)]] + [(x - .017, y, z - .040)], .0042, M_STEEL, 8), tube([(x + .017, y, z - .017), (x + .017, y, z - .040)], .0042, M_STEEL, 8),
            L([(0, -.011), (.027, -.011), (.031, -.007), (.031, .007), (.027, .011), (0, .011)], (x, y, z - .062), M_BRASS, FRONT, 28), L([(0, 0), (.010, 0), (.009, .003), (0, .003)], (x, y - .011, z - .064), M_CAST, FRONT, 14), B((.003, .002, .011), (x, y - .0145, z - .066), M_SOOT, 0)]


def strongbox():
    W, D, H = .64, .42, .30; t = .026
    o = box5(W, D, H, (0, 0, .03), t, M_WAL, M_WAL) 
    o += [B((W - 2 * t - .002, D - 2 * t - .002, .004), (0, 0, .03 + t + .002), M_RED_VELVET, 0)]
    for x in (-W / 2 - .001, 0 - .20, .20, W / 2 + .001):        # straps
        for y in (-1, 1): o.append(B((.045, .008, H + .004), (min(max(x, -W / 2 + .02), W / 2 - .02), y * (D / 2 + .003), .03 + H / 2), M_IRON, .002))
    for z in (.045, .03 + H - .018):
        for y in (-1, 1): o.append(B((W + .012, .008, .036), (0, y * (D / 2 + .004), z), M_IRON, .002))
        for x in (-1, 1): o.append(B((.008, D + .012, .036), (x * (W / 2 + .004), 0, z), M_IRON, .002))
    for x in (-W / 2 + .02, -.20, .20, W / 2 - .02):
        for z in (.05, .11, .19, .26, .315): o.append(L([(0, .006), (.004, .005), (.0065, 0)], (x, -D / 2 - .007, z), M_IRON, FRONT, 10))
    for s in (-1, 1):
        o += [B((.012, .11, .05), (s * (W / 2 + .008), 0, .22), M_IRON, .003), tube([(s * (W / 2 + .016), -.045, .225), (s * (W / 2 + .032), -.045, .20), (s * (W / 2 + .032), -.04, .165), (s * (W / 2 + .032), .04, .165), (s * (W / 2 + .032), .045, .20), (s * (W / 2 + .016), .045, .225)], .006, M_IRON, 8)]
        o += [B((.05, .05, .03), (s * (W / 2 - .04), y * (D / 2 - .04), .015), M_IRON, .003) for y in (-1, 1)]
    o += [tube([(-.018, -D / 2 - .008, .262), (-.018, -D / 2 - .030, .262), (.018, -D / 2 - .030, .262), (.018, -D / 2 - .008, .262)], .0045, M_IRON, 8)]
    # the lid: shallow barrel top, its own lip and straps
    top = .03 + H; f = lambda u, v: Vector((-W / 2 - .004 + (W + .008) * u, -D / 2 - .004 + (D + .008) * v, top + .004 + .062 * math.sin(math.pi * v) ** .8))
    lid = [sheet(f, 10, 14, M_WAL, (.9, .6), .022), B((W, .024, .034), (0, -D / 2 + .010, top + .017), M_WAL, .003), B((W, .024, .034), (0, D / 2 - .010, top + .017), M_WAL, .003)]
    for s in (-1, 1):
        lid.append(sheet(lambda u, v, s=s: Vector((s * (W / 2 - .006), -D / 2 + D * u, top + v * (.006 + .060 * math.sin(math.pi * u) ** .8))), 14, 3, M_WAL, (.4, .1), .02))
    for x in (-W / 2 + .02, -.20, .20, W / 2 - .02):
        lid.append(sheet(lambda u, v, x=x: Vector((x - .022 + .044 * u, -D / 2 - .010 + (D + .020) * v, top + .012 + .068 * math.sin(math.pi * v) ** .8)), 2, 16, M_IRON, (.05, .5), .007))
        for v in (.08, .3, .5, .7, .92): lid.append(L([(0, .006), (.005, .004), (.0065, 0)], (x, -D / 2 + D * v, top + .016 + .068 * math.sin(math.pi * v) ** .8), M_IRON, (0, 0, 0), 10))
    lid += [B((.05, .007, .085), (0, -D / 2 - .012, top - .005), M_IRON, .002), B((.052, .009, .008), (0, -D / 2 - .012, top - .046), M_IRON, .002)]
    return prop("strongbox", o, [pivot("Lid", (0, D / 2, top), lid), pivot("Padlock", (0, -D / 2 - .030, .258), lock_obj((0, -D / 2 - .030, .270))), slot(1, (-.16, .0, .062)), slot(2, (.08, .03, .062)), slot(3, (.22, -.05, .062))])


def safe():
    W, D, H = .62, .58, .92; t = .07; z0 = .10
    o = [B((W, D, t), (0, 0, z0 + t / 2), M_SAFE, .012), B((W, D, t), (0, 0, z0 + H - t / 2), M_SAFE, .012), B((t, D, H), (-W / 2 + t / 2, 0, z0 + H / 2), M_SAFE, .012), B((t, D, H), (W / 2 - t / 2, 0, z0 + H / 2), M_SAFE, .012), B((W, t, H), (0, D / 2 - t / 2, z0 + H / 2), M_SAFE, .012)]
    o += [B((W - 2 * t, D - 2 * t, .014), (0, .02, z0 + .50), M_WAL, .002), B((W - 2 * t - .002, D - t - .05, .004), (0, .01, z0 + t + .002), M_RED_VELVET, 0), B((W - 2 * t, .012, .16), (0, -.12, z0 + .42), M_WAL2, .003), knob((0, -.126, z0 + .42), .010)]
    for x in (-1, 1):
        for y in (-1, 1): o += [L([(0, 0), (.045, 0), (.05, .03), (.03, .06), (.035, .10), (0, .10)], (x * (W / 2 - .07), y * (D / 2 - .07), 0), M_CAST, seg=18)]
    for s in (-1, 1): o += [B((.012, .012, H - .05), (s * (W / 2 - .025), -D / 2 - .001, z0 + H / 2), M_GOLD, .001)]
    o += [B((W - .06, .004, .10), (0, -D / 2 - .001, z0 + H - .05), M_SAFE, .001)]
    for z in (.26, .76): o += [L([(0, 0), (.016, 0), (.018, .01), (.018, .09), (.016, .10), (0, .10)], (-W / 2 + .045, -D / 2 - .022, z0 + z), M_STEEL, seg=16)]
    w, h = W - .10, H - .12; cx, cz = 0, z0 + H / 2; y = -D / 2 + .035
    dr = [B((w, .07, h), (cx, y, cz), M_SAFE, .010), B((w - .07, .05, h - .07), (cx, y + .055, cz), M_STEEL, .006)]
    dr += [B((w - .06, .004, .005), (cx, y - .036, cz + s * (h / 2 - .035)), M_GOLD, 0) for s in (-1, 1)] + [B((.005, .004, h - .065), (cx + s * (w / 2 - .033), y - .036, cz), M_GOLD, 0) for s in (-1, 1)]
    dr += [L([(.0, 0), (.012, 0), (.012, .05), (0, .052)], (cx + w / 2 - .052, y + .055, cz + k), M_STEEL, (0, 90, 0), 14) for k in (-.24, -.08, .08, .24)]
    dr += [B((.09, .03, .06), (cx - w / 2 + .02, y - .03, cz + k), M_CAST, .004) for k in (-.25, .25)]
    dx, dz = cx + .02, cz + .10
    dr += [L([(0, 0), (.062, 0), (.062, .004), (.055, .007), (0, .007)], (dx, y - .035, dz), M_BRASS, FRONT, 40), B((.004, .004, .010), (dx, y - .043, dz + .056), M_CAST, 0)]
    dial = [L([(0, 0), (.046, 0), (.046, .010), (.040, .014), (.022, .016), (.020, .032), (.016, .036), (0, .036)], (dx, y - .042, dz), M_CAST, FRONT, 48)]
    for i in range(50):
        a = math.tau * i / 50; r = .0425; l = .006 if i % 5 == 0 else .0035
        dial.append(B((.0008, .0006, l), (dx + math.sin(a) * (r - l / 2), y - .0535, dz + math.cos(a) * (r - l / 2)), M_IVORY, 0, (0, math.degrees(a), 0)))
    for i in range(24):
        a = math.tau * i / 24; dial.append(B((.002, .016, .002), (dx + math.sin(a) * .0205, y - .068, dz + math.cos(a) * .0205), M_CAST, 0, (0, math.degrees(a), 0)))
    hx, hz = cx + .02, cz - .10
    wheel = [L([(0, 0), (.022, 0), (.020, .02), (.014, .024), (.014, .045), (0, .047)], (hx, y - .035, hz), M_BRASS, FRONT, 24)]
    for i in range(3):
        a = math.tau * i / 3; d = Vector((math.sin(a), 0, math.cos(a))); c = Vector((hx, y - .066, hz))
        wheel += [tube([c, c + d * .075], [.0075, .0055], M_STEEL, 10), L([(0, -.011), (.008, -.008), (.011, 0), (.008, .008), (0, .011)], c + d * .080, M_STEEL, (0, 0, 0), 12)]
    door = pivot("Door", (-w / 2 - .005, y - .035, cz), dr, [pivot("Dial", (dx, y - .042, dz), dial), pivot("Wheel", (hx, y - .035, hz), wheel)])
    return prop("safe", o, [door, slot(1, (-.10, .02, z0 + t + .004)), slot(2, (.12, .0, z0 + t + .004)), slot(3, (0, .06, z0 + .508))])


def dresser():
    W, D, H = 1.02, .50, .92
    o = [B((W + .06, D + .05, .03), (0, -.01, H - .015), M_WAL2, .008), B((W + .03, D + .02, .018), (0, -.005, H - .038), M_WAL, .005), B((.03, D, H - .14), (-W / 2 + .015, 0, .09 + (H - .14) / 2), M_WAL, .004), B((.03, D, H - .14), (W / 2 - .015, 0, .09 + (H - .14) / 2), M_WAL, .004), B((W - .04, .014, H - .14), (0, D / 2 - .007, .09 + (H - .14) / 2), M_PINE, 0)]
    o += [B((W, D, .03), (0, 0, .105), M_WAL, .004), B((W + .02, .025, .05), (0, -D / 2 - .002, .105), M_WAL, .006)]
    o += [L([(0, 0), (.018, 0), (.026, .02), (.022, .05), (.034, .08), (0, .09)], (x * (W / 2 - .05), y * (D / 2 - .05), 0), M_WAL, seg=16) for x in (-1, 1) for y in (-1, 1)]
    zs = ((.245, .22), (.485, .22), (.715, .20))
    for z, h in zs: o.append(B((W - .05, .04, .02), (0, -D / 2 + .03, z + h / 2 + .011), M_WAL, .003))
    o += [B((.56, .02, .5), (0, D / 2 - .05, H + .33), M_WAL, .008), B((.48, .006, .42), (0, D / 2 - .064, H + .33), M_STEEL, .002)] + [tube([(s * .30, D / 2 - .05, H), (s * .30, D / 2 - .05, H + .40)], .013, M_WAL, 10) for s in (-1, 1)]
    o += [L([(0, 0), (.05, .0), (.052, .004), (0, .005)], (.36, -.06, H), M_IVORY, seg=22), L([(.0, 0), (.02, 0), (.026, .02), (.02, .05), (.008, .06), (.008, .08), (.012, .082), (0, .085)], (-.37, .0, H), M_PANE, seg=16)]
    ds = [drawer("Drawer%d" % (i + 1), W - .065, D - .05, h, (0, -D / 2 - .004, z), M_WAL2, -1, 2, i == 2, i + 1) for i, (z, h) in enumerate(reversed(zs))]
    return prop("dresser", o, ds)


def clerk_desk():
    W, D = 1.5, .78
    o = [B((W, D, .035), (0, 0, .765), M_WAL2, .008), B((W - .03, D - .03, .018), (0, 0, .74), M_WAL, .004), B((1.18, .50, .003), (0, 0, .784), M_RED_VELVET, .001)]
    for s in (-1, 1):
        x = s * .54
        o += [B((.02, D - .1, .66), (x - .19, 0, .40), M_WAL, .003), B((.02, D - .1, .66), (x + .19, 0, .40), M_WAL, .003), B((.38, .014, .66), (x, -D / 2 + .057, .40), M_WAL, .003), B((.40, D - .08, .05), (x, 0, .045), M_WAL, .006), B((.30, .008, .50), (x, -D / 2 + .048, .40), M_WAL2, .004)]
        for k in range(3): o.append(B((.36, .03, .014), (x, D / 2 - .066, .295 + k * .22), M_WAL, .002))
    o += [B((.72, .018, .46), (0, -D / 2 + .06, .5), M_WAL, .003), B((.60, .008, .34), (0, -D / 2 + .049, .5), M_WAL2, .004)]
    for k in range(4): o.append(B((.21, .3, .0012), (.2 + rnd.uniform(-.05, .05), rnd.uniform(-.1, .1), .787 + k * .0015), M_PAPER, 0, (0, 0, rnd.uniform(-28, 28))))
    o += [B((.24, .32, .012), (-.3, .05, .792), M_LEATHER, .002), B((.225, .31, .026), (-.3, .05, .811), M_PAPER, .001), B((.24, .32, .010), (-.3, .05, .829), M_LEATHER, .002), B((.012, .32, .044), (-.415, .05, .808), M_LEATHER, .004)]
    o += [L([(0, 0), (.032, 0), (.034, .006), (.034, .032), (.022, .040), (.014, .043), (.014, .052), (.010, .052), (.010, .03), (0, .028)], (.52, .1, .783), M_PANE, seg=20), tube([(.52, .1, .80), (.545, .115, .90), (.58, .135, 1.0)], [.0015, .002, .001], M_IVORY, 6), sheet(lambda u, v: Vector((.547 + .036 * v + .012 * (u - .5) * math.sin(math.pi * v), .116 + .021 * v + .022 * (u - .5) * math.sin(math.pi * v) ** .6, .905 + .10 * v)), 4, 10, M_IVORY, (1, 1), .0004)]
    ds = []
    for si, s in enumerate((-1, 1)):
        for k in range(3): ds.append(drawer("Drawer%d" % (si * 3 + k + 1), .355, D - .16, .20, (s * .54, D / 2 - .052, .625 - k * .22), M_WAL2, 1, 1, k == 0, si * 3 + k + 1))
    return prop("clerk_desk", o, ds)


def leaf(w, h, t, mat, inner, glass=False):
    """Frame and panels of a cupboard or room door, from the origin along +x, face to -y."""
    s = min(.10, w * .2); o = [B((s, t, h), (s / 2, 0, h / 2), mat, .004), B((s, t, h), (w - s / 2, 0, h / 2), mat, .004)]
    return o


def cupboard():
    W, D, H = 1.0, .42, 1.78
    o = [B((.024, D, H - .1), (s * (W / 2 - .012), 0, .05 + (H - .1) / 2 + .02), M_PAINT, .004) for s in (-1, 1)] + [B((W, .014, H - .1), (0, D / 2 - .007, .07 + (H - .1) / 2), M_PINE, 0), B((W + .07, D + .06, .035), (0, -.01, H), M_PAINT, .010), B((W + .03, D + .025, .03), (0, -.005, H - .03), M_PAINT, .006), B((W, D, .09), (0, 0, .045), M_PAINT, .005)]
    for z in (.10, .52, .92, 1.32): o.append(B((W - .05, D - .03, .020), (0, .005, z), M_PINE, .002))
    o += [B((W - .05, .02, .05), (0, -D / 2 + .012, H - .07), M_PAINT, .002)]
    for i in range(3): o.append(L([(0, 0), (.055, 0), (.058, .02), (.058, .12), (.042, .145), (.044, .15), (.044, .165), (0, .168)], (-.36 + i * .14, .06, 1.33), [M_IVORY, M_CLAY, M_IVORY][i], seg=20))
    for i in range(5): o.append(L([(0, 0), (.06, .0), (.10, .012), (.105, .016), (.06, .006), (0, .005)], (.26, .03, .93 + i * .007), M_IVORY, seg=26))
    for i in range(3): o.append(L([(0, 0), (.030, 0), (.034, .002), (.038, .075), (.034, .075), (.030, .006), (0, .006)], (-.38 + i * .09, .02, .93), M_IVORY, seg=18))
    o += [B((.20, .16, .10), (.30, .04, .16), M_PINE, .004), L([(0, 0), (.09, 0), (.095, .01), (.095, .16), (.08, .165), (0, .165)], (-.30, .03, .11), M_CAST, seg=24), L([(0, 0), (.075, 0), (.077, .10), (.072, .10), (.07, .006), (0, .006)], (.30, .05, 1.33), M_STEEL, seg=22)]
    dw = W / 2 - .026; dh = H - .20; z0 = .10; y = -D / 2 - .010; ds = []
    for s, n in ((-1, "DoorL"), (1, "DoorR")):
        hx = s * (W / 2 - .024); c = hx - s * dw / 2; st = .075
        d = [B((st, .022, dh), (c + k * (dw / 2 - st / 2), y, z0 + dh / 2), M_PAINT, .003) for k in (-1, 1)] + [B((dw, .021, st), (c, y, z0 + q), M_PAINT, .003) for q in (st / 2, dh * .46, dh - st / 2)]
        d += [B((dw - 2 * st + .02, .010, dh * .46 - st), (c, y + .002, z0 + dh * .23 + st * .25), M_PAINT, .002), B((dw - 2 * st + .02, .010, dh * .54 - st * 1.2), (c, y + .002, z0 + dh * .73), M_PAINT, .002)]
        d += [knob((hx - s * (dw - .035), y - .011, z0 + dh * .5), .015)] + [L([(0, 0), (.006, 0), (.006, .07), (0, .07)], (hx, y - .010, z0 + q), M_IRON, seg=10) for q in (.18, dh - .25)]
        ds.append(pivot(n, (hx, y - .010, 0), d))
    return prop("cupboard", o, ds + [slot(1, (0, 0, .932)), slot(2, (.05, .0, .532)), slot(3, (.02, .02, .112))])


def wardrobe():
    W, D, H = 1.2, .56, 2.08
    o = [B((.028, D, H - .16), (s * (W / 2 - .014), 0, .14 + (H - .16) / 2), M_WAL, .004) for s in (-1, 1)] + [B((W, .014, H - .16), (0, D / 2 - .007, .14 + (H - .16) / 2), M_PINE, 0), B((W + .13, D + .09, .045), (0, -.015, H + .02), M_WAL2, .012), B((W + .07, D + .05, .05), (0, -.01, H - .02), M_WAL, .014), B((W + .06, D + .04, .14), (0, -.01, .07), M_WAL, .010), B((W - .05, D - .03, .02), (0, .0, .15), M_PINE, .002), B((W - .05, D - .03, .02), (0, .005, H - .25), M_PINE, .002)]
    o += [tube([(-W / 2 + .02, .02, H - .34), (W / 2 - .02, .02, H - .34)], .013, M_BRASS, 12)]
    for x, m, h, sw in ((-.30, M_CLOTH, 1.05, .1), (-.10, M_CLOTH2, 1.18, .9), (.12, M_DUSTER, 1.28, 2.0)):
        def f(u, v, x=x, h=h, sw=sw):
            a = math.tau * u; sh = .07 + .13 * min(1, v * 5) ** .6; fold = 1 + .16 * math.sin(a * 5 + sw * 9) * v + .08 * math.sin(a * 9 + sw)
            return Vector((x + math.cos(a) * .055 * fold * (.6 + .5 * v), .02 + math.sin(a) * sh * fold ** .5, H - .40 - h * v + .03 * math.sin(a * 3 + sw) * v))
        o += [sheet(f, 40, 16, m, (1.4, 1.6), .004), tube([(x, .02, H - .40), (x, .02, H - .345), (x, .035, H - .325), (x, .02, H - .318)], .0025, M_IRON, 6)]
    for k in (0, 1): o += boot(Matrix.Translation((.30 + k * .13, .02, .172)) @ Matrix.Rotation(.12 - .3 * k, 4, "Z"))
    dw = W / 2 - .03; dh = H - .24; z0 = .165; y = -D / 2 - .012; ds = []
    for s, n in ((-1, "DoorL"), (1, "DoorR")):
        hx = s * (W / 2 - .026); c = hx - s * dw / 2; st = .09
        d = [B((st, .026, dh), (c + k * (dw / 2 - st / 2), y, z0 + dh / 2), M_WAL2, .004) for k in (-1, 1)] + [B((dw, .025, st), (c, y, z0 + q), M_WAL2, .004) for q in (st / 2, dh * .36, dh - st / 2)]
        d += [B((dw - 2 * st + .02, .012, dh * .36 - st), (c, y + .003, z0 + dh * .18 + st * .25), M_WAL, .003), B((dw - 2 * st + .02, .012, dh * .64 - st * 1.2), (c, y + .003, z0 + dh * .68), M_WAL, .003), B((dw - 2 * st - .06, .014, dh * .64 - st * 1.2 - .1), (c, y - .001, z0 + dh * .68), M_WAL, .008), B((dw - 2 * st - .06, .014, dh * .36 - st - .1), (c, y - .001, z0 + dh * .18 + st * .25), M_WAL, .008)]
        d += [knob((hx - s * (dw - .04), y - .013, z0 + dh * .52), .016)]
        ds.append(pivot(n, (hx, y - .012, 0), d))
    return prop("wardrobe", o, ds + [slot(1, (-.05, .0, H - .238)), slot(2, (-.22, -.06, .162))])


def trunk():
    W, D, H = .88, .48, .40; t = .018
    o = box5(W, D, H, (0, 0, .02), t, M_HIDE2, M_PINE) + [B((W - 2 * t - .002, D - 2 * t - .002, .003), (0, 0, .02 + t + .001), M_PAPER, 0)]
    for x in (-.26, .26):
        for s in (-1, 1): o.append(B((.05, .012, H), (x, s * (D / 2 + .005), .02 + H / 2), M_PINE, .003))
        o.append(B((.05, D + .02, .014), (x, 0, .014), M_PINE, .003))
    for x in (-1, 1):
        for y in (-1, 1): o += [B((.055, .005, H + .002), (x * (W / 2 - .026), y * (D / 2 + .002), .02 + H / 2), M_IRON, .001), B((.005, .055, H + .002), (x * (W / 2 + .002), y * (D / 2 - .026), .02 + H / 2), M_IRON, .001)]
        o += [B((.012, .05, .03), (x * (W / 2 + .006), y, .25), M_BRASS, .003) for y in (-.09, .09)] + [tube([(x * (W / 2 + .012), -.10, .25), (x * (W / 2 + .030), -.06, .235), (x * (W / 2 + .034), 0, .23), (x * (W / 2 + .030), .06, .235), (x * (W / 2 + .012), .10, .25)], .009, M_HIDE, 8)]
    o += [B((.10, .006, .11), (0, -D / 2 - .004, .36), M_BRASS, .003)] + escutcheon((0, -D / 2 - .008, .35))
    top = .02 + H; f = lambda u, v: Vector((-W / 2 - .003 + (W + .006) * u, -D / 2 - .003 + (D + .006) * v, top + .006 + .13 * math.sin(math.pi * v) ** .7))
    lid = [sheet(f, 8, 18, M_HIDE2, (.9, .7), .014), B((W, .016, .04), (0, -D / 2 + .008, top + .020), M_PINE, .002), B((W, .016, .04), (0, D / 2 - .008, top + .020), M_PINE, .002)]
    for s in (-1, 1): lid.append(sheet(lambda u, v, s=s: Vector((s * (W / 2 - .006), -D / 2 + D * u, top + v * (.006 + .125 * math.sin(math.pi * u) ** .7))), 16, 3, M_HIDE2, (.5, .15), .012))
    for x in (-.26, .26, 0, -W / 2 + .02, W / 2 - .02):
        lid.append(sheet(lambda u, v, x=x: Vector((x - .024 + .048 * u, -D / 2 - .010 + (D + .02) * v, top + .012 + .134 * math.sin(math.pi * v) ** .7)), 2, 18, M_PINE if abs(x) < .3 else M_IRON, (.06, .6), .008))
    lid += [B((.045, .009, .07), (0, -D / 2 - .010, top - .008), M_BRASS, .003)]
    return prop("trunk", o, [pivot("Lid", (0, D / 2, top), lid), slot(1, (-.24, .02, .045)), slot(2, (.05, .0, .045)), slot(3, (.27, -.03, .045))])


def cash_register():
    o = [B((.48, .42, .025), (0, 0, .0125), M_WAL, .006), B((.46, .014, .12), (0, .193, .085), M_BRASS, .002), B((.016, .39, .13), (-.222, 0, .085), M_BRASS, .004), B((.016, .39, .13), (.222, 0, .085), M_BRASS, .004), B((.46, .40, .012), (0, 0, .152), M_BRASS, .004)]
    side = [(-.19, .158), (-.17, .20), (-.05, .32), (-.02, .42), (.0, .50), (.16, .50), (.185, .42), (.19, .158)]
    bm = bmesh.new(); A = [bm.verts.new((-.205, y, z)) for y, z in side]; C = [bm.verts.new((.205, y, z)) for y, z in side]; n = len(side)
    for i in range(n): bm.faces.new((A[i], A[(i + 1) % n], C[(i + 1) % n], C[i]))
    bm.faces.new(A[::-1]); bm.faces.new(C); bmesh.ops.recalc_face_normals(bm, faces=bm.faces[:]); bmesh.ops.bevel(bm, geom=[e for e in bm.edges if e.calc_face_angle(0) > .3], offset=.008, segments=2, affect="EDGES"); box_uv(bm, 1)
    o.append(new_obj("case", bm, M_BRASS))
    for r in range(4):       # four banks of keys climbing the slope
        for k in range(7):
            x = -.15 + k * .05; y, z = -.165 + r * .030, .222 + r * .030
            o += [tube([(x, y + .02, z - .015), (x, y - .012, z + .012)], .0032, M_STEEL, 6), L([(0, 0), (.0125, 0), (.0130, .002), (.0115, .0045), (0, .0045)], (x, y - .014, z + .013), M_IVORY, (38, 0, 0), 16), L([(0, .0046), (.0135, .003), (.0135, 0)], (x, y - .0135, z + .0125), M_STEEL, (38, 0, 0), 16)]
    o += [B((.36, .05, .012), (0, .07, .505), M_BRASS, .003), B((.36, .010, .10), (0, .10, .555), M_BRASS, .003), B((.38, .07, .012), (0, .072, .608), M_BRASS, .004)] + [B((.014, .066, .10), (s * .183, .072, .555), M_BRASS, .003) for s in (-1, 1)]
    o += [L([(.0, 0), (.010, .004), (.016, .02), (.006, .036), (.010, .046), (0, .056)], (s * .183, .072, .612), M_BRASS, seg=14) for s in (-1, 1)]
    o += [tube([(.205, .06, .32), (.25, .06, .32), (.262, .05, .33), (.262, -.05, .40)], .007, M_STEEL, 8), L([(0, 0), (.012, .002), (.016, .02), (.012, .038), (0, .04)], (.262, -.05, .395), M_WAL, (30, 0, 0), 14)]
    d = [B((.42, .014, .112), (0, -.200, .086), M_WAL2, .004), B((.36, .006, .06), (0, -.208, .086), M_WAL, .003), knob((0, -.210, .086), .012)] + box5(.40, .36, .08, (0, -.012, .034), .008, M_PINE)
    d += [B((.006, .34, .06), (x, -.012, .07), M_PINE, 0) for x in (-.12, -.04, .04, .12)] + [B((.38, .006, .06), (0, .03, .07), M_PINE, 0)]
    dp = pivot("Drawer", (0, -.207, .086), d)
    s1 = slot(1, (0, 0, 0)); s1.parent = dp; s1.location = (.08, .12, -.040); s2 = slot(2, (0, 0, 0)); s2.parent = dp; s2.location = (-.08, .12, -.040)
    fl = pivot("Flag", (0, .072, .505), [B((.11, .002, .072), (0, .072, .552), M_IVORY, .0005), B((.085, .001, .020), (0, .0705, .560), M_LEATHER, 0), B((.006, .002, .03), (0, .072, .51), M_STEEL, 0)])
    return prop("cash_register", o, [dp, fl])


def stove():
    body = lathe("body", [(0, .20), (.2, .2), (.24, .24), (.25, .3), (.22, .34), (.27, .40), (.30, .46), (.325, .62), (.3, .78), (.24, .86), (.21, .9), (.24, .93), (.25, .97), (.2, 1.0), (.1, 1.04), (.11, 1.06), (0, 1.09)], M_CAST, 36)
    cut = block("cut", (.20, .30, .19), (0, -.30, .60), M_SOOT, 0); m = body.modifiers.new("hole", "BOOLEAN"); m.object = cut; m.operation = "DIFFERENCE"; m.solver = "EXACT"
    bpy.context.view_layer.update(); apply_mods(body); bpy.data.objects.remove(cut)
    for f in body.data.polygons: f.use_smooth = True
    inner = lathe("pot", [(0, .47), (.20, .47), (.27, .52), (.285, .62), (.26, .76), (.10, .86), (0, .87)], M_SOOT, 28); ic = block("cut2", (.20, .30, .19), (0, -.30, .60), M_SOOT, 0); m = inner.modifiers.new("hole", "BOOLEAN"); m.object = ic; m.operation = "DIFFERENCE"; m.solver = "EXACT"
    bpy.context.view_layer.update(); apply_mods(inner); bpy.data.objects.remove(ic); inner.data.flip_normals()
    o = [body, inner]
    for z, r in ((.44, .295), (.80, .292)): o.append(L([(r - .01, -.012), (r + .018, 0), (r - .01, .012)], (0, 0, z), M_STEEL, seg=36))
    for i in range(3):
        a = math.tau * i / 3 + math.pi / 2 + .0; c, s = math.cos(a), math.sin(a); o.append(tube([(c * .19, s * .19, .25), (c * .27, s * .27, .16), (c * .25, s * .25, .07), (c * .32, s * .32, .012)], [.026, .020, .017, .024], M_CAST, 10))
    o += [B((.95, .95, .03), (0, 0, .015), M_STONE, .006), tube([(0, .1, 1.0), (0, .1, 3.12)], .075, M_CAST, 22)] + [L([(.074, -.018), (.088, 0), (.074, .018)], (0, .1, z), M_CAST, seg=22) for z in (1.5, 2.3, 3.08)]
    # frame round the mouth, ash and burnt ends on the grate
    o += [B((.24, .05, .022), (0, -.312, .60 + s * .104), M_CAST, .004) for s in (-1, 1)] + [B((.022, .05, .23), (s * .11, -.312, .60), M_CAST, .004) for s in (-1, 1)]
    o += [sheet(lambda u, v: Vector((-.2 + .4 * u, -.2 + .4 * v, .485 + .02 * noise.noise(Vector((u * 7, v * 7, 3))) + .03 * math.sin(math.pi * u) * math.sin(math.pi * v))), 14, 14, M_ASH, (.5, .5))]
    for i in range(5): a = i * 1.3; o.append(tube([(-.10 * math.cos(a), -.03 - .08 * math.sin(a), .505 + .012 * i), (.10 * math.cos(a), -.03 + .08 * math.sin(a), .515 + .012 * i)], [.016, .021], M_SOOT, 8))
    o += [B((.11, .03, .06), (0, -.245, .27), M_CAST, .004), knob((0, -.262, .27), .010, M_STEEL)]
    y = -.345; d = [B((.226, .022, .216), (0, y, .60), M_CAST, .008), B((.17, .010, .15), (0, y - .012, .60), M_CAST, .006)] + [L([(0, 0), (.011, 0), (.011, .23), (0, .23)], (-.118, y - .002, .485), M_CAST, seg=12)]
    d += [B((.10, .004, .010), (0, y - .018, .60 + k * .028), M_SOOT, 0) for k in (-1, 0, 1)] + [tube([(.085, y - .008, .60), (.085, y - .040, .60)], .005, M_STEEL, 8), tube([(.085, y - .042, .565), (.088, y - .046, .60), (.085, y - .042, .635)], [.004, .009, .004], M_STEEL, 10)]
    return prop("stove", o, [pivot("Door", (-.118, y, .60), d), slot(1, (0, -.16, .52))])


def boot(m):
    """A riding boot standing at the origin, toe to -y, put where `m` says."""
    def sh(u, v):
        a = math.tau * u; t = v
        if t < .45:      # foot: from the sole up over the instep
            k = t / .45; w = .043 * (1 - .10 * k); L0 = .145 * (1 - .52 * k ** 1.6); y0 = -.055 * (1 - k ** 1.4)
            return Vector((math.cos(a) * w * (1.0 - .18 * max(0, -math.sin(a)) ** 3), y0 + math.sin(a) * L0 * (1 if math.sin(a) < 0 else .55), .016 + .105 * k))
        k = (t - .45) / .55; r = .046 + .014 * math.sin(k * 2.4) + .004 * math.sin(k * 17 + a) * (1 - k)
        return Vector((math.cos(a) * r, .002 + math.sin(a) * r * 1.12, .121 + .20 * k + .018 * k * abs(math.sin(a))))
    o = [sheet(sh, 30, 26, M_BOOT, (.4, .5), .004), sheet(lambda u, v: Vector((math.cos(math.tau * u) * .047 * v, -.055 + math.sin(math.tau * u) * v * (.150 if math.sin(math.tau * u) < 0 else .083), .014)), 26, 3, M_HIDE2, (.2, .2), .009), B((.066, .062, .024), (0, .008, .0), M_HIDE2, .006), B((.02, .004, .05), (0, .060, .335), M_HIDE, .002)]
    for q in o: q.matrix_world = m @ (Matrix.Translation(q.location) @ q.rotation_euler.to_matrix().to_4x4())
    return o


def coat(pts_fn, mat, nu=40, nv=30, uv=(1.2, 1.4)): return sheet(pts_fn, nu, nv, mat, uv, .006)


def satchel():
    W, H, D = .34, .25, .11
    def f(u, v):
        a = math.tau * u; t = v; r = 1 - .10 * abs(2 * t - 1) ** 3; bul = 1 + .10 * math.sin(math.pi * t); se = lambda c, p: math.copysign(abs(c) ** p, c)
        return Vector((se(math.cos(a), .35) * W / 2 * r, se(math.sin(a), .55) * D / 2 * bul * r + .004 * noise.noise(Vector((u * 9, t * 5, 1))), .006 + H * t))
    o = [sheet(f, 44, 14, M_HIDE, (1.2, .5), .005), B((W * .86, D * .8, .008), (0, 0, .008), M_HIDE, .003), B((W * .84, D * .7, .004), (0, 0, H * .35), M_SOOT, 0)]
    o += [tube([(s * W * .47, 0, H * .9) if k == 0 else (s * W * (.47 + .10 * math.sin(k * .8)), .05 + .035 * k, max(.012, H * .9 - .075 * k)) for k in range(5)], .008, M_HIDE, 8) for s in (-1, 1)]
    fl = lambda u, v: Vector((-W * .47 + W * .94 * u, D * .42 - (D * .98) * min(1, v * 2.2) - .010 * math.sin(math.pi * u) * (v > .4), H + .010 + .014 * math.sin(min(1, v * 2.2) * math.pi) - max(0, v - .42) * .27 * (1 - .25 * abs(2 * u - 1) ** 3)))
    flap = [sheet(fl, 20, 22, M_HIDE, (1.0, .8), .006)] + [B((.026, .008, .06), (x, -D * .60, H - .10), M_HIDE2, .002) for x in (-.08, .08)] + [B((.032, .006, .026), (x, -D * .64, H - .115), M_BRASS, .002) for x in (-.08, .08)]
    return prop("satchel", o, [pivot("Flap", (0, D * .42, H + .008), flap), slot(1, (-.05, 0, H * .42)), slot(2, (.07, 0, H * .42))])


def coat_heap():
    """A man's length of ash with his coat fallen in on it, his boots at one end and his hat at the other."""
    N = lambda x, y, s=0: noise.noise(Vector((x, y, s)))
    def ash(u, v):
        x, y = (u - .5) * 2.1, (v - .5) * 1.25; r = math.sqrt((x / 1.0) ** 2 + (y / .60) ** 2) * (1 + .22 * N(x * 2.1, y * 2.1, 4))
        return Vector((x, y, -.012 + .085 * max(0, 1 - r) ** .7 + .012 * N(x * 9, y * 9, 2) * max(0, 1 - r)))
    body = lambda x, y: .15 * math.exp(-(y / .20) ** 2) * (math.exp(-((x + .25) / .30) ** 2) + .55 * math.exp(-((x - .32) / .34) ** 2)) 
    def base(u, v):
        x, y = -.62 + 1.20 * u, (v - .5) * (.86 + .10 * math.sin(u * 5)); w = .030 * N(x * 5, y * 5, 7) + .018 * math.sin(y * 26 + x * 5 + 3 * N(x * 3, y * 3))
        return Vector((x + .03 * N(y * 4, x, 3), y + .04 * N(x * 4, 5), .040 + body(x, y) + abs(w) * (.6 + body(x, y) * 3)))
    o = [sheet(ash, 60, 40, M_ASH, (2.1, 1.25)), coat(base, M_DUSTER, 60, 44, (1.6, 1.2))]
    for s in (-1, 1):      # empty sleeves
        p = [Vector((-.42, s * .34, .085)), Vector((-.30, s * .50, .055)), Vector((-.10, s * .60, .045)), Vector((.12, s * .54, .040))]
        def sl(u, v, p=p, s=s):
            t = v * 3; i = min(2, int(t)); q = p[i].lerp(p[i + 1], t - i); a = math.tau * u; k = 1 + .22 * math.sin(v * 22 + a * 2)
            d = (p[i + 1] - p[i]).normalized(); n = Vector((-d.y, d.x, 0)); return q + n * math.cos(a) * .070 * k + Vector((0, 0, max(-.030, math.sin(a) * .030 * k)))
        o.append(sheet(sl, 20, 26, M_DUSTER, (.4, .8), .004))
        o += boot(Matrix.Translation((1.02, s * .17, .055)) @ Matrix.Rotation(s * .32, 4, "Z") @ Matrix.Rotation(-math.pi / 2 + .08, 4, "Y") @ Matrix.Rotation(math.pi / 2 + s * .75, 4, "Z"))
    hat = [L([(.078, .012), (.080, .06), (.074, .095), (.045, .118), (.015, .106), (0, .100)], (-.86, .16, .03), M_FELT, (12, -14, 0), 32), sheet(lambda u, v: Vector((-.86, .16, .030)) + Matrix.Rotation(math.radians(-14), 3, "Y") @ Vector((math.cos(math.tau * u) * (.078 + .085 * v), math.sin(math.tau * u) * (.078 + .10 * v), .014 + .030 * abs(math.sin(math.tau * u)) ** 2 * v * v)), 40, 6, M_FELT, (1, .3), .005), L([(.0805, .014), (.0815, .030), (.080, .034)], (-.86, .16, .03), M_LEATHER, (12, -14, 0), 32)]
    o += hat + [tube([(-.02 + math.cos(a) * .16, math.sin(a) * .30, .085 + .10 * math.exp(-(math.sin(a) * 1.5) ** 2)) for a in [math.tau * i / 28 for i in range(28)]], .010, M_HIDE, 8, True)]
    def front(u, v):       # the breast of the coat, folded back when he is searched
        x, y = -.50 + .50 * u, .02 - .33 * v; w = .022 * N(x * 6, y * 6, 11) + .010 * math.sin(x * 24 + y * 7)
        return Vector((x, y, .072 + body(x, y) + abs(w)))
    return prop("coat_heap", o, [pivot("Flap", (-.25, .02, .215), [coat(front, M_DUSTER, 26, 18, (.7, .5))] + [L([(0, 0), (.011, 0), (.010, .003), (0, .003)], (-.42 + i * .12, .000, .085 + body(-.42 + i * .12, 0) + .012), M_BRASS, seg=12) for i in range(4)]), slot(1, (-.30, -.10, .195)), slot(2, (-.10, -.12, .165))])


def door_leaf(name, w, h, glass, mat, mat2):
    t = .040; st = .11; o = []
    mid = 1.0 if h > 2.2 else .92; rails = [(.0, .20), (mid - .07, .14), (h - .13, .13)]
    o += [B((st, t, h), (st / 2 + .004, 0, h / 2), mat, .004), B((st, t, h), (w - st / 2 - .004, 0, h / 2), mat, .004)] + [B((w - 2 * st + .004, t - .002, k), (w / 2, 0, z + k / 2), mat, .004) for z, k in rails]
    pw = w - 2 * st
    def panel(z0, z1, gl):
        c = (z0 + z1) / 2
        if gl:
            q = [B((pw + .01, .006, z1 - z0 + .01), (w / 2, 0, c), M_PANE, 0)]
            q += [B((.022, .026, z1 - z0), (w / 2, 0, c), mat, .003), B((pw, .026, .022), (w / 2, 0, z0 + (z1 - z0) * .5), mat, .003)]
        else:
            q = [B((pw + .01, .014, z1 - z0 + .01), (w / 2, 0, c), mat2, 0)] + [B((pw - .05, .028, z1 - z0 - .05), (w / 2, 0, c), mat2, .009)]
        fr = [B((pw, .032, .014), (w / 2, 0, z), mat, .004) for z in (z0 + .006, z1 - .006)] + [B((.014, .032, z1 - z0), (x, 0, c), mat, .004) for x in (st + .010, w - st - .010)]
        return q + fr
    o += panel(.20, mid - .07, False) + panel(mid + .07, h - .13, glass)
    kx = w - .058; kz = 1.02
    for s in (-1, 1):
        o += [B((.045, .006, .17), (kx, s * (t / 2 + .002), kz - .02), M_BRASS, .003), L([(0, 0), (.014, 0), (.010, .012), (.010, .026), (.026, .034), (.030, .046), (.024, .058), (0, .062)], (kx, s * (t / 2 + .004), kz), M_BRASS, (90 if s < 0 else -90, 0, 0), 24), B((.004, .002, .014), (kx, s * (t / 2 + .006), kz - .062), M_SOOT, 0)]
    o += [B((.006, .022, .11), (w - .003, 0, kz), M_BRASS, .001)] + [L([(0, 0), (.008, 0), (.008, .10), (0, .10)], (.0, t / 2 + .006, z), M_BRASS, seg=12) for z in (.22, h * .5, h - .32)]
    return prop(name, o)


def keys():
    def one(name, mat, l, bow):
        o = [tube([(math.cos(math.tau * i / 24) * bow, 0, -bow * .9 + math.sin(math.tau * i / 24) * bow * .8) for i in range(24)], .0026, mat, 8, True), tube([(0, 0, -bow * 1.7), (0, 0, -l)], .0030, mat, 10), L([(.003, -.003), (.0052, 0), (.003, .003)], (0, 0, -bow * 1.9), mat, seg=12), B((.013, .0026, .006), (.008, 0, -l + .006), mat, .0004), B((.009, .0026, .005), (.006, 0, -l + .016), mat, .0004), B((.003, .0028, .003), (.0135, 0, -l + .011), mat, .0002)]
        return prop(name, o)
    return [one("key_iron", M_IRON, .085, .014), one("key_brass", M_BRASS, .062, .011)]


def coin(at, rot=(0, 0, 0)):
    return L([(0, .0002), (.0155, .0002), (.0172, 0), (.0190, 0), (.0190, .0026), (.0172, .0026), (.0155, .0022), (0, .0024)], at, M_SILVER, rot, 26)


def coins(name, n, spread):
    o = []
    for i in range(n):
        if i < n * .55: k = i // 5; o.append(coin((rnd.uniform(-.0015, .0015) + (k % 3 - 1) * .043, rnd.uniform(-.0015, .0015) + (k // 3) * .041 - .02, .0001 + (i % 5) * .0027), (0, 0, rnd.uniform(0, 90))))
        else: a = rnd.uniform(0, 6.28); r = rnd.uniform(.5, 1) * spread; o.append(coin((math.cos(a) * r, math.sin(a) * r * .8, .0015 + .002 * (i % 2)), (rnd.uniform(-9, 9), rnd.uniform(-9, 9), 0)))
    return prop(name, o)


def letters():
    o = [B((.15, .095, .0028), (rnd.uniform(-.004, .004), rnd.uniform(-.003, .003), .002 + i * .0030), M_PAPER, .0006, (0, 0, rnd.uniform(-5, 5))) for i in range(6)]
    o += [B((.007, .100, .021), (0, 0, .0105), M_RED_VELVET, .001), B((.156, .007, .021), (0, 0, .0105), M_RED_VELVET, .001)] + [tube([(0, 0, .021), (s * .012, .010, .029), (s * .024, .004, .026), (s * .012, -.004, .023), (0, 0, .021)], .0022, M_RED_VELVET, 6) for s in (-1, 1)]
    return prop("letters", o)


def nosebag():
    def f(u, v):
        a = math.tau * u; r = .105 + .035 * math.sin(math.pi * min(1, v * 1.15)) + .008 * math.sin(a * 6 + v * 9) * v
        return Vector((math.cos(a) * r, math.sin(a) * r * .86, .20 * v + .012 * math.sin(a * 3) * v))
    o = [sheet(f, 36, 12, M_SACK, (1, .4), .005), B((.17, .15, .01), (0, 0, .006), M_SACK, .004), sheet(lambda u, v: Vector((math.cos(math.tau * u) * .122 * v, math.sin(math.tau * u) * .105 * v, .155 + .030 * (1 - v * v) + .004 * noise.noise(Vector((u * 30, v * 20, 0))))), 32, 10, M_OATS, (.5, .3))]
    return prop("feed_sack", o)


def oats_hand():
    return prop("oats", [sheet(lambda u, v: Vector((math.cos(math.tau * u) * .036 * v, math.sin(math.tau * u) * .046 * v, .016 * (1 - v ** 2.2) + .0025 * noise.noise(Vector((u * 40, v * 24, 0))))), 28, 9, M_OATS, (.16, .1))] + [B((.006, .0026, .0022), (rnd.gauss(0, .015), rnd.gauss(0, .019), .012), M_OATS, .0006, (rnd.uniform(-30, 30), rnd.uniform(-30, 30), rnd.uniform(0, 180))) for i in range(40)])


def brush():
    def f(u, v):
        a = math.tau * u; s = math.sin(math.pi * v) ** .35 if 0 < v < 1 else 0
        return Vector((math.cos(a) * .040 * s, -.095 + .19 * v, .022 + math.sin(a) * (.013 if math.sin(a) > 0 else .005) * s))
    o = [sheet(f, 28, 22, M_WAL2, (.3, .3)), sheet(lambda u, v: Vector((math.cos(math.tau * u) * .0415 * math.sin(math.pi * (.5 + (v - .5) * .2)), -.02 + .04 * v, .024 + math.sin(math.pi * 2 * u) * .024 if math.sin(math.tau * u) > 0 else .020)), 24, 2, M_HIDE, (.3, .1), .003)]
    for i in range(9):
        for j in range(19):
            x, y = (i - 4) * .0082, (j - 9) * .0092
            if (x / .040) ** 2 + (y / .092) ** 2 < .9: o.append(tube([(x, y, .019), (x * 1.05 + rnd.uniform(-.001, .001), y * 1.03, -.004)], [.0031, .0024], M_BRISTLE, 5))
    return prop("horse_brush", o)


def glass():
    o = [L([(0, 0), (.022, 0), (.0235, .002), (.030, .070), (.0282, .070), (.0215, .012), (0, .011)], (0, 0, 0), M_GLASSC, seg=28)]
    w = pivot("Whisky", (0, 0, .012), [L([(0, 0), (.0212, 0), (.0258, .036), (0, .036)], (0, 0, .012), M_WHISKY, seg=24)])
    return prop("whisky_glass", o, [w])


roots = [strongbox(), safe(), dresser(), clerk_desk(), cupboard(), wardrobe(), trunk(), cash_register(), stove(), satchel(), coat_heap(), door_leaf("door_panel", .78, 2.42, False, M_WAL2, M_WAL), door_leaf("door_glazed", .78, 2.42, True, M_WAL2, M_WAL), door_leaf("door_room", 1.0, 2.12, False, M_WAL2, M_WAL),
         prop("padlock", lock_obj()), *keys(), coins("coins_few", 5, .05), coins("coins_heap", 22, .075), letters(), nosebag(), oats_hand(), brush(), glass()]
bpy.ops.export_scene.gltf(filepath=os.path.join(argv[0], "assets", "models", "town", "lootables.glb"), export_format="GLB", export_apply=True, export_yup=True, export_image_format="JPEG", export_jpeg_quality=84)
print("EXPORTED", len(roots), sum(len(m.polygons) for m in bpy.data.meshes))
if len(argv) > 1:
    mv = {"strongbox": ("Lid", "X", -1.7), "trunk": ("Lid", "X", -1.7), "safe": ("Door", "Z", -1.9), "stove": ("Door", "Z", -2.0), "satchel": ("Flap", "X", -2.0), "coat_heap": ("Flap", "X", -2.75)}
    for r in roots:
        for c in r.children_recursive:
            n = c.name.split(".")[0]
            if r.name in mv and n == mv[r.name][0]: setattr(c.rotation_euler, mv[r.name][1].lower(), mv[r.name][2])
            elif n in ("DoorL", "DoorR") and r.name in ("cupboard", "wardrobe"): c.rotation_euler.z = -1.9 if n == "DoorL" else 1.7
            elif n in ("Drawer", "Drawer1", "Drawer5"): c.location.y += -.24 if r.name != "clerk_desk" else .3
    exec(open(os.path.join(HERE, "_preview.py"), encoding="utf-8").read())
    preview(roots, argv, {"strongbox": (-3.2, 0), "safe": (-2.2, .3), "dresser": (-1.0, .4), "clerk_desk": (.6, .6), "cupboard": (2.1, .6), "wardrobe": (3.6, .8), "trunk": (-3.2, -1.3), "cash_register": (-2.2, -1.0, 0), "stove": (-1.2, -1.1), "satchel": (-.5, -1.4), "coat_heap": (.9, -1.5), "door_panel": (4.7, 1), "door_glazed": (5.6, 1), "door_room": (-4.6, 1),
             "padlock": (2.4, -2.2, .11), "key_iron": (2.5, -2.2, .09), "key_brass": (2.6, -2.2, .09), "coins_few": (2.4, -2.4), "coins_heap": (2.7, -2.4), "letters": (2.95, -2.4), "feed_sack": (2.6, -1.5), "oats": (3.0, -2.2, .02), "horse_brush": (3.2, -2.2, .02), "whisky_glass": (3.4, -2.2)}, (0, -6.6, 3.0), (.2, .2, .7), 30)
    sc = bpy.context.scene
    for i, (e, a, l) in enumerate((((-2.6, -3.4, 1.7), (-2.3, -.2, .5), 38), ((2.9, -3.3, .7), (2.85, -2.25, .04), 50), ((.7, -4.2, 1.9), (.7, -1.0, .3), 40), ((3.0, -3.0, 1.6), (3.0, .7, 1.0), 32), ((-1.9, -2.5, .9), (-1.9, -1, .4), 40), ((.6, 3.2, 1.6), (.6, .6, .5), 45))):
        sc.camera.location = e; sc.camera.rotation_euler = (Vector(a) - Vector(e)).to_track_quat("-Z", "Y").to_euler(); sc.camera.data.lens = l
        sc.render.resolution_x, sc.render.resolution_y = 1100, 750; sc.render.filepath = argv[1].replace(".jpg", "_%d.jpg" % i); bpy.ops.render.render(write_still=True)
