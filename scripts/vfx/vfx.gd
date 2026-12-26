class_name Vfx
extends RefCounted
## Shared effects: layered fire (flame tongues, hot core, lit smoke, heat haze), surface-aware
## bullet impacts (dust, wood splinters, stone chips, metal sparks, bullet-hole decals) and
## the ember-and-ash bursts the dead give off. Every texture is generated once and cached.

const FLAME_SHADER := preload("res://shaders/vfx_flame.gdshader")
const HAZE_SHADER := preload("res://shaders/vfx_heat_haze.gdshader")
const FIRE_SCRIPT := preload("res://scripts/vfx/vfx_fire.gd")
const MAX_DECALS := 48

static var _noise: NoiseTexture2D
static var _smoke: ImageTexture
static var _soft: GradientTexture2D
static var _holes := {}
static var _decals: Array[Decal] = []
static var _smoke_mats := {}
static var _flame_mats := {}
static var _impact_sfx := {}
static var _chip_meshes := {}
static var _spark_mesh: CylinderMesh
static var _spark_grad: Gradient
static var _ash_ember_mesh: QuadMesh
static var _ash_ember_grad: Gradient
static var _puff_curve: Curve
static var _smoulder_mesh: QuadMesh
static var _smoulder_grad: Gradient

const IMPACT_SFX_PATHS := {
	"dust": "res://audio/sfx/impact_dust.wav",
	"wood": "res://audio/sfx/impact_wood.wav",
	"stone": "res://audio/sfx/impact_stone.wav",
	"metal": "res://audio/sfx/impact_metal.wav",
	"flesh": "res://audio/sfx/impact_flesh.wav",
}


## Pre-builds procedural textures & caches impact SFX during chapter load to prevent first-shot hitches.
static func prewarm() -> void:
	_decals = _decals.filter(func(d): return is_instance_valid(d))
	noise_tex()
	smoke_tex()
	soft_tex()
	for k in ["dust", "wood", "stone", "metal"]:
		hole_tex(k)
	for k in IMPACT_SFX_PATHS:
		if not _impact_sfx.has(k) and ResourceLoader.exists(IMPACT_SFX_PATHS[k]):
			_impact_sfx[k] = load(IMPACT_SFX_PATHS[k])


static func _play_impact_sfx(scene: Node, point: Vector3, kind: String) -> void:
	if not _impact_sfx.has(kind):
		var path: String = IMPACT_SFX_PATHS.get(kind, IMPACT_SFX_PATHS["dust"])
		if ResourceLoader.exists(path):
			_impact_sfx[kind] = load(path)
	var stream: AudioStream = _impact_sfx.get(kind)
	if stream == null or scene == null:
		return
	var a := AudioStreamPlayer3D.new()
	a.stream = stream
	a.bus = "SFX"
	a.volume_db = -5.5 if kind != "metal" else -4.0
	a.pitch_scale = randf_range(0.9, 1.12)
	a.unit_size = 6.0
	a.max_distance = 36.0
	scene.add_child(a)
	a.global_position = point
	a.play()
	a.finished.connect(a.queue_free)


# ----------------------------------------------------------------- textures
static func noise_tex() -> NoiseTexture2D:
	if _noise == null:
		var n := FastNoiseLite.new()
		n.noise_type = FastNoiseLite.TYPE_SIMPLEX_SMOOTH
		n.frequency = 0.018
		n.fractal_type = FastNoiseLite.FRACTAL_FBM
		n.fractal_octaves = 4
		_noise = NoiseTexture2D.new()
		_noise.width = 256
		_noise.height = 256
		_noise.seamless = true
		_noise.noise = n
		_noise.generate_mipmaps = true
	return _noise


## 2x2 atlas of billowing puffs, lit from above so smoke has volume without lighting cost.
static func smoke_tex() -> ImageTexture:
	if _smoke:
		return _smoke
	var size := 128
	var img := Image.create(size * 2, size * 2, false, Image.FORMAT_RGBA8)
	var n := FastNoiseLite.new()
	n.noise_type = FastNoiseLite.TYPE_SIMPLEX_SMOOTH
	n.fractal_type = FastNoiseLite.FRACTAL_FBM
	n.fractal_octaves = 3
	n.frequency = 0.022
	for cell in 4:
		var ox := (cell % 2) * size
		var oy := (cell / 2) * size
		n.seed = 11 + cell * 7
		for y in size:
			for x in size:
				var u := (x + 0.5) / size * 2.0 - 1.0
				var v := (y + 0.5) / size * 2.0 - 1.0
				var r := sqrt(u * u + v * v)
				var nv := n.get_noise_2d(x, y) * 0.5 + 0.5
				var edge := 1.0 - smoothstep(0.2 + nv * 0.3, 0.98, r)
				var a := clampf(edge * (0.45 + nv * 0.75), 0.0, 1.0)
				var nl := n.get_noise_2d(x - 5.0, y - 6.0) * 0.5 + 0.5
				var shade := clampf(0.72 + (nv - nl) * 1.4 - v * 0.15, 0.45, 1.0)
				img.set_pixel(ox + x, oy + y, Color(shade, shade, shade, a * edge))
	img.generate_mipmaps()
	_smoke = ImageTexture.create_from_image(img)
	return _smoke


