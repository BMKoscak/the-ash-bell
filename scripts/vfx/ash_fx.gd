class_name AshFx
extends Node3D
## Everything that flies off the dead: ash, sparks, bits of char, scraps of their Sunday clothes, and
## the embers that go up while a body burns. A fixed set of emitters is made once per scene and used
## over and over, so ten falling at once cost what the pool costs and no more.

const POOL := {"ash": 14, "spark": 10, "char": 10, "cloth": 8, "salt": 4, "burn": 10, "smoke": 10}
const LIGHTS := 4
const VOICES := 12

static var _me: AshFx
static var _sounds := {}
var _sets := {}
var _next := {}
var _lights: Array[OmniLight3D] = []
var _light_i := 0
var _voices: Array[AudioStreamPlayer3D] = []
var _voice_i := 0


static func here(scene: Node) -> AshFx:
	if is_instance_valid(_me) and _me.is_inside_tree() and not _me.is_queued_for_deletion():
		return _me
	if scene == null:
		return null
	_me = AshFx.new()
	_me.name = "Ash in the air"
	scene.add_child(_me)
	_me._build()
	return _me


func _build() -> void:
	top_level = true
	global_transform = Transform3D.IDENTITY
	for kind in POOL:
		var list: Array[GPUParticles3D] = []
		var first := _emitter(kind)
		for i in POOL[kind]:
			var p := first if i == 0 else first.duplicate() as GPUParticles3D
			add_child(p)
			list.append(p)
		_sets[kind] = list
		_next[kind] = 0
	for i in LIGHTS:
		var l := OmniLight3D.new()
		l.light_energy = 0.0
		l.visible = false
		l.shadow_enabled = false
		l.light_volumetric_fog_energy = 0.2
		add_child(l)
		_lights.append(l)
	for i in VOICES:
		var a := AudioStreamPlayer3D.new()
		a.bus = "SFX"
		a.unit_size = 6.0
		a.max_distance = 45.0
		add_child(a)
		_voices.append(a)


