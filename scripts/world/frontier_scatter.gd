class_name FrontierScatter
extends RefCounted
## Dresses the whole basin with Poly Haven scans (scrub, succulents, rocks, dead trees,
## quiver trees, talus boulders) as MultiMeshes bucketed into 80 m cells, so each cell
## culls and picks its level of detail on its own, and small plants stop drawing far away.
## Each placement picks ONE random mesh variant from the pack (instead of stacking all 3-9)
## and scales counts/ranges/shadows by the graphics quality setting.

const CELL := 80.0
## Render layer of all scattered plants and stones. The sun shadows them; lamps skip them
## (see lamp_shadows), because eleven lamps redrawing the scrub cost half of every frame.
const LAYER := 1 << 12
const OPT_ROOT := "res://assets/models/ph_opt/"
const COUNT_SCALE := [0.35, 0.58, 0.85, 1.0]
const CAP_RANGE := [340.0, 460.0, 620.0, 750.0]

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
	root.set_meta("no_auto_collide", true)
	parent.add_child(root)
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_value
	var bodies := {}
	var q := clampi(int(Settings.data.get("quality", 2)), 0, 3)
	for layer in LAYERS:
		_layer(root, bodies, rng, layer, q)
	_talus(root, bodies, rng, q)
	return root


## Lamps, fires and beams only throw shadows of buildings, props and people.
static func lamp_shadows(root: Node) -> void:
	for l in root.find_children("*", "Light3D", true, false):
		if not l is DirectionalLight3D:
			var lamp := l as Light3D
			lamp.shadow_caster_mask = 0xFFFFF & ~LAYER
			# A small lamp far down the street is a glow, not a light: fade it, and its shadow sooner.
			var reach: float = lamp.omni_range if lamp is OmniLight3D else lamp.spot_range
			if reach <= 16.0 and not lamp.distance_fade_enabled:
				lamp.distance_fade_enabled = true
				lamp.distance_fade_begin = 26.0 + reach
				lamp.distance_fade_length = 10.0
				lamp.distance_fade_shadow = 14.0 + reach * 0.5


static func _cell_body(root: Node3D, bodies: Dictionary, key: Vector2i) -> StaticBody3D:
	if bodies.has(key):
		return bodies[key]
	var b := StaticBody3D.new()
	b.name = "ScatterCol_%d_%d" % [key.x, key.y]
	root.add_child(b)
	bodies[key] = b
	return b


## Prefers the decimated GLB in assets/models/ph_opt/ when available.
static func scan_scene(id: String) -> PackedScene:
	var opt := OPT_ROOT + id + ".glb"
	if ResourceLoader.exists(opt):
		return load(opt) as PackedScene
	return SetDressing.scene(id)


## Every mesh in a scan, with its transform relative to the scan's root.
static func _parts(id: String) -> Array:
	var ps := scan_scene(id)
	if ps == null:
		return []
	var inst := ps.instantiate() as Node3D
	var out := []
	for c in inst.find_children("*", "MeshInstance3D", true, false):
		var mi := c as MeshInstance3D
		if mi.mesh == null:
			continue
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


