class_name TonicSwig
extends Node3D
## A swallow of Wren's bitters, start to finish: up out of the coat, the cork thumbed off, the neck to
## his mouth and the bottle tipped back while it drains, then away and the back of a hand across the
## mouth. The bottle leads; the left hand is wrapped round it wherever it goes.

## When he has swallowed enough for it to count, and when the hand is free again.
const SWALLOWED := 1.75
const DONE := 2.35
const POP := 0.50
const STOW := 1.70
const NECK := 0.222             # bottle base to lip
const HOLD := 0.092             # how far up the bottle the middle of his palm is
const MOUTH := Vector3(0.012, -0.100, -0.075)
## The hollow of the closed hand, in the wrist bone's space: its middle, and the line a bottle lies
## along in it, from the little finger's side to the thumb's.
const FIST := Vector3(0.015, 0.030, -0.105)
const FIST_UP := Vector3(-0.905, 0.343, -0.252)
const FOREARM := Vector3(-0.039, 0.232, 0.972)

## [time, middle of the grip, way the neck points], both as the camera sees them.
const KEYS := [
	[0.00, Vector3(-0.19, -0.46, -0.20), Vector3(0.25, 0.95, 0.10)],
	[0.36, Vector3(-0.085, -0.165, -0.36), Vector3(0.16, 0.97, -0.12)],
	[0.46, Vector3(-0.085, -0.168, -0.36), Vector3(0.12, 0.98, -0.08)],
	[0.54, Vector3(-0.083, -0.156, -0.36), Vector3(0.20, 0.96, -0.16)],
	[0.66, Vector3(-0.080, -0.163, -0.35), Vector3(0.16, 0.97, -0.04)],
	[0.92, Vector3.INF, Vector3(0.20, 0.42, 0.88)],
	[1.18, Vector3.INF, Vector3(0.19, -0.12, 0.97)],
	[1.52, Vector3.INF, Vector3(0.18, -0.40, 0.90)],
	[1.72, Vector3(-0.075, -0.190, -0.32), Vector3(0.18, 0.90, 0.25)],
	[1.92, Vector3(-0.20, -0.44, -0.20), Vector3(0.20, 0.95, 0.15)],
	[2.06, Vector3(-0.060, -0.200, -0.21), Vector3(0.70, 0.70, 0.10)],
	[2.18, Vector3(-0.130, -0.205, -0.21), Vector3(0.62, 0.78, 0.05)],
	[2.35, Vector3(-0.24, -0.46, -0.16), Vector3(0.30, 0.95, 0.10)],
]

var t := 0.0
var _bottle: Node3D
var _cork: Array[Node3D] = []
var _cork_rest: Array[Transform3D] = []
var _liquid: MeshInstance3D
var _fill := 0.86
var _spilled := false
var plain := false              # a glass off the bar: no cork, no neck, and its own drink in it


func setup(bottle: Node3D) -> void:
	_bottle = bottle
	_bottle.set_meta("no_auto_collide", true)
	add_child(_bottle)
	for mi: MeshInstance3D in _bottle.find_children("*", "MeshInstance3D", true, false):
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		var n := String(mi.name)
		if n.begins_with("Cork") or n.begins_with("Wax"):
			_cork.append(mi)
			_cork_rest.append(mi.transform)
		elif n.begins_with("Glass"):
			var g := StandardMaterial3D.new()
			g.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
			g.albedo_color = Color(0.30, 0.10, 0.02, 0.66)
			g.roughness = 0.05
			g.metallic_specular = 0.8
			g.rim_enabled = true
			g.rim = 0.5
			g.render_priority = 1
			mi.material_override = g
	plain = _bottle.find_child("Whisky*", true, false) != null
	if plain:
		return
	var body := CylinderMesh.new()
	body.top_radius = 0.0385
	body.bottom_radius = 0.0385
	body.height = 0.128
	body.radial_segments = 28
	_liquid = MeshInstance3D.new()
	_liquid.name = "Bitters"
	_liquid.mesh = body
	_liquid.position.y = 0.070
	_liquid.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var m := ShaderMaterial.new()
	m.shader = preload("res://shaders/tonic_liquid.gdshader")
	_liquid.material_override = m
	_bottle.add_child(_liquid)


