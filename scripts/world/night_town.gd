class_name NightTown
extends RefCounted
## Red Hollow after sundown: last light on the horizon, lanterns along both boardwalks,
## lamplit windows, burning barrels, embers on the wind, smoke and wet mud.
## Applied once, after the town is built (chapter 1).

const DUSK_HDRI := "res://assets/hdri/qwantani_dusk_2_puresky.hdr"
const LANTERN_SCENE_PATH := "res://assets/models/tripo/ritual_lantern_tripo.glb"
const FIRE_LOOP := "res://audio/sfx/lantern_fire.wav"
const STREET_Z_FROM := 20.0
const STREET_Z_TO := -32.0


static func apply(main: Node, env: Environment, sun: DirectionalLight3D, root: Node3D) -> void:
	_sky_and_light(env, sun)
	# Daylight dust reads as glowing yellow clouds after dark.
	for c in root.get_children():
		if String(c.name).begins_with("Street dust devil") or String(c.name).begins_with("Sunlit Dust"):
			c.queue_free()
	if main and "dust_plumes" in main:
		main.dust_plumes.clear()
	var night := Node3D.new()
	night.name = "Night dressing"
	root.add_child(night)
	_street_lanterns(main, night)
	_window_glow(night)
	for p in [Vector3(-5.6, 0.0, 4.0), Vector3(6.1, 0.0, -10.5), Vector3(-4.8, 0.0, -27.0), Vector3(3.6, 0.0, 15.5)]:
		_fire_barrel(main, night, p)
	_embers(night)
	for p in [Vector3(-22.0, 0.0, -30.0), Vector3(38.0, 0.0, -14.0)]:
		_smoke_column(night, p)
	if not Winter.on():
		_puddles(night)


# ----------------------------------------------------------------- sky and light

static func _sky_and_light(env: Environment, sun: DirectionalLight3D) -> void:
	# Moonlight from high on the other side of the sky: a cool fill so the street's shade
	# reads blue against the lamps and fires instead of the whole frame going orange.
	if sun and sun.get_parent():
		var moon := DirectionalLight3D.new()
		moon.name = "Moonlight"
		moon.rotation_degrees = Vector3(-52.0, -28.0, 0.0)
		moon.light_color = Color(0.56, 0.68, 1.0)
		moon.light_energy = 0.22
		moon.light_specular = 0.35
		moon.shadow_enabled = false
		moon.light_volumetric_fog_energy = 0.4
		sun.get_parent().add_child(moon)
	if ResourceLoader.exists(DUSK_HDRI):
		var pano := PanoramaSkyMaterial.new()
		pano.panorama = load(DUSK_HDRI)
		pano.energy_multiplier = 0.5
		var sky := Sky.new()
		sky.sky_material = pano
		sky.radiance_size = Sky.RADIANCE_SIZE_256
		env.sky = sky
		# The afterglow sits behind the chapel, down the street from the start.
		env.sky_rotation = Vector3(0.0, deg_to_rad(-150.0), 0.0)
	env.set_meta("night", true)
	env.background_energy_multiplier = 0.55
	env.ambient_light_energy = 0.24
	env.ambient_light_sky_contribution = 1.0
	env.tonemap_exposure = 1.05
	env.fog_light_color = Color(0.16, 0.18, 0.28)
	env.fog_density = 0.0016
	env.fog_sun_scatter = 0.25
	env.volumetric_fog_density = 0.0045
	env.volumetric_fog_albedo = Color(0.7, 0.66, 0.72)
	env.volumetric_fog_ambient_inject = 0.12
	env.glow_intensity = 0.7
	env.glow_bloom = 0.1
	env.glow_hdr_threshold = 0.9
	env.ssr_enabled = true
	env.ssr_max_steps = 48
	env.adjustment_saturation = 1.0
	env.adjustment_contrast = 1.12
	if sun:
		# Last light: a low, deep orange rim from behind the chapel.
		sun.rotation_degrees = Vector3(-6.0, 160.0, 0.0)
		sun.light_color = Color(1.0, 0.45, 0.22)
		sun.light_energy = 0.75
		sun.light_volumetric_fog_energy = 2.2


