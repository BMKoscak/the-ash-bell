class_name MenuScene
extends SubViewportContainer
## Live title backdrop: the Ash Bell on its frame at the edge of Boot Hill, Red Hollow's
## false fronts dark behind it, lanterns and a fire barrel burning, embers in the wind.
## A slow camera drifts across it; the bell gives a slow toll now and then.

const TOWN_KIT := preload("res://assets/models/town/red_hollow_town.glb")
const BOOT_HILL_KIT := preload("res://assets/models/boot_hill/boot_hill_kit.glb")
const DUSK_HDRI := "res://assets/hdri/qwantani_dusk_2_puresky.hdr"

var viewport: SubViewport
var camera: Camera3D
var bell: AshBell
var _t := 0.0
var _next_toll := 6.0
var _post: ColorRect

signal tolled


func _ready() -> void:
	stretch = true
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	UIKit.full_rect(self)
	viewport = SubViewport.new()
	viewport.msaa_3d = Viewport.MSAA_2X
	viewport.use_taa = true
	viewport.screen_space_aa = Viewport.SCREEN_SPACE_AA_DISABLED
	viewport.positional_shadow_atlas_size = 4096
	viewport.audio_listener_enable_3d = true
	add_child(viewport)
	var world := Node3D.new()
	viewport.add_child(world)
	_environment(world)
	_set_dressing(world)
	camera = Camera3D.new()
	camera.fov = 46.0
	camera.attributes = _camera_attributes()
	world.add_child(camera)
	_place_camera(0.0)
	_post = ColorRect.new()
	_post.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var m := ShaderMaterial.new()
	m.shader = preload("res://shaders/post_grade.gdshader")
	for k in PostFx.LOOKS["night"].keys():
		m.set_shader_parameter(k, PostFx.LOOKS["night"][k])
	m.set_shader_parameter("grain", 0.03 if Settings.get_value("film_grain") else 0.0)
	m.set_shader_parameter("vignette", 0.5)
	_post.material = m


## The grade has to sit over the container, so the owner adds it as a sibling.
func grade_layer() -> ColorRect:
	UIKit.full_rect(_post)
	return _post


func _environment(world: Node3D) -> void:
	var env := Environment.new()
	env.background_mode = Environment.BG_SKY
	var sky := Sky.new()
	var pano := PanoramaSkyMaterial.new()
	if ResourceLoader.exists(DUSK_HDRI):
		pano.panorama = load(DUSK_HDRI)
	pano.energy_multiplier = 0.42
	sky.sky_material = pano
	sky.radiance_size = Sky.RADIANCE_SIZE_256
	env.sky = sky
	env.sky_rotation = Vector3(0, deg_to_rad(-150.0), 0)
	env.ambient_light_source = Environment.AMBIENT_SOURCE_SKY
	env.ambient_light_energy = 0.18
	env.tonemap_mode = Environment.TONE_MAPPER_AGX
	env.tonemap_exposure = 0.9
	env.ssao_enabled = true
	env.ssao_intensity = 1.6
	env.ssil_enabled = true
	env.glow_enabled = true
	env.glow_intensity = 0.8
	env.glow_bloom = 0.12
	env.glow_hdr_threshold = 0.85
	env.fog_enabled = true
	env.fog_light_color = Color(0.17, 0.18, 0.27)
	env.fog_density = 0.006
	env.fog_sky_affect = 0.25
	env.volumetric_fog_enabled = true
	env.volumetric_fog_density = 0.01
	env.volumetric_fog_albedo = Color(0.72, 0.68, 0.74)
	env.volumetric_fog_anisotropy = 0.55
	env.volumetric_fog_length = 60.0
	env.adjustment_enabled = true
	env.adjustment_contrast = 1.1
	var we := WorldEnvironment.new()
	we.environment = env
	world.add_child(we)
	# Last light low behind the chapel, and a cool moon from above.
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-7.0, 160.0, 0.0)
	sun.light_color = Color(1.0, 0.45, 0.22)
	sun.light_energy = 0.6
	sun.shadow_enabled = true
	sun.light_volumetric_fog_energy = 1.4
	world.add_child(sun)
	var moon := DirectionalLight3D.new()
	moon.rotation_degrees = Vector3(-55.0, -30.0, 0.0)
	moon.light_color = Color(0.55, 0.67, 1.0)
	moon.light_energy = 0.2
	moon.shadow_enabled = true
	world.add_child(moon)


