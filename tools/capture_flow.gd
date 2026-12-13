extends Node
## Walks the game's screens and saves screenshots. Run muted:
##   Godot --audio-driver Dummy --path . res://tools/capture_flow.tscn -- <out_dir> [steps]
var out := ""
var steps := "all"
var t := 0.0
var stage := 0

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	var args := OS.get_cmdline_user_args()
	out = args[0] if args.size() > 0 else OS.get_user_data_dir()
	steps = args[1] if args.size() > 1 else "all"
	DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_WINDOWED)
	DisplayServer.window_set_size(Vector2i(1600, 900))
	_detach.call_deferred()

func _detach() -> void:
	var root := get_tree().root
	get_tree().current_scene = null
	get_parent().remove_child(self)
	root.add_child(self)
	get_tree().change_scene_to_file("res://scenes/studio_intro.tscn")

func snap(n: String) -> void:
	var img := get_viewport().get_texture().get_image()
	img.save_jpg(out.path_join(n + ".jpg"), 0.85)
	print("saved ", n)

func key(k: Key) -> void:
	var e := InputEventKey.new()
	e.keycode = k
	e.physical_keycode = k
	e.pressed = true
	Input.parse_input_event(e)
	var u := e.duplicate()
	u.pressed = false
	Input.parse_input_event(u)

func at(sec: float) -> bool:
	return t >= sec

func _process(d: float) -> void:
	t += d
	var plan := [
		[2.5, func(): snap("01_intro")],
		[4.0, func(): key(KEY_SPACE)],
		[7.0, func(): snap("02_attract")],
		[7.2, func(): key(KEY_ENTER)],
		[9.0, func(): snap("03_menu")],
		[9.2, func(): _open_settings()],
		[10.5, func(): snap("04_settings")],
		[10.7, func(): key(KEY_E)],
		[11.3, func(): snap("05_settings_graphics")],
		[11.4, func(): key(KEY_ESCAPE)],
		[12.0, func(): _main().call("_open_soundtrack")],
		[12.4, func(): key(KEY_ENTER)],
		[14.0, func(): snap("05b_soundtrack")],
		[14.2, func(): key(KEY_ESCAPE)],
		[15.0, func(): snap("05c_menu_back")],
		[15.2, func(): Game.start_chapter(int(steps) if steps.is_valid_int() else 1, true)],
		[17.1, func(): snap("06_loading")],
		[23.7, func(): snap("07_cutscene")],
		[24.2, func(): _skip_cutscene()],
		[28.7, func(): snap("08_gameplay")],
		[28.9, func(): _main().call("_toggle_pause")],
		[29.7, func(): snap("09_pause")],
		[29.9, func(): _main().call("_resume")],
		[30.2, func(): _main().get("player").call("take_damage", 999) if _main().get("player").has_method("take_damage") else null],
		[33.2, func(): snap("10_death")],
		[33.7, func(): get_tree().quit()],
	]
	while stage < plan.size() and t >= plan[stage][0]:
		plan[stage][1].call()
		stage += 1

func _main() -> Node:
	return get_tree().current_scene

func _open_settings() -> void:
	var m := get_tree().current_scene
	if m and m.has_method("_open_settings"):
		m.call("_open_settings")

func _skip_cutscene() -> void:
	for c in Game.find_children("*", "Control", true, false):
		if c.has_method("_finish"):
			c.call("_finish")
