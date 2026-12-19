extends Node
## Clean, HUD-less Chapter VI stills for the README, itch.io and the studio site. Muted.
##   Godot --audio-driver Dummy --path . res://tools/shots_ch6.tscn -- <out_dir>
var out := ""
var m: Node
var p: Node
var cam: Camera3D

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	out = OS.get_cmdline_user_args()[0]
	DisplayServer.window_set_size(Vector2i(1920, 1080))
	_go.call_deferred()

func _wait(s: float) -> void:
	await get_tree().create_timer(s, true, false, true).timeout

func _shot(tag: String, at: Vector3, look: Vector3, fov := 45.0) -> void:
	cam.global_position = at
	cam.look_at(look, Vector3.UP)
	cam.fov = fov
	cam.current = true
	await _wait(1.2)
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_jpg("%s/%s.jpg" % [out, tag], 0.92)
	print("shot ", tag)

func _go() -> void:
	var root := get_tree().root
	get_parent().remove_child(self)
	root.add_child(self)
	Game.chapter_to_load = 6
	Game.play_intro = false
	get_tree().change_scene_to_file("res://main.tscn")
	await _wait(7.0)
	m = get_tree().current_scene
	p = m.get("player")
	var ch6 = m.get("ch6")
	var keep := Timer.new()
	keep.wait_time = 0.25
	keep.autostart = true
	keep.process_mode = Node.PROCESS_MODE_ALWAYS
	add_child(keep)
	keep.timeout.connect(func(): if is_instance_valid(p): p.health = 100)
	m.hud.visible = false
	cam = Camera3D.new()
	m.add_child(cam)
	var s: Node3D = ch6.sandoval
	await _shot("ch6_sandoval", s.global_position + Vector3(-1.6, 1.55, 3.0), s.global_position + Vector3(0, 1.45, 0), 38.0)
	ch6.stage = 1
	for i in Chapter6.LAMPS.size():
		ch6.throw_switch(i)
		await _wait(0.6)
	await _wait(6.0)
	m.hud.visible = false
	await _shot("ch6_lamps", Vector3(-3.5, 4.2, 20.0), Vector3(0.5, 1.2, -14.0), 50.0)
	await _shot("ch6_arc", Vector3(-3.4, 2.0, 15.5), Vector3(-6.2, 4.6, 12.0), 46.0)
	p.global_position = Chapter6.SANDOVAL_POS + Vector3(-0.4, 0.2, 2.2)
	ch6.stage = 2
	ch6.begin_siege()
	await _wait(9.0)
	m.hud.visible = false
	await _shot("ch6_siege", Chapter6.SANDOVAL_POS + Vector3(4.5, 2.4, 11.0), Chapter6.SANDOVAL_POS + Vector3(-1.0, 1.0, 4.0), 48.0)
	for e in get_tree().get_nodes_in_group("enemy"):
		if is_instance_valid(e) and not e.dead and e != m.get("marshal"):
			e.take_damage(999)
	for e in m._live_husks():
		if e != m.get("marshal"):
			e.take_damage(999)
	ch6.wave_index = Chapter6.WAVES.size() - 1
	await _wait(34.0)
	var c: Node3D = m.get("marshal")
	for e in get_tree().get_nodes_in_group("enemy"):
		if is_instance_valid(e) and e != c and not e.dead:
			e.set_active(false)
	c.set_active(false)
	m.hud.visible = false
	await _shot("ch6_precentor", c.global_position + Vector3(1.6, 1.7, -3.6), c.global_position + Vector3(0, 1.5, 0), 40.0)
	await _shot("ch6_street", c.global_position + Vector3(-2.5, 1.4, 6.5), Chapter6.SANDOVAL_POS + Vector3(0, 2.0, 0), 52.0)
	get_tree().quit()
