class_name Folk
extends Node3D
## Somebody of Red Hollow on his own two feet: walks where he is sent at the pace his legs are really
## making, looks at whoever comes near, speaks, and gets out of Eli's way. The street life, the side
## jobs and the way station all use him.

const ACTORS := "res://assets/models/actors/"
const U1 := "res://assets/anim/ual1.glb"
const U2 := "res://assets/anim/ual2.glb"
## name shown, body, height in metres
const PEOPLE := {
	"tull": ["Amos Tull", "tull", 1.70], "ruskin": ["Dell Ruskin", "ruskin", 1.77], "emmett": ["Emmett", "emmett", 1.73],
	"dobbs": ["Dobbs", "dobbs", 1.80], "jory": ["Jory", "jory", 1.88], "quill": ["Old Quill", "quill", 1.68],
	"hester": ["Hester Cole", "hester", 1.64], "ines": ["Ines Vidal", "ines", 1.66], "nell": ["Nell", "nell", 1.67],
	"odette": ["Odette", "odette", 1.70], "cole": ["Deputy Cole", "cole", 1.80],
}
const MOVES := {"idle": [U1, "Idle"], "talk": [U1, "Idle_Talking"], "walk": [U1, "Walk"], "fold": [U2, "Idle_FoldArms"],
	"sit": [U1, "Sitting_Idle"], "carry": [U2, "Walk_Carry"], "lantern": [U2, "Idle_Lantern"], "kneel": [U1, "Fixing_Kneeling"],
	"use": [U1, "Interact"], "jog": [U1, "Jog_Fwd"], "no": [U2, "Idle_No"], "warm": [U1, "Idle_Torch"], "rail": [U2, "Idle_Rail"],
	"death": [U1, "Death01"], "yes": [U2, "Yes"], "rise": [U2, "LayToIdle"], "push": [U1, "Push"], "sow": [U2, "Farm_Watering"], "stiff": [U1, "Walk_Formal"], "patrol": [U2, "Idle_Lantern"], "aim": [U1, "Pistol_Aim_Neutral"]}
## Metres a second each walk covers for a body 1.75 m tall, measured on the planted foot.
const PACE := {"walk": 1.19, "carry": 0.72, "jog": 6.6, "stiff": 1.16, "patrol": 1.19}
## Upper body from the move, legs from another: the library's talking and carrying legs stand like a wrestler's.
const HALVES := {"talk": ["idle", "Waist"], "fold": ["idle", "Waist"], "lantern": ["idle", "Waist"], "warm": ["idle", "Waist"],
	"no": ["idle", "Waist"], "yes": ["idle", "Waist"], "use": ["idle", "Waist"], "carry": ["walk", "Clavicle"], "patrol": ["walk", "Clavicle"]}
const ONCE := ["death", "use", "yes", "rise"]

var who := ""
var title := ""
var tall := 1.75
var main: Node
var model: Node3D
var ap: AnimationPlayer
var rest := "idle"
var speed := 1.25
var pace_anim := "walk"
var looks := true              # turns his head to Eli
var solid: CollisionShape3D
var turn: HeadTurn
var voice: AudioStreamPlayer3D
var _step: AudioStreamPlayer3D
var _path := PackedVector3Array()
var _going := false
var _done := Callable()
var _stuck := 0.0
var _phase := 0.0
var _now := ""
var _yaw_to := INF
var _air := 0.0
static var _dust: Array = []
static var _wood: Array = []


static func make(m: Node, name_id: String, at: Vector3, moves := ["idle", "talk", "walk"], parent: Node = null) -> Folk:
	var f := Folk.new()
	var p: Array = PEOPLE[name_id]
	f.who = name_id
	f.title = p[0]
	f.name = p[0]
	f.main = m
	f.tall = p[2]
	(parent if parent else m.level_root).add_child(f)
	f.global_position = at
	f._build(ACTORS + p[1] + ".glb", moves)
	return f


