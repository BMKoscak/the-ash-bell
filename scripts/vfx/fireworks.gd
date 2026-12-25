class_name Fireworks
extends Node3D
## Black-powder rockets: a spark-shedding climb, then shells that light the town below them.
## Shell kinds: peony, ring, willow, palm, crackle, comet. `write()` hangs a year in the sky.

const LAUNCH := ["res://audio/sfx/rocket_launch_0.ogg", "res://audio/sfx/rocket_launch_1.ogg"]
const BOOM := ["res://audio/sfx/firework_boom_0.ogg", "res://audio/sfx/firework_boom_1.ogg"]
const CRACKLE := ["res://audio/sfx/firework_crackle_0.ogg", "res://audio/sfx/firework_crackle_1.ogg"]

const GOLD := Color(1.0, 0.52, 0.12)
const RED := Color(1.0, 0.06, 0.05)
const GREEN := Color(0.06, 1.0, 0.18)
const BLUE := Color(0.10, 0.28, 1.0)
const WHITE := Color(1.0, 0.95, 0.85)
const VIOLET := Color(0.55, 0.12, 1.0)

## 5x7 figures for the year.
const FIGURES := {
	"0": [14, 17, 19, 21, 25, 17, 14], "1": [4, 12, 4, 4, 4, 4, 14], "2": [14, 17, 1, 2, 4, 8, 31],
	"3": [30, 1, 1, 14, 1, 1, 30], "4": [2, 6, 10, 18, 31, 2, 2], "5": [31, 16, 30, 1, 1, 17, 14],
	"6": [14, 16, 16, 30, 17, 17, 14], "7": [31, 1, 2, 4, 8, 8, 8], "8": [14, 17, 17, 14, 17, 17, 14],
	"9": [14, 17, 17, 15, 1, 1, 14]}

var _flash: Array[OmniLight3D] = []
var _next := 0
static var _tex: GradientTexture2D


func _ready() -> void:
	# Three lights take turns, so a finale never asks for more.
	for i in 3:
		var l := OmniLight3D.new()
		l.light_energy = 0.0
		l.omni_range = 130.0
		l.omni_attenuation = 0.55
		l.light_specular = 0.6
		l.shadow_enabled = false
		l.visible = false
		add_child(l)
		_flash.append(l)


static func _amount(n: int) -> int:
	return int(n * [0.45, 0.7, 1.0, 1.25][clampi(int(Settings.data.get("quality", 2)), 0, 3)])


## Unshaded and additive, coloured only by the particle: `energy` lifts the core over the bloom
## threshold without bleaching the hue.
static func _spark_mat(energy: float) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	m.vertex_color_use_as_albedo = true
	m.albedo_color = Color(energy, energy, energy, 1.0)
	m.albedo_texture = _glow_tex()
	m.disable_fog = true
	m.disable_receive_shadows = true
	return m


## A hot point in a wide, soft skirt that reaches zero well inside the quad.
static func _glow_tex() -> GradientTexture2D:
	if _tex == null:
		var g := Gradient.new()
		g.offsets = PackedFloat32Array([0.0, 0.12, 0.3, 0.55, 0.8, 1.0])
		g.colors = PackedColorArray([Color(1, 1, 1, 1), Color(1, 1, 1, 0.72), Color(1, 1, 1, 0.3), Color(1, 1, 1, 0.09), Color(1, 1, 1, 0.015), Color(1, 1, 1, 0)])
		_tex = GradientTexture2D.new()
		_tex.gradient = g
		_tex.fill = GradientTexture2D.FILL_RADIAL
		_tex.fill_from = Vector2(0.5, 0.5)
		_tex.fill_to = Vector2(0.5, 0.0)
		_tex.width = 128
		_tex.height = 128
	return _tex


