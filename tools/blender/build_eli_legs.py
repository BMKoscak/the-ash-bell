"""Eli's own legs, for when he can see them: in the saddle, on a ladder, stepping up to a train.

  blender -b --factory-startup -P tools/blender/build_eli_legs.py -- <project_dir> [preview.png]

Writes assets/models/hero/eli_legs.glb: three pieces of a left leg, each with its joint at the origin
and hanging down Godot -Y, toes to Godot -Z. The right leg is the same mirrored.
  thigh  hip to knee, 0.44 m, the skirt of a duster lying over it
  shin   knee to ankle, 0.42 m, trouser over a tall boot shaft
  boot   ankle down, 0.105 m to the sole, spur on the heel
"""
import os, sys, math, random

argv = sys.argv[sys.argv.index("--") + 1:]
HERE = os.path.dirname(os.path.abspath(__file__))
src = open(os.path.join(HERE, "build_cinder_props.py"), encoding="utf-8").read()
exec(src[:src.index("# ---------------------------------------------------------------- props")])

M_TWILL = pbr("trouser_twill", "rough_linen", tint=(0.20, 0.165, 0.135), sat=0.6)
M_DUSTER = pbr("duster_skirt", "rough_linen", tint=(0.30, 0.215, 0.145), sat=0.7)
M_BOOT = pbr("boot_leather", "clay_plaster", tint=(0.17, 0.085, 0.045), sat=0.9, rough_mul=0.6)
M_SOLE = flat("boot_sole", (0.045, 0.03, 0.022), 0.85)
M_STITCH = flat("boot_stitch", (0.42, 0.30, 0.17), 0.8)
M_SPUR = flat("spur_steel", (0.42, 0.40, 0.37), 0.38, 1.0)


def tube(name, rings, mat, seg=40, wrinkle=0.0, scale=9.0, seed=0, cap=False, uv=(1.4, 2.6), arc=None):
    """Rings are (x, y, z, rx, ry); y forward is Blender +Y (Godot -Z)."""
    bm = bmesh.new()
    uvl = bm.loops.layers.uv.new("UVMap")
    n = seg if arc is None else seg + 1
    rows = []
    for (x, y, z, rx, ry) in rings:
        row = []
        for i in range(n):
            a = (math.tau * i / seg) if arc is None else math.radians(arc[0] + (arc[1] - arc[0]) * i / seg)
            c, s = math.cos(a), math.sin(a)
            p = Vector((x + c * rx, y + s * ry, z))
            if wrinkle:
                k = noise.noise(Vector((c * 1.3 + seed, s * 1.3, z * scale)))
                k += 0.5 * noise.noise(Vector((c * 2.6, s * 2.6 + seed, z * scale * 2.1)))
                p += Vector((c, s, 0)) * k * wrinkle
            row.append(bm.verts.new(p))
        rows.append(row)
    for j in range(len(rows) - 1):
        for i in range(n if arc is None else n - 1):
            i2 = (i + 1) % n
            f = bm.faces.new((rows[j][i], rows[j + 1][i], rows[j + 1][i2], rows[j][i2]))
            for lp, (jj, ii) in zip(f.loops, [(j, i), (j + 1, i), (j + 1, i + 1), (j, i + 1)]):
                lp[uvl].uv = (ii / seg * uv[0], jj / (len(rows) - 1) * uv[1] * 0.5)
    if cap:
        bm.faces.new(rows[0])
        bm.faces.new(list(reversed(rows[-1])))
    bmesh.ops.recalc_face_normals(bm, faces=bm.faces[:])
    if arc is not None:
        r = bmesh.ops.extrude_face_region(bm, geom=bm.faces[:])
        for v in [v for v in r["geom"] if isinstance(v, bmesh.types.BMVert)]:
            v.co += Vector((v.co.x, v.co.y, 0)).normalized() * 0.004
        bmesh.ops.recalc_face_normals(bm, faces=bm.faces[:])
    return new_obj(name, bm, mat)


def lerp_rings(keys, n):
    out = []
    for k in range(n + 1):
        t = k / n * (len(keys) - 1)
        i = min(int(t), len(keys) - 2)
        u = t - i
        u = u * u * (3 - 2 * u)
        out.append(tuple(a + (b - a) * u for a, b in zip(keys[i], keys[i + 1])))
    return out