# ----------------------------------------------------------------- lanterns

static func _street_lanterns(main: Node, parent: Node3D) -> void:
	var scene: PackedScene = load(LANTERN_SCENE_PATH) if ResourceLoader.exists(LANTERN_SCENE_PATH) else null
	var post_mat := StandardMaterial3D.new()
	post_mat.albedo_color = Color(0.2, 0.15, 0.11)
	post_mat.roughness = 0.9
	var q := clampi(int(Settings.data.get("quality", 2)), 0, 3)
	var i := 0
	var z := STREET_Z_FROM
	while z >= STREET_Z_TO:
		for side in [-1.0, 1.0]:
			# Leave the stagecoach and the chapel steps clear.
			if side < 0.0 and absf(z - 11.0) < 3.0:
				continue
			var x: float = side * 7.4
			var post := PropKit.place(parent, "lamp_post", Vector3(x, 0.0, z), 0.0 if side < 0.0 else PI)
			var pb := StaticBody3D.new()
			var pcs := CollisionShape3D.new()
			var psh := BoxShape3D.new()
			psh.size = Vector3(0.18, 3.0, 0.18)
			pcs.shape = psh
			pcs.position.y = 1.5
			pb.add_child(pcs)
			post.add_child(pb)
			var hang := Vector3(x - side * 0.65, 2.55, z)
			if scene:
				var lamp := scene.instantiate() as Node3D
				lamp.position = hang - Vector3(0.0, 0.36, 0.0)
				lamp.scale = Vector3.ONE * 0.36
				parent.add_child(lamp)
				if main.has_method("_attach_lantern_sound") and i % 3 == 0:
					main.call("_attach_lantern_sound", lamp)
			var light := OmniLight3D.new()
			light.name = "Street lantern"
			light.position = hang
			light.light_color = Color(1.0, 0.55, 0.24)
			light.light_energy = 3.4
			light.light_volumetric_fog_energy = 1.8 if q >= 2 else 0.0
			light.omni_range = 10.0
			light.omni_attenuation = 1.4
			light.shadow_enabled = (q >= 2 and i % 2 == 0) or (q == 1 and i % 3 == 0)
			light.distance_fade_enabled = true
			light.distance_fade_begin = 30.0
			light.distance_fade_shadow = 22.0
			light.distance_fade_length = 8.0
			parent.add_child(light)
			if main.has_method("_register_lantern_light"):
				main.call("_register_lantern_light", light)
			i += 1
		z -= 9.0


static func _window_glow(parent: Node3D) -> void:
	# Lamps inside the buildings: light spills from doors and windows onto the porches.
	# Unshadowed: they sit inside closed boxes and never need dynamic shadow maps.
	for p in [Vector3(-12.0, 2.2, 0.0), Vector3(-12.0, 4.6, 2.0), Vector3(12.0, 2.0, 0.0), Vector3(-12.0, 2.1, -18.5),
			Vector3(12.0, 2.2, -18.5), Vector3(12.0, 4.8, -17.0), Vector3(0.0, 2.6, -36.0), Vector3(26.0, 1.8, -22.5)]:
		var l := OmniLight3D.new()
		l.name = "Lamplit interior"
		l.position = p
		l.light_color = Color(1.0, 0.6, 0.3)
		l.light_energy = 2.8
		l.omni_range = 7.5
		l.shadow_enabled = false
		l.distance_fade_enabled = true
		l.distance_fade_begin = 28.0
		l.distance_fade_length = 8.0
		parent.add_child(l)


# ----------------------------------------------------------------- fire

