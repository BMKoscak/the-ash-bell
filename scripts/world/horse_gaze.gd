class_name HorseGaze
extends SkeletonModifier3D
## Lets a horse turn his head to somebody: the turn is shared down the neck, eased in and out, and laid
## over whatever he is already doing.

const JOINTS := {"BN_Neck_01": 0.22, "BN_Neck_02": 0.26, "BN_Neck_03": 0.26, "BN_Head_00": 0.26}
const MOST := 1.75           # rad, all of the neck together

var _body: Node3D
var _bones: Array = []        # [bone, share]
var _at := Vector3.ZERO
var _left := 0.0
var _w := 0.0
var _turn := 0.0
var _nod := 0.0


func setup(body: Node3D) -> void:
	_body = body
	var sk := get_skeleton()
	for i in sk.get_bone_count():
		for j in JOINTS:
			if sk.get_bone_name(i).begins_with(j) and not "_end" in sk.get_bone_name(i) and not "01_07_" in sk.get_bone_name(i).trim_prefix("BN_Neck_01_07_07"):
				_bones.append([i, JOINTS[j]])
				break


## Pulled up hard he throws his head back into his rider's face: with a man on him it stays down in front.
func _keep_low(delta: float) -> void:
	if _bones.size() < 3:
		return
	var sk := get_skeleton()
	var to_body := _body.global_transform.affine_inverse() * sk.global_transform
	var poll := to_body * sk.get_bone_global_pose(_bones[-1][0]).origin
	var neck := to_body * sk.get_bone_global_pose(_bones[0][0]).origin
	var now := atan2(poll.y - neck.y, -(poll.z - neck.z))
	var over := maxf(0.0, now - 0.72) if _body.get("rider") != null else 0.0
	_duck = lerpf(_duck, over, minf(1.0, delta * 14.0)) if over < _duck else over
	if _duck < 0.01:
		return
	var side := (sk.global_transform.affine_inverse().basis * _body.global_basis.x).normalized()
	for i in 3:
		var p := sk.get_bone_global_pose(_bones[i][0])
		p.basis = Basis(Quaternion(side, -_duck * [0.55, 0.30, 0.15][i])) * p.basis
		sk.set_bone_global_pose(_bones[i][0], p)

var _duck := 0.0
var _most := MOST


func look(at: Vector3, seconds: float, most := MOST) -> void:
	_at = at
	_most = most
	_left = seconds


func _process_modification_with_delta(delta: float) -> void:
	_left -= delta
	_w = move_toward(_w, 1.0 if _left > 0.0 else 0.0, delta * (1.5 if _left > 0.0 else 0.8))
	_keep_low(delta)
	if _w <= 0.0 or _bones.is_empty():
		return
	var sk := get_skeleton()
	var inv := sk.global_transform.affine_inverse()
	var head := sk.global_transform * sk.get_bone_global_pose(_bones[-1][0]).origin
	var to := _body.global_basis.inverse() * (_at - (_body.global_transform * Vector3(0, 1.6, -0.6)))
	var has := _body.global_basis.inverse() * (head - (_body.global_transform * Vector3(0, 1.6, -0.6)))
	var want := clampf(wrapf(atan2(-to.x, -to.z) - atan2(-has.x, -has.z), -PI, PI), -_most, _most)
	_turn = lerp_angle(_turn, want, minf(1.0, delta * 4.0))
	_nod += delta
	var up := (inv.basis * Vector3.UP).normalized()
	var side := (inv.basis * _body.global_basis.x).normalized()
	var ease_w := smoothstep(0.0, 1.0, _w)
	for b in _bones:
		var p := sk.get_bone_global_pose(b[0])
		var q := Quaternion(up, _turn * ease_w * float(b[1])) * Quaternion(side, sin(_nod * 5.0) * 0.025 * ease_w)
		p.basis = Basis(q) * p.basis
		sk.set_bone_global_pose(b[0], p)
