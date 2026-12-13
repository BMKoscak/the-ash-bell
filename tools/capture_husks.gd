extends Node
## Muted check of the undead husks. Args: <out_dir> <chapter>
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
	m.set("boss_revealed", true)
	m.get("marshal").set_active(false)
	p.global_position = Vector3(0, 0.2, 15.0 if chapter == 1 else 16.0)
	p.rotation.y = 0.0
	var hs: Array = m.get("husks")
	print("husks ", hs.size())
	# Close-ups of each husk model, standing just in front of Eli.
	await _wait(1.0)
	for k in 2:
		var h = hs[k]
		var keep: Vector3 = h.global_position
		h.global_position = p.global_position + Vector3(0.0, 0.0, -1.5)
		h.look_at(p.global_position, Vector3.UP)
		h.rotation.x = 0.0
		p.camera.rotation.x = -0.05
		await _wait(0.6)
		await RenderingServer.frame_post_draw
		get_viewport().get_texture().get_image().save_jpg("%s/close%d_%d.jpg" % [out, chapter, k], 0.88)
		var ey = h.get("_eyes")
		print("EYES ", h.get("husk_model"), " body ", h.global_position, " eyes ", ey.global_position if ey else null, " vis ", ey.visible if ey else null, " cam ", p.camera.global_position)
		h.global_position = keep
	if chapter == 2:
		var mara: Node3D = m.get("mara_actor")
		for e in hs:
			e.set_active(false)
		for k in 2:
			p.global_position = mara.global_position + Vector3(0.4 * k, 0.0, 3.0 - 0.9 * k)
			p.rotation.y = 0.0
			p.camera.rotation.x = -0.12
			await _wait(1.5)
			await RenderingServer.frame_post_draw
			get_viewport().get_texture().get_image().save_jpg("%s/mara_%d.jpg" % [out, k], 0.88)
		get_tree().quit()
		return
	var t0 := Time.get_ticks_msec()
	for s in [1.0, 4.0, 7.0, 8.2, 9.5]:
		while (Time.get_ticks_msec() - t0) / 1000.0 < s:
			await get_tree().process_frame
		if s == 7.0:
			# Put the nearest husk down to see the crumble.
			var best = null
			for h in hs:
				if is_instance_valid(h) and (best == null or h.global_position.distance_to(p.global_position) < best.global_position.distance_to(p.global_position)):
					best = h
			if best: best.take_damage(100)
		await RenderingServer.frame_post_draw
		get_viewport().get_texture().get_image().save_jpg("%s/h%d_%04.1f.jpg" % [out, chapter, s], 0.85)
		var info := []
		for h in hs:
			if is_instance_valid(h): info.append("%s:%s:%.1f" % [h.get("_anim_now"), h.get("active"), h.global_position.distance_to(p.global_position)])
		print("saved ", s, " ", info, " hp ", p.health)
	get_tree().quit()

func _wait(sec: float) -> void:
	var t := Time.get_ticks_msec()
	while (Time.get_ticks_msec() - t) / 1000.0 < sec:
		await get_tree().process_frame
