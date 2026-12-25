"""Act I frontier site pieces, built headless in Blender:

  blender -b --factory-startup -P tools/blender/build_frontier_sites.py -- <project_dir>

Reuses the materials and helpers of build_frontier_props.py (timber, pole, tube, strap, export).
Writes assets/models/frontier/frontier_sites.glb: one root empty per piece, origin on the ground.
Blender +Y is Godot -Z, so "front" faces Blender -Y (Godot +Z).

  mission_ruin    San Bartolo: adobe church ruin, facade with a bell gable; the bell is a
                  separate child "MissionBell" whose origin is its hanging pivot
  mission_wall    low adobe cemetery wall segment, 4 m
  mine_portal     timbered adit, boarded shut, dark throat behind
  headframe       11 m timber hoist tower with a sheave wheel ("Sheave" child, axis along X)
  wall_tent       3 x 4 m canvas wall tent, front flaps tied open
  transit         surveyor's tripod and transit
  survey_stake    stake with a red cloth flag
  rail_stack      stacked rails and sleepers
  track_10m       10 m of track (rails on sleepers), along +Y
  handcar         pump handcar sitting on rails at z = 0.17
  fence_4m        corral fence section, 4 m along +X
  corral_gate     two posts and a swing gate
  trough          plank water trough
  bounty_board    roofed notice board with three wanted posters
  noose           rope noose hanging 1.6 m below its origin
  hanging_limb    the bough the noose hangs from
  silver_nugget   cinder-silver nugget (collectible)
  bell_fragment   curved bronze shard (collectible)
  sealed_shaft    planked-over prospect shaft with a broken gap and a windlass frame
  iron_key        the San Bartolo bell tower key
  letter_bundle   three letters tied with string (The Undelivered)
  bounty_tag      brass tag taken off a risen outlaw
"""
import bpy, bmesh, sys, os, math, random
from mathutils import Vector, Matrix, noise

HERE = os.path.dirname(os.path.abspath(__file__))
src = open(os.path.join(HERE, "build_frontier_props.py"), encoding="utf-8").read()
exec(src[:src.index("# ---------------------------------------------------------------- lamp post")])

M_PLASTER = pbr("adobe_plaster", "clay_plaster", tint=(0.86, 0.80, 0.72), sat=0.55)
M_ADOBE = pbr("adobe_block", "clay_block_wall", tint=(0.80, 0.70, 0.60), sat=0.7)
M_BRONZE = flat("old_bronze", (0.24, 0.17, 0.09), 0.42, 1.0)
M_VERDI = flat("verdigris", (0.22, 0.34, 0.28), 0.7, 0.3)
M_CANVAS = pbr("canvas", "rough_linen", tint=(0.66, 0.60, 0.50), sat=0.6)
M_FLAG = flat("red_cloth", (0.32, 0.03, 0.02), 0.9)
M_BLACK = flat("adit_dark", (0.004, 0.004, 0.004), 1.0)
M_WATER = flat("trough_water", (0.03, 0.035, 0.03), 0.06)
M_BRASS = flat("brass", (0.55, 0.40, 0.18), 0.35, 1.0)
M_SILVER = flat("cinder_silver", (0.55, 0.55, 0.57), 0.32, 1.0)
M_PAPER = flat("paper", (0.55, 0.47, 0.32), 0.9)
POSTERS = os.path.join(PROJ, "assets", "textures", "posters")


def poster_mat(key):
    m = bpy.data.materials.new("poster_" + key)
    nt = m.node_tree
    b = next(n for n in nt.nodes if n.type == "BSDF_PRINCIPLED")
    t = nt.nodes.new("ShaderNodeTexImage")
    t.image = bpy.data.images.load(os.path.join(POSTERS, key + ".jpg"))
    t.image.pack()
    nt.links.new(t.outputs["Color"], b.inputs["Base Color"])
    b.inputs["Roughness"].default_value = 0.9
    return m


def lumpy_box(name, c, size, mat, seed, amp=0.035, cuts=3, uv_scale=0.5, smooth=False):
    """A soft-edged, hand-made block (adobe, rubble). UVs projected in world metres."""
    bm = bmesh.new()
    bmesh.ops.create_cube(bm, size=1.0)
    bmesh.ops.scale(bm, vec=size, verts=bm.verts)
    bmesh.ops.subdivide_edges(bm, edges=bm.edges[:], cuts=cuts, use_grid_fill=True)
    for v in bm.verts:
        p = v.co + Vector(c)
        d = Vector((noise.noise(p * 1.7 + Vector((seed, 0, 0))), noise.noise(p * 1.7 + Vector((0, seed, 0))), noise.noise(p * 1.7 + Vector((0, 0, seed)))))
        v.co += d * amp
    bmesh.ops.translate(bm, vec=Vector(c), verts=bm.verts)
    uvl = bm.loops.layers.uv.new("UVMap")
    bm.normal_update()
    for f in bm.faces:
        n = f.normal
        for lp in f.loops:
            q = lp.vert.co
            if abs(n.z) > 0.7:
                uv = (q.x, q.y)
            elif abs(n.x) > abs(n.y):
                uv = (q.y, q.z)
            else:
                uv = (q.x, q.z)
            lp[uvl].uv = (uv[0] * uv_scale, uv[1] * uv_scale)
    return new_obj(name, bm, mat, smooth=smooth)