func _build(file: String, moves: Array) -> void:
	set_meta("no_auto_collide", true)
	add_to_group("folk")
	model = ActorRig.load_character(file, tall)
	model.name = "Body"
	model.rotation.y = PI
	add_child(model)
	var all := moves.duplicate()
	for k in moves:
		if HALVES.has(k) and not HALVES[k][0] in all:
			all.append(HALVES[k][0])
	for k in all:
		ActorRig.retarget_cached(MOVES[k][0], MOVES[k][1], model, file, "f_" + k)
	ap = ActorRig.player_of(model)
	for k in moves:
		if HALVES.has(k):
			_halves(k, file, HALVES[k][0], HALVES[k][1])
	for a in ap.get_animation_list():
		ap.get_animation(a).loop_mode = Animation.LOOP_NONE if a.trim_prefix("f_") in ONCE else Animation.LOOP_LINEAR
	for mi in model.find_children("*", "MeshInstance3D", true, false):
		(mi as MeshInstance3D).visibility_range_end = 70.0
	var body := StaticBody3D.new()
	body.name = "Folk body"
	body.collision_layer = 2
	body.collision_mask = 0
	solid = CollisionShape3D.new()
	var cap := CapsuleShape3D.new()
	cap.radius = 0.26
	cap.height = 1.7
	solid.shape = cap
	solid.position.y = 0.86
	body.add_child(solid)
	add_child(body)
	var sk := ActorRig.skeleton_of(model)
	if sk:
		turn = HeadTurn.new()
		turn.face_node = model
		turn.neck = ActorRig.find_bone(sk, "CC_Base_NeckTwist01")
		turn.head = ActorRig.find_bone(sk, "CC_Base_Head")
		sk.add_child(turn)
	voice = AudioStreamPlayer3D.new()
	voice.bus = "Voice"
	voice.unit_size = 6.0
	voice.max_distance = 40.0
	voice.position.y = tall * 0.92
	add_child(voice)
	_step = AudioStreamPlayer3D.new()
	_step.bus = "SFX"
	_step.unit_size = 3.0
	_step.max_distance = 18.0
	_step.volume_db = -13.0
	add_child(_step)
	if _dust.is_empty():
		for i in 6:
			for pair in [["dust", _dust], ["wood", _wood]]:
				var f := "res://audio/sfx/step_%s_%d.wav" % [pair[0], i]
				if ResourceLoader.exists(f):
					pair[1].append(load(f))
	play(rest, 0.0)
	ap.seek(randf() * maxf(0.1, ap.current_animation_length))


static var _joined := {}


## Lays the part of the move from `root` bones outward over the legs of `under`, and keeps it looping.
func _halves(k: String, file: String, under: String, root: String) -> void:
	var lib := ap.get_animation_library("")
	var key := k + "|" + file
	if _joined.has(key):
		lib.remove_animation("f_" + k)
		lib.add_animation("f_" + k, _joined[key])
		return
	var sk := ActorRig.skeleton_of(model)
	var upper := {}
	for i in sk.get_bone_count():
		var b := i
		while b >= 0:
			if ActorRig.canon(sk.get_bone_name(b)).ends_with(root):
				upper[sk.get_bone_name(i)] = true
				break
			b = sk.get_bone_parent(b)
	var top := ap.get_animation("f_" + k)
	var legs := ap.get_animation("f_" + under)
	# carrying keeps the walk's own stride; a standing move keeps its own length
	var length := legs.length if under == "walk" else top.length
	var out := Animation.new()
	out.length = length
	for pair in [[legs, false], [top, true]]:
		var a: Animation = pair[0]
		var rate := 1.0
		if pair[1]:
			rate = a.length / length
		elif under != "walk":
			rate = maxf(1.0, roundf(length / a.length)) * a.length / length
		for t in a.get_track_count():
			var path := a.track_get_path(t)
			if upper.has(String(path.get_concatenated_subnames())) != pair[1]:
				continue
			var turn_track := a.track_get_type(t) == Animation.TYPE_ROTATION_3D
			var nt := out.add_track(a.track_get_type(t))
			out.track_set_path(nt, path)
			for f in int(ceil(length * 30.0)) + 1:
				var at := minf(length, f / 30.0)
				var from := fposmod(at * rate, a.length)
				if turn_track:
					out.rotation_track_insert_key(nt, at, a.rotation_track_interpolate(t, from))
				else:
					out.position_track_insert_key(nt, at, a.position_track_interpolate(t, from))
	_joined[key] = out
	lib.remove_animation("f_" + k)
	lib.add_animation("f_" + k, out)


func play(k: String, blend := 0.4, rate := 1.0) -> void:
	if not ap.has_animation("f_" + k):
		k = "idle"
	if _now != k or k in ONCE:
		_now = k
		ap.play("f_" + k, blend)
	ap.speed_scale = rate


func length(k: String) -> float:
	return ap.get_animation("f_" + k).length if ap.has_animation("f_" + k) else 1.0


## Where he stands when nothing moves him.
func settle(k: String) -> void:
	rest = k
	if not _going:
		play(k)


func face(at: Vector3) -> void:
	_yaw_to = atan2(global_position.x - at.x, global_position.z - at.z) - (get_parent() as Node3D).global_rotation.y


func face_now(at: Vector3) -> void:
	face(at)
	rotation.y = _yaw_to


func going() -> bool:
	return _going


## Walks there by the town's floor, round what is in the way, or over open ground outside it.
func walk_to(at: Vector3, done := Callable(), at_speed := 0.0) -> void:
	if at_speed > 0.0:
		speed = at_speed
	_path = Nav.path(get_world_3d(), global_position, at)
	if _path.is_empty():
		_path = PackedVector3Array([at])
	_done = done
	_going = true
	_stuck = 0.0


