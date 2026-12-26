class_name HeroRevolver
extends Node3D
## Eli's Colt Single Action Army as a first-person hero weapon.
##
## The scanned Colt is split into its real moving parts (cylinder, hammer, trigger, loading gate,
## ejector rod). Gloved arms hold it through two-bone IK, so every pose below is authored on the
## gun alone and the hands follow. Firing is a true single-action cycle: the hammer falls, the
## thumb re-cocks it and the cylinder indexes one chamber. Reloading is the SAA routine: half-cock,
## open the gate, punch each spent case out with the ejector and thumb a fresh round in, one
## chamber at a time. Black-powder smoke, ejected brass, fanning, an inspect and a pistol-whip parry
## sit on top.

signal discharged(spread_deg: float, damage: int)  ## a live round went off; the player does the hitscan
signal chambers_changed(live: int)
signal parry_window(active: bool)
signal struck                                        ## the barrel lands at the middle of a pistol-whip

const COLT_SCENE := preload("res://assets/models/hero/colt_hero.glb")
const ARMS_SCENE := preload("res://assets/models/sk/revolver_animated.glb")
const ARMS_ALBEDO := preload("res://assets/models/hero/arms_albedo.png")

const SFX := {
	"shot": preload("res://audio/sfx/revolver_shot.wav"),
	"tail": preload("res://audio/sfx/colt_shot_tail.wav"),
	"cock": preload("res://audio/sfx/colt_hammer_cock.wav"),
	"half": preload("res://audio/sfx/colt_half_cock.wav"),
	"click": preload("res://audio/sfx/colt_cylinder_click.wav"),
	"gate_open": preload("res://audio/sfx/colt_gate_open.wav"),
	"gate_close": preload("res://audio/sfx/colt_gate_close.wav"),
	"eject": preload("res://audio/sfx/colt_ejector.wav"),
	"insert": preload("res://audio/sfx/colt_round_insert.wav"),
	"dry": preload("res://audio/sfx/colt_dry_fire.wav"),
	"spin": preload("res://audio/sfx/colt_spin.wav"),
	"draw": preload("res://audio/sfx/colt_draw.wav"),
	"whip": preload("res://audio/sfx/quickstep_whoosh.wav"),
}
const BRASS_SFX := [
	preload("res://audio/sfx/colt_brass_0.wav"),
	preload("res://audio/sfx/colt_brass_1.wav"),
	preload("res://audio/sfx/colt_brass_2.wav"),
]

enum { EMPTY, LIVE, SPENT }

# Where the Colt sits in the arms rig's own revolver frame (anim frame 0), found by overlaying the two.
const COLT_IN_ANCHOR := Transform3D(Basis(Vector3.UP, PI), Vector3(0.0, -0.050, 0.062))
const ARMS_SCALE := 0.01
## Where the index fingertip goes, from the trigger blade's centre: forward, across to the left, up (m).
const TRIGGER_PAD := Vector3(0.006, 0.010, -0.004)
const SHOULDERS := Vector3(0.02, -0.30, 0.10)   # camera space: midpoint between the two shoulder joints
const HAMMER_COCKED := 0.66     # rad, full cock
const HAMMER_HALF := 0.36       # rad, half cock (loading)
const CHAMBER_R := 0.012
const CYL_REAR_Z := 0.0183      # cylinder-local z of the chamber mouths at the rear face
const STEP := TAU / 6.0
const LOAD_TURN := 0.0         # rad: the rig's left-side reload shape turned round to the Colt's right-side gate
const LEFT_REST := Vector3(-0.24, -0.62, 0.02)   # camera space: left hand down out of frame at the hip

var camera: Camera3D
var reserve_provider: Callable   # () -> bool, takes one round from the belt
var collision_exclude: CollisionObject3D

# chamber state
var chambers: Array[int] = [LIVE, LIVE, LIVE, LIVE, LIVE, LIVE]
var loads: Array[String] = ["belt", "belt", "belt", "belt", "belt", "belt"]   # what kind of round sits in each
var fired_kind := "belt"         # the one that just went off
var _want := ""                  # a kind he is thumbing in by hand, and how many are still to go
var _want_n := 0
var _after := ""                 # picked on the wheel while he was still loading: next, then
var _first := -1                 # the chamber the first of them went into
var cyl_angle := 0.0             # clockwise seen from behind; a chamber j is under the hammer when j*STEP + cyl_angle ≡ 0
var _cyl_shown := 0.0
var hammer := HAMMER_COCKED      # target hammer angle
var _hammer_shown := HAMMER_COCKED
var trigger := 0.0
var gate_open := 0.0
var ejector := 0.0

# inputs from the player
var move_speed := 0.0
var sprinting := false
var grounded := true
var want_ads := false
var look_delta := Vector2.ZERO

# blends and springs
var ads := 0.0
var sprint_w := 0.0
var wall_w := 0.0
var busy := ""                   # "", "recock", "reload", "fan", "inspect", "whip", "draw", "holster"
var _seq_t := 0.0
var _abort_reload := false
var _t := 0.0
var _bob_t := 0.0
var _sway := Vector3.ZERO        # pitch, yaw, roll offsets (rad)
var _sway_v := Vector3.ZERO
var _rec_p := Vector3.ZERO       # recoil position offset (camera space, m)
var _rec_pv := Vector3.ZERO
var _rec_r := Vector3.ZERO       # recoil rotation offset (rad)
var _rec_rv := Vector3.ZERO
var _land := 0.0
var _land_v := 0.0
var _was_grounded := true
var _shots_heat := 0.0
var _seq_pos := Vector3.ZERO     # sequence-driven pose offset (camera space)
var _seq_rot := Vector3.ZERO
var _seq_w := 0.0
var _left_free_w := 0.0
var _thumb := 0.0

# nodes
var _arms: Node3D
var _skel: Skeleton3D
var _ik: ViewArmIK
var _gun: Node3D                 # the pivot the hands are calibrated to
var _colt: Node3D
var _parts := {}
var _muzzle: Node3D
var _right_target: Node3D
var _left_support: Node3D
var _left_free: Node3D
var _left_mix: Node3D
var _hand_round: Node3D
var _chamber_rounds: Array[Node3D] = []
var _flash: Node3D
var _flash_light: OmniLight3D
var _wisp: GPUParticles3D
var _players: Array[AudioStreamPlayer] = []
var _rng := RandomNumberGenerator.new()
var _hip_pivot: Transform3D
var _ads_pivot: Transform3D
var _anchor_to_arms: Transform3D  # arms root expressed in the gun pivot's frame at calibration
var _thumb_bone := -1
var _thumb_rest := Quaternion.IDENTITY
var _index_bone := -1
var _trigger_target: Node3D
var _casings: Array[Node3D] = []
var _ap: AnimationPlayer
var _poses := {}                 # name -> {wrist: Transform3D (pivot space), tip: Vector3 (wrist local), fingers: {bone: Quaternion}}
var _left_pose_w := 0.0
var _l_arm_bone := -1
var _materials := {}
var _flash_timer := 0.0
var _wall_tick := 0
var _wall_target := 0.0
static var _spark_quad: QuadMesh
static var _spark_pm: ParticleProcessMaterial


func _ready() -> void:
	_rng.randomize()
	name = "HeroRevolver"
	_build_arms()
	_build_gun()
	_build_fx()
	_build_audio()
	_build_fill_light()
	# Calibrate the hands against the rig's own revolver once its hold pose is applied.
	_calibrate()
	_apply_parts(0.0)


# ------------------------------------------------------------------ public API

func live_count() -> int:
	return chambers.count(LIVE)


func is_reloading() -> bool:
	return busy == "reload"


func is_parrying() -> bool:
	return busy == "whip" and _seq_t > 0.05 and _seq_t < 0.36


func can_act() -> bool:
	return busy == "" or busy == "recock"


func reset_full() -> void:
	for i in 6:
		chambers[i] = LIVE
		loads[i] = "belt"
	_want = ""
	_after = ""
	remove_meta("reload_state")
	busy = ""
	_seq_w = 0.0
	_left_free_w = 0.0
	gate_open = 0.0
	ejector = 0.0
	hammer = HAMMER_COCKED
	_hand_round.visible = false
	_update_rounds()
	chambers_changed.emit(live_count())


func request_fire() -> void:
	if _lay_by > 0.0:             # trouble: the Colt comes up at once
		_lay_by = 0.0
		stow_w = minf(stow_w, 0.35)
	if busy == "reload":
		_abort_reload = true
		return
	if busy != "":
		return
	if hammer < HAMMER_COCKED - 0.05:
		return
	var j := _chamber_at(0.0)
	trigger = 1.0
	hammer = 0.0
	_hammer_shown = 0.0
	if chambers[j] == LIVE:
		chambers[j] = SPENT
		fired_kind = loads[j]
		_update_rounds()
		_discharge(0.55 - ads * 0.5, 34)
	else:
		_play("dry", 0.96, 1.04)
		_kick(0.25)
	chambers_changed.emit(live_count())
	_start("recock")


func request_reload() -> void:
	if busy != "" and busy != "recock":
		return
	if chambers.count(LIVE) == 6:
		return
	if chambers.count(SPENT) == 0 and not _reserve_peek():
		return
	_abort_reload = false
	_want = ""
	_start("reload")


## Thumbs up to three rounds of `kind` in where the next shots will come from. Live rounds in the
## way go back on the belt. "belt" takes the special ones out again.
func request_load(kind: String) -> void:
	if busy == "reload":
		_abort_reload = true
		_after = kind
		return
	if busy != "" and busy != "recock":
		return
	if kind == "belt":
		if not loads.any(func(k): return k != "belt"):
			return
		_want_n = 6
	else:
		_want_n = mini(3, Cartridges.count(kind))
		if _want_n <= 0:
			_play("dry", 1.1, 1.2)
			return
	_want = kind
	_first = -1
	_abort_reload = false
	_start("reload")


