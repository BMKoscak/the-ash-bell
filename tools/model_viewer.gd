extends Node3D
## Muted look-dev: renders each model in assets/models/sk front and 3/4. Args: <out_dir>
var out := ""
func _ready() -> void:
	out = OS.get_cmdline_user_args()[0]
	var env := WorldEnvironment.new()
	var e := Environment.new()
	var sky := Sky.new(); var pano := PanoramaSkyMaterial.new(); pano.panorama = load("res://assets/hdri/belfast_sunset_puresky.hdr"); sky.sky_material = pano
	e.background_mode = Environment.BG_SKY; e.sky = sky; e.tonemap_mode = Environment.TONE_MAPPER_AGX; e.ambient_light_source = Environment.AMBIENT_SOURCE_SKY
	env.environment = e; add_child(env)
	var sun := DirectionalLight3D.new(); sun.rotation_degrees = Vector3(-35, 30, 0); sun.shadow_enabled = true; add_child(sun)
	var cam := Camera3D.new(); add_child(cam)
	_run.call_deferred(cam)

func _run(cam: Camera3D) -> void:
	for f in DirAccess.get_files_at("res://assets/models/sk"):
		if not f.ends_with(".glb"): continue
		var n := (load("res://assets/models/sk/" + f) as PackedScene).instantiate() as Node3D
		add_child(n)
		var ap := n.find_child("AnimationPlayer", true, false) as AnimationPlayer
		if ap and ap.get_animation_list().size() > 0:
			ap.play(ap.get_animation_list()[0]); ap.seek(0.6, true)
		await get_tree().process_frame
		await get_tree().process_frame
		var box := AABB(); var first := true
		for c in n.find_children("*", "VisualInstance3D", true, false):
			var a: AABB = (c as VisualInstance3D).global_transform * (c as VisualInstance3D).get_aabb()
			box = a if first else box.merge(a); first = false
		print("MODEL ", f, " size ", box.size, " pos ", box.position)
		var ctr := box.get_center(); var r := box.size.length() * 0.62
		for k in 2:
			var ang := 0.0 if k == 0 else 0.9
			cam.global_position = ctr + Vector3(sin(ang), 0.15, cos(ang)) * r * 1.4
			cam.look_at(ctr)
			await get_tree().create_timer(0.3).timeout
			await RenderingServer.frame_post_draw
			get_viewport().get_texture().get_image().save_jpg("%s/%s_%d.jpg" % [out, f.get_basename(), k], 0.85)
		n.queue_free()
		await get_tree().process_frame
	get_tree().quit()
