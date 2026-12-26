extends CharacterBody3D

signal health_changed(current: int, maximum: int)
signal stamina_changed(current: float, maximum: float)
signal ammo_changed(clip: int, reserve: int)
signal pause_requested
signal enemy_hit_confirmed(killed: bool, head: bool)
signal tonics_changed(count: int, drinking: float)

const MAX_HEALTH := 100
const MAX_STAMINA := 100.0
const CLIP_SIZE := 6
const MAX_TONICS := 3
const TONIC_HEAL := 45
const DRINK_TIME := TonicSwig.SWALLOWED
const WALK_SPEED := 5.0
const SPRINT_SPEED := 8.6
const GRAVITY := 22.0
const REVOLVER_WALNUT_ALBEDO = preload("res://assets/textures/revolver_walnut_albedo.jpg")
const REVOLVER_STEEL_ALBEDO = preload("res://assets/textures/revolver_steel_albedo.jpg")
const DRINK_SFX = preload("res://audio/sfx/tonic_drink.ogg")
const HEADSHOT_SFX = preload("res://audio/sfx/headshot_crack.ogg")
const PARRY_SFX = preload("res://audio/sfx/parry_clang.wav")
const DASH_SFX = preload("res://audio/sfx/quickstep_whoosh.wav")
const DUST_STEPS := ["step_dust_0", "step_dust_1", "step_dust_2", "step_dust_3", "step_dust_4", "step_dust_5"]
const WOOD_STEPS := ["step_wood_0", "step_wood_1", "step_wood_2", "step_wood_3", "step_wood_4"]
const HEARTBEAT_SFX = preload("res://audio/sfx/heartbeat_low.wav")
var _heartbeat: AudioStreamPlayer
var _dust_steps: AudioStreamRandomizer
var _wood_steps: AudioStreamRandomizer
var _stone_steps: AudioStreamRandomizer
const HURT_SFX = preload("res://audio/sfx/player_hurt.wav")

var health := MAX_HEALTH
var stamina := MAX_STAMINA
var _stamina_delay := 0.0
var _exhausted := false
var _sprint_blend := 0.0
var _bob_phase := 0.0
var _was_on_floor := true
var _land_dip := 0.0
var _land_vel := 0.0
var _last_air_vy := 0.0
var _ride_cam_y := 1.0
var _ride_roll := 0.0
var clip_ammo := CLIP_SIZE
var reserve_ammo := 24
var tonics := 1
var drink_left := 0.0
var _drink_next := false
var active := false
var reloading := false
var parry_timer := 0.0
var dash_timer := 0.0
var dash_cooldown := 0.0
var fire_cooldown := 0.0
var hurt_cooldown := 0.0
var camera: Camera3D
var gun_root: Node3D
var hero: HeroRevolver
var damage_overlay: ColorRect
var damage_tween: Tween
var sfx_players: Dictionary = {}
var look_pitch := 0.0
var recoil_pitch := 0.0
var gun_recoil := 0.0
var camera_shake := 0.0
var motion_time := 0.0
var reload_elapsed := 0.0
var footstep_distance := 0.0
var _rng := RandomNumberGenerator.new()

func _ready() -> void:
	collision_mask |= 2      # rails, and people
	_rng.randomize()
	Pad.player = self
	floor_snap_length = 0.2
	floor_max_angle = deg_to_rad(48.0)
	var capsule := CapsuleShape3D.new()
	capsule.radius = 0.38
	capsule.height = 1.8
	var collision := CollisionShape3D.new()
	collision.shape = capsule
	collision.position.y = 0.9
	add_child(collision)
	_collider = collision

	camera = Camera3D.new()
	camera.name = "FirstPersonCamera"
	camera.position.y = 1.62
	camera.fov = float(Settings.get_value("fov"))
	camera.near = 0.03
	add_child(camera)
	camera.current = true
	_build_revolver()
	body = BodyMove.new(self)
	add_child(body)
	_build_audio()
	_build_damage_overlay()
	health_changed.emit(health, MAX_HEALTH)
	ammo_changed.emit(clip_ammo, reserve_ammo)

func apply_settings() -> void:
	if camera:
		camera.fov = float(Settings.get_value("fov"))

var mount: Node3D = null     # the horse while riding
var _collider: CollisionShape3D
var body: BodyMove           # climbing, mounting, sitting: whatever takes all of him

func set_mount(h: Node3D) -> void:
	mount = h
	if h == null:
		hero.grip_l = []
		if body and not body.busy():
			body.legs.visible = false
	process_physics_priority = 10 if h else 0   # sit where the horse is now, not where it was a tick ago
	velocity = Vector3.ZERO
	if _collider:
		_collider.disabled = h != null


func set_active(value: bool) -> void:
	active = value
	if not value:
		if wheel:
			wheel.close(false)
		velocity = Vector3.ZERO
		if body and body.busy():
			body.hide_limbs()
		if _heartbeat and _heartbeat.playing:
			_heartbeat.stop()
			_heartbeat.volume_db = -40.0

## What he is bent over or holding up to his eyes: it has the mouse until he lets it go.
var study: Node = null

