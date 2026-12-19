extends Node
## Muted playthrough of Chapter V: a quiet takedown, getting seen on purpose, the three
## documents, the Cantor (reveal, shockwave, summons) and the ending. Args: <out_dir> [intro]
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
	for i in 4:
		await _wait(0.5)
		var ev := InputEventAction.new()
		ev.action = "interact"
		ev.pressed = true
		Input.parse_input_event(ev)
		await _wait(0.15)
		ev = InputEventAction.new()
		ev.action = "interact"
		ev.pressed = false
		Input.parse_input_event(ev)
		if not get_tree().paused:
			return
	get_tree().paused = false

func _go(intro: bool) -> void:
	var root := get_tree().root
	get_parent().remove_child(self)
	root.add_child(self)
	Game.chapter_to_load = 5
	Game.play_intro = intro
	get_tree().change_scene_to_file("res://main.tscn")
	print("loading")
	if intro:
		await _wait(6.0)
		for t in [3, 11, 18, 26]:
			await _wait(5.0 if t == 3 else 7.5)
			await _snap("intro_%02d" % t)
		await _wait(6.0)
	else:
		await _wait(6.0)
	m = get_tree().current_scene
	p = m.get("player")
	var ch5 = m.get("ch5")
	print("ch5 ", ch5 != null, " patrol ", ch5.patrol.size())
	var keep := Timer.new()
	keep.wait_time = 0.25
	keep.autostart = true
	keep.process_mode = Node.PROCESS_MODE_ALWAYS
	add_child(keep)
	keep.timeout.connect(func(): if is_instance_valid(p): p.health = 100)
	await _snap("start")
	await _wait(3.0)
	await _snap("patrol")
	# Sneak up behind the first walker and take him down.
	var w: Node3D = ch5.patrol[3].e
	var back: Vector3 = w.global_position - (-w.global_basis.z).normalized() * 1.2
	p.global_position = back + Vector3(0, 0.2, 0)
	await _wait(0.1)
	var t = ch5.takedown_target(p.global_position)
	print("takedown target ", t != null)
	if t:
		ch5.takedown(t)
	await _wait(1.0)
	await _snap("takedown")
	print("alerted after takedown ", ch5.alerted_alive())
	# Walk into a watcher's lantern light.
	var watcher: Node3D = ch5.patrol[7].e
	p.global_position = watcher.global_position + (-watcher.global_basis.z).normalized() * 6.0 + Vector3(0, 0.2, 0)
	for k in 8:
		await _wait(0.4)
	print("watcher sus ", ch5.patrol[7].sus, " alerted ", ch5.patrol[7].alerted, " alive alerted ", ch5.alerted_alive())
	await _snap("seen")
	for e in get_tree().get_nodes_in_group("enemy"):
		if is_instance_valid(e) and not e.dead and e.active and e != m.get("marshal"):
			e.take_damage(999)
	await _wait(1.0)
	for it in Chapter5.ITEMS:
		p.global_position = it.at + Vector3(0, 0.2, 1.3)
		await _wait(0.6)
		var r: Dictionary = ch5.marker_in_reach(p.global_position)
		print("item reach ", it.id, " ", not r.is_empty())
		if not r.is_empty():
			await _snap("item_" + it.id + "_prop")
			ch5.read_marker(r)
			await _wait(0.5)
			await _snap("read_" + it.id)
			await _close_reader()
		await _wait(2.0)
	print("stage ", ch5.stage, " obj=", m.get("objective_text"))
	await _wait(6.0)
	p.global_position = Chapter5.FRAME_SPOT + Vector3(0, 0.2, 10.0)
	await _wait(2.0)
	for t2 in [3, 9, 15, 21]:
		await _wait(3.0 if t2 == 3 else 6.0)
		await _snap("reveal_%02d" % t2)
	await _wait(6.0)
	var c = m.get("marshal")
	print("stage ", ch5.stage, " cantor active ", c.active, " hp ", c.health, " husks ", m._live_husks().size())
	p.global_position = c.global_position + Vector3(0, 0.2, 5.0)
	var cam := Camera3D.new()
	m.add_child(cam)
	cam.global_position = c.global_position + Vector3(3.5, 2.6, 7.0)
	cam.look_at(c.global_position + Vector3.UP * 1.3, Vector3.UP)
	cam.fov = 50
	cam.current = true
	for k in 14:
		await _wait(0.7)
		cam.global_position = c.global_position + Vector3(3.5, 2.6, 7.0)
		cam.look_at(c.global_position + Vector3.UP * 1.3, Vector3.UP)
		if k in [3, 6, 9, 12]:
			await _snap("cantor_%02d" % k)
		if k % 2 == 1:
			c.take_damage(40)
			print("cantor hp ", c.health, " state ", c.state, " husks ", m._live_husks().size())
	c.take_damage(999)
	await _wait(2.0)
	await _snap("cantor_dead")
	cam.queue_free()
	await _wait(5.0)
	print("stage ", ch5.stage, " obj=", m.get("objective_text"))
	p.global_position = c.global_position + Vector3(0, 0.2, 1.5)
	await _wait(0.5)
	var f: Dictionary = ch5.marker_in_reach(p.global_position)
	print("fork reach ", not f.is_empty())
	if not f.is_empty():
		ch5.read_marker(f)
	await _wait(2.5)
	for t3 in [3, 10, 17, 25]:
		await _wait(4.0 if t3 == 3 else 7.0)
		await _snap("roll_%02d" % t3)
	await _wait(6.0)
	print("scene now ", get_tree().current_scene.name if get_tree().current_scene else "none")
	get_tree().quit()
