class_name Realism
extends RefCounted
## Photoreal pass: Poly Haven PBR materials, building retexturing, terrain material, lighting presets.

const PBR_ROOT := "res://assets/textures/pbr/"
const TOWN_HDRI := "res://assets/hdri/belfast_sunset_puresky.hdr"
const TOWN_SKY_YAW := -47.0
const TERRAIN_SHADER := preload("res://shaders/desert_terrain.gdshader")

static var _cache := {}


## Builds (and caches) a triplanar PBR material from a Poly Haven set.
## world_size = real-world metres one texture tile covers.
static func pbr(set_name: String, world_size: float = 2.0, tint: Color = Color.WHITE, metallic: float = 0.0, roughness_scale: float = 1.0, normal_strength: float = 1.0) -> StandardMaterial3D:
	var key := "%s|%.2f|%s|%.2f|%.2f|%.2f" % [set_name, world_size, tint.to_html(), metallic, roughness_scale, normal_strength]
	if _cache.has(key):
		return _cache[key]
	var dir := PBR_ROOT + set_name + "/"
	var m := StandardMaterial3D.new()
	m.albedo_texture = load(dir + "diff.jpg")
	m.albedo_color = tint
	if ResourceLoader.exists(dir + "nor.jpg"):
		m.normal_enabled = true
		m.normal_texture = load(dir + "nor.jpg")
		m.normal_scale = normal_strength
	if ResourceLoader.exists(dir + "rough.jpg"):
		m.roughness_texture = load(dir + "rough.jpg")
		m.roughness_texture_channel = BaseMaterial3D.TEXTURE_CHANNEL_RED
		m.roughness = roughness_scale
	if ResourceLoader.exists(dir + "ao.jpg"):
		m.ao_enabled = true
		m.ao_texture = load(dir + "ao.jpg")
		m.ao_light_affect = 0.6
	m.metallic = metallic
	m.uv1_triplanar = true
	m.uv1_world_triplanar = true
	m.uv1_triplanar_sharpness = 4.0
	var s := 1.0 / maxf(world_size, 0.01)
	m.uv1_scale = Vector3(s, s, s)
	m.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
	m.diffuse_mode = BaseMaterial3D.DIFFUSE_BURLEY
	_cache[key] = m
	return m


static func _desaturate(c: Color, amount: float, lift: float = 0.0) -> Color:
	var l := c.get_luminance()
	var g := Color(l, l, l).lerp(c, 1.0 - amount)
	return g.lerp(Color.WHITE, lift)


## Swap the stylised flat-colour materials of a town-kit building for weathered PBR surfaces.
static func retexture_building(root: Node) -> void:
	for node in root.find_children("*", "MeshInstance3D", true, false):
		var mi := node as MeshInstance3D
		if mi.mesh == null:
			continue
		for i in mi.mesh.get_surface_count():
			var src := mi.get_active_material(i)
			if src == null:
				continue
			var name := src.resource_name
			var base := Color.WHITE
			if src is BaseMaterial3D:
				base = (src as BaseMaterial3D).albedo_color
			var replacement := material_for(name, base, src)
			if OS.has_environment("ASHBELL_MATLOG"):
				print("MAT ", root.name.left(24), " | ", name, " | ", src.get_class(), " -> ", replacement != null)
			if replacement:
				mi.set_surface_override_material(i, replacement)
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON
		mi.material_overlay = grime_overlay()


static var _grime: ShaderMaterial

static func grime_overlay() -> ShaderMaterial:
	if _grime:
		return _grime
	var noise := FastNoiseLite.new()
	noise.seed = 77
	noise.frequency = 0.02
	noise.fractal_octaves = 5
	var tex := NoiseTexture2D.new()
	tex.width = 512
	tex.height = 512
	tex.seamless = true
	tex.noise = noise
	_grime = ShaderMaterial.new()
	_grime.shader = preload("res://shaders/building_grime.gdshader")
	_grime.set_shader_parameter("grime_noise", tex)
	return _grime


