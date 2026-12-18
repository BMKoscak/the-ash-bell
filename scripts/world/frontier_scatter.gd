class_name FrontierScatter
extends RefCounted
## Dresses the whole basin with Poly Haven scans (scrub, succulents, rocks, dead trees,
## quiver trees, talus boulders) as MultiMeshes bucketed into 200 m cells, so each cell
## culls on its own and small plants stop drawing beyond a few hundred metres.

const CELL := 200.0

## id, count, min/max scale, max slope, visible range (0 = always), collide radius factor
const LAYERS := [
	["wild_rooibos_bush", 2600, 0.7, 1.6, 0.22, 240.0, 0.0],
	["didelta_spinosa", 1800, 0.7, 1.4, 0.22, 200.0, 0.0],
	["leipoldtia_schultzei", 1400, 0.8, 1.5, 0.25, 160.0, 0.0],
	["cheiridopsis_succulent", 1200, 0.8, 1.6, 0.25, 140.0, 0.0],
	["othonna_cerarioides", 600, 0.8, 1.4, 0.25, 160.0, 0.0],
	["searsia_burchellii", 520, 0.8, 1.4, 0.2, 520.0, 0.35],
	["dry_branches_medium_01", 700, 0.8, 1.5, 0.3, 140.0, 0.0],
	["namaqualand_stones_01", 900, 0.8, 1.6, 0.4, 150.0, 0.0],
	["namaqualand_rocks_01", 900, 0.8, 2.0, 0.45, 260.0, 0.0],
	["rock_07", 420, 1.0, 3.2, 0.45, 600.0, 0.5],
	["rock_09", 420, 1.0, 3.2, 0.45, 600.0, 0.5],
	["namaqualand_boulder_04", 260, 1.4, 4.0, 0.5, 0.0, 0.55],
	["namaqualand_boulder_05", 260, 1.4, 4.0, 0.5, 0.0, 0.55],
	["dead_tree_trunk_02", 160, 0.8, 1.4, 0.2, 700.0, 0.2],
	["dead_quiver_trunk", 140, 0.8, 1.3, 0.2, 700.0, 0.2],
	["quiver_tree_01", 110, 0.8, 1.3, 0.2, 0.0, 0.2],
]


static func build(parent: Node3D, seed_value := 1891) -> Node3D:
	var root := Node3D.new()
	root.name = "Frontier scatter (Poly Haven CC0 scans)"
	parent.add_child(root)
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_value
	var body := StaticBody3D.new()
	body.name = "Scatter collision"
	root.add_child(body)
	for layer in LAYERS:
		_layer(root, body, rng, layer)
	_talus(root, body, rng)
	return root


## Every mesh in a scan, with its transform relative to the scan's root.
static func _parts(id: String) -> Array:
	var ps := SetDressing.scene(id)
	if ps == null:
		return []
	var inst := ps.instantiate() as Node3D
	var out := []
	for c in inst.find_children("*", "MeshInstance3D", true, false):
		var mi := c as MeshInstance3D
		var xf := Transform3D.IDENTITY
		var p: Node = mi
		while p and p != inst:
			if p is Node3D:
				xf = (p as Node3D).transform * xf
			p = p.get_parent()
		var ov: Material = mi.material_override
		if ov == null and mi.mesh.get_surface_count() == 1 and mi.get_surface_override_material(0):
			ov = mi.get_surface_override_material(0)
		out.append({"mesh": mi.mesh, "xf": xf, "override": ov})
	inst.free()
	return out


static func _near_site(x: float, z: float, margin: float) -> bool:
	for id in Frontier.SITES:
		var s: Dictionary = Frontier.SITES[id]
		if s.radius > 0.0 and Vector2(x, z).distance_to(s.pos) < s.radius + margin:
			return true
	return false


static func _ok(x: float, z: float, max_slope: float) -> bool:
	if Realism.town_distance(x, z) < 64.0:
		return false
	if Frontier.ring_t(x, z) > 0.97:
		return false
	if Frontier.road_distance(x, z) < Frontier.ROAD_HALF + 3.0:
		return false
	for id in Frontier.SITES:
		var s: Dictionary = Frontier.SITES[id]
		if s.radius > 0.0 and Vector2(x, z).distance_to(s.pos) < s.radius + 4.0:
			return false
	return Frontier.slope(x, z) <= max_slope


