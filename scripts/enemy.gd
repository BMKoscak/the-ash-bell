extends CharacterBody3D

signal died
## A boss losing a third of his strength shakes something loose for Eli.
signal bled(at: Vector3)
signal summon_requested(count: int)
## The Conductor hauled on the brake cord: the whole train checks under everyone's feet.
signal cord_pulled

const GRAVITY := 22.0
## Tuned for few bullets: a body shot does 34, a head shot three times that on the dead.
const MAX_HP := {"husk": 68, "choir": 68, "marshal": 540, "foreman": 660, "undertaker": 700, "deacon": 680, "cantor": 760, "precentor": 840, "conductor": 860, "smelter": 900, "mayor": 900, "bellwright": 1100}
const DAMAGE := {"husk": 16, "choir": 20, "marshal": 28, "foreman": 32, "undertaker": 32, "deacon": 30, "cantor": 28, "precentor": 30, "conductor": 25, "smelter": 34, "mayor": 27, "bellwright": 28}
## What each kind can do from a distance, and the pause between tries.
const SPECIALS := {"marshal": ["aim", "aim", "sidestep"], "foreman": ["slam", "charge"], "undertaker": ["throw", "charge"],
	"deacon": ["slam", "throw"], "cantor": ["sidestep"], "precentor": ["throw", "charge", "slam"],
	"conductor": ["throw", "cord", "charge", "throw"], "smelter": ["slam", "throw", "charge", "slam"], "mayor": ["sidestep", "throw", "charge"],
	"bellwright": ["throw", "sidestep", "slam", "throw"]}
const BOSS_POISE := 105.0
const COCK_SFX = preload("res://audio/sfx/colt_hammer_cock.wav")
const SHOT_SFX = preload("res://audio/sfx/enemy_shot.ogg")
const SLAM_SFX = preload("res://audio/sfx/ground_slam.ogg")
const BOSS_WINDUP_SFX = preload("res://audio/sfx/boss_windup.wav")
const BOSS_IMPACT_SFX = preload("res://audio/sfx/boss_impact.wav")
const HUSK_GROANS := [preload("res://audio/sfx/husk_groan_0.wav"), preload("res://audio/sfx/husk_groan_1.wav")]
const HUSK_ATTACK_SFX = preload("res://audio/sfx/husk_attack.wav")
const HUSK_HIT_SFX = preload("res://audio/sfx/husk_hit.wav")
const HUSK_DEATH_SFX = preload("res://audio/sfx/husk_death.wav")
const FOREMAN_ROAR_SFX = preload("res://audio/sfx/foreman_roar.wav")
const HUSK_STEPS := [preload("res://audio/sfx/husk_step_0.wav"), preload("res://audio/sfx/husk_step_1.wav"), preload("res://audio/sfx/husk_step_2.wav"), preload("res://audio/sfx/husk_step_3.wav")]
## Hollow Choir voices: whispered hymn fragments while they come, a cry when they fall.
static var CHOIR_CHANT: Array = []
static var CHOIR_DEATH: Array = []
static func _load_choir_voices() -> void:
	if not CHOIR_CHANT.is_empty() or not CHOIR_DEATH.is_empty():
		return
	for i in 6:
		var c := "res://audio/vo/choir_chant_%d.ogg" % i
		if ResourceLoader.exists(c):
			CHOIR_CHANT.append(load(c))
		var d := "res://audio/vo/choir_death_%d.ogg" % i
		if ResourceLoader.exists(d):
			CHOIR_DEATH.append(load(d))
const BOOT_STEPS := [preload("res://audio/sfx/step_dust_0.wav"), preload("res://audio/sfx/step_dust_1.wav"), preload("res://audio/sfx/step_dust_2.wav"), preload("res://audio/sfx/step_dust_3.wav"), preload("res://audio/sfx/step_dust_4.wav"), preload("res://audio/sfx/step_dust_5.wav")]
var voice_audio: AudioStreamPlayer3D
var step_audio: AudioStreamPlayer3D
var _groan_timer := 0.0
var _taunt_timer := 9.0
## Spoken lines per boss: taunts mid-fight, one line as they fall.
const TAUNTS := {"marshal": ["res://audio/vo/marshal_taunt_0.ogg", "res://audio/vo/marshal_taunt_1.ogg"], "foreman": ["res://audio/vo/foreman_taunt_0.ogg"],
	"undertaker": ["res://audio/vo/undertaker_taunt_0.ogg", "res://audio/vo/undertaker_taunt_1.ogg"],
	"deacon": ["res://audio/vo/deacon_taunt_0.ogg", "res://audio/vo/deacon_taunt_1.ogg"],
	"cantor": ["res://audio/vo/cantor_taunt_0.ogg", "res://audio/vo/cantor_taunt_1.ogg"],
	"precentor": ["res://audio/vo/precentor_taunt_0.ogg", "res://audio/vo/precentor_taunt_1.ogg"],
	"conductor": ["res://audio/vo/vail_taunt_0.ogg", "res://audio/vo/vail_taunt_1.ogg", "res://audio/vo/vail_taunt_2.ogg", "res://audio/vo/vail_taunt_3.ogg"],
	"smelter": ["res://audio/vo/smelter_taunt_0.ogg", "res://audio/vo/smelter_taunt_1.ogg", "res://audio/vo/smelter_taunt_2.ogg"],
	"mayor": ["res://audio/vo/may_taunt_0.ogg", "res://audio/vo/may_taunt_1.ogg", "res://audio/vo/may_taunt_2.ogg"],
	"bellwright": ["res://audio/vo/bw_taunt_0.ogg", "res://audio/vo/bw_taunt_1.ogg", "res://audio/vo/bw_taunt_2.ogg"]}
const DEATH_LINES := {"smelter": "res://audio/vo/smelter_death.ogg", "mayor": "res://audio/vo/may_death.ogg", "bellwright": "res://audio/vo/bw_death.ogg", "conductor": "res://audio/vo/vail_death.ogg", "precentor": "res://audio/vo/precentor_death.ogg", "cantor": "res://audio/vo/cantor_death.ogg", "deacon": "res://audio/vo/deacon_death.ogg", "marshal": "res://audio/vo/marshal_death.ogg", "foreman": "res://audio/vo/foreman_death.ogg", "undertaker": "res://audio/vo/undertaker_death.ogg"}
## Health fractions at which the Undertaker calls the dead up out of Boot Hill.
var _summons_left := [0.66, 0.33]
var _step_dist := 0.0
var player: CharacterBody3D
var health := 120
var max_health := 120
## Husks: "" shambler, "runner", "gunhand". Choir: "" knife, "thrower".
var variant := ""
## A husk with a name still carries himself like the man he was: upright, less of him burned.
var named := false
var _poise := 0.0
## Share of a bullet that gets through. The Smelter wears a crust until somebody puts water on it.
var armor := 1.0
var body: AshBody         # how he takes a round, how he falls, what is left
var fury: BossFury        # bosses only: what he turns into as he is worn down
var _slow := 1.0
var _special_cd := 3.5
var _specials: Array = []
var _locked := Vector3.ZERO
var _shots_left := 0
var _aim_line: MeshInstance3D
var _path := PackedVector3Array()
var _path_t := 0.0
var _stuck_t := 0.0
var _stuck_from := Vector3.ZERO
var _detour := 0.0
var _detour_side := 1.0
var _head_bone := -2
var _head_sk: Skeleton3D
var archetype := "marshal"
var approach_speed := 2.15
var attack_damage := 22
var windup_duration := 0.82
var state := "approach"
var timer := 0.0
var dead := false
var active := false
var pivot: Node3D
var character_model: Node3D
var boss_audio: AudioStreamPlayer3D
var boss_glow: OmniLight3D
var base_boss_glow_energy := 0.0
var warning_ring: MeshInstance3D
var warning_material: StandardMaterial3D
var character_meshes: Array[MeshInstance3D] = []
static var hurt_overlay: ShaderMaterial
var _hurt_flash_id := 0
var cinder_overlay: ShaderMaterial
var anim: AnimationPlayer
var anim_names := {}
var _anim_now := ""
var scripted := false  # a cutscene is steering the animation
const ACTORS := "res://assets/models/actors/"
## Railway passengers and the dead of the open country share the husks' three bodies.
const DROVER := ACTORS + "husk_drover.glb"
const OUTLAW := ACTORS + "husk_outlaw.glb"
const MINER := ACTORS + "foreman.glb"   # the Foreman's dead crew, in their own height and without his lamp
var husk_model := DROVER
## Husks whose walk bows the head (hiding the eyes under a hat brim) get it lifted, in degrees.
const HEAD_LIFT := {DROVER: 38.0, OUTLAW: 38.0, MINER: 24.0}

func _add_head_lift(m: Node3D, deg: float) -> void:
	var sk := ActorRig.skeleton_of(m)
	if sk == null:
		return
	var lift := HeadLift.new()
	lift.name = "Head lift"
	lift.angle_deg = deg
	lift.face_node = m
	lift.neck = ActorRig.find_bone(sk, "CC_Base_NeckTwist01")
	lift.head = ActorRig.find_bone(sk, "CC_Base_Head")
	sk.add_child(lift)
	_head_lift_node = lift


## Eyes from the head bone (up, forward, half the gap between them) in metres, per model: rigs put the bone differently.
const EYE_OFFSETS := {"creepy_villager.glb": Vector3(0.09, 0.112, 0.031), DROVER: Vector3(0.075, 0.127, 0.036),
	OUTLAW: Vector3(0.051, 0.089, 0.029), ACTORS + "undertaker.glb": Vector3(0.115, 0.127, 0.037), ACTORS + "foreman.glb": Vector3(0.116, 0.163, 0.046)}
var _eyes: Node3D
var _eye_head := -1
var _eye_sk: Skeleton3D
var _lamp_att: Node3D
var _lamp: Node3D
var _gun_att: Node3D
var _gun_prop: Node3D
static var _burn_noise_tex: NoiseTexture2D
static var _cinder_noise_tex: NoiseTexture2D
static var _ember_dot_tex: GradientTexture2D
static var _smoke_puff_tex: GradientTexture2D
static var _ember_quad_cache := {}
static var _smoke_quad_cache: QuadMesh
static var _ember_pm_cache := {}
static var _smoke_pm_cache: ParticleProcessMaterial
var _boss_audio_pool: Array[AudioStreamPlayer3D] = []
var _boss_audio_idx := 0
var _loop_modes_set := false
var _head_lift_node: Node = null
static var _weathered_mat_cache := {}     # shared, so every drover draws with the same few materials

var _rng := RandomNumberGenerator.new()