func _unhandled_input(event: InputEvent) -> void:
	if not active:
		return
	if wheel and wheel.open:
		if event is InputEventMouseMotion:
			wheel.lean(event.relative)
			return
	if (event is InputEventKey and event.keycode == KEY_X and not event.echo) or (event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_MIDDLE):
		if event.pressed and drink_left <= 0.0 and not body.hands_full():
			_open_wheel()
		elif not event.pressed and wheel:
			wheel.close(true)
		return
	if is_instance_valid(study) and not (event is InputEventKey and event.keycode == KEY_ESCAPE):
		if event is InputEventMouseMotion:
			study.turn(event.relative)
		elif event is InputEventMouseButton and event.pressed:
			if event.button_index == MOUSE_BUTTON_LEFT and study.has_method("click"):
				study.click()
			elif event.button_index in [MOUSE_BUTTON_WHEEL_UP, MOUSE_BUTTON_WHEEL_DOWN] and study.has_method("wheel"):
				study.wheel(event.button_index == MOUSE_BUTTON_WHEEL_UP)
		return
	if body.hands_full() and not (event is InputEventKey and event.keycode == KEY_ESCAPE):
		if event is InputEventMouseMotion and body.kind != "" and Input.mouse_mode == Input.MOUSE_MODE_CAPTURED:
			body.turn_head(-event.relative * 0.0022 * float(Settings.get_value("mouse_sensitivity")))
			return
		if not event is InputEventMouseMotion:
			return
	if event is InputEventMouseMotion and Input.mouse_mode == Input.MOUSE_MODE_CAPTURED:
		var sens := 0.0022 * float(Settings.get_value("mouse_sensitivity"))
		var inv := -1.0 if Settings.get_value("invert_y") else 1.0
		rotation.y -= event.relative.x * sens
		look_pitch = clampf(look_pitch - event.relative.y * sens * inv, -1.35, 1.25)
		camera.rotation.x = clampf(look_pitch + recoil_pitch, -1.35, 1.25)
		hero.look_delta += event.relative
	elif event is InputEventMouseButton and event.pressed and Input.mouse_mode == Input.MOUSE_MODE_CAPTURED:
		if event.button_index == MOUSE_BUTTON_LEFT:
			_fire()
	elif event is InputEventKey and event.pressed and not event.echo:
		if event.keycode == KEY_ESCAPE:
			get_viewport().set_input_as_handled()
			pause_requested.emit()
		elif event.keycode == KEY_R:
			_reload()
		elif event.keycode == KEY_T:
			drink_tonic()
		elif event.keycode == KEY_F:
			hero.request_fan()
		elif event.keycode == KEY_V:
			hero.request_inspect()
		elif event.keycode == KEY_Q:
			hero.request_whip()
		elif event.is_action_pressed("quickstep") and mount == null:
			_dash()

var _lean_t := 0.0
var kept := 0                  # how often that was needed
var _stood := Vector3.INF      # where he was at the end of the last step on his own feet

## Blows, shoves and crowds move him from outside. Whatever did it, he never comes out behind a wall.
func _keep_inside() -> void:
	if _stood != Vector3.INF:
		var way := global_position - _stood
		if way.length_squared() > 0.0004 and way.length() < 1.6:
			var up := Vector3(0, 0.95, 0)
			var q := PhysicsRayQueryParameters3D.create(_stood + up, global_position + up + Vector3(way.x, 0, way.z).normalized() * 0.08, 1, [get_rid()])
			var hit := get_world_3d().direct_space_state.intersect_ray(q)
			if not hit.is_empty() and hit.collider is StaticBody3D:
				global_position = _stood
				velocity = Vector3(0, minf(velocity.y, 0.0), 0)
				kept += 1
	_stood = global_position


