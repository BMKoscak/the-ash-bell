class_name BodyRig
extends SkeletonModifier3D
## The weight and bones of one of the dead. While he stands it finds which part of him a bullet met
## and throws that part back. When his legs go it hands him to the physics: thirteen bodies jointed as
## a man is, started from the very pose he was in, with the last of his strength still in the joints.

const PARTS := {
	# bone it follows, bone it runs to, half-thickness, kind, weight, what it hangs from
	"pelvis": ["CC_Base_Hip", "", 0.11, "box", 14.0, ""],
	"chest": ["CC_Base_Spine01", "CC_Base_NeckTwist01", 0.12, "box", 22.0, "pelvis"],
	"head": ["CC_Base_Head", "", 0.105, "ball", 5.0, "chest"],
	"arm_l": ["CC_Base_L_Upperarm", "CC_Base_L_Forearm", 0.048, "rod", 2.6, "chest"],
	"hand_l": ["CC_Base_L_Forearm", "CC_Base_L_Hand", 0.042, "rod", 1.9, "arm_l"],
	"arm_r": ["CC_Base_R_Upperarm", "CC_Base_R_Forearm", 0.048, "rod", 2.6, "chest"],
	"hand_r": ["CC_Base_R_Forearm", "CC_Base_R_Hand", 0.042, "rod", 1.9, "arm_r"],
	"leg_l": ["CC_Base_L_Thigh", "CC_Base_L_Calf", 0.075, "rod", 8.5, "pelvis"],
	"shin_l": ["CC_Base_L_Calf", "CC_Base_L_Foot", 0.056, "rod", 4.0, "leg_l"],
	"foot_l": ["CC_Base_L_Foot", "CC_Base_L_ToeBase", 0.045, "shoe", 1.3, "shin_l"],
	"leg_r": ["CC_Base_R_Thigh", "CC_Base_R_Calf", 0.075, "rod", 8.5, "pelvis"],
	"shin_r": ["CC_Base_R_Calf", "CC_Base_R_Foot", 0.056, "rod", 4.0, "leg_r"],
	"foot_r": ["CC_Base_R_Foot", "CC_Base_R_ToeBase", 0.045, "shoe", 1.3, "shin_r"],
}
## What a bullet can meet: the part, how fat it is with its clothes on, and what the hit is called.
const FLESH := [["head", 0.13, "head"], ["chest", 0.185, "chest"], ["pelvis", 0.18, "gut"], ["arm_l", 0.075, "arm_l"], ["hand_l", 0.065, "arm_l"],
	["arm_r", 0.075, "arm_r"], ["hand_r", 0.065, "arm_r"], ["leg_l", 0.105, "leg_l"], ["shin_l", 0.080, "leg_l"], ["foot_l", 0.07, "leg_l"],
	["leg_r", 0.105, "leg_r"], ["shin_r", 0.080, "leg_r"], ["foot_r", 0.07, "leg_r"]]
const SPINE := ["CC_Base_Waist", "CC_Base_Spine01", "CC_Base_Spine02"]
const BEND := [-0.02, 2.35]          # how far an elbow or a knee goes

signal settled                       ## he has stopped moving

var skin: AshSkin
var model: Node3D
var stiff := 1.0                     # how far a blow moves him; bosses give less
var bones := {}                      # canonical name -> index
var tall := 1.0                      # his height over that of the bind pose
var limp := false                    # the physics has him
var gone := {}                       # parts broken off: "hand_l", "shin_r" ...
var lift := 0.0                      # 1..0, blending back from where he fell to what is being played
var ground := -INF                   # crawling: no hand, elbow, knee or foot goes under this
var fell := false                    # he has gone right out of the world

