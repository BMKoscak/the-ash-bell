class_name Horse
extends CharacterBody3D
## Eli's horse. Whistle (H) and it trots to you from wherever it is; E to mount and dismount.
## Riding: W trot, W+Shift gallop, S brake/reverse, A/D steer smoothly (mouse stays free to aim 360°),
## Space jump. Aligns pitch/roll to terrain slopes and banks into turns with real animations & hoof dust.

const MODEL := preload("res://assets/models/sk/horse/horse.glb")
const NEIGH_SFX := preload("res://audio/sfx/horse_neigh.wav")
const SNORT_SFX := preload("res://audio/sfx/horse_snort.wav")
const SCALE := 0.100            # sixteen hands at the withers
const WALK := 3.4
const TROT := 7.2
const GALLOP := 14.5
const TURN_SLOW := 2.6          # rad/s at standstill/walk
const TURN_FAST := 1.55         # rad/s at gallop
const SADDLE := Vector3(0.0, 1.23, -0.10)   # where Eli's node rides, local
const MOUNT_RANGE := 2.8
const ONE_SHOT_ANIMS := ["Skeleton|Jump", "Skeleton|Jump_Run", "Skeleton|Jump_Land", "Skeleton|Run_Stop"]

var rider: Node3D             # the player while mounted
var target_speed := 0.0
var _wedged := 0.0
var fresh := 0.0              # s left of an apple and a brushing
var speed := 0.0
var turn_vel := 0.0
var last_turn_delta := 0.0
var land_bump := 0.0
var _land_bump_v := 0.0
var _anim: AnimationPlayer
var _model: Node3D
var _called := false
var _call_to := Vector3.ZERO
var _call_t := 0.0
var _call_at := Vector3.INF
var _idle_t := 0.0
var _gait := ""
var lean := 0.0                 # tipped by a man's weight on one stirrup
var _lean := 0.0
var rein_hand := Vector3.INF   # where the rider's hand holds the reins, in his space
var _action_t := 0.0
var _snort_t := 4.0
var _steps: AudioStreamPlayer3D
var _voice: AudioStreamPlayer3D
var _step_acc := 0.0
var _was_on_floor := true
var _air_t := 0.0              # how long all four feet have been off the ground
var _prev_jump_down := false
var _braking := false
var _pitch := 0.0
var _roll := 0.0
var _dust: GPUParticles3D
var gaze: HorseGaze


func _ready() -> void:
	add_to_group("horse")
	collision_layer = 1
	collision_mask = 1
	floor_snap_length = 0.35
	floor_max_angle = deg_to_rad(58.0)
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
		_anim.get_animation(a).loop_mode = Animation.LOOP_NONE if a in ONE_SHOT_ANIMS else Animation.LOOP_LINEAR
		if String(a).contains("Jump"):
			_hold_in_place(_anim.get_animation(a))
	_play("Skeleton|1 Ilde")
	_anim.seek(0.5, true)      # the pose the saddle was measured in
	_steps = AudioStreamPlayer3D.new()
	_steps.bus = "SFX"
	_steps.unit_size = 8.0
	var pool := AudioStreamRandomizer.new()
	pool.playback_mode = AudioStreamRandomizer.PLAYBACK_RANDOM_NO_REPEATS
	for i in 5:
		pool.add_stream(i, load("res://audio/sfx/hoof_%d.wav" % i))
	_steps.stream = pool
	_steps.max_polyphony = 4      # a fast horse puts four feet down before the first has rung out
	add_child(_steps)
	_voice = AudioStreamPlayer3D.new()
	_voice.bus = "SFX"
	_voice.unit_size = 10.0
	add_child(_voice)
	_build_dust()
	_build_reins()
	_find_tack()
	HorseGear.dress(_model)
	gaze = HorseGaze.new()
	gaze.name = "Gaze"
	_rein_sk.add_child(gaze)
	gaze.setup(self)


