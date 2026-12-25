class_name SetDressing
extends RefCounted
## Scatters Poly Haven photoscanned CC0 models (rocks, scrub, dead wood, props)
## around Red Hollow so the town reads as a lived-in place instead of a kit.

const ROOT := "res://assets/models/ph/"
const OPT_ROOT := "res://assets/models/ph_opt/"

const VEG_SMALL := ["wild_rooibos_bush", "didelta_spinosa", "leipoldtia_schultzei", "cheiridopsis_succulent", "othonna_cerarioides"]
const VEG_DEBRIS := ["dead_quiver_branch_01", "dry_branches_medium_01", "bark_debris_01", "tree_stump_01"]
const VEG_TALL := ["searsia_burchellii", "quiver_tree_01", "dead_quiver_trunk", "dead_tree_trunk_02"]
const ROCKS := ["namaqualand_boulder_03", "namaqualand_boulder_04", "namaqualand_boulder_05", "namaqualand_boulder_06", "namaqualand_boulders_01", "namaqualand_rocks_01", "rock_07", "rock_09"]
const PEBBLES := ["namaqualand_stones_01", "namaqualand_rocks_01"]
const CLIFFS := ["namaqualand_cliff_01", "namaqualand_cliff_02"]

static var _scenes := {}


static func scene(id: String) -> PackedScene:
	if _scenes.has(id):
		return _scenes[id]
	var opt := OPT_ROOT + id + ".glb"
	var path := opt if ResourceLoader.exists(opt) else (ROOT + id + "/" + id + ".gltf")
	if id == "wine_barrel_01":
		path = "res://assets/models/polyhaven/wine_barrel_01/wine_barrel_01_2k.gltf"
	var ps: PackedScene = load(path) if ResourceLoader.exists(path) else null
	_scenes[id] = ps
	return ps


## Places one model. Returns null if the asset is missing.
static func place(parent: Node3D, id: String, pos: Vector3, yaw: float = 0.0, scale: float = 1.0, collide: bool = false, ground: bool = true) -> Node3D:
	var ps := scene(id)
	if ps == null:
		return null
	var n := ps.instantiate() as Node3D
	n.name = id
	if ground:
		pos.y += Realism.height_at(pos.x, pos.z)
	n.position = pos
	n.rotation.y = yaw
	n.scale = Vector3.ONE * scale
	parent.add_child(n)
	if collide:
		_add_collision(parent, n)
	return n


static func _add_collision(parent: Node3D, n: Node3D) -> void:
	var box := AABB()
	var first := true
	for c in n.find_children("*", "MeshInstance3D", true, false):
		var mi := c as MeshInstance3D
		var a: AABB = (n.global_transform.affine_inverse() * mi.global_transform) * mi.get_aabb()
		box = a if first else box.merge(a)
		first = false
	if first:
		return
	var body := StaticBody3D.new()
	body.name = n.name + " collision"
	body.transform = n.transform
	var cs := CollisionShape3D.new()
	var shape := BoxShape3D.new()
	shape.size = box.size * Vector3(0.85, 1.0, 0.85)
	cs.shape = shape
	cs.position = box.get_center()
	body.add_child(cs)
	parent.add_child(body)


static func _pick(rng: RandomNumberGenerator, list: Array) -> String:
	return list[rng.randi_range(0, list.size() - 1)]


## Random point in the desert ring between d0 and d1 (town-ellipse distance).
static func _ring_point(rng: RandomNumberGenerator, d0: float, d1: float) -> Vector3:
	for _i in 30:
		var x := rng.randf_range(-d1, d1)
		var z := rng.randf_range(-d1 * 1.9, d1 * 1.9) - 6.0
		var d := Realism.town_distance(x, z)
		if d >= d0 and d <= d1:
			return Vector3(x, 0.0, z)
	return Vector3(d1, 0.0, 0.0)


static func _mm_add(buckets: Dictionary, id: String, xf: Transform3D) -> void:
	if not buckets.has(id):
		buckets[id] = []
	(buckets[id] as Array).append(xf)