static func _fire_barrel(main: Node, parent: Node3D, pos: Vector3) -> void:
	var root := Node3D.new()
	root.name = "Fire barrel"
	root.position = pos
	parent.add_child(root)
	root.add_child(PropKit.make("fire_barrel"))
	var body := StaticBody3D.new()
	var bcs := CollisionShape3D.new()
	var bsh := CylinderShape3D.new()
	bsh.radius = 0.32
	bsh.height = 0.9
	bcs.shape = bsh
	bcs.position.y = 0.45
	body.add_child(bcs)
	root.add_child(body)
	var glow := MeshInstance3D.new()
	var gm := CylinderMesh.new()
	gm.top_radius = 0.27
	gm.bottom_radius = 0.27
	gm.height = 0.02
	glow.mesh = gm
	var coal := StandardMaterial3D.new()
	coal.albedo_color = Color(0.1, 0.03, 0.01)
	coal.emission_enabled = true
	coal.emission = Color(1.0, 0.35, 0.08)
	coal.emission_energy_multiplier = 6.0
	coal.emission_operator = BaseMaterial3D.EMISSION_OP_MULTIPLY
	coal.emission_texture = Vfx.noise_tex()   # a bed of coals, some of them out
	coal.uv1_scale = Vector3.ONE * 3.0
	glow.material_override = coal
	glow.position.y = 0.78
	root.add_child(glow)
	root.add_child(_flames(Vector3(0, 0.9, 0), 0.28, 90, 1.1))
	root.add_child(_ember_spout(Vector3(0, 1.2, 0)))
	var q := clampi(int(Settings.data.get("quality", 2)), 0, 3)
	var light := OmniLight3D.new()
	light.name = "Barrel fire"
	light.position = Vector3(0, 1.4, 0)
	light.light_color = Color(1.0, 0.48, 0.16)
	light.light_energy = 3.2
	light.light_volumetric_fog_energy = 1.8 if q >= 2 else 0.0
	light.omni_range = 8.5
	light.shadow_enabled = q >= 1
	light.distance_fade_enabled = true
	light.distance_fade_begin = 30.0
	light.distance_fade_shadow = 22.0
	light.distance_fade_length = 8.0
	root.add_child(light)
	if main.has_method("_register_lantern_light"):
		main.call("_register_lantern_light", light)
	if ResourceLoader.exists(FIRE_LOOP):
		var s := AudioStreamPlayer3D.new()
		var orig = load(FIRE_LOOP)
		var w = orig.duplicate() if orig is AudioStreamWAV else orig
		if w is AudioStreamWAV:
			w.loop_mode = AudioStreamWAV.LOOP_FORWARD
			w.loop_begin = 0
			w.loop_end = int(w.get_length() * w.mix_rate)
		s.stream = w
		s.bus = "Ambience"
		s.volume_db = -9.5
		s.unit_size = 3.0
		s.max_distance = 16.0
		s.autoplay = true
		s.position = Vector3(0, 1.0, 0)
		root.add_child(s)


static func _soft_quad(color: Color, energy: float, size: float) -> QuadMesh:
	var q := QuadMesh.new()
	q.size = Vector2(size, size)
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	m.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
	m.vertex_color_use_as_albedo = true
	m.albedo_color = color * energy
	m.albedo_texture = _radial_texture()
	m.disable_receive_shadows = true
	q.material = m
	return q


static var _radial: Texture2D
static func _radial_texture() -> Texture2D:
	if _radial:
		return _radial
	var g := Gradient.new()
	g.set_color(0, Color(1, 1, 1, 1))
	g.set_color(1, Color(1, 1, 1, 0))
	var t := GradientTexture2D.new()
	t.gradient = g
	t.fill = GradientTexture2D.FILL_RADIAL
	t.fill_from = Vector2(0.5, 0.5)
	t.fill_to = Vector2(0.5, 0.0)
	t.width = 64
	t.height = 64
	_radial = t
	return t


static func _flames(at: Vector3, radius: float, amount: int, height: float) -> GPUParticles3D:
	# Layered fire from the shared effects library: flame tongues, hot core, smoke, heat haze.
	return Vfx.fire(at, radius, height * 0.95, clampi(amount / 6, 10, 26))


## Sparks are short hot streaks along their flight, never discs.
static func _streaks(p: GPUParticles3D, energy: float, width: float, length: float) -> void:
	var q := _soft_quad(Color(1, 1, 1), energy, width)
	q.size = Vector2(width, length)
	(q.material as StandardMaterial3D).billboard_mode = BaseMaterial3D.BILLBOARD_DISABLED
	(q.material as StandardMaterial3D).cull_mode = BaseMaterial3D.CULL_DISABLED
	p.transform_align = GPUParticles3D.TRANSFORM_ALIGN_Z_BILLBOARD_Y_TO_VELOCITY
	p.draw_pass_1 = q


