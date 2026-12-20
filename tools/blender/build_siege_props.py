"""Chapter VI props for Red Hollow's siege, built headless in Blender:

  blender -b --factory-startup -P tools/blender/build_siege_props.py -- <project_dir>

Reuses the material and mesh helpers of build_cinder_props.py and writes
assets/models/cinder/siege_props.glb, one root empty per prop, origin on the ground at its foot
(Blender -Y is Godot +Z, so a prop's front faces Godot +Z).
  arc_lamp     Wren's carbon-arc street lamp: cast-iron base, fluted pole, swan-neck arm, a
               brass-capped glass globe ("Globe", emission off: lit from Godot) over the carbons
               at z 5.45, x 0.95; porcelain insulators and the feed cable running down
  switch_box   an oak junction box on a post with a brass knife switch; the blade is its own
               object "Blade", hinged at the box face (z 1.32), open at rest
  barricade    a street barricade of a wagon bed on its side, braced planks and sandbags
  cartwheel    a spoked wheel leaning on its rim, for dressing the barricades
  precentor_staff  the Precentor's black oak staff, origin at the grip: brass ferrule below,
               a brass crook at the top hanging a small bell metal handbell
  clerical_collar  a white band collar for Father Sandoval, origin at the centre of the neck
"""
import os, sys, math, random

argv = sys.argv[sys.argv.index("--") + 1:]
HERE = os.path.dirname(os.path.abspath(__file__))
src = open(os.path.join(HERE, "build_cinder_props.py"), encoding="utf-8").read()
exec(src[:src.index("# ---------------------------------------------------------------- props")])

import bpy
from mathutils import Vector

M_CAST = pbr("cast_iron", "metal_plate_02", tint=(0.16, 0.15, 0.15), sat=0.2, metallic=0.85, rough_mul=1.2)
M_GLASS = flat("arc_globe", (0.86, 0.88, 0.9), 0.08, 0.0, (1.0, 0.97, 0.9), 0.0)
M_CARBON = flat("carbon_rod", (0.05, 0.05, 0.05), 0.5)
M_PORCELAIN = flat("porcelain", (0.88, 0.86, 0.8), 0.25)
M_COPPER = flat("copper", (0.72, 0.4, 0.25), 0.35, 1.0)
M_CABLE = flat("tarred_cable", (0.03, 0.03, 0.03), 0.6)
M_SACK = pbr("sacking", "rough_linen", tint=(0.55, 0.45, 0.32), sat=0.6)
M_PLANK = pbr("barricade_plank", "planks_brown_10", tint=(0.8, 0.7, 0.6), sat=0.6)
M_RUST2 = pbr("wheel_iron", "metal_plate_02", tint=(0.32, 0.2, 0.14), sat=0.6, metallic=0.6)


def arc_lamp():
    parts = []
    # Cast base: a stepped plinth turned on a lathe, then the fluted pole.
    parts.append(lathe("LampBase", [(0.0, 0.0), (0.34, 0.0), (0.34, 0.08), (0.28, 0.12), (0.26, 0.4), (0.2, 0.46),
                                    (0.18, 0.72), (0.12, 0.8), (0.0, 0.8)], M_CAST, 24))
    pole = lathe("LampPole", [(0.0, 0.78), (0.085, 0.78), (0.075, 2.0), (0.065, 4.2), (0.06, 5.6), (0.075, 5.66), (0.0, 5.7)], M_CAST, 16)
    parts.append(pole)
    for i in range(8):
        a = i * math.tau / 8
        parts.append(rod("Flute", (math.cos(a) * 0.08, math.sin(a) * 0.08, 0.85), (math.cos(a) * 0.066, math.sin(a) * 0.066, 3.6), 0.012, M_CAST, 6))
    parts.append(lathe("Collar", [(0.0, 3.6), (0.1, 3.6), (0.11, 3.66), (0.1, 3.72), (0.0, 3.72)], M_CAST, 16))
    parts.append(lathe("Finial", [(0.0, 5.7), (0.05, 5.72), (0.03, 5.85), (0.0, 5.92)], M_CAST, 12))
    # Swan-neck arm: short rods along a curve out to the lamp.
    pts = []
    for k in range(13):
        t = k / 12.0
        pts.append((t * 0.95, 0.0, 5.55 + math.sin(t * math.pi) * 0.32 - t * 0.0))
    for k in range(12):
        parts.append(rod("Arm", pts[k], pts[k + 1], 0.03, M_CAST, 10))
    parts.append(rod("Brace", (0.0, 0, 5.05), (0.55, 0, 5.75), 0.018, M_CAST, 8))
    # The lamp: brass cap, regulator housing, glass globe and the two carbons inside.
    lx, lz = 0.95, 5.45
    parts.append(lathe("Cap", [(0.0, 0.3), (0.06, 0.3), (0.06, 0.22), (0.17, 0.16), (0.19, 0.1), (0.17, 0.06), (0.0, 0.06)], M_BRASS, 20, at=(lx, 0, lz)))
    parts.append(lathe("Regulator", [(0.0, 0.3), (0.05, 0.3), (0.05, 0.52), (0.0, 0.52)], M_CAST, 12, at=(lx, 0, lz)))
    parts.append(lathe("Globe", [(0.0, -0.36), (0.07, -0.35), (0.15, -0.28), (0.19, -0.16), (0.19, -0.02), (0.16, 0.06), (0.1, 0.07), (0.0, 0.07)], M_GLASS, 24, at=(lx, 0, lz)))
    parts.append(lathe("GlobeRing", [(0.155, 0.055), (0.185, 0.055), (0.185, 0.085), (0.155, 0.085)], M_BRASS, 20, at=(lx, 0, lz)))
    parts.append(rod("CarbonUpper", (lx, 0, lz + 0.05), (lx, 0, lz - 0.12), 0.012, M_CARBON, 8))
    parts.append(rod("CarbonLower", (lx, 0, lz - 0.17), (lx, 0, lz - 0.3), 0.012, M_CARBON, 8))
    parts.append(lathe("Drip", [(0.0, -0.36), (0.03, -0.37), (0.025, -0.4), (0.0, -0.41)], M_BRASS, 10, at=(lx, 0, lz)))
    # Insulators on a crossbar and the feed running down the pole.
    parts.append(block("CrossBar", (0.62, 0.07, 0.07), (0, 0, 4.9), M_OAK, 0.008))
    for x in (-0.26, 0.26):
        parts.append(lathe("Insulator", [(0.0, 0.0), (0.035, 0.0), (0.045, 0.05), (0.03, 0.07), (0.04, 0.1), (0.0, 0.12)], M_PORCELAIN, 12, at=(x, 0, 4.94)))
    parts.append(rod("FeedA", (0.26, 0, 5.05), (0.7, 0, 5.82), 0.007, M_CABLE, 6))
    parts.append(rod("FeedB", (0.07, 0.05, 4.85), (0.07, 0.05, 0.9), 0.009, M_CABLE, 6))
    for z in (1.4, 2.4, 3.4, 4.4):
        parts.append(lathe("Clamp", [(0.068, -0.015), (0.09, -0.015), (0.09, 0.015), (0.068, 0.015)], M_CAST, 12, at=(0, 0, z)))
    return group("arc_lamp", parts)