var _twist := {"spine": Vector3.ZERO, "head": Vector3.ZERO, "arm_l": Vector3.ZERO, "arm_r": Vector3.ZERO}
var _twist_v := {"spine": Vector3.ZERO, "head": Vector3.ZERO, "arm_l": Vector3.ZERO, "arm_r": Vector3.ZERO}
var _knees := 0.0
var _knees_v := 0.0
var _frames := {}                    # part -> its body's frame in the bind pose
var _long := {}                      # part -> length
var _bodies := {}                    # part -> {rid, was, now, start, mid, back, bone}
var _joints: Array[RID] = []
var _want := {}                      # part -> basis against its parent in the pose being played
var _space: RID
var _t := 0.0
var _still := 0.0
var _will := 0.0                     # seconds of strength left in him
var _will_full := 1.0
var _hold := 0.0                     # how much of his weight his legs still carry
var _lying: Array[Transform3D] = []  # every bone in the world, once he has come to rest
var _locals: Array[Transform3D] = []
var _exempt: Array[RID] = []
var _seen := {}                      # bone -> its pose with everything laid on top, as last drawn
var _k := 1.0
var _resting := false
static var _shapes := {}


func setup(of: Node3D, sk: Skeleton3D, its_skin: AshSkin) -> void:
	name = "Body rig"
	model = of
	skin = its_skin
	for i in sk.get_bone_count():
		var c := ActorRig.canon(sk.get_bone_name(i))
		if not bones.has(c):
			bones[c] = i
	sk.add_child(self)
	set_physics_process(false)
	var hip: int = bones.get("CC_Base_Hip", -1)
	if hip < 0 or not skin.bind.has(hip):
		return
	_k = sk.get_bone_global_rest(hip).basis.get_scale().x / maxf((skin.bind[hip] as Transform3D).basis.get_scale().x, 0.00001)
	tall = sk.global_basis.get_scale().x * _k
	for p in PARTS:
		_measure(p)


func ok() -> bool:
	return _frames.size() == PARTS.size()


## Each part's frame in the bind pose: Y down its length, Z the way he faces.
func _measure(p: String) -> void:
	var a := _joint_of(PARTS[p][0])
	if not a.is_finite():
		return
	var b := _joint_of(PARTS[p][1]) if PARTS[p][1] != "" else Vector3.INF
	match p:
		"pelvis": b = a + Vector3(0, 0.12, 0)
		"head": b = a + Vector3(0, 0.17, 0.01)
		"chest":
			if not b.is_finite():
				b = a + Vector3(0, 0.36, 0)
		"foot_l", "foot_r":
			if not b.is_finite():
				b = a + Vector3(0, -0.06, 0.13)
			b = Vector3(b.x, a.y - 0.05, b.z) + (b - a) * Vector3(1, 0, 1) * 0.35
			a.y = b.y
			a -= (b - a) * 0.35
	if not b.is_finite():
		return
	var y := (b - a).normalized()
	var z := (Vector3.BACK - y * y.z).normalized() if absf(y.z) < 0.9 else (Vector3.UP - y * y.y).normalized()
	_frames[p] = Transform3D(Basis(y.cross(z).normalized(), y, z), a)
	_long[p] = a.distance_to(b)


func _joint_of(bone: String) -> Vector3:
	var i: int = bones.get(bone, -1)
	return (skin.bind[i] as Transform3D).origin if i >= 0 and skin.bind.has(i) else Vector3.INF


func _bone(p: String) -> int:
	return bones[PARTS[p][0]]


## Where a part is now: a frame at its joint, Y down its length, in world metres.
func place(p: String) -> Transform3D:
	if limp and _bodies.has(p):
		return (_bodies[p].now as Transform3D) * (_bodies[p].back as Transform3D)
	var i := _bone(p)
	var sk := get_skeleton()
	var t: Transform3D = sk.global_transform * _pose(i) * (skin.bind[i] as Transform3D).affine_inverse() * (_frames[p] as Transform3D)
	return Transform3D(t.basis.orthonormalized(), t.origin)


## A bone as it was last drawn. Asked for outside its own update the skeleton only gives the bare animation.
func _pose(i: int) -> Transform3D:
	return _seen[i] if _seen.has(i) else get_skeleton().get_bone_global_pose(i)


