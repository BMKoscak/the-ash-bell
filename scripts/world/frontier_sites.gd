class_name FrontierSites
extends RefCounted
## Lays out the Act I sites around Red Hollow (Frontier.SITES): San Bartolo mission ruin, the
## stage way station, Dry Creek Ranch, the Harlan homestead, the railroad cut, the Tolland mine
## head and the hanging tree, plus the telegraph line along the stage road. Pieces come from the
## Blender site kit (tools/blender/build_frontier_sites.py), the props and Boot Hill kits, Poly
## Haven scans, and credited CC-BY Sketchfab models (ASSET_CREDITS.md).

const SK := "res://assets/models/sk/sites/"
const ORE_CART := "res://assets/models/red_hollow_ore_cart.glb"

## Size each Sketchfab model is scaled to: [longest side in metres] or {"h": height}.
const MODEL_SIZE := {
	"us_mail_stagecoach": 5.6, "wooden_cabin": {"h": 5.2}, "wooden_log_cabin": {"h": 5.6},
	"old_wooden_shed": {"h": 3.4}, "outhouse": {"h": 2.4}, "covered_wagon": 6.2,
	"old_west_windmill_water_tower": {"h": 8.5}, "old_0_4_0_steam_locomotive": 9.0,
}

static var _scale_cache := {}
static var _root: Node3D


static func build(parent: Node3D) -> Node3D:
	_root = Node3D.new()
	_root.name = "Frontier sites"
	parent.add_child(_root)
	_mission()
	_way_station()
	_ranch()
	_homestead()
	_railroad()
	_mine()
	_hanging_tree()
	_telegraph_line()
	return _root


# ---------------------------------------------------------------- helpers
static func _site(id: String) -> Node3D:
	var n := Node3D.new()
	n.name = Frontier.SITES[id].title
	var p: Vector2 = Frontier.SITES[id].pos
	n.position = Vector3(p.x, 0.0, p.y)
	n.set_meta("site_id", id)
	_root.add_child(n)
	return n


static var _weather_cache := {}

## Sun-weathered adobe: dust climbing the foot of the walls and rain streaks down from the top.
static func weather(n: Node, ground_y: float, dust := 1.6) -> void:
	if int(Settings.data.get("quality", 2)) < 1:
		return
	var key := "%.1f|%.1f" % [ground_y, dust]
	var g: ShaderMaterial
	if _weather_cache.has(key):
		g = _weather_cache[key]
	else:
		g = Realism.grime_overlay().duplicate() as ShaderMaterial
		g.set_shader_parameter("base_y", ground_y)
		g.set_shader_parameter("dust_height", dust)
		g.set_shader_parameter("dust_color", Color(0.58, 0.40, 0.28))
		g.set_shader_parameter("streak_amount", 0.55)
		_weather_cache[key] = g
	for mi in n.find_children("*", "MeshInstance3D", true, false):
		if not String(mi.name).to_lower().contains("bell"):
			(mi as MeshInstance3D).material_overlay = g


## Ground height under a site-local point.
static func _gy(site: Node3D, x: float, z: float) -> float:
	return Frontier.height(site.position.x + x, site.position.z + z)


static func kit(site: Node3D, variant: String, x: float, z: float, yaw := 0.0, path := PropKit.SITES, sink := 0.0) -> Node3D:
	var n := PropKit.make(variant, path)
	n.position = Vector3(x, _gy(site, x, z) - sink, z)
	n.rotation.y = yaw
	site.add_child(n)
	return n


## A Sketchfab model, scaled to MODEL_SIZE, centred on (x, z), its lowest point on the ground.
static func model(site: Node3D, id: String, x: float, z: float, yaw := 0.0, sink := 0.08) -> Node3D:
	var ps: PackedScene = load(SK + id + ".glb")
	var n := ps.instantiate() as Node3D
	n.name = id
	var fit: Array = _fit(id, n)
	var holder := Node3D.new()
	holder.name = id
	holder.position = Vector3(x, _gy(site, x, z) - sink, z)
	holder.rotation.y = yaw
	site.add_child(holder)
	n.scale = Vector3.ONE * float(fit[0])
	n.position = fit[1]
	holder.add_child(n)
	if RETEXTURE.has(id):
		_retexture(n, RETEXTURE[id])
	return holder