static func material_for(name: String, base: Color, src: Material) -> Material:
	var n := name.to_lower()
	if n.begins_with("sign"):
		if src is BaseMaterial3D:
			var s := (src as BaseMaterial3D).duplicate() as BaseMaterial3D
			s.roughness = 0.9
			s.albedo_color = Color(0.82, 0.78, 0.72)
			return s
		return null
	if n.begins_with("siding_raw") or n.begins_with("barn_board") or n == "log":
		return pbr("planks_brown_10", 1.6, Color(0.86, 0.80, 0.74))
	if n.begins_with("siding"):
		# Faded paint on board-and-batten.
		# Sun-bleached boards with only a ghost of the old paint (the painted-plank scan's red reads as blood).
		return pbr("raw_plank_wall", 2.6, _desaturate(base, 0.75, 0.35) * Color(1.15, 1.08, 1.0))
	if n == "deck":
		return pbr("raw_wooden_floor_01", 2.0, Color(0.78, 0.70, 0.62))
	if n.begins_with("wood_dark") or n == "door_wood":
		return pbr("old_wood_floor", 2.2, Color(0.62, 0.55, 0.50))
	if n.begins_with("wood") or n.ends_with("_wood") or n.begins_with("trim"):
		var t := Color(0.80, 0.72, 0.64)
		if n.begins_with("trim"):
			t = _desaturate(base, 0.5, 0.15) * 1.1
		return pbr("planks_brown_10", 1.2, t)
	if n == "tin":
		return pbr("corrugated_iron_02", 2.0, Color(0.85, 0.78, 0.72), 0.55, 1.0)
	if n == "iron" or n == "brass" or n == "bell":
		var tint := Color(0.75, 0.70, 0.62) if n == "iron" else Color(0.95, 0.75, 0.45)
		return pbr("metal_plate_02", 0.8, tint, 0.8 if n != "iron" else 0.6, 0.8)
	if n.begins_with("stone"):
		return pbr("red_sandstone_wall", 2.0, Color(0.95, 0.88, 0.80))
	if n == "brick":
		return pbr("factory_brick", 1.5, Color(0.9, 0.85, 0.82))
	if n == "dirt":
		return pbr("dry_ground_rocks", 3.0, Color(0.9, 0.82, 0.72))
	if n == "glass":
		var g := StandardMaterial3D.new()
		g.albedo_color = Color(0.04, 0.045, 0.05)
		g.roughness = 0.08
		g.metallic = 0.2
		g.specular = 0.7
		return g
	if n == "shingle":
		if src is BaseMaterial3D:
			var s2 := (src as BaseMaterial3D).duplicate() as BaseMaterial3D
			s2.roughness = 0.92
			s2.albedo_color = Color(0.7, 0.66, 0.62)
			return s2
	return null


static func terrain_material() -> ShaderMaterial:
	if _cache.has("terrain"):
		return _cache.terrain
	var m := ShaderMaterial.new()
	m.shader = TERRAIN_SHADER
	for pair in [["a", "gravelly_sand"], ["b", "dry_ground_rocks"], ["c", "red_mud_stones"]]:
		var dir: String = PBR_ROOT + pair[1] + "/"
		m.set_shader_parameter("albedo_" + pair[0], load(dir + "diff.jpg"))
		m.set_shader_parameter("normal_" + pair[0], load(dir + "nor.jpg"))
		m.set_shader_parameter("rough_" + pair[0], load(dir + "rough.jpg"))
	var noise := FastNoiseLite.new()
	noise.noise_type = FastNoiseLite.TYPE_SIMPLEX_SMOOTH
	noise.frequency = 0.004
	noise.fractal_octaves = 4
	var nt := NoiseTexture2D.new()
	nt.width = 512
	nt.height = 512
	nt.seamless = true
	nt.noise = noise
	m.set_shader_parameter("macro_noise", nt)
	_cache.terrain = m
	return m


## A large ground mesh: flat inside the playable town, rolling outside it.
static var _terrain_noise: FastNoiseLite

