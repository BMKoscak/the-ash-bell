import bpy
from mathutils import Vector
from pathlib import Path
bpy.ops.object.select_all(action='SELECT'); bpy.ops.object.delete(use_global=False)
root = Path(r'C:\Users\kBen\Documents\new-3d-game\assets\models\vinish_cc_by\wild-west-town')
items = [('western-saloon.glb','SALoon'),('general-store.glb','GENERAL STORE'),('western-hotel.glb','HOTEL'),('frontier-church.glb','FRONTIER CHURCH'),('livery-stable.glb','LIVERY STABLE'),('western-bank.glb','BANK')]
spots = [(-13,10),(0,10),(13,10),(-13,-10),(0,-10),(13,-10)]
for (filename,label),(x,y) in zip(items,spots):
    bpy.ops.import_scene.gltf(filepath=str(root/filename))
    imported=list(bpy.context.selected_objects)
    center=Vector((x,y,0))
    for ob in imported:
        ob.location += center
        ob.scale *= 0.72
        ob.name=f'{label} | {ob.name}'
    curve=bpy.data.curves.new(f'label_{label}','FONT'); curve.body=label; curve.size=0.9; curve.extrude=0
    txt=bpy.data.objects.new(f'Label {label}',curve); bpy.context.collection.objects.link(txt); txt.location=(x-3.5,y-7,0.05)
# neutral ground and studio lighting
bpy.ops.mesh.primitive_plane_add(size=70, location=(0,0,-0.05)); ground=bpy.context.object; ground.name='Preview ground'
mat=bpy.data.materials.new('Studio sandstone'); mat.diffuse_color=(0.24,0.21,0.18,1); mat.use_nodes=True; mat.node_tree.nodes['Principled BSDF'].inputs['Base Color'].default_value=(0.24,0.21,0.18,1); mat.node_tree.nodes['Principled BSDF'].inputs['Roughness'].default_value=0.85; ground.data.materials.append(mat)
world=bpy.context.scene.world; world.color=(0.19,0.19,0.19); world.use_nodes=True; world.node_tree.nodes['Background'].inputs['Color'].default_value=(0.38,0.42,0.48,1); world.node_tree.nodes['Background'].inputs['Strength'].default_value=0.55
for name,loc,power,size in [('Key',(0,15,28),4800,20),('Fill',(-22,-7,14),2200,18),('Rim',(22,2,18),2600,14)]:
    bpy.ops.object.light_add(type='AREA',location=loc); light=bpy.context.object; light.name=name; light.data.energy=power; light.data.shape='DISK'; light.data.size=size; light.rotation_euler=(Vector((0,0,4))-light.location).to_track_quat('-Z','Y').to_euler()
bpy.ops.object.camera_add(location=(0,-40,48)); cam=bpy.context.object; cam.rotation_euler=(Vector((0,0,0))-cam.location).to_track_quat('-Z','Y').to_euler(); cam.data.type='ORTHO'; cam.data.ortho_scale=42; bpy.context.scene.camera=cam
scene=bpy.context.scene; scene.render.engine='CYCLES'; scene.cycles.samples=20; scene.render.resolution_x=1650; scene.render.resolution_y=1180; scene.render.resolution_percentage=100; scene.render.image_settings.file_format='PNG'; scene.render.filepath=str(Path(r'C:\Users\kBen\Documents\Codex\2026-12-12\ca\work\vinish_town_asset_review.png')); scene.view_settings.view_transform='AgX'; scene.render.film_transparent=False
bpy.ops.render.render(write_still=True)