def adobe_wall(prefix, p0, p1, thick, height_fn, openings, seed, col=0.2, dv=0.2):
    """One continuous eroded adobe wall from p0 to p1 (Blender XY): a grid of cells along the
    wall, each column's top following height_fn smoothly, openings cut out (their tops snapped
    to the arch), front/back faces plus side faces wherever the wall ends. Plaster below, bare
    mud brick in a band along every broken edge. openings: (u0, u1, v0, v1 or callable(u))."""
    p0, p1 = Vector(p0), Vector(p1)
    L = (p1 - p0).length
    U = (p1 - p0).normalized()
    N = Vector((U.y, -U.x, 0))      # outward (front) normal
    nu = max(1, int(round(L / col)))
    du = L / nu
    T = [max(0.0, height_fn(i * du)) for i in range(nu + 1)]
    def top_of(i):
        return min(T[i], T[i + 1])
    def opening_at(u, v):
        for (u0, u1, v0, v1) in openings:
            vv1 = v1(u) if callable(v1) else v1
            if u0 <= u <= u1 and v0 <= v <= vv1:
                return True
        return False
    def arch_top(u):
        best = None
        for (u0, u1, v0, v1) in openings:
            if u0 - 1e-4 <= u <= u1 + 1e-4:
                vv1 = v1(u) if callable(v1) else v1
                best = vv1 if best is None else max(best, vv1)
        return best
    maxT = max(T) if T else 0.0
    nv = int(math.ceil(maxT / dv)) + 1
    solid = {}
    for i in range(nu):
        tt = top_of(i)
        for j in range(nv):
            v_lo = j * dv
            if v_lo >= max(T[i], T[i + 1]) - 0.02:
                break
            vc = min(v_lo + dv * 0.5, (v_lo + max(T[i], T[i + 1])) * 0.5)
            if opening_at((i + 0.5) * du, vc):
                continue
            solid[i, j] = True
    def is_top(i, j):
        return (i, j) in solid and (j + 1) * dv >= max(T[i], T[i + 1]) - 0.02
    def vy(i_vert, j_vert, cell_i):
        """Height of grid vertex (i_vert, j_vert) as used by cell column cell_i."""
        v = j_vert * dv
        if is_top(cell_i, j_vert - 1):
            return T[i_vert]
        # bottom of a cell sitting on an opening: follow the arch
        if (cell_i, j_vert) in solid and (cell_i, j_vert - 1) not in solid and j_vert > 0:
            a = arch_top(i_vert * du)
            if a is not None and abs(a - v) < dv * 1.01:
                return a
        return v
    bm = bmesh.new()
    uvl = bm.loops.layers.uv.new("UVMap")
    cache = {}
    def vert(i_vert, j_vert, cell_i, side):
        h = vy(i_vert, j_vert, cell_i)
        key = (i_vert, round(h, 4), side)
        if key not in cache:
            u = i_vert * du
            pos = p0 + U * u + Vector((0, 0, h)) + N * (side * thick / 2)
            jit = noise.noise(Vector((pos.x * 1.3, pos.y * 1.3, pos.z * 1.3 + seed)))
            pos += N * side * jit * 0.05 + U * noise.noise(Vector((pos.z * 2, seed, pos.x))) * 0.02
            cache[key] = bm.verts.new(pos)
        return cache[key]
    faces = []
    def add(vs, mat_bare, uvs):
        try:
            f = bm.faces.new(vs)
        except ValueError:
            return
        f.material_index = 1 if mat_bare else 0
        for lp, uv in zip(f.loops, uvs):
            lp[uvl].uv = uv
    for (i, j) in solid:
        tt = max(T[i], T[i + 1])
        bare = (j + 1) * dv > tt - 0.45
        for side in (1, -1):
            a = vert(i, j, i, side); b = vert(i + 1, j, i, side)
            c = vert(i + 1, j + 1, i, side); d = vert(i, j + 1, i, side)
            uvs = [(i * du * 0.5, a.co.z * 0.5), ((i + 1) * du * 0.5, b.co.z * 0.5), ((i + 1) * du * 0.5, c.co.z * 0.5), (i * du * 0.5, d.co.z * 0.5)]
            if side == 1:
                add([a, b, c, d], bare, uvs)
            else:
                add([b, a, d, c], bare, [uvs[1], uvs[0], uvs[3], uvs[2]])
        # edges: up, down, left, right
        for (di, dj, e0, e1) in ((0, 1, (i, j + 1), (i + 1, j + 1)), (0, -1, (i + 1, j), (i, j)), (-1, 0, (i, j), (i, j + 1)), (1, 0, (i + 1, j + 1), (i + 1, j))):
            if (i + di, j + dj) in solid:
                continue
            if dj == -1 and j == 0:
                continue
            f0 = vert(e0[0], e0[1], i, 1); f1 = vert(e1[0], e1[1], i, 1)
            b0 = vert(e0[0], e0[1], i, -1); b1 = vert(e1[0], e1[1], i, -1)
            L2 = (f1.co - f0.co).length
            add([f1, f0, b0, b1], True, [(0, 0), (L2 * 0.5, 0), (L2 * 0.5, thick * 0.5), (0, thick * 0.5)])
    bmesh.ops.remove_doubles(bm, verts=bm.verts, dist=0.001)
    me = bpy.data.meshes.new(prefix)
    bm.to_mesh(me); bm.free()
    me.materials.append(M_PLASTER); me.materials.append(M_ADOBE)
    for poly in me.polygons:
        poly.use_smooth = False
    o = bpy.data.objects.new(prefix, me)
    bpy.context.scene.collection.objects.link(o)
    return [o]


def rubble(prefix, c, r, h, seed, count=14):
    rnd = random.Random(seed)
    parts = []
    for k in range(count):
        a = rnd.uniform(0, math.tau); d = rnd.uniform(0, r)
        s = rnd.uniform(0.25, 0.6)
        p = Vector(c) + Vector((math.cos(a) * d, math.sin(a) * d, s * 0.3 + (1 - d / r) * h * rnd.random()))
        o = lumpy_box(f"{prefix}_{k}", (0, 0, 0), (s * 1.4, s, s * 0.7), M_ADOBE, seed + k * 7, 0.08, 2)
        o.location = p
        o.rotation_euler = (rnd.uniform(-0.4, 0.4), rnd.uniform(-0.4, 0.4), rnd.uniform(0, math.tau))
        parts.append(o)
    # broken brick and crumbs all over the slope, thickest at the foot
    for k in range(count * 9):
        a = rnd.uniform(0, math.tau); d = r * 1.15 * math.sqrt(rnd.random())
        s = rnd.uniform(0.07, 0.24)
        o = lumpy_box(f"{prefix}_c{k}", (0, 0, 0), (s * 1.5, s, s * 0.8), M_ADOBE, seed + k * 3, 0.05, 1)
        o.location = Vector(c) + Vector((math.cos(a) * d, math.sin(a) * d * 0.85, max(0.0, (1 - d / r)) ** 1.3 * h * 0.62 + s * 0.2))
        o.rotation_euler = (rnd.uniform(-0.7, 0.7), rnd.uniform(-0.7, 0.7), rnd.uniform(0, math.tau))
        parts.append(o)
    # the slumped earth under them: a flat, gullied apron rather than a dome
    bm = bmesh.new()
    N = 30
    for j in range(N + 1):
        for i in range(N + 1):
            x, y = (i / N * 2 - 1) * r * 1.25, (j / N * 2 - 1) * r * 1.05
            d = math.hypot(x / r, y / (r * 0.85))
            q = Vector((x, y, seed * 1.7))
            z = max(0.0, 1 - d) ** 1.3 * h * 0.62 + 0.16 * noise.noise(q * 1.6) + 0.09 * noise.noise(q * 4.3) - 0.32 * max(0.0, d - 0.85)
            bm.verts.new((x, y, z))
    bm.verts.ensure_lookup_table()
    for j in range(N):
        for i in range(N):
            k0 = j * (N + 1) + i
            bm.faces.new([bm.verts[k0], bm.verts[k0 + 1], bm.verts[k0 + N + 2], bm.verts[k0 + N + 1]])
    bmesh.ops.translate(bm, vec=Vector(c), verts=bm.verts)
    uvl = bm.loops.layers.uv.new("UVMap")
    for f in bm.faces:
        for lp in f.loops:
            lp[uvl].uv = (lp.vert.co.x * 0.5, lp.vert.co.y * 0.5)
    parts.append(new_obj(prefix + "_heap", bm, M_PLASTER, smooth=True))
    return parts


