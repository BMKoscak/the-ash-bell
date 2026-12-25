class_name EnemyShot
extends Node3D
## Things the enemies send at Eli: a thrown fire flask or spadeful of grave-coals (lobbed, leaves
## burning ground), and a ground shock that spreads as a ring and has to be jumped or dodged through.

var kind := "flask"
var velocity := Vector3.ZERO
var damage := 14
var target: Node3D
var _age := 0.0
var _burning := false
var _tick := 0.0
var _hit := false
var _ring: MeshInstance3D
var _mark: ShaderMaterial
var _delay := 1.0
var _reach := 1.3
var _tint := Color.WHITE

const BURST_SFX = preload("res://audio/sfx/flask_burst.ogg")
const PILLAR_SFX := "res://audio/sfx/fire_pillar.ogg"
const RING_SPEED := 9.5
const RING_REACH := 11.0


static func lob(scene: Node, from: Vector3, at: Vector3, who: Node3D, dmg: int) -> EnemyShot:
	var s := EnemyShot.new()
	s.target = who
	s.damage = dmg
	scene.add_child(s)
	s.global_position = from
	var flat := Vector3(at.x - from.x, 0.0, at.z - from.z)
	var time := clampf(flat.length() / 12.5, 0.55, 1.5)
	s.velocity = flat / time + Vector3.UP * ((at.y - from.y) / time + 0.5 * 14.0 * time)
	s.add_child(Vfx.fire(Vector3.ZERO, 0.09, 0.35, 10))
	s._light(1.6, 5.0)
	return s


static func shock(scene: Node, at: Vector3, who: Node3D, dmg: int, tint: Color) -> EnemyShot:
	var s := EnemyShot.new()
	s.kind = "shock"
	s.target = who
	s.damage = dmg
	scene.add_child(s)
	s.global_position = at + Vector3(0, 0.12, 0)
	s._ring = MeshInstance3D.new()
	# A low wall of fire running outward: low enough to jump.
	s._ring.mesh = BossFury._sleeve(1.0, 1.0, 1.0, 64)
	s._mark = BossFury._aura_material(tint, 1.6)
	s._mark.set_shader_parameter("around", 9.0)
	s._mark.set_shader_parameter("speed", 0.9)
	s._ring.material_override = s._mark
	s._ring.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	s._ring.scale = Vector3(0.3, 0.6, 0.3)
	s.add_child(s._ring)
	Vfx.ash_burst(scene, at, 0.9, true)
	return s


## The ground opens under a mark: a second's warning, then a column of fire.
static func pillar(scene: Node, at: Vector3, who: Node3D, dmg: int, tint: Color, delay: float, reach := 1.3) -> EnemyShot:
	var q := PhysicsRayQueryParameters3D.create(at + Vector3(0, 2.2, 0), at + Vector3(0, -3.0, 0), 1)
	var skip: Array[RID] = []
	for e in scene.get_tree().get_nodes_in_group("enemy"):
		if e is CollisionObject3D:
			skip.append(e.get_rid())
	if who is CollisionObject3D:
		skip.append(who.get_rid())
	q.exclude = skip
	var floor_hit: Dictionary = scene.get_viewport().world_3d.direct_space_state.intersect_ray(q)
	if floor_hit.is_empty() or floor_hit.normal.y < 0.6:
		return null
	var s := EnemyShot.new()
	s.kind = "pillar"
	s.target = who
	s.damage = dmg
	s._delay = delay
	s._reach = reach
	s._tint = tint
	scene.add_child(s)
	s.global_position = floor_hit.position + Vector3(0, 0.05, 0)
	s._ring = MeshInstance3D.new()
	var pm := PlaneMesh.new()
	pm.size = Vector2.ONE * reach * 2.2
	s._ring.mesh = pm
	s._ring.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	s._mark = ShaderMaterial.new()
	s._mark.shader = preload("res://shaders/strike_mark.gdshader")
	s._mark.set_shader_parameter("noise_tex", Vfx.noise_tex())
	s._mark.set_shader_parameter("tint", tint)
	s._mark.set_shader_parameter("bright", 2.4 * minf(1.0, BossFury.gain * 1.1))
	s._ring.material_override = s._mark
	s.add_child(s._ring)
	return s