## Hands off the cylinder at once, gate shut, whatever is in it stays.
func drop_reload() -> void:
	_after = ""
	if busy != "reload":
		return
	remove_meta("reload_state")
	busy = ""
	_want = ""
	_abort_reload = false
	gate_open = 0.0
	ejector = 0.0
	cyl_angle = _nearest_step(cyl_angle - STEP * 0.5)
	hammer = HAMMER_COCKED
	_hand_round.visible = false


func next_kind() -> String:
	var j := _chamber_at(0.0)
	return loads[j] if chambers[j] == LIVE else "belt"


## [state, kind] of the six chambers, the one under the hammer first, in the order they will fire.
func drum() -> Array:
	var out := []
	for i in 6:
		var j := posmod(_chamber_at(0.0) - i, 6)
		out.append([chambers[j], loads[j]])
	return out


func _swap_out(j: int) -> bool:
	return _want != "" and _want_n > 0 and chambers[j] == LIVE and loads[j] != _want


func request_fan() -> void:
	if busy != "" or live_count() == 0:
		return
	_start("fan")


func request_inspect() -> void:
	if busy != "":
		return
	_start("inspect")


func request_whip() -> void:
	if busy != "" and busy != "recock":
		return
	_start("whip")


func muzzle_position() -> Vector3:
	return _muzzle.global_position


func play_draw() -> void:
	_start("draw")


# ------------------------------------------------------------------ build

func _build_arms() -> void:
	_arms = ARMS_SCENE.instantiate() as Node3D
	_arms.name = "Arms"
	_arms.scale = Vector3.ONE * ARMS_SCALE
	add_child(_arms)
	_skel = _arms.find_children("*", "Skeleton3D", true, false)[0] as Skeleton3D
	var ap := _arms.find_children("*", "AnimationPlayer", true, false)[0] as AnimationPlayer
	ap.play("allanims")
	ap.seek(0.0, true)
	ap.pause()
	ap.set_meta("frozen", true)
	_ap = ap
	var arms_mat: StandardMaterial3D
	for mi in _arms.find_children("*", "MeshInstance3D", true, false):
		var m := mi as MeshInstance3D
		m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		if m.skin == null:
			m.visible = false   # the rig's own revolver; the Colt replaces it
			continue
		var src := m.get_active_material(0) as StandardMaterial3D
		if src:
			arms_mat = src.duplicate() as StandardMaterial3D
			arms_mat.albedo_texture = ARMS_ALBEDO
			arms_mat.roughness = 0.78
			arms_mat.metallic = 0.0
			arms_mat.normal_scale = 1.3
			m.set_surface_override_material(0, arms_mat)
	_materials["arms"] = arms_mat


func _build_gun() -> void:
	_gun = Node3D.new()
	_gun.name = "GunPivot"
	add_child(_gun)
	_colt = COLT_SCENE.instantiate() as Node3D
	_colt.name = "Colt"
	_colt.transform = COLT_IN_ANCHOR
	_gun.add_child(_colt)
	for k in ["Cylinder", "Hammer", "Trigger", "LoadingGate", "Ejector", "Frame"]:
		var n := _colt.find_child(k, true, false) as Node3D
		_parts[k] = n
		n.set_meta("rest", n.transform)
	_muzzle = _colt.find_child("Muzzle", true, false) as Node3D
	for mi in _colt.find_children("*", "MeshInstance3D", true, false):
		(mi as MeshInstance3D).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_to_group("hero_colt")
	Journal.keep_colt()
	refit()
	# Six cartridges in the chambers; they ride with the cylinder.
	var cyl := _parts["Cylinder"] as Node3D
	for j in 6:
		var r := _make_round()
		var a := j * STEP
		r.position = Vector3(sin(a) * CHAMBER_R, cos(a) * CHAMBER_R, CYL_REAR_Z)
		cyl.add_child(r)
		_chamber_rounds.append(r)
	_update_rounds()
	_hand_round = _make_round()
	_hand_round.visible = false
	add_child(_hand_round)

	_right_target = Node3D.new(); _right_target.name = "RightHandTarget"; _gun.add_child(_right_target)
	_left_support = Node3D.new(); _left_support.name = "LeftSupport"; _gun.add_child(_left_support)
	_left_free = Node3D.new(); _left_free.name = "LeftFree"; add_child(_left_free)
	_left_mix = Node3D.new(); _left_mix.name = "LeftTarget"; add_child(_left_mix)


## The right index finger sits on the trigger blade: its pad on the front face, the tip just past
## the far (left) side. The target rides the trigger, so squeezing pulls the finger back with it.
func _setup_trigger_finger() -> void:
	var trig := _parts["Trigger"] as MeshInstance3D
	if trig == null or _index_bone < 0:
		return
	var box := trig.get_aabb()
	var gun_fwd := (_muzzle.global_position - (_parts["Frame"] as Node3D).global_position).normalized() if _muzzle else -global_basis.z
	var gun_right := gun_fwd.cross(global_basis.y).normalized()
	var to_local := trig.global_transform.affine_inverse()
	var c := trig.global_transform * box.get_center()
	var p := c + gun_fwd * TRIGGER_PAD.x - gun_right * TRIGGER_PAD.y + global_basis.y * TRIGGER_PAD.z
	_trigger_target = Node3D.new()
	_trigger_target.name = "TriggerFingerTarget"
	trig.add_child(_trigger_target)
	_trigger_target.position = to_local * p
	_ik.reach_bones = PackedInt32Array([_index_bone, _skel.find_bone("R_point2_032"), _skel.find_bone("R_point3_033")])
	_ik.reach_target = _trigger_target


func _calibrate() -> void:
	# Hands and the rig's revolver as authored in the hold pose (anim frame 0).
	var base := _arms.find_child("base", true, false) as Node3D
	var anchor := Transform3D(base.global_basis.orthonormalized(), base.global_position)
	var a_inv := anchor.affine_inverse()
	var sk_g := _skel.global_transform
	var rw := sk_g * _skel.get_bone_global_pose(_skel.find_bone("R_wrist_026"))
	var lw := sk_g * _skel.get_bone_global_pose(_skel.find_bone("L_wrist_02"))
	_right_target.transform = a_inv * rw
	_left_support.transform = a_inv * lw
	_anchor_to_arms = a_inv * _arms.global_transform
	_thumb_bone = _skel.find_bone("R_thumb1_027")
	_index_bone = _skel.find_bone("R_point1_031")

	# Rest poses in camera space, authored for the Colt itself, converted to the pivot.
	var colt_hip := Transform3D(Basis.from_euler(Vector3(deg_to_rad(2.0), deg_to_rad(16.0), deg_to_rad(-10.0))), Vector3(0.108, -0.13, -0.195))
	_hip_pivot = colt_hip * COLT_IN_ANCHOR.affine_inverse()
	_sight_in()
	_gun.transform = _hip_pivot
	# Arms root: rigid with the gun at hip rest, then shoulders pulled in under the camera.
	_arms.transform = _hip_pivot * _anchor_to_arms
	# Put the shoulders where a body would have them, under and just behind the camera.
	var to_local := global_transform.affine_inverse() * _skel.global_transform
	var mid := (to_local * _skel.get_bone_global_pose(_skel.find_bone("R_arm_024")).origin + to_local * _skel.get_bone_global_pose(_skel.find_bone("L_arm_00")).origin) * 0.5
	_arms.position += SHOULDERS - mid

	_ik = ViewArmIK.new()
	_ik.name = "ArmIK"
	_skel.add_child(_ik)
	var r_pole := Node3D.new(); r_pole.name = "RightElbowPole"; add_child(r_pole)
	r_pole.position = Vector3(0.45, -0.55, 0.15)
	var l_pole := Node3D.new(); l_pole.name = "LeftElbowPole"; add_child(l_pole)
	l_pole.position = Vector3(-0.45, -0.6, 0.05)
	_ik.add_chain("R_arm_024", "R_elbow_025", "R_wrist_026", _right_target, r_pole)
	_ik.add_chain("L_arm_00", "L_elbow_01", "L_wrist_02", _left_mix, l_pole)
	if _thumb_bone >= 0:
		_thumb_rest = _skel.get_bone_pose_rotation(_thumb_bone)
	_setup_trigger_finger()
	# Left-hand shapes lifted from the rig's own reload: pushing the ejector and thumbing a round in.
	_l_arm_bone = _skel.find_bone("L_arm_00")
	for mi: MeshInstance3D in _skel.find_children("*", "MeshInstance3D", true, false):
		if mi.skin:
			_sleeves = [SleeveEnd.grow(mi, _skel, _skel.find_bone("R_arm_024"), _skel.find_bone("R_elbow_025")), SleeveEnd.grow(mi, _skel, _l_arm_bone, _skel.find_bone("L_elbow_01"))]
			break
	_poses["eject"] = _sample_left(1.2)
	_poses["load"] = _sample_left(2.0)
	_ap.seek(0.0, true)


func _sample_left(t: float) -> Dictionary:
	_ap.seek(t, true)
	var base := _arms.find_child("base", true, false) as Node3D
	var anchor := Transform3D(base.global_basis.orthonormalized(), base.global_position)
	var sk_g := _skel.global_transform
	var lw := sk_g * _skel.get_bone_global_pose(_skel.find_bone("L_wrist_02"))
	var tip := sk_g * _skel.get_bone_global_pose(_skel.find_bone("L_point3_09")).origin
	var fingers := {}
	for i in _skel.get_bone_count():
		var n := _skel.get_bone_name(i)
		if n.begins_with("L_") and not (n in ["L_arm_00", "L_elbow_01", "L_wrist_02"]) or n.begins_with("Joint_3_") and _skel.get_bone_parent(i) < 25 and _skel.get_bone_parent(i) > 0:
			fingers[i] = _skel.get_bone_pose_rotation(i)
	return {"wrist": anchor.affine_inverse() * lw, "tip": lw.affine_inverse() * tip, "fingers": fingers}


