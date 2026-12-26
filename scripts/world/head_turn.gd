class_name HeadTurn
extends SkeletonModifier3D
## Turns neck and head toward a point, as far as a neck goes, on top of whatever is playing.

var face_node: Node3D  # the character root; its +Z is the way the face looks
var neck := -1
var head := -1
var want := Vector3.INF
var _yaw := 0.0
var _pitch := 0.0
var _nod := 0.0


func nod() -> void:
	_nod = 1.0


func _process_modification_with_delta(delta: float) -> void:
	var sk := get_skeleton()
	if sk == null or head < 0 or face_node == null:
		return
	var y := 0.0
	var p := 0.0
	if want.is_finite():
		var from := (sk.global_transform * sk.get_bone_global_pose(head)).origin + Vector3(0, 0.08, 0)
		var d := want - from
		var ahead := face_node.global_basis.z
		y = angle_difference(atan2(ahead.x, ahead.z), atan2(d.x, d.z))
		if absf(y) > 1.9:
			y = 0.0          # behind him: he looks where he was looking
		else:
			y = clampf(y, -1.05, 1.05)
			p = clampf(atan2(d.y, Vector2(d.x, d.z).length()), -0.4, 0.35)
	var k := 1.0 - exp(-delta * 4.0)
	_yaw = lerpf(_yaw, y, k)
	_nod = maxf(0.0, _nod - delta * 1.1)
	_pitch = lerpf(_pitch, p, k)
	var dip := sin(_nod * PI) * 0.34
	if absf(_yaw) + absf(_pitch) + dip < 0.004:
		return
	var to_sk := sk.global_basis.inverse()
	var up := (to_sk * Vector3.UP).normalized()
	var face := (to_sk * face_node.global_basis.z).normalized()
	for pair in [[neck, 0.4], [head, 0.6]]:
		var b: int = pair[0]
		if b < 0:
			continue
		var turned := Basis(up, _yaw * float(pair[1]))
		var pose := sk.get_bone_global_pose(b)
		pose.basis = turned * Basis(up.cross(face).normalized(), (dip - _pitch) * float(pair[1])) * pose.basis
		sk.set_bone_global_pose(b, pose)