## The jump clips carry the whole body up and forward by themselves. The physics already does that, and
## twice over it put the horse's back through Eli's eyes: keep the pose, lose the travel.
static func _hold_in_place(a: Animation) -> void:
	if a.has_meta("held"):
		return
	a.set_meta("held", true)
	for i in a.get_track_count():
		if a.track_get_type(i) != Animation.TYPE_POSITION_3D:
			continue
		var bone := String(a.track_get_path(i).get_concatenated_subnames())
		var rest := Vector3.INF
		if bone.begins_with("BN_Root_01"):
			rest = Vector3.ZERO
		elif bone.begins_with("BN_Spine_00"):
			rest = Vector3(-1.19, 131.5, -52.4)
		if rest == Vector3.INF:
			continue
		for k in a.track_get_key_count(i):
			var v: Vector3 = a.track_get_key_value(i, k)
			a.track_set_key_value(i, k, rest + (v - rest) * 0.08)


## Leather reins from the bit back to the saddle horn, sagging, redrawn as the head moves.
var _reins: ImmediateMesh
var _rein_sk: Skeleton3D
var _rein_head := -1
var _rein_mat: StandardMaterial3D

## The parts of the saddle a man takes hold of. Each rides on the bone that carries it, so a hand on the
## horn or a boot in the stirrup stays there whatever the horse does. Measured standing, facing -Z.
const TACK := {
	"horn": ["BN_Spine_02", Vector3(0.0, 1.765, -0.375)],
	"swell": ["BN_Spine_02", Vector3(0.0, 1.690, -0.300)],
	"cantle": ["BN_Spine_01", Vector3(0.0, 1.640, 0.045)],
	"seat": ["BN_Spine_01", Vector3(0.0, 1.574, -0.113)],
	"neck": ["BN_Neck_01", Vector3(0.0, 1.66, -0.80)],
}
const TREAD := Vector3(0.0, -51.7, 0.2)      # from the stirrup bone down to the iron, in its own units
var _tack := {}                  # name -> [bone, place in that bone's space]
var _stirrup := {}               # side -> bone
var _bit := -1

func _bone(prefix: String) -> int:
	for i in _rein_sk.get_bone_count():
		if _rein_sk.get_bone_name(i).begins_with(prefix):
			return i
	return -1


func _find_tack() -> void:
	var inv := (_model.transform * _model.global_transform.affine_inverse() * _rein_sk.global_transform).affine_inverse()
	for id in TACK:
		var b := _bone(TACK[id][0])
		_tack[id] = [b, _rein_sk.get_bone_global_pose(b).affine_inverse() * (inv * (TACK[id][1] as Vector3))]
	_stirrup = {-1.0: _bone("BN_L_Stirrup"), 1.0: _bone("BN_R_Stirrup")}
	_bit = _bone("BN_Head_01")


## Where a part of the saddle is this moment, in the world.
func tack(id: String) -> Vector3:
	var t: Array = _tack[id]
	return _rein_sk.global_transform * (_rein_sk.get_bone_global_pose(t[0]) * (t[1] as Vector3))


## The middle of the stirrup iron, -1 left, 1 right.
func stirrup(side: float) -> Vector3:
	return _rein_sk.global_transform * (_rein_sk.get_bone_global_pose(_stirrup[side]) * TREAD)


var _sway_mean := Vector3.INF

## How far the gait has the saddle off its usual place just now: what a rider's back feels.
func seat_sway(delta: float) -> Vector3:
	var p := global_transform.affine_inverse() * tack("seat")
	if not _sway_mean.is_finite():
		_sway_mean = p
	_sway_mean = _sway_mean.lerp(p, minf(1.0, delta * 1.6))
	return (p - _sway_mean).limit_length(0.14)

func _build_reins() -> void:
	_rein_sk = _model.find_children("*", "Skeleton3D", true, false)[0]
	for i in _rein_sk.get_bone_count():
		if _rein_sk.get_bone_name(i).begins_with("BN_Head_00"):
			_rein_head = i
	_reins = ImmediateMesh.new()
	_rein_mat = StandardMaterial3D.new()
	_rein_mat.albedo_color = Color(0.09, 0.045, 0.025)
	_rein_mat.roughness = 0.6
	_rein_mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	var mi := MeshInstance3D.new()
	mi.name = "Reins"
	mi.mesh = _reins
	mi.custom_aabb = AABB(Vector3(-1, 0, -3), Vector3(2, 4, 5))
	add_child(mi)