## Left wrist target that puts the left index fingertip on `point` (world) in hand shape `pose`,
## the shape turned `turn` radians about the barrel so it comes at the loading-gate side.
func _left_for(pose: String, point: Vector3, turn: float) -> Transform3D:
	# The hand keeps the rig's own wrist/finger relationship, but is swung so the index finger
	# reaches the point along the line from the left shoulder: the arm never has to cross over.
	var pz: Dictionary = _poses[pose]
	var rel: Transform3D = pz["wrist"]
	var b0 := _gun.global_basis * rel.basis
	var tip: Vector3 = pz["tip"]
	var shoulder := _skel.global_transform * _skel.get_bone_global_pose(_l_arm_bone).origin
	var reach := point - shoulder
	var want := (reach.normalized() + global_basis * Vector3(0.0, 0.0, 0.0)).normalized()
	var have := (b0 * tip).normalized()
	var q := ViewArmIK._arc(have, want)
	if turn != 0.0:
		q = Quaternion(want, turn) * q
	var b := Basis(q) * b0
	return Transform3D(b, point - b * tip)


func _set_left_shape(pose: String, w: float) -> void:
	if pose != "" and _ik.get_meta("shape", "") != pose:
		_ik.finger_pose = _poses[pose]["fingers"]
		_ik.set_meta("shape", pose)
	_left_pose_w = w
	_ik.finger_pose_w = w


func _make_round() -> Node3D:
	var root := Node3D.new()
	root.name = "Cartridge"
	var brass := _mat("brass", Color(0.80, 0.60, 0.30), 1.0, 0.32)
	var case_mesh := CylinderMesh.new()
	case_mesh.top_radius = 0.0057; case_mesh.bottom_radius = 0.0057; case_mesh.height = 0.031
	case_mesh.radial_segments = 14; case_mesh.rings = 1
	var case_mi := MeshInstance3D.new(); case_mi.name = "Case"; case_mi.mesh = case_mesh
	case_mi.material_override = brass
	case_mi.rotation.x = PI * 0.5
	case_mi.position.z = -0.0155 - 0.0012
	root.add_child(case_mi)
	var rim := CylinderMesh.new()
	rim.top_radius = 0.0064; rim.bottom_radius = 0.0064; rim.height = 0.0012; rim.radial_segments = 14; rim.rings = 1
	var rim_mi := MeshInstance3D.new(); rim_mi.name = "Rim"; rim_mi.mesh = rim; rim_mi.material_override = brass
	rim_mi.rotation.x = PI * 0.5
	rim_mi.position.z = -0.0006
	root.add_child(rim_mi)
	var primer := CylinderMesh.new()
	primer.top_radius = 0.0021; primer.bottom_radius = 0.0021; primer.height = 0.0004; primer.radial_segments = 10; primer.rings = 1
	var pr := MeshInstance3D.new(); pr.name = "Primer"; pr.mesh = primer
	pr.material_override = _mat("primer", Color(0.72, 0.58, 0.40), 1.0, 0.4)
	pr.rotation.x = PI * 0.5
	pr.position.z = 0.0001
	root.add_child(pr)
	var bullet := CylinderMesh.new()
	bullet.top_radius = 0.0028; bullet.bottom_radius = 0.0057; bullet.height = 0.0075; bullet.radial_segments = 14; bullet.rings = 2
	var bu := MeshInstance3D.new(); bu.name = "Bullet"; bu.mesh = bullet
	bu.material_override = _mat("lead", Color(0.42, 0.42, 0.44), 0.55, 0.55)
	bu.rotation.x = -PI * 0.5
	bu.position.z = -0.0322 - 0.0037
	root.add_child(bu)
	for mi in root.get_children():
		(mi as MeshInstance3D).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return root


func _mat(key: String, col: Color, metal: float, rough: float) -> StandardMaterial3D:
	if _materials.has(key):
		return _materials[key]
	var m := StandardMaterial3D.new()
	m.albedo_color = col
	m.metallic = metal
	m.roughness = rough
	_materials[key] = m
	return m


func _update_rounds() -> void:
	for j in 6:
		var r := _chamber_rounds[j]
		r.visible = chambers[j] != EMPTY
		(r.get_node("Bullet") as Node3D).visible = chambers[j] == LIVE
		_dress_round(r, loads[j])
		(r.get_node("Primer") as MeshInstance3D).material_override = _mat("primer", Color(0.72, 0.58, 0.40), 1.0, 0.4) if chambers[j] == LIVE else _mat("primer_spent", Color(0.16, 0.12, 0.09), 0.6, 0.7)


func _build_fx() -> void:
	_flash = Node3D.new()
	_flash.name = "MuzzleFlash"
	_muzzle.add_child(_flash)
	var star := _star_texture()
	for i in 3:
		var q := MeshInstance3D.new()
		var qm := QuadMesh.new()
		qm.size = Vector2.ONE * (0.11 + i * 0.07)
		q.mesh = qm
		var m := StandardMaterial3D.new()
		m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		m.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
		m.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
		m.albedo_texture = star
		m.albedo_color = [Color(1.0, 0.95, 0.75), Color(1.0, 0.62, 0.22), Color(1.0, 0.38, 0.10, 0.8)][i]
		m.disable_receive_shadows = true
		q.material_override = m
		q.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		q.position = Vector3(0, 0, -0.015 - i * 0.035)
		_flash.add_child(q)
	# Forward tongues of flame: crossed non-billboarded quads aligned along -Z so they shoot down the barrel.
	var tmat := (_flash.get_child(1) as MeshInstance3D).material_override.duplicate() as StandardMaterial3D
	tmat.billboard_mode = BaseMaterial3D.BILLBOARD_DISABLED
	tmat.cull_mode = BaseMaterial3D.CULL_DISABLED
	tmat.albedo_texture = _soft_texture(true)
	var tm := QuadMesh.new()
	tm.size = Vector2(0.055, 0.24)
	for roll in [0.0, PI * 0.5]:
		var tongue := MeshInstance3D.new()
		tongue.mesh = tm
		tongue.material_override = tmat
		tongue.rotation = Vector3(-PI * 0.5, 0.0, roll)
		tongue.position.z = -0.11
		tongue.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		_flash.add_child(tongue)
	_flash.visible = false
	_flash_light = OmniLight3D.new()
	_flash_light.light_color = Color(1.0, 0.62, 0.30)
	_flash_light.light_energy = 0.0
	_flash_light.omni_range = 6.0
	_flash_light.shadow_enabled = false
	_flash_light.position = Vector3(0, 0, -0.05)
	_muzzle.add_child(_flash_light)
	# lingering wisp from the barrel when the gun is hot
	_wisp = GPUParticles3D.new()
	_wisp.name = "BarrelWisp"
	_wisp.amount = 26
	_wisp.lifetime = 2.2
	_wisp.local_coords = false
	_wisp.emitting = false
	_wisp.draw_pass_1 = _smoke_quad(0.05)
	_wisp.visibility_aabb = AABB(Vector3(-1, -0.5, -1), Vector3(2, 2, 2))
	var wm := ParticleProcessMaterial.new()
	wm.direction = Vector3(0, 1, 0)
	wm.spread = 12.0
	wm.initial_velocity_min = 0.06
	wm.initial_velocity_max = 0.14
	wm.gravity = Vector3(0.02, 0.10, 0.0)
	wm.damping_min = 0.1; wm.damping_max = 0.3
	wm.scale_min = 0.5; wm.scale_max = 1.0
	var wsc := CurveTexture.new(); wsc.curve = _curve([Vector2(0, 0.4), Vector2(1, 2.4)])
	wm.scale_curve = wsc
	var wgt := GradientTexture1D.new()
	wgt.gradient = _ramp([Color(0.85, 0.83, 0.80, 0.0), Color(0.85, 0.83, 0.80, 0.22), Color(0.8, 0.78, 0.76, 0.0)], [0.0, 0.15, 1.0])
	wm.color_ramp = wgt
	_wisp.process_material = wm
	_muzzle.add_child(_wisp)


## A soft key and rim that light only the viewmodel (render layer 20), so the gun and gloves
## still read in a pitch-black mine without brightening the world around them.
const VIEW_LAYER := 1 << 19

func _build_fill_light() -> void:
	# Underground the camera opens right up, and what flatters the gun at dusk would burn the ivory white.
	var cs := get_tree().current_scene
	var ch: int = int(cs.get("chapter")) if cs and cs.get("chapter") != null else 0
	var dim: float = {2: 0.34, 4: 0.34, 5: 0.34, 7: 0.5}.get(ch, 1.0)
	for gi in find_children("*", "GeometryInstance3D", true, false):
		(gi as GeometryInstance3D).layers = VIEW_LAYER   # its own layer only, so a light can leave it out
	var key := OmniLight3D.new()
	key.name = "ViewKey"
	key.light_cull_mask = VIEW_LAYER
	key.light_color = Color(1.0, 0.72, 0.48)
	key.light_energy = 0.10 * dim
	key.omni_range = 1.6
	key.omni_attenuation = 0.6
	key.position = Vector3(-0.45, 0.32, 0.25)
	key.shadow_enabled = false
	add_child(key)
	var rim := OmniLight3D.new()
	rim.name = "ViewRim"
	rim.light_cull_mask = VIEW_LAYER
	rim.light_color = Color(0.70, 0.80, 1.0)
	rim.light_energy = 0.09 * dim
	rim.omni_range = 1.2
	rim.omni_attenuation = 0.6
	rim.position = Vector3(0.45, 0.25, -0.65)
	rim.shadow_enabled = false
	add_child(rim)


