extends Control
## Full-screen reader for things Eli picks up: Mara's survey pages, grave markers, bell
## fragments. Pauses the game, shows the text on a weathered page over the blurred world,
## and closes on E, Esc or a click.

signal closed

var kicker := ""
var heading := ""
var body := ""
var _closing := false
var _was_paused := false


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	UIKit.full_rect(self)
	theme = UIKit.theme()
	_was_paused = get_tree().paused
	get_tree().paused = true
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE

	var blur := ColorRect.new()
	UIKit.full_rect(blur)
	var m := ShaderMaterial.new()
	var sh := Shader.new()
	sh.code = """
shader_type canvas_item;
uniform sampler2D screen : hint_screen_texture, filter_linear_mipmap;
void fragment() {
	vec3 c = textureLod(screen, SCREEN_UV, 3.5).rgb;
	float l = dot(c, vec3(0.299, 0.587, 0.114));
	COLOR = vec4(mix(mix(c, vec3(l), 0.6), vec3(0.03, 0.025, 0.02), 0.66), 1.0);
}
"""
	m.shader = sh
	blur.material = m
	add_child(blur)
	add_child(UIKit.vignette(0.7))

	# The page: warm paper with a darker burnt edge, drawn in a shader so it scales cleanly.
	var page := Panel.new()
	page.anchor_left = 0.5
	page.anchor_right = 0.5
	page.anchor_top = 0.5
	page.anchor_bottom = 0.5
	page.offset_left = -520
	page.offset_right = 520
	page.offset_top = -380
	page.offset_bottom = 380
	var pm := ShaderMaterial.new()
	var ps := Shader.new()
	ps.code = """
shader_type canvas_item;
float h(vec2 p) { uvec2 q = uvec2(ivec2(floor(p + 0.5)) + 32768); q = q * uvec2(1597334673u, 3812015801u); uint v = (q.x ^ q.y) * 1597334673u; v ^= v >> 15u; return float(v & 0xffffffu) / float(0xffffff); }
float n(vec2 p) { vec2 i = floor(p); vec2 f = fract(p); f = f*f*(3.0-2.0*f);
	return mix(mix(h(i), h(i+vec2(1,0)), f.x), mix(h(i+vec2(0,1)), h(i+vec2(1,1)), f.x), f.y); }
void fragment() {
	vec2 uv = UV;
	float fib = n(uv * vec2(180.0, 40.0)) * 0.05 + n(uv * 9.0) * 0.12 + n(uv * 3.0) * 0.1;
	vec2 e = min(uv, 1.0 - uv);
	float edge = min(e.x * 1.35, e.y);
	float ragged = edge - n(uv * 22.0) * 0.022 - n(uv * 70.0) * 0.008;
	if (ragged < 0.0) discard;
	float burn = smoothstep(0.0, 0.07, ragged);
	vec3 paper = vec3(0.80, 0.72, 0.56) - fib;
	paper = mix(vec3(0.24, 0.15, 0.08), paper, burn);
	paper *= 0.92 + 0.08 * smoothstep(0.0, 0.5, ragged);
	vec2 w = uv * vec2(1.37, 1.0) * 4.0 + 7.0;
	float stain = smoothstep(0.42, 0.78, n(w) * 0.6 + n(w * 2.3) * 0.27 + n(w * 5.1) * 0.13);
	paper = mix(paper, paper * vec3(0.86, 0.78, 0.66), stain * 0.6);
	COLOR = vec4(paper, 1.0);
}
"""
	pm.shader = ps
	page.material = pm
	page.add_theme_stylebox_override("panel", StyleBoxFlat.new())
	add_child(page)

	var col := VBoxContainer.new()
	UIKit.full_rect(col)
	col.offset_left = 96
	col.offset_right = -96
	col.offset_top = 76
	col.offset_bottom = -60
	col.add_theme_constant_override("separation", 12)
	page.add_child(col)
	var ink := Color(0.16, 0.11, 0.07)
	var k := UIKit.caps(kicker, 18, Color(0.45, 0.26, 0.12), 5)
	col.add_child(k)
	var t := UIKit.title(heading, 44, ink, 3)
	t.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	col.add_child(t)
	col.add_child(UIKit.rule(200, Color(0.45, 0.26, 0.12, 0.55), 1))
	var b := UIKit.label(body, 32, Color(0.13, 0.09, 0.06), UIKit.SERIF_ITALIC)
	b.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	b.add_theme_constant_override("line_spacing", 4)
	b.size_flags_vertical = Control.SIZE_EXPAND_FILL
	col.add_child(b)

	var foot := UIKit.hint_bar([["E", "Close"], ["Esc", "Close"]])
	foot.anchor_left = 0.5
	foot.anchor_right = 0.5
	foot.anchor_top = 1.0
	foot.anchor_bottom = 1.0
	foot.offset_left = -110
	foot.offset_top = -80
	foot.offset_bottom = -46
	add_child(foot)

	UISound.play("pause", -8.0)
	modulate.a = 0.0
	page.position.y += 30
	var tw := create_tween().set_parallel(true)
	tw.tween_property(self, "modulate:a", 1.0, 0.3)
	tw.tween_property(page, "position:y", page.position.y - 30, 0.45).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)


func _unhandled_input(event: InputEvent) -> void:
	if _closing:
		return
	var close := event.is_action_pressed("ui_cancel") or event.is_action_pressed("ui_accept") or event.is_action_pressed("interact")
	close = close or (event is InputEventMouseButton and event.pressed)
	if close:
		get_viewport().set_input_as_handled()
		_close()


func _close() -> void:
	_closing = true
	UISound.play("back", -6.0)
	var tw := create_tween()
	tw.tween_property(self, "modulate:a", 0.0, 0.2)
	tw.tween_callback(func():
		get_tree().paused = _was_paused
		Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
		closed.emit()
		# Left in place it is an invisible page over the whole screen that eats every mouse movement.
		queue_free())
