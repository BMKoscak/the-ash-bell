extends Node3D

const PLAYER_SCRIPT = preload("res://scripts/player.gd")
const ENEMY_SCRIPT = preload("res://scripts/enemy.gd")
const DESERT_TEXTURE = preload("res://assets/textures/desert_ground_albedo.jpg")
const DRY_GROUND_PBR = preload("res://assets/textures/polyhaven/dry_ground_01/dry_ground_01_diff_2k.jpg")
const DRY_GROUND_NORMAL = preload("res://assets/textures/polyhaven/dry_ground_01/dry_ground_01_nor_gl_2k.jpg")
const DRY_GROUND_ROUGHNESS = preload("res://assets/textures/polyhaven/dry_ground_01/dry_ground_01_rough_2k.jpg")
const DRY_GROUND_AO = preload("res://assets/textures/polyhaven/dry_ground_01/dry_ground_01_ao_2k.jpg")
const RED_SAND_PBR = preload("res://assets/textures/polyhaven/red_sand/red_sand_diff_2k.jpg")
const RED_SAND_NORMAL = preload("res://assets/textures/polyhaven/red_sand/red_sand_nor_gl_2k.jpg")
const RED_SAND_ROUGHNESS = preload("res://assets/textures/polyhaven/red_sand/red_sand_rough_2k.jpg")
const RED_SAND_AO = preload("res://assets/textures/polyhaven/red_sand/red_sand_ao_2k.jpg")
const FRONTIER_WOOD_PBR = preload("res://assets/textures/polyhaven/dark_wooden_planks/dark_wooden_planks_diff_2k.jpg")
const FRONTIER_WOOD_NORMAL = preload("res://assets/textures/polyhaven/dark_wooden_planks/dark_wooden_planks_nor_gl_2k.jpg")
const FRONTIER_WOOD_ROUGHNESS = preload("res://assets/textures/polyhaven/dark_wooden_planks/dark_wooden_planks_rough_2k.jpg")
const FRONTIER_WOOD_AO = preload("res://assets/textures/polyhaven/dark_wooden_planks/dark_wooden_planks_ao_2k.jpg")
const HUD_SCRIPT = preload("res://scripts/ui/hud.gd")
const PAUSE_SCRIPT = preload("res://scripts/ui/pause_menu.gd")
const MINE_ROCK_TEXTURE = preload("res://assets/textures/mine_rock_albedo.jpg")
const STOREFRONT_WOOD_TEXTURE = preload("res://assets/textures/storefront_wood_albedo.jpg")
const AWNING_CANVAS_TEXTURE = preload("res://assets/textures/awning_canvas_albedo.jpg")
const ROOF_METAL_TEXTURE = preload("res://assets/textures/roof_metal_albedo.jpg")
const RUSTED_IRON_TEXTURE = preload("res://assets/textures/rusted_iron_albedo.jpg")
const DUST_PLUME_ATLAS = preload("res://assets/textures/dust_plume_atlas.jpg")
const DUST_PLUME_SHADER = preload("res://shaders/dust_plume_atlas.gdshader")
const QUARRY_SKY = preload("res://assets/environments/quarry_01_puresky_2k.hdr")
const RED_HOLLOW_DUSK_SKY = preload("res://assets/environments/red_hollow_dusk_360.jpg")
const RED_HOLLOW_STREET_SHADER = preload("res://shaders/red_hollow_road.gdshader")
const LANTERN_SCENE = preload("res://assets/models/polyhaven/lantern_01/Lantern_01_2k.gltf")
const BARREL_SCENE = preload("res://assets/models/polyhaven/wine_barrel_01/wine_barrel_01_2k.gltf")
const DESERT_BOULDER_SCENE = preload("res://assets/models/polyhaven/namaqualand_boulder_02/namaqualand_boulder_02_2k.gltf")
const DRY_ROOIBOS_BUSH_SCENE = preload("res://assets/models/polyhaven/wild_rooibos_bush/wild_rooibos_bush_2k.gltf")
const STAGECOACH_SCENE = preload("res://assets/models/mint_cc0/western_stagecoach.glb")
const SHERIFF_OFFICE_SCENE = preload("res://assets/models/mint_cc0/wild_west_sheriff_office.glb")
const WESTERN_SALOON_SCENE = preload("res://assets/models/grab3d_cc0/wild_west_saloon.glb")
const FRONTIER_SALOON_SCENE = preload("res://assets/models/vinish_cc_by/wild-west-town/western-saloon.glb")
const FRONTIER_SHERIFF_SCENE = preload("res://assets/models/vinish_cc_by/wild-west-town/sheriff-office.glb")
const FRONTIER_STORE_SCENE = preload("res://assets/models/vinish_cc_by/wild-west-town/general-store.glb")
const FRONTIER_HOTEL_SCENE = preload("res://assets/models/vinish_cc_by/wild-west-town/western-hotel.glb")
const FRONTIER_CHURCH_SCENE = preload("res://assets/models/vinish_cc_by/wild-west-town/frontier-church.glb")
const FRONTIER_STABLE_SCENE = preload("res://assets/models/vinish_cc_by/wild-west-town/livery-stable.glb")
const FRONTIER_BLACKSMITH_SCENE = preload("res://assets/models/vinish_cc_by/wild-west-town/blacksmith-shop.glb")
const FRONTIER_BANK_SCENE = preload("res://assets/models/vinish_cc_by/wild-west-town/western-bank.glb")
const FRONTIER_BARBER_SCENE = preload("res://assets/models/vinish_cc_by/wild-west-town/barber-shop-western.glb")
const FRONTIER_DEPOT_SCENE = preload("res://assets/models/vinish_cc_by/wild-west-town/train-depot.glb")
const FRONTIER_WATER_TOWER_SCENE = preload("res://assets/models/vinish_cc_by/wild-west-town/water-tower.glb")
const FRONTIER_OUTHOUSE_SCENE = preload("res://assets/models/vinish_cc_by/wild-west-town/outhouse.glb")
const ORE_CART_SCENE = preload("res://assets/models/red_hollow_ore_cart.glb")
const BELL_TOLL_SFX = preload("res://audio/sfx/bell_toll.wav")
const DEEP_KNOCK_SFX = preload("res://audio/sfx/deep_knock.wav")
const TITLE_MUSIC_PATH := "res://audio/red_hollow_theme.wav"
const TOWN_MUSIC_PATH := "res://audio/ash_on_the_wind.ogg"
const HUSK_COMBAT_MUSIC_PATH := "res://audio/six_chambers.ogg"
const SIEGE_MUSIC_PATH := "res://audio/boot_hill_rises.ogg"
const MARSHAL_MUSIC_PATH := "res://audio/the_cinder_marshal.mp3"
const MINE_MUSIC_PATH := "res://audio/the_red_vein.ogg"
const FOREMAN_MUSIC_PATH := "res://audio/the_foreman_below.mp3"
const ENDING_MUSIC_PATH := "res://audio/mara_is_alive.mp3"
const TOWN_AMBIENCE_PATH := "res://audio/sfx/red_hollow_wind_loop.wav"
const MINE_AMBIENCE_PATH := "res://audio/sfx/red_vein_mine_loop.wav"
const GRAVE_RISE_SFX = preload("res://audio/sfx/grave_rise.wav")
const AMMO_PICKUP_SFX = preload("res://audio/sfx/ammo_pickup.wav")
const CROW_SFX = preload("res://audio/sfx/crow_caws.wav")
const DISTANT_MOANS_SFX = preload("res://audio/sfx/husk_groan_2.wav")
const LANTERN_FIRE_SFX = preload("res://audio/sfx/lantern_fire.wav")
const BOSS_GRIND_SFX = preload("res://audio/sfx/boss_impact.wav")
var _ambient_timer := 8.0
var _eli_voice: AudioStreamPlayer
var _eli_cooldown := 0.0
var _lowhp_said := false

var player: CharacterBody3D
var marshal: CharacterBody3D
var level_root: Node3D
var world_environment: WorldEnvironment
var sun_light: DirectionalLight3D
var mara_actor: Node3D
var ash_bell_node: Node3D
var bell_pitch := 1.0
var _bell_light: OmniLight3D
var _bell_light_base := 1.0
var canvas: CanvasLayer
var hud: Control
var discovery: Discovery
var side_jobs: SideJobs
var spirits: Spirits
var horse: Horse
var pause_menu: Control
var boss_revealed := false
var music_player: AudioStreamPlayer
var music_tween: Tween
var ambience_player: AudioStreamPlayer
var ambience_tween: Tween
var lantern_lights: Array[OmniLight3D] = []
var lantern_flicker_time := 0.0
var active_music_path := ""
var active_ambience_path := ""
var combat_music_started := false
var game_started := false
var game_paused := false
var game_won := false
var chapter := 1
var post_fx: PostFx
var current_boss_title := "THE CINDER MARSHAL"
var bell_position := Vector3(0.0, 0.0, -29.0)
var mine_cage_position := Vector3(0.0, 0.0, -46.0)
var ammo_cache_positions: Array[Vector3] = [Vector3(-5.4, 0.0, 8.0), Vector3(5.5, 0.0, -12.0), Vector3(-4.6, 0.0, -24.5)]
var ammo_cache_taken: Array[bool] = [false, false, false]
var material_cache: Dictionary = {}
var dust_plumes: Array[Dictionary] = []
var dust_animation_time := 0.0
var _rng := RandomNumberGenerator.new()

const PALETTE := {
	"sand": Color(0.55, 0.39, 0.25),
	"road": Color(0.34, 0.25, 0.19),
	"wood": Color(0.31, 0.20, 0.13),
	"wood_light": Color(0.48, 0.30, 0.18),
	"wood_dark": Color(0.19, 0.14, 0.11),
	"roof": Color(0.18, 0.18, 0.17),
	"plaster": Color(0.63, 0.52, 0.39),
	"stone": Color(0.40, 0.37, 0.32),
	"glass": Color(0.09, 0.14, 0.17),
	"gold": Color(0.72, 0.47, 0.20),
	"dead_grass": Color(0.48, 0.38, 0.23),
	"cactus": Color(0.19, 0.31, 0.22),
	"glow": Color(1.0, 0.39, 0.09)
}

func _ready() -> void:
	set_meta("manages_fade", true)
	process_mode = Node.PROCESS_MODE_ALWAYS
	_rng.randomize()
	_register_inputs()
	chapter = Game.chapter_to_load
	_build_world()
	_create_player_and_marshal()
	_create_music()
	_build_interface()
	if chapter == 2:
		Frontier.enabled = false
		_setup_mine()
	elif chapter == 4:
		Frontier.enabled = false
		_build_town()
		_setup_chapter4()
	elif chapter == 5:
		Frontier.enabled = false
		_build_town()
		_setup_chapter5()
	elif chapter == 6:
		ammo_cache_positions = [Vector3(-2.6, 0.0, -22.5), Vector3(4.6, 0.0, -14.5), Vector3(-4.4, 0.0, 6.5), Vector3(4.4, 0.0, 14.0)]
		_build_town()
		NightTown.apply(self, world_environment.environment, sun_light, level_root)
		_setup_chapter6()
	else:
		_build_town()
		NightTown.apply(self, world_environment.environment, sun_light, level_root)
		if chapter == 3:
			_setup_chapter3()
	var added := AutoCollide.apply(level_root, OS.has_environment("ASHBELL_LOG_COLLIDE"))
	print("AutoCollide: %d prop boxes" % added)
	post_fx = PostFx.new()
	post_fx.name = "PostFx"
	add_child(post_fx)
	post_fx.look("mine" if chapter == 2 or chapter == 4 or chapter == 5 else "night")
	post_fx.follow(player.camera)
	_begin_chapter()

func _register_inputs() -> void:
	var bindings := {
		"move_left": KEY_A,
		"move_right": KEY_D,
		"move_forward": KEY_W,
		"move_back": KEY_S,
		"interact": KEY_E,
		"journal": KEY_J,
		"whistle": KEY_H,
	}
	for action in bindings:
		if not InputMap.has_action(action):
			InputMap.add_action(action)
		var event := InputEventKey.new()
		event.physical_keycode = bindings[action]
		if not InputMap.action_has_event(action, event):
			InputMap.action_add_event(action, event)

func _create_player_and_marshal() -> void:
	player = PLAYER_SCRIPT.new()
	player.name = "Player"
	add_child(player)
	player.global_position = Vector3(0.0, 0.0, 17.0)
	player.pause_requested.connect(_toggle_pause)
	player.health_changed.connect(_on_health_changed)
	player.ammo_changed.connect(_on_ammo_changed)
	player.enemy_hit_confirmed.connect(_on_enemy_hit_confirmed)
	marshal = ENEMY_SCRIPT.new()
	marshal.name = "CinderMarshal"
	marshal.set("archetype", "marshal")
	add_child(marshal)
	marshal.global_position = Vector3(0.0, 0.0, -2.0)
	marshal.setup(player)
	marshal.set_active(false)
	marshal.died.connect(_on_marshal_died)

func _create_music() -> void:
	music_player = AudioStreamPlayer.new()
	music_player.name = "RedHollowScore"
	music_player.process_mode = Node.PROCESS_MODE_ALWAYS
	music_player.volume_db = -10.0
	music_player.bus = "Music"
	music_player.finished.connect(_on_music_finished)
	add_child(music_player)
	ambience_player = AudioStreamPlayer.new()
	ambience_player.name = "RedHollowAmbience"
	ambience_player.process_mode = Node.PROCESS_MODE_ALWAYS
	ambience_player.volume_db = -9.0
	ambience_player.bus = "Ambience"
	add_child(ambience_player)
	_set_ambience_track(TOWN_AMBIENCE_PATH)

func _set_ambience_track(resource_path: String) -> void:
	if ambience_player == null:
		return
	if resource_path == active_ambience_path and ambience_player.playing:
		return
	if ambience_tween and ambience_tween.is_running():
		ambience_tween.kill()
	if resource_path.is_empty():
		if ambience_player.playing:
			ambience_tween = create_tween()
			ambience_tween.tween_property(ambience_player, "volume_db", -48.0, 0.85)
			ambience_tween.tween_callback(func(): ambience_player.stop())
		active_ambience_path = ""
		return
	var next_track := load(resource_path) as AudioStreamWAV
	if next_track == null:
		return
	next_track.loop_mode = AudioStreamWAV.LOOP_FORWARD
	next_track.loop_begin = 0
	next_track.loop_end = int(next_track.get_length() * next_track.mix_rate)
	if ambience_player.playing:
		ambience_tween = create_tween()
		ambience_tween.tween_property(ambience_player, "volume_db", -48.0, 0.50)
		ambience_tween.tween_callback(func():
			ambience_player.stop()
			ambience_player.stream = next_track
			ambience_player.volume_db = -48.0
			active_ambience_path = resource_path
			ambience_player.play()
		)
		ambience_tween.tween_property(ambience_player, "volume_db", -9.0, 1.15)
	else:
		ambience_player.stream = next_track
		ambience_player.volume_db = -9.0
		active_ambience_path = resource_path
		ambience_player.play()

func _on_music_finished() -> void:
	if is_instance_valid(music_player):
		music_player.play()

func _set_music_track(resource_path: String, fallback_path: String = "") -> void:
	if music_player == null:
		return
	var selected_path := resource_path if ResourceLoader.exists(resource_path) else fallback_path
	if selected_path.is_empty() or not ResourceLoader.exists(selected_path):
		return
	if selected_path == active_music_path and music_player.playing:
		return
	var next_track := load(selected_path) as AudioStream
	if next_track == null:
		return
	if music_tween and music_tween.is_running():
		music_tween.kill()
	if music_player.playing:
		music_tween = create_tween()
		music_tween.tween_property(music_player, "volume_db", -34.0, 0.28)
		music_tween.tween_callback(func():
			music_player.stop()
			music_player.stream = next_track
			music_player.volume_db = -34.0
			active_music_path = selected_path
			music_player.play()
		)
		music_tween.tween_property(music_player, "volume_db", -10.0, 0.62)
	else:
		music_player.stream = next_track
		music_player.volume_db = -10.0
		active_music_path = selected_path
		music_player.play()

func _build_world() -> void:
	world_environment = WorldEnvironment.new()
	world_environment.name = "WorldEnvironment"
	var environment := Environment.new()
	environment.background_mode = Environment.BG_SKY
	var sky := Sky.new()
	var sky_material := PanoramaSkyMaterial.new()
	# Nano Banana 3 created this equirectangular image at 21:9; the project copy is
	# resampled to Godot's 2:1 panorama ratio so the full horizon wraps correctly.
	sky_material.panorama = RED_HOLLOW_DUSK_SKY
	sky_material.energy_multiplier = 1.0
	sky_material.filter = true
	sky.sky_material = sky_material
	environment.sky = sky
	environment.ambient_light_source = Environment.AMBIENT_SOURCE_SKY
	environment.ambient_light_color = Color(0.62, 0.67, 0.77)
	environment.ambient_light_energy = 0.62
	environment.ambient_light_sky_contribution = 0.82
	environment.background_energy_multiplier = 1.0
	environment.tonemap_mode = Environment.TONE_MAPPER_AGX
	environment.tonemap_agx_white = 6.0
	environment.fog_enabled = true
	environment.fog_light_color = Color(0.38, 0.34, 0.34)
	environment.fog_density = 0.0032
	environment.fog_depth_begin = 28.0
	environment.fog_depth_end = 165.0
	# Preserve the generated dusk panorama while keeping atmospheric depth on geometry.
	environment.fog_sky_affect = 0.0
	environment.ssao_enabled = true
	environment.ssao_radius = 1.25
	environment.ssao_intensity = 1.35
	environment.ssao_power = 1.25
	environment.glow_enabled = true
	environment.glow_bloom = 0.035
	environment.glow_intensity = 0.42
	environment.glow_hdr_threshold = 1.25
	environment.volumetric_fog_enabled = true
	environment.volumetric_fog_density = 0.0012
	environment.volumetric_fog_albedo = Color(0.68, 0.56, 0.50)
	environment.volumetric_fog_emission = Color(0.009, 0.007, 0.007)
	environment.volumetric_fog_length = 110.0
	environment.volumetric_fog_sky_affect = 0.0
	world_environment.environment = environment
	add_child(world_environment)

	sun_light = DirectionalLight3D.new()
	sun_light.name = "LateDaySun"
	sun_light.rotation_degrees = Vector3(-47.0, -31.0, 0.0)
	sun_light.light_color = Color(1.0, 0.87, 0.72)
	sun_light.light_energy = 1.18
	sun_light.shadow_enabled = true
	sun_light.directional_shadow_max_distance = 90.0
	sun_light.light_angular_distance = 0.55
	add_child(sun_light)
	Realism.setup_town_environment(environment, sun_light)
	world_environment.camera_attributes = Realism.camera_attributes()

func _build_town() -> void:
	level_root = Node3D.new()
	level_root.name = "RedHollow"
	add_child(level_root)
	if chapter >= 4:
		# Cinder Rest: the same street a century older, under a cavern roof. No frontier above it.
		Realism.build_terrain(level_root, 90.0, 34.0)
	else:
		Frontier.setup()
		FrontierTerrain.build(level_root)
		FrontierScatter.build(level_root)
		FrontierSites.build(level_root)
		discovery = Discovery.new()
		discovery.name = "Discovery"
		level_root.add_child(discovery)
		discovery.setup(self)
		side_jobs = SideJobs.new()
		side_jobs.name = "Side jobs"
		level_root.add_child(side_jobs)
		side_jobs.setup(self, discovery.get("_glint_tex"))
		spirits = Spirits.new()
		spirits.name = "Desert spirits"
		level_root.add_child(spirits)
		spirits.setup(self, discovery.get("_glint_tex"))
		_build_gunsmith_bench()
		horse = Horse.new()
		horse.name = "Horse"
		level_root.add_child(horse)
		horse.global_position = Vector3(-12.0, Realism.height_at(-12.0, 34.0) + 0.2, 34.0)
		horse.rotation.y = 0.6
	_build_street_surface_detail()

	_build_frontier_town_assets()
	if chapter < 4:
		_build_telegraph_line()
	SetDressing.dress_town(level_root)
	_build_street_props()
	_build_ammo_caches()
	_add_ambient_dust("Sunlit Dust", Color(0.82, 0.68, 0.51), Vector3(29.0, 3.5, 48.0), 110)
	_add_drifting_dust_plume("Street dust devil · west", Vector3(-2.7, 0.92, 6.0), 1.05, 0.34, Vector3(0.84, 0.77, 0.67))
	_add_drifting_dust_plume("Street dust devil · east", Vector3(5.5, 0.9, -23.0), 0.92, 0.27, Vector3(0.78, 0.72, 0.65))
	_add_drifting_dust_plume("Street dust devil · outskirts", Vector3(-8.3, 0.75, 20.0), 1.25, 0.27, Vector3(0.89, 0.77, 0.61))

func _build_frontier_town_assets() -> void:
	# Red Hollow's storefronts, built in Blender (tools/blender/build_town.py): fronts on the
	# street, boardwalk edges on x = +-8.1.
	_place_storefront("saloon", "SALOON", -1, 0.0, 10.0, 2.3, 14.0, 7.2)
	_place_storefront("general_store", "GENERAL STORE", -1, -18.5, 10.0, 2.3, 11.0, 3.9)
	_place_storefront("sheriff", "SHERIFF  ·  JAIL", 1, 0.0, 9.0, 2.3, 9.0, 3.9)
	_place_storefront("hotel", "GRAND HOTEL", 1, -18.5, 11.0, 2.3, 14.0, 7.2)
	_place_storefront("livery", "LIVERY", -1, -17.5, 13.0, 0.0, 11.0, 3.9, -28.5)
	_place_storefront("bank", "RED HOLLOW BANK", -1, -36.0, 10.0, 0.0, 9.0, 3.9, -27.0)
	_place_storefront("blacksmith", "SMITHY", 1, -22.5, 8.0, 0.0, 8.0, 3.9, 27.0)
	_place_storefront("barber", "BARBER", 1, -37.0, 8.0, 1.6, 6.0, 3.9, 27.0)
	if _town_kit:
		_town_kit.free()
		_town_kit = null
	_place_town_building(FRONTIER_CHURCH_SCENE, "Frontier Church", Vector3(0.0, 0.0, -38.5), Vector3(7.4, 8.2, 11.8), 0.78)
	_place_town_building(FRONTIER_WATER_TOWER_SCENE, "Stave-built Water Tower", Vector3(27.0, 0.0, -5.5), Vector3(4.6, 10.8, 4.6))
	_place_town_building(FRONTIER_DEPOT_SCENE, "Frontier Train Depot", Vector3(-28.0, 0.0, 13.5), Vector3(18.5, 4.8, 11.5), 2.0)
	_place_town_building(FRONTIER_OUTHOUSE_SCENE, "Town Outhouse", Vector3(22.0, 0.0, -31.0), Vector3(1.45, 2.2, 1.45))
	_build_ash_bell_display()
	_build_boot_hill()