func halt() -> void:
	_going = false
	_done = Callable()
	play(rest)


## A line of his, spoken and captioned. Returns how long it takes.
func say(line: String, text: String, stay_put := true) -> float:
	var secs := 1.4 + text.length() * 0.055
	var path := "res://audio/vo/%s.ogg" % line
	if ResourceLoader.exists(path):
		voice.stream = load(path)
		voice.play()
		secs = voice.stream.get_length()
	main.hud.show_line("%s: %s" % [title, text], secs + 0.5)
	if stay_put and not _going and rest in ["idle", "fold", "talk"]:
		play("talk", 0.35)
		get_tree().create_timer(secs).timeout.connect(func() -> void:
			if is_instance_valid(self) and not _going and _now == "talk":
				play(rest, 0.5))
	return secs


## Answers a hand to the hat: a dip of the head, and sometimes a word.
func nod() -> void:
	if turn:
		turn.nod()
	face(main.player.global_position)
	if not speaking() and randf() < 0.6 and not main.hud.speaking():
		var g: String = "f" if who in ["hester", "ines", "nell", "odette"] else "m"
		var n := randi() % 3
		say("nod_%s_%d" % [g, n], ["Evening.", "Harlan.", "Mind yourself out there."][n], false)


func speaking() -> bool:
	return voice.playing


func _process(delta: float) -> void:
	var p: Node3D = main.player
	var far := global_position.distance_to(p.global_position)
	ap.active = far < 75.0
	if turn:
		turn.want = p.camera.global_position if looks and far < 6.5 and visible else Vector3.INF
	if _going:
		_walk(delta, p)
	elif _yaw_to != INF:
		var d := angle_difference(rotation.y, _yaw_to)
		rotation.y += clampf(d, -2.6 * delta, 2.6 * delta) if absf(d) < 0.4 else d * minf(1.0, delta * 4.0)
		if absf(d) < 0.01:
			_yaw_to = INF


func _walk(delta: float, p: Node3D) -> void:
	var at := global_position
	while _path.size() > 1 and Vector2(_path[0].x - at.x, _path[0].z - at.z).length() < 0.35:
		_path.remove_at(0)
	var to := _path[0] - at
	to.y = 0.0
	if _path.size() == 1 and to.length() < 0.12:
		_going = false
		play(rest)
		var d := _done
		_done = Callable()
		if d.is_valid():
			d.call()
		return
	var dir := to.normalized()
	# Eli in the way: stop short of him, then go round on the open side.
	var pp := p.global_position - at
	pp.y = 0.0
	var gait := speed
	if pp.length() < 1.5 and pp.normalized().dot(dir) > 0.35:
		_stuck += delta
		gait = 0.0
		if _stuck > 0.9:
			var side := 1.0 if pp.cross(dir).y > 0.0 else -1.0
			dir = (dir * 0.4 + dir.cross(Vector3.UP) * side * -1.0).normalized()
			gait = speed * 0.8
	else:
		_stuck = maxf(0.0, _stuck - delta * 2.0)
	# He gives way rather than wall Eli in.
	solid.disabled = pp.length() < 0.75
	var yaw := atan2(-dir.x, -dir.z)
	var off := angle_difference(rotation.y, yaw)
	rotation.y += off * minf(1.0, delta * 5.0)
	if gait <= 0.0:
		play(rest if rest != "sit" else "idle", 0.3)
		return
	gait *= clampf(1.15 - absf(off) * 0.9, 0.25, 1.0)      # turns before he strides out
	var fwd := Vector3(-sin(rotation.y), 0, -cos(rotation.y))
	global_position += (fwd * 0.75 + dir * 0.25).normalized() * minf(gait * delta, to.length())
	_ground(delta)
	play(pace_anim, 0.3, gait / (float(PACE[pace_anim]) * tall / 1.75))
	_footfalls()


func _ground(delta: float) -> void:
	var at := global_position
	var q := PhysicsRayQueryParameters3D.create(at + Vector3(0, 0.8, 0), at - Vector3(0, 2.5, 0), 1)
	q.exclude = [main.player.get_rid()]
	var hit := get_world_3d().direct_space_state.intersect_ray(q)
	if hit.is_empty():
		return
	global_position.y = lerpf(at.y, hit.position.y, 1.0 - exp(-delta * 14.0))
	_air = 1.0 if String(hit.collider.name).contains("Boardwalk") else 0.0


## A foot comes down twice in every turn of the walk.
func _footfalls() -> void:
	var was := _phase
	_phase = fposmod(ap.current_animation_position / maxf(0.1, ap.current_animation_length) * 2.0, 1.0)
	if _phase < was:
		var pool := _wood if _air > 0.5 else _dust
		if not pool.is_empty():
			_step.stream = pool[randi() % pool.size()]
			_step.pitch_scale = randf_range(0.92, 1.06)
			_step.play()