func _process(_delta: float) -> void:
	if _reins == null or _rein_head < 0:
		return
	_reins.clear_surfaces()
	if rider == null:
		return
	var inv := global_transform.affine_inverse() * _rein_sk.global_transform
	var poll := inv * _rein_sk.get_bone_global_pose(_rein_head).origin
	var nose := inv * _rein_sk.get_bone_global_pose(_bit).origin
	var across := (nose - poll).cross(Vector3.UP).normalized()
	var mouth := nose.lerp(poll, 0.22) + Vector3(0, -0.05, 0)
	var horn := rein_hand if rein_hand.is_finite() else global_transform.affine_inverse() * tack("horn")
	for side: float in [-1.0, 1.0]:
		var bit := mouth + across * 0.062 * side
		_reins.surface_begin(Mesh.PRIMITIVE_TRIANGLE_STRIP, _rein_mat)
		for i in 15:
			var t := i / 14.0
			var p := bit.lerp(horn, t)
			p.x += side * 0.15 * sin(PI * minf(t * 1.15, 1.0))     # round either side of his neck
			p.y -= 0.11 * sin(PI * t) + 0.012 * sin(PI * t) * sin(Time.get_ticks_msec() * 0.012 + side)
			_reins.surface_set_normal(Vector3(side, 0.3, 0).normalized())
			_reins.surface_add_vertex(p + Vector3(0, 0.011, 0))
			_reins.surface_set_normal(Vector3(side, 0.3, 0).normalized())
			_reins.surface_add_vertex(p - Vector3(0, 0.011, 0))
		_reins.surface_end()


func _build_dust() -> void:
	_dust = GPUParticles3D.new()
	_dust.name = "Hoof dust"
	_dust.position = Vector3(0.0, 0.15, 0.9)
	_dust.amount = 28
	_dust.lifetime = 0.85
	_dust.emitting = false
	_dust.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var pm := ParticleProcessMaterial.new()
	pm.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_BOX
	pm.emission_box_extents = Vector3(0.35, 0.08, 0.4)
	pm.direction = Vector3(0.0, 0.55, 1.0)
	pm.spread = 35.0
	pm.initial_velocity_min = 0.8
	pm.initial_velocity_max = 2.2
	pm.gravity = Vector3(0.0, -0.4, 0.0)
	pm.scale_min = 0.6
	pm.scale_max = 1.4
	var grad := Gradient.new()
	grad.set_color(0, Color(0.68, 0.54, 0.40, 0.42))
	grad.set_color(1, Color(0.62, 0.48, 0.36, 0.0))
	var gt := GradientTexture1D.new()
	gt.gradient = grad
	pm.color_ramp = gt
	_dust.process_material = pm
	var q := QuadMesh.new()
	q.size = Vector2(0.7, 0.7)
	var m := StandardMaterial3D.new()
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
	m.vertex_color_use_as_albedo = true
	m.albedo_texture = Vfx.smoke_tex()
	m.roughness = 1.0
	m.disable_receive_shadows = true
	q.material = m
	_dust.draw_pass_1 = q
	add_child(_dust)


func _play(anim: String, blend := 0.28, rate := 1.0) -> void:
	if _anim == null or not _anim.has_animation(anim):
		return
	if _gait != anim:
		_gait = anim
		_anim.play(anim, blend)
	_anim.speed_scale = rate


func _play_action(anim: String, duration: float, rate := 1.1) -> void:
	_action_t = duration
	_gait = ""
	_play(anim, 0.14, rate)


