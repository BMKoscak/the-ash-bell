extends Node3D
## Look at a model under game-like light. Run muted:
##   Godot --audio-driver Dummy --path . res://tools/preview_model.tscn -- <out.jpg> <res://model.glb> "px,py,pz>lx,ly,lz" ...
func _ready() -> void:
	var a := OS.get_cmdline_user_args()
	var env := WorldEnvironment.new()
	var e := Environment.new()
	e.background_mode = Environment.BG_SKY
	var sky := Sky.new()
	var sm := ProceduralSkyMaterial.new()
	sm.sky_top_color = Color(0.32, 0.42, 0.6)
	sm.sky_horizon_color = Color(0.85, 0.72, 0.6)
	sm.ground_horizon_color = Color(0.6, 0.5, 0.42)
	sky.sky_material = sm
	e.sky = sky
	e.ambient_light_source = Environment.AMBIENT_SOURCE_SKY
	e.tonemap_mode = Environment.TONE_MAPPER_AGX
	e.ssao_enabled = true
	env.environment = e
	add_child(env)
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-38, -35, 0)
	sun.light_color = Color(1.0, 0.86, 0.7)
	sun.light_energy = 1.4
	sun.shadow_enabled = true
	add_child(sun)
	var ground := MeshInstance3D.new()
	var pm := PlaneMesh.new()
	pm.size = Vector2(80, 80)
	ground.mesh = pm
	ground.material_override = Realism.terrain_material()
	add_child(ground)
	var m: Node3D = load(a[1]).instantiate()
	add_child(m)
	var cam := Camera3D.new()
	cam.fov = 40
	add_child(cam)
	cam.current = true
	var shots: Array[Image] = []
	for i in range(2, a.size()):
		var parts := a[i].split(">")
		var p := parts[0].split_floats(",")
		var l := parts[1].split_floats(",")
		cam.look_at_from_position(Vector3(p[0], p[1], p[2]), Vector3(l[0], l[1], l[2]))
		for k in 30:
			await get_tree().process_frame
		shots.append(get_viewport().get_texture().get_image())
	var w := shots[0].get_width()
	var h := shots[0].get_height()
	var cols := mini(2, shots.size())
	var rows := int(ceil(shots.size() / float(cols)))
	var sheet := Image.create(w * cols, h * rows, false, shots[0].get_format())
	for i in shots.size():
		sheet.blit_rect(shots[i], Rect2i(0, 0, w, h), Vector2i((i % cols) * w, (i / cols) * h))
	sheet.save_jpg(a[0], 0.88)
	print("SAVED ", a[0])
	get_tree().quit()
