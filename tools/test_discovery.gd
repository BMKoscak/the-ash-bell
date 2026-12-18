extends Node
## Muted gameplay test of exploration: walks the player to a survey page, takes it, buys an
## upgrade, opens the journal and the gunsmith, and saves screenshots of each step.
##   Godot --audio-driver Dummy --path . res://tools/test_discovery.tscn -- <out_dir>
var out := ""
var step := 0
var t := 0.0
var m: Node

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	out = OS.get_cmdline_user_args()[0]
	Game.chapter_to_load = 1
	Game.play_intro = false
	Journal.reset()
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

func _press(action: String) -> void:
	var e := InputEventAction.new()
	e.action = action
	e.pressed = true
	Input.parse_input_event(e)
	await get_tree().process_frame
	var r := InputEventAction.new()
	r.action = action
	r.pressed = false
	Input.parse_input_event(r)

func _process(d: float) -> void:
	t += d
	m = get_tree().current_scene
	if m == null or not m.get("game_started"):
		return
	var p: Node3D = m.get("player")
	var disc = m.get("discovery")
	match step:
		0:
			for e in get_tree().get_nodes_in_group("enemy"):
				e.set_process(false); e.set_physics_process(false)
			print("ITEMS ", disc.items.size())
			# Stand by the first survey page at the railroad cut, looking at it.
			var it: Dictionary = disc.items.filter(func(x): return x.id == "page_01")[0]
			p.global_position = it.pos + Vector3(1.2, 0.2, 1.2)
			p.look_at_from_position(p.global_position, Vector3(it.pos.x, p.global_position.y, it.pos.z))
			step = 1; t = 0.0
		1:
			if t > 2.5:
				print("PROMPT ", disc.prompt(), " SITES ", Journal.discovered)
				_shot("1_page_prompt")
				step = 2; t = 0.0
		2:
			if t > 0.6:
				Input.action_press("interact")
				step = 3; t = 0.0
		3:
			if t > 0.1:
				Input.action_release("interact")
			if t > 1.5:
				_shot("2_note_reader")
				print("PAUSED ", get_tree().paused, " COLLECTED ", Journal.collected)
				step = 4; t = 0.0
		4:
			if t > 0.3:
				_press("ui_cancel")
				step = 5; t = 0.0
		5:
			if t > 1.0:
				print("AFTER CLOSE PAUSED ", get_tree().paused)
				Journal.add_silver(12)
				for id in ["tolland_mine", "san_bartolo", "hanging_tree"]:
					Journal.discover(id)
				m.call("_toggle_pause", "journal")
				step = 6; t = 0.0
		6:
			if t > 1.5:
				_shot("3_journal")
				step = 61; t = 0.0
		61:
			if t > 0.5:
				m.call("_resume")
				step = 7; t = 0.0
		7:
			if t > 0.5:
				p.global_position = m.GUNSMITH_BENCH + Vector3(1.6, 0.3, 0.0)
				p.look_at_from_position(p.global_position, m.GUNSMITH_BENCH + Vector3(0, 0.8, 0))
				step = 8; t = 0.0
		8:
			if t > 2.0:
				print("BENCH PROMPT ", m.hud._prompt_text.text)
				_shot("4_bench")
				step = 81; t = 0.0
		81:
			if t > 0.5:
				m.call("_toggle_pause", "gunsmith")
				step = 9; t = 0.0
		9:
			if t > 1.2:
				var gp = get_tree().root.find_children("*", "Control", true, false).filter(func(c): return c.get_script() and String(c.get_script().resource_path).ends_with("gunsmith_panel.gd"))
				if gp.size() > 0:
					gp[0].call("_buy", 0)
				step = 10; t = 0.0
		10:
			if t > 0.8:
				_shot("5_gunsmith")
				print("UPGRADES ", Journal.upgrades, " SILVER ", Journal.silver)
				get_tree().quit()
	if t > 60.0:
		print("TIMEOUT step ", step)
		get_tree().quit()
