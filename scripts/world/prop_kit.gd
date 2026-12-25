class_name PropKit
extends RefCounted
## Instances pieces of the Blender-built frontier props kit
## (tools/blender/build_frontier_props.py -> assets/models/frontier/frontier_props.glb).

const KIT := "res://assets/models/frontier/frontier_props.glb"
const SITES := "res://assets/models/frontier/frontier_sites.glb"
const BOOT_HILL := "res://assets/models/boot_hill/boot_hill_kit.glb"
const CINDER := "res://assets/models/cinder/cinder_props.glb"
const SIEGE := "res://assets/models/cinder/siege_props.glb"
## Tonics, cartridge boxes and the guns the dead carry (tools/blender/build_combat_props.py).
const COMBAT := "res://assets/models/frontier/combat_props.glb"
## Number Nine, its cars and its railway (tools/blender/build_train.py).
const TRAIN := "res://assets/models/train/number_nine.glb"
## Tolland Bell Works (tools/blender/build_foundry.py).
const SALT := "res://assets/models/salt/salt.glb"
const FOUNDRY := "res://assets/models/foundry/foundry.glb"
const GOTHIC := "res://assets/models/sk/sites/southern_gothic_western_prop_kit.glb"
static var _kits := {}
static var _gothic_cache := {}

## Splits a kit into one PackedScene per prop the first time, so no orphan nodes are kept.
static func _load(path: String) -> Dictionary:
	var _packed := {}
	var kit := (load(path) as PackedScene).instantiate()
	for child in kit.get_children():
		var n := child as Node3D
		kit.remove_child(n)
		n.transform = Transform3D.IDENTITY
		for d in n.find_children("*", "", true, false):
			d.owner = n
		var ps := PackedScene.new()
		ps.pack(n)
		_packed[String(n.name)] = ps
		n.free()
	kit.free()
	return _packed

static func make(variant: String, kit_path := KIT) -> Node3D:
	if not _kits.has(kit_path):
		_kits[kit_path] = _load(kit_path)
	var ps: PackedScene = _kits[kit_path].get(variant)
	if ps == null:
		push_warning("Prop kit has no " + variant)
		return Node3D.new()
	var n := ps.instantiate() as Node3D
	n.name = variant
	n.set_meta("kit", kit_path + variant)
	return n

static func place(parent: Node, variant: String, pos: Vector3, yaw := 0.0, kit_path := KIT) -> Node3D:
	var n := make(variant, kit_path)
	n.rotation.y = yaw
	n.position = pos
	parent.add_child(n)
	return n


## A Poly Haven scan from assets/models/ph/<id>/<id>.gltf.
static func scan(parent: Node, id: String, pos: Vector3, yaw := 0.0, scale := 1.0) -> Node3D:
	var path := "res://assets/models/ph/%s/%s.gltf" % [id, id]
	var n: Node3D
	if ResourceLoader.exists(path):
		n = (load(path) as PackedScene).instantiate() as Node3D
	else:
		push_warning("Missing scan " + id)
		n = Node3D.new()
	n.name = id
	n.rotation.y = yaw
	n.scale = Vector3.ONE * scale
	n.position = pos
	parent.add_child(n)
	return n


## Extracts and caches an individual named mesh (e.g. "SM_Cart_Broken") from
## southern_gothic_western_prop_kit.glb, grounded so its bottom sits on y = 0.
static func gothic(parent: Node, node_name: String, pos: Vector3, yaw := 0.0, scale := 1.0) -> Node3D:
	if not _gothic_cache.has(node_name):
		if not ResourceLoader.exists(GOTHIC):
			push_warning("Missing gothic prop kit: " + GOTHIC)
			return Node3D.new()
		var src := (load(GOTHIC) as PackedScene).instantiate() as Node3D
		var target := src.find_child(node_name, true, false) as Node3D
		if target == null:
			push_warning("Gothic prop kit has no " + node_name)
			src.free()
			return Node3D.new()
		var holder := Node3D.new()
		holder.name = node_name
		var mi := target as MeshInstance3D
		if mi == null:
			mi = target.find_children("*", "MeshInstance3D", true, false)[0] as MeshInstance3D if not target.find_children("*", "MeshInstance3D", true, false).is_empty() else null
		if mi and mi.mesh:
			var b := Basis.IDENTITY
			var cur: Node3D = mi
			while cur != null and cur != src:
				b = cur.transform.basis * b
				cur = cur.get_parent() as Node3D
			var dup := MeshInstance3D.new()
			dup.name = node_name + "_mesh"
			dup.mesh = mi.mesh
			dup.transform.basis = b
			var aabb := mi.mesh.get_aabb()
			var p0 := aabb.position
			var p1 := aabb.end
			var corners: Array[Vector3] = [
				Vector3(p0.x, p0.y, p0.z), Vector3(p1.x, p0.y, p0.z),
				Vector3(p0.x, p1.y, p0.z), Vector3(p1.x, p1.y, p0.z),
				Vector3(p0.x, p0.y, p1.z), Vector3(p1.x, p0.y, p1.z),
				Vector3(p0.x, p1.y, p1.z), Vector3(p1.x, p1.y, p1.z),
			]
			var scaled := AABB(b * corners[0], Vector3.ZERO)
			for c in corners:
				scaled = scaled.expand(b * c)
			dup.position = Vector3(-scaled.get_center().x, -scaled.position.y, -scaled.get_center().z)
			holder.add_child(dup)
			dup.owner = holder
		src.free()
		var ps := PackedScene.new()
		ps.pack(holder)
		holder.free()
		_gothic_cache[node_name] = ps
	var n := (_gothic_cache[node_name] as PackedScene).instantiate() as Node3D
	n.name = node_name
	n.position = pos
	n.rotation.y = yaw
	n.scale = Vector3.ONE * scale
	parent.add_child(n)
	return n


## Height of the top of everything drawn under `n`, in n's parent space (n must be in the tree).
static func top_of(n: Node3D) -> float:
	var top := -INF
	for mi in n.find_children("*", "MeshInstance3D", true, false):
		var m := mi as MeshInstance3D
		var box := m.global_transform * m.get_aabb()
		top = maxf(top, box.end.y)
	return (top - n.global_position.y) if top > -INF else 0.0
