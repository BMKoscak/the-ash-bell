class_name Nav
extends RefCounted
## Walkable floor of the town, mine and cavern, baked from the level's own colliders once it is
## built, and of every place on the frontier with walls to get round. Enemies ask it for a way past
## barricades, wagons and buildings; between those places they walk straight over open ground.

const AREA := AABB(Vector3(-34.0, -1.5, -52.0), Vector3(68.0, 5.0, 96.0))
## A level somewhere else (the train) sets its own box and a slimmer walker for its doors.
static var area := AREA
static var radius := 0.5

static var ready := false
static var _region: RID
static var _sites: Array[AABB] = []        # frontier places whose floor has been baked
static var _site_regions: Array[RID] = []


static func bake(root: Node3D) -> void:
	ready = false
	var map := root.get_world_3d().navigation_map
	var nm := NavigationMesh.new()
	nm.geometry_parsed_geometry_type = NavigationMesh.PARSED_GEOMETRY_STATIC_COLLIDERS
	nm.geometry_collision_mask = 1
	nm.cell_size = 0.25 if radius >= 0.5 else 0.1
	nm.cell_height = 0.2
	nm.agent_radius = radius
	nm.agent_height = 1.8
	nm.agent_max_climb = 0.4
	nm.agent_max_slope = 45.0
	nm.filter_baking_aabb = area
	NavigationServer3D.map_set_cell_size(map, nm.cell_size)
	NavigationServer3D.map_set_cell_height(map, 0.2)
	var src := NavigationMeshSourceGeometryData3D.new()
	NavigationServer3D.parse_source_geometry_data(nm, src, root)
	if _region.is_valid():
		NavigationServer3D.free_rid(_region)
	var region := NavigationServer3D.region_create()
	_region = region
	NavigationServer3D.region_set_map(region, map)
	NavigationServer3D.bake_from_source_geometry_data_async(nm, src, func() -> void:
		if region != _region:
			return
		NavigationServer3D.region_set_navigation_mesh(region, nm)
		ready = nm.get_polygon_count() > 0
		print("Nav: %d polygons" % nm.get_polygon_count()))
	_bake_sites(map, src)


## The same colliders, read once above, baked again round each frontier place.
static func _bake_sites(map: RID, src: NavigationMeshSourceGeometryData3D) -> void:
	_drop_sites()
	if not Frontier.enabled:
		return
	for id in Frontier.SITES:
		var s: Dictionary = Frontier.SITES[id]
		var r := float(s.radius)
		if r <= 0.0:
			continue
		var y := Frontier.height(s.pos.x, s.pos.y)
		var box := AABB(Vector3(s.pos.x - r, y - 6.0, s.pos.y - r), Vector3(r * 2.0, 14.0, r * 2.0))
		var nm := NavigationMesh.new()
		nm.cell_size = 0.25
		nm.cell_height = 0.2
		nm.agent_radius = 0.5
		nm.agent_height = 1.8
		nm.agent_max_climb = 0.4
		nm.agent_max_slope = 45.0
		nm.filter_baking_aabb = box
		var region := NavigationServer3D.region_create()
		_site_regions.append(region)
		NavigationServer3D.region_set_map(region, map)
		NavigationServer3D.bake_from_source_geometry_data_async(nm, src, func() -> void:
			if not region in _site_regions or nm.get_polygon_count() == 0:
				return
			NavigationServer3D.region_set_navigation_mesh(region, nm)
			_sites.append(box)
			print("Nav %s: %d polygons" % [id, nm.get_polygon_count()]))


static func _drop_sites() -> void:
	for r in _site_regions:
		NavigationServer3D.free_rid(r)
	_site_regions.clear()
	_sites.clear()


static func clear() -> void:
	ready = false
	area = AREA
	radius = 0.5
	_drop_sites()
	if _region.is_valid():
		NavigationServer3D.free_rid(_region)
		_region = RID()


static func covers(p: Vector3) -> bool:
	return _floor_of(p) >= 0


## Which baked floor a point is on: 0 the town or whatever this level is, 1 and up the frontier places.
static func _floor_of(p: Vector3) -> int:
	if ready and area.has_point(Vector3(p.x, 0.0, p.z)):
		return 0
	for i in _sites.size():
		var b := _sites[i]
		if p.x > b.position.x and p.x < b.end.x and p.z > b.position.z and p.z < b.end.z:
			return i + 1
	return -1


## The nearest walkable spot to a spawn point, so nobody starts inside a cart or a wall.
static func snap(world: World3D, p: Vector3) -> Vector3:
	if not covers(p):
		return p
	var c := NavigationServer3D.map_get_closest_point(world.navigation_map, p)
	return Vector3(c.x, p.y, c.z) if Vector2(c.x - p.x, c.z - p.z).length() < 5.0 else p


## Like snap, but on ground joined to where `toward` stands: a spot inside a walled-off yard or a
## shut building is moved to the nearest place he could really walk from.
static func reach(world: World3D, p: Vector3, toward: Vector3) -> Vector3:
	var at := snap(world, p)
	var way := path(world, toward, at)
	if way.is_empty():
		return at
	var end := way[-1]
	return at if Vector2(end.x - at.x, end.z - at.z).length() < 0.8 else Vector3(end.x, p.y, end.z)


static func path(world: World3D, from: Vector3, to: Vector3) -> PackedVector3Array:
	var on := _floor_of(from)
	if on < 0 or on != _floor_of(to):
		return PackedVector3Array()
	return NavigationServer3D.map_get_path(world.navigation_map, from, to, true)