const TOWN_KIT := preload("res://assets/models/town/red_hollow_town.glb")
const SIGN_FONT := preload("res://assets/fonts/Rye-Regular.ttf")
const BOARDWALK_EDGE := 8.1
var _town_kit: Node3D

## One storefront from the town kit. `side` -1 = west of the street (front faces +X).
## With no explicit `x`, the boardwalk's outer edge lands on the street line.
func _place_storefront(id: String, sign_text: String, side: int, z: float, depth: float, porch: float, width: float, wall_h: float, x := INF) -> void:
	if _town_kit == null:
		_town_kit = TOWN_KIT.instantiate()
	var src := _town_kit.find_child(id, true, false) as Node3D
	if src == null:
		push_warning("Town kit has no " + id)
		return
	var cx := x if x != INF else side * (BOARDWALK_EDGE + porch + depth * 0.5)
	var body := StaticBody3D.new()
	body.name = id.capitalize() + " (Blender)"
	body.position = Vector3(cx, 0.0, z)
	body.rotation.y = PI * 0.5 if side < 0 else -PI * 0.5
	level_root.add_child(body)
	var model := src.duplicate() as Node3D
	model.transform = Transform3D.IDENTITY
	body.add_child(model)
	for mi in model.find_children("*", "MeshInstance3D", true, false):
		(mi as MeshInstance3D).material_overlay = Realism.grime_overlay()
	var cs := CollisionShape3D.new()
	var sh := BoxShape3D.new()
	sh.size = Vector3(width + 0.2, wall_h + 0.4, depth + 0.2)
	cs.shape = sh
	cs.position = Vector3(0, (wall_h + 0.4) * 0.5, 0)
	body.add_child(cs)
	if porch > 0.0:
		_boardwalk_collision(body, width, depth, porch)
	var anchor := model.find_child(id + "_sign", true, false) as Node3D
	if anchor:
		var lbl := Label3D.new()
		lbl.text = sign_text
		lbl.font = SIGN_FONT
		lbl.font_size = 96
		lbl.pixel_size = 0.0095 if sign_text.length() < 10 else 0.0068
		lbl.modulate = Color(0.93, 0.86, 0.70)
		lbl.outline_size = 0
		lbl.shaded = true
		lbl.double_sided = false
		lbl.position = Vector3(0, 0, 0.01)
		anchor.add_child(lbl)


## The boardwalk deck (named so footsteps sound on wood), a ramp along its street edge so
## the player walks up without a step, and the porch posts. Local space of a storefront.
func _boardwalk_collision(body: StaticBody3D, width: float, depth: float, porch: float) -> void:
	var deck := StaticBody3D.new()
	deck.name = "Boardwalk"
	body.add_child(deck)
	var add := func(size: Vector3, pos: Vector3, rot_x := 0.0) -> void:
		var cs := CollisionShape3D.new()
		var b := BoxShape3D.new()
		b.size = size
		cs.shape = b
		cs.position = pos
		cs.rotation.x = rot_x
		deck.add_child(cs)
	var z_out := depth * 0.5 + porch
	add.call(Vector3(width + 0.3, 0.22, porch - 0.45), Vector3(0, 0.11, depth * 0.5 + (porch - 0.45) * 0.5))
	var a := atan2(0.22, 0.5)
	add.call(Vector3(width + 0.3, 0.06, 0.62), Vector3(0, 0.11 - 0.03 * cos(a), z_out - 0.25 - 0.03 * sin(a)), a)
	var n_posts := maxi(2, roundi(width / 3.2)) + 1
	for k in n_posts:
		var x := -width * 0.5 + 0.1 + (width - 0.2) * k / float(n_posts - 1)
		add.call(Vector3(0.18, 3.2, 0.18), Vector3(x, 1.8, z_out - 0.12))


func _place_town_building(scene: PackedScene, building_name: String, center: Vector3, collision_size: Vector3, depth_offset: float = 0.0) -> void:
	var building := scene.instantiate() as Node3D
	building.name = building_name + " · vinish.dev CC BY 4.0"
	building.position = center
	level_root.add_child(building)
	Realism.retexture_building(building)
	if collision_size == Vector3.ZERO:
		return
	var collision_body := StaticBody3D.new()
	collision_body.name = building_name + " collision"
	collision_body.position = center
	var collision := CollisionShape3D.new()
	var collision_box := BoxShape3D.new()
	collision_box.size = collision_size
	collision.shape = collision_box
	collision.position = Vector3(0.0, collision_size.y * 0.5, depth_offset)
	collision_body.add_child(collision)
	level_root.add_child(collision_body)

func _build_ash_bell_display() -> void:
	# The chapter objective remains outside the church, at the end of the street.
	PropKit.place(level_root, "bell_frame", bell_position)
	_spawn_ash_bell(bell_position + Vector3(0.0, 2.725, 0.0))
	var bell_light := OmniLight3D.new()
	bell_light.position = bell_position + Vector3(0.0, 2.05, 0.0)
	bell_light.light_color = PALETTE.glow
	bell_light.light_energy = 1.1
	bell_light.omni_range = 6.0
	add_child(bell_light)
	_bell_light = bell_light
	_bell_light_base = bell_light.light_energy

## The scanned bronze bell on its oak beam; every strike of its clapper tolls, flares the
## bell light and shakes a running cutscene camera.
func _spawn_ash_bell(at: Vector3) -> void:
	var bell := AshBell.new()
	bell.name = "Ash Bell"
	bell.position = at
	level_root.add_child(bell)
	ash_bell_node = bell
	var voice := AudioStreamPlayer3D.new()
	voice.stream = BELL_TOLL_SFX
	voice.bus = "SFX"
	voice.unit_size = 14.0
	voice.max_distance = 160.0
	voice.position = Vector3(0, -0.6, 0)
	bell.add_child(voice)
	bell.struck.connect(func(strength: float) -> void:
		voice.pitch_scale = bell_pitch * randf_range(0.985, 1.015)
		voice.volume_db = linear_to_db(clampf(0.35 + strength, 0.35, 1.3))
		voice.play()
		if is_instance_valid(_director):
			_director.kick(0.08 + strength * 0.16)
		if is_instance_valid(_bell_light):
			_bell_light.light_energy = _bell_light_base * (1.0 + strength * 1.6)
			create_tween().tween_property(_bell_light, "light_energy", _bell_light_base, 0.9)
	)


func _build_sheriff_office() -> void:
	var office := SHERIFF_OFFICE_SCENE.instantiate() as Node3D
	office.name = "CC0 Wild West Sheriff Office"
	office.position = Vector3(13.0, 0.0, 0.0)
	office.scale = Vector3.ONE * 3.7
	level_root.add_child(office)
	var office_body := StaticBody3D.new()
	office_body.name = "Sheriff office collision"
	var office_shape := CollisionShape3D.new()
	var office_box := BoxShape3D.new()
	office_box.size = Vector3(7.1, 5.7, 6.3)
	office_shape.shape = office_box
	office_shape.position = Vector3(13.0, 2.85, 0.0)
	office_body.add_child(office_shape)
	level_root.add_child(office_body)

func _build_western_saloon(center: Vector3) -> void:
	var saloon := WESTERN_SALOON_SCENE.instantiate() as Node3D
	saloon.name = "CC0 Grab3D 2K PBR western saloon"
	saloon.position = center
	saloon.scale = Vector3.ONE * 0.88
	level_root.add_child(saloon)
	var saloon_body := StaticBody3D.new()
	saloon_body.name = "Western saloon collision"
	var saloon_shape := CollisionShape3D.new()
	var saloon_box := BoxShape3D.new()
	saloon_box.size = Vector3(8.8, 7.95, 9.35)
	saloon_shape.shape = saloon_box
	saloon_shape.position = Vector3(center.x, center.y + 3.95, center.z)
	saloon_body.add_child(saloon_shape)
	level_root.add_child(saloon_body)

func _build_shop(sign_text: String, center: Vector3, width: float, height: float, depth: float, wall_color: Color, roof_color: Color) -> void:
	var wall_pos := Vector3(center.x, height * 0.5, center.z)
	_add_box(sign_text + " body", Vector3(width, height, depth), wall_pos, wall_color)
	_add_box(sign_text + " roof", Vector3(width + 0.8, 0.48, depth + 0.8), Vector3(center.x, height + 0.12, center.z), roof_color)
	var front_z := center.z + depth * 0.5 + 0.05
	# Heavy corner posts and fascia give each timber front a legible silhouette.
	for side in [-1.0, 1.0]:
		_add_box(sign_text + " facade corner post", Vector3(0.28, height, 0.22), Vector3(center.x + side * (width * 0.5 - 0.16), height * 0.5, front_z + 0.10), PALETTE.wood_dark, false)
	_add_box(sign_text + " front fascia", Vector3(width - 0.38, 0.22, 0.20), Vector3(center.x, height - 0.36, front_z + 0.10), PALETTE.wood_light, false)
	_add_box(sign_text + " lower facade rail", Vector3(width - 0.38, 0.20, 0.20), Vector3(center.x, 0.38, front_z + 0.10), PALETTE.wood_dark, false)
	_add_box(sign_text + " porch awning", Vector3(width * 0.78, 0.20, 1.65), Vector3(center.x, 3.15, front_z + 0.85), roof_color, true, Vector3(-5.0, 0.0, 0.0))
	_add_box(sign_text + " awning valance canvas", Vector3(width * 0.78, 0.29, 0.14), Vector3(center.x, 2.98, front_z + 1.67), Color.WHITE, false)
	for side in [-1.0, 1.0]:
		_add_box(sign_text + " porch post", Vector3(0.18, 3.0, 0.18), Vector3(center.x + side * width * 0.34, 1.5, front_z + 1.55), PALETTE.wood_dark)
		var window_x: float = center.x + float(side) * width * 0.32
		_add_box(sign_text + " window glass", Vector3(1.25, 1.35, 0.08), Vector3(window_x, 3.35, front_z + 0.095), PALETTE.glass, false)
		for frame_side in [-1.0, 1.0]:
			_add_box(sign_text + " window frame", Vector3(0.13, 1.56, 0.15), Vector3(window_x + frame_side * 0.70, 3.35, front_z + 0.17), PALETTE.wood_dark, false)
		_add_box(sign_text + " window frame", Vector3(1.52, 0.14, 0.15), Vector3(window_x, 4.13, front_z + 0.17), PALETTE.wood_light, false)
		_add_box(sign_text + " window sill", Vector3(1.68, 0.16, 0.27), Vector3(window_x, 2.55, front_z + 0.19), PALETTE.wood_light, false)
		_add_box(sign_text + " shutter", Vector3(0.28, 1.12, 0.13), Vector3(window_x - 0.88, 3.34, front_z + 0.18), PALETTE.wood_light, false)
		_add_box(sign_text + " shutter", Vector3(0.28, 1.12, 0.13), Vector3(window_x + 0.88, 3.34, front_z + 0.18), PALETTE.wood_light, false)
	# Recessed plank doors and ironwork make the entrances read clearly at street level.
	_add_box(sign_text + " door frame", Vector3(2.12, 2.92, 0.20), Vector3(center.x, 1.48, front_z + 0.12), PALETTE.wood_dark, false)
	_add_box(sign_text + " door panel", Vector3(1.82, 2.64, 0.12), Vector3(center.x, 1.44, front_z + 0.24), PALETTE.wood_light, false)
	for plank_index in range(5):
		var plank_x := center.x - 0.72 + float(plank_index) * 0.36
		_add_box(sign_text + " door plank", Vector3(0.025, 2.45, 0.035), Vector3(plank_x, 1.44, front_z + 0.32), PALETTE.wood_dark, false)
	for rail_y in [0.48, 1.42, 2.39]:
		_add_box(sign_text + " door cross rail", Vector3(1.82, 0.11, 0.08), Vector3(center.x, rail_y, front_z + 0.33), PALETTE.wood_dark, false)
	_add_box(sign_text + " door threshold", Vector3(2.25, 0.16, 0.48), Vector3(center.x, 0.09, front_z + 0.32), PALETTE.wood_light, false)
	var door_knob := _add_cylinder(sign_text + " brass door knob", 0.055, 0.10, Vector3(center.x + 0.62, 1.35, front_z + 0.39), Color(0.61, 0.40, 0.16), null, 12)
	door_knob.rotation_degrees.x = 90.0
	_add_box(sign_text + " signboard", Vector3(width * 0.58, 0.68, 0.16), Vector3(center.x, height - 0.8, front_z + 0.11), Color(0.19, 0.14, 0.11), false)
	for side in [-1.0, 1.0]:
		_add_box(sign_text + " sign trim", Vector3(0.13, 0.84, 0.18), Vector3(center.x + side * width * 0.30, height - 0.8, front_z + 0.20), PALETTE.wood_light, false)
	_add_box(sign_text + " sign trim", Vector3(width * 0.62, 0.12, 0.18), Vector3(center.x, height - 0.39, front_z + 0.20), PALETTE.wood_light, false)
	_add_box(sign_text + " sign trim", Vector3(width * 0.62, 0.12, 0.18), Vector3(center.x, height - 1.21, front_z + 0.20), PALETTE.wood_light, false)
	_add_wall_sign(sign_text, Vector3(center.x, height - 0.78, front_z + 0.22), 43, Color(0.89, 0.72, 0.46))
	for side in [-1.0, 1.0]:
		_add_shop_lantern(Vector3(center.x + side * (width * 0.42), 4.35, front_z + 0.35))
	for i in range(4):
		_add_box(sign_text + " step", Vector3(2.4 + i * 0.45, 0.20, 0.44), Vector3(center.x, 0.11 + i * 0.20, front_z + 1.3 + i * 0.42), PALETTE.wood_light)
	_add_box(sign_text + " rail", Vector3(width * 0.64, 0.10, 0.14), Vector3(center.x, 1.1, front_z + 1.55), PALETTE.wood_dark, false)

func _add_shop_lantern(position_value: Vector3) -> void:
	_add_box("Shop lantern wall bracket", Vector3(0.12, 0.10, 0.52), position_value + Vector3(0.0, 0.22, 0.12), PALETTE.wood_dark, false)
	var lantern := LANTERN_SCENE.instantiate() as Node3D
	lantern.name = "Brass storefront lantern"
	lantern.position = position_value
	lantern.scale = Vector3.ONE * 0.64
	level_root.add_child(lantern)
	var light := OmniLight3D.new()
	light.name = "Warm storefront glow"
	light.position = position_value
	light.light_color = Color(1.0, 0.53, 0.25)
	light.light_energy = 0.72
	light.omni_range = 5.2
	light.shadow_enabled = false
	level_root.add_child(light)
	_register_lantern_light(light)

func _build_chapel() -> void:
	var z := -34.0
	var wall := Color(0.57, 0.49, 0.37)
	var roof := Color(0.16, 0.17, 0.17)
	_add_box("Chapel left wall", Vector3(0.55, 8.0, 18.0), Vector3(-6.0, 4.0, z), wall)
	_add_box("Chapel right wall", Vector3(0.55, 8.0, 18.0), Vector3(6.0, 4.0, z), wall)
	_add_box("Chapel rear wall", Vector3(12.0, 8.0, 0.55), Vector3(0.0, 4.0, z - 8.75), wall)
	_add_box("Chapel front left", Vector3(4.55, 8.0, 0.58), Vector3(-3.78, 4.0, z + 8.75), wall)
	_add_box("Chapel front right", Vector3(4.55, 8.0, 0.58), Vector3(3.78, 4.0, z + 8.75), wall)
	_add_box("Chapel door lintel", Vector3(3.0, 3.0, 0.58), Vector3(0.0, 6.5, z + 8.75), wall)
	_add_box("Chapel roof left", Vector3(7.5, 0.5, 20.0), Vector3(-2.85, 8.95, z), roof, true, Vector3(0.0, 0.0, 24.0))
	_add_box("Chapel roof right", Vector3(7.5, 0.5, 20.0), Vector3(2.85, 8.95, z), roof, true, Vector3(0.0, 0.0, -24.0))
	_add_box("Chapel porch roof", Vector3(7.0, 0.38, 2.6), Vector3(0.0, 6.1, z + 11.0), roof)
	for x in [-2.9, 2.9]:
		_add_box("Chapel porch pillar", Vector3(0.22, 5.8, 0.22), Vector3(x, 2.9, z + 11.65), wall)
	for i in range(4):
		_add_box("Chapel steps", Vector3(4.4 + i * 0.55, 0.18, 0.55), Vector3(0.0, 0.09 + i * 0.16, z + 9.5 + i * 0.5), Color(0.45, 0.39, 0.31))
	_add_box("Chapel steeple", Vector3(2.0, 4.3, 2.0), Vector3(0.0, 11.0, z + 5.2), Color(0.38, 0.33, 0.27))
	_add_box("Steeple cap", Vector3(3.1, 0.3, 3.1), Vector3(0.0, 13.2, z + 5.2), roof)
	_add_cylinder("Chapel cross", 0.10, 2.2, Vector3(0.0, 14.2, z + 5.2), Color(0.71, 0.57, 0.34), null, 8)
	_spawn_ash_bell(bell_position + Vector3(0.0, 2.725, 0.0))
	_add_box("Altar", Vector3(3.2, 1.0, 1.0), Vector3(0.0, 0.5, -38.5), Color(0.25, 0.17, 0.12))
	var bell_light := OmniLight3D.new()
	bell_light.position = bell_position + Vector3(0.0, 2.0, 0.0)
	bell_light.light_color = PALETTE.glow
	bell_light.light_energy = 1.7
	bell_light.omni_range = 8.0
	add_child(bell_light)
	_bell_light = bell_light
	_bell_light_base = bell_light.light_energy
	_add_sign("CHAPEL", Vector3(0.0, 7.15, z + 9.15), 48, Color(0.91, 0.73, 0.49))

func _build_water_tower() -> void:
	var x := 27.0
	var z := -5.5
	for dx in [-1.45, 1.45]:
		for dz in [-1.45, 1.45]:
			_add_box("Water tower leg", Vector3(0.24, 8.2, 0.24), Vector3(x + dx, 4.1, z + dz), PALETTE.wood_dark, true, Vector3(0.0, 0.0, dx * 2.0))
	_add_box("Tower crossbeam", Vector3(4.3, 0.24, 0.24), Vector3(x, 6.8, z), PALETTE.wood_light)
	_add_cylinder("Water tank", 2.1, 3.4, Vector3(x, 9.3, z), Color(0.25, 0.28, 0.27), null, 10)
	_add_cylinder("Tank lid", 2.16, 0.2, Vector3(x, 11.0, z), Color(0.18, 0.21, 0.20), null, 10)
	_add_sign("WATER", Vector3(x, 9.0, z + 2.08), 36, Color(0.83, 0.73, 0.54))

func _build_telegraph_line() -> void:
	var pole_z_positions: Array[float] = [17.0, 6.5, -11.5, -29.5, -43.0]
	for x in [-7.0, 7.0]:
		for z in pole_z_positions:
			PropKit.place(level_root, "telegraph_pole", Vector3(x, 0.0, z))
		for side in [-1.0, 1.0]:
			_add_telegraph_wire(x + side * 0.83, pole_z_positions)

func _add_telegraph_wire(x: float, pole_z_positions: Array[float]) -> void:
	var wire_material := StandardMaterial3D.new()
	wire_material.albedo_color = Color(0.045, 0.039, 0.034)
	wire_material.metallic = 0.58
	wire_material.roughness = 0.48
	var mesh_builder := SurfaceTool.new()
	mesh_builder.begin(Mesh.PRIMITIVE_TRIANGLES)
	var radius := 0.013
	var ring_count := 6
	var span_segments := 12
	for span_index in range(pole_z_positions.size() - 1):
		var z_start := pole_z_positions[span_index]
		var z_end := pole_z_positions[span_index + 1]
		for segment in range(span_segments):
			var t0 := float(segment) / float(span_segments)
			var t1 := float(segment + 1) / float(span_segments)
			var z0: float = lerpf(z_start, z_end, t0)
			var z1: float = lerpf(z_start, z_end, t1)
			var center0 := Vector3(x, 7.98 - sin(t0 * PI) * 0.42, z0)
			var center1 := Vector3(x, 7.98 - sin(t1 * PI) * 0.42, z1)
			for ring in range(ring_count):
				var angle0 := TAU * float(ring) / float(ring_count)
				var angle1 := TAU * float(ring + 1) / float(ring_count)
				var offset0 := Vector3(cos(angle0) * radius, sin(angle0) * radius, 0.0)
				var offset1 := Vector3(cos(angle1) * radius, sin(angle1) * radius, 0.0)
				var p00 := center0 + offset0
				var p10 := center1 + offset0
				var p11 := center1 + offset1
				var p01 := center0 + offset1
				mesh_builder.add_vertex(p00)
				mesh_builder.add_vertex(p10)
				mesh_builder.add_vertex(p11)
				mesh_builder.add_vertex(p00)
				mesh_builder.add_vertex(p11)
				mesh_builder.add_vertex(p01)
	mesh_builder.generate_normals()
	var wire_mesh := MeshInstance3D.new()
	wire_mesh.name = "Sagging black telegraph wire"
	wire_mesh.mesh = mesh_builder.commit()
	wire_mesh.material_override = wire_material
	level_root.add_child(wire_mesh)

func _build_cacti_and_scrub() -> void:
	var points := [
		Vector3(-23.0, 0.0, 16.0), Vector3(24.0, 0.0, 15.0),
		Vector3(-22.0, 0.0, -8.0), Vector3(23.0, 0.0, -20.0),
		Vector3(-25.0, 0.0, -34.0), Vector3(21.0, 0.0, -42.0),
		Vector3(-17.0, 0.0, 30.0), Vector3(19.0, 0.0, 31.0)
	]
	for point in points:
		_build_cactus(point)
	_build_desert_shrubs()

func _build_desert_shrubs() -> void:
	# Each scanned clump is a small five-variant group; instances are rotated and
	# scaled to break repetition while keeping vegetation out of the street.
	var shrub_positions := [
		Vector3(-29.0, 0.0, 4.0), Vector3(30.0, 0.0, 6.5),
		Vector3(-30.0, 0.0, -12.0), Vector3(32.0, 0.0, -15.0),
		Vector3(-25.0, 0.0, -26.0), Vector3(31.5, 0.0, -42.0),
		Vector3(-18.5, 0.0, -45.0), Vector3(18.5, 0.0, 37.0),
		Vector3(-31.0, 0.0, 33.0), Vector3(26.0, 0.0, 29.0),
		Vector3(-23.0, 0.0, -48.0), Vector3(29.0, 0.0, 35.0)
	]
	for index in range(shrub_positions.size()):
		var shrub := DRY_ROOIBOS_BUSH_SCENE.instantiate() as Node3D
		shrub.name = "CC0 scanned wild rooibos desert shrub %02d" % (index + 1)
		shrub.position = shrub_positions[index]
		shrub.rotation.y = _rng.randf_range(-PI, PI)
		var shrub_scale := _rng.randf_range(0.78, 1.18)
		shrub.scale = Vector3.ONE * shrub_scale
		level_root.add_child(shrub)

