class_name PropKit
extends RefCounted
## Instances pieces of the Blender-built frontier props kit
## (tools/blender/build_frontier_props.py -> assets/models/frontier/frontier_props.glb).

const KIT := preload("res://assets/models/frontier/frontier_props.glb")
static var _packed := {}

## Splits the kit into one PackedScene per prop the first time, so no orphan nodes are kept.
static func _load() -> void:
	var kit := KIT.instantiate()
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

static func make(variant: String) -> Node3D:
	if _packed.is_empty():
		_load()
	var ps: PackedScene = _packed.get(variant)
	if ps == null:
		push_warning("Prop kit has no " + variant)
		return Node3D.new()
	var n := ps.instantiate() as Node3D
	n.name = variant
	return n

static func place(parent: Node, variant: String, pos: Vector3, yaw := 0.0) -> Node3D:
	var n := make(variant)
	n.rotation.y = yaw
	n.position = pos
	parent.add_child(n)
	return n