func _set_dressing(world: Node3D) -> void:
	Frontier.enabled = false
	Winter.settle(1.0 if Winter.on() else 0.0)
	Realism.build_terrain(world, 120.0, 30.0)
	# Two storefronts down the street behind the bell.
	var kit := TOWN_KIT.instantiate()
	for spec in [["saloon", Vector3(-11.0, 0, -16.0), PI * 0.5], ["hotel", Vector3(11.5, 0, -18.0), -PI * 0.5], ["general_store", Vector3(-11.0, 0, -31.0), PI * 0.5], ["sheriff", Vector3(10.5, 0, -32.0), -PI * 0.5]]:
		var src := kit.find_child(spec[0], true, false) as Node3D
		if src:
			var b := src.duplicate() as Node3D
			b.transform = Transform3D(Basis(Vector3.UP, spec[2]), spec[1])
			world.add_child(b)
			for mi in b.find_children("*", "MeshInstance3D", true, false):
				if not String(mi.name).contains("_room"):
					(mi as MeshInstance3D).material_overlay = Realism.grime_overlay()
	kit.free()
	# The bell on its frame, lit from below by a brazier.
	PropKit.place(world, "bell_frame", Vector3.ZERO)
	bell = AshBell.new()
	bell.position = Vector3(0, 2.725, 0)
	world.add_child(bell)
	var glow := OmniLight3D.new()
	glow.position = Vector3(0.6, 1.4, 1.6)
	glow.light_color = Color(1.0, 0.55, 0.26)
	glow.light_energy = 2.2
	glow.omni_range = 9.0
	glow.shadow_enabled = true
	world.add_child(glow)
	var fire := Vfx.fire(Vector3(-1.9, 0.0, 1.4), 0.32, 1.0, 18)
	world.add_child(fire)
	var fire_light := OmniLight3D.new()
	fire_light.position = Vector3(-1.9, 1.2, 1.4)
	fire_light.light_color = Color(1.0, 0.5, 0.2)
	fire_light.light_energy = 3.0
	fire_light.omni_range = 10.0
	fire_light.shadow_enabled = true
	fire_light.set_meta("flicker", true)
	world.add_child(fire_light)
	PropKit.place(world, "fire_barrel", Vector3(-1.9, 0.0, 1.4))
	PropKit.place(world, "lamp_post", Vector3(-8.6, 0.0, -0.5), 0.4)
	var lamp := OmniLight3D.new()
	lamp.position = Vector3(-8.6, 2.6, -0.5)
	lamp.light_color = Color(1.0, 0.68, 0.36)
	lamp.light_energy = 1.4
	lamp.omni_range = 7.0
	world.add_child(lamp)
	# Graves in the foreground to the left.
	var hill := BOOT_HILL_KIT.instantiate()
	var rng := RandomNumberGenerator.new()
	rng.seed = 1891
	var graves := ["grave_cairn_a", "grave_headstone_a", "grave_board", "grave_cairn_b", "grave_headstone_b", "grave_cairn_c", "grave_board"]
	for i in graves.size():
		var src := hill.find_child(graves[i], true, false) as Node3D
		if src == null:
			continue
		var g := src.duplicate() as Node3D
		g.transform = Transform3D(Basis(Vector3.UP, rng.randf_range(-0.25, 0.25) + 0.5), Vector3(-3.6 - (i % 3) * 2.2 + rng.randf_range(-0.3, 0.3), 0, -3.0 - int(i / 3) * 2.6 + rng.randf_range(-0.3, 0.3)))
		world.add_child(g)
	for spec in [["fence_section", Vector3(-3.4, 0, -1.4), 0.1], ["fence_section", Vector3(-5.4, 0, -1.3), 0.05], ["fence_section", Vector3(-7.4, 0, -1.4), 0.12], ["grave_cross_fallen", Vector3(-2.6, 0, -2.4), 1.1]]:
		var s := hill.find_child(spec[0], true, false) as Node3D
		if s:
			var f := s.duplicate() as Node3D
			f.transform = Transform3D(Basis(Vector3.UP, spec[2]), spec[1])
			world.add_child(f)
	hill.free()
	world.add_child(_embers())
	if Winter.on():
		_long_night(world)


