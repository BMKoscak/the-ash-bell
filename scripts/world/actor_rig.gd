class_name ActorRig
extends RefCounted
## Loads rigged Sketchfab characters (Character Creator "CC_Base_*" skeletons), scales them to a
## real height, and copies animations between them as deltas from each skeleton's rest pose.

const SK := "res://assets/models/sk/"
static var _cache := {}
static var _donors := {}


## retarget(), but each (donor, animation, target file) is computed once and shared.
static func retarget_cached(donor_file: String, anim_name: String, target: Node3D, target_file: String, new_name: String) -> bool:
	var key := "%s|%s|%s" % [donor_file, anim_name, target_file]
	if not _cache.has(key):
		# Conversions are saved ahead of time (tools/bake_anims.sh): doing them live froze the game for seconds.
		var baked := "res://assets/anim/baked/%s.res" % key.md5_text()
		if ResourceLoader.exists(baked) and not OS.has_environment("ASHBELL_BAKE"):
			_cache[key] = load(baked)
			return _give_anim(target, _cache[key], new_name)
		if OS.has_environment("ASHBELL_MISS"):      # tests note what still has to be converted live
			print("UNBAKED|", key)
		if not _donors.has(donor_file):
			_donors[donor_file] = load_character(donor_file, 1.9)
		var scratch := load_character(target_file, 1.8)
		if not retarget(_donors[donor_file], anim_name, scratch, new_name):
			scratch.free()
			return false
		_cache[key] = player_of(scratch).get_animation(new_name)
		scratch.free()
		if OS.has_environment("ASHBELL_BAKE"):
			ResourceSaver.save(_cache[key], OS.get_environment("ASHBELL_BAKE") + "/%s.res" % key.md5_text(), ResourceSaver.FLAG_COMPRESS)
	return _give_anim(target, _cache[key], new_name)


static func _give_anim(target: Node3D, a: Animation, new_name: String) -> bool:
	var ap := player_of(target)
	if ap == null:
		ap = AnimationPlayer.new()
		ap.name = "AnimationPlayer"
		target.get_child(0).add_child(ap)
	var lib: AnimationLibrary
	if ap.has_animation_library(""):
		lib = ap.get_animation_library("")
	else:
		lib = AnimationLibrary.new()
		ap.add_animation_library("", lib)
	lib.add_animation(new_name, a)
	return true


## Instances a character so that its feet sit at y = 0 and its head top is about `height` metres.
static func load_character(file: String, height: float) -> Node3D:
	var wrapper := Node3D.new()
	wrapper.name = file.get_basename()
	var model := (load(file if file.begins_with("res://") else SK + file) as PackedScene).instantiate() as Node3D
	wrapper.add_child(model)
	var sk := skeleton_of(wrapper)
	if sk:
		var head := find_bone(sk, "CC_Base_Head")
		var to_model := model.transform.inverse() * _relative_transform(model, sk)
		var head_y := (to_model * sk.get_bone_global_rest(head)).origin.y if head >= 0 else 1.0
		var foot := find_bone(sk, "CC_Base_L_Foot")
		var foot_y := (to_model * sk.get_bone_global_rest(foot)).origin.y if foot >= 0 else 0.0
		# Ankle to base-of-skull spans about 85 % of standing height; ankles sit ~4.5 % up.
		var span := maxf(head_y - foot_y, 0.001)
		var s := height * 0.855 / span
		model.scale *= s
		model.position.y = -(foot_y - 0.045 * span / 0.855) * s
	if file.ends_with("actors/mara.glb"):
		# Sun-dulled brown over the scan's salon copper, and matte skin that a lamp can't blow out.
		for mi in wrapper.find_children("*", "MeshInstance3D", true, false):
			for si in (mi as MeshInstance3D).mesh.get_surface_count():
				var src := (mi as MeshInstance3D).mesh.surface_get_material(si) as BaseMaterial3D
				if src and (src.resource_name == "mara_hair" or src.resource_name == "Body"):
					var d := src.duplicate() as BaseMaterial3D
					d.albedo_color = Color(0.36, 0.33, 0.32) if src.resource_name == "mara_hair" else Color(0.78, 0.74, 0.72)
					d.roughness = 0.75
					d.metallic = 0.0
					(mi as MeshInstance3D).set_surface_override_material(si, d)
	if "tripo/" in file:
		# Tripo Mixamo exports face +X in rest pose; align to +Z before retargeting.
		model.rotation.y = -PI * 0.5
	return wrapper