func _ready() -> void:
	add_to_group("enemy")
	_rng.randomize()
	if archetype == "choir":
		_load_choir_voices()
	if archetype == "husk":
		health = 55
		approach_speed = _rng.randf_range(1.15, 1.7)
		attack_damage = 9
		windup_duration = 0.95
	if archetype == "foreman":
		health = 180
		approach_speed = 1.8
		attack_damage = 24
		windup_duration = 0.96
	if archetype == "undertaker":
		health = 240
		approach_speed = 2.0
		attack_damage = 26
		windup_duration = 1.05
	if archetype == "choir":
		# The Hollow Choir: living people. Quicker than the dead, quicker to the knife, and they fall
		# like men do, without ash.
		health = 68
		approach_speed = _rng.randf_range(2.35, 2.8)
		attack_damage = 12
		windup_duration = 0.72
	if archetype == "deacon":
		health = 260
		approach_speed = 2.1
		attack_damage = 24
		windup_duration = 0.92
		_summons_left = [0.6, 0.3]
	if archetype == "cantor":
		# The Cantor: conducts the dead with a bell-metal tuning fork. Summons on each phase.
		health = 300
		approach_speed = 2.0
		attack_damage = 22
		windup_duration = 0.9
		_summons_left = [0.7, 0.45, 0.2]
	if archetype == "precentor":
		# The Precentor: the Choir's song-leader in Red Hollow, in black and brass. He leads the
		# last wave of the siege and sends his torch-bearers for the priest.
		health = 320
		approach_speed = 2.25
		attack_damage = 24
		windup_duration = 0.86
		_summons_left = [0.66, 0.33]
	if archetype == "conductor":
		# Ambrose Vail of Number Nine: never hurries, never falls over, and knows every lurch of the train.
		approach_speed = 2.15
		windup_duration = 0.84
		_summons_left = [0.66, 0.33]
	if archetype == "smelter":
		# Tolland's best moulder, dead since August: slow, enormous, and full of the last pour.
		approach_speed = 1.75
		windup_duration = 1.0
	if archetype == "mayor":
		approach_speed = 2.45
		windup_duration = 0.8
	if archetype == "bellwright":
		approach_speed = 2.0
		windup_duration = 0.85
	health = MAX_HP.get(archetype, health)
	attack_damage = DAMAGE.get(archetype, attack_damage)
	_specials = SPECIALS.get(archetype, []).duplicate()
	match variant:
		"runner":
			health = 40
			approach_speed = _rng.randf_range(3.9, 4.5)
			windup_duration = 0.6
		"gunhand":
			_specials = ["aim"]
			approach_speed = 1.3
		"thrower":
			_specials = ["throw"]
	windup_duration *= Settings.by_difficulty(Settings.WINDUP)
	max_health = health
	_special_cd = _rng.randf_range(2.0, 4.5)
	_path_t = _rng.randf_range(0.0, 0.5)
	var capsule := CapsuleShape3D.new()
	capsule.radius = 0.44
	capsule.height = 1.86
	var collision := CollisionShape3D.new()
	collision.shape = capsule
	collision.position.y = 0.93
	add_child(collision)
	for _p_i in 3:
		var ba := AudioStreamPlayer3D.new()
		ba.name = "Boss combat sound %d" % _p_i
		ba.volume_db = -4.0
		ba.bus = "SFX"
		ba.unit_size = 8.0
		ba.max_distance = 42.0
		add_child(ba)
		_boss_audio_pool.append(ba)
	boss_audio = _boss_audio_pool[0]
	voice_audio = _make_emitter("Voice", -1.5, 9.0, 48.0, "Voice")
	step_audio = _make_emitter("Footsteps", -9.0, 4.0, 22.0, "SFX")
	_groan_timer = _rng.randf_range(1.0, 6.0)
	pivot = Node3D.new()
	pivot.position.y = 0.93
	add_child(pivot)
	_build_marshal()
	_create_attack_telegraph()
	fury = BossFury.attach(self)
	body = AshBody.attach(self)

func setup(target: CharacterBody3D) -> void:
	player = target

func set_active(value: bool) -> void:
	active = value

func _physics_process(delta: float) -> void:
	if not active or dead or _climbing or not is_instance_valid(player) or player.health <= 0:
		return
	if body and body.holds(delta):
		return
	var flat_to_player := player.global_position - global_position
	flat_to_player.y = 0.0
	var distance := flat_to_player.length()
	var steering_free := state in ["charge", "sidestep"] or (state == "aim" and timer < 0.28)
	if distance > 0.05 and not steering_free:
		look_at(global_position + flat_to_player, Vector3.UP)
	_special_cd = maxf(0.0, _special_cd - delta)

	timer = maxf(0.0, timer - delta)
	if state == "summon" or state == "evolve":
		velocity.x = 0.0
		velocity.z = 0.0
		if timer <= 0.0:
			state = "approach"
	elif state == "stunned":
		velocity.x = move_toward(velocity.x, 0.0, 18.0 * delta)
		velocity.z = move_toward(velocity.z, 0.0, 18.0 * delta)
		pivot.rotation.z = sin(Time.get_ticks_msec() * 0.018) * 0.12
		if timer <= 0.0:
			state = "approach"
	elif state == "windup":
		velocity.x = 0.0
		velocity.z = 0.0
		pivot.rotation.x = 0.0 if anim_names.has("attack") and anim_names["attack"].begins_with("ual_") else -0.16 - 0.12 * sin(Time.get_ticks_msec() * 0.035)
		if timer <= 0.0:
			pivot.rotation.x = 0.0
			if player.has_method("is_parrying") and player.is_parrying() and distance < 3.3:
				_countered()
			else:
				_play_boss_sound(BOSS_IMPACT_SFX, 0.95, 1.05)
				if distance < 2.75 and _can_see(player.global_position + Vector3(0, 1.3, 0)):
					player.take_damage(attack_damage)
				state = "recover"
				# There is no room to circle on a flat car, so he takes longer to draw back.
				timer = 1.25 if archetype == "conductor" else 0.85
	elif state == "recover":
		velocity.x = 0.0
		velocity.z = 0.0
		if timer <= 0.0:
			state = "approach"
	elif state in ["aim", "throw", "slam", "charge", "sidestep", "cord"] or state in BossFury.MOVES:
		_run_special(delta, distance)
	else:
		pivot.rotation.x = 0.0
		if _special_cd <= 0.0 and _begin_special(distance):
			velocity.x = 0.0
			velocity.z = 0.0
		elif distance > 2.25 or not _can_see(player.global_position + Vector3(0, 1.3, 0)):   # no clawing through walls
			var direction := _steer(flat_to_player, delta)
			velocity.x = direction.x * approach_speed * _slow
			velocity.z = direction.z * approach_speed * _slow
		else:
			velocity.x = 0.0
			velocity.z = 0.0
			state = "windup"
			timer = windup_duration
			pivot.rotation.x = 0.0
			_play_anim("attack", _attack_speed(), true)
			_say(_attack_voice())

	if is_on_floor():
		velocity.y = 0.0
	else:
		velocity.y -= GRAVITY * delta
	move_and_slide()
	_sound_tick(delta, Vector2(velocity.x, velocity.z).length())
	_update_attack_telegraph()
	_update_anim()

# ------------------------------------------------------------------ finding a way

## Direction to walk: along the baked floor where there is one, straight at him otherwise. If the
## body has not moved for a second it slides sideways, so nothing can pin it for good.
func _steer(flat: Vector3, delta: float) -> Vector3:
	var dir := flat.normalized()
	if flat.length() > 2.6:
		_path_t -= delta
		if _path_t <= 0.0:
			_path_t = 0.45
			_path = Nav.path(get_world_3d(), global_position, player.global_position)
			# No way round leads to him: make straight for him and go over what is in between.
			if not _path.is_empty():
				var end := _path[-1] - player.global_position
				if Vector2(end.x, end.z).length() > 2.0:
					_path = PackedVector3Array()
		while _path.size() > 1 and Vector2(_path[0].x - global_position.x, _path[0].z - global_position.z).length() < 0.6:
			_path.remove_at(0)
		if _path.size() > 0:
			var step := _path[0] - global_position
			step.y = 0.0
			if step.length() > 0.2:
				dir = step.normalized()
	_stuck_t += delta
	if _stuck_t >= 1.0:
		if global_position.distance_to(_stuck_from) < 0.25 * approach_speed * _slow:
			if _path.is_empty() and _climb_over(flat.normalized()):
				_stuck_t = 0.0
				return Vector3.ZERO
			_detour = 0.8
			_detour_side = -_detour_side
		_stuck_t = 0.0
		_stuck_from = global_position
	if _detour > 0.0:
		_detour -= delta
		dir = (dir * 0.35 + dir.cross(Vector3.UP) * _detour_side).normalized()
	return dir


## A wall no higher than his chest will not keep him: he hauls himself over and drops down the far side.
func _climb_over(dir: Vector3) -> bool:
	if _climbing or not archetype in ["husk", "choir"]:
		return false
	var space := get_world_3d().direct_space_state
	var skip: Array[RID] = [get_rid(), player.get_rid()]
	for e in get_tree().get_nodes_in_group("enemy"):
		if e is CollisionObject3D:
			skip.append(e.get_rid())
	var feet := global_position
	var low := PhysicsRayQueryParameters3D.create(feet + Vector3(0, 0.5, 0), feet + Vector3(0, 0.5, 0) + dir * 1.3, 1, skip)
	if space.intersect_ray(low).is_empty():
		return false
	var high := PhysicsRayQueryParameters3D.create(feet + Vector3(0, 1.75, 0), feet + Vector3(0, 1.75, 0) + dir * 2.4, 1, skip)
	if not space.intersect_ray(high).is_empty():
		return false
	var over := feet + dir * 2.2
	var down := space.intersect_ray(PhysicsRayQueryParameters3D.create(over + Vector3(0, 1.75, 0), over - Vector3(0, 1.6, 0), 1, skip))
	if down.is_empty() or down.normal.y < 0.6 or absf(down.position.y - feet.y) > 1.5:
		return false
	_climbing = true
	var land: Vector3 = down.position + Vector3(0, 0.03, 0)
	var crest := (feet + land) * 0.5
	crest.y = maxf(feet.y, land.y) + 1.15
	if anim_names.has("rise"):
		_play_anim("rise", 1.5, true)
	var tw := create_tween()
	tw.tween_property(self, "global_position", crest, 0.75).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
	tw.tween_property(self, "global_position", land, 0.45).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	tw.tween_callback(func() -> void:
		_climbing = false
		_anim_now = "")
	died.connect(func() -> void:
		if tw.is_valid():
			tw.kill()
			global_position.y = maxf(land.y, feet.y), CONNECT_ONE_SHOT)
	return true

var _climbing := false


# ------------------------------------------------------------------ fighting from a distance

