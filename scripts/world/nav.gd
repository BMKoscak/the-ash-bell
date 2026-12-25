class_name Nav
extends RefCounted
## Walkable floor of the town, mine and cavern, baked from the level's own colliders once it is
## built. Enemies ask it for a way round barricades, wagons and buildings; anywhere outside the
## baked area (the open frontier) they walk straight, which is fine on open ground.

const AREA := AABB(Vector3(-34.0, -1.5, -52.0), Vector3(68.0, 5.0, 96.0))
## A level somewhere else (the train) sets its own box and a slimmer walker for its doors.
static var area := AREA
static var radius := 0.5

static var ready := false
static var _region: RID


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


static func clear() -> void:
	ready = false
	area = AREA
	radius = 0.5
	if _region.is_valid():
		NavigationServer3D.free_rid(_region)
		_region = RID()


static func covers(p: Vector3) -> bool:
	return ready and area.has_point(Vector3(p.x, 0.0, p.z))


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
	if not covers(from) or not covers(to):
		return PackedVector3Array()
	return NavigationServer3D.map_get_path(world.navigation_map, from, to, true)
