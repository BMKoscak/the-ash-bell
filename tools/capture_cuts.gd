extends Node
## Muted check: plays each filmed cutscene and grabs frames. Args: <out_dir>
var out := ""

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	var a := OS.get_cmdline_user_args()
	out = a[0] if a.size() > 0 else OS.get_user_data_dir()
	_run.call_deferred()

func _shot(tag: String) -> void:
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_jpg(out + "/" + tag + ".jpg", 0.85)
	print("saved ", tag)

func _run() -> void:
	for id in ["prologue", "marshal_reveal", "bell_rung", "ending"]:
		var t0 := Time.get_ticks_msec()
		Game.play_cutscene(id)
		for at in [2.5, 9.0, 16.0]:
			while (Time.get_ticks_msec() - t0) / 1000.0 < at:
				await get_tree().process_frame
			await _shot("%s_%02d" % [id, int(at)])
		var start := Time.get_ticks_msec()
		while get_tree().paused and (Time.get_ticks_msec() - start) < 30000:
			await get_tree().process_frame
		print("finished ", id, " after ", (Time.get_ticks_msec() - t0) / 1000.0)
	get_tree().quit()