func _can_see(at: Vector3) -> bool:
	var q := PhysicsRayQueryParameters3D.create(global_position + Vector3(0, 1.45, 0), at, 1)
	var skip: Array[RID] = [get_rid(), player.get_rid()]
	for e in get_tree().get_nodes_in_group("enemy"):
		if e is CollisionObject3D:
			skip.append(e.get_rid())
	q.exclude = skip
	return AutoCollide.line_of_fire(get_world_3d().direct_space_state, q).is_empty()


func _begin_special(distance: float) -> bool:
	if _specials.is_empty() or not ("dash_timer" in player):
		return false
	var pick: String = _specials[_rng.randi() % _specials.size()]
	# Half of what a changed boss does from a distance is something he could not do before.
	if fury and fury.phase > 1 and _rng.randf() < 0.55:
		var fresh := fury.moves().filter(func(mv: String) -> bool: return distance >= BossFury.REACH[mv][0] and distance <= BossFury.REACH[mv][1])
		if not fresh.is_empty():
			pick = fresh[_rng.randi() % fresh.size()]
	var reach: Array = BossFury.REACH[pick] if pick in BossFury.MOVES else {"aim": [5.0, 34.0], "throw": [6.0, 22.0], "slam": [0.0, 8.0], "charge": [6.0, 16.0], "sidestep": [3.0, 30.0], "cord": [3.0, 40.0]}[pick]
	if distance < reach[0] or distance > reach[1] or (not pick in ["sidestep", "cord"] and not _can_see(player.global_position + Vector3(0, 1.3, 0))):
		_special_cd = 0.5
		return false
	state = pick
	if pick in BossFury.MOVES:
		timer = fury.begin(pick)
		_play_anim("summon" if anim_names.has("summon") else "attack", 1.0, true)
		if pick != "blink":
			_play_boss_sound(BOSS_WINDUP_SFX, 0.8, 0.95)
		return true
	var hurt := float(health) / float(max_health) < 0.5
	match pick:
		"aim":
			_shots_left = 3 if archetype == "marshal" and hurt else 1
			timer = 1.15 if archetype == "marshal" else 1.7
			_play_anim("aim" if anim_names.has("aim") else "idle", 1.0, true)
			_play_boss_sound(COCK_SFX, 0.95, 1.05)
		"throw":
			timer = 0.95
			_play_anim("attack", 0.9, true)
			_play_boss_sound(BOSS_WINDUP_SFX, 1.1, 1.2)
		"slam":
			timer = 1.0
			_play_anim("attack", 0.8, true)
			_say(_attack_voice())
		"cord":
			timer = 1.0
			_play_anim("summon", 1.1, true)
			_play_boss_sound(BOSS_WINDUP_SFX, 0.8, 0.88)
		"charge":
			timer = 2.0
			_locked = player.global_position
			_say(_attack_voice())
		"sidestep":
			timer = 0.55
			var side := global_basis.x * (1.0 if _rng.randf() < 0.5 else -1.0)
			_locked = side
	return true


func _end_special(pause_min: float, pause_max: float, rest := 0.5) -> void:
	state = "recover"
	timer = rest
	_special_cd = _rng.randf_range(pause_min, pause_max) * ([1.0, 1.0, 0.74, 0.52][fury.phase] if fury else 1.0)
	if _aim_line:
		_aim_line.visible = false


func _run_special(delta: float, distance: float) -> void:
	var boss := archetype != "husk" and archetype != "choir"
	if state == "charge":
		# Half a second of warning, then a straight run at where he stood.
		if timer > 1.5:
			velocity.x = 0.0
			velocity.z = 0.0
			_locked = player.global_position
			look_at(Vector3(_locked.x, global_position.y, _locked.z), Vector3.UP)
			return
		var dir := -global_basis.z
		velocity.x = dir.x * 9.0
		velocity.z = dir.z * 9.0
		# On a flatcar three strides wide there is no room to be missed by much.
		if distance < (1.4 if archetype == "conductor" else 1.9):
			if player.has_method("is_parrying") and player.is_parrying():
				_countered()
				return
			player.take_damage(attack_damage)
			_play_boss_sound(BOSS_IMPACT_SFX, 0.9, 1.0)
			_end_special(4.0, 7.0, 1.0)
		elif timer <= 0.0 or get_slide_collision_count() > 1:
			_end_special(4.0, 7.0, 1.3)
		return
	if state == "sidestep":
		velocity.x = _locked.x * 7.5
		velocity.z = _locked.z * 7.5
		if timer <= 0.0:
			_end_special(1.5, 3.0, 0.1)
		return
	velocity.x = 0.0
	velocity.z = 0.0
	if state in BossFury.MOVES:
		if timer <= 0.0:
			_end_special(2.0 if state == "blink" else 3.5, 3.0 if state == "blink" else 6.0, 0.15 if state == "blink" else 0.6)
		return
	if state == "aim":
		# The line tracks him until the last quarter second, then holds: move and it misses.
		if timer > 0.28:
			_locked = player.global_position + Vector3(0, 1.25, 0)
		_draw_aim(1.0 - timer / 1.7)
		if timer <= 0.0:
			_shoot()
			_shots_left -= 1
			if _shots_left > 0:
				timer = 0.55
			else:
				_end_special(3.0, 5.5)
	elif timer <= 0.0:
		var tint := boss_glow.light_color if boss_glow else Color(1.0, 0.45, 0.15)
		if state == "cord":
			cord_pulled.emit()
			_end_special(3.0, 5.0, 0.25)
		elif state == "throw":
			EnemyShot.lob(get_tree().current_scene, global_position + Vector3(0, 1.7, 0) - global_basis.z * 0.5, player.global_position + player.velocity * 0.35, player, 18 if boss else 13)
			_end_special(4.0, 7.0)
		else:
			EnemyShot.shock(get_tree().current_scene, global_position, player, attack_damage - 6, tint)
			_play_boss_sound(SLAM_SFX, 0.94, 1.04)
			_end_special(4.0, 6.5, 0.9)


func _muzzle() -> Vector3:
	if _gun_prop and is_instance_valid(_gun_prop):
		return _gun_prop.global_position - _gun_prop.global_basis.z * 0.22 + Vector3(0, 0.06, 0)
	return global_position + Vector3(0, 1.42, 0) - global_basis.z * 0.75 + global_basis.x * 0.12


func _draw_aim(charge: float) -> void:
	if _aim_line == null:
		_aim_line = MeshInstance3D.new()
		_aim_line.name = "Aim glint"
		_aim_line.top_level = true
		_aim_line.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		var bm := BoxMesh.new()
		bm.size = Vector3(0.012, 0.012, 1.0)
		_aim_line.mesh = bm
		var mat := StandardMaterial3D.new()
		mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		mat.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
		mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		_aim_line.material_override = mat
		add_child(_aim_line)
	var a := _muzzle()
	var d := _locked - a
	if d.length() < 0.5:
		return
	_aim_line.visible = true
	_aim_line.global_transform = Transform3D(Basis.looking_at(d.normalized(), Vector3.UP).scaled_local(Vector3(1, 1, d.length())), a + d * 0.5)
	(_aim_line.material_override as StandardMaterial3D).albedo_color = Color(1.0, 0.28, 0.08, 0.12 + 0.5 * clampf(charge, 0.0, 1.0))


func _shoot() -> void:
	var a := _muzzle()
	var dir := (_locked - a).normalized()
	_play_boss_sound(SHOT_SFX, 0.95, 1.05)
	Vfx.impact(get_tree().current_scene, a, dir, "metal")
	var q := PhysicsRayQueryParameters3D.create(a, a + dir * 60.0, 1)
	var skip: Array[RID] = [player.get_rid()]
	for e in get_tree().get_nodes_in_group("enemy"):
		if e is CollisionObject3D:
			skip.append(e.get_rid())
	q.exclude = skip
	var wall := get_world_3d().direct_space_state.intersect_ray(q)
	var end: Vector3 = a + dir * 40.0 if wall.is_empty() else wall.position
	if player.has_method("_spawn_tracer"):
		player._spawn_tracer(a, end)
	# Hit if his body is still within a forearm of the line, with nothing solid in between.
	var chest := player.global_position + Vector3(0, 1.1, 0)
	var along := (chest - a).dot(dir)
	var off := chest - (a + dir * along)
	if along > 0.0 and along < a.distance_to(end) + 0.4 and Vector2(off.x, off.z).length() < 0.42 and absf(off.y) < 0.95:
		player.take_damage(24 if archetype == "marshal" else 14)
	elif not wall.is_empty():
		Vfx.impact(get_tree().current_scene, wall.position, wall.normal, Vfx.surface_of(wall.collider))


# ------------------------------------------------------------------ being shot

## Where a bullet landed: "head", "leg" or "body". The head is tested against its bone, so it
## follows the animation.
func hit_zone(from: Vector3, dir: Vector3, point: Vector3) -> String:
	if _head_bone == -2:
		_head_bone = -1
		_head_sk = ActorRig.skeleton_of(character_model) if character_model else null
		if _head_sk:
			for i in _head_sk.get_bone_count():
				var n := _head_sk.get_bone_name(i).to_lower()
				if n.contains("head") and not n.contains("end") and not n.contains("top"):
					_head_bone = i
					break
	if _head_bone >= 0:
		var h := (_head_sk.global_transform * _head_sk.get_bone_global_pose(_head_bone)).origin + Vector3(0, 0.09, 0)
		if (h - from).cross(dir).length() < 0.19:
			return "head"
	elif point.y - global_position.y > 1.52:
		return "head"
	return "leg" if point.y - global_position.y < 0.72 else "body"


func take_shot(amount: int, from: Vector3, dir: Vector3, point: Vector3, kind := "belt") -> String:
	var zone := hit_zone(from, dir, point)
	if dead or (fury and fury.changing()):
		return zone
	if body:
		var met := body.aim(from, dir, zone == "head")
		if not met.is_empty():
			zone = "head" if met.zone == "head" else ("leg" if String(met.zone).begins_with("leg") else "body")
	var boss := archetype != "husk" and archetype != "choir"
	var dealt := float(amount)
	if zone == "head":
		dealt *= 1.75 if boss else 3.0
	elif zone == "leg":
		dealt *= 0.6
		if not boss:
			_slow = 0.5
	if body:
		body.shot(dealt * armor, kind)
	_shot_now = true
	take_damage(int(dealt), zone)
	_shot_now = false
	if body and not dead:
		body.tell()
	return zone

var _shot_now := false     # the harm being counted has a place on him already