static func soft_tex() -> GradientTexture2D:
	if _soft == null:
		var g := Gradient.new()
		g.set_color(0, Color(1, 1, 1, 1))
		g.set_color(1, Color(1, 1, 1, 0))
		_soft = GradientTexture2D.new()
		_soft.gradient = g
		_soft.fill = GradientTexture2D.FILL_RADIAL
		_soft.fill_from = Vector2(0.5, 0.5)
		_soft.fill_to = Vector2(0.5, 0.0)
		_soft.width = 64
		_soft.height = 64
	return _soft


## Bullet-hole decal for a surface: a dark bore, a scorched/torn rim, and cracks or splinter
## tears in the material's own pattern.
static func hole_tex(kind: String) -> ImageTexture:
	if _holes.has(kind):
		return _holes[kind]
	var size := 128
	var img := Image.create(size, size, false, Image.FORMAT_RGBA8)
	var rng := RandomNumberGenerator.new()
	rng.seed = hash(kind)
	var cracks: Array = []
	for i in (7 if kind == "stone" else 5):
		cracks.append([rng.randf() * TAU, rng.randf_range(0.35, 0.95), rng.randf_range(0.012, 0.03)])
	var n := FastNoiseLite.new()
	n.frequency = 0.09
	for y in size:
		for x in size:
			var u := (x + 0.5) / size * 2.0 - 1.0
			var v := (y + 0.5) / size * 2.0 - 1.0
			var r := sqrt(u * u + v * v)
			var ang := atan2(v, u)
			var nv := n.get_noise_2d(x, y) * 0.5 + 0.5
			var c := Color(0, 0, 0, 0)
			match kind:
				"dust":
					var a := (1.0 - smoothstep(0.15, 0.85, r + nv * 0.25)) * 0.75
					c = Color(0.09, 0.06, 0.045, a)
				"metal":
					var bore := 1.0 - smoothstep(0.1, 0.14, r)
					var dent := (1.0 - smoothstep(0.14, 0.42, r)) * 0.7
					c = Color(0.02, 0.02, 0.02, bore).lerp(Color(0.55, 0.5, 0.45, dent), 1.0 - bore)
					c.a = maxf(bore, dent * (0.5 + nv * 0.5))
				_:
					var bore := 1.0 - smoothstep(0.14, 0.2, r)
					var rim := (1.0 - smoothstep(0.2, 0.46 + nv * 0.12, r)) * 0.8
					var crack := 0.0
					for k in cracks:
						var da := absf(wrapf(ang - k[0], -PI, PI))
						var stretch := 1.0
						if kind == "wood":
							da = minf(absf(wrapf(ang - 0.0, -PI, PI)), absf(wrapf(ang - PI, -PI, PI)))
							stretch = 1.4
						if r < k[1] * stretch and da < k[2] / maxf(r, 0.05):
							crack = maxf(crack, 0.9 * (1.0 - r / (k[1] * stretch)))
					var a := maxf(bore, maxf(rim, crack))
					var col := Color(0.03, 0.022, 0.018) if kind == "wood" else Color(0.06, 0.05, 0.045)
					c = Color(col.r, col.g, col.b, a)
			img.set_pixel(x, y, c)
	img.generate_mipmaps()
	var t := ImageTexture.create_from_image(img)
	_holes[kind] = t
	return t


# ----------------------------------------------------------------- materials
static func smoke_material(color: Color, lit := true) -> StandardMaterial3D:
	var key := "%s%s" % [color.to_html(), lit]
	if _smoke_mats.has(key):
		return _smoke_mats[key]
	var m := StandardMaterial3D.new()
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.shading_mode = BaseMaterial3D.SHADING_MODE_PER_VERTEX if lit else BaseMaterial3D.SHADING_MODE_UNSHADED
	m.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
	m.particles_anim_h_frames = 2
	m.particles_anim_v_frames = 2
	m.particles_anim_loop = false
	m.vertex_color_use_as_albedo = true
	m.albedo_color = color
	m.albedo_texture = smoke_tex()
	m.disable_receive_shadows = true
	m.proximity_fade_enabled = true
	m.proximity_fade_distance = 0.6
	m.roughness = 1.0
	m.specular_mode = BaseMaterial3D.SPECULAR_DISABLED
	# Volumetric fog lit by a nearby lamp gets mixed into every stacked puff and blows them out white.
	m.disable_fog = true
	_smoke_mats[key] = m
	return m


static func flame_material(intensity: float) -> ShaderMaterial:
	var key := snappedf(intensity, 0.1)
	if _flame_mats.has(key):
		return _flame_mats[key]
	var m := ShaderMaterial.new()
	m.shader = FLAME_SHADER
	m.set_shader_parameter("noise_tex", noise_tex())
	m.set_shader_parameter("intensity", intensity)
	_flame_mats[key] = m
	return m


