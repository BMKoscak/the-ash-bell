class_name FrontierTerrain
extends RefCounted
## Builds the frontier ground from Frontier's baked heightmap: 100 m chunks of 2 m grid
## (4 m on Low quality), one heightmap collider, and the
## frontier terrain shader (sand, hardpan, rock, stage road, sandstone cliffs).

const SHADER := preload("res://shaders/frontier_terrain.gdshader")

static var _material: ShaderMaterial


static func material() -> ShaderMaterial:
	if _material:
		return _material
	var m := ShaderMaterial.new()
	m.shader = SHADER
	var sets := [["a", "gravelly_sand"], ["b", "dry_ground_rocks"], ["c", "red_mud_stones"], ["r", "muddy_tracks"], ["k", "red_sandstone_wall"]]
	for pair in sets:
		var dir: String = Realism.PBR_ROOT + pair[1] + "/"
		m.set_shader_parameter("albedo_" + pair[0], load(dir + "diff.jpg"))
		m.set_shader_parameter("normal_" + pair[0], load(dir + "nor.jpg"))
		m.set_shader_parameter("rough_" + pair[0], load(dir + "rough.jpg"))
	var noise := FastNoiseLite.new()
	noise.noise_type = FastNoiseLite.TYPE_SIMPLEX_SMOOTH
	noise.frequency = 0.004
	noise.fractal_octaves = 4
	var nt := NoiseTexture2D.new()
	nt.width = 512
	nt.height = 512
	nt.seamless = true
	nt.noise = noise
	m.set_shader_parameter("macro_noise", nt)
	_material = m
	return m


static func _holed(mat: ShaderMaterial, r: Rect2) -> ShaderMaterial:
	if _pierced == null:
		_pierced = mat.duplicate()
		var sh := Shader.new()
		sh.code = SHADER.code.replace("void fragment() {", "uniform vec4 hole;\nvoid fragment() {\n\tif (wpos.x > hole.x && wpos.x < hole.z && wpos.z > hole.y && wpos.z < hole.w) { discard; }")
		_pierced.shader = sh
	_pierced.set_shader_parameter("hole", Vector4(r.position.x, r.position.y, r.end.x, r.end.y))
	return _pierced


static var _pierced: ShaderMaterial


static func build(parent: Node3D, hole := Rect2()) -> Node3D:
	Frontier.setup()
	var hm := Frontier.heights()
	var root := Node3D.new()
	root.name = "FrontierTerrain"
	root.set_meta("no_auto_collide", true)
	parent.add_child(root)
	var n := Frontier.GRID
	var per := int(Frontier.CHUNK / Frontier.STEP)  # cells per chunk side (50)
	var chunks := int(Frontier.HALF * 2.0 / Frontier.CHUNK)
	var mat := material()
	var q := clampi(int(Settings.data.get("quality", 2)), 0, 3)
	for cz in chunks:
		for cx in chunks:
			var x0 := cx * per
			var z0 := cz * per
			# Each chunk sits at its own centre, so culling and sorting work per chunk.
			var centre := Vector3(-Frontier.HALF + (cx + 0.5) * Frontier.CHUNK, 0.0, -Frontier.HALF + (cz + 0.5) * Frontier.CHUNK)
			var stride := 2 if (q <= 1 or (q == 2 and centre.length() > 260.0)) else 1
			var min_h := INF
			var max_h := -INF
			for gz_i in range(z0, mini(z0 + per + 1, n), stride):
				for gx_i in range(x0, mini(x0 + per + 1, n), stride):
					var hh := hm[gz_i * n + gx_i]
					min_h = minf(min_h, hh)
					max_h = maxf(max_h, hh)
			var mi := MeshInstance3D.new()
			mi.name = "chunk_%d_%d" % [cx, cz]
			mi.mesh = _chunk_mesh(hm, n, x0, z0, per, stride, centre)
			mi.position = centre
			mi.material_override = mat
			# The crypt stair goes down through this ground: the chunks under the chapel leave a gap.
			if hole.has_area() and Rect2(centre.x - 50.0, centre.z - 50.0, 100.0, 100.0).intersects(hole):
				mi.material_override = _holed(mat, hole)
			mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON if (q >= 2 and (max_h - min_h) >= 6.0) else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			root.add_child(mi)
	var body := StaticBody3D.new()
	body.name = "FrontierCollision"
	var shape := HeightMapShape3D.new()
	shape.map_width = n
	shape.map_depth = n
	if hole.has_area():
		hm = hm.duplicate()
		for z in [-42.0, -44.0, -46.0]:
			hm[int((z + Frontier.HALF) / Frontier.STEP) * n + int(Frontier.HALF / Frontier.STEP)] = NAN
	shape.map_data = hm
	var cs := CollisionShape3D.new()
	cs.shape = shape
	cs.scale = Vector3(Frontier.STEP, 1.0, Frontier.STEP)
	body.add_child(cs)
	root.add_child(body)
	return root


