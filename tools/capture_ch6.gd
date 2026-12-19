extends Node
## Muted playthrough of Chapter VI: the confession, Wren's three arc lamps, the siege around
## Sandoval, the Precentor (reveal, summons) and the ending. Args: <out_dir> [intro]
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

func _kill_wave(ch6) -> void:
	for e in get_tree().get_nodes_in_group("enemy"):
		if is_instance_valid(e) and not e.dead and e != m.get("marshal"):
			e.take_damage(999)
	for e in m._live_husks():
		if e != m.get("marshal"):
			e.take_damage(999)

func _go(intro: bool) -> void:
	var root := get_tree().root
	get_parent().remove_child(self)
	root.add_child(self)
	Game.chapter_to_load = 6
	Game.play_intro = intro
	get_tree().change_scene_to_file("res://main.tscn")
	print("loading")
	if intro:
		await _wait(6.0)
		for t in [3, 10, 17, 25]:
			await _wait(5.0 if t == 3 else 7.0)
			await _snap("intro_%02d" % t)
		await _wait(6.0)
	else:
		await _wait(6.0)
	m = get_tree().current_scene
	p = m.get("player")
	var ch6 = m.get("ch6")
	print("ch6 ", ch6 != null, " stage ", ch6.stage)
	var keep := Timer.new()
	keep.wait_time = 0.25
	keep.autostart = true
	keep.process_mode = Node.PROCESS_MODE_ALWAYS
	add_child(keep)
	keep.timeout.connect(func(): if is_instance_valid(p): p.health = 100)
	await _snap("start")
	p.global_position = Chapter6.SANDOVAL_POS + Vector3(-0.4, 0.2, 2.2)
	await _wait(0.5)
	print("near sandoval ", ch6.near_sandoval(p.global_position))
	m._hear_confession()
	for t2 in [4, 13, 22, 31, 39]:
		await _wait(4.0 if t2 == 4 else 9.0)
		await _snap("confess_%02d" % t2)
	await _wait(6.0)
	print("stage after confession ", ch6.stage, " obj=", m.get("objective_text"))
	for i in Chapter6.LAMPS.size():
		var L: Dictionary = ch6._lamps[i]
		p.global_position = L.switch_at + Vector3(0.0, 0.2, 0.9)
		await _wait(0.4)
		var sw: int = ch6.switch_in_reach(p.global_position)
		print("switch ", i, " reach ", sw)
		if sw >= 0:
			ch6.throw_switch(sw)
		await _wait(1.6)
		await _snap("lamp_%d" % i)
	print("lit ", ch6.lit, " stage ", ch6.stage)
	# A wide look down the lit street.
	var cam := Camera3D.new()
	m.add_child(cam)
	cam.global_position = Vector3(0.0, 6.5, 22.0)
	cam.look_at(Vector3(0, 1.0, -10), Vector3.UP)
	cam.fov = 55
	cam.current = true
	await _wait(1.0)
	await _snap("lamps_wide")
	cam.current = false
	p.camera.current = true
	await _wait(5.0)
	p.global_position = Chapter6.SANDOVAL_POS + Vector3(-0.4, 0.2, 2.2)
	await _wait(0.4)
	ch6.begin_siege()
	print("siege stage ", ch6.stage, " wave ", ch6.wave_index)
	for w in Chapter6.WAVES.size():
		await _wait(4.0)
		cam.current = true
		cam.global_position = Chapter6.SANDOVAL_POS + Vector3(5.0, 3.2, 12.0)
		cam.look_at(Chapter6.SANDOVAL_POS + Vector3(0, 1.0, 6.0), Vector3.UP)
		await _wait(2.0)
		await _snap("wave_%d" % w)
		print("wave ", ch6.wave_index, " alive ", ch6.wave_alive(), " sandoval ", ch6.sandoval.health)
		cam.current = false
		p.camera.current = true
		_kill_wave(ch6)
		await _wait(4.0)
	print("after waves stage ", ch6.stage)
	for t3 in [3, 9, 15, 20]:
		await _wait(3.0 if t3 == 3 else 5.5)
		await _snap("reveal_%02d" % t3)
	await _wait(5.0)
	var c = m.get("marshal")
	print("precentor active ", c.active, " hp ", c.health, " stage ", ch6.stage)
	p.global_position = c.global_position + Vector3(0, 0.2, -5.0)
	cam.current = true
	cam.global_position = c.global_position + Vector3(3.5, 2.6, -7.0)
	cam.look_at(c.global_position + Vector3.UP * 1.3, Vector3.UP)
	for k in 10:
		c.take_damage(40)
		await _wait(0.8)
		cam.global_position = c.global_position + Vector3(3.5, 2.6, -7.0)
		cam.look_at(c.global_position + Vector3.UP * 1.3, Vector3.UP)
		if k == 4:
			await _snap("boss_fight")
	print("precentor dead ", c.dead, " stage ", ch6.stage, " sandoval ", ch6.sandoval.health)
	await _wait(2.0)
	await _snap("boss_dead")
	cam.current = false
	p.camera.current = true
	await _wait(4.0)
	p.global_position = Chapter6.SANDOVAL_POS + Vector3(-0.4, 0.2, 2.2)
	await _wait(0.5)
	m._finish_chapter6()
	for t4 in [4, 11, 18, 26, 31]:
		await _wait(4.0 if t4 == 4 else 6.5)
		await _snap("end_%02d" % t4)
	await _wait(8.0)
	print("done scene=", get_tree().current_scene.name if get_tree().current_scene else "none")
	get_tree().quit()