func _build_audio() -> void:
	for i in 8:
		var p := AudioStreamPlayer.new()
		p.bus = "SFX"
		add_child(p)
		_players.append(p)


# ------------------------------------------------------------------ frame

func _process(delta: float) -> void:
	_t += delta
	delta = minf(delta, 0.05)
	_tick_sequence(delta)
	_tick_pose(delta)
	_apply_parts(delta)
	_shots_heat = maxf(0.0, _shots_heat - delta * 0.22)
	_wisp.emitting = _shots_heat > 0.45 and busy != "reload"
	if _flash_timer > 0.0:
		_flash_timer -= delta
		if _flash_timer <= 0.0 and _flash:
			_flash.visible = false
	if _flash_light.light_energy > 0.01:
		_flash_light.light_energy *= exp(-delta * 26.0)
	else:
		_flash_light.light_energy = 0.0
	look_delta = Vector2.ZERO


func _physics_process(_delta: float) -> void:
	_wall_tick = (_wall_tick + 1) % 3
	if _wall_tick != 0 or camera == null or not is_inside_tree():
		return
	var space := get_world_3d().direct_space_state
	var from := camera.global_position
	var q := PhysicsRayQueryParameters3D.create(from, from - camera.global_basis.z * 0.75)
	if collision_exclude:
		q.exclude = [collision_exclude.get_rid()]
	var hit := space.intersect_ray(q)
	if not hit.is_empty():
		_wall_target = clampf(1.0 - (from.distance_to(hit.position) - 0.28) / 0.45, 0.0, 1.0)
	else:
		_wall_target = 0.0


func _tick_pose(delta: float) -> void:
	var ads_target := 1.0 if want_ads and (busy == "" or busy == "recock") and not sprinting else 0.0
	ads = move_toward(ads, ads_target, delta * (5.5 * ColtKit.stat("aim") if ads_target > ads else 6.5))
	var s := ads * ads * (3.0 - 2.0 * ads)
	sprint_w = move_toward(sprint_w, 1.0 if sprinting and busy == "" and ads < 0.1 else 0.0, delta * 6.0)
	wall_w = move_toward(wall_w, _wall_target, delta * 4.5)

	# Springs: sway follows the mouse with lag, recoil snaps and settles.
	var sway_target := Vector3(clampf(look_delta.y * 0.0016, -0.09, 0.09), clampf(look_delta.x * 0.0016, -0.12, 0.12), clampf(-look_delta.x * 0.0009, -0.08, 0.08)) * (1.0 - s * 0.7)
	_sway_v += (sway_target - _sway) * 140.0 * delta - _sway_v * 15.0 * delta
	_sway += _sway_v * delta
	_rec_pv += -_rec_p * 260.0 * delta - _rec_pv * 19.0 * delta
	_rec_p += _rec_pv * delta
	_rec_rv += -_rec_r * 230.0 * delta - _rec_rv * 17.0 * delta
	_rec_r += _rec_rv * delta
	if grounded and not _was_grounded:
		_land_v -= 0.55
	_was_grounded = grounded
	_land_v += -_land * 180.0 * delta - _land_v * 14.0 * delta
	_land += _land_v * delta

	# Walk bob (a figure-eight) and idle breathing.
	var speed_n := clampf(move_speed / 5.2, 0.0, 1.6) if grounded else 0.0
	_bob_t += delta * (6.4 + speed_n * 3.2) * (1.0 if speed_n > 0.05 else 0.0)
	var bob_amt := speed_n * (1.0 - s * 0.75)
	var bob := Vector3(sin(_bob_t) * 0.007, -absf(cos(_bob_t)) * 0.009 + 0.004, 0.0) * bob_amt
	var bob_r := Vector3(absf(cos(_bob_t)) * 0.012, sin(_bob_t) * 0.010, sin(_bob_t) * 0.018) * bob_amt
	var breathe := Vector3(0.0, sin(_t * 1.55) * 0.0016, 0.0) * (1.0 - s * 0.6)
	var breathe_r := Vector3(sin(_t * 1.1) * 0.004, sin(_t * 0.7) * 0.003, 0.0) * (1.0 - s * 0.6)

	var base := _hip_pivot.interpolate_with(_ads_pivot, s)
	ride_sway = ride_sway.lerp(Vector3.ZERO, minf(1.0, delta * 6.0))
	var pos := bob + breathe + _rec_p + Vector3(0.0, _land, 0.0) - ride_sway * (1.0 - s * 0.85)
	var rot := _sway + bob_r + breathe_r + _rec_r
	# sprint: gun dips low, cants inward, and swings rhythmically
	var sprint_swing := Vector3(sin(_bob_t) * 0.022, absf(cos(_bob_t)) * -0.020, 0.0) * sprint_w
	pos += Vector3(-0.042, -0.062, 0.036) * sprint_w + sprint_swing
	rot += Vector3(deg_to_rad(-30), deg_to_rad(28), deg_to_rad(22)) * sprint_w
	# wall: pull back and tip the muzzle up
	pos += Vector3(-0.02, -0.03, 0.13) * wall_w
	rot += Vector3(deg_to_rad(38), deg_to_rad(12), 0.0) * wall_w
	# authored sequences
	pos += _seq_pos * _seq_w
	rot += _seq_rot * _seq_w
	# both hands wanted elsewhere: the Colt goes down to the holster and comes back up after
	_lay_by = maxf(0.0, _lay_by - delta)
	var away := not grip_r.is_empty() or stowed or _lay_by > 0.0
	if away != _was_away:
		_was_away = away
		_stow_sound(away)
	stow_w = move_toward(stow_w, 1.0 if not grip_r.is_empty() or stowed else (0.74 if away else 0.0), delta * 3.8)
	var sw := smoothstep(0.0, 1.0, stow_w)
	pos += Vector3(0.05, -0.42, 0.12) * sw
	rot += Vector3(deg_to_rad(-52), deg_to_rad(14), 0.0) * sw

	var off := Transform3D(Basis.from_euler(rot), pos)
	# Rotations happen about the grip, not the pivot's far-away origin.
	var grip := base * Vector3(0.0, -0.01, -0.02)
	var t := Transform3D(Basis(), grip) * off * Transform3D(Basis(), -grip)
	_gun.transform = t * base

	# Left hand: down out of frame at the hip, cupping the grip when aiming, scripted in sequences.
	if busy in ["", "recock", "whip", "draw", "inspect"]:
		var rest_basis := _left_support.global_basis
		_left_free.global_transform = Transform3D(rest_basis, global_transform * LEFT_REST)
		_left_free_w = move_toward(_left_free_w, 1.0 - s, delta * 5.0)
	var sup := _left_support.global_transform
	_left_mix.global_transform = sup.interpolate_with(_left_free.global_transform, clampf(_left_free_w, 0.0, 1.0))
	_ik.chains[0].slide = grip_r.size() == 3
	_ik.chains[1].slide = grip_l.size() == 3 or _reach_kind in ["pat", "brush"]
	for i in _sleeves.size():
		_sleeves[i].visible = _ik.chains[i].slide and _ik.chains[i].slid > 0.5
	_tick_grip_r()
	if not _tick_swig(delta):
		_tick_reach(delta)
		if grip_l.size() == 3 and busy != "reload" and busy != "fan":
			var sh := _skel.global_transform * _skel.get_bone_global_pose(_l_arm_bone).origin
			var fist := TonicSwig.fist_on(grip_l[0], grip_l[1], sh, global_basis)
			_left_mix.global_transform = _left_mix.global_transform.interpolate_with(fist, grip_l[2])


## A hand on something: [where the middle of the fist is, the way the bar runs through it towards the
## thumb, how firmly 0..1], in world space. Set every frame by whoever wants it; [] lets go.
var grip_l: Array = []
var grip_r: Array = []
var stowed := false             # the Colt in its holster and the right hand empty
var stow_w := 0.0
var _was_away := false

func _stow_sound(away: bool) -> void:
	var file := "res://audio/sfx/holster_%s.ogg" % ("in" if away else "out")
	var main := get_tree().current_scene
	if ResourceLoader.exists(file) and main and main.has_method("play_sfx_at"):
		main.play_sfx_at(load(file), global_position + Vector3(0.2, -0.6, 0), -13.0, randf_range(0.96, 1.04))
var _right_free: Node3D
var _sleeves: Array = []
var ride_sway := Vector3.ZERO   # what the saddle is doing under him
var _lay_by := 0.0              # s the Colt hangs at his side while the other hand is busy with something gentle

func _tick_grip_r() -> void:
	if _right_free == null:
		_right_free = Node3D.new()
		_right_free.name = "RightFree"
		add_child(_right_free)
	var hold := grip_r.size() == 3 and stow_w > 0.55
	_gun.visible = stow_w < 0.80
	_ik.reach_weight = 0.0 if stow_w > 0.5 else 1.0
	_ik.chains[0].target = _right_free if hold else _right_target
	if hold:
		# The right hand closed as it is on the Colt, that grip laid along the bar instead.
		var y := (grip_r[1] as Vector3).normalized()
		var sh := _skel.global_transform * _skel.get_bone_global_pose(_skel.find_bone("R_arm_024")).origin
		var rel := _right_target.transform          # wrist in the gun's space
		var bar := COLT_IN_ANCHOR.basis * COLT_BUTT_UP
		var q := Basis(ViewArmIK._arc(bar.normalized(), y))
		var hand := q * rel.basis
		var off := q * (rel.origin - COLT_IN_ANCHOR * COLT_BUTT)
		var fore := (hand * TonicSwig.FOREARM)
		var want := sh - (grip_r[0] as Vector3)
		fore = (off - y * off.dot(y)).normalized()
		want = (want - y * want.dot(y)).normalized()
		var turn := Basis(y, fore.signed_angle_to(want, y))
		var goal := Transform3D(turn * hand, (grip_r[0] as Vector3) + turn * off)
		_right_free.global_transform = _right_target.global_transform.interpolate_with(goal, float(grip_r[2]) * smoothstep(0.55, 0.95, stow_w))


