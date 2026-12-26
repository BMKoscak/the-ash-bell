extends Node3D

const PLAYER_SCRIPT = preload("res://scripts/player.gd")
const ENEMY_SCRIPT = preload("res://scripts/enemy.gd")
## Mara in her 1891 dress, built by tools/blender/build_characters.py on the scan in sk/mara.
const MARA := "res://assets/models/actors/mara.glb"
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
const RED_HOLLOW_STREET_SHADER = preload("res://shaders/red_hollow_road.gdshader")
const LANTERN_SCENE = preload("res://assets/models/tripo/ritual_lantern_tripo.glb")
const BARREL_SCENE = preload("res://assets/models/polyhaven/wine_barrel_01/wine_barrel_01_2k.gltf")
const STAGECOACH_SCENE = preload("res://assets/models/mint_cc0/western_stagecoach.glb")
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
const CINDER_REST_MUSIC_PATH := "res://audio/cinder_rest_1702.mp3"
const CHOIR_MUSIC_PATH := "res://audio/the_hollow_choir.mp3"
const CONFESSION_MUSIC_PATH := "res://audio/sandovals_confession.mp3"
const NUMBER_NINE_MUSIC_PATH := "res://audio/number_nine.ogg"
const CONDUCTOR_MUSIC_PATH := "res://audio/never_lost_a_passenger.ogg"
const FOUNDRY_MUSIC_PATH := "res://audio/foundry_theme.ogg"
const SMELTER_MUSIC_PATH := "res://audio/smelter_boss.ogg"
const SALTWELL_MUSIC_PATH := "res://audio/saltwell_waltz.ogg"
const MAYOR_MUSIC_PATH := "res://audio/mayor_boss.ogg"
const GREAT_BELL_MUSIC_PATH := "res://audio/great_bell_theme.ogg"
const BELLWRIGHT_MUSIC_PATH := "res://audio/bellwright_boss.ogg"
const LATE_MUSIC := {8: FOUNDRY_MUSIC_PATH, 9: SALTWELL_MUSIC_PATH, 10: GREAT_BELL_MUSIC_PATH}
const TOWN_AMBIENCE_PATH := "res://audio/sfx/red_hollow_wind_loop.wav"
const MINE_AMBIENCE_PATH := "res://audio/sfx/red_vein_mine_loop.wav"
const GRAVE_RISE_SFX = preload("res://audio/sfx/grave_rise.wav")
const AMMO_PICKUP_SFX = preload("res://audio/sfx/ammo_pickup.wav")
const CROW_SFX = preload("res://audio/sfx/crow_caws.wav")
const DISTANT_MOANS_SFX = preload("res://audio/sfx/husk_groan_2.wav")
const LANTERN_FIRE_SFX = preload("res://audio/sfx/lantern_fire.wav")
const BOSS_GRIND_SFX = preload("res://audio/sfx/boss_impact.wav")
var _ambient_timer := 8.0
var speech := Speech.new()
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
var tales: Tales
var bounties: Bounties
var street: StreetLife
var spirits: Spirits
var winter: Winter
var horse: Horse
var pause_menu: Control
var boss_revealed := false
var music_player: AudioStreamPlayer
var music_player_b: AudioStreamPlayer
var _music_slot := 0
var _music_cache := {}
var _ambience_cache := {}
var music_tween: Tween
var ambience_player: AudioStreamPlayer
var ambience_tween: Tween
var _voice_duck_db := 0.0
var _pause_duck_db := 0.0
var _base_music_vol := -10.0
var _base_amb_vol := -16.5
var _pack_tick := 0.0
var _lantern_entries: Array = []
var ch1_ride_to_mine := false
var chapel: Chapel
var _dust_puff_mat: StandardMaterial3D
var _dust_puff_pm: ParticleProcessMaterial
var _dust_puff_quad: QuadMesh
var lantern_lights: Array[OmniLight3D] = []
var lantern_flicker_time := 0.0
var active_music_path := ""
var active_ambience_path := ""
var _ambience_wanted := ""        # what it is fading to, before it gets there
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
	touch.main = self
	touch.name = "Touch"
	add_child(touch)
	set_meta("manages_fade", true)
	process_mode = Node.PROCESS_MODE_ALWAYS
	# Only the menus and the music run on while the game is paused: what is put in the world stops.
	child_entered_tree.connect(_holds_still)
	for c in get_children():
		_holds_still(c)
	speech.setup(self)
	add_child(speech)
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
	elif chapter == 7:
		Frontier.enabled = false
		_setup_chapter7()
	elif chapter >= 8:
		Frontier.enabled = false
		if chapter == 9:
			_build_town()
		_setup_late()
	elif Game.epilogue:
		_build_town()
		Epilogue.dawn(self)
	else:
		_build_town()
		NightTown.apply(self, world_environment.environment, sun_light, level_root)
		if chapter == 3:
			_setup_chapter3()
	# Enable subtle underground reverb in mine/cavern chapters only.
	var sfx_bus := AudioServer.get_bus_index("SFX")
	if sfx_bus >= 0 and AudioServer.get_bus_effect_count(sfx_bus) > 0:
		AudioServer.set_bus_effect_enabled(sfx_bus, 0, chapter in [2, 4, 5, 8, 10])
	if not Game.epilogue:
		lootables.setup(self)
		habits.setup(self)
	climbs = Climbs.new()
	add_child(climbs)
	climbs.setup(self)
	var added := AutoCollide.apply(level_root, OS.has_environment("ASHBELL_LOG_COLLIDE"))
	print("AutoCollide: %d prop boxes" % added)
	Nav.bake(level_root)
	if not Game.epilogue:
		doors.setup(self)            # after the walking map, which goes straight through them
		for r in rooms:
			if r.id == "sheriff" and chapter in [1, 3, 6]:
				Dog.make(self, r.to_global(Vector3(1.9, 0.40, 5.5)))     # the jail's porch
	FrontierScatter.lamp_shadows(self)
	SurfaceDetail.apply(level_root)
	DrawBudget.apply(level_root)
	ShadowBudget.apply(self, level_root)
	if not Game.epilogue:
		_place_tonics()
	Vfx.prewarm()
	if discovery != null:
		preload("res://scripts/ui/journal_panel.gd").map_texture()
	post_fx = PostFx.new()
	post_fx.name = "PostFx"
	add_child(post_fx)
	post_fx.look("mine" if chapter in [2, 4, 5] else "night")
	post_fx.follow(player.camera)
	_begin_chapter()

func _holds_still(n: Node) -> void:
	if n.process_mode == Node.PROCESS_MODE_INHERIT:
		n.process_mode = Node.PROCESS_MODE_PAUSABLE


func _exit_tree() -> void:
	Nav.clear()


func _register_inputs() -> void:
	var bindings := {
		"move_left": KEY_A,
		"move_right": KEY_D,
		"move_forward": KEY_W,
		"move_back": KEY_S,
		"interact": KEY_E,
		"journal": KEY_J,
		"whistle": KEY_H,
		"sprint": KEY_SHIFT,
	}
	for action in bindings:
		if not InputMap.has_action(action):
			InputMap.add_action(action)
		var event := InputEventKey.new()
		event.physical_keycode = bindings[action]
		if not InputMap.action_has_event(action, event):
			InputMap.action_add_event(action, event)
	if not InputMap.has_action("quickstep"):
		InputMap.add_action("quickstep")
	for kc in [KEY_CTRL, KEY_ALT]:
		var ev := InputEventKey.new()
		ev.physical_keycode = kc
		if not InputMap.action_has_event("quickstep", ev):
			InputMap.action_add_event("quickstep", ev)

func _create_player_and_marshal() -> void:
	player = PLAYER_SCRIPT.new()
	player.name = "Player"
	add_child(player)
	player.global_position = Vector3(0.0, 0.0, 17.0)
	player.pause_requested.connect(_toggle_pause)
	player.health_changed.connect(_on_health_changed)
	player.stamina_changed.connect(func(cur: float, mx: float): hud.set_stamina(cur, mx))
	player.ammo_changed.connect(_on_ammo_changed)
	player.tonics_changed.connect(func(n: int, d: float): if hud: hud.set_tonics(n, d))
	player.enemy_hit_confirmed.connect(_on_enemy_hit_confirmed)
	marshal = ENEMY_SCRIPT.new()
	marshal.name = "CinderMarshal"
	marshal.set("archetype", "marshal")
	add_child(marshal)
	marshal.global_position = Vector3(0.0, 0.0, -2.0)
	marshal.setup(player)
	marshal.set_active(false)
	marshal.died.connect(_on_marshal_died)
	marshal.bled.connect(_on_boss_bled)

func _create_music() -> void:
	music_player = AudioStreamPlayer.new()
	music_player.name = "RedHollowScoreA"
	music_player.process_mode = Node.PROCESS_MODE_ALWAYS
	music_player.volume_db = -60.0
	music_player.bus = "Music"
	add_child(music_player)
	music_player_b = AudioStreamPlayer.new()
	music_player_b.name = "RedHollowScoreB"
	music_player_b.process_mode = Node.PROCESS_MODE_ALWAYS
	music_player_b.volume_db = -60.0
	music_player_b.bus = "Music"
	add_child(music_player_b)
	ambience_player = AudioStreamPlayer.new()
	ambience_player.name = "RedHollowAmbience"
	ambience_player.process_mode = Node.PROCESS_MODE_ALWAYS
	ambience_player.volume_db = _base_amb_vol
	ambience_player.bus = "Ambience"
	add_child(ambience_player)
	_set_ambience_track(TOWN_AMBIENCE_PATH)

func _set_ambience_track(resource_path: String) -> void:
	if ambience_player == null:
		return
	if resource_path == _ambience_wanted and ambience_player.playing:
		return
	_ambience_wanted = resource_path
	if ambience_tween and ambience_tween.is_running():
		ambience_tween.kill()
	if resource_path.is_empty():
		if ambience_player.playing:
			ambience_tween = create_tween()
			ambience_tween.tween_property(ambience_player, "volume_db", -55.0, 0.85)
			ambience_tween.tween_callback(func(): ambience_player.stop())
		active_ambience_path = ""
		return
	if not _ambience_cache.has(resource_path):
		var orig := load(resource_path)
		var dup = orig.duplicate() if orig is AudioStreamWAV else orig
		if dup is AudioStreamWAV:
			dup.loop_mode = AudioStreamWAV.LOOP_FORWARD
			dup.loop_begin = 0
			dup.loop_end = int(dup.get_length() * dup.mix_rate)
		_ambience_cache[resource_path] = dup
	var next_track: AudioStream = _ambience_cache[resource_path]
	if next_track == null:
		return
	if ambience_player.playing:
		ambience_tween = create_tween()
		ambience_tween.tween_property(ambience_player, "volume_db", -55.0, 0.55)
		ambience_tween.tween_callback(func():
			ambience_player.stop()
			ambience_player.stream = next_track
			ambience_player.volume_db = -55.0
			active_ambience_path = resource_path
			ambience_player.play()
		)
		ambience_tween.tween_property(ambience_player, "volume_db", _base_amb_vol, 1.2)
	else:
		ambience_player.stream = next_track
		ambience_player.volume_db = _base_amb_vol
		active_ambience_path = resource_path
		ambience_player.play()

func _fade_out_music(seconds := 0.8) -> void:
	if music_tween and music_tween.is_running():
		music_tween.kill()
	active_music_path = ""
	var p1_on := music_player != null and music_player.playing
	var p2_on := music_player_b != null and music_player_b.playing
	if not p1_on and not p2_on:
		return
	music_tween = create_tween().set_parallel(true)
	if p1_on:
		music_tween.tween_property(music_player, "volume_db", -60.0, seconds)
	if p2_on:
		music_tween.tween_property(music_player_b, "volume_db", -60.0, seconds)

func _set_music_track(resource_path: String, fallback_path: String = "") -> void:
	if music_player == null or music_player_b == null:
		return
	var selected_path := resource_path if ResourceLoader.exists(resource_path) else fallback_path
	if selected_path.is_empty() or not ResourceLoader.exists(selected_path):
		return
	var cur := music_player if _music_slot == 0 else music_player_b
	if selected_path == active_music_path and cur.playing:
		return
	if not _music_cache.has(selected_path):
		var orig := load(selected_path) as AudioStream
		if orig == null:
			return
		var s := orig.duplicate() as AudioStream
		if s is AudioStreamWAV:
			(s as AudioStreamWAV).loop_mode = AudioStreamWAV.LOOP_FORWARD
			(s as AudioStreamWAV).loop_begin = 0
			(s as AudioStreamWAV).loop_end = int((s as AudioStreamWAV).get_length() * (s as AudioStreamWAV).mix_rate)
		elif s is AudioStreamOggVorbis:
			(s as AudioStreamOggVorbis).loop = true
		elif s is AudioStreamMP3:
			(s as AudioStreamMP3).loop = true
		_music_cache[selected_path] = s
	var next_track: AudioStream = _music_cache[selected_path]
	# Equal-power A/B crossfade over 1.8 s.
	var old_p := cur
	_music_slot = 1 - _music_slot
	var new_p := music_player if _music_slot == 0 else music_player_b
	new_p.stream = next_track
	new_p.volume_db = -50.0
	new_p.play()
	active_music_path = selected_path
	if music_tween and music_tween.is_running():
		music_tween.kill()
	music_tween = create_tween().set_parallel(true)
	music_tween.tween_property(new_p, "volume_db", _base_music_vol, 1.8).set_trans(Tween.TRANS_SINE)
	if old_p.playing:
		music_tween.tween_property(old_p, "volume_db", -55.0, 1.8).set_trans(Tween.TRANS_SINE)
		music_tween.chain().tween_callback(func(): if old_p != (music_player if _music_slot == 0 else music_player_b): old_p.stop())

