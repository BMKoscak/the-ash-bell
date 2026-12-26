def preview(roots, argv, where, eye, at, lens=32):
    """A quick lit render of a kit laid out on the ground, when a second argument names a file."""
    if len(argv) < 2:
        return
    for r in roots:
        x, y = where.get(r.name, (0, 0))[:2]
        r.location = (x, y, where.get(r.name, (0, 0, 0))[2] if len(where.get(r.name, ())) > 2 else 0)
    sc = bpy.context.scene
    bpy.ops.mesh.primitive_plane_add(size=60)
    bpy.context.object.data.materials.append(flat("prev_ground", (0.32, 0.26, 0.2), 0.95))
    cam = bpy.data.objects.new("Cam", bpy.data.cameras.new("Cam"))
    sc.collection.objects.link(cam)
    cam.location = eye
    cam.rotation_euler = (Vector(at) - Vector(eye)).to_track_quat("-Z", "Y").to_euler()
    cam.data.lens = lens
    sc.camera = cam
    sun = bpy.data.objects.new("Sun", bpy.data.lights.new("Sun", "SUN"))
    sun.data.energy = 3.5
    sun.rotation_euler = (0.8, 0.2, 0.6)
    sc.collection.objects.link(sun)
    w = bpy.data.worlds.new("W")
    sc.world = w
    bg = next(n for n in w.node_tree.nodes if n.type == "BACKGROUND")
    bg.inputs[0].default_value = (0.55, 0.62, 0.72, 1)
    bg.inputs[1].default_value = 0.7
    for e in ("BLENDER_EEVEE_NEXT", "BLENDER_EEVEE"):
        try:
            sc.render.engine = e
            break
        except TypeError:
            pass
    sc.render.resolution_x, sc.render.resolution_y = 1500, 900
    sc.render.filepath = argv[1]
    sc.render.image_settings.file_format = "JPEG" if argv[1].endswith("jpg") else "PNG"
    bpy.ops.render.render(write_still=True)
