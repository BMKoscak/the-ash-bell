extends Node
## Player options, saved to user://settings.cfg and applied live.

signal changed

const PATH := "user://settings.cfg"

## How hard the dead hit, how long they wind up, and how much brass is lying about. Tense is the game as designed.
const DIFFICULTY_NAMES := ["Story", "Tense", "Grim"]
const DIFFICULTY_TEXT := [
	"For the tale. Blows land softer and slower, and cartridges are easy to find.",
	"The way it was made. Every round counts and every blow hurts.",
	"The dead hit harder and strike sooner, and there is little brass to go round.",
]
const DAMAGE_TAKEN := [0.55, 1.0, 1.4]
const WINDUP := [1.3, 1.0, 0.86]
const CARTRIDGES := [1.5, 1.0, 0.7]

const QUALITY_NAMES := ["Low", "Medium", "High", "Ultra"]

var data := {
	"master": 0.9,
	"music": 0.75,
	"sfx": 0.9,
	"ambience": 0.8,
	"cinematic": 0.95,
	"voice": 1.0,
	"ui": 0.85,
	"mouse_sensitivity": 1.0,
	"invert_y": false,
	"pad_look": 1.0,
	"pad_assist": true,
	"pad_rumble": true,
	"fov": 80.0,
	"fullscreen": true,
	"vsync": true,
	"quality": 2,
	"render_scale": 1.0,
	"brightness": 1.0,
	"motion_blur": true,
	"film_grain": true,
	"head_bob": true,
	"subtitles": true,
	"subtitle_size": 1,
	"hud_size": 1,
	"show_hints": true,
	"difficulty": 1,
	"winter": 0,     # The Long Night: 0 by the calendar, 1 always, 2 never
}


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	load_settings()
	apply()


func get_value(key: String):
	return data.get(key)


## The value for the chosen difficulty out of one of the three-step tables above.
func by_difficulty(table: Array) -> float:
	return table[clampi(int(data.difficulty), 0, 2)]


func set_value(key: String, value) -> void:
	data[key] = value
	apply()
	changed.emit()


func load_settings() -> void:
	var cfg := ConfigFile.new()
	if cfg.load(PATH) != OK:
		return
	for k in data.keys():
		data[k] = cfg.get_value("options", k, data[k])


func save() -> void:
	var cfg := ConfigFile.new()
	for k in data.keys():
		cfg.set_value("options", k, data[k])
	cfg.save(PATH)


func apply() -> void:
	_bus("Master", data.master)
	_bus("Music", data.music)
	_bus("SFX", data.sfx)
	_bus("Ambience", data.ambience)
	_bus("Cinematic", data.cinematic)
	_bus("Voice", data.voice)
	_bus("UI", data.ui)
	if not OS.has_feature("editor_hint") and DisplayServer.get_name() != "headless":
		var want_fs: bool = data.fullscreen and not OS.has_environment("ASHBELL_WINDOWED")
		var mode := DisplayServer.window_get_mode()
		var is_fs := mode == DisplayServer.WINDOW_MODE_FULLSCREEN or mode == DisplayServer.WINDOW_MODE_EXCLUSIVE_FULLSCREEN
		if want_fs != is_fs:
			DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_FULLSCREEN if want_fs else DisplayServer.WINDOW_MODE_WINDOWED)
		DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_ENABLED if data.vsync else DisplayServer.VSYNC_DISABLED)
	var vp := get_tree().root
	vp.scaling_3d_mode = Viewport.SCALING_3D_MODE_FSR2 if data.render_scale < 0.99 else Viewport.SCALING_3D_MODE_BILINEAR
	vp.scaling_3d_scale = data.render_scale
	var q := clampi(int(data.quality), 0, 3)
	# Shadows: tuned so Medium stays fast on mid-range hardware (i7-6700 / RTX 3060 Ti).
	RenderingServer.directional_shadow_atlas_set_size([2048, 2048, 4096, 6144][q], true)
	vp.positional_shadow_atlas_size = [1024, 2048, 4096, 4096][q]
	RenderingServer.directional_soft_shadow_filter_set_quality([1, 2, 2, 3][q])
	RenderingServer.positional_soft_shadow_filter_set_quality([1, 1, 2, 3][q])
	# Anti-aliasing: FXAA on Low, temporal AA from Medium up (FSR2 brings its own).
	vp.screen_space_aa = Viewport.SCREEN_SPACE_AA_FXAA if q == 0 else Viewport.SCREEN_SPACE_AA_DISABLED
	vp.use_taa = q >= 1 and vp.scaling_3d_mode != Viewport.SCALING_3D_MODE_FSR2
	vp.use_debanding = true
	vp.mesh_lod_threshold = [4.0, 2.0, 1.0, 0.8][q]
	# Screen-space effects and global illumination detail.
	# Half size on every setting: the softening afterwards hides the difference and Ultra keeps 60 frames.
	RenderingServer.environment_set_ssao_quality([0, 1, 2, 3][q], true, 0.5, 2, 50.0, 300.0)
	RenderingServer.environment_set_ssil_quality([0, 1, 2, 2][q], true, 0.5, 4, 50.0, 300.0)
	RenderingServer.gi_set_use_half_resolution(true)
	RenderingServer.environment_set_sdfgi_ray_count([0, 0, 1, 2][q])
	RenderingServer.environment_set_volumetric_fog_volume_size([64, 64, 112, 128][q], [48, 48, 72, 96][q])
	RenderingServer.environment_set_volumetric_fog_filter_active(q >= 2)
	# Apply live environment/camera/sun updates to the current scene if present.
	var cs := get_tree().current_scene
	if cs:
		var we = cs.get("world_environment")
		if we is WorldEnvironment:
			apply_environment((we as WorldEnvironment).environment)
			apply_camera_attributes((we as WorldEnvironment).camera_attributes)
		var sun = cs.get("sun_light")
		if sun is DirectionalLight3D:
			apply_directional_light(sun as DirectionalLight3D)


