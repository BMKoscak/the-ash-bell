class_name RailCountry
extends Node3D
## The country outside Number Nine. The train never moves: seven stretches of railway, 120 m each,
## slide past it and are dealt out again in front, so a night's run costs no more than a street.
## Kinds: plain, cut (rock walls), gorge (a long trestle), tunnel_in / tunnel_mid / tunnel_out, and
## brink, where the trestle at Coffin Creek stops in the air.

const LEN := 120.0
const SLOTS := 7
const AHEAD := -540.0          # centre of the furthest stretch
const BED := -1.95
const HALF := 150.0
const PIECE := 20.0

var speed := 0.0
var travelled := 0.0
var queue: Array[String] = []
var _live: Array = []          # {node, kind}
var _pool := {}                # kind -> [Node3D]
var _riders: Array[Node3D] = []
var _mat: ShaderMaterial
var _noise := FastNoiseLite.new()
var _rng := RandomNumberGenerator.new()


func build() -> void:
	name = "Country"
	set_meta("no_auto_collide", true)
	_rng.seed = 1888
	_noise.noise_type = FastNoiseLite.TYPE_SIMPLEX_SMOOTH
	_noise.frequency = 0.018
	_noise.fractal_octaves = 4
	_mat = ShaderMaterial.new()
	_mat.shader = load("res://shaders/rail_ground.gdshader")
	for pair in [["a", "gravelly_sand"], ["r", "rock_face_03"]]:
		_mat.set_shader_parameter("albedo_" + pair[0], load("res://assets/textures/pbr/%s/diff.jpg" % pair[1]))
		_mat.set_shader_parameter("normal_" + pair[0], load("res://assets/textures/pbr/%s/nor.jpg" % pair[1]))
	_mat.set_shader_parameter("macro_noise", Realism.terrain_material().get_shader_parameter("macro_noise"))
	for spec in [["plain", 6], ["cut", 2], ["gorge", 1], ["tunnel_in", 1], ["tunnel_mid", 3], ["tunnel_out", 1], ["brink", 1]]:
		_pool[spec[0]] = []
		for i in spec[1]:
			var n := _stretch(spec[0], i)
			n.visible = false
			add_child(n)
			_pool[spec[0]].append(n)
	for i in SLOTS:
		_deal("plain" if i < 4 else _pick(), AHEAD + LEN * (SLOTS - 1 - i))


func _process(delta: float) -> void:
	advance(speed * delta)


func advance(d: float) -> void:
	if d == 0.0:
		return
	travelled += d
	_mat.set_shader_parameter("scroll", fmod(travelled, 5000.0))   # a whole number of every pattern
	for s in _live:
		s.node.position.z += d
	for r in _riders.duplicate():
		if not is_instance_valid(r):
			_riders.erase(r)
			continue
		r.position.z += d
		if r.position.z > 320.0:
			_riders.erase(r)
			r.queue_free()
	for s in _live.duplicate():
		if s.node.position.z > AHEAD + LEN * SLOTS:
			var front := INF
			for o in _live:
				front = minf(front, o.node.position.z)
			_retire(s)
			_deal(queue.pop_front() if not queue.is_empty() else _pick(), front - LEN)


## Something standing by the line that slides away with the country (the halt, a signal).
func ride(n: Node3D) -> void:
	_riders.append(n)


## Puts these stretches next in line, beginning with the first one still lost in the snow ahead.
func splice(kinds: Array, beyond := -190.0) -> float:
	var ahead := _live.filter(func(s): return s.node.position.z < beyond)
	ahead.sort_custom(func(a, b): return a.node.position.z > b.node.position.z)
	var first: float = ahead[0].node.position.z if not ahead.is_empty() else 0.0
	for i in kinds.size():
		if i < ahead.size():
			var z: float = ahead[i].node.position.z
			_retire(ahead[i])
			_deal(kinds[i], z)
		else:
			queue.append(kinds[i])
	return first


## Lays the end of the line so that the broken rail is `ahead` metres past `front`.
func lay_brink(front: float, ahead: float) -> void:
	for s in _live.duplicate():
		_retire(s)
	queue.clear()
	var z := front - ahead
	_deal("brink", z)
	for i in 3:
		_deal("plain", z + LEN * (i + 1))
	_deal("plain", z - LEN)


