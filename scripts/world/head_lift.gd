class_name HeadLift
extends SkeletonModifier3D
## Tilts the neck and head back by `angle_deg` on top of whatever animation is playing,
## split between the two bones so the bend looks natural. Pitch is about the character's own
## left-right axis, so it works on any rig orientation.

@export var angle_deg := 24.0
var face_node: Node3D  # the character root; its +Z is the way the face looks
var neck := -1
var head := -1
var weight := 1.0


func _process_modification_with_delta(_delta: float) -> void:
	var sk := get_skeleton()
	if sk == null or head < 0 or face_node == null or weight <= 0.0:
		return
	var to_sk := sk.global_basis.inverse()
	var face := (to_sk * face_node.global_basis.z).normalized()
	var up := (to_sk * Vector3.UP).normalized()
	var right := up.cross(face).normalized()
	var a := deg_to_rad(angle_deg) * weight
	for pair in [[neck, 0.4], [head, 0.6]]:
		var b: int = pair[0]
		if b < 0:
			continue
		var pose := sk.get_bone_global_pose(b)
		pose.basis = Basis(right, -a * float(pair[1])) * pose.basis
		sk.set_bone_global_pose(b, pose)