func apply_directional_light(sun: DirectionalLight3D) -> void:
	if sun == null:
		return
	var q := clampi(int(data.quality), 0, 3)
	if q <= 2:
		sun.directional_shadow_mode = DirectionalLight3D.SHADOW_PARALLEL_2_SPLITS
		sun.directional_shadow_blend_splits = q == 2
		sun.directional_shadow_max_distance = [55.0, 65.0, 75.0][q]
	else:
		sun.directional_shadow_mode = DirectionalLight3D.SHADOW_PARALLEL_4_SPLITS
		sun.directional_shadow_blend_splits = true
		sun.directional_shadow_max_distance = 100.0


func apply_camera_attributes(ca: CameraAttributes) -> void:
	if ca is CameraAttributesPractical:
		var q := clampi(int(data.quality), 0, 3)
		(ca as CameraAttributesPractical).dof_blur_far_enabled = q >= 2


## Tune a WorldEnvironment's expensive effects to the chosen quality level.
## The first call remembers what the level asked for, so lowering and raising quality
## later restores those effects instead of losing them.
func apply_environment(env: Environment) -> void:
	if env == null:
		return
	for k in ["sdfgi", "ssr", "ssil"]:
		if not env.has_meta("wants_" + k):
			env.set_meta("wants_" + k, env.get(k + "_enabled") or k == "ssil")
	var q := clampi(int(data.quality), 0, 3)
	env.ssao_enabled = q >= 1
	env.ssil_enabled = q >= 2 and env.get_meta("wants_ssil")
	env.ssr_enabled = q >= 2 and env.get_meta("wants_ssr")
	# After dark, bounced light changes nothing you can see and costs over 2 ms, so only Ultra keeps it.
	env.sdfgi_enabled = q >= (3 if env.has_meta("night") else 2) and env.get_meta("wants_sdfgi")
	if env.sdfgi_enabled:
		env.sdfgi_cascades = 6 if q >= 3 else 4
		env.sdfgi_use_occlusion = true
	if env.ssr_enabled:
		env.ssr_max_steps = 56 if q >= 3 else 36
	# Volumetric fog restores sunset/dusk haze and light shafts; Medium uses a fast 64x64x48 grid.
	env.volumetric_fog_enabled = q >= 1 and env.has_meta("wants_volumetric_fog")
	env.glow_enabled = true
	env.adjustment_enabled = true
	env.adjustment_brightness = data.brightness * (env.get_meta("base_brightness", 1.0) as float)


func _bus(name: String, linear: float) -> void:
	var idx := AudioServer.get_bus_index(name)
	if idx < 0:
		return
	AudioServer.set_bus_volume_db(idx, linear_to_db(maxf(linear, 0.0001)))
	AudioServer.set_bus_mute(idx, linear <= 0.001)