static func _mm_flush(parent: Node3D, buckets: Dictionary, rng: RandomNumberGenerator, cast_shadows: bool, vis_range: float) -> void:
	for id in buckets:
		var list: Array = buckets[id]
		if list.is_empty():
			continue
		var ps := scene(id)
		if ps == null:
			continue
		var inst := ps.instantiate() as Node3D
		var parts := []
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
			parts.append({"mesh": mi.mesh, "xf": xf, "ov": mi.material_override})
		inst.free()
		if parts.is_empty():
			continue
		var per := []
		per.resize(parts.size())
		for pi in parts.size():
			per[pi] = []
		for t in list:
			(per[rng.randi() % parts.size()] as Array).append(t)
		# Split into 24 m patches so each culls and picks its level of detail on its own.
		var patches := []
		for pi in parts.size():
			var cells := {}
			for t in per[pi]:
				var c := Vector2i(floori(t.origin.x / 24.0), floori(t.origin.z / 24.0))
				if not cells.has(c):
					cells[c] = []
				(cells[c] as Array).append(t)
			for c in cells:
				patches.append([pi, cells[c]])
		for patch in patches:
			var pi: int = patch[0]
			var pl: Array = patch[1]
			var part: Dictionary = parts[pi]
			var mm := MultiMesh.new()
			mm.transform_format = MultiMesh.TRANSFORM_3D
			mm.mesh = part.mesh
			mm.instance_count = pl.size()
			for i in pl.size():
				mm.set_instance_transform(i, (pl[i] as Transform3D) * part.xf)
			var mmi := MultiMeshInstance3D.new()
			mmi.name = "Town_%s_%d" % [id, pi]
			mmi.multimesh = mm
			if part.ov:
				mmi.material_override = part.ov
			mmi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON if cast_shadows else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			if vis_range > 0.0:
				mmi.visibility_range_end = vis_range
				mmi.visibility_range_end_margin = 16.0
				mmi.visibility_range_fade_mode = GeometryInstance3D.VISIBILITY_RANGE_FADE_DISABLED
			mmi.layers = FrontierScatter.LAYER
			parent.add_child(mmi)