def thigh():
    keys = [(0, 0.0, 0.05, 0.098, 0.108), (0, 0.006, -0.08, 0.096, 0.104), (0, 0.010, -0.22, 0.084, 0.090), (0, 0.012, -0.36, 0.073, 0.078), (0, 0.010, -0.44, 0.069, 0.074), (0, 0.004, -0.485, 0.058, 0.062)]
    parts = [tube("Trouser", lerp_rings(keys, 60), M_TWILL, 44, 0.0065, 9.0, 1, True)]
    skirt = [(0, 0.012, 0.05, 0.112, 0.122), (0, 0.016, -0.10, 0.112, 0.120), (0, 0.020, -0.22, 0.108, 0.114), (0, 0.022, -0.315, 0.112, 0.112)]
    parts.append(tube("Skirt", lerp_rings(skirt, 40), M_DUSTER, 44, 0.010, 5.0, 7, False, (1.4, 2.0), (75, 325)))
    return group("thigh", parts)


def shin():
    keys = [(0, 0.0, 0.035, 0.060, 0.064), (0, 0.004, -0.02, 0.066, 0.071), (0, -0.004, -0.10, 0.068, 0.074), (0, -0.008, -0.17, 0.067, 0.074), (0, -0.007, -0.205, 0.064, 0.070)]
    parts = [tube("Trouser", lerp_rings(keys, 34), M_TWILL, 44, 0.0055, 13.0, 4, True)]
    shaft = [(0, -0.008, -0.150, 0.071, 0.078), (0, -0.008, -0.22, 0.067, 0.075), (0, -0.006, -0.31, 0.056, 0.063), (0, -0.002, -0.385, 0.047, 0.056), (0, 0.004, -0.43, 0.047, 0.060)]
    parts.append(tube("Shaft", lerp_rings(shaft, 44), M_BOOT, 44, 0.0030, 16.0, 9, True))
    top = [(0, -0.008, -0.146, 0.0725, 0.0795), (0, -0.008, -0.151, 0.0745, 0.0815), (0, -0.008, -0.160, 0.0735, 0.0805)]
    parts.append(tube("Piping", lerp_rings(top, 6), M_STITCH, 44))
    for s in (-1, 1):       # pull straps
        parts.append(block("Strap", (0.006, 0.030, 0.050), (s * 0.0735, -0.008, -0.150), M_BOOT, 0.002))
    for k in range(3):      # rows of stitching down the outside
        for s in (-1, 1):
            pts = []
            for i in range(13):
                z = -0.175 - i * 0.0105
                r = 0.0705 - (i / 12) ** 1.5 * 0.012
                a = s * (0.30 + 0.16 * k) + 0.10 * math.sin(i * 0.9)
                pts.append(Vector((math.cos(a) * (r + 0.0015), -0.008 + math.sin(a) * (r * 1.12 + 0.0015), z)))
            for a, b in zip(pts, pts[1:]):
                parts.append(rod("Stitch", a, b, 0.0009, M_STITCH, 5))
                q = [Vector((-p.x, p.y, p.z)) for p in (a, b)]
                parts.append(rod("Stitch", q[0], q[1], 0.0009, M_STITCH, 5))
    return group("shin", parts)