func _physics_process(delta: float) -> void:
	if not active or mount or body.busy() or is_instance_valid(study):
		_stood = Vector3.INF
	if not active:
		return
	parry_timer = maxf(0.0, parry_timer - delta)
	dash_timer = maxf(0.0, dash_timer - delta)
	dash_cooldown = maxf(0.0, dash_cooldown - delta)
	fire_cooldown = maxf(0.0, fire_cooldown - delta)
	hurt_cooldown = maxf(0.0, hurt_cooldown - delta)
	gun_recoil = move_toward(gun_recoil, 0.0, delta * 0.9)
	camera_shake = move_toward(camera_shake, 0.0, delta * 0.55)
	_tick_drink(delta)

	if is_instance_valid(study):
		motion_time += delta
		velocity = Vector3.ZERO
		hero.move_speed = 0.0
		hero.sprinting = false
		hero.want_ads = false
		_update_heartbeat(delta)
		return
	if body.busy():
		motion_time += delta
		body.tick(delta)
		_update_heartbeat(delta)
		return
	if mount:
		_ride(delta)
		return
	var move_input := Input.get_vector("move_left", "move_right", "move_forward", "move_back")
	var wish_dir := (transform.basis * Vector3(move_input.x, 0.0, move_input.y)).normalized()
	var want_sprint := (Input.is_action_pressed("sprint") if InputMap.has_action("sprint") else Input.is_key_pressed(KEY_SHIFT)) \
		and move_input.y < -0.15 and is_on_floor() and not hero.want_ads and not _exhausted and stamina > 0.0 and dash_timer <= 0.0
	if want_sprint:
		stamina = maxf(0.0, stamina - 18.0 * delta)
		_stamina_delay = 0.65
		if stamina <= 0.0:
			_exhausted = true
		stamina_changed.emit(stamina, MAX_STAMINA)
	else:
		_stamina_delay = maxf(0.0, _stamina_delay - delta)
		if _stamina_delay <= 0.0 and stamina < MAX_STAMINA:
			stamina = minf(MAX_STAMINA, stamina + 28.0 * delta)
			if _exhausted and stamina >= 22.0:
				_exhausted = false
			stamina_changed.emit(stamina, MAX_STAMINA)
	_sprint_blend = move_toward(_sprint_blend, 1.0 if want_sprint else 0.0, delta * 6.5)
	var speed := lerpf(WALK_SPEED, SPRINT_SPEED, _sprint_blend)
	if hero.ads > 0.5:
		speed = WALK_SPEED * 0.62
	if Pad.on and wish_dir != Vector3.ZERO:      # a stick pushed half way is a slow walk
		speed *= clampf(move_input.length() * 1.05, 0.35, 1.0)
	if dash_timer > 0.0:
		var dd := wish_dir if wish_dir.length_squared() > 0.01 else transform.basis.z
		velocity.x = dd.x * 14.5
		velocity.z = dd.z * 14.5
	else:
		var accel := (28.0 if wish_dir.length_squared() > 0.01 else 24.0) if is_on_floor() else 8.0
		velocity.x = move_toward(velocity.x, wish_dir.x * speed, accel * delta)
		velocity.z = move_toward(velocity.z, wish_dir.z * speed, accel * delta)

	if is_on_floor():
		_ground_y = global_position.y
		if not _was_on_floor and _last_air_vy < -3.0:
			_land_vel = clampf(_last_air_vy * 0.025, -0.35, -0.05)
		if Input.is_key_pressed(KEY_SPACE):
			if _ledge_ahead():
				return
			velocity.y = 6.2
		else:
			velocity.y = 0.0
	else:
		if velocity.y < 2.5 and _ledge_ahead(true):      # a jump that falls just short: he catches the edge
			return
		velocity.y -= GRAVITY * delta
		_last_air_vy = velocity.y
	_was_on_floor = is_on_floor()
	move_and_slide()
	_keep_inside()
	var leaning: Node = null
	if move_input.length() > 0.3:
		for i in get_slide_collision_count():
			var c := get_slide_collision(i)
			if c.get_collider() is CharacterBody3D and c.get_collider().has_method("give_way") and c.get_normal().dot(wish_dir) < -0.2:
				leaning = c.get_collider()
	_lean_t = _lean_t + delta if leaning else 0.0
	if _lean_t > 0.35:            # a hand on his flank and he steps over
		leaning.give_way(wish_dir, delta)
	motion_time += delta
	_land_vel += -_land_dip * 140.0 * delta - _land_vel * 14.0 * delta
	_land_dip += _land_vel * delta
	recoil_pitch = move_toward(recoil_pitch, 0.0, delta * 0.72)
	camera.rotation.x = clampf(look_pitch + recoil_pitch, -1.35, 1.25)
	var planar_speed := Vector2(velocity.x, velocity.z).length()
	var bob_enabled := bool(Settings.get_value("head_bob")) and is_on_floor() and planar_speed > 0.3
	if bob_enabled:
		var bob_freq := lerpf(9.0, 13.5, _sprint_blend)
		_bob_phase += delta * bob_freq * clampf(planar_speed / WALK_SPEED, 0.5, 1.4)
	var bob_amp := lerpf(0.014, 0.032, _sprint_blend) if bob_enabled else 0.0
	var bob_sway := sin(_bob_phase * 0.5) * lerpf(0.005, 0.012, _sprint_blend) if bob_enabled else 0.0
	camera.position.x = bob_sway + sin(motion_time * 31.0) * camera_shake * 0.035
	camera.position.y = 1.62 + absf(sin(_bob_phase)) * bob_amp + _land_dip + cos(motion_time * 37.0) * camera_shake * 0.045
	camera.rotation.z = sin(motion_time * 29.0) * camera_shake * 0.10 + (bob_sway * -0.9 if bob_enabled else 0.0)
	var sprinting := _sprint_blend > 0.35 and planar_speed > WALK_SPEED * 0.85
	hero.move_speed = planar_speed
	hero.sprinting = sprinting or drink_left > 0.0
	hero.grounded = is_on_floor()
	hero.want_ads = Input.is_mouse_button_pressed(MOUSE_BUTTON_RIGHT) and Input.mouse_mode == Input.MOUSE_MODE_CAPTURED
	var base_fov := float(Settings.get_value("fov"))
	camera.fov = lerpf(base_fov + _sprint_blend * 7.5, base_fov * 0.80, hero.ads)
	reloading = hero.is_reloading()
	if is_on_floor() and planar_speed > 1.0:
		footstep_distance += planar_speed * delta
		var step_spacing := lerpf(1.38, 1.05, _sprint_blend)
		if footstep_distance >= step_spacing:
			footstep_distance = 0.0
			var fs := sfx_players.get("footstep") as AudioStreamPlayer
			if fs:
				fs.stream = {"stone": _stone_steps, "wood": _wood_steps}.get(_surface(), _dust_steps)
				fs.volume_db = lerpf(-7.0, -3.5, _sprint_blend)
			_play_sfx("footstep", lerpf(0.94, 1.02, _sprint_blend), lerpf(1.06, 1.16, _sprint_blend))
	_update_heartbeat(delta)

