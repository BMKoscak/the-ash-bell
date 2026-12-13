class_name RevolverModel
extends RefCounted
## Procedural single-action frontier revolver for the first-person view.
## Built in real-world metres along -Z, then scaled by the caller.

const PBR := "res://assets/textures/pbr/"

static var _mats := {}


static func build() -> Node3D:
	var root := Node3D.new()
	root.name = "Frontier revolver"
	var steel := _metal("blued", Color(0.10, 0.105, 0.115), 0.26, 0.92)
	var frame := _metal("case", Color(0.42, 0.37, 0.34), 0.34, 0.88)
	var brass := _metal("brass", Color(0.80, 0.60, 0.30), 0.30, 1.0)
	var dark := _flat(Color(0.015, 0.015, 0.016), 0.6)
	var walnut := _walnut()

	# Barrel and muzzle.
	_cyl(root, 0.0088, 0.0088, 0.190, Vector3(0, 0, -0.120), steel)
	_cyl(root, 0.0096, 0.0096, 0.010, Vector3(0, 0, -0.030), steel)
	_cyl(root, 0.0040, 0.0040, 0.004, Vector3(0, 0, -0.2135), dark)
	_box(root, Vector3(0.0022, 0.0062, 0.010), Vector3(0, 0.0110, -0.205), steel)
	# Ejector rod housing and knob.
	_cyl(root, 0.0046, 0.0046, 0.105, Vector3(0.0062, -0.0122, -0.085), steel)
	_sphere(root, 0.0042, Vector3(0.0062, -0.0122, -0.140), frame)
	_box(root, Vector3(0.004, 0.006, 0.012), Vector3(0.0062, -0.0080, -0.044), steel)

	# Frame.
	_box(root, Vector3(0.017, 0.0065, 0.074), Vector3(0, 0.0118, 0.004), frame)      # top strap
	_box(root, Vector3(0.0040, 0.0025, 0.060), Vector3(0, 0.0160, 0.006), dark)       # sight groove
	_box(root, Vector3(0.019, 0.034, 0.014), Vector3(0, -0.006, -0.028), frame)       # front of frame
	_box(root, Vector3(0.032, 0.052, 0.012), Vector3(0, -0.012, 0.027), frame)        # recoil shield
	_box(root, Vector3(0.019, 0.013, 0.074), Vector3(0, -0.037, 0.000), frame)        # lower frame
	_box(root, Vector3(0.0175, 0.016, 0.016), Vector3(0.0035, -0.012, 0.030), frame)   # loading gate
	for z in [-0.012, 0.012, 0.030]:
		var screw := _cyl_x(root, 0.0022, 0.0012, Vector3(0.0100, -0.034, z), steel)
		screw.rotation.z = PI * 0.5

	# Cylinder on a pivot so it can index when firing.
	var pivot := Node3D.new()
	pivot.name = "CylinderPivot"
	pivot.position = Vector3(0, -0.0135, 0.0)
	root.add_child(pivot)
	_cyl(pivot, 0.0198, 0.0198, 0.040, Vector3.ZERO, steel)
	_cyl(pivot, 0.0205, 0.0205, 0.004, Vector3(0, 0, 0.018), steel)
	for k in 6:
		var a := TAU * float(k) / 6.0
		var c := Vector3(cos(a), sin(a), 0.0)
		_cyl(pivot, 0.0057, 0.0057, 0.002, c * 0.0128 + Vector3(0, 0, -0.0205), dark)
		var flute := _box(pivot, Vector3(0.0036, 0.0016, 0.026), Vector3(cos(a + TAU / 12.0), sin(a + TAU / 12.0), 0.0) * 0.0192 + Vector3(0, 0, -0.002), dark)
		flute.rotation.z = a + TAU / 12.0 + PI * 0.5
	_cyl(pivot, 0.0035, 0.0035, 0.046, Vector3.ZERO, frame)
	root.set_meta("cylinder", pivot)

	# Hammer.
	var hammer := Node3D.new()
	hammer.name = "Hammer"
	hammer.position = Vector3(0, 0.004, 0.034)
	hammer.rotation.x = -0.45
	root.add_child(hammer)
	_box(hammer, Vector3(0.0075, 0.030, 0.010), Vector3(0, 0.010, 0.004), frame)
	_box(hammer, Vector3(0.0120, 0.0045, 0.014), Vector3(0, 0.025, 0.010), frame)
	for i in 4:
		_box(hammer, Vector3(0.0124, 0.0008, 0.0012), Vector3(0, 0.0275, 0.004 + i * 0.0035), dark)
	root.set_meta("hammer", hammer)

	# Trigger guard and trigger.
	var guard := MeshInstance3D.new()
	var torus := TorusMesh.new()
	torus.inner_radius = 0.0128
	torus.outer_radius = 0.0160
	torus.rings = 32
	torus.ring_segments = 10
	guard.mesh = torus
	guard.material_override = brass
	guard.rotation.z = PI * 0.5
	guard.scale = Vector3(1.0, 1.0, 1.25)
	guard.position = Vector3(0, -0.050, 0.010)
	root.add_child(guard)
	var trig := _box(root, Vector3(0.0040, 0.018, 0.0045), Vector3(0, -0.049, 0.006), steel)
	trig.rotation.x = 0.35

	# Brass backstrap, walnut grip, butt cap.
	var grip := Node3D.new()
	grip.name = "Grip"
	grip.position = Vector3(0, -0.040, 0.046)
	grip.rotation.x = -0.42
	root.add_child(grip)
	var wood := MeshInstance3D.new()
	var cap := CapsuleMesh.new()
	cap.radius = 0.0175
	cap.height = 0.098
	cap.radial_segments = 24
	cap.rings = 8
	wood.mesh = cap
	wood.material_override = walnut
	wood.scale = Vector3(0.82, 1.0, 1.0)
	wood.position = Vector3(0, -0.040, 0.0)
	grip.add_child(wood)
	_box(grip, Vector3(0.0100, 0.070, 0.0030), Vector3(0, -0.030, -0.0168), frame)
	_box(grip, Vector3(0.026, 0.0060, 0.036), Vector3(0, -0.088, 0.0), frame)
	_cyl_x(grip, 0.0032, 0.0300, Vector3(0, -0.030, 0.0), brass).rotation.z = PI * 0.5

	for n in root.find_children("*", "MeshInstance3D", true, false):
		(n as MeshInstance3D).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return root