## Untextured models get weathered PBR wood, tinted by each surface's original colour.
const RETEXTURE := {"old_west_windmill_water_tower": "planks_brown_10"}

static func _retexture(n: Node, set_name: String) -> void:
	for c in n.find_children("*", "MeshInstance3D", true, false):
		var mi := c as MeshInstance3D
		for i in mi.mesh.get_surface_count():
			var src := mi.get_active_material(i)
			var tint := Color(0.8, 0.74, 0.68)
			if src is BaseMaterial3D:
				tint = (src as BaseMaterial3D).albedo_color.lerp(Color(0.78, 0.72, 0.66), 0.45)
			mi.set_surface_override_material(i, Realism.pbr(set_name, 1.6, tint))


## Part of a multi-model Sketchfab file: keeps only the meshes at `keep` (indices into its
## MeshInstance3D list), scales the kept group to `height` metres tall, grounds and centres it.
static func model_part(site: Node3D, id: String, keep: Array, x: float, z: float, yaw: float, height: float, sink := 0.3) -> Node3D:
	var n := (load(SK + id + ".glb") as PackedScene).instantiate() as Node3D
	var meshes := n.find_children("*", "MeshInstance3D", true, false)
	for i in meshes.size():
		if not keep.has(i):
			meshes[i].free()
	var key := "%s%s@%s" % [id, str(keep), height]
	if not _scale_cache.has(key):
		var box := _aabb(n, Transform3D.IDENTITY)
		var s := height / maxf(box.size.y, 0.001)
		var c := box.get_center() * s
		_scale_cache[key] = [s, Vector3(-c.x, -box.position.y * s, -c.z)]
	var fit: Array = _scale_cache[key]
	var holder := Node3D.new()
	holder.name = id
	holder.position = Vector3(x, _gy(site, x, z) - sink, z)
	holder.rotation.y = yaw
	site.add_child(holder)
	n.scale = Vector3.ONE * float(fit[0])
	n.position = fit[1]
	holder.add_child(n)
	return holder


## A bare oak (one tree) or a pair of oaks, from the CC-BY English oak set.
static func oak(site: Node3D, x: float, z: float, yaw := 0.0, height := 11.0, pair := false) -> Node3D:
	return model_part(site, "english_oak_set", [2, 3, 4] if pair else [0, 1], x, z, yaw, height, height * 0.1)


static func _fit(id: String, n: Node3D) -> Array:
	if _scale_cache.has(id):
		return _scale_cache[id]
	var box := _aabb(n, Transform3D.IDENTITY)
	var want = MODEL_SIZE.get(id, 0.0)
	var s := 1.0
	if want is Dictionary:
		s = float(want.h) / maxf(box.size.y, 0.001)
	elif float(want) > 0.0:
		s = float(want) / maxf(maxf(box.size.x, box.size.z), 0.001)
	var c := box.get_center() * s
	var off := Vector3(-c.x, -box.position.y * s, -c.z)
	_scale_cache[id] = [s, off]
	return _scale_cache[id]


static func _aabb(n: Node, xf: Transform3D) -> AABB:
	var t := xf
	if n is Node3D:
		t = xf * (n as Node3D).transform
	var out := AABB()
	var first := true
	if n is MeshInstance3D and (n as MeshInstance3D).mesh:
		out = t * (n as MeshInstance3D).get_aabb()
		first = false
	for c in n.get_children():
		var a := _aabb(c, t)
		if a.size == Vector3.ZERO:
			continue
		out = a if first else out.merge(a)
		first = false
	return out


static func scan(site: Node3D, id: String, x: float, z: float, yaw := 0.0, s := 1.0, sink := 0.05) -> Node3D:
	var n := SetDressing.place(site, id, Vector3(x, 0, z), yaw, s, false, false)
	if n:
		n.position.y = _gy(site, x, z) - sink * s
	return n