def boot():
    # Lofted along the foot: heel at the back, instep, narrowing to a snipped toe.
    secs = [(-0.074, 0.030, -0.082, 0.004), (-0.066, 0.036, -0.084, 0.022), (-0.040, 0.041, -0.084, 0.036), (0.0, 0.043, -0.083, 0.034), (0.040, 0.041, -0.084, 0.004),
            (0.085, 0.045, -0.086, -0.024), (0.125, 0.046, -0.087, -0.037), (0.160, 0.039, -0.086, -0.045), (0.187, 0.024, -0.083, -0.053), (0.200, 0.010, -0.077, -0.062)]
    bm = bmesh.new()
    uvl = bm.loops.layers.uv.new("UVMap")
    seg = 32
    rows = []
    dense = lerp_rings(secs, 36)
    for (y, hw, z0, z1) in dense:
        row = []
        for i in range(seg):
            a = math.tau * i / seg
            c, s = math.cos(a), math.sin(a)
            h = (z1 - z0) / 2
            crease = 0.0016 * math.sin(y * 260) * max(0.0, 1 - abs(y - 0.075) / 0.035) * max(0.0, s)
            sq = abs(c) ** 0.75 * (1 if c > 0 else -1)
            row.append(bm.verts.new((sq * hw * (1.0 if s < 0.2 else 1.0 - 0.18 * s), y, (z0 + z1) / 2 + s * h + crease)))
        rows.append(row)
    for j in range(len(rows) - 1):
        for i in range(seg):
            i2 = (i + 1) % seg
            f = bm.faces.new((rows[j][i], rows[j][i2], rows[j + 1][i2], rows[j + 1][i]))
            for lp, (jj, ii) in zip(f.loops, [(j, i), (j, i + 1), (j + 1, i + 1), (j + 1, i)]):
                lp[uvl].uv = (ii / seg * 1.2, jj / 36 * 1.0)
    bm.faces.new(rows[0]); bm.faces.new(list(reversed(rows[-1])))
    bmesh.ops.recalc_face_normals(bm, faces=bm.faces[:])
    parts = [new_obj("Vamp", bm, M_BOOT)]
    # Sole and stacked heel.
    pts = [(y, hw + 0.0045) for (y, hw, _a, _b) in dense if y > -0.02]
    bm = bmesh.new()
    vs = [bm.verts.new((hw, y, -0.085)) for y, hw in pts] + [bm.verts.new((-hw, y, -0.085)) for y, hw in reversed(pts)]
    f = bm.faces.new(vs)
    r = bmesh.ops.extrude_face_region(bm, geom=[f])
    bmesh.ops.translate(bm, vec=(0, 0, -0.008), verts=[v for v in r["geom"] if isinstance(v, bmesh.types.BMVert)])
    bmesh.ops.recalc_face_normals(bm, faces=bm.faces[:])
    box_uv(bm, 4)
    parts.append(new_obj("Sole", bm, M_SOLE, False))
    heel = [(0, -0.044, -0.080, 0.039, 0.036), (0, -0.042, -0.100, 0.035, 0.032), (0, -0.040, -0.113, 0.034, 0.031)]
    parts.append(tube("Heel", lerp_rings(heel, 8), M_SOLE, 28, 0, 1, 0, True))
    # Collar where the shaft folds, spur band, shank and rowel.
    parts.append(tube("Ankle", lerp_rings([(0, 0.004, 0.045, 0.0465, 0.058), (0, 0.004, 0.012, 0.0475, 0.060), (0, 0.006, -0.020, 0.0450, 0.056), (0, 0.006, -0.05, 0.040, 0.050)], 24), M_BOOT, 36, 0.0022, 34.0, 3))
    band = [(math.cos(math.radians(a)) * 0.0455, -0.012 + math.sin(math.radians(a)) * 0.066, -0.052 + 0.004 * math.sin(math.radians(a))) for a in range(170, 371, 10)]
    for a, b in zip(band, band[1:]):
        parts.append(rod("Band", a, b, 0.0036, M_SPUR, 8))
    parts.append(rod("Shank", (0, -0.074, -0.054), (0, -0.104, -0.060), 0.0038, M_SPUR, 10))
    for k in range(10):
        a = math.tau * k / 10
        parts.append(rod("Rowel", (0, -0.112, -0.061), (0, -0.112 + math.cos(a) * 0.017, -0.061 + math.sin(a) * 0.017), 0.0016, M_SPUR, 6))
    h = lathe("RowelHub", [(0.0, -0.0025), (0.008, -0.0025), (0.008, 0.0025), (0.0, 0.0025)], M_SPUR, 16)
    h.rotation_euler = (0, math.pi / 2, 0)
    h.location = (0, -0.112, -0.061)
    parts.append(h)
    st = [Vector((math.cos(a) * 0.043, 0.035 + math.sin(a) * 0.050, 0.013 - 0.055 * max(0, math.sin(a)))) for a in (math.radians(d) for d in range(0, 181, 12))]
    for a, b in zip(st, st[1:]):
        parts.append(rod("StrapLeather", a, b, 0.0055, M_BOOT, 8))
    return group("boot", parts)


roots = [thigh(), shin(), boot()]
for r in roots:             # one mesh per piece
    kids = [c for c in r.children]
    bpy.ops.object.select_all(action="DESELECT")
    for c in kids:
        c.select_set(True)
    bpy.context.view_layer.objects.active = kids[0]
    bpy.ops.object.transform_apply(location=True, rotation=True, scale=True)
    bpy.ops.object.join()
    kids[0].name = r.name + "_mesh"
bpy.ops.export_scene.gltf(filepath=os.path.join(argv[0], "assets", "models", "hero", "eli_legs.glb"), export_format="GLB",
                          export_apply=True, export_yup=True, export_image_format="JPEG")
print("EXPORTED", len(roots), sum(len(c.data.polygons) for r in roots for c in r.children))
exec(open(os.path.join(HERE, "_preview.py"), encoding="utf-8").read())
preview(roots, argv, {"thigh": (0, 0, 1.0), "shin": (0, 0, 0.56), "boot": (0, 0, 0.115)}, (1.5, 1.2, 0.9), (0, 0.02, 0.5), 50)