static func _mi(parent: Node3D, mesh: Mesh, pos: Vector3, mat: Material) -> MeshInstance3D:
	var m := MeshInstance3D.new()
	m.mesh = mesh
	m.material_override = mat
	m.position = pos
	parent.add_child(m)
	return m


## Cylinder along Z.
static func _cyl(parent: Node3D, r_top: float, r_bot: float, length: float, pos: Vector3, mat: Material) -> MeshInstance3D:
	var c := CylinderMesh.new()
	c.top_radius = r_top
	c.bottom_radius = r_bot
	c.height = length
	c.radial_segments = 28
	c.rings = 1
	var m := _mi(parent, c, pos, mat)
	m.rotation.x = PI * 0.5
	return m


## Short cylinder along Y (rotate by caller).
static func _cyl_x(parent: Node3D, r: float, length: float, pos: Vector3, mat: Material) -> MeshInstance3D:
	var c := CylinderMesh.new()
	c.top_radius = r
	c.bottom_radius = r
	c.height = length
	c.radial_segments = 16
	c.rings = 1
	return _mi(parent, c, pos, mat)


static func _box(parent: Node3D, size: Vector3, pos: Vector3, mat: Material) -> MeshInstance3D:
	var b := BoxMesh.new()
	b.size = size
	return _mi(parent, b, pos, mat)


static func _sphere(parent: Node3D, r: float, pos: Vector3, mat: Material) -> MeshInstance3D:
	var s := SphereMesh.new()
	s.radius = r
	s.height = r * 2.0
	s.radial_segments = 16
	s.rings = 8
	return _mi(parent, s, pos, mat)


static func _metal(key: String, tint: Color, rough: float, metallic: float) -> StandardMaterial3D:
	if _mats.has(key):
		return _mats[key]
	var m := StandardMaterial3D.new()
	var dir := PBR + "metal_plate_02/"
	m.albedo_texture = load(dir + "diff.jpg")
	m.albedo_color = tint * 1.25 if key == "case" else tint
	if key != "case":
		m.albedo_texture = null
		m.albedo_color = tint
	m.metallic = metallic
	m.roughness = rough
	m.roughness_texture = load(dir + "rough.jpg")
	m.roughness_texture_channel = BaseMaterial3D.TEXTURE_CHANNEL_RED
	m.normal_enabled = true
	m.normal_texture = load(dir + "nor.jpg")
	m.normal_scale = 0.35
	m.uv1_triplanar = true
	m.uv1_scale = Vector3(14, 14, 14)
	m.clearcoat_enabled = key == "blued"
	m.clearcoat = 0.4
	m.clearcoat_roughness = 0.2
	m.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
	_mats[key] = m
	return m


static func _walnut() -> StandardMaterial3D:
	if _mats.has("walnut"):
		return _mats["walnut"]
	var dir := PBR + "old_wood_floor/"
	var m := StandardMaterial3D.new()
	m.albedo_texture = load(dir + "diff.jpg")
	m.albedo_color = Color(0.78, 0.46, 0.30)
	m.normal_enabled = true
	m.normal_texture = load(dir + "nor.jpg")
	m.normal_scale = 0.4
	m.roughness = 0.42
	m.clearcoat_enabled = true
	m.clearcoat = 0.7
	m.clearcoat_roughness = 0.25
	m.uv1_triplanar = true
	m.uv1_scale = Vector3(9, 9, 9)
	m.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
	_mats["walnut"] = m
	return m


static func _flat(c: Color, rough: float) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = c
	m.roughness = rough
	return m