static func _ember_spout(at: Vector3) -> GPUParticles3D:
	var p := GPUParticles3D.new()
	p.name = "Embers"
	p.position = at
	p.amount = 40
	p.lifetime = 3.0
	var pm := ParticleProcessMaterial.new()
	pm.direction = Vector3.UP
	pm.spread = 25.0
	pm.initial_velocity_min = 1.0
	pm.initial_velocity_max = 2.4
	pm.gravity = Vector3(0.5, 0.35, 0.1)
	pm.turbulence_enabled = true
	pm.turbulence_noise_strength = 1.1
	pm.turbulence_noise_scale = 3.5
	pm.turbulence_influence_min = 0.02
	pm.turbulence_influence_max = 0.10
	pm.scale_min = 0.5
	pm.scale_max = 1.0
	var grad := Gradient.new()
	grad.set_color(0, Color(1.0, 0.52, 0.16, 1))
	grad.set_color(1, Color(1.0, 0.2, 0.0, 0))
	var gt := GradientTexture1D.new()
	gt.gradient = grad
	pm.color_ramp = gt
	p.process_material = pm
	_streaks(p, 3.2, 0.016, 0.085)
	p.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return p


static func _embers(parent: Node3D) -> void:
	# Ash and sparks carried down the whole street on the wind.
	var p := GPUParticles3D.new()
	p.name = "Embers on the wind"
	p.position = Vector3(0, 3.0, -6.0)
	p.amount = 260
	p.lifetime = 9.0
	p.preprocess = 9.0
	p.visibility_aabb = AABB(Vector3(-40, -6, -50), Vector3(80, 30, 100))
	var pm := ParticleProcessMaterial.new()
	pm.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_BOX
	pm.emission_box_extents = Vector3(22, 3, 34)
	pm.direction = Vector3(0.3, 1, 0.6)
	pm.spread = 40.0
	pm.initial_velocity_min = 0.2
	pm.initial_velocity_max = 0.7
	pm.gravity = Vector3(0.45, 0.12, 0.3)
	pm.turbulence_enabled = true
	pm.turbulence_noise_strength = 0.8
	pm.turbulence_noise_scale = 6.0
	pm.scale_min = 0.5
	pm.scale_max = 1.3
	var grad := Gradient.new()
	grad.set_color(0, Color(1.0, 0.5, 0.15, 0))
	grad.add_point(0.15, Color(1.0, 0.55, 0.2, 1))
	grad.set_color(grad.get_point_count() - 1, Color(0.8, 0.15, 0.0, 0))
	var gt := GradientTexture1D.new()
	gt.gradient = grad
	pm.color_ramp = gt
	p.process_material = pm
	_streaks(p, 2.4, 0.018, 0.05)
	p.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(p)