func _build_world() -> void:
	world_environment = WorldEnvironment.new()
	world_environment.name = "WorldEnvironment"
	var environment := Environment.new()
	environment.background_mode = Environment.BG_SKY
	var sky := Sky.new()
	var sky_material := PanoramaSkyMaterial.new()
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
	var snowing := Winter.on() and chapter in [1, 3, 6] and not Game.epilogue
	Winter.settle(1.0 if snowing else 0.0)
	if chapter == 9:
		# Saltwell: the same street again, on the salt. Nothing out there to ride to.
		Realism.build_terrain(level_root, 230.0, 34.0)
	elif chapter == 4 or chapter == 5:
		# Cinder Rest: the same street a century older, under a cavern roof. No frontier above it.
		Realism.build_terrain(level_root, 90.0, 34.0)
	else:
		Frontier.setup()
		FrontierTerrain.build(level_root, Rect2(-1.0, -46.6, 2.0, 6.0) if chapter in [3, 6] and not Game.epilogue else Rect2())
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
		shooting_range = ShootingRange.new()
		level_root.add_child(shooting_range)
		shooting_range.setup(self)
		horse = Horse.new()
		horse.name = "Horse"
		level_root.add_child(horse)
		horse.global_position = Vector3(-5.2, Realism.height_at(-5.2, 23.0) + 0.15, 23.0)
		horse.rotation.y = 0.25
	if chapter != 4 and chapter != 5:
		_build_street_surface_detail()

	_build_frontier_town_assets()
	if not chapter in [4, 5, 9]:
		_build_telegraph_line()
	SetDressing.dress_town(level_root)
	_build_street_props()
	_build_ammo_caches()
	if snowing:
		winter = Winter.new()
		level_root.add_child(winter)
		winter.setup(self, discovery.get("_glint_tex"))
		player.set_snow(true)
	if chapter != 9:
		_add_ambient_dust("Sunlit Dust", Color(0.82, 0.68, 0.51), Vector3(29.0, 3.5, 48.0), 110)

func _build_frontier_town_assets() -> void:
	# Red Hollow's storefronts, built in Blender (tools/blender/build_town.py): fronts on the
	# street, boardwalk edges on x = +-8.1.
	_place_storefront("saloon", "SALOON", -1, 0.0, 10.0, 2.3, 14.0, 7.2)
	_place_storefront("general_store", "GENERAL STORE", -1, -18.5, 10.0, 2.3, 11.0, 3.9)
	_place_storefront("sheriff", "SHERIFF  ·  JAIL", 1, 0.0, 9.0, 2.3, 9.0, 3.9)
	_place_storefront("hotel", "GRAND HOTEL", 1, -18.5, 11.0, 2.3, 14.0, 7.2)
	_place_storefront("livery", "LIVERY", -1, -17.5, 13.0, 0.0, 11.0, 3.9, -28.5)
	_place_storefront("bank", "SALTWELL BANK" if chapter == 9 else "RED HOLLOW BANK", -1, -36.0, 10.0, 0.0, 9.0, 3.9, -27.0)
	_place_storefront("blacksmith", "SMITHY", 1, -22.5, 8.0, 0.0, 8.0, 3.9, 27.0)
	_place_storefront("barber", "BARBER", 1, -37.0, 8.0, 1.6, 6.0, 3.9, 27.0)
	if _town_kit:
		_town_kit.free()
		_town_kit = null
	_place_town_building(FRONTIER_WATER_TOWER_SCENE, "Stave-built Water Tower", Vector3(27.0, 0.0, -5.5), Vector3(4.6, 10.8, 4.6))
	if discovery:
		_place_storefront("gunsmith", "GUNSMITH", 1, 11.6, 8.6, 2.3, 8.4, 3.9)
	if chapter != 4 and chapter != 5:
		_place_depot(Vector3(-26.0, 0.0, 13.5))
	if discovery:
		townsfolk = Townsfolk.new()
		townsfolk.name = "Townsfolk"
		level_root.add_child(townsfolk)
		townsfolk.setup(self)
		tales = Tales.new()
		tales.setup(self)
		bounties = Bounties.new()
		bounties.setup(self)
		street = StreetLife.new()
		street.setup(self)
	_place_town_building(FRONTIER_OUTHOUSE_SCENE, "Town Outhouse", Vector3(22.0, 0.0, -31.0), Vector3(1.45, 2.2, 1.45))
	_build_ash_bell_display()
	_build_boot_hill()

const TOWN_KIT := preload("res://assets/models/town/red_hollow_town.glb")
const ROOMS_KIT := preload("res://assets/models/town/rooms.glb")
const SIGN_FONT := preload("res://assets/fonts/Rye-Regular.ttf")
const BOARDWALK_EDGE := 8.1
var _town_kit: Node3D

## One storefront from the town kit. `side` -1 = west of the street (front faces +X).
## With no explicit `x`, the boardwalk's outer edge lands on the street line.
## The buildings with a way in (see Interiors).
var rooms: Array = []
var townsfolk: Townsfolk

## The depot stands back from the street with its platform on the far side, facing open country.
func _place_depot(at: Vector3) -> void:
	var kit := ROOMS_KIT.instantiate()
	var model := kit.find_child("depot", true, false).duplicate() as Node3D
	kit.free()
	var body := StaticBody3D.new()
	body.name = "Train depot (Blender)"
	body.position = at
	body.rotation.y = PI
	level_root.add_child(body)
	model.transform = Transform3D.IDENTITY
	body.add_child(model)
	for mi in model.find_children("*", "MeshInstance3D", true, false):
		if not String(mi.name).contains("_room"):
			(mi as MeshInstance3D).material_overlay = Realism.grime_overlay()
	Interiors.depot_collision(body)
	rooms.append(Interiors.furnish(level_root, "depot", body.transform, model, true, 1.0 if chapter == 3 else 1.5))
	var town := "SALTWELL" if chapter == 9 else "RED HOLLOW"
	# Over the town door, over the platform door, and on both gable ends.
	for s in [[Vector3(-3.72, 3.02, 2.1), -PI * 0.5, town + "  ·  DEPOT", 0.0050], [Vector3(6.55, 2.72, 0.0), PI * 0.5, town, 0.0055],
			[Vector3(0, 3.55, 7.72), 0.0, town, 0.0066], [Vector3(0, 3.55, -7.72), PI, town, 0.0066]]:
		var board := PropKit.place(body, "station_sign", s[0], s[1], Interiors.NEW)
		var lbl := Label3D.new()
		lbl.text = s[2]
		lbl.font = SIGN_FONT
		lbl.font_size = 96
		lbl.pixel_size = 0.0036 if s[2].length() > 12 else 0.0046
		lbl.modulate = Color(0.10, 0.07, 0.05)
		lbl.outline_size = 0
		lbl.shaded = true
		lbl.double_sided = false
		lbl.position = Vector3(0, 0, 0.034)
		board.add_child(lbl)

func _place_storefront(id: String, sign_text: String, side: int, z: float, depth: float, porch: float, width: float, wall_h: float, x := INF) -> void:
	if _town_kit == null:
		_town_kit = TOWN_KIT.instantiate()
	var fresh: Node = ROOMS_KIT.instantiate() if id in ["hotel", "gunsmith"] else null
	var src := (fresh if fresh else _town_kit).find_child(id, true, false) as Node3D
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
	if fresh:
		fresh.free()
	model.transform = Transform3D.IDENTITY
	body.add_child(model)
	for mi in model.find_children("*", "MeshInstance3D", true, false):
		if not String(mi.name).contains("_room"):
			(mi as MeshInstance3D).material_overlay = Realism.grime_overlay()
	if Interiors.has_room(id):
		Interiors.shell_collision(body, id, width, depth, wall_h)
		rooms.append(Interiors.furnish(level_root, id, body.transform, model, chapter != 4 and chapter != 5, 1.0 if chapter == 3 else 1.7))
	else:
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
		if id == "barber":   # his porch roof crosses the foot of the board
			lbl.pixel_size = 0.0056
			lbl.position.y = 0.2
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
	var n_posts := (roundi(width / 3.2) | 1) + 1     # as in build_town.py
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

## The chapel at the end of the street. In Red Hollow the bell hangs in its tower; in the buried
## town and in Saltwell the tower is bare and a frame stands on the street in front of it.
func _build_ash_bell_display() -> void:
	var home: bool = chapter in [1, 3, 6] or Game.epilogue
	chapel = Chapel.build(self, {"alive": home, "bell": home, "crypt": chapter in [3, 6] and not Game.epilogue, "coat": chapter == 4, "night": chapter in [3, 6]})
	if chapter == 6 and not Game.epilogue:
		chapel.open_slab(0.0)          # they came up this way
		chapel.light_torches.call_deferred()
	if home:
		bell_position = Chapel.AT + Vector3(0.0, 0.0, -1.5)
		ash_bell_node = chapel.bell
		_bell_light = chapel.get_node("Belfry lantern")
		_bell_light_base = _bell_light.light_energy
		_voice_bell(chapel.bell)
		return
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
	_voice_bell(bell)


func _voice_bell(bell: AshBell) -> void:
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

func _build_street_props() -> void:
	# High-detail U.S. Mail stagecoach scaled to 4.8 m long, wheels grounded flush on y = 0.0.
	var coach_body := StaticBody3D.new()
	coach_body.name = "Stagecoach collision"
	coach_body.position = Vector3(-6.2, 0.0, 11.2)
	coach_body.rotation.y = 0.08
	coach_body.set_meta("no_auto_collide", true)
	level_root.add_child(coach_body)
	var coach_ps: PackedScene = load("res://assets/models/sk/sites/us_mail_stagecoach.glb") if ResourceLoader.exists("res://assets/models/sk/sites/us_mail_stagecoach.glb") else STAGECOACH_SCENE
	var coach := coach_ps.instantiate() as Node3D
	coach.name = "Weathered US Mail stagecoach"
	coach_body.add_child(coach)
	var bounds := AABB()
	var first := true
	for mi in coach.find_children("*", "MeshInstance3D", true, false):
		var m3 := mi as MeshInstance3D
		if m3.mesh == null:
			continue
		var xf := coach.global_transform.affine_inverse() * m3.global_transform
		var b := xf * m3.get_aabb()
		bounds = b if first else bounds.merge(b)
		first = false
	if not first:
		var longest := maxf(bounds.size.x, bounds.size.z)
		var sc := 4.8 / maxf(longest, 0.001)
		coach.scale = Vector3.ONE * sc
		var c := bounds.get_center() * sc
		coach.position = Vector3(-c.x, -bounds.position.y * sc, -c.z)
		var csize := bounds.size * sc
		var cs := CollisionShape3D.new()
		var box := BoxShape3D.new()
		box.size = Vector3(maxf(csize.x * 0.9, 1.2), maxf(csize.y * 0.9, 1.8), maxf(csize.z * 0.9, 2.4))
		cs.shape = box
		cs.position = Vector3(0.0, box.size.y * 0.5, 0.0)
		coach_body.add_child(cs)
	for point in ([] if Winter.on() else [Vector3(9.0, 0.0, -9.0)]):
		var barrel := BARREL_SCENE.instantiate() as Node3D
		barrel.name = "Poly Haven wine barrel"
		barrel.position = point
		barrel.rotation.y = _rng.randf_range(-PI, PI)
		level_root.add_child(barrel)

func _build_street_surface_detail() -> void:
	_add_hoofprint_trails()
	_add_roadside_gravel()

## Shod prints crossing the street: flat quads with a pressed horseshoe in the shader.
func _add_hoofprint_trails() -> void:
	var quad := PlaneMesh.new()
	quad.size = Vector2(0.19, 0.21)
	var mat := ShaderMaterial.new()
	mat.shader = load("res://shaders/hoofprint.gdshader")
	mat.set_shader_parameter("snow", 1.0 if Winter.on() and chapter in [1, 3, 6] or chapter == 9 else 0.0)
	mat.render_priority = 1
	quad.material = mat
	var places: Array[Transform3D] = []
	for trail in 4:
		var cx: float = [-3.2, 3.0, -1.35, 1.55][trail]
		var heading := 1.0 if trail % 2 == 0 else -1.0
		for step in 26:
			for foot in 4:
				# A walking horse all but registers: hind feet land just short of the fore.
				var side := -1.0 if foot % 2 == 0 else 1.0
				var z := 36.0 - float(step) * 1.55 - float(trail) * 2.1 - (0.78 if side > 0.0 else 0.0) - (0.31 if foot >= 2 else 0.0)
				var x := cx + sin(z * 0.17 + float(trail)) * 0.45 + side * (0.13 if foot < 2 else 0.10) + _rng.randf_range(-0.03, 0.03)
				places.append(Transform3D(Basis(Vector3.UP, (0.0 if heading > 0.0 else PI) + _rng.randf_range(-0.16, 0.16)), Vector3(x, Realism.height_at(x, z) + 0.006, z)))
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_custom_data = true
	mm.mesh = quad
	mm.instance_count = places.size()
	for i in places.size():
		mm.set_instance_transform(i, places[i])
		mm.set_instance_custom_data(i, Color(_rng.randf_range(0.35, 1.0), 0, 0, 0))
	var prints := MultiMeshInstance3D.new()
	prints.name = "Crossing hoofprint trails"
	prints.multimesh = mm
	prints.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	prints.visibility_range_end = 45.0
	level_root.add_child(prints)


## A broken stone: a sphere cut back by random planes, so it has faces and edges like split rock.
func _stone_mesh(seed_value: int, mat: Material) -> ArrayMesh:
	var r := RandomNumberGenerator.new()
	r.seed = seed_value
	var cuts: Array[Plane] = []
	for i in 9:
		cuts.append(Plane(Vector3(r.randf_range(-1, 1), r.randf_range(-0.6, 1), r.randf_range(-1, 1)).normalized(), r.randf_range(0.28, 0.44)))
	var src := SphereMesh.new()
	src.radius = 0.5
	src.height = 1.0
	src.radial_segments = 14
	src.rings = 8
	var st := SurfaceTool.new()
	st.create_from(src, 0)
	var arr := st.commit_to_arrays()
	var v: PackedVector3Array = arr[Mesh.ARRAY_VERTEX]
	for i in v.size():
		for c in cuts:
			var over := c.distance_to(v[i])
			if over > 0.0:
				v[i] -= c.normal * over
	arr[Mesh.ARRAY_VERTEX] = v
	var out := SurfaceTool.new()
	out.create_from_arrays(arr)
	out.deindex()
	out.generate_normals()
	out.generate_tangents()
	out.set_material(mat)
	return out.commit()