## In the Colt's own space: the middle of the grip and the way it runs, butt to hammer.
const COLT_BUTT := Vector3(0.0, -0.045, 0.075)
const COLT_BUTT_UP := Vector3(0.0, 0.92, -0.38)


## Drops whatever the hands were doing with the gate, keeping every round that is already in.
func abort_reload() -> void:
	if busy == "reload":
		_abort_reload = true


## Two fingers to his lips for the whistle, in the camera's space.
const LIPS := Vector3(-0.004, -0.050, -0.128)

const REACH_OUT := 0.20       # s: hip to the thing
const REACH_HOLD := 0.16
const REACH_BACK := 0.34
const ARM_LENGTH := 0.60
var _reach_t := -1.0
var _reach_at := Vector3.ZERO    # world
var _reach_plain := Vector3.ZERO
var _reach_kind := ""            # take, push, pull, drink
var _held: Node3D
var _held_from := Transform3D.IDENTITY
var _held_grip := Vector3.ZERO   # where the hand holds the thing, in the thing's own space


## The free hand goes out to `at` and does something there: "take" closes on it, "push" leans on it,
## "pull" hauls it down. Never interrupts a reload.
func reach(at: Vector3, kind := "take") -> void:
	if busy in ["reload", "fan"] or is_instance_valid(_swig):
		return
	_drop_held()
	_reach_at = at
	_reach_kind = kind
	_reach_t = 0.0
	if kind in ["pat", "whistle", "brush", "feed"]:
		_lay_by = {"pat": 1.5, "whistle": 1.05, "brush": 3.0, "feed": 1.5}[kind]


## Picks a thing up: a copy of it travels to the hand and goes down to the pocket with it, while the
## caller removes the original. Things too big for a pocket only get the hand laid on them.
func take(source: Node3D) -> void:
	if source == null or not source.is_inside_tree():
		return
	var box := AABB()
	var first := true
	var inv := source.global_transform.affine_inverse()
	for mi in source.find_children("*", "MeshInstance3D", true, false):
		if (mi as MeshInstance3D).is_visible_in_tree() and (mi as MeshInstance3D).mesh:
			var b: AABB = (inv * (mi as MeshInstance3D).global_transform) * (mi as MeshInstance3D).get_aabb()
			box = b if first else box.merge(b)
			first = false
	if first:
		return
	var at := source.global_transform * box.get_center()
	reach(at, "take")
	if _reach_t != 0.0 or box.get_longest_axis_size() * source.global_basis.get_scale().x > 0.75:
		return
	hold(source.duplicate(0) as Node3D, source.global_transform, box)


func hold(copy: Node3D, from: Transform3D, box: AABB) -> void:
	for n in copy.find_children("*", "Node", true, false):
		if n is Light3D or n is GPUParticles3D or n is Label3D or n is CollisionObject3D or n is AudioStreamPlayer3D:
			n.free()
	copy.process_mode = Node.PROCESS_MODE_DISABLED
	copy.top_level = true
	add_child(copy)
	copy.global_transform = from
	_held = copy
	_held_from = from
	_held_grip = box.get_center()


## A swallow from the bottle (see TonicSwig), both hands busy until it is stowed.
func drink(bottle: Node3D) -> void:
	_drop_held()
	_reach_t = -1.0
	_reach_kind = ""
	if is_instance_valid(_swig):
		_swig.queue_free()
	_swig = TonicSwig.new()
	_swig.name = "Swig"
	_swig.top_level = true
	add_child(_swig)
	_swig.setup(bottle)


func knock_bottle() -> void:
	if is_instance_valid(_swig):
		_swig.knock()


var _swig: TonicSwig


func _tick_swig(delta: float) -> bool:
	if not is_instance_valid(_swig):
		return false
	var sh := _skel.global_transform * _skel.get_bone_global_pose(_l_arm_bone).origin
	var wrist = _swig.step(delta, global_transform, sh)
	if wrist == null or busy in ["reload", "fan"]:
		_swig.queue_free()
		_swig = null
		return false
	_set_left_shape("", 0.0)
	var w := smoothstep(0.0, 0.14, _swig.t) * (1.0 - smoothstep(TonicSwig.DONE - 0.12, TonicSwig.DONE, _swig.t))
	_left_mix.global_transform = _left_mix.global_transform.interpolate_with(wrist, w)
	return true


func _drop_held() -> void:
	if is_instance_valid(_held):
		_held.queue_free()
	_held = null


func _tick_reach(delta: float) -> void:
	if _reach_t < 0.0:
		return
	if busy == "reload" or busy == "fan":
		_reach_t = -1.0
		_drop_held()
		return
	_reach_t += delta
	var cam := global_transform
	var hold_s := {"push": 0.26, "pull": 0.62, "clasp": 9.0, "whistle": 0.72, "pat": 1.15, "brush": 2.6, "feed": 1.05}.get(_reach_kind, REACH_HOLD) as float
	var out := REACH_OUT
	var w := smoothstep(0.0, out, _reach_t) * (1.0 - smoothstep(out + hold_s, out + hold_s + REACH_BACK, _reach_t))
	var mid := clampf((_reach_t - out) / hold_s, 0.0, 1.0)
	var at := _reach_at
	# Kept inside the arm's length and in front of him, whatever the thing's real place.
	var p := cam.affine_inverse() * at
	p.z = minf(p.z, -0.30)
	var from := SHOULDERS + Vector3(-0.17, 0, 0)
	var d := p - from
	p = from + d.normalized() * minf(d.length(), ARM_LENGTH)
	p.x = clampf(p.x, -0.36, 0.10)
	p.y = clampf(p.y, -0.34, 0.12)
	_reach_plain = p
	if _reach_kind == "pull":
		p.y += 0.05 - 0.26 * smoothstep(0.1, 0.75, mid)
	elif _reach_kind == "push":
		p.z -= 0.07 * smoothstep(0.0, 0.8, mid)
	elif _reach_kind == "pat":          # three soft slaps and a stroke down
		var lift := absf(cos(minf(mid / 0.62, 1.0) * PI * 3.0)) * (1.0 - smoothstep(0.55, 0.65, mid))
		p += Vector3(-0.02, 0.05, 0.07) * lift + Vector3(-0.02, -0.10, 0.02) * smoothstep(0.66, 1.0, mid)
	elif _reach_kind == "brush":        # four long strokes back along the hide, lifting between
		var turn_ := fposmod(mid * 4.0, 1.0)
		var stroke := smoothstep(0.0, 0.62, turn_)
		var back := smoothstep(0.62, 1.0, turn_)
		p += Vector3(0.13, -0.10, 0.0) * (stroke - back) + Vector3(-0.05, 0.05, 0.05 * sin(back * PI))
	elif _reach_kind == "whistle":
		p = LIPS + Vector3(0, 0.002 * sin(mid * 40.0), 0)
	at = cam * p
	if _reach_kind in ["pat", "brush"]:        # right to the hide, however far he has to lean
		at = _reach_at + cam.basis * (p - _reach_plain)
	var pinch: bool = _reach_kind in ["take", "whistle", "brush", "feed"]
	_set_left_shape("load" if pinch else "eject", w)
	var goal := _left_for("load" if pinch else "eject", at, 0.0)
	_left_mix.global_transform = _left_mix.global_transform.interpolate_with(goal, w)
	if is_instance_valid(_held) and _reach_kind in ["brush", "feed"]:
		# Flat under the palm for the brush, on the flat of the hand for him to take.
		var hb := _left_mix.global_transform
		var tip2 := hb * (_poses["load"]["tip"] as Vector3)
		var flat_ := cam.basis if _reach_kind == "feed" else cam.basis * Basis(Vector3.RIGHT, PI * 0.5)
		_held.global_transform = Transform3D(flat_, tip2 + cam.basis * (Vector3(0.0, 0.0, -0.028) if _reach_kind == "brush" else Vector3(0.0, -0.020, -0.018)))
		_held.visible = w > 0.15 and not (_reach_kind == "feed" and mid > 0.7)
	elif is_instance_valid(_held):
		var tip := _left_mix.global_transform * (_poses["load"]["tip"] as Vector3)
		var k := smoothstep(0.0, out + 0.05, _reach_t)
		var size_k := lerpf(1.0, 0.72, k)
		var b := _held_from.basis.scaled(Vector3.ONE * size_k)
		var c := (_held_from * _held_grip).lerp(tip + cam.basis * Vector3(0.0, -0.015, -0.02), k)
		_held.global_transform = Transform3D(b, c - b * _held_grip)
	if _reach_t >= out + hold_s + REACH_BACK:
		_reach_t = -1.0
		_reach_kind = ""
		_drop_held()


