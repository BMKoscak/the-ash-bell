extends Node3D
## Bell look-dev, muted. Args: <out_dir> [scene_path]
func _ready() -> void:
	var a := OS.get_cmdline_user_args()
	var out: String = a[0]
	var path: String = a[1] if a.size() > 1 else "res://assets/models/sk/bell_src/bell_near_udzo_monastery.glb"
	DisplayServer.window_set_size(Vector2i(1200, 900))
	var env := WorldEnvironment.new()
	var e := Environment.new()
	e.background_mode = Environment.BG_COLOR
	e.background_color = Color(0.3, 0.32, 0.36)
	e.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	e.ambient_light_color = Color.WHITE
	e.ambient_light_energy = 0.7
	env.environment = e
	add_child(env)
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-35, 40, 0)
	add_child(sun)
	var n: Node3D = (load(path) as PackedScene).instantiate()
	add_child(n)
	if a.size() > 2:
		var sw := n.get_node_or_null("Swing") as Node3D
		if sw: sw.rotation.x = float(a[2])
		var cp := n.get_node_or_null("Swing/ClapperPivot") as Node3D
		if cp and a.size() > 3: cp.rotation.x = float(a[3])
	await get_tree().process_frame
	var box := AABB()
	var first := true
	for mi in n.find_children("*", "MeshInstance3D", true, false):
		var b: AABB = (mi as MeshInstance3D).global_transform * (mi as MeshInstance3D).get_aabb()
		box = b if first else box.merge(b)
		first = false
	print("AABB ", box)
	var cam := Camera3D.new()
	add_child(cam)
	cam.fov = 35
	var c := box.get_center()
	var r := box.size.length() * 1.3
	var i := 0
	for dir in [Vector3(0, 0.1, 1), Vector3(1, 0.1, 0), Vector3(0.7, -0.4, 0.7), Vector3(0, -1, 0.05)]:
		cam.position = c + dir.normalized() * r
		cam.look_at(c, Vector3.UP if absf(dir.normalized().y) < 0.9 else Vector3.FORWARD)
		for f in 3:
			await RenderingServer.frame_post_draw
		get_viewport().get_texture().get_image().save_jpg("%s/b%d.jpg" % [out, i], 0.85)
		i += 1
	get_tree().quit()
