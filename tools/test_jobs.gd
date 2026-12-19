extends Node
## Muted test of the five Act I side jobs: teleports Eli through each one, takes every prompt,
## puts down the dead each step spawns, and saves screenshots along the way.
##   Godot --audio-driver Dummy --path . res://tools/test_jobs.tscn -- <out_dir>
var out := ""
var m: Node
var p: Node3D
var sj

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	out = OS.get_cmdline_user_args()[0]
	Game.chapter_to_load = 1
	Game.play_intro = false
	Journal.reset()
	DisplayServer.window_set_size(Vector2i(1920, 1080))
	_go.call_deferred()

func _go() -> void:
	var root := get_tree().root
	get_tree().current_scene = null
	get_parent().remove_child(self)
	root.add_child(self)
	get_tree().change_scene_to_file("res://main.tscn")
	while true:
		await get_tree().process_frame
		m = get_tree().current_scene
		if m and m.get("game_started"):
			break
	p = m.get("player")
	sj = m.get("side_jobs")
	await _wait(1.0)
	await _run()
	print("ALL JOBS ", Journal.jobs, " SILVER ", Journal.silver)
	get_tree().quit()

func _wait(s: float) -> void:
	await get_tree().create_timer(s, true).timeout

func _shot(name: String) -> void:
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_jpg(out + "/" + name + ".jpg", 0.85)
	print("SHOT ", name)

func _press(action: String) -> void:
	var e := InputEventAction.new()
	e.action = action
	e.pressed = true
	Input.parse_input_event(e)
	await get_tree().process_frame
	var r := InputEventAction.new()
	r.action = action
	r.pressed = false
	Input.parse_input_event(r)

func _go_to(pos: Vector3, back := Vector3(1.6, 0, 1.6), look_y := 0.0) -> void:
	p.global_position = Vector3(pos.x + back.x, Frontier.height(pos.x + back.x, pos.z + back.z) + 0.3, pos.z + back.z)
	p.look_at_from_position(p.global_position, Vector3(pos.x, p.global_position.y + look_y, pos.z))
	p.velocity = Vector3.ZERO
	await _wait(0.6)

func _take(id: String, shot := "", back := Vector3(1.6, 0, 1.6)) -> bool:
	var s := {}
	for x in sj.spots:
		if x.id == id:
			s = x
	if s.is_empty():
		print("MISSING SPOT ", id)
		return false
	await _go_to(s.pos, back, 1.5 if id == "bell" else 0.0)
	print("PROMPT ", id, " ", sj.prompt())
	if shot != "":
		await _shot(shot)
	var ok: bool = sj.interact()
	await _wait(1.2)
	if get_tree().paused:
		if shot != "":
			await _shot(shot + "_note")
		await _press("ui_cancel")
		await _wait(0.6)
	return ok

func _kill(group: String) -> void:
	for k in 40:
		if sj.groups.has(group):
			break
		await _wait(0.25)
	if not sj.groups.has(group):
		print("NO GROUP ", group)
		return
	for e in sj.groups[group]:
		if is_instance_valid(e) and not e.dead:
			e.take_damage(999)
	await _wait(1.5)

func _run() -> void:
	# Strays.
	var ranch: Vector2 = Frontier.SITES.dry_creek_ranch.pos
	await _go_to(Vector3(ranch.x + 12, 0, ranch.y + 4), Vector3(0, 0, 30), 1.0)
	await _wait(2.0)
	await _shot("1_strays_corral")
	print("STRAYS ", Journal.job("strays"), " husks ", sj.groups.get("strays", []).size())
	p.health = 999
	await _kill("strays")
	await _wait(0.6)
	print("STRAYS ", Journal.job("strays"))
	await _take("rancher", "2_rancher")
	print("STRAYS ", Journal.job("strays"), " silver ", Journal.silver)

	# The Undelivered.
	await _take("strongbox", "3_strongbox")
	for i in 3:
		await _take("letter_%d" % i, "4_letter" if i == 0 else "")
	print("UNDELIVERED ", Journal.job("undelivered"))
	await _take("deliver", "5_deliver")
	print("UNDELIVERED ", Journal.job("undelivered"), " silver ", Journal.silver)

	# Survey Stakes.
	var stake0: Vector3 = sj._site_point("railroad_cut", sj._stake_local(0))
	await _go_to(stake0, Vector3(3, 0, 3))
	await _wait(0.6)
	print("SURVEY ", Journal.job("survey"))
	await _go_to(sj._shaft_pos, Vector3(5, 0, 5), -0.5)
	await _wait(1.5)
	await _shot("6_shaft")
	print("SURVEY ", Journal.job("survey"), " husks ", sj.groups.get("survey", []).size())
	await _kill("survey")
	await _wait(0.6)
	await _take("shaft", "7_shaft_mark")
	print("SURVEY ", Journal.job("survey"))

	# The Second Bell.
	var sb: Vector2 = Frontier.SITES.san_bartolo.pos
	await _go_to(Vector3(sb.x, 0, sb.y), Vector3(0, 0, 30), 2.0)
	await _wait(1.0)
	print("BELL ", Journal.job("second_bell"))
	await _take("key", "8_key")
	print("BELL ", Journal.job("second_bell"))
	await _take("bell", "9_bell", Vector3(0.6, 0, -2.6))
	await _wait(2.5)
	await _shot("10_risen")
	print("BELL ", Journal.job("second_bell"), " husks ", sj.groups.get("second_bell", []).size())
	await _kill("second_bell")
	await _wait(1.5)
	if get_tree().paused:
		await _shot("11_bell_note")
		await _press("ui_cancel")
		await _wait(0.6)
	print("BELL ", Journal.job("second_bell"))

	# Bounties.
	await _take("board", "12_board")
	print("BOUNTIES ", Journal.job("bounties"))
	for o in sj.OUTLAWS:
		await _go_to(Vector3(o.at.x, 0, o.at.y), Vector3(14, 0, 14), 1.2)
		await _wait(1.5)
		if sj.outlaws.has(o.id):
			var e = sj.outlaws[o.id]
			await _wait(0.5)
			if o.id == "cyrus_vane":
				var ep: Vector3 = e.global_position
				p.global_position = Vector3(ep.x + 7, Frontier.height(ep.x + 7, ep.z + 7) + 0.3, ep.z + 7)
				p.look_at_from_position(p.global_position, ep + Vector3(0, 1.2, 0))
				await _wait(0.8)
				await _shot("13_outlaw")
			e.take_damage(999)
			await _wait(1.0)
			await _take("tag_" + o.id, "14_tag" if o.id == "cyrus_vane" else "")
		else:
			print("NO OUTLAW ", o.id)
		print("BOUNTY ", o.id, " ", Journal.job("bounty_" + o.id))
	await _take("board", "")
	print("BOUNTIES ", Journal.job("bounties"))

	# Journal.
	m.call("_toggle_pause", "journal")
	await _wait(1.5)
	await _shot("15_journal")