def lathe(name, profile, mat, seg=28):
    """Revolve [(r, z), ...] around Z."""
    bm = bmesh.new()
    rings = []
    for (r, z) in profile:
        ring = [bm.verts.new((math.cos(2 * math.pi * i / seg) * r, math.sin(2 * math.pi * i / seg) * r, z)) for i in range(seg)]
        rings.append(ring)
    uvl = bm.loops.layers.uv.new("UVMap")
    for j in range(len(rings) - 1):
        for i in range(seg):
            i2 = (i + 1) % seg
            f = bm.faces.new((rings[j][i], rings[j][i2], rings[j + 1][i2], rings[j + 1][i]))
            for lp, (jj, ii) in zip(f.loops, [(j, i), (j, i + 1), (j + 1, i + 1), (j + 1, i)]):
                lp[uvl].uv = (ii / seg, jj / len(rings))
    return new_obj(name, bm, mat)


# ================================================================ mission ruin
parts = []
FW = 5.6   # facade half width
def facade_h(u):
    x = u - FW
    h = 7.0 + 0.9 * math.cos(math.pi * x / (2 * FW))
    if abs(x) < 1.7:
        h = 10.6 - 0.4 * (abs(x) / 1.7) ** 2
    h -= max(0.0, noise.noise(Vector((u * 0.7, 3.1, 0))) * 0.9)
    if x > 3.6:                         # the right shoulder has slumped
        h -= (x - 3.6) * 0.9
    return h
door_top = lambda u: 3.3 + 0.75 * math.sqrt(max(0.0, 1 - ((u - FW) / 1.25) ** 2))
bell_top = lambda u: 9.5 + 0.55 * math.sqrt(max(0.0, 1 - ((u - FW) / 0.85) ** 2))
parts += adobe_wall("facade", (-FW, 0, 0), (FW, 0, 0), 1.05, facade_h,
                    [(FW - 1.25, FW + 1.25, 0.0, door_top), (FW - 0.85, FW + 0.85, 7.9, bell_top),
                     (FW - 0.45, FW + 0.45, 5.2, lambda u: 5.9 + 0.3 * math.sqrt(max(0.0, 1 - ((u - FW) / 0.45) ** 2)))],
                    11)
NL = 22.0
def side_h(seed, slump):
    return lambda u: max(0.0, 6.2 - slump * max(0.0, u - 9.0) * 0.32 + noise.noise(Vector((u * 0.45, seed, 0))) * 1.4 - (2.4 if 15.5 < u < 18.5 else 0.0))
wins = [(5.3, 6.5, 3.0, 4.6), (13.3, 14.5, 3.0, 4.6)]
parts += adobe_wall("nave_l", (-FW + 0.6, 0.6, 0), (-FW + 0.6, NL, 0), 0.95, side_h(4.0, 1.0), wins, 31)
parts += adobe_wall("nave_r", (FW - 0.6, 0.6, 0), (FW - 0.6, NL, 0), 0.95, side_h(9.0, 1.6), wins, 47)
parts += adobe_wall("apse", (-FW + 0.6, NL, 0), (FW - 0.6, NL, 0), 0.95,
                    lambda u: max(0.0, 4.8 + noise.noise(Vector((u * 0.6, 7.7, 0))) * 1.8 - (3.0 if 3.5 < u < 6.0 else 0)), [], 63)
# buttresses at the facade corners
for sx in (-1, 1):
    o = lumpy_box("buttress", (0, 0, 0), (1.3, 1.6, 4.2), M_PLASTER, 5 + sx, 0.06, 3)
    o.location = (sx * (FW + 0.3), 0.6, 2.1)
    parts.append(o)
# collapsed roof: two vigas still span, the rest fell in
for k, (y, z0, z1, fallen) in enumerate([(3.4, 6.0, 6.0, False), (6.2, 5.9, 5.8, False), (9.5, 0.4, 4.4, True), (12.0, 0.3, 3.0, True), (16.0, 0.5, 0.4, True)]):
    L = 2 * FW - 0.6 if not fallen else 10.4
    v = pole(f"viga{k}", L, 0.15, 0.13, 70 + k, M_OAK, seg=10)
    if not fallen:
        v.rotation_euler = (0, math.pi / 2, 0)
        v.location = (-(FW - 0.3), y, z0)
    else:
        tilt = math.atan2(z1 - z0, L * 0.95)
        v.rotation_euler = (0, math.pi / 2 - tilt, 0.25 * (k - 3))
        v.location = (-(FW - 0.7), y, z0)
    parts.append(v)