func whistle(to: Vector3) -> void:
	if rider:
		return
	# Too far to come at a run: appear cleanly out of sight on open ground behind Eli.
	if global_position.distance_to(to) > 110.0:
		var back := to + Vector3(sin(randf() * TAU), 0, cos(randf() * TAU)) * 32.0
		var gy := Frontier.height(back.x, back.z) if Frontier.enabled else to.y
		global_position = Vector3(back.x, gy + 0.15, back.z)
	_called = true
	_call_t = -0.6
	_call_at = Vector3.INF
	_call_to = to
	_neigh()


## Pushed at by a man on foot, he steps over and lets him by.
func give_way(dir: Vector3, delta: float) -> void:
	if rider != null or _held or absf(speed) > 0.5:
		return
	move_and_collide(Vector3(dir.x, 0, dir.z).normalized() * 1.1 * delta)
	_play("Skeleton|Walk", 0.25, 0.9)
	_idle_t = 0.0
	_action_t = 0.12


func can_mount(p: Vector3) -> bool:
	if rider != null or _held or absf(speed) > 1.2 or absf(p.y - global_position.y) > 1.5:
		return false
	var at := global_transform.affine_inverse() * p
	return absf(at.x) < 1.9 and absf(at.z) < 2.7


## True if he is looking at the neck or the head rather than the saddle.
func neck_in_view(eye: Vector3, ahead: Vector3) -> bool:
	var neck := tack("neck")
	if neck.distance_to(eye) > 1.75:
		return false
	return ahead.dot((neck - eye).normalized()) > maxf(0.80, ahead.dot((tack("seat") - eye).normalized()) + 0.02)


## A hand on his neck: he turns to see who it is and blows.
func patted(by: Vector3) -> void:
	# He leans into the hand first; only when it is gone does he bring his head round.
	gaze.look(by + Vector3(0, 1.35, 0), 1.5, 0.22)
	get_tree().create_timer(1.5, false).timeout.connect(func() -> void:
		if rider == null:
			gaze.look(by + Vector3(0, 1.35, 0), 2.4))
	_idle_t = 0.0
	get_tree().create_timer(0.55, false).timeout.connect(func() -> void:
		if rider == null:
			_voice.stream = SNORT_SFX
			_voice.pitch_scale = randf_range(0.88, 0.98)
			_voice.volume_db = -7.0
			_voice.play())
	_snort_t = 9.0


## Holds still while somebody climbs on or off.
func stand_for(p: Node3D) -> void:
	_held = p != null
	if p:         # an ear and an eye for whoever is at his side
		gaze.look(p.global_position + Vector3(0, 1.4, 0), 0.7, 0.30)
	_called = false
	target_speed = 0.0
	speed = 0.0
	turn_vel = 0.0

var _held := false


func mount(p: Node3D) -> void:
	_held = false
	rider = p
	_called = false
	turn_vel = 0.0
	last_turn_delta = 0.0
	_sway_mean = Vector3.INF


func dismount() -> Vector3:
	rider = null
	target_speed = 0.0
	turn_vel = 0.0
	last_turn_delta = 0.0
	rein_hand = Vector3.INF
	return global_position


## Where a man getting down on that side ends: open, level ground beside him, else the other side, else
## behind. Vector3.INF if he is wedged in so tight there is nowhere.
func step_off(side := -1.0) -> Vector3:
	var space := get_world_3d().direct_space_state
	var cap := CapsuleShape3D.new()
	cap.radius = 0.36
	cap.height = 1.70
	var room := PhysicsShapeQueryParameters3D.new()
	room.shape = cap
	room.collision_mask = 3
	room.exclude = [get_rid()]
	var from := global_position + Vector3(0, 1.45, 0)
	for off: Vector3 in [Vector3(side * 1.12, 0, 0.0), Vector3(side * 1.12, 0, 0.55), Vector3(-side * 1.12, 0, 0.0), Vector3(-side * 1.12, 0, 0.55), Vector3(side * 1.12, 0, -0.6), Vector3(-side * 1.12, 0, -0.6), Vector3(0, 0, 1.95)]:
		var spot := global_transform * off
		var y := global_position.y
		var down := PhysicsRayQueryParameters3D.create(Vector3(spot.x, y + 1.3, spot.z), Vector3(spot.x, y - 1.5, spot.z), 1)
		down.exclude = [get_rid()]
		var hit := space.intersect_ray(down)
		var land: float = Frontier.height(spot.x, spot.z) if Frontier.enabled else -INF
		if not hit.is_empty():
			if hit.normal.y < 0.6:
				continue
			land = maxf(land, hit.position.y)
		if absf(land - y) > 1.0:
			continue
		var across := PhysicsRayQueryParameters3D.create(from, Vector3(spot.x, maxf(land, y) + 1.2, spot.z), 3)
		across.exclude = [get_rid()]
		if not space.intersect_ray(across).is_empty():
			continue
		room.transform = Transform3D(Basis(), Vector3(spot.x, land + 1.0, spot.z))
		if not space.intersect_shape(room, 1).is_empty():
			continue
		return Vector3(spot.x, land + 0.02, spot.z)
	return Vector3.INF


