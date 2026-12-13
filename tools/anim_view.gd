extends Node3D
## Character animation bench. Run muted:
##   Godot --audio-driver Dummy --path . res://tools/anim_view.tscn -- <out_dir> <anim> [archetype:model ...]
var out := ""
var anim_key := "walk"
var actors := []
var raws := []
var cam: Camera3D
var t := 0.0
var shots := [0.4, 0.75, 1.1]
var idx := 0
var view := 0

func _ready() -> void:
	var a := OS.get_cmdline_user_args()
	out = a[0]
	anim_key = a[1]
	DisplayServer.window_set_size(Vector2i(1600, 900))
	var env := WorldEnvironment.new()
	var e := Environment.new()
	e.background_mode = Environment.BG_COLOR
	e.background_color = Color(0.35, 0.37, 0.4)
	e.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	e.ambient_light_color = Color(0.8, 0.8, 0.8)
	e.ambient_light_energy = 0.6
	env.environment = e
	add_child(env)
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-40, 30, 0)
	add_child(sun)
	var floor := MeshInstance3D.new()
	var pm := PlaneMesh.new()
	pm.size = Vector2(40, 40)
	floor.mesh = pm
	add_child(floor)
	var specs := a.slice(2)
	var x := -1.5 * (specs.size() - 1)
	for s in specs:
		var parts: PackedStringArray = s.split(":")
		if parts[0] == "raw":
			var donor := ActorRig.load_character("gunnar_gunslinger.glb", 1.9)
			var tgt := ActorRig.load_character(parts[1], 1.8)
			ActorRig.retarget(donor, "02-walk-normal", tgt, "walk")
			add_child(tgt)
			tgt.position = Vector3(x, 0, 0)
			x += 3.0
			ActorRig.player_of(tgt).play("walk")
			raws.append(tgt)
			continue
		var en = load("res://scripts/enemy.gd").new()
		en.set("archetype", parts[0])
		if parts.size() > 1:
			en.set("husk_model", parts[1])
		add_child(en)
		en.position = Vector3(x, 0, 0)
		x += 3.0
		actors.append(en)
	cam = Camera3D.new()
	cam.fov = 40
	add_child(cam)
	cam.make_current()
	await get_tree().process_frame
	for en in actors:
		en.set_process(false)
		en.set_physics_process(false)
		en.call("_play_anim", anim_key, 1.0, true)
	_place()

func _place() -> void:
	var w := 3.0 * (actors.size() + raws.size())
	if view == 0:
		cam.position = Vector3(0, 1.0, -(1.6 + w * 0.75))
	else:
		cam.position = Vector3(1.6 + w * 0.75, 1.0, 0.01)
	cam.look_at(Vector3(0, 0.95, 0))

func _process(d: float) -> void:
	t += d
	if idx < shots.size() and t >= shots[idx] + view * 1.5:
		await RenderingServer.frame_post_draw
		get_viewport().get_texture().get_image().save_jpg("%s/v%d_%d.jpg" % [out, view, idx], 0.85)
		idx += 1
		if idx >= shots.size():
			if view == 0:
				view = 1
				idx = 0
				_place()
			else:
				get_tree().quit()