func _add_roadside_gravel() -> void:
	if (Winter.on() and chapter in [1, 3, 6]) or chapter == 9:
		return   # lying snow, or the salt, has covered it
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
		var pebble_scale := Vector3(_rng.randf_range(0.04, 0.13), _rng.randf_range(0.03, 0.09), _rng.randf_range(0.05, 0.14))
		var pebble_y := Realism.height_at(x, z) + pebble_scale.y * 0.16
		var pebble_basis := Basis(Vector3.UP, _rng.randf_range(-PI, PI)).scaled(pebble_scale)
		transforms.append(Transform3D(pebble_basis, Vector3(x, pebble_y, z)))
		var variation := _rng.randf_range(0.70, 1.0)
		colors.append(Color(variation, variation * _rng.randf_range(0.92, 1.0), variation * _rng.randf_range(0.82, 0.96), 1.0))
	for kind in 4:
		var multimesh := MultiMesh.new()
		multimesh.transform_format = MultiMesh.TRANSFORM_3D
		multimesh.use_colors = true
		multimesh.mesh = _stone_mesh(40 + kind, pebble_material)
		var mine := range(kind, transforms.size(), 4)
		multimesh.instance_count = mine.size()
		for i in mine.size():
			multimesh.set_instance_transform(i, transforms[mine[i]])
			multimesh.set_instance_color(i, colors[mine[i]])
		var gravel := MultiMeshInstance3D.new()
		gravel.name = "Scattered road shale and grit %d" % kind
		gravel.multimesh = multimesh
		gravel.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		gravel.visibility_range_end = 60.0
		level_root.add_child(gravel)


## Wren's bitters, left where someone might have dropped them. Few enough to be worth finding.
const TONIC_SPOTS := {
	1: [Vector3(-6.6, 0.0, 2.5), Vector3(6.8, 0.0, -18.0)],
	2: [Vector3(3.6, 0.0, 2.0), Vector3(-3.6, 0.0, -9.5)],
	3: [Vector3(6.6, 0.0, 5.0), Vector3(-6.8, 0.0, -14.0), Vector3(2.0, 0.0, -29.0)],
	4: [Vector3(-6.6, 0.0, -3.0), Vector3(6.4, 0.0, -20.0)],
	5: [Vector3(6.4, 0.0, -8.0), Vector3(-6.4, 0.0, 6.0)],
	6: [Vector3(-6.6, 0.0, -10.0), Vector3(6.6, 0.0, 2.0), Vector3(2.6, 0.0, -26.0)],
	8: [Vector3(-15.5, 0.0, 44.0), Vector3(-9.8, 0.0, 19.0), Vector3(10.6, 0.0, -12.5)],
	9: [Vector3(6.6, 0.0, 3.0), Vector3(-6.6, 0.0, -15.0), Vector3(3.5, 0.0, -28.0)],
	10: [Vector3(1.5, 6.0, 55.2), Vector3(-13.5, 0.0, 15.0), Vector3(14.0, 0.0, -9.0)],
	7: [Vector3(-1.2, 0.0, 61.6), Vector3(0.9, 0.0, 28.6), Vector3(-1.2, 0.0, -4.4), Vector3(1.2, 0.0, -21.4)],
}


func _place_tonics() -> void:
	await get_tree().physics_frame
	for at in TONIC_SPOTS.get(chapter, []):
		Pickup.drop(self, "tonic", _ground_at(at), 1, true)
	for r in rooms:
		for f in Interiors.FINDS[r.id]:
			Pickup.drop(self, f[0], r.to_global(f[2]), f[1], true)


func _build_ammo_caches() -> void:
	for i in range(ammo_cache_positions.size()):
		var pos: Vector3 = ammo_cache_positions[i]
		var crate := _add_box("Ammo cache %d" % (i + 1), Vector3(0.82, 0.62, 0.72), pos + Vector3(0.0, 0.31, 0.0), Color(0.28, 0.22, 0.17))
		crate.add_to_group("ammo_cache")
		crate.set_meta("ammo_cache", i)
		for c in crate.get_children():
			if c is MeshInstance3D:
				c.visible = false
		var model := PropKit.gothic(crate, "SM_Crate_Open", Vector3(0.0, -0.31, 0.0), 0.0, 0.55)
		if model.get_child_count() == 0:
			model.queue_free()
			model = PropKit.make("ammo_crate")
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
		stencil.position = Vector3(0.0, -0.06, 0.395)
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
	_add_box("Iron rail left", Vector3(0.13, 0.15, 78.0), Vector3(-0.74, 0.13, -9.0), iron, false)
	_add_box("Iron rail right", Vector3(0.13, 0.15, 78.0), Vector3(0.74, 0.13, -9.0), iron, false)   # nothing to trip on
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


## Standing water between the sleepers as soft wet decals (no flat floating discs).
func _add_puddles() -> void:
	var albedo := NightTown._wet_texture(false)
	var orm := NightTown._wet_texture(true)
	var rng := RandomNumberGenerator.new()
	rng.seed = 7
	for i in 9:
		var d := Decal.new()
		d.name = "Mine puddle"
		d.texture_albedo = albedo
		d.texture_orm = orm
		d.albedo_mix = 0.85
		d.modulate = Color(0.45, 0.42, 0.4)
		d.upper_fade = 0.2
		d.lower_fade = 0.2
		var x := rng.randf_range(-6.0, 6.0)
		if absf(x) < 1.6:
			x = 1.6 * signf(x + 0.01) + x * 0.3
		d.size = Vector3(rng.randf_range(1.4, 2.8), 1.0, rng.randf_range(0.9, 1.8))
		d.position = Vector3(x, 0.0, 18.0 - i * 7.5 + rng.randf_range(-2, 2))
		d.rotation.y = rng.randf() * TAU
		d.cull_mask = 1
		level_root.add_child(d)


func _add_lantern(position_value: Vector3) -> void:
	var lantern := LANTERN_SCENE.instantiate() as Node3D
	lantern.name = "Occult ritual mine lantern"
	lantern.position = position_value - Vector3(0.0, 0.14, 0.0)
	lantern.scale = Vector3.ONE * 0.36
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
	var base := light.light_energy
	var phase := _rng.randf_range(-PI, PI)
	light.set_meta("base_energy", base)
	light.set_meta("flicker_phase", phase)
	lantern_lights.append(light)
	_lantern_entries.append({"light": light, "base": base, "phase": phase})

func _update_lantern_flicker(delta: float) -> void:
	if _lantern_entries.is_empty():
		return
	lantern_flicker_time += delta
	var cam := get_viewport().get_camera_3d()
	var cp := cam.global_position if cam else Vector3.ZERO
	for index in range(_lantern_entries.size() - 1, -1, -1):
		var ent: Dictionary = _lantern_entries[index]
		var light := ent.light as OmniLight3D
		if not is_instance_valid(light):
			_lantern_entries.remove_at(index)
			continue
		if cam and light.global_position.distance_squared_to(cp) > 45.0 * 45.0:
			continue
		var phase: float = ent.phase
		var flicker := 1.0 + sin(lantern_flicker_time * 6.4 + phase) * 0.035 + sin(lantern_flicker_time * 13.7 + phase * 1.7) * 0.018
		light.light_energy = float(ent.base) * flicker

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
	dust_material.albedo_texture = Vfx.soft_tex()
	dust_material.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
	dust_material.vertex_color_use_as_albedo = true
	var mote := QuadMesh.new()
	mote.size = Vector2(0.028, 0.028)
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
	var mara_model := ActorRig.load_character(MARA, 1.66)
	mara_model.name = "Mara (rigged)"
	mara_model.position = Vector3(0.0, 0.0, -0.24)
	mara_actor.add_child(mara_model)
	if ActorRig.retarget_cached("res://assets/anim/ual1.glb", "Idle", mara_model, MARA, "idle") or ActorRig.retarget_cached("gunnar_gunslinger.glb", "03-handonholster", mara_model, MARA, "idle"):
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

var _warm_scenes: Array = []

## Shows every foe and effect this chapter can bring to the still-black screen for a few frames, so
## their models, textures and shaders are ready and the first wave never freezes the game.
func _warm_the_dead() -> void:
	var kinds := [["husk", ENEMY_SCRIPT.DROVER], ["husk", ENEMY_SCRIPT.OUTLAW], ["husk", ENEMY_SCRIPT.MINER]]
	if chapter >= 4:
		kinds.append(["choir", ""])
	var cam := player.camera as Camera3D
	cam.make_current()
	var stand := []
	for i in kinds.size():
		var e = ENEMY_SCRIPT.new()
		e.set("archetype", kinds[i][0])
		if kinds[i][1] != "":
			e.set("husk_model", kinds[i][1])
			var path: String = kinds[i][1]
			_warm_scenes.append(load(path if path.begins_with("res://") else ActorRig.SK + path))
		else:
			_warm_scenes.append(load(ENEMY_SCRIPT.ACTORS + "choir.glb"))
		e.process_mode = Node.PROCESS_MODE_DISABLED
		add_child(e)
		e.remove_from_group("enemy")
		e.global_position = cam.global_transform * Vector3((i - 1.5) * 1.1, -1.6, -4.0)
		stand.append(e)
	var fx := cam.global_transform * Vector3(0, -0.6, -3.0)
	Vfx.ash_burst(self, fx, 0.4)
	for f in 3:
		await RenderingServer.frame_post_draw
	if chapter == 7:
		await ch7.warm()
	elif late:
		await late.warm()
	elif (chapter == 3 or chapter == 6) and Frontier.enabled:
		ghost_train = GhostTrain.new()
		add_child(ghost_train)
		ghost_train.setup(self)
	for e in stand:
		e.queue_free()
	await get_tree().process_frame


func _begin_chapter() -> void:
	player.set_active(false)
	marshal.set_active(false)
	hud.visible = false
	Settings.apply_environment(world_environment.environment)
	await get_tree().process_frame
	await _warm_the_dead()
	await Game.lift_loader()
	if Game.epilogue:
		await Epilogue.run(self)
		return
	var handed_off := false
	var intro_had_card := false
	if Game.play_intro:
		var intro: String = Game.chapter_info(chapter).get("intro", "")
		if Game.has_cutscene(intro):
			intro_had_card = bool(Game._cutscenes.get(intro, {}).has("card"))
			var d := _cine_start(intro)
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
			elif intro == "number_nine_intro":
				ch7.stage_intro(d)
			elif late:
				late.stage_intro(d)
			else:
				_stage_descent(d)
			d.hand_off_to(player.camera, 2.0)
			await _play_cine(intro, d)
			_cine_finish()
			handed_off = true
	_start_game(not (handed_off and intro_had_card))
	if not handed_off:
		Game.fade_to(0.0, 1.4)

func _start_game(show_card := true) -> void:
	game_started = true
	game_paused = false
	game_won = false
	combat_music_started = false
	var info := Game.chapter_info(chapter)
	hud.visible = true
	hud.set_location("%s  ·  %s" % [info.name, info.place])
	var resuming := not Game.play_intro and int(Game.checkpoint.get("chapter", 0)) == chapter
	if show_card and not resuming:
		hud.show_title_card(info.name, info.title)
	if chapter == 2 and not resuming:
		get_tree().create_timer(6.0, false).timeout.connect(func(): eli_says("eli_mara_call", true))
	if chapter == 1:
		_set_objective("Defeat the Cinder Marshal", false)
		_set_music_track(TOWN_MUSIC_PATH, TITLE_MUSIC_PATH)
	elif chapter == 3:
		_set_objective(ch3.objective_text(), false)
		_set_music_track(TOWN_MUSIC_PATH, TITLE_MUSIC_PATH)
	elif chapter == 5:
		_set_objective(ch5.objective_text(), false)
		_set_music_track(CINDER_REST_MUSIC_PATH, MINE_MUSIC_PATH)
		_set_ambience_track(MINE_AMBIENCE_PATH)
		if not resuming: get_tree().create_timer(4.0, false).timeout.connect(func(): ch5._say("mara_choir_start", "Mara: I'll stay in the chapel's shadow. Their book, their roll, their fork case. Don't let them see you.", 0.0))
	elif chapter == 6:
		_set_objective(ch6.objective_text(), false)
		_set_music_track(CONFESSION_MUSIC_PATH, TOWN_MUSIC_PATH)
		if not resuming: get_tree().create_timer(3.5, false).timeout.connect(func(): ch6._say("mara_conf_start", "Mara: He's waiting for us, Eli. Look at him. He knew we'd come up those stairs.", 0.0))
	elif chapter == 7:
		_set_objective(ch7.objective_text(), false)
		_set_music_track(NUMBER_NINE_MUSIC_PATH, TOWN_MUSIC_PATH)
		_set_ambience_track(TOWN_AMBIENCE_PATH)
	elif late:
		_set_objective(late.objective_text(), false)
		_set_music_track(LATE_MUSIC[chapter], TOWN_MUSIC_PATH)
		_set_ambience_track(MINE_AMBIENCE_PATH if chapter == 10 else TOWN_AMBIENCE_PATH)
	elif chapter == 4:
		_set_objective(ch4.objective_text(), false)
		_set_music_track(CINDER_REST_MUSIC_PATH, MINE_MUSIC_PATH)
		_set_ambience_track(MINE_AMBIENCE_PATH)
		if not resuming: get_tree().create_timer(5.0, false).timeout.connect(func(): ch4._say("mara_rest_start", "Mara: Go on. I'll map it from here. Read me anything with writing on it.", 0.0))
	else:
		_set_objective("Find Mara at the lift cage. The Foreman guards the way.", false)
		_set_music_track(MINE_MUSIC_PATH, TITLE_MUSIC_PATH)
	player.set_active(true)
	var cp: Dictionary = Game.checkpoint
	var resume := not Game.play_intro and int(cp.get("chapter", 0)) == chapter
	if not resume or String(cp.stage).begins_with("prep") or String(cp.stage).begins_with("read"):
		_spawn_husks()
	if resume:
		Checkpoint.restore(self, cp)
		_cp_stage = cp.stage
	if late:
		late.begin(resume)
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED


var _cp_stage := ""
var _cp_t := 0.0