func _build_desert_boulders() -> void:
	var placements := [
		[Vector3(-30.0, 0.04, 27.0), 22.0, 1.22],
		[Vector3(31.5, 0.04, 19.0), -31.0, 0.92],
		[Vector3(-31.0, 0.04, -19.0), 47.0, 1.34]
	]
	for placement in placements:
		var rock_position: Vector3 = placement[0]
		var rock_yaw: float = placement[1]
		var rock_scale: float = placement[2]
		var rock_body := StaticBody3D.new()
		rock_body.name = "Namaqualand scanned desert boulder"
		rock_body.position = rock_position
		rock_body.rotation_degrees.y = rock_yaw
		rock_body.scale = Vector3.ONE * rock_scale
		var rock_visual := DESERT_BOULDER_SCENE.instantiate() as Node3D
		rock_visual.name = "Poly Haven 2K sandstone boulder"
		rock_body.add_child(rock_visual)
		var collision_shape := CollisionShape3D.new()
		var rock_collision := BoxShape3D.new()
		rock_collision.size = Vector3(2.55, 0.90, 1.25)
		collision_shape.shape = rock_collision
		collision_shape.position = Vector3(0.08, 0.38, 0.01)
		rock_body.add_child(collision_shape)
		level_root.add_child(rock_body)

func _build_cactus(point: Vector3) -> void:
	_add_cylinder("Saguaro", 0.40, 2.7, point + Vector3(0.0, 1.35, 0.0), PALETTE.cactus, null, 16)
	var arm_left := _add_cylinder("Cactus arm", 0.23, 1.25, point + Vector3(-0.56, 1.65, 0.0), PALETTE.cactus, null, 16)
	arm_left.rotation_degrees.z = -90.0
	var arm_right := _add_cylinder("Cactus arm", 0.22, 1.10, point + Vector3(0.58, 1.95, 0.0), PALETTE.cactus, null, 16)
	arm_right.rotation_degrees.z = 90.0
	_add_box("Cactus thorn", Vector3(0.055, 0.11, 0.055), point + Vector3(0.15, 1.2, -0.34), Color(0.72, 0.62, 0.43), false)

func _build_street_props() -> void:
	var coach_body := StaticBody3D.new()
	coach_body.name = "CC0 Western stagecoach collision"
	coach_body.position = Vector3(-6.5, 0.0, 11.0)
	var coach_shape := CollisionShape3D.new()
	var coach_box := BoxShape3D.new()
	coach_box.size = Vector3(1.55, 2.25, 3.55)
	coach_shape.shape = coach_box
	coach_shape.position.y = 1.12
	coach_body.add_child(coach_shape)
	var coach := STAGECOACH_SCENE.instantiate() as Node3D
	coach.name = "CC0 weathered Western stagecoach"
	coach.scale = Vector3.ONE * 1.8
	coach_body.add_child(coach)
	level_root.add_child(coach_body)
	for point in [Vector3(-18.0, 0.0, 2.0), Vector3(18.5, 0.0, -16.0), Vector3(9.0, 0.0, -9.0)]:
		var barrel := BARREL_SCENE.instantiate() as Node3D
		barrel.name = "Poly Haven wine barrel"
		barrel.position = point
		barrel.rotation.y = _rng.randf_range(-PI, PI)
		level_root.add_child(barrel)

func _build_street_surface_detail() -> void:
	_add_hoofprint_trails()
	_add_roadside_gravel()

func _add_hoofprint_trails() -> void:
	var hoof_mesh := SphereMesh.new()
	hoof_mesh.radius = 0.5
	hoof_mesh.height = 0.32
	hoof_mesh.radial_segments = 8
	hoof_mesh.rings = 4
	var hoof_material := _textured_material(
		"dark_compacted_hoofprints",
		RED_SAND_PBR,
		Color(0.78, 0.68, 0.58),
		Vector3(1.0, 1.0, 1.0),
		1.0,
		0.0,
		true,
		RED_SAND_NORMAL,
		RED_SAND_ROUGHNESS,
		RED_SAND_AO
	)
	hoof_material.vertex_color_use_as_albedo = true
	hoof_material.normal_scale = 0.38
	hoof_mesh.material = hoof_material
	var placements: Array[Transform3D] = []
	var colors: Array[Color] = []
	var trail_centers := [-3.2, 3.0, -1.35, 1.55]
	for trail_index in range(trail_centers.size()):
		for step in range(19):
			var base_z := 34.0 - float(step) * 1.27 + float(trail_index) * 3.35 + _rng.randf_range(-0.12, 0.12)
			for side in [-1.0, 1.0]:
				var x: float = trail_centers[trail_index] + sin(float(step) * 0.22 + float(trail_index)) * 0.20 + side * 0.18
				var z: float = base_z + side * 0.12
				var yaw := _rng.randf_range(-0.25, 0.25)
				var stamp_scale := Vector3(_rng.randf_range(0.085, 0.12), 0.020, _rng.randf_range(0.12, 0.16))
				var stamp_basis := Basis(Vector3.UP, yaw).scaled(stamp_scale)
				placements.append(Transform3D(stamp_basis, Vector3(x, -0.0299, z)))
				var shade := _rng.randf_range(0.78, 1.0)
				colors.append(Color(shade, shade * _rng.randf_range(0.89, 0.98), shade * _rng.randf_range(0.80, 0.91), 1.0))
	var multimesh := MultiMesh.new()
	multimesh.transform_format = MultiMesh.TRANSFORM_3D
	multimesh.use_colors = true
	multimesh.mesh = hoof_mesh
	multimesh.instance_count = placements.size()
	for index in range(placements.size()):
		multimesh.set_instance_transform(index, placements[index])
		multimesh.set_instance_color(index, colors[index])
	var hoofprints := MultiMeshInstance3D.new()
	hoofprints.name = "Crossing hoofprint trails"
	hoofprints.multimesh = multimesh
	hoofprints.custom_aabb = AABB(Vector3(-5.0, -0.06, -49.0), Vector3(10.0, 0.12, 89.0))
	level_root.add_child(hoofprints)

func _add_roadside_gravel() -> void:
	var pebble_mesh := SphereMesh.new()
	pebble_mesh.radius = 0.5
	pebble_mesh.height = 0.28
	pebble_mesh.radial_segments = 7
	pebble_mesh.rings = 4
	var pebble_material := _textured_material(
		"red_hollow_road_grit",
		RED_SAND_PBR,
		Color(0.80, 0.72, 0.62),
		Vector3(1.0, 1.0, 1.0),
		0.98,
		0.0,
		true,
		RED_SAND_NORMAL,
		RED_SAND_ROUGHNESS,
		RED_SAND_AO
	)
	pebble_material.vertex_color_use_as_albedo = true
	var transforms: Array[Transform3D] = []
	var colors: Array[Color] = []
	for index in range(185):
		var side := -1.0 if _rng.randi_range(0, 1) == 0 else 1.0
		var road_edge := _rng.randf() > 0.14
		var x := side * (_rng.randf_range(4.0, 5.85) if road_edge else _rng.randf_range(1.6, 3.8))
		var z := _rng.randf_range(-46.0, 38.0)
		var pebble_scale := Vector3(_rng.randf_range(0.055, 0.15), _rng.randf_range(0.05, 0.085), _rng.randf_range(0.07, 0.17))
		var pebble_y := -0.0275 + pebble_mesh.height * pebble_scale.y * 0.5
		var pebble_basis := Basis(Vector3.UP, _rng.randf_range(-PI, PI)).scaled(pebble_scale)
		transforms.append(Transform3D(pebble_basis, Vector3(x, pebble_y, z)))
		var variation := _rng.randf_range(0.70, 1.0)
		colors.append(Color(variation, variation * _rng.randf_range(0.92, 1.0), variation * _rng.randf_range(0.82, 0.96), 1.0))
	var multimesh := MultiMesh.new()
	multimesh.transform_format = MultiMesh.TRANSFORM_3D
	multimesh.use_colors = true
	multimesh.mesh = pebble_mesh
	multimesh.instance_count = transforms.size()
	for index in range(transforms.size()):
		multimesh.set_instance_transform(index, transforms[index])
		multimesh.set_instance_color(index, colors[index])
	var gravel := MultiMeshInstance3D.new()
	gravel.name = "Scattered road shale and grit"
	gravel.multimesh = multimesh
	gravel.material_override = pebble_material
	gravel.custom_aabb = AABB(Vector3(-7.0, -0.06, -49.0), Vector3(14.0, 0.18, 89.0))
	level_root.add_child(gravel)

func _build_ammo_caches() -> void:
	for i in range(ammo_cache_positions.size()):
		var pos: Vector3 = ammo_cache_positions[i]
		var crate := _add_box("Ammo cache %d" % (i + 1), Vector3(0.82, 0.62, 0.72), pos + Vector3(0.0, 0.31, 0.0), Color(0.28, 0.22, 0.17))
		crate.add_to_group("ammo_cache")
		crate.set_meta("ammo_cache", i)
		for c in crate.get_children():
			if c is MeshInstance3D:
				c.visible = false
		var model := PropKit.make("ammo_crate")
		model.position = Vector3(0.0, -0.31, 0.0)
		crate.add_child(model)
		var stencil := Label3D.new()
		stencil.text = ".45 COLT\nCARTRIDGES"
		stencil.font_size = 40
		stencil.pixel_size = 0.0028
		stencil.modulate = Color(0.08, 0.06, 0.05, 0.8)
		stencil.outline_size = 0
		stencil.shaded = true
		stencil.double_sided = false
		stencil.position = Vector3(0.0, 0.02, 0.362)
		crate.add_child(stencil)

func _set_mine_environment() -> void:
	var environment := Environment.new()
	environment.background_mode = Environment.BG_COLOR
	environment.background_color = Color(0.018, 0.013, 0.012)
	environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	environment.ambient_light_color = Color(0.58, 0.34, 0.21)
	environment.ambient_light_energy = 0.52
	environment.tonemap_mode = Environment.TONE_MAPPER_AGX
	environment.tonemap_agx_white = 6.0
	environment.fog_enabled = true
	environment.fog_light_color = Color(0.12, 0.075, 0.052)
	environment.fog_density = 0.023
	environment.fog_depth_begin = 8.0
	environment.fog_depth_end = 48.0
	environment.ssao_enabled = true
	environment.ssao_radius = 1.1
	environment.ssao_intensity = 1.55
	environment.ssao_power = 1.3
	environment.glow_enabled = true
	environment.glow_bloom = 0.055
	environment.glow_intensity = 0.55
	environment.glow_hdr_threshold = 1.1
	environment.volumetric_fog_enabled = true
	environment.volumetric_fog_density = 0.025
	environment.volumetric_fog_albedo = Color(0.34, 0.20, 0.12)
	environment.volumetric_fog_emission = Color(0.08, 0.035, 0.018)
	environment.volumetric_fog_length = 48.0
	Realism.setup_mine_environment(environment)
	world_environment.environment = environment
	world_environment.camera_attributes = Realism.camera_attributes()
	sun_light.visible = false

func _build_mine_level() -> void:
	dust_plumes.clear()
	level_root = Node3D.new()
	level_root.name = "TheRedVein"
	add_child(level_root)
	_set_mine_environment()
	var rock := Color(0.15, 0.12, 0.105)
	var rock_light := Color(0.24, 0.17, 0.12)
	var timber := Color(0.25, 0.16, 0.105)
	var iron := Color(0.20, 0.21, 0.20)
	_add_box("Mine floor", Vector3(26.0, 0.35, 92.0), Vector3(0.0, -0.22, -7.0), Color(0.22, 0.16, 0.115))
	_add_box("Mine left rock wall", Vector3(0.85, 11.0, 92.0), Vector3(-13.0, 5.3, -7.0), rock)
	_add_box("Mine right rock wall", Vector3(0.85, 11.0, 92.0), Vector3(13.0, 5.3, -7.0), rock)
	_add_box("Mine roof", Vector3(26.0, 0.85, 92.0), Vector3(0.0, 10.4, -7.0), rock)
	_add_box("Deep wall", Vector3(26.0, 11.0, 0.8), Vector3(0.0, 5.3, -53.0), rock)
	for i in range(6):
		var z: float = 19.0 - float(i) * 13.5
		_add_box("Timber support left", Vector3(0.46, 7.5, 0.46), Vector3(-9.0, 3.75, z), timber)
		_add_box("Timber support right", Vector3(0.46, 7.5, 0.46), Vector3(9.0, 3.75, z), timber)
		_add_box("Timber arch", Vector3(18.5, 0.48, 0.55), Vector3(0.0, 7.35, z), timber)
		_add_box("Arch brace left", Vector3(0.24, 2.8, 0.28), Vector3(-8.1, 6.15, z), timber, true, Vector3(0.0, 0.0, -22.0))
		_add_box("Arch brace right", Vector3(0.24, 2.8, 0.28), Vector3(8.1, 6.15, z), timber, true, Vector3(0.0, 0.0, 22.0))
		for support_side in [-1.0, 1.0]:
			for bolt_height in [0.8, 6.8]:
				var bolt := _add_cylinder("Timber support iron bolt", 0.085, 0.07, Vector3(support_side * 9.0, bolt_height, z + 0.27), Color(0.27, 0.25, 0.21), null, 8)
				bolt.rotation_degrees.x = 90.0
		if i % 2 == 0:
			_add_lantern(Vector3(-7.5, 6.2, z - 1.0))
			_add_lantern(Vector3(7.5, 6.2, z - 1.0))
	for i in range(40):
		var z: float = 24.0 - float(i) * 1.9
		_add_box("Track sleeper", Vector3(2.5, 0.14, 0.20), Vector3(0.0, -0.015, z), timber)
	_add_box("Iron rail left", Vector3(0.13, 0.15, 78.0), Vector3(-0.74, 0.13, -9.0), iron)
	_add_box("Iron rail right", Vector3(0.13, 0.15, 78.0), Vector3(0.74, 0.13, -9.0), iron)
	for i in range(9):
		var z: float = 20.0 - float(i) * 8.5
		var side := -1.0 if i % 2 == 0 else 1.0
		if i % 2 == 0:
			var seam_light := OmniLight3D.new()
			seam_light.name = "Faint red vein glow"
			seam_light.position = Vector3(side * 10.5, 2.6 + sin(float(i)) * 1.1, z)
			seam_light.light_color = Color(1.0, 0.22, 0.07)
			seam_light.light_energy = 0.8
			seam_light.omni_range = 6.0
			seam_light.shadow_enabled = false
			level_root.add_child(seam_light)
	_mine_kit_dressing()
	SetDressing.dress_mine(level_root)
	_add_red_veins()
	_add_vent_shaft(Vector3(3.5, 0.0, -21.0))
	_add_puddles()
	_build_mine_cart(Vector3(-4.0, 0.0, 7.0))
	_build_mara_cage()
	_build_ammo_caches()
	_add_ambient_dust("Mine Dust", Color(0.78, 0.49, 0.28), Vector3(8.5, 3.0, 43.0), 90)
	_add_drifting_dust_plume("Red Vein drifting grit · west", Vector3(-6.0, 0.9, -14.0), 0.90, 0.19, Vector3(0.72, 0.63, 0.54))
	_add_drifting_dust_plume("Red Vein drifting grit · east", Vector3(5.6, 0.75, -32.0), 1.12, 0.18, Vector3(0.75, 0.58, 0.46))

const MINE_KIT := preload("res://assets/models/mine/mine_kit.glb")
const MINE_BLOCKOUT := ["Mine floor", "Mine left rock wall", "Mine right rock wall", "Mine roof", "Deep wall",
	"Timber support", "Timber arch", "Arch brace", "Track sleeper", "Iron rail"]

## The gallery from tools/blender/build_mine_kit.py: sculpted rock, gravel floor, log sets
## every 4.5 m under split-log lagging, and real track. The blockout keeps its collision.
func _mine_kit_dressing() -> void:
	for c in level_root.get_children():
		var n := String(c.name)
		for k in MINE_BLOCKOUT:
			if n.begins_with(k):
				if c is MeshInstance3D:
					(c as MeshInstance3D).visible = false
				for mi in c.find_children("*", "MeshInstance3D", true, false):
					(mi as MeshInstance3D).visible = false
				break
	var kit := MINE_KIT.instantiate()
	var take := func(id: String) -> Node3D:
		var d := (kit.find_child(id, true, false) as Node3D).duplicate() as Node3D
		d.transform = Transform3D.IDENTITY
		return d
	var gallery := Node3D.new()
	gallery.name = "Red Vein gallery (Blender)"
	gallery.set_meta("no_auto_collide", true)
	level_root.add_child(gallery)
	for id in ["rock_shell", "rock_floor", "end_walls"]:
		gallery.add_child(take.call(id))
	var sets := StaticBody3D.new()
	sets.name = "Timber sets"
	sets.set_meta("no_auto_collide", true)
	level_root.add_child(sets)
	for i in 16:
		var z := 19.0 - i * 4.5
		var ts: Node3D = take.call("timber_set")
		ts.position.z = z
		sets.add_child(ts)
		if i < 15:
			var lb: Node3D = take.call("lagging_bay")
			lb.position.z = z - 2.25
			sets.add_child(lb)
		if i % 3 != 0:
			for sx in [-1.0, 1.0]:
				var cs := CollisionShape3D.new()
				var b := BoxShape3D.new()
				b.size = Vector3(0.5, 7.4, 0.5)
				cs.shape = b
				cs.position = Vector3(sx * 9.0, 3.7, z)
				sets.add_child(cs)
	var track := Node3D.new()
	track.name = "Track (Blender)"
	track.set_meta("no_auto_collide", true)
	level_root.add_child(track)
	for i in 40:
		var t: Node3D = take.call("track_section")
		t.position.z = 24.0 - i * 1.9
		track.add_child(t)
	kit.free()
	# Close the entry end behind the player.
	_add_box("Mine entry rock", Vector3(26.0, 11.0, 0.8), Vector3(0.0, 5.3, 39.3), Color(0.15, 0.12, 0.1))
	var entry := level_root.get_node_or_null("Mine entry rock")
	if entry:
		for mi in entry.find_children("*", "MeshInstance3D", true, false):
			(mi as MeshInstance3D).visible = false


## The red vein itself: branching ore seams glowing in the walls, projected as decals so
## they wrap over the scanned rock.
func _red_vein_textures() -> Array:
	var w := 256
	var h := 512
	var noise := FastNoiseLite.new()
	noise.noise_type = FastNoiseLite.TYPE_CELLULAR
	noise.cellular_return_type = FastNoiseLite.RETURN_DISTANCE2_SUB
	noise.frequency = 0.018
	noise.fractal_type = FastNoiseLite.FRACTAL_FBM
	noise.fractal_octaves = 3
	var mask := FastNoiseLite.new()
	mask.frequency = 0.008
	var alb := Image.create(w, h, false, Image.FORMAT_RGBA8)
	var emi := Image.create(w, h, false, Image.FORMAT_RGBA8)
	for y in h:
		for x in w:
			var v := noise.get_noise_2d(x * 1.0, y * 0.6) * 0.5 + 0.5
			var vein := 1.0 - smoothstep(0.0, 0.08, v)
			var fade := clampf(mask.get_noise_2d(x, y) * 2.0 + 0.35, 0.0, 1.0)
			var edge := minf(minf(float(x), float(w - 1 - x)) / 40.0, minf(float(y), float(h - 1 - y)) / 60.0)
			var a := clampf(vein * fade * clampf(edge, 0.0, 1.0), 0.0, 1.0)
			var halo := clampf((1.0 - smoothstep(0.0, 0.25, v)) * fade * clampf(edge, 0.0, 1.0), 0.0, 1.0)
			alb.set_pixel(x, y, Color(0.08, 0.02, 0.01, maxf(a, halo * 0.55)))
			emi.set_pixel(x, y, Color(1.0, 0.14 + a * 0.2, 0.03, 1.0) * a + Color(0.45, 0.04, 0.01, 1.0) * halo * 0.3)
	alb.generate_mipmaps()
	emi.generate_mipmaps()
	return [ImageTexture.create_from_image(alb), ImageTexture.create_from_image(emi)]


func _add_red_veins() -> void:
	var tex := _red_vein_textures()
	var rng := RandomNumberGenerator.new()
	rng.seed = 31
	for i in 14:
		var side := -1.0 if i % 2 == 0 else 1.0
		var z := 22.0 - float(i) * 5.4 + rng.randf_range(-1.5, 1.5)
		var dcl := Decal.new()
		dcl.name = "Red vein seam"
		dcl.texture_albedo = tex[0]
		dcl.texture_emission = tex[1]
		dcl.emission_energy = rng.randf_range(1.4, 2.6)
		dcl.albedo_mix = 1.0
		dcl.upper_fade = 0.1
		dcl.lower_fade = 0.1
		dcl.size = Vector3(rng.randf_range(2.4, 4.0), 6.0, rng.randf_range(4.0, 6.5))
		dcl.position = Vector3(side * 11.0, rng.randf_range(1.6, 4.2), z)
		# A decal projects along its -Y: turn that toward the wall on this side.
		dcl.rotation = Vector3(rng.randf_range(-0.3, 0.3), 0.0, -side * PI * 0.5)
		level_root.add_child(dcl)


## A ventilation shaft: a square of cold night light through the roof, the only blue in the mine.
func _add_vent_shaft(at: Vector3) -> void:
	var timber := Color(0.22, 0.15, 0.10)
	for o in [Vector3(1.1, 0, 0), Vector3(-1.1, 0, 0)]:
		_add_box("Vent shaft frame", Vector3(0.22, 0.3, 2.4), at + o + Vector3(0, 9.85, 0), timber, false)
	for o in [Vector3(0, 0, 1.1), Vector3(0, 0, -1.1)]:
		_add_box("Vent shaft frame", Vector3(2.4, 0.3, 0.22), at + o + Vector3(0, 9.85, 0), timber, false)
	var sky := MeshInstance3D.new()
	var q := QuadMesh.new()
	q.size = Vector2(2.0, 2.0)
	sky.mesh = q
	var sm := StandardMaterial3D.new()
	sm.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	sm.albedo_color = Color(0.35, 0.45, 0.65)
	sky.material_override = sm
	sky.position = at + Vector3(0, 9.97, 0)
	sky.rotation = Vector3(PI * 0.5, 0, 0)
	level_root.add_child(sky)
	var beam := SpotLight3D.new()
	beam.name = "Vent shaft moonlight"
	beam.light_color = Color(0.58, 0.70, 1.0)
	beam.light_energy = 5.0
	beam.spot_range = 13.0
	beam.spot_angle = 11.0
	beam.spot_attenuation = 0.4
	beam.shadow_enabled = true
	beam.light_volumetric_fog_energy = 2.5
	beam.position = at + Vector3(0, 9.8, 0)
	beam.rotation = Vector3(-PI * 0.5, 0, 0)
	level_root.add_child(beam)