static var _fireball: ShaderMaterial

## The rolling ball of a powderhead: yellow heart, orange folds, soot on the outside.
static func fireball_material() -> ShaderMaterial:
	if _fireball == null:
		_fireball = ShaderMaterial.new()
		_fireball.shader = preload("res://shaders/fireball.gdshader")
		_fireball.set_shader_parameter("puff", smoke_tex())
		_fireball.set_shader_parameter("noise_tex", noise_tex())
	return _fireball


## The same fire in another colour: blue for the grave, red for the railway.
static func tinted_flame(intensity: float, tint: Color) -> ShaderMaterial:
	var key := "%.1f %s" % [intensity, tint.to_html(false)]
	if not _flame_mats.has(key):
		var m := flame_material(intensity).duplicate() as ShaderMaterial
		m.set_shader_parameter("noise_tex", noise_tex())
		m.set_shader_parameter("tint", Color(tint, 1.0))
		m.set_shader_parameter("near_clear", 4.0)
		_flame_mats[key] = m
	return _flame_mats[key]


static func _glow_material(color: Color, energy: float) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	m.vertex_color_use_as_albedo = true
	m.albedo_color = Color(color.r * energy, color.g * energy, color.b * energy, 1.0)
	m.disable_receive_shadows = true
	return m


static func _ramp(stops: Array) -> GradientTexture1D:
	var g := Gradient.new()
	g.offsets = PackedFloat32Array(stops.map(func(s): return s[0]))
	g.colors = PackedColorArray(stops.map(func(s): return s[1]))
	var t := GradientTexture1D.new()
	t.gradient = g
	return t


static func _curve(points: Array) -> Curve:
	var c := Curve.new()
	for p in points:
		c.add_point(p)
	return c


# ----------------------------------------------------------------- fire
## A whole fire as one node named "Flames": toggle `emitting` and every layer follows.
## `radius` is the fuel bed, `height` the tallest tongues.
static func fire(at: Vector3, radius: float, height: float, amount := 16) -> GPUParticles3D:
	var p := GPUParticles3D.new()
	p.set_script(FIRE_SCRIPT)
	p.name = "Flames"
	p.position = at
	p.amount = amount
	p.lifetime = 0.95
	p.randomness = 0.35
	p.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	p.visibility_aabb = AABB(Vector3(-radius * 3, -0.5, -radius * 3), Vector3(radius * 6, height * 3, radius * 6))
	var pm := ParticleProcessMaterial.new()
	pm.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_SPHERE
	pm.emission_sphere_radius = radius * 0.55
	pm.direction = Vector3.UP
	pm.spread = 8.0
	pm.initial_velocity_min = height * 0.25
	pm.initial_velocity_max = height * 0.55
	pm.gravity = Vector3(0.12, 0.4, 0.06)
	pm.angle_min = 0.0
	pm.angle_max = 360.0
	pm.scale_min = 0.75
	pm.scale_max = 1.25
	pm.scale_curve = _curve_tex([Vector2(0, 0.6), Vector2(0.3, 1.0), Vector2(1, 0.7)])
	p.process_material = pm
	var q := QuadMesh.new()
	q.size = Vector2(radius * 2.4, height)
	q.center_offset = Vector3(0, height * 0.42, 0)
	q.material = flame_material(2.4)
	p.draw_pass_1 = q
	# Hot core low in the fuel bed.
	var core := p.duplicate() as GPUParticles3D
	core.set_script(null)
	core.name = "Core"
	core.position = Vector3.ZERO
	core.amount = maxi(4, amount / 2)
	core.lifetime = 0.6
	var cq := QuadMesh.new()
	cq.size = Vector2(radius * 1.6, height * 0.55)
	cq.center_offset = Vector3(0, height * 0.22, 0)
	cq.material = flame_material(3.6)
	core.draw_pass_1 = cq
	p.add_child(core)
	p.add_child(_fire_smoke(height, radius))
	if int(Settings.data.get("quality", 2)) >= 2:
		var haze := MeshInstance3D.new()
		haze.name = "Heat haze"
		var hq := QuadMesh.new()
		hq.size = Vector2(radius * 3.2, height * 1.5)
		var hm := ShaderMaterial.new()
		hm.shader = HAZE_SHADER
		hm.set_shader_parameter("noise_tex", noise_tex())
		hq.material = hm
		haze.mesh = hq
		haze.position = Vector3(0, height * 1.45, 0)
		haze.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		p.add_child(haze)
	return p


static func _curve_tex(points: Array) -> CurveTexture:
	var t := CurveTexture.new()
	t.curve = _curve(points)
	return t


