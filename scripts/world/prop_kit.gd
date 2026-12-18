class_name PropKit
extends RefCounted
## Instances pieces of the Blender-built frontier props kit
## (tools/blender/build_frontier_props.py -> assets/models/frontier/frontier_props.glb).

const KIT := "res://assets/models/frontier/frontier_props.glb"
const SITES := "res://assets/models/frontier/frontier_sites.glb"
const BOOT_HILL := "res://assets/models/boot_hill/boot_hill_kit.glb"
static var _kits := {}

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
	return n

static func place(parent: Node, variant: String, pos: Vector3, yaw := 0.0, kit_path := KIT) -> Node3D:
	var n := make(variant, kit_path)
	n.rotation.y = yaw
	n.position = pos
	parent.add_child(n)
	return n
