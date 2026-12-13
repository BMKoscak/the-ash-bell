extends Node
## Chapel siege check: Marshal down, three waves, Boot Hill rising. Run muted:
##   Godot --audio-driver Dummy --path . res://tools/capture_siege.tscn -- <out_dir>
var out := ""
var t := 0.0
var step := 0
var next_t := 0.0

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	out = OS.get_cmdline_user_args()[0]
	DisplayServer.window_set_size(Vector2i(1920, 1080))
	_go.call_deferred()

func _go() -> void:
	var root := get_tree().root
	get_tree().current_scene = null
	get_parent().remove_child(self)
	root.add_child(self)
	Game.chapter_to_load = 1
	Game.play_intro = false
	get_tree().change_scene_to_file("res://main.tscn")

func _process(d: float) -> void:
	t += d
	var m := get_tree().current_scene
	if m == null or not m.get("game_started") or t < next_t:
		return
	var p = m.get("player")
	match step:
		0:
			m.set("boss_revealed", true)
			m.get("marshal").call("_die")
			p.global_position = Vector3(-3.0, 0.0, -18.0)
			p.rotation.y = 0.0
			next_t = t + 1.5
		1:
			print("STATE ", m.get("siege_state"), " obj=", m.get("objective_text"))
			next_t = t + 2.0
		2:
			_snap("s1_wave1")
			print("STATE ", m.get("siege_state"), " wave=", m.get("_siege_wave").size(), " obj=", m.get("objective_text"))
			for e in m.get("_siege_wave"): e.call("_die")
			next_t = t + 3.6
		3:
			# look at Boot Hill while the graves open
			p.global_position = Vector3(-6.0, 0.0, -28.0)
			p.look_at(Vector3(-14.0, p.global_position.y, -36.0), Vector3.UP)
			p.rotation.x = 0.0; p.rotation.z = 0.0
			p.set("look_pitch", -0.08); p.camera.rotation.x = -0.08
			next_t = t + 0.7
		4:
			_snap("s2_rising")
			next_t = t + 1.6
		5:
			_snap("s2_risen")
			print("STATE ", m.get("siege_state"), " wave=", m.get("_siege_wave").size(), " obj=", m.get("objective_text"))
			for e in m.get("_siege_wave"): e.call("_die")
			next_t = t + 5.0
		6:
			_snap("s3_wave3")
			print("STATE ", m.get("siege_state"), " wave=", m.get("_siege_wave").size(), " obj=", m.get("objective_text"))
			for e in m.get("_siege_wave"): e.call("_die")
			next_t = t + 1.0
		7:
			print("STATE ", m.get("siege_state"), " obj=", m.get("objective_text"), " hp=", p.health)
			p.global_position = Vector3(0.0, 0.0, -26.0)
			p.look_at(Vector3(0, p.global_position.y, -29.0), Vector3.UP)
			next_t = t + 0.6
		8:
			_snap("s4_ring")
			get_tree().quit()
	step += 1

func _snap(tag: String) -> void:
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_jpg("%s/%s.jpg" % [out, tag], 0.85)
	print("CAP ", tag)