static func _layer(root: Node3D, bodies: Dictionary, rng: RandomNumberGenerator, layer: Array, q: int) -> void:
	var parts := _parts(layer[0])
	if parts.is_empty():
		return
	var target := maxi(1, int(round(float(layer[1]) * float(COUNT_SCALE[q]))))
	# Buckets map Vector2i(cell_x, cell_z) -> Array of per-part Transform3D arrays.
	var buckets := {}
	var placed := 0
	var tries := 0
	var n_parts := parts.size()
	# What is seen from far away sits in bigger cells: four times fewer things to list.
	var cell := CELL * (2.0 if layer[5] <= 0.0 or layer[5] >= 450.0 else 1.0)
	while placed < target and tries < target * 6:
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
		var home := Vector2i(floori((x + Frontier.HALF) / cell), floori((z + Frontier.HALF) / cell))
		var pi := rng.randi() % n_parts
		if not buckets.has(home):
			var arr := []
			arr.resize(n_parts)
			for i in n_parts:
				arr[i] = []
			buckets[home] = arr
		(buckets[home][pi] as Array).append(xf)
		placed += 1
		if layer[6] > 0.0:
			var cs := CollisionShape3D.new()
			var sh := CylinderShape3D.new()
			sh.radius = maxf(0.25, layer[6] * s)
			sh.height = 2.5 * s
			cs.shape = sh
			cs.position = Vector3(x, y + sh.height * 0.5, z)
			_cell_body(root, bodies, key).add_child(cs)
	var base_range: float = layer[5]
	var vis_range: float = CAP_RANGE[q] if base_range <= 0.0 else minf(base_range * lerpf(0.6, 1.0, float(q) / 3.0), CAP_RANGE[q])
	var cast_sh: int
	if q == 0:
		cast_sh = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	elif q == 1:
		cast_sh = GeometryInstance3D.SHADOW_CASTING_SETTING_ON if (base_range <= 0.0 or base_range >= 450.0) and layer[6] > 0.0 else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	else:
		cast_sh = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF if (base_range > 0.0 and base_range < 300.0) else GeometryInstance3D.SHADOW_CASTING_SETTING_ON
	var fade_mode := GeometryInstance3D.VISIBILITY_RANGE_FADE_DISABLED if q <= 1 else GeometryInstance3D.VISIBILITY_RANGE_FADE_SELF
	for key in buckets:
		var centre := Vector3(-Frontier.HALF + (key.x + 0.5) * cell, 0.0, -Frontier.HALF + (key.y + 0.5) * cell)
		var per_part: Array = buckets[key]
		for pi in n_parts:
			var list: Array = per_part[pi]
			if list.is_empty():
				continue
			var part: Dictionary = parts[pi]
			var mm := MultiMesh.new()
			mm.transform_format = MultiMesh.TRANSFORM_3D
			mm.mesh = part.mesh
			mm.instance_count = list.size()
			for i in list.size():
				var t: Transform3D = list[i]
				mm.set_instance_transform(i, Transform3D(t.basis, t.origin - centre) * part.xf)
			var mmi := MultiMeshInstance3D.new()
			mmi.name = "%s_p%d_%d_%d" % [layer[0], pi, key.x, key.y]
			mmi.multimesh = mm
			mmi.position = centre
			if part.override:
				mmi.material_override = part.override
			mmi.visibility_range_end = vis_range
			mmi.visibility_range_end_margin = 20.0
			mmi.visibility_range_fade_mode = fade_mode
			mmi.cast_shadow = cast_sh
			mmi.layers = LAYER
			root.add_child(mmi)


## Scanned cliff pieces and big boulders heaped along the foot of the mesa walls (MultiMeshed).
static func _talus(root: Node3D, bodies: Dictionary, rng: RandomNumberGenerator, q: int) -> void:
	var holder := Node3D.new()
	holder.name = "Mesa talus"
	holder.set_meta("no_auto_collide", true)
	root.add_child(holder)
	var by_id := {}
	var step_count: int = [75, 100, 130, 150][q]
	for k in step_count:
		var a := TAU * float(k) / float(step_count) + rng.randf_range(-0.02, 0.02)
		var dir := Vector2(sin(a) * Frontier.RING.x, cos(a) * Frontier.RING.y)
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
		var y := Frontier.height(x, z) - 0.6 * s
		var yaw := a + PI + rng.randf_range(-0.6, 0.6)
		var xf := Transform3D(Basis(Vector3.UP, yaw).scaled(Vector3.ONE * s), Vector3(x, y, z))
		var group := "%s|%d|%d" % [id, floori(x / 240.0), floori(z / 240.0)]
		if not by_id.has(group):
			by_id[group] = []
		(by_id[group] as Array).append(xf)
		var key := Vector2i(floori((x + Frontier.HALF) / CELL), floori((z + Frontier.HALF) / CELL))
		var cs := CollisionShape3D.new()
		var sh := CylinderShape3D.new()
		sh.radius = 1.4 * s
		sh.height = 6.0 * s
		cs.shape = sh
		cs.position = Vector3(x, y + sh.height * 0.3, z)
		_cell_body(root, bodies, key).add_child(cs)
	var part_cache := {}
	for group in by_id:
		var id: String = String(group).get_slice("|", 0)
		if not part_cache.has(id):
			part_cache[id] = _parts(id)
		var parts: Array = part_cache[id]
		var list: Array = by_id[group]
		if parts.is_empty() or list.is_empty():
			continue
		for pi in parts.size():
			var part: Dictionary = parts[pi]
			var mm := MultiMesh.new()
			mm.transform_format = MultiMesh.TRANSFORM_3D
			mm.mesh = part.mesh
			mm.instance_count = list.size()
			for i in list.size():
				mm.set_instance_transform(i, (list[i] as Transform3D) * part.xf)
			var mmi := MultiMeshInstance3D.new()
			mmi.name = "Talus_%s_%d" % [id, pi]
			mmi.multimesh = mm
			if part.override:
				mmi.material_override = part.override
			mmi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF if q == 0 else GeometryInstance3D.SHADOW_CASTING_SETTING_ON
			mmi.layers = LAYER
			holder.add_child(mmi)
