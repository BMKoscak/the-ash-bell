class_name AutoCollide
extends RefCounted
## Gives every solid-looking prop under a level root a collision box, so nothing the
## player can see as solid lets them walk through it. Each mesh gets an oriented box
## from its own bounds (scale baked into the box). Skipped: meshes already inside a
## physics body, things you step over (< 0.35 m tall), thin overhead pieces, the ground,
## foliage and effects, and anything already covered by an existing collision box.

const SKIP_WORDS := ["terrain", "ground", "street", "road", "decal", "grass", "scrub", "weed",
	"bush", "tumble", "dust", "smoke", "fog", "sky", "flame", "glow", "ember", "spark",
	"cloud", "mesa", "butte", "horizon", "water", "puddle", "beam light", "shaft", "cobweb",
	"rope", "chain", "label", "sign text", "particles", "mud", "track", "rail", "sleeper", "vein",
	"othonna", "didelta", "succulent", "leipoldtia", "branch", "shrub", "plant", "mara", "miner", "ashbellrig"]

static func apply(root: Node3D, log_it := false) -> int:
	var covered: Array[AABB] = []
	for b in root.find_children("*", "CollisionObject3D", true, false):
		for cs in (b as Node).find_children("*", "CollisionShape3D", true, false):
			var c := cs as CollisionShape3D
			if c.shape is BoxShape3D:
				var s: Vector3 = (c.shape as BoxShape3D).size
				covered.append(c.global_transform * AABB(-s * 0.5, s))
	var bodies := {}
	var added := 0
	var stack: Array[Node] = [root]
	while not stack.is_empty():
		var cur := stack.pop_back() as Node
		if cur != root and cur.has_meta("no_auto_collide"):
			continue
		if cur is CollisionObject3D and cur != root:
			continue
		if cur is MeshInstance3D:
			var mi := cur as MeshInstance3D
			if mi.mesh != null and mi.visible and not _skip_name(mi, root):
				var local := mi.get_aabb()
				var xf := mi.global_transform
				var sc := xf.basis.get_scale()
				var size := local.size * sc
				var world := xf * local
				if world.size.y >= 0.35 and world.position.y <= _ground_y(world) + 1.9 and size.x <= 40.0 and size.z <= 40.0 and not (size.x < 0.06 and size.z < 0.06) and not _covered(world, covered):
					var cpos := xf * local.get_center()
					var key := Vector2i(floori(cpos.x / 60.0), floori(cpos.z / 60.0))
					var body: StaticBody3D
					if bodies.has(key):
						body = bodies[key]
					else:
						body = StaticBody3D.new()
						body.name = "AutoPropCol_%d_%d" % [key.x, key.y]
						root.add_child(body)
						bodies[key] = body
					var cs := CollisionShape3D.new()
					var basis := xf.basis.orthonormalized()
					if mi.has_meta("true_shape"):
						# A cliff face leans and bellies: a box round it would stand metres out in front of the stone.
						var faces := mi.mesh.get_faces()
						var to_box := Transform3D(basis, cpos).affine_inverse() * xf
						for i in faces.size():
							faces[i] = to_box * faces[i]
						var stone := ConcavePolygonShape3D.new()
						stone.set_faces(faces)
						cs.shape = stone
					else:
						var sh := BoxShape3D.new()
						sh.size = Vector3(maxf(size.x, 0.08), maxf(size.y, 0.08), maxf(size.z, 0.08))
						cs.shape = sh
					body.add_child(cs)
					cs.global_transform = Transform3D(basis, cpos)
					cs.set_meta("stands_for", mi)
					_tie(cs, mi)
					added += 1
					if log_it:
						print("COLLIDE ", mi.get_path(), " ", size)
		for child in cur.get_children():
			stack.push_back(child)
	return added