## Hurt by something without a line to it: a blast, a cone of salt, the barrel across the jaw, fire.
## `from` is where it came from.
func take_blow(amount: int, from: Vector3, kind: String) -> void:
	if dead or (fury and fury.changing()):
		return
	if body:
		var to := global_position + Vector3(0, 1.45 if kind == "whip" else 1.15, 0)
		body.aim(from, (to - from).normalized() if from.distance_to(to) > 0.1 else -global_basis.z, kind == "whip")
		body.shot(float(amount), kind)
	_shot_now = true
	take_damage(amount, "body")
	_shot_now = false


## Plays the attack so its blow lands as the wind-up ends.
func _attack_speed() -> float:
	if anim == null or not anim_names.has("attack") or not anim.has_animation(anim_names["attack"]):
		return 1.0
	var hit_frac := 0.55 if archetype == "husk" else 0.5
	return clampf(anim.get_animation(anim_names["attack"]).length * hit_frac / maxf(windup_duration, 0.1), 0.6, 2.2)


## Lies the husk down, then plays it climbing to its feet.
func rise_up() -> float:
	if not anim_names.has("rise"):
		return 0.0
	scripted = true
	_play_anim("rise", 1.0, true)
	var len := anim.get_animation(anim_names["rise"]).length
	get_tree().create_timer(len, false).timeout.connect(func() -> void:
		scripted = false
		_anim_now = "")
	return len


func _countered() -> void:
	state = "stunned"
	timer = 1.9
	pivot.rotation.x = 0.0
	pivot.rotation.z = 0.24
	var before := health
	health -= 42
	_play_boss_sound(BOSS_IMPACT_SFX, 0.88, 0.96)
	if player.has_method("play_parry_success"):
		player.play_parry_success()
	if _worn_down(before):
		return
	_flash_hurt()
	if health <= 0:
		_die()

## Held where he stands for a while, whatever he was doing: water on hot metal, a bell in the skull.
func stun(seconds: float) -> void:
	if dead or (fury and fury.changing()):
		return
	_end_special(3.0, 5.0)
	state = "stunned"
	timer = seconds
	pivot.rotation = Vector3(0.0, 0.0, 0.10)


func take_damage(amount: int, zone := "body") -> void:
	if dead or (fury and fury.changing()):
		return
	if body and not _shot_now:
		body.met = {}
		body._round = "fire"
	var before := health
	if armor != 1.0:
		amount = maxi(1, int(amount * armor))
	health -= amount
	var boss := archetype != "husk" and archetype != "choir"
	if _worn_down(before):
		return
	_poise += amount * (1.4 if zone == "head" else 1.0)
	var staggered := not boss or _poise >= BOSS_POISE
	if archetype == "husk":
		_play_boss_sound(HUSK_HIT_SFX, 0.92, 1.1)
	else:
		_play_boss_sound(HUSK_HIT_SFX, 0.7, 0.8)
	_flash_hurt()
	if staggered:
		_poise = 0.0
		if state in ["windup", "aim", "throw", "slam", "charge", "cord"]:
			_end_special(1.5, 3.5, 0.9 if boss else 0.35)
			pivot.rotation.x = 0.0
	if health > 0 and anim_names.has("hit") and (archetype == "husk" or _rng.randf() < 0.35) and not (body and body.busy()):
		# A hit in the arm, the leg or the head throws that part by itself (see BodyRig).
		if body == null or body.met.get("zone", "chest") in ["chest", "gut"]:
			_play_anim("hit", 1.3, true)
		if archetype == "husk":
			state = "recover"
			timer = maxf(timer, 0.45)
	if health <= 0:
		_die()
	elif archetype in SUMMONERS and not _summons_left.is_empty() and float(health) / float(max_health) <= _summons_left[0]:
		_summons_left.pop_front()
		state = "summon"
		timer = 2.4
		_play_anim("summon", 0.8, true)
		var line := "res://audio/vo/%s_summon.ogg" % {"mayor": "may", "bellwright": "bw"}.get(archetype, archetype)
		if ResourceLoader.exists(line):
			_say(load(line), true, 1.0)
		else:
			_play_boss_sound(BOSS_WINDUP_SFX, 0.7, 0.8)
		summon_requested.emit(3 if _summons_left.size() == 1 else 4)

## True when this blow took a boss across a third: no blow carries him past a change.
func _worn_down(before: int) -> bool:
	if fury == null or fury.phase >= 3:
		return false
	var line := int(max_health * [0.66, 0.33][fury.phase - 1])
	if health > line:
		return false
	health = mini(before, maxi(health, line - 1))
	bled.emit(global_position)
	_evolve()
	return true


## Two thirds down, then one: he takes no harm while the fire goes in, and comes out of it worse.
func _evolve() -> void:
	_flash_hurt()
	_poise = 0.0
	if _aim_line:
		_aim_line.visible = false
	pivot.rotation = Vector3.ZERO
	fury.begin_change(fury.phase + 1)
	state = "evolve"
	timer = BossFury.CHANGE_TIME
	_special_cd = 0.6
	approach_speed *= 1.16
	windup_duration *= 0.88
	attack_damage += 2
	_play_anim("summon" if anim_names.has("summon") else "taunt", 0.55, true)

func _flash_hurt() -> void:
	if character_meshes.is_empty():
		return
	if body and not body.skin.meshes.is_empty():
		if body.met.is_empty():
			body.skin.flash(Vector3(0, 1.2, 0.1), 0.6)
		return
	if hurt_overlay == null:
		hurt_overlay = ShaderMaterial.new()
		hurt_overlay.shader = preload("res://shaders/hurt_flash.gdshader")
	_hurt_flash_id += 1
	var flash_id := _hurt_flash_id
	for mesh in character_meshes:
		if is_instance_valid(mesh):
			mesh.material_overlay = hurt_overlay
	get_tree().create_timer(0.13, false).timeout.connect(func():
		if flash_id != _hurt_flash_id:
			return
		for mesh in character_meshes:
			if is_instance_valid(mesh):
				mesh.material_overlay = cinder_overlay
	)

func _play_boss_sound(stream: AudioStream, pitch_min: float, pitch_max: float) -> void:
	if _boss_audio_pool.is_empty():
		return
	var a: AudioStreamPlayer3D = _boss_audio_pool[_boss_audio_idx % _boss_audio_pool.size()]
	_boss_audio_idx += 1
	a.stream = stream
	a.pitch_scale = _rng.randf_range(pitch_min, pitch_max)
	a.play()

func _make_emitter(n: String, db: float, unit: float, max_d: float, bus_name: String = "SFX") -> AudioStreamPlayer3D:
	var a := AudioStreamPlayer3D.new()
	a.name = n
	a.volume_db = db
	a.bus = bus_name
	a.unit_size = unit
	a.max_distance = max_d
	a.attenuation_filter_cutoff_hz = 6000.0
	add_child(a)
	return a

## Voice pitch per archetype: bosses sit lower and heavier than husks.
func _voice_pitch() -> float:
	match archetype:
		"marshal": return _rng.randf_range(0.72, 0.8)
		"foreman": return _rng.randf_range(0.85, 0.95)
	return _rng.randf_range(0.88, 1.12)

func _say(stream: AudioStream, interrupt := true, pitch := -1.0) -> void:
	if voice_audio == null or (voice_audio.playing and not interrupt):
		return
	voice_audio.stream = stream
	voice_audio.pitch_scale = pitch if pitch > 0.0 else _voice_pitch()
	voice_audio.play()

func _attack_voice() -> AudioStream:
	match archetype:
		"husk": return HUSK_ATTACK_SFX
		"foreman": return FOREMAN_ROAR_SFX
	return BOSS_WINDUP_SFX

func _sound_tick(delta: float, moving_speed: float) -> void:
	if dead:
		return
	if TAUNTS.has(archetype):
		_taunt_timer -= delta
		if _taunt_timer <= 0.0 and state == "approach" and not voice_audio.playing:
			_taunt_timer = _rng.randf_range(14.0, 22.0)
			var pick: String = TAUNTS[archetype][_rng.randi() % TAUNTS[archetype].size()]
			if ResourceLoader.exists(pick):
				_say(load(pick), false, 1.0)
				return
	_groan_timer -= delta
	if _groan_timer <= 0.0 and state == "approach" and archetype == "choir":
		_groan_timer = _rng.randf_range(6.0, 12.0)
		_load_choir_voices()
		if not CHOIR_CHANT.is_empty():
			_say(CHOIR_CHANT[_rng.randi() % CHOIR_CHANT.size()], false, _rng.randf_range(0.94, 1.06))
	if _groan_timer <= 0.0 and state == "approach" and (archetype == "husk" or archetype == "foreman"):
		_groan_timer = _rng.randf_range(4.0, 9.0) if archetype == "husk" else _rng.randf_range(7.0, 12.0)
		var g: AudioStream = HUSK_GROANS[_rng.randi() % HUSK_GROANS.size()] if archetype != "foreman" else FOREMAN_ROAR_SFX
		_say(g, false)
	if moving_speed > 0.3 and is_on_floor():
		_step_dist += moving_speed * delta
		var stride := 0.75 if archetype == "husk" else 0.95
		if _step_dist >= stride:
			_step_dist = 0.0
			var pool: Array = HUSK_STEPS if archetype == "husk" else BOOT_STEPS
			step_audio.stream = pool[_rng.randi() % pool.size()]
			step_audio.pitch_scale = _rng.randf_range(0.85, 1.0) if archetype != "husk" else _rng.randf_range(0.9, 1.1)
			step_audio.volume_db = -9.0 if archetype == "husk" else -5.0
			step_audio.play()

## Already beaten when the chapter is picked up from a checkpoint: a body on the ground, no fight.
func lie_dead() -> void:
	dead = true
	active = false
	state = "dead"
	health = 0
	set_collision_layer_value(1, false)
	set_collision_mask_value(1, false)
	if anim and anim_names.has("death"):
		_play_anim("death", 1.0, true)
		anim.advance(20.0)
	if boss_glow:
		boss_glow.visible = false