## Standing water between the sleepers: it catches every lamp.
func _add_puddles() -> void:
	var water := StandardMaterial3D.new()
	water.albedo_color = Color(0.035, 0.025, 0.02)
	water.roughness = 0.03
	water.metallic = 0.1
	water.specular = 0.7
	var rng := RandomNumberGenerator.new()
	rng.seed = 7
	for i in 9:
		var p := MeshInstance3D.new()
		var c := CylinderMesh.new()
		c.top_radius = 1.0
		c.bottom_radius = 1.0
		c.height = 0.01
		c.radial_segments = 24
		p.mesh = c
		p.material_override = water
		var x := rng.randf_range(-6.0, 6.0)
		if absf(x) < 1.6:
			x = 1.6 * signf(x + 0.01) + x * 0.3
		p.position = Vector3(x, -0.04, 18.0 - i * 7.5 + rng.randf_range(-2, 2))
		p.rotation.y = rng.randf() * TAU
		p.scale = Vector3(rng.randf_range(0.5, 1.3), 1.0, rng.randf_range(0.3, 0.7))
		p.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		level_root.add_child(p)


func _add_lantern(position_value: Vector3) -> void:
	var lantern := LANTERN_SCENE.instantiate() as Node3D
	lantern.name = "Poly Haven brass mine lantern"
	lantern.position = position_value - Vector3(0.0, 0.14, 0.0)
	lantern.scale = Vector3.ONE * 1.18
	level_root.add_child(lantern)
	var light := OmniLight3D.new()
	light.name = "Amber mine lantern"
	light.position = position_value + Vector3(0.0, 0.14, 0.0)
	light.light_color = Color(1.0, 0.43, 0.16)
	light.light_energy = 1.65
	light.omni_range = 11.0
	light.shadow_enabled = true
	level_root.add_child(light)
	_register_lantern_light(light)
	_attach_lantern_sound(lantern)

func _register_lantern_light(light: OmniLight3D) -> void:
	light.set_meta("base_energy", light.light_energy)
	light.set_meta("flicker_phase", _rng.randf_range(-PI, PI))
	lantern_lights.append(light)

func _update_lantern_flicker(delta: float) -> void:
	if lantern_lights.is_empty():
		return
	lantern_flicker_time += delta
	for index in range(lantern_lights.size() - 1, -1, -1):
		var light := lantern_lights[index]
		if not is_instance_valid(light):
			lantern_lights.remove_at(index)
			continue
		var base_energy := float(light.get_meta("base_energy", 1.0))
		var phase := float(light.get_meta("flicker_phase", 0.0))
		var flicker := 1.0 + sin(lantern_flicker_time * 6.4 + phase) * 0.035 + sin(lantern_flicker_time * 13.7 + phase * 1.7) * 0.018
		light.light_energy = base_energy * flicker

func _add_ambient_dust(dust_name: String, tint: Color, extents: Vector3, particle_count: int) -> void:
	var process_material := ParticleProcessMaterial.new()
	process_material.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_BOX
	process_material.emission_box_extents = extents
	process_material.direction = Vector3(1.0, 0.04, 0.12)
	process_material.spread = 32.0
	process_material.initial_velocity_min = 0.035
	process_material.initial_velocity_max = 0.16
	process_material.gravity = Vector3(0.0, 0.015, 0.0)
	process_material.damping_min = 0.01
	process_material.damping_max = 0.04
	process_material.scale_min = 0.45
	process_material.scale_max = 1.2
	var fade := Gradient.new()
	fade.set_color(0, Color(tint.r, tint.g, tint.b, 0.0))
	fade.add_point(0.12, Color(tint.r, tint.g, tint.b, 0.28))
	fade.add_point(0.82, Color(tint.r, tint.g, tint.b, 0.22))
	fade.set_color(3, Color(tint.r, tint.g, tint.b, 0.0))
	var color_ramp := GradientTexture1D.new()
	color_ramp.gradient = fade
	process_material.color_ramp = color_ramp
	var dust_material := StandardMaterial3D.new()
	dust_material.albedo_color = Color(1.0, 1.0, 1.0, 0.72)
	dust_material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	dust_material.roughness = 1.0
	var mote := SphereMesh.new()
	mote.radius = 0.022
	mote.height = 0.044
	mote.radial_segments = 6
	mote.rings = 3
	mote.material = dust_material
	var particles := GPUParticles3D.new()
	particles.name = dust_name
	particles.position = Vector3(0.0, 2.1, -5.0 if chapter == 1 else -7.0)
	particles.amount = particle_count
	particles.lifetime = 16.0
	particles.preprocess = 8.0
	particles.speed_scale = 0.55
	particles.local_coords = true
	particles.visibility_aabb = AABB(-extents, extents * 2.0)
	particles.process_material = process_material
	particles.draw_pass_1 = mote
	level_root.add_child(particles)

func _add_drifting_dust_plume(plume_name: String, plume_position: Vector3, size: float, opacity: float, tint: Vector3) -> void:
	var sprite := Sprite3D.new()
	sprite.name = plume_name
	sprite.texture = DUST_PLUME_ATLAS
	sprite.pixel_size = 0.00128
	sprite.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	sprite.shaded = false
	sprite.double_sided = true
	sprite.position = plume_position
	sprite.scale = Vector3(size * 1.24, size * 0.92, 1.0)
	var plume_material := ShaderMaterial.new()
	plume_material.shader = DUST_PLUME_SHADER
	plume_material.set_shader_parameter("dust_atlas", DUST_PLUME_ATLAS)
	plume_material.set_shader_parameter("frame_index", _rng.randf_range(0.0, 15.0))
	plume_material.set_shader_parameter("tint", tint)
	plume_material.set_shader_parameter("opacity", opacity)
	sprite.material_override = plume_material
	level_root.add_child(sprite)
	dust_plumes.append({
		"material": plume_material,
		"frame_offset": _rng.randf_range(0.0, 15.0),
		"speed": _rng.randf_range(5.0, 7.0)
	})

func _update_dust_plumes(delta: float) -> void:
	dust_animation_time += delta
	for plume in dust_plumes:
		var plume_material := plume.get("material") as ShaderMaterial
		if plume_material == null:
			continue
		var frame := fposmod(dust_animation_time * float(plume.get("speed", 11.0)) + float(plume.get("frame_offset", 0.0)), 16.0)
		plume_material.set_shader_parameter("frame_index", floorf(frame))

func _spawn_boss_ash_plume(boss_position: Vector3) -> void:
	var sprite := Sprite3D.new()
	sprite.name = "Cinder and dust from the fallen boss"
	sprite.texture = DUST_PLUME_ATLAS
	sprite.pixel_size = 0.0015
	sprite.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	sprite.shaded = false
	sprite.double_sided = true
	sprite.position = boss_position + Vector3(0.0, 0.85, 0.0)
	sprite.scale = Vector3(1.12, 1.0, 1.0)
	var plume_material := ShaderMaterial.new()
	plume_material.shader = DUST_PLUME_SHADER
	plume_material.set_shader_parameter("dust_atlas", DUST_PLUME_ATLAS)
	plume_material.set_shader_parameter("frame_index", 0.0)
	plume_material.set_shader_parameter("tint", Vector3(0.90, 0.64, 0.47))
	plume_material.set_shader_parameter("opacity", 0.88)
	sprite.material_override = plume_material
	level_root.add_child(sprite)
	var collapse := create_tween()
	collapse.tween_method(func(frame: float) -> void: plume_material.set_shader_parameter("frame_index", frame), 0.0, 15.0, 1.35)
	collapse.parallel().tween_property(plume_material, "shader_parameter/opacity", 0.0, 1.35)
	collapse.tween_callback(sprite.queue_free)

func _build_mine_cart(position_value: Vector3) -> void:
	var cart := ORE_CART_SCENE.instantiate() as Node3D
	cart.name = "Red Vein ore cart · custom Blender asset"
	cart.position = position_value
	level_root.add_child(cart)

func _build_mara_cage() -> void:
	var cage_z := mine_cage_position.z
	var cage_metal := Color(0.19, 0.20, 0.19)
	for x in [-1.45, 1.45]:
		for z_offset in [-1.8, 1.8]:
			_add_box("Lift cage corner", Vector3(0.16, 4.0, 0.16), Vector3(x, 2.0, cage_z + z_offset), cage_metal)
		_add_box("Lift cage side bars", Vector3(0.10, 3.8, 0.10), Vector3(x, 1.9, cage_z), cage_metal)
	for x in [-0.75, 0.0, 0.75]:
		_add_box("Cage front bars", Vector3(0.10, 3.8, 0.10), Vector3(x, 1.9, cage_z + 1.8), cage_metal)
	_add_box("Lift cage roof", Vector3(3.0, 0.20, 3.7), Vector3(0.0, 4.0, cage_z), cage_metal)
	_add_box("Cage winch beam", Vector3(5.0, 0.30, 0.35), Vector3(0.0, 6.2, cage_z), Color(0.28, 0.18, 0.11))
	_add_cylinder("Lift drum", 0.40, 4.6, Vector3(0.0, 6.25, cage_z), Color(0.31, 0.21, 0.12), null, 8)
	var lever := _add_box("Cage lever", Vector3(0.14, 1.5, 0.14), Vector3(-2.6, 1.2, cage_z + 1.8), Color(0.48, 0.30, 0.14))
	lever.rotation_degrees.z = -25.0
	# The blockout keeps its collision; the modelled cage and lever are what you see.
	for c in level_root.get_children():
		var nm := String(c.name)
		if nm.begins_with("Lift cage") or nm.begins_with("Cage front bars") or nm.begins_with("Cage winch beam") or nm.begins_with("Lift drum") or c == lever:
			if c is MeshInstance3D:
				(c as MeshInstance3D).visible = false
			for mi in c.find_children("*", "MeshInstance3D", true, false):
				(mi as MeshInstance3D).visible = false
	var cage_model := PropKit.place(level_root, "lift_cage", Vector3(0.0, 0.0, cage_z), 0.0, PropKit.CINDER)
	cage_model.set_meta("no_auto_collide", true)
	var lever_model := PropKit.make("cage_lever", PropKit.CINDER)
	lever_model.position = Vector3(0, -0.05, 0)
	lever.add_child(lever_model)
	mara_actor = Node3D.new()
	mara_actor.name = "Mara"
	# Off the centre bar so she reads through the cage front.
	mara_actor.position = Vector3(0.38, 0.0, cage_z - 0.2)
	level_root.add_child(mara_actor)
	# Rigged Mara (".Fuse Woman 1", CC BY, Leonardo Carvalho), standing on the gunslinger's
	# idle retargeted onto her Mixamo skeleton, dusty after three days below ground.
	var mara_model := ActorRig.load_character("mara/scene.gltf", 1.66)
	mara_model.name = "Mara (rigged)"
	mara_model.position = Vector3(0.0, 0.0, -0.24)
	mara_actor.add_child(mara_model)
	if ActorRig.retarget_cached("res://assets/anim/ual1.glb", "Idle", mara_model, "mara/scene.gltf", "idle") or ActorRig.retarget_cached("gunnar_gunslinger.glb", "03-handonholster", mara_model, "mara/scene.gltf", "idle"):
		var ap := ActorRig.player_of(mara_model)
		ap.play("idle")
		ap.seek(4.0, true)
	for mi in mara_model.find_children("*", "MeshInstance3D", true, false):
		var m := mi as MeshInstance3D
		for si in m.mesh.get_surface_count():
			var src := m.get_active_material(si) as StandardMaterial3D
			if src:
				var d := src.duplicate() as StandardMaterial3D
				d.albedo_color *= Color(0.86, 0.80, 0.74)
				m.set_surface_override_material(si, d)
	_add_mara_gaze(mara_model)
	# A low lamp glow on her face from the drift side, so she isn't only a silhouette.
	var fill := OmniLight3D.new()
	fill.name = "Mara fill"
	fill.light_color = Color(1.0, 0.62, 0.36)
	fill.light_energy = 0.7
	fill.omni_range = 3.2
	fill.light_volumetric_fog_energy = 0.0
	fill.position = Vector3(0.1, 1.7, 1.3)
	mara_actor.add_child(fill)
	_add_lantern(Vector3(0.0, 2.2, cage_z - 3.2))

## Mara's head follows whoever is looking at her (the player's camera, or the cutscene camera),
## eased and limited so she turns her head, not her neck through her shoulders.
var _mara_gaze_target: Node3D
var _mara_gaze_at := Vector3.INF   # set in cutscenes: she looks at Eli, not at the lens

func _add_mara_gaze(model: Node3D) -> void:
	var sk := ActorRig.skeleton_of(model)
	if sk == null:
		return
	var head := ActorRig.find_bone(sk, "mixamorig_Head")
	if head < 0:
		return
	_mara_gaze_target = Node3D.new()
	_mara_gaze_target.name = "Mara gaze target"
	_mara_gaze_target.top_level = true
	mara_actor.add_child(_mara_gaze_target)
	var look := LookAtModifier3D.new()
	look.name = "Mara gaze"
	look.bone = head
	look.forward_axis = SkeletonModifier3D.BONE_AXIS_PLUS_Z
	look.primary_rotation_axis = Vector3.AXIS_Y
	look.use_angle_limitation = true
	look.symmetry_limitation = true
	look.primary_limit_angle = deg_to_rad(140.0)
	look.secondary_limit_angle = deg_to_rad(70.0)
	look.duration = 0.6
	look.transition_type = Tween.TRANS_SINE
	look.ease_type = Tween.EASE_IN_OUT
	look.influence = 0.85
	sk.add_child(look)
	look.target_node = look.get_path_to(_mara_gaze_target)


func _update_mara_gaze() -> void:
	if _mara_gaze_target == null or not is_instance_valid(_mara_gaze_target):
		return
	if _mara_gaze_at != Vector3.INF:
		_mara_gaze_target.global_position = _mara_gaze_at
		return
	var cam := get_viewport().get_camera_3d()
	if cam:
		_mara_gaze_target.global_position = cam.global_position


func _build_interface() -> void:
	canvas = CanvasLayer.new()
	canvas.layer = 10
	canvas.process_mode = Node.PROCESS_MODE_ALWAYS
	add_child(canvas)
	hud = HUD_SCRIPT.new()
	hud.visible = false
	canvas.add_child(hud)
	hud.set_health(player.health, 100)
	hud.set_ammo(player.clip_ammo, player.reserve_ammo)

var objective_text := ""
var _last_clip := 6
var _reveal_running := false

func _begin_chapter() -> void:
	player.set_active(false)
	marshal.set_active(false)
	hud.visible = false
	Settings.apply_environment(world_environment.environment)
	await get_tree().process_frame
	var handed_off := false
	if Game.play_intro:
		var intro: String = Game.chapter_info(chapter).get("intro", "")
		if Game.has_cutscene(intro):
			var d := _cine_start()
			if intro == "prologue":
				_stage_prologue(d)
			elif intro == "lights_intro":
				_stage_lights_intro(d)
			elif intro == "cinder_rest_intro":
				_stage_cinder_intro(d)
			elif intro == "choir_intro":
				_stage_choir_intro(d)
			elif intro == "confession_intro":
				ch6.stage_intro(d)
			else:
				_stage_descent(d)
			d.hand_off_to(player.camera, 2.2)
			await _play_cine(intro, d)
			_cine_finish()
			handed_off = true
	_start_game()
	if not handed_off:
		Game.fade_to(0.0, 1.4)

func _start_game() -> void:
	game_started = true
	game_paused = false
	game_won = false
	combat_music_started = false
	var info := Game.chapter_info(chapter)
	hud.visible = true
	hud.set_location("%s  ·  %s" % [info.name, info.place])
	hud.show_title_card(info.name, info.title)
	if chapter == 2:
		get_tree().create_timer(6.0).timeout.connect(func(): eli_says("eli_mara_call", true))
	if chapter == 1:
		_set_objective("Defeat the Cinder Marshal", false)
		_set_music_track(TOWN_MUSIC_PATH, TITLE_MUSIC_PATH)
	elif chapter == 3:
		_set_objective(ch3.objective_text(), false)
		_set_music_track(TOWN_MUSIC_PATH, TITLE_MUSIC_PATH)
	elif chapter == 5:
		_set_objective(ch5.objective_text(), false)
		_set_music_track(MINE_MUSIC_PATH, TITLE_MUSIC_PATH)
		_set_ambience_track(MINE_AMBIENCE_PATH)
		get_tree().create_timer(4.0).timeout.connect(func(): ch5._say("mara_choir_start", "Mara: I'll stay in the chapel's shadow. Their book, their roll, their fork case. Don't let them see you.", 0.0))
	elif chapter == 6:
		_set_objective(ch6.objective_text(), false)
		_set_music_track(TOWN_MUSIC_PATH, TITLE_MUSIC_PATH)
		get_tree().create_timer(3.5).timeout.connect(func(): ch6._say("mara_conf_start", "Mara: He's waiting for us, Eli. Look at him. He knew we'd come up those stairs.", 0.0))
	elif chapter == 4:
		_set_objective(ch4.objective_text(), false)
		_set_music_track(MINE_MUSIC_PATH, TITLE_MUSIC_PATH)
		_set_ambience_track(MINE_AMBIENCE_PATH)
		get_tree().create_timer(5.0).timeout.connect(func(): ch4._say("mara_rest_start", "Mara: Go on. I'll map it from here. Read me anything with writing on it.", 0.0))
	else:
		_set_objective("Find Mara at the lift cage. The Foreman guards the way.", false)
		_set_music_track(MINE_MUSIC_PATH, TITLE_MUSIC_PATH)
	player.set_active(true)
	_spawn_husks()
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED

func _set_objective(text_value: String, announce: bool = true) -> void:
	objective_text = text_value
	hud.set_objective(text_value, announce)

func _reveal_boss() -> void:
	if boss_revealed or _reveal_running:
		return
	_reveal_running = true
	_update_husks()
	player.set_active(false)
	hud.visible = false
	var id := "marshal_reveal" if chapter == 1 else ("undertaker_reveal" if chapter == 3 else "foreman_reveal")
	if Game.has_cutscene(id):
		await Game.fade_to(1.0, 0.35)
		_stage_reveal()
		await Game.play_cutscene(id)
		_end_reveal_camera()
		Game.fade_to(0.0, 0.5)
	boss_revealed = true
	_reveal_running = false
	if not game_started:
		return
	hud.visible = true
	player.set_active(true)
	marshal.set_active(true)
	combat_music_started = true
	_set_music_track(FOREMAN_MUSIC_PATH if chapter == 2 else MARSHAL_MUSIC_PATH, MINE_MUSIC_PATH if chapter == 2 else TOWN_MUSIC_PATH)
	var msg := {1: "The Marshal has seen you. Don't let him close the distance.", 2: "The Foreman's lamp swings toward you.", 3: "The Undertaker shoulders his spade. Watch for the overhand swing."}
	hud.show_message(msg.get(chapter, ""), 4.0)

func _unhandled_key_input(event: InputEvent) -> void:
	if discovery and event.is_action_pressed("journal") and pause_menu == null:
		_toggle_pause("journal")
	elif horse and event.is_action_pressed("whistle") and game_started and not _reveal_running and player.mount == null:
		horse.whistle(player.global_position)
		hud.show_message("Eli whistles for his horse.", 2.0)
		play_sfx_at(load("res://audio/sfx/whistle.wav"), player.global_position + Vector3(0, 1.6, 0), -3.0, randf_range(0.97, 1.03), 20.0)


func _toggle_pause(open_on := "") -> void:
	if not game_started or game_won or _reveal_running:
		return
	if pause_menu:
		_resume()
		return
	game_paused = true
	get_tree().paused = true
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	UISound.play("pause", -4.0)
	pause_menu = PAUSE_SCRIPT.new()
	pause_menu.mode = "pause"
	pause_menu.chapter = chapter
	pause_menu.objective = objective_text
	pause_menu.show_journal = discovery != null
	pause_menu.player_pos = player.global_position
	pause_menu.open_on = open_on
	pause_menu.resume_requested.connect(_resume)
	canvas.add_child(pause_menu)
	hud.visible = false

func _resume() -> void:
	if pause_menu == null:
		return
	UISound.play("back", -6.0)
	pause_menu.queue_free()
	pause_menu = null
	game_paused = false
	get_tree().paused = false
	hud.visible = true
	Settings.apply_environment(world_environment.environment)
	player.apply_settings()
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED

func _on_enemy_hit_confirmed(killed: bool) -> void:
	if game_started:
		hud.hit_marker(killed)
		if killed and randf() < 0.3:
			eli_says("eli_kill_%d" % (randi() % 2))

## Eli's own voice, in his head: one line at a time, never chattering.
func eli_says(line: String, force := false) -> void:
	var path := "res://audio/vo/%s.ogg" % line
	if not ResourceLoader.exists(path):
		return
	var now := Time.get_ticks_msec() / 1000.0
	if not force and (now < _eli_cooldown or (_eli_voice and _eli_voice.playing)):
		return
	if _eli_voice == null:
		_eli_voice = AudioStreamPlayer.new()
		_eli_voice.name = "Eli voice"
		_eli_voice.bus = "Cinematic"
		_eli_voice.volume_db = -1.0
		add_child(_eli_voice)
	_eli_voice.stream = load(path)
	_eli_voice.play()
	_eli_cooldown = now + 8.0