## A box lasts as long as the thing it stands for: taken, burnt or hidden, the way is clear again.
static func _tie(cs: CollisionShape3D, mi: MeshInstance3D) -> void:
	mi.tree_exiting.connect(func() -> void:
		if not is_instance_valid(cs):
			return
		# Joined with the rest of its prop to save drawing it apart: the box now stands for the whole.
		var whole = mi.get_meta("joined_into") if mi.has_meta("joined_into") else null
		if whole != null and is_instance_valid(whole):
			cs.set_meta("stands_for", whole)
			_tie(cs, whole)
		else:
			cs.queue_free())
	mi.visibility_changed.connect(func() -> void:
		if is_instance_valid(cs):
			cs.set_deferred("disabled", not mi.is_visible_in_tree()))


static var _shapes := {}

## What a bullet or a pair of eyes meets first. The boxes above are for walking into: a line that
## passes through one without touching the thing itself (a doorway, a wheel, the gap over a broken
## wall) carries on as if the box were not there.
static func line_of_fire(space: PhysicsDirectSpaceState3D, q: PhysicsRayQueryParameters3D) -> Dictionary:
	var dir := (q.to - q.from).normalized()
	for step in 24:
		var hit := space.intersect_ray(q)
		if hit.is_empty() or not hit.collider is CollisionObject3D:
			return hit
		var body := hit.collider as CollisionObject3D
		var owner_node := body.shape_owner_get_owner(body.shape_find_owner(hit.shape)) as Node
		if owner_node == null or not owner_node.has_meta("stands_for"):
			return hit
		var mi = owner_node.get_meta("stands_for")
		if not is_instance_valid(mi):
			return hit
		var real := _touch(mi as MeshInstance3D, hit.position - dir * 0.05, q.to)
		if not real.is_empty():
			# Something else may stand inside the box, in front of the part that was touched.
			var inside := PhysicsRayQueryParameters3D.create(hit.position + dir * 0.002, real.position, q.collision_mask, q.exclude)
			var before := space.intersect_ray(inside)
			if not before.is_empty() and before.collider != body:
				return before
			hit.position = real.position
			hit.normal = real.normal
			return hit
		q.from = hit.position + dir * 0.01      # a ray that starts inside a box does not hit it again
		if (q.to - q.from).dot(dir) <= 0.0:
			return {}
	return {}


static func _touch(mi: MeshInstance3D, from: Vector3, to: Vector3) -> Dictionary:
	if not _shapes.has(mi.mesh):
		_shapes[mi.mesh] = mi.mesh.generate_triangle_mesh()
	var tm: TriangleMesh = _shapes[mi.mesh]
	if tm == null:
		return {}
	var inv := mi.global_transform.affine_inverse()
	var h := tm.intersect_segment(inv * from, inv * to)
	if h.is_empty():
		return {}
	var n: Vector3 = (mi.global_basis.inverse().transposed() * (h.normal as Vector3)).normalized()
	return {"position": mi.global_transform * (h.position as Vector3), "normal": n if n.dot(to - from) < 0.0 else -n}


static func _in_body(n: Node, root: Node) -> bool:
	var p := n.get_parent()
	while p and p != root:
		if p is CollisionObject3D:
			return true
		p = p.get_parent()
	return false

static func _skip_name(n: Node, root: Node) -> bool:
	var p: Node = n
	while p and p != root:
		if p.has_meta("no_auto_collide"):
			return true
		var s := String(p.name).to_lower()
		for w in SKIP_WORDS:
			if s.contains(w):
				return true
		p = p.get_parent()
	if n is GeometryInstance3D and (n as GeometryInstance3D).cast_shadow == GeometryInstance3D.SHADOW_CASTING_SETTING_OFF and n is MeshInstance3D:
		var m := (n as MeshInstance3D).material_override
		if m is BaseMaterial3D and (m as BaseMaterial3D).transparency != BaseMaterial3D.TRANSPARENCY_DISABLED:
			return true
	return false

static func _ground_y(a: AABB) -> float:
	var c := a.get_center()
	return Realism.height_at(c.x, c.z)

static func _covered(a: AABB, list: Array[AABB]) -> bool:
	var vol := maxf(a.get_volume(), 0.0001)
	for b in list:
		if b.intersects(a) and b.intersection(a).get_volume() > vol * 0.6:
			return true
	return false
