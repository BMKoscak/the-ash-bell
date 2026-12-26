extends Control
## In-game pause: blurred world, chapter info on the right, menu on the left.
## Also used as the death screen (mode = "death").

signal resume_requested

const SETTINGS_PANEL := preload("res://scripts/ui/settings_panel.gd")
const JOURNAL_PANEL := preload("res://scripts/ui/journal_panel.gd")
const STABLE_PANEL := preload("res://scripts/ui/stable_panel.gd")
const GUNSMITH_PANEL := preload("res://scripts/ui/gunsmith_panel.gd")

var mode := "pause"
var chapter := 1
var objective := ""
var death_title := ""
var death_text := ""
var player_pos := Vector3.ZERO
var show_journal := false     # the frontier chapters have a journal
var open_on := ""             # "journal" or "gunsmith": open straight into that panel

var _content: Control
var _list: VBoxContainer
var _settings_btn: Button
var _settings: Control
var _confirm: Control
var _blur: ColorRect


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	UIKit.full_rect(self)
	theme = UIKit.theme()
	_blur = ColorRect.new()
	UIKit.full_rect(_blur)
	var m := ShaderMaterial.new()
	var sh := Shader.new()
	sh.code = """
shader_type canvas_item;
uniform sampler2D screen : hint_screen_texture, filter_linear_mipmap;
uniform float amount = 3.0;
uniform vec3 tint = vec3(0.05, 0.045, 0.045);
uniform float darken = 0.62;
void fragment() {
	vec3 c = textureLod(screen, SCREEN_UV, amount).rgb;
	float l = dot(c, vec3(0.299, 0.587, 0.114));
	c = mix(c, vec3(l), 0.55);
	COLOR = vec4(mix(c, tint, darken), 1.0);
}
"""
	m.shader = sh
	if mode == "death":
		m.set_shader_parameter("tint", Vector3(0.12, 0.02, 0.015))
		m.set_shader_parameter("darken", 0.7)
	if open_on in ["gunsmith", "range", "stable"]:     # the Colt on the bench stays sharp
		m.set_shader_parameter("amount", 0.0)
		m.set_shader_parameter("darken", 0.12)
	_blur.material = m
	add_child(_blur)
	add_child(UIKit.side_shade(true, 0.7, 0.55))
	add_child(UIKit.vignette(0.6))
	_content = Control.new()
	UIKit.full_rect(_content)
	add_child(_content)
	if mode == "death":
		_build_death()
	else:
		_build_pause()
	modulate.a = 0.0
	if open_on == "journal" or open_on in ["gunsmith", "range", "stable"]:
		_content.visible = false
		modulate.a = 1.0
	else:
		create_tween().tween_property(self, "modulate:a", 1.0, 0.25 if mode == "pause" else 1.2)