static func _fire_smoke(height: float, radius: float) -> GPUParticles3D:
	var s := GPUParticles3D.new()
	s.name = "Smoke"
	s.position = Vector3(0, height * 0.75, 0)
	s.amount = 22
	s.lifetime = 5.5
	s.preprocess = 5.0
	s.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	s.visibility_aabb = AABB(Vector3(-6, -1, -6), Vector3(12, 14, 12))
	var pm := ParticleProcessMaterial.new()
	pm.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_SPHERE
	pm.emission_sphere_radius = radius * 0.5
	pm.direction = Vector3.UP
	pm.spread = 12.0
	pm.initial_velocity_min = 0.6
	pm.initial_velocity_max = 1.1
	pm.gravity = Vector3(0.28, 0.12, 0.1)
	pm.damping_min = 0.1
	pm.damping_max = 0.25
	pm.angle_min = 0.0
	pm.angle_max = 360.0
	pm.angular_velocity_min = -12.0
	pm.angular_velocity_max = 12.0
	pm.scale_min = 0.8
	pm.scale_max = 1.2
	pm.scale_curve = _curve_tex([Vector2(0, 0.35), Vector2(1, 1.0)])
	pm.anim_offset_max = 1.0
	pm.color_ramp = _ramp([[0.0, Color(0.5, 0.4, 0.32, 0.0)], [0.1, Color(0.32, 0.27, 0.24, 0.5)], [0.6, Color(0.2, 0.18, 0.17, 0.28)], [1.0, Color(0.16, 0.15, 0.15, 0.0)]])
	s.process_material = pm
	var q := QuadMesh.new()
	q.size = Vector2(1.0, 1.0) * maxf(1.2, radius * 4.0)
	q.material = smoke_material(Color(1, 1, 1))
	s.draw_pass_1 = q
	return s


# ----------------------------------------------------------------- impacts
const METAL_WORDS := ["iron", "rail", "metal", "stove", "pipe", "lantern", "anvil", "rim", "cart", "cage", "drum", "brazier", "insulator", "track", "ashbell"]
const WOOD_WORDS := ["wood", "plank", "boardwalk", "porch", "crate", "barrel", "timber", "post", "lagging", "sleeper", "blender", "church", "fence", "gate", "cross", "board", "door", "table", "chair", "bench", "stool", "ladder", "coffin", "sign", "pole", "depot", "tower", "outhouse", "stable", "house", "saloon", "store", "sheriff", "hotel", "livery", "bank", "smithy", "barber", "shed", "wagon", "bell_frame", "bell frame"]
const STONE_WORDS := ["rock", "stone", "wall", "cliff", "cairn", "headstone", "boulder", "grave", "plinth", "mesa", "crypt", "sandstone"]


static func surface_of(collider: Object) -> String:
	var n := collider as Node
	if n == null:
		return "dust"
	if n.has_meta("surface"):
		return String(n.get_meta("surface"))
	var path := String(n.name).to_lower() + "/"
	var par := n.get_parent()
	if par and not (par is Window) and par != n.get_tree().current_scene:
		if par.has_meta("surface"):
			return String(par.get_meta("surface"))
		path += String(par.name).to_lower() + "/"
	for k in WOOD_WORDS:
		if k.contains("bell") and path.contains(k):
			return "wood"
	for k in METAL_WORDS:
		if path.contains(k):
			return "metal"
	for k in WOOD_WORDS:
		if path.contains(k):
			return "wood"
	for k in STONE_WORDS:
		if path.contains(k):
			return "stone"
	return "dust"


const SURFACE := {
	"dust": {"puff": Color(0.82, 0.56, 0.34), "chip": Color(0.42, 0.30, 0.20), "chips": 7, "sparks": 0, "puffs": 9, "puff_size": 0.75},
	"wood": {"puff": Color(0.6, 0.5, 0.4), "chip": Color(0.62, 0.46, 0.30), "chips": 11, "sparks": 0, "puffs": 4, "puff_size": 0.45},
	"stone": {"puff": Color(0.58, 0.5, 0.44), "chip": Color(0.36, 0.28, 0.24), "chips": 10, "sparks": 5, "puffs": 7, "puff_size": 0.6},
	"metal": {"puff": Color(0.45, 0.42, 0.40), "chip": Color(0.2, 0.2, 0.2), "chips": 0, "sparks": 16, "puffs": 3, "puff_size": 0.25},
	"flesh": {"puff": Color(0.2, 0.15, 0.13), "chip": Color(0.06, 0.03, 0.02), "chips": 9, "sparks": 22, "puffs": 5, "puff_size": 0.36},
}


static func impact(scene: Node, point: Vector3, normal: Vector3, kind: String) -> void:
	if scene == null:
		return
	var cfg: Dictionary = SURFACE.get(kind, SURFACE["dust"])
	normal = normal.normalized() if normal.length() > 0.01 else Vector3.UP
	var root := Node3D.new()
	root.name = "Impact (%s)" % kind
	scene.add_child(root)
	root.global_position = point + normal * 0.02
	var life := 0.0
	if cfg.puffs > 0:
		life = maxf(life, _puff(root, normal, cfg.puff, cfg.puffs, cfg.puff_size, kind == "flesh"))
	if cfg.chips > 0:
		life = maxf(life, _chips(root, normal, cfg.chip, cfg.chips, kind))
	if cfg.sparks > 0:
		life = maxf(life, _sparks(root, normal, cfg.sparks, kind))
	if kind == "flesh" or kind == "metal":
		var l := OmniLight3D.new()
		l.light_color = Color(1.0, 0.5, 0.18)
		l.light_energy = 2.2 if kind == "flesh" else 1.4
		l.omni_range = 2.5
		root.add_child(l)
		l.create_tween().tween_property(l, "light_energy", 0.0, 0.14)
	if kind != "flesh":
		_bullet_hole(scene, point, normal, kind)
	_play_impact_sfx(scene, point, kind)
	root.get_tree().create_timer(life + 0.2).timeout.connect(root.queue_free)