func _emitter(kind: String) -> GPUParticles3D:
	var p := GPUParticles3D.new()
	p.emitting = false
	p.one_shot = true
	p.local_coords = false
	p.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	p.visibility_aabb = AABB(Vector3.ONE * -5.0, Vector3.ONE * 10.0)
	var pm := ParticleProcessMaterial.new()
	pm.direction = Vector3(0, 0, -1)
	pm.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_SPHERE
	pm.emission_sphere_radius = 0.04
	var mesh: Mesh
	match kind:
		"ash":
			p.amount = 14
			p.lifetime = 1.5
			p.explosiveness = 0.9
			pm.spread = 30.0
			pm.initial_velocity_min = 0.5
			pm.initial_velocity_max = 3.4
			pm.damping_min = 3.0
			pm.damping_max = 5.0
			pm.gravity = Vector3(0.25, -0.35, 0.12)
			pm.angle_max = 360.0
			pm.angular_velocity_min = -40.0
			pm.angular_velocity_max = 40.0
			pm.scale_min = 0.5
			pm.scale_max = 1.25
			pm.scale_curve = Vfx._curve_tex([Vector2(0, 0.25), Vector2(0.25, 0.75), Vector2(1, 1.0)])
			pm.anim_offset_max = 1.0
			pm.color_ramp = Vfx._ramp([[0.0, Color(0.30, 0.24, 0.20, 0.0)], [0.05, Color(0.26, 0.21, 0.18, 0.62)], [0.4, Color(0.19, 0.17, 0.155, 0.30)], [1.0, Color(0.15, 0.14, 0.13, 0.0)]])
			mesh = _quad(Vector2(0.52, 0.52), Vfx.smoke_material(Color(0.62, 0.62, 0.62), true))
		"smoke":
			p.amount = 10
			p.lifetime = 3.6
			p.one_shot = false
			pm.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_BOX
			pm.emission_box_extents = Vector3(0.35, 0.05, 0.35)
			pm.direction = Vector3.UP
			pm.spread = 14.0
			pm.initial_velocity_min = 0.25
			pm.initial_velocity_max = 0.6
			pm.gravity = Vector3(0.30, 0.10, 0.12)
			pm.angle_max = 360.0
			pm.angular_velocity_min = -14.0
			pm.angular_velocity_max = 14.0
			pm.scale_min = 0.6
			pm.scale_max = 1.1
			pm.scale_curve = Vfx._curve_tex([Vector2(0, 0.25), Vector2(1, 1.0)])
			pm.anim_offset_max = 1.0
			pm.color_ramp = Vfx._ramp([[0.0, Color(0.30, 0.22, 0.17, 0.0)], [0.18, Color(0.20, 0.17, 0.15, 0.30)], [1.0, Color(0.15, 0.14, 0.135, 0.0)]])
			mesh = _quad(Vector2(0.85, 0.85), Vfx.smoke_material(Color(0.62, 0.62, 0.62), true))
		"spark":
			p.amount = 26
			p.lifetime = 0.85
			p.explosiveness = 0.96
			p.transform_align = GPUParticles3D.TRANSFORM_ALIGN_Z_BILLBOARD_Y_TO_VELOCITY
			pm.spread = 38.0
			pm.initial_velocity_min = 1.2
			pm.initial_velocity_max = 6.5
			pm.damping_min = 0.6
			pm.damping_max = 2.2
			pm.gravity = Vector3(0.2, -5.0, 0.1)
			pm.scale_min = 0.35
			pm.scale_max = 1.1
			pm.color_ramp = Vfx._ramp([[0.0, Color(1.0, 0.92, 0.72, 1.0)], [0.35, Color(1.0, 0.50, 0.14, 1.0)], [1.0, Color(0.55, 0.08, 0.02, 0.0)]])
			mesh = _quad(Vector2(0.009, 0.060), _glow(3.0, false))
		"burn":
			# What goes up from a body while it burns: slow, turning over in the wind.
			p.amount = 46
			p.lifetime = 2.9
			p.one_shot = false
			pm.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_BOX
			pm.emission_box_extents = Vector3(0.30, 0.08, 0.80)
			pm.direction = Vector3.UP
			pm.spread = 24.0
			pm.initial_velocity_min = 0.25
			pm.initial_velocity_max = 1.15
			pm.gravity = Vector3(0.42, 0.42, 0.16)
			pm.turbulence_enabled = true
			pm.turbulence_noise_strength = 1.5
			pm.turbulence_noise_scale = 1.6
			pm.turbulence_influence_min = 0.05
			pm.turbulence_influence_max = 0.16
			pm.scale_min = 0.3
			pm.scale_max = 1.2
			pm.color_ramp = Vfx._ramp([[0.0, Color(1.0, 0.72, 0.34, 0.0)], [0.08, Color(1.0, 0.70, 0.32, 1.0)], [0.55, Color(1.0, 0.33, 0.07, 0.9)], [0.8, Color(0.35, 0.07, 0.02, 0.6)], [1.0, Color(0.12, 0.05, 0.03, 0.0)]])
			mesh = _quad(Vector2(0.021, 0.021), _glow(2.6, true))
		"char":
			p.amount = 12
			p.lifetime = 1.5
			p.explosiveness = 1.0
			pm.particle_flag_rotate_y = true
			pm.spread = 42.0
			pm.initial_velocity_min = 0.8
			pm.initial_velocity_max = 4.6
			pm.gravity = Vector3(0, -9.8, 0)
			pm.angle_min = -180.0
			pm.angle_max = 180.0
			pm.angular_velocity_min = -420.0
			pm.angular_velocity_max = 420.0
			pm.scale_min = 0.35
			pm.scale_max = 1.5
			pm.scale_curve = Vfx._curve_tex([Vector2(0, 1), Vector2(0.75, 1), Vector2(1, 0)])
			pm.color_ramp = Vfx._ramp([[0.0, Color(1, 1, 1, 1)], [0.4, Color(0.6, 0.6, 0.6, 1)], [1.0, Color(0.0, 0.0, 0.0, 1)]])
			mesh = _shard()
		"cloth":
			p.amount = 9
			p.lifetime = 2.3
			p.explosiveness = 0.97
			pm.particle_flag_rotate_y = true
			pm.spread = 46.0
			pm.initial_velocity_min = 0.7
			pm.initial_velocity_max = 3.0
			pm.damping_min = 0.3
			pm.damping_max = 0.9
			pm.gravity = Vector3(0.35, -3.4, 0.15)
			pm.angle_min = -180.0
			pm.angle_max = 180.0
			pm.angular_velocity_min = -260.0
			pm.angular_velocity_max = 260.0
			pm.turbulence_enabled = true
			pm.turbulence_noise_strength = 1.0
			pm.turbulence_influence_min = 0.04
			pm.turbulence_influence_max = 0.12
			pm.scale_min = 0.4
			pm.scale_max = 1.4
			pm.scale_curve = Vfx._curve_tex([Vector2(0, 0.9), Vector2(0.7, 0.8), Vector2(1, 0)])
			mesh = _scrap()
		"salt":
			p.amount = 40
			p.lifetime = 0.9
			p.explosiveness = 0.97
			pm.spread = 60.0
			pm.initial_velocity_min = 1.0
			pm.initial_velocity_max = 5.0
			pm.gravity = Vector3(0, -8.0, 0)
			pm.scale_min = 0.4
			pm.scale_max = 1.4
			var b := Vfx.shard_mesh(Vector3.ONE * 0.013)
			var m := StandardMaterial3D.new()
			m.albedo_color = Color(0.93, 0.90, 0.85)
			m.cull_mode = BaseMaterial3D.CULL_DISABLED
			b.surface_set_material(0, m)
			mesh = b
	p.process_material = pm
	p.draw_pass_1 = mesh
	return p