func _ride(delta: float) -> void:
	global_position = mount.call("saddle_position")
	velocity = Vector3.ZERO
	motion_time += delta
	# Carry horse steering delta yaw onto the rider so mouse stays free to aim 360°.
	var turn_delta: float = float(mount.get("last_turn_delta"))
	rotation.y += turn_delta
	recoil_pitch = move_toward(recoil_pitch, 0.0, delta * 0.72)
	camera.rotation.x = clampf(look_pitch + recoil_pitch, -1.35, 1.25)
	var spd := absf(float(mount.get("speed")))
	var gallop := clampf((spd - 6.0) / 8.5, 0.0, 1.0)
	var turn_vel := float(mount.get("turn_vel"))
	# He goes where the saddle goes, less what his back takes up.
	var sway: Vector3 = mount.call("seat_sway", delta) * (0.62 if bool(Settings.get_value("head_bob")) else 0.25) * HorseGear.stat("steady", 1.0)
	var target_y := BodyMove.RIDE_EYE.y - Horse.SADDLE.y + sway.y
	_ride_cam_y = lerpf(_ride_cam_y, target_y, minf(1.0, delta * 14.0))
	_ride_roll = lerpf(_ride_roll, clampf(turn_vel * 0.025, -0.045, 0.045), minf(1.0, delta * 8.0))
	var land_dip: float = float(mount.get("land_bump"))
	camera.position.x = lerpf(camera.position.x, sway.x * 0.6, minf(1.0, delta * 10.0)) + sin(motion_time * 31.0) * camera_shake * 0.035
	camera.position.y = _ride_cam_y - land_dip + cos(motion_time * 37.0) * camera_shake * 0.045
	camera.rotation.z = _ride_roll + sin(motion_time * 29.0) * camera_shake * 0.10
	hero.move_speed = minf(spd, WALK_SPEED) * 0.4
	hero.ride_sway = Vector3(sway.x, sway.y, 0.0) * 0.55
	hero.sprinting = false
	hero.grounded = true
	hero.want_ads = Input.is_mouse_button_pressed(MOUSE_BUTTON_RIGHT) and Input.mouse_mode == Input.MOUSE_MODE_CAPTURED
	var base_fov := float(Settings.get_value("fov"))
	camera.fov = lerpf(base_fov + gallop * 8.0, base_fov * 0.80, hero.ads)
	reloading = hero.is_reloading()
	body.ride(mount)
	_update_heartbeat(delta)
	# A blanket under him and nobody shooting: he comes back a little at a time.
	_mend += delta
	if hurt_cooldown > 0.0:
		_mend = -7.0
	elif _mend > 0.8 and health > 0 and health < int(HorseGear.stat("mend", 0.0)):
		_mend = 0.0
		restore_health(1)

var _mend := 0.0


## Something to climb straight in front of him, knee to chest high, with room to stand on it or just
## past it: up he goes. True if he has started.
var _ground_y := 0.0          # where he last stood: no climbing the side of a house jump by jump

func _ledge_ahead(air := false) -> bool:
	var ahead := -global_basis.z
	if Input.get_vector("move_left", "move_right", "move_forward", "move_back").y > -0.3 or dash_timer > 0.0:
		return false
	var space := get_world_3d().direct_space_state
	var feet := global_position
	var ex := [get_rid()]
	var ray := func(a: Vector3, b: Vector3) -> Dictionary:
		var q := PhysicsRayQueryParameters3D.create(a, b, 3)      # 2: the rails that keep him in a level
		q.exclude = ex
		return space.intersect_ray(q)
	var knee := Vector3(0, 0.18 if air else 0.52, 0)
	var face: Dictionary = ray.call(feet + knee, feet + knee + ahead * (0.62 if air else 0.95))
	if face.is_empty() or absf(face.normal.y) > 0.4 or face.normal.dot(ahead) > -0.55:
		return false
	if (face.collider as Node).has_meta("no_climb") or not (face.collider is StaticBody3D):
		return false
	var past: Vector3 = face.position + ahead * 0.10
	var lip: Dictionary = ray.call(Vector3(past.x, feet.y + 1.55, past.z), Vector3(past.x, feet.y + (0.15 if air else 0.40), past.z))
	if lip.is_empty() or lip.normal.y < 0.7 or lip.position.y - _ground_y > 1.80 or (lip.collider as Node).has_meta("no_climb"):
		return false
	var room := PhysicsShapeQueryParameters3D.new()
	var cap := CapsuleShape3D.new()
	cap.radius = 0.32
	cap.height = 1.6
	room.shape = cap
	room.exclude = ex
	room.collision_mask = 3
	for d: float in [1.05, 0.52]:          # over it if it is thin, else onto it
		var at: Vector3 = face.position + ahead * d
		var land: Dictionary = ray.call(Vector3(at.x, lip.position.y + 0.5, at.z), Vector3(at.x, feet.y - 0.6, at.z))
		if land.is_empty() or land.normal.y < 0.7 or land.position.y - _ground_y > 1.80 or land.position.y - feet.y > 1.60 or feet.y - land.position.y > 1.25 or (land.collider as Node).has_meta("no_climb"):
			continue
		room.transform = Transform3D(Basis(), land.position + Vector3(0, 0.95, 0))
		if not space.intersect_shape(room, 1).is_empty():
			continue
		var over: Dictionary = ray.call(lip.position + Vector3(0, 0.75, 0), Vector3(at.x, lip.position.y + 0.75, at.z))
		if not over.is_empty():
			continue
		body.vault(lip.position, land.position)
		return true
	return false