static func lamp(site: Node3D, x: float, z: float, y := 1.6, energy := 1.6, range_m := 9.0) -> OmniLight3D:
	var l := OmniLight3D.new()
	l.light_color = Color(1.0, 0.62, 0.3)
	l.light_energy = energy
	l.omni_range = range_m
	l.shadow_enabled = false
	l.position = Vector3(x, _gy(site, x, z) + y, z)
	site.add_child(l)
	return l


static func fence_run(site: Node3D, a: Vector2, b: Vector2, skip := -1) -> void:
	var d := b - a
	var n := maxi(1, int(round(d.length() / 4.0)))
	var yaw := atan2(-d.y, d.x)
	for k in n:
		if k == skip:
			continue
		var p := a + d * (float(k) / n)
		var f := kit(site, "fence_4m", p.x, p.y, yaw)
		f.scale.x = d.length() / n / 4.0


## Furniture and yard pieces out of the interiors kit, set level with the ground under them.
static func yard(site: Node3D, piece: String, x: float, z: float, yaw := 0.0) -> Node3D:
	return kit(site, piece, x, z, yaw, Interiors.KIT, 0.03)


## Somebody slept here: a fire, a pot over it and a bedroll or two.
static func camp(site: Node3D, x: float, z: float, beds: int, lit := true) -> void:
	scan(site, "stone_fire_pit", x, z, 0.0, 1.0)
	yard(site, "cook_tripod", x, z, 0.4)
	for i in beds:
		var a := 0.7 + i * 1.9
		yard(site, "bedroll", x + cos(a) * 2.3, z + sin(a) * 2.3, -a)
	if lit:
		lamp(site, x, z, 0.5, 1.2, 6.0)


static func grave(site: Node3D, variant: String, x: float, z: float, yaw := 0.0) -> Node3D:
	return kit(site, variant, x, z, yaw, PropKit.BOOT_HILL, 0.02)


## Solid exactly where it looks solid, for things with doorways and arches to walk and shoot through.
static func solid_as_seen(prop: Node3D, body_name: String) -> void:
	prop.set_meta("no_auto_collide", true)
	for mi: MeshInstance3D in prop.find_children("*", "MeshInstance3D", true, false):
		if mi.name.to_lower().contains("bell"):
			continue
		var body := StaticBody3D.new()
		body.name = body_name
		var cs := CollisionShape3D.new()
		var shape := mi.mesh.create_trimesh_shape()
		shape.backface_collision = true
		cs.shape = shape
		body.add_child(cs)
		mi.add_child(body)