## Christmas at the bell: snow, a lit tree at the end of the fence, holly on the frame.
func _long_night(world: Node3D) -> void:
	var fall := Winter.snowfall(4200, Vector3(9, 0.5, 11), 8.0)
	(fall.draw_pass_1 as QuadMesh).size = Vector2(0.055, 0.055)
	fall.position = Vector3(-3.0, 8.0, -1.0)
	world.add_child(fall)
	var put := func(id: String, at: Vector3, yaw := 0.0, s := Vector3.ONE) -> Node3D:
		var n := PropKit.place(world, id, at, yaw, Winter.KIT)
		n.scale = s
		return n
	var spots: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://data/winter_tree.json"))
	var tree: Node3D = put.call("pine_tree", Vector3(-9.2, 0, -8.2), 0.6, Vector3.ONE * 0.86)
	var star: Node3D = PropKit.place(tree, "tree_star", Vector3(spots.star[0], spots.star[1], spots.star[2]), 0.0, Winter.KIT)
	for mi in star.find_children("*", "MeshInstance3D", true, false):
		var gold := StandardMaterial3D.new()
		gold.albedo_color = Color(0.86, 0.78, 0.58)
		gold.metallic = 0.9
		gold.roughness = 0.28
		gold.emission_enabled = true
		gold.emission = Color(1.0, 0.72, 0.32)
		gold.emission_energy_multiplier = 2.4
		mi.material_override = gold
	tree.add_child(Winter.flames(spots, 1.0))
	for spec in [[Vector3(0.6, 2.4, 2.8), 3.4, 8.0], [Vector3(0, 8.0, 0.8), 2.2, 9.0]]:
		var l := OmniLight3D.new()
		l.position = spec[0]
		l.light_color = Color(1.0, 0.66, 0.32)
		l.light_energy = spec[1]
		l.omni_range = spec[2]
		tree.add_child(l)
	put.call("presents", Vector3(-7.6, 0, -6.4), 0.5)
	var ring: Node3D = put.call("wreath", Vector3(0.0, 0.50, 1.02), 0.0, Vector3.ONE * 0.85)
	ring.rotation.x = -0.16
	put.call("garland", Vector3(0, 3.02, 0.36), 0.0, Vector3(1.05, 0.7, 1.0))
	put.call("snowman", Vector3(-5.9, 0, -3.6), 0.35, Vector3.ONE * 0.95)
	put.call("drift_b", Vector3(-4.6, 0, -1.2), PI, Vector3(1.4, 0.6, 0.8))
	put.call("drift_b", Vector3(1.3, 0, -0.5), 2.4, Vector3(0.7, 0.5, 0.7))


func _embers() -> GPUParticles3D:
	var p := GPUParticles3D.new()
	p.amount = 220
	p.lifetime = 9.0
	p.preprocess = 9.0
	p.visibility_aabb = AABB(Vector3(-30, -2, -30), Vector3(60, 20, 60))
	p.position = Vector3(-1.9, 0.6, 1.4)
	var pm := ParticleProcessMaterial.new()
	pm.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_SPHERE
	pm.emission_sphere_radius = 0.5
	pm.direction = Vector3(-0.4, 1, 0)
	pm.spread = 30.0
	pm.initial_velocity_min = 0.8
	pm.initial_velocity_max = 2.2
	pm.gravity = Vector3(-0.5, 0.25, 0)
	pm.turbulence_enabled = true
	pm.turbulence_noise_strength = 1.4
	pm.turbulence_noise_scale = 3.0
	pm.scale_min = 0.5
	pm.scale_max = 1.3
	var g := Gradient.new()
	g.colors = PackedColorArray([Color(1, 0.7, 0.3, 1), Color(1, 0.4, 0.1, 0.8), Color(0.6, 0.1, 0.0, 0)])
	var gt := GradientTexture1D.new()
	gt.gradient = g
	pm.color_ramp = gt
	p.process_material = pm
	var q := QuadMesh.new()
	q.size = Vector2(0.035, 0.035)
	var mat := StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	mat.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
	mat.vertex_color_use_as_albedo = true
	mat.albedo_texture = Vfx.soft_tex()
	mat.emission_enabled = true
	mat.emission = Color(1.0, 0.5, 0.15)
	mat.emission_energy_multiplier = 4.0
	q.material = mat
	p.draw_pass_1 = q
	return p


func _camera_attributes() -> CameraAttributesPractical:
	var ca := CameraAttributesPractical.new()
	ca.dof_blur_far_enabled = true
	ca.dof_blur_far_distance = 14.0
	ca.dof_blur_far_transition = 18.0
	ca.dof_blur_near_enabled = true
	ca.dof_blur_near_distance = 2.0
	ca.dof_blur_near_transition = 1.5
	ca.dof_blur_amount = 0.06
	return ca


## A slow arc in front of the bell, with a breath of handheld sway.
func _place_camera(t: float) -> void:
	var a := sin(t * 0.045) * 0.32
	var r := 7.6 + sin(t * 0.03) * 0.6
	var pos := Vector3(sin(a + 0.1) * r - 3.4, 1.6 + sin(t * 0.07) * 0.15, cos(a + 0.1) * r + 1.0)
	pos += Vector3(sin(t * 0.9) * 0.012, sin(t * 1.3) * 0.01, 0)
	camera.position = pos
	camera.look_at(Vector3(-3.4, 2.1, -2.0), Vector3.UP)


func _process(delta: float) -> void:
	_t += delta
	_place_camera(_t)
	_next_toll -= delta
	if _next_toll <= 0.0 and bell:
		_next_toll = randf_range(16.0, 24.0)
		bell.ring(0.32, 0.8)
		tolled.emit()