func reset_view() -> void:
	body.cancel()
	rotation = Vector3.ZERO
	camera.rotation = Vector3.ZERO
	camera.position.y = 1.62
	look_pitch = 0.0
	recoil_pitch = 0.0
	gun_recoil = 0.0
	camera_shake = 0.0
	camera.position.x = 0.0
	camera.rotation.z = 0.0
	footstep_distance = 0.0

func _build_revolver() -> void:
	# The Colt is the hero: scanned SAA split into working parts, held by gloved IK arms.
	hero = HeroRevolver.new()
	hero.camera = camera
	hero.collision_exclude = self
	hero.reserve_provider = _take_round
	camera.add_child(hero)
	gun_root = hero
	hero.chambers_changed.connect(func(live: int):
		clip_ammo = live
		ammo_changed.emit(clip_ammo, reserve_ammo)
	)
	hero.discharged.connect(_on_discharged)
	hero.struck.connect(_on_struck)
	clip_ammo = hero.live_count()


var wheel: AmmoWheel

func _open_wheel() -> void:
	if wheel == null:
		wheel = AmmoWheel.new()
		wheel.holder = self
		var layer := CanvasLayer.new()
		layer.layer = 6
		add_child(layer)
		layer.add_child(wheel)
		wheel.picked.connect(func(kind: String) -> void: hero.request_load(kind))
	wheel.show_wheel(hero.next_kind())


## A live round taken out of the drum goes back where it came from.
func put_back(kind: String) -> void:
	if kind == "belt":
		reserve_ammo += 1
	else:
		Cartridges.add(kind, 1)


func has_reserve() -> bool:
	return reserve_ammo > 0


func _take_round() -> bool:
	if reserve_ammo <= 0:
		return false
	reserve_ammo -= 1
	return true


func _tune_revolver_materials(revolver: Node3D) -> void:
	for node in revolver.find_children("*", "MeshInstance3D", true, false):
		var mesh_instance := node as MeshInstance3D
		if mesh_instance.mesh == null:
			continue
		for surface_index in range(mesh_instance.mesh.get_surface_count()):
			var source := mesh_instance.get_active_material(surface_index) as StandardMaterial3D
			if source == null:
				continue
			var material_name := (source.resource_name + " " + mesh_instance.name).to_lower()
			if material_name.contains("walnut") or material_name.contains("grip"):
				var walnut_tuned := source.duplicate() as StandardMaterial3D
				walnut_tuned.albedo_texture = REVOLVER_WALNUT_ALBEDO
				walnut_tuned.albedo_color = Color(0.82, 0.78, 0.72)
				walnut_tuned.metallic = 0.0
				walnut_tuned.roughness = 0.38
				mesh_instance.set_surface_override_material(surface_index, walnut_tuned)
			elif material_name.contains("brass") or (source.metallic > 0.5 and source.albedo_color.r > 0.25 and source.albedo_color.g < 0.40 and source.albedo_color.b < 0.20):
				var brass_tuned := source.duplicate() as StandardMaterial3D
				brass_tuned.metallic = 0.58
				brass_tuned.roughness = 0.34
				mesh_instance.set_surface_override_material(surface_index, brass_tuned)
			elif source.metallic > 0.5 or material_name.contains("steel") or material_name.contains("iron"):
				var metal_tuned := source.duplicate() as StandardMaterial3D
				var forged_metal := material_name.contains("forged") or material_name.contains("shroud") or material_name.contains("receiver")
				metal_tuned.albedo_texture = REVOLVER_STEEL_ALBEDO
				metal_tuned.albedo_color = Color(0.84, 0.87, 0.90)
				metal_tuned.metallic = 0.68 if forged_metal else 0.62
				metal_tuned.roughness = 0.39 if forged_metal else 0.36
				mesh_instance.set_surface_override_material(surface_index, metal_tuned)

## Snow underfoot in place of dust, for as long as this level lasts.
func set_snow(on: bool) -> void:
	var pool := _step_pool(["step_snow_0", "step_snow_1", "step_snow_2", "step_snow_3", "step_snow_4", "step_snow_5"] if on else DUST_STEPS)
	if sfx_players.has("footstep") and (sfx_players["footstep"] as AudioStreamPlayer).stream == _dust_steps:
		(sfx_players["footstep"] as AudioStreamPlayer).stream = pool
	_dust_steps = pool


func _step_pool(names: Array) -> AudioStreamRandomizer:
	var r := AudioStreamRandomizer.new()
	r.random_pitch = 1.0
	r.random_volume_offset_db = 2.0
	for n in names:
		r.add_stream(-1, load("res://audio/sfx/%s.wav" % n))
	return r

