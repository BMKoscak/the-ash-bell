class_name RiderPose
extends SkeletonModifier3D
## A man in the saddle. Whatever clip he is playing, his hips stay on the horse's back, his feet in
## the stirrups and his hands on the reins, and all of it moves with the walk.

const SEAT := Vector3(0.0, 1.93, 0.14)
const FOOT := Vector3(0.345, 1.10, 0.36)
const HAND := Vector3(0.075, 2.00, 0.55)
const BIT := Vector3(0.085, -0.02, 0.02)       # beside the horse's mouth, from BN_Head_01

var root: Node3D
var horse: Skeleton3D
var _spine := -1
var _mouth := -1
var _spine_rest := Vector3.ZERO
var _b := {}
var _reins: ImmediateMesh


func setup(at: Node3D, horse_skeleton: Skeleton3D) -> void:
	root = at
	horse = horse_skeleton
	for i in horse.get_bone_count():
		var n := horse.get_bone_name(i)
		if n.begins_with("BN_Spine_01"):
			_spine = i
		elif n.begins_with("BN_Head_01"):
			_mouth = i
	_spine_rest = Vector3(0.01, 1.61, -0.01)
	var sk := get_skeleton()
	for i in sk.get_bone_count():
		var n := sk.get_bone_name(i).get_slice(":", sk.get_bone_name(i).get_slice_count(":") - 1).replace("mixamorig_", "")
		_b[n.rstrip("0123456789").trim_suffix("_")] = i
	_reins = ImmediateMesh.new()
	var mi := MeshInstance3D.new()
	mi.name = "Reins"
	mi.mesh = _reins
	mi.custom_aabb = AABB(Vector3(-1, 0, -1), Vector3(2, 3, 4))
	var m := StandardMaterial3D.new()
	m.albedo_color = Color(0.10, 0.06, 0.04)
	m.roughness = 0.7
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	mi.material_override = m
	mi.set_meta("no_auto_collide", true)
	root.add_child(mi)


func _bone_in_root(i: int) -> Vector3:
	return root.global_transform.affine_inverse() * (horse.global_transform * horse.get_bone_global_pose(i).origin)


func _process_modification_with_delta(_delta: float) -> void:
	var sk := get_skeleton()
	if sk == null or root == null or horse == null or _spine < 0:
		return
	var into := sk.global_transform.affine_inverse() * root.global_transform      # rider's space to bones' space
	var sway := _bone_in_root(_spine) - _spine_rest
	var hips: int = _b["Hips"]
	var hp := sk.get_bone_global_pose(hips)
	hp.origin = into * (SEAT + sway)
	sk.set_bone_global_pose(hips, hp)
	var fwd := (into.basis * Vector3(0, 0, 1)).normalized()
	var up := (into.basis * Vector3.UP).normalized()
	for s in [1.0, -1.0]:
		var side := "Left" if s > 0.0 else "Right"
		var out := (into.basis * Vector3(s, 0, 0)).normalized()
		_reach(sk, _b[side + "UpLeg"], _b[side + "Leg"], _b[side + "Foot"], into * (Vector3(FOOT.x * s, FOOT.y, FOOT.z) + sway * 0.8), fwd * 1.0 + out * 0.55)
		_aim(sk, _b[side + "Foot"], _b[side + "ToeBase"], fwd - up * 0.35 + out * 0.12)
		_reach(sk, _b[side + "Arm"], _b[side + "ForeArm"], _b[side + "Hand"], into * (Vector3(HAND.x * s, HAND.y, HAND.z) + sway * 0.6), -up - fwd * 0.5 + out * 0.45)
	_draw_reins(sway)


## Two bones and where the end of them has to be; `bend` is the way the joint between them points.
func _reach(sk: Skeleton3D, a: int, b: int, c: int, target: Vector3, bend: Vector3) -> void:
	var pa := sk.get_bone_global_pose(a).origin
	var pb := sk.get_bone_global_pose(b).origin
	var pc := sk.get_bone_global_pose(c).origin
	var l1 := pa.distance_to(pb)
	var l2 := pb.distance_to(pc)
	var to := target - pa
	var d := clampf(to.length(), absf(l1 - l2) * 1.01, (l1 + l2) * 0.995)
	var dir := to.normalized()
	var along := (l1 * l1 - l2 * l2 + d * d) / (2.0 * d)
	var side := (bend - dir * bend.dot(dir)).normalized()
	var knee := pa + dir * along + side * sqrt(maxf(l1 * l1 - along * along, 0.0))
	_turn(sk, a, pb - pa, knee - pa)
	_turn(sk, b, sk.get_bone_global_pose(c).origin - knee, pa + dir * d - knee)


func _aim(sk: Skeleton3D, bone: int, tip: int, dir: Vector3) -> void:
	_turn(sk, bone, sk.get_bone_global_pose(tip).origin - sk.get_bone_global_pose(bone).origin, dir)


func _turn(sk: Skeleton3D, bone: int, from: Vector3, to: Vector3) -> void:
	var p := sk.get_bone_global_pose(bone)
	p.basis = Basis(Quaternion(from.normalized(), to.normalized())) * p.basis
	sk.set_bone_global_pose(bone, p)


func _draw_reins(sway: Vector3) -> void:
	_reins.clear_surfaces()
	if _mouth < 0:
		return
	var mouth := _bone_in_root(_mouth)
	_reins.surface_begin(Mesh.PRIMITIVE_TRIANGLES)
	for s in [1.0, -1.0]:
		var a := Vector3(HAND.x * s, HAND.y + 0.01, HAND.z + 0.07) + sway * 0.6
		var b := mouth + Vector3(BIT.x * s, BIT.y, BIT.z)
		var last := a
		for i in range(1, 13):
			var t := i / 12.0
			var p := a.lerp(b, t) + Vector3(0.11 * s * sin(PI * t), -0.10 * sin(PI * t), 0)
			var w := Vector3(0, 0.009, 0)
			for v in [last - w, last + w, p + w, last - w, p + w, p - w]:
				_reins.surface_set_normal(Vector3(s, 0.2, 0).normalized())
				_reins.surface_add_vertex(v)
			last = p
	_reins.surface_end()