static func _quad(size: Vector2, mat: Material) -> QuadMesh:
	var q := QuadMesh.new()
	q.size = size
	q.material = mat
	return q


static func _glow(energy: float, turn: bool) -> StandardMaterial3D:
	var m := Vfx._glow_material(Color(1, 1, 1), energy)
	m.albedo_texture = Vfx.soft_tex()
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	m.distance_fade_mode = BaseMaterial3D.DISTANCE_FADE_PIXEL_ALPHA
	m.distance_fade_min_distance = 0.35
	m.distance_fade_max_distance = 1.3
	if turn:
		m.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
	return m


## A sliver of burnt bone and cloth, still red where it broke.
static func _shard() -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var v := [Vector3(-0.014, -0.030, 0.004), Vector3(0.013, -0.024, -0.007), Vector3(0.004, -0.026, 0.013), Vector3(-0.007, 0.034, 0.0), Vector3(0.012, 0.020, 0.005)]
	for f in [[0, 1, 2], [0, 2, 3], [2, 4, 3], [2, 1, 4], [1, 3, 4], [1, 0, 3]]:
		for i in [f[0], f[2], f[1]]:
			st.add_vertex(v[i])
	st.generate_normals()
	var m := StandardMaterial3D.new()
	m.albedo_color = Color(0.05, 0.04, 0.035)
	m.roughness = 0.95
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	m.vertex_color_use_as_albedo = false
	m.emission_enabled = true
	m.emission = Color(0.9, 0.20, 0.03)
	m.emission_energy_multiplier = 0.9
	st.set_material(m)
	return st.commit()


## A torn scrap of black Sunday cloth, bent so it catches the light as it turns.
static func _scrap() -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var v := [Vector3(-0.030, -0.022, 0.0), Vector3(0.004, -0.031, 0.010), Vector3(0.033, -0.010, 0.0), Vector3(0.022, 0.026, 0.008), Vector3(-0.010, 0.018, -0.008), Vector3(-0.034, 0.030, 0.004)]
	for f in [[0, 1, 4], [1, 2, 3], [1, 3, 4], [0, 4, 5]]:
		for i in f:
			st.add_vertex(v[i])
	st.generate_normals()
	var m := StandardMaterial3D.new()
	m.albedo_color = Color(0.075, 0.062, 0.055)
	m.roughness = 0.95
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	st.set_material(m)
	return st.commit()


static func _facing(dir: Vector3) -> Basis:
	dir = dir.normalized() if dir.length() > 0.01 else Vector3.UP
	return Basis.looking_at(dir, Vector3.UP if absf(dir.y) < 0.97 else Vector3.RIGHT)