func _die() -> void:
	if dead:
		return
	if archetype == "husk":
		_say(HUSK_DEATH_SFX, true)
	elif silent:
		pass
	elif archetype == "choir":
		_say(CHOIR_DEATH[_rng.randi() % CHOIR_DEATH.size()] if not CHOIR_DEATH.is_empty() else HUSK_DEATH_SFX, true, _rng.randf_range(0.95, 1.08))
	else:
		if DEATH_LINES.has(archetype) and ResourceLoader.exists(DEATH_LINES[archetype]):
			_say(load(DEATH_LINES[archetype]), true, 1.0)
		else:
			_play_boss_sound(HUSK_DEATH_SFX, 0.62, 0.7)
	dead = true
	state = "dead"
	if body and body.rig.ok():
		body.fall()
	velocity = Vector3.ZERO
	set_collision_layer_value(1, false)
	set_collision_mask_value(1, false)
	if warning_ring != null:
		warning_ring.visible = false
	if _aim_line:
		_aim_line.visible = false
	pivot.rotation = Vector3.ZERO
	if anim and anim_names.has("death"):
		_play_anim("death", 1.0 if archetype == "husk" else 0.8, true)
	else:
		pivot.rotation.z = -1.22
		pivot.position.y = 0.48
		if anim:
			anim.pause()
	if fury:
		fury.finish()
	died.emit()
	if body and body.mode in ["dead", "ash"]:
		if fury:
			Vfx.ash_burst(get_tree().current_scene, global_position, 1.8)
	elif archetype == "choir":
		var tw := create_tween()
		tw.tween_interval(9.0)
		tw.tween_property(pivot, "position:y", pivot.position.y - 0.6, 2.5)
		tw.tween_callback(queue_free)
	elif archetype == "husk":
		var tw := create_tween()
		tw.tween_interval(2.0)
		tw.tween_callback(func(): Vfx.ash_burst(get_tree().current_scene, global_position, 1.0))
		tw.tween_property(pivot, "scale", Vector3(1.15, 0.05, 1.15), 1.1).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
		tw.tween_callback(queue_free)
	else:
		Vfx.ash_burst(get_tree().current_scene, global_position, 1.8)

func _create_attack_telegraph() -> void:
	var torus := TorusMesh.new()
	torus.inner_radius = 0.50
	torus.outer_radius = 0.55
	torus.rings = 32
	torus.ring_segments = 8
	warning_ring = MeshInstance3D.new()
	warning_ring.name = "Wind-up ember ring"
	warning_ring.mesh = torus
	warning_ring.position.y = 0.055
	warning_ring.visible = false
	warning_material = StandardMaterial3D.new()
	warning_material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	warning_material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	warning_material.albedo_color = Color(1.0, 0.11, 0.025, 0.38)
	warning_material.emission_enabled = true
	warning_material.emission = Color(1.0, 0.045, 0.008)
	warning_material.emission_energy_multiplier = 1.4
	warning_ring.material_override = warning_material
	add_child(warning_ring)

func _update_attack_telegraph() -> void:
	if warning_ring == null:
		return
	var winding_up := state in ["windup", "slam"] and not dead
	warning_ring.visible = winding_up
	if not winding_up:
		if boss_glow != null:
			boss_glow.light_energy = base_boss_glow_energy
		return
	var progress := 1.0 - timer / maxf(windup_duration, 0.001)
	var pulse := 0.9 + 0.1 * sin(Time.get_ticks_msec() * 0.024)
	warning_ring.scale = Vector3.ONE * (0.91 + 0.20 * progress) * pulse
	warning_material.albedo_color.a = 0.30 + 0.35 * progress
	warning_material.emission_energy_multiplier = 1.2 + progress * 1.8
	if boss_glow != null:
		boss_glow.light_energy = base_boss_glow_energy * (1.0 + 0.65 * progress + 0.15 * sin(Time.get_ticks_msec() * 0.03))

func _build_marshal() -> void:
	if archetype == "husk":
		_build_husk()
		return
	if archetype == "foreman":
		_build_foreman()
		return
	if archetype == "undertaker":
		_build_undertaker()
		return
	if archetype == "conductor":
		_build_conductor()
		return
	if archetype == "smelter":
		_build_smelter()
		return
	if archetype == "mayor" or archetype == "bellwright":
		_build_gentleman()
		return
	if archetype == "choir" or archetype == "deacon" or archetype == "cantor" or archetype == "precentor":
		_build_choir(archetype != "choir")
		return
	# Tripo HD v2.5 Cinder Marshal: rigged 65-bone Mixamo lawman, burnt through by the bell.
	var file := "res://assets/models/tripo/cinder_marshal_tripo.glb"
	var m := ActorRig.load_character(file, 1.94)
	_give(m, file, {"idle": [UAL1, "Idle"], "walk": [UAL1, "Walk_Formal"], "attack": [UAL2, "Melee_Hook"], "hit": [UAL1, "Hit_Chest"], "death": [UAL1, "Death01"], "aim": [UAL1, "Pistol_Aim_Neutral"], "taunt": [UAL2, "Idle_No"]})
	_attach_character(m, Color(1.0, 0.10, 0.025), 0.9, 2.7, Vector3(0.0, 1.70, 0.20), 0.92)
	character_model.position.y += 0.087
	if cinder_overlay:
		cinder_overlay.set_shader_parameter("rim_strength", 0.22)
	_attach_gun(m)
	_play_anim("idle")


func _build_foreman() -> void:
	# A miner the bell kept on shift: velesi's zombie miner, rigged in tools/blender/build_characters.py.
	var file := ACTORS + "foreman.glb"
	var m := ActorRig.load_character(file, 2.12)
	_give(m, file, {"idle": [UAL2, "Idle_Lantern"], "walk": [UAL2, "Zombie_Walk_Fwd"], "attack": [UAL2, "Sword_Regular_A"],
		"hit": [UAL2, "Hit_Knockback"], "death": [UAL1, "Death01"], "taunt": [UAL2, "Zombie_Scratch"]})
	_attach_character(m, Color(1.0, 0.24, 0.035), 0.7, 3.0, Vector3(0.0, 1.5, -0.45), 0.62)
	cinder_overlay.set_shader_parameter("rim_strength", 0.10)
	_attach_lantern(m)
	_attach_miner_hat(m)
	_add_eyes(m, file)
	_add_head_lift(m, 24.0)
	_play_anim("idle")


## The Undertaker: a tall man in black who has buried the same dead every night for a month.
## Walks like a pallbearer, swings his spade overhand, and calls Boot Hill up when hurt.
func _build_undertaker() -> void:
	var file := ACTORS + "undertaker.glb"
	var m := ActorRig.load_character(file, 2.02)
	_give(m, file, {"idle": [UAL1, "Idle"], "walk": [UAL1, "Walk_Formal"], "attack": [UAL2, "Sword_Regular_B"],
		"hit": [UAL1, "Hit_Chest"], "death": [UAL1, "Death01"], "taunt": [UAL2, "Idle_No"], "summon": [UAL1, "Spell_Simple_Shoot"]})
	_attach_character(m, Color(0.55, 0.75, 1.0), 0.14, 2.6, Vector3(0.0, 1.6, 0.25), 0.8)
	cinder_overlay.set_shader_parameter("rim_strength", 0.05)
	cinder_overlay.set_shader_parameter("ember", Color(0.45, 0.7, 1.0, 1.0))
	cinder_overlay.set_shader_parameter("crack_strength", 0.35)
	_attach_spade(m)
	_add_eyes(m, file, Color(0.45, 0.75, 1.0))
	_play_anim("idle")


## Ambrose Vail: frost on the greatcoat, a brake club in one fist and the red lamp in the other.
func _build_conductor() -> void:
	var file := ACTORS + "conductor.glb"
	var m := ActorRig.load_character(file, 1.98)
	_give(m, file, {"idle": [UAL1, "Idle"], "walk": [UAL1, "Walk_Formal"], "attack": [UAL2, "Sword_Regular_B"], "kneel": [UAL1, "Fixing_Kneeling"],
		"hit": [UAL1, "Hit_Chest"], "death": [UAL1, "Death01"], "taunt": [UAL2, "Idle_No"], "summon": [UAL1, "Spell_Simple_Shoot"]})
	_attach_character(m, Color(1.0, 0.16, 0.06), 0.0, 2.6, Vector3(0.0, 1.6, 0.25), 1.0)
	cinder_overlay.set_shader_parameter("rim_strength", 0.05)
	cinder_overlay.set_shader_parameter("ember", Color(0.55, 0.78, 1.0, 1.0))
	cinder_overlay.set_shader_parameter("crack_strength", 0.18)
	var club := _hold(m, "CC_Base_R_Hand", "brake_club")
	if club:
		club.basis = (Basis(Vector3.UP, deg_to_rad(-90.0)) * Basis(Vector3.RIGHT, deg_to_rad(80.0))).scaled_local(club.scale)
	_signal_lamp(m)
	_add_eyes(m, file, Color(0.72, 0.88, 1.0))
	_play_anim("idle")


## The Smelter: a crucible on his back, a furnace door in his chest, and the slag set hard on him.
## Modelled in tools/blender/build_characters.py.
static var molten_skin: ShaderMaterial
func _build_smelter() -> void:
	var file := ACTORS + "smelter.glb"
	var m := ActorRig.load_character(file, 2.75)
	_give(m, file, {"idle": [UAL2, "Zombie_Idle"], "walk": [UAL2, "Walk_Carry"], "attack": [UAL2, "Sword_Regular_A"], "climb": [UAL2, "LayToIdle"],
		"hit": [UAL1, "Hit_Chest"], "death": [UAL1, "Death01"], "taunt": [UAL2, "Zombie_Scratch"], "summon": [UAL1, "Spell_Simple_Shoot"]})
	molten_skin = ShaderMaterial.new()
	molten_skin.shader = preload("res://shaders/molten.gdshader")
	molten_skin.set_shader_parameter("noise_tex", Vfx.noise_tex())
	molten_skin.set_shader_parameter("scale", 1.7)
	molten_skin.set_shader_parameter("energy", 2.6)
	molten_skin.set_shader_parameter("flow", Vector2(0.03, 0.22))
	var slag := Realism.pbr("rock_face_03", 0.9, Color(0.20, 0.17, 0.155), 0.15, 0.8, 1.6)
	_attach_character(m, Color(1.0, 0.36, 0.07), 1.5, 5.0, Vector3(0.0, 1.7, 0.7), 1.0)
	LateChapter.repaint(m, "molten", molten_skin)
	LateChapter.repaint(m, "slag_crust", slag)
	cinder_overlay.set_shader_parameter("rim_strength", 0.03)
	cinder_overlay.set_shader_parameter("crack_strength", 0.0)
	_play_anim("idle")


## Two men who dress for it: the Mayor of Saltwell, and the one who built the Bell.
func _build_gentleman() -> void:
	var mayor := archetype == "mayor"
	var file := ACTORS + archetype + ".glb"
	var m := ActorRig.load_character(file, 2.0 if mayor else 2.06)
	_give(m, file, {"idle": [UAL1, "Idle"], "walk": [UAL1, "Walk_Formal"], "attack": [UAL2, "Sword_Regular_B" if mayor else "Sword_Regular_A"],
		"hit": [UAL1, "Hit_Chest"], "death": [UAL1, "Death01"], "taunt": [UAL2, "Idle_No"], "summon": [UAL1, "Spell_Simple_Shoot"],
		"talk": [UAL1, "Idle_Talking"], "kneel": [UAL1, "Fixing_Kneeling"], "carry": [UAL2, "Idle_Lantern"]})
	_attach_character(m, Color(0.80, 0.92, 1.0) if mayor else Color(1.0, 0.80, 0.42), 0.0, 3.0, Vector3(0.0, 1.6, 0.25), 1.0)
	cinder_overlay.set_shader_parameter("rim_strength", 0.03)
	cinder_overlay.set_shader_parameter("crack_strength", 0.0)
	_play_anim("idle")