## A sleeve of fire that leaps up and burns out. Hurts nobody by itself.
static func column(scene: Node, at: Vector3, tint: Color, tall: float, wide: float, life: float, lit := true) -> void:
	var c := MeshInstance3D.new()
	c.mesh = BossFury._sleeve(wide, wide * 0.55, 1.0)
	var m := BossFury._aura_material(tint, 1.5)
	m.set_shader_parameter("around", clampf(roundf(wide * 2.0), 1.0, 4.0))
	m.set_shader_parameter("rise", clampf(tall * 0.20, 0.3, 1.6))
	c.material_override = m
	c.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	scene.add_child(c)
	c.global_position = at
	var tw := c.create_tween()
	tw.tween_method(func(k: float) -> void:
		c.scale = Vector3(1.0, tall * k, 1.0)
		c.global_position.y = at.y + tall * k * 0.5, 0.15, 1.0, minf(0.16, life * 0.3)).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	tw.tween_method(func(k: float) -> void: m.set_shader_parameter("power", k), 1.5, 0.0, life)
	tw.tween_callback(c.queue_free)
	if lit:
		var l := OmniLight3D.new()
		l.light_color = tint
		l.light_energy = 1.7 * BossFury.gain
		l.omni_range = 4.0 + tall
		l.shadow_enabled = false
		scene.add_child(l)
		l.global_position = at + Vector3(0, 1.2, 0)
		var lt := l.create_tween()
		lt.tween_property(l, "light_energy", 0.0, life)
		lt.tween_callback(l.queue_free)


static var _erupt := {}

## Flames and sparks thrown up out of the ground, over in a second.
static func eruption(scene: Node, at: Vector3, tint: Color, reach: float) -> void:
	var key := "%s %.2f" % [tint.to_html(false), BossFury.gain]
	if not _erupt.has(key):
		var pm := ParticleProcessMaterial.new()
		pm.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_SPHERE
		pm.emission_sphere_radius = 0.55
		pm.direction = Vector3.UP
		pm.spread = 9.0
		pm.initial_velocity_min = 2.5
		pm.initial_velocity_max = 7.5
		pm.gravity = Vector3(0, -1.5, 0)
		pm.damping_min = 3.0
		pm.damping_max = 6.0
		pm.scale_min = 0.8
		pm.scale_max = 1.6
		pm.scale_curve = Vfx._curve_tex([Vector2(0, 0.5), Vector2(0.25, 1.0), Vector2(1, 0.6)])
		var q := QuadMesh.new()
		q.size = Vector2(1.5, 2.3)
		q.center_offset = Vector3(0, 0.9, 0)
		q.material = Vfx.tinted_flame(1.15 * BossFury.gain, tint)
		_erupt[key] = [pm, q, BossFury.spark_process(tint, 5.0, 11.0), BossFury.spark_quad(0.05)]
	var kit: Array = _erupt[key]
	for i in 2:
		var p := GPUParticles3D.new()
		p.one_shot = true
		p.explosiveness = 0.8
		p.amount = 8 if i == 0 else 26
		p.lifetime = 0.75 if i == 0 else 1.1
		p.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		p.visibility_aabb = AABB(Vector3(-3, -1, -3), Vector3(6, 9, 6))
		p.process_material = kit[i * 2]
		p.draw_pass_1 = kit[i * 2 + 1]
		if i == 1:
			p.transform_align = GPUParticles3D.TRANSFORM_ALIGN_Z_BILLBOARD_Y_TO_VELOCITY
		scene.add_child(p)
		p.global_position = at
		p.scale = Vector3.ONE * clampf(reach / 1.3, 0.7, 1.4)
		p.emitting = true
		p.finished.connect(p.queue_free)


