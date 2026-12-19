extends Node
## Muted playthrough of Chapter IV: read the three markers, survive the Choir's two waves,
## kill the Deacon (with summons), enter the old chapel. Args: <out_dir> [with_intro 0/1]
var out := ""
var m: Node
var p: Node

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	var args := OS.get_cmdline_user_args()
	out = args[0]
	DisplayServer.window_set_size(Vector2i(1600, 900))
	_go.call_deferred(args.size() > 1 and args[1] == "1")

func _snap(tag: String) -> void:
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_jpg("%s/%s.jpg" % [out, tag], 0.85)
	print("snap ", tag, " hp=", p.health if p else -1, " obj=", m.get("objective_text") if m else "")

func _wait(s: float) -> void:
	await get_tree().create_timer(s, true, false, true).timeout

func _close_reader() -> void:
	# The note reader pauses the game; dismiss it like a player would.
	for i in 3:
		var ev := InputEventAction.new()
		ev.action = "interact"
		ev.pressed = true
		Input.parse_input_event(ev)
		await _wait(0.15)
		ev = InputEventAction.new()
		ev.action = "interact"
		ev.pressed = false
		Input.parse_input_event(ev)
		await _wait(0.3)
		if not get_tree().paused:
			return
	get_tree().paused = false

func _go(intro: bool) -> void:
	var root := get_tree().root
	get_parent().remove_child(self)
	root.add_child(self)
	Game.chapter_to_load = 4
	Game.play_intro = intro
	get_tree().change_scene_to_file("res://main.tscn")
	if intro:
		await _wait(6.0)
		for t in [3, 11, 19, 27]:
			await _wait(5.0 if t == 3 else 8.0)
			await _snap("intro_%02d" % t)
		await _wait(7.0)
	else:
		await _wait(6.0)
	m = get_tree().current_scene
	p = m.get("player")
	var ch4 = m.get("ch4")
	# Keep Eli alive so the run covers the whole chapter.
	var keep := Timer.new()
	keep.wait_time = 0.25
	keep.autostart = true
	keep.process_mode = Node.PROCESS_MODE_ALWAYS
	add_child(keep)
	keep.timeout.connect(func(): if is_instance_valid(p): p.health = 100)
	print("ch4 ", ch4 != null, " husks ", (m.get("husks") as Array).size(), " stage ", ch4.stage)
	await _snap("start")
	for mk in Chapter4.MARKERS:
		p.global_position = mk.at + Vector3(0, 0.2, 1.4)
		await _wait(0.6)
		var r: Dictionary = ch4.marker_in_reach(p.global_position)
		print("marker reach ", not r.is_empty(), " ", r.get("prompt", ""))
		if not r.is_empty():
			ch4.read_marker(r)
			await _wait(0.4)
			await _snap("read_" + str(r.get("id", "x")))
			await _close_reader()
		await _wait(5.0)
	print("after markers stage ", ch4.stage, " obj=", m.get("objective_text"))
	p.global_position = Vector3(0, 0.2, 6.0)
	await _wait(9.0)
	await _snap("wave_0")
	for w in 2:
		await _wait(3.0)
		var n := 0
		for e in get_tree().get_nodes_in_group("enemy"):
			if is_instance_valid(e) and not e.dead and e != m.get("marshal"):
				n += 1
				e.take_damage(999)
		print("wave ", w, " killed ", n, " alive ", ch4.wave_alive())
		await _wait(4.0)
		await _snap("after_wave_%d" % w)
	await _wait(6.0)
	var d = m.get("marshal")
	print("stage ", ch4.stage, " deacon vis ", d.visible, " active ", d.active, " hp ", d.health)
	var cam := Camera3D.new()
	m.add_child(cam)
	var bp: Vector3 = d.global_position
	cam.global_position = bp + Vector3(2.5, 2.2, 5.5)
	cam.look_at(bp + Vector3.UP * 1.4, Vector3.UP)
	cam.fov = 45
	cam.current = true
	await _snap("deacon_0")
	for k in 6:
		d.take_damage(40)
		await _wait(1.8)
		cam.global_position = d.global_position + Vector3(2.5, 2.2, 5.5)
		cam.look_at(d.global_position + Vector3.UP * 1.4, Vector3.UP)
		if k == 2 or k == 4:
			await _snap("deacon_%d" % (k + 1))
		print("deacon hp ", d.health, " state ", d.state, " anim ", d._anim_now, " enemies ", get_tree().get_nodes_in_group("enemy").size())
	d.take_damage(999)
	await _wait(2.0)
	await _snap("deacon_dying")
	cam.queue_free()
	await _wait(6.0)
	print("stage ", ch4.stage, " obj=", m.get("objective_text"))
	p.global_position = Chapter4.CHAPEL_DOOR + Vector3(0, 0.2, 2.0)
	await _wait(0.6)
	print("door reach ", ch4.door_in_reach(p.global_position))
	m.call("_enter_old_chapel")
	await _wait(2.5)
	for t in [3, 10, 17, 25, 30]:
		await _wait(4.0 if t == 3 else 7.0)
		await _snap("chapel_%02d" % t)
	await _wait(6.0)
	print("scene now ", get_tree().current_scene.name if get_tree().current_scene else "none", " progress ", Game.get("unlocked_chapter"))
	get_tree().quit()