# ---------------------------------------------------------------- San Bartolo
static func _mission() -> void:
	var s := _site("san_bartolo")
	# The facade faces Red Hollow (north); the nave runs south up the rise.
	var ruin := kit(s, "mission_ruin", 0.0, -12.0, PI)
	ruin.name = "Mission ruin"
	solid_as_seen(ruin, "Mission stone")
	var bell := ruin.find_child("MissionBell", true, false)
	if bell:
		bell.add_to_group("mission_bell")
	weather(ruin, _gy(s, 0.0, -12.0), 2.4)
	# Walled campo santo to the east, its gate facing the road.
	var cx := 12.0
	var cz := -6.0
	for k in 3:
		weather(kit(s, "mission_wall", cx + k * 4.0, cz - 6.0, 0.0), _gy(s, cx + k * 4.0, cz - 6.0), 1.2)
		if k != 1:
			weather(kit(s, "mission_wall", cx + k * 4.0, cz + 6.0, 0.0), _gy(s, cx + k * 4.0, cz + 6.0), 1.2)
	for k in 3:
		weather(kit(s, "mission_wall", cx - 0.2, cz - 6.0 + k * 4.0 + 4.0, PI * 0.5), _gy(s, cx, cz + k * 4.0 - 2.0), 1.2)
		weather(kit(s, "mission_wall", cx + 12.2, cz - 6.0 + k * 4.0 + 4.0, PI * 0.5), _gy(s, cx + 12.2, cz + k * 4.0 - 2.0), 1.2)
	var rng := RandomNumberGenerator.new()
	rng.seed = 1771
	for i in 4:
		for j in 3:
			if rng.randf() < 0.2:
				continue
			var v: String = ["grave_board", "grave_cairn_a", "grave_cairn_b", "grave_headstone_b", "grave_cross_fallen"][rng.randi() % 5]
			grave(s, v, cx + 2.0 + i * 2.6, cz - 3.5 + j * 3.2, rng.randf_range(-0.15, 0.15))
	scan(s, "dead_tree_trunk_02", -10.0, -4.0, 0.8, 1.6)
	# A pilgrim camped against the wall and did not get up again.
	camp(s, 8.0, 5.0, 1)
	yard(s, "trunk", 5.6, 6.4, 0.9)
	yard(s, "sacks", 9.6, 2.8, 0.4)
	scan(s, "quiver_tree_01", -14.0, 6.0, 2.1, 1.2)
	for k in 6:
		scan(s, ["namaqualand_boulder_04", "rock_07", "namaqualand_rocks_01"][k % 3], rng.randf_range(-22, 26), rng.randf_range(-24, 14), rng.randf() * TAU, rng.randf_range(0.8, 1.8))


# ---------------------------------------------------------------- stage way station
static func _way_station() -> void:
	var s := _site("way_station")
	# The road runs east-west just south of centre; the station sits on its north side.
	var cabin := model(s, "wooden_cabin", -4.0, -12.0, PI)
	cabin.name = "Station house"
	model(s, "outhouse", 9.0, -18.0, PI * 0.9)
	model(s, "old_wooden_shed", -15.0, -14.0, PI * 0.5)
	kit(s, "bounty_board", 4.5, -4.5, PI * 0.08).name = "Bounty board"
	kit(s, "trough", -9.0, -3.5, 0.1)
	kit(s, "corral_gate", -22.0, -2.0, 0.0)
	fence_run(s, Vector2(-30, -2), Vector2(-22, -2))
	fence_run(s, Vector2(-30, -2), Vector2(-30, -18))
	fence_run(s, Vector2(-30, -18), Vector2(-18, -18))
	# The stage went over on the bend: on its side in the ditch, a wheel in the air.
	var coach := model(s, "us_mail_stagecoach", 14.0, 9.0, -0.4, 0.0)
	coach.name = "Overturned stage"
	coach.rotation = Vector3(0, -0.4, deg_to_rad(84))
	coach.position.y += 0.9
	PropKit.place(s, "ammo_crate", Vector3(10.0, _gy(s, 10.0, 6.5), 6.5), 0.7).name = "Strongbox"
	PropKit.place(s, "lamp_post", Vector3(-1.0, _gy(s, -1.0, -5.0), -5.0), PI)
	lamp(s, -0.4, -5.0, 2.6, 2.2, 12.0)
	var junk := [["wooden_crate_01", -6.0, -8.0], ["wooden_bucket_01", -3.0, -7.5], ["wooden_crate_02", 6.0, -9.0]]
	for j in junk:
		scan(s, j[0], j[1], j[2], 0.4, 1.0)
	scan(s, "Rockingchair_01", -1.5, -8.6, PI + 0.3, 1.0)
	# Luggage thrown clear of the stage, and freight nobody came back for.
	for t in [Vector3(11.4, 0.5, 11.6), Vector3(16.8, 2.2, 5.4), Vector3(8.2, -0.6, 9.2)]:
		yard(s, "trunk", t.x, t.z, t.y)
	yard(s, "sacks", 2.2, -8.4, 0.5)
	yard(s, "saddle_rail", -13.0, -5.0, 0.1)
	yard(s, "haystack", -26.5, -12.0, 0.6)
	yard(s, "woodpile", 5.0, -15.0, 0.3)
	yard(s, "poker_table", -7.4, -5.6, 0.4)
	yard(s, "chair", -7.4, -4.5, PI)
	yard(s, "chair", -8.5, -6.0, PI * 0.42)