func _build_pause() -> void:
	var ch := Game.chapter_info(chapter)
	var col := VBoxContainer.new()
	col.position = Vector2(110, 140)
	col.add_theme_constant_override("separation", 2)
	_content.add_child(col)
	col.add_child(UIKit.caps("%s  ·  %s" % [ch.name, ch.place], 17, UIKit.BRASS, 6))
	col.add_child(UIKit.title("Paused", 64, UIKit.BONE, 8))
	col.add_child(UIKit.rule(260, Color(UIKit.BRASS, 0.6), 1))
	var gap := Control.new()
	gap.custom_minimum_size.y = 34
	col.add_child(gap)
	_list = VBoxContainer.new()
	_list.add_theme_constant_override("separation", 2)
	_list.position = Vector2(88, 360)
	_content.add_child(_list)
	_add("Resume", func(): resume_requested.emit())
	if show_journal:
		_add("Journal", func(): _open_panel(JOURNAL_PANEL.new()))
	_add("Restart chapter", func(): _confirm_dialog("Restart this chapter?", "You'll begin again from the start of %s." % ch.name, "Restart", Game.restart_chapter))
	_settings_btn = _add("Settings", _open_settings)
	_add("Quit to title", func(): _confirm_dialog("Return to the title screen?", "You'll continue from your last checkpoint.", "Quit to title", Game.goto_main_menu))
	_add("Quit to desktop", func(): _confirm_dialog("Quit the game?", "You'll continue from your last checkpoint.", "Quit", Game.quit_game))

	# Right side: current objective, like a field notebook page.
	var side := VBoxContainer.new()
	side.anchor_left = 1.0
	side.anchor_right = 1.0
	side.offset_left = -620
	side.offset_right = -110
	side.offset_top = 150
	side.add_theme_constant_override("separation", 8)
	_content.add_child(side)
	side.add_child(UIKit.caps("Current objective", 15, UIKit.BRASS, 5))
	var o := UIKit.label(objective, 26, UIKit.BONE, UIKit.BODY_MEDIUM)
	o.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	side.add_child(o)
	var g2 := Control.new()
	g2.custom_minimum_size.y = 20
	side.add_child(g2)
	side.add_child(UIKit.caps(ch.title, 15, UIKit.BRASS, 5))
	var b := UIKit.label(ch.blurb, 21, UIKit.PARCHMENT, UIKit.SERIF_ITALIC)
	b.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	side.add_child(b)

	var foot := UIKit.hint_bar([["Enter", "Select"], ["Esc", "Resume"]])
	foot.anchor_top = 1.0
	foot.anchor_bottom = 1.0
	foot.offset_left = 110
	foot.offset_top = -70
	foot.offset_bottom = -40
	_content.add_child(foot)
	UISound.hush(200)
	(_list.get_child(0) as Button).grab_focus()
	if open_on == "journal":
		_open_panel.call_deferred(JOURNAL_PANEL.new())
	elif open_on == "stable":
		_open_panel.call_deferred(STABLE_PANEL.new())
	elif open_on in ["gunsmith", "range"]:
		var bench := GUNSMITH_PANEL.new()
		bench.lending = open_on == "range"
		_open_panel.call_deferred(bench)


func _build_death() -> void:
	var col := VBoxContainer.new()
	col.anchor_right = 1.0
	col.anchor_top = 0.34
	col.anchor_bottom = 0.34
	col.alignment = BoxContainer.ALIGNMENT_CENTER
	col.add_theme_constant_override("separation", 10)
	_content.add_child(col)
	var t := UIKit.shadowed(UIKit.title(death_title, 72, Color(0.86, 0.30, 0.20), 14), 0.9)
	t.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	col.add_child(t)
	var r := UIKit.rule(300, Color(0.86, 0.30, 0.20, 0.6), 1)
	r.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	col.add_child(r)
	var d := UIKit.label(death_text, 26, UIKit.PARCHMENT, UIKit.SERIF_ITALIC)
	d.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	d.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	d.custom_minimum_size.x = 900
	d.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	col.add_child(d)
	_list = VBoxContainer.new()
	_list.add_theme_constant_override("separation", 10)
	_list.anchor_left = 0.5
	_list.anchor_right = 0.5
	_list.anchor_top = 0.62
	_list.offset_left = -170
	_list.offset_right = 170
	_content.add_child(_list)
	var retry := UIKit.action_button("Try again", true)
	retry.pressed.connect(Game.retry_chapter)
	_list.add_child(retry)
	var how := UIKit.action_button("Difficulty: " + Settings.DIFFICULTY_NAMES[int(Settings.get_value("difficulty"))])
	how.pressed.connect(func():
		Settings.set_value("difficulty", wrapi(int(Settings.get_value("difficulty")) + 1, 0, 3))
		Settings.save()
		how.text = ("Difficulty: " + Settings.DIFFICULTY_NAMES[int(Settings.get_value("difficulty"))]).to_upper()
		UISound.play("hover"))
	_list.add_child(how)
	var quit := UIKit.action_button("Quit to title")
	quit.pressed.connect(Game.goto_main_menu)
	_list.add_child(quit)
	_list.modulate.a = 0.0
	retry.disabled = true
	how.disabled = true
	quit.disabled = true
	var tw := create_tween()
	tw.tween_interval(1.4)
	tw.tween_property(_list, "modulate:a", 1.0, 0.6)
	tw.tween_callback(func():
		retry.disabled = false
		how.disabled = false
		quit.disabled = false
		UISound.hush(150)
		retry.grab_focus())