## Something in the world, in the bind pose, by the bone that carries it.
func to_bind(p: String, at: Vector3) -> Vector3:
	return (_frames[p] as Transform3D) * ((place(p).affine_inverse() * at) / tall)


# ------------------------------------------------------------------ where the lead goes in

## The part a line meets first: {part, zone, at, bind, on}; `on` false means it only passed close.
func meet(from: Vector3, dir: Vector3) -> Dictionary:
	var best := {}
	var near := INF
	for f in FLESH:
		var p: String = f[0]
		if gone.has(p) or not _frames.has(p):
			continue
		var t := place(p)
		var a := t.origin
		var b := a + t.basis.y * float(_long[p]) * tall
		var pts := Geometry3D.get_closest_points_between_segments(from, from + dir * 120.0, a, b)
		var r: float = f[1] * tall
		var d := pts[0].distance_to(pts[1])
		var along := (pts[0] - from).dot(dir)
		var inside := d < r
		var enter := along - (sqrt(r * r - d * d) if inside else 0.0)
		var score := enter if inside else 1000.0 + (d - r) * 100.0 + along * 0.01
		if score < near:
			near = score
			var at := from + dir * enter if inside else pts[1] + (pts[0] - pts[1]).normalized() * r * 0.9
			best = {"part": p, "zone": f[2], "at": at, "on": inside}
	if not best.is_empty():
		best.bind = to_bind(best.part, best.at)
	return best


# ------------------------------------------------------------------ taking it standing up

## Throws back the part that was hit. `dir` is the way the bullet was going, `hard` about 1 for a .45.
func jolt(zone: String, dir: Vector3, at: Vector3, hard: float) -> void:
	if limp or not ok():
		return
	var flat := (dir * Vector3(1, 0, 1)).normalized()
	if flat.length() < 0.5:
		flat = -model.global_basis.z.normalized()
	var over := Vector3.UP.cross(flat)      # turning about this tips the top of him along the shot
	var k := hard * stiff
	var yaw := Vector3.UP * clampf((at - place("chest").origin).cross(flat).y * 4.5, -1.0, 1.0)
	match zone:
		"head":
			_twist_v.head += (over * 17.0 + yaw * 9.0) * k
			_twist_v.spine += over * 3.4 * k
		"chest":
			_twist_v.spine += (over * 4.6 + yaw * 8.0) * k
			_twist_v.head += (-over * 5.0 - yaw * 4.0) * k      # the head is left behind for a moment
			_twist_v.arm_l += -over * 6.0 * k
			_twist_v.arm_r += -over * 6.0 * k
		"gut":
			_twist_v.spine += -over * 7.6 * k
			_twist_v.head += -over * 5.0 * k
			_twist_v.arm_l += -over * 9.0 * k
			_twist_v.arm_r += -over * 9.0 * k
			_knees_v += 3.4 * k
		"arm_l", "arm_r":
			_twist_v[zone] += (over * 16.0 + yaw * 5.0) * k
			_twist_v.spine += (over * 1.6 + yaw * 10.5) * k
			_twist_v.head += -yaw * 5.0 * k
		"leg_l", "leg_r":
			_knees_v += 5.0 * k
			_twist_v.spine += (-over * 4.0 + yaw * 2.0) * k
			_twist_v.arm_l += -over * 5.0 * k
			_twist_v.arm_r += -over * 5.0 * k