# ---------------------------------------------------------------- Dry Creek Ranch
static func _ranch() -> void:
	var s := _site("dry_creek_ranch")
	var house := model(s, "wooden_log_cabin", -6.0, -20.0, PI * 0.5)
	house.name = "Ranch house"
	model(s, "old_west_windmill_water_tower", 10.0, -22.0, 0.3)
	model(s, "old_wooden_shed", -20.0, 4.0, 0.2)
	model(s, "covered_wagon", 4.0, 22.0, 2.3)
	# The corral: rails on three sides, the gate hanging open toward the house.
	var a := Vector2(-2, -6)
	var b := Vector2(26, -6)
	var c := Vector2(26, 18)
	var d := Vector2(-2, 18)
	fence_run(s, a, Vector2(8, -6))
	kit(s, "corral_gate", 8.0, -6.0, 0.0)
	fence_run(s, Vector2(11.4, -6), b)
	fence_run(s, b, c)
	fence_run(s, c, d, 3)
	fence_run(s, d, a)
	kit(s, "trough", 12.0, 6.0, 0.4)
	kit(s, "trough", 0.0, -14.0, 1.4)
	scan(s, "dead_tree_trunk_02", 30.0, -14.0, 2.0, 1.3)
	camp(s, -12.0, -8.0, 2, false)
	scan(s, "wooden_axe", -17.0, -14.8, 1.2, 1.0)
	yard(s, "woodpile", -17.0, -16.0, 0.5)
	yard(s, "wash_line", -16.0, -25.0, 0.3)
	yard(s, "haystack", 21.5, 12.5, 0.0)
	yard(s, "haystack", 17.6, 14.4, 2.1)
	yard(s, "saddle_rail", 4.0, -9.0, 0.05)
	yard(s, "sacks", -16.5, 6.8, 1.2)
	PropKit.place(s, "lamp_post", Vector3(-1.5, _gy(s, -1.5, -14.5), -14.5), PI * 0.5)
	lamp(s, -1.0, -14.5, 2.6, 1.8, 11.0)


# ---------------------------------------------------------------- Harlan homestead
static func _homestead() -> void:
	var s := _site("harlan_homestead")
	model(s, "old_wooden_shed", 0.0, -8.0, PI * 0.15).name = "Harlan house"
	model(s, "covered_wagon", 9.0, 4.0, -0.9)
	fence_run(s, Vector2(-14, -16), Vector2(6, -18))
	fence_run(s, Vector2(-14, -16), Vector2(-16, 4), 2)
	camp(s, 4.0, 2.0, 1, false)
	yard(s, "wash_line", -8.0, -4.0, 0.9)
	yard(s, "woodpile", 6.4, -9.0, -0.4)
	yard(s, "trunk", 6.8, 5.8, 0.6)
	yard(s, "chair", -1.0, -3.4, 0.4)
	yard(s, "sacks", 8.4, 0.6, 1.9)
	yard(s, "haystack", -11.0, -12.0, 0.8)
	scan(s, "folding_wooden_stool", 5.4, 2.6, 1.0, 1.0)
	scan(s, "wooden_bucket_02", -2.6, -4.0, 0.0, 1.0)
	# The family plot: two markers under the dead quiver tree.
	scan(s, "dead_quiver_trunk", -10.0, 8.0, 0.4, 1.3)
	grave(s, "grave_headstone_a", -8.5, 10.0, 0.1).name = "Ada Harlan"
	grave(s, "grave_board", -6.5, 10.6, -0.12).name = "Thomas Harlan"
	lamp(s, 4.0, 2.0, 0.5, 1.2, 6.0)