static func _layer(root: Node3D, body: StaticBody3D, rng: RandomNumberGenerator, layer: Array) -> void:
	var parts := _parts(layer[0])
	if parts.is_empty():
		return
	var buckets := {}
	var placed := 0
	var tries := 0
	while placed < int(layer[1]) and tries < int(layer[1]) * 6:
		tries += 1
		var x := rng.randf_range(-Frontier.HALF + 20.0, Frontier.HALF - 20.0)
		var z := rng.randf_range(-Frontier.HALF + 20.0, Frontier.HALF - 20.0)
		if not _ok(x, z, layer[4]):
			continue
		# Plants cluster: thin them out where a slow noise says the ground is barren.
		if layer[6] == 0.0 and sin(x * 0.013) * cos(z * 0.011) + rng.randf() * 0.9 < 0.0:
			continue
		var s := rng.randf_range(layer[2], layer[3])
		var y := Frontier.height(x, z) - 0.08 * s
		var xf := Transform3D(Basis(Vector3.UP, rng.randf() * TAU).scaled(Vector3.ONE * s), Vector3(x, y, z))
		var key := Vector2i(floori((x + Frontier.HALF) / CELL), floori((z + Frontier.HALF) / CELL))
		if not buckets.has(key):
			buckets[key] = []
		buckets[key].append(xf)
		placed += 1
		if layer[6] > 0.0:
			var cs := CollisionShape3D.new()
			var sh := CylinderShape3D.new()
			sh.radius = maxf(0.25, layer[6] * s)
			sh.height = 2.5 * s
			cs.shape = sh
			cs.position = Vector3(x, y + sh.height * 0.5, z)
			body.add_child(cs)
	for key in buckets:
		var centre := Vector3(-Frontier.HALF + (key.x + 0.5) * CELL, 0.0, -Frontier.HALF + (key.y + 0.5) * CELL)
		for part in parts:
			var mm := MultiMesh.new()
			mm.transform_format = MultiMesh.TRANSFORM_3D
			mm.mesh = part.mesh
			var list: Array = buckets[key]
			mm.instance_count = list.size()
			for i in list.size():
				var t: Transform3D = list[i]
				mm.set_instance_transform(i, Transform3D(t.basis, t.origin - centre) * part.xf)
			var mmi := MultiMeshInstance3D.new()
			mmi.name = "%s_%d_%d" % [layer[0], key.x, key.y]
			mmi.multimesh = mm
			mmi.position = centre
			# Scans carry their materials on the mesh; a node-level override wins if set.
			if part.override:
				mmi.material_override = part.override
			if layer[5] > 0.0:
				mmi.visibility_range_end = layer[5]
				mmi.visibility_range_end_margin = 20.0
				mmi.visibility_range_fade_mode = GeometryInstance3D.VISIBILITY_RANGE_FADE_SELF
			if layer[5] > 0.0 and layer[5] < 300.0:
				mmi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			root.add_child(mmi)


## Scanned cliff pieces and big boulders heaped along the foot of the mesa walls.
static func _talus(root: Node3D, body: StaticBody3D, rng: RandomNumberGenerator) -> void:
	var holder := Node3D.new()
	holder.name = "Mesa talus"
	root.add_child(holder)
	for k in 150:
		var a := TAU * float(k) / 150.0 + rng.randf_range(-0.02, 0.02)
		var dir := Vector2(sin(a) * Frontier.RING.x, cos(a) * Frontier.RING.y)
		# Walk outward until the ground gets steep: that's the foot of the cliff.
		var t := 0.7
		while t < 0.98 and Frontier.slope(dir.x * t, dir.y * t) < 0.35:
			t += 0.01
		if t >= 0.98:
			continue
		var x := dir.x * (t - 0.012)
		var z := dir.y * (t - 0.012)
		if Frontier.road_distance(x, z) < 12.0 or _near_site(x, z, 45.0):
			continue
		var id: String = SetDressing.CLIFFS[k % 2] if k % 3 != 0 else "namaqualand_boulder_04"
		var s := rng.randf_range(3.0, 6.5) if k % 3 != 0 else rng.randf_range(4.0, 7.0)
		var n := SetDressing.place(holder, id, Vector3(x, 0.0, z), a + PI + rng.randf_range(-0.6, 0.6), s, false, true)
		if n:
			n.position.y -= 0.6 * s
			var cs := CollisionShape3D.new()
			var sh := CylinderShape3D.new()
			sh.radius = 1.4 * s
			sh.height = 6.0 * s
			cs.shape = sh
			cs.position = n.position + Vector3(0, sh.height * 0.3, 0)
			body.add_child(cs)