func _process_modification_with_delta(delta: float) -> void:
	var sk := get_skeleton()
	if sk == null or not ok():
		return
	if limp:
		_remember_pose(sk)
		_lay_bones(sk)
		if _resting:
			_come_to_rest(sk)
		return
	if not _lying.is_empty():
		lift = maxf(0.0, lift - delta * 1.7)
		var w := lift * lift * (3.0 - 2.0 * lift)
		var inv := sk.global_transform.affine_inverse()
		for i in _lying.size():
			sk.set_bone_global_pose(i, sk.get_bone_global_pose(i).interpolate_with(inv * _lying[i], w))
		if lift <= 0.0:
			_lying.clear()
	_springs(sk, minf(delta, 0.04))
	if ground > -INF:
		# The move is a swimmer's; bring his belly down to the dirt.
		var h: int = bones["CC_Base_Hip"]
		var hip := sk.get_bone_global_pose(h)
		var at := sk.global_transform * hip.origin
		at.y = ground + 0.14 * tall
		hip.origin = sk.global_transform.affine_inverse() * at
		sk.set_bone_global_pose(h, hip)
		for s in ["L", "R"]:
			_keep_above(sk, "CC_Base_%s_Upperarm" % s, "CC_Base_%s_Forearm" % s, 0.06)
			_keep_above(sk, "CC_Base_%s_Forearm" % s, "CC_Base_%s_Hand" % s, 0.035)
			_keep_above(sk, "CC_Base_%s_Thigh" % s, "CC_Base_%s_Calf" % s, 0.08)
			_keep_above(sk, "CC_Base_%s_Calf" % s, "CC_Base_%s_Foot" % s, 0.09)
		_keep_above(sk, "CC_Base_NeckTwist01", "CC_Base_Head", 0.22)
	for p in PARTS:
		var i := _bone(p)
		_seen[i] = sk.get_bone_global_pose(i)


func _springs(sk: Skeleton3D, delta: float) -> void:
	var busy := absf(_knees) + absf(_knees_v) > 0.002
	for c in _twist:
		var a: Vector3 = _twist[c]
		var v: Vector3 = _twist_v[c]
		if a.length_squared() + v.length_squared() < 0.00001:
			continue
		busy = true
		v += (-a * (190.0 if c == "head" else 130.0) - v * 12.0) * delta
		_twist[c] = (a + v * delta).limit_length({"head": 0.95, "spine": 0.62}.get(c, 1.15))
		_twist_v[c] = v
	if not busy:
		return
	_knees_v += (-_knees * 90.0 - _knees_v * 12.0) * delta
	_knees = clampf(_knees + _knees_v * delta, 0.0, 0.75)
	var inv := sk.global_basis.orthonormalized().inverse()
	if _knees > 0.003:
		_bend_knees(sk, inv)
	for b in SPINE:
		_turn(sk, bones.get(b, -1), inv * (_twist.spine as Vector3) / 3.0)
	_turn(sk, bones.get("CC_Base_NeckTwist01", -1), inv * (_twist.head as Vector3) * 0.4)
	_turn(sk, bones.get("CC_Base_Head", -1), inv * (_twist.head as Vector3) * 0.6)
	_turn(sk, bones.get("CC_Base_L_Upperarm", -1), inv * (_twist.arm_l as Vector3))
	_turn(sk, bones.get("CC_Base_R_Upperarm", -1), inv * (_twist.arm_r as Vector3))


## Lifts a bone about its own joint until its far end clears the ground.
func _keep_above(sk: Skeleton3D, from: String, to: String, clear: float) -> void:
	var a: int = bones.get(from, -1)
	var b: int = bones.get(to, -1)
	if a < 0 or b < 0:
		return
	var g := sk.global_transform
	var pa: Vector3 = g * sk.get_bone_global_pose(a).origin
	var v: Vector3 = g * sk.get_bone_global_pose(b).origin - pa
	var l := v.length()
	var need := ground + clear * tall - pa.y
	if l < 0.01 or v.y >= need:
		return
	var flat := Vector3(v.x, 0, v.z)
	if flat.length() < 0.02:
		flat = model.global_basis.z
	var up := asin(clampf(need / l, -0.95, 0.95))
	var goal := flat.normalized() * cos(up) + Vector3.UP * sin(up)
	var q := Quaternion(v / l, goal)
	_turn(sk, a, sk.global_basis.orthonormalized().inverse() * (q.get_axis() * q.get_angle()))


