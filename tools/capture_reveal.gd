extends Node
## Muted check of the in-engine boss reveal and the boss in play. Args: <out_dir> <chapter>
var out := ""
var chapter := 1

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	var args := OS.get_cmdline_user_args()
	out = args[0]
	chapter = int(args[1]) if args.size() > 1 else 1
	DisplayServer.window_set_size(Vector2i(1600, 900))
	_go.call_deferred()

func _go() -> void:
	var root := get_tree().root
	get_tree().current_scene = null
	get_parent().remove_child(self)
	root.add_child(self)
	Game.chapter_to_load = chapter
	Game.play_intro = false
	get_tree().change_scene_to_file("res://main.tscn")
	await _wait(5.0)
	var m := get_tree().current_scene
	var p = m.get("player")
	var boss = m.get("marshal")
	var at: Vector3 = boss.global_position + Vector3(0, 0, 13.0 if chapter == 1 else 20.0)
	p.global_position = at
	p.rotation.y = 0.0
	var t0 := Time.get_ticks_msec()
	for s in [0.8, 2.0, 3.2, 4.4, 5.6, 7.0, 8.6, 10.0, 11.0, 12.5]:
		while (Time.get_ticks_msec() - t0) / 1000.0 < s:
			await get_tree().process_frame
		await RenderingServer.frame_post_draw
		get_viewport().get_texture().get_image().save_jpg("%s/c%d_%04.1f.jpg" % [out, chapter, s], 0.85)
		print("saved ", s, " boss anim ", boss.get("_anim_now"), " active ", boss.get("active"))
	get_tree().quit()

func _wait(sec: float) -> void:
	var t := Time.get_ticks_msec()
	while (Time.get_ticks_msec() - t) / 1000.0 < sec:
		await get_tree().process_frame