func _process(_delta: float) -> void:
	_update_lantern_flicker(_delta)
	_update_mara_gaze()
	_update_dust_plumes(_delta)
	if not game_started or game_paused or game_won:
		return
	if not is_instance_valid(player) or not is_instance_valid(marshal):
		return
	_update_husks()
	_update_ambient_events(_delta)
	_update_pack_music(_delta)
	if not boss_revealed and not bool(marshal.get("dead")) and (chapter != 3 or ch3.hunt):
		if player.global_position.distance_to(marshal.global_position) <= {2: 22.0, 3: 19.0}.get(chapter, 15.0):
			_reveal_boss()
			return
	if player.health <= 0:
		_on_player_died()
		return
	var boss_visible: bool = bool(marshal.get("active")) and not bool(marshal.get("dead"))
	hud.set_boss(boss_visible, current_boss_title, float(marshal.get("health")), {1: 120.0, 2: 180.0, 3: 240.0, 4: 260.0, 5: 300.0, 6: 320.0}.get(chapter, 120.0))
	hud.set_reloading(player.reloading)
	if chapter == 3:
		_chapter3_prompt()
		return
	if chapter == 4:
		ch4.process(_delta)
		_chapter4_prompt()
		return
	if chapter == 5:
		ch5.process(_delta)
		_chapter5_prompt()
		return
	if chapter == 6:
		ch6.process(_delta)
		_chapter6_prompt()
		return
	var prompt := ""
	var key := ""
	var cache_near := -1
	for i in range(ammo_cache_positions.size()):
		if not ammo_cache_taken[i] and player.global_position.distance_to(ammo_cache_positions[i]) < 2.4:
			cache_near = i
			key = "E"
			prompt = "Take ammunition"
			break

	var objective_target := bell_position if chapter == 1 else mine_cage_position
	if chapter == 1 and marshal.dead and siege_state < SIEGE_DONE:
		_update_siege(_delta)
	if marshal.dead and (chapter != 1 or siege_state >= SIEGE_DONE) and player.global_position.distance_to(objective_target) < 4.2:
		key = "E"
		prompt = "Ring the Ash Bell" if chapter == 1 else "Open the lift cage"
		if Input.is_action_just_pressed("interact"):
			if chapter == 1:
				_ring_bell()
			else:
				_rescue_mara()
	elif cache_near >= 0 and Input.is_action_just_pressed("interact"):
		_take_ammo(cache_near)
	elif not marshal.dead and boss_visible and player.global_position.distance_to(marshal.global_position) < 4.2 and Settings.get_value("show_hints"):
		key = "Q"
		prompt = "Pistol-whip his swing aside"
	_discovery_prompt(key, prompt)

func _build_gunsmith_bench() -> void:
	var b := Node3D.new()
	b.name = "Wren's bench"
	b.position = Vector3(GUNSMITH_BENCH.x, Realism.height_at(GUNSMITH_BENCH.x, GUNSMITH_BENCH.z), GUNSMITH_BENCH.z)
	b.rotation.y = PI * 0.5
	level_root.add_child(b)
	PropKit.place(b, "ammo_crate", Vector3(-0.55, 0, 0.0), 0.2)
	PropKit.place(b, "workbench", Vector3(0, 0, 0), 0.0, PropKit.CINDER)
	SetDressing.place(b, "vintage_oil_lamp", Vector3(0.8, 0.76, 0.1), 0.4, 1.0, false, false)
	SetDressing.place(b, "wooden_axe", Vector3(-0.4, 0.76, 0.2), 1.4, 0.6, false, false)
	var l := OmniLight3D.new()
	l.light_color = Color(1.0, 0.68, 0.38)
	l.light_energy = 1.4
	l.omni_range = 4.5
	l.position = Vector3(0.8, 1.1, 0.1)
	b.add_child(l)


## Shows the nearest find's prompt when nothing more urgent has one, and takes it on E.
const GUNSMITH_BENCH := Vector3(23.0, 0.0, -22.6)

func _discovery_prompt(key: String, prompt: String) -> void:
	if horse and player.mount:
		if prompt == "" or key == "Q":
			key = "E"
			prompt = "Dismount"
			if Input.is_action_just_pressed("interact") and absf(horse.speed) < 4.0:
				player.set_mount(null)
				player.global_position = horse.dismount()
	elif prompt == "" and horse and horse.can_mount(player.global_position):
		key = "E"
		prompt = "Mount up"
		if Input.is_action_just_pressed("interact"):
			horse.mount(player)
			player.set_mount(horse)
	elif prompt == "" and spirits and spirits.prompt()[1] != "":
		var spp := spirits.prompt()
		key = spp[0]
		prompt = spp[1]
		if Input.is_action_just_pressed("interact"):
			spirits.interact()
	elif prompt == "" and side_jobs and side_jobs.prompt()[1] != "":
		var sp := side_jobs.prompt()
		key = sp[0]
		prompt = sp[1]
		if Input.is_action_just_pressed("interact"):
			side_jobs.interact()
	elif prompt == "" and discovery and player.global_position.distance_to(GUNSMITH_BENCH + Vector3(0, player.global_position.y, 0)) < 2.6:
		key = "E"
		prompt = "Wren's bench: upgrade the Colt"
		if Input.is_action_just_pressed("interact"):
			_toggle_pause.call_deferred("gunsmith")
	elif prompt == "" and discovery:
		var dp := discovery.prompt()
		key = dp[0]
		prompt = dp[1]
		if prompt != "" and Input.is_action_just_pressed("interact"):
			discovery.interact()
	hud.set_prompt(key, prompt)

# ------------------------------------------------------------------ Chapter III
var ch3: Chapter3

func _setup_chapter3() -> void:
	if marshal:
		remove_child(marshal)
		marshal.free()
	current_boss_title = "THE UNDERTAKER"
	ch3 = Chapter3.new()
	add_child(ch3)
	ch3.setup(self)
	var u = ENEMY_SCRIPT.new()
	u.name = "Undertaker"
	u.set("archetype", "undertaker")
	add_child(u)
	marshal = u
	marshal.global_position = _ground_at(Chapter3.UNDERTAKER_POS)
	marshal.setup(player)
	marshal.died.connect(_on_marshal_died)
	marshal.summon_requested.connect(ch3.summon_from_graves)
	marshal.set_active(false)
	_face(marshal, bell_position)
	player.global_position = Vector3(0.0, 0.0, 18.0)


func _chapter3_prompt() -> void:
	var key := ""
	var prompt := ""
	var cache_near := -1
	for i in range(ammo_cache_positions.size()):
		if not ammo_cache_taken[i] and player.global_position.distance_to(ammo_cache_positions[i]) < 2.4:
			cache_near = i
	var fire := ch3.fire_in_reach(player.global_position)
	if fire >= 0:
		key = "E"
		prompt = "Light the signal fire"
		if Input.is_action_just_pressed("interact"):
			ch3.light_fire(fire)
			if fire == 0:
				eli_says("eli_light", true)
	elif marshal.dead and player.global_position.distance_to(bell_position) < Chapter3.CRYPT_PROMPT_RANGE:
		key = "E"
		prompt = "Open the chapel crypt"
		if Input.is_action_just_pressed("interact"):
			_open_crypt()
	elif cache_near >= 0:
		key = "E"
		prompt = "Take ammunition"
		if Input.is_action_just_pressed("interact"):
			_take_ammo(cache_near)
	elif not marshal.dead and bool(marshal.get("active")) and player.global_position.distance_to(marshal.global_position) < 4.2 and Settings.get_value("show_hints"):
		key = "Q"
		prompt = "Pistol-whip his swing aside"
	_discovery_prompt(key, prompt)


var ch4: Chapter4


func _setup_chapter4() -> void:
	if marshal:
		remove_child(marshal)
		marshal.free()
	current_boss_title = "THE DEACON OF THE HOLLOW CHOIR"
	ammo_cache_positions = [Vector3(-5.4, 0.0, 8.0), Vector3(5.5, 0.0, -12.0), Vector3(-4.6, 0.0, -24.5), Vector3(2.4, 0.0, 22.0)]
	ammo_cache_taken.clear()
	for _i in ammo_cache_positions.size():
		ammo_cache_taken.append(false)
	ch4 = Chapter4.new()
	add_child(ch4)
	ch4.setup(self)
	var d = ENEMY_SCRIPT.new()
	d.name = "Deacon"
	d.set("archetype", "deacon")
	add_child(d)
	marshal = d
	marshal.global_position = _ground_at(Chapter4.DEACON_POS)
	marshal.setup(player)
	marshal.died.connect(_on_marshal_died)
	marshal.summon_requested.connect(ch4.summon_choir)
	marshal.set_active(false)
	marshal.visible = false
	_face(marshal, Chapter4.STAIR_FOOT)
	# No reveal cutscene: the Deacon steps out of the chapel when the Choir is spent.
	boss_revealed = true
	player.global_position = Chapter4.STAIR_FOOT
	player.reset_view()


## Any enemy kind at a point, idle until something wakes it.
func _make_enemy(kind: String, at: Vector3, i: int) -> Node3D:
	var e = ENEMY_SCRIPT.new()
	e.name = "%s%d" % [kind.capitalize(), i]
	e.set("archetype", kind)
	add_child(e)
	e.global_position = at
	e.setup(player)
	e.set_active(false)
	husks.append(e)
	return e


func _chapter4_prompt() -> void:
	var key := ""
	var prompt := ""
	var cache_near := -1
	for i in range(ammo_cache_positions.size()):
		if not ammo_cache_taken[i] and player.global_position.distance_to(ammo_cache_positions[i]) < 2.4:
			cache_near = i
	var mk := ch4.marker_in_reach(player.global_position)
	if not mk.is_empty():
		key = "E"
		prompt = mk.prompt
		if Input.is_action_just_pressed("interact"):
			ch4.read_marker(mk)
	elif ch4.door_in_reach(player.global_position):
		key = "E"
		prompt = "Enter the old chapel"
		if Input.is_action_just_pressed("interact"):
			_enter_old_chapel()
	elif cache_near >= 0:
		key = "E"
		prompt = "Take ammunition"
		if Input.is_action_just_pressed("interact"):
			_take_ammo(cache_near)
	elif not marshal.dead and bool(marshal.get("active")) and player.global_position.distance_to(marshal.global_position) < 4.2 and Settings.get_value("show_hints"):
		key = "Q"
		prompt = "Pistol-whip his swing aside"
	_discovery_prompt(key, prompt)


func _enter_old_chapel() -> void:
	if ch4.stage >= 4 or player.health <= 0:
		return
	ch4.stage = 4
	_end_play()
	game_won = true
	Game.save_progress(5 if Game.CHAPTERS.size() >= 5 else 4, Game.CHAPTERS.size() < 5)
	_set_music_track(ENDING_MUSIC_PATH, MINE_MUSIC_PATH)
	await Game.fade_to(1.0, 1.2)
	if Game.has_cutscene("choir_chapel"):
		var d := _cine_start()
		_stage_choir_chapel(d)
		await _play_cine("choir_chapel", d)
		await Game.fade_to(1.0, 1.2)
		_cine_finish()
	Game.busy = false
	if Game.CHAPTERS.size() >= 5:
		Game.start_chapter(5, true)
	else:
		Game.goto_main_menu()


## Chapter IV intro, 30 s: down the crypt stair into the light shaft, the buried street opening
## out below, ash falling through the lantern light, and Mara at the bottom step.
func _stage_cinder_intro(d: CineDirector) -> void:
	_hide_lantern_for(d, 32.5)
	var mara: Node3D = ch4.mara
	d.shot(9.0, Vector3(0.0, 10.5, 47.0), Vector3(0.0, 2.0, 18.0), Vector3(0.0, 4.2, 35.5), Vector3(0.0, 1.6, 12.0), 46.0, 42.0)
	d.shot(9.5, Vector3(-6.0, 2.4, 22.0), Vector3(1.5, 3.0, -10.0), Vector3(-3.0, 3.6, 8.0), Vector3(0.0, 2.6, -28.0), 40.0, 36.0)
	d.shot(7.0, Chapter4.MARKERS[0].at + Vector3(-2.4, 1.6, 4.2), Chapter4.MARKERS[0].at + Vector3(0, 1.3, 0), Chapter4.MARKERS[0].at + Vector3(-1.4, 1.5, 2.9), Chapter4.MARKERS[0].at + Vector3(0, 1.35, 0), 36.0, 30.0)
	d.shot(7.0, [mara, Vector3(1.2, 1.6, -1.8)], [mara, Vector3(0, 1.45, 0)], [mara, Vector3(0.85, 1.6, -1.4)], [mara, Vector3(0, 1.5, 0)], 32.0, 28.0)
	d.sound(1.0, DEEP_KNOCK_SFX, 0.7, -8.0)
	d.sound(19.5, BELL_TOLL_SFX, 0.55, -16.0)


## Chapter IV ending, 32 s: through the old chapel door. Fresh wax, a hymnal open on the pew,
## and over the pew-back a priest's coat from Red Hollow.
func _stage_choir_chapel(d: CineDirector) -> void:
	for e in _live_husks():
		e.queue_free()
	_hide_lantern_for(d, 32.5)
	var door := Chapter4.CHAPEL_DOOR
	var mara := _spawn_street_mara(door + Vector3(-1.8, 0.0, 3.4), door + Vector3(0.6, 0, 0), "Idle_Torch")
	# Sandoval's coat, hung on a nail beside the door, and his hymnal open on the step.
	var coat := PropKit.place(level_root, "hanging_coat", _ground_at(door + Vector3(1.25, 0.0, 0.32)), 0.0, PropKit.CINDER)
	coat.name = "Sandoval's coat"
	var book := PropKit.place(level_root, "open_book", _ground_at(door + Vector3(-0.45, 0.0, 0.9)) + Vector3(0, 0.01, 0), deg_to_rad(18.0), PropKit.CINDER)
	book.name = "Hymnal"
	var bp := book.global_position
	var cp := coat.global_position
	d.shot(8.0, door + Vector3(4.2, 1.8, 8.5), door + Vector3(0, 1.4, 0), door + Vector3(2.2, 1.6, 5.2), door + Vector3(0, 1.3, 0), 40.0, 36.0)
	d.shot(8.0, bp + Vector3(-0.9, 0.55, 1.1), bp + Vector3(0, 0.05, 0), bp + Vector3(-0.55, 0.42, 0.75), bp, 34.0, 30.0)
	d.shot(7.5, [mara, Vector3(1.2, 1.6, -1.8)], [mara, Vector3(0, 1.45, 0)], [mara, Vector3(0.85, 1.6, -1.4)], [mara, Vector3(0, 1.5, 0)], 32.0, 28.0)
	d.shot(9.0, cp + Vector3(-1.4, 1.5, 2.6), cp + Vector3(0, 1.3, 0), cp + Vector3(-0.7, 1.45, 1.6), cp + Vector3(0, 1.4, 0), 32.0, 26.0)
	d.sound(22.0, BELL_TOLL_SFX, 0.6, -10.0)
	d.beat(32.4, func() -> void:
		if is_instance_valid(mara):
			mara.queue_free())


## Eli's lantern would light whoever stands near him in a cutscene: put it out for the shot.
func _hide_lantern_for(d: CineDirector, length: float) -> void:
	var lamp := player.get_node_or_null("Eli's lantern") as Light3D
	if lamp == null:
		return
	lamp.visible = false
	d.beat(length - 0.1, func() -> void:
		if is_instance_valid(lamp):
			lamp.visible = true)


var ch5: Chapter5


func _setup_chapter5() -> void:
	if marshal:
		remove_child(marshal)
		marshal.free()
	current_boss_title = "THE CANTOR OF THE HOLLOW CHOIR"
	ammo_cache_positions = [Vector3(-2.2, 0.0, -21.5), Vector3(6.2, 0.0, 0.5), Vector3(-6.0, 0.0, 20.0), Vector3(12.0, 0.0, -19.5)]
	ammo_cache_taken.clear()
	for _i in ammo_cache_positions.size():
		ammo_cache_taken.append(false)
	ch5 = Chapter5.new()
	add_child(ch5)
	ch5.setup(self)
	var c = ENEMY_SCRIPT.new()
	c.name = "Cantor"
	c.set("archetype", "cantor")
	add_child(c)
	marshal = c
	ch5.cantor = c
	marshal.global_position = _ground_at(Chapter5.FRAME_SPOT + Vector3(0, 0, -2.5))
	marshal.setup(player)
	marshal.died.connect(_on_marshal_died)
	marshal.summon_requested.connect(ch5.summon_dead)
	marshal.set_active(false)
	_face(marshal, Chapter5.FRAME_SPOT + Vector3(0, 0, 10))
	boss_revealed = true
	player.global_position = _ground_at(Chapter5.START)
	player.reset_view()


func _chapter5_prompt() -> void:
	var key := ""
	var prompt := ""
	var cache_near := -1
	for i in range(ammo_cache_positions.size()):
		if not ammo_cache_taken[i] and player.global_position.distance_to(ammo_cache_positions[i]) < 2.4:
			cache_near = i
	var victim := ch5.takedown_target(player.global_position)
	var mk := ch5.marker_in_reach(player.global_position)
	if victim:
		key = "E"
		prompt = "Silence him"
		if Input.is_action_just_pressed("interact"):
			ch5.takedown(victim)
	elif not mk.is_empty():
		key = "E"
		prompt = mk.prompt
		if Input.is_action_just_pressed("interact"):
			ch5.read_marker(mk)
	elif cache_near >= 0:
		key = "E"
		prompt = "Take ammunition"
		if Input.is_action_just_pressed("interact"):
			_take_ammo(cache_near)
	elif not marshal.dead and bool(marshal.get("active")) and player.global_position.distance_to(marshal.global_position) < 4.2 and Settings.get_value("show_hints"):
		key = "Q"
		prompt = "Pistol-whip his swing aside"
	_discovery_prompt(key, prompt)


## The Cantor at the empty bell frame, tapping his fork: the hymn stops, and the dead stand up.
func _reveal_cantor() -> void:
	if _cine_running:
		return
	for p in ch5.patrol:
		ch5._alert(p)
	player.set_active(false)
	hud.visible = false
	if Game.has_cutscene("cantor_reveal"):
		var d := _cine_start()
		_stage_cantor_reveal(d)
		await _play_cine("cantor_reveal", d)
		await Game.fade_to(1.0, 0.3)
		_cine_finish()
		Game.fade_to(0.0, 0.5)
	if not game_started:
		return
	hud.visible = true
	player.set_active(true)
	marshal.set("scripted", false)
	marshal.set_active(true)
	for e in _live_husks():
		e.set_active(true)
	combat_music_started = true
	_set_music_track(MARSHAL_MUSIC_PATH, MINE_MUSIC_PATH)
	_set_objective(ch5.objective_text())
	hud.show_message("Every few breaths he strikes the fork. Stay out of the ring when it sounds.", 4.5)


func _stage_cantor_reveal(d: CineDirector) -> void:
	_hide_lantern_for(d, 24.5)
	var c: Node3D = marshal
	c.set("scripted", true)
	c.call("play_anim", "idle")
	var f := Chapter5.FRAME_SPOT
	d.shot(7.0, f + Vector3(-5.5, 1.4, 9.0), f + Vector3(0, 1.8, -2.5), f + Vector3(-3.0, 1.6, 6.0), f + Vector3(0, 1.8, -2.5), 40.0, 34.0)
	d.shot(6.0, [c, Vector3(1.4, 1.7, 4.6)], [c, Vector3(0, 1.6, 0)], [c, Vector3(1.0, 1.7, 3.8)], [c, Vector3(0, 1.65, 0)], 34.0, 30.0)
	d.shot(5.5, [c, Vector3(-3.2, 2.6, -5.0)], [c, Vector3(0, 1.2, 0)], [c, Vector3(-4.2, 3.2, -6.5)], [c, Vector3(0, 1.0, 0)], 44.0, 48.0)
	d.shot(6.0, [c, Vector3(-1.4, 1.6, 4.8)], [c, Vector3(0, 1.7, 0)], [c, Vector3(-1.0, 1.65, 4.0)], [c, Vector3(0, 1.7, 0)], 34.0, 30.0)
	d.beat(6.2, func() -> void:
		if is_instance_valid(c):
			c.call("play_anim", "taunt", 1.0, true))
	d.beat(13.2, func() -> void:
		if is_instance_valid(c):
			c.call("play_anim", "summon", 0.9, true)
		ch5.summon_dead(5)
		for e in _live_husks():
			e.set_active(false))
	d.sound(13.0, BELL_TOLL_SFX, 3.2, -4.0)
	d.shake(13.1, 0.5)


## Chapter V intro, 30 s: from the chapel shadow, the procession passes with lanterns.
func _stage_choir_intro(d: CineDirector) -> void:
	_hide_lantern_for(d, 30.5)
	var mara: Node3D = ch5.mara
	var walker: Node3D = ch5.patrol[3].e
	d.shot(8.5, Vector3(-3.4, 1.5, -25.5), Vector3(0.0, 1.4, -6.0), Vector3(-2.6, 1.45, -24.0), Vector3(0.4, 1.4, -4.0), 38.0, 34.0)
	d.shot(7.5, [walker, Vector3(1.6, 1.4, 3.2)], [walker, Vector3(0, 1.5, 0)], [walker, Vector3(1.0, 1.5, 2.2)], [walker, Vector3(0, 1.55, 0)], 34.0, 30.0)
	d.shot(7.0, [mara, Vector3(1.2, 1.6, -1.8)], [mara, Vector3(0, 1.45, 0)], [mara, Vector3(0.85, 1.6, -1.4)], [mara, Vector3(0, 1.5, 0)], 32.0, 28.0)
	d.shot(7.5, Vector3(0.0, 7.5, -20.0), Vector3(0.0, 0.5, 6.0), Vector3(0.0, 9.0, -14.0), Vector3(0.0, 0.5, 12.0), 46.0, 50.0)


func _finish_chapter5() -> void:
	_end_play()
	game_won = true
	Game.save_progress(6 if Game.CHAPTERS.size() >= 6 else 5, Game.CHAPTERS.size() < 6)
	_set_music_track(ENDING_MUSIC_PATH, MINE_MUSIC_PATH)
	await Game.fade_to(1.0, 1.2)
	if Game.has_cutscene("choir_roll"):
		var d := _cine_start()
		_stage_choir_roll(d)
		await _play_cine("choir_roll", d)
		await Game.fade_to(1.0, 1.2)
		_cine_finish()
	Game.busy = false
	if Game.CHAPTERS.size() >= 6:
		Game.start_chapter(6, true)
	else:
		Game.goto_main_menu()


## Chapter V ending, 30 s: Mara reads the roll by the fork's glow at the bell frame.
func _stage_choir_roll(d: CineDirector) -> void:
	_hide_lantern_for(d, 30.5)
	for e in _live_husks():
		e.queue_free()
	var f := Chapter5.FRAME_SPOT
	var mara := _spawn_street_mara(f + Vector3(-1.2, 0.0, 2.0), f + Vector3(1.0, 0, -1.0), "Idle_Torch")
	d.shot(8.0, f + Vector3(3.6, 1.7, 6.5), f + Vector3(-0.6, 1.2, 1.2), f + Vector3(2.2, 1.6, 4.4), f + Vector3(-0.8, 1.2, 1.6), 38.0, 34.0)
	d.shot(8.0, [mara, Vector3(1.2, 1.6, -1.8)], [mara, Vector3(0, 1.45, 0)], [mara, Vector3(0.85, 1.6, -1.4)], [mara, Vector3(0, 1.5, 0)], 32.0, 28.0)
	d.shot(7.0, f + Vector3(0.0, 2.2, 3.0), f + Vector3(0, 3.2, -6.0), f + Vector3(0.0, 2.6, 2.0), f + Vector3(0, 6.0, -8.0), 40.0, 36.0)
	d.shot(7.0, Vector3(0.0, 4.0, 22.0), Vector3(0.0, 6.0, 32.0), Vector3(0.0, 3.2, 20.0), Vector3(0.0, 9.0, 36.0), 42.0, 40.0)
	d.sound(22.5, BELL_TOLL_SFX, 0.6, -10.0)
	d.beat(30.3, func() -> void:
		if is_instance_valid(mara):
			mara.queue_free())


