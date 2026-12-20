class_name UIKit
extends RefCounted
## Shared look for every screen: fonts, palette, buttons, panels and small helpers.

const TITLE_FONT := preload("res://assets/fonts/Cinzel.ttf")
const BODY_FONT := preload("res://assets/fonts/Barlow-Regular.ttf")
const BODY_MEDIUM := preload("res://assets/fonts/Barlow-Medium.ttf")
const BODY_SEMIBOLD := preload("res://assets/fonts/Barlow-SemiBold.ttf")
const CONDENSED := preload("res://assets/fonts/BarlowCondensed-Medium.ttf")
const CONDENSED_BOLD := preload("res://assets/fonts/BarlowCondensed-SemiBold.ttf")
const SERIF_ITALIC := preload("res://assets/fonts/Cormorant-Italic.ttf")

const BONE := Color(0.93, 0.88, 0.78)
const PARCHMENT := Color(0.84, 0.77, 0.64)
const MUTED := Color(0.62, 0.58, 0.52)
const DIM := Color(0.42, 0.39, 0.35)
const BRASS := Color(0.80, 0.64, 0.38)
const EMBER := Color(0.86, 0.36, 0.14)
const BLOOD := Color(0.62, 0.12, 0.08)
const INK := Color(0.025, 0.024, 0.026)

static var _theme: Theme
static var _font_cache := {}
static var _vignette_shader: Shader
static var _grain_shader: Shader


static func theme() -> Theme:
	if _theme:
		return _theme
	var t := Theme.new()
	t.default_font = BODY_FONT
	t.default_font_size = 18
	t.set_color("font_color", "Label", BONE)
	# Sliders
	var grabber_area := _flat(BRASS, Color.TRANSPARENT, 0, 2)
	grabber_area.content_margin_top = 2
	grabber_area.content_margin_bottom = 2
	var slider_bg := _flat(Color(1, 1, 1, 0.12), Color.TRANSPARENT, 0, 2)
	slider_bg.content_margin_top = 2
	slider_bg.content_margin_bottom = 2
	t.set_stylebox("slider", "HSlider", slider_bg)
	t.set_stylebox("grabber_area", "HSlider", grabber_area)
	t.set_stylebox("grabber_area_highlight", "HSlider", grabber_area)
	t.set_icon("grabber", "HSlider", _dot(14, BONE))
	t.set_icon("grabber_highlight", "HSlider", _dot(16, Color.WHITE))
	# Scroll bars stay thin and quiet.
	var sb := _flat(Color(1, 1, 1, 0.05), Color.TRANSPARENT, 0, 2)
	t.set_stylebox("scroll", "VScrollBar", sb)
	t.set_stylebox("grabber", "VScrollBar", _flat(Color(1, 1, 1, 0.25), Color.TRANSPARENT, 0, 2))
	t.set_stylebox("grabber_highlight", "VScrollBar", _flat(Color(1, 1, 1, 0.4), Color.TRANSPARENT, 0, 2))
	t.set_stylebox("grabber_pressed", "VScrollBar", _flat(BRASS, Color.TRANSPARENT, 0, 2))
	_theme = t
	return t


static func _dot(size: int, color: Color) -> ImageTexture:
	var img := Image.create(size, size, false, Image.FORMAT_RGBA8)
	var c := (size - 1) * 0.5
	for y in size:
		for x in size:
			var d := Vector2(x - c, y - c).length()
			img.set_pixel(x, y, Color(color, clampf(c - d + 0.5, 0.0, 1.0)))
	return ImageTexture.create_from_image(img)


static func _flat(fill: Color, border: Color, border_w: int, radius: int = 0) -> StyleBoxFlat:
	var s := StyleBoxFlat.new()
	s.bg_color = fill
	s.border_color = border
	s.set_border_width_all(border_w)
	s.set_corner_radius_all(radius)
	s.anti_aliasing = true
	return s


static func panel_style(alpha: float = 0.82) -> StyleBoxFlat:
	var s := _flat(Color(0.035, 0.033, 0.034, alpha), Color(0.80, 0.64, 0.38, 0.22), 1, 2)
	s.set_content_margin_all(0)
	s.shadow_color = Color(0, 0, 0, 0.45)
	s.shadow_size = 28
	return s


static func full_rect(c: Control) -> void:
	c.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)


static func label(text: String, size: int, color: Color = BONE, font: Font = null) -> Label:
	var l := Label.new()
	l.text = text
	l.add_theme_font_override("font", font if font else BODY_FONT)
	l.add_theme_font_size_override("font_size", size)
	l.add_theme_color_override("font_color", color)
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return l


