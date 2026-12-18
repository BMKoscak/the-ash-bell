extends CharacterBody3D

signal health_changed(current: int, maximum: int)
signal ammo_changed(clip: int, reserve: int)
signal pause_requested
signal enemy_hit_confirmed(killed: bool)

const MAX_HEALTH := 100
const CLIP_SIZE := 6
const WALK_SPEED := 5.2
const SPRINT_SPEED := 8.0
const GRAVITY := 22.0
const REVOLVER_WALNUT_ALBEDO = preload("res://assets/textures/revolver_walnut_albedo.jpg")
const REVOLVER_STEEL_ALBEDO = preload("res://assets/textures/revolver_steel_albedo.jpg")
const SHOT_SFX = preload("res://audio/sfx/revolver_shot.wav")
const RELOAD_SFX = preload("res://audio/sfx/revolver_reload.wav")
const PARRY_SFX = preload("res://audio/sfx/parry_clang.wav")
const DASH_SFX = preload("res://audio/sfx/quickstep_whoosh.wav")
const DUST_STEPS := ["step_dust_0", "step_dust_1", "step_dust_2", "step_dust_3", "step_dust_4", "step_dust_5"]
const WOOD_STEPS := ["step_wood_0", "step_wood_1", "step_wood_2", "step_wood_3", "step_wood_4"]
const HEARTBEAT_SFX = preload("res://audio/sfx/heartbeat_low.wav")
var _heartbeat: AudioStreamPlayer
var _dust_steps: AudioStreamRandomizer
var _wood_steps: AudioStreamRandomizer
const HURT_SFX = preload("res://audio/sfx/player_hurt.wav")

var health := MAX_HEALTH
var clip_ammo := CLIP_SIZE
var reserve_ammo := 24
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
	_rng.randomize()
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
	_build_audio()
	_build_damage_overlay()
	health_changed.emit(health, MAX_HEALTH)
	ammo_changed.emit(clip_ammo, reserve_ammo)

func apply_settings() -> void:
	if camera:
		camera.fov = float(Settings.get_value("fov"))

var mount: Node3D = null     # the horse while riding
var _collider: CollisionShape3D

func set_mount(h: Node3D) -> void:
	mount = h
	velocity = Vector3.ZERO
	if _collider:
		_collider.disabled = h != null


func set_active(value: bool) -> void:
	active = value
	if not value:
		velocity = Vector3.ZERO

func _unhandled_input(event: InputEvent) -> void:
	if not active:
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
		elif event.keycode == KEY_F:
			hero.request_fan()
		elif event.keycode == KEY_V:
			hero.request_inspect()
		elif event.keycode == KEY_Q:
			hero.request_whip()
		elif event.keycode == KEY_SHIFT and mount == null:
			_dash()

func _physics_process(delta: float) -> void:
	if not active:
		return
	parry_timer = maxf(0.0, parry_timer - delta)
	dash_timer = maxf(0.0, dash_timer - delta)
	dash_cooldown = maxf(0.0, dash_cooldown - delta)
	fire_cooldown = maxf(0.0, fire_cooldown - delta)
	hurt_cooldown = maxf(0.0, hurt_cooldown - delta)
	gun_recoil = move_toward(gun_recoil, 0.0, delta * 0.9)
	camera_shake = move_toward(camera_shake, 0.0, delta * 0.55)

	if mount:
		_ride(delta)
		return
	var move_input := Input.get_vector("move_left", "move_right", "move_forward", "move_back")
	var wish_dir := (transform.basis * Vector3(move_input.x, 0.0, move_input.y)).normalized()
	var speed := SPRINT_SPEED if Input.is_key_pressed(KEY_SHIFT) else WALK_SPEED
	if hero.ads > 0.5:
		speed = WALK_SPEED * 0.62
	if dash_timer > 0.0:
		velocity.x = wish_dir.x * 15.0
		velocity.z = wish_dir.z * 15.0
	else:
		velocity.x = wish_dir.x * speed
		velocity.z = wish_dir.z * speed

	if is_on_floor():
		if Input.is_key_pressed(KEY_SPACE):
			velocity.y = 6.1
		else:
			velocity.y = 0.0
	else:
		velocity.y -= GRAVITY * delta
	move_and_slide()
	motion_time += delta
	recoil_pitch = move_toward(recoil_pitch, 0.0, delta * 0.72)
	camera.rotation.x = clampf(look_pitch + recoil_pitch, -1.35, 1.25)
	var planar_speed := Vector2(velocity.x, velocity.z).length()
	var bob := 0.012 if is_on_floor() and planar_speed > 0.25 and Settings.get_value("head_bob") else 0.0
	camera.position.x = sin(motion_time * 31.0) * camera_shake * 0.035
	camera.position.y = 1.62 + absf(sin(motion_time * 9.0)) * bob + cos(motion_time * 37.0) * camera_shake * 0.045
	camera.rotation.z = sin(motion_time * 29.0) * camera_shake * 0.10
	var sprinting := Input.is_key_pressed(KEY_SHIFT) and planar_speed > WALK_SPEED * 0.6
	hero.move_speed = planar_speed
	hero.sprinting = sprinting
	hero.grounded = is_on_floor()
	hero.want_ads = Input.is_mouse_button_pressed(MOUSE_BUTTON_RIGHT) and Input.mouse_mode == Input.MOUSE_MODE_CAPTURED
	var base_fov := float(Settings.get_value("fov"))
	camera.fov = lerpf(base_fov, base_fov * 0.80, hero.ads)
	reloading = hero.is_reloading()
	if is_on_floor() and planar_speed > 1.0:
		footstep_distance += planar_speed * delta
		var step_spacing := 1.08 if planar_speed > WALK_SPEED + 0.35 else 1.34
		if footstep_distance >= step_spacing:
			footstep_distance = 0.0
			var fs := sfx_players.get("footstep") as AudioStreamPlayer
			if fs:
				fs.stream = _wood_steps if _on_planks() else _dust_steps
			_play_sfx("footstep", 0.94, 1.06)
	_update_heartbeat(delta)

