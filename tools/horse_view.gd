extends Node3D
## Muted look at the horse model: plays an animation and saves stills from the side and front.
var t := 0.0
var n := 0
var out := ""
var horse: Node3D
var cam: Camera3D

func _ready() -> void:
	out = OS.get_cmdline_user_args()[0]
	var anim := OS.get_cmdline_user_args()[1]
	var sc := float(OS.get_cmdline_user_args()[2])
	DisplayServer.window_set_size(Vector2i(1280, 720))
	var env := WorldEnvironment.new()
	env.environment = Environment.new()
	env.environment.background_mode = Environment.BG_COLOR
	env.environment.background_color = Color(0.5, 0.55, 0.6)
	env.environment.ambient_light_color = Color(0.7, 0.7, 0.7)
	env.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	add_child(env)
	var sun := DirectionalLight3D.new()
	sun.rotation = Vector3(-0.8, 0.6, 0)
	add_child(sun)
	var floor_m := MeshInstance3D.new()
	var pm := PlaneMesh.new(); pm.size = Vector2(20, 20)
	floor_m.mesh = pm
	add_child(floor_m)
	var man := MeshInstance3D.new()
	var cm := CapsuleMesh.new(); cm.height = 1.8; cm.radius = 0.25
	man.mesh = cm; man.position = Vector3(2.0, 0.9, 0)
	add_child(man)
	horse = (load("res://assets/models/sk/horse/horse.glb") as PackedScene).instantiate()
	horse.scale = Vector3.ONE * sc
	add_child(horse)
	var ap := horse.find_children("*", "AnimationPlayer", true, false)[0] as AnimationPlayer
	ap.play(anim)
	cam = Camera3D.new()
	add_child(cam)
	cam.look_at_from_position(Vector3(0, 1.2, 6.5), Vector3(0, 1.0, 0))

func _process(d: float) -> void:
	t += d
	if t > 1.0 and n == 0:
		_snap("side"); n = 1
	elif t > 1.4 and n == 1:
		cam.look_at_from_position(Vector3(5.5, 1.6, 0.01), Vector3(0, 1.0, 0)); n = 2
	elif t > 1.8 and n == 2:
		_snap("front"); n = 3
	elif t > 2.2 and n == 3:
		get_tree().quit()

func _snap(name: String) -> void:
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_jpg(out + "/" + name + ".jpg", 0.85)
