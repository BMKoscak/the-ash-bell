extends Node
## Hero revolver in the real game: fire at husks, aim, reload, fan, whip. Run muted:
##   Godot --audio-driver Dummy --path . res://tools/capture_action.tscn -- <out_dir> <chapter>
var out := ""
var chapter := 1
var t := 0.0
var hits := 0
var kills := 0
var events := []
var idx := 0
var p: Node

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	var args := OS.get_cmdline_user_args()
	out = args[0]
	chapter = int(args[1]) if args.size() > 1 else 1
	DisplayServer.window_set_size(Vector2i(1920, 1080))
	_go.call_deferred()

func _go() -> void:
	var root := get_tree().root
	get_tree().current_scene = null
	get_parent().remove_child(self)
	root.add_child(self)
	Game.chapter_to_load = chapter
	Game.play_intro = false
	get_tree().change_scene_to_file("res://main.tscn")
	events = [
		[5.0, "aim_husk"], [5.6, "cap", "a_hip"], [5.7, "fire"], [5.74, "cap", "a_flash"], [6.4, "fire"], [7.1, "fire"],
		[7.6, "ads", true], [8.2, "cap", "a_ads"], [8.3, "fire"], [8.9, "ads", false],
		[9.2, "reload"], [10.0, "cap", "a_reload"], [11.2, "cap", "a_reload2"],
		[16.0, "fan"], [16.25, "cap", "a_fan"], [17.5, "whip"], [17.7, "cap", "a_whip"], [18.5, "inspect"], [19.4, "cap", "a_inspect"],
		[21.5, "report"], [22.0, "quit"],
	]

func _process(d: float) -> void:
	t += d
	var m := get_tree().current_scene
	if m == null or not m.has_method("get"):
		return
	if p == null and m.get("player") != null:
		p = m.get("player")
		p.enemy_hit_confirmed.connect(func(k, _head): hits += 1; kills += int(k))
	while idx < events.size() and t >= events[idx][0]:
		var e: Array = events[idx]
		idx += 1
		var h: HeroRevolver = p.hero
		match e[1]:
			"aim_husk":
				var best: Node3D = null
				for en in get_tree().get_nodes_in_group("enemy"):
					if en.get("dead"): continue
					if best == null or en.global_position.distance_to(p.global_position) < best.global_position.distance_to(p.global_position):
						best = en
				if best:
					var dir := best.global_position - best.global_basis.z * 0.0
					p.global_position = best.global_position + Vector3(0, 0, 7.0)
					p.look_at(Vector3(best.global_position.x, p.global_position.y, best.global_position.z), Vector3.UP)
					p.rotation.x = 0.0; p.rotation.z = 0.0
					p.set("look_pitch", -0.07); p.camera.rotation.x = -0.07
					best.set_active(false)
					print("TARGET ", best.name, " hp=", best.get("health"), " at ", best.global_position, " arch=", best.get("archetype"), " player ", p.global_position)
			"cap": _snap(e[2])
			"fire": h.request_fire()
			"ads": h.want_ads = e[2]
			"reload": h.request_reload()
			"fan": h.request_fan()
			"whip": h.request_whip()
			"inspect": h.request_inspect()
			"report": print("REPORT hits=", hits, " kills=", kills, " clip=", p.clip_ammo, " reserve=", p.reserve_ammo, " busy=", h.busy)
			"quit": get_tree().quit()

func _snap(tag: String) -> void:
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_jpg("%s/%s.jpg" % [out, tag], 0.88)
	print("CAP ", tag, " clip=", p.clip_ammo, " reserve=", p.reserve_ammo)
