extends Node3D
## Muted look-dev for rigged characters. Args: <out_dir>
var out := ""
func _ready() -> void:
	out = OS.get_cmdline_user_args()[0]
	var env := WorldEnvironment.new(); var e := Environment.new()
	var sky := Sky.new(); var pano := PanoramaSkyMaterial.new(); pano.panorama = load("res://assets/hdri/belfast_sunset_puresky.hdr"); sky.sky_material = pano
	e.background_mode = Environment.BG_SKY; e.sky = sky; e.tonemap_mode = Environment.TONE_MAPPER_AGX; e.ambient_light_source = Environment.AMBIENT_SOURCE_SKY
	env.environment = e; add_child(env)
	var sun := DirectionalLight3D.new(); sun.rotation_degrees = Vector3(-35, 150, 0); sun.shadow_enabled = true; add_child(sun)
	var ground := MeshInstance3D.new(); var pm := PlaneMesh.new(); pm.size = Vector2(20, 20); ground.mesh = pm; add_child(ground)
	var ref := MeshInstance3D.new(); var bm := BoxMesh.new(); bm.size = Vector3(0.2, 1.8, 0.2); ref.mesh = bm; ref.position = Vector3(0, 0.9, 0); add_child(ref)
	var g := ActorRig.load_character("gunnar_gunslinger.glb", 1.88); g.position = Vector3(-1.2, 0, 0); add_child(g)
	var z := ActorRig.load_character("creepy_villager.glb", 1.78); z.position = Vector3(1.2, 0, 0); add_child(z)
	var c := ActorRig.load_character("western_cowboy_rigged.glb", 1.8); c.position = Vector3(3.0, 0, -0.5); add_child(c)
	print("retarget ", ActorRig.retarget(g, "02-walk-normal", z, "walk"), ActorRig.retarget(g, "02-walk-normal", c, "walk"))
	ActorRig.player_of(c).play("walk")
	var cam := Camera3D.new(); cam.position = Vector3(1.0, 1.1, 6.0); cam.fov = 50; add_child(cam)
	_run.call_deferred(g, z)

func _run(g: Node3D, z: Node3D) -> void:
	var gp := ActorRig.player_of(g); var zp := ActorRig.player_of(z)
	print("g anims ", gp.get_animation_list(), " z anims ", zp.get_animation_list())
	var seq := [["02-walk-normal", "walk", 0.5], ["02-walk-normal", "walk", 1.3]]
	for i in seq.size():
		gp.play(seq[i][0]); zp.play(seq[i][1])
		gp.seek(seq[i][2], true); zp.seek(seq[i][2], true)
		gp.pause(); zp.pause()
		await get_tree().create_timer(0.4).timeout
		await RenderingServer.frame_post_draw
		get_viewport().get_texture().get_image().save_jpg("%s/rig_%d.jpg" % [out, i], 0.85)
	get_tree().quit()