func kind_at(z: float) -> String:
	for s in _live:
		if absf(s.node.position.z - z) <= LEN * 0.5:
			return s.kind
	return "plain"


## 1 deep inside the hill, 0 out under the sky.
func cover_at(z: float) -> float:
	for s in _live:
		var local: float = z - s.node.position.z
		if absf(local) > LEN * 0.5:
			continue
		match s.kind:
			"tunnel_mid": return 1.0
			"tunnel_in": return smoothstep(24.0, 8.0, local)
			"tunnel_out": return smoothstep(-24.0, -8.0, local)
	return 0.0


func set_snow(v: float) -> void:
	_mat.set_shader_parameter("snow", v)


func _pick() -> String:
	return "cut" if _rng.randf() < 0.22 and not _pool["cut"].is_empty() else "plain"


func _deal(kind: String, z: float) -> void:
	if _pool[kind].is_empty():
		kind = "plain"
	var n: Node3D = _pool[kind].pop_at(_rng.randi() % _pool[kind].size()) if not _pool[kind].is_empty() else null
	if n == null:
		return
	n.position = Vector3(0, 0, z)
	n.visible = true
	n.reset_physics_interpolation()
	_live.append({"node": n, "kind": kind})


func _retire(s: Dictionary) -> void:
	s.node.visible = false
	_pool[s.kind].append(s.node)
	_live.erase(s)


# ------------------------------------------------------------------ building a stretch

func _open_ground(x: float, z: float, seed_off: float) -> float:
	var ax := absf(x)
	var away := smoothstep(5.0, 46.0, ax)
	# Every stretch meets the next at the same height: the noise fades out toward its ends.
	var mid := pow(cos(clampf(z / LEN, -0.5, 0.5) * PI), 0.6)
	var roll := _noise.get_noise_2d(x + seed_off * 311.0, z + seed_off * 97.0) * 4.2 * away * mid
	var far := smoothstep(55.0, 150.0, ax) * (13.0 + 9.0 * _noise.get_noise_2d(x * 1.3, 900.0))
	var bank := 0.30 * _noise.get_noise_2d(x * 9.0 + seed_off * 53.0, z * 7.0) * smoothstep(2.2, 3.4, ax) * smoothstep(9.0, 4.5, ax) * mid
	return BED + roll + far + bank + 0.35 * smoothstep(3.0, 9.0, ax)


func height(kind: String, x: float, z: float, seed_off: float) -> float:
	var h := _open_ground(x, z, seed_off)
	var ax := absf(x)
	var rough := _noise.get_noise_2d(x * 3.0 + 40.0 * seed_off, z * 3.0)
	match kind:
		"cut":
			var along := smoothstep(58.0, 30.0, absf(z) + rough * 8.0)
			var chip := _noise.get_noise_2d(x * 14.0 + 7.0 * seed_off, z * 14.0)
			var t := smoothstep(4.6, 8.4, ax + rough * 1.6 + chip * 0.55)
			# Blasted rock breaks along its beds: benches, not one smooth ramp.
			var bed := t * 4.0
			t = lerpf(t, (floorf(bed) + smoothstep(0.35, 0.95, bed - floorf(bed))) / 4.0, 0.65)
			h += along * (t * (8.5 + rough * 5.0) + chip * 0.5 * smoothstep(5.0, 7.0, ax) - smoothstep(22.0, 60.0, ax) * 7.0)
		"gorge", "brink":
			var lip := 37.0 + rough * 3.0 * smoothstep(3.0, 9.0, ax)
			var inside := smoothstep(lip, lip - 9.0, absf(z)) if kind == "gorge" else smoothstep(lip, lip - 9.0, z) * smoothstep(-58.0, -46.0, z)
			h = lerpf(h, -17.5 + rough * 1.5 + ax * 0.02, inside)
		"tunnel_in", "tunnel_out", "tunnel_mid":
			var face := 1.0
			if kind == "tunnel_in":
				face = smoothstep(20.0, 13.0, z + (rough * 4.0 if ax > 5.0 else 0.0))
			elif kind == "tunnel_out":
				face = smoothstep(-20.0, -13.0, z + (rough * 4.0 if ax > 5.0 else 0.0))
			h += face * (15.0 + rough * 6.0 + _noise.get_noise_2d(x * 0.6, z * 0.6) * 10.0)
	return h