def switch_box():
    parts = [block("Post", (0.12, 0.12, 1.6), (0, 0.1, 0.8), M_OAK, 0.01, warp=0.004, seed=3, cuts=3)]
    parts.append(block("Box", (0.42, 0.18, 0.5), (0, -0.04, 1.3), M_OAK, 0.012, cuts=2))
    parts.append(block("Lid", (0.46, 0.03, 0.54), (0, -0.14, 1.3), M_PLANK, 0.008))
    parts.append(block("Slate", (0.3, 0.02, 0.36), (0, -0.16, 1.3), flat("slate", (0.08, 0.085, 0.09), 0.55), 0.004))
    for x in (-0.06, 0.06):
        parts.append(block("Jaw", (0.02, 0.05, 0.06), (x, -0.19, 1.42), M_COPPER, 0.003))
        parts.append(block("Hinge", (0.02, 0.05, 0.05), (x, -0.19, 1.18), M_COPPER, 0.003))
    # The blade swings on the hinge pins (z 1.18); at rest it hangs open, tipped out 70 degrees.
    blade = group("Blade", [block("BladeBar", (0.16, 0.012, 0.26), (0, 0, 0.13), M_COPPER, 0.003),
                            rod("BladeGrip", (0, 0, 0.26), (0, -0.09, 0.28), 0.012, M_CAST, 8),
                            lathe("BladeKnob", [(0.0, 0.0), (0.025, 0.01), (0.025, 0.06), (0.0, 0.07)], flat("bakelite", (0.06, 0.03, 0.02), 0.35), 10, at=(0, -0.09, 0.28))])
    blade.location = (0, -0.19, 1.18)
    blade.rotation_euler = (math.radians(70), 0, 0)
    parts.append(blade)
    parts.append(rod("Conduit", (0.0, 0.0, 1.05), (0.0, 0.05, 0.0), 0.02, M_CABLE, 8))
    return group("switch_box", parts)