static func title(text: String, size: int, color: Color = BONE, tracking: int = 6) -> Label:
	var key := "t|%d" % tracking
	if not _font_cache.has(key):
		var f := FontVariation.new()
		f.base_font = TITLE_FONT
		f.spacing_glyph = tracking
		f.variation_opentype = {"wght": 600}
		_font_cache[key] = f
	return label(text, size, color, _font_cache[key])


static func caps(text: String, size: int, color: Color = MUTED, tracking: int = 3) -> Label:
	var key := "c|%d" % tracking
	if not _font_cache.has(key):
		var f := FontVariation.new()
		f.base_font = CONDENSED_BOLD
		f.spacing_glyph = tracking
		_font_cache[key] = f
	return label(text.to_upper(), size, color, _font_cache[key])


static func shadowed(l: Label, strength: float = 0.75) -> Label:
	l.add_theme_color_override("font_shadow_color", Color(0, 0, 0, strength))
	l.add_theme_constant_override("shadow_offset_x", 0)
	l.add_theme_constant_override("shadow_offset_y", 2)
	l.add_theme_constant_override("shadow_outline_size", 3)
	return l


static func rule(width: float, color: Color = Color(0.80, 0.64, 0.38, 0.45), height: float = 1.0) -> ColorRect:
	var r := ColorRect.new()
	r.color = color
	r.custom_minimum_size = Vector2(width, height)
	r.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return r


## Menu entry: large tracked caps, a brass bar lights up on hover/focus (zero width jitter).
static func menu_button(text: String, size: int = 26, silent: bool = false) -> Button:
	var b := Button.new()
	b.text = text.to_upper()
	b.alignment = HORIZONTAL_ALIGNMENT_LEFT
	b.focus_mode = Control.FOCUS_ALL
	var fkey := "mb"
	if not _font_cache.has(fkey):
		var f := FontVariation.new()
		f.base_font = TITLE_FONT
		f.spacing_glyph = 4
		f.variation_opentype = {"wght": 500}
		_font_cache[fkey] = f
	b.add_theme_font_override("font", _font_cache[fkey])
	b.add_theme_font_size_override("font_size", size)
	b.add_theme_color_override("font_color", Color(PARCHMENT, 0.78))
	b.add_theme_color_override("font_hover_color", Color.WHITE)
	b.add_theme_color_override("font_focus_color", Color.WHITE)
	b.add_theme_color_override("font_pressed_color", BRASS)
	b.add_theme_color_override("font_disabled_color", Color(DIM, 0.6))
	var normal := StyleBoxFlat.new()
	normal.bg_color = Color.TRANSPARENT
	normal.border_color = Color.TRANSPARENT
	normal.border_width_left = 3
	normal.content_margin_left = 26
	normal.content_margin_right = 22
	normal.content_margin_top = 6
	normal.content_margin_bottom = 6
	var grad_hover := normal.duplicate() as StyleBoxFlat
	grad_hover.border_color = BRASS
	grad_hover.bg_color = Color(0.80, 0.64, 0.38, 0.12)
	b.add_theme_stylebox_override("normal", normal)
	b.add_theme_stylebox_override("hover", grad_hover)
	b.add_theme_stylebox_override("focus", grad_hover)
	b.add_theme_stylebox_override("pressed", grad_hover)
	b.add_theme_stylebox_override("disabled", normal)
	b.mouse_entered.connect(func(): if not b.disabled: b.grab_focus())
	b.focus_entered.connect(func(): UISound.play("hover"))
	if not silent:
		b.pressed.connect(func(): UISound.play("confirm"))
	return b


## Small rectangular action button (dialogs, settings footer).
static func action_button(text: String, primary: bool = false, silent: bool = false) -> Button:
	var b := Button.new()
	b.text = text.to_upper()
	b.focus_mode = Control.FOCUS_ALL
	var fkey := "ab"
	if not _font_cache.has(fkey):
		var f := FontVariation.new()
		f.base_font = CONDENSED_BOLD
		f.spacing_glyph = 3
		_font_cache[fkey] = f
	b.add_theme_font_override("font", _font_cache[fkey])
	b.add_theme_font_size_override("font_size", 19)
	var base := Color(0.80, 0.64, 0.38, 0.16) if primary else Color(1, 1, 1, 0.04)
	var normal := _flat(base, Color(0.80, 0.64, 0.38, 0.55 if primary else 0.22), 1, 2)
	normal.content_margin_left = 26
	normal.content_margin_right = 26
	normal.content_margin_top = 10
	normal.content_margin_bottom = 10
	var hover := normal.duplicate() as StyleBoxFlat
	hover.bg_color = Color(0.80, 0.64, 0.38, 0.32)
	hover.border_color = BRASS
	b.add_theme_stylebox_override("normal", normal)
	b.add_theme_stylebox_override("hover", hover)
	b.add_theme_stylebox_override("focus", hover)
	b.add_theme_stylebox_override("pressed", hover)
	b.add_theme_color_override("font_color", BONE)
	b.add_theme_color_override("font_hover_color", Color.WHITE)
	b.add_theme_color_override("font_focus_color", Color.WHITE)
	b.mouse_entered.connect(func(): if not b.disabled: b.grab_focus())
	b.focus_entered.connect(func(): UISound.play("hover"))
	if not silent:
		b.pressed.connect(func(): UISound.play("confirm"))
	return b