func _apply_parts(delta: float) -> void:
	var k := 1.0 - exp(-delta * 38.0) if delta > 0.0 else 1.0
	_hammer_shown = lerpf(_hammer_shown, hammer, k)
	_cyl_shown = lerp_angle(_cyl_shown, cyl_angle, 1.0 - exp(-delta * 30.0) if delta > 0.0 else 1.0)
	trigger = move_toward(trigger, 0.0, delta * 6.0)
	(_parts["Hammer"] as Node3D).transform = (_parts["Hammer"].get_meta("rest") as Transform3D) * Transform3D(Basis(Vector3.RIGHT, _hammer_shown), Vector3.ZERO)
	(_parts["Trigger"] as Node3D).transform = (_parts["Trigger"].get_meta("rest") as Transform3D) * Transform3D(Basis(Vector3.RIGHT, -0.16 * trigger), Vector3.ZERO)
	(_parts["Cylinder"] as Node3D).transform = (_parts["Cylinder"].get_meta("rest") as Transform3D) * Transform3D(Basis(Vector3.BACK, -_cyl_shown), Vector3.ZERO)
	(_parts["LoadingGate"] as Node3D).transform = (_parts["LoadingGate"].get_meta("rest") as Transform3D) * Transform3D(Basis(Vector3.BACK, -1.70 * gate_open), Vector3.ZERO)
	var ej_rest := _parts["Ejector"].get_meta("rest") as Transform3D
	(_parts["Ejector"] as Node3D).transform = Transform3D(ej_rest.basis, ej_rest.origin + Vector3(0, 0, 0.030 * ejector))
	# right thumb rides the hammer spur while cocking; index finger squeezes
	if _ik:
		_thumb = lerpf(_thumb, 1.0 if busy == "recock" and _seq_t < 0.22 else 0.0, k)
		_ik.finger_offsets[_thumb_bone] = Quaternion(Vector3(0, 0, 1), 0.55 * _thumb)


# ------------------------------------------------------------------ sequences

func _start(what: String) -> void:
	busy = what
	_seq_t = 0.0
	match what:
		"fan":
			hammer = HAMMER_COCKED
		"draw":
			_play("draw")
		"whip":
			_play("whip", 0.9, 1.05)
			parry_window.emit(true)


func _tick_sequence(delta: float) -> void:
	if busy == "" and hammer < HAMMER_COCKED - 0.05:
		_start("recock")      # something cut the cocking short: never leave him a gun that won't fire
	if busy == "":
		_seq_w = move_toward(_seq_w, 0.0, delta * 6.0)
		_set_left_shape("", maxf(0.0, _left_pose_w - delta * 5.0))
		return
	var prev := _seq_t
	var speed := 1.0
	if busy == "recock":
		speed = ColtKit.stat("cock")
	elif busy == "fan":
		speed = ColtKit.stat("fan")
	elif busy == "reload":
		speed = ColtKit.stat("reload")
	_seq_t += delta * speed
	match busy:
		"recock": _seq_recock(prev)
		"reload": _seq_reload(prev, delta * speed)
		"fan": _seq_fan(prev)
		"inspect": _seq_inspect(prev)
		"whip": _seq_whip(prev)
		"draw": _seq_draw(prev)


func _crossed(prev: float, at: float) -> bool:
	return prev < at and _seq_t >= at


func _seq_recock(prev: float) -> void:
	# Thumb drags the hammer back while the gun is still rising out of recoil; the cylinder turns with it.
	if _crossed(prev, 0.12):
		hammer = HAMMER_COCKED
		cyl_angle += STEP
		_play("cock", 0.96, 1.04)
	_seq_w = 1.0
	var p := clampf(_seq_t / 0.34, 0.0, 1.0)
	var bump := sin(p * PI)
	_seq_pos = Vector3(0.004, 0.004, 0.0) * bump
	_seq_rot = Vector3(0.0, 0.0, deg_to_rad(9.0)) * bump
	if _seq_t >= 0.30:
		busy = ""


func _seq_fan(prev: float) -> void:
	# Left palm sweeps the hammer back again and again; each sweep fires the next chamber.
	var stroke := 0.15
	var n := int(_seq_t / stroke)
	var local := fmod(_seq_t, stroke) / stroke
	_seq_w = 1.0
	_seq_pos = Vector3(-0.015, -0.02, 0.015)
	_seq_rot = Vector3(deg_to_rad(-2), deg_to_rad(6), deg_to_rad(-6))
	_left_free_w = 1.0
	var spur := _gun.global_transform * (COLT_IN_ANCHOR * Vector3(0.0, 0.135, 0.06))
	var sweep_from := spur + global_basis * Vector3(-0.03, 0.10, 0.06)
	var sweep_to := spur + global_basis * Vector3(0.02, -0.03, 0.03)
	_set_left_shape("eject", 1.0)
	_left_free.global_transform = _left_for("eject", sweep_from.lerp(sweep_to, smoothstep(0.0, 0.55, local)), 0.0)
	if n != int(maxf(prev, 0.0) / stroke) or prev == 0.0:
		var j := _chamber_at(0.0)
		if live_count() == 0 or n >= 6:
			busy = ""
			hammer = HAMMER_COCKED
			return
		# the palm drops the hammer from cocked: cylinder turns, hammer falls on the next chamber
		if n > 0:
			cyl_angle += STEP
			j = _chamber_at(0.0)
		trigger = 1.0
		_hammer_shown = HAMMER_COCKED
		hammer = 0.0
		if chambers[j] == LIVE:
			chambers[j] = SPENT
			fired_kind = loads[j]
			_update_rounds()
			_discharge(4.2, 26)
		else:
			_play("dry", 0.95, 1.05)
		chambers_changed.emit(live_count())


func _seq_reload(prev: float, _delta: float) -> void:
	# Timeline: 0.00 roll the gun up, half-cock, open the gate (0.35)
	#           then for each chamber: eject if spent, load if empty, turn one click
	#           finally close the gate, full cock and roll back.
	var open_t := 0.36
	_seq_w = minf(1.0, _seq_w + _delta * 5.0)
	_seq_pos = Vector3(-0.065, 0.005, -0.07)
	_seq_rot = Vector3(deg_to_rad(12), deg_to_rad(8), deg_to_rad(46))
	if _crossed(prev, 0.12):
		hammer = HAMMER_HALF
		_play("half")
	if _crossed(prev, 0.24):
		gate_open = 1.0
		cyl_angle = _nearest_step(cyl_angle) + STEP * 0.5   # half-cock frees the cylinder; a chamber lines up with the gate
		_play("gate_open")
	if _seq_t < open_t:
		_left_free_w = move_toward(_left_free_w, 1.0, _delta * 4.0)
		_left_free.global_transform = _left_for("load", _gate_point() + global_basis * Vector3(-0.05, -0.08, 0.06), LOAD_TURN)
		_set_left_shape("load", minf(1.0, _seq_t / open_t))
		return
	# per-chamber work, driven by a small step machine stored in metadata
	var st: Dictionary = get_meta("reload_state", {})
	if st.is_empty():
		st = {"step": "next", "t": 0.0, "turns": 0}
	st["t"] = float(st["t"]) + _delta
	var j := _gate_chamber()
	var gate_world := _gate_point()
	match st["step"]:
		"next":
			var done := _want_n <= 0 if _want != "" else chambers.count(LIVE) == 6 or (chambers.count(SPENT) == 0 and not _reserve_peek()) or int(st["turns"]) >= 7
			if int(st["turns"]) >= 7:
				done = true
			if _abort_reload and live_count() > 0:
				done = true
			if done:
				st["step"] = "close"; st["t"] = 0.0
			elif chambers[j] == SPENT or _swap_out(j):
				st["step"] = "eject"; st["t"] = 0.0
				_play("eject", 0.95, 1.05)
			elif chambers[j] == EMPTY and _has_next():
				st["step"] = "load"; st["t"] = 0.0
			else:
				st["step"] = "turn"; st["t"] = 0.0
		"eject":
			var e := float(st["t"]) / 0.20
			ejector = sin(clampf(e, 0.0, 1.0) * PI)
			_left_free_w = 1.0
			_set_left_shape("eject", 1.0)
			var head := (_parts["Ejector"] as Node3D).global_transform * Vector3(0.0, 0.0, -0.035)
			_left_free.global_transform = _left_for("eject", head, LOAD_TURN)
			if e >= 0.45 and chambers[j] != EMPTY:
				if chambers[j] == LIVE:
					var o: Object = reserve_provider.get_object()
					if o and o.has_method("put_back"):
						o.call("put_back", loads[j])
				else:
					_spawn_casing(gate_world, j)
				chambers[j] = EMPTY
				_update_rounds()
				chambers_changed.emit(live_count())
			if e >= 1.0:
				ejector = 0.0
				st["step"] = "load" if _has_next() else "turn"
				st["t"] = 0.0
		"load":
			var l := float(st["t"]) / 0.30
			_left_free_w = 1.0
			_set_left_shape("load", 1.0)
			_dress_round(_hand_round, _want if _want != "" else "belt")
			var belt := global_transform * Vector3(-0.16, -0.26, -0.18)
			var hand_pos: Vector3
			if l < 0.45:
				hand_pos = belt.lerp(gate_world, smoothstep(0.0, 0.45, l))
			else:
				hand_pos = gate_world
			_hand_round.visible = l < 0.85
			_hand_round.global_transform = Transform3D(_gun.global_basis * COLT_IN_ANCHOR.basis, hand_pos + (_gun.global_basis * COLT_IN_ANCHOR.basis) * Vector3(0, 0, 0.03 * (1.0 - smoothstep(0.45, 0.85, l))))
			_left_free.global_transform = _left_for("load", hand_pos, LOAD_TURN)
			if l >= 0.85 and chambers[j] == EMPTY:
				if _take_next():
					chambers[j] = LIVE
					loads[j] = _want if _want != "" else "belt"
					if _want != "":
						_want_n -= 1
						if _first < 0:
							_first = j
					_play("insert", 0.95, 1.06)
					_update_rounds()
					chambers_changed.emit(live_count())
			if l >= 1.0:
				_hand_round.visible = false
				st["step"] = "turn"; st["t"] = 0.0
		"turn":
			if float(st["t"]) < 0.001:
				pass
			if float(st["t"]) >= 0.07:
				cyl_angle += STEP
				_play("click", 0.95, 1.08)
				st["turns"] = int(st["turns"]) + 1
				st["step"] = "next"; st["t"] = 0.0
		"close":
			var c := float(st["t"])
			_set_left_shape("", maxf(0.0, _left_pose_w - _delta * 5.0))
			_hand_round.visible = false
			if c >= 0.05 and gate_open > 0.5:
				gate_open = 0.0
				cyl_angle = _nearest_step(cyl_angle - STEP * 0.5)
				if _want not in ["", "belt"] and _first >= 0:
					# He turns the drum round to the first one he put in.
					cyl_angle += posmod(_chamber_at(0.0) - _first, 6) * STEP
					_play("spin", 1.2, 1.3)
				_play("gate_close")
			if c >= 0.22 and hammer < HAMMER_COCKED:
				hammer = HAMMER_COCKED
				_play("cock")
			_seq_w = clampf(1.0 - (c - 0.15) / 0.25, 0.0, 1.0)
			if c >= 0.40:
				remove_meta("reload_state")
				busy = ""
				_abort_reload = false
				_want = ""
				chambers_changed.emit(live_count())
				if _after != "":
					var then := _after
					_after = ""
					request_load(then)
				return
	set_meta("reload_state", st)