static func skeleton_of(n: Node) -> Skeleton3D:
	var found := n.find_children("*", "Skeleton3D", true, false)
	return found[0] as Skeleton3D if found.size() > 0 else null


static func player_of(n: Node) -> AnimationPlayer:
	return n.find_child("AnimationPlayer", true, false) as AnimationPlayer


## Bone names from Sketchfab carry a numeric suffix ("CC_Base_Hip_73"); match on the stem.
static func stem(bone: String) -> String:
	var i := bone.rfind("_")
	if i > 0 and bone.substr(i + 1).is_valid_int():
		return bone.substr(0, i)
	return bone


## Mixamo bone names mapped onto the Character Creator names this file works in.
const MIXAMO := {
	"Hips": "CC_Base_Hip", "Spine": "CC_Base_Waist", "Spine1": "CC_Base_Spine01", "Spine2": "CC_Base_Spine02",
	"Neck": "CC_Base_NeckTwist01", "Head": "CC_Base_Head",
	"LeftShoulder": "CC_Base_L_Clavicle", "LeftArm": "CC_Base_L_Upperarm", "LeftForeArm": "CC_Base_L_Forearm", "LeftHand": "CC_Base_L_Hand",
	"RightShoulder": "CC_Base_R_Clavicle", "RightArm": "CC_Base_R_Upperarm", "RightForeArm": "CC_Base_R_Forearm", "RightHand": "CC_Base_R_Hand",
	"LeftUpLeg": "CC_Base_L_Thigh", "LeftLeg": "CC_Base_L_Calf", "LeftFoot": "CC_Base_L_Foot", "LeftToeBase": "CC_Base_L_ToeBase",
	"RightUpLeg": "CC_Base_R_Thigh", "RightLeg": "CC_Base_R_Calf", "RightFoot": "CC_Base_R_Foot", "RightToeBase": "CC_Base_R_ToeBase",
}


## Quaternius Universal Animation Library rigs: UAL1 is Rigify ("DEF-*"), UAL2 is UE-style.
const RIGIFY := {
	"DEF-hips": "CC_Base_Hip", "DEF-spine.001": "CC_Base_Waist", "DEF-spine.002": "CC_Base_Spine01", "DEF-spine.003": "CC_Base_Spine02",
	"DEF-neck": "CC_Base_NeckTwist01", "DEF-head": "CC_Base_Head",
}
const UE := {
	"pelvis": "CC_Base_Hip", "spine_01": "CC_Base_Waist", "spine_02": "CC_Base_Spine01", "spine_03": "CC_Base_Spine02",
	"neck_01": "CC_Base_NeckTwist01", "Head": "CC_Base_Head",
}
const LIMB_RIGIFY := {"shoulder": "Clavicle", "upper_arm": "Upperarm", "forearm": "Forearm", "hand": "Hand",
	"thigh": "Thigh", "shin": "Calf", "foot": "Foot", "toe": "ToeBase", "f_index.01": "Index1", "f_pinky.01": "Pinky1"}
const LIMB_UE := {"clavicle": "Clavicle", "upperarm": "Upperarm", "lowerarm": "Forearm", "hand": "Hand",
	"thigh": "Thigh", "calf": "Calf", "foot": "Foot", "ball": "ToeBase", "index_01": "Index1", "pinky_01": "Pinky1"}


