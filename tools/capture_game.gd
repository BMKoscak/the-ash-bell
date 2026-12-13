extends Node
## Gameplay screenshots from several angles. Run muted:
##   Godot --audio-driver Dummy --path . res://tools/capture_game.tscn -- <out_dir> <chapter>
var out := ""
var chapter := 1
var t := 0.0
var stage := 0
const VIEWS := {
	1: [[Vector3(0, 0, 17), 0.0, -0.05], [Vector3(0, 0, 17), 0.0, 0.12], [Vector3(-4, 0, 6), -0.9, 0.0], [Vector3(3, 0, -8), 2.6, 0.0], [Vector3(0, 0, -24), 0.0, 0.18], [Vector3(6, 0, 22), 3.6, 0.02], [Vector3(0, 0, 17), -0.56, 0.08], [Vector3(-4.5, 0, 1), 1.4, -0.12], [Vector3(30, 0, 10), 0.6, 0.02]],
	2: [[Vector3(0, 0, 18), 0.0, 0.0], [Vector3(-3, 0, 2), -0.5, 0.05], [Vector3(2, 0, -30), 0.0, 0.0], [Vector3(0, 0, -10), 3.1, 0.0]],
}

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	var args := OS.get_cmdline_user_args()
	out = args[0] if args.size() > 0 else OS.get_user_data_dir()
	chapter = int(args[1]) if args.size() > 1 else 1
	DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_WINDOWED)
	DisplayServer.window_set_size(Vector2i(1920, 1080))
	_go.call_deferred()

func _go() -> void:
	var root := get_tree().root
	get_tree().current_scene = null
	get_parent().remove_child(self)
	root.add_child(self)
	Game.chapter_to_load = chapter
	Game.play_intro = false
	get_tree().change_scene_to_file("res://main.tscn")

func _process(d: float) -> void:
	t += d
	var views: Array = VIEWS[chapter]
	var start := 5.0
	if stage < views.size() and t > start + stage * 1.6:
		var m := get_tree().current_scene
		var p = m.get("player")
		if stage > 0:
			_snap("%d_%02d" % [chapter, stage])
		var v: Array = views[stage]
		p.global_position = v[0]
		p.rotation.y = v[1]
		p.set("look_pitch", v[2])
		p.camera.rotation.x = v[2]
		m.set("boss_revealed", true)
		m.get("marshal").set_active(false)
		stage += 1
	elif stage == views.size() and t > start + stage * 1.6:
		_snap("%d_%02d" % [chapter, stage])
		stage += 1
		get_tree().quit()

func _snap(n: String) -> void:
	get_viewport().get_texture().get_image().save_jpg(out.path_join(n + ".jpg"), 0.88)
	print("saved ", n)