parts += rubble("rubble_a", (2.0, 11.0, 0), 2.6, 1.1, 5)
parts += rubble("rubble_b", (-3.2, 17.5, 0), 2.2, 1.3, 9)
parts += rubble("rubble_c", (4.4, 17.0, 0), 1.6, 0.9, 13, count=8)
parts += rubble("rubble_d", (6.4, 1.6, 0), 1.6, 0.8, 17, count=8)
# altar and a step
o = lumpy_box("altar", (0, 0, 0), (2.4, 1.0, 1.05), M_PLASTER, 3, 0.02); o.location = (0, NL - 1.4, 0.55); parts.append(o)
o = lumpy_box("altar_step", (0, 0, 0), (4.8, 2.6, 0.3), M_ADOBE, 4, 0.03); o.location = (0, NL - 1.8, 0.15); parts.append(o)
# a fallen door leaf at the entrance
for k in range(5):
    b = timber("door_leaf", 3.1, 0.24, 0.06, 80 + k, M_OAK, axis="Y")
    b.location = (-1.6 + k * 0.25 + 0.7, -0.4, 0.09)
    b.rotation_euler = (-math.pi / 2, 0.06, 0.35)
    parts.append(b)
# bell beam across the gable opening, the bell hanging from it
beam = timber("bell_beam", 2.3, 0.2, 0.2, 90, M_OAK, axis="X")
beam.location = (-1.15, 0, 9.55)
parts.append(beam)
bell_prof = [(0.0, 0.0), (0.09, 0.0), (0.11, -0.04), (0.20, -0.07), (0.26, -0.2), (0.29, -0.42), (0.34, -0.6), (0.42, -0.7), (0.43, -0.74), (0.40, -0.75), (0.30, -0.66), (0.24, -0.45), (0.21, -0.22), (0.16, -0.1), (0.0, -0.08)]
bell = lathe("MissionBell", bell_prof, M_BRONZE)
for v in bell.data.vertices:          # a crack and a missing chip on the lip
    a = math.atan2(v.co.y, v.co.x)
    if -0.25 < a < 0.1 and v.co.z < -0.6:
        v.co.z += 0.09 * (1 - abs(a + 0.07) / 0.18)
bell.location = (0, 0, 9.45)
crack = strap("bell_crack", 0.012, 0.42, 0.015, M_BLACK)
crack.parent = bell
crack.location = (0.33, 0.06, -0.52)
crack.rotation_euler = (0, 0.32, 0.18)
yoke = timber("bell_yoke", 0.5, 0.1, 0.12, 91, M_OAK, axis="X")
yoke.parent = bell
yoke.location = (-0.25, 0, 0.0)
parts.append(bell)
export("mission_ruin", parts)

# ---------------------------------------------------------------- mission cemetery wall
parts = adobe_wall("cwall", (0, 0, 0), (4, 0, 0), 0.55, lambda u: 1.15 + noise.noise(Vector((u, 2.0, 0))) * 0.25, [], 101)
cap = lumpy_box("cwall_cap", (0, 0, 0), (4.05, 0.62, 0.12), M_ADOBE, 102, 0.03)
cap.location = (2, 0, 1.18)
parts.append(cap)
export("mission_wall", parts)

# ================================================================ mine portal
parts = []
for sx in (-1, 1):
    p = timber("portal_post", 3.3, 0.32, 0.32, 110 + sx, M_OAK)
    p.location = (sx * 1.45, 0, 0)
    p.rotation_euler = (0, sx * 0.05, 0)
    parts.append(p)
cap = timber("portal_cap", 3.9, 0.36, 0.34, 113, M_OAK, axis="X")
cap.location = (-1.95, 0, 3.32)
parts.append(cap)
for k in range(9):      # lagging over the cap, held back into the hill
    b = timber("portal_lag", 2.6, 0.22, 0.07, 120 + k, M_WOOD, axis="Y")
    b.location = (-1.8 + k * 0.45, -0.3, 3.55)
    parts.append(b)
for k in range(6):      # boards nailed across: Tolland shut it
    b = timber("portal_board", 3.4, 0.26, 0.04, 140 + k, M_WOOD, axis="X")
    b.location = (-1.7, -0.25, 0.4 + k * 0.52)
    b.rotation_euler = (0, math.pi / 2 + (0.05 if k % 2 else -0.04) + (0.3 if k == 3 else 0), 0)
    parts.append(b)
throat = strap("adit_throat", 2.8, 3.2, 6.0, M_BLACK)
throat.location = (0, 3.1, 1.6)
parts.append(throat)
sign = timber("portal_sign", 1.6, 0.42, 0.04, 150, M_TRIM_DARK if "M_TRIM_DARK" in globals() else M_OAK, axis="X")
sign.location = (-0.8, -0.24, 2.95)
parts.append(sign)
export("mine_portal", parts)

# ---------------------------------------------------------------- headframe
parts = []
H = 11.0
for sx in (-1, 1):
    for sy in (-1, 1):
        a = Vector((sx * 1.6, sy * 1.6, 0)); b = Vector((sx * 0.65, sy * 0.65, H))
        d = b - a
        p = timber("hf_leg", d.length, 0.26, 0.26, 160 + sx * 2 + sy, M_WOOD)
        p.location = a
        p.rotation_euler = d.to_track_quat("Z", "Y").to_euler()
        parts.append(p)
for lvl in range(1, 5):
    z = lvl * H / 5
    half = 1.6 - (1.6 - 0.65) * z / H
    for k in range(4):
        ang = k * math.pi / 2
        c = Vector((math.cos(ang) * half, math.sin(ang) * half, z))
        b = timber("hf_girt", 2 * half + 0.3, 0.16, 0.12, 170 + lvl * 4 + k, M_WOOD, axis="X")
        b.location = c + Vector((-math.sin(ang), math.cos(ang), 0)) * -(half + 0.15)
        b.rotation_euler = (0, math.pi / 2, ang + math.pi / 2)
        parts.append(b)
deck = strap("hf_deck", 1.8, 0.1, 1.8, M_WOOD)
deck.location = (0, 0, H + 0.05)
parts.append(deck)
sheave_parts = []
rim = lathe("sheave_rim", [(0.85, -0.06), (0.9, -0.06), (0.9, 0.06), (0.85, 0.06), (0.85, -0.06)], M_IRON, seg=36)
sheave_parts.append(rim)
for k in range(8):
    a = k * math.pi / 4
    s = strap("sheave_spoke", 0.06, 1.7, 0.04, M_IRON)
    s.rotation_euler = (0, 0, a)
    sheave_parts.append(s)