## Saves whenever Eli finishes something, but never while he is in the air or badly placed to wake up.
func _update_checkpoint(delta: float) -> void:
	_cp_t -= delta
	if _cp_t > 0.0:
		return
	_cp_t = 0.5
	var st := Checkpoint.stage(self)
	if st == _cp_stage or st in ["", "-"] or player.health <= 0 or player.mount != null or player.body.busy() or not player.is_on_floor():
		return
	_cp_stage = st
	Game.checkpoint = Checkpoint.snapshot(self, st)
	Game.save_progress(chapter)
	hud.show_checkpoint()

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
	elif horse and event.is_action_pressed("whistle") and game_started and not _reveal_running and player.mount == null and not player.body.hands_full():
		player.hero.reach(player.camera.global_position, "whistle")
		hud.show_message("Eli whistles for his horse.", 2.0)
		get_tree().create_timer(0.26, false).timeout.connect(func() -> void:
			horse.whistle(player.global_position)
			play_sfx_at(load("res://audio/sfx/whistle.wav"), player.global_position + Vector3(0, 1.6, 0), -3.0, randf_range(0.97, 1.03), 20.0))


var _hud_was := true

func _toggle_pause(open_on := "") -> void:
	if not game_started or game_won or _reveal_running:
		return
	if pause_menu:
		_resume()
		return
	game_paused = true
	get_tree().paused = true
	_set_pause_audio(true)
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	if open_on == "":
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
	_hud_was = hud.visible
	hud.visible = false
	if open_on in ["gunsmith", "range", "stable"]:
		_at_bench(true, open_on == "stable")

func _resume() -> void:
	if pause_menu == null:
		return
	UISound.play("back", -6.0)
	if pause_menu.open_on in ["gunsmith", "range", "stable"]:
		_at_bench(false, pause_menu.open_on == "stable")
	pause_menu.queue_free()
	pause_menu = null
	game_paused = false
	_set_pause_audio(false)
	get_tree().paused = false
	hud.visible = _hud_was
	Settings.apply_environment(world_environment.environment)
	player.apply_settings()
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED


func _set_pause_audio(paused_now: bool) -> void:
	for bname in ["Music", "Ambience"]:
		var idx := AudioServer.get_bus_index(bname)
		if idx >= 0 and AudioServer.get_bus_effect_count(idx) > 0:
			AudioServer.set_bus_effect_enabled(idx, 0, paused_now)
	_pause_duck_db = -6.0 if paused_now else 0.0

func _on_enemy_hit_confirmed(killed: bool, head := false) -> void:
	if game_started:
		hud.hit_marker(killed, head)
		if head:
			player._play_sfx("headshot", 0.94, 1.06)
		if killed:
			_drop_loot()
		if killed or head:
			Game.hit_stop(0.07 if killed and head else 0.04)
		if killed and randf() < 0.3:
			eli_says("eli_kill_%d" % (randi() % 2))

## The dead carry what they died with. They give more when Eli is nearly out, and a tonic now and
## then when he is hurt, so a fight can be survived but never coasted through.
func _drop_loot() -> void:
	var from: Node3D = null
	for e in get_tree().get_nodes_in_group("enemy"):
		if is_instance_valid(e) and e.dead and not e.has_meta("looted"):
			e.set_meta("looted", true)
			from = e
	if from == null:
		return
	var total: int = player.clip_ammo + player.reserve_ammo
	var ammo_odds := 0.95 if total <= 6 else (0.6 if total <= 16 else 0.22)
	if _rng.randf() < ammo_odds:
		Pickup.drop(self, "cartridges", _ground_at(from.global_position), 6 if total <= 6 else 4)
	elif player.health < 45 and player.tonics == 0 and _rng.randf() < 0.45:
		Pickup.drop(self, "tonic", _ground_at(from.global_position), 1)


## With the dead on him Eli is never left with nothing: once he has been dry a few seconds with no
## cartridges lying about, a box turns up within reach. Six rounds, so it stays a fight.
var _dry := 0.0

func _last_belt(delta: float, boss_up: bool) -> void:
	if player.clip_ammo + player.reserve_ammo > 0:
		_dry = 0.0
		return
	var foe: Node3D = marshal if boss_up else null
	if foe == null:
		var near := 30.0
		for e in get_tree().get_nodes_in_group("enemy"):
			if e is Node3D and bool(e.get("active")) and not bool(e.get("dead")):
				var d: float = e.global_position.distance_to(player.global_position)
				if d < near:
					near = d
					foe = e
	# A bell that has to be shot counts as a foe: without a round he could never go on.
	if foe == null and ((ch7 and ch7.stage == "bell") or (late and late.stage == "ring")):
		foe = player
	if foe == null:
		_dry = 0.0
		return
	_dry += delta
	if _dry < 3.0:
		return
	_dry = -9.0
	for n in get_children():
		if n is Pickup and n.kind == "cartridges" and n.global_position.distance_to(player.global_position) < 25.0:
			return
	var away: Vector3 = (player.global_position - foe.global_position) * Vector3(1, 0, 1)
	var at := player.global_position + (away.normalized() if away.length() > 0.5 else Vector3.BACK) * 4.0
	var map: RID = player.get_world_3d().navigation_map
	if Nav.covers(at):
		at = NavigationServer3D.map_get_closest_point(map, at)
	Pickup.drop(self, "cartridges", _ground_at(at), 6)
	hud.show_message("Cartridges, spilled in the dirt behind you.", 2.5)


## A box of cartridges rides behind the saddle for when he comes back to the horse nearly dry.
var _bag_at := -999.0

func _saddlebag() -> void:
	var now := Time.get_ticks_msec() / 1000.0
	if player.clip_ammo + player.reserve_ammo > 9 or now - _bag_at < (150.0 if HorseGear.fitted("bags") == "none" else 90.0):
		return
	_bag_at = now
	hud.show_message("%d cartridges out of the saddlebag." % player.find_cartridges(int(HorseGear.stat("box", 12.0))), 3.0)
	play_sfx_at(AMMO_PICKUP_SFX, player.global_position + Vector3(0, 1.0, 0), -3.0)


## Eli's own voice, in his head: one line at a time, never chattering.
func eli_says(line: String, force := false) -> void:
	var now := Time.get_ticks_msec() / 1000.0
	if not force and (now < _eli_cooldown or speech.busy()):
		return
	speech.say(line, Speech.ELI.get(line, ""), 0.0, 6.0 if force else 0.5)
	_eli_cooldown = now + 8.0

func _update_audio_ducking(delta: float) -> void:
	var vidx := AudioServer.get_bus_index("Voice")
	var speaking := false
	if vidx >= 0:
		speaking = maxf(AudioServer.get_bus_peak_volume_left_db(vidx, 0), AudioServer.get_bus_peak_volume_right_db(vidx, 0)) > -44.0
	var target_duck := -7.0 if speaking else 0.0
	_voice_duck_db = move_toward(_voice_duck_db, target_duck, delta * (24.0 if speaking else 10.0))
	var mbus := AudioServer.get_bus_index("Music")
	if mbus >= 0:
		var base_m := linear_to_db(maxf(float(Settings.data.get("music", 0.75)), 0.0001))
		AudioServer.set_bus_volume_db(mbus, base_m + _voice_duck_db + _pause_duck_db)
	var abus := AudioServer.get_bus_index("Ambience")
	if abus >= 0:
		var base_a := linear_to_db(maxf(float(Settings.data.get("ambience", 0.8)), 0.0001))
		AudioServer.set_bus_volume_db(abus, base_a + _voice_duck_db * 0.7 + _pause_duck_db * 0.7)


func _update_hud_compass() -> void:
	if hud == null or player == null or not is_instance_valid(player):
		return
	var show_f := discovery != null
	hud.set_compass_state(player.global_position, player.global_rotation.y, show_f)
	var jp := preload("res://scripts/ui/journal_panel.gd")
	var wp := {"active": false, "pos": Vector2.ZERO, "label": ""}
	if chapter == 1 and ch1_ride_to_mine:
		var mp: Vector2 = Frontier.SITES["tolland_mine"].pos
		wp = {"active": true, "pos": mp, "label": "Tolland Silver Mine"}
	elif chapter == 1 and marshal.dead and siege_state in [0, SIEGE_DONE]:
		wp = {"active": true, "pos": Vector2(bell_position.x, bell_position.z), "label": "The Ash Bell"}
	elif chapter == 2 and not game_won:
		wp = {"active": true, "pos": Vector2(mine_cage_position.x, mine_cage_position.z), "label": "Lift cage"}
	elif chapter == 4 and ch4:
		wp = ch4.active_waypoint()
	elif chapter == 5 and ch5:
		wp = ch5.active_waypoint()
	elif chapter == 3 and ch3:
		wp = ch3.active_waypoint()
	elif chapter == 6 and ch6:
		wp = ch6.active_waypoint()
	elif chapter == 7 and ch7:
		wp = ch7.active_waypoint()
	elif late:
		wp = late.active_waypoint()
	if winter and not bool(wp.active):
		var w := winter.waypoint()
		if not w.is_empty():
			wp = w
	hud.set_waypoint(bool(wp.active), wp.pos, String(wp.label))
	jp.waypoint_active = bool(wp.active)
	jp.waypoint_pos = wp.pos
	jp.waypoint_label = String(wp.label)
	var side := []
	if tales:
		side = tales.marks() + bounties.marks()
	jp.side_marks = side
	hud.side_marks = side


## The left hand goes to whatever he is using. Runs on last frame's prompt, before the use itself.
func _use_hand() -> void:
	if not Input.is_action_just_pressed("interact") or player.mount or not player.hero.is_visible_in_tree():
		return
	var words: String = hud.prompt_words()
	if words == "":
		return
	for w in ["talk", "speak", "hear ", "stand with", "mount", "pat his", "descend", "silence", "lay the colt", "listen", "sit ", "climb", "lean on", "brush him", "give him", "go on", "ask ", "get up", "search the ashes", "whisky", "twenty-one", "trade at"]:
		if words.contains(w):
			return
	var kind := "take"
	for w in ["rope", "switch", "lever", "feeder", "valve", "throw", "pull", "brake"]:
		if words.contains(w):
			kind = "pull"
	for w in ["open", "door", "push", "seal", "slab", "gate", "knock", "piano"]:
		if words.contains(w) and kind == "take":
			kind = "push"
	var cam: Camera3D = player.camera
	var from := cam.global_position
	var q := PhysicsRayQueryParameters3D.create(from, from - cam.global_basis.z * 2.6)
	q.exclude = [player.get_rid()]
	var hit := get_world_3d().direct_space_state.intersect_ray(q)
	var at: Vector3 = hit.position if not hit.is_empty() else from - cam.global_basis.z * 0.8
	if words.contains("rope") and chapel:
		at = chapel.rope_hand()
		play_sfx_at(preload("res://audio/sfx/rope_pull.ogg"), at, -6.0)
	elif kind == "pull":
		play_sfx_at(preload("res://audio/sfx/lever_pull.ogg"), at, -8.0, randf_range(0.95, 1.05))
	elif kind == "take":
		play_sfx_at(preload("res://audio/sfx/pocket.ogg"), at, -12.0, randf_range(0.95, 1.05))
	player.hero.reach(at, kind)


## How the place he stands in sounds: dry street, small room, wooden nave, stone crypt, mine.
const ECHO := {"": [0.52, 0.62, 0.0], "room": [0.20, 0.75, 0.10], "nave": [0.72, 0.45, 0.26], "crypt": [0.62, 0.28, 0.34], "mine": [0.52, 0.62, 0.22]}
var _echo_in := ""
var _echo_t := 0.0

func _update_echo(delta: float) -> void:
	_echo_t -= delta
	if _echo_t > 0.0:
		return
	_echo_t = 0.2
	var here := "mine" if chapter in [2, 4, 5, 8, 10] else ""
	var p := player.global_position
	if chapel:
		var where: String = chapel.where(p)
		if where != "":
			here = where
	if here == "":
		for r in rooms:
			if r.contains(p):
				here = "room"
	if here == _echo_in:
		return
	_echo_in = here
	var bus := AudioServer.get_bus_index("SFX")
	if bus < 0 or AudioServer.get_bus_effect_count(bus) == 0:
		return
	var fx := AudioServer.get_bus_effect(bus, 0) as AudioEffectReverb
	var e: Array = ECHO[here]
	AudioServer.set_bus_effect_enabled(bus, 0, true)
	fx.room_size = e[0]
	fx.damping = e[1]
	var tw := create_tween()
	tw.tween_property(fx, "wet", e[2], 0.4)
	if here == "":
		tw.tween_callback(func() -> void: AudioServer.set_bus_effect_enabled(bus, 0, false))


func _process(_delta: float) -> void:
	_update_audio_ducking(_delta)
	_update_lantern_flicker(_delta)
	_update_mara_gaze()
	_update_dust_plumes(_delta)
	if not game_started or game_paused or game_won or get_tree().paused:
		return
	if not is_instance_valid(player) or not is_instance_valid(marshal):
		return
	_use_hand()
	_update_echo(_delta)
	_update_hud_compass()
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
	_update_checkpoint(_delta)
	var boss_visible: bool = bool(marshal.get("active")) and not bool(marshal.get("dead"))
	_last_belt(_delta, boss_visible)
	hud.set_boss(boss_visible, current_boss_title, float(marshal.get("health")), float(marshal.get("max_health")))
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
	if chapter == 7:
		ch7.process(_delta)
		_chapter7_prompt()
		return
	if late:
		late.process(_delta)
		_late_prompt()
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
	if chapter == 1 and ch1_ride_to_mine:
		var mp: Vector2 = Frontier.SITES["tolland_mine"].pos
		var mine_pos := Vector3(mp.x, Frontier.height(mp.x, mp.y), mp.y)
		if Vector2(player.global_position.x - mine_pos.x, player.global_position.z - mine_pos.z).length() < 12.0:
			key = "E"
			prompt = "Descend into the Tolland Silver Mine"
			if Input.is_action_just_pressed("interact"):
				_enter_tolland_mine()
	elif chapter == 1 and marshal.dead and siege_state < SIEGE_DONE:
		_update_siege(_delta)
	if not ch1_ride_to_mine and marshal.dead and (chapter != 1 or siege_state >= SIEGE_DONE) and (chapel.at_rope(player.global_position) if chapter == 1 else player.global_position.distance_to(objective_target) < 4.2):
		key = "E"
		prompt = "Pull the bell rope" if chapter == 1 else "Open the lift cage"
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

