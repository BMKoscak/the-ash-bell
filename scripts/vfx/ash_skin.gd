class_name AshSkin
extends RefCounted
## What a body of the dead looks like: its meshes and materials are remade once per model so bullets
## can mark them (see shaders/ash_body.gdshaderinc), then shared by everyone who wears that body.
## An AshSkin is one body's own marks: holes, stumps, the fire going through him.

const SOLID := preload("res://shaders/ash_body.gdshader")
const THIN := preload("res://shaders/ash_body_alpha.gdshader")
const TALL := 1.6                   # bind-pose height of the base of the skull, whoever he is
const HOLES := 5

static var _meshes := {}            # [mesh, place] -> the same mesh knowing its bind pose
static var _mats := {}              # source material -> ours
static var _noise: Texture2D

var meshes: Array[MeshInstance3D] = []
var bind := {}                      # bone index -> its joint in the bind pose, in the body's own metres
var ember := Color(1.0, 0.36, 0.08)
var cold := false                   # living people: they go to grey ash, without fire
var charred := 0.0
var _holes: Array[Vector4] = []
var _heat: Array[float] = []
var _cuts: Array = []
var _stump := 0.0
var _blow := Vector4(0, 1, 0, 0)
var _burn := 0.0
var _salt := 0.0
var _seed := 0.0
var _hot := false                   # something still has to be cooled every frame


func _init(model: Node3D, sk: Skeleton3D, burnt_already := 0.0, seed := 0.0) -> void:
	_seed = seed
	charred = burnt_already
	for i in HOLES:
		_holes.append(Vector4(0, -9, 0, 0))
		_heat.append(0.0)
	if sk == null:
		return
	var all: Array[MeshInstance3D] = []
	for n in model.find_children("*", "MeshInstance3D", true, false):
		var mi := n as MeshInstance3D
		if mi.mesh and mi.skin and mi.get_node_or_null(mi.skeleton) == sk:
			all.append(mi)
	if all.is_empty():
		return
	# The mesh with the most joints says where every joint was; the rest are laid over it.
	all.sort_custom(func(a, b): return a.skin.get_bind_count() > b.skin.get_bind_count())
	var head := ActorRig.find_bone(sk, "CC_Base_Head")
	var hip := ActorRig.find_bone(sk, "CC_Base_Hip")
	var foot := ActorRig.find_bone(sk, "CC_Base_L_Foot")
	var to_model := model.global_transform.affine_inverse() * sk.global_transform if model.is_inside_tree() else ActorRig._relative_transform(model, sk)
	var first := _binds(all[0], sk)
	if not first.has(hip) or not first.has(head):
		return
	var lay: Transform3D = to_model * sk.get_bone_global_rest(hip) * (first[hip] as Transform3D)
	var top: float = (lay * (first[head] as Transform3D).affine_inverse().origin).y
	var sole: float = (lay * (first[foot] as Transform3D).affine_inverse().origin).y - 0.08 if first.has(foot) else 0.0
	var s := TALL / maxf(top - sole, 0.01)
	lay = Transform3D(Basis.from_scale(Vector3.ONE * s), Vector3(0, -sole * s, 0)) * lay
	for b in first:
		bind[b] = lay * (first[b] as Transform3D).affine_inverse()
	for mi in all:
		var own := _binds(mi, sk)
		var place := Transform3D.IDENTITY
		for b in own:
			if bind.has(b):
				place = (bind[b] as Transform3D) * (own[b] as Transform3D)
				break
		_remake(mi, place)
		meshes.append(mi)
	_push_all()


static func _binds(mi: MeshInstance3D, sk: Skeleton3D) -> Dictionary:
	var out := {}
	for i in mi.skin.get_bind_count():
		var b := mi.skin.get_bind_bone(i)
		if b < 0:
			b = sk.find_bone(mi.skin.get_bind_name(i))
		if b >= 0:
			out[b] = mi.skin.get_bind_pose(i)
	return out