func saddle_position() -> Vector3:
	return global_transform * SADDLE


func _neigh() -> void:
	_voice.stream = NEIGH_SFX
	_voice.pitch_scale = randf_range(0.95, 1.05)
	_voice.volume_db = -3.0
	_voice.play()


var _grounded := true

## Its body rides clear of the ground so it can step over stones and kerbs; this is what the hooves
## stand on: the land, or any deck or ledge up to knee height above it.
func _find_ground() -> void:
	var p := global_position
	var ground := Frontier.height(p.x, p.z) if Frontier.enabled else -INF
	var q := PhysicsRayQueryParameters3D.create(p + Vector3(0, 0.55, 0), p - Vector3(0, 0.6, 0), 1)
	q.exclude = [get_rid()]
	var hit := get_world_3d().direct_space_state.intersect_ray(q)
	if not hit.is_empty() and hit.normal.y > 0.6:
		ground = maxf(ground, hit.position.y)
	var gap := p.y - ground
	if velocity.y <= 0.0 and gap < (0.3 if _grounded else 0.02):
		# Eased up a step, held down over a dip.
		global_position.y = ground if gap >= -0.04 or gap < -0.7 else p.y + minf(-gap, 0.06)
		_grounded = true
	else:
		_grounded = false


func _physics_process(delta: float) -> void:
	fresh = maxf(0.0, fresh - delta)
	var prev_yaw := rotation.y
	var jump_down := false
	_braking = false
	if rider:
		var fwd := Input.is_action_pressed("move_forward")
		var back := Input.is_action_pressed("move_back")
		var steer := Input.get_axis("move_right", "move_left") # +1 = left (CCW), -1 = right (CW)
		var want_sprint := Input.is_action_pressed("sprint") if InputMap.has_action("sprint") else Input.is_key_pressed(KEY_SHIFT)
		if fwd:
			target_speed = GALLOP * HorseGear.stat("ear", 1.0) * (1.06 if fresh > 0.0 else 1.0) if want_sprint else TROT
		elif back:
			if speed > 5.0:
				_braking = true
				target_speed = 0.0
			else:
				target_speed = -2.0
		else:
			target_speed = 0.0
		var max_turn := lerpf(TURN_SLOW, TURN_FAST, clampf(absf(speed) / GALLOP, 0.0, 1.0))
		var target_turn := steer * max_turn
		turn_vel = move_toward(turn_vel, target_turn, 10.0 * delta)
		rotation.y += turn_vel * delta
		jump_down = Input.is_key_pressed(KEY_SPACE)
		if jump_down and not _prev_jump_down and _grounded:
			velocity.y = 7.6
			floor_snap_length = 0.0
			_play_action("Skeleton|Jump_Run" if absf(speed) > 4.0 else "Skeleton|Jump", 0.72, 1.15)
			_play_hoof(0.0, -2.0)
	elif _called and not _held:
		var to := _call_to - global_position
		to.y = 0.0
		if to.length() < 3.2:
			_called = false
			target_speed = 0.0
			turn_vel = 0.0
		else:
			target_speed = TROT * HorseGear.stat("call", 1.0) if to.length() > 11.0 else WALK
			var desired_yaw := atan2(-to.x, -to.z)
			var diff := wrapf(desired_yaw - rotation.y, -PI, PI)
			turn_vel = clampf(diff * 3.0, -TURN_SLOW, TURN_SLOW)
			rotation.y += turn_vel * delta
			# Something in the way: he waits where he is instead of running at it.
			_call_t += delta
			if _call_t > 1.0:
				if _call_at.distance_to(global_position) < 0.35:
					_called = false
					target_speed = 0.0
					speed = 0.0
				_call_t = 0.0
				_call_at = global_position
	else:
		target_speed = 0.0
		turn_vel = move_toward(turn_vel, 0.0, 8.0 * delta)
	_prev_jump_down = jump_down
	last_turn_delta = wrapf(rotation.y - prev_yaw, -PI, PI)

	var accel: float
	if _braking:
		accel = 16.0
	elif target_speed > speed:
		accel = 6.5 if target_speed <= TROT else 5.2
	else:
		accel = 5.5 if not Input.is_action_pressed("move_back") else 10.0
	speed = move_toward(speed, target_speed, accel * delta)
	if _braking and absf(speed) > 3.5 and _action_t <= 0.0:
		_play_action("Skeleton|Run_Stop", 0.45, 1.2)

	var fwd_dir := -global_basis.z
	velocity.x = fwd_dir.x * speed
	velocity.z = fwd_dir.z * speed
	var grounded_now := _grounded
	if grounded_now and velocity.y <= 0.0:
		velocity.y = -0.5
		floor_snap_length = 0.35
	else:
		velocity.y -= 20.0 * delta
	# Left standing he stands: nothing bumping into him shifts him off his feet.
	if rider != null or _called or absf(speed) > 0.02 or not grounded_now:
		var was := global_position
		move_and_slide()
		_find_ground()
		# Wedged in a gully against a rock: he gathers himself and clears it on his own.
		if rider != null and _grounded and absf(speed) > 4.0 and was.distance_to(global_position) < absf(speed) * delta * 0.15:
			_wedged += delta
			if _wedged > 0.7:
				_wedged = -0.6
				velocity.y = 8.4
				floor_snap_length = 0.0
				_play_action("Skeleton|Jump", 0.72, 1.15)
		else:
			_wedged = move_toward(_wedged, 0.0, delta)
	var on_floor_after := _grounded
	# Rough ground at a gallop lifts it for a tick or two; only a real drop is a landing.
	if on_floor_after and not _was_on_floor and _air_t > 0.28:
		_land_bump_v = 1.6
		if absf(speed) > 1.5:
			_play_action("Skeleton|Jump_Land", 0.32, 1.25)
		_play_hoof(0.9, -2.5)
	_air_t = 0.0 if on_floor_after else _air_t + delta
	_was_on_floor = on_floor_after
	_land_bump_v += -land_bump * 120.0 * delta - _land_bump_v * 14.0 * delta
	land_bump += _land_bump_v * delta

	# Keep it on the terrain even where the heightmap collider is coarse.
	if Frontier.enabled:
		var f_pt := global_position - global_basis.z * 1.15
		var b_pt := global_position + global_basis.z * 1.15
		var r_pt := global_position + global_basis.x * 0.55
		var l_pt := global_position - global_basis.x * 0.55
		var slope_pitch := clampf(atan2(Frontier.height(f_pt.x, f_pt.z) - Frontier.height(b_pt.x, b_pt.z), 2.3), -0.35, 0.35)
		var slope_roll := clampf(atan2(Frontier.height(l_pt.x, l_pt.z) - Frontier.height(r_pt.x, r_pt.z), 1.1), -0.25, 0.25)
		var bank := clampf(-turn_vel * 0.14 * clampf(absf(speed) / TROT, 0.0, 1.2), -0.22, 0.22)
		_pitch = lerpf(_pitch, slope_pitch, minf(1.0, delta * 9.0))
		_roll = lerpf(_roll, slope_roll + bank, minf(1.0, delta * 8.0))
	else:
		var bank := clampf(-turn_vel * 0.14 * clampf(absf(speed) / TROT, 0.0, 1.2), -0.22, 0.22)
		_pitch = lerpf(_pitch, 0.0, minf(1.0, delta * 9.0))
		_roll = lerpf(_roll, bank, minf(1.0, delta * 8.0))
	_model.rotation.x = -_pitch
	_lean = lerpf(_lean, lean, minf(1.0, delta * 7.0))
	_model.rotation.z = _roll - _lean

	# Gait-matched animations (with turning variants!).
	if _action_t > 0.0:
		_action_t -= delta
	else:
		var s := absf(speed)
		if s < 0.35:
			_idle_t += delta
			var m := fmod(_idle_t, 20.0)
			if m < 10.0:
				_play("Skeleton|1 Ilde", 0.45)
			elif m < 15.0:
				_play("Skeleton|2 Ilde", 0.45)
			else:
				_play("Skeleton|6 Eat", 0.5)
		elif s < TROT * 0.78:
			_idle_t = 0.0
			var wanim := "Skeleton|Walk_L" if turn_vel > 0.45 else ("Skeleton|Walk_R" if turn_vel < -0.45 else "Skeleton|Walk")
			_play(wanim, 0.28, clampf(s / 2.2, 0.7, 1.6))
		else:
			_idle_t = 0.0
			var ganim := "Skeleton|Gallop_L" if turn_vel > 0.45 else ("Skeleton|Gallop_R" if turn_vel < -0.45 else "Skeleton|Gallop")
			_play(ganim, 0.25, clampf(s / 10.5, 0.68, 1.42))

	var s_now := absf(speed)
	if _dust:
		_dust.emitting = on_floor_after and (s_now > 5.0 or _braking)
	_hoof_falls(on_floor_after and s_now > 0.35, s_now)
	_snort_t -= delta
	if _snort_t <= 0.0:
		_snort_t = randf_range(10.0, 18.0)
		if s_now < TROT:
			_voice.stream = SNORT_SFX
			_voice.volume_db = -6.0
			_voice.play()