static func dress_town(root: Node3D, seed_value: int = 1891) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_value
	var q := clampi(int(Settings.data.get("quality", 2)), 0, 3)
	var nature := Node3D.new()
	nature.name = "Desert scatter (Poly Haven CC0 scans)"
	nature.set_meta("no_auto_collide", true)
	root.add_child(nature)

	# Far cliffs ring the valley and give the horizon a real silhouette. (The frontier has
	# real mesas instead.)
	var cliff_b := {}
	for k in (0 if Frontier.enabled else 14):
		var a := TAU * float(k) / 14.0 + rng.randf_range(-0.12, 0.12)
		var r := rng.randf_range(150.0, 190.0)
		var p := Vector3(sin(a) * r, 0.0, cos(a) * r * 1.2 - 6.0)
		p.y = Realism.height_at(p.x, p.z) - 3.0
		var s := rng.randf_range(5.0, 8.5)
		_mm_add(cliff_b, _pick(rng, CLIFFS), Transform3D(Basis(Vector3.UP, a + PI + rng.randf_range(-0.3, 0.3)).scaled(Vector3.ONE * s), p))
	_mm_flush(nature, cliff_b, rng, q >= 1, 0.0)

	var col_body := StaticBody3D.new()
	col_body.name = "Town scatter collision"
	nature.add_child(col_body)

	# Boulders: denser and larger out in the hills.
	var rock_b := {}
	var n_rock: int = [32, 48, 60, 70][q]
	for i in n_rock:
		var p := _ring_point(rng, 37.0, 130.0)
		var d := Realism.town_distance(p.x, p.z)
		var s := rng.randf_range(0.8, 1.6) * lerpf(1.0, 3.2, clampf((d - 37.0) / 90.0, 0.0, 1.0))
		p.y = Realism.height_at(p.x, p.z) - 0.12 * s
		_mm_add(rock_b, _pick(rng, ROCKS), Transform3D(Basis(Vector3.UP, rng.randf_range(-PI, PI)).scaled(Vector3.ONE * s), p))
		if d < 60.0:
			var cs := CollisionShape3D.new()
			var sh := CylinderShape3D.new()
			sh.radius = maxf(0.4, 0.6 * s)
			sh.height = 1.6 * s
			cs.shape = sh
			cs.position = p + Vector3(0, sh.height * 0.5, 0)
			col_body.add_child(cs)
	_mm_flush(nature, rock_b, rng, q >= 2, [110.0, 140.0, 170.0, 200.0][q])

	# Scrub and small succulents (no shadows, MultiMeshed).
	var small_b := {}
	for i in [80, 130, 180, 220][q]:
		var p := _ring_point(rng, 33.0, 120.0)
		p.y = Realism.height_at(p.x, p.z)
		var s := rng.randf_range(0.7, 1.5)
		_mm_add(small_b, _pick(rng, VEG_SMALL), Transform3D(Basis(Vector3.UP, rng.randf_range(-PI, PI)).scaled(Vector3.ONE * s), p))
	# Some scrub tucked between and behind buildings, off the street.
	for i in [20, 30, 36, 40][q]:
		var side := -1.0 if i % 2 == 0 else 1.0
		var p := Vector3(side * rng.randf_range(20.0, 34.0), 0.0, rng.randf_range(-50.0, 26.0))
		if absf(p.x) < 31.0 and absf(p.x) > 19.0 and fmod(absf(p.z) + 4.0, 18.0) > 7.0:
			continue
		p.y = Realism.height_at(p.x, p.z)
		var s := rng.randf_range(0.6, 1.1)
		_mm_add(small_b, _pick(rng, VEG_SMALL + PEBBLES), Transform3D(Basis(Vector3.UP, rng.randf_range(-PI, PI)).scaled(Vector3.ONE * s), p))
	_mm_flush(nature, small_b, rng, false, [60.0, 85.0, 115.0, 140.0][q])

	# Trees and dead trunks.
	var tall_b := {}
	for i in [14, 22, 28, 34][q]:
		var p := _ring_point(rng, 38.0, 115.0)
		p.y = Realism.height_at(p.x, p.z)
		var s := rng.randf_range(0.8, 1.3)
		_mm_add(tall_b, _pick(rng, VEG_TALL), Transform3D(Basis(Vector3.UP, rng.randf_range(-PI, PI)).scaled(Vector3.ONE * s), p))
		var cs := CollisionShape3D.new()
		var sh := CylinderShape3D.new()
		sh.radius = 0.45 * s
		sh.height = 3.0 * s
		cs.shape = sh
		cs.position = p + Vector3(0, sh.height * 0.5, 0)
		col_body.add_child(cs)
	_mm_flush(nature, tall_b, rng, q >= 1, [120.0, 160.0, 210.0, 260.0][q])

	# Dead wood and pebbles (no shadows, MultiMeshed).
	var deb_b := {}
	for i in [30, 50, 68, 80][q]:
		var p := _ring_point(rng, 31.0, 90.0)
		p.y = Realism.height_at(p.x, p.z)
		var s := rng.randf_range(0.8, 1.4)
		_mm_add(deb_b, _pick(rng, VEG_DEBRIS + PEBBLES), Transform3D(Basis(Vector3.UP, rng.randf_range(-PI, PI)).scaled(Vector3.ONE * s), p))
	_mm_flush(nature, deb_b, rng, false, [55.0, 75.0, 100.0, 120.0][q])

	_dress_street(root, rng)