static func _puff(root: Node3D, normal: Vector3, color: Color, amount: int, size: float, ash: bool) -> float:
	var p := CPUParticles3D.new()
	p.one_shot = true
	p.explosiveness = 0.92
	p.amount = amount
	p.lifetime = 1.6 if ash else 1.2
	p.direction = normal
	p.spread = 32.0
	p.initial_velocity_min = 1.2
	p.initial_velocity_max = 3.4
	p.damping_min = 2.8
	p.damping_max = 4.2
	p.gravity = Vector3(0.1, 0.35 if ash else -0.25, 0.05)
	p.angle_min = 0.0
	p.angle_max = 360.0
	p.scale_amount_min = 0.6
	p.scale_amount_max = 1.2
	if _puff_curve == null:
		_puff_curve = _curve([Vector2(0, 0.3), Vector2(0.35, 1.0), Vector2(1, 1.9)])
	p.scale_amount_curve = _puff_curve
	p.anim_offset_max = 1.0
	var g := Gradient.new()
	g.offsets = PackedFloat32Array([0.0, 0.08, 0.45, 1.0])
	g.colors = PackedColorArray([Color(color.r, color.g, color.b, 0.0), Color(color.r, color.g, color.b, 0.55), Color(color.r, color.g, color.b, 0.3), Color(color.r, color.g, color.b, 0.0)])
	p.color_ramp = g
	var q := QuadMesh.new()
	q.size = Vector2(size, size)
	# Unlit and pre-darkened: lit puffs pick up the blue sky ambient and read as cold smoke.
	q.material = smoke_material(Color(0.32, 0.32, 0.32) if not ash else Color(0.55, 0.55, 0.55), false)
	p.mesh = q
	root.add_child(p)
	p.emitting = true
	return p.lifetime


## A broken-off piece: twenty uneven faces, flat lit. Stretched thin it is a splinter, squat it is a clod.
static func shard_mesh(size: Vector3, variant := 0) -> ArrayMesh:
	var rng := RandomNumberGenerator.new()
	rng.seed = 911 + variant
	var g := (1.0 + sqrt(5.0)) * 0.5
	var v: Array[Vector3] = []
	for a: Vector3 in [Vector3(-1, g, 0), Vector3(1, g, 0), Vector3(-1, -g, 0), Vector3(1, -g, 0), Vector3(0, -1, g), Vector3(0, 1, g), Vector3(0, -1, -g), Vector3(0, 1, -g), Vector3(g, 0, -1), Vector3(g, 0, 1), Vector3(-g, 0, -1), Vector3(-g, 0, 1)]:
		v.append(a.normalized() * rng.randf_range(0.32, 0.68) * size)
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	st.set_smooth_group(-1)
	for f in [0, 11, 5, 0, 5, 1, 0, 1, 7, 0, 7, 10, 0, 10, 11, 1, 5, 9, 5, 11, 4, 11, 10, 2, 10, 7, 6, 7, 1, 8, 3, 9, 4, 3, 4, 2, 3, 2, 6, 3, 6, 8, 3, 8, 9, 4, 9, 5, 2, 4, 11, 6, 2, 10, 8, 6, 7, 9, 8, 1]:
		st.add_vertex(v[f])
	st.generate_normals()
	return st.commit()


static func _chips(root: Node3D, normal: Vector3, color: Color, amount: int, kind: String) -> float:
	var p := CPUParticles3D.new()
	p.one_shot = true
	p.explosiveness = 1.0
	p.amount = amount
	p.lifetime = 1.0
	p.direction = normal
	p.spread = 55.0
	p.initial_velocity_min = 2.0
	p.initial_velocity_max = 5.5
	p.gravity = Vector3(0, -9.8, 0)
	p.particle_flag_align_y = true
	p.scale_amount_min = 0.5
	p.scale_amount_max = 1.3
	var ckey := "%s|%s" % [kind, color.to_html()]
	if not _chip_meshes.has(ckey):
		var size := Vector3(0.026, 0.021, 0.024)
		match kind:
			"wood": size = Vector3(0.013, 0.085, 0.008)
			"flesh": size = Vector3(0.036, 0.032, 0.034)
		var m := shard_mesh(size, _chip_meshes.size())
		var mat := StandardMaterial3D.new()
		mat.albedo_color = color
		mat.roughness = 0.9
		if kind == "flesh":
			mat.emission_enabled = true
			mat.emission = Color(1.0, 0.28, 0.06)
			mat.emission_energy_multiplier = 2.5
		mat.cull_mode = BaseMaterial3D.CULL_DISABLED
		m.surface_set_material(0, mat)
		_chip_meshes[ckey] = m
	p.mesh = _chip_meshes[ckey]
	root.add_child(p)
	p.emitting = true
	return p.lifetime