## One chunk at stride `lod` (1 = every 2 m cell). Vertex colour: r = road, g = site pad.
static func _chunk_mesh(hm: PackedFloat32Array, n: int, x0: int, z0: int, per: int, lod: int, centre: Vector3) -> ArrayMesh:
	var cells := per / lod
	var side := cells + 1
	var verts := PackedVector3Array()
	var norms := PackedVector3Array()
	var cols := PackedColorArray()
	var uvs := PackedVector2Array()
	verts.resize(side * side)
	norms.resize(side * side)
	cols.resize(side * side)
	uvs.resize(side * side)
	var st := Frontier.STEP
	for j in side:
		for i in side:
			var gx := mini(x0 + i * lod, n - 1)
			var gz := mini(z0 + j * lod, n - 1)
			var x := -Frontier.HALF + gx * st
			var z := -Frontier.HALF + gz * st
			var h := hm[gz * n + gx]
			var hl := hm[gz * n + maxi(gx - 1, 0)]
			var hr := hm[gz * n + mini(gx + 1, n - 1)]
			var hd := hm[maxi(gz - 1, 0) * n + gx]
			var hu := hm[mini(gz + 1, n - 1) * n + gx]
			var k := j * side + i
			verts[k] = Vector3(x, h, z) - centre
			norms[k] = Vector3(hl - hr, 2.0 * st, hd - hu).normalized()
			uvs[k] = Vector2(x, z)
			var rd := Frontier.road_distance(x, z)
			var road := 1.0 - smoothstep(Frontier.ROAD_HALF - 1.0, Frontier.ROAD_HALF + 2.5, rd)
			cols[k] = Color(road, _pad_weight(x, z), 0.0, 1.0)
	var idx := PackedInt32Array()
	idx.resize(cells * cells * 6)
	var w := 0
	for j in cells:
		for i in cells:
			var a := j * side + i
			var b := a + 1
			var c := a + side
			var d := c + 1
			idx[w] = a; idx[w + 1] = b; idx[w + 2] = c
			idx[w + 3] = c; idx[w + 4] = b; idx[w + 5] = d
			w += 6
	var arr := []
	arr.resize(Mesh.ARRAY_MAX)
	arr[Mesh.ARRAY_VERTEX] = verts
	arr[Mesh.ARRAY_NORMAL] = norms
	arr[Mesh.ARRAY_COLOR] = cols
	arr[Mesh.ARRAY_TEX_UV] = uvs
	arr[Mesh.ARRAY_INDEX] = idx
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr)
	return mesh


static func _pad_weight(x: float, z: float) -> float:
	var best := 0.0
	for id in Frontier.SITES:
		var s: Dictionary = Frontier.SITES[id]
		if s.radius <= 0.0:
			continue
		var d := Vector2(x, z).distance_to(s.pos)
		best = maxf(best, 1.0 - smoothstep(s.radius * 0.6, s.radius + 6.0, d))
	return best