func _chapter3_fires_done() -> void:
	if not game_started:
		return
	ch3.hunt = true
	_set_objective(ch3.objective_text())
	_set_music_track(TOWN_MUSIC_PATH, TITLE_MUSIC_PATH)
	hud.show_message("Lanterns move in the telegraph office. Up on Boot Hill, a spade bites dirt.", 4.5)


## Mara, standing in the street: rigged scan on a Quaternius idle (or `anim`).
func _spawn_street_mara(at: Vector3, face: Vector3, anim := "Idle_Talking") -> Node3D:
	var root := Node3D.new()
	root.name = "Mara (street)"
	level_root.add_child(root)
	root.global_position = _ground_at(at)
	var model := ActorRig.load_character("mara/scene.gltf", 1.66)
	root.add_child(model)
	if ActorRig.retarget_cached("res://assets/anim/ual1.glb", anim, model, "mara/scene.gltf", "talk"):
		var ap := ActorRig.player_of(model)
		ap.get_animation("talk").loop_mode = Animation.LOOP_LINEAR
		ap.play("talk")
	_face(root, face)
	root.rotate_y(PI)   # the scan faces +Z
	var fill := OmniLight3D.new()
	fill.light_color = Color(1.0, 0.62, 0.36)
	fill.light_energy = 0.9 if chapter < 4 else 0.22
	fill.omni_range = 3.0
	fill.position = Vector3(0.6, 1.8, 1.0)
	root.add_child(fill)
	return root


## Chapter III intro, 30 s: Main Street with every lamp out, the dead standing in it, the one
## lit window of the telegraph office, the dark fire posts, and Mara sending Eli on.
func _stage_lights_intro(d: CineDirector) -> void:
	_spawn_husks()
	var eli := Vector3(0.6, 0.0, 19.0)
	var mara := _spawn_street_mara(Vector3(-0.9, 0.0, 18.2), eli + Vector3(0, 0, -6))
	var window := Vector3(-12.0, 4.6, 2.0)
	var f0: Vector3 = Chapter3.FIRES[0]
	# 1: high over the dark street, sinking toward it.
	d.shot(9.0, Vector3(9, 14, 34), Vector3(0, 1.5, -8), Vector3(4, 6.5, 26), Vector3(0, 1.4, -12), 40.0, 36.0)
	# 2: up at the lit telegraph window, a voice from the balcony.
	d.shot(4.5, window + Vector3(7.0, -3.2, 5.0), window, window + Vector3(6.0, -3.0, 3.6), window + Vector3(0, 0.2, 0), 34.0, 30.0)
	# 3: slow dolly up the middle of the street past the first fire post and the dead.
	d.shot(13.0, Vector3(0.4, 1.4, 16.0), f0 + Vector3(0, 2.0, -6.0), Vector3(-0.6, 1.6, 9.5), Vector3(0.5, 1.6, -14.0), 38.0, 34.0)
	# 4: Mara, close.
	d.shot(6.5, [mara, Vector3(0.9, 1.55, -1.25)], [mara, Vector3(0, 1.52, 0)], [mara, Vector3(0.6, 1.55, -1.0)], [mara, Vector3(0, 1.54, 0)], 30.0, 27.0)
	d.sound(0.4, BELL_TOLL_SFX, 0.8, -14.0)
	d.beat(32.5, func() -> void:
		if is_instance_valid(mara):
			mara.queue_free())


## Chapter III ending, 34 s: knocks under the chapel, the slabs before its steps grinding apart,
## a stair going down into orange dark, and the town from above as something knocks back.
func _stage_crypt(d: CineDirector) -> void:
	for e in _live_husks():
		e.queue_free()
	var c := bell_position + Vector3(0.0, 0.0, 3.2)
	var hatch := _build_crypt_hatch(c)
	var mara := _spawn_street_mara(c + Vector3(-2.6, 0.0, 3.4), c, "Idle")
	d.shot(7.0, c + Vector3(7.5, 2.2, 10.0), c + Vector3(0, 1.0, -3.0), c + Vector3(6.0, 1.8, 8.0), c + Vector3(0, 0.8, -3.0), 40.0, 38.0)
	for t in [0.9, 1.5, 2.1]:
		d.sound(t, DEEP_KNOCK_SFX, 1.0, 2.0)
		d.shake(t, 0.35)
		d.beat(t, func() -> void: _dust_puff(c))
	d.shot(7.0, c + Vector3(2.6, 0.9, 3.6), c + Vector3(0, 0.4, 0), c + Vector3(2.0, 1.1, 2.9), c + Vector3(0, 0.3, 0), 44.0, 40.0)
	d.beat(7.4, func() -> void:
		_dust_puff(c)
		var left: Node3D = hatch.get_node("Door L")
		var right: Node3D = hatch.get_node("Door R")
		var tw := create_tween().set_parallel(true)
		tw.tween_property(left, "rotation:z", deg_to_rad(-118.0), 4.2).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_IN_OUT)
		tw.tween_property(right, "rotation:z", deg_to_rad(118.0), 4.6).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_IN_OUT)
		var glow: OmniLight3D = hatch.get_node("Below")
		tw.tween_property(glow, "light_energy", 7.0, 5.0)
		var fl: MeshInstance3D = hatch.get_node("Glow floor")
		tw.tween_property(fl.material_override, "emission_energy_multiplier", 1.4, 5.0))
	d.sound(7.4, BOSS_GRIND_SFX, 0.7, -2.0)
	d.shake(7.6, 0.2)
	d.shot(8.0, c + Vector3(0.4, 3.4, 3.2), c + Vector3(0, 0.2, -0.2), c + Vector3(0.2, 2.4, 2.0), c + Vector3(0, 0.0, -0.4), 46.0, 40.0)
	d.shot(12.0, c + Vector3(0, 3.0, 6.0), c, c + Vector3(4.0, 22.0, 34.0), c + Vector3(0, 0, -4.0), 42.0, 46.0)
	d.sound(26.2, DEEP_KNOCK_SFX, 0.8, 4.0)
	d.shake(26.2, 0.5)
	d.beat(33.5, func() -> void:
		if is_instance_valid(mara):
			mara.queue_free())


func _build_crypt_hatch(c: Vector3) -> Node3D:
	# A sunken stone cellar head before the chapel steps: knee-high walls, two iron-bound doors
	# lying shut on top. When they swing up, steps drop away into an orange glow.
	var root := Node3D.new()
	root.name = "Crypt hatch"
	level_root.add_child(root)
	root.global_position = _ground_at(c)
	var stone := Realism.pbr("rock_face_03", 0.9, Color(0.62, 0.56, 0.5))
	var wood := Realism.pbr("weathered_planks", 1.2, Color(0.45, 0.36, 0.3)) if ResourceLoader.exists("res://assets/textures/pbr/weathered_planks") else StandardMaterial3D.new()
	if wood.albedo_texture == null:
		wood.albedo_color = Color(0.22, 0.15, 0.1)
		wood.roughness = 0.9
	var iron := StandardMaterial3D.new()
	iron.albedo_color = Color(0.1, 0.09, 0.08)
	iron.metallic = 0.8
	iron.roughness = 0.6
	var h := 0.8
	PropKit.place(root, "crypt_collar", Vector3.ZERO, 0.0, PropKit.CINDER)
	# The well inside: black walls, glowing floor far below, the top steps catching the light.
	var inner := StandardMaterial3D.new()
	inner.albedo_color = Color(0.05, 0.035, 0.03)
	inner.roughness = 1.0
	var floor_glow := MeshInstance3D.new()
	var fm := PlaneMesh.new()
	fm.size = Vector2(2.1, 2.5)
	floor_glow.mesh = fm
	var fg := StandardMaterial3D.new()
	fg.albedo_color = Color(0.02, 0.01, 0.005)
	fg.emission_enabled = true
	fg.emission = Color(0.85, 0.2, 0.04)
	fg.emission_energy_multiplier = 0.0
	floor_glow.material_override = fg
	floor_glow.name = "Glow floor"
	floor_glow.position = Vector3(0, 0.03, 0)
	root.add_child(floor_glow)
	# Steps run down from the rim and fade into the glow, so the well reads as deep.
	for k in 5:
		var step := PropKit.place(root, "crypt_step", Vector3(0, 0.68 - k * 0.14, 1.05 - k * 0.38), 0.0, PropKit.CINDER)
		if k > 0:
			for mi in step.find_children("*", "MeshInstance3D", true, false):
				var m3 := mi as MeshInstance3D
				var src := m3.get_active_material(0)
				if src is BaseMaterial3D:
					var dm := src.duplicate() as BaseMaterial3D
					dm.albedo_color = dm.albedo_color.darkened(0.18 * k)
					m3.set_surface_override_material(0, dm)
	# Two doors hinged on the long outer edges.
	for side in [-1, 1]:
		var hinge := Node3D.new()
		hinge.name = "Door L" if side < 0 else "Door R"
		hinge.position = Vector3(side * 1.08, h + 0.04, 0)
		root.add_child(hinge)
		PropKit.place(hinge, "crypt_door", Vector3.ZERO, 0.0 if side > 0 else PI, PropKit.CINDER)
	var below := OmniLight3D.new()
	below.name = "Below"
	below.light_color = Color(1.0, 0.36, 0.1)
	below.light_energy = 0.0
	below.omni_range = 7.0
	below.light_volumetric_fog_energy = 3.0
	below.position = Vector3(0, 0.35, 0)
	root.add_child(below)
	return root


func _open_crypt() -> void:
	if ch3.crypt_open:
		return
	ch3.crypt_open = true
	_end_play()
	game_won = true
	Game.save_progress(4)
	_set_music_track(ENDING_MUSIC_PATH, TOWN_MUSIC_PATH)
	await Game.fade_to(1.0, 1.2)
	if Game.has_cutscene("crypt_opens"):
		var d := _cine_start()
		_stage_crypt(d)
		await _play_cine("crypt_opens", d)
		await Game.fade_to(1.0, 1.2)
		_cine_finish()
	Game.busy = false
	Game.start_chapter(4, true)


func _take_ammo(index: int) -> void:
	if ammo_cache_taken[index]:
		return
	play_sfx_at(AMMO_PICKUP_SFX, ammo_cache_positions[index] + Vector3(0, 1, 0), -2.0)
	ammo_cache_taken[index] = true
	player.add_reserve(12)
	var cache := level_root.get_node_or_null("Ammo cache %d" % (index + 1))
	if cache:
		cache.visible = false
		cache.set_collision_layer_value(1, false)
		cache.set_collision_mask_value(1, false)
	hud.show_message("Twelve rounds recovered.", 2.0)

func _end_play() -> void:
	game_started = false
	player.set_active(false)
	marshal.set_active(false)
	hud.visible = false
	Input.mouse_mode = Input.MOUSE_MODE_HIDDEN

func _ring_bell() -> void:
	_end_play()
	UISound.play("start", 0.0)
	Game.save_progress(2)
	await Game.fade_to(1.0, 1.2)
	if Game.has_cutscene("bell_rung"):
		var d := _cine_start()
		_stage_bell_rung(d)
		await _play_cine("bell_rung", d)
		await Game.fade_to(1.0, 0.9)
		_cine_finish()
	Game.busy = false
	Game.start_chapter(2, true)

var husks: Array = []
const HUSK_POINTS := {
	1: [Vector3(-4.0, 0.0, 7.0), Vector3(4.5, 0.0, 4.0), Vector3(-3.0, 0.0, -7.0), Vector3(3.5, 0.0, -10.0), Vector3(-5.5, 0.0, 1.0)],
	2: [Vector3(-2.0, 0.0, 9.0), Vector3(2.5, 0.0, 4.0), Vector3(-1.5, 0.0, -3.0), Vector3(2.0, 0.0, -8.0)],
	3: [Vector3(-2.5, 0.0, 12.0), Vector3(3.0, 0.0, 6.0), Vector3(-5.0, 0.0, -1.0), Vector3(1.5, 0.0, -12.0),
		Vector3(-1.0, 0.0, -24.0), Vector3(5.0, 0.0, -17.0), Vector3(-6.0, 0.0, 15.0)],
	# Cinder Rest: townsfolk standing where the ash caught them, until Eli walks too close.
	4: [Vector3(-2.0, 0.0, 12.0), Vector3(3.5, 0.0, 9.0), Vector3(-4.5, 0.0, 2.5), Vector3(4.0, 0.0, -2.0), Vector3(-1.0, 0.0, -10.0)],
}

## "The dead got up to listen": shambling townsfolk between Eli and the boss.
func _spawn_husks() -> void:
	if not husks.is_empty():
		return
	var i := 0
	for pt in HUSK_POINTS.get(chapter, []):
		_make_husk(pt, i)
		i += 1


func _make_husk(pt: Vector3, i: int) -> Node3D:
	var models := ["creepy_villager.glb", "western_cowboy_rigged.glb"]
	var e = ENEMY_SCRIPT.new()
	e.name = "Husk%d" % i
	e.set("archetype", "husk")
	e.set("husk_model", models[i % models.size()])
	add_child(e)
	e.global_position = _ground_at(pt)
	e.rotation.y = randf() * TAU
	e.setup(player)
	e.set_active(false)
	husks.append(e)
	return e


## Drops a point onto whatever floor is under it, so nothing hovers before it wakes.
func _ground_at(pt: Vector3) -> Vector3:
	var space := get_world_3d().direct_space_state
	var q := PhysicsRayQueryParameters3D.create(pt + Vector3(0, 2.0, 0), pt - Vector3(0, 6.0, 0))
	q.collision_mask = 1
	# Characters are not ground: skip the player and anyone standing on the spot.
	var skip: Array[RID] = []
	if is_instance_valid(player):
		skip.append(player.get_rid())
	for e in get_tree().get_nodes_in_group("enemy"):
		if e is CollisionObject3D:
			skip.append(e.get_rid())
	q.exclude = skip
	var hit := space.intersect_ray(q)
	return hit.position if hit else Vector3(pt.x, 0.0, pt.z)


func _live_husks() -> Array:
	var out := []
	for e in husks:
		if is_instance_valid(e) and not e.dead:
			out.append(e)
	return out


func _update_husks() -> void:
	for e in husks:
		if not is_instance_valid(e) or e.dead:
			continue
		if _reveal_running or _cine_running:
			e.set_active(false)
		elif not e.active and player.global_position.distance_to(e.global_position) < 17.0:
			e.set_active(true)


## Static scans of dead miners slumped along the drift.
func _place_mine_corpses() -> void:
	var path := "res://assets/models/sk/zombie_miner.glb"
	if not ResourceLoader.exists(path):
		return
	for spot in [[Vector3(-3.6, 0.18, 12.0), 0.7], [Vector3(3.8, 0.18, -1.5), -2.2]]:
		var c := (load(path) as PackedScene).instantiate() as Node3D
		c.name = "Dead miner"
		c.scale = Vector3.ONE * 0.9
		c.rotation = Vector3(-PI / 2.0, spot[1], 0.0)
		c.position = spot[0]
		level_root.add_child(c)
		for mi in c.find_children("*", "MeshInstance3D", true, false):
			var m := mi as MeshInstance3D
			for si in m.mesh.get_surface_count():
				var src := m.get_active_material(si) as StandardMaterial3D
				if src:
					var d := src.duplicate() as StandardMaterial3D
					d.albedo_color *= Color(0.5, 0.45, 0.42)
					m.set_surface_override_material(si, d)


var _cine_cam: Camera3D
var _cine_tweens: Array[Tween] = []

## In-engine boss reveal: a camera on the real boss model, with the boss walking in and posing.
## Runs alongside the subtitle/letterbox overlay from Game.play_cutscene (8.5 s).
func _stage_reveal() -> void:
	var boss := marshal as Node3D
	var p := player.global_position
	var to_player := p - boss.global_position
	to_player.y = 0.0
	var d := to_player.normalized()
	var right := d.cross(Vector3.UP).normalized()
	# The boss steps toward the player and stops at a talking distance.
	var start := boss.global_position
	var stop := start + d * clampf(to_player.length() - 6.0, 0.0, 3.0)
	boss.look_at(boss.global_position + d, Vector3.UP)
	boss.set("scripted", true)
	player.gun_root.visible = false
	_cine_cam = Camera3D.new()
	_cine_cam.name = "Cinematic camera"
	_cine_cam.fov = 42.0
	add_child(_cine_cam)
	_cine_cam.current = true
	var eye_h := 1.82 if chapter == 1 else 2.0
	var tw := create_tween()
	_cine_tweens.append(tw)
	# Shot 1 (0-3.4 s): low, over the shoulder, the boss walking in out of the dust.
	if chapter == 2:
		# Mara's warning over a long lens down the drift, then the Foreman roars into a low close-up.
		stop = start
		var a0 := p - d * 0.2 + right * 0.6 + Vector3.UP * 1.5
		var a1 := p + d * 2.2 + right * 0.4 + Vector3.UP * 1.45
		_cine_cam.fov = 34.0
		tw.tween_method(func(k: float) -> void: _set_cam(a0.lerp(a1, k), start + Vector3.UP * 1.5), 0.0, 1.0, 2.8)
		tw.tween_callback(func() -> void:
			boss.call("play_anim", "taunt", 0.85, true)
			_cine_cam.fov = 46.0)
		var b0 := start + d * 3.0 + right * 0.9 + Vector3.UP * 0.9
		var b1 := start + d * 2.3 + right * 0.6 + Vector3.UP * 1.0
		tw.tween_method(func(k: float) -> void: _set_cam(b0.lerp(b1, k), start + Vector3.UP * 1.75), 0.0, 1.0, 4.2)
	elif chapter == 3:
		# The Undertaker doesn't come to you: he straightens up from the grave he's digging.
		stop = start
		boss.call("play_anim", "taunt", 0.8, true)
		var a0 := p - d * 0.4 + right * 0.75 + Vector3.UP * 1.0
		var a1 := p + d * 2.0 + right * 0.55 + Vector3.UP * 1.1
		_cine_cam.fov = 34.0
		tw.tween_method(func(k: float) -> void: _set_cam(a0.lerp(a1, k), start + Vector3.UP * 1.4), 0.0, 1.0, 6.5)
		tw.tween_callback(func() -> void: _cine_cam.fov = 40.0)
		var b0 := start + d * 2.8 + right * 0.7 + Vector3.UP * 1.1
		var b1 := start + d * 2.1 + right * 0.45 + Vector3.UP * 1.25
		tw.tween_method(func(k: float) -> void: _set_cam(b0.lerp(b1, k), start + Vector3.UP * 1.8), 0.0, 1.0, 6.4)
	else:
		boss.call("play_anim", "walk", 0.9)
		var mover := create_tween()
		_cine_tweens.append(mover)
		mover.tween_property(boss, "global_position", stop, 3.2)
		mover.tween_callback(func() -> void: boss.call("play_anim", "taunt", 1.0, true))
		mover.tween_interval(1.4)
		mover.tween_callback(func() -> void: boss.call("play_anim", "idle"))
		var a0 := p - d * 0.4 + right * 0.75 + Vector3.UP * 0.95
		var a1 := p + d * 1.4 + right * 0.55 + Vector3.UP * 1.05
		tw.tween_method(func(k: float) -> void: _set_cam(a0.lerp(a1, k), boss.global_position + Vector3.UP * 1.3), 0.0, 1.0, 3.4)
		# Shot 2 (3.4-6.8 s): close and low on the Marshal as he speaks.
		var b0 := stop + d * 2.4 - right * 0.6 + Vector3.UP * 1.25
		var b1 := stop + d * 1.75 - right * 0.35 + Vector3.UP * 1.35
		tw.tween_method(func(k: float) -> void: _set_cam(b0.lerp(b1, k), stop + Vector3.UP * (eye_h - 0.12)), 0.0, 1.0, 3.4)
	# Last beat: ease back to Eli's eyes so control hands over without a cut.
	var from_cam := Transform3D()
	tw.tween_callback(func() -> void: from_cam = _cine_cam.global_transform)
	tw.tween_method(func(k: float) -> void:
		var pc: Camera3D = player.camera
		if pc:
			_cine_cam.global_transform = from_cam.interpolate_with(pc.global_transform, smoothstep(0.0, 1.0, k))
	, 0.0, 1.0, 1.4)


func _set_cam(pos: Vector3, target: Vector3) -> void:
	if is_instance_valid(_cine_cam):
		_cine_cam.global_position = pos
		_cine_cam.look_at(target, Vector3.UP)


func _end_reveal_camera() -> void:
	for t in _cine_tweens:
		if t and t.is_valid():
			t.kill()
	_cine_tweens.clear()
	if is_instance_valid(_cine_cam):
		_cine_cam.queue_free()
	var pc: Camera3D = player.camera
	if pc:
		pc.current = true
	if marshal:
		marshal.set("scripted", false)
	player.gun_root.visible = true


# ------------------------------------------------------------------ the siege of the chapel
# Ringing the bell is not free: the moment Eli reaches the chapel the dead come for it,
# three waves, the last clawing up out of Boot Hill beside the church.

const SIEGE_DONE := 4
const BOOT_HILL := Vector3(-14.0, 0.0, -38.0)
var siege_state := -1           # -1 before the Marshal falls, 0 waiting, 1..3 waves, 4 done
var _siege_wave: Array = []
var _siege_pause := 0.0
var _grave_spots: Array[Vector3] = []

func _update_siege(delta: float) -> void:
	if siege_state == 0:
		if player.global_position.distance_to(bell_position) < 13.0:
			siege_state = 1
			_set_music_track(SIEGE_MUSIC_PATH, MARSHAL_MUSIC_PATH)
			_set_objective("Hold the chapel: the dead are coming for the bell (1/3)")
			hud.show_message("The street fills with the dead.", 3.0)
			_spawn_siege_wave(1)
		return
	_siege_pause = maxf(0.0, _siege_pause - delta)
	var alive := 0
	for e in _siege_wave:
		if is_instance_valid(e) and not e.dead:
			alive += 1
	if alive > 0 or _siege_pause > 0.0:
		return
	if _siege_wave.is_empty():
		return
	_siege_wave.clear()
	if siege_state >= 3:
		siege_state = SIEGE_DONE
		_set_music_track(TOWN_MUSIC_PATH, TITLE_MUSIC_PATH)
		_set_objective("Ring the Ash Bell")
		hud.show_message("Quiet. For now. Ring it.", 3.5)
		return
	siege_state += 1
	_siege_pause = 2.5
	_set_objective("Hold the chapel: the dead are coming for the bell (%d/3)" % siege_state)
	hud.show_message("Boot Hill is moving." if siege_state == 2 else "All of them. Every grave.", 3.0)
	if siege_state == 2:
		eli_says("eli_graves", true)
	get_tree().create_timer(2.5).timeout.connect(func() -> void:
		if game_started:
			_spawn_siege_wave(siege_state))