static func _sparks(root: Node3D, normal: Vector3, amount: int, kind: String) -> float:
	var p := CPUParticles3D.new()
	p.one_shot = true
	p.explosiveness = 0.95
	p.amount = amount
	var ember := kind == "flesh"
	p.lifetime = 0.8 if ember else 0.35
	p.direction = normal
	p.spread = 70.0 if ember else 45.0
	p.initial_velocity_min = 1.5 if ember else 4.0
	p.initial_velocity_max = 4.5 if ember else 10.0
	p.gravity = Vector3(0, -2.0 if ember else -9.8, 0)
	p.damping_min = 0.5 if ember else 0.0
	p.damping_max = 1.5 if ember else 0.0
	p.particle_flag_align_y = true
	p.scale_amount_min = 0.5
	p.scale_amount_max = 1.0
	if _spark_grad == null:
		_spark_grad = Gradient.new()
		_spark_grad.offsets = PackedFloat32Array([0.0, 0.5, 1.0])
		_spark_grad.colors = PackedColorArray([Color(1.0, 0.9, 0.6), Color(1.0, 0.45, 0.1), Color(0.6, 0.1, 0.0, 0.0)])
	p.color_ramp = _spark_grad
	if _spark_mesh == null:
		_spark_mesh = CylinderMesh.new()
		_spark_mesh.top_radius = 0.006
		_spark_mesh.bottom_radius = 0.003
		_spark_mesh.height = 0.12
		_spark_mesh.radial_segments = 5
		_spark_mesh.rings = 1
		_spark_mesh.material = _glow_material(Color(1.0, 0.6, 0.25), 10.0)
	p.mesh = _spark_mesh
	root.add_child(p)
	p.emitting = true
	return p.lifetime


static func _bullet_hole(scene: Node, point: Vector3, normal: Vector3, kind: String) -> void:
	var d := Decal.new()
	d.name = "Bullet hole"
	var s := 0.3 if kind == "dust" else 0.2
	d.size = Vector3(s, 0.12, s)
	d.texture_albedo = hole_tex(kind)
	d.cull_mask = 1
	d.upper_fade = 0.2
	d.lower_fade = 0.2
	scene.add_child(d)
	var up := normal
	var side := up.cross(Vector3.UP if absf(up.y) < 0.95 else Vector3.RIGHT).normalized()
	var fwd := side.cross(up).normalized()
	var b := Basis(side, up, fwd).rotated(up, randf() * TAU)
	d.global_transform = Transform3D(b, point)
	_decals.append(d)
	while _decals.size() > MAX_DECALS:
		var old: Decal = _decals.pop_front()
		if is_instance_valid(old):
			old.queue_free()
	var tw := d.create_tween()
	tw.tween_interval(28.0)
	tw.tween_property(d, "modulate:a", 0.0, 4.0)
	tw.tween_callback(func():
		_decals.erase(d)
		d.queue_free())


# ----------------------------------------------------------------- the dead
## A husk or boss going to ash: a rolling dark cloud, embers lifting off, a red flash.
static func ash_burst(scene: Node, at: Vector3, scale := 1.0, thin := false) -> void:
	if scene == null:
		return
	var root := Node3D.new()
	root.name = "Ash burst"
	scene.add_child(root)
	root.global_position = at
	# A rolling cloud: puffs thrown up and out from chest height.
	var cloud := Node3D.new()
	cloud.position.y = 0.95 * scale
	root.add_child(cloud)
	# Not round a boss who stays standing: there it stacks into a black disc behind his head. The fire is enough.
	if not (thin or scale > 1.2):
		for d in [Vector3.UP, Vector3(1, 0.5, 0), Vector3(-1, 0.5, 0), Vector3(0, 0.5, 1), Vector3(0, 0.5, -1)]:
			_puff(cloud, d.normalized(), Color(0.17, 0.15, 0.14), int(5 * scale), 0.85 * scale, true)
	var embers := CPUParticles3D.new()
	embers.one_shot = true
	embers.explosiveness = 0.6
	embers.amount = int(70 * scale)
	embers.lifetime = 2.4
	embers.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	embers.emission_box_extents = Vector3(0.3, 0.9, 0.3) * scale
	embers.direction = Vector3.UP
	embers.spread = 35.0
	embers.initial_velocity_min = 0.8
	embers.initial_velocity_max = 2.6
	embers.gravity = Vector3(0.3, 0.6, 0.1)
	embers.damping_min = 0.3
	embers.damping_max = 0.8
	if _ash_ember_grad == null:
		_ash_ember_grad = Gradient.new()
		_ash_ember_grad.offsets = PackedFloat32Array([0.0, 0.6, 1.0])
		_ash_ember_grad.colors = PackedColorArray([Color(1.0, 0.75, 0.4), Color(1.0, 0.32, 0.06), Color(0.5, 0.05, 0.0, 0.0)])
	embers.color_ramp = _ash_ember_grad
	embers.position.y = 0.95 * scale
	if _ash_ember_mesh == null:
		_ash_ember_mesh = QuadMesh.new()
		_ash_ember_mesh.size = Vector2(0.035, 0.035)
		var em := _glow_material(Color(1.0, 0.55, 0.2), 5.0)
		em.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
		em.albedo_texture = soft_tex()
		_ash_ember_mesh.material = em
	embers.mesh = _ash_ember_mesh
	root.add_child(embers)
	embers.emitting = true
	var l := OmniLight3D.new()
	l.light_color = Color(1.0, 0.35, 0.1)
	l.light_energy = 1.4
	l.omni_range = 4.0 * scale
	l.position.y = 0.9
	root.add_child(l)
	l.create_tween().tween_property(l, "light_energy", 0.0, 1.2)
	root.get_tree().create_timer(3.2).timeout.connect(root.queue_free)