func _seq_inspect(prev: float) -> void:
	# Raise it, turn it to show the engraved left side, roll it to the gate side and spin the cylinder.
	var keys := [
		[0.0, Vector3.ZERO, Vector3.ZERO],
		[0.45, Vector3(-0.07, 0.05, 0.05), Vector3(deg_to_rad(10), deg_to_rad(55), deg_to_rad(-30))],
		[1.25, Vector3(-0.08, 0.055, 0.05), Vector3(deg_to_rad(14), deg_to_rad(62), deg_to_rad(-38))],
		[1.75, Vector3(-0.09, 0.04, 0.03), Vector3(deg_to_rad(20), deg_to_rad(18), deg_to_rad(70))],
		[2.75, Vector3(-0.09, 0.04, 0.03), Vector3(deg_to_rad(22), deg_to_rad(15), deg_to_rad(75))],
		[3.3, Vector3.ZERO, Vector3.ZERO],
	]
	_seq_w = 1.0
	var kp := _sample(keys, _seq_t)
	_seq_pos = kp[0]
	_seq_rot = kp[1]
	if _crossed(prev, 1.6):
		hammer = HAMMER_HALF
		gate_open = 1.0
		_play("half")
		_play("gate_open")
	if _seq_t > 1.85 and _seq_t < 2.55:
		cyl_angle += get_process_delta_time() * 22.0 * (1.0 - (_seq_t - 1.85) / 0.7)
	if _crossed(prev, 1.86):
		_play("spin")
	if _crossed(prev, 2.62):
		cyl_angle = _nearest_step(cyl_angle) + STEP * 0.5
	if _crossed(prev, 2.78):
		gate_open = 0.0
		cyl_angle = _nearest_step(cyl_angle - STEP * 0.5)
		_play("gate_close")
	if _crossed(prev, 2.95):
		hammer = HAMMER_COCKED
		_play("cock")
	if _seq_t >= 3.3:
		busy = ""


func _seq_whip(prev: float) -> void:
	# A short hard pistol-whip across the body; while the barrel sweeps, swings get turned aside.
	var keys := [
		[0.0, Vector3.ZERO, Vector3.ZERO],
		[0.09, Vector3(0.05, 0.03, 0.06), Vector3(deg_to_rad(18), deg_to_rad(-38), deg_to_rad(-25))],
		[0.22, Vector3(-0.16, 0.02, -0.10), Vector3(deg_to_rad(-6), deg_to_rad(52), deg_to_rad(48))],
		[0.34, Vector3(-0.14, 0.01, -0.08), Vector3(deg_to_rad(-4), deg_to_rad(46), deg_to_rad(42))],
		[0.62, Vector3.ZERO, Vector3.ZERO],
	]
	_seq_w = 1.0
	var kp := _sample(keys, _seq_t)
	_seq_pos = kp[0]
	_seq_rot = kp[1]
	if _crossed(prev, 0.16):
		struck.emit()
	if _crossed(prev, 0.40):
		parry_window.emit(false)
	if _seq_t >= 0.62:
		busy = ""


func _seq_draw(_prev: float) -> void:
	var keys := [
		[0.0, Vector3(0.05, -0.32, 0.12), Vector3(deg_to_rad(-70), deg_to_rad(10), deg_to_rad(30))],
		[0.32, Vector3(0.0, 0.012, -0.01), Vector3(deg_to_rad(4), 0.0, deg_to_rad(-4))],
		[0.55, Vector3.ZERO, Vector3.ZERO],
	]
	_seq_w = 1.0
	var kp := _sample(keys, _seq_t)
	_seq_pos = kp[0]
	_seq_rot = kp[1]
	if _seq_t >= 0.55:
		busy = ""


func _sample(keys: Array, t: float) -> Array:
	if t <= keys[0][0]:
		return [keys[0][1], keys[0][2]]
	for i in range(1, keys.size()):
		if t <= keys[i][0]:
			var a: Array = keys[i - 1]
			var b: Array = keys[i]
			var u := (t - float(a[0])) / maxf(0.0001, float(b[0]) - float(a[0]))
			u = u * u * (3.0 - 2.0 * u)
			return [(a[1] as Vector3).lerp(b[1], u), (a[2] as Vector3).lerp(b[2], u)]
	var last: Array = keys[keys.size() - 1]
	return [last[1], last[2]]


# ------------------------------------------------------------------ firing helpers

func _discharge(spread: float, damage: int) -> void:
	_play("shot", 0.97, 1.03, 0.0)
	_play("tail", 0.95, 1.05, -5.0)
	_kick(1.0)
	_shots_heat = minf(2.0, _shots_heat + 0.38)
	_flash.visible = true
	_flash.rotation.z = _rng.randf() * TAU
	for i in _flash.get_child_count():
		(_flash.get_child(i) as Node3D).scale = Vector3.ONE * _rng.randf_range(0.8, 1.25)
	_flash_light.light_energy = 2.8
	_flash_timer = 0.048
	_powder_smoke()
	_sparks()
	spread *= ColtKit.stat("spread")
	var harm := damage * ColtKit.stat("damage")
	if not chambers.has(LIVE):
		harm *= ColtKit.stat("last")
	damage = int(round(harm))
	discharged.emit(spread, damage)


func _kick(power: float) -> void:
	var a := (1.0 - ads * 0.45) * ColtKit.stat("recoil")
	_rec_pv += Vector3(_rng.randf_range(-0.05, 0.05), 0.12, 0.55) * power * a
	_rec_rv += Vector3(_rng.randf_range(9.5, 11.5), _rng.randf_range(-1.5, 1.5), _rng.randf_range(-2.5, 1.0)) * power * a


func _powder_smoke() -> void:
	# GPU particles: CPUParticles3D drew a not-yet-born particle as an opaque black quad.
	var p := GPUParticles3D.new()
	p.name = "PowderSmoke"
	p.amount = 16
	p.lifetime = 3.2
	p.one_shot = true
	p.explosiveness = 0.92
	p.local_coords = false
	p.draw_pass_1 = _smoke_quad(0.22)
	p.visibility_aabb = AABB(Vector3(-3, -2, -6), Vector3(6, 5, 8))
	var pm := ParticleProcessMaterial.new()
	pm.direction = Vector3(0, 0, -1)
	pm.spread = 16.0
	pm.initial_velocity_min = 1.2
	pm.initial_velocity_max = 4.5
	pm.damping_min = 3.2
	pm.damping_max = 5.0
	pm.gravity = Vector3(0.05, 0.22, 0.0)
	pm.angle_min = 0.0; pm.angle_max = 360.0
	pm.angular_velocity_min = -25.0; pm.angular_velocity_max = 25.0
	pm.scale_min = 0.6; pm.scale_max = 1.4
	var sc := CurveTexture.new()
	sc.curve = _curve([Vector2(0, 0.25), Vector2(0.25, 1.4), Vector2(1, 3.6)])
	pm.scale_curve = sc
	var gt := GradientTexture1D.new()
	# Grey, thin and wispy: stacked near-white puffs blew out to a solid blob under the bloom.
	gt.gradient = _ramp([Color(0.3, 0.29, 0.28, 0.0), Color(0.28, 0.27, 0.26, 0.2), Color(0.24, 0.23, 0.22, 0.09), Color(0.2, 0.2, 0.19, 0.0)], [0.0, 0.08, 0.45, 1.0])
	pm.color_ramp = gt
	p.process_material = pm
	get_tree().current_scene.add_child(p)
	p.global_transform = _muzzle.global_transform
	p.emitting = true
	p.finished.connect(p.queue_free)


func _sparks() -> void:
	if _spark_quad == null:
		_spark_quad = QuadMesh.new()
		_spark_quad.size = Vector2(0.006, 0.055)
		var m := StandardMaterial3D.new()
		m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		m.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
		m.albedo_texture = _soft_texture(true)
		m.cull_mode = BaseMaterial3D.CULL_DISABLED
		m.vertex_color_use_as_albedo = true
		m.disable_receive_shadows = true
		_spark_quad.material = m
	if _spark_pm == null:
		_spark_pm = ParticleProcessMaterial.new()
		_spark_pm.direction = Vector3(0, 0, -1)
		_spark_pm.spread = 22.0
		_spark_pm.gravity = Vector3(0, -4.5, 0)
		var gt := GradientTexture1D.new()
		gt.gradient = _ramp([Color(1, 0.85, 0.5, 1), Color(1, 0.45, 0.1, 0.0)], [0.0, 1.0])
		_spark_pm.color_ramp = gt
	var rider := collision_exclude as Node
	var horse: Object = rider.get("mount") if rider else null
	var carry := absf(float(horse.get("speed"))) if horse else 0.0   # from the saddle they leave at the horse's pace too
	_spark_pm.initial_velocity_min = 7.0 + carry
	_spark_pm.initial_velocity_max = 15.0 + carry
	var p := GPUParticles3D.new()
	p.transform_align = GPUParticles3D.TRANSFORM_ALIGN_Z_BILLBOARD_Y_TO_VELOCITY
	p.amount = 14
	p.lifetime = 0.22
	p.one_shot = true
	p.explosiveness = 1.0
	p.local_coords = false
	p.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	p.draw_pass_1 = _spark_quad
	p.process_material = _spark_pm
	get_tree().current_scene.add_child(p)
	p.global_transform = _muzzle.global_transform
	p.emitting = true
	p.finished.connect(p.queue_free)