func _add(text: String, cb: Callable) -> Button:
	var b := UIKit.menu_button(text, 28)
	b.pressed.connect(cb)
	_list.add_child(b)
	return b


var _panel: Control

func _open_panel(p: Control) -> void:
	_content.visible = false
	if "player_pos" in p:
		p.set("player_pos", player_pos)
	_panel = p
	add_child(p)
	p.connect("closed", func():
		var direct := open_on != ""
		_panel.queue_free()
		_panel = null
		if direct:
			resume_requested.emit()
			return
		_content.visible = true
		UISound.hush(150)
		(_list.get_child(0) as Button).grab_focus())


func _open_settings() -> void:
	_content.visible = false
	_settings = SETTINGS_PANEL.new()
	add_child(_settings)
	_settings.closed.connect(func():
		_settings.queue_free()
		_settings = null
		_content.visible = true
		UISound.hush(150)
		if _settings_btn and is_instance_valid(_settings_btn):
			_settings_btn.grab_focus())


func _confirm_dialog(heading: String, body: String, ok_text: String, ok: Callable) -> void:
	_confirm = Control.new()
	UIKit.full_rect(_confirm)
	add_child(_confirm)
	var dim := ColorRect.new()
	dim.color = Color(0, 0, 0, 0.55)
	UIKit.full_rect(dim)
	_confirm.add_child(dim)
	var panel := PanelContainer.new()
	panel.add_theme_stylebox_override("panel", UIKit.panel_style(0.95))
	panel.anchor_left = 0.5
	panel.anchor_right = 0.5
	panel.anchor_top = 0.5
	panel.anchor_bottom = 0.5
	panel.offset_left = -330
	panel.offset_right = 330
	panel.offset_top = -120
	panel.offset_bottom = 120
	_confirm.add_child(panel)
	var mc := MarginContainer.new()
	for side in ["left", "right", "top", "bottom"]:
		mc.add_theme_constant_override("margin_" + side, 36)
	panel.add_child(mc)
	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation", 14)
	mc.add_child(col)
	col.add_child(UIKit.title(heading, 28, UIKit.BONE, 3))
	var b := UIKit.label(body, 18, UIKit.MUTED)
	b.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	col.add_child(b)
	var row := HBoxContainer.new()
	row.alignment = BoxContainer.ALIGNMENT_END
	row.add_theme_constant_override("separation", 12)
	col.add_child(row)
	var cancel := UIKit.action_button("Cancel")
	var go := UIKit.action_button(ok_text, true)
	row.add_child(cancel)
	row.add_child(go)
	cancel.pressed.connect(_close_confirm)
	go.pressed.connect(func():
		_close_confirm()
		ok.call())
	UISound.hush(150)
	cancel.grab_focus()


func _close_confirm() -> void:
	if _confirm:
		_confirm.queue_free()
		_confirm = null
		UISound.hush(150)
		(_list.get_child(0) as Button).grab_focus()


func _unhandled_input(event: InputEvent) -> void:
	if mode != "pause" or _settings or _panel:
		return
	if event.is_action_pressed("ui_cancel") or (event is InputEventKey and event.pressed and event.keycode == KEY_ESCAPE and not event.echo):
		if _confirm:
			_close_confirm()
			UISound.play("back")
		else:
			resume_requested.emit()
		get_viewport().set_input_as_handled()
