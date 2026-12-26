class_name PostFx
extends CanvasLayer
## The in-game camera finish (shaders/post_grade.gdshader), under the HUD. Follows the
## film grain and motion blur options live; each chapter sets its own grade with `look()`.

const SHADER := preload("res://shaders/post_grade.gdshader")

var rect: ColorRect
var mat: ShaderMaterial
var _camera: Camera3D
var _last_basis: Basis
var _blur := Vector2.ZERO
var _hurt := 0.0

const LOOKS := {
	# Night in Red Hollow: moon-cool shadows against lamp-warm highlights.
	"night": {"shadow_tint": Vector3(0.82, 0.92, 1.16), "highlight_tint": Vector3(1.1, 1.0, 0.86), "contrast": 1.08, "saturation": 1.02, "vignette": 0.36, "exposure": 1.0, "lift": 0.0},
	# Dusk: warmer overall, gentler split.
	"dusk": {"shadow_tint": Vector3(0.9, 0.95, 1.08), "highlight_tint": Vector3(1.07, 1.0, 0.9), "contrast": 1.05, "saturation": 1.04, "vignette": 0.3, "exposure": 1.0, "lift": 0.0},
	# The mine: ember highlights, near-black teal shadows.
	"mine": {"shadow_tint": Vector3(0.8, 0.95, 1.05), "highlight_tint": Vector3(1.12, 0.98, 0.84), "contrast": 0.98, "saturation": 0.98, "vignette": 0.26, "exposure": 1.9, "lift": 0.012},
}


func _ready() -> void:
	layer = -1
	rect = ColorRect.new()
	rect.name = "Grade"
	rect.set_anchors_preset(Control.PRESET_FULL_RECT)
	rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	mat = ShaderMaterial.new()
	mat.shader = SHADER
	rect.material = mat
	add_child(rect)
	Settings.changed.connect(_apply_settings)
	_apply_settings()


func look(name: String) -> void:
	var l: Dictionary = LOOKS.get(name, LOOKS["dusk"])
	for k in l.keys():
		mat.set_shader_parameter(k, l[k])


func follow(camera: Camera3D) -> void:
	_camera = camera
	if camera:
		_last_basis = camera.global_basis


func hurt_pulse(amount: float) -> void:
	_hurt = clampf(_hurt + amount, 0.0, 1.0)


func _apply_settings() -> void:
	mat.set_shader_parameter("grain", 0.03 if Settings.get_value("film_grain") else 0.0)


func _process(delta: float) -> void:
	var target := Vector2.ZERO
	if Settings.get_value("motion_blur") and is_instance_valid(_camera) and delta > 0.0:
		var b := _camera.global_basis
		var fwd_now := -b.z
		var fwd_last := -_last_basis.z
		# How far the view swung this frame, in screen space; only fast turns blur.
		var d := Vector2(fwd_now.dot(_last_basis.x) - fwd_last.dot(_last_basis.x), fwd_now.dot(_last_basis.y) - fwd_last.dot(_last_basis.y))
		d = Vector2(-d.x, d.y) * 0.55
		if d.length() > 0.004:
			target = d.limit_length(0.035)
		_last_basis = b
	var who := _camera.get_parent() if is_instance_valid(_camera) else null
	if who and who.get("body") and who.body.kind != "":
		target *= 0.3          # his own hands and feet are the thing to see
	_blur = _blur.lerp(target, clampf(delta * 18.0, 0.0, 1.0))
	mat.set_shader_parameter("blur_dir", _blur)
	_hurt = maxf(0.0, _hurt - delta * 1.4)
	mat.set_shader_parameter("hurt", _hurt)