## A piece of the train kit in a character's hand, sized in metres whatever the model's import scale.
func _hold(m: Node3D, bone: String, piece: String) -> Node3D:
	var sk := ActorRig.skeleton_of(m)
	var hand := ActorRig.find_bone(sk, bone) if sk else -1
	if hand < 0:
		return null
	var att := BoneAttachment3D.new()
	att.bone_idx = hand
	sk.add_child(att)
	var prop := PropKit.make(piece, PropKit.TRAIN)
	att.add_child(prop)
	var sc := ActorRig._relative_transform(m, sk).basis.get_scale()
	prop.scale = Vector3(1.0 / maxf(sc.x, 0.0001), 1.0 / maxf(sc.y, 0.0001), 1.0 / maxf(sc.z, 0.0001))
	return prop


## His red signal lamp hangs plumb from the left hand; in the tunnel it is all there is to see of him.
func _signal_lamp(m: Node3D) -> void:
	var sk := ActorRig.skeleton_of(m)
	var hand := ActorRig.find_bone(sk, "CC_Base_L_Hand") if sk else -1
	if hand < 0:
		return
	var att := BoneAttachment3D.new()
	att.bone_idx = hand
	sk.add_child(att)
	var holder := Node3D.new()
	holder.top_level = true
	att.add_child(holder)
	_lamp_att = att
	_lamp = holder
	holder.add_child(PropKit.make("signal_lantern", PropKit.TRAIN))
	var glow := OmniLight3D.new()
	glow.name = "Red lamp"
	glow.light_color = Color(1.0, 0.10, 0.04)
	glow.light_energy = 2.2
	glow.omni_range = 6.5
	glow.light_volumetric_fog_energy = 0.25
	glow.position = Vector3(0.0, -0.2, 0.0)
	holder.add_child(glow)


func _attach_spade(m: Node3D) -> void:
	var sk := ActorRig.skeleton_of(m)
	var hand := ActorRig.find_bone(sk, "CC_Base_R_Hand") if sk else -1
	if hand < 0:
		return
	var att := BoneAttachment3D.new()
	att.bone_idx = hand
	sk.add_child(att)
	var spade := Node3D.new()
	spade.name = "Undertaker's spade"
	att.add_child(spade)
	# Undo the model's import scale so the spade is sized in metres.
	var sc := ActorRig._relative_transform(m, sk).basis.get_scale()
	spade.scale = Vector3(1.0 / maxf(sc.x, 0.0001), 1.0 / maxf(sc.y, 0.0001), 1.0 / maxf(sc.z, 0.0001))
	PropKit.scan(spade, "rusted_spade_01", Vector3(0, -0.35, 0), 0.0)
	# Blade forward of the fist and a little down, the way the sword moves expect it.
	spade.basis = (Basis(Vector3.UP, deg_to_rad(-90.0)) * Basis(Vector3.RIGHT, deg_to_rad(112.0))).scaled_local(spade.scale)


## The Hollow Choir: hooded townsfolk in oxblood who chose to serve the Bell. Lanterns in hand,
## knives under the robe. The Deacon leads them in Cinder Rest: taller, slower, a brass glow at
## the throat, and he calls his flock out of the dark when he is hurt.
func _build_choir(big: bool) -> void:
	var file := ACTORS + "choir.glb"
	var m := ActorRig.load_character(file, 2.06 if big else _rng.randf_range(1.72, 1.84))
	var moves := {"idle": [UAL2, "Idle_Lantern"], "walk": [UAL1, "Jog_Fwd"], "attack": [UAL1, "Sword_Attack"],
		"hit": [UAL1, "Hit_Chest"], "death": [UAL1, "Death01"], "patrol": [UAL1, "Walk_Formal"], "rise": [UAL2, "LayToIdle"]}
	if big:
		moves = {"idle": [UAL1, "Spell_Simple_Idle"], "walk": [UAL1, "Walk_Formal"], "attack": [UAL2, "Sword_Regular_B"],
			"hit": [UAL1, "Hit_Chest"], "death": [UAL1, "Death01"], "taunt": [UAL1, "Spell_Simple_Enter"], "summon": [UAL1, "Spell_Simple_Shoot"]}
	_give(m, file, moves)
	var glow := Color(1.0, 0.72, 0.32) if big else Color(1.0, 0.5, 0.2)
	var glow_energy := 0.0 if archetype == "cantor" else (0.6 if big else 0.0)
	_attach_character(m, glow, glow_energy, 2.6, Vector3(0.0, 1.55, 0.3), 0.8)
	for stole in m.find_children("Stole*", "MeshInstance3D", true, false):
		stole.visible = big
	# Habits dyed oxblood; hands, boots, rope and brass keep their own colour.
	for mesh_node in character_meshes:
		var mi := mesh_node as MeshInstance3D
		if mi.mesh == null:
			continue
		for si in mi.mesh.get_surface_count():
			var mat := mi.get_surface_override_material(si) as BaseMaterial3D
			if mat and mi.mesh.surface_get_material(si).resource_name.begins_with("habit"):
				# The Cantor wears bleached linen, not the Choir's oxblood.
				var tint := Color(0.42, 0.065, 0.055)
				if archetype == "cantor":
					tint = Color(0.72, 0.68, 0.58)
				elif archetype == "precentor":
					tint = Color(0.05, 0.045, 0.05)   # mourning black
				var dyed := "%d|%s" % [mat.get_instance_id(), tint.to_html()]
				if not _weathered_mat_cache.has(dyed):
					_weathered_mat_cache[dyed] = mat.duplicate()
					_weathered_mat_cache[dyed].albedo_color = mat.albedo_color * tint
				mat = _weathered_mat_cache[dyed]
				mi.set_surface_override_material(si, mat)
	if cinder_overlay:
		cinder_overlay.set_shader_parameter("rim_strength", 0.0 if not big else 0.06)
		cinder_overlay.set_shader_parameter("ember", Color(1.0, 0.7, 0.3, 1.0))
	# The Choir are living people: no ember cracks in the skin, only grime from the overlay rim.
	for mesh_node in character_meshes:
		(mesh_node as MeshInstance3D).material_overlay = null
	_attach_mask(m)
	if not big:
		_attach_lantern(m)
	if archetype == "cantor":
		_attach_fork(m)
	elif archetype == "precentor":
		_attach_staff(m)
	if not anim_names.has("taunt"):
		anim_names["taunt"] = anim_names.get("idle", "")
	_play_anim("idle")
	if anim:
		anim.seek(_rng.randf_range(0.0, 2.0), true)


## The Choir hide their faces: bone masks for the flock, and each leader's own crown.
func _attach_mask(m: Node3D) -> void:
	var sk := ActorRig.skeleton_of(m)
	var head := ActorRig.find_bone(sk, "CC_Base_Head") if sk else -1
	if head < 0:
		return
	var rest := sk.global_transform * sk.get_bone_global_rest(head)
	var face := m.global_basis.z.normalized()
	var right := face.cross(Vector3.UP).normalized() * -1.0
	var att := BoneAttachment3D.new()
	att.bone_idx = head
	sk.add_child(att)
	var holder := Node3D.new()
	holder.name = "Choir mask"
	holder.transform = rest.affine_inverse() * Transform3D(Basis(right, Vector3.UP, face), rest.origin + Vector3.UP * (0.111 if archetype != "choir" else 0.095) + face * 0.035)
	att.add_child(holder)
	holder.add_child(PropKit.make("mask_" + archetype, ACTORS + "regalia.glb"))
	if archetype == "choir":
		return
	var crown := PropKit.make("crown_" + archetype, ACTORS + "regalia.glb")
	crown.scale = Vector3(1.32, 1.1, 1.32)
	crown.position = Vector3(0, 0.0, -0.035)
	holder.add_child(crown)
	holder = crown
	if archetype == "precentor":
		for i in 8:
			var a := TAU * i / 8.0 + 0.2
			var f := CandleFlame.make(0.035, false)
			f.position = Vector3(cos(a) * 0.157, 0.205 + 0.05 + 0.035 * ((i * 5) % 8) / 8.0 - 0.04, -sin(a) * 0.157)
			holder.add_child(f)


## Townsfolk the bell raised: rigged Mixamo characters walking on the gunslinger's motion,
## played slower and heavier so they shamble.
func _build_husk() -> void:
	var m := ActorRig.load_character(husk_model, _rng.randf_range(1.72, 1.86))
	_give(m, husk_model, {"idle": [UAL2, "Zombie_Idle"], "walk": [UAL2, "Zombie_Walk_Fwd"], "attack": [UAL2, "Zombie_Scratch"],
		"hit": [UAL1, "Hit_Chest"], "death": [UAL1, "Death01"], "rise": [UAL2, "LayToIdle"], "aim": [UAL1, "Pistol_Aim_Neutral"],
		"sit": [UAL1, "Sitting_Idle"], "stand": [UAL1, "Sitting_Exit"], "crawl": [UAL1, "Swim_Fwd"]})
	if named:
		_give(m, husk_model, {"n_idle": [UAL1, "Idle"], "n_walk": [UAL1, "Walk"], "n_run": [UAL1, "Jog_Fwd"], "n_attack": [UAL2, "Melee_Hook"]})
		for k in ["idle", "walk", "attack"]:
			anim_names[k] = anim_names["n_" + k]
		anim_names["run"] = anim_names["n_run"]
	_attach_character(m, Color(1.0, 0.2, 0.05), 0.35, 2.0, Vector3(0.0, 1.4, 0.2), 0.48)
	_add_eyes(m, husk_model)
	if husk_model == MINER:
		_attach_miner_hat(m)
	if variant == "gunhand":
		_attach_gun(m)
	if HEAD_LIFT.has(husk_model):
		_add_head_lift(m, HEAD_LIFT[husk_model])
	anim_names["taunt"] = anim_names["idle"]
	_play_anim("idle")
	if anim:
		anim.seek(_rng.randf_range(0.0, 3.0), true)


const SUMMONERS := ["undertaker", "deacon", "cantor", "precentor", "conductor", "smelter", "mayor", "bellwright"]
## A quiet takedown: no cry, so the rest of the Choir doesn't hear it.
var silent := false

const UAL1 := "res://assets/anim/ual1.glb"
const UAL2 := "res://assets/anim/ual2.glb"
const ONE_SHOT := ["shoot", "attack", "taunt", "hit", "death", "rise", "summon", "stand"]


