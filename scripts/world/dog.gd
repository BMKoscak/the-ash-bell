class_name Dog
extends CharacterBody3D
## Deputy, Red Hollow's dog. He was the jail's. Sits on the boardwalk, comes when he is made a fuss of,
## keeps to heel for a while, noses into corners, and lets everybody know when the dead are near.

const MODEL := "res://assets/models/animals/dog.glb"
## Metres a second the paws cover in each gait at normal speed.
const PACE := {"walk": 0.95, "trot": 2.5, "run": 6.4}
const FOLLOWS := 240.0

var main: Node
var ap: AnimationPlayer
var body: Node3D
var home := Vector3.ZERO
var state := "sit"
var heel := 0.0                 # seconds he will still keep to Eli
var _t := 0.0
var _wait := 0.0
var _path := PackedVector3Array()
var _look := 0.0
var _bark := 0.0
var _voice: AudioStreamPlayer3D
var _pant: AudioStreamPlayer3D
var _spot: Dictionary
var _clip := ""
var _foe: Node3D
var _back: Transform3D


static func make(m: Node, at: Vector3) -> Dog:
	var d := Dog.new()
	d.main = m
	d.name = "Deputy"
	d.home = at
	m.level_root.add_child(d)
	d.global_position = at
	return d


func _ready() -> void:
	add_to_group("dog")
	set_meta("no_auto_collide", true)
	collision_layer = 0             # never in anybody's way, nor in the way of a bullet
	collision_mask = 1
	var cs := CollisionShape3D.new()
	var s := SphereShape3D.new()
	s.radius = 0.22
	cs.shape = s
	cs.position.y = 0.26
	add_child(cs)
	floor_max_angle = 1.0
	floor_snap_length = 0.4
	body = (load(MODEL) as PackedScene).instantiate()
	add_child(body)
	ap = body.find_children("*", "AnimationPlayer", true, false)[0]
	for a in ap.get_animation_list():
		ap.get_animation(a).loop_mode = Animation.LOOP_LINEAR if a in ["idle", "walk", "trot", "run", "sit", "guard", "sniff", "lie", "petted"] else Animation.LOOP_NONE
	for mi: MeshInstance3D in body.find_children("*", "MeshInstance3D", true, false):
		mi.visibility_range_end = 60.0
	_voice = _audio(-2.0, 60.0)
	_pant = _audio(-16.0, 9.0)
	if ResourceLoader.exists("res://audio/sfx/dog_pant.ogg"):
		_pant.stream = load("res://audio/sfx/dog_pant.ogg")
	_spot = main.touch.add(self, _words, _pet, 1.7, 0.72, Vector3(0, 0.45, 0.25))
	rotation.y = randf() * 0.6 - 0.3 + atan2(-global_position.x, 0.1)      # he watches the street
	_play("sit")


func _audio(db: float, far: float) -> AudioStreamPlayer3D:
	var a := AudioStreamPlayer3D.new()
	a.bus = "SFX"
	a.volume_db = db
	a.unit_size = 6.0
	a.max_distance = far
	a.position.y = 0.5
	add_child(a)
	return a


func _play(c: String, blend := 0.25, rate := 1.0) -> void:
	if _clip != c:
		_clip = c
		ap.play(c, blend)
	ap.speed_scale = rate


func _words() -> String:
	return "Scratch Deputy's ears" if state in ["sit", "lie", "idle", "heel", "sniff"] and velocity.length() < 0.4 else ""


func _pet() -> void:
	state = "petted"
	_t = 0.0
	_back = main.player.camera.transform
	main.player.study = self
	var at := global_transform * Vector3(0, 0.62, 0.38)
	main.player.hero.reach(at, "clasp")
	main.lootables.sound("dog_happy", global_position + Vector3(0, 0.5, 0), -5.0)
	if heel <= 0.0:
		main.hud.show_message("Deputy falls in beside you.", 3.0)
		if not Journal.has("dog_met"):
			Journal.collect("dog_met")
			main.speech.say("eli_dog", "Eli: Well, Deputy. Looks like it's you and me.", 1.2)
	heel = FOLLOWS


func words() -> String:
	return "Good dog"


func turn(_rel: Vector2) -> void:
	pass


## He goes down on his heels to him.
func _process(delta: float) -> void:
	if state != "petted" or main.player.study != self:
		return
	var p: Node3D = main.player
	var cam: Camera3D = p.camera
	var k := 1.0 - exp(-delta * 6.0)
	var head := global_transform * Vector3(0, 0.52, 0.30)
	if _t < 2.1:
		var off := (p.global_position - head) * Vector3(1, 0, 1)
		var eye := head + off.normalized() * 0.62 + Vector3(0, 0.40, 0)
		cam.global_transform = cam.global_transform.interpolate_with(Transform3D(Basis.looking_at(head - eye), eye), k)
	else:
		cam.transform = cam.transform.interpolate_with(_back, k * 1.4)


func _threat() -> Node3D:
	var best: Node3D = null
	var near := 24.0
	for e in get_tree().get_nodes_in_group("enemy"):
		if e is Node3D and e.visible and e.get("active") == true and e.get("dead") != true:
			var d := global_position.distance_to(e.global_position)
			if d < near:
				near = d
				best = e
	return best


