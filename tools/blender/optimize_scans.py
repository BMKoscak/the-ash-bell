"""Headless Blender optimizer for mega-poly Poly Haven scans.

Usage:
  blender -b --factory-startup -P tools/blender/optimize_scans.py -- <project_dir>

Reads assets/models/ph/<id>/<id>.gltf, decimates each mesh object down to a
game-ready face budget (keeping UVs, normals, and materials), downscales packed
textures to max 1024x1024, and exports assets/models/ph_opt/<id>.glb.
Leaves originals in assets/models/ph/ untouched.
"""
import os
import sys
import bpy

argv = sys.argv[sys.argv.index("--") + 1:] if "--" in sys.argv else ["."]
PROJ = os.path.abspath(argv[0])
SRC_DIR = os.path.join(PROJ, "assets", "models", "ph")
OUT_DIR = os.path.join(PROJ, "assets", "models", "ph_opt")
os.makedirs(OUT_DIR, exist_ok=True)

TARGETS = {
    "searsia_burchellii": 4000,
    "didelta_spinosa": 2500,
    "leipoldtia_schultzei": 2500,
    "othonna_cerarioides": 1500,
    "bark_debris_01": 1200,
    "quiver_tree_01": 5000,
    "namaqualand_cliff_02": 6000,
    "namaqualand_cliff_01": 4500,
}

MAX_TEX = 1024


def optimize_one(asset_id: str, face_budget: int) -> None:
    src = os.path.join(SRC_DIR, asset_id, asset_id + ".gltf")
    if not os.path.exists(src):
        print(f"[SKIP] Missing {src}")
        return
    dst = os.path.join(OUT_DIR, asset_id + ".glb")
    bpy.ops.wm.read_factory_settings(use_empty=True)
    bpy.ops.import_scene.gltf(filepath=src)

    meshes = [o for o in bpy.data.objects if o.type == "MESH"]
    total_before = 0
    total_after = 0
    for o in meshes:
        n_faces = len(o.data.polygons)
        total_before += n_faces
        if n_faces > face_budget:
            ratio = max(0.01, float(face_budget) / float(n_faces))
            mod = o.modifiers.new("OptDecimate", "DECIMATE")
            mod.decimate_type = "COLLAPSE"
            mod.ratio = ratio
            mod.use_collapse_triangulate = True
            bpy.context.view_layer.objects.active = o
            bpy.ops.object.modifier_apply(modifier=mod.name)
        total_after += len(o.data.polygons)

    # Downscale oversized textures and keep them crisp.
    for img in bpy.data.images:
        w, h = img.size[0], img.size[1]
        if w > MAX_TEX or h > MAX_TEX:
            scale = float(MAX_TEX) / float(max(w, h))
            nw = max(64, int(round(w * scale)))
            nh = max(64, int(round(h * scale)))
            try:
                img.scale(nw, nh)
            except Exception as e:
                print(f"  [WARN] Could not scale {img.name}: {e}")

    bpy.ops.export_scene.gltf(
        filepath=dst,
        export_format="GLB",
        export_yup=True,
        export_apply=True,
        export_texcoords=True,
        export_normals=True,
        export_materials="EXPORT",
        export_image_format="JPEG",
        export_jpeg_quality=85,
    )
    size_mb = os.path.getsize(dst) / (1024.0 * 1024.0)
    print(f"[OK] {asset_id}: {len(meshes)} meshes, {total_before} -> {total_after} faces, {size_mb:.2f} MB -> {dst}")


for aid, budget in TARGETS.items():
    optimize_one(aid, budget)
print("optimize_scans.py done.")