# ---------------------------------------------------------------- railroad cut
static func _railroad() -> void:
	var s := _site("railroad_cut")
	# Track grade running north-west toward the mesa, end-of-track at the camp.
	var dir := Vector2(-0.62, -0.78).normalized()
	var yaw := atan2(dir.x, dir.y) + PI
	for k in 7:
		var p := Vector2(14, 18) + dir * (k * 10.0)
		var t := kit(s, "track_10m", p.x, p.y, yaw)
		t.name = "Track %d" % k
	var loco_p := Vector2(14, 18) + dir * 36.0
	model(s, "old_0_4_0_steam_locomotive", loco_p.x, loco_p.y, yaw + PI * 0.5, -0.25).name = "Work engine"
	var car_p := Vector2(14, 18) + dir * 8.0
	kit(s, "handcar", car_p.x, car_p.y, yaw).position.y += 0.05
	kit(s, "rail_stack", 4.0, 4.0, yaw + 0.1)
	kit(s, "rail_stack", 1.0, 10.0, yaw - 0.05)
	var tent := kit(s, "wall_tent", -10.0, 6.0, 0.6)
	tent.name = "Survey tent"
	weather(tent, _gy(s, -10.0, 6.0), 0.9)
	weather(kit(s, "wall_tent", -14.0, -4.0, 0.9), _gy(s, -14.0, -4.0), 0.9)
	kit(s, "transit", -2.0, -4.0, 0.3).name = "Transit"
	camp(s, -5.0, 13.6, 2)
	yard(s, "bunk", -10.0, 6.0, 0.6)
	yard(s, "desk", -14.0, -4.0, 0.9)
	yard(s, "trunk", -11.9, 8.2, 1.4)
	yard(s, "sacks", 5.2, 13.0, 0.2)
	yard(s, "woodpile", -17.5, 5.0, 1.8)
	scan(s, "WoodenTable_02", -9.0, 11.0, 0.4, 1.0)
	scan(s, "Lantern_01", -9.0, 11.0, 0.0, 1.0).position.y += 0.78
	lamp(s, -9.0, 11.0, 1.1, 1.6, 9.0)
	# Mara's stakes: a line of red flags walking off toward the cliffs.
	var stake_dir := Vector2(-0.35, -0.94).normalized()
	for k in 9:
		var p := Vector2(-4, -10) + stake_dir * (k * 14.0) + Vector2(sin(k * 1.3) * 3.0, 0)
		var st := kit(s, "survey_stake", p.x, p.y, k * 0.7)
		st.name = "Survey stake %d" % k
		st.add_to_group("survey_stake")