func _warn(_delta: float) -> void:
	if _burning:
		_mark.set_shader_parameter("fade", clampf(1.0 - _age / 1.6, 0.0, 1.0))
		if _age > 1.6:
			queue_free()
		return
	_mark.set_shader_parameter("progress", clampf(_age / _delay, 0.0, 1.0))
	if _age < _delay:
		return
	_burning = true
	_age = 0.0
	eruption(get_parent(), global_position, _tint, _reach)
	var many := get_tree().get_nodes_in_group("pillar_lights").size()
	column(get_parent(), global_position, _tint, 4.6, _reach * 0.72, 0.6, many < 4)
	if many < 4:
		add_to_group("pillar_lights")
		var a := AudioStreamPlayer3D.new()
		a.stream = load(PILLAR_SFX) if ResourceLoader.exists(PILLAR_SFX) else BURST_SFX
		a.bus = "SFX"
		a.unit_size = 8.0
		a.max_distance = 60.0
		a.pitch_scale = randf_range(0.9, 1.12)
		add_child(a)
		a.play()
	if not _alive():
		return
	var d := target.global_position - global_position
	var flat := Vector2(d.x, d.z).length()
	if "camera_shake" in target:
		target.camera_shake = maxf(target.camera_shake, 0.4 * clampf(1.0 - flat / 9.0, 0.0, 1.0))
	if flat < _reach and absf(d.y) < 3.0 and float(target.get("dash_timer") if "dash_timer" in target else 0.0) <= 0.0:
		target.take_damage(damage)


func _light(energy: float, reach: float) -> void:
	var l := OmniLight3D.new()
	l.light_color = Color(1.0, 0.5, 0.18)
	l.light_energy = energy
	l.omni_range = reach
	l.shadow_enabled = false
	add_child(l)


func _physics_process(delta: float) -> void:
	_age += delta
	if kind == "shock":
		_spread(delta)
	elif kind == "pillar":
		_warn(delta)
	elif _burning:
		_burn(delta)
	else:
		_fly(delta)


func _alive() -> bool:
	return is_instance_valid(target) and target.health > 0


func _spread(_delta: float) -> void:
	var r := 0.4 + _age * RING_SPEED
	_ring.scale = Vector3(r, 0.95, r)
	_ring.position.y = 0.38
	_mark.set_shader_parameter("power", 1.6 * clampf((1.0 - r / RING_REACH) * 2.0, 0.0, 1.0))
	if _alive() and not _hit:
		var d := Vector2(target.global_position.x - global_position.x, target.global_position.z - global_position.z).length()
		if absf(d - r) < 0.7:
			# In the air or mid-quickstep it passes under him.
			var clear: bool = target.global_position.y - global_position.y > 0.3 or float(target.get("dash_timer") if "dash_timer" in target else 0.0) > 0.0
			if not clear:
				_hit = true
				target.take_damage(damage)
	if r >= RING_REACH:
		queue_free()


func _fly(delta: float) -> void:
	velocity.y -= 14.0 * delta
	var to := global_position + velocity * delta
	var q := PhysicsRayQueryParameters3D.create(global_position, to, 1)
	for e in get_tree().get_nodes_in_group("enemy"):
		if e is CollisionObject3D:
			q.exclude = q.exclude + [e.get_rid()]
	var hit := get_world_3d().direct_space_state.intersect_ray(q)
	global_position = to
	if _alive() and global_position.distance_to(target.global_position + Vector3(0, 1.0, 0)) < 0.85:
		target.take_damage(damage)
		_land(target.global_position)
	elif not hit.is_empty():
		_land(hit.position)
	elif _age > 5.0:
		queue_free()


func _land(at: Vector3) -> void:
	_burning = true
	_age = 0.0
	global_position = at
	for c in get_children():
		c.queue_free()
	add_child(Vfx.fire(Vector3.ZERO, 0.95, 0.8, 26))
	_light(2.4, 7.0)
	var a := AudioStreamPlayer3D.new()
	a.stream = BURST_SFX
	a.bus = "SFX"
	a.unit_size = 9.0
	a.max_distance = 80.0
	add_child(a)
	a.play()


func _burn(delta: float) -> void:
	_tick -= delta
	if _tick <= 0.0 and _alive() and target.global_position.distance_to(global_position) < 1.5:
		_tick = 0.7
		target.take_damage(7)
	if _age > 4.5:
		queue_free()
