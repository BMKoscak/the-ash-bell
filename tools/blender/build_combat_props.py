"""Small things that matter in a fight, built headless in Blender:

  blender -b --factory-startup -P tools/blender/build_combat_props.py -- <project_dir>

Writes assets/models/frontier/combat_props.glb, one root empty per prop.
  tonic_bottle   Wren's bitters: a moulded amber bottle, cork, wax seal, paper label, twine
  cartridge_box  a pasteboard box of .45 Colt with the lid slid open and rounds showing
  enemy_colt     a worn single-action the dead carry; origin at the grip, barrel along Blender +Y
                 (Godot -Z)
"""
import os, sys, math, random

argv = sys.argv[sys.argv.index("--") + 1:]
HERE = os.path.dirname(os.path.abspath(__file__))
src = open(os.path.join(HERE, "build_cinder_props.py"), encoding="utf-8").read()
exec(src[:src.index("# ---------------------------------------------------------------- props")])

import bpy
from mathutils import Vector

M_AMBER = flat("amber_glass", (0.16, 0.045, 0.008), 0.06)
M_CORK = flat("cork", (0.42, 0.28, 0.16), 0.9)
M_WAX = flat("sealing_wax", (0.38, 0.03, 0.025), 0.35)
M_LABEL = pbr("bitters_label", "rough_linen", tint=(0.95, 0.86, 0.66), sat=0.5)
M_INK = flat("label_ink", (0.05, 0.03, 0.02), 0.8)
M_TWINE = flat("twine", (0.45, 0.34, 0.2), 0.95)
M_CARD = pbr("pasteboard", "rough_linen", tint=(0.55, 0.38, 0.2), sat=0.7)
M_CASE = flat("cartridge_brass", (0.78, 0.55, 0.22), 0.28, 1.0)
M_LEAD = flat("lead", (0.26, 0.26, 0.28), 0.55, 0.6)
M_GUNSTEEL = pbr("worn_gunsteel", "metal_plate_02", tint=(0.2, 0.19, 0.19), sat=0.2, metallic=0.9, rough_mul=0.9)
M_GRIP = pbr("worn_walnut", "planks_brown_10", tint=(0.42, 0.24, 0.14), sat=0.9)


def tonic_bottle():
    r = 0.042
    parts = [lathe("Glass", [(0.0, 0.004), (r * 0.8, 0.0), (r, 0.008), (r, 0.125), (r * 0.96, 0.138), (r * 0.62, 0.156),
                             (r * 0.36, 0.170), (r * 0.33, 0.205), (r * 0.45, 0.208), (r * 0.45, 0.220), (r * 0.33, 0.222), (0.0, 0.222)], M_AMBER, 32)]
    parts.append(lathe("Label", [(r + 0.0006, 0.035), (r + 0.0012, 0.036), (r + 0.0012, 0.108), (r + 0.0006, 0.109)], M_LABEL, 32))
    for z, h in ((0.101, 0.0012), (0.080, 0.010), (0.070, 0.0010), (0.062, 0.0010), (0.054, 0.0010), (0.042, 0.0012)):
        parts.append(lathe("LabelLine", [(r + 0.0012, z), (r + 0.0017, z), (r + 0.0017, z + h), (r + 0.0012, z + h)], M_INK, 32))
    parts.append(lathe("Cork", [(0.0, 0.218), (r * 0.29, 0.218), (r * 0.33, 0.238), (0.0, 0.240)], M_CORK, 16))
    parts.append(lathe("Wax", [(r * 0.46, 0.206), (r * 0.52, 0.207), (r * 0.50, 0.222), (r * 0.38, 0.230), (r * 0.30, 0.229)], M_WAX, 20))
    for k in range(3):
        z = 0.176 + k * 0.004
        parts.append(lathe("Twine", [(r * 0.36, z), (r * 0.42, z + 0.0018), (r * 0.36, z + 0.0036)], M_TWINE, 16))
    return group("tonic_bottle", parts)


def round_at(x, y, z):
    return [lathe("Case", [(0.0, 0.0), (0.0062, 0.0), (0.0062, 0.0014), (0.0054, 0.002), (0.0054, 0.031), (0.0, 0.031)], M_CASE, 14, at=(x, y, z)),
            lathe("Bullet", [(0.0052, 0.030), (0.0052, 0.034), (0.0042, 0.040), (0.0, 0.043)], M_LEAD, 14, at=(x, y, z))]


def cartridge_box():
    rnd = random.Random(45)
    w, d, h, t = 0.135, 0.075, 0.04, 0.0025
    parts = [block("Base", (w, d, t), (0, 0, t / 2), M_CARD, 0.0006)]
    for s in (-1, 1):
        parts.append(block("Side", (w, t, h), (0, s * (d / 2 - t / 2), h / 2), M_CARD, 0.0006))
        parts.append(block("End", (t, d, h), (s * (w / 2 - t / 2), 0, h / 2), M_CARD, 0.0006))
    parts.append(block("Lid", (w * 1.03, d * 1.05, 0.018), (-0.055, 0.035, 0.012), M_CARD, 0.001, (8, -14, 24)))
    parts.append(block("LidLabel", (w * 0.7, d * 0.6, 0.0008), (-0.055, 0.035, 0.0225), M_LABEL, 0.0002, (8, -14, 24)))
    for i in range(8):
        for j in range(4):
            if rnd.random() < 0.16:
                continue
            parts += round_at(-0.054 + i * 0.0155, -0.024 + j * 0.016, 0.004)
    for _ in range(4):
        x, y, a = rnd.uniform(0.07, 0.14), rnd.uniform(-0.07, 0.07), rnd.uniform(0, 6.28)
        for o in round_at(0, 0, 0):
            o.rotation_euler = (math.pi / 2, 0, a)
            o.location = (x, y, 0.0062)
            parts.append(o)
    return group("cartridge_box", parts)


