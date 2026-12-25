class_name BossFury
extends Node3D
## What the Bell does to a boss as he is worn down. At two thirds and at one third of his strength he
## stops, draws the fire in, and comes back changed: bigger, faster, burning, with new ways to kill.
## Holds the look, the weather over the fight, and the attacks only a changed boss has.

## tint, what he is called once changed, and the moves each change adds.
const KINDS := {
	"marshal": [Color(1.0, 0.36, 0.08), ["THE BADGE BURNS", "NO LAW BUT FIRE"], [["fissure"], ["rain", "blink"]]],
	"foreman": [Color(1.0, 0.50, 0.12), ["DOUBLE SHIFT", "THE MOUNTAIN ANSWERS"], [["rain"], ["waves", "fissure"]]],
	"undertaker": [Color(0.35, 0.66, 1.0), ["EVERY GRAVE OPEN", "THE LAST BURIAL"], [["fissure"], ["rain", "ring"]]],
	"deacon": [Color(1.0, 0.66, 0.22), ["THE CANDLES LEAN", "ASH TO ASH"], [["ring"], ["rain", "blink"]]],
	"cantor": [Color(0.96, 0.86, 0.52), ["SECOND VERSE", "THE LAST NOTE"], [["waves"], ["ring", "blink"]]],
	"precentor": [Color(1.0, 0.44, 0.16), ["THE CHOIR RISES", "AMEN"], [["fan"], ["rain", "waves"]]],
	"conductor": [Color(1.0, 0.12, 0.05), ["RUNNING LATE", "END OF THE LINE"], [["fissure"], ["rain", "fan"]]],
	"smelter": [Color(1.0, 0.40, 0.07), ["TAPPED", "WHITE HEAT"], [["fissure", "waves"], ["rain", "ring"]]],
	"mayor": [Color(0.72, 0.88, 1.0), ["THE MOTION CARRIES", "NO FURTHER BUSINESS"], [["fan", "blink"], ["ring", "fissure"]]],
	"bellwright": [Color(1.0, 0.78, 0.38), ["THE SECOND TOLL", "ONE MORE DAY"], [["waves", "ring"], ["rain", "blink", "fan"]]],
}
const MOVES := ["fissure", "rain", "ring", "waves", "fan", "blink"]
const REACH := {"fissure": [0.0, 18.0], "rain": [0.0, 30.0], "ring": [0.0, 9.0], "waves": [0.0, 11.0], "fan": [6.0, 22.0], "blink": [0.0, 30.0]}
const CHANGE_TIME := 2.7
const BURST_AT := 1.55
const CHANGE_SFX := "res://audio/sfx/boss_change.ogg"
const THUNDER_SFX := "res://audio/sfx/thunder.ogg"
const BLINK_SFX := "res://audio/sfx/ash_step.ogg"
const END_SFX := "res://audio/sfx/boss_end.ogg"

## The mine and Cinder Rest are shot with the shutter wide open; fire there must burn lower or it
## goes to plain white.
static var gain := 1.0

var foe: CharacterBody3D
var phase := 1
var tint := Color(1.0, 0.4, 0.1)
var _kind: Array = []
var _change := -1.0
var _burst := false
var _aura: MeshInstance3D
var _aura_mat: ShaderMaterial
var _orbit: GPUParticles3D
var _flames: GPUParticles3D
var _draw_in: GPUParticles3D
var _storm: GPUParticles3D
var _light: OmniLight3D
var _flash: DirectionalLight3D
var _next_flash := 5.0
var _last_step := Vector3.ZERO
var _t := 0.0
var _over := false


static func attach(to: CharacterBody3D) -> BossFury:
	if not KINDS.has(to.get("archetype")):
		return null
	var f := BossFury.new()
	f.name = "Fury"
	f.foe = to
	f._kind = KINDS[to.get("archetype")]
	f.tint = f._kind[0]
	to.add_child(f)
	gain = {2: 0.20, 4: 0.26, 5: 0.17, 8: 0.55, 9: 0.5, 10: 0.5}.get(Game.chapter_to_load, 1.0)
	return f


func _main() -> Node:
	return get_tree().current_scene


func _quality() -> int:
	return clampi(int(Settings.data.get("quality", 2)), 0, 3)


func narrow() -> bool:
	return foe.get("archetype") == "conductor"


func _sfx(path: String, at: Vector3, db := 0.0, pitch := 1.0, unit := 24.0) -> void:
	var m := _main()
	if ResourceLoader.exists(path) and m and m.has_method("play_sfx_at"):
		m.play_sfx_at(load(path), at, db, pitch, unit)


