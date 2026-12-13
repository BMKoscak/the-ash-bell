extends Node3D
## Viewmodel test bench for HeroRevolver: a lit desert set, a scripted timeline, frame captures.
##   Godot --audio-driver Dummy --path . res://tools/vm_test.tscn -- <out_dir> [only_tags]
var out := ""
var hero: HeroRevolver
var cam: Camera3D
var reserve := 30
var shots := 0
var timeline := []
var t := 0.0
var idx := 0

func has_reserve() -> bool:
	return reserve > 0

func take_round() -> bool:
	if reserve <= 0: return false
	reserve -= 1
	return true

func _ready() -> void:
	out = OS.get_cmdline_user_args()[0]
	DisplayServer.window_set_size(Vector2i(1600, 900))
	var env := WorldEnvironment.new(); var e := Environment.new()
	var sky := Sky.new(); var sm := PanoramaSkyMaterial.new()
	sm.panorama = load("res://assets/environments/red_hollow_dusk_360.jpg"); sky.sky_material = sm
	e.background_mode = Environment.BG_SKY; e.sky = sky
	e.ambient_light_source = Environment.AMBIENT_SOURCE_SKY; e.ambient_light_energy = 0.9
	e.tonemap_mode = Environment.TONE_MAPPER_AGX; e.tonemap_exposure = 1.0
	e.ssao_enabled = true; e.glow_enabled = OS.get_environment("NOGLOW") == ""
	env.environment = e; add_child(env)
	var sun := DirectionalLight3D.new(); sun.rotation_degrees = Vector3(-24, 140, 0); sun.light_energy = 1.6
	sun.light_color = Color(1.0, 0.78, 0.55); sun.shadow_enabled = true; add_child(sun)
	var ground := MeshInstance3D.new(); var pm := PlaneMesh.new(); pm.size = Vector2(80, 80); ground.mesh = pm
	var gm := StandardMaterial3D.new(); gm.albedo_texture = load("res://assets/textures/polyhaven/dry_ground_01/dry_ground_01_diff_2k.jpg")
	gm.uv1_scale = Vector3(30, 30, 1); ground.material_override = gm; add_child(ground)
	var body := StaticBody3D.new(); var cs := CollisionShape3D.new(); var bs := BoxShape3D.new(); bs.size = Vector3(80, 0.1, 80)
	cs.shape = bs; body.add_child(cs); body.position.y = -0.05; add_child(body)
	for i in 6:
		var post := MeshInstance3D.new(); var bm := BoxMesh.new(); bm.size = Vector3(0.3, 2.2, 0.3); post.mesh = bm
		post.position = Vector3(-6 + i * 2.6, 1.1, -9 - i * 1.5); add_child(post)
	cam = Camera3D.new(); cam.fov = 75; cam.near = 0.03; cam.position = Vector3(0, 1.62, 0); add_child(cam); cam.current = true
	hero = HeroRevolver.new()
	hero.camera = cam
	hero.reserve_provider = take_round
	cam.add_child(hero)
	hero.discharged.connect(func(_s, _d): shots += 1)
	var only := OS.get_cmdline_user_args()[1] if OS.get_cmdline_user_args().size() > 1 else ""
	if only == "blob":
		timeline = [[0.5, "fire"], [0.58, "cap", "b_vis"], [0.6, "hide"], [0.64, "cap", "b_hid"], [1.1, "end"]]
		return
	timeline = [
		[0.9, "cap", "hip"],
		[1.0, "ads", true], [1.6, "cap", "ads"], [1.7, "fire"], [1.735, "cap", "ads_flash"], [1.9, "cap", "ads_recock"],
		[2.3, "ads", false], [2.7, "fire"], [2.74, "cap", "hip_flash"], [2.84, "cap", "hip_recover"], [3.2, "cap", "smoke"],
		[3.4, "fire"], [3.9, "fire"], [4.4, "reload"], [4.62, "cap", "rl_open"], [4.95, "cap", "rl_eject"], [5.25, "cap", "rl_load"],
		[6.1, "cap", "rl_mid"], [10.5, "cap", "rl_done"],
		[11.0, "inspect"], [11.6, "cap", "insp_left"], [13.0, "cap", "insp_spin"],
		[14.8, "fan"], [14.86, "cap", "fan1"], [15.05, "cap", "fan2"], [15.5, "cap", "fan_smoke"],
		[16.5, "whip"], [16.72, "cap", "whip"],
		[17.5, "sprint", true], [18.2, "cap", "sprint"], [18.3, "sprint", false],
		[18.4, "reload"], [19.3, "cap", "rl2"], [24.0, "end"],
	]
	if only != "":
		var keep := only.split(",")
		for ev in timeline:
			if ev[1] == "cap" and not keep.has(ev[2]): ev[1] = "skip"

func _process(delta: float) -> void:
	t += delta
	while idx < timeline.size() and t >= timeline[idx][0]:
		var ev: Array = timeline[idx]
		idx += 1
		match ev[1]:
			"cap": _cap(ev[2])
			"ads": hero.want_ads = ev[2]
			"fire": hero.request_fire()
			"reload": hero.request_reload()
			"inspect": hero.request_inspect()
			"fan": hero.request_fan()
			"whip": hero.request_whip()
			"sprint": hero.sprinting = ev[2]; hero.move_speed = 8.0 if ev[2] else 0.0
			"hide": hero.visible = false
			"probe":
				for n in hero.find_children("*", "GeometryInstance3D", true, false):
					var gi := n as GeometryInstance3D
					if gi.is_visible_in_tree() and not (gi is MeshInstance3D and (gi as MeshInstance3D).skin != null):
						var aabb := gi.get_aabb()
						if aabb.size.length() > 0.02 and not String(gi.get_path()).contains("Colt"):
							print("VIS ", hero.get_path_to(gi), " ", aabb.size)
			"kill":
				for c in get_children():
					if c is CPUParticles3D and (ev[2] == "CPUParticles3D" or String(c.name).begins_with(ev[2])):
						print("KILL ", c.name); c.queue_free()
			"end":
				print("SHOTS ", shots, " LIVE ", hero.live_count(), " RESERVE ", reserve)
				get_tree().quit()

func _cap(tag: String) -> void:
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_jpg("%s/%s.jpg" % [out, tag], 0.88)
	print("CAP ", tag, " live=", hero.live_count(), " busy=", hero.busy)
