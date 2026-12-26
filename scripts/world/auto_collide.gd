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
					var sh := BoxShape3D.new()
					sh.size = Vector3(maxf(size.x, 0.08), maxf(size.y, 0.08), maxf(size.z, 0.08))
					cs.shape = sh
					var basis := xf.basis.orthonormalized()
					body.add_child(cs)
					cs.global_transform = Transform3D(basis, cpos)
					_tie(cs, mi)
					added += 1
					if log_it:
						print("COLLIDE ", mi.get_path(), " ", sh.size)
		for child in cur.get_children():
			stack.push_back(child)
	return added

## A box lasts as long as the thing it stands for: taken, burnt or hidden, the way is clear again.
static func _tie(cs: CollisionShape3D, mi: MeshInstance3D) -> void:
	mi.tree_exiting.connect(func() -> void:
		if is_instance_valid(cs):
			cs.queue_free())
	mi.visibility_changed.connect(func() -> void:
		if is_instance_valid(cs):
			cs.set_deferred("disabled", not mi.is_visible_in_tree()))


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