func _shake(amount: float, at := Vector3.INF) -> void:
	var p = foe.get("player")
	if not is_instance_valid(p):
		return
	var near := 1.0 if at == Vector3.INF else clampf(1.4 - p.global_position.distance_to(at) / 16.0, 0.0, 1.0)
	p.camera_shake = maxf(p.camera_shake, amount * near)


# ------------------------------------------------------------------ the change

func begin_change(to: int) -> void:
	phase = to
	_change = CHANGE_TIME
	_burst = false
	_build()
	_draw_in.emitting = true
	_sfx(CHANGE_SFX, foe.global_position + Vector3(0, 1.4, 0), 3.0, 1.0 if to == 2 else 0.9, 40.0)
	Game.slow_motion(0.35, 0.35)


func changing() -> bool:
	return _change > 0.0


func _blow() -> void:
	_burst = true
	_draw_in.emitting = false
	var at := foe.global_position
	var s := _main()
	EnemyShot.shock(s, at, foe.get("player"), 12, tint)
	Vfx.ash_burst(s, at, 1.9)
	EnemyShot.column(s, at, tint, 7.5, 1.7, 0.9)
	_shake(0.9)
	Game.slow_motion(0.3, 0.4)
	var grown: float = [1.0, 1.0, 1.07, 1.15][phase]
	var pv: Node3D = foe.get("pivot")
	create_tween().tween_method(func(v: float) -> void:
		pv.scale = Vector3.ONE * v
		pv.position.y = 0.93 * v, pv.scale.x, grown, 0.35).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	var ov: ShaderMaterial = foe.get("cinder_overlay")
	if ov:
		ov.set_shader_parameter("ember", tint)
		ov.set_shader_parameter("crack_strength", (2.4 if phase == 2 else 5.5) * sqrt(gain))
		ov.set_shader_parameter("rim_strength", 0.12 if phase == 2 else 0.22)
		for mi in foe.get("character_meshes"):
			if is_instance_valid(mi):
				mi.material_overlay = ov
	var eyes: Node3D = foe.get("_eyes")
	if eyes:
		for c in eyes.get_children():
			if c is Node3D:
				c.scale = Vector3.ONE * (1.35 if phase == 2 else 1.8)
	_aura.visible = true
	_orbit.emitting = true
	_flames.emitting = true
	_flames.amount_ratio = 0.5 if phase == 2 else 1.0
	_storm.amount_ratio = 0.45 if phase == 2 else 1.0
	_storm.emitting = true
	_next_flash = 1.2
	if s.get("hud"):
		s.hud.boss_phase(phase, _kind[1][phase - 2], tint)
	if s.get("music_player") and phase == 3:
		for m in [s.music_player, s.music_player_b]:
			create_tween().tween_property(m, "pitch_scale", 1.045, 1.5)


