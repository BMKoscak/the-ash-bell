extends Node3D
## Muted look-dev for retargeted animations.
## Args: <out_dir> <donor res path> <anim> <fractions comma list>
var out := ""
func _ready() -> void:
	var a := OS.get_cmdline_user_args()
	out = a[0]
	var donor_file: String = a[1]
	var anim: String = a[2]
	var fracs := Array(a[3].split(",")).map(func(x): return float(x))
	var env := WorldEnvironment.new(); var e := Environment.new()
	e.background_mode = Environment.BG_COLOR; e.background_color = Color(0.32, 0.34, 0.38)
	e.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR; e.ambient_light_color = Color(0.6, 0.6, 0.65); e.ambient_light_energy = 0.8
	e.tonemap_mode = Environment.TONE_MAPPER_AGX
	env.environment = e; add_child(env)
	var sun := DirectionalLight3D.new(); sun.rotation_degrees = Vector3(-35, 30, 0); sun.shadow_enabled = true; add_child(sun)
	var ground := MeshInstance3D.new(); var pm := PlaneMesh.new(); pm.size = Vector2(30, 30); ground.mesh = pm; add_child(ground)
	var donor := ActorRig.load_character(donor_file, 1.8); donor.position = Vector3(-4.4, 0, 0); add_child(donor)
	var chars := []
	var xs := [-2.2, 0.0, 2.2, 4.4]
	var files := ["gunnar_gunslinger.glb", "zombie.glb", "creepy_villager.glb", "western_cowboy_rigged.glb"]
	for i in files.size():
		var c := ActorRig.load_character(files[i], 1.8); c.position = Vector3(xs[i], 0, 0); add_child(c)
		print("retarget ", files[i], " ", ActorRig.retarget(donor, anim, c, "test"))
		chars.append(c)
	var cam := Camera3D.new(); cam.position = Vector3(0, 1.1, 7.0); cam.fov = 60; add_child(cam)
	_run.call_deferred(donor, chars, anim, fracs)

func _run(donor: Node3D, chars: Array, anim: String, fracs: Array) -> void:
	var dp := ActorRig.player_of(donor)
	var length := dp.get_animation(anim).length
	for i in fracs.size():
		var t: float = fracs[i] * length
		dp.play(anim); dp.seek(t, true); dp.pause()
		for c in chars:
			var p := ActorRig.player_of(c); p.play("test"); p.seek(t, true); p.pause()
		await get_tree().create_timer(0.3).timeout
		await RenderingServer.frame_post_draw
		get_viewport().get_texture().get_image().save_jpg("%s/%s_%d.jpg" % [out, anim, i], 0.85)
	get_tree().quit()
