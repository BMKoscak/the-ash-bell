class_name RopeGrip
extends SkeletonModifier3D
## A man holding a bell rope. Whatever clip he plays, his hands stay closed round it.

var rope: Node3D                 # hangs down its own -Y
var heights := [1.50, 1.24]      # right hand, left hand (a height of 0 leaves that hand alone)
var pull := 0.0                  # metres the hands ride up and down with the bell
var _b := {}
var _t := 0.0


static func on(man: Node3D, the_rope: Node3D, right := 1.50, left := 1.24) -> RopeGrip:
	var g := RopeGrip.new()
	g.rope = the_rope
	g.heights = [right, left]
	var sk := ActorRig.skeleton_of(man)
	for i in sk.get_bone_count():
		var n := sk.get_bone_name(i).trim_prefix("mixamorig:").trim_prefix("mixamorig_")
		g._b[n.get_slice("_", 0)] = i
	sk.add_child(g)
	return g


func _process_modification_with_delta(delta: float) -> void:
	var sk := get_skeleton()
	if sk == null or not is_instance_valid(rope):
		return
	_t += delta
	var into := sk.global_transform.affine_inverse()
	var down := -rope.global_basis.y.normalized()
	var root := sk.get_parent_node_3d()
	while root and not root.has_meta("grip_root") and root.get_parent_node_3d():
		root = root.get_parent_node_3d()
	var fwd := root.global_basis.z.normalized() if root else Vector3.BACK
	var out := Vector3.UP.cross(fwd).normalized()            # his left
	for k in 2:
		if heights[k] <= 0.0:
			continue
		var side: String = ["Right", "Left"][k]
		var s := -1.0 if k == 0 else 1.0
		var y: float = heights[k] + pull * sin(_t * 1.5)
		var at := rope.global_position + down * ((rope.global_position.y - root.global_position.y - y) / maxf(-down.y, 0.2))
		var way := at - sk.global_transform * sk.get_bone_global_pose(_b[side + "Arm"]).origin
		way = (Vector3(way.x, 0, way.z).normalized() + Vector3.UP * 0.1).normalized()       # the line of the arm
		var face := Vector3.UP.cross(way).normalized() * -s                                # and the palm, thumb up
		var wrist := at - way * 0.075 - face * 0.05
		_reach(sk, _b[side + "Arm"], _b[side + "ForeArm"], _b[side + "Hand"], into * wrist, (into.basis * (out * s * 0.8 - Vector3.UP - fwd * 0.2)).normalized())
		# The hand: fingers forward past the rope, palm turned to it, then closed.
		var hand: int = _b[side + "Hand"]
		var i1: int = _b[side + "HandIndex1"]
		var f := (into.basis * way).normalized()
		var palm := (into.basis * face).normalized()
		palm = (palm - f * palm.dot(f)).normalized()
		_turn(sk, hand, sk.get_bone_global_pose(i1).origin - sk.get_bone_global_pose(hand).origin, f)
		var rest_up := sk.get_bone_global_rest(sk.find_bone(sk.get_bone_name(_b["Head"]))).origin - sk.get_bone_global_rest(_b["Hips"]).origin
		var now := sk.get_bone_global_pose(hand).basis.orthonormalized() * (sk.get_bone_global_rest(hand).basis.orthonormalized().inverse() * -rest_up.normalized())
		now = (now - f * now.dot(f)).normalized()
		var p := sk.get_bone_global_pose(hand)
		p.basis = Basis(f, now.signed_angle_to(palm, f)) * p.basis
		sk.set_bone_global_pose(hand, p)
		var axis := f.cross(palm).normalized()
		for j in [["HandIndex1", 0.95], ["HandIndex2", 0.95], ["HandIndex3", 0.6]]:
			var b: int = _b[side + j[0]]
			var q := sk.get_bone_global_pose(b)
			q.basis = Basis(axis, j[1]) * q.basis
			sk.set_bone_global_pose(b, q)


func _reach(sk: Skeleton3D, a: int, b: int, c: int, target: Vector3, bend: Vector3) -> void:
	var pa := sk.get_bone_global_pose(a).origin
	var pb := sk.get_bone_global_pose(b).origin
	var l1 := pa.distance_to(pb)
	var l2 := pb.distance_to(sk.get_bone_global_pose(c).origin)
	var to := target - pa
	var d := clampf(to.length(), absf(l1 - l2) * 1.01, (l1 + l2) * 0.995)
	var dir := to.normalized()
	var along := (l1 * l1 - l2 * l2 + d * d) / (2.0 * d)
	var side := (bend - dir * bend.dot(dir)).normalized()
	var elbow := pa + dir * along + side * sqrt(maxf(l1 * l1 - along * along, 0.0))
	_turn(sk, a, pb - pa, elbow - pa)
	_turn(sk, b, sk.get_bone_global_pose(c).origin - elbow, pa + dir * d - elbow)


func _turn(sk: Skeleton3D, bone: int, from: Vector3, to: Vector3) -> void:
	var p := sk.get_bone_global_pose(bone)
	p.basis = Basis(Quaternion(from.normalized(), to.normalized())) * p.basis
	sk.set_bone_global_pose(bone, p)