static func _smoke_column(parent: Node3D, pos: Vector3) -> void:
	# Something is burning out past the edge of town: a dark column lit from below.
	var root := Node3D.new()
	root.name = "Distant fire"
	root.position = pos
	parent.add_child(root)
	PropKit.scan(root, "stone_fire_pit", Vector3.ZERO, 0.0, 1.8)
	PropKit.scan(root, "dead_tree_trunk_02", Vector3(-1.3, 0.0, 0.6), 0.7, 0.9)
	PropKit.scan(root, "dead_tree_trunk_02", Vector3(1.1, 0.0, -0.8), 2.2, 0.75)
	root.add_child(_flames(Vector3(0, 0.45, 0), 0.85, 100, 1.5))
	var light := OmniLight3D.new()
	light.position = Vector3(0, 2.0, 0)
	light.light_color = Color(1.0, 0.42, 0.14)
	light.light_energy = 6.0
	light.omni_range = 16.0
	light.light_volumetric_fog_energy = 3.0
	root.add_child(light)
	var p := GPUParticles3D.new()
	p.name = "Smoke"
	p.position = Vector3(0, 2.5, 0)
	p.amount = 220
	p.lifetime = 12.0
	p.preprocess = 12.0
	p.visibility_aabb = AABB(Vector3(-20, -2, -20), Vector3(40, 50, 40))
	var pm := ParticleProcessMaterial.new()
	pm.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_SPHERE
	pm.emission_sphere_radius = 1.2
	pm.direction = Vector3.UP
	pm.spread = 10.0
	pm.initial_velocity_min = 2.0
	pm.initial_velocity_max = 3.0
	pm.gravity = Vector3(0.7, 0.2, 0.3)
	pm.scale_min = 4.0
	pm.scale_max = 6.5
	var curve := Curve.new()
	curve.add_point(Vector2(0, 0.4))
	curve.add_point(Vector2(1, 2.4))
	var ct := CurveTexture.new()
	ct.curve = curve
	pm.scale_curve = ct
	var grad := Gradient.new()
	grad.set_color(0, Color(0.35, 0.16, 0.08, 0.0))
	grad.add_point(0.1, Color(0.2, 0.14, 0.12, 0.22))
	grad.set_color(grad.get_point_count() - 1, Color(0.08, 0.07, 0.08, 0.0))
	var gt := GradientTexture1D.new()
	gt.gradient = grad
	pm.color_ramp = gt
	p.process_material = pm
	var q := QuadMesh.new()
	q.size = Vector2(2, 2)
	var m := StandardMaterial3D.new()
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
	m.vertex_color_use_as_albedo = true
	m.albedo_texture = _radial_texture()
	m.roughness = 1.0
	q.material = m
	p.draw_pass_1 = q
	p.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	root.add_child(p)


# ----------------------------------------------------------------- wet mud

static func _puddles(parent: Node3D) -> void:
	# Wet patches are decals: they darken the dirt and make it glossy, so lanterns and the
	# afterglow reflect off the street without any hard-edged disc on top of it.
	var albedo := _wet_texture(false)
	var orm := _wet_texture(true)
	var rng := RandomNumberGenerator.new()
	rng.seed = 1891
	for i in 22:
		var d := Decal.new()
		d.name = "Wet mud"
		d.texture_albedo = albedo
		d.texture_orm = orm
		d.albedo_mix = 0.85
		d.modulate = Color(0.55, 0.5, 0.46)
		d.upper_fade = 0.2
		d.lower_fade = 0.2
		var w := rng.randf_range(1.6, 4.2)
		d.size = Vector3(w, 1.0, w * rng.randf_range(0.45, 0.9))
		d.position = Vector3(rng.randf_range(-6.0, 6.0), 0.0, rng.randf_range(STREET_Z_TO, STREET_Z_FROM))
		d.rotation.y = rng.randf() * TAU
		d.cull_mask = 1
		parent.add_child(d)


static func _wet_texture(is_orm: bool) -> ImageTexture:
	var n := FastNoiseLite.new()
	n.seed = 7
	n.frequency = 0.035
	n.fractal_octaves = 4
	var size := 128
	var img := Image.create(size, size, false, Image.FORMAT_RGBA8)
	for y in size:
		for x in size:
			var u := (float(x) / size - 0.5) * 2.0
			var v := (float(y) / size - 0.5) * 2.0
			var r := sqrt(u * u + v * v) + n.get_noise_2d(x, y) * 0.55
			var wet := clampf(1.0 - smoothstep(0.45, 0.95, r), 0.0, 1.0)
			var pool := clampf(1.0 - smoothstep(0.2, 0.5, r), 0.0, 1.0)
			if is_orm:
				# R occlusion, G roughness, B metallic. Standing water is near mirror-smooth.
				img.set_pixel(x, y, Color(1.0, lerpf(0.45, 0.04, pool), 0.0, wet))
			else:
				var c := lerpf(0.42, 0.12, pool)
				img.set_pixel(x, y, Color(c, c * 0.9, c * 0.8, wet))
	return ImageTexture.create_from_image(img)