## When each hoof comes down in each gait, as a share of the animation, measured from the toe bones:
## fore left, fore right, hind left, hind right. The sound plays on exactly those moments.
const FALLS := {
	"Skeleton|Walk": [0.14, 0.655, 0.0, 0.495],
	"Skeleton|Walk_L": [0.10, 0.625, 0.985, 0.46],
	"Skeleton|Walk_R": [0.11, 0.61, 0.985, 0.46],
	"Skeleton|Gallop": [0.645, 0.895, 0.44, 0.585],
	"Skeleton|Gallop_L": [0.645, 0.90, 0.44, 0.585],
	"Skeleton|Gallop_R": [0.66, 0.885, 0.44, 0.585],
}
var _fall_phase := 0.0
var _fall_anim := ""

func _hoof_falls(walking: bool, s_now: float) -> void:
	var a := _anim.current_animation
	if not FALLS.has(a):
		_fall_anim = ""
		return
	var now := fposmod(_anim.current_animation_position / _anim.current_animation_length, 1.0)
	if a != _fall_anim:
		_fall_anim = a
		_fall_phase = now
		return
	var step := fposmod(now - _fall_phase, 1.0)
	if walking and step < 0.5:
		for i in 4:
			if fposmod(FALLS[a][i] - _fall_phase, 1.0) < step:
				# The forelegs carry more of him and land heavier.
				var run := s_now > TROT
				if has_meta("falls"): set_meta("falls", get_meta("falls") + 1)
				_play_hoof((1.0 if i < 2 else 1.08) * randf_range(0.96, 1.04), (-5.0 if run else -10.0) + (0.0 if i < 2 else -2.0))
	_fall_phase = now


func _play_hoof(pitch: float, vol_db: float) -> void:
	_steps.pitch_scale = pitch if pitch > 0.0 else randf_range(0.92, 1.08)
	_steps.volume_db = vol_db
	_steps.play()