func _build() -> void:
	if _aura:
		return
	_aura = MeshInstance3D.new()
	_aura.mesh = _sleeve(0.62, 0.40, 2.7)
	_aura_mat = _aura_material(tint, 0.0)
	_aura.material_override = _aura_mat
	_aura.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_aura.position.y = 1.35
	_aura.visible = false
	add_child(_aura)
	_light = OmniLight3D.new()
	_light.light_color = tint
	_light.light_energy = 0.0
	_light.omni_range = 9.0
	_light.light_volumetric_fog_energy = 0.4
	_light.position = Vector3(0, 1.6, 0)
	add_child(_light)
	# Sparks that circle him, and sparks that are pulled into him while he changes.
	_orbit = _sparks(90 if _quality() >= 2 else 45, 1.6, 0.045)
	var pm := _orbit.process_material as ParticleProcessMaterial
	pm.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_RING
	pm.emission_ring_axis = Vector3.UP
	pm.emission_ring_radius = 0.95
	pm.emission_ring_inner_radius = 0.7
	pm.emission_ring_height = 1.6
	pm.orbit_velocity_min = 0.0
	pm.direction = Vector3.UP
	pm.spread = 20.0
	pm.initial_velocity_min = 0.6
	pm.initial_velocity_max = 1.8
	pm.tangential_accel_min = 2.0
	pm.tangential_accel_max = 5.0
	_orbit.position.y = 0.9
	_draw_in = _sparks(260 if _quality() >= 2 else 120, 0.75, 0.07)
	pm = _draw_in.process_material as ParticleProcessMaterial
	pm.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_SPHERE_SURFACE
	pm.emission_sphere_radius = 5.0
	pm.radial_velocity_min = -7.0
	pm.radial_velocity_max = -5.0
	pm.velocity_limit_curve = null
	pm.turbulence_enabled = true
	pm.turbulence_noise_strength = 1.2
	_draw_in.position.y = 1.4
	# Tongues of fire off his back and shoulders, left behind him as he moves.
	_flames = GPUParticles3D.new()
	_flames.amount = 34
	_flames.lifetime = 0.85
	_flames.emitting = false
	_flames.local_coords = false
	_flames.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_flames.visibility_aabb = AABB(Vector3(-4, -2, -4), Vector3(8, 7, 8))
	var fm := ParticleProcessMaterial.new()
	fm.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_BOX
	fm.emission_box_extents = Vector3(0.26, 0.62, 0.10)
	fm.direction = Vector3.UP
	fm.spread = 14.0
	fm.initial_velocity_min = 0.5
	fm.initial_velocity_max = 1.5
	fm.gravity = Vector3(0, 0.8, 0)
	fm.scale_min = 0.55
	fm.scale_max = 1.2
	fm.scale_curve = Vfx._curve_tex([Vector2(0, 0.45), Vector2(0.3, 1.0), Vector2(1, 0.55)])
	_flames.process_material = fm
	var fq := QuadMesh.new()
	fq.size = Vector2(0.62, 0.95)
	fq.center_offset = Vector3(0, 0.3, 0)
	fq.material = Vfx.tinted_flame(1.5 * gain, tint)
	_flames.draw_pass_1 = fq
	_flames.position = Vector3(0, 1.15, 0.24)      # behind him, so his face and chest stay readable
	add_child(_flames)
	# Burning air over the whole fight; it stays with Eli.
	_storm = _sparks([60, 140, 300, 460][_quality()], 3.6, 0.05)
	pm = _storm.process_material as ParticleProcessMaterial
	pm.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_BOX
	pm.emission_box_extents = Vector3(13, 3.5, 13)
	pm.direction = Vector3(1, 0.35, 0.3)
	pm.spread = 30.0
	pm.initial_velocity_min = 1.5
	pm.initial_velocity_max = 5.0
	pm.turbulence_enabled = true
	pm.turbulence_noise_strength = 2.2
	_storm.top_level = true
	_flash = DirectionalLight3D.new()
	_flash.light_color = Color(0.80, 0.86, 1.0).lerp(tint, 0.25)
	_flash.light_energy = 0.0
	_flash.visible = false
	_flash.rotation_degrees = Vector3(-55, 40, 0)
	_flash.sky_mode = DirectionalLight3D.SKY_MODE_LIGHT_ONLY
	add_child(_flash)
	_flash.top_level = true


static func _sleeve(foot: float, top: float, tall: float, sides := 28) -> CylinderMesh:
	var c := CylinderMesh.new()
	c.bottom_radius = foot
	c.top_radius = top
	c.height = tall
	c.cap_top = false
	c.cap_bottom = false
	c.radial_segments = sides
	c.rings = 1
	return c


static func _aura_material(color: Color, power: float) -> ShaderMaterial:
	var m := ShaderMaterial.new()
	m.shader = preload("res://shaders/boss_aura.gdshader")
	m.set_shader_parameter("noise_tex", Vfx.noise_tex())
	m.set_shader_parameter("tint", color)
	m.set_shader_parameter("power", power)
	m.set_shader_parameter("bright", 1.9 * gain)
	return m


func _sparks(amount: int, life: float, size: float) -> GPUParticles3D:
	var p := GPUParticles3D.new()
	p.amount = amount
	p.lifetime = life
	p.emitting = false
	p.local_coords = false
	p.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	p.visibility_aabb = AABB(Vector3(-16, -5, -16), Vector3(32, 12, 32))
	p.process_material = spark_process(tint, 0.0, 0.0)
	(p.process_material as ParticleProcessMaterial).gravity = Vector3(0, 0.6, 0)
	p.draw_pass_1 = spark_quad(size)
	p.transform_align = GPUParticles3D.TRANSFORM_ALIGN_Z_BILLBOARD_Y_TO_VELOCITY
	add_child(p)
	return p


static func spark_process(color: Color, slow: float, fast: float) -> ParticleProcessMaterial:
	var pm := ParticleProcessMaterial.new()
	pm.direction = Vector3.UP
	pm.spread = 28.0
	pm.initial_velocity_min = slow
	pm.initial_velocity_max = fast
	pm.gravity = Vector3(0, -9.0, 0)
	pm.scale_min = 0.4
	pm.scale_max = 1.5
	pm.color_ramp = Vfx._ramp([[0.0, Color(color, 0.0)], [0.12, Color(1.0, 0.93, 0.8, 1.0)], [0.45, Color(color, 0.95)], [1.0, Color(color.r * 0.6, color.g * 0.35, color.b * 0.4, 0.0)]])
	return pm


