class_name Errand
extends Node3D
## What the side jobs, the bounty hunts and the street have in common: talking to somebody, finding the
## ground, raising the dead and knowing when the time is wrong for any of it.

const LIFE := "res://assets/models/frontier/town_life.glb"
const ENEMY := preload("res://scripts/enemy.gd")

var main: Node
var talking := false
var _skip := false


func setup(m: Node) -> void:
	main = m
	m.level_root.add_child(self)
	Journal.ensure()


var player: Node3D:
	get: return main.player


## The floor under a point: boards where there are boards.
func ground(x: float, z: float, from := 1.6) -> Vector3:
	var y: float = Frontier.height(x, z) if Frontier.enabled else 0.0
	var q := PhysicsRayQueryParameters3D.create(Vector3(x, y + from, z), Vector3(x, y - 3.0, z), 1)
	var hit := get_world_3d().direct_space_state.intersect_ray(q)
	return hit.position if not hit.is_empty() else Vector3(x, y, z)


## No boss, no siege, no scene, nobody hunting him.
func calm() -> bool:
	return unscripted() and not _hunted()


## The same, but he may be in the middle of a fight of his own.
func unscripted() -> bool:
	if main._cine_running or main._reveal_running or not main.game_started:
		return false
	if main.siege_state >= 0 and main.siege_state < main.SIEGE_DONE:
		return false
	if is_instance_valid(main.marshal) and main.marshal.active and not main.marshal.dead:
		return false
	return true


static var _hunt_seen := false
static var _hunt_t := -1000

## Any of the dead awake and near enough to matter (looked at three times a second for everyone).
func _hunted() -> bool:
	if Time.get_ticks_msec() - _hunt_t > 330:
		_hunt_t = Time.get_ticks_msec()
		_hunt_seen = false
		for e in get_tree().get_nodes_in_group("enemy"):
			if e.active and not e.dead and e.global_position.distance_to(player.global_position) < 34.0:
				_hunt_seen = true
				break
	return _hunt_seen


## The street is fit to be out in. In the first chapter not until the chapel has been held.
func street_safe() -> bool:
	return calm() and (main.chapter != 1 or main.siege_state >= main.SIEGE_DONE) and main.chapter in [1, 3, 6]


func far(p: Vector3) -> float:
	var pp := player.global_position
	return Vector2(pp.x - p.x, pp.z - p.z).length()


func eli(line: String, text: String, delay := 0.0) -> void:
	main.speech.say(line, "Eli: " + text, delay, 9.0)


func spot(at, words, act: Callable, reach := 2.2, look := 0.70, off := Vector3.ZERO) -> Dictionary:
	return main.touch.add(at, words, act, reach, look, off)


func sound(file: String, at: Vector3, db := -4.0, pitch := 1.0) -> void:
	main.play_sfx_at(load("res://audio/sfx/" + file), at, db, pitch)


## Lines back and forth: ["f", id, text] is the one spoken to, ["e", id, text] is Eli. E hurries it on.
func talk(f: Folk, lines: Array, done := Callable()) -> void:
	if talking:
		return
	talking = true
	f.face(player.global_position)
	var go_on := spot(f, "Go on", func() -> void: _skip = true, 3.2, 0.5, Vector3(0, 1.4, 0))
	for l in lines:
		if not is_inside_tree() or not is_instance_valid(f) or far(f.global_position) > 12.0 or not unscripted():
			break
		_skip = false
		var secs := 0.0
		if l[0] == "f":
			secs = f.say(l[1], l[2]) + 0.45
		else:
			main.speech.say(l[1], "Eli: " + l[2], 0.0, 4.0)
			var path := "res://audio/vo/%s.ogg" % l[1]
			secs = (load(path) as AudioStream).get_length() + 0.4 if ResourceLoader.exists(path) else 1.6 + String(l[2]).length() * 0.05
		var until := Time.get_ticks_msec() + int(secs * 1000.0)
		while Time.get_ticks_msec() < until and not _skip:
			await get_tree().process_frame
			if not is_inside_tree():
				return
			if get_tree().paused:
				until += int(get_process_delta_time() * 1000.0)
		if _skip:
			if is_instance_valid(f):
				f.voice.stop()
			main.speech.hush()
			main.hud._spoken_left = 0.0
	main.touch.drop(go_on)
	talking = false
	if done.is_valid():
		done.call()