## True when standing on wood: porches, plank floors, sleepers, steps.
## What is under his boots: "stone", "wood" or "" for open ground.
func _surface() -> String:
	for i in get_slide_collision_count():
		var c := get_slide_collision(i)
		if c.get_normal().y < 0.6:
			continue
		var n := c.get_collider() as Node
		var path := ""
		while n != null and path.length() < 200:
			path += String(n.name).to_lower() + "/"
			n = n.get_parent()
			if n is Window:
				break
		for k in ["stone", "crypt", "flagstone", "brick", "pavement", "slab", "masonry"]:
			if path.contains(k):
				return "stone"
		for k in ["plank", "porch", "floor", "deck", "sleeper", "step", "boardwalk", "stage", "bridge"]:
			if path.contains(k):
				return "wood"
		return ""
	return ""

func _update_heartbeat(delta: float) -> void:
	if _heartbeat == null:
		return
	var want := clampf((45.0 - float(health)) / 30.0, 0.0, 1.0) if health > 0 else 0.0
	var vol := lerpf(-40.0, -4.0, want)
	_heartbeat.volume_db = move_toward(_heartbeat.volume_db, vol, 30.0 * delta)
	if want > 0.0 and not _heartbeat.playing:
		_heartbeat.play()
	elif want <= 0.0 and _heartbeat.playing and _heartbeat.volume_db <= -39.0:
		_heartbeat.stop()

func _build_audio() -> void:
	_dust_steps = _step_pool(DUST_STEPS)
	_wood_steps = _step_pool(WOOD_STEPS)
	_stone_steps = _step_pool(["step_stone_0", "step_stone_1", "step_stone_2", "step_stone_3", "step_stone_4", "step_stone_5"])
	_heartbeat = AudioStreamPlayer.new()
	_heartbeat.name = "Heartbeat"
	var hb_stream = HEARTBEAT_SFX.duplicate()
	if hb_stream is AudioStreamWAV:
		var w := hb_stream as AudioStreamWAV
		w.loop_mode = AudioStreamWAV.LOOP_FORWARD
		w.loop_begin = 0
		w.loop_end = int(w.get_length() * w.mix_rate)
	_heartbeat.stream = hb_stream
	_heartbeat.volume_db = -40.0
	_heartbeat.bus = "SFX"
	add_child(_heartbeat)
	var streams := {
		"parry": PARRY_SFX,
		"drink": DRINK_SFX,
		"headshot": HEADSHOT_SFX,
		"dash": DASH_SFX,
		"footstep": _step_pool(DUST_STEPS),
		"hurt": HURT_SFX
	}
	for key in streams:
		var sound := AudioStreamPlayer.new()
		sound.name = "SFX_" + key
		sound.stream = streams[key]
		sound.volume_db = {"footstep": -6.0, "drink": 3.0, "headshot": 2.0}.get(key, -3.0)
		sound.bus = "SFX"
		add_child(sound)
		sfx_players[key] = sound

func _build_damage_overlay() -> void:
	var layer := CanvasLayer.new()
	layer.name = "DamageFeedback"
	layer.layer = 8
	add_child(layer)
	damage_overlay = ColorRect.new()
	damage_overlay.name = "DamageVignette"
	damage_overlay.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	damage_overlay.color = Color(0.52, 0.025, 0.012, 0.0)
	damage_overlay.mouse_filter = Control.MOUSE_FILTER_IGNORE
	layer.add_child(damage_overlay)

func _play_sfx(key: String, pitch_min: float = 0.97, pitch_max: float = 1.03) -> void:
	var sound := sfx_players.get(key) as AudioStreamPlayer
	if sound == null:
		return
	sound.pitch_scale = _rng.randf_range(pitch_min, pitch_max)
	sound.play()

func play_parry_success() -> void:
	_play_sfx("parry", 0.96, 1.04)

## A swallow of Wren's bitters. It takes both hands and a moment, so pick the moment.
func drink_tonic() -> void:
	if tonics <= 0 or drink_left > 0.0 or health <= 0 or health >= MAX_HEALTH:
		return
	if hero.is_reloading():
		_drink_next = true   # both hands are busy: he drinks as soon as the gate shuts
		return
	_drink_next = false
	drink_left = DRINK_TIME
	hero.drink(PropKit.make("tonic_bottle", PropKit.COMBAT))
	get_tree().create_timer(TonicSwig.POP - 0.02, false).timeout.connect(func() -> void:
		if drink_left > 0.0:
			_play_sfx("drink", 0.98, 1.02))
	tonics_changed.emit(tonics, 1.0)


## Three in the coat, and what the saddlebags hold.
static func tonics_most() -> int:
	return MAX_TONICS + int(HorseGear.stat("tonics", 0.0))


func add_tonic(n := 1) -> bool:
	if tonics >= tonics_most():
		return false
	tonics = mini(tonics_most(), tonics + n)
	tonics_changed.emit(tonics, 0.0)
	return true


func _tick_drink(delta: float) -> void:
	if _drink_next and not hero.is_reloading():
		_drink_next = false
		drink_tonic()
	if drink_left <= 0.0:
		return
	drink_left = maxf(0.0, drink_left - delta)
	if drink_left <= 0.0:
		tonics -= 1
		restore_health(TONIC_HEAL)
	tonics_changed.emit(tonics, drink_left / DRINK_TIME)


func _fire() -> void:
	if drink_left > 0.0:
		return
	hero.request_fire()


