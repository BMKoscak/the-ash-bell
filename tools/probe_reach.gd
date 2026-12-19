extends Node
## Walks Eli from each chapter's start to every objective, the way a player would, and checks
## the interaction prompt fires. Muted:  Godot --audio-driver Dummy --path . res://tools/probe_reach.tscn -- <chapter>
var chapter := 5
func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	chapter = int(OS.get_cmdline_user_args()[0])
	_go.call_deferred()
func _wait(s: float) -> void:
	await get_tree().create_timer(s, true, false, true).timeout

var lane := 0.0
func _walk(p: CharacterBody3D, start: Vector3, target: Vector3) -> void:
	p.global_position = start + Vector3(0, 0.3, 0)
	var t := 0.0
	while t < 20.0:
		var d := target - p.global_position
		d.y = 0
		if d.length() < 1.3:
			return
		var dir := d.normalized()
		# Down the middle of the street first, then turn in, like a player would.
		if absf(p.global_position.z - target.z) > 2.5:
			dir = Vector3((lane - p.global_position.x) * 0.4, 0, signf(target.z - p.global_position.z)).normalized()
		p.velocity = dir * 5.0
		p.move_and_slide()
		await get_tree().physics_frame
		t += 1.0 / 60.0

func _go() -> void:
	var root := get_tree().root
	get_parent().remove_child(self)
	root.add_child(self)
	Game.chapter_to_load = chapter
	Game.play_intro = false
	get_tree().change_scene_to_file("res://main.tscn")
	await _wait(7.0)
	var m: Node3D = get_tree().current_scene
	var p: CharacterBody3D = m.player
	for e in get_tree().get_nodes_in_group("enemy"):
		if e.has_method("set_active"):
			e.set_active(false)
		if chapter == 5:
			e.queue_free()
	var start: Vector3 = p.global_position
	match chapter:
		3:
			var c = m.get("ch3")
			for i in c.fire_nodes.size():
				var at: Vector3 = c.fire_nodes[i].global_position
				await _walk(p, start, at)
				print("ch3 fire ", i, " at ", at, " -> ", p.global_position, " reach ", c.fire_in_reach(p.global_position) == i)
		5:
			var c = m.get("ch5")
			var n: Node3D = c._markers[OS.get_cmdline_user_args()[1] if OS.get_cmdline_user_args().size() > 1 else "hymnal"]
			var at := n.global_position
			for off in [Vector3(0, 0, -4), Vector3(4, 0, 0), Vector3(0, 0, 4), Vector3(-4, 0, 0), Vector3(3, 0, -3)]:
				p.global_position = at + off + Vector3(0, 0.3, 0)
				for k in 240:
					var d := at - p.global_position
					d.y = 0
					p.velocity = d.normalized() * 3.0
					p.move_and_slide()
					await get_tree().physics_frame
				var dd := Vector2(p.global_position.x - at.x, p.global_position.z - at.z).length()
				print("ch5 item from ", off, " closest ", snappedf(dd, 0.01), " reach ", not c.marker_in_reach(p.global_position).is_empty())
		6:
			var c = m.get("ch6")
			c.stage = 1
			for i in c._lamps.size():
				var at: Vector3 = c._lamps[i].switch_at
				await _walk(p, start, at)
				print("ch6 switch ", i, " at ", at, " -> ", p.global_position, " reach ", c.switch_in_reach(p.global_position) == i)
	get_tree().quit()