func _ride(delta: float) -> void:
	global_position = mount.call("saddle_position")
	velocity = Vector3.ZERO
	motion_time += delta
	recoil_pitch = move_toward(recoil_pitch, 0.0, delta * 0.72)
	camera.rotation.x = clampf(look_pitch + recoil_pitch, -1.35, 1.25)
	var spd := absf(float(mount.get("speed")))
	var gallop := clampf((spd - 6.0) / 7.0, 0.0, 1.0)
	var bounce := 0.02 + gallop * 0.05
	camera.position.x = sin(motion_time * 31.0) * camera_shake * 0.035
	camera.position.y = 1.0 + absf(sin(motion_time * (7.0 + gallop * 6.0))) * bounce * clampf(spd, 0.0, 1.0) + cos(motion_time * 37.0) * camera_shake * 0.045
	camera.rotation.z = sin(motion_time * 29.0) * camera_shake * 0.10
	hero.move_speed = minf(spd, WALK_SPEED)
	hero.sprinting = false
	hero.grounded = true
	hero.want_ads = Input.is_mouse_button_pressed(MOUSE_BUTTON_RIGHT) and Input.mouse_mode == Input.MOUSE_MODE_CAPTURED
	var base_fov := float(Settings.get_value("fov"))
	camera.fov = lerpf(base_fov + gallop * 6.0, base_fov * 0.80, hero.ads)
	reloading = hero.is_reloading()
	_update_heartbeat(delta)


func reset_view() -> void:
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
	clip_ammo = hero.live_count()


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

func _step_pool(names: Array) -> AudioStreamRandomizer:
	var r := AudioStreamRandomizer.new()
	r.random_pitch = 1.0
	r.random_volume_offset_db = 2.0
	for n in names:
		r.add_stream(-1, load("res://audio/sfx/%s.wav" % n))
	return r

## True when standing on wood: porches, plank floors, sleepers, steps.
func _on_planks() -> bool:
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
		for k in ["plank", "porch", "floor", "deck", "sleeper", "step", "boardwalk", "stage", "bridge"]:
			if path.contains(k):
				return true
		return false
	return false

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
	_heartbeat = AudioStreamPlayer.new()
	_heartbeat.name = "Heartbeat"
	_heartbeat.stream = HEARTBEAT_SFX
	_heartbeat.volume_db = -40.0
	_heartbeat.bus = "SFX"
	add_child(_heartbeat)
	if _heartbeat.stream is AudioStreamWAV:
		var w := _heartbeat.stream as AudioStreamWAV
		w.loop_mode = AudioStreamWAV.LOOP_FORWARD
		w.loop_end = int(w.get_length() * w.mix_rate)
	var streams := {
		"shot": SHOT_SFX,
		"reload": RELOAD_SFX,
		"parry": PARRY_SFX,
		"dash": DASH_SFX,
		"footstep": _step_pool(DUST_STEPS),
		"hurt": HURT_SFX
	}
	for key in streams:
		var sound := AudioStreamPlayer.new()
		sound.name = "SFX_" + key
		sound.stream = streams[key]
		sound.volume_db = -3.0 if key != "footstep" else -6.0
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

func _make_gun_box(size: Vector3, pos: Vector3, color: Color) -> MeshInstance3D:
	var mesh_instance := MeshInstance3D.new()
	var box := BoxMesh.new()
	box.size = size
	mesh_instance.mesh = box
	mesh_instance.material_override = _gun_material(color, true)
	mesh_instance.position = pos
	gun_root.add_child(mesh_instance)
	return mesh_instance

