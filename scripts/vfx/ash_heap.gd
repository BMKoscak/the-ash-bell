class_name AshHeap
extends MeshInstance3D
## What is left of one of the dead: a low drift of ash the length of a man, with char in it that glows
## a while. A dozen lie about at most; the oldest is trodden flat first.

const MOST := 12
const KINDS := 3
static var _meshes: Array[ArrayMesh] = []
static var _mat: ShaderMaterial
static var _all: Array[AshHeap] = []
var _heat := 0.0
var _grown := 0.0
var _t := 0.0
var _seed := 0.0
var _tint := Color(1.0, 0.36, 0.08)


## Grows under a burning body: `lie` is his place on the ground, Z along his length.
static func under(scene: Node, lie: Transform3D, tint: Color, cold: bool) -> AshHeap:
	_prepare()
	_all = _all.filter(func(h) -> bool: return is_instance_valid(h) and not h.is_queued_for_deletion())
	while _all.size() >= MOST:
		(_all.pop_front() as AshHeap)._go()
	var h := AshHeap.new()
	h.name = "Ash heap"
	h.add_to_group("ash_heap")
	h.mesh = _meshes[randi() % KINDS]
	h.material_override = _mat
	h.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	h._tint = tint
	h._heat = 0.0 if cold else 1.0
	h._seed = randf() * 20.0
	h.visibility_range_end = 60.0
	scene.add_child(h)
	h.global_transform = lie
	h.set_grown(0.0)
	_all.append(h)
	return h


func set_grown(k: float) -> void:
	_grown = k
	_push()


func _process(delta: float) -> void:
	_t += delta
	if _heat > 0.0 and _grown >= 1.0:
		_heat = maxf(0.0, _heat - delta / 26.0)
		_push()
	elif _heat <= 0.0:
		set_process(false)


func _push() -> void:
	set_instance_shader_parameter("lie", Vector4(_grown, _heat, _seed, 0.0))
	set_instance_shader_parameter("tint", _tint)


func _go() -> void:
	var tw := create_tween()
	tw.tween_method(set_grown, 1.0, 0.0, 4.0)
	tw.tween_callback(queue_free)


static func _prepare() -> void:
	if _mat:
		return
	_mat = ShaderMaterial.new()
	_mat.shader = preload("res://shaders/ash_heap.gdshader")
	_mat.set_shader_parameter("noise", AshSkin.noise())
	for i in KINDS:
		_meshes.append(_drift(i * 31 + 7))


static func _drift(seed: int) -> ArrayMesh:
	var n := FastNoiseLite.new()
	n.seed = seed
	n.frequency = 2.4
	n.fractal_octaves = 4
	var rng := RandomNumberGenerator.new()
	rng.seed = seed
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var w := 22
	var l := 40
	# Three low mounds run together: head and shoulders, hips, and the thin drift of the legs.
	var mounds := [[Vector2(rng.randf_range(-0.06, 0.06), 0.42), 0.34, 0.085], [Vector2(rng.randf_range(-0.05, 0.05), -0.02), 0.31, 0.105], [Vector2(rng.randf_range(-0.12, 0.12), -0.50), 0.36, 0.045]]
	for j in l + 1:
		for i in w + 1:
			var p := Vector2((float(i) / w - 0.5) * 1.15, (float(j) / l - 0.5) * 2.1)
			var wob := n.get_noise_2d(p.x * 0.7, p.y * 0.7) * 0.16
			var h := 0.0
			for m in mounds:
				var d: float = (p - m[0]).length() / (m[1] + wob)
				h += m[2] * exp(-d * d * 1.5)
			h *= 0.82 + 0.6 * n.get_noise_2d(p.x * 2.6 + 9.0, p.y * 2.6)
			h += n.get_noise_2d(p.x * 9.0, p.y * 9.0) * 0.012 * clampf(h * 22.0, 0.0, 1.0)
			var edge := clampf((h - 0.006) / 0.020, 0.0, 1.0)
			st.set_color(Color(edge, 0, 0))
			st.add_vertex(Vector3(p.x, h - 0.004, p.y))
	for j in l:
		for i in w:
			var a := j * (w + 1) + i
			for k in [a, a + 1, a + w + 1, a + 1, a + w + 2, a + w + 1]:
				st.add_index(k)
	# Char, a few long bones burnt through, and lumps too stubborn to go.
	var base := (w + 1) * (l + 1)
	for c in 34:
		var m: Array = mounds[rng.randi() % 3]
		var p: Vector2 = m[0] + Vector2(rng.randfn(0.0, 0.17), rng.randfn(0.0, 0.17))
		var long := c < 6
		var s := Vector3(rng.randf_range(0.012, 0.034), rng.randf_range(0.008, 0.018), rng.randf_range(0.016, 0.040))
		if long:
			s = Vector3(0.011, 0.010, rng.randf_range(0.07, 0.15))
		var h := 0.0
		for q in mounds:
			var d: float = (p - q[0]).length() / q[1]
			h += q[2] * exp(-d * d * 1.5)
		var t := Transform3D(Basis.from_euler(Vector3(rng.randf_range(-0.35, 0.35), rng.randf() * TAU, rng.randf_range(-0.6, 0.6))), Vector3(p.x, h * 0.92 + 0.002, p.y))
		var ring := 5
		for e in 2:
			for r in ring:
				var a := TAU * r / ring
				var k := rng.randf_range(0.65, 1.1)
				st.set_color(Color(1.0, 1.0, 0.0 if not long else 1.0))
				st.add_vertex(t * Vector3(cos(a) * s.x * k, sin(a) * s.y * k, (e - 0.5) * 2.0 * s.z * rng.randf_range(0.8, 1.05)))
		for r in ring:
			var q0 := base + r
			var q1 := base + (r + 1) % ring
			for k in [q0, q0 + ring, q1, q1, q0 + ring, q1 + ring]:
				st.add_index(k)
		for r in range(1, ring - 1):
			for k in [base, base + r, base + r + 1, base + ring, base + ring + r + 1, base + ring + r]:
				st.add_index(k)
		base += ring * 2
	st.generate_normals()
	return st.commit()
