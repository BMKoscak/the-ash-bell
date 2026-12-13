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
const FOOTSTEP_SFX = preload("res://audio/sfx/boots_on_dust.wav")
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
var revolver_cylinder: Node3D
var revolver_hammer: Node3D
var muzzle_flash: MeshInstance3D
var muzzle_light: OmniLight3D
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

	camera = Camera3D.new()
	camera.name = "FirstPersonCamera"
	camera.position.y = 1.62
	camera.fov = float(Settings.get_value("fov"))
	camera.near = 0.05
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
	elif event is InputEventMouseButton and event.pressed and Input.mouse_mode == Input.MOUSE_MODE_CAPTURED:
		if event.button_index == MOUSE_BUTTON_LEFT:
			_fire()
		elif event.button_index == MOUSE_BUTTON_RIGHT:
			parry_timer = 0.30
	elif event is InputEventKey and event.pressed and not event.echo:
		if event.keycode == KEY_ESCAPE:
			get_viewport().set_input_as_handled()
			pause_requested.emit()
		elif event.keycode == KEY_R:
			_reload()
		elif event.keycode == KEY_SHIFT:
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

	var move_input := Input.get_vector("move_left", "move_right", "move_forward", "move_back")
	var wish_dir := (transform.basis * Vector3(move_input.x, 0.0, move_input.y)).normalized()
	var speed := SPRINT_SPEED if Input.is_key_pressed(KEY_SHIFT) else WALK_SPEED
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
	var reload_phase := clampf(reload_elapsed / 1.25, 0.0, 1.0) if reloading else 0.0
	var reload_pose := sin(PI * reload_phase) if reloading else 0.0
	gun_root.position = Vector3(
		0.19 + sin(motion_time * 4.2) * bob * 0.55,
		-0.175 + sin(motion_time * 18.0) * bob + gun_recoil,
		-0.40
	)
	gun_root.rotation = Vector3(-gun_recoil * 0.8 + reload_pose * 0.38, -reload_pose * 0.20, -reload_pose * 0.32)
	if reloading:
		reload_elapsed += delta
	if is_on_floor() and planar_speed > 1.0:
		footstep_distance += planar_speed * delta
		var step_spacing := 1.08 if planar_speed > WALK_SPEED + 0.35 else 1.34
		if footstep_distance >= step_spacing:
			footstep_distance = 0.0
			_play_sfx("footstep", 0.92, 1.08)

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
	gun_root.rotation = Vector3.ZERO
	gun_root.position = Vector3(0.19, -0.175, -0.40)
	footstep_distance = 0.0

func _build_revolver() -> void:
	gun_root = Node3D.new()
	gun_root.name = "RevolverView"
	gun_root.position = Vector3(0.19, -0.175, -0.40)
	gun_root.scale = Vector3(0.63, 0.63, 0.63)
	camera.add_child(gun_root)
	# Scanned Colt Single Action Army .45 (CC-BY, "Guy in a Poncho"), real size in metres,
	# barrel along -Z. The wrapper keeps the old view pose; the Colt is shifted so the grip
	# frame sits at the wrapper's origin.
	var revolver := Node3D.new()
	revolver.name = "Colt SAA"
	revolver.scale = Vector3.ONE * 1.38
	revolver.position = Vector3(0.0, -0.045, 0.12)
	revolver.rotation = Vector3(0.025, 0.10, 0.07)
	gun_root.add_child(revolver)
	var colt := (load("res://assets/models/sk/colt_saa.glb") as PackedScene).instantiate() as Node3D
	colt.position = Vector3(0.0, -0.075, -0.03)
	revolver.add_child(colt)
	for mi in colt.find_children("*", "MeshInstance3D", true, false):
		(mi as MeshInstance3D).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var muzzle_at := revolver.transform * (colt.transform * Vector3(0.0, 0.108, -0.232))
	revolver_cylinder = null
	revolver_hammer = null
	muzzle_flash = MeshInstance3D.new()
	var flash_mesh := SphereMesh.new()
	flash_mesh.radius = 0.05
	flash_mesh.height = 0.10
	muzzle_flash.mesh = flash_mesh
	muzzle_flash.position = muzzle_at
	muzzle_flash.material_override = _gun_material(Color(1.0, 0.56, 0.15), false)
	muzzle_flash.visible = false
	gun_root.add_child(muzzle_flash)
	muzzle_light = OmniLight3D.new()
	muzzle_light.name = "Muzzle flash light"
	muzzle_light.light_color = Color(1.0, 0.52, 0.20)
	muzzle_light.light_energy = 3.2
	muzzle_light.omni_range = 4.0
	muzzle_light.shadow_enabled = false
	muzzle_light.position = muzzle_at
	muzzle_light.visible = false
	gun_root.add_child(muzzle_light)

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

