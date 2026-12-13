"""Split the scanned Colt SAA (colt_saa.glb, 758 loose parts) into its moving parts
and export assets/models/hero/colt_hero.glb with pivots on the real pins.

Run:  blender -b --factory-startup --python tools/blender/build_hero_colt.py -- <src.glb> <out.glb> [preview_dir]
Blender axes here: barrel +Y, up +Z, gun's right side +X (glTF export turns it into Godot -Z / +Y / +X).
"""
import bpy, sys, math
from mathutils import Vector

argv = sys.argv[sys.argv.index("--") + 1:]
SRC, OUT = argv[0], argv[1]
PREVIEW = argv[2] if len(argv) > 2 else ""

AXIS_Z = 0.1018           # cylinder axis height
HAMMER_PIVOT = Vector((0.0, -0.0256, 0.0870))
TRIGGER_PIVOT = Vector((0.0, -0.0016, 0.0750))
GATE_HINGE = Vector((0.0125, -0.0150, 0.0846))
MUZZLE = Vector((0.0, 0.2240, 0.1138))

bpy.ops.wm.read_factory_settings(use_empty=True)
bpy.ops.import_scene.gltf(filepath=SRC)
src = [o for o in bpy.context.scene.objects if o.type == 'MESH'][0]
bpy.context.view_layer.objects.active = src
for ob in bpy.context.scene.objects:
    ob.select_set(ob == src)
bpy.ops.object.parent_clear(type='CLEAR_KEEP_TRANSFORM')
bpy.ops.object.transform_apply(location=True, rotation=True, scale=True)
for ob in list(bpy.context.scene.objects):
    if ob.type != 'MESH':
        bpy.data.objects.remove(ob)
bpy.ops.object.mode_set(mode='EDIT'); bpy.ops.mesh.select_all(action='SELECT')
bpy.ops.mesh.separate(type='LOOSE'); bpy.ops.object.mode_set(mode='OBJECT')
parts = [p for p in bpy.context.scene.objects if p.type == 'MESH']

def bounds(p):
    vs = [p.matrix_world @ v.co for v in p.data.vertices]
    mn = Vector((min(v.x for v in vs), min(v.y for v in vs), min(v.z for v in vs)))
    mx = Vector((max(v.x for v in vs), max(v.y for v in vs), max(v.z for v in vs)))
    return mn, mx

def classify(mn, mx):
    c = (mn + mx) / 2
    ext = mx - mn
    # cylinder: fully inside the cylinder envelope; anything behind the rear face must be the ratchet on the axis
    if -0.0205 <= mn.x and mx.x <= 0.0205 and mn.y >= -0.0102 and mx.y <= 0.0336 and mn.z >= 0.0812 and mx.z <= 0.1225:
        if mx.y < -0.0075:
            r = math.hypot(c.x, c.z - AXIS_Z)
            if r < 0.0065 and max(ext.x, ext.z) < 0.013:
                return "Cylinder"
        else:
            return "Cylinder"
    # hammer: the thin blade in the frame slot behind the cylinder, up to the spur
    if mn.x >= -0.00335 and mx.x <= 0.00335 and mn.y >= -0.0475 and mx.y <= -0.0070 and mn.z >= 0.0645 and mx.z <= 0.1280 and c.z > 0.07:
        return "Hammer"
    # trigger blade inside the guard
    if mn.x >= -0.0026 and mx.x <= 0.0026 and mn.y >= -0.0245 and mx.y <= 0.0095 and mn.z >= 0.0410 and mx.z <= 0.0720:
        return "Trigger"
    # loading gate on the right side behind the cylinder
    if mn.x >= 0.0055 and mn.y >= -0.0275 and mx.y <= -0.0079 and mn.z >= 0.0838 and mx.z <= 0.1162:
        return "LoadingGate"
    # ejector rod and head, inside the housing under the barrel
    if mn.x >= 0.0029 and mn.y >= 0.0600 and mx.y <= 0.1430 and mn.z >= 0.0995 and mx.z <= 0.1090:
        return "Ejector"
    return "Frame"

groups = {}
for p in parts:
    mn, mx = bounds(p)
    groups.setdefault(classify(mn, mx), []).append(p)
for k, v in groups.items():
    print("GROUP", k, len(v), sum(len(p.data.polygons) for p in v))