## One puff of `kind` thrown along `dir`; `share` of its particles, `size` how far it is spread.
func puff(kind: String, at: Vector3, dir: Vector3, share := 1.0, size := 1.0) -> void:
	var list: Array = _sets[kind]
	var p: GPUParticles3D = list[_next[kind] % list.size()]
	_next[kind] += 1
	p.global_transform = Transform3D(_facing(dir).scaled(Vector3.ONE * size), at)
	p.amount_ratio = clampf(share, 0.05, 1.0)
	p.restart()


## An emitter lent out for as long as something burns; hand it back with `release`. Null when all are out.
func lend(kind: String) -> GPUParticles3D:
	for p in _sets[kind]:
		if not p.has_meta("lent"):
			p.set_meta("lent", true)
			p.amount_ratio = 1.0
			p.emitting = true
			return p
	return null


func release(p: GPUParticles3D) -> void:
	if not is_instance_valid(p):
		return
	p.emitting = false
	get_tree().create_timer(p.lifetime, false).timeout.connect(func() -> void:
		if is_instance_valid(p):
			p.remove_meta("lent"))


func flash(at: Vector3, color: Color, energy: float, reach := 2.6, seconds := 0.14) -> void:
	var l := _lights[_light_i % LIGHTS]
	_light_i += 1
	l.global_position = at
	l.light_color = color
	l.omni_range = reach
	l.light_energy = energy
	l.visible = true
	if l.has_meta("tw") and (l.get_meta("tw") as Tween).is_valid():
		(l.get_meta("tw") as Tween).kill()
	var tw := l.create_tween()
	l.set_meta("tw", tw)
	tw.tween_property(l, "light_energy", 0.0, seconds)
	tw.tween_callback(func() -> void: l.visible = false)


## Plays one of audio/sfx/<name>_0.ogg, _1.ogg ... at a place. Quiet about sounds that aren't there.
func sound(what: String, at: Vector3, db := 0.0, pitch := 1.0, spare := "") -> void:
	var pool := _pool(what)
	if pool.is_empty() and spare != "":
		pool = _pool(spare)
	if pool.is_empty():
		return
	var a := _voices[_voice_i % VOICES]
	_voice_i += 1
	a.stream = pool[randi() % pool.size()]
	a.global_position = at
	a.volume_db = db
	a.pitch_scale = pitch * randf_range(0.93, 1.08)
	a.play()


static func _pool(what: String) -> Array:
	if not _sounds.has(what):
		var out := []
		for f in [what + ".ogg", what + ".wav"]:
			if ResourceLoader.exists("res://audio/sfx/" + f):
				out.append(load("res://audio/sfx/" + f))
		for i in 6:
			if ResourceLoader.exists("res://audio/sfx/%s_%d.ogg" % [what, i]):
				out.append(load("res://audio/sfx/%s_%d.ogg" % [what, i]))
		_sounds[what] = out
	return _sounds[what]


# ------------------------------------------------------------------ what a bullet knocks out of them

## `dir` is the way the shot was going. A little comes back at the shooter, more goes out behind.
func wound(at: Vector3, dir: Vector3, zone: String, kind: String, living: bool, tint: Color) -> void:
	var back := (-dir + Vector3(0, 0.35, 0)).normalized()
	puff("ash", at, back, 0.42, 0.62)
	puff("cloth", at, back, 0.5 if zone != "head" else 0.15, 0.8)
	if living:
		puff("ash", at + dir * 0.18, dir, 0.4, 0.6)
	else:
		puff("spark", at, back, 0.85, 0.9)
		puff("char", at + dir * 0.10, (dir + Vector3(0, 0.25, 0)), 0.7, 0.9)
		flash(at - dir * 0.12, Color(0.72, 0.85, 1.0) if kind == "silver" else tint, 0.9)
	var name: String = {"head": "hit_head", "chest": "hit_body", "gut": "hit_gut"}.get(zone, "hit_limb")
	sound(name, at, 0.0, 1.0, "impact_flesh")
	if not living:
		sound("hit_cinder", at, -7.0)