static func _dress_street(root: Node3D, rng: RandomNumberGenerator) -> void:
	var props := Node3D.new()
	props.name = "Street props (Poly Haven CC0)"
	root.add_child(props)
	var face := PI * 0.5
	# Porch furniture sits on the boardwalks (x = +-8.1 .. +-10.4, deck top 0.22).
	place(props, "Rockingchair_01", Vector3(-9.6, 0.22, -3.2), face + 0.35, 1.0, true)
	place(props, "folding_wooden_stool", Vector3(-9.6, 0.22, 3.4), face - 0.4, 1.0)
	place(props, "WoodenTable_02", Vector3(-9.4, 0.22, 2.4), 0.2, 1.0, true)
	place(props, "wine_barrel_01", Vector3(-9.3, 0.22, -5.6), rng.randf(), 1.0, true)
	place(props, "wine_barrel_01", Vector3(-9.1, 0.22, -6.6), rng.randf(), 1.0, true)
	# General store (west, z -18.5): crates and barrels stacked by the door.
	place(props, "wooden_crate_01", Vector3(-9.4, 0.22, -14.2), 0.1, 1.0, true)
	place(props, "wooden_crate_02", Vector3(-9.3, 0.22, -15.3), -0.3, 1.0, true)
	place(props, "wine_barrel_01", Vector3(-9.5, 0.22, -22.4), 0.6, 1.0, true)
	place(props, "wooden_bucket_01", Vector3(-9.1, 0.22, -16.2), 0.0, 1.0)
	place(props, "folding_wooden_stool", Vector3(-9.5, 0.22, -20.4), 0.8, 1.0)
	# Sheriff (east, z 0).
	place(props, "painted_wooden_bench", Vector3(9.7, 0.22, 2.4), -face, 1.0, true)
	place(props, "wooden_crate_02", Vector3(9.4, 0.22, -4.6), 0.3, 1.0, true)
	place(props, "wine_barrel_01", Vector3(9.3, 0.22, -5.7), rng.randf(), 1.0, true)
	# Hotel (east, z -18.5).
	place(props, "Rockingchair_01", Vector3(9.5, 0.22, -15.0), -face - 0.3, 1.0, true)
	place(props, "wine_barrel_01", Vector3(9.4, 0.22, -21.6), 0.5, 1.0, true)
	place(props, "wooden_crate_02", Vector3(9.3, 0.22, -24.0), 0.4, 1.0, true)
	# Street edge clutter.
	place(props, "rusted_wheel_rim_01", Vector3(-6.9, 0.0, -9.5), 0.4, 1.0)
	place(props, "wooden_bucket_02", Vector3(6.8, 0, 7.2), 0.0, 1.0)
	place(props, "wooden_crate_01", Vector3(6.6, 0, 9.6), 0.7, 1.0, true)
	# Blacksmith yard (27, -22.5).
	place(props, "wooden_axe", Vector3(22.4, 0.0, -18.6), 0.9, 1.0)
	place(props, "picke_dirty_01", Vector3(22.6, 0.0, -26.4), -0.4, 1.0)
	place(props, "wine_barrel_01", Vector3(22.0, 0, -27.5), rng.randf(), 1.0, true)
	place(props, "rusted_wheel_rim_02", Vector3(22.3, 0.0, -20.5), 1.4, 1.0)
	place(props, "wooden_bucket_01", Vector3(21.8, 0, -24.2), 0.0, 1.0)
	# Livery stable (-27, -17.5): ladder, buckets, crates.
	var ladder := place(props, "wooden_ladder", Vector3(-21.2, 0, -12.6), face, 1.0)
	if ladder:
		ladder.rotation.z = -0.25
	place(props, "wooden_bucket_02", Vector3(-21.0, 0, -14.4), 0.0, 1.0)
	place(props, "wooden_crate_01", Vector3(-21.3, 0, -22.4), 0.2, 1.0, true)
	# A drifter's camp outside town.
	var camp := Vector3(-18.0, 0, 30.0)
	place(props, "stone_fire_pit", camp, 0.0, 1.0, true)
	place(props, "tree_stump_01", camp + Vector3(1.8, 0, 0.6), 0.5, 0.8)
	place(props, "wooden_axe_02", camp + Vector3(1.8, 0.0, 0.6), 0.5, 1.0)
	place(props, "folding_wooden_stool", camp + Vector3(-1.5, 0, 0.9), 0.3, 1.0)
	place(props, "wooden_crate_02", camp + Vector3(-1.2, 0, -1.8), 0.6, 1.0, true)
	place(props, "vintage_oil_lamp", camp + Vector3(-0.4, 0.0, -1.3), 0.0, 1.0)