def join(name, objs):
    bpy.ops.object.select_all(action='DESELECT')
    for o in objs:
        o.select_set(True)
    bpy.context.view_layer.objects.active = objs[0]
    bpy.ops.object.join()
    o = bpy.context.view_layer.objects.active
    o.name = name; o.data.name = name
    return o

objs = {k: join(k, v) for k, v in groups.items()}

def set_origin(o, point):
    cur = bpy.context.scene.cursor
    cur.location = point
    bpy.ops.object.select_all(action='DESELECT')
    o.select_set(True); bpy.context.view_layer.objects.active = o
    bpy.ops.object.origin_set(type='ORIGIN_CURSOR')

cyl = objs["Cylinder"]
mn, mx = bounds(cyl)
set_origin(cyl, Vector((0.0, (mn.y + mx.y) / 2, AXIS_Z)))
set_origin(objs["Hammer"], HAMMER_PIVOT)
set_origin(objs["Trigger"], TRIGGER_PIVOT)
set_origin(objs["LoadingGate"], GATE_HINGE)
emn, emx = bounds(objs["Ejector"])
set_origin(objs["Ejector"], (emn + emx) / 2)
set_origin(objs["Frame"], Vector((0, 0, 0)))

root = bpy.data.objects.new("ColtHero", None)
bpy.context.scene.collection.objects.link(root)
for k, o in objs.items():
    o.parent = root
    o.matrix_parent_inverse = root.matrix_world.inverted()
def marker(name, loc):
    e = bpy.data.objects.new(name, None)
    bpy.context.scene.collection.objects.link(e)
    e.location = loc; e.parent = root
marker("Muzzle", MUZZLE)
marker("CylinderAxis", Vector((0.0, -0.0063, AXIS_Z)))
for k, o in objs.items():
    print("PIVOT", k, tuple(round(v, 4) for v in o.location))

if PREVIEW:
    sc = bpy.context.scene
    sc.render.engine = 'BLENDER_WORKBENCH'
    sc.display.shading.color_type = 'OBJECT'
    sc.render.resolution_x = 1400; sc.render.resolution_y = 900
    cols = {"Frame": (0.55, 0.55, 0.58, 1), "Cylinder": (0.2, 0.6, 1, 1), "Hammer": (1, 0.25, 0.2, 1),
            "Trigger": (1, 0.85, 0.1, 1), "LoadingGate": (0.2, 1, 0.3, 1), "Ejector": (1, 0.3, 1, 1)}
    for k, o in objs.items():
        o.color = cols[k]
    cd = bpy.data.cameras.new("c"); cd.type = 'ORTHO'; cd.ortho_scale = 0.34
    cam = bpy.data.objects.new("c", cd); sc.collection.objects.link(cam); sc.camera = cam
    center = Vector((0.0, 0.06, 0.07))
    def shot(tag, d):
        cam.location = center + Vector(d).normalized()
        cam.rotation_euler = (center - cam.location).to_track_quat('-Z', 'Z').to_euler()
        sc.render.filepath = f"{PREVIEW}/hero_{tag}.png"
        bpy.ops.render.render(write_still=True)
    shot("rest_right", (1, 0, 0)); shot("rest_left", (-1, 0, 0))
    # actuated: hammer cocked, trigger pulled, gate open, ejector pushed, cylinder turned 30 deg
    objs["Hammer"].rotation_euler[0] = math.radians(48)
    objs["Trigger"].rotation_euler[0] = math.radians(-6)
    objs["LoadingGate"].rotation_euler[1] = math.radians(95)
    objs["Ejector"].location.y -= 0.032
    objs["Cylinder"].rotation_euler[1] = math.radians(30)
    shot("act_right", (1, 0, 0)); shot("act_rear", (0.6, -1, 0.35))
    objs["Hammer"].rotation_euler[0] = 0; objs["Trigger"].rotation_euler[0] = 0
    objs["LoadingGate"].rotation_euler[1] = 0; objs["Ejector"].location.y += 0.032; objs["Cylinder"].rotation_euler[1] = 0

bpy.ops.object.select_all(action='SELECT')
bpy.ops.export_scene.gltf(filepath=OUT, export_format='GLB', use_selection=False, export_yup=True,
                          export_apply=False, export_animations=False)
print("EXPORTED", OUT)