func _on_discharged(spread_deg: float, damage: int) -> void:
	var kick := (0.05 if hero.ads > 0.5 else 0.075) * ColtKit.stat("recoil")
	if mount:
		kick *= HorseGear.stat("kick", 1.0)
		spread_deg *= HorseGear.stat("steady", 1.0)
	recoil_pitch = maxf(recoil_pitch - kick, -0.24)
	camera_shake = maxf(camera_shake, 0.05)
	var from := camera.global_position
	var forward := -camera.global_basis.z
	if spread_deg > 0.0:
		var r := deg_to_rad(spread_deg) * sqrt(_rng.randf())
		var a := _rng.randf() * TAU
		forward = (forward + camera.global_basis.x * sin(r) * cos(a) + camera.global_basis.y * sin(r) * sin(a)).normalized()
	var kind := hero.fired_kind
	if kind == "salt":
		var caught := Cartridges.salt(get_tree().current_scene, from, forward)
		for e in caught:
			enemy_hit_confirmed.emit(bool(e.get("dead")), false)
		Vfx.salt_cone(get_tree().current_scene, hero.muzzle_position(), forward)
	var to := from + forward * (11.0 if kind == "salt" else 90.0)
	var query := PhysicsRayQueryParameters3D.create(from, to)
	var skip: Array[RID] = [get_rid()]
	if mount:
		skip.append((mount as CollisionObject3D).get_rid())
	query.collide_with_areas = false
	query.collision_mask = 0xFFFFFFFF & ~(2 | 128)     # not the rails that stop people, nor spent brass in the air
	var tracer_end := from + forward * 30.0
	for pass_n in (4 if kind == "silver" else 1):
		query.exclude = skip
		var hit := AutoCollide.line_of_fire(get_world_3d().direct_space_state, query)
		if hit.is_empty():
			break
		tracer_end = hit.position
		var target = hit.get("collider")
		var is_enemy: bool = target is Node and target.is_in_group("enemy")
		if kind == "powder":
			for e in Cartridges.burst(get_tree().current_scene, hit.position + hit.normal * 0.15, self):
				enemy_hit_confirmed.emit(bool(e.get("dead")), false)
			for t in get_tree().get_nodes_in_group("shootable"):
				if t is Node3D and t.global_position.distance_to(hit.position) < 3.6 and t.has_meta("on_shot") and t != target:
					(t.get_meta("on_shot") as Callable).call(hit.position)
		elif is_enemy and kind != "salt":
			_wound(target, damage * (1.6 if kind == "silver" else 1.0), from, forward, hit.position)
		if target is Node and target.has_meta("on_shot"):
			(target.get_meta("on_shot") as Callable).call(hit.position)
		if kind != "powder":
			if not is_enemy or kind == "salt" or not target.has_method("take_shot"):     # the dead show their own
				Vfx.impact(get_tree().current_scene, hit.position, hit.normal, "flesh" if is_enemy else Vfx.surface_of(target))
		if not is_enemy:
			break
		skip.append(hit.rid)
	_spawn_tracer(hero.muzzle_position(), tracer_end)


func _wound(target: Node, harm: float, from: Vector3, forward: Vector3, at: Vector3) -> void:
	if from.distance_to(at) > 14.0:
		harm *= ColtKit.stat("far")
	if not (String(target.get("archetype")) in ["husk", "choir"]):
		harm *= ColtKit.stat("boss")
	var zone: String = target.take_shot(int(round(harm)), from, forward, at, hero.fired_kind) if target.has_method("take_shot") else "body"
	enemy_hit_confirmed.emit(bool(target.get("dead")), zone == "head")
	if ColtKit.stat("burn") > 0.0 and not bool(target.get("dead")):
		_burn(target)


## The barrel across the jaw. Two or three of these put a husk down, so an empty gun is never the end;
## a boss hardly feels it unless it turns his swing.
func _on_struck() -> void:
	var best: Node3D = null
	var near := 2.3
	var eye := camera.global_position
	for e in get_tree().get_nodes_in_group("enemy"):
		if not (e is Node3D) or bool(e.get("dead")) or not e.visible:
			continue
		var to: Vector3 = e.global_position + Vector3(0, 1.3, 0) - eye
		var flat := Vector2(to.x, to.z).length()
		var fwd := -camera.global_basis.z
		if flat < near and absf(to.y) < 1.6 and Vector2(to.x, to.z).normalized().dot(Vector2(fwd.x, fwd.z).normalized()) > 0.45:
			near = flat
			best = e
	if best == null:
		return
	var husk := String(best.get("archetype")) in ["husk", "choir"]
	best.take_blow(int((34 if husk else 8) * ColtKit.stat("whip")), eye, "whip")
	camera_shake = maxf(camera_shake, 0.12)
	enemy_hit_confirmed.emit(bool(best.get("dead")), false)


## Cinder rounds: three seconds of burning, a tick of damage every second.
func _burn(target: Node) -> void:
	var one := target.get_instance_id()
	for k in 3:
		get_tree().create_timer(1.0 + k, false).timeout.connect(func():
			var hit := instance_from_id(one) as Node if is_instance_id_valid(one) else null
			if hit != null and not bool(hit.get("dead")):
				hit.take_damage(4)
				if hit is Node3D:
					Vfx.impact(get_tree().current_scene, (hit as Node3D).global_position + Vector3(0, 1.2, 0), Vector3.UP, "flesh"))