## The Colt under the lamp on Wren's bench, and the camera that leans over it while she works.
func _build_gunsmith_bench() -> void:
	_bench = BenchColt.new()
	_bench.position = GUNSMITH_BENCH + Vector3(0, 0.945, 0)
	level_root.add_child(_bench)
	# Emmett's yard before the livery doors: the horse stood up to be looked over, and the board of prices.
	_stall = BenchHorse.new()
	level_root.add_child(_stall)
	_stall.position = LIVERY_YARD
	_stall.rotation.y = -PI * 0.5
	touch.add(LIVERY_YARD + Vector3(4.3, 1.25, 2.6), func() -> String: return "" if player.mount else "Trade at the livery", func() -> void: _toggle_pause.call_deferred("stable"), 2.4, 0.55)


func _at_bench(on: bool, stable := false) -> void:
	if stable:
		_stall.open(on)
		horse.visible = not on
	else:
		_bench.open(on)
	player.gun_root.visible = not on
	if not on:
		player.camera.current = true


var _bench: BenchColt
var _stall: BenchHorse
const LIVERY_YARD := Vector3(-29.5, 0.02, -27.4)
var shooting_range: ShootingRange
var touch := Touch.new()
var lootables := Lootables.new()
var doors := Doors.new()
var habits := Habits.new()
var climbs: Climbs           # ladders, and the places to sit

## Shows the nearest find's prompt when nothing more urgent has one, and takes it on E.
## The felt mat on the bench in Wren's shop.
const GUNSMITH_BENCH := Vector3(14.1, 0.335, 8.02)

func _discovery_prompt(key: String, prompt: String) -> void:
	if is_instance_valid(player.study):
		hud.set_prompt("E", player.study.words())
		return
	if player.body.busy():
		var up: bool = not player.body.seated.is_empty() and player.body.kind == ""
		hud.set_prompt("E" if up else "", "Get up" if up else "")
		if up and Input.is_action_just_pressed("interact"):
			player.body.get_up()
		return
	if prompt == "" and chapel and player.mount == null:
		var use := _chapel_use()
		if not use.is_empty():
			key = "E"
			prompt = use[0]
			if Input.is_action_just_pressed("interact"):
				use[1].call()
			hud.set_prompt(key, prompt)
			return
	if horse and player.mount:
		if prompt == "" or key == "Q":
			# Only offered once he has slowed enough to step down; at a gallop it would sit over his neck.
			var slow: bool = absf(horse.speed) < 4.0
			key = "E" if slow else ""
			prompt = "Dismount" if slow else ""
			if Input.is_action_just_pressed("interact") and slow:
				_get_down()
	elif prompt == "" and horse and horse.can_mount(player.global_position):
		key = "E"
		var pat: bool = horse.neck_in_view(player.camera.global_position, -player.camera.global_basis.z)
		prompt = ["Pat his neck", "Brush him down", "Give him an apple"][_horse_care()] if pat else "Mount up"
		if Input.is_action_just_pressed("interact"):
			if pat:
				_see_to_horse()
			else:
				_mount_up()
	elif prompt == "" and touch.prompt()[1] != "":
		key = "E"
		prompt = touch.prompt()[1]
		if Input.is_action_just_pressed("interact"):
			touch.interact()
	elif prompt == "" and winter and winter.focus != "":
		var wpr := winter.prompt()
		key = wpr[0]
		prompt = wpr[1]
		if Input.is_action_just_pressed("interact"):
			winter.interact()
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
	elif prompt == "" and discovery and Vector2(player.global_position.x - GUNSMITH_BENCH.x, player.global_position.z - GUNSMITH_BENCH.z).length() < 1.75:
		key = "E"
		prompt = "Lay the Colt on Wren's bench"
		if Input.is_action_just_pressed("interact"):
			_toggle_pause.call_deferred("gunsmith")
	elif prompt == "" and townsfolk and townsfolk.prompt()[1] != "":
		var tp := townsfolk.prompt()
		key = tp[0]
		prompt = tp[1]
		if Input.is_action_just_pressed("interact"):
			townsfolk.interact()
	elif prompt == "" and discovery:
		var dp := discovery.prompt()
		key = dp[0]
		prompt = dp[1]
		if prompt != "" and Input.is_action_just_pressed("interact"):
			discovery.interact()
	if prompt == "" and player.mount == null:
		for r in rooms:
			if r.at_piano(player):
				key = "E"
				prompt = "Try the piano"
				if Input.is_action_just_pressed("interact"):
					r.play_piano()
	if prompt == "" and player.mount == null and climbs.seats.prompt()[1] != "":
		key = "E"
		prompt = climbs.seats.prompt()[1]
		if Input.is_action_just_pressed("interact"):
			climbs.seats.interact()
	hud.set_prompt(key, prompt)


func _mount_up() -> void:
	horse.stand_for(player)
	player.body.mount_up(horse, func() -> void:
		horse.mount(player)
		player.set_mount(horse)
		player.camera.position.y = BodyMove.RIDE_EYE.y - Horse.SADDLE.y
		player._ride_cam_y = player.camera.position.y
		_saddlebag())


func _pat_horse() -> void:
	var eye: Vector3 = player.camera.global_position
	var neck: Vector3 = horse.tack("neck")
	var out: Vector3 = eye - neck
	out.y = 0.0
	player.hero.reach(neck + out.normalized() * 0.13, "pat")
	get_tree().create_timer(0.16, false).timeout.connect(func() -> void: play_sfx_at(preload("res://audio/sfx/horse_pat.ogg"), neck, -9.0))
	horse.patted(player.global_position)


var _cared := 0               # what he has had since he was last seen to
var _cared_at := -1000.0

## A pat first; then the brush, then an apple out of the bag. After a while it starts over.
func _horse_care() -> int:
	if Time.get_ticks_msec() / 1000.0 - _cared_at > 240.0:
		_cared = 0
	return mini(_cared, 2) if _cared < 3 else 0


func _see_to_horse() -> void:
	if player.hero._reach_t >= 0.0:
		return
	var what := _horse_care()
	_cared = _cared + 1 if _cared < 3 else 3
	_cared_at = Time.get_ticks_msec() / 1000.0
	if what == 0:
		_pat_horse()
		return
	var eye: Vector3 = player.camera.global_position
	var neck: Vector3 = horse.tack("neck")
	var thing := PropKit.make("dandy_brush" if what == 1 else "apple", Errand.LIFE)
	var at := neck + (Vector3(eye.x, neck.y, eye.z) - neck).normalized() * 0.17
	if what == 2:
		at = player.camera.global_transform * Vector3(0.06, 0.03, -0.56)
	player.hero.reach(at, "brush" if what == 1 else "feed")
	player.hero.hold(thing, player.camera.global_transform * Transform3D(Basis.IDENTITY, Vector3(-0.2, -0.4, -0.3)), AABB(Vector3(-0.03, 0, -0.03), Vector3(0.06, 0.05, 0.06)))
	horse.stand_for(player)
	if what == 2:
		horse.gaze.look(at, 1.5, 1.0)
	if what == 1:
		play_sfx_at(preload("res://audio/sfx/horse_brush.ogg"), neck, -5.0)
	get_tree().create_timer(0.7 if what == 2 else 2.4, false).timeout.connect(func() -> void:
		if what == 2:
			play_sfx_at(preload("res://audio/sfx/horse_eat.ogg"), eye + (neck - eye) * 0.6, -4.0)
			horse.fresh = 300.0
			hud.show_message("He'll run the better for that.", 2.5)
		horse.patted(player.global_position))
	get_tree().create_timer(3.0, false).timeout.connect(func() -> void:
		if horse.rider == null and not player.body.busy():
			horse.stand_for(null))


func _get_down() -> void:
	# Down on the side he is looking to; the near side if he looks ahead.
	var turned := wrapf(player.rotation.y - horse.rotation.y, -PI, PI)
	var to: Vector3 = horse.step_off(1.0 if turned < -0.5 and turned > -2.6 else -1.0)
	if not to.is_finite():
		hud.show_message("No room to get down here.", 2.0)
		return
	horse.speed = 0.0
	player.set_mount(null)
	horse.dismount()
	horse.stand_for(player)
	player.body.step_down(horse, to, func() -> void:
		player.global_position = to
		player.camera.position.y = BodyMove.STAND
		horse.stand_for(null))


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
	marshal.bled.connect(_on_boss_bled)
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
	var prep := ch3.prep_in_reach(player.global_position)
	var fire := ch3.fire_in_reach(player.global_position)
	if not prep.is_empty():
		key = "E"
		prompt = String(prep.prompt)
		if Input.is_action_just_pressed("interact"):
			ch3.collect_prep(prep)
	elif fire >= 0:
		key = "E"
		prompt = "Light the signal fire"
		if Input.is_action_just_pressed("interact"):
			ch3.light_fire(fire)
			if fire == 0:
				eli_says("eli_light", true)
	elif marshal.dead and chapel.at_slab(player.global_position):
		key = "E"
		prompt = "Set the seal in the crypt slab"
		if Input.is_action_just_pressed("interact"):
			_open_crypt()
	elif ch3.crypt_open and chapel.at_gate(player.global_position):
		key = "E"
		prompt = "Open the last door"
		if Input.is_action_just_pressed("interact"):
			_go_under()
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
	marshal.bled.connect(_on_boss_bled)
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
	if kind == "choir" and i % 3 == 1 and chapter != 5:
		e.set("variant", "thrower")
	add_child(e)
	e.global_position = _ground_at(Nav.reach(get_world_3d(), at, player.global_position))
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
		prompt = "Look at the coat on the wall"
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
	await Game.fade_to(1.0, 1.2)
	if Game.has_cutscene("choir_chapel"):
		var d := _cine_start("choir_chapel")
		_stage_choir_chapel(d)
		await _play_cine("choir_chapel", d)
		await Game.fade_to(1.0, 1.2)
		_cine_finish()
	Game.busy = false
	if Game.CHAPTERS.size() >= 5:
		Game.start_chapter(5, true)
	else:
		Game.goto_main_menu()


## Chapter IV intro, 19.85 s: down the crypt stair into the light shaft, the buried street opening
## out below, ash falling through the lantern light, and Mara at the bottom step.
func _stage_cinder_intro(d: CineDirector) -> void:
	_hide_lantern_for(d, 19.85)
	var mara: Node3D = ch4.mara
	d.shot(5.2, Vector3(0.0, 10.5, 47.0), Vector3(0.0, 2.0, 18.0), Vector3(0.0, 4.2, 35.5), Vector3(0.0, 1.6, 12.0), 46.0, 42.0)
	d.shot(5.6, Vector3(-6.0, 2.4, 22.0), Vector3(1.5, 3.0, -10.0), Vector3(-3.0, 3.6, 8.0), Vector3(0.0, 2.6, -28.0), 40.0, 36.0)
	d.shot(4.45, Chapter4.MARKERS[0].at + Vector3(-2.4, 1.6, 4.2), Chapter4.MARKERS[0].at + Vector3(0, 1.3, 0), Chapter4.MARKERS[0].at + Vector3(-1.4, 1.5, 2.9), Chapter4.MARKERS[0].at + Vector3(0, 1.35, 0), 36.0, 30.0)
	d.shot(4.6, [mara, Vector3(1.2, 1.6, -1.8)], [mara, Vector3(0, 1.45, 0)], [mara, Vector3(0.85, 1.6, -1.4)], [mara, Vector3(0, 1.5, 0)], 32.0, 28.0)
	d.sound(0.8, DEEP_KNOCK_SFX, 0.7, -8.0)
	d.sound(14.2, BELL_TOLL_SFX, 0.55, -16.0)


## Chapter IV ending, 19.83 s: through the old chapel door. Fresh wax, a hymnal open on a small
## wooden table, and on the wall beside the door a priest's coat from Red Hollow.
func _stage_choir_chapel(d: CineDirector) -> void:
	for e in _live_husks():
		e.queue_free()
	_hide_lantern_for(d, 19.83)
	chapel.open_doors()
	var in_nave := func(x: float, y: float, z: float) -> Vector3: return chapel.to_global(Vector3(x, y, z))
	var coat: Vector3 = in_nave.call(Chapel.COAT.x, Chapel.COAT.y + 1.2, Chapel.COAT.z + 0.15)
	var bp: Vector3 = (chapel.get_node("Hymnal") as Node3D).global_position
	var mara := _spawn_street_mara(in_nave.call(0.9, 0, -11.6), coat, "Idle_Torch")
	mara.global_position.y = chapel.to_global(Vector3(0, Chapel.FLOOR, 0)).y
	d.shot(4.8, in_nave.call(0.35, 1.9, -2.2), in_nave.call(0, 1.7, -14.0), in_nave.call(0.2, 1.8, -5.6), in_nave.call(0, 1.6, -15.0), 52.0, 46.0)
	d.shot(5.0, bp + Vector3(0.35, 0.65, 0.95), bp + Vector3(0, 0.05, 0), bp + Vector3(0.15, 0.55, 0.65), bp, 40.0, 34.0)
	d.shot(4.8, [mara, Vector3(1.2, 1.6, -1.8)], [mara, Vector3(0, 1.45, 0)], [mara, Vector3(0.85, 1.6, -1.4)], [mara, Vector3(0, 1.5, 0)], 32.0, 28.0)
	d.shot(5.23, coat + Vector3(0.72, 0.3, 1.3), coat + Vector3(0.0, -0.1, 0), coat + Vector3(0.45, 0.28, 1.05), coat + Vector3(0.0, 0.12, 0), 58.0, 50.0)
	d.sound(14.8, BELL_TOLL_SFX, 0.6, -10.0)
	d.on_cleanup(func() -> void:
		if is_instance_valid(mara):
			mara.queue_free())


