class_name Horse
extends CharacterBody3D
## Eli's horse. Whistle (H) and it trots to you from wherever it is; E to mount and dismount.
## Riding: W walks, Shift gallops, S reins in. The horse turns toward where Eli looks, so
## the mouse steers and the Colt stays free.

const MODEL := preload("res://assets/models/sk/horse/horse.glb")
const SCALE := 0.12
const WALK := 3.2
const TROT := 6.5
const GALLOP := 13.5
const TURN := 2.2              # rad/s at a standstill, less at a gallop
const SADDLE := Vector3(0.0, 1.66, 0.5)   # where Eli's feet sit, local
const MOUNT_RANGE := 2.6

var rider: Node3D             # the player while mounted
var target_speed := 0.0
var speed := 0.0
var _anim: AnimationPlayer
var _model: Node3D
var _called := false
var _call_to := Vector3.ZERO
var _idle_t := 0.0
var _gait := ""
var _snort_t := 4.0
var _steps: AudioStreamPlayer3D
var _voice: AudioStreamPlayer3D
var _step_acc := 0.0


func _ready() -> void:
	add_to_group("horse")
	collision_layer = 1
	collision_mask = 1
	var shape := CollisionShape3D.new()
	var cap := CapsuleShape3D.new()
	cap.radius = 0.45
	cap.height = 2.2
	shape.shape = cap
	shape.rotation.x = PI * 0.5
	shape.position = Vector3(0, 1.0, 0)
	add_child(shape)
	_model = MODEL.instantiate()
	_model.scale = Vector3.ONE * SCALE
	_model.rotation.y = PI
	add_child(_model)
	for mi in _model.find_children("*", "MeshInstance3D", true, false):
		(mi as GeometryInstance3D).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON
	_anim = _model.find_children("*", "AnimationPlayer", true, false)[0]
	for a in _anim.get_animation_list():
		_anim.get_animation(a).loop_mode = Animation.LOOP_LINEAR
	_play("Skeleton|1 Ilde")
	_steps = AudioStreamPlayer3D.new()
	_steps.bus = "SFX"
	_steps.unit_size = 8.0
	_steps.stream = load("res://audio/sfx/boots_on_dust.wav")
	add_child(_steps)
	_voice = AudioStreamPlayer3D.new()
	_voice.bus = "SFX"
	_voice.unit_size = 10.0
	add_child(_voice)


func _play(anim: String, blend := 0.35, rate := 1.0) -> void:
	if _gait != anim:
		_gait = anim
		_anim.play(anim, blend)
	_anim.speed_scale = rate


func whistle(to: Vector3) -> void:
	if rider:
		return
	# Too far to come at a run: it shows up out of sight behind Eli and trots in.
	if global_position.distance_to(to) > 120.0:
		var back := to + Vector3(sin(randf() * TAU), 0, cos(randf() * TAU)) * 45.0
		global_position = Vector3(back.x, Frontier.height(back.x, back.z) if Frontier.enabled else to.y, back.z)
	_called = true
	_call_to = to
	_neigh()


func can_mount(p: Vector3) -> bool:
	return rider == null and global_position.distance_to(p) < MOUNT_RANGE + 0.6


func mount(p: Node3D) -> void:
	rider = p
	_called = false
	_neigh()


func dismount() -> Vector3:
	rider = null
	target_speed = 0.0
	var side := global_basis.x * 1.4
	var spot := global_position + side
	return Vector3(spot.x, (Frontier.height(spot.x, spot.z) if Frontier.enabled else global_position.y) + 0.1, spot.z)


func saddle_position() -> Vector3:
	return global_transform * SADDLE


func _neigh() -> void:
	var s := "res://audio/sfx/horse_neigh.wav"
	if ResourceLoader.exists(s):
		_voice.stream = load(s)
		_voice.pitch_scale = randf_range(0.95, 1.05)
		_voice.play()


func _physics_process(delta: float) -> void:
	var desired_yaw := rotation.y
	if rider:
		var fwd := Input.is_action_pressed("move_forward")
		var back := Input.is_action_pressed("move_back")
		if fwd:
			target_speed = GALLOP if Input.is_key_pressed(KEY_SHIFT) else TROT
		elif back:
			target_speed = -1.2 if speed < 0.5 else 0.0
		else:
			target_speed = WALK if speed > WALK + 0.5 else (WALK if Input.is_action_pressed("move_left") or Input.is_action_pressed("move_right") else 0.0) if speed > 0.2 else 0.0
		desired_yaw = rider.global_rotation.y
	elif _called:
		var to := _call_to - global_position
		to.y = 0.0
		if to.length() < 3.0:
			_called = false
			target_speed = 0.0
		else:
			target_speed = TROT if to.length() > 12.0 else WALK
			desired_yaw = atan2(-to.x, -to.z)
	else:
		target_speed = 0.0
	var accel := 5.0 if target_speed > speed else 9.0
	speed = move_toward(speed, target_speed, accel * delta)
	var turn_rate := TURN * lerpf(1.0, 0.45, clampf(speed / GALLOP, 0.0, 1.0))
	rotation.y = rotate_toward(rotation.y, desired_yaw, turn_rate * delta)
	var fwd_dir := -global_basis.z
	velocity.x = fwd_dir.x * speed
	velocity.z = fwd_dir.z * speed
	if is_on_floor():
		velocity.y = -0.5
	else:
		velocity.y -= 20.0 * delta
	move_and_slide()
	# Keep it on the terrain even where the heightmap collider is coarse.
	if Frontier.enabled:
		var gy := Frontier.height(global_position.x, global_position.z)
		if global_position.y < gy - 0.05:
			global_position.y = gy

	var s := absf(speed)
	if s < 0.3:
		_idle_t += delta
		_play("Skeleton|1 Ilde" if fmod(_idle_t, 14.0) < 10.0 else "Skeleton|6 Eat", 0.5)
	elif s < TROT * 0.75:
		_idle_t = 0.0
		_play("Skeleton|Walk", 0.35, s / 1.9)
	else:
		_idle_t = 0.0
		_play("Skeleton|Gallop", 0.3, clampf(s / 10.0, 0.7, 1.35))
	_step_acc += s * delta
	if s > 0.3 and _step_acc > (1.1 if s < TROT else 1.9):
		_step_acc = 0.0
		_steps.pitch_scale = randf_range(0.6, 0.72)
		_steps.volume_db = -4.0 if s > TROT else -10.0
		_steps.play()
	_snort_t -= delta
	if _snort_t <= 0.0:
		_snort_t = randf_range(9.0, 18.0)
		var sn := "res://audio/sfx/horse_snort.wav"
		if ResourceLoader.exists(sn) and s < TROT:
			_voice.stream = load(sn)
			_voice.play()
