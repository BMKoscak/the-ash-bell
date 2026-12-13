extends Node
## Records one trailer shot: a scripted camera move through a real level. Run with the
## movie writer so every frame is rendered at a fixed rate, muted:
##   Godot --audio-driver Dummy --path . --write-movie shot.avi --fixed-fps 30 --resolution 1920x1080 \
##     res://tools/trailer_shot.tscn -- <shot>
## The level loads first; recording that matters starts at the "ROLL" print (trim before it).

const SHOTS := {
	# chapter, seconds, from pos, to pos, look from, look to, fov, husks hunt the camera
	"street_push": [1, 9.0, Vector3(0, 2.2, 26), Vector3(0, 1.7, 6), Vector3(0, 2.4, -40), Vector3(0, 2.2, -40), 50.0, false],
	"husks_come": [1, 7.0, Vector3(0.5, 1.15, 14), Vector3(0.5, 1.0, 12.5), Vector3(0, 1.3, 0), Vector3(0, 1.3, 0), 55.0, true],
	"chapel_crane": [1, 8.0, Vector3(-3, 1.0, -24), Vector3(-1.5, 3.5, -28), Vector3(0, 3.0, -38), Vector3(0, 8.0, -38.5), 45.0, false],
	"fire_orbit": [1, 7.0, Vector3(4.5, 1.3, -6.5), Vector3(8.5, 1.3, -7.5), Vector3(6.1, 1.2, -10.5), Vector3(6.1, 1.2, -10.5), 42.0, false],
	"boot_hill": [1, 8.0, Vector3(-6, 1.6, -30), Vector3(-9, 2.6, -33), Vector3(-14, 0.6, -38), Vector3(-14, 0.4, -39), 48.0, false],
	"town_high": [1, 9.0, Vector3(16, 11, 30), Vector3(6, 8, 22), Vector3(0, 1, -10), Vector3(0, 1, -20), 50.0, false],
	"mine_push": [2, 8.0, Vector3(0, 1.7, 22), Vector3(0, 1.6, 4), Vector3(0, 1.5, -20), Vector3(0, 1.4, -20), 55.0, false],
	"mine_husks": [2, 7.0, Vector3(0.3, 1.2, 15), Vector3(0.3, 1.1, 13.5), Vector3(0, 1.3, 2), Vector3(0, 1.3, 2), 55.0, true],
}

var shot: Array
var t := 0.0
var roll := -1.0
var cam: Camera3D

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	var a := OS.get_cmdline_user_args()
	shot = SHOTS[a[0]]
	Game.chapter_to_load = int(shot[0])
	Game.play_intro = false
	_go.call_deferred()

func _go() -> void:
	var root := get_tree().root
	get_tree().current_scene = null
	get_parent().remove_child(self)
	root.add_child(self)
	get_tree().change_scene_to_file("res://main.tscn")

func _process(d: float) -> void:
	t += d
	var m := get_tree().current_scene
	if m == null or not m.get("game_started"):
		return
	if cam == null:
		Game.fade_to(0.0, 0.01)
		var hud = m.get("hud")
		if hud: hud.visible = false
		var p = m.get("player")
		cam = Camera3D.new()
		cam.fov = shot[6]
		m.add_child(cam)
		cam.make_current()
		for b in ["marshal"]:
			var boss = m.get(b)
			if boss and boss.has_method("set_active"):
				boss.set_active(false)
		if p:
			p.process_mode = Node.PROCESS_MODE_DISABLED
			p.hero.visible = false
			p.global_position = shot[3] if shot[7] else Vector3(0, -50, 80)
		for e in get_tree().get_nodes_in_group("enemy"):
			if e == m.get("marshal"):
				continue
			if shot[7]:
				e.set_active(true)
			else:
				e.set_process(false)
				e.set_physics_process(false)
		roll = t + 1.5
		_place(0.0)
		return
	if t < roll:
		_place(0.0)
		return
	var k := clampf((t - roll) / float(shot[1]), 0.0, 1.0)
	if roll > 0.0 and t - roll < d * 1.5:
		print("ROLL frame ", Engine.get_frames_drawn())
	_place(k)
	if k >= 1.0:
		get_tree().quit()

func _place(k: float) -> void:
	var e := k * k * (3.0 - 2.0 * k) * 0.5 + k * 0.5
	cam.global_position = (shot[2] as Vector3).lerp(shot[3], e)
	var look := (shot[4] as Vector3).lerp(shot[5], e)
	cam.look_at(look, Vector3.UP)
