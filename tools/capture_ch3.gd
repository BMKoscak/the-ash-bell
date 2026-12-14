extends Node
## Muted playthrough of Chapter III: light the fires, clear each wave, meet and kill the
## Undertaker (with summons), open the crypt. Args: <out_dir> [with_intro 0/1]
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

func _kill_near(center: Vector3, r: float) -> void:
	for e in get_tree().get_nodes_in_group("enemy"):
		if is_instance_valid(e) and not e.dead and e.get("archetype") == "husk" and e.global_position.distance_to(center) < r:
			e.take_damage(999)

func _go(intro: bool) -> void:
	var root := get_tree().root
	get_parent().remove_child(self)
	root.add_child(self)
	Game.chapter_to_load = 3
	Game.play_intro = intro
	get_tree().change_scene_to_file("res://main.tscn")
	if intro:
		await _wait(6.0)
		for t in [3, 10, 17, 24, 29]:
			await _wait(5.0 if t == 3 else 6.5)
			await _snap("intro_%02d" % t)
		await _wait(6.0)
	else:
		await _wait(6.0)
	m = get_tree().current_scene
	p = m.get("player")
	var ch3 = m.get("ch3")
	print("ch3 ", ch3 != null, " husks ", (m.get("husks") as Array).size())
	await _snap("start")
	for i in 3:
		var f: Vector3 = ch3.fire_nodes[i].global_position
		p.global_position = f + Vector3(0, 0.2, 2.0)
		p.rotation.y = 0.0
		await _wait(0.5)
		print("reach ", ch3.fire_in_reach(p.global_position))
		ch3.light_fire(i)
		await _wait(3.0)
		p.global_position = f + Vector3(0, 0.2, 9.0)
		await _wait(1.0)
		await _snap("fire_%d" % i)
		await _wait(2.0)
		print("wave alive ", ch3.wave_alive())
		_kill_near(f, 20.0)
		await _wait(1.5)
	await _wait(6.0)
	print("fires_done ", ch3.fires_done, " obj=", m.get("objective_text"))
	var u = m.get("marshal")
	for e in get_tree().get_nodes_in_group("enemy"):
		if e != u and not e.dead:
			e.take_damage(999)
	await _wait(2.5)
	p.global_position = Vector3(-3.0, 0.3, -20.5)
	await _wait(1.0)
	print("revealing... dist ", p.global_position.distance_to(u.global_position))
	for k in 5:
		await _wait(2.2)
		await _snap("reveal_%d" % k)
	await _wait(3.0)
	print("revealed ", m.get("boss_revealed"), " active ", u.active)
	var face: Vector3 = u.global_position
	face.y = p.global_position.y
	p.look_at(face, Vector3.UP)
	var cam := Camera3D.new()
	m.add_child(cam)
	var bp: Vector3 = u.global_position
	var dirv: Vector3 = (p.global_position - bp)
	dirv.y = 0
	dirv = dirv.normalized()
	cam.global_position = bp + Vector3(1.0, 9.0, 7.0)
	cam.look_at(bp + Vector3.UP * 1.3, Vector3.UP)
	cam.fov = 45
	cam.current = true
	await _snap("boss_fight_0")
	for k in 6:
		u.take_damage(35)
		await _wait(1.6)
		if k == 1 or k == 4:
			face = u.global_position
			face.y = p.global_position.y
			p.look_at(face, Vector3.UP)
			await _wait(0.6)
			await _snap("boss_fight_%d" % (k + 1))
		print("boss hp ", u.health, " state ", u.state, " anim ", u._anim_now)
	_kill_near(u.global_position, 40.0)
	u.take_damage(999)
	await _wait(1.5)
	await _snap("boss_dying")
	cam.queue_free()
	await _wait(3.0)
	await _snap("boss_dead")
	print("obj ", m.get("objective_text"))
	p.global_position = m.get("bell_position") + Vector3(0, 0.2, 3.0)
	await _wait(0.5)
	m.call("_open_crypt")
	await _wait(4.0)
	for t in [2, 9, 16, 22, 29]:
		await _wait(5.0 if t == 2 else 6.5)
		await _snap("crypt_%02d" % t)
	await _wait(8.0)
	print("scene now ", get_tree().current_scene.name if get_tree().current_scene else "none")
	get_tree().quit()