func _stretch(kind: String, index: int) -> Node3D:
	var root := Node3D.new()
	root.name = "%s %d" % [kind, index]
	var so := float(index) + float(kind.hash() % 17)
	var tunnel := kind.begins_with("tunnel")
	var ground := MeshInstance3D.new()
	ground.name = "Ground"
	ground.mesh = _ground(kind, so)
	ground.material_override = _mat
	root.add_child(ground)
	# The line itself.
	var track: Array[Transform3D] = []
	var trestle: Array[Transform3D] = []
	var bore: Array[Transform3D] = []
	for i in 6:
		var z := -50.0 + i * PIECE
		var at := Transform3D(Basis.IDENTITY, Vector3(0, 0, z))
		if kind == "gorge" and absf(z) < 40.0:
			trestle.append(at)
		elif kind != "brink":
			track.append(at)
		if tunnel and (kind == "tunnel_mid" or (kind == "tunnel_in" and z <= 10.0) or (kind == "tunnel_out" and z >= -10.0)):
			# The last length is cut short to end inside its portal.
			var mouth := kind != "tunnel_mid" and absf(z) == 10.0 and (z > 0.0) == (kind == "tunnel_in")
			bore.append(Transform3D(Basis.from_scale(Vector3(1, 1, 0.75)), Vector3(0, 0, 7.5 * signf(z))) if mouth else at)
	if kind == "brink":
		# 14 m of standing span ends in the air at z = 0; the rest is still trestle back to the lip.
		PropKit.place(root, "trestle_broken", Vector3.ZERO, 0.0, PropKit.TRAIN)
		trestle = [Transform3D(Basis.from_scale(Vector3(1, 1, 1.3)), Vector3(0, 0, 27.0))]
		track = [Transform3D(Basis.IDENTITY, Vector3(0, 0, 50.0))]
	many(root, "track_20", track)
	many(root, "trestle_20", trestle)
	many(root, "tunnel_20", bore)
	if kind == "tunnel_in":
		PropKit.place(root, "tunnel_portal", Vector3(0, 0, 15.2), PI, PropKit.TRAIN)
	elif kind == "tunnel_out":
		PropKit.place(root, "tunnel_portal", Vector3(0, 0, -15.2), 0.0, PropKit.TRAIN)
	if kind != "tunnel_mid":
		_plant(root, kind, so)
	if not tunnel and kind != "brink":
		_telegraph(root, kind, so)
	for mi in root.find_children("*", "GeometryInstance3D", true, false):
		(mi as GeometryInstance3D).gi_mode = GeometryInstance3D.GI_MODE_DISABLED
	return root


func _ground(kind: String, so: float) -> ArrayMesh:
	var xs: Array[float] = []
	var walls := kind == "cut"
	for v in [0.0, 1.2, 2.4, 3.2, 3.7, 4.1, 4.5, 4.9, 5.3, 5.7, 6.1, 6.5, 6.9, 7.3, 7.7, 8.1, 8.6, 9.2, 10.0, 11.0, 12.5, 14.0, 16.0, 18.0, 20.0, 25.0, 31.0, 38.0, 47.0, 58.0, 72.0, 90.0, 112.0, HALF] if walls else [0.0, 1.2, 2.4, 3.6, 4.6, 5.6, 6.8, 8.2, 10.0, 12.5, 16.0, 20.0, 25.0, 31.0, 38.0, 47.0, 58.0, 72.0, 90.0, 112.0, HALF]:
		xs.append(v)
		if v > 0.0:
			xs.push_front(-v)
	var fine := kind != "plain"
	var nz := 200 if walls else (80 if fine else 60)
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	st.set_smooth_group(0)
	for j in nz + 1:
		var z := -LEN * 0.5 + LEN * j / nz
		for x in xs:
			st.set_uv(Vector2(x, z))
			st.add_vertex(Vector3(x, height(kind, x, z, so), z))
	var w := xs.size()
	var tunnel := kind.begins_with("tunnel")
	for j in nz:
		var z0 := -LEN * 0.5 + LEN * j / nz
		var z1 := z0 + LEN / nz
		for i in w - 1:
			if tunnel and maxf(absf(xs[i]), absf(xs[i + 1])) < 3.7:
				# Leave the mouth of the bore open: only skin well above or below it is kept.
				var lo := minf(height(kind, xs[i], z0, so), height(kind, xs[i], z1, so))
				var hi := maxf(height(kind, xs[i], z0, so), height(kind, xs[i], z1, so))
				if hi > BED + 0.3 and lo < 5.0:
					continue
			var a := j * w + i
			st.add_index(a); st.add_index(a + 1); st.add_index(a + w)
			st.add_index(a + 1); st.add_index(a + w + 1); st.add_index(a + w)
	st.generate_normals()
	return st.commit()