static func _turn(sk: Skeleton3D, b: int, by: Vector3) -> void:
	var a := by.length()
	if b < 0 or a < 0.0005:
		return
	var pose := sk.get_bone_global_pose(b)
	pose.basis = Basis(by / a, a) * pose.basis
	sk.set_bone_global_pose(b, pose)


## Both knees fold and the hips come down with them, so the boots stay where they were.
func _bend_knees(sk: Skeleton3D, inv: Basis) -> void:
	var across := inv * model.global_basis.x.normalized()
	var up := inv * Vector3.UP
	var hip: int = bones["CC_Base_Hip"]
	var pose := sk.get_bone_global_pose(hip)
	var leg: float = (float(_long["leg_l"]) + float(_long["shin_l"])) * tall / sk.global_basis.get_scale().x
	pose.origin -= up * leg * (1.0 - cos(_knees))
	sk.set_bone_global_pose(hip, pose)
	for s in ["L", "R"]:
		_turn(sk, bones["CC_Base_%s_Thigh" % s], across * -_knees)
		_turn(sk, bones["CC_Base_%s_Calf" % s], across * _knees * 2.0)
		_turn(sk, bones["CC_Base_%s_Foot" % s], across * -_knees)


# ------------------------------------------------------------------ falling

## The legs go. `push` is part -> speed in m/s given to it, `spin` a turn given to the trunk, `will`
## how many seconds of strength are left in his joints, `hold` how much his legs still carry.
func collapse(going: Vector3, push: Dictionary, spin: Vector3, will: float, hold: float, not_these: Array) -> bool:
	if limp or not ok() or not is_inside_tree():
		return false
	var sk := get_skeleton()
	tall = sk.global_basis.get_scale().x * _k
	_resting = false
	fell = false
	_space = model.get_world_3d().space
	_t = 0.0
	_still = 0.0
	_will = will
	_will_full = maxf(will, 0.01)
	_hold = hold
	_lying.clear()
	_exempt.clear()
	for n in not_these:
		if is_instance_valid(n) and n is CollisionObject3D:
			_exempt.append((n as CollisionObject3D).get_rid())
	for p in PARTS:
		if not gone.has(p):
			_make(p, sk)
	for p in _bodies:
		_join(p)
	for p in _bodies:
		var rid: RID = _bodies[p].rid
		PhysicsServer3D.body_set_state(rid, PhysicsServer3D.BODY_STATE_LINEAR_VELOCITY, going + push.get("all", Vector3.ZERO) + push.get(p, Vector3.ZERO))
		if p in ["chest", "pelvis"]:
			PhysicsServer3D.body_set_state(rid, PhysicsServer3D.BODY_STATE_ANGULAR_VELOCITY, spin)
	limp = true
	active = true
	_want.clear()
	set_physics_process(true)
	return true