sheave = group("Sheave", sheave_parts)
for o in sheave_parts:
    o.rotation_euler = (o.rotation_euler.x + math.pi / 2, o.rotation_euler.y, o.rotation_euler.z)
sheave.rotation_euler = (0, 0, math.pi / 2)
sheave.location = (0, 0, H + 1.0)
parts.append(sheave)
for sx in (-1, 1):
    st = timber("sheave_stand", 1.0, 0.14, 0.14, 190 + sx, M_OAK)
    st.location = (0.2 * sx, 0, H)
    parts.append(st)
parts.append(tube("hoist_cable", [(0, -0.9, H + 1.0), (0, -6.0, 1.2)], 0.018, M_IRON))
export("headframe", parts)

# ================================================================ survey camp
parts = []
TW, TL, WH, RH = 3.0, 4.0, 1.4, 2.6
def canvas_panel(name, pts, sag=0.11, nu=16, nv=12):
    bm = bmesh.new()
    uvl = bm.loops.layers.uv.new("UVMap")
    P = [Vector(p) for p in pts]
    grid = []
    for j in range(nv + 1):
        row = []
        for i in range(nu + 1):
            u, v = i / nu, j / nv
            p = (P[0] * (1 - u) + P[1] * u) * (1 - v) + (P[3] * (1 - u) + P[2] * u) * v
            p.z -= math.sin(math.pi * u) * math.sin(math.pi * v) * sag
            # Creases running down from the ridge and pole points, plus loose wrinkling.
            crease = math.sin(u * math.pi * 5.0 + noise.noise(p * 1.7) * 2.0) * 0.022 * math.sin(math.pi * v)
            p += Vector((0, 0, noise.noise(p * 3.0) * 0.03 + noise.noise(p * 9.0) * 0.008 + crease))
            row.append(bm.verts.new(p))
        grid.append(row)
    for j in range(nv):
        for i in range(nu):
            f = bm.faces.new((grid[j][i], grid[j][i + 1], grid[j + 1][i + 1], grid[j + 1][i]))
            for lp, (ii, jj) in zip(f.loops, [(i, j), (i + 1, j), (i + 1, j + 1), (i, j + 1)]):
                lp[uvl].uv = (ii / nu * (P[1] - P[0]).length / 0.5, jj / nv * (P[3] - P[0]).length / 0.5)
    # Face away from the tent's middle, then give the cloth a little thickness so the inside
    # shades too (the panels used to show their unlit backs from outside).
    bm.normal_update()
    mid = Vector((0, 0, 1.0))
    cen = sum((f.calc_center_median() for f in bm.faces), Vector()) / len(bm.faces)
    avg_n = sum((f.normal for f in bm.faces), Vector()).normalized()
    if avg_n.dot(cen - mid) < 0:
        bmesh.ops.reverse_faces(bm, faces=bm.faces[:])
    bmesh.ops.solidify(bm, geom=bm.faces[:], thickness=0.012)
    o = new_obj(name, bm, M_CANVAS)
    o.data.materials[0].use_backface_culling = False
    return o
hx, hy = TW / 2, TL / 2
parts.append(canvas_panel("tent_roof_l", [(-hx, -hy, WH), (-hx, hy, WH), (0, hy, RH), (0, -hy, RH)]))
parts.append(canvas_panel("tent_roof_r", [(hx, hy, WH), (hx, -hy, WH), (0, -hy, RH), (0, hy, RH)]))
parts.append(canvas_panel("tent_wall_l", [(-hx, hy, 0), (-hx, -hy, 0), (-hx, -hy, WH), (-hx, hy, WH)], 0.03))
parts.append(canvas_panel("tent_wall_r", [(hx, -hy, 0), (hx, hy, 0), (hx, hy, WH), (hx, -hy, WH)], 0.03))
parts.append(canvas_panel("tent_back", [(-hx, hy, 0), (hx, hy, 0), (hx, hy, WH), (-hx, hy, WH)], 0.02))
bm = bmesh.new(); uvl = bm.loops.layers.uv.new("UVMap")
vs = [bm.verts.new(p) for p in [(-hx, hy, WH), (hx, hy, WH), (0, hy, RH)]]
bm.faces.new(vs)
o = new_obj("tent_gable", bm, M_CANVAS); parts.append(o)
for sx in (-1, 1):      # front flaps tied back
    parts.append(canvas_panel("tent_flap", [(sx * hx, -hy, 0), (sx * 0.55, -hy - 0.25, 0.1), (sx * 0.2, -hy - 0.05, RH - 0.15), (sx * hx * 0.98, -hy, WH)], 0.02, 4, 6))
for y in (-hy, hy):
    p = pole("tent_upright", RH + 0.15, 0.04, 0.035, 200 + int(y), M_WOOD, seg=8)
    p.location = (0, y, 0)
    parts.append(p)
rp = pole("tent_ridge", TL + 0.3, 0.04, 0.04, 205, M_WOOD, seg=8)
rp.rotation_euler = (-math.pi / 2, 0, 0)
rp.location = (0, -hy - 0.15, RH + 0.02)
parts.append(rp)
for sx in (-1, 1):
    for y in (-hy, 0, hy):
        parts.append(tube("guy_line", [(sx * hx, y, WH), (sx * (hx + 1.1), y, 0.02)], 0.006, M_ROPE))
export("wall_tent", parts)

parts = []
for k in range(3):
    a = k * math.tau / 3
    leg = Vector((math.cos(a) * 0.55, math.sin(a) * 0.55, 0))
    top = Vector((0, 0, 1.35))
    d = top - leg
    p = timber("tripod_leg", d.length, 0.04, 0.03, 210 + k, M_OAK)
    p.location = leg
    p.rotation_euler = d.to_track_quat("Z", "Y").to_euler()
    parts.append(p)
plate = lathe("transit_plate", [(0.0, 1.34), (0.1, 1.34), (0.1, 1.38), (0.0, 1.38)], M_BRASS, 16)
parts.append(plate)
scope = lathe("transit_scope", [(0.0, -0.22), (0.035, -0.22), (0.03, 0.22), (0.042, 0.24), (0.0, 0.24)], M_BRASS, 14)
scope.rotation_euler = (math.pi / 2, 0, 0)
scope.location = (0, 0, 1.52)
parts.append(scope)
for sx in (-1, 1):
    s = strap("transit_std", 0.02, 0.16, 0.05, M_BRASS); s.location = (sx * 0.06, 0, 1.45); parts.append(s)