## A bone's rig-independent name: suffix stripped, Mixamo / Rigify / UE names translated.
static func canon(bone: String) -> String:
	if RIGIFY.has(bone):
		return RIGIFY[bone]
	if UE.has(bone):
		return UE[bone]
	if bone.begins_with("DEF-") and (bone.ends_with(".L") or bone.ends_with(".R")):
		var part := bone.substr(4, bone.length() - 6)
		if LIMB_RIGIFY.has(part):
			return "CC_Base_%s_%s" % [bone.right(1), LIMB_RIGIFY[part]]
	if bone.ends_with("_l") or bone.ends_with("_r"):
		var part := bone.substr(0, bone.length() - 2)
		if LIMB_UE.has(part):
			return "CC_Base_%s_%s" % [bone.right(1).to_upper(), LIMB_UE[part]]
	var s := stem(bone)
	for prefix in ["mixamorig_", "mixamorig:"]:
		if s.begins_with(prefix):
			var k := s.substr(prefix.length())
			return MIXAMO.get(k, "mixamo_" + k)
	return s


static func find_bone(sk: Skeleton3D, stem_name: String) -> int:
	for i in sk.get_bone_count():
		if canon(sk.get_bone_name(i)) == stem_name:
			return i
	return -1


## Copies `anim_name` from `source` (a loaded character) onto `target`, adding it to the target's
## AnimationPlayer under `new_name`. Works in model space: each target bone is first turned so it
## points the way the matching source bone points at rest (T-pose vs A-pose), then follows the
## source bone's world-space rotation away from rest. Sampled at 30 fps; rotations only.
static func retarget(source: Node3D, anim_name: String, target: Node3D, new_name: String) -> bool:
	var src_sk := skeleton_of(source)
	var src_ap := player_of(source)
	var dst_sk := skeleton_of(target)
	var dst_ap := player_of(target)
	if not (src_sk and src_ap and dst_sk and src_ap.has_animation(anim_name)):
		return false
	if dst_ap == null:
		dst_ap = AnimationPlayer.new()
		dst_ap.name = "AnimationPlayer"
		target.get_child(0).add_child(dst_ap)
	var src := src_ap.get_animation(anim_name)
	var src_m := _relative_transform(source.get_child(0), src_sk).basis.get_rotation_quaternion()
	var dst_m := _relative_transform(target.get_child(0), dst_sk).basis.get_rotation_quaternion()
	# Source rotation tracks by bone.
	var src_track := {}
	for t in src.get_track_count():
		if src.track_get_type(t) == Animation.TYPE_ROTATION_3D:
			var bn := src_sk.find_bone(String(src.track_get_path(t).get_concatenated_subnames()))
			if bn >= 0:
				src_track[bn] = t
	var src_by_stem := {}
	for i in src_sk.get_bone_count():
		src_by_stem[canon(src_sk.get_bone_name(i))] = i
	# Map target bones to source bones; precompute rest world rotations and the T/A correction.
	var src_rest_w := _world_rest(src_sk, src_m)
	var dst_rest_w := _world_rest(dst_sk, dst_m)
	var map := {}
	var corr := {}
	for i in dst_sk.get_bone_count():
		var key := canon(dst_sk.get_bone_name(i))
		if not src_by_stem.has(key):
			continue
		var sb: int = src_by_stem[key]
		map[i] = sb
		var c := Quaternion.IDENTITY
		var dc := _first_mapped_child(dst_sk, i, src_by_stem)
		var limb := false
		for part in ["Clavicle", "Upperarm", "Forearm", "Thigh", "Calf", "Foot"]:
			if key.ends_with(part):
				limb = true
		if dc >= 0 and limb:
			var sc: int = src_by_stem[canon(dst_sk.get_bone_name(dc))]
			var dd := _rest_dir(dst_sk, i, dc, dst_m)
			var sd := _rest_dir(src_sk, sb, sc, src_m)
			if dd.length() > 0.0001 and sd.length() > 0.0001:
				c = Quaternion(dd.normalized(), sd.normalized())
				# Forearms also need their roll matched, or palms turn out/up: aim the
				# across-the-knuckles line (index base to pinky base) the same way in both rigs.
				if key.ends_with("Forearm"):
					var side := "L" if "_L_" in key else "R"
					var dk := _knuckles(dst_sk, side, dst_m)
					var sk2 := _knuckles(src_sk, side, src_m)
					if dk.length() > 0.0001 and sk2.length() > 0.0001:
						c = _frame(sd.normalized(), sk2) * _frame(dd.normalized(), dk).inverse()
		# Twist and share helpers carry much of a limb's skin: turn them with their limb.
		# Hands and toes have no reliable child to aim by: they ride on their limb's correction,
		# otherwise a T-pose hand stays pointing out sideways while the arm hangs (flared "duck" hands).
		var parent := dst_sk.get_bone_parent(i)
		if ("Twist" in key or "Share" in key or key.ends_with("Hand") or key.ends_with("ToeBase")) and corr.has(parent):
			c = corr[parent]
		corr[i] = c
	var out := Animation.new()
	out.length = src.length
	out.loop_mode = Animation.LOOP_LINEAR
	for once in ["Death", "Hit_", "Scratch", "LayToIdle", "Shoot", "Reload", "Punch", "Melee", "Throw", "Jump", "Enter", "Exit", "Knockback"]:
		if once in anim_name:
			out.loop_mode = Animation.LOOP_NONE
	var root_node := dst_ap.get_node(dst_ap.root_node)
	var sk_path := String(root_node.get_path_to(dst_sk))
	var tracks := {}
	for i in map:
		var nt := out.add_track(Animation.TYPE_ROTATION_3D)
		out.track_set_path(nt, NodePath(sk_path + ":" + dst_sk.get_bone_name(i)))
		tracks[i] = nt
	# Hip translation (rises, falls, bob), scaled by the ratio of hip heights.
	var src_hip := src_by_stem.get("CC_Base_Hip", -1) as int
	var dst_hip := find_bone(dst_sk, "CC_Base_Hip")
	var src_hip_track := -1
	if src_hip >= 0 and dst_hip >= 0:
		for t in src.get_track_count():
			if src.track_get_type(t) == Animation.TYPE_POSITION_3D and src_sk.find_bone(String(src.track_get_path(t).get_concatenated_subnames())) == src_hip:
				src_hip_track = t
	var hip_pos_track := -1
	var hip_ratio := 1.0
	if src_hip_track >= 0:
		var sh := absf((src_m * src_sk.get_bone_global_rest(src_hip).origin).y)
		var dh := absf((dst_m * dst_sk.get_bone_global_rest(dst_hip).origin).y)
		if sh > 0.0001 and dh > 0.0001:
			hip_ratio = dh / sh
			hip_pos_track = out.add_track(Animation.TYPE_POSITION_3D)
			out.track_set_path(hip_pos_track, NodePath(sk_path + ":" + dst_sk.get_bone_name(dst_hip)))
	var frames := maxi(2, int(ceil(src.length * 30.0)) + 1)
	for f in frames:
		var time := minf(src.length, float(f) / 30.0)
		# Source pose in model space.
		var sw: Array[Quaternion] = []
		sw.resize(src_sk.get_bone_count())
		for b in src_sk.get_bone_count():
			var local := src_sk.get_bone_rest(b).basis.get_rotation_quaternion()
			if src_track.has(b):
				local = src.rotation_track_interpolate(src_track[b], time)
			var parent := src_sk.get_bone_parent(b)
			sw[b] = (sw[parent] if parent >= 0 else src_m) * local
		# Target pose in model space, parents first (bone order is parent-before-child).
		var dw: Array[Quaternion] = []
		dw.resize(dst_sk.get_bone_count())
		for b in dst_sk.get_bone_count():
			var parent := dst_sk.get_bone_parent(b)
			var pw: Quaternion = dw[parent] if parent >= 0 else dst_m
			var world: Quaternion
			if map.has(b):
				var sb: int = map[b]
				var delta: Quaternion = sw[sb] * src_rest_w[sb].inverse()
				world = delta * corr[b] * dst_rest_w[b]
				out.rotation_track_insert_key(tracks[b], time, (pw.inverse() * world).normalized())
			else:
				world = pw * dst_sk.get_bone_rest(b).basis.get_rotation_quaternion()
			dw[b] = world
		if hip_pos_track >= 0:
			var sp := src_sk.get_bone_parent(src_hip)
			var dp := dst_sk.get_bone_parent(dst_hip)
			var spw: Quaternion = sw[sp] if sp >= 0 else src_m
			var dpw: Quaternion = dw[dp] if dp >= 0 else dst_m
			var p := src.position_track_interpolate(src_hip_track, time)
			var model_delta := spw * (p - src_sk.get_bone_rest(src_hip).origin) * hip_ratio
			var dst_scale := dst_sk.get_bone_global_rest(dst_hip).origin.length() / maxf((dst_m * dst_sk.get_bone_global_rest(dst_hip).origin).length(), 0.0001)
			out.position_track_insert_key(hip_pos_track, time, dst_sk.get_bone_rest(dst_hip).origin + dpw.inverse() * model_delta * dst_scale)
	var lib: AnimationLibrary
	if dst_ap.has_animation_library(""):
		lib = dst_ap.get_animation_library("")
	else:
		lib = AnimationLibrary.new()
		dst_ap.add_animation_library("", lib)
	lib.add_animation(new_name, out)
	return true