## One rocket from `from` to `to`; the shell bursts on arrival.
func launch(from: Vector3, to: Vector3, color: Color, kind := "peony", size := 1.0, loud := true) -> void:
	var rocket := Node3D.new()
	add_child(rocket)
	rocket.global_position = from
	var trail := GPUParticles3D.new()
	trail.amount = _amount(110)
	trail.lifetime = 0.9
	trail.local_coords = false
	trail.visibility_aabb = AABB(Vector3(-40, -80, -40), Vector3(80, 160, 80))
	var pm := ParticleProcessMaterial.new()
	pm.direction = Vector3.DOWN
	pm.spread = 14.0
	pm.initial_velocity_min = 2.0
	pm.initial_velocity_max = 6.0
	pm.gravity = Vector3(0, -5, 0)
	pm.scale_min = 0.4
	pm.scale_max = 1.1
	pm.color_ramp = Vfx._ramp([[0.0, Color(1, 0.95, 0.8, 1)], [0.3, Color(1, 0.6, 0.2, 1)], [1.0, Color(0.6, 0.12, 0.02, 0)]])
	trail.process_material = pm
	var q := QuadMesh.new()
	q.size = Vector2(0.34, 0.34)
	var mat := _spark_mat(6.0)
	mat.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
	q.material = mat
	trail.draw_pass_1 = q
	rocket.add_child(trail)
	var rise := clampf(from.distance_to(to) / 34.0, 0.8, 1.7)
	if loud:
		_sound(LAUNCH, from, 0.0, 16.0)
	var wob := randf_range(-1.6, 1.6)
	var tw := create_tween()
	tw.tween_method(func(t: float) -> void:
		var e := 1.0 - pow(1.0 - t, 1.7)
		rocket.global_position = from.lerp(to, e) + Vector3(sin(t * 9.0) * wob * (1.0 - t), 0, 0), 0.0, 1.0, rise)
	tw.tween_callback(func() -> void:
		trail.emitting = false
		burst(to, color, kind, size)
		get_tree().create_timer(1.2).timeout.connect(rocket.queue_free))


func burst(at: Vector3, color: Color, kind := "peony", size := 1.0) -> void:
	match kind:
		"willow":
			_shell(at, GOLD, 460, 21.0 * size, 5.2, -3.0, 4.2, 1.1, 0.0, 2.6)
		"ring":
			_shell(at, color, 190, 29.0 * size, 2.9, -2.4, 7.5, 1.3, 90.0, 1.4)
			_shell(at, WHITE.lerp(GOLD, 0.4), 140, 12.0 * size, 2.2, -2.0, 6.0, 0.9)
		"palm":
			_shell(at, GOLD, 70, 30.0 * size, 3.6, -5.5, 5.5, 2.4, 0.0, 4.0)
			_shell(at, color, 200, 15.0 * size, 2.6, -2.5, 6.0, 1.1)
		"crackle":
			_shell(at, color, 320, 26.0 * size, 2.4, -2.6, 7.5, 1.2, 0.0, 1.3)
			get_tree().create_timer(1.1).timeout.connect(func() -> void:
				_twinkle(at, 13.0 * size)
				_sound(CRACKLE, at, 3.0, 60.0))
		_:
			_shell(at, color, 420, 30.0 * size, 3.1, -2.6, 7.5, 1.35, 0.0, 1.5)
			_shell(at, WHITE.lerp(color, 0.35), 150, 15.0 * size, 2.3, -2.4, 6.0, 0.9)
	_light(at, color.lerp(GOLD, 0.25), size)
	_glare(at, color, size)
	_sound(BOOM, at, 5.0, 70.0)


