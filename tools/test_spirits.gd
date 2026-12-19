extends Node
## Muted test of the desert spirits: walks Eli up to each one, waits for it to form, listens,
## then takes the cache it leaves. Saves stills.
##   Godot --audio-driver Dummy --path . res://tools/test_spirits.tscn -- <out_dir>
var out := ""
var m: Node
var p: Node3D
var sp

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
	sp = m.get("spirits")
	await _wait(1.0)
	print("spirits ", sp.spirits.keys())
	for id in ["fox", "owl", "wolf", "stag"]:
		await _visit(id)
	print("HEARD ", Spirits.journal_count(), " SILVER ", Journal.silver)
	get_tree().quit()

func _wait(s: float) -> void:
	await get_tree().create_timer(s, true).timeout

func _shot(name: String) -> void:
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_jpg(out + "/" + name + ".jpg", 0.85)
	print("SHOT ", name)

func _stand(pos: Vector3, back: Vector3, look_y: float) -> void:
	p.global_position = Vector3(pos.x + back.x, Frontier.height(pos.x + back.x, pos.z + back.z) + 0.3, pos.z + back.z)
	p.look_at_from_position(p.global_position, Vector3(pos.x, pos.y + look_y, pos.z))
	p.velocity = Vector3.ZERO

func _visit(id: String) -> void:
	var s: Dictionary = sp.spirits[id]
	var pos: Vector3 = s.node.global_position
	_stand(pos, Vector3(6, 0, 6), 0.2)
	await _wait(3.0)
	await _shot(id + "_far")
	_stand(pos, Vector3(2.6, 0, 2.6), 0.1)
	for k in 30:
		await _wait(0.1)
		if p.global_position.distance_to(pos) < 4.0:
			pass
	print(id, " state ", s.state, " reveal ", s.reveal, " prompt ", sp.prompt())
	await _shot(id + "_near")
	print(id, " interact ", sp.interact())
	await _wait(6.0)
	await _shot(id + "_telling")
	for k in 60:
		if Journal.has("spirit_" + id):
			break
		await _wait(0.5)
	print(id, " heard ", Journal.has("spirit_" + id))
	await _wait(1.5)
	await _shot(id + "_leaving")
	if sp.caches.has(id):
		var c: Vector3 = sp.caches[id].pos
		_stand(c, Vector3(1.2, 0, 1.2), 0.2)
		await _wait(0.6)
		await _shot(id + "_cache")
		print(id, " cache prompt ", sp.prompt(), " take ", sp.interact())