func _make(p: String, sk: Skeleton3D) -> void:
	var joint := place(p)
	var l: float = _long[p] * tall
	var r: float = PARTS[p][2] * tall
	var mid := Transform3D(Basis(), Vector3(0, l * 0.5, 0))
	var shape := RID()
	match String(PARTS[p][3]):
		"rod":
			var extra := 0.07 * tall if p.begins_with("hand") else 0.0
			mid.origin.y += extra * 0.5
			shape = _shape("rod", Vector3(r, l + extra + r * 0.7, 0))
		"ball":
			mid.origin = Vector3(0, 0.085 * tall, 0.02 * tall)
			shape = _shape("ball", Vector3(r, 0, 0))
		"box":
			if p == "chest":
				shape = _shape("box", Vector3(0.155 * tall, l * 0.5 + 0.02 * tall, r))
			else:
				mid.origin = Vector3.ZERO
				shape = _shape("box", Vector3(0.145 * tall, 0.10 * tall, r))
		"shoe":
			shape = _shape("box", Vector3(0.042 * tall, l * 0.5, r))
	var rid := PhysicsServer3D.body_create()
	PhysicsServer3D.body_set_mode(rid, PhysicsServer3D.BODY_MODE_RIGID)
	PhysicsServer3D.body_add_shape(rid, shape)
	PhysicsServer3D.body_set_collision_layer(rid, 0)       # nothing in the world feels him
	PhysicsServer3D.body_set_collision_mask(rid, 1)
	for pair in [[PhysicsServer3D.BODY_PARAM_MASS, PARTS[p][4]], [PhysicsServer3D.BODY_PARAM_FRICTION, 0.85], [PhysicsServer3D.BODY_PARAM_BOUNCE, 0.0],
			[PhysicsServer3D.BODY_PARAM_GRAVITY_SCALE, 1.15], [PhysicsServer3D.BODY_PARAM_LINEAR_DAMP, 0.08], [PhysicsServer3D.BODY_PARAM_ANGULAR_DAMP, 1.6]]:
		PhysicsServer3D.body_set_param(rid, pair[0], pair[1])
	PhysicsServer3D.body_set_enable_continuous_collision_detection(rid, p in ["pelvis", "chest", "head"])
	for e in _exempt:
		PhysicsServer3D.body_add_collision_exception(rid, e)
	var t := joint * mid
	PhysicsServer3D.body_set_state(rid, PhysicsServer3D.BODY_STATE_TRANSFORM, t)
	PhysicsServer3D.body_set_space(rid, _space)
	var i := _bone(p)
	_bodies[p] = {"rid": rid, "mid": mid, "back": mid.affine_inverse(), "was": t, "now": t, "bone": i,
		"start": t.affine_inverse() * sk.global_transform * _pose(i)}


static func _shape(kind: String, size: Vector3) -> RID:
	size = size.snappedf(0.004)
	var key := [kind, size]
	if not _shapes.has(key):
		var s := RID()
		match kind:
			"rod":
				s = PhysicsServer3D.capsule_shape_create()
				PhysicsServer3D.shape_set_data(s, {"radius": size.x, "height": maxf(size.y, size.x * 2.05)})
			"ball":
				s = PhysicsServer3D.sphere_shape_create()
				PhysicsServer3D.shape_set_data(s, size.x)
			"box":
				s = PhysicsServer3D.box_shape_create()
				PhysicsServer3D.shape_set_data(s, size)
		_shapes[key] = s
	return _shapes[key]