func _shell(at: Vector3, color: Color, count: int, speed: float, life: float, fall: float, drag: float, width := 1.0, flat := 0.0, streak := 1.0) -> void:
	var p := GPUParticles3D.new()
	p.one_shot = true
	p.explosiveness = 0.98
	p.amount = _amount(int(count * 1.5))
	p.lifetime = life
	p.randomness = 0.25
	p.local_coords = false
	p.visibility_aabb = AABB(Vector3(-60, -60, -60), Vector3(120, 120, 120))
	p.transform_align = GPUParticles3D.TRANSFORM_ALIGN_Z_BILLBOARD_Y_TO_VELOCITY
	var pm := ParticleProcessMaterial.new()
	pm.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_SPHERE
	pm.emission_sphere_radius = 0.4
	pm.direction = Vector3(0, 0, 1) if flat > 0.0 else Vector3.UP
	pm.spread = 180.0
	pm.flatness = 1.0 if flat > 0.0 else 0.0
	pm.initial_velocity_min = speed * (0.95 if flat > 0.0 else 0.72)
	pm.initial_velocity_max = speed * 1.08
	pm.gravity = Vector3(0.5, fall, 0)
	pm.damping_min = drag * 0.85
	pm.damping_max = drag
	pm.scale_min = 0.7
	pm.scale_max = 1.25
	pm.scale_curve = Vfx._curve_tex([Vector2(0, 1.0), Vector2(0.55, 0.85), Vector2(1, 0.25)])
	pm.color_ramp = Vfx._ramp([[0.0, Color(1.6, 1.5, 1.4, 1)], [0.07, Color(color.lerp(Color.WHITE, 0.12) * 1.25, 1)], [0.55, Color(color, 0.95)], [0.8, Color(color * 0.7, 0.55)], [1.0, Color(color * 0.25, 0.0)]])
	p.process_material = pm
	var q := QuadMesh.new()
	q.size = Vector2(0.62 * width, 1.9 * streak)
	q.material = _spark_mat(2.4)
	p.draw_pass_1 = q
	add_child(p)
	p.global_position = at
	if flat > 0.0:
		p.rotation = Vector3(randf_range(-0.7, 0.7), randf_range(-0.7, 0.7), 0)
	p.emitting = true
	p.finished.connect(p.queue_free)


## A cloud of pops after the shell has opened.
func _twinkle(at: Vector3, radius: float) -> void:
	var p := GPUParticles3D.new()
	p.one_shot = true
	p.explosiveness = 0.25
	p.amount = _amount(420)
	p.lifetime = 1.1
	p.visibility_aabb = AABB(Vector3.ONE * -radius * 2.0, Vector3.ONE * radius * 4.0)
	var pm := ParticleProcessMaterial.new()
	pm.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_SPHERE
	pm.emission_sphere_radius = radius
	pm.spread = 180.0
	pm.initial_velocity_max = 2.0
	pm.gravity = Vector3(0, -2, 0)
	pm.scale_min = 0.5
	pm.scale_max = 1.6
	pm.color_ramp = Vfx._ramp([[0.0, Color(1, 1, 1, 0)], [0.05, Color(1, 1, 0.9, 1)], [0.16, Color(1, 0.8, 0.4, 0.1)], [0.22, Color(1, 1, 0.9, 1)], [0.4, Color(1, 0.7, 0.3, 0)], [1.0, Color(1, 0.6, 0.2, 0)]])
	p.process_material = pm
	var q := QuadMesh.new()
	q.size = Vector2(1.3, 1.3)
	var m := _spark_mat(3.5)
	m.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
	q.material = m
	p.draw_pass_1 = q
	add_child(p)
	p.global_position = at + Vector3(0, -2.0, 0)
	p.emitting = true
	p.finished.connect(p.queue_free)


func _light(at: Vector3, color: Color, size: float) -> void:
	var l := _flash[_next]
	_next = (_next + 1) % _flash.size()
	l.global_position = at
	l.light_color = color
	l.visible = true
	l.light_energy = 5.5 * size
	if l.has_meta("tw") and is_instance_valid(l.get_meta("tw")):
		(l.get_meta("tw") as Tween).kill()
	var tw := create_tween()
	tw.tween_property(l, "light_energy", 0.0, 1.5).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	tw.tween_callback(func() -> void: l.visible = false)
	l.set_meta("tw", tw)


