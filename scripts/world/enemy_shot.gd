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
var _mat: StandardMaterial3D

const BURST_SFX = preload("res://audio/sfx/flask_burst.ogg")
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
	var tm := TorusMesh.new()
	tm.inner_radius = 0.86
	tm.outer_radius = 1.0
	tm.rings = 72
	tm.ring_segments = 6
	s._ring.mesh = tm
	s._ring.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	s._mat = StandardMaterial3D.new()
	s._mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	s._mat.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	s._mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	s._mat.albedo_color = tint
	s._ring.material_override = s._mat
	s._ring.scale = Vector3(0.3, 0.6, 0.3)
	s.add_child(s._ring)
	Vfx.ash_burst(scene, at, 0.9)
	return s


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
	elif _burning:
		_burn(delta)
	else:
		_fly(delta)


func _alive() -> bool:
	return is_instance_valid(target) and target.health > 0


func _spread(_delta: float) -> void:
	var r := 0.4 + _age * RING_SPEED
	_ring.scale = Vector3(r, 0.9, r)
	_mat.albedo_color.a = clampf(1.0 - r / RING_REACH, 0.0, 1.0)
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