## Joints as the bones allow them, measured from how a man is made and not from how he happened to stand.
func _join(p: String) -> void:
	var on: String = PARTS[p][5]
	if on == "" or not _bodies.has(on):
		return
	var a: Dictionary = _bodies[on]
	var b: Dictionary = _bodies[p]
	var fa: Transform3D = _frames[on]
	var fb: Transform3D = _frames[p]
	var pivot := _joint_of(PARTS[p][0]) if p.begins_with("foot") else fb.origin
	var side := signf(fb.origin.x)
	var hinge := Vector3.ZERO
	var middle := fb.basis.y
	var swing := 0.6
	var twist := 0.4
	match p:
		"chest":
			middle = Vector3(0, 0.93, 0.36)      # a back folds forward, hardly at all the other way
			swing = 0.50
			twist = 0.45
		"head":
			middle = Vector3(0, 0.98, 0.20)
			swing = 0.80
			twist = 0.75
		"arm_l", "arm_r":
			middle = Vector3(side * 0.62, -0.60, 0.50)
			swing = 1.30
			twist = 0.9
		"leg_l", "leg_r":
			middle = Vector3(side * 0.16, -0.76, 0.63)
			swing = 0.86
			twist = 0.35
		"hand_l", "hand_r":
			hinge = fb.basis.y.cross(Vector3.BACK)
		"shin_l", "shin_r":
			hinge = Vector3.RIGHT
		"foot_l", "foot_r":
			swing = 0.45
			twist = 0.2
	var local := func(f: Transform3D, body: Dictionary, frame: Basis) -> Transform3D:
		return ((body.back as Transform3D) * Transform3D(f.basis.inverse() * frame, (f.affine_inverse() * pivot) * tall)).orthonormalized()
	var j := PhysicsServer3D.joint_create()
	if hinge != Vector3.ZERO:
		# Turning by a positive angle about Z bends the joint the way it goes.
		var z := hinge.normalized()
		var x := (fb.basis.y - z * fb.basis.y.dot(z)).normalized()
		var fr := Basis(x, z.cross(x), z)
		PhysicsServer3D.joint_make_hinge(j, a.rid, local.call(fa, a, fr), b.rid, local.call(fb, b, fr))
		PhysicsServer3D.hinge_joint_set_flag(j, PhysicsServer3D.HINGE_JOINT_FLAG_USE_LIMIT, true)
		PhysicsServer3D.hinge_joint_set_param(j, PhysicsServer3D.HINGE_JOINT_LIMIT_LOWER, BEND[0])
		PhysicsServer3D.hinge_joint_set_param(j, PhysicsServer3D.HINGE_JOINT_LIMIT_UPPER, BEND[1])
	else:
		var fwd := Vector3.BACK if not p.begins_with("foot") else Vector3.UP
		var frame := func(along: Vector3) -> Basis:
			var zz := (fwd - along * fwd.dot(along)).normalized()
			return Basis(along, zz.cross(along), zz)
		PhysicsServer3D.joint_make_cone_twist(j, a.rid, local.call(fa, a, frame.call(middle.normalized())), b.rid, local.call(fb, b, frame.call(fb.basis.y.normalized())))
		PhysicsServer3D.cone_twist_joint_set_param(j, PhysicsServer3D.CONE_TWIST_JOINT_SWING_SPAN, swing)
		PhysicsServer3D.cone_twist_joint_set_param(j, PhysicsServer3D.CONE_TWIST_JOINT_TWIST_SPAN, twist)
	PhysicsServer3D.joint_disable_collisions_between_bodies(j, true)
	_joints.append(j)


## The pose the animation wants, part against part: what is left of his strength pulls towards it.
func _remember_pose(sk: Skeleton3D) -> void:
	if _will <= 0.0:
		return
	var at := {}
	for p in _bodies:
		at[p] = (sk.global_basis * sk.get_bone_global_pose(_bodies[p].bone).basis * (_bodies[p].start as Transform3D).basis.inverse()).orthonormalized()
	for p in at:
		if at.has(PARTS[p][5]):
			_want[p] = (at[PARTS[p][5]] as Basis).inverse() * (at[p] as Basis)


func _physics_process(delta: float) -> void:
	if not limp:
		set_physics_process(false)
		return
	_t += delta
	_will -= delta
	var fastest := 0.0
	var pull := clampf(_will / _will_full, 0.0, 1.0)
	for p in _bodies:
		var b: Dictionary = _bodies[p]
		b.was = b.now
		b.now = PhysicsServer3D.body_get_state(b.rid, PhysicsServer3D.BODY_STATE_TRANSFORM)
		var v: Vector3 = PhysicsServer3D.body_get_state(b.rid, PhysicsServer3D.BODY_STATE_LINEAR_VELOCITY)
		if not (b.now as Transform3D).is_finite():
			b.now = b.was
			fell = true
		fastest = maxf(fastest, v.length())
		if v.length() > 16.0:
			PhysicsServer3D.body_set_state(b.rid, PhysicsServer3D.BODY_STATE_LINEAR_VELOCITY, v.limit_length(16.0))
	if pull > 0.0:
		for p in _want:
			var b: Dictionary = _bodies[p]
			var on: Dictionary = _bodies[PARTS[p][5]]
			var turn: Quaternion = (((on.now as Transform3D).basis * (_want[p] as Basis)) * (b.now as Transform3D).basis.inverse()).get_rotation_quaternion()
			if turn.w < 0.0:
				turn = -turn
			var ang := turn.get_angle()
			if ang > 0.01:
				var w: Vector3 = PhysicsServer3D.body_get_state(b.rid, PhysicsServer3D.BODY_STATE_ANGULAR_VELOCITY)
				var base: Vector3 = PhysicsServer3D.body_get_state(on.rid, PhysicsServer3D.BODY_STATE_ANGULAR_VELOCITY)
				PhysicsServer3D.body_set_state(b.rid, PhysicsServer3D.BODY_STATE_ANGULAR_VELOCITY, w.lerp(base + turn.get_axis() * minf(ang * 9.0, 9.0), 0.42 * pull))
	if _hold > 0.02:
		# His legs carry less and less of him: he sinks before he topples.
		_hold = maxf(0.0, _hold - delta * 2.4)
		for p in ["pelvis", "chest", "head"]:
			shove(p, Vector3.UP * 25.0 * _hold * delta)
	_still = _still + delta if fastest < 0.16 else 0.0
	if (_bodies["pelvis"].now as Transform3D).origin.y < model.global_position.y - 60.0:
		fell = true
	if fell or (_t > 0.7 and _still > 0.30) or _t > 7.0 or (_t > 4.0 and fastest < 0.6):
		_resting = true