# ---------------------------------------------------------------- Tolland mine head
static func _mine() -> void:
	var s := _site("tolland_mine")
	# Local frame: +f points back toward town, the cliff is behind (-f).
	var to_cliff := Vector2(0.575, -0.818)
	var yaw := atan2(-to_cliff.x, -to_cliff.y)
	var at := func(f: float, r: float) -> Vector2:
		var fw := -to_cliff
		var rt := Vector2(-fw.y, fw.x)
		return fw * f + rt * r
	var p: Vector2 = at.call(-9.5, 0.0)
	var portal := kit(s, "mine_portal", p.x, p.y, yaw)
	portal.name = "Tolland adit"
	for k in 2:
		var q: Vector2 = at.call(-9.5, -7.5 if k == 0 else 7.8)
		scan(s, "namaqualand_boulder_04" if k == 0 else "namaqualand_boulder_05", q.x, q.y, yaw + k * 1.7, 1.7, 0.25)
	# The hill itself: solid rock all round the mouth (tools/blender/build_chapel.py, "mine_hill").
	var hill := PropKit.place(s, "mine_hill", portal.position + Vector3(0, -0.1, 0), yaw, Chapel.KIT)
	solid_as_seen(hill, "Mine hill rock")
	p = at.call(-2.0, 13.0)
	kit(s, "headframe", p.x, p.y, yaw + 0.2).name = "Headframe"
	p = at.call(6.0, 20.0)
	model(s, "old_wooden_shed", p.x, p.y, yaw - 0.4).name = "Hoist house"
	for k in 3:
		p = at.call(-10.0 + k * 10.0, 0.2)
		kit(s, "track_10m", p.x, p.y, yaw)
	var cart_ps: PackedScene = load(ORE_CART)
	for k in 2:
		p = at.call(-1.0 + k * 3.2, 0.25)
		var cart := cart_ps.instantiate() as Node3D
		cart.position = Vector3(p.x, _gy(s, p.x, p.y) + 0.2, p.y)
		cart.rotation.y = yaw + PI * 0.5
		s.add_child(cart)
	for c in [Vector2(-4.0, -5.5), Vector2(-3.0, -6.6), Vector2(2.0, 6.0)]:
		p = at.call(c.x, c.y)
		PropKit.place(s, "ammo_crate", Vector3(p.x, _gy(s, p.x, p.y), p.y), yaw + c.x)
	p = at.call(-5.0, -6.0)
	scan(s, "picke_dirty_01", p.x, p.y, 0.7, 1.0)
	# The night shift's things, left where they stood.
	p = at.call(4.0, -9.0)
	camp(s, p.x, p.y, 2)
	for y in [["sacks", 7.5, -6.0], ["woodpile", 9.5, 14.5], ["trunk", 1.2, -11.5], ["saddle_rail", 13.0, -4.5]]:
		p = at.call(y[1], y[2])
		yard(s, y[0], p.x, p.y, yaw + float(y[1]))
	p = at.call(-9.0, 3.6)
	PropKit.place(s, "lamp_post", Vector3(p.x, _gy(s, p.x, p.y), p.y), yaw - PI * 0.5)
	p = at.call(-9.0, 3.0)
	lamp(s, p.x, p.y, 2.6, 2.4, 12.0)


# ---------------------------------------------------------------- the hanging tree
static func _hanging_tree() -> void:
	var s := _site("hanging_tree")
	var tree := oak(s, 0.0, 0.0, 0.6, 12.0)
	tree.name = "Hanging tree"
	var noose := kit(s, "noose", 2.4, 0.8, 0.3)
	noose.position.y = _gy(s, 0.0, 0.0) + 5.1
	kit(s, "hanging_limb", 0.0, 0.0).name = "Hanging limb"
	noose.add_to_group("swaying")
	for k in 5:
		scan(s, ["namaqualand_stones_01", "dry_branches_medium_01", "bark_debris_01"][k % 3], cos(k * 1.3) * 3.0, sin(k * 1.3) * 3.0, k * 0.8, 1.0)
	# More bare oaks along the dry wash below the tree, and a few landmarks across the basin.
	oak(s, -24.0, 18.0, 2.0, 10.0, true)
	var lone := [Vector2(-140, 60), Vector2(120, 260), Vector2(260, -40), Vector2(-300, -260), Vector2(420, 330), Vector2(-470, 260), Vector2(200, -360)]
	for i in lone.size():
		var p: Vector2 = lone[i] - Vector2(s.position.x, s.position.z)
		oak(s, p.x, p.y, i * 1.7, 9.0 + (i % 3) * 1.5, i % 3 == 1)


# ---------------------------------------------------------------- telegraph line
static func _telegraph_line() -> void:
	var line := Node3D.new()
	line.name = "Telegraph line"
	_root.add_child(line)
	var road: Array = Frontier.ROADS[0]
	var dist := 0.0
	var next := 30.0
	for i in road.size() - 1:
		var a: Vector2 = road[i]
		var b: Vector2 = road[i + 1]
		var d := b - a
		var L := d.length()
		var side := Vector2(-d.y, d.x).normalized() * 9.0
		while next < dist + L:
			var p: Vector2 = a + d * ((next - dist) / L) + side
			if Realism.town_distance(p.x, p.y) > 60.0:
				var pole := PropKit.place(line, "telegraph_pole", Vector3(p.x, Frontier.height(p.x, p.y) - 0.1, p.y), atan2(-d.y, d.x) + PI * 0.5)
				pole.rotation.z = sin(next * 0.37) * 0.04
			next += 42.0
		dist += L
