extends Node
## Player options, saved to user://settings.cfg and applied live.

signal changed

const PATH := "user://settings.cfg"

const QUALITY_NAMES := ["Low", "Medium", "High", "Ultra"]

var data := {
	"master": 0.9,
	"music": 0.75,
	"sfx": 0.9,
	"ambience": 0.8,
	"cinematic": 0.95,
	"mouse_sensitivity": 1.0,
	"invert_y": false,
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
	"show_hints": true,
	"aim_assist": false,
}


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	load_settings()
	apply()


func get_value(key: String):
	return data.get(key)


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
	match int(data.quality):
		0:
			RenderingServer.directional_shadow_atlas_set_size(2048, true)
			vp.positional_shadow_atlas_size = 1024
		1:
			RenderingServer.directional_shadow_atlas_set_size(4096, true)
			vp.positional_shadow_atlas_size = 2048
		_:
			RenderingServer.directional_shadow_atlas_set_size(8192 if data.quality == 3 else 4096, true)
			vp.positional_shadow_atlas_size = 4096


## Tune a WorldEnvironment's expensive effects to the chosen quality level.
func apply_environment(env: Environment) -> void:
	if env == null:
		return
	var q := int(data.quality)
	env.ssao_enabled = q >= 1
	env.ssil_enabled = q >= 2
	env.ssr_enabled = q >= 2
	env.sdfgi_enabled = q >= 2 and env.sdfgi_enabled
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