## The same kit piece many times over in one draw call per material.
static func many(parent: Node3D, piece: String, at: Array, shadows := true) -> void:
	if at.is_empty():
		return
	var src := PropKit.make(piece, PropKit.TRAIN)
	for mi in src.find_children("*", "MeshInstance3D", true, false):
		var local := Transform3D.IDENTITY
		var n: Node = mi
		while n != src:
			local = (n as Node3D).transform * local
			n = n.get_parent()
		var mm := MultiMesh.new()
		mm.transform_format = MultiMesh.TRANSFORM_3D
		mm.mesh = (mi as MeshInstance3D).mesh
		mm.instance_count = at.size()
		for i in at.size():
			mm.set_instance_transform(i, at[i] * local)
		var out := MultiMeshInstance3D.new()
		out.name = piece
		out.multimesh = mm
		if not shadows:
			out.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		parent.add_child(out)
	src.free()


func _plant(root: Node3D, kind: String, so: float) -> void:
	var q := clampi(int(Settings.data.get("quality", 2)), 0, 3)
	var amount: float = [0.4, 0.65, 1.0, 1.3][q]
	for layer in [["wild_rooibos_bush", 34, 0.7, 1.5, 5.5, 44.0], ["searsia_burchellii", 9, 0.8, 1.5, 9.0, 70.0], ["namaqualand_rocks_01", 14, 0.8, 1.8, 5.0, 40.0],
			["rock_07", 9, 1.0, 3.0, 8.0, 80.0], ["namaqualand_boulder_04", 5, 1.4, 3.6, 12.0, 90.0], ["dead_quiver_trunk", 3, 0.9, 1.5, 9.0, 40.0], ["dead_tree_trunk_02", 2, 0.9, 1.5, 8.0, 30.0]]:
		var parts := FrontierScatter._parts(layer[0])
		if parts.is_empty():
			continue
		var by := {}
		for k in int(layer[1] * amount):
			var x := _rng.randf_range(layer[4], layer[5]) * (1.0 if _rng.randf() < 0.5 else -1.0)
			var z := _rng.randf_range(-56.0, 56.0)
			var y := height(kind, x, z, so)
			if absf(height(kind, x + 1.0, z, so) - y) > 0.7 or absf(height(kind, x, z + 1.0, so) - y) > 0.7 or y < -6.0:
				continue
			var pi := _rng.randi() % parts.size()
			var b := Basis(Vector3.UP, _rng.randf() * TAU).scaled(Vector3.ONE * _rng.randf_range(layer[2], layer[3]))
			if not by.has(pi):
				by[pi] = []
			by[pi].append(Transform3D(b, Vector3(x, y - 0.08, z)) * Transform3D(parts[pi].xf.basis, Vector3(0, parts[pi].xf.origin.y, 0)))
		for pi in by:
			var mm := MultiMesh.new()
			mm.transform_format = MultiMesh.TRANSFORM_3D
			mm.mesh = parts[pi].mesh
			mm.instance_count = by[pi].size()
			for i in by[pi].size():
				mm.set_instance_transform(i, by[pi][i])
			var mi := MultiMeshInstance3D.new()
			mi.multimesh = mm
			mi.material_override = parts[pi].override
			mi.layers = FrontierScatter.LAYER
			root.add_child(mi)


func _telegraph(root: Node3D, kind: String, so: float) -> void:
	for i in 3:
		var z := -40.0 + i * 40.0
		var y := height(kind, -7.4, z, so)
		if kind == "gorge" and absf(z) < 30.0:
			continue
		if kind == "cut":
			y = minf(y, 4.0)
		PropKit.place(root, "telegraph_pole", Vector3(-7.4, y - 0.1, z), PI * 0.5)