func _spawn_siege_wave(n: int) -> void:
	var street := [Vector3(-2.5, 0.0, 14.0), Vector3(2.5, 0.0, 16.0), Vector3(0.0, 0.0, 19.0), Vector3(-4.0, 0.0, 10.0), Vector3(4.0, 0.0, 11.0), Vector3(-1.0, 0.0, 22.0)]
	var spots := []
	match n:
		1:
			spots = street.slice(0, 4).map(func(p): return [p, false])
		2:
			for i in 5:
				spots.append([_grave_spots[i % _grave_spots.size()], true])
		_:
			for i in 4:
				spots.append([street[(i + 2) % street.size()], false])
			for i in 4:
				spots.append([_grave_spots[(i + 5) % _grave_spots.size()], true])
	var k := 0
	for sp in spots:
		var e := _make_husk(sp[0], 40 + n * 10 + k)
		_siege_wave.append(e)
		if sp[1]:
			_rise_from_grave(e, k * 0.35)
		else:
			e.set_active(true)
		k += 1


var _pack_calm := 0.0
## Outside boss fights and the siege, a pack of hunting husks gets its own fight music.
func _update_pack_music(delta: float) -> void:
	if combat_music_started or (siege_state >= 1 and siege_state < SIEGE_DONE):
		return
	var hunting := 0
	for e in _live_husks():
		if e.get("active") and player.global_position.distance_to(e.global_position) < 18.0:
			hunting += 1
	if side_jobs:
		hunting += side_jobs.live_hunting(player.global_position)
	var explore := TOWN_MUSIC_PATH if chapter == 1 or chapter == 3 or chapter == 6 else MINE_MUSIC_PATH
	if hunting >= 2:
		_pack_calm = 0.0
		_set_music_track(HUSK_COMBAT_MUSIC_PATH, explore)
	elif active_music_path == HUSK_COMBAT_MUSIC_PATH:
		_pack_calm += delta
		if _pack_calm > 6.0:
			_set_music_track(explore, TITLE_MUSIC_PATH)

## One-shot positional sound that frees itself when done.
func play_sfx_at(stream: AudioStream, pos: Vector3, db := 0.0, pitch := 1.0, unit := 10.0) -> void:
	var a := AudioStreamPlayer3D.new()
	a.stream = stream
	a.bus = "SFX"
	a.volume_db = db
	a.pitch_scale = pitch
	a.unit_size = unit
	a.max_distance = 120.0
	add_child(a)
	a.global_position = pos
	a.finished.connect(a.queue_free)
	a.play()

## Life in the background: crows in town, the dead moaning somewhere out of sight.
func _update_ambient_events(delta: float) -> void:
	_ambient_timer -= delta
	if _ambient_timer > 0.0 or not is_instance_valid(player):
		return
	_ambient_timer = randf_range(14.0, 30.0)
	var ang := randf() * TAU
	var far := player.global_position + Vector3(cos(ang), 0.0, sin(ang)) * randf_range(18.0, 34.0)
	var husks_alive := get_tree().get_nodes_in_group("enemy").filter(func(n): return n.get("archetype") == "husk" and not n.get("dead")).size()
	if husks_alive > 0 and randf() < 0.55:
		play_sfx_at(DISTANT_MOANS_SFX, far + Vector3(0, 2, 0), -6.0, randf_range(0.85, 1.05), 16.0)
	elif chapter == 1:
		play_sfx_at(CROW_SFX, far + Vector3(0, 7, 0), -8.0, randf_range(0.95, 1.05), 14.0)

## Gives a lantern its hiss and crackle, heard only up close.
func _attach_lantern_sound(lamp: Node3D) -> void:
	var a := AudioStreamPlayer3D.new()
	a.name = "Lantern hiss"
	var w := LANTERN_FIRE_SFX as AudioStreamWAV
	if w and w.loop_mode == AudioStreamWAV.LOOP_DISABLED:
		w.loop_mode = AudioStreamWAV.LOOP_FORWARD
		w.loop_end = int(w.get_length() * w.mix_rate)
	a.stream = LANTERN_FIRE_SFX
	a.bus = "SFX"
	a.volume_db = -16.0
	a.unit_size = 1.6
	a.max_distance = 9.0
	a.autoplay = true
	lamp.add_child(a)

## A husk claws up out of its grave: starts below the dirt, rises with a burst of dust.
func _rise_from_grave(e: Node3D, delay: float) -> void:
	var final := e.global_position
	_face(e, player.global_position)
	e.visible = false
	var tw := create_tween()
	tw.tween_interval(delay)
	tw.tween_callback(func() -> void:
		if not is_instance_valid(e):
			return
		e.visible = true
		_dust_puff(final)
		play_sfx_at(GRAVE_RISE_SFX, final, -2.0, randf_range(0.9, 1.1))
		var t: float = e.rise_up() if e.has_method("rise_up") else 0.0
		if t <= 0.0:
			e.global_position = final - Vector3(0, 1.7, 0)
			create_tween().tween_property(e, "global_position", final, 1.5).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
			t = 1.5
		get_tree().create_timer(t * 0.85).timeout.connect(func() -> void:
			if is_instance_valid(e) and not e.dead:
				e.set_active(true)))


## Boot Hill: a fenced graveyard beside the chapel. Scanned-texture dirt mounds, weathered
## sandstone headstones, plank crosses, an open grave, a hanging board over the gate.
const BOOT_HILL_KIT := preload("res://assets/models/boot_hill/boot_hill_kit.glb")
const GRAVE_NAMES := ["J. HARLAN\n1834 - 1889", "MAE TOLLIVER\nFELL ASLEEP", "UNKNOWN\nFOUND ON THE ROAD", "AMOS REED\nSHOT IN THE BACK", "LITTLE SUE\n1886 - 1888", "C. OKAFOR\nWIRED HIS LAST"]

## Boot Hill from the grave kit (tools/blender/build_boot_hill.py): stone-kerbed cairns, plank
## crosses, sandstone headstones, a picket fence with a hanging gate and one open grave.
func _build_boot_hill() -> void:
	var c := BOOT_HILL
	var hill := Node3D.new()
	hill.name = "Boot Hill"
	hill.set_meta("no_auto_collide", true)
	level_root.add_child(hill)
	var kit: Node3D = BOOT_HILL_KIT.instantiate()
	var body := StaticBody3D.new()
	body.name = "Boot Hill collision"
	hill.add_child(body)
	var rng := RandomNumberGenerator.new()
	rng.seed = 1891
	var place := func(variant: String, pos: Vector3, yaw: float, scale_x := 1.0) -> Node3D:
		var src := kit.get_node_or_null(variant)
		if src == null:
			push_warning("Boot Hill kit has no " + variant)
			return Node3D.new()
		var n: Node3D = src.duplicate()
		n.transform = Transform3D(Basis(Vector3.UP, yaw).scaled(Vector3(scale_x, 1, 1)), pos)
		hill.add_child(n)
		return n
	var solid := func(size: Vector3, pos: Vector3, yaw := 0.0) -> void:
		var cs := CollisionShape3D.new()
		var sh := BoxShape3D.new()
		sh.size = size
		cs.shape = sh
		cs.transform = Transform3D(Basis(Vector3.UP, yaw), pos)
		body.add_child(cs)
	# Fence: fill each run with whole 2 m sections, stretched slightly to fit.
	var run := func(a: Vector3, b: Vector3) -> void:
		var d := b - a
		var n := maxi(1, int(ceil(d.length() / 2.0)))
		var yaw := atan2(-d.z, d.x)
		for k in n:
			var mid := a + d * ((k + 0.5) / n)
			place.call("fence_section", mid, yaw + rng.randf_range(-0.02, 0.02), d.length() / n / 2.0)
		solid.call(Vector3(d.length(), 1.1, 0.14), a + d * 0.5 + Vector3(0, 0.55, 0), yaw)
	run.call(c + Vector3(-6.5, 0, -7.0), c + Vector3(6.5, 0, -7.0))
	run.call(c + Vector3(-6.5, 0, -7.0), c + Vector3(-6.5, 0, 7.0))
	run.call(c + Vector3(-6.5, 0, 7.0), c + Vector3(-1.75, 0, 7.0))
	run.call(c + Vector3(1.75, 0, 7.0), c + Vector3(6.5, 0, 7.0))
	# The gate and its name board.
	var gate: Node3D = place.call("boot_hill_gate", c + Vector3(0, 0, 7.0), 0.0)
	for x in [-1.6, 1.6]:
		solid.call(Vector3(0.22, 2.6, 0.22), c + Vector3(x, 1.3, 7.0))
	var lbl := Label3D.new()
	lbl.text = "BOOT HILL"
	lbl.font_size = 64
	lbl.pixel_size = 0.0055
	lbl.modulate = Color(0.09, 0.06, 0.045, 0.92)
	lbl.outline_size = 0
	lbl.shaded = true
	lbl.double_sided = false
	lbl.position = Vector3(0, 2.13, 0.02)
	gate.add_child(lbl)
	# Graves: 3 rows of 4.
	_grave_spots.clear()
	var named := 0
	for row in 3:
		for col in 4:
			var g := c + Vector3(-4.2 + col * 2.6 + rng.randf_range(-0.3, 0.3), 0.0, -4.0 + row * 3.4 + rng.randf_range(-0.3, 0.3))
			_grave_spots.append(g + Vector3(0, 0, 0.9))
			var yaw := rng.randf_range(-0.12, 0.12)
			var roll := rng.randf()
			if roll < 0.55:
				place.call(["grave_cairn_a", "grave_cairn_b", "grave_cairn_c"][(row * 4 + col) % 3], g, yaw)
				solid.call(Vector3(0.12, 1.0, 0.12), g + Vector3(0, 0.5, -0.06), yaw)
			elif roll < 0.75:
				var gb: Node3D = place.call("grave_board", g, yaw)
				solid.call(Vector3(0.7, 0.75, 0.12), g + Vector3(0, 0.35, -0.05), yaw)
				var hb := gb.find_child("*headboard*", true, false) as Node3D
				if hb:
					var name_lbl := Label3D.new()
					name_lbl.text = GRAVE_NAMES[named % GRAVE_NAMES.size()]
					named += 1
					name_lbl.font_size = 32
					name_lbl.pixel_size = 0.0032
					name_lbl.modulate = Color(0.08, 0.055, 0.04, 0.85)
					name_lbl.outline_size = 0
					name_lbl.shaded = true
					name_lbl.double_sided = false
					name_lbl.position = Vector3(0, 0.39, 0.016)
					hb.add_child(name_lbl)
			else:
				place.call("grave_headstone_a" if rng.randf() < 0.5 else "grave_headstone_b", g, yaw)
				solid.call(Vector3(0.6, 0.85, 0.18), g + Vector3(0, 0.42, -0.09), yaw)
	place.call("grave_cross_fallen", c + Vector3(-5.5, 0.0, 5.0), 0.7)
	# One open grave, waiting, with the spade left in the spoil.
	var pit := c + Vector3(5.2, 0.0, -6.5)
	place.call("grave_open", pit, 0.0)
	var hole := MeshInstance3D.new()
	var hm := PlaneMesh.new()
	hm.size = Vector2(0.8, 1.95)
	hole.mesh = hm
	var dark := StandardMaterial3D.new()
	dark.albedo_color = Color(0.012, 0.009, 0.008)
	dark.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	hole.material_override = dark
	hole.position = pit + Vector3(0, 0.006, 1.0)
	hill.add_child(hole)
	place.call("shovel", pit + Vector3(1.05, 0.28, 0.55), 0.5).rotation = Vector3(0.0, 0.5, -0.38)
	kit.free()
	var lamp := OmniLight3D.new()
	lamp.name = "Boot Hill lantern"
	lamp.light_color = Color(1.0, 0.6, 0.3)
	lamp.light_energy = 1.2
	lamp.omni_range = 7.0
	lamp.position = c + Vector3(-1.6, 2.0, 7.25)
	hill.add_child(lamp)
	_add_lantern(c + Vector3(-1.6, 1.8, 7.25))


# ------------------------------------------------------------------ in-engine cutscenes

var _director: CineDirector
var _cine_running := false

func _cine_start() -> CineDirector:
	_cine_running = true
	_director = CineDirector.new()
	_director.name = "CineDirector"
	add_child(_director)
	player.gun_root.visible = false
	for e in _live_husks():
		e.set_active(false)
	return _director


func _play_cine(id: String, d: CineDirector) -> void:
	# Behind black: render every shot once so nothing compiles or streams mid-scene.
	await Game.fade_to(1.0, 0.25)
	await d.prewarm()
	d.run()
	await Game.play_cutscene(id)


func _cine_finish() -> void:
	if is_instance_valid(_director):
		_director.stop()
		_director.queue_free()
	_director = null
	_cine_running = false
	if player.camera:
		player.camera.current = true
	player.gun_root.visible = true


func _face(n: Node3D, at: Vector3) -> void:
	var flat := Vector3(at.x, n.global_position.y, at.z)
	if n.global_position.distance_to(flat) > 0.01:
		n.look_at(flat, Vector3.UP)


func _dust_puff(at: Vector3) -> void:
	var p := GPUParticles3D.new()
	p.amount = 22
	p.lifetime = 1.6
	p.one_shot = true
	p.explosiveness = 0.95
	p.local_coords = false
	var q := QuadMesh.new()
	q.size = Vector2(0.35, 0.35)
	var m := StandardMaterial3D.new()
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
	m.vertex_color_use_as_albedo = true
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	var img := Image.create(64, 64, false, Image.FORMAT_RGBA8)
	for y in 64:
		for x in 64:
			var r := Vector2(x - 31.5, y - 31.5).length() / 32.0
			img.set_pixel(x, y, Color(1, 1, 1, clampf(1.0 - r, 0.0, 1.0) ** 2))
	m.albedo_texture = ImageTexture.create_from_image(img)
	q.material = m
	p.draw_pass_1 = q
	var pm := ParticleProcessMaterial.new()
	pm.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_SPHERE
	pm.emission_sphere_radius = 0.6
	pm.direction = Vector3(0, 1, 0)
	pm.spread = 60.0
	pm.initial_velocity_min = 0.3
	pm.initial_velocity_max = 1.1
	pm.gravity = Vector3(0, -0.4, 0)
	pm.damping_min = 0.8
	pm.damping_max = 1.6
	pm.scale_min = 0.6
	pm.scale_max = 1.6
	var g := Gradient.new()
	g.set_color(0, Color(0.72, 0.58, 0.44, 0.0))
	g.set_color(1, Color(0.70, 0.56, 0.42, 0.0))
	g.add_point(0.12, Color(0.74, 0.60, 0.46, 0.55))
	var gt := GradientTexture1D.new()
	gt.gradient = g
	pm.color_ramp = gt
	p.process_material = pm
	add_child(p)
	p.global_position = at + Vector3(0, 0.1, 0)
	p.emitting = true
	p.finished.connect(p.queue_free)


func _swing_bell(start: float, d: CineDirector, swings: int, amp: float, pitch: float) -> void:
	# The rope is pulled; the clapper's strikes do the tolling (see AshBell).
	d.beat(start, func() -> void:
		bell_pitch = pitch
		if ash_bell_node is AshBell:
			(ash_bell_node as AshBell).ring(amp * 1.6, swings * 1.7)
	)


## Prologue, 34 s: the road into Red Hollow at dusk, the dead standing in the street,
## the bell that rang on its own, and one of them lifting its head.
func _stage_prologue(d: CineDirector) -> void:
	_spawn_husks()
	var live := _live_husks()
	var b := bell_position
	d.shot(9.0, Vector3(16, 15, 64), Vector3(0, 4, -10), Vector3(7, 6, 40), Vector3(0, 2.5, -22), 38.0, 34.0)
	d.shot(8.0, Vector3(1.8, 0.55, 15), Vector3(0.3, 1.3, -20), Vector3(1.3, 0.75, 3), Vector3(0, 1.6, -29), 42.0, 40.0)
	d.shot(8.0, b + Vector3(2.8, 1.0, 3.6), b + Vector3(0, 2.0, 0), b + Vector3(1.4, 1.5, 2.1), b + Vector3(0, 2.1, 0), 36.0, 32.0)
	_swing_bell(17.2, d, 3, 0.22, 1.0)
	var h: Node3D = null
	for e in live:
		if String(e.get("husk_model")).begins_with("western"):
			h = e
	if h == null and not live.is_empty():
		h = live[0]
	if h:
		var cam_at := h.global_position + Vector3(0.9, 0.0, 1.6)
		d.beat(24.9, func() -> void: if is_instance_valid(h): _face(h, cam_at))
		d.shot(9.0, [h, Vector3(1.1, 1.35, 2.2)], [h, Vector3(0, 1.62, 0)], [h, Vector3(0.75, 1.5, 1.35)], [h, Vector3(0, 1.66, 0)], 30.0, 27.0)
	else:
		d.shot(9.0, Vector3(0, 2, 10), Vector3(0, 1.5, -20), Vector3(0, 1.8, 14), Vector3(0, 1.5, -20), 40.0)


## Bell rung, 23 s: the bell tolls hard, every husk in the street folds to ash,
## then three knocks come up through the ground.
func _stage_bell_rung(d: CineDirector) -> void:
	var b := bell_position
	var live := _live_husks()
	var i := 0
	while live.size() < 4 and i < 6:
		var pts: Array = HUSK_POINTS.get(chapter, [])
		live.append(_make_husk(pts[i % pts.size()] + Vector3(0.6 * i, 0, 0), 20 + i))
		i += 1
	for e in live:
		e.set_active(false)
		_face(e, b)
	d.shot(7.0, b + Vector3(1.6, 0.45, 1.8), b + Vector3(0, 2.2, 0), b + Vector3(-1.2, 0.5, 2.0), b + Vector3(0, 2.0, 0), 50.0, 46.0)
	_swing_bell(0.0, d, 3, 0.34, 0.97)
	d.shot(8.0, Vector3(0.4, 4.5, -20), Vector3(0, 1.0, 8), Vector3(0.2, 3.6, -14), Vector3(0, 1.0, 10), 48.0, 46.0)
	var k := 0
	for e in live:
		d.beat(7.6 + k * 0.45, func() -> void:
			if is_instance_valid(e) and not e.dead:
				e.call("_die"))
		k += 1
	# The street in front of the chapel steps, at boot height: dust jumps on each knock.
	var g := b + Vector3(0.8, 0.0, 7.0)
	d.shot(8.0, g + Vector3(1.4, 0.32, 2.4), g + Vector3(0, 0.05, 0), g + Vector3(0.8, 0.22, 1.5), g + Vector3(0, 0.0, 0), 38.0, 32.0)
	for t in [15.3, 15.95, 16.6]:
		d.sound(t, DEEP_KNOCK_SFX, 1.0, 2.0)
		d.shake(t, 0.32)
		d.beat(t, func() -> void: _dust_puff(g))


## Chapter II, 16.5 s: down the drift past the lanterns, then low along the rails.
func _stage_descent(d: CineDirector) -> void:
	_spawn_husks()
	d.shot(9.5, Vector3(0, 3.0, 23), Vector3(0, 1.6, 0), Vector3(0.7, 1.7, 11), Vector3(0, 1.4, -25), 44.0, 40.0)
	d.shot(7.0, Vector3(0.35, 0.4, 7), Vector3(0, 1.0, -46), Vector3(0.3, 0.5, -1), Vector3(0, 1.1, -46), 36.0, 36.0)


## Ending, 29 s: Mara out of the cage, the mark of the bell, and the pull back down the drift
## as something far below rings once.
func _stage_ending(d: CineDirector) -> void:
	for e in _live_husks():
		e.queue_free()
	var m := mara_actor.global_position if is_instance_valid(mara_actor) else mine_cage_position + Vector3(1, 0, 2.5)
	var eli := m + Vector3(-0.7, 0.0, 2.6)
	if is_instance_valid(mara_actor):
		# She hears him first (head turns on the gaze), then her body comes round to face him.
		_mara_gaze_at = eli + Vector3(0, 1.62, 0)
		var start_yaw := mara_actor.rotation.y
		_face(mara_actor, eli)
		mara_actor.rotate_y(PI)   # the scan faces +Z
		var end_yaw := mara_actor.rotation.y
		mara_actor.rotation.y = start_yaw
		var delta_yaw := wrapf(end_yaw - start_yaw, -PI, PI)
		d.beat(1.6, func() -> void:
			if is_instance_valid(mara_actor):
				create_tween().tween_property(mara_actor, "rotation:y", start_yaw + delta_yaw, 1.6).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT))
	d.shot(8.0, eli + Vector3(0.45, 1.62, 0.3), m + Vector3(0, 1.5, 0), eli + Vector3(0.35, 1.6, -0.4), m + Vector3(0, 1.52, 0), 40.0, 36.0)
	d.shot(10.0, m + Vector3(0.55, 1.55, 1.15), m + Vector3(0, 1.53, 0), m + Vector3(0.25, 1.55, 0.95), m + Vector3(0, 1.55, 0), 30.0, 28.0)
	d.shot(11.0, m + Vector3(0.2, 1.7, 3.0), m + Vector3(0, 1.4, 0), m + Vector3(0, 2.4, 22), m + Vector3(0, 1.3, 0), 34.0, 30.0)
	d.sound(19.6, BELL_TOLL_SFX, 0.55, -2.0)
	d.shake(19.6, 0.3)


func _setup_mine() -> void:
	if marshal:
		remove_child(marshal)
		marshal.free()
	current_boss_title = "THE BELL-WRAITH FOREMAN"
	ammo_cache_positions = [Vector3(-4.0, 0.0, 8.0), Vector3(4.0, 0.0, -7.0)]
	ammo_cache_taken.clear()
	for _i in ammo_cache_positions.size():
		ammo_cache_taken.append(false)
	_build_mine_level()
	_place_mine_corpses()
	var foreman = ENEMY_SCRIPT.new()
	foreman.name = "BellWraithForeman"
	foreman.set("archetype", "foreman")
	add_child(foreman)
	marshal = foreman
	marshal.global_position = Vector3(0.0, 0.0, -15.0)
	marshal.setup(player)
	marshal.died.connect(_on_marshal_died)
	marshal.set_active(false)
	player.global_position = Vector3(0.0, 0.0, 18.0)
	player.reset_view()
	_set_ambience_track(MINE_AMBIENCE_PATH)