export("transit", parts)

parts = [timber("stake", 1.25, 0.045, 0.045, 220, M_WOOD)]
bm = bmesh.new(); uvl = bm.loops.layers.uv.new("UVMap")
vs = [bm.verts.new(p) for p in [(0.03, 0, 1.18), (0.36, 0.02, 1.13), (0.33, 0.04, 0.98), (0.03, 0, 1.02)]]
bm.faces.new(vs)
fl = new_obj("stake_flag", bm, M_FLAG); fl.data.materials[0].use_backface_culling = False
parts.append(fl)
export("survey_stake", parts)

def rail(name, L, seed):
    return strap(name, 0.07, 0.12, L, M_STEEL)
parts = []
for k in range(8):
    r = rail("stack_rail", 6.0, k)
    r.location = (-0.3 + (k % 4) * 0.16, 0, 0.13 + (k // 4) * 0.14 + 0.08)
    parts.append(r)
for k in range(10):
    s = timber("stack_tie", 2.4, 0.22, 0.14, 230 + k, M_OAK, axis="X")
    s.location = (1.0, -1.0 + (k % 5) * 0.24, 0.07 + (k // 5) * 0.15)
    parts.append(s)
for y in (-2.5, 2.5):
    s = timber("stack_dunnage", 1.0, 0.12, 0.12, 240, M_OAK, axis="X"); s.location = (-0.5, y, 0.06); parts.append(s)
export("rail_stack", parts)

parts = []
for k in range(17):
    s = timber("tie", 2.4, 0.22, 0.14, 250 + k, M_OAK, axis="X")
    s.location = (-1.2, -0.0 + k * 0.6, 0.07)
    s.rotation_euler = (0, math.pi / 2, random.Random(k).uniform(-0.03, 0.03))
    parts.append(s)
for sx in (-1, 1):
    r = strap("rail", 0.07, 0.12, 10.0, M_STEEL)
    r.location = (sx * 0.72, 5.0, 0.2)
    parts.append(r)
export("track_10m", parts)

parts = []
deck = strap("handcar_deck", 1.7, 0.08, 2.3, M_WOOD); deck.location = (0, 0, 0.62); parts.append(deck)
for sx in (-1, 1):
    for sy in (-1, 1):
        wx, wy, wz = sx * 0.72, sy * 0.75, 0.53
        # Flanged iron rim + hub + 6 real spokes.
        rim_pts = [(wx, wy + math.cos(a) * 0.31, wz + math.sin(a) * 0.31) for a in [i * math.tau / 16 for i in range(17)]]
        parts.append(tube("handcar_rim", rim_pts, 0.032, M_IRON, seg=6))
        hub = lathe("handcar_hub", [(0.0, -0.055), (0.07, -0.055), (0.07, 0.055), (0.0, 0.055)], M_IRON, 12)
        hub.rotation_euler = (0, math.pi / 2, 0)
        hub.location = (wx, wy, wz)
        parts.append(hub)
        for sp in range(6):
            a = sp * math.tau / 6.0
            parts.append(tube("handcar_spoke", [(wx, wy, wz), (wx, wy + math.cos(a) * 0.30, wz + math.sin(a) * 0.30)], 0.018, M_IRON, seg=5))
for sy in (-0.25, 0.25):
    a = timber("handcar_a", 1.1, 0.08, 0.08, 260, M_OAK); a.location = (0, sy, 0.66); a.rotation_euler = (sy * -0.8, 0, 0); parts.append(a)
lever = timber("handcar_lever", 2.2, 0.06, 0.06, 262, M_OAK, axis="Y")
lever.location = (0, -1.1, 1.72); lever.rotation_euler = (-math.pi / 2 + 0.18, 0, 0)
parts.append(lever)
export("handcar", parts)

# ================================================================ ranch
parts = []
for x in (0.0, 4.0):
    p = pole("fence_post", 1.75, 0.09, 0.08, 300 + int(x), M_WOOD, seg=9)
    p.location = (x, 0, -0.25)
    parts.append(p)
for k, z in enumerate((0.45, 0.9, 1.32)):
    r = pole("fence_rail", 4.25, 0.06, 0.055, 310 + k, M_WOOD, seg=8)
    r.rotation_euler = (0, math.pi / 2, 0)
    r.location = (-0.12, 0.09, z + random.Random(k).uniform(-0.04, 0.04))
    parts.append(r)
export("fence_4m", parts)

parts = []
for x in (0.0, 3.4):
    p = pole("gate_post", 2.0, 0.12, 0.1, 320 + int(x), M_OAK, seg=10); p.location = (x, 0, -0.3); parts.append(p)
gate = []
for k, z in enumerate((0.35, 0.75, 1.15)):
    b = timber("gate_rail", 3.2, 0.12, 0.04, 330 + k, M_WOOD, axis="X"); b.location = (0.1, 0.1, z); gate.append(b)
d = timber("gate_brace", 3.35, 0.12, 0.04, 335, M_WOOD, axis="X"); d.location = (0.12, 0.13, 0.35); d.rotation_euler = (0, math.pi / 2 - 0.25, 0); gate.append(d)
g = group("CorralGate", gate)
g.rotation_euler = (0, 0, -0.9)
parts.append(g)
export("corral_gate", parts)

parts = []
for sy in (-1, 1):
    b = timber("trough_side", 2.6, 0.32, 0.05, 340 + sy, M_WOOD, axis="X"); b.location = (-1.3, sy * 0.3, 0.32); parts.append(b)
for sx in (-1, 1):
    b = strap("trough_end", 0.05, 0.36, 0.62, M_WOOD); b.location = (sx * 1.28, 0, 0.32); parts.append(b)
b = strap("trough_floor", 2.5, 0.05, 0.6, M_WOOD); b.location = (0, 0, 0.16); parts.append(b)
w = strap("trough_water", 2.48, 0.01, 0.56, M_WATER); w.location = (0, 0, 0.36); parts.append(w)
for sx in (-1, 1):
    l = strap("trough_leg", 0.1, 0.18, 0.7, M_OAK); l.location = (sx * 1.0, 0, 0.07); parts.append(l)
export("trough", parts)

# ================================================================ way station
parts = []
for sx in (-1, 1):
    p = timber("board_post", 2.9, 0.14, 0.14, 350 + sx, M_OAK); p.location = (sx * 1.15, 0, -0.3); parts.append(p)
for k in range(5):
    b = timber("board_plank", 2.5, 0.25, 0.04, 360 + k, M_WOOD, axis="X"); b.location = (-1.25, 0.04, 0.95 + k * 0.255); parts.append(b)
for sy in (-1, 1):
    r = timber("board_roof", 2.8, 0.42, 0.03, 370 + sy, M_OAK, axis="X")
    r.location = (-1.4, sy * 0.18, 2.42); r.rotation_euler = (0, math.pi / 2, sy * 0.0); r.rotation_euler.x = sy * 0.5
    parts.append(r)
for k, key in enumerate(["jubal_crane", "hettie_marsh", "cyrus_vane"]):
    bm = bmesh.new(); uvl = bm.loops.layers.uv.new("UVMap")
    w, h = 0.43, 0.6
    x0 = -0.75 + k * 0.62; z0 = 1.15 + (0.06 if k == 1 else 0.0)
    vs = [bm.verts.new(p) for p in [(x0, 0.0, z0), (x0 + w, 0.0, z0), (x0 + w, 0.0, z0 + h), (x0, 0.0, z0 + h)]]
    f = bm.faces.new(vs)
    for lp, uv in zip(f.loops, [(0, 0), (1, 0), (1, 1), (0, 1)]):
        lp[uvl].uv = uv
    o = new_obj("Poster_" + key, bm, poster_mat(key), smooth=False)
    o.rotation_euler = (0, (k - 1) * 0.04, 0)
    parts.append(o)
export("bounty_board", parts)

# ================================================================ hanging tree noose
pts = [(0, 0, 0), (0.02, 0, -0.9)]
for k in range(13):
    a = k / 12 * math.tau
    pts.append((math.sin(a) * 0.16, math.cos(a) * 0.03, -1.12 - (1 - math.cos(a)) * 0.2))
parts = [tube("noose_rope", pts, 0.017, M_ROPE, seg=7)]
coil = lathe("noose_coil", [(0.0, -1.0), (0.04, -1.0), (0.045, -0.9), (0.045, -0.75), (0.04, -0.7), (0.0, -0.7)], M_ROPE, 10)
parts.append(coil)
export("noose", parts)

# The limb it hangs from: crooked, tapering, with the rope taken twice round it. Origin at the
# foot of the tree; the rope comes down at (2.4, -0.8).
def limb(name, pts, r0, r1, seg=11):
    bm = bmesh.new(); uvl = bm.loops.layers.uv.new("UVMap"); rings = []; dist = 0.0
    P = [Vector(p) for p in pts]; fine = []
    for a, b in zip(P[:-1], P[1:]):
        fine += [a.lerp(b, t / 6) for t in range(6)]
    fine.append(P[-1])
    fine = [p + Vector((noise.noise(p * 2.3), noise.noise(p * 2.3 + Vector((9, 0, 0))), noise.noise(p * 2.3 + Vector((0, 9, 0))))) * 0.09 for p in fine]
    for i, p in enumerate(fine):
        t = i / (len(fine) - 1)
        q = (fine[min(i + 1, len(fine) - 1)] - fine[max(i - 1, 0)]).to_track_quat("Z", "Y")
        r = (r0 + (r1 - r0) * t ** 0.8)
        rings.append([bm.verts.new(p + q @ Vector((math.cos(math.tau * k / seg) * r * (1 + 0.16 * math.sin(k * 2.0 + i)), math.sin(math.tau * k / seg) * r * (1 + 0.12 * math.cos(k * 3.0 + i * 0.7)), 0))) for k in range(seg)])
    for i in range(len(rings) - 1):
        for k in range(seg):
            f = bm.faces.new([rings[i][k], rings[i][(k + 1) % seg], rings[i + 1][(k + 1) % seg], rings[i + 1][k]])
            for lp, uv in zip(f.loops, [(i * .12, k / seg * .6), (i * .12, (k + 1) / seg * .6), (i * .12 + .12, (k + 1) / seg * .6), (i * .12 + .12, k / seg * .6)]):
                lp[uvl].uv = uv
    bm.normal_update()
    return new_obj(name, bm, M_LIMB, smooth=True)


M_LIMB = pbr("dead_limb", "old_wood_floor", tint=(0.17, 0.13, 0.11), sat=0.4)
parts = [limb("limb_main", [(0.1, 0.0, 3.0), (0.75, -0.2, 4.1), (1.5, -0.5, 4.95), (2.4, -0.8, 5.2), (3.3, -1.0, 5.35), (4.2, -1.35, 5.95), (4.7, -1.4, 6.7)], 0.17, 0.018)]
rnd = random.Random(7)
for k in range(9):
    t = 0.45 + k * 0.06
    b = Vector((2.4, -0.8, 5.2)).lerp(Vector((4.5, -1.4, 6.35)), k / 8)
    d = Vector((rnd.uniform(-0.2, 1.0), rnd.uniform(-1.0, 1.0), rnd.uniform(0.3, 1.2))).normalized()
    e = b + d * rnd.uniform(0.5, 1.1)
    parts.append(limb(f"twig_{k}", [b, b.lerp(e, 0.5) + Vector((0, 0, 0.08)), e], 0.03, 0.004, 6))
wrap = [(2.4 + (i / 26 - 0.5) * 0.09, -0.8 + math.cos(i / 26 * math.tau * 2) * 0.125, 5.2 + math.sin(i / 26 * math.tau * 2) * 0.125) for i in range(27)]
parts.append(tube("limb_rope", wrap, 0.017, M_ROPE, seg=7))
export("hanging_limb", parts)

# ================================================================ collectibles
bm = bmesh.new()
bmesh.ops.create_icosphere(bm, subdivisions=3, radius=0.06)
for v in bm.verts:
    v.co *= 1 + noise.noise(v.co * 40) * 0.35
    v.co.z *= 0.7
uvl = bm.loops.layers.uv.new("UVMap")
o = new_obj("nugget", bm, M_SILVER)
o.location = (0, 0, 0.04)
export("silver_nugget", [o])

prof = []
bm = bmesh.new(); uvl = bm.loops.layers.uv.new("UVMap")
R, T = 0.42, 0.04
rows = []
for j in range(6):
    z = j / 5 * 0.24
    row = []
    for i in range(7):
        a = -0.45 + i / 6 * 0.9 + (math.sin(j * 1.7) * 0.05)
        r = R - z * 0.3
        row.append(bm.verts.new((math.sin(a) * r, math.cos(a) * r - R, z)))
    rows.append(row)
for j in range(5):
    for i in range(6):
        bm.faces.new((rows[j][i], rows[j][i + 1], rows[j + 1][i + 1], rows[j + 1][i]))
bmesh.ops.solidify(bm, geom=bm.faces[:], thickness=T)
o = new_obj("bell_shard", bm, M_BRONZE)
o.rotation_euler = (1.25, 0.2, 0)
o.location = (0, 0, 0.05)
export("bell_fragment", [o])

# ================================================================ side jobs
# Sealed shaft: a timber collar round a black pit, planked over with a gap gnawed through.
parts = []
for sx in (-1, 1):
    b = timber("shaft_sill", 3.2, 0.3, 0.28, 700 + sx, M_OAK, axis="X"); b.location = (-1.6, sx * 1.45, 0.02); parts.append(b)
    b = timber("shaft_sill", 2.6, 0.3, 0.28, 704 + sx, M_OAK, axis="Y"); b.location = (sx * 1.45, -1.3, 0.02); parts.append(b)
pit = strap("shaft_pit", 2.6, 6.0, 2.6, M_BLACK); pit.location = (0, 0, -3.0); parts.append(pit)
for k in range(7):
    if k in (3, 4):
        continue        # something came up through here
    b = timber("shaft_plank", 3.0, 0.34, 0.05, 710 + k, M_WOOD, axis="Y")
    b.location = (-1.2 + k * 0.4, -1.5, 0.3 + (0.02 if k % 2 else 0.0))
    b.rotation_euler.y = (k - 3) * 0.015
    parts.append(b)
bk = timber("shaft_plank_broken", 1.3, 0.34, 0.05, 719, M_WOOD, axis="Y")
bk.location = (0.1, 0.4, 0.15); bk.rotation_euler = (0.7, 0.1, 0.2); parts.append(bk)
for sx in (-1, 1):      # A-frame windlass posts with the crank gone
    p = timber("shaft_post", 2.4, 0.16, 0.16, 720 + sx, M_OAK); p.location = (sx * 1.7, 0, 0.0); p.rotation_euler.y = sx * 0.12; parts.append(p)
ax = pole("shaft_axle", 3.6, 0.09, 0.09, 724, M_OAK, seg=10); ax.rotation_euler = (0, math.pi / 2, 0); ax.location = (-1.8, 0, 2.15); parts.append(ax)
parts.append(tube("shaft_rope", [(0.2, 0, 2.1), (0.25, 0.05, 1.2), (0.2, 0.1, 0.2), (0.3, 0.2, -1.5)], 0.02, M_ROPE))
sg = timber("shaft_sign", 1.2, 0.36, 0.04, 726, M_OAK, axis="X"); sg.location = (-0.6, -1.75, 0.75); sg.rotation_euler.x = -1.2; parts.append(sg)
export("sealed_shaft", parts)

# Iron key from the bell tower: real torus bow ring, shank, teeth.
parts = []
bow_pts = [(math.cos(a) * 0.034, math.sin(a) * 0.034, 0.01) for a in [i * math.tau / 18 for i in range(19)]]
parts.append(tube("key_bow", bow_pts, 0.008, M_IRON, seg=8))
sh = pole("key_shank", 0.13, 0.008, 0.008, 730, M_IRON, seg=8); sh.rotation_euler = (math.pi / 2, 0, 0); sh.location = (0, 0.034, 0.01); parts.append(sh)
bit = strap("key_bit", 0.012, 0.010, 0.04, M_IRON); bit.location = (0.018, 0.148, 0.01); parts.append(bit)
bit2 = strap("key_bit2", 0.012, 0.010, 0.025, M_IRON); bit2.location = (0.014, 0.123, 0.01); parts.append(bit2)
export("iron_key", parts)

# A bundle of three letters tied with string.
parts = []
for k in range(3):
    e = strap("letter_env", 0.2, 0.004, 0.12, M_PAPER); e.location = (k * 0.006, k * 0.004, 0.003 + k * 0.005)
    e.rotation_euler.z = (k - 1) * 0.09; parts.append(e)
parts.append(tube("letter_string", [(-0.002, -0.07, 0.02), (-0.002, 0.07, 0.02)], 0.002, M_ROPE, seg=5))
parts.append(tube("letter_string2", [(-0.11, 0.0, 0.02), (0.11, 0.0, 0.02)], 0.002, M_ROPE, seg=5))
export("letter_bundle", parts)

# Bounty tag: a stamped brass disc on a cord, taken off a risen outlaw.
parts = []
bm = bmesh.new(); bmesh.ops.create_cone(bm, cap_ends=True, segments=24, radius1=0.045, radius2=0.042, depth=0.006)
o = new_obj("tag_disc", bm, M_BRASS); o.location = (0, 0, 0.004); parts.append(o)
for k in range(5):
    a = k / 5 * math.tau
    parts.append(rivet("tag_star", (math.sin(a) * 0.022, math.cos(a) * 0.022, 0.0075), 0.006, M_IRON))
parts.append(tube("tag_cord", [(0, 0.045, 0.004), (0.05, 0.09, 0.002), (0.12, 0.07, 0.002), (0.15, 0.0, 0.002)], 0.003, M_ROPE, seg=5))
export("bounty_tag", parts)

# ---------------------------------------------------------------- write
bpy.ops.object.select_all(action="SELECT")
bpy.ops.export_scene.gltf(filepath=os.path.join(OUT, "frontier_sites.glb"), export_format="GLB",
                          use_selection=True, export_image_format="JPEG", export_jpeg_quality=85,
                          export_apply=True)
print("EXPORTED", len(KIT))