def loft(name, rings, mat):
    n = len(rings[0])
    verts = [v for r in rings for v in r]
    faces = [(k * n + i, k * n + (i + 1) % n, (k + 1) * n + (i + 1) % n, (k + 1) * n + i) for k in range(len(rings) - 1) for i in range(n)]
    faces += [tuple(range(n))[::-1], tuple(range((len(rings) - 1) * n, len(rings) * n))]
    me = bpy.data.meshes.new(name)
    me.from_pydata(verts, [], faces)
    uv = me.uv_layers.new(name="UVMap")
    for poly in me.polygons:
        for li in poly.loop_indices:
            vi = me.loops[li].vertex_index
            uv.data[li].uv = ((vi % n) / n, (vi // n) / len(rings))
        poly.use_smooth = len(poly.vertices) == 4
    me.materials.append(mat)
    o = bpy.data.objects.new(name, me)
    bpy.context.collection.objects.link(o)
    bpy.context.view_layer.objects.active = o
    bpy.ops.object.select_all(action="DESELECT")
    o.select_set(True)
    bpy.ops.object.mode_set(mode="EDIT")
    bpy.ops.mesh.select_all(action="SELECT")
    bpy.ops.mesh.normals_make_consistent(inside=False)
    bpy.ops.object.mode_set(mode="OBJECT")
    return o


def enemy_colt():
    # Barrel along +Y. Bore line at z 0.062, grip dropping from the origin.
    z = 0.062
    parts = [rod("Barrel", (0, 0.055, z), (0, 0.235, z), 0.0088, M_GUNSTEEL, 20)]
    parts.append(rod("EjectorTube", (0.009, 0.075, z - 0.012), (0.009, 0.185, z - 0.012), 0.0048, M_GUNSTEEL, 12))
    parts.append(block("FrontSight", (0.0025, 0.014, 0.010), (0, 0.224, z + 0.012), M_GUNSTEEL, 0.001))
    cyl = lathe("Cylinder", [(0.0, -0.021), (0.019, -0.021), (0.0205, -0.018), (0.0205, 0.018), (0.018, 0.021), (0.0, 0.021)], M_GUNSTEEL, 30)
    cyl.rotation_euler = (math.pi / 2, 0, 0)
    cyl.location = (0, 0.030, z - 0.006)
    parts.append(cyl)
    for i in range(6):
        a = math.tau * (i + 0.5) / 6
        parts.append(rod("Flute", (math.cos(a) * 0.0208, 0.034, z - 0.006 + math.sin(a) * 0.0208), (math.cos(a) * 0.0208, 0.052, z - 0.006 + math.sin(a) * 0.0208), 0.0036, M_INK, 8))
    parts.append(block("TopStrap", (0.013, 0.066, 0.006), (0, 0.026, z + 0.0175), M_GUNSTEEL, 0.0015))
    parts.append(block("FrameFront", (0.016, 0.010, 0.042), (0, 0.057, z - 0.004), M_GUNSTEEL, 0.002))
    parts.append(block("Recoil", (0.030, 0.012, 0.044), (0, 0.001, z - 0.004), M_GUNSTEEL, 0.005))
    parts.append(block("LowerFrame", (0.015, 0.068, 0.012), (0, 0.024, z - 0.032), M_GUNSTEEL, 0.003))
    pts = [(0, 0.044, z - 0.037), (0, 0.040, z - 0.054), (0, 0.026, z - 0.062), (0, 0.011, z - 0.056), (0, 0.005, z - 0.040)]
    for a, b in zip(pts, pts[1:]):
        parts.append(rod("Guard", a, b, 0.0024, M_GUNSTEEL, 8))
    parts.append(block("Trigger", (0.003, 0.005, 0.018), (0, 0.024, z - 0.046), M_GUNSTEEL, 0.001, (18, 0, 0)))
    parts.append(block("Hammer", (0.006, 0.010, 0.026), (0, -0.009, z + 0.012), M_GUNSTEEL, 0.002, (32, 0, 0)))
    parts.append(block("Spur", (0.007, 0.016, 0.004), (0, -0.021, z + 0.020), M_GUNSTEEL, 0.0015, (22, 0, 0)))
    # Plough-handle grip: one carved piece, ovals lofted along a swept curve.
    rings = []
    for k in range(13):
        f = k / 12.0
        cy = -0.010 - 0.034 * f ** 1.5
        cz = z - 0.018 - 0.086 * f
        half_w = 0.0115 + 0.0045 * math.sin(f * math.pi * 0.55) ** 2
        half_d = 0.0150 + 0.0060 * f ** 2
        tilt = math.radians(-14 - 16 * f)
        rings.append([(half_w * math.cos(t), cy + half_d * math.sin(t) * math.cos(tilt), cz + half_d * math.sin(t) * math.sin(tilt))
                      for t in (math.tau * i / 20 for i in range(20))])
    parts.append(loft("Grip", rings, M_GRIP))
    parts.append(rod("BackStrap", (0, -0.022, z - 0.010), (0, -0.034, z - 0.050), 0.0034, M_GUNSTEEL, 8))
    return group("enemy_colt", parts)


roots = [tonic_bottle(), cartridge_box(), enemy_colt()]
OUT_DIR = os.path.join(argv[0], "assets", "models", "frontier")
bpy.ops.export_scene.gltf(filepath=os.path.join(OUT_DIR, "combat_props.glb"), export_format="GLB",
                          export_apply=True, export_yup=True, export_image_format="JPEG")
print("EXPORTED", len(roots))