func _rescue_mara() -> void:
	_end_play()
	game_won = true
	Game.save_progress(3)
	if is_instance_valid(mara_actor):
		mara_actor.position = Vector3(1.0, 0.0, mine_cage_position.z + 2.5)
	_set_music_track(ENDING_MUSIC_PATH, MINE_MUSIC_PATH)
	_set_ambience_track("")
	await Game.fade_to(1.0, 1.4)
	if Game.has_cutscene("ending"):
		var d := _cine_start()
		_stage_ending(d)
		await _play_cine("ending", d)
		await Game.fade_to(1.0, 1.2)
		_cine_finish()
	Game.busy = false
	Game.start_chapter(3, true)

func _on_marshal_died() -> void:
	combat_music_started = false
	_spawn_boss_ash_plume(marshal.global_position)
	if chapter == 1:
		_set_music_track(TOWN_MUSIC_PATH, TITLE_MUSIC_PATH)
		_set_objective("Reach the chapel and ring the Ash Bell")
		hud.show_message("The Marshal falls. The chapel door stands open.", 4.0)
		get_tree().create_timer(4.5).timeout.connect(func(): eli_says("eli_chapel", true))
		siege_state = 0
	elif chapter == 4:
		ch4.deacon_down()
	elif chapter == 5:
		ch5.cantor_down()
	elif chapter == 6:
		ch6.precentor_down()
	elif chapter == 3:
		_set_music_track(TOWN_MUSIC_PATH, TITLE_MUSIC_PATH)
		_set_objective(ch3.objective_text())
		hud.show_message("The Undertaker lies still at last. Under the chapel, something shifts.", 4.0)
		for e in _live_husks():
			e.call("_die")
	else:
		_set_music_track(MINE_MUSIC_PATH, TITLE_MUSIC_PATH)
		_set_objective("Reach the lift cage and free Mara")
		hud.show_message("The Foreman's lamp goes dark. The cage lever is clear.", 4.0)

func _on_health_changed(current: int, maximum: int) -> void:
	if hud:
		hud.set_health(current, maximum)
	if current > 0 and current <= 30 and not _lowhp_said:
		_lowhp_said = true
		eli_says("eli_lowhp", true)
	elif current > 60:
		_lowhp_said = false

func _on_ammo_changed(clip: int, reserve: int) -> void:
	if hud:
		if clip < _last_clip:
			hud.fired()
		hud.set_ammo(clip, reserve)
	_last_clip = clip

func _on_player_died() -> void:
	if not game_started:
		return
	game_started = false
	player.set_active(false)
	marshal.set_active(false)
	hud.visible = false
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	if music_player:
		create_tween().tween_property(music_player, "volume_db", -60.0, 1.5)
	var death := PAUSE_SCRIPT.new()
	death.mode = "death"
	death.chapter = chapter
	death.death_title = {1: "Dust takes the living", 2: "The mine claims you", 3: "The lamps go out", 4: "The Choir sings you down", 5: "Out of time", 6: "The hymn takes Red Hollow"}.get(chapter, "")
	death.death_text = {1: "The Cinder Marshal's shadow crosses your last view of Red Hollow. The Ash Bell keeps ringing.",
		2: "The Bell-Wraith's lamp goes dark. Somewhere beyond the cage, Mara calls your name.",
		3: "Up on Boot Hill a spade keeps working. In the telegraph office, fourteen people wait for a light that doesn't come.",
		4: "Ash settles on your coat like it settled on everyone else in Cinder Rest. At the foot of the stair, Mara's lantern waits.",
		5: "The hymn goes on without you. Somewhere in the dark, a fork of bell metal keeps the time.",
		6: "The arc lamps hiss in the empty street. On the chapel steps, the Choir sings over their old brother."}.get(chapter, "")
	canvas.add_child(death)

func _add_sign(text_value: String, pos: Vector3, font_size: int, color: Color) -> Label3D:
	var label := Label3D.new()
	label.text = text_value
	label.font_size = font_size
	label.pixel_size = 0.009
	label.modulate = color
	label.outline_size = 8
	label.outline_modulate = Color(0.08, 0.055, 0.04, 0.92)
	label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	label.no_depth_test = true
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	label.position = pos
	level_root.add_child(label)
	return label

func _add_wall_sign(text_value: String, pos: Vector3, font_size: int, color: Color) -> Label3D:
	var label := Label3D.new()
	label.text = text_value
	label.font_size = font_size
	label.pixel_size = 0.009
	label.modulate = color
	label.outline_size = 8
	label.outline_modulate = Color(0.08, 0.055, 0.04, 0.92)
	label.billboard = BaseMaterial3D.BILLBOARD_DISABLED
	label.no_depth_test = false
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	label.position = pos
	level_root.add_child(label)
	return label

func _add_box(box_name: String, size: Vector3, pos: Vector3, color: Color, solid: bool = true, euler: Vector3 = Vector3.ZERO, parent: Node = null) -> Node3D:
	var holder: Node3D
	if solid:
		var body := StaticBody3D.new()
		body.name = box_name
		holder = body
	else:
		var mesh_holder := MeshInstance3D.new()
		mesh_holder.name = box_name
		holder = mesh_holder
	var box_mesh := BoxMesh.new()
	box_mesh.size = size
	var surface_material := _material_for_box(box_name, color)
	if holder is MeshInstance3D:
		holder.mesh = box_mesh
		holder.material_override = surface_material
	else:
		var mesh_instance := MeshInstance3D.new()
		mesh_instance.mesh = box_mesh
		mesh_instance.material_override = surface_material
		holder.add_child(mesh_instance)
		var shape := BoxShape3D.new()
		shape.size = size
		var collision := CollisionShape3D.new()
		collision.shape = shape
		holder.add_child(collision)
	holder.position = pos
	holder.rotation_degrees = euler
	if parent == null:
		level_root.add_child(holder)
	else:
		parent.add_child(holder)
	return holder

func _add_cylinder(cylinder_name: String, radius: float, height: float, pos: Vector3, color: Color, parent: Node = null, segments: int = 8, top_radius: float = -1.0) -> MeshInstance3D:
	var mesh_instance := MeshInstance3D.new()
	mesh_instance.name = cylinder_name
	var cylinder := CylinderMesh.new()
	cylinder.top_radius = radius if top_radius < 0.0 else top_radius
	cylinder.bottom_radius = radius
	cylinder.height = height
	cylinder.radial_segments = segments
	mesh_instance.mesh = cylinder
	var cylinder_material := _get_material(color)
	if cylinder_name == "Stalactite" or cylinder_name == "Stalagmite":
		cylinder_material = _textured_material("mine_rock", MINE_ROCK_TEXTURE, Color(0.78, 0.68, 0.57), Vector3(0.72, 0.72, 0.72), 0.94, 0.0, true)
	elif cylinder_name == "Water tank":
		cylinder_material = _textured_material("roof_metal", ROOF_METAL_TEXTURE, Color(0.76, 0.79, 0.75), Vector3(4.0, 4.0, 1.0), 0.74, 0.24, false)
	elif cylinder_name == "Barrel":
		cylinder_material = _textured_material("storefront_wood", STOREFRONT_WOOD_TEXTURE, Color(0.64, 0.53, 0.40), Vector3(1.0, 1.0, 1.0), 0.92, 0.0, true)
	elif cylinder_name == "Barrel band" or cylinder_name == "Lift drum":
		cylinder_material = _textured_material("rusted_iron", RUSTED_IRON_TEXTURE, Color(0.78, 0.80, 0.81), Vector3(0.68, 0.68, 0.68), 0.64, 0.72, true)
	elif cylinder_name.to_lower().contains("brass door knob"):
		cylinder_material = StandardMaterial3D.new()
		cylinder_material.albedo_color = color
		cylinder_material.roughness = 0.28
		cylinder_material.metallic = 0.78
	mesh_instance.material_override = cylinder_material
	mesh_instance.position = pos
	if parent == null:
		level_root.add_child(mesh_instance)
	else:
		parent.add_child(mesh_instance)
	return mesh_instance

func _get_material(color: Color) -> StandardMaterial3D:
	var key := color.to_html()
	if material_cache.has(key):
		return material_cache[key]
	var material := StandardMaterial3D.new()
	material.albedo_color = color
	material.roughness = 0.88
	if color == PALETTE.glow:
		material.emission_enabled = true
		material.emission = color
		material.emission_energy_multiplier = 1.8
	material_cache[key] = material
	return material

func _material_for_box(box_name: String, color: Color) -> Material:
	var lowered := box_name.to_lower()
	if box_name == "DesertFloor":
		return _textured_material("dry_ground_pbr", DRY_GROUND_PBR, Color(0.88, 0.80, 0.65), Vector3(0.34, 0.34, 0.34), 0.98, 0.0, true, DRY_GROUND_NORMAL, DRY_GROUND_ROUGHNESS, DRY_GROUND_AO)
	if box_name == "MainStreet":
		var street_material := ShaderMaterial.new()
		street_material.shader = RED_HOLLOW_STREET_SHADER
		street_material.set_shader_parameter("albedo_map", RED_SAND_PBR)
		street_material.set_shader_parameter("normal_map", RED_SAND_NORMAL)
		street_material.set_shader_parameter("roughness_map", RED_SAND_ROUGHNESS)
		street_material.set_shader_parameter("ao_map", RED_SAND_AO)
		street_material.set_shader_parameter("albedo_tint", Color(0.82, 0.77, 0.68, 1.0))
		street_material.set_shader_parameter("tile_scale", 0.90)
		street_material.set_shader_parameter("rut_half_width", 0.145)
		street_material.set_shader_parameter("rut_darkening", 0.25)
		return street_material
	if lowered.contains("plinth"):
		return Realism.pbr("red_sandstone_wall", 1.2, Color(0.92, 0.84, 0.76), 0.0, 1.0, 1.4)
	if lowered.contains("bell oak") or lowered.contains("bell crossbeam") or lowered.contains("crate") or lowered.contains("post"):
		return Realism.pbr("old_wood_floor", 0.9, Color(0.62, 0.52, 0.44))
	if box_name == "Mine floor":
		return Realism.pbr("dry_ground_rocks", 3.0, Color(0.62, 0.50, 0.42))
	if lowered.contains("rock wall") or box_name == "Mine roof" or box_name == "Deep wall":
		return Realism.pbr("rock_face_03", 3.5, Color(0.62, 0.50, 0.44), 0.0, 1.0, 1.6)
	if lowered.contains("timber") or lowered.contains("sleeper") or lowered.contains("arch brace"):
		return Realism.pbr("old_wood_floor", 1.6, Color(0.70, 0.60, 0.52))
	if lowered.contains("lift cage") or lowered.contains("cage front bars") or lowered.contains("iron rail"):
		return _textured_material("rusted_iron", RUSTED_IRON_TEXTURE, Color(0.78, 0.80, 0.81), Vector3(0.68, 0.68, 0.68), 0.64, 0.72, true)
	if lowered.contains("window glass"):
		var glass_material := StandardMaterial3D.new()
		glass_material.albedo_color = Color(0.055, 0.09, 0.105)
		glass_material.roughness = 0.18
		glass_material.metallic = 0.42
		glass_material.clearcoat_enabled = true
		glass_material.clearcoat = 0.48
		return glass_material
	if lowered.contains("copper seam"):
		var ore_material := StandardMaterial3D.new()
		ore_material.albedo_color = Color(0.48, 0.12, 0.045)
		ore_material.roughness = 0.43
		ore_material.metallic = 0.36
		ore_material.emission_enabled = true
		ore_material.emission = Color(0.65, 0.065, 0.018)
		ore_material.emission_energy_multiplier = 0.55
		return ore_material
	if lowered.contains("support iron bolt"):
		return _textured_material("rusted_iron", RUSTED_IRON_TEXTURE, Color(0.68, 0.58, 0.44), Vector3(1.0, 1.0, 1.0), 0.62, 0.66, true)
	if lowered.contains("awning valance canvas"):
		return _textured_material("awning_canvas", AWNING_CANVAS_TEXTURE, Color.WHITE, Vector3.ONE, 0.96, 0.0, false)
	if lowered.contains("chapel") and (lowered.contains("wall") or lowered.contains("front") or lowered.contains("lintel") or lowered.contains("steeple")):
		return _textured_material("chapel_stone", MINE_ROCK_TEXTURE, Color(0.79, 0.72, 0.59), Vector3(0.34, 0.34, 0.34), 0.92, 0.0, true)
	if lowered.contains("roof") or (lowered.contains("awning") and not lowered.contains("stripe")):
		return _textured_material("roof_metal", ROOF_METAL_TEXTURE, Color(0.80, 0.82, 0.79), Vector3(6.0, 6.0, 1.0), 0.73, 0.22, false)
	if lowered.ends_with(" body"):
		return _textured_material("frontier_wood_pbr", FRONTIER_WOOD_PBR, Color(0.95, 0.88, 0.74), Vector3(0.52, 0.52, 0.52), 0.90, 0.0, true, FRONTIER_WOOD_NORMAL, FRONTIER_WOOD_ROUGHNESS, FRONTIER_WOOD_AO)
	if lowered.contains("timber") or lowered.contains("telegraph pole") or lowered.contains("crossbar") or lowered.contains("shutter") or lowered.contains("signboard") or lowered.contains("sign trim") or lowered.contains("sleeper") or lowered.contains("crate") or lowered.contains("porch post") or lowered.contains("step") or lowered.contains("cage winch beam") or lowered.contains("lever") or lowered.contains("door") or lowered.contains("facade") or lowered.contains("window frame") or lowered.contains("window sill") or lowered.contains("front fascia") or lowered.contains("lower facade") or lowered.contains("shop lantern"):
		return _textured_material("frontier_wood_pbr", FRONTIER_WOOD_PBR, Color(0.78, 0.69, 0.55), Vector3(0.52, 0.52, 0.52), 0.92, 0.0, true, FRONTIER_WOOD_NORMAL, FRONTIER_WOOD_ROUGHNESS, FRONTIER_WOOD_AO)
	if color == PALETTE.wood or color == PALETTE.wood_light or color == PALETTE.wood_dark:
		return _textured_material("storefront_wood", STOREFRONT_WOOD_TEXTURE, Color(0.68, 0.55, 0.42), Vector3(0.8, 0.8, 0.8), 0.92, 0.0, true)
	return _get_material(color)

func _textured_material(cache_name: String, texture: Texture2D, tint: Color, uv_scale: Vector3, roughness: float, metallic: float, use_triplanar: bool, normal_map: Texture2D = null, roughness_map: Texture2D = null, ao_map: Texture2D = null) -> StandardMaterial3D:
	var key := "texture:%s:%s:%s:%s" % [cache_name, tint.to_html(), uv_scale, str(use_triplanar)]
	if material_cache.has(key):
		return material_cache[key]
	var material := StandardMaterial3D.new()
	material.albedo_texture = texture
	material.albedo_color = tint
	material.roughness = roughness
	material.metallic = metallic
	material.uv1_scale = uv_scale
	material.uv1_triplanar = use_triplanar
	material.uv1_world_triplanar = use_triplanar
	material.uv1_triplanar_sharpness = 3.0
	if normal_map != null:
		material.normal_enabled = true
		material.normal_texture = normal_map
		material.normal_scale = 0.32
	if roughness_map != null:
		material.roughness_texture = roughness_map
	if ao_map != null:
		material.ao_enabled = true
		material.ao_texture = ao_map
		material.ao_light_affect = 0.38
	material_cache[key] = material
	return material


# ------------------------------------------------------------------ Chapter VI: Sandoval's Confession

var ch6: Chapter6


func _setup_chapter6() -> void:
	if marshal:
		remove_child(marshal)
		marshal.free()
	current_boss_title = "THE PRECENTOR OF THE HOLLOW CHOIR"
	ammo_cache_taken.clear()
	for _i in ammo_cache_positions.size():
		ammo_cache_taken.append(false)
	ch6 = Chapter6.new()
	add_child(ch6)
	ch6.setup(self)
	var p = ENEMY_SCRIPT.new()
	p.name = "Precentor"
	p.set("archetype", "precentor")
	add_child(p)
	marshal = p
	marshal.global_position = _ground_at(Chapter6.PRECENTOR_POS)
	marshal.setup(player)
	marshal.died.connect(_on_marshal_died)
	marshal.summon_requested.connect(ch6.summon_choir)
	marshal.set_active(false)
	marshal.visible = false
	_face(marshal, Chapter6.SANDOVAL_POS)
	boss_revealed = true
	player.global_position = _ground_at(Chapter6.START)
	player.reset_view()


func _chapter6_prompt() -> void:
	var key := ""
	var prompt := ""
	var cache_near := -1
	for i in range(ammo_cache_positions.size()):
		if not ammo_cache_taken[i] and player.global_position.distance_to(ammo_cache_positions[i]) < 2.4:
			cache_near = i
	var sw := ch6.switch_in_reach(player.global_position)
	var near_priest := ch6.near_sandoval(player.global_position)
	if near_priest and ch6.stage == 0:
		key = "E"
		prompt = "Hear Father Sandoval out"
		if Input.is_action_just_pressed("interact"):
			_hear_confession()
	elif near_priest and ch6.stage == 2:
		key = "E"
		prompt = "Stand with Sandoval"
		if Input.is_action_just_pressed("interact"):
			ch6.begin_siege()
	elif near_priest and ch6.stage == 5:
		key = "E"
		prompt = "Speak to Sandoval"
		if Input.is_action_just_pressed("interact"):
			_finish_chapter6()
	elif sw >= 0:
		key = "E"
		prompt = "Throw Wren's switch"
		if Input.is_action_just_pressed("interact"):
			ch6.throw_switch(sw)
	elif cache_near >= 0:
		key = "E"
		prompt = "Take ammunition"
		if Input.is_action_just_pressed("interact"):
			_take_ammo(cache_near)
	elif not marshal.dead and bool(marshal.get("active")) and player.global_position.distance_to(marshal.global_position) < 4.2 and Settings.get_value("show_hints"):
		key = "Q"
		prompt = "Pistol-whip his swing aside"
	_discovery_prompt(key, prompt)


func _hear_confession() -> void:
	if _cine_running or ch6.stage != 0:
		return
	player.set_active(false)
	hud.visible = false
	for e in _live_husks():
		e.set_active(false)
	if Game.has_cutscene("sandoval_confession"):
		var d := _cine_start()
		_hide_lantern_for(d, 42.5)
		ch6.stage_confession(d)
		await _play_cine("sandoval_confession", d)
		await Game.fade_to(1.0, 0.3)
		_cine_finish()
		Game.fade_to(0.0, 0.6)
	if not game_started:
		return
	ch6.stage = 1
	hud.visible = true
	player.set_active(true)
	_set_objective(ch6.objective_text())
	hud.show_message("Wren has three arc lamps on Main Street. Throw their switches: the dead won't stand in the light.", 5.0)


## The Precentor walks up Main Street out of the hymn, his torch-bearers fanning out behind him.
func _reveal_precentor() -> void:
	if _cine_running:
		return
	player.set_active(false)
	hud.visible = false
	marshal.visible = true
	marshal.global_position = _ground_at(Chapter6.PRECENTOR_POS)
	_face(marshal, Chapter6.SANDOVAL_POS)
	if Game.has_cutscene("precentor_reveal"):
		var d := _cine_start()
		_stage_precentor_reveal(d)
		await _play_cine("precentor_reveal", d)
		await Game.fade_to(1.0, 0.3)
		_cine_finish()
		Game.fade_to(0.0, 0.5)
	if not game_started:
		return
	hud.visible = true
	player.set_active(true)
	marshal.set("scripted", false)
	marshal.set_active(true)
	combat_music_started = true
	_set_music_track(MARSHAL_MUSIC_PATH, TOWN_MUSIC_PATH)
	_set_objective(ch6.objective_text())
	hud.show_message("He sends his torch-bearers for the Father. Keep them off the steps.", 4.5)


func _stage_precentor_reveal(d: CineDirector) -> void:
	_hide_lantern_for(d, 22.5)
	var c: Node3D = marshal
	c.set("scripted", true)
	c.call("play_anim", "walk")
	var tw := c.create_tween()
	tw.tween_property(c, "global_position", _ground_at(Chapter6.PRECENTOR_POS + Vector3(0, 0, -6.0)), 7.0)
	tw.tween_callback(func() -> void:
		if is_instance_valid(c):
			c.call("play_anim", "idle"))
	# 0-7 the Precentor walks out of the hymn (his line), 7-11.5 Sandoval answers,
	# 11.5-17.5 the Precentor close (his threat), 17.5-22.5 wide as the Choir answers.
	d.shot(7.0, Vector3(-2.2, 2.3, 3.0), Chapter6.PRECENTOR_POS + Vector3(0, 1.6, -3.0), Vector3(-1.5, 2.0, 6.0), Chapter6.PRECENTOR_POS + Vector3(0, 1.6, -5.0), 40.0, 34.0)
	d.shot(4.5, [ch6.sandoval, Vector3(-1.2, 1.6, 2.8)], [ch6.sandoval, Vector3(0, 1.5, 0)], [ch6.sandoval, Vector3(-0.9, 1.62, 2.3)], [ch6.sandoval, Vector3(0, 1.55, 0)], 34.0, 30.0)
	d.shot(6.0, [c, Vector3(1.4, 1.75, -4.2)], [c, Vector3(0, 1.7, 0)], [c, Vector3(1.0, 1.75, -3.4)], [c, Vector3(0, 1.72, 0)], 34.0, 29.0)
	d.shot(5.0, Vector3(-3.5, 3.0, -3.0), Chapter6.PRECENTOR_POS + Vector3(0, 1.4, -6.0), Vector3(-2.5, 3.6, -6.0), Chapter6.PRECENTOR_POS + Vector3(0, 1.2, -6.0), 46.0, 50.0)
	d.beat(13.0, func() -> void:
		if is_instance_valid(c):
			c.call("play_anim", "taunt", 1.0, true))
	d.beat(17.5, func() -> void:
		if is_instance_valid(c):
			c.call("play_anim", "summon", 0.9, true)
		ch6.summon_choir(4)
		for e in _live_husks():
			e.set_active(false))
	d.sound(17.6, BELL_TOLL_SFX, 2.8, -6.0)
	d.shake(17.7, 0.4)


func _finish_chapter6() -> void:
	_end_play()
	game_won = true
	ch6.stage = 6
	Game.save_progress(7 if Game.CHAPTERS.size() >= 7 else 6, Game.CHAPTERS.size() < 7)
	_set_music_track(ENDING_MUSIC_PATH, TOWN_MUSIC_PATH)
	await Game.fade_to(1.0, 1.0)
	if Game.has_cutscene("confession_end"):
		var d := _cine_start()
		_hide_lantern_for(d, 34.5)
		ch6.stage_ending(d)
		await _play_cine("confession_end", d)
		await Game.fade_to(1.0, 1.2)
		_cine_finish()
	Game.busy = false
	if Game.CHAPTERS.size() >= 7:
		Game.start_chapter(7, true)
	else:
		Game.goto_main_menu()