## Turns the bodies' places into the skeleton's pose.
func _lay_bones(sk: Skeleton3D) -> void:
	var k := Engine.get_physics_interpolation_fraction()
	var inv := sk.global_transform.affine_inverse()
	for p in _bodies:
		var b: Dictionary = _bodies[p]
		sk.set_bone_global_pose(b.bone, inv * (b.was as Transform3D).interpolate_with(b.now, k) * (b.start as Transform3D))


## He lies as he fell: the pose is kept and the physics let go.
func _come_to_rest(sk: Skeleton3D) -> void:
	_resting = false
	_lying.clear()
	_locals.clear()
	for i in sk.get_bone_count():
		_lying.append(sk.global_transform * sk.get_bone_global_pose(i))
		_locals.append(sk.get_bone_pose(i))
	for i in _seen:
		_seen[i] = sk.get_bone_global_pose(i)
	_free_bodies()
	limp = false
	lift = 1.0
	settled.emit.call_deferred()


## Dead for good: nothing plays on him any more.
func freeze(anim: AnimationPlayer) -> void:
	if anim:
		anim.active = false
	var sk := get_skeleton()
	for i in mini(_locals.size(), sk.get_bone_count()):
		sk.set_bone_pose(i, _locals[i])
	for m in sk.get_children():
		if m is SkeletonModifier3D:
			(m as SkeletonModifier3D).active = false


## The middle of him, wherever he has got to.
func middle() -> Vector3:
	if not ok():
		return model.global_position + Vector3(0, 1, 0)
	if not limp and not _lying.is_empty():
		return _lying[bones["CC_Base_Hip"]].origin
	return place("pelvis").origin


## Which way his head lies from his hips, and whether his face is to the sky.
func lying_way() -> Vector3:
	if _lying.is_empty():
		return Vector3.ZERO
	return _lying[bones["CC_Base_Head"]].origin - _lying[bones["CC_Base_Hip"]].origin


func shove(p: String, v: Vector3) -> void:
	if limp and _bodies.has(p):
		var was: Vector3 = PhysicsServer3D.body_get_state(_bodies[p].rid, PhysicsServer3D.BODY_STATE_LINEAR_VELOCITY)
		PhysicsServer3D.body_set_state(_bodies[p].rid, PhysicsServer3D.BODY_STATE_LINEAR_VELOCITY, was + v)


func _free_bodies() -> void:
	for j in _joints:
		PhysicsServer3D.free_rid(j)
	_joints.clear()
	for p in _bodies:
		PhysicsServer3D.free_rid(_bodies[p].rid)
	_bodies.clear()


func _notification(what: int) -> void:
	if what == NOTIFICATION_PREDELETE or what == NOTIFICATION_EXIT_TREE:
		_free_bodies()
		limp = false