## A spark drawn out along its flight; it thins away before it can hang in front of the eye.
static func spark_quad(size: float) -> QuadMesh:
	var q := QuadMesh.new()
	q.size = Vector2(size * 0.62, size * 2.6)
	var m := Vfx._glow_material(Color.WHITE, 3.2 * gain)
	m.albedo_texture = Vfx.soft_tex()
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	m.distance_fade_mode = BaseMaterial3D.DISTANCE_FADE_PIXEL_ALPHA
	m.distance_fade_min_distance = 0.9
	m.distance_fade_max_distance = 3.0
	q.material = m
	return q


func _process(delta: float) -> void:
	if foe == null or _aura == null:
		return
	_t += delta
	var pulse := 0.85 + 0.15 * sin(_t * 9.0) * sin(_t * 3.7)
	if _change > 0.0:
		_change -= delta
		var k := clampf(1.0 - (_change - (CHANGE_TIME - BURST_AT)) / BURST_AT, 0.0, 1.0)
		if not _burst:
			_light.light_energy = k * k * 4.0 * gain
			_shake(0.05 + 0.25 * k)
			if k >= 1.0:
				_blow()
	elif _over:
		return
	if _burst or _change <= 0.0:
		var full := 0.55 if phase == 2 else 1.0
		_aura_mat.set_shader_parameter("power", move_toward(float(_aura_mat.get_shader_parameter("power")), full * pulse, delta * 3.0))
		_light.light_energy = move_toward(_light.light_energy, (0.7 if phase == 2 else 1.3) * pulse * gain, delta * 10.0)
	var p = foe.get("player")
	if is_instance_valid(p):
		_storm.global_position = p.global_position + Vector3(0, 2.0, 0)
	if phase == 3 and _burst and not foe.get("dead"):
		_footprints()
		_weather(delta)


## Burning prints behind him.
func _footprints() -> void:
	var at := foe.global_position
	if at.distance_to(_last_step) < 1.15 or not foe.is_on_floor():
		return
	_last_step = at
	EnemyShot.column(_main(), at, tint, 0.75, 0.34, 2.2, false)


## Lightning under an open sky; under a roof the mountain drops grit instead.
func _weather(delta: float) -> void:
	_next_flash -= delta
	if _next_flash > 0.0:
		return
	_next_flash = randf_range(6.0, 11.0)
	var m := _main()
	if m.get("chapter") in [2, 4, 5, 8, 10]:
		_shake(0.3)
		_sfx("res://audio/sfx/train_lurch.ogg", foe.global_position, -8.0, 0.6)
		return
	_flash.visible = true
	_flash.rotation_degrees.y = randf_range(0, 360)
	var tw := create_tween()
	for e in [2.2, 0.3, 1.5, 0.0]:
		tw.tween_property(_flash, "light_energy", e, 0.05 if e > 1.0 else 0.09)
	tw.tween_callback(func() -> void: _flash.visible = false)
	get_tree().create_timer(randf_range(0.25, 0.9), false).timeout.connect(func() -> void:
		if is_instance_valid(self) and is_instance_valid(foe):
			_sfx(THUNDER_SFX, foe.global_position + Vector3(0, 20, 0), 0.0, randf_range(0.9, 1.08), 60.0))


# ------------------------------------------------------------------ what only a changed boss can do

func moves() -> Array:
	var out := []
	for i in phase - 1:
		out.append_array(_kind[2][i])
	return out