## Retargets Quaternius Universal Animation Library moves onto `m` (cached per model file).
func _give(m: Node3D, file: String, moves: Dictionary) -> void:
	for key in moves:
		var src: Array = moves[key]
		if ActorRig.retarget_cached(src[0], src[1], m, file, "ual_" + key):
			anim_names[key] = "ual_" + key


func _burn_overlay() -> ShaderMaterial:
	var m := ShaderMaterial.new()
	m.shader = preload("res://shaders/burn_overlay.gdshader")
	if _burn_noise_tex == null:
		var noise := FastNoiseLite.new()
		noise.noise_type = FastNoiseLite.TYPE_SIMPLEX_SMOOTH
		noise.fractal_octaves = 4
		noise.frequency = 0.012
		noise.seed = 1891
		_burn_noise_tex = NoiseTexture2D.new()
		_burn_noise_tex.width = 256
		_burn_noise_tex.height = 256
		_burn_noise_tex.seamless = true
		_burn_noise_tex.normalize = true
		_burn_noise_tex.noise = noise
	m.set_shader_parameter("burn_noise", _burn_noise_tex)
	m.set_shader_parameter("coverage", 0.17 if named else _rng.randf_range(0.34, 0.44))
	m.set_shader_parameter("seed", _rng.randf_range(0.0, 50.0))
	return m


## Two ember-red eyes that track the head bone.
func _add_eyes(m: Node3D, file: String, tint := Color(1.0, 0.36, 0.08)) -> void:
	_eye_sk = ActorRig.skeleton_of(m)
	_eye_head = ActorRig.find_bone(_eye_sk, "CC_Base_Head") if _eye_sk else -1
	if _eye_head < 0:
		return
	# Measure where the eyes sit at rest, in front of the base of the skull, then ride the head bone.
	var head_rest := _eye_sk.global_transform * _eye_sk.get_bone_global_rest(_eye_head)
	var face := m.global_basis.z.normalized()
	var up := Vector3.UP
	var right := face.cross(up).normalized() * -1.0
	var off: Vector3 = EYE_OFFSETS.get(file, Vector3(0.1, 0.112, 0.031))
	if archetype == "husk" and file == MINER:
		off *= 1.79 / 2.12   # measured on the Foreman
	var eye_world := Transform3D(Basis(right, up, face), head_rest.origin + up * off.x + face * off.y)
	var att := BoneAttachment3D.new()
	att.bone_idx = _eye_head
	_eye_sk.add_child(att)
	_eyes = Node3D.new()
	_eyes.name = "Ember eyes"
	_eyes.transform = head_rest.affine_inverse() * eye_world
	att.add_child(_eyes)
	var mat := StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.albedo_color = tint
	mat.emission_enabled = true
	mat.emission = tint
	mat.emission_energy_multiplier = 16.0
	var orb := SphereMesh.new()
	orb.radius = 0.014
	orb.height = 0.022
	orb.radial_segments = 10
	orb.rings = 6
	for side in [-1.0, 1.0]:
		var e := MeshInstance3D.new()
		e.mesh = orb
		e.material_override = mat
		e.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		e.position = Vector3(off.z * side, 0.0, 0.0)
		_eyes.add_child(e)


## A miner's felt hat with a carbide lamp on the brim, riding the head bone. Its beam
## sweeps the tunnel wherever he looks.
func _attach_miner_hat(m: Node3D) -> void:
	var sk := ActorRig.skeleton_of(m)
	var head := ActorRig.find_bone(sk, "CC_Base_Head") if sk else -1
	if head < 0:
		return
	var head_rest := sk.global_transform * sk.get_bone_global_rest(head)
	var face := m.global_basis.z.normalized()
	var up := Vector3.UP
	var right := face.cross(up).normalized() * -1.0
	var k := 1.79 / 2.12 if archetype == "husk" else 1.0
	var hat_world := Transform3D(Basis(right, up, face), head_rest.origin + (up * 0.225 + face * 0.125) * k)
	var att := BoneAttachment3D.new()
	att.bone_idx = head
	sk.add_child(att)
	var hat := Node3D.new()
	hat.name = "Miner hat"
	hat.transform = head_rest.affine_inverse() * hat_world
	att.add_child(hat)
	var kit := PropKit.make("miner_hat", PropKit.CINDER)
	kit.position = Vector3(0, -0.03, 0)
	kit.scale = Vector3(1.22, 1.15, 1.36) * k
	hat.add_child(kit)
	if archetype == "husk":
		return     # their lamps went out long ago
	var flame := CandleFlame.make(0.04, false)
	flame.position = Vector3(0, 0.01, 0.2)
	hat.add_child(flame)
	var beam := SpotLight3D.new()
	beam.name = "Carbide beam"
	beam.light_color = Color(1.0, 0.78, 0.5)
	beam.light_energy = 3.5
	beam.spot_range = 14.0
	beam.spot_angle = 22.0
	beam.spot_attenuation = 0.8
	beam.shadow_enabled = true
	beam.light_volumetric_fog_energy = 0.12
	beam.position = Vector3(0, 0.06, 0.17)
	# SpotLight shines down -Z; the hat's +Z is the face.
	beam.rotation = Vector3(-0.12, PI, 0)
	hat.add_child(beam)


## A worn Colt in the right fist, for the ones who remember how to use it.
func _attach_gun(m: Node3D) -> void:
	var sk := ActorRig.skeleton_of(m)
	if sk == null:
		return
	var hand := ActorRig.find_bone(sk, "CC_Base_R_Hand")
	if hand < 0:
		return
	var att := BoneAttachment3D.new()
	att.bone_idx = hand
	sk.add_child(att)
	var gun := Node3D.new()
	gun.name = "Colt"
	gun.top_level = true
	att.add_child(gun)
	gun.add_child(PropKit.make("enemy_colt", PropKit.COMBAT))
	_gun_att = att
	_gun_prop = gun


## The Foreman's lamp hangs from his right hand.
func _attach_lantern(m: Node3D) -> void:
	var sk := ActorRig.skeleton_of(m)
	var hand := ActorRig.find_bone(sk, "CC_Base_R_Hand") if sk else -1
	if hand < 0:
		return
	var att := BoneAttachment3D.new()
	att.bone_idx = hand
	sk.add_child(att)
	var holder := Node3D.new()
	holder.top_level = true
	att.add_child(holder)
	_lamp_att = att
	_lamp = holder
	var path := "res://assets/models/tripo/ritual_lantern_tripo.glb"
	if ResourceLoader.exists(path):
		var lamp := (load(path) as PackedScene).instantiate() as Node3D
		lamp.scale = Vector3.ONE * 0.34
		lamp.position = Vector3(0.0, -0.34, 0.0)
		holder.add_child(lamp)
	var flame := OmniLight3D.new()
	flame.light_color = Color(1.0, 0.55, 0.22)
	flame.light_energy = 0.55
	flame.omni_range = 6.0
	flame.light_size = 0.05
	flame.shadow_enabled = false
	flame.light_volumetric_fog_energy = 0.03
	flame.position = Vector3(0.0, -0.12, 0.0)
	holder.add_child(flame)


## The Cantor's tuning fork: two tines of bell metal, faintly glowing, in his right hand.
func _attach_fork(m: Node3D) -> void:
	var sk := ActorRig.skeleton_of(m)
	var hand := ActorRig.find_bone(sk, "CC_Base_R_Hand") if sk else -1
	if hand < 0:
		return
	var att := BoneAttachment3D.new()
	att.bone_idx = hand
	sk.add_child(att)
	var fork := PropKit.make("tuning_fork", PropKit.CINDER)
	att.add_child(fork)
	var sc := ActorRig._relative_transform(m, sk).basis.get_scale()
	fork.scale = Vector3(1.0 / maxf(sc.x, 0.0001), 1.0 / maxf(sc.y, 0.0001), 1.0 / maxf(sc.z, 0.0001))
	fork.position = Vector3(0.0, 0.06, 0.03) * fork.scale
	var l := OmniLight3D.new()
	l.light_color = Color(1.0, 0.5, 0.2)
	l.light_energy = 0.5
	l.omni_range = 2.5
	l.position = Vector3(0, 0.25, 0)
	fork.add_child(l)


## The Precentor's brass-crooked staff, a handbell swinging from the crook.
func _attach_staff(m: Node3D) -> void:
	var sk := ActorRig.skeleton_of(m)
	var hand := ActorRig.find_bone(sk, "CC_Base_R_Hand") if sk else -1
	if hand < 0:
		return
	var att := BoneAttachment3D.new()
	att.bone_idx = hand
	sk.add_child(att)
	var staff := PropKit.make("precentor_staff", PropKit.SIEGE)
	att.add_child(staff)
	var sc := ActorRig._relative_transform(m, sk).basis.get_scale()
	staff.scale = Vector3(1.0 / maxf(sc.x, 0.0001), 1.0 / maxf(sc.y, 0.0001), 1.0 / maxf(sc.z, 0.0001))
	staff.position = Vector3(0.0, 0.07, 0.03) * staff.scale
	var l := OmniLight3D.new()
	l.light_color = Color(1.0, 0.62, 0.3)
	l.light_energy = 0.7
	l.omni_range = 3.0
	l.position = Vector3(0.18, 0.7, 0)
	staff.add_child(l)


func _attach_character(model: Node3D, glow_color: Color, glow_energy: float, glow_range: float, glow_position: Vector3, tint: float) -> void:
	character_model = model
	character_model.name = "Boss character model"
	character_model.position.y = -0.93
	# Characters face +Z; the body's look_at points -Z at the player.
	character_model.rotation.y = PI
	pivot.add_child(character_model)
	anim = ActorRig.player_of(character_model)
	for mesh_node in character_model.find_children("*", "MeshInstance3D", true, false):
		if mesh_node is MeshInstance3D:
			character_meshes.append(mesh_node)
			if mesh_node.mesh == null:
				continue
			for surface_index in range(mesh_node.mesh.get_surface_count()):
				var source_material: Material = mesh_node.get_active_material(surface_index)
				if source_material is BaseMaterial3D:
					var wkey := "%d|%.2f" % [source_material.get_instance_id(), tint]
					if not _weathered_mat_cache.has(wkey):
						var weathered_material := source_material.duplicate() as BaseMaterial3D
						weathered_material.albedo_color *= Color(tint, tint * 0.86, tint * 0.78, 1.0)
						weathered_material.roughness = maxf(weathered_material.roughness, 0.7)
						weathered_material.metallic = minf(weathered_material.metallic, 0.28)
						weathered_material.emission_enabled = false
						weathered_material.subsurf_scatter_enabled = false
						_weathered_mat_cache[wkey] = weathered_material
					mesh_node.set_surface_override_material(surface_index, _weathered_mat_cache[wkey])
	if archetype != "husk" and archetype != "choir":
		cinder_overlay = _cinder_overlay(glow_color)
		for mesh_node in character_meshes:
			(mesh_node as MeshInstance3D).material_overlay = cinder_overlay
	if (archetype != "husk" and archetype != "choir") or int(Settings.data.get("quality", 2)) >= 2:
		_add_boss_embers(glow_color)
	boss_glow = OmniLight3D.new()
	boss_glow.name = "Boss ember light"
	boss_glow.position = glow_position
	boss_glow.light_color = glow_color
	boss_glow.light_energy = glow_energy
	boss_glow.omni_range = glow_range
	boss_glow.shadow_enabled = false
	# Inside the mine's volumetric fog a body light blooms into a halo that swallows the character.
	boss_glow.light_volumetric_fog_energy = 0.1
	base_boss_glow_energy = glow_energy
	character_model.add_child(boss_glow)


