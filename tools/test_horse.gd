extends Node
## Muted riding test: whistle, mount, gallop out along the stage road, look around, dismount.
##   Godot --audio-driver Dummy --path . res://tools/test_horse.tscn -- <out_dir>
var out := ""
var step := 0
var t := 0.0
var m: Node

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	out = OS.get_cmdline_user_args()[0]
	Game.chapter_to_load = 1
	Game.play_intro = false
	DisplayServer.window_set_size(Vector2i(1920, 1080))
	_go.call_deferred()

func _go() -> void:
	var root := get_tree().root
	get_tree().current_scene = null
	get_parent().remove_child(self)
	root.add_child(self)
	get_tree().change_scene_to_file("res://main.tscn")

func _shot(name: String) -> void:
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_jpg(out + "/" + name + ".jpg", 0.85)
	print("SHOT ", name)

func _process(d: float) -> void:
	t += d
	m = get_tree().current_scene
	if m == null or not m.get("game_started"):
		return
	var p: Node3D = m.get("player")
	var h = m.get("horse")
	match step:
		0:
			for e in get_tree().get_nodes_in_group("enemy"):
				e.set_process(false); e.set_physics_process(false)
			p.global_position = Vector3(40, Realism.height_at(40, 10) + 0.3, 10)
			p.rotation.y = PI * 0.5
			h.whistle(p.global_position)
			step = 1; t = 0.0
		1:
			if t > 2.0 and step == 1:
				p.rotation.y = atan2(-(h.global_position.x - p.global_position.x), -(h.global_position.z - p.global_position.z))
			if t > 14.0 or h.global_position.distance_to(p.global_position) < 3.2:
				print("HORSE ARRIVED d=", h.global_position.distance_to(p.global_position), " t=", t)
				p.rotation.y = atan2(-(h.global_position.x - p.global_position.x), -(h.global_position.z - p.global_position.z))
				step = 2; t = 0.0
		2:
			if t > 1.0:
				print("PROMPT ", m.hud._prompt_text.text)
				_shot("1_arrived")
				step = 3; t = 0.0
		3:
			if t > 0.4:
				h.global_position = p.global_position + Vector3(1.0, 0, 0.5)
				h.mount(p)
				p.set_mount(h)
				p.rotation.y = -PI * 0.42     # east along the stage road
				step = 4; t = 0.0
		4:
			Input.action_press("move_forward")
			if t > 1.0:
				Input.action_press("move_forward")
			if t > 2.5:
				_shot("2_trot")
				step = 5; t = 0.0
		5:
			# Hold Shift for a gallop.
			var e := InputEventKey.new(); e.keycode = KEY_SHIFT; e.physical_keycode = KEY_SHIFT; e.pressed = true
			Input.parse_input_event(e)
			if t > 4.0:
				print("SPEED ", h.speed, " POS ", h.global_position)
				_shot("3_gallop")
				step = 6; t = 0.0
		6:
			Input.action_release("move_forward")
			var e := InputEventKey.new(); e.keycode = KEY_SHIFT; e.physical_keycode = KEY_SHIFT; e.pressed = false
			Input.parse_input_event(e)
			if t > 3.0:
				print("STOPPED speed=", h.speed)
				Input.action_press("interact")
				step = 7; t = 0.0
		7:
			if t > 0.15:
				Input.action_release("interact")
			if t > 1.0:
				print("MOUNTED ", p.mount != null, " player ", p.global_position)
				# third-person look at the horse
				var cam := Camera3D.new()
				m.add_child(cam)
				cam.look_at_from_position(h.global_position + h.global_basis.x * 5.0 + Vector3(0, 1.6, 0), h.global_position + Vector3(0, 1.0, 0))
				cam.make_current()
				step = 8; t = 0.0
		8:
			if t > 1.0:
				_shot("4_horse")
				get_tree().quit()
	if t > 40.0:
		print("TIMEOUT ", step)
		get_tree().quit()