## Model-space rest vector from the index finger's base to the pinky's base (zero if not found).
static func _knuckles(sk: Skeleton3D, side: String, base: Quaternion) -> Vector3:
	var long := "Left" if side == "L" else "Right"
	var idx := -1
	var pky := -1
	for i in sk.get_bone_count():
		var k := canon(sk.get_bone_name(i))
		if k == "CC_Base_%s_Index1" % side or k == "mixamo_%sHandIndex1" % long:
			idx = i
		elif k == "CC_Base_%s_Pinky1" % side or k == "mixamo_%sHandPinky1" % long:
			pky = i
	if idx < 0 or pky < 0:
		return Vector3.ZERO
	return base * (sk.get_bone_global_rest(pky).origin - sk.get_bone_global_rest(idx).origin)


## Rotation whose basis has `primary` as Y and `secondary` (made orthogonal) as X.
static func _frame(primary: Vector3, secondary: Vector3) -> Quaternion:
	var y := primary.normalized()
	var z := secondary.cross(y).normalized()
	var x := y.cross(z).normalized()
	return Basis(x, y, z).get_rotation_quaternion()


static func _world_rest(sk: Skeleton3D, base: Quaternion) -> Array[Quaternion]:
	var w: Array[Quaternion] = []
	w.resize(sk.get_bone_count())
	for b in sk.get_bone_count():
		var parent := sk.get_bone_parent(b)
		w[b] = (w[parent] if parent >= 0 else base) * sk.get_bone_rest(b).basis.get_rotation_quaternion()
	return w


static func _rest_dir(sk: Skeleton3D, bone: int, child: int, base: Quaternion) -> Vector3:
	var a := sk.get_bone_global_rest(bone).origin
	var c := sk.get_bone_global_rest(child).origin
	return base * (c - a)


static func _first_mapped_child(sk: Skeleton3D, bone: int, src_by_stem: Dictionary) -> int:
	for c in sk.get_bone_children(bone):
		var key := canon(sk.get_bone_name(c))
		# Prefer the limb chain over twist/share helper bones.
		if src_by_stem.has(key) and not ("Twist" in key or "Share" in key or "Breast" in key):
			return c
	return -1


static func _relative_transform(from: Node3D, to: Node3D) -> Transform3D:
	var t := Transform3D.IDENTITY
	var n: Node = to
	while n and n != from.get_parent():
		if n is Node3D:
			t = (n as Node3D).transform * t
		n = n.get_parent()
	return t