## Eli's lantern would light whoever stands near him in a cutscene: put it out for the shot.
## Restored via on_cleanup so skipping or retiming never leaves it stuck off.
func _hide_lantern_for(d: CineDirector, _length: float) -> void:
	var lamp := player.get_node_or_null("Eli's lantern") as Light3D
	if lamp == null:
		return
	lamp.visible = false
	d.on_cleanup(func() -> void:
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
	marshal.bled.connect(_on_boss_bled)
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
		var d := _cine_start("cantor_reveal")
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
	_set_music_track(CHOIR_MUSIC_PATH, CINDER_REST_MUSIC_PATH)
	_set_objective(ch5.objective_text())
	hud.show_message("Every few breaths he strikes the fork. Stay out of the ring when it sounds.", 4.5)


func _stage_cantor_reveal(d: CineDirector) -> void:
	_hide_lantern_for(d, 20.95)
	var c: Node3D = marshal
	c.set("scripted", true)
	c.call("play_anim", "idle")
	var f := Chapter5.FRAME_SPOT
	var summoned := [false]
	var do_summon := func() -> void:
		if summoned[0]:
			return
		summoned[0] = true
		ch5.summon_dead(5)
		for e in _live_husks():
			e.set_active(false)
	d.shot(6.0, f + Vector3(-5.5, 1.4, 9.0), f + Vector3(0, 1.8, -2.5), f + Vector3(-3.0, 1.6, 6.0), f + Vector3(0, 1.8, -2.5), 40.0, 34.0)
	d.shot(5.1, [c, Vector3(1.4, 1.7, 4.6)], [c, Vector3(0, 1.6, 0)], [c, Vector3(1.0, 1.7, 3.8)], [c, Vector3(0, 1.65, 0)], 34.0, 30.0)
	d.shot(4.75, [c, Vector3(-3.2, 2.6, -5.0)], [c, Vector3(0, 1.2, 0)], [c, Vector3(-4.2, 3.2, -6.5)], [c, Vector3(0, 1.0, 0)], 44.0, 48.0)
	d.shot(5.1, [c, Vector3(-1.4, 1.6, 4.8)], [c, Vector3(0, 1.7, 0)], [c, Vector3(-1.0, 1.65, 4.0)], [c, Vector3(0, 1.7, 0)], 34.0, 30.0)
	d.beat(5.2, func() -> void:
		if is_instance_valid(c):
			c.call("play_anim", "taunt", 1.0, true))
	d.beat(11.4, func() -> void:
		if is_instance_valid(c):
			c.call("play_anim", "summon", 0.9, true)
		do_summon.call())
	d.on_cleanup(do_summon)
	d.sound(11.3, BELL_TOLL_SFX, 3.2, -4.0)
	d.shake(11.4, 0.5)


## Chapter V intro, 22.69 s: from the chapel shadow, the procession passes with lanterns.
func _stage_choir_intro(d: CineDirector) -> void:
	_hide_lantern_for(d, 22.69)
	var mara: Node3D = ch5.mara
	var walker: Node3D = ch5.patrol[3].e
	d.shot(6.4, Vector3(-3.4, 1.5, -25.5), Vector3(0.0, 1.4, -6.0), Vector3(-2.6, 1.45, -24.0), Vector3(0.4, 1.4, -4.0), 38.0, 34.0)
	d.shot(5.6, [walker, Vector3(1.6, 1.4, 3.2)], [walker, Vector3(0, 1.5, 0)], [walker, Vector3(1.0, 1.5, 2.2)], [walker, Vector3(0, 1.55, 0)], 34.0, 30.0)
	d.shot(5.2, [mara, Vector3(1.2, 1.6, -1.8)], [mara, Vector3(0, 1.45, 0)], [mara, Vector3(0.85, 1.6, -1.4)], [mara, Vector3(0, 1.5, 0)], 32.0, 28.0)
	d.shot(5.49, Vector3(0.0, 7.5, -20.0), Vector3(0.0, 0.5, 6.0), Vector3(0.0, 9.0, -14.0), Vector3(0.0, 0.5, 12.0), 46.0, 50.0)


func _finish_chapter5() -> void:
	_end_play()
	game_won = true
	Game.save_progress(6 if Game.CHAPTERS.size() >= 6 else 5, Game.CHAPTERS.size() < 6)
	await Game.fade_to(1.0, 1.2)
	if Game.has_cutscene("choir_roll"):
		var d := _cine_start("choir_roll")
		_stage_choir_roll(d)
		await _play_cine("choir_roll", d)
		await Game.fade_to(1.0, 1.2)
		_cine_finish()
	Game.busy = false
	if Game.CHAPTERS.size() >= 6:
		Game.start_chapter(6, true)
	else:
		Game.goto_main_menu()


## Chapter V ending, 20.45 s: Mara reads the roll by the fork's glow at the bell frame.
func _stage_choir_roll(d: CineDirector) -> void:
	_hide_lantern_for(d, 20.45)
	for e in _live_husks():
		e.queue_free()
	var f := Chapter5.FRAME_SPOT
	var mara := _spawn_street_mara(f + Vector3(-1.2, 0.0, 2.0), f + Vector3(1.0, 0, -1.0), "Idle_Torch")
	d.shot(5.4, f + Vector3(3.6, 1.7, 6.5), f + Vector3(-0.6, 1.2, 1.2), f + Vector3(2.2, 1.6, 4.4), f + Vector3(-0.8, 1.2, 1.6), 38.0, 34.0)
	d.shot(5.4, [mara, Vector3(1.2, 1.6, -1.8)], [mara, Vector3(0, 1.45, 0)], [mara, Vector3(0.85, 1.6, -1.4)], [mara, Vector3(0, 1.5, 0)], 32.0, 28.0)
	d.shot(4.8, f + Vector3(0.0, 2.2, 3.0), f + Vector3(0, 3.2, -6.0), f + Vector3(0.0, 2.6, 2.0), f + Vector3(0, 6.0, -8.0), 40.0, 36.0)
	d.shot(4.85, Vector3(0.0, 4.0, 22.0), Vector3(0.0, 6.0, 32.0), Vector3(0.0, 3.2, 20.0), Vector3(0.0, 9.0, 36.0), 42.0, 40.0)
	d.sound(15.2, BELL_TOLL_SFX, 0.6, -10.0)
	d.on_cleanup(func() -> void:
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
## Someone standing about takes up room.
func _stand_solid(who: Node3D) -> void:
	var b := StaticBody3D.new()
	b.name = "Standing flesh"
	var cs := CollisionShape3D.new()
	var cap := CapsuleShape3D.new()
	cap.radius = 0.24
	cap.height = 1.6
	cs.shape = cap
	cs.position.y = 0.8
	b.add_child(cs)
	who.add_child(b)
	who.visibility_changed.connect(func() -> void: cs.set_deferred("disabled", not who.is_visible_in_tree()))


func _spawn_street_mara(at: Vector3, face: Vector3, anim := "Idle_Talking") -> Node3D:
	var root := Node3D.new()
	root.name = "Mara (street)"
	level_root.add_child(root)
	root.global_position = _ground_at(at)
	# A scene brings its own Mara: the one waiting in the chapter steps out of sight meanwhile.
	if _cine_running:
		for other in get_tree().get_nodes_in_group("mara"):
			if (other as Node3D).visible:
				other.visible = false
				root.tree_exited.connect(func() -> void:
					if is_instance_valid(other):
						other.visible = true)
	else:
		_stand_solid(root)
	root.add_to_group("mara")
	var model := ActorRig.load_character(MARA, 1.66)
	root.add_child(model)
	if ActorRig.retarget_cached("res://assets/anim/ual1.glb", anim, model, MARA, "talk"):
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


## Chapter III intro, 35.03 s: Main Street with every lamp out, the dead standing in it, the one
## lit window of the telegraph office, the dark fire posts, and Mara sending Eli on.
func _stage_lights_intro(d: CineDirector) -> void:
	_spawn_husks()
	var eli := Vector3(0.6, 0.0, 19.0)
	var mara := _spawn_street_mara(Vector3(-0.9, 0.0, 18.2), eli + Vector3(0, 0, -6))
	var window := Vector3(-12.0, 4.6, 2.0)
	var f0: Vector3 = Chapter3.FIRES[0]
	# 1: high over the dark street, sinking toward it.
	d.shot(9.5, Vector3(9, 14, 34), Vector3(0, 1.5, -8), Vector3(4, 6.5, 26), Vector3(0, 1.4, -12), 40.0, 36.0)
	# 2: up at the lit telegraph window, a voice from the balcony.
	d.shot(4.8, window + Vector3(7.0, -3.2, 5.0), window, window + Vector3(6.0, -3.0, 3.6), window + Vector3(0, 0.2, 0), 34.0, 30.0)
	# 3: slow dolly up the middle of the street past the first fire post and the dead.
	d.shot(13.8, Vector3(0.4, 1.4, 16.0), f0 + Vector3(0, 2.0, -6.0), Vector3(-0.6, 1.6, 9.5), Vector3(0.5, 1.6, -14.0), 38.0, 34.0)
	# 4: Mara, close.
	d.shot(6.93, [mara, Vector3(0.9, 1.55, -1.25)], [mara, Vector3(0, 1.52, 0)], [mara, Vector3(0.6, 1.55, -1.0)], [mara, Vector3(0, 1.54, 0)], 30.0, 27.0)
	d.sound(0.4, BELL_TOLL_SFX, 0.8, -14.0)
	d.on_cleanup(func() -> void:
		if is_instance_valid(mara):
			mara.queue_free())


## Chapter III ending, 19.55 s: knocks under the nave, the slab sinking and grinding back, the
## stair going down into the dark, and the first torch catching by itself.
func _stage_crypt(d: CineDirector) -> void:
	for e in _live_husks():
		e.queue_free()
	var c := chapel.to_global(Vector3(0.0, Chapel.FLOOR, -9.75))
	chapel.open_doors()
	var mara := _spawn_street_mara(c + Vector3(-1.75, 0.0, 1.0), c, "Idle")
	mara.global_position.y = c.y
	d.shot(4.4, c + Vector3(0.75, 1.75, 6.4), c + Vector3(-0.2, 1.1, -4.0), c + Vector3(0.6, 1.7, 5.0), c + Vector3(-0.1, 0.6, -2.0), 50.0, 46.0)
	for t in [0.7, 1.3, 1.9]:
		d.sound(t, DEEP_KNOCK_SFX, 1.0, -2.0)
		d.shake(t, 0.35)
		d.beat(t, func() -> void:
			_dust_puff(c + Vector3(0.7, 0.05, -0.6), 0.2)
			_dust_puff(c + Vector3(-0.7, 0.05, 0.9), 0.2))
	d.shot(6.6, c + Vector3(1.05, 0.95, 3.1), c + Vector3(-0.1, 0.0, -0.4), c + Vector3(0.85, 1.5, 2.9), c + Vector3(0, -0.5, -0.4), 52.0, 48.0)
	d.beat(4.5, chapel.open_slab.bind(6.0))
	d.sound(4.5, load("res://audio/sfx/slab_grind.ogg") if ResourceLoader.exists("res://audio/sfx/slab_grind.ogg") else BOSS_GRIND_SFX, 1.0 if ResourceLoader.exists("res://audio/sfx/slab_grind.ogg") else 0.7, 0.0)
	d.shake(5.7, 0.3)
	d.shot(4.2, c + Vector3(0.0, 2.3, 2.9), c + Vector3(0, -1.4, -1.6), c + Vector3(0.0, 1.5, 1.7), c + Vector3(0, -2.4, -2.6), 52.0, 48.0)
	d.beat(12.6, func() -> void: chapel._ignite(chapel._torches[8]))
	d.shot(4.35, [mara, Vector3(1.0, 1.6, -1.6)], [mara, Vector3(0, 1.45, 0)], [mara, Vector3(0.75, 1.6, -1.25)], [mara, Vector3(0, 1.5, 0)], 34.0, 30.0)
	d.sound(16.4, DEEP_KNOCK_SFX, 0.8, -1.0)
	d.shake(16.4, 0.5)
	d.on_cleanup(func() -> void:
		if is_instance_valid(mara):
			mara.queue_free())


## The seal goes in, the slab grinds back, and the way down is there to be walked.
func _open_crypt() -> void:
	if ch3.crypt_open:
		return
	ch3.crypt_open = true
	player.set_active(false)
	hud.visible = false
	await Game.fade_to(1.0, 0.6)
	if Game.has_cutscene("crypt_opens"):
		var d := _cine_start("crypt_opens")
		_stage_crypt(d)
		await _play_cine("crypt_opens", d)
		await Game.fade_to(1.0, 0.5)
		_cine_finish()
	chapel.open_slab(0.0)
	player.global_position = chapel.to_global(Vector3(0.0, Chapel.FLOOR + 0.05, -7.2))
	player.reset_view()
	player.rotation.y = 0.0
	Game.busy = false
	Game.fade_to(0.0, 0.8)
	if not game_started:
		return
	hud.visible = true
	player.set_active(true)
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
	_set_ambience_track(MINE_AMBIENCE_PATH)
	_fade_out_music(3.0)
	_set_objective("Go down into the crypt")


func _go_under() -> void:
	if game_won or climbs.through_crypt_gate(_go_under):
		return
	game_won = true
	_end_play()
	Game.save_progress(4)
	chapel.open_gate()
	await Game.fade_to(1.0, 1.5)
	Game.busy = false
	Game.start_chapter(4, true)


## Doors, rope and the locked gate: what a hand can do at the chapel when nothing bigger is offered.
func _chapel_use() -> Array:
	var at: Vector3 = player.global_position
	if chapel.at_doors(at):
		if chapel.locked != "" and not (chapter == 4 and ch4.stage >= 3):
			return ["Try the chapel doors", func() -> void:
				play_sfx_at(DEEP_KNOCK_SFX, chapel.to_global(Vector3(0, 1.4, 0)), -10.0, 1.8)
				hud.show_message(chapel.locked, 3.5)]
		return ["Open the chapel doors", chapel.open_doors]
	if chapel.at_rope(at) and chapel.bell.amplitude() < 0.4:
		if chapter == 1 and not ch1_ride_to_mine:
			if marshal.dead and siege_state >= SIEGE_DONE:
				return []
			return ["Take hold of the bell rope", func() -> void: hud.show_message("Not with the dead still standing in the street.", 3.0)]
		return ["Pull the bell rope", chapel.pull]
	if chapter == 6 and chapel.at_gate(at):
		return ["Try the door to Cinder Rest", func() -> void: hud.show_message("Barred from the other side. Somebody down there doesn't want company.", 3.5)]
	return []


func _take_ammo(index: int) -> void:
	if ammo_cache_taken[index]:
		return
	play_sfx_at(AMMO_PICKUP_SFX, ammo_cache_positions[index] + Vector3(0, 1, 0), -2.0)
	var found: int = player.find_cartridges(int(HorseGear.stat("box", 12.0)))
	_hide_ammo(index)
	# A box of cartridges comes out of the crate; the crate stays where it stood.
	var at: Vector3 = ammo_cache_positions[index] + Vector3(0, 0.45, 0)
	var box := PropKit.place(self, "cartridge_box", at, player.rotation.y, PropKit.COMBAT)
	player.hero.take(box)
	box.queue_free()
	hud.show_message("%d rounds recovered." % found, 2.0)


func _hide_ammo(index: int) -> void:
	ammo_cache_taken[index] = true
	var cache := level_root.get_node_or_null("Ammo cache %d" % (index + 1))
	if cache:
		cache.remove_from_group("ammo_cache")
		for l in cache.find_children("*", "Light3D", true, false):
			(l as Light3D).visible = false

func _end_play() -> void:
	game_started = false
	player.set_active(false)
	marshal.set_active(false)
	hud.visible = false
	Input.mouse_mode = Input.MOUSE_MODE_HIDDEN

func _ring_bell() -> void:
	chapel.pull()
	player.set_active(false)
	siege_state = SIEGE_DONE + 1
	await get_tree().create_timer(3.4, false).timeout
	_end_play()
	UISound.play("start", 0.0)
	Game.save_progress(2)
	await Game.fade_to(1.0, 1.2)
	if Game.has_cutscene("bell_rung"):
		var d := _cine_start("bell_rung")
		_stage_bell_rung(d)
		await _play_cine("bell_rung", d)
		await Game.fade_to(1.0, 0.9)
		_cine_finish()
	if OS.has_environment("ASHBELL_FAST_CH1") or not Frontier.enabled:
		Game.busy = false
		Game.start_chapter(2, true)
		return
	ch1_ride_to_mine = true
	game_started = true
	game_won = false
	hud.visible = true
	player.set_active(true)
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
	_set_music_track(TOWN_MUSIC_PATH, TITLE_MUSIC_PATH)
	_set_objective("Ride north-east to the Tolland Silver Mine")
	hud.show_message("Press [H] to whistle for your horse  ·  [J] for Map", 5.5)
	Game.busy = false
	Game.fade_to(0.0, 0.9)


func _enter_tolland_mine() -> void:
	if not ch1_ride_to_mine or game_won or climbs.into_the_adit(_enter_tolland_mine):
		return
	ch1_ride_to_mine = false
	_end_play()
	game_won = true
	await Game.fade_to(1.0, 0.9)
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
	var models := [ENEMY_SCRIPT.DROVER, ENEMY_SCRIPT.MINER, ENEMY_SCRIPT.OUTLAW]
	var e = ENEMY_SCRIPT.new()
	e.name = "Husk%d" % i
	e.set("archetype", "husk")
	e.set("husk_model", models[i % models.size()])
	# The opening street is all shamblers; after that some run and some remember how to shoot.
	if chapter != 1 or i >= 40:
		e.set("variant", "gunhand" if i % 4 == 3 else ("runner" if i % 5 == 2 else ""))
		if i % 4 == 3:
			e.set("husk_model", ENEMY_SCRIPT.OUTLAW)
	add_child(e)
	e.global_position = _ground_at(Nav.reach(get_world_3d(), pt, player.global_position))
	e.rotation.y = randf() * TAU
	e.setup(player)
	e.set_active(false)
	if chapter == 7:
		e.collision_mask |= 2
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
		elif not e.active and not e.has_meta("rising") and (e.has_meta("hunting") or e.health < e.max_health or player.global_position.distance_to(e.global_position) < 17.0):
			e.set_active(true)
		if e.active and not e.has_meta("hunting"):
			e.set_meta("hunting", true)      # one that has seen him is only held up by a scene, however far off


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
	get_tree().create_timer(2.5, false).timeout.connect(func() -> void:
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
	if winter and winter.singing:
		return
	if combat_music_started or (siege_state >= 1 and siege_state < SIEGE_DONE):
		return
	_pack_tick += delta
	if _pack_tick < 0.3:
		return
	var step := _pack_tick
	_pack_tick = 0.0
	var hunting := 0
	for e in _live_husks():
		if e.get("active") and player.global_position.distance_squared_to(e.global_position) < 324.0:
			hunting += 1
	if side_jobs:
		hunting += side_jobs.live_hunting(player.global_position)
	var explore: String = LATE_MUSIC[chapter] if chapter >= 8 else NUMBER_NINE_MUSIC_PATH if chapter == 7 else TOWN_MUSIC_PATH if chapter == 1 or chapter == 3 else (CONFESSION_MUSIC_PATH if chapter == 6 else (CINDER_REST_MUSIC_PATH if chapter == 4 or chapter == 5 else MINE_MUSIC_PATH))
	if hunting >= 2:
		_pack_calm = 0.0
		_set_music_track(HUSK_COMBAT_MUSIC_PATH, explore)
	elif active_music_path == HUSK_COMBAT_MUSIC_PATH:
		_pack_calm += step
		if _pack_calm > 6.0:
			_set_music_track(explore, TITLE_MUSIC_PATH)

## One-shot positional sound that frees itself when done.
func play_sfx_at(stream: AudioStream, pos: Vector3, db := 0.0, pitch := 1.0, unit := 10.0) -> void:
	if stream == null:
		return
	var a := AudioStreamPlayer3D.new()
	if stream is AudioStreamWAV:
		var dup := stream.duplicate() as AudioStreamWAV
		dup.loop_mode = AudioStreamWAV.LOOP_DISABLED
		a.stream = dup
	else:
		a.stream = stream
	a.bus = "SFX"
	a.volume_db = minf(db, -1.0)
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
	var src := LANTERN_FIRE_SFX.duplicate() as AudioStreamWAV if LANTERN_FIRE_SFX is AudioStreamWAV else LANTERN_FIRE_SFX
	if src is AudioStreamWAV:
		var w := src as AudioStreamWAV
		w.loop_mode = AudioStreamWAV.LOOP_FORWARD
		w.loop_begin = 0
		w.loop_end = int(w.get_length() * w.mix_rate)
	a.stream = src
	a.bus = "Ambience"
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
	e.set_meta("rising", true)       # not to be woken half out of the ground
	var tw := e.create_tween()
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
			e.create_tween().tween_property(e, "global_position", final, 1.5).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
			t = 1.5
		get_tree().create_timer(t * 0.85, false).timeout.connect(func() -> void:
			if is_instance_valid(e):
				e.remove_meta("rising")
				if not e.dead and not _reveal_running and not _cine_running and game_started:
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
	hill.set_meta("kit", "boot_hill")     # nothing here moves: DrawBudget joins it by material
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
	var spade := PropKit.scan(hill, "rusted_spade_01", pit + Vector3(1.05, 0.28, 0.55), 0.5, 1.0)
	spade.rotation = Vector3(0.0, 0.5, -0.38)
	kit.free()
	_add_lantern(c + Vector3(-1.6, 1.8, 7.25))


# ------------------------------------------------------------------ in-engine cutscenes

var _director: CineDirector
var _cine_running := false

func _cine_start(id: String = "") -> CineDirector:
	_cine_running = true
	if id != "" and Game._cutscenes.get(id, {}).has("music"):
		_fade_out_music(0.6)
	_director = CineDirector.new()
	_director.name = "CineDirector"
	add_child(_director)
	player.gun_root.visible = false
	for e in _live_husks():
		e.set_active(false)
	return _director


func _play_cine(id: String, d: CineDirector) -> void:
	# Sync CutscenePlayer length to the staged CineDirector timeline.
	if Game._cutscenes.has(id) and bool(Game._cutscenes[id].get("live", false)) and d.length() > 0.0:
		Game._cutscenes[id]["length"] = d.length()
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


func _dust_puff(at: Vector3, bright := 1.0) -> void:
	if _dust_puff_quad == null:
		_dust_puff_mat = StandardMaterial3D.new()
		_dust_puff_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		_dust_puff_mat.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
		_dust_puff_mat.vertex_color_use_as_albedo = true
		_dust_puff_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		_dust_puff_mat.albedo_texture = Vfx.soft_tex()
		_dust_puff_quad = QuadMesh.new()
		_dust_puff_quad.size = Vector2(0.35, 0.35)
		_dust_puff_quad.material = _dust_puff_mat
		_dust_puff_pm = ParticleProcessMaterial.new()
		_dust_puff_pm.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_SPHERE
		_dust_puff_pm.emission_sphere_radius = 0.6
		_dust_puff_pm.direction = Vector3(0, 1, 0)
		_dust_puff_pm.spread = 60.0
		_dust_puff_pm.initial_velocity_min = 0.3
		_dust_puff_pm.initial_velocity_max = 1.1
		_dust_puff_pm.gravity = Vector3(0, -0.4, 0)
		_dust_puff_pm.damping_min = 0.8
		_dust_puff_pm.damping_max = 1.6
		_dust_puff_pm.scale_min = 0.6
		_dust_puff_pm.scale_max = 1.6
		var g := Gradient.new()
		g.set_color(0, Color(0.72, 0.58, 0.44, 0.0))
		g.set_color(1, Color(0.70, 0.56, 0.42, 0.0))
		g.add_point(0.12, Color(0.74, 0.60, 0.46, 0.55))
		var gt := GradientTexture1D.new()
		gt.gradient = g
		_dust_puff_pm.color_ramp = gt
	var p := GPUParticles3D.new()
	p.amount = 22
	p.lifetime = 1.6
	p.one_shot = true
	p.explosiveness = 0.95
	p.local_coords = false
	p.draw_pass_1 = _dust_puff_quad
	if bright < 1.0:      # unlit smoke would glow in a dark room
		var dim := _dust_puff_mat.duplicate() as StandardMaterial3D
		dim.albedo_color = Color(bright, bright, bright, 0.55)
		p.material_override = dim
	p.process_material = _dust_puff_pm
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


## Prologue, 26.71 s: the road into Red Hollow at dusk, the dead standing in the street,
## the bell that rang on its own, and one of them lifting its head.
func _stage_prologue(d: CineDirector) -> void:
	_spawn_husks()
	var live := _live_husks()
	var b := bell_position
	d.shot(7.2, Vector3(16, 15, 64), Vector3(0, 4, -10), Vector3(7, 6, 40), Vector3(0, 2.5, -22), 38.0, 34.0)
	d.shot(6.4, Vector3(1.8, 0.55, 15), Vector3(0.3, 1.3, -20), Vector3(1.3, 0.75, 3), Vector3(0, 1.6, -29), 42.0, 40.0)
	var up := b + Vector3(0, Chapel.BELL_Y - 0.8, 0)
	d.shot(6.2, up + Vector3(3.6, -2.0, 7.4), up, up + Vector3(2.0, -0.4, 4.6), up + Vector3(0, 0.1, 0), 34.0, 28.0)
	_swing_bell(13.4, d, 3, 0.22, 1.0)
	var h: Node3D = null
	for e in live:
		if String(e.get("husk_model")).begins_with("western"):
			h = e
	if h == null and not live.is_empty():
		h = live[0]
	if h:
		var cam_at := h.global_position + Vector3(0.9, 0.0, 1.6)
		d.beat(19.6, func() -> void: if is_instance_valid(h): _face(h, cam_at))
		d.shot(6.91, [h, Vector3(1.1, 1.35, 2.2)], [h, Vector3(0, 1.62, 0)], [h, Vector3(0.75, 1.5, 1.35)], [h, Vector3(0, 1.66, 0)], 30.0, 27.0)
	else:
		d.shot(6.91, Vector3(0, 2, 10), Vector3(0, 1.5, -20), Vector3(0, 1.8, 14), Vector3(0, 1.5, -20), 40.0)


## Bell rung, 17.0 s: the bell tolls hard, every husk in the street folds to ash,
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
	var up := b + Vector3(0, Chapel.BELL_Y, 0)
	d.shot(5.2, up + Vector3(-1.3, -1.3, 1.1), up + Vector3(0.1, -0.7, 0.0), up + Vector3(-1.35, -1.1, 0.5), up + Vector3(0.05, -0.75, 0), 74.0, 66.0)
	_swing_bell(0.0, d, 3, 0.34, 0.97)
	d.shot(5.8, Vector3(0.4, 4.5, -20), Vector3(0, 1.0, 8), Vector3(0.2, 3.6, -14), Vector3(0, 1.0, 10), 48.0, 46.0)
	var k := 0
	for e in live:
		d.beat(5.6 + k * 0.38, func() -> void:
			if is_instance_valid(e) and not e.dead:
				e.call("_die"))
		k += 1
	d.on_cleanup(func() -> void:
		for e in live:
			if is_instance_valid(e) and not e.dead:
				e.call("_die"))
	# The street in front of the chapel steps, at boot height: dust jumps on each knock.
	var g := Vector3(0.8, 0.0, -24.0)
	d.shot(6.0, g + Vector3(1.4, 0.32, 2.4), g + Vector3(0, 0.05, 0), g + Vector3(0.8, 0.22, 1.5), g + Vector3(0, 0.0, 0), 38.0, 32.0)
	for t in [11.6, 12.25, 12.9]:
		d.sound(t, DEEP_KNOCK_SFX, 1.0, -2.0)
		d.shake(t, 0.32)
		d.beat(t, func() -> void: _dust_puff(g))


## Chapter II, 8.3 s: down the drift past the lanterns, then low along the rails.
func _stage_descent(d: CineDirector) -> void:
	_spawn_husks()
	d.shot(4.8, Vector3(0, 3.0, 23), Vector3(0, 1.6, 0), Vector3(0.7, 1.7, 11), Vector3(0, 1.4, -25), 44.0, 40.0)
	d.shot(3.5, Vector3(0.35, 0.4, 7), Vector3(0, 1.0, -46), Vector3(0.3, 0.5, -1), Vector3(0, 1.1, -46), 36.0, 36.0)


## Ending, 22.8 s: Mara out of the cage, the mark of the bell, and the pull back down the drift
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
		d.beat(1.2, func() -> void:
			if is_instance_valid(mara_actor):
				create_tween().tween_property(mara_actor, "rotation:y", start_yaw + delta_yaw, 1.6).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT))
	d.shot(6.2, eli + Vector3(0.45, 1.62, 0.3), m + Vector3(0, 1.5, 0), eli + Vector3(0.35, 1.6, -0.4), m + Vector3(0, 1.52, 0), 40.0, 36.0)
	d.shot(7.8, m + Vector3(0.55, 1.55, 1.15), m + Vector3(0, 1.53, 0), m + Vector3(0.25, 1.55, 0.95), m + Vector3(0, 1.55, 0), 30.0, 28.0)
	d.shot(8.8, m + Vector3(0.2, 1.7, 3.0), m + Vector3(0, 1.4, 0), m + Vector3(0, 2.4, 22), m + Vector3(0, 1.3, 0), 34.0, 30.0)
	d.sound(16.2, BELL_TOLL_SFX, 0.55, -2.0)
	d.shake(16.2, 0.3)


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
	marshal.bled.connect(_on_boss_bled)
	marshal.set_active(false)
	player.global_position = Vector3(0.0, 0.0, 18.0)
	player.reset_view()
	_set_ambience_track(MINE_AMBIENCE_PATH)

func _rescue_mara() -> void:
	if player.body.busy():
		return
	climbs.throw_cage_lever(_lift_mara)


func _lift_mara() -> void:
	_end_play()
	game_won = true
	Game.save_progress(3)
	_set_ambience_track("")
	await climbs.raise_cage(mara_actor)
	await Game.fade_to(1.0, 1.4)
	if is_instance_valid(mara_actor):
		mara_actor.position = Vector3(1.0, 0.0, mine_cage_position.z + 2.5)
	if Game.has_cutscene("ending"):
		var d := _cine_start("ending")
		_stage_ending(d)
		await _play_cine("ending", d)
		await Game.fade_to(1.0, 1.2)
		_cine_finish()
	Game.busy = false
	Game.start_chapter(3, true)

## Long fights stay fair: each third of a boss's strength knocks a few cartridges loose.
func _on_boss_bled(at: Vector3) -> void:
	var side := (player.global_position - at).normalized().rotated(Vector3.UP, 1.2) * 2.4
	Pickup.drop(self, "cartridges", _ground_at(Nav.snap(get_world_3d(), at + Vector3(side.x, 0.0, side.z))), 6)
	hud.show_message("Cartridges shake loose from his coat.", 2.6)

func _on_marshal_died() -> void:
	combat_music_started = false
	if ColtKit.BOSS_PARTS.has(chapter):
		_found_part(ColtKit.BOSS_PARTS[chapter])
	if chapter == 1:
		_set_music_track(TOWN_MUSIC_PATH, TITLE_MUSIC_PATH)
		_set_objective("Reach the chapel and ring the Ash Bell")
		hud.show_message("The Marshal falls. The chapel door stands open.", 4.0)
		get_tree().create_timer(4.5, false).timeout.connect(func(): eli_says("eli_chapel", true))
		siege_state = 0
	elif chapter == 4:
		ch4.deacon_down()
	elif chapter == 5:
		ch5.cantor_down()
	elif chapter == 6:
		ch6.precentor_down()
	elif chapter == 7:
		ch7.conductor_down()
	elif late:
		late.boss_down()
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

## A Colt part nobody sells: his now, and the bench in Red Hollow will fit it.
func _found_part(p: Array, wait := 7.0) -> void:
	if not ColtKit.give(p[0], p[1]):
		return
	var o := ColtKit.option(p[0], p[1])
	await get_tree().create_timer(wait, false).timeout
	UISound.play("objective", -4.0)
	hud.show_message("%s: %s. Wren can fit it." % [ColtKit.SLOT_NAMES[p[0]], o.name], 5.0)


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
		hud.set_drum(player.hero.drum())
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
	_fade_out_music(1.5)
	var death := PAUSE_SCRIPT.new()
	death.mode = "death"
	death.chapter = chapter
	death.death_title = {1: "Dust takes the living", 2: "The mine claims you", 3: "The lamps go out", 4: "The Choir sings you down", 5: "Out of time", 6: "The hymn takes Red Hollow", 7: "Number Nine runs on", 8: "The furnace takes what it is given", 9: "Saltwell keeps its guests", 10: "The Bell keeps you too"}.get(chapter, "")
	death.death_text = {1: "The Cinder Marshal's shadow crosses your last view of Red Hollow. The Ash Bell keeps ringing.",
		2: "The Bell-Wraith's lamp goes dark. Somewhere beyond the cage, Mara calls your name.",
		3: "Up on Boot Hill a spade keeps working. In the telegraph office, fourteen people wait for a light that doesn't come.",
		4: "Ash settles on your coat like it settled on everyone else in Cinder Rest. At the foot of the stair, Mara's lantern waits.",
		5: "The hymn goes on without you. Somewhere in the dark, a fork of bell metal keeps the time.",
		6: "The arc lamps hiss in the empty street. On the chapel steps, the Choir sings over their old brother.",
		7: "The trestle at Coffin Creek lets go, as it does every night. In the telegraph office, Wren counts the cars going past the window.",
		8: "The blast roars up the stack, the way it has for every man who ever fell in. Outside the gate, Mara waits with the horse.",
		9: "The lamps come on along Main Street. There is a new name in the hotel register, and the ink is still wet.",
		10: "The note goes out through the salt and comes back again. Somewhere above, it is nearly midnight."}.get(chapter, "")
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
	marshal.bled.connect(_on_boss_bled)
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
	var near_feeder := ch6.feeder_in_reach(player.global_position)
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
	elif near_feeder:
		key = "E"
		prompt = "Throw the main telegraph feeder"
		if Input.is_action_just_pressed("interact"):
			ch6.throw_feeder()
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
	if _cine_running or ch6.sandoval.health <= 0:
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
	_set_music_track(CONFESSION_MUSIC_PATH, CHOIR_MUSIC_PATH)
	_set_objective(ch6.objective_text())
	hud.show_message("He sends his torch-bearers for the Father. Keep them off the steps.", 4.5)


func _stage_precentor_reveal(d: CineDirector) -> void:
	_hide_lantern_for(d, 17.3)
	var c: Node3D = marshal
	c.set("scripted", true)
	c.call("play_anim", "walk")
	var walk_end := _ground_at(Chapter6.PRECENTOR_POS + Vector3(0, 0, -6.0))
	var tw := c.create_tween()
	tw.tween_property(c, "global_position", walk_end, 5.5)
	tw.tween_callback(func() -> void:
		if is_instance_valid(c):
			c.call("play_anim", "idle"))
	var summoned := [false]
	var do_summon := func() -> void:
		if summoned[0]:
			return
		summoned[0] = true
		ch6.summon_choir(4)
		for e in _live_husks():
			e.set_active(false)
	# 0-5.5 the Precentor walks out of the hymn, 5.5-9.0 Sandoval answers,
	# 9.0-13.6 the Precentor close (his threat), 13.6-17.3 wide as the Choir answers.
	d.shot(5.5, Vector3(-2.2, 2.3, 3.0), Chapter6.PRECENTOR_POS + Vector3(0, 1.6, -3.0), Vector3(-1.5, 2.0, 6.0), Chapter6.PRECENTOR_POS + Vector3(0, 1.6, -5.0), 40.0, 34.0)
	d.shot(3.5, [ch6.sandoval, Vector3(-1.2, 1.6, 2.8)], [ch6.sandoval, Vector3(0, 1.5, 0)], [ch6.sandoval, Vector3(-0.9, 1.62, 2.3)], [ch6.sandoval, Vector3(0, 1.55, 0)], 34.0, 30.0)
	d.shot(4.6, [c, Vector3(1.4, 1.75, -4.2)], [c, Vector3(0, 1.7, 0)], [c, Vector3(1.0, 1.75, -3.4)], [c, Vector3(0, 1.72, 0)], 34.0, 29.0)
	d.shot(3.7, Vector3(-3.5, 3.0, -3.0), Chapter6.PRECENTOR_POS + Vector3(0, 1.4, -6.0), Vector3(-2.5, 3.6, -6.0), Chapter6.PRECENTOR_POS + Vector3(0, 1.2, -6.0), 46.0, 50.0)
	d.beat(10.0, func() -> void:
		if is_instance_valid(c):
			c.call("play_anim", "taunt", 1.0, true))
	d.beat(13.6, func() -> void:
		if is_instance_valid(c):
			c.call("play_anim", "summon", 0.9, true)
		do_summon.call())
	d.on_cleanup(func() -> void:
		if tw and tw.is_running():
			tw.kill()
		if is_instance_valid(c):
			c.global_position = walk_end
			c.call("play_anim", "idle")
		do_summon.call())
	d.sound(13.7, BELL_TOLL_SFX, 2.8, -6.0)
	d.shake(13.8, 0.4)


func _finish_chapter6() -> void:
	_end_play()
	game_won = true
	ch6.stage = 6
	Game.save_progress(7 if Game.CHAPTERS.size() >= 7 else 6, Game.CHAPTERS.size() < 7)
	_set_music_track(ENDING_MUSIC_PATH, TOWN_MUSIC_PATH)
	await Game.fade_to(1.0, 1.0)
	if Game.has_cutscene("confession_end"):
		var d := _cine_start("confession_end")
		_hide_lantern_for(d, 28.08)
		ch6.stage_ending(d)
		await _play_cine("confession_end", d)
		await Game.fade_to(1.0, 1.2)
		_cine_finish()
	Game.busy = false
	if Game.CHAPTERS.size() >= 7:
		Game.start_chapter(7, true)
	else:
		Game.goto_main_menu()


# ------------------------------------------------------------------ Chapter VII: Number Nine

var ch7: Chapter7
var ghost_train: GhostTrain


func _setup_chapter7() -> void:
	if marshal:
		remove_child(marshal)
		marshal.free()
	current_boss_title = "AMBROSE VAIL, CONDUCTOR OF NUMBER NINE"
	level_root = Node3D.new()
	level_root.name = "Number Nine level"
	add_child(level_root)
	ammo_cache_positions = [Vector3(1.15, 0.0, 57.0), Vector3(1.2, 0.0, 24.6), Vector3(1.2, 0.0, 0.9), Vector3(-1.25, 0.0, -20.6), Vector3(1.25, 0.0, -36.9)]
	ammo_cache_taken.clear()
	for _i in ammo_cache_positions.size():
		ammo_cache_taken.append(false)
	_build_ammo_caches()
	player.collision_mask |= 2
	player.set_snow(true)
	player.global_position = Chapter7.START
	player.rotation.y = PI
	player.reset_view()
	player.rotation.y = PI
	ch7 = Chapter7.new()
	add_child(ch7)
	ch7.setup(self)
	marshal = ENEMY_SCRIPT.new()
	marshal.name = "Conductor"
	marshal.set("archetype", "conductor")
	add_child(marshal)
	marshal.global_position = Chapter7.VAIL_AT
	marshal.setup(player)
	marshal.collision_mask |= 2
	marshal.died.connect(_on_marshal_died)
	marshal.bled.connect(_on_boss_bled)
	marshal.summon_requested.connect(ch7.summoned)
	marshal.cord_pulled.connect(ch7.cord_pulled)
	marshal.set_active(false)
	marshal.visible = false
	boss_revealed = true


func _chapter7_prompt() -> void:
	var key := ""
	var prompt := ""
	var spot := ch7.spot(player.global_position)
	var cache_near := -1
	for i in range(ammo_cache_positions.size()):
		if not ammo_cache_taken[i] and player.global_position.distance_to(ammo_cache_positions[i]) < 2.0:
			cache_near = i
	if not spot.is_empty():
		key = "E"
		prompt = spot.text
		if Input.is_action_just_pressed("interact"):
			(spot.do as Callable).call()
	elif cache_near >= 0:
		key = "E"
		prompt = "Take ammunition"
		if Input.is_action_just_pressed("interact"):
			_take_ammo(cache_near)
	elif not marshal.dead and bool(marshal.get("active")) and player.global_position.distance_to(marshal.global_position) < 4.2 and Settings.get_value("show_hints"):
		key = "Q"
		prompt = "Pistol-whip his swing aside"
	_discovery_prompt(key, prompt)


# ------------------------------------------------------------------ Chapters VIII to X

var late: LateChapter

## The bosses of the last three chapters: archetype, node name, the name over his strength.
const LATE_BOSS := {8: ["smelter", "THE SMELTER"], 9: ["mayor", "AMOS PELL, MAYOR OF SALTWELL"], 10: ["bellwright", "JOSIAH HARLAN, THE BELLWRIGHT"]}


func _setup_late() -> void:
	if marshal:
		remove_child(marshal)
		marshal.free()
	current_boss_title = LATE_BOSS[chapter][1]
	if chapter != 9:
		level_root = Node3D.new()
		level_root.name = "Level"
		add_child(level_root)
	late = {8: Chapter8, 9: Chapter9, 10: Chapter10}[chapter].new()
	add_child(late)
	late.setup(self)
	marshal = ENEMY_SCRIPT.new()
	marshal.name = LATE_BOSS[chapter][0].capitalize()
	marshal.set("archetype", LATE_BOSS[chapter][0])
	add_child(marshal)
	marshal.setup(player)
	marshal.died.connect(_on_marshal_died)
	marshal.bled.connect(_on_boss_bled)
	marshal.summon_requested.connect(late.summoned)
	marshal.set_active(false)
	marshal.visible = false
	marshal.process_mode = Node.PROCESS_MODE_PAUSABLE
	boss_revealed = true
	late.place_boss(marshal)


## Lays the cartridge boxes for a chapter that sets its own.
func set_caches(points: Array) -> void:
	ammo_cache_positions.assign(points)
	ammo_cache_taken.clear()
	for _i in points.size():
		ammo_cache_taken.append(false)
	_build_ammo_caches()


func _late_prompt() -> void:
	var key := ""
	var prompt := ""
	var spot := late.spot(player.global_position)
	var cache_near := -1
	for i in range(ammo_cache_positions.size()):
		if not ammo_cache_taken[i] and player.global_position.distance_to(ammo_cache_positions[i]) < 2.2:
			cache_near = i
	if not spot.is_empty():
		key = "E"
		prompt = spot.text
		if Input.is_action_just_pressed("interact"):
			(spot.do as Callable).call()
	elif cache_near >= 0:
		key = "E"
		prompt = "Take ammunition"
		if Input.is_action_just_pressed("interact"):
			_take_ammo(cache_near)
	elif not marshal.dead and bool(marshal.get("active")) and player.global_position.distance_to(marshal.global_position) < 4.2 and Settings.get_value("show_hints"):
		key = "Q"
		prompt = "Pistol-whip his swing aside"
	_discovery_prompt(key, prompt)
