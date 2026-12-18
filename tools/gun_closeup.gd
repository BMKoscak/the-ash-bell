extends Node3D
## Renders the first-person Colt and hands from several angles. Run muted:
##   Godot --audio-driver Dummy --path . res://tools/gun_closeup.tscn -- <out.jpg>
var hero: HeroRevolver
var cam: Camera3D
var t := 0

func _ready() -> void:
	var env := WorldEnvironment.new()
	var e := Environment.new()
	e.background_mode = Environment.BG_COLOR
	e.background_color = Color(0.32, 0.3, 0.28)
	e.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	e.ambient_light_color = Color(0.6, 0.58, 0.55)
	e.ambient_light_energy = 0.8
	env.environment = e
	add_child(env)
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-40, 30, 0)
	add_child(sun)
	cam = Camera3D.new()
	cam.fov = 70
	add_child(cam)
	cam.make_current()
	hero = HeroRevolver.new()
	hero.camera = cam
	cam.add_child(hero)

func _process(_d: float) -> void:
	t += 1
	if t == 40:
		_report()
	if t == 45:
		var tc: Vector3 = ((hero.get("_parts") as Dictionary)["Trigger"] as Node3D).global_position
		var shots := [[Vector3(0, 0, 0), Vector3(0, 0, -1), 70.0], [tc + Vector3(0.22, 0.02, 0.02), tc, 22.0], [tc + Vector3(-0.22, 0.03, -0.02), tc, 22.0], [tc + Vector3(0.05, -0.2, 0.06), tc, 26.0]]
		_shoot(shots)

func _report() -> void:
	var ik = hero.get("_ik")
	print("REACH_ERROR_M ", ik.reach_error)
	var tgt: Node3D = hero.get("_trigger_target")
	var trig := ((hero.get("_parts") as Dictionary)["Trigger"] as Node3D)
	print("TARGET ", tgt.global_position, " TRIGGER ", trig.global_transform * (trig as MeshInstance3D).get_aabb().get_center(), " MUZZLE ", (hero.get("_muzzle") as Node3D).global_position)


func _shoot(shots: Array) -> void:
	var imgs := []
	var main_xf := cam.global_transform
	for s in shots:
		# Move the hero with the camera: it is a child, so re-parent a second camera instead.
		var c2 := Camera3D.new()
		c2.fov = s[2]
		add_child(c2)
		c2.look_at_from_position(s[0], s[1], Vector3.UP)
		c2.make_current()
		await RenderingServer.frame_post_draw
		await RenderingServer.frame_post_draw
		imgs.append(get_viewport().get_texture().get_image())
		c2.queue_free()
	var w: int = (imgs[0] as Image).get_width() / 2
	var h: int = (imgs[0] as Image).get_height() / 2
	var sheet := Image.create(w * 2, h * 2, false, Image.FORMAT_RGBA8)
	for i in imgs.size():
		var im: Image = imgs[i]
		im.convert(Image.FORMAT_RGBA8)
		im.resize(w, h)
		sheet.blit_rect(im, Rect2i(0, 0, w, h), Vector2i((i % 2) * w, (i / 2) * h))
	sheet.save_jpg(OS.get_cmdline_user_args()[0], 0.9)
	print("SAVED")
	get_tree().quit()