func _spawn_casing(at: Vector3, _j: int) -> void:
	var body := RigidBody3D.new()
	body.name = "SpentCase"
	body.mass = 0.012
	body.collision_layer = 0
	body.set_collision_layer_value(8, true)
	body.collision_mask = 1
	body.contact_monitor = true
	body.max_contacts_reported = 2
	body.continuous_cd = true
	var shape := CollisionShape3D.new()
	var cs := CylinderShape3D.new()
	cs.radius = 0.0064
	cs.height = 0.033
	shape.shape = cs
	shape.rotation.x = PI * 0.5
	body.add_child(shape)
	var vis := _make_round()
	(vis.get_node("Bullet") as Node3D).visible = false
	(vis.get_node("Primer") as MeshInstance3D).material_override = _mat("primer_spent", Color(0.16, 0.12, 0.09), 0.6, 0.7)
	vis.position.z = 0.0165
	body.add_child(vis)
	var snd := AudioStreamPlayer3D.new()
	snd.bus = "SFX"
	snd.stream = BRASS_SFX[_rng.randi() % BRASS_SFX.size()]
	snd.unit_size = 1.2
	snd.max_db = -2.0
	body.add_child(snd)
	if collision_exclude:
		body.add_collision_exception_with(collision_exclude)
	get_tree().current_scene.add_child(body)
	var gb := _gun.global_basis * COLT_IN_ANCHOR.basis
	body.global_transform = Transform3D(gb, at)
	var back := gb.z
	var right := gb.x
	body.linear_velocity = (back * _rng.randf_range(0.8, 1.4) + right * _rng.randf_range(0.5, 1.0) + Vector3.UP * _rng.randf_range(0.2, 0.6))
	body.angular_velocity = Vector3(_rng.randf_range(-18, 18), _rng.randf_range(-8, 8), _rng.randf_range(-18, 18))
	var played := [false]
	body.body_entered.connect(func(_b):
		if not played[0] and is_instance_valid(snd):
			played[0] = true
			snd.play()
	)
	_casings.append(body)
	while _casings.size() > 24:
		var old = _casings.pop_front()  # untyped: its own timer may have freed it already
		if is_instance_valid(old):
			old.queue_free()
	get_tree().create_timer(14.0).timeout.connect(func(): if is_instance_valid(body): body.queue_free())


# ------------------------------------------------------------------ cylinder math

func _chamber_at(clock: float) -> int:
	# chamber whose angle (clockwise from top, seen from behind) is `clock`
	var j := int(round((clock - cyl_angle) / STEP))
	return posmod(j, 6)


func _gate_point() -> Vector3:
	var cyl_rest := _parts["Cylinder"].get_meta("rest") as Transform3D
	return _gun.global_transform * (COLT_IN_ANCHOR * (cyl_rest * Vector3(CHAMBER_R, 0.0, CYL_REAR_Z + 0.004)))


func _gate_chamber() -> int:
	return _chamber_at(PI * 0.5)


func _nearest_step(a: float) -> float:
	return round(a / STEP) * STEP


func _has_next() -> bool:
	return Cartridges.count(_want) > 0 if _want not in ["", "belt"] else _reserve_peek()


func _take_next() -> bool:
	if _want not in ["", "belt"]:
		if Cartridges.count(_want) <= 0:
			return false
		Cartridges.add(_want, -1)
		return true
	return reserve_provider.is_valid() and reserve_provider.call()


## The ball in the mouth of a case, for what kind of round it is.
func _dress_round(r: Node3D, kind: String) -> void:
	var b := r.get_node("Bullet") as MeshInstance3D
	match kind:
		"silver": b.material_override = _mat("ball_silver", Color(0.92, 0.93, 0.97), 1.0, 0.18)
		"salt": b.material_override = _mat("ball_salt", Color(0.86, 0.82, 0.74), 0.0, 0.9)
		"powder": b.material_override = _mat("ball_powder", Color(0.62, 0.12, 0.05), 0.3, 0.45)
		_: b.material_override = _mat("lead", Color(0.42, 0.42, 0.44), 0.55, 0.55)


func _reserve_peek() -> bool:
	if reserve_provider.is_valid():
		var o: Object = reserve_provider.get_object()
		if o and o.has_method("has_reserve"):
			return o.call("has_reserve")
	return false


# ------------------------------------------------------------------ audio and textures

const DEFAULT_FOLEY_DB := -10.5

func _play(key: String, pmin: float = 0.98, pmax: float = 1.02, vol: float = -999.0) -> void:
	var stream: AudioStream = SFX.get(key)
	if stream == null:
		return
	var db := vol if vol > -100.0 else (0.0 if key == "shot" else (-5.0 if key == "tail" else (-4.0 if key == "whip" else DEFAULT_FOLEY_DB)))
	for p in _players:
		if not p.playing:
			p.stream = stream
			p.pitch_scale = _rng.randf_range(pmin, pmax)
			p.volume_db = db
			p.play()
			return
	_players[0].stream = stream
	_players[0].pitch_scale = _rng.randf_range(pmin, pmax)
	_players[0].volume_db = db
	_players[0].play()


func _smoke_quad(size: float) -> QuadMesh:
	var q := QuadMesh.new()
	q.size = Vector2.ONE * size
	if not _materials.has("smoke"):
		var m := StandardMaterial3D.new()
		m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		m.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
		m.vertex_color_use_as_albedo = true
		m.albedo_texture = _soft_texture(false)
		m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		m.roughness = 1.0
		m.disable_receive_shadows = true
		m.proximity_fade_enabled = true
		m.proximity_fade_distance = 0.5
		m.disable_fog = true
		# Grey and thin even where the per-particle colour fade is not applied.
		m.albedo_color = Color(0.42, 0.4, 0.38, 0.35)
		_materials["smoke"] = m
	q.material = _materials["smoke"]
	return q


func _soft_texture(stretched: bool) -> Texture2D:
	var key := "soft_tex_%s" % stretched
	if _materials.has(key):
		return _materials[key]
	var n := 128
	var img := Image.create(n, n, false, Image.FORMAT_RGBA8)
	var noise := FastNoiseLite.new()
	noise.frequency = 0.045
	noise.fractal_octaves = 4
	for y in n:
		for x in n:
			var u := (x + 0.5) / n * 2.0 - 1.0
			var v := (y + 0.5) / n * 2.0 - 1.0
			if stretched:
				v *= 0.55
			var d := sqrt(u * u + v * v)
			var a := clampf(1.0 - d, 0.0, 1.0)
			a = a * a * (3.0 - 2.0 * a)
			var nz := noise.get_noise_2d(x, y) * 0.5 + 0.5
			a *= lerpf(0.55, 1.0, nz) if not stretched else 1.0
			img.set_pixel(x, y, Color(1, 1, 1, a))
	var tex := ImageTexture.create_from_image(img)
	_materials[key] = tex
	return tex


func _star_texture() -> Texture2D:
	var n := 128
	var img := Image.create(n, n, false, Image.FORMAT_RGBA8)
	for y in n:
		for x in n:
			var u := (x + 0.5) / n * 2.0 - 1.0
			var v := (y + 0.5) / n * 2.0 - 1.0
			var d := sqrt(u * u + v * v)
			var ang := atan2(v, u)
			var spikes := pow(absf(cos(ang * 3.0)), 18.0) * 0.8 + pow(absf(cos(ang * 2.5 + 0.7)), 30.0) * 0.5
			var core := exp(-d * d * 18.0)
			var a := clampf(core + spikes * clampf(1.0 - d, 0.0, 1.0) * clampf(1.0 - d * 1.15, 0.0, 1.0), 0.0, 1.0)
			img.set_pixel(x, y, Color(1, 1, 1, a))
	return ImageTexture.create_from_image(img)


func _curve(points: Array) -> Curve:
	var c := Curve.new()
	c.max_value = 4.0
	for p in points:
		c.add_point(p)
	return c


func _ramp(cols: Array, offs: Array) -> Gradient:
	var g := Gradient.new()
	g.set_offset(0, offs[0]); g.set_color(0, cols[0])
	g.set_offset(1, offs[offs.size() - 1]); g.set_color(1, cols[cols.size() - 1])
	for i in range(1, offs.size() - 1):
		g.add_point(offs[i], cols[i])
	return g


## What is fitted at the bench, on the gun in his hand. Mara's present turns it silver the same way.
func refit() -> void:
	ColtKit.dress(_colt)
	_sight_in()


## Whatever sight is on it, its tip stands exactly where the shot goes.
func _sight_in() -> void:
	var tip := ColtKit.sight_tip(_colt)
	_ads_pivot = Transform3D(Basis(), Vector3(-tip.x, -tip.y, -0.315)) * COLT_IN_ANCHOR.affine_inverse()


func wear_finish() -> void:
	Journal.keep_colt()
	ColtKit.fit("finish", "winter")