## One of the dead, set down and handed to the side jobs' keeper so scenes hold him and the music hears him.
func raise(group: String, at: Vector3, o := {}) -> Node:
	var e = o.get("script", ENEMY).new()
	e.name = o.get("name", group + " husk")
	e.set("archetype", "husk")
	e.set("husk_model", o.get("model", [ENEMY.MINER, ENEMY.DROVER, ENEMY.OUTLAW][randi() % 3]))
	e.set("variant", o.get("variant", ""))
	e.set("named", o.get("named", false))
	main.side_jobs.add_child(e)
	if o.has("health"):
		e.health = o.health
		e.max_health = o.health
	if o.has("damage"):
		e.attack_damage = o.damage
	if o.has("speed"):
		e.approach_speed = o.speed
	e.global_position = at
	e.setup(main.player)
	e.set_active(false)
	e.rotation.y = o.get("yaw", randf() * TAU)
	if o.get("up", false):
		e.rise_up()
		sound("grave_rise.wav", at, -6.0, randf_range(0.9, 1.1))
		Vfx.ash_burst(main, at, 0.7, true)
		e.set_meta("hunting", true)
	if group != "":
		if not main.side_jobs.groups.has(group):
			main.side_jobs.groups[group] = []
		main.side_jobs.groups[group].append(e)
	return e


func alive(group: String) -> int:
	var n := 0
	for e in main.side_jobs.groups.get(group, []):
		if is_instance_valid(e) and not e.dead:
			n += 1
	return n


## Gone the way the dead go.
func to_ash(n: Node3D) -> void:
	Vfx.ash_burst(main, n.global_position, 1.3)
	sound("ash_fold.ogg", n.global_position, -4.0)
	n.queue_free()


func light(under: Node3D, at: Vector3, tint := Color(1.0, 0.62, 0.28), energy := 1.4, reach := 7.0) -> OmniLight3D:
	var l := OmniLight3D.new()
	l.position = at
	l.light_color = tint
	l.light_energy = energy
	l.omni_range = reach
	l.light_size = 0.06
	l.light_volumetric_fog_energy = 0.2
	under.add_child(l)
	return l


## A lantern in the right hand, hanging plumb.
func lantern(f: Folk) -> OmniLight3D:
	var sk := ActorRig.skeleton_of(f.model)
	var att := BoneAttachment3D.new()
	sk.add_child(att)
	att.bone_name = sk.get_bone_name(ActorRig.find_bone(sk, "CC_Base_R_Hand"))
	var hang := PlumbLamp.new()
	att.add_child(hang)
	hang.top_level = true
	return hang.flame


class PlumbLamp extends Node3D:
	var flame: OmniLight3D
	func _init() -> void:
		var lamp := (load("res://assets/models/tripo/ritual_lantern_tripo.glb") as PackedScene).instantiate() as Node3D
		lamp.scale = Vector3.ONE * 0.34
		lamp.position = Vector3(0, -0.34, 0)
		add_child(lamp)
		flame = OmniLight3D.new()
		flame.light_color = Color(1.0, 0.60, 0.27)
		flame.light_energy = 1.5
		flame.omni_range = 8.0
		flame.light_size = 0.05
		flame.light_volumetric_fog_energy = 0.4
		flame.position = Vector3(0, -0.12, 0)
		add_child(flame)
	func _process(_d: float) -> void:
		var hand := get_parent() as Node3D
		global_transform = Transform3D(Basis(Vector3.UP, hand.global_rotation.y), hand.global_position + Vector3(0, -0.06, 0))
