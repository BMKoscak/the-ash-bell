class_name SetDressing
extends RefCounted
## Scatters Poly Haven photoscanned CC0 models (rocks, scrub, dead wood, props)
## around Red Hollow so the town reads as a lived-in place instead of a kit.

const ROOT := "res://assets/models/ph/"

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
	var path := ROOT + id + "/" + id + ".gltf"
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


static func dress_town(root: Node3D, seed_value: int = 1891) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_value
	var nature := Node3D.new()
	nature.name = "Desert scatter (Poly Haven CC0 scans)"
	root.add_child(nature)

	# Far cliffs ring the valley and give the horizon a real silhouette. (The frontier has
	# real mesas instead.)
	for k in (0 if Frontier.enabled else 14):
		var a := TAU * float(k) / 14.0 + rng.randf_range(-0.12, 0.12)
		var r := rng.randf_range(150.0, 190.0)
		var p := Vector3(sin(a) * r, 0.0, cos(a) * r * 1.2 - 6.0)
		var c := place(nature, _pick(rng, CLIFFS), p, a + PI + rng.randf_range(-0.3, 0.3), rng.randf_range(5.0, 8.5))
		if c:
			c.position.y -= 3.0

	# Boulders: denser and larger out in the hills.
	for i in 70:
		var p := _ring_point(rng, 37.0, 130.0)
		var d := Realism.town_distance(p.x, p.z)
		var s := rng.randf_range(0.8, 1.6) * lerpf(1.0, 3.2, clampf((d - 37.0) / 90.0, 0.0, 1.0))
		var b := place(nature, _pick(rng, ROCKS), p, rng.randf_range(-PI, PI), s, d < 60.0)
		if b:
			b.position.y -= 0.12 * s

	# Scrub and small succulents.
	for i in 220:
		var p := _ring_point(rng, 33.0, 120.0)
		place(nature, _pick(rng, VEG_SMALL), p, rng.randf_range(-PI, PI), rng.randf_range(0.7, 1.5))
	# Trees and dead trunks.
	for i in 34:
		var p := _ring_point(rng, 38.0, 115.0)
		place(nature, _pick(rng, VEG_TALL), p, rng.randf_range(-PI, PI), rng.randf_range(0.8, 1.3), true)
	# Dead wood and pebbles.
	for i in 80:
		var p := _ring_point(rng, 31.0, 90.0)
		place(nature, _pick(rng, VEG_DEBRIS + PEBBLES), p, rng.randf_range(-PI, PI), rng.randf_range(0.8, 1.4))
	# Some scrub tucked between and behind buildings, off the street.
	for i in 40:
		var side := -1.0 if i % 2 == 0 else 1.0
		var p := Vector3(side * rng.randf_range(20.0, 34.0), 0.0, rng.randf_range(-50.0, 26.0))
		if absf(p.x) < 31.0 and absf(p.x) > 19.0 and fmod(absf(p.z) + 4.0, 18.0) > 7.0:
			continue
		place(nature, _pick(rng, VEG_SMALL + PEBBLES), p, rng.randf_range(-PI, PI), rng.randf_range(0.6, 1.1))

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
			z -= rng.randf_range(6.0, 9.0)
	# Roof slabs.
	for i in 12:
		var r := place(rock, _pick(rng, ROCKS), Vector3(rng.randf_range(-9.0, 9.0), rng.randf_range(9.2, 10.0), 24.0 - i * 6.6 + rng.randf_range(-2.0, 2.0)), rng.randf_range(-PI, PI), rng.randf_range(2.2, 3.4), false, false)
		if r:
			r.rotation.x = PI
			_darken(r, tint)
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