## Lightweight smouldering tick for ongoing burn damage (no OmniLight3D, 1 small emitter).
static func smoulder_tick(scene: Node, at: Vector3) -> void:
	if scene == null:
		return
	if _smoulder_grad == null:
		_smoulder_grad = Gradient.new()
		_smoulder_grad.offsets = PackedFloat32Array([0.0, 0.5, 1.0])
		_smoulder_grad.colors = PackedColorArray([Color(1.0, 0.72, 0.32, 0.9), Color(1.0, 0.32, 0.08, 0.65), Color(0.25, 0.1, 0.05, 0.0)])
	if _smoulder_mesh == null:
		_smoulder_mesh = QuadMesh.new()
		_smoulder_mesh.size = Vector2(0.06, 0.06)
		var sm := _glow_material(Color(1.0, 0.5, 0.18), 4.0)
		sm.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
		sm.albedo_texture = soft_tex()
		_smoulder_mesh.material = sm
	var p := CPUParticles3D.new()
	p.one_shot = true
	p.explosiveness = 0.7
	p.amount = 6
	p.lifetime = 0.75
	p.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	p.emission_box_extents = Vector3(0.22, 0.55, 0.22)
	p.direction = Vector3.UP
	p.spread = 28.0
	p.initial_velocity_min = 0.6
	p.initial_velocity_max = 1.6
	p.gravity = Vector3(0.15, 0.8, 0.05)
	p.color_ramp = _smoulder_grad
	p.mesh = _smoulder_mesh
	scene.add_child(p)
	p.global_position = at + Vector3(0, 1.0, 0)
	p.emitting = true
	p.finished.connect(p.queue_free)


# ----------------------------------------------------------------- special rounds
static var _blast_sfx: AudioStream