## Key cap glyph, e.g. [E] or [ESC], for prompts and footers.
static func key_cap(key: String, size: int = 15) -> PanelContainer:
	var p := PanelContainer.new()
	var s := _flat(Color(0.93, 0.88, 0.78, 0.92), Color.TRANSPARENT, 0, 3)
	s.content_margin_left = 7
	s.content_margin_right = 7
	s.content_margin_top = 1
	s.content_margin_bottom = 1
	p.add_theme_stylebox_override("panel", s)
	p.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var l := label(key.to_upper(), size, INK, CONDENSED_BOLD)
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	p.add_child(l)
	return p


## A row of key hints: [["ESC","Back"], ["ENTER","Select"]]
static func hint_bar(hints: Array) -> HBoxContainer:
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 26)
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	for h in hints:
		var item := HBoxContainer.new()
		item.add_theme_constant_override("separation", 9)
		item.add_child(key_cap(h[0]))
		item.add_child(caps(h[1], 15, MUTED, 2))
		row.add_child(item)
	return row


## Full-screen vignette (radial darkening) for menus over art.
static func vignette(strength: float = 0.85) -> ColorRect:
	var r := ColorRect.new()
	full_rect(r)
	r.mouse_filter = Control.MOUSE_FILTER_IGNORE
	if _vignette_shader == null:
		_vignette_shader = Shader.new()
		_vignette_shader.code = """
shader_type canvas_item;
uniform float strength = 0.85;
void fragment() {
	vec2 p = UV - 0.5;
	p.x *= 1.6;
	float v = smoothstep(0.25, 0.95, length(p));
	COLOR = vec4(0.0, 0.0, 0.0, v * strength);
}
"""
	var m := ShaderMaterial.new()
	m.shader = _vignette_shader
	m.set_shader_parameter("strength", strength)
	r.material = m
	return r


## Horizontal gradient darkening from one side (for left-aligned menus).
static func side_shade(from_left: bool = true, alpha: float = 0.88, reach: float = 0.6) -> TextureRect:
	var g := Gradient.new()
	g.set_color(0, Color(0.01, 0.01, 0.012, alpha))
	g.set_color(1, Color(0.01, 0.01, 0.012, 0.0))
	g.add_point(reach * 0.45, Color(0.01, 0.01, 0.012, alpha * 0.7))
	var gt := GradientTexture2D.new()
	gt.gradient = g
	gt.fill_from = Vector2(0, 0) if from_left else Vector2(1, 0)
	gt.fill_to = Vector2(reach, 0) if from_left else Vector2(1.0 - reach, 0)
	gt.width = 256
	gt.height = 4
	var t := TextureRect.new()
	t.texture = gt
	t.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	t.stretch_mode = TextureRect.STRETCH_SCALE
	t.mouse_filter = Control.MOUSE_FILTER_IGNORE
	full_rect(t)
	return t


## Animated film grain + subtle flicker overlay.
static func film_grain(amount: float = 0.06) -> ColorRect:
	var r := ColorRect.new()
	full_rect(r)
	r.mouse_filter = Control.MOUSE_FILTER_IGNORE
	if _grain_shader == null:
		_grain_shader = Shader.new()
		_grain_shader.code = """
shader_type canvas_item;
uniform float amount = 0.06;
float h(vec2 p) { return fract(sin(dot(p, vec2(12.9898, 78.233))) * 43758.5453); }
void fragment() {
	vec2 cell = floor(FRAGCOORD.xy / 2.0);
	float n = h(cell + floor(TIME * 24.0) * 17.31) - 0.5;
	COLOR = vec4(vec3(n > 0.0 ? 1.0 : 0.0), abs(n) * amount * 2.0);
}
"""
	var m := ShaderMaterial.new()
	m.shader = _grain_shader
	m.set_shader_parameter("amount", amount)
	r.material = m
	return r
