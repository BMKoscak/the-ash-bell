class_name ViewArmIK
extends SkeletonModifier3D
## Analytic two-bone IK for the first-person arms. Each chain puts its hand bone exactly on a
## target node (position and rotation) and bends the elbow toward a pole node, so the hands stay
## locked to the revolver however the gun is animated. Finger tweaks are added as local rotations
## on top of the held pose.

class Chain:
	var upper := -1
	var lower := -1
	var hand := -1
	var target: Node3D
	var pole: Node3D
	var weight := 1.0
	var miss := 0.0        # how far the hand ended from what it was sent to
	var slid := 0.0        # how far the shoulder went, in the skeleton's units
	var slide := false      # his shoulder goes after a hold the arm alone is short of

var chains: Array[Chain] = []
## bone index -> Quaternion added to that bone's local rotation (trigger squeeze, thumb on hammer)
var finger_offsets: Dictionary = {}
var _finger_base: Dictionary = {}
## bone index -> absolute local rotation, blended in by `finger_pose_w` (left hand pinch / push shapes)
var finger_pose: Dictionary = {}
var finger_pose_w := 0.0
## Index finger reach: CCD on [knuckle, middle, tip] bones so the fingertip lands on `reach_target`
## (the trigger blade) every frame, after the arm and hand have been placed.
var reach_bones: PackedInt32Array = []
var reach_target: Node3D
var reach_weight := 1.0
var reach_error := 0.0


func add_chain(upper: String, lower: String, hand: String, target: Node3D, pole: Node3D) -> Chain:
	var sk := get_skeleton()
	var c := Chain.new()
	c.upper = sk.find_bone(upper)
	c.lower = sk.find_bone(lower)
	c.hand = sk.find_bone(hand)
	c.target = target
	c.pole = pole
	chains.append(c)
	return c


func _process_modification_with_delta(_delta: float) -> void:
	var sk := get_skeleton()
	if sk == null:
		return
	var inv := sk.global_transform.affine_inverse()
	for c in chains:
		if c.weight <= 0.001 or c.target == null or c.upper < 0 or c.lower < 0 or c.hand < 0:
			continue
		_solve(sk, inv, c)
	if finger_pose_w > 0.001:
		for b in finger_pose:
			if not _finger_base.has(b):
				_finger_base[b] = sk.get_bone_pose_rotation(b)
			var base_q: Quaternion = _finger_base[b]
			sk.set_bone_pose_rotation(b, base_q.slerp(finger_pose[b], clampf(finger_pose_w, 0.0, 1.0)))
	for b in finger_offsets:
		if b < 0:
			continue
		if not _finger_base.has(b):
			_finger_base[b] = sk.get_bone_pose_rotation(b)
		var q: Quaternion = finger_offsets[b]
		sk.set_bone_pose_rotation(b, (_finger_base[b] as Quaternion) * q)
	if reach_target and reach_bones.size() == 3 and reach_weight > 0.001:
		_reach(sk, sk.global_transform.affine_inverse() * reach_target.global_position)


func _tip(sk: Skeleton3D) -> Vector3:
	var g2 := sk.get_bone_global_pose(reach_bones[1]).origin
	var g3 := sk.get_bone_global_pose(reach_bones[2]).origin
	return g3 + (g3 - g2) * 0.8


func _reach(sk: Skeleton3D, target: Vector3) -> void:
	var w := clampf(reach_weight, 0.0, 1.0)
	for _it in 3:
		if _tip(sk).distance_squared_to(target) < 0.000004:
			break
		for k in [2, 1, 0]:
			var b: int = reach_bones[k]
			var g := sk.get_bone_global_pose(b)
			var v1 := _tip(sk) - g.origin
			var v2 := target - g.origin
			var q := _arc(v1.normalized(), v2.normalized())
			if q.get_angle() > 0.5:
				q = Quaternion(q.get_axis(), 0.5)
			q = Quaternion.IDENTITY.slerp(q, w)
			sk.set_bone_global_pose(b, Transform3D(Basis(q) * g.basis, g.origin))
	reach_error = _tip(sk).distance_to(target) * sk.global_transform.basis.get_scale().x


func _solve(sk: Skeleton3D, inv: Transform3D, c: Chain) -> void:
	var t: Transform3D = inv * c.target.global_transform
	var gu := sk.get_bone_global_pose(c.upper)
	var gl := sk.get_bone_global_pose(c.lower)
	var gh := sk.get_bone_global_pose(c.hand)
	var pu := gu.origin
	var a := pu.distance_to(gl.origin)
	var b := gl.origin.distance_to(gh.origin)
	var to_t := t.origin - pu
	c.slid = 0.0
	if c.slide and to_t.length() > (a + b) * 0.97:
		c.slid = minf(to_t.length() - (a + b) * 0.97, (a + b) * 0.9)
		pu += to_t.normalized() * c.slid
		gu.origin = pu
		gl.origin = pu + (gl.origin - sk.get_bone_global_pose(c.upper).origin)
		gh.origin = pu + (gh.origin - sk.get_bone_global_pose(c.upper).origin)
		to_t = t.origin - pu
	var d := clampf(to_t.length(), absf(a - b) + 0.0001, (a + b) * 0.9995)
	var dir := to_t.normalized()
	var cos_a := clampf((a * a + d * d - b * b) / (2.0 * a * d), -1.0, 1.0)
	var sin_a := sqrt(maxf(0.0, 1.0 - cos_a * cos_a))
	var pv := (inv * c.pole.global_position) - pu if c.pole else (gl.origin - pu)
	var bend := pv - dir * pv.dot(dir)
	if bend.length_squared() < 1e-10:
		bend = Vector3.DOWN - dir * Vector3.DOWN.dot(dir)
	bend = bend.normalized()
	var elbow := pu + dir * (a * cos_a) + bend * (a * sin_a)
	var hand_p := pu + dir * d
	c.miss = hand_p.distance_to(t.origin) * sk.global_basis.get_scale().x

	var from_u := (gl.origin - pu).normalized()
	var to_u := (elbow - pu).normalized()
	var gu2 := Transform3D(Basis(_arc(from_u, to_u)) * gu.basis, pu)
	var gl2 := gu2 * (gu.affine_inverse() * gl)
	var gh_p := (gl2 * (gl.affine_inverse() * gh)).origin
	var from_l := (gh_p - gl2.origin).normalized()
	var to_l := (hand_p - gl2.origin).normalized()
	gl2.basis = Basis(_arc(from_l, to_l)) * gl2.basis
	var gh2 := Transform3D(t.basis.orthonormalized().scaled(gh.basis.get_scale()), hand_p)

	var w := clampf(c.weight, 0.0, 1.0)
	if w < 0.999:
		gu2 = gu.interpolate_with(gu2, w)
		gl2 = gl.interpolate_with(gl2, w)
		gh2 = gh.interpolate_with(gh2, w)
	sk.set_bone_global_pose(c.upper, gu2)
	sk.set_bone_global_pose(c.lower, gl2)
	sk.set_bone_global_pose(c.hand, gh2)


static func _arc(from: Vector3, to: Vector3) -> Quaternion:
	if from.is_zero_approx() or to.is_zero_approx():
		return Quaternion.IDENTITY
	if from.dot(to) > 0.999999:
		return Quaternion.IDENTITY
	if from.dot(to) < -0.999999:
		var axis := from.cross(Vector3.UP)
		if axis.length_squared() < 1e-6:
			axis = from.cross(Vector3.RIGHT)
		return Quaternion(axis.normalized(), PI)
	return Quaternion(from, to)
