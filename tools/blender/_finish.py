# Shared tail of the newer builders. Run with "-- <project> piece,piece shot.png" to render only
# those pieces side by side for a look; with just the project it exports the whole kit.
def finish_kit(fname):
    if ONLY:
        sc = bpy.context.scene; keep = [r for r in OUT_ROOTS if r.name in ONLY]
        for o in list(sc.objects):
            r = o
            while r.parent: r = r.parent
            if r not in keep: bpy.data.objects.remove(o)
        for e in ("BLENDER_EEVEE_NEXT", "BLENDER_EEVEE"):
            try: sc.render.engine = e; break
            except TypeError: pass
        w = bpy.data.worlds.new("w"); sc.world = w; bg = next(n for n in w.node_tree.nodes if n.type == "BACKGROUND"); bg.inputs[0].default_value = (.5, .55, .62, 1); bg.inputs[1].default_value = float(os.environ.get("AMB", ".55"))
        s = bpy.data.objects.new("sun", bpy.data.lights.new("sun", "SUN")); s.data.energy = 3.2; s.data.color = (1, .9, .76); s.rotation_euler = (.85, .15, -.6); sc.collection.objects.link(s)
        sc.view_settings.view_transform = "AgX"; cam = bpy.data.objects.new("c", bpy.data.cameras.new("c")); sc.collection.objects.link(cam); sc.camera = cam; sc.render.resolution_x, sc.render.resolution_y = 900, 760; k = 0
        for r in keep: r.location = (0, 0, 0)
        for r in keep:
            for q in keep:
                for o in [q] + list(q.children_recursive): o.hide_render = q is not r
            bpy.context.view_layer.update(); pts = [o.matrix_world @ Vector(c) for o in r.children_recursive if o.type == "MESH" for c in o.bound_box]
            lo = Vector([min(p[i] for p in pts) for i in range(3)]); hi = Vector([max(p[i] for p in pts) for i in range(3)]); c = (lo + hi) / 2; d = (hi - lo).length
            v = [float(x) for x in os.environ.get("VIEW", "-.55,-1,.38").split(",")]
            shots = [(c + Vector(v[:3]).normalized() * d * 1.25, c)] if "CAMS" not in os.environ else [(Vector(q[:3]), Vector(q[3:6])) for q in ([float(x) for x in s_.split(",")] for s_ in os.environ["CAMS"].split(";"))]
            for a, b in shots:
                cam.location = a; cam.rotation_euler = (b - a).to_track_quat("-Z", "Y").to_euler(); cam.data.lens = 24 if "CAMS" in os.environ else 40; cam.data.clip_start = .03
                if "LAMP" in os.environ: l = bpy.data.objects.new("l", bpy.data.lights.new("l", "POINT")); l.data.energy = float(os.environ["LAMP"]); l.data.color = (1, .7, .42); l.location = a + Vector((0, 0, .4)); sc.collection.objects.link(l)
                sc.render.filepath = argv[2].replace(".png", "_%02d.png" % k); k += 1; bpy.ops.render.render(write_still=True)
        print("RENDERED", k); return
    for r in OUT_ROOTS: r.location = (0, 0, 0)
    bpy.ops.object.select_all(action="SELECT"); P = os.path.join(OUT, fname)
    bpy.ops.export_scene.gltf(filepath=P, export_format="GLB", use_selection=True, export_image_format="JPEG", export_jpeg_quality=84, export_apply=True)
    print("EXPORTED", len(OUT_ROOTS), os.path.getsize(P) // 1024, "KB")