## A powderhead bursting: a white flash, a rolling fireball that turns to smoke, dirt and embers thrown out.
static func explosion(scene: Node, at: Vector3, size := 1.0, quiet := false) -> Node3D:
	var root := Node3D.new()
	root.name = "Explosion"
	scene.add_child(root)
	root.global_position = at
	var light := OmniLight3D.new()
	light.light_color = Color(1.0, 0.62, 0.28)
	light.light_energy = 9.0 * size
	light.omni_range = 16.0 * size
	light.light_volumetric_fog_energy = 0.4
	root.add_child(light)
	var tw := root.create_tween()
	tw.tween_property(light, "light_energy", 0.0, 0.5).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_EXPO)
	var emit := func(amount: int, life: float, mat: Material, quad: float, v: Vector2, grav: Vector3, damp: Vector2, scale_c: Array, ramp: Array, spread := 180.0) -> void:
		var p := GPUParticles3D.new()
		p.amount = amount
		p.lifetime = life
		p.one_shot = true
		p.explosiveness = 0.96
		p.randomness = 0.3
		p.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		p.visibility_aabb = AABB(Vector3.ONE * -9.0, Vector3.ONE * 18.0)
		var pm := ParticleProcessMaterial.new()
		pm.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_SPHERE
		pm.emission_sphere_radius = 0.25 * size
		pm.direction = Vector3.UP
		pm.spread = spread
		pm.initial_velocity_min = v.x * size
		pm.initial_velocity_max = v.y * size
		pm.gravity = grav
		pm.damping_min = damp.x
		pm.damping_max = damp.y
		pm.angle_max = 360.0
		pm.angular_velocity_min = -60.0
		pm.angular_velocity_max = 60.0
		pm.anim_offset_max = 1.0
		pm.scale_min = 0.7
		pm.scale_max = 1.3
		pm.scale_curve = _curve_tex(scale_c)
		pm.color_ramp = _ramp(ramp)
		p.process_material = pm
		var q := QuadMesh.new()
		q.size = Vector2.ONE * quad * size
		q.material = mat
		p.draw_pass_1 = q
		root.add_child(p)
		p.emitting = true
	emit.call(34, 0.95, fireball_material(), 1.45, Vector2(1.4, 5.2), Vector3(0, 2.4, 0), Vector2(6, 10), [Vector2(0, 0.30), Vector2(0.18, 0.85), Vector2(0.6, 1.1), Vector2(1, 1.25)], [[0.0, Color(1, 1, 1, 1)], [0.18, Color(0.78, 1, 1, 1)], [0.4, Color(0.42, 1, 1, 0.9)], [0.65, Color(0.14, 1, 1, 0.6)], [1.0, Color(0, 1, 1, 0)]])
	emit.call(22, 2.6, smoke_material(Color(0.20, 0.18, 0.16, 0.62)), 1.9, Vector2(1.6, 5.0), Vector3(0.1, 0.9, 0), Vector2(3, 5), [Vector2(0, 0.3), Vector2(0.3, 0.9), Vector2(1, 1.0)], [[0.0, Color(1, 0.7, 0.45, 0)], [0.12, Color(0.9, 0.7, 0.55, 0.9)], [0.5, Color(0.7, 0.68, 0.66, 0.5)], [1.0, Color(0.6, 0.6, 0.6, 0)]])
	var ember := _glow_material(Color(1.0, 0.42, 0.12), 3.0)
	ember.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
	ember.albedo_texture = soft_tex()
	ember.distance_fade_mode = BaseMaterial3D.DISTANCE_FADE_PIXEL_ALPHA
	ember.distance_fade_min_distance = 1.0
	ember.distance_fade_max_distance = 3.2
	emit.call(60, 1.5, ember, 0.07, Vector2(4.0, 13.0), Vector3(0, -9.0, 0), Vector2(0.5, 1.5), [Vector2(0, 1), Vector2(1, 0.2)], [[0.0, Color(1, 1, 0.9, 1)], [0.4, Color(1, 0.7, 0.4, 1)], [1.0, Color(1, 0.3, 0.1, 0)]], 95.0)
	_chips(root, Vector3.UP, Color(0.24, 0.19, 0.15), 22, "stone")
	if _blast_sfx == null:
		_blast_sfx = load("res://audio/sfx/powder_burst.ogg") if ResourceLoader.exists("res://audio/sfx/powder_burst.ogg") else load("res://audio/sfx/firework_boom_0.ogg")
	scene.get_tree().create_timer(4.0).timeout.connect(root.queue_free)
	if quiet:
		return root
	var a := AudioStreamPlayer3D.new()
	a.stream = _blast_sfx
	a.bus = "SFX"
	a.unit_size = 14.0
	a.max_db = 4.0
	a.volume_db = 2.0
	a.max_distance = 160.0
	a.pitch_scale = randf_range(0.94, 1.05)
	root.add_child(a)
	a.play()
	return root



## Rock salt leaving the barrel: a short white cone, grains skittering on ahead of it.
static func salt_cone(scene: Node, at: Vector3, dir: Vector3) -> void:
	var grain := StandardMaterial3D.new() if _salt_mat == null else _salt_mat
	if _salt_mat == null:
		grain.albedo_color = Color(0.93, 0.90, 0.85)
		grain.roughness = 0.6
		grain.cull_mode = BaseMaterial3D.CULL_DISABLED
		_salt_mat = grain
	for k in 2:
		var p := GPUParticles3D.new()
		p.amount = 90 if k == 0 else 14
		p.lifetime = 0.45 if k == 0 else 1.1
		p.one_shot = true
		p.explosiveness = 0.97
		p.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		p.visibility_aabb = AABB(Vector3.ONE * -12.0, Vector3.ONE * 24.0)
		var pm := ParticleProcessMaterial.new()
		pm.direction = Vector3(0, 0, -1)
		pm.spread = 9.0
		pm.initial_velocity_min = 16.0 if k == 0 else 3.0
		pm.initial_velocity_max = 30.0 if k == 0 else 9.0
		pm.damping_min = 6.0
		pm.damping_max = 9.0
		pm.gravity = Vector3(0, -6.0, 0) if k == 0 else Vector3(0, 0.2, 0)
		pm.angle_max = 360.0
		pm.scale_min = 0.5
		pm.scale_max = 1.4
		p.process_material = pm
		if k == 0:
			var b := shard_mesh(Vector3.ONE * 0.015)
			b.surface_set_material(0, grain)
			p.draw_pass_1 = b
		else:
			pm.color_ramp = _ramp([[0.0, Color(1, 1, 1, 0)], [0.1, Color(1, 1, 1, 0.5)], [1.0, Color(1, 1, 1, 0)]])
			pm.scale_curve = _curve_tex([Vector2(0, 0.25), Vector2(1, 1.0)])
			var q := QuadMesh.new()
			q.size = Vector2.ONE * 0.9
			q.material = smoke_material(Color(0.85, 0.83, 0.80, 0.30))
			p.draw_pass_1 = q
		scene.add_child(p)
		p.global_transform = Transform3D(Basis.looking_at(dir, Vector3.UP if absf(dir.y) < 0.98 else Vector3.RIGHT), at)
		p.emitting = true
		p.finished.connect(p.queue_free)

static var _salt_mat: StandardMaterial3D