func _physics_process(delta: float) -> void:
	var p: Node3D = main.player
	var far := global_position.distance_to(p.global_position)
	if far > 90.0 and heel <= 0.0:
		return
	_t += delta
	heel = maxf(0.0, heel - delta)
	_look -= delta
	_bark -= delta
	if _look <= 0.0:
		_look = 0.4
		_foe = _threat() if main.game_started and not main._cine_running else null
	if p.mount != null and heel > 0.0 and far > 40.0:
		heel = 0.0                  # he won't keep up with a horse; he goes home
	var goal := Vector3.INF
	var gait := 0.0
	match state:
		"petted":
			velocity = Vector3.ZERO
			_play("petted", 0.2)
			_turn_to(p.global_position, delta * 0.6)
			var h: Node3D = p.hero
			if h._reach_kind == "clasp":
				h._reach_at = global_transform * Vector3(sin(_t * 7.0) * 0.03, 0.62 + cos(_t * 7.0) * 0.015, 0.36 + sin(_t * 3.5) * 0.05)
				h._reach_t = minf(h._reach_t, 1.0)
			if _t > 2.6 or far > 2.3:
				if h._reach_kind == "clasp":
					h._reach_kind = "take"
				if p.study == self:
					p.study = null
					p.camera.transform = _back
				_go("heel")
		"guard":
			if not is_instance_valid(_foe):
				_go("heel" if heel > 0.0 else "home")
			else:
				# Between Eli and the thing, and never nearer to it than he likes.
				var d := global_position.distance_to(_foe.global_position)
				if d < 5.0:
					goal = global_position + (global_position - _foe.global_position).normalized() * 3.0
					gait = 5.5
				elif heel > 0.0 and far > 6.0:
					goal = p.global_position
					gait = 5.0
				else:
					_turn_to(_foe.global_position, delta)
					_play("bark" if _bark > 0.6 else "guard", 0.12)
					if _bark <= 0.0:
						_bark = randf_range(1.0, 2.4)
						ap.stop()
						_clip = ""
						_play("bark", 0.05)
						_say(["dog_bark_0", "dog_bark_1", "dog_growl"][randi() % 3])
		"heel":
			if heel <= 0.0:
				_go("home")
			elif far > 2.6:
				goal = p.global_position - p.global_basis.x * 0.9 + p.global_basis.z * 0.5
				gait = 6.2 if far > 9.0 else (3.0 if far > 4.0 else 1.5)
				_wait = 0.0
			else:
				_wait += delta
				_play("idle" if _wait < 3.0 else ("sit" if _wait < 20.0 else "lie"), 0.5)
				if _wait < 1.0:
					_turn_to(p.global_position, delta * 0.5)
		"home":
			if heel > 0.0:
				_go("heel")
			elif global_position.distance_to(home) > 0.7:
				goal = home
				gait = 1.6
			else:
				_go("sit")
		"sniff":
			_play("sniff")
			if _t > 5.0:
				_go("home")
		_:
			_play("lie" if state == "lie" else "sit", 0.6)
			if _t > 26.0:
				_go("lie" if state == "sit" else "sniff")
			if far < 6.0 and state == "lie":
				_go("sit")
	if _foe != null and state not in ["guard", "petted"] and (heel > 0.0 or global_position.distance_to(_foe.global_position) < 14.0):
		_go("guard")
		_bark = 0.2
	_move(goal, gait, delta)
	if _pant.stream:
		var on := far < 6.0 and state in ["heel", "sit", "petted"]
		if on and not _pant.playing:
			_pant.play()
		elif not on and _pant.playing:
			_pant.stop()


func _go(s: String) -> void:
	state = s
	_t = 0.0
	_wait = 0.0
	_path = PackedVector3Array()


func _say(id: String) -> void:
	var path := "res://audio/sfx/%s.ogg" % id
	if ResourceLoader.exists(path):
		_voice.stream = load(path)
		_voice.pitch_scale = randf_range(0.95, 1.05)
		_voice.play()


func _turn_to(at: Vector3, delta: float) -> void:
	var yaw := atan2(at.x - global_position.x, at.z - global_position.z)
	rotation.y += angle_difference(rotation.y, yaw) * minf(1.0, delta * 6.0)


func _move(goal: Vector3, gait: float, delta: float) -> void:
	var want := Vector3.ZERO
	if goal.is_finite():
		if _path.is_empty() or _path[-1].distance_to(goal) > 1.2:
			_path = Nav.path(get_world_3d(), global_position, goal)
			if _path.is_empty():
				_path = PackedVector3Array([goal])
		while _path.size() > 1 and Vector2(_path[0].x - global_position.x, _path[0].z - global_position.z).length() < 0.4:
			_path.remove_at(0)
		var to := _path[0] - global_position
		to.y = 0.0
		if to.length() > 0.15:
			_turn_to(global_position + to, delta)
			want = global_basis.z * gait * clampf(global_basis.z.dot(to.normalized()), 0.15, 1.0)
	var flat := Vector3(velocity.x, 0, velocity.z).move_toward(want, delta * 14.0)
	velocity = Vector3(flat.x, velocity.y - 20.0 * delta if not is_on_floor() else 0.0, flat.z)
	if goal.is_finite() or flat.length() > 0.05 or not is_on_floor():
		move_and_slide()
	if goal.is_finite():
		var v := flat.length()
		if v < 0.15:
			_play("idle")
		else:
			var g := "walk" if v < 1.7 else ("trot" if v < 4.3 else "run")
			_play(g, 0.18, v / PACE[g])
	if global_position.y < -20.0:
		global_position = home