static var _tracer_mesh: BoxMesh
static var _tracer_mat: StandardMaterial3D

func _spawn_tracer(start: Vector3, finish: Vector3) -> void:
	var distance := start.distance_to(finish)
	if distance < 0.2:
		return
	var dir := (finish - start) / distance
	if _tracer_mesh == null:
		_tracer_mesh = BoxMesh.new()
		_tracer_mesh.size = Vector3(0.012, 0.012, 1.45)
	if _tracer_mat == null:
		_tracer_mat = StandardMaterial3D.new()
		_tracer_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		_tracer_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		_tracer_mat.albedo_color = Color(1.0, 0.62, 0.25, 0.92)
		_tracer_mat.emission_enabled = true
		_tracer_mat.emission = Color(1.0, 0.36, 0.06)
		_tracer_mat.emission_energy_multiplier = 2.6
	var tracer := MeshInstance3D.new()
	tracer.name = "Revolver tracer"
	tracer.mesh = _tracer_mesh
	tracer.material_override = _tracer_mat
	tracer.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	get_tree().current_scene.add_child(tracer)
	var up := Vector3.UP if absf(dir.dot(Vector3.UP)) < 0.98 else Vector3.RIGHT
	tracer.global_position = start + dir * minf(0.72, distance * 0.5)
	tracer.look_at(finish + dir, up)
	var end_pos := finish - dir * minf(0.72, distance * 0.5)
	var tw := create_tween()
	tw.tween_property(tracer, "global_position", end_pos, clampf(distance / 280.0, 0.025, 0.065))
	tw.tween_callback(tracer.queue_free)

func _reload() -> void:
	hero.request_reload()
	if hero.busy == "reload" and randf() < 0.4 and _enemy_near(12.0):
		var scene := get_tree().current_scene
		if scene and scene.has_method("eli_says"):
			scene.eli_says("eli_reload")

func _enemy_near(radius: float) -> bool:
	for e in get_tree().get_nodes_in_group("enemy"):
		if e.get("active") and not e.get("dead") and global_position.distance_to(e.global_position) < radius:
			return true
	return false

## Cartridges lying about: how many there are goes by the difficulty. Returns what was picked up.
func find_cartridges(amount: int) -> int:
	amount = maxi(1, roundi(amount * Settings.by_difficulty(Settings.CARTRIDGES)))
	add_reserve(amount)
	return amount

func add_reserve(amount: int) -> void:
	reserve_ammo += amount
	ammo_changed.emit(clip_ammo, reserve_ammo)

func take_damage(amount: int) -> void:
	if hurt_cooldown > 0.0 or health <= 0:
		return
	if amount < 900:      # a fall under the wheels is a fall under the wheels
		amount = maxi(1, roundi(amount * Settings.by_difficulty(Settings.DAMAGE_TAKEN)))
	hurt_cooldown = 0.65
	body.knock_loose()
	if drink_left > 0.0:
		hero.knock_bottle()
		(sfx_players["drink"] as AudioStreamPlayer).stop()
	drink_left = 0.0     # a blow knocks the bottle down; the tonic itself is not lost
	tonics_changed.emit(tonics, 0.0)
	health = maxi(0, health - amount)
	var pf = get_parent().get("post_fx")
	if pf:
		pf.hurt_pulse(0.35 + amount * 0.02)
	camera_shake = 0.18
	_play_sfx("hurt", 0.94, 1.06)
	if damage_tween and damage_tween.is_running():
		damage_tween.kill()
	damage_overlay.color = Color(0.52, 0.025, 0.012, 0.26)
	damage_tween = create_tween()
	damage_tween.tween_property(damage_overlay, "color", Color(0.52, 0.025, 0.012, 0.0), 0.46).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
	health_changed.emit(health, MAX_HEALTH)
	if health == 0:
		active = false
		if _heartbeat and _heartbeat.playing:
			_heartbeat.stop()
			_heartbeat.volume_db = -40.0
		Input.mouse_mode = Input.MOUSE_MODE_VISIBLE

func restore_health(amount: int) -> void:
	health = mini(MAX_HEALTH, health + amount)
	health_changed.emit(health, MAX_HEALTH)

func is_parrying() -> bool:
	return hero.is_parrying()

func _dash() -> void:
	if dash_cooldown > 0.0 or _exhausted or stamina < 22.0:
		return
	stamina = maxf(0.0, stamina - 22.0)
	_stamina_delay = 0.65
	if stamina <= 0.0:
		_exhausted = true
	stamina_changed.emit(stamina, MAX_STAMINA)
	dash_cooldown = 0.95
	dash_timer = 0.22
	_play_sfx("dash", 0.96, 1.04)

func revive() -> void:
	body.cancel()
	health = MAX_HEALTH
	stamina = MAX_STAMINA
	_exhausted = false
	_sprint_blend = 0.0
	reserve_ammo = 24
	hero.reset_full()
	clip_ammo = hero.live_count()
	reloading = false
	health_changed.emit(health, MAX_HEALTH)
	stamina_changed.emit(stamina, MAX_STAMINA)
	ammo_changed.emit(clip_ammo, reserve_ammo)