## Knocked out of his hand: no more of it is drunk, and the hand goes down with it.
func knock() -> void:
	if t < STOW:
		_spilled = true
		t = STOW + 0.06


## Moves everything on by `delta`; returns where the left wrist belongs, or null when it is over.
func step(delta: float, cam: Transform3D, shoulder: Vector3) -> Variant:
	t += delta
	if t >= DONE:
		return null
	var pose := _pose_at(t)
	var at: Vector3 = pose[0]
	var up: Vector3 = (pose[1] as Vector3).normalized()
	if t > 1.0 and t < 1.55:      # three swallows
		var g := sin((t - 1.0) / 0.55 * TAU * 1.5)
		at += Vector3(0, 0.0028, 0.0016) * g
	var y := (cam.basis * up).normalized()
	var grip := cam * at

	var wrist := fist_on(grip, y, shoulder, cam.basis)
	var z := y.cross(cam.basis.x).normalized()
	var turn := Basis(y.cross(z).normalized(), y, z)

	_bottle.global_transform = Transform3D(turn, grip - y * (0.045 if plain else HOLD))
	_bottle.visible = t < 1.93
	if plain:
		_bottle.find_child("Whisky*", true, false).visible = t < 1.4
		return wrist
	_uncork()
	if not _spilled:
		_fill = lerpf(0.86, 0.10, smoothstep(1.02, 1.56, t))
	_level(y)
	return wrist


## Where the left wrist goes for the closed hand to be round a bar through `grip` running along `y`,
## turned about the bar so the forearm behind it runs back to his shoulder.
static func fist_on(grip: Vector3, y: Vector3, shoulder: Vector3, cam: Basis) -> Transform3D:
	var side := cam.x if absf(y.dot(cam.x)) < 0.9 else cam.y
	var z := y.cross(side).normalized()
	var turn := Basis(y.cross(z).normalized(), y, z)
	var fz := FIST_UP.normalized().cross(Vector3.RIGHT).normalized()
	var fist := Basis(FIST_UP.normalized().cross(fz).normalized(), FIST_UP.normalized(), fz)
	var hand := turn * fist.inverse()
	var have := hand * FOREARM
	var want := shoulder + cam * Vector3(-0.12, -0.22, 0.0) - grip
	have = (have - y * have.dot(y)).normalized()
	want = (want - y * want.dot(y)).normalized()
	hand = Basis(y, have.signed_angle_to(want, y)) * hand
	return Transform3D(hand, grip - hand * FIST)


func _pose_at(at: float) -> Array:
	var i := 0
	while i < KEYS.size() - 2 and at > KEYS[i + 1][0]:
		i += 1
	var a: Array = KEYS[i]
	var b: Array = KEYS[i + 1]
	var u := smoothstep(float(a[0]), float(b[0]), at)
	return [_grip_of(a).lerp(_grip_of(b), u), (a[2] as Vector3).slerp(b[2], u)]


## A key with no place of its own has the lip of the bottle at his mouth.
func _grip_of(k: Array) -> Vector3:
	if (k[1] as Vector3).is_finite():
		return k[1]
	return MOUTH - (k[2] as Vector3).normalized() * (NECK - HOLD)


## The thumb pushes, the cork goes up and off over his knuckles.
func _uncork() -> void:
	var push := smoothstep(0.40, POP, t) * 0.007
	var fly := maxf(0.0, t - POP)
	for i in _cork.size():
		var c := _cork[i]
		c.visible = fly < 0.45
		var mid := Vector3(0, 0.222, 0)
		var off := Vector3(-0.55 * fly, push + 1.25 * fly - 4.0 * fly * fly, -0.25 * fly)
		c.transform = Transform3D(Basis(), mid + off) * Transform3D(Basis(Vector3(0.4, 0, 1).normalized(), 17.0 * fly), Vector3.ZERO) * Transform3D(Basis(), -mid) * _cork_rest[i]


## Where the bitters stand: between the lowest and highest corner of the bottle as it lies now.
func _level(y: Vector3) -> void:
	var c := _liquid.global_position
	var half := 0.064 * absf(y.y) + 0.0385 * sqrt(maxf(0.0, 1.0 - y.y * y.y))
	(_liquid.material_override as ShaderMaterial).set_shader_parameter("level", c.y - half + 2.0 * half * _fill)