## Starts the move and says how long he is busy with it.
func begin(move: String) -> float:
	var p: CharacterBody3D = foe.get("player")
	var s := _main()
	var hard := phase == 3
	var dmg := 18 if hard else 15
	var size := 0.85 if narrow() else 1.35
	var here := foe.global_position
	match move:
		"fissure":
			var to := (p.global_position - here) * Vector3(1, 0, 1)
			var dir := to.normalized()
			for turn in ([-0.42, 0.0, 0.42] if hard and not narrow() else [0.0]):
				var d := dir.rotated(Vector3.UP, turn)
				for i in 9:
					EnemyShot.pillar(s, here + d * (1.9 + i * 1.75), p, dmg, tint, 0.75 + i * 0.075, size * 0.85)
			return 1.5
		"rain":
			for i in (9 if hard else 6):
				get_tree().create_timer(0.25 + i * 0.32, false).timeout.connect(func() -> void:
					if not is_instance_valid(self) or foe.get("dead") or not is_instance_valid(p) or p.health <= 0:
						return
					var off := Vector3(randf_range(-1.0, 1.0), 0, randf_range(-3.2, 3.2)) if narrow() else Vector3(randf_range(-3.4, 3.4), 0, randf_range(-3.4, 3.4))
					# Every other one is aimed at where he will be.
					var at := p.global_position + (Vector3(p.velocity.x, 0, p.velocity.z) * 0.7 if i % 2 == 0 else off)
					EnemyShot.pillar(s, at, p, dmg, tint, 0.85, size))
			return 2.0
		"ring":
			var gap := randf() * TAU
			for r in [[3.2, 9, 0.85], [6.2, 15, 1.45]]:
				for i in r[1]:
					var a: float = gap + TAU * i / r[1]
					if absf(wrapf(a - gap - (0.0 if r[0] < 5.0 else PI), -PI, PI)) < 0.38:
						continue        # one way out, on opposite sides
					EnemyShot.pillar(s, here + Vector3(cos(a), 0, sin(a)) * r[0], p, dmg, tint, r[2], 1.2)
			return 1.8
		"waves":
			for i in 3:
				get_tree().create_timer(0.8 + i * 0.75, false).timeout.connect(func() -> void:
					if is_instance_valid(self) and not foe.get("dead"):
						EnemyShot.shock(s, foe.global_position, p, dmg, tint)
						_sfx("res://audio/sfx/ground_slam.ogg", foe.global_position, 0.0, 0.9 + i * 0.08)
						_shake(0.35, foe.global_position))
			return 2.6
		"fan":
			for i in 5:
				var a := (i - 2) * (0.07 if narrow() else 0.24)
				var to := (p.global_position - here).rotated(Vector3.UP, a) * (1.0 + 0.10 * absf(i - 2.0))
				get_tree().create_timer(0.6 + i * 0.08, false).timeout.connect(func() -> void:
					if is_instance_valid(self) and not foe.get("dead"):
						EnemyShot.lob(s, foe.global_position + Vector3(0, 1.8, 0), here + to, p, 16))
			return 1.35
		"blink":
			_blink(p)
			return 0.75
	return 0.5


func _blink(p: CharacterBody3D) -> void:
	var s := _main()
	Vfx.ash_burst(s, foe.global_position, 1.1, true)
	_sfx(BLINK_SFX, foe.global_position + Vector3(0, 1.2, 0), 2.0)
	var pv: Node3D = foe.get("pivot")
	pv.visible = false
	_aura.visible = false
	await get_tree().create_timer(0.45, false).timeout
	if not is_instance_valid(self) or not is_instance_valid(foe):
		return
	if not foe.get("dead") and is_instance_valid(p):
		var back := p.global_basis.z * Vector3(1, 0, 1)
		var from := foe.global_position
		for turn in [0.7, -0.7, 0.0, 1.4, -1.4]:
			var at := Nav.reach(foe.get_world_3d(), p.global_position + back.normalized().rotated(Vector3.UP, turn) * 4.6, from)
			at.y = p.global_position.y if p.is_on_floor() else from.y
			if at.distance_to(p.global_position) > 3.2 and foe._can_see(at + Vector3(0, 1.4, 0)) == foe._can_see(p.global_position + Vector3(0, 1.4, 0)):
				foe.global_position = at + Vector3(0, 0.1, 0)
				break
		Vfx.ash_burst(s, foe.global_position, 1.1, true)
	pv.visible = true
	_aura.visible = not foe.get("dead")


# ------------------------------------------------------------------ the end of him

func finish() -> void:
	_over = true
	var s := _main()
	if s.get("music_player"):
		for m in [s.music_player, s.music_player_b]:
			m.pitch_scale = 1.0
	_build()
	_storm.emitting = false
	_orbit.emitting = false
	_flames.emitting = false
	_draw_in.emitting = true
	Game.slow_motion(0.22, 0.9)
	_sfx(END_SFX, foe.global_position + Vector3(0, 1.2, 0), 4.0, 1.0, 50.0)
	var tw := create_tween()
	tw.tween_property(_light, "light_energy", 5.0 * gain, 0.7)
	tw.tween_callback(func() -> void:
		_draw_in.emitting = false
		_aura.visible = false
		var at := foe.global_position
		EnemyShot.column(s, at, tint, 13.0, 2.4, 1.6)
		for i in 7:
			var a := TAU * i / 7.0
			EnemyShot.column(s, at + Vector3(cos(a), 0, sin(a)) * (1.2 if narrow() else 2.6), tint, 3.4, 0.8, 1.1, false)
		Vfx.ash_burst(s, at, 2.6)
		_shake(1.0))
	tw.tween_property(_light, "light_energy", 0.0, 2.2)