func _build_audio() -> void:
	var streams := {
		"shot": SHOT_SFX,
		"reload": RELOAD_SFX,
		"parry": PARRY_SFX,
		"dash": DASH_SFX,
		"footstep": FOOTSTEP_SFX,
		"hurt": HURT_SFX
	}
	for key in streams:
		var sound := AudioStreamPlayer.new()
		sound.name = "SFX_" + key
		sound.stream = streams[key]
		sound.volume_db = -3.0 if key != "footstep" else -8.0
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
	if reloading or fire_cooldown > 0.0:
		return
	if clip_ammo <= 0:
		return
	clip_ammo -= 1
	fire_cooldown = 0.34
	gun_recoil = 0.14
	if revolver_cylinder:
		var tw := create_tween()
		tw.tween_property(revolver_cylinder, "rotation:z", revolver_cylinder.rotation.z + TAU / 6.0, 0.12).set_delay(0.06).set_trans(Tween.TRANS_QUAD)
	if revolver_hammer:
		revolver_hammer.rotation.x = 0.05
		var th := create_tween()
		th.tween_property(revolver_hammer, "rotation:x", -0.45, 0.16).set_delay(0.08)
	_play_sfx("shot", 0.985, 1.015)
	ammo_changed.emit(clip_ammo, reserve_ammo)
	muzzle_flash.visible = true
	get_tree().create_timer(0.055).timeout.connect(func(): if is_instance_valid(muzzle_flash): muzzle_flash.visible = false)
	recoil_pitch = maxf(recoil_pitch - 0.075, -0.22)
	if muzzle_light:
		muzzle_light.visible = true
	get_tree().create_timer(0.075).timeout.connect(func():
		if is_instance_valid(muzzle_light):
			muzzle_light.visible = false
	)

	var from := camera.global_position
	var forward := -camera.global_basis.z
	var to := from + forward * 90.0
	var query := PhysicsRayQueryParameters3D.create(from, to)
	query.exclude = [get_rid()]
	query.collide_with_areas = false
	var hit := get_world_3d().direct_space_state.intersect_ray(query)
	var tracer_end := from + forward * 30.0
	if not hit.is_empty():
		tracer_end = hit.position
		var target = hit.get("collider")
		if target is Node and target.is_in_group("enemy"):
			target.take_damage(30)
			enemy_hit_confirmed.emit(bool(target.get("dead")))
		_spawn_impact(hit.position, hit.normal, target is Node and target.is_in_group("enemy"))
	_spawn_tracer(muzzle_flash.global_position, tracer_end)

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

func _spawn_impact(point: Vector3, normal: Vector3, hit_enemy: bool) -> void:
	var sparks := CPUParticles3D.new()
	sparks.name = "Impact sparks"
	sparks.amount = 12 if hit_enemy else 8
	sparks.lifetime = 0.24 if hit_enemy else 0.32
	sparks.one_shot = true
	sparks.explosiveness = 1.0
	sparks.direction = normal.normalized()
	sparks.spread = 48.0 if hit_enemy else 58.0
	sparks.initial_velocity_min = 1.0
	sparks.initial_velocity_max = 3.8 if hit_enemy else 2.8
	sparks.gravity = Vector3(0.0, -6.0, 0.0)
	sparks.scale_amount_min = 0.32
	sparks.scale_amount_max = 0.82
	var spark_mesh := SphereMesh.new()
	spark_mesh.radius = 0.025
	spark_mesh.height = 0.05
	sparks.mesh = spark_mesh
	var spark_material := StandardMaterial3D.new()
	spark_material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	spark_material.albedo_color = Color(1.0, 0.32, 0.08)
	spark_material.emission_enabled = true
	spark_material.emission = Color(1.0, 0.20, 0.035)
	spark_material.emission_energy_multiplier = 1.6
	spark_mesh.material = spark_material
	get_tree().current_scene.add_child(sparks)
	sparks.global_position = point + normal * 0.018
	sparks.finished.connect(sparks.queue_free)

func _reload() -> void:
	if reloading or clip_ammo >= CLIP_SIZE or reserve_ammo <= 0:
		return
	reloading = true
	reload_elapsed = 0.0
	_play_sfx("reload", 0.985, 1.015)
	get_tree().create_timer(1.25).timeout.connect(_finish_reload)

func _finish_reload() -> void:
	if not is_inside_tree():
		return
	var needed := CLIP_SIZE - clip_ammo
	var loaded := mini(needed, reserve_ammo)
	clip_ammo += loaded
	reserve_ammo -= loaded
	reloading = false
	reload_elapsed = 0.0
	gun_root.rotation = Vector3.ZERO
	ammo_changed.emit(clip_ammo, reserve_ammo)

func add_reserve(amount: int) -> void:
	reserve_ammo += amount
	ammo_changed.emit(clip_ammo, reserve_ammo)

func take_damage(amount: int) -> void:
	if hurt_cooldown > 0.0 or health <= 0:
		return
	hurt_cooldown = 0.65
	health = maxi(0, health - amount)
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
	return parry_timer > 0.0

func _dash() -> void:
	if dash_cooldown > 0.0:
		return
	dash_cooldown = 1.15
	dash_timer = 0.17
	_play_sfx("dash", 0.96, 1.04)

func revive() -> void:
	health = MAX_HEALTH
	clip_ammo = CLIP_SIZE
	reserve_ammo = 24
	reloading = false
	health_changed.emit(health, MAX_HEALTH)
	ammo_changed.emit(clip_ammo, reserve_ammo)
