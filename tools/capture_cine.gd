extends Node
## In-engine cutscene frames. Run muted:
##   Godot --audio-driver Dummy --path . res://tools/capture_cine.tscn -- <out_dir> <prologue|bell|descent|ending>
var out := ""
var mode := "prologue"
var t := 0.0
var t0 := -1.0
var times := []
var idx := 0
var triggered := false

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	var a := OS.get_cmdline_user_args()
	out = a[0]
	mode = a[1]
	DisplayServer.window_set_size(Vector2i(1920, 1080))
	_go.call_deferred()

func _go() -> void:
	var root := get_tree().root
	get_tree().current_scene = null
	get_parent().remove_child(self)
	root.add_child(self)
	Game.chapter_to_load = 2 if mode in ["descent", "ending"] else 1
	Game.play_intro = mode in ["prologue", "descent"]
	match mode:
		"prologue": times = [1.5, 5.5, 10.5, 14.5, 18.5, 21.0, 25.5, 28.5, 31.5, 34.5]
		"bell": times = [1.0, 4.0, 7.8, 9.5, 11.5, 15.0, 17.5, 22.0]
		"descent": times = [1.5, 6.0, 9.0, 11.0, 14.5, 16.8]
		"ending": times = [2.0, 6.0, 9.5, 14.0, 19.0, 22.0, 26.0]
	get_tree().change_scene_to_file("res://main.tscn")

func _process(d: float) -> void:
	t += d
	var m := get_tree().current_scene
	if m == null:
		return
	if mode in ["bell", "ending"] and not triggered and t > 4.0 and m.get("game_started"):
		triggered = true
		if mode == "bell":
			m.call("_ring_bell")
		else:
			m.call("_rescue_mara")
		t0 = t + 2.6   # fade to black first
	if mode in ["prologue", "descent"] and t0 < 0.0 and m.get("_director") != null:
		t0 = t + 0.0
	if t0 < 0.0:
		return
	if idx < times.size() and t - t0 >= times[idx]:
		_snap("%s_%04.1f" % [mode, times[idx]])
		idx += 1
	elif idx >= times.size():
		get_tree().quit()

func _snap(tag: String) -> void:
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_jpg("%s/%s.jpg" % [out, tag], 0.85)
	print("CAP ", tag)