func _gun_material(color: Color, metal: bool) -> StandardMaterial3D:
	var material := StandardMaterial3D.new()
	material.albedo_color = color
	material.roughness = 0.30 if metal else 0.82
	material.metallic = 0.76 if metal else 0.04
	return material

func _fire() -> void:
	hero.request_fire()


func _on_discharged(spread_deg: float, damage: int) -> void:
	var kick := (0.05 if hero.ads > 0.5 else 0.075) * (0.7 if Journal.has_upgrade("grips") else 1.0)
	recoil_pitch = maxf(recoil_pitch - kick, -0.24)
	camera_shake = maxf(camera_shake, 0.05)
	var from := camera.global_position
	var forward := -camera.global_basis.z
	if spread_deg > 0.0:
		var r := deg_to_rad(spread_deg) * sqrt(_rng.randf())
		var a := _rng.randf() * TAU
		forward = (forward + camera.global_basis.x * sin(r) * cos(a) + camera.global_basis.y * sin(r) * sin(a)).normalized()
	var to := from + forward * 90.0
	var query := PhysicsRayQueryParameters3D.create(from, to)
	query.exclude = [get_rid()] if mount == null else [get_rid(), (mount as CollisionObject3D).get_rid()]
	query.collide_with_areas = false
	var hit := get_world_3d().direct_space_state.intersect_ray(query)
	var tracer_end := from + forward * 30.0
	if not hit.is_empty():
		tracer_end = hit.position
		var target = hit.get("collider")
		if target is Node and target.is_in_group("enemy"):
			target.take_damage(damage)
			enemy_hit_confirmed.emit(bool(target.get("dead")))
			if Journal.has_upgrade("incendiary") and not bool(target.get("dead")):
				_burn(target)
		var is_enemy: bool = target is Node and target.is_in_group("enemy")
		Vfx.impact(get_tree().current_scene, hit.position, hit.normal, "flesh" if is_enemy else Vfx.surface_of(target))
	_spawn_tracer(hero.muzzle_position(), tracer_end)

## Cinder rounds: three seconds of burning, a tick of damage every second.
func _burn(target: Node) -> void:
	for k in 3:
		get_tree().create_timer(1.0 + k).timeout.connect(func():
			if is_instance_valid(target) and not bool(target.get("dead")):
				target.take_damage(4)
				if target is Node3D:
					Vfx.impact(get_tree().current_scene, (target as Node3D).global_position + Vector3(0, 1.2, 0), Vector3.UP, "flesh"))


func _spawn_tracer(start: Vector3, finish: Vector3) -> void:
	var distance := start.distance_to(finish)
	if distance < 0.1:
		return
	var tracer := MeshInstance3D.new()
	tracer.name = "Short-lived revolver tracer"
	var beam := BoxMesh.new()
	beam.size = Vector3(0.014, 0.014, distance)
	tracer.mesh = beam
	var material := StandardMaterial3D.new()
	material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	material.albedo_color = Color(1.0, 0.45, 0.12, 0.88)
	material.emission_enabled = true
	material.emission = Color(1.0, 0.28, 0.045)
	material.emission_energy_multiplier = 1.7
	tracer.material_override = material
	get_tree().current_scene.add_child(tracer)
	tracer.global_position = (start + finish) * 0.5
	tracer.look_at(finish, Vector3.UP)
	var fade := create_tween()
	fade.tween_property(material, "albedo_color", Color(1.0, 0.45, 0.12, 0.0), 0.075)
	fade.tween_callback(tracer.queue_free)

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

func add_reserve(amount: int) -> void:
	reserve_ammo += amount
	ammo_changed.emit(clip_ammo, reserve_ammo)

func take_damage(amount: int) -> void:
	if hurt_cooldown > 0.0 or health <= 0:
		return
	hurt_cooldown = 0.65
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
		Input.mouse_mode = Input.MOUSE_MODE_VISIBLE

func restore_health(amount: int) -> void:
	health = mini(MAX_HEALTH, health + amount)
	health_changed.emit(health, MAX_HEALTH)

func is_parrying() -> bool:
	return hero.is_parrying()

func _dash() -> void:
	if dash_cooldown > 0.0:
		return
	dash_cooldown = 1.15
	dash_timer = 0.17
	_play_sfx("dash", 0.96, 1.04)

func revive() -> void:
	health = MAX_HEALTH
	reserve_ammo = 24
	hero.reset_full()
	clip_ammo = hero.live_count()
	reloading = false
	health_changed.emit(health, MAX_HEALTH)
	ammo_changed.emit(clip_ammo, reserve_ammo)