static func _remake(mi: MeshInstance3D, place: Transform3D) -> void:
	var worn: Array[Material] = []
	for i in mi.mesh.get_surface_count():
		worn.append(mi.get_active_material(i))
	var key := [mi.mesh, mi.name]
	if not _meshes.has(key):
		_meshes[key] = _with_bind(mi.mesh as ArrayMesh, place)
	mi.mesh = _meshes[key]
	mi.material_overlay = null
	for i in worn.size():
		mi.set_surface_override_material(i, material(worn[i]))


static func _with_bind(src: ArrayMesh, place: Transform3D) -> Mesh:
	if src == null or src.get_blend_shape_count() > 0:
		return src
	var out := ArrayMesh.new()
	for i in src.get_surface_count():
		var a := src.surface_get_arrays(i)
		var v: PackedVector3Array = place * (a[Mesh.ARRAY_VERTEX] as PackedVector3Array)
		a[Mesh.ARRAY_CUSTOM0] = v.to_byte_array().to_float32_array()
		var flags := Mesh.ARRAY_CUSTOM_RGB_FLOAT << Mesh.ARRAY_FORMAT_CUSTOM0_SHIFT
		if (src.surface_get_format(i) & Mesh.ARRAY_FLAG_USE_8_BONE_WEIGHTS) != 0:
			flags |= Mesh.ARRAY_FLAG_USE_8_BONE_WEIGHTS
		var lods := {}
		var raw := RenderingServer.mesh_get_surface(src.get_rid(), i)
		var wide := v.size() > 65535
		for l in raw.get("lods", []):
			var bytes: PackedByteArray = l.index_data
			var idx := PackedInt32Array()
			if wide:
				idx = bytes.to_int32_array()
			else:
				idx.resize(bytes.size() / 2)
				for k in idx.size():
					idx[k] = bytes.decode_u16(k * 2)
			lods[float(l.edge_length)] = idx
		out.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a, [], lods, flags)
		out.surface_set_material(i, src.surface_get_material(i))
		out.surface_set_name(i, src.surface_get_name(i))
	return out


## Our version of a plain material. Anything with its own shader, or laid on by triplanar, is left be.
static func material(src: Material) -> Material:
	var m := src as BaseMaterial3D
	if m == null or m.uv1_triplanar:
		return src
	if _mats.has(m):
		return _mats[m]
	var out := ShaderMaterial.new()
	var thin: bool = m.transparency in [BaseMaterial3D.TRANSPARENCY_ALPHA, BaseMaterial3D.TRANSPARENCY_ALPHA_DEPTH_PRE_PASS]
	out.shader = THIN if thin else SOLID
	out.resource_name = m.resource_name
	out.set_shader_parameter("albedo", m.albedo_color)
	out.set_shader_parameter("tex_albedo", m.albedo_texture)
	if m.normal_enabled and m.normal_texture:
		out.set_shader_parameter("tex_normal", m.normal_texture)
		out.set_shader_parameter("normal_scale", m.normal_scale)
	out.set_shader_parameter("tex_rough", m.roughness_texture)
	out.set_shader_parameter("rough_channel", _channel(m.roughness_texture_channel))
	out.set_shader_parameter("roughness", m.roughness)
	out.set_shader_parameter("tex_metal", m.metallic_texture)
	out.set_shader_parameter("metal_channel", _channel(m.metallic_texture_channel))
	out.set_shader_parameter("metallic", m.metallic)
	out.set_shader_parameter("specular", m.metallic_specular)
	out.set_shader_parameter("uv_scale", m.uv1_scale)
	out.set_shader_parameter("uv_offset", m.uv1_offset)
	out.set_shader_parameter("scissor", m.alpha_scissor_threshold if m.transparency == BaseMaterial3D.TRANSPARENCY_ALPHA_SCISSOR else (0.5 if m.transparency == BaseMaterial3D.TRANSPARENCY_ALPHA_HASH else 0.0))
	out.set_shader_parameter("burn_noise", noise())
	_mats[m] = out
	return out


static func _channel(c: int) -> Vector4:
	match c:
		BaseMaterial3D.TEXTURE_CHANNEL_RED: return Vector4(1, 0, 0, 0)
		BaseMaterial3D.TEXTURE_CHANNEL_GREEN: return Vector4(0, 1, 0, 0)
		BaseMaterial3D.TEXTURE_CHANNEL_BLUE: return Vector4(0, 0, 1, 0)
		BaseMaterial3D.TEXTURE_CHANNEL_ALPHA: return Vector4(0, 0, 0, 1)
	return Vector4(0.333, 0.333, 0.333, 0)