def barricade():
    rnd = random.Random(61)
    parts = []
    # A wagon bed on its side: floor planks standing up, side boards and iron straps.
    for k in range(7):
        parts.append(block("BedPlank", (0.24, 0.06, 1.25), (-1.5 + k * 0.5 + rnd.uniform(-0.02, 0.02), 0, 0.62), M_PLANK, 0.01, (rnd.uniform(-2, 2), rnd.uniform(-3, 3), 0), 0.006, k, 0.8, cuts=3))
    for z in (0.18, 1.08):
        parts.append(block("BedRail", (3.4, 0.1, 0.12), (0, 0.06, z), M_OAK, 0.01, warp=0.006, seed=int(z * 10)))
        parts.append(block("Strap", (3.42, 0.012, 0.05), (0, -0.04, z), M_IRON, 0.003))
    # Raking braces behind, and sandbags along the foot.
    for x in (-1.2, 0.0, 1.2):
        parts.append(rod("Brace", (x, 0.08, 1.0), (x + rnd.uniform(-0.1, 0.1), 0.95, 0.0), 0.04, M_OAK, 8))
    def _pillow_sandbag(name, c, yaw_deg, seed_v):
        bm = bmesh.new()
        bmesh.ops.create_cube(bm, size=1.0)
        bmesh.ops.subdivide_edges(bm, edges=bm.edges[:], cuts=4, use_grid_fill=True)
        for v in bm.verts:
            nx, ny, nz = v.co.x * 2.0, v.co.y * 2.0, v.co.z * 2.0
            bulge = math.sqrt(max(0.18, 1.0 - 0.52 * (nx * nx + ny * ny)))
            pinch = 1.0 - 0.35 * pow(abs(nx), 2.5)
            v.co.x *= 0.46
            v.co.y *= 0.30 * pinch
            v.co.z *= 0.17 * bulge
            v.co.z += (math.sin(nx * 2.5 + seed_v) * 0.008)
        bmesh.ops.rotate(bm, matrix=Matrix.Rotation(math.radians(yaw_deg), 3, 'Z'), verts=bm.verts)
        bmesh.ops.translate(bm, vec=Vector(c), verts=bm.verts)
        box_uv(bm, 1.4)
        return new_obj(name, bm, M_SACK, smooth=True)

    for k in range(9):
        x = -1.7 + k * 0.42 + rnd.uniform(-0.05, 0.05)
        parts.append(_pillow_sandbag("Sandbag", (x, -0.25, 0.085), rnd.uniform(-12, 12), k * 1.7))
    for k in range(4):
        x = -1.45 + k * 0.9 + rnd.uniform(-0.05, 0.05)
        parts.append(_pillow_sandbag("SandbagTop", (x, -0.27, 0.24), rnd.uniform(-15, 15), 20.0 + k * 2.3))
    return group("barricade", parts)


def wagon_wheel():
    parts = []
    rim = lathe("Rim", [(0.56, -0.035), (0.62, -0.035), (0.62, 0.035), (0.56, 0.035)], M_OAK, 40)
    tyre = lathe("Tyre", [(0.62, -0.04), (0.64, -0.04), (0.64, 0.04), (0.62, 0.04)], M_RUST2, 40)
    hub = lathe("Hub", [(0.0, -0.12), (0.09, -0.12), (0.11, -0.05), (0.11, 0.05), (0.09, 0.12), (0.0, 0.12)], M_OAK, 16)
    parts += [rim, tyre, hub]
    for i in range(12):
        a = i * math.tau / 12
        parts.append(rod("Spoke", (math.cos(a) * 0.1, math.sin(a) * 0.1, 0), (math.cos(a) * 0.57, math.sin(a) * 0.57, 0), 0.022, M_OAK, 8))
    w = group("wheel_body", parts)
    w.rotation_euler = (math.radians(90), 0, 0)
    w.location = (0, 0, 0.64)
    root = group("cartwheel", [w])
    return root


def precentor_staff():
    parts = []
    parts.append(lathe("Staff", [(0.0, -0.95), (0.016, -0.95), (0.019, -0.6), (0.021, 0.0), (0.02, 0.85), (0.0, 0.86)], M_IRON if False else M_LEATHER, 12, closed=True))
    parts.append(lathe("Ferrule", [(0.0, -1.0), (0.012, -1.0), (0.02, -0.93), (0.022, -0.9), (0.0, -0.9)], M_BRASS, 12, closed=True))
    parts.append(lathe("Grip", [(0.023, -0.12), (0.026, -0.1), (0.026, 0.1), (0.023, 0.12)], M_BRASS, 14))
    # The crook: a brass hook bent over the top of the staff.
    pts = []
    for i in range(15):
        a = math.pi * i / 14
        pts.append(Vector((0.09 - math.cos(a) * 0.09, 0, 0.86 + math.sin(a) * 0.11)))
    for a, b in zip(pts[:-1], pts[1:]):
        parts.append(rod("Crook", a, b, 0.012, M_BRASS, 10))
    parts.append(rod("BellChain", (0.18, 0, 0.86), (0.18, 0, 0.78), 0.004, M_BRASS, 6))
    parts.append(lathe("Handbell", [(0.0, 0.78), (0.012, 0.78), (0.022, 0.76), (0.03, 0.72), (0.042, 0.67), (0.058, 0.63), (0.062, 0.62), (0.0, 0.62)], M_BELL, 24, at=(0.18, 0, 0), closed=True))
    return group("precentor_staff", parts)


def clerical_collar():
    band = lathe("CollarBand", [(0.068, -0.022), (0.074, -0.022), (0.074, 0.022), (0.068, 0.022)], M_COLLAR, 32)
    return group("clerical_collar", [band])


roots = [arc_lamp(), switch_box(), barricade(), wagon_wheel(), precentor_staff(), clerical_collar()]
bpy.ops.export_scene.gltf(filepath=os.path.join(OUT, "siege_props.glb"), export_format="GLB",
                          export_apply=True, export_yup=True, export_image_format="JPEG")
print("EXPORTED", len(roots))