## Lines the Red Vein gallery with scanned rock so the box walls read as a real cut tunnel.
static func dress_mine(root: Node3D, seed_value: int = 1892) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_value
	var rock := Node3D.new()
	rock.name = "Mine rock dressing (Poly Haven CC0)"
	root.add_child(rock)
	var tint := Color(0.55, 0.46, 0.40)
	# Wall faces: cliff scans pressed into both walls along the gallery.
	for side in [-1.0, 1.0]:
		var z := 26.0
		while z > -54.0:
			var c := place(rock, _pick(rng, CLIFFS), Vector3(side * rng.randf_range(12.4, 13.2), rng.randf_range(-1.5, 0.5), z), (PI * 0.5 if side < 0.0 else -PI * 0.5) + rng.randf_range(-0.35, 0.35), rng.randf_range(0.55, 0.85), false, false)
			if c:
				_darken(c, tint)
				for mi in c.find_children("*", "MeshInstance3D", true, false):
					(mi as GeometryInstance3D).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			z -= rng.randf_range(6.0, 9.0)
	# Roof slabs.
	for i in 12:
		var r := place(rock, _pick(rng, ROCKS), Vector3(rng.randf_range(-9.0, 9.0), rng.randf_range(9.2, 10.0), 24.0 - i * 6.6 + rng.randf_range(-2.0, 2.0)), rng.randf_range(-PI, PI), rng.randf_range(2.2, 3.4), false, false)
		if r:
			r.rotation.x = PI
			_darken(r, tint)
			for mi in r.find_children("*", "MeshInstance3D", true, false):
				(mi as GeometryInstance3D).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	# Rubble along the floor edges.
	for i in 46:
		var side := -1.0 if i % 2 == 0 else 1.0
		var p := Vector3(side * rng.randf_range(6.5, 11.5), -0.08, rng.randf_range(-50.0, 24.0))
		var r := place(rock, _pick(rng, ROCKS + PEBBLES), p, rng.randf_range(-PI, PI), rng.randf_range(0.6, 1.8), absf(p.x) < 9.0, false)
		if r:
			_darken(r, tint)
	# Mining clutter.
	var props := Node3D.new()
	props.name = "Mine props (Poly Haven CC0)"
	root.add_child(props)
	for spot in [Vector3(-7.0, 0, 15.0), Vector3(7.2, 0, -2.0), Vector3(-7.4, 0, -21.0), Vector3(7.0, 0, -38.0)]:
		place(props, "wine_barrel_01", spot, rng.randf(), 1.0, true, false)
		place(props, "wooden_crate_01", spot + Vector3(0, 0, 1.3), rng.randf(), 1.0, true, false)
		place(props, "wooden_bucket_02", spot + Vector3(0.9 * signf(-spot.x), 0, 0.4), 0.0, 1.0, false, false)
	place(props, "picke_dirty_01", Vector3(-5.6, 0.0, 11.0), 0.6, 1.0, false, false)
	place(props, "wooden_axe", Vector3(6.1, 0.0, -8.4), -0.8, 1.0, false, false)
	var ladder := place(props, "wooden_ladder", Vector3(8.6, 0, -14.0), -PI * 0.5, 1.2, false, false)
	if ladder:
		ladder.rotation.z = 0.2
	place(props, "wooden_crate_02", Vector3(-6.8, 0, -44.0), 0.3, 1.0, true, false)
	place(props, "dry_branches_medium_01", Vector3(5.0, 0, 18.0), 0.0, 1.0, false, false)


static func _darken(n: Node3D, tint: Color) -> void:
	for c in n.find_children("*", "MeshInstance3D", true, false):
		var mi := c as MeshInstance3D
		for i in mi.mesh.get_surface_count():
			var m := mi.get_active_material(i) as StandardMaterial3D
			if m == null:
				continue
			var key := "dark|" + str(m.get_instance_id())
			if not _scenes.has(key):
				var d := m.duplicate() as StandardMaterial3D
				d.albedo_color = d.albedo_color * tint
				_scenes[key] = d
			mi.set_surface_override_material(i, _scenes[key])