## Plays one of "idle", "walk", "taunt", "attack" with a short blend.
func _process(_delta: float) -> void:
	if _eyes:
		_eyes.visible = not dead
	# Pause skeleton animation & head lift when inactive and distant.
	if body and body.mode in ["ash", "gone"]:
		return
	if not scripted and not active and not dead and is_instance_valid(player) and anim:
		var far := global_position.distance_squared_to(player.global_position) > 35.0 * 35.0
		if far:   # a cutscene may be looking at him from close by while Eli is across town
			var eye := get_viewport().get_camera_3d()
			far = eye == null or global_position.distance_squared_to(eye.global_position) > 35.0 * 35.0
		anim.active = not far
		if _head_lift_node and is_instance_valid(_head_lift_node):
			(_head_lift_node as SkeletonModifier3D).active = not far
	elif anim and not anim.active:
		anim.active = true
		if _head_lift_node and is_instance_valid(_head_lift_node):
			(_head_lift_node as SkeletonModifier3D).active = true
	# The Colt follows the hand, but points where the body faces (or at Eli while aiming).
	if _gun_prop and is_instance_valid(_gun_att):
		var fwd := -global_basis.z if not dead else Vector3.DOWN
		if state == "aim" and is_instance_valid(player) and not dead:
			fwd = (_locked - _gun_att.global_position).normalized() if _locked != Vector3.ZERO else fwd
		elif not dead:
			fwd = (fwd + Vector3.DOWN * 1.4).normalized()
		var up := global_basis.y if absf(fwd.y) < 0.95 else global_basis.z
		_gun_prop.global_transform = Transform3D(Basis.looking_at(fwd, up), _gun_att.global_position + fwd * 0.07)
	# The lamp swings from the hand but always hangs plumb.
	if _lamp and is_instance_valid(_lamp_att):
		_lamp.global_position = _lamp_att.global_position + Vector3(0.0, -0.06, 0.0)
		_lamp.global_basis = Basis(Vector3.UP, global_rotation.y)


func play_anim(key: String, speed: float = 1.0, from_start: bool = false) -> void:
	_play_anim(key, speed, from_start)


func _ensure_loop_modes() -> void:
	if _loop_modes_set or anim == null:
		return
	_loop_modes_set = true
	for k in anim_names:
		var a: String = anim_names[k]
		if anim.has_animation(a):
			anim.get_animation(a).loop_mode = Animation.LOOP_NONE if k in ONE_SHOT else Animation.LOOP_LINEAR


func _play_anim(key: String, speed: float = 1.0, from_start: bool = false) -> void:
	if anim == null or not anim_names.has(key):
		return
	var a: String = anim_names[key]
	if not anim.has_animation(a):
		return
	_ensure_loop_modes()
	if _anim_now == key and not from_start:
		anim.speed_scale = speed
		return
	_anim_now = key
	anim.play(a, 0.25)
	anim.speed_scale = speed
	if from_start:
		anim.seek(0.0, true)


func _update_anim() -> void:
	if scripted or dead or anim == null:
		return
	if _anim_now in ["hit", "rise", "summon"] and anim.is_playing():
		return
	if state in ["aim", "throw", "slam", "cord", "evolve"] or state in BossFury.MOVES:
		return
	var flat_speed := Vector2(velocity.x, velocity.z).length()
	if state == "windup" or (state == "recover" and _anim_now == "attack" and anim.is_playing()):
		_play_anim("attack", _attack_speed())
	elif state == "stunned":
		_play_anim("idle", 0.6)
	elif flat_speed > 0.3:
		var stride := 1.25 if archetype == "marshal" else (0.55 if archetype == "husk" else (1.1 if archetype == "undertaker" else 0.75))
		if named and flat_speed > 3.0:
			_play_anim("run", flat_speed / 5.6)
		else:
			_play_anim("walk", flat_speed / (1.19 if named else stride))
	elif _anim_now != "attack" or not anim.is_playing():
		_play_anim("idle")


func _cinder_overlay(glow_color: Color) -> ShaderMaterial:
	if _cinder_noise_tex == null:
		var noise := FastNoiseLite.new()
		noise.noise_type = FastNoiseLite.TYPE_CELLULAR
		noise.cellular_return_type = FastNoiseLite.RETURN_DISTANCE2_SUB
		noise.frequency = 0.035
		_cinder_noise_tex = NoiseTexture2D.new()
		_cinder_noise_tex.width = 512
		_cinder_noise_tex.height = 512
		_cinder_noise_tex.seamless = true
		_cinder_noise_tex.invert = true
		_cinder_noise_tex.noise = noise
	var m := ShaderMaterial.new()
	m.shader = preload("res://shaders/cinder_overlay.gdshader")
	m.set_shader_parameter("crack_noise", _cinder_noise_tex)
	m.set_shader_parameter("ember", Color(glow_color.r, maxf(glow_color.g, 0.28), glow_color.b, 1.0))
	return m


func _add_boss_embers(glow_color: Color) -> void:
	var ember_col := Color(1.0, 0.45, 0.12) if glow_color.r > glow_color.b else glow_color
	var ckey := ember_col.to_html()
	if not _ember_pm_cache.has(ckey):
		var pm := ParticleProcessMaterial.new()
		pm.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_BOX
		pm.emission_box_extents = Vector3(0.35, 0.9, 0.3)
		pm.direction = Vector3(0, 1, 0)
		pm.spread = 25.0
		pm.initial_velocity_min = 0.3
		pm.initial_velocity_max = 1.1
		pm.gravity = Vector3(0, 0.9, 0)
		pm.turbulence_enabled = true
		pm.turbulence_noise_strength = 1.4
		pm.scale_min = 0.5
		pm.scale_max = 1.3
		var ramp := Gradient.new()
		ramp.set_color(0, Color(ember_col * 3.0, 1.0))
		ramp.set_color(1, Color(ember_col, 0.0))
		var gt := GradientTexture1D.new()
		gt.gradient = ramp
		pm.color_ramp = gt
		_ember_pm_cache[ckey] = pm
	if _ember_quad_cache.is_empty():
		var q := QuadMesh.new()
		q.size = Vector2(0.03, 0.03)
		var qm := StandardMaterial3D.new()
		qm.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		qm.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
		qm.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
		qm.vertex_color_use_as_albedo = true
		qm.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		var dot := GradientTexture2D.new()
		dot.width = 32
		dot.height = 32
		dot.fill = GradientTexture2D.FILL_RADIAL
		dot.fill_from = Vector2(0.5, 0.5)
		dot.fill_to = Vector2(0.5, 0.0)
		var dg := Gradient.new()
		dg.set_color(0, Color(1, 1, 1, 1))
		dg.add_point(0.35, Color(1, 1, 1, 0.8))
		dg.set_color(dg.get_point_count() - 1, Color(1, 1, 1, 0))
		dot.gradient = dg
		qm.albedo_texture = dot
		q.material = qm
		_ember_quad_cache["q"] = q
	# Rising sparks.
	var sparks := GPUParticles3D.new()
	sparks.name = "Boss embers"
	sparks.amount = 10 if archetype == "husk" else 42
	sparks.lifetime = 2.2
	sparks.position = Vector3(0, 1.1, 0)
	sparks.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	sparks.process_material = _ember_pm_cache[ckey]
	sparks.draw_pass_1 = _ember_quad_cache["q"]
	pivot.add_child(sparks)
	if _smoke_pm_cache == null:
		var sm := ParticleProcessMaterial.new()
		sm.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_SPHERE
		sm.emission_sphere_radius = 0.4
		sm.direction = Vector3(0, 1, 0)
		sm.initial_velocity_min = 0.2
		sm.initial_velocity_max = 0.5
		sm.gravity = Vector3(0, 0.35, 0)
		sm.angle_min = -180.0
		sm.angle_max = 180.0
		sm.scale_min = 0.8
		sm.scale_max = 1.6
		var scurve := CurveTexture.new()
		var c := Curve.new()
		c.add_point(Vector2(0, 0.4))
		c.add_point(Vector2(1, 1.6))
		scurve.curve = c
		sm.scale_curve = scurve
		var sramp := Gradient.new()
		sramp.set_color(0, Color(0.08, 0.07, 0.07, 0.0))
		sramp.add_point(0.2, Color(0.09, 0.08, 0.075, 0.22))
		sramp.set_color(sramp.get_point_count() - 1, Color(0.1, 0.09, 0.085, 0.0))
		var sgt := GradientTexture1D.new()
		sgt.gradient = sramp
		sm.color_ramp = sgt
		_smoke_pm_cache = sm
	if _smoke_quad_cache == null:
		var sq := QuadMesh.new()
		sq.size = Vector2(0.6, 0.6)
		var smat := StandardMaterial3D.new()
		smat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		smat.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
		smat.vertex_color_use_as_albedo = true
		smat.roughness = 1.0
		var puff := GradientTexture2D.new()
		puff.fill = GradientTexture2D.FILL_RADIAL
		puff.fill_from = Vector2(0.5, 0.5)
		puff.fill_to = Vector2(0.5, 0.0)
		var pg := Gradient.new()
		pg.set_color(0, Color(1, 1, 1, 1))
		pg.set_color(1, Color(1, 1, 1, 0))
		puff.gradient = pg
		smat.albedo_texture = puff
		sq.material = smat
		_smoke_quad_cache = sq
	# Low smoke that trails off the shoulders.
	var smoke := GPUParticles3D.new()
	smoke.name = "Boss smoke"
	smoke.amount = 6 if archetype == "husk" else 22
	smoke.lifetime = 3.2
	smoke.position = Vector3(0, 1.3, 0)
	smoke.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	smoke.process_material = _smoke_pm_cache
	smoke.draw_pass_1 = _smoke_quad_cache
	pivot.add_child(smoke)