static func noise() -> Texture2D:
	if _noise == null:
		var f := FastNoiseLite.new()
		f.noise_type = FastNoiseLite.TYPE_SIMPLEX_SMOOTH
		f.fractal_octaves = 4
		f.frequency = 0.012
		f.seed = 1891
		var t := NoiseTexture2D.new()
		t.width = 256
		t.height = 256
		t.seamless = true
		t.normalize = true
		t.generate_mipmaps = true
		t.noise = f
		_noise = t
	return _noise


# ------------------------------------------------------------------ marks

## A hole where the lead went in. `r` in metres; past 0.05 it goes clean through and you see daylight.
func hole(at: Vector3, r: float, silver := false) -> void:
	var pick := 0
	for i in HOLES:
		if _holes[i].w == 0.0:
			pick = i
			break
		if _heat[i] < _heat[pick]:
			pick = i
	_holes[pick] = Vector4(at.x, at.y, at.z, -r if silver else r)
	_heat[pick] = 1.6
	_hot = true
	_push("hole%d" % pick, _holes[pick])
	_push_heat()


func flash(at: Vector3, how_hard: float) -> void:
	_blow = Vector4(at.x, at.y, at.z, how_hard)
	_hot = true
	_push("blow", _blow)


## The limb past `joint` is gone.
func cut(joint: Vector3, dir: Vector3, wide: float) -> bool:
	if _cuts.size() >= 2:
		return false
	var i := _cuts.size()
	_cuts.append(joint)
	_stump = 1.6
	_hot = true
	_push("cut%d_dir" % i, Vector4(dir.x, dir.y, dir.z, 0))
	_push("cut%d" % i, Vector4(joint.x, joint.y, joint.z, wide))
	_push_state()
	return true


func salted(share: float) -> void:
	_salt = maxf(_salt, share)
	_push_look()


func burn(k: float) -> void:
	_burn = k
	_push_state()


func show(v: bool) -> void:
	for m in meshes:
		if is_instance_valid(m):
			m.visible = v


## Coals go out: called every frame, does nothing once he is cold.
func cool(delta: float) -> void:
	if not _hot:
		return
	_hot = false
	for i in HOLES:
		if _heat[i] > 0.02:
			# Fast at first, then a long red glow.
			_heat[i] = maxf(0.0, _heat[i] - delta * (0.9 if _heat[i] > 0.8 else 0.075))
			_hot = true
	if _stump > 0.35:
		_stump = maxf(0.35, _stump - delta * (0.6 if _stump > 0.9 else 0.06))
		_hot = true
	if _blow.w > 0.0:
		_blow.w = maxf(0.0, _blow.w - delta * 6.5)
		_hot = true
		_push("blow", _blow)
	_push_heat()
	_push_state()


func _push(p: String, v: Variant) -> void:
	for m in meshes:
		if is_instance_valid(m):
			m.set_instance_shader_parameter(p, v)


func _push_heat() -> void:
	_push("heat", Vector4(_heat[0], _heat[1], _heat[2], _heat[3]))


func _push_state() -> void:
	_push("state", Vector4(_heat[4], _stump, _burn, _seed))


func _push_look() -> void:
	_push("char_look", Vector4(charred, _salt, _seed * 0.37, 0.0 if cold else (1.0 if charred > 0.0 else 0.0)))


func _push_all() -> void:
	for i in HOLES:
		_push("hole%d" % i, _holes[i])
	for i in 2:
		_push("cut%d" % i, Vector4.ZERO)
		_push("cut%d_dir" % i, Vector4.ZERO)
	_push("blow", _blow)
	_push("glow", Color(ember, 0.0 if cold else 1.0))
	_push_heat()
	_push_state()
	_push_look()


func tint(c: Color, cold_ash := false) -> void:
	ember = c
	cold = cold_ash
	_push("glow", Color(ember, 0.05 if cold else 1.0))
	_push_look()