func _glare(at: Vector3, color: Color, size: float) -> void:
	var s := MeshInstance3D.new()
	var q := QuadMesh.new()
	q.size = Vector2.ONE * 70.0 * size
	var m := _spark_mat(0.55)
	m.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
	m.albedo_color = Color(color.r, color.g, color.b, 0.6)
	q.material = m
	s.mesh = q
	s.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(s)
	s.global_position = at
	var tw := create_tween()
	tw.tween_property(m, "albedo_color", Color(0, 0, 0, 0), 0.7).set_ease(Tween.EASE_OUT)
	tw.tween_callback(s.queue_free)


## Figures drawn in slow sparks, `wide` metres across, facing +Z.
func write(text: String, at: Vector3, wide: float, color: Color, life := 6.0) -> void:
	var pts := PackedVector3Array()
	var cells := text.length() * 6 - 1
	var step := wide / cells
	for c in text.length():
		var rows: Array = FIGURES.get(text[c], [])
		for r in rows.size():
			for b in 5:
				if int(rows[r]) & (16 >> b):
					for k in 9:
						pts.append(Vector3((c * 6 + b - cells * 0.5 + 0.5 + randf_range(-0.42, 0.42)) * step, (3.0 - r + randf_range(-0.42, 0.42)) * step, randf_range(-0.2, 0.2) * step))
	var img := Image.create(pts.size(), 1, false, Image.FORMAT_RGBF)
	for i in pts.size():
		img.set_pixel(i, 0, Color(pts[i].x, pts[i].y, pts[i].z))
	var p := GPUParticles3D.new()
	p.one_shot = true
	p.explosiveness = 0.92
	p.amount = pts.size() * 3
	p.lifetime = life
	p.randomness = 0.3
	p.visibility_aabb = AABB(Vector3(-wide, -wide * 0.6, -10), Vector3(wide * 2, wide * 1.2, 20))
	var pm := ParticleProcessMaterial.new()
	pm.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_POINTS
	pm.emission_point_texture = ImageTexture.create_from_image(img)
	pm.emission_point_count = pts.size()
	pm.spread = 180.0
	pm.initial_velocity_max = 0.35
	pm.gravity = Vector3(0, -0.12, 0)
	pm.scale_min = 0.45
	pm.scale_max = 1.35
	pm.color_ramp = Vfx._ramp([[0.0, Color(1.5, 1.4, 1.2, 1)], [0.12, Color(color, 1)], [0.7, Color(color, 0.95)], [1.0, Color(color * 0.4, 0)]])
	p.process_material = pm
	var q := QuadMesh.new()
	q.size = Vector2.ONE * step * 0.62
	var m := _spark_mat(1.5)
	m.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
	q.material = m
	p.draw_pass_1 = q
	add_child(p)
	p.global_position = at
	p.scale = Vector3.ONE * 0.05
	create_tween().tween_property(p, "scale", Vector3.ONE, 0.7).set_trans(Tween.TRANS_EXPO).set_ease(Tween.EASE_OUT)
	p.emitting = true
	p.finished.connect(p.queue_free)
	_light(at, color, 1.4)
	_glare(at, color, 1.2)
	_sound(BOOM, at, 5.0, 80.0)


## Sound comes in late, the way it does from across a valley.
func _sound(pool: Array, at: Vector3, db: float, unit: float) -> void:
	var cam := get_viewport().get_camera_3d()
	var late := clampf((cam.global_position.distance_to(at) if cam else 0.0) / 343.0, 0.0, 0.6)
	get_tree().create_timer(maxf(late, 0.01)).timeout.connect(func() -> void:
		var a := AudioStreamPlayer3D.new()
		a.stream = load(pool[randi() % pool.size()])
		a.bus = "SFX"
		a.volume_db = db
		a.unit_size = unit
		a.max_db = 3.0
		a.max_distance = 600.0
		a.attenuation_filter_cutoff_hz = 20500.0
		a.pitch_scale = randf_range(0.88, 1.08)
		add_child(a)
		a.global_position = at
		a.finished.connect(a.queue_free)
		a.play())