## Ground height of the desert terrain at world x/z (the town footprint is flat).
static func height_at(x: float, z: float, flat_radius: float = 34.0) -> float:
	if Frontier.enabled:
		return Frontier.height(x, z)
	if _terrain_noise == null:
		_terrain_noise = FastNoiseLite.new()
		_terrain_noise.seed = 1891
		_terrain_noise.frequency = 0.012
		_terrain_noise.fractal_octaves = 4
	var d := town_distance(x, z)
	var w := smoothstep(flat_radius, flat_radius + 50.0, d)
	var h := _terrain_noise.get_noise_2d(x, z) * 6.0 + pow(maxf(0.0, _terrain_noise.get_noise_2d(x * 0.3 + 300.0, z * 0.3)), 2.0) * 40.0
	return h * w - 0.06


## Elliptical distance from the town centre (street runs along Z).
static func town_distance(x: float, z: float) -> float:
	return Vector2(x, (z + 6.0) / 1.9).length()


static func build_terrain(parent: Node3D, half_size: float = 260.0, flat_radius: float = 34.0) -> MeshInstance3D:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var res := 160
	var step := half_size * 2.0 / res
	var heights := PackedFloat32Array()
	heights.resize((res + 1) * (res + 1))
	for zi in res + 1:
		for xi in res + 1:
			var x := -half_size + xi * step
			var z := -half_size + zi * step
			# Town footprint is a stretched ellipse along the street.
			heights[zi * (res + 1) + xi] = height_at(x, z, flat_radius)
	for zi in res:
		for xi in res:
			var idx := [zi * (res + 1) + xi, zi * (res + 1) + xi + 1, (zi + 1) * (res + 1) + xi, (zi + 1) * (res + 1) + xi + 1]
			var p := []
			for k in 4:
				var ix: int = idx[k] % (res + 1)
				var iz: int = idx[k] / (res + 1)
				p.append(Vector3(-half_size + ix * step, heights[idx[k]], -half_size + iz * step))
			for tri in [[0, 1, 2], [2, 1, 3]]:
				for t in tri:
					st.set_uv(Vector2(p[t].x, p[t].z))
					st.add_vertex(p[t])
	st.generate_normals()
	st.generate_tangents()
	var mi := MeshInstance3D.new()
	mi.name = "DesertTerrain"
	mi.mesh = st.commit()
	mi.material_override = terrain_material()
	parent.add_child(mi)
	# Collision: the playable area is flat; a heightmap keeps the outskirts walkable.
	var body := StaticBody3D.new()
	body.name = "DesertTerrainCollision"
	var shape := HeightMapShape3D.new()
	shape.map_width = res + 1
	shape.map_depth = res + 1
	shape.map_data = heights
	var cs := CollisionShape3D.new()
	cs.shape = shape
	cs.scale = Vector3(step, 1.0, step)
	body.add_child(cs)
	parent.add_child(body)
	return mi


## Golden-hour town lighting: low sun behind the chapel, dusty volumetric air.
static func setup_town_environment(env: Environment, sun: DirectionalLight3D) -> void:
	if ResourceLoader.exists(TOWN_HDRI):
		var pano := PanoramaSkyMaterial.new()
		pano.panorama = load(TOWN_HDRI)
		pano.energy_multiplier = 1.0
		var sky := Sky.new()
		sky.sky_material = pano
		sky.radiance_size = Sky.RADIANCE_SIZE_256
		env.background_mode = Environment.BG_SKY
		env.sky = sky
	# Turn the photographed sunset so its sun sits behind the scene's DirectionalLight.
	env.sky_rotation = Vector3(0.0, deg_to_rad(TOWN_SKY_YAW), 0.0)
	env.background_energy_multiplier = 1.0
	env.ambient_light_source = Environment.AMBIENT_SOURCE_SKY
	env.ambient_light_sky_contribution = 1.0
	env.ambient_light_energy = 0.42
	env.reflected_light_source = Environment.REFLECTION_SOURCE_SKY
	env.tonemap_mode = Environment.TONE_MAPPER_AGX
	env.tonemap_exposure = 1.05
	env.tonemap_agx_white = 8.0
	env.ssao_enabled = true
	env.ssao_radius = 1.6
	env.ssao_intensity = 2.0
	env.ssao_power = 1.4
	env.ssao_detail = 0.6
	env.ssil_enabled = true
	env.ssil_radius = 4.0
	env.ssil_intensity = 0.8
	env.ssr_enabled = false
	env.sdfgi_enabled = true
	env.sdfgi_cascades = 4
	env.sdfgi_min_cell_size = 0.2
	env.sdfgi_bounce_feedback = 0.5
	env.sdfgi_use_occlusion = true
	env.sdfgi_energy = 1.0
	env.glow_enabled = true
	env.glow_intensity = 0.35
	env.glow_bloom = 0.06
	env.glow_hdr_threshold = 1.0
	env.glow_blend_mode = Environment.GLOW_BLEND_MODE_SOFTLIGHT
	env.fog_enabled = true
	env.fog_mode = Environment.FOG_MODE_EXPONENTIAL
	env.fog_light_color = Color(0.72, 0.55, 0.42)
	env.fog_density = 0.0009
	env.fog_sun_scatter = 0.12
	env.fog_aerial_perspective = 0.35
	env.fog_sky_affect = 0.15
	env.volumetric_fog_enabled = true
	env.set_meta("wants_volumetric_fog", true)
	env.volumetric_fog_density = 0.0014
	env.volumetric_fog_albedo = Color(0.92, 0.78, 0.62)
	env.volumetric_fog_anisotropy = 0.45
	env.volumetric_fog_length = 90.0
	env.volumetric_fog_detail_spread = 1.6
	env.volumetric_fog_ambient_inject = 0.25
	env.volumetric_fog_sky_affect = 0.0
	env.volumetric_fog_temporal_reprojection_enabled = true
	env.adjustment_enabled = true
	env.adjustment_contrast = 1.18
	env.adjustment_saturation = 1.06
	env.set_meta("base_brightness", 1.0)
	if sun:
		# Low sun down the street, behind the chapel: long shadows toward the player.
		sun.rotation_degrees = Vector3(-13.0, 148.0, 0.0)
		sun.light_color = Color(1.0, 0.66, 0.40)
		sun.light_energy = 2.6
		sun.light_volumetric_fog_energy = 0.9
		sun.light_angular_distance = 0.8
		sun.shadow_enabled = true
		sun.shadow_blur = 1.2
		sun.directional_shadow_mode = DirectionalLight3D.SHADOW_PARALLEL_4_SPLITS
		sun.directional_shadow_max_distance = 140.0
		sun.directional_shadow_blend_splits = true


static func setup_mine_environment(env: Environment) -> void:
	env.tonemap_mode = Environment.TONE_MAPPER_AGX
	env.tonemap_exposure = 1.2
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_energy = 0.22
	env.ambient_light_color = Color(0.36, 0.36, 0.42)
	env.ssao_enabled = true
	env.ssao_radius = 1.2
	env.ssao_intensity = 2.4
	env.ssil_enabled = true
	env.ssil_intensity = 1.0
	env.glow_enabled = true
	env.glow_intensity = 0.7
	env.glow_bloom = 0.08
	env.glow_hdr_threshold = 0.9
	env.fog_enabled = true
	env.fog_light_color = Color(0.10, 0.065, 0.045)
	env.fog_density = 0.012
	env.volumetric_fog_enabled = true
	env.set_meta("wants_volumetric_fog", true)
	env.volumetric_fog_density = 0.014
	env.volumetric_fog_albedo = Color(0.62, 0.56, 0.50)
	env.volumetric_fog_anisotropy = 0.5
	env.volumetric_fog_emission = Color(0.006, 0.003, 0.002)
	env.volumetric_fog_length = 40.0
	env.adjustment_enabled = true
	env.adjustment_contrast = 1.12
	env.adjustment_saturation = 0.9
	env.set_meta("base_brightness", 1.0)


## Filmic camera: slight far blur, auto exposure.
static func camera_attributes() -> CameraAttributesPractical:
	var ca := CameraAttributesPractical.new()
	ca.dof_blur_far_enabled = true
	ca.dof_blur_far_distance = 70.0
	ca.dof_blur_far_transition = 60.0
	ca.dof_blur_amount = 0.04
	ca.auto_exposure_enabled = true
	ca.auto_exposure_scale = 0.4
	ca.auto_exposure_speed = 0.8
	ca.auto_exposure_min_sensitivity = 50.0
	ca.auto_exposure_max_sensitivity = 400.0
	return ca
