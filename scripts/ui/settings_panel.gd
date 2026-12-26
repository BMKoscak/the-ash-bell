extends Control
## Tabbed options screen, shared by the main menu and the pause menu.

signal closed

const TABS := ["Gameplay", "Graphics", "Audio", "Accessibility", "Controller", "Controls"]

var _tab_buttons: Array[Button] = []
var _pages: Array[Control] = []
var _current := 0
var _desc: Label


func _ready() -> void:
	UIKit.full_rect(self)
	theme = UIKit.theme()
	process_mode = Node.PROCESS_MODE_ALWAYS
	var scrim := ColorRect.new()
	scrim.color = Color(0.04, 0.03, 0.025, 0.78)
	scrim.mouse_filter = Control.MOUSE_FILTER_IGNORE
	UIKit.full_rect(scrim)
	add_child(scrim)
	var root := VBoxContainer.new()
	root.add_theme_constant_override("separation", 0)
	UIKit.full_rect(root)
	root.offset_left = 110
	root.offset_right = -110
	root.offset_top = 90
	root.offset_bottom = -70
	add_child(root)

	root.add_child(UIKit.caps("Options", 18, UIKit.BRASS, 8))
	var heading := UIKit.title("Settings", 52, UIKit.BONE, 6)
	root.add_child(heading)
	var gap := Control.new()
	gap.custom_minimum_size.y = 20
	root.add_child(gap)

	var tabs := HBoxContainer.new()
	tabs.add_theme_constant_override("separation", 6)
	root.add_child(tabs)
	for i in TABS.size():
		var b := _tab_button(TABS[i])
		b.pressed.connect(_select.bind(i))
		tabs.add_child(b)
		_tab_buttons.append(b)
	root.add_child(UIKit.rule(0, Color(1, 1, 1, 0.1)))
	var gap2 := Control.new()
	gap2.custom_minimum_size.y = 18
	root.add_child(gap2)

	var body := HBoxContainer.new()
	body.size_flags_vertical = Control.SIZE_EXPAND_FILL
	body.add_theme_constant_override("separation", 60)
	root.add_child(body)
	var page_holder := Control.new()
	page_holder.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	page_holder.size_flags_stretch_ratio = 1.6
	body.add_child(page_holder)
	_desc = UIKit.label("", 19, UIKit.MUTED, UIKit.BODY_FONT)
	_desc.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_desc.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_desc.custom_minimum_size.x = 360
	body.add_child(_desc)

	_pages.append(_page(page_holder, [
		["choice", "Difficulty", "difficulty", Settings.DIFFICULTY_NAMES, "Story: softer, slower blows and plenty of cartridges. Tense: the way it was made. Grim: harder, quicker blows and little brass. Change it whenever you like."],
		["slider", "Mouse sensitivity", "mouse_sensitivity", 0.2, 3.0, 0.05, "How far the view turns for each movement of the mouse."],
		["toggle", "Invert vertical look", "invert_y", "Push the mouse or the stick forward to look down."],
		["slider", "Field of view", "fov", 65.0, 100.0, 1.0, "Wider shows more of the street; narrower feels closer and more cinematic."],
		["toggle", "Camera bob", "head_bob", "Gentle sway of the view while walking."],
		["toggle", "Combat hints", "show_hints", "Show parry and interaction prompts near the action."],
		["choice", "The Long Night", "winter", ["By date", "Always", "Never"], "Christmas in Red Hollow: snow, the tree and the New Year rockets. By date runs 15 December to 6 January. Takes effect when a chapter loads."],
	]))
	_pages.append(_page(page_holder, [
		["choice", "Graphics quality", "quality", Settings.QUALITY_NAMES, "Ultra adds global illumination; Low turns off screen-space effects and volumetric fog."],
		["slider", "Render resolution", "render_scale", 0.5, 1.0, 0.05, "Below 100% the image is upscaled with AMD FSR 2. Raise it for sharpness, lower it for frame rate."],
		["toggle", "Fullscreen", "fullscreen", "Borderless fullscreen at your desktop resolution."],
		["toggle", "V-Sync", "vsync", "Locks frame rate to your display to avoid tearing."],
		["slider", "Brightness", "brightness", 0.6, 1.5, 0.02, "Adjust until the lantern-lit mine is dark but readable."],
		["toggle", "Film grain", "film_grain", "Fine grain over cutscenes and menus."],
		["toggle", "Motion blur", "motion_blur", "Subtle blur when turning the camera quickly."],
	]))
	_pages.append(_page(page_holder, [
		["slider", "Master volume", "master", 0.0, 1.0, 0.01, "Overall loudness."],
		["slider", "Music", "music", 0.0, 1.0, 0.01, "The score."],
		["slider", "Effects", "sfx", 0.0, 1.0, 0.01, "Gunfire, footsteps, impacts and enemies."],
		["slider", "Voice", "voice", 0.0, 1.0, 0.01, "Spoken dialogue in cutscenes and gameplay."],
		["slider", "Ambience", "ambience", 0.0, 1.0, 0.01, "Wind, fires, and the low rumble of the mine."],
		["slider", "Interface", "ui", 0.0, 1.0, 0.01, "Menu ticks, prompts and journal sounds."],
		["slider", "Cinematics", "cinematic", 0.0, 1.0, 0.01, "Sound effects in cutscenes."],
	]))
	_pages.append(_page(page_holder, [
		["toggle", "Subtitles", "subtitles", "Show spoken lines in cutscenes."],
		["choice", "HUD size", "hud_size", ["Small", "Medium", "Large"], "Size of health, ammunition and objective text."],
		["choice", "Subtitle size", "subtitle_size", ["Small", "Medium", "Large"], "Size of subtitle text."],
	]))
	_pages.append(_page(page_holder, [
		["slider", "Look speed", "pad_look", 0.4, 2.0, 0.05, "How fast the right stick turns the view. A light push is always slow."],
		["toggle", "Aim assist", "pad_assist", "The view slows as the sights pass over one of the dead, and raising them close beside him brings them onto him. The shot is still yours."],
		["toggle", "Vibration", "pad_rumble", "Shots, blows and hooves, felt in the hands."],
	]))
	_pages.append(_controls_page(page_holder))

	var footer := HBoxContainer.new()
	footer.add_theme_constant_override("separation", 14)
	root.add_child(footer)
	footer.add_child(UIKit.hint_bar([["Esc", "Back"], ["Q / E", "Switch tab"]]))
	var spacer := Control.new()
	spacer.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	footer.add_child(spacer)
	var back := UIKit.action_button("Back", true)
	back.pressed.connect(close)
	footer.add_child(back)
	_select(0)


func _tab_button(text: String) -> Button:
	var b := Button.new()
	b.text = text.to_upper()
	b.toggle_mode = true
	b.focus_mode = Control.FOCUS_NONE
	var f := FontVariation.new()
	f.base_font = UIKit.CONDENSED_BOLD
	f.spacing_glyph = 3
	b.add_theme_font_override("font", f)
	b.add_theme_font_size_override("font_size", 19)
	var n := StyleBoxFlat.new()
	n.bg_color = Color.TRANSPARENT
	n.content_margin_left = 18
	n.content_margin_right = 18
	n.content_margin_top = 10
	n.content_margin_bottom = 12
	var on := n.duplicate() as StyleBoxFlat
	on.border_color = UIKit.BRASS
	on.border_width_bottom = 2
	b.add_theme_stylebox_override("normal", n)
	b.add_theme_stylebox_override("hover", n)
	b.add_theme_stylebox_override("pressed", on)
	b.add_theme_stylebox_override("hover_pressed", on)
	b.add_theme_color_override("font_color", UIKit.MUTED)
	b.add_theme_color_override("font_hover_color", UIKit.BONE)
	b.add_theme_color_override("font_pressed_color", Color.WHITE)
	b.add_theme_color_override("font_hover_pressed_color", Color.WHITE)
	return b


func _select(i: int) -> void:
	_current = wrapi(i, 0, _pages.size())
	for j in _pages.size():
		_pages[j].visible = j == _current
		_tab_buttons[j].button_pressed = j == _current
	UISound.hush(120)
	var first := _first_focusable(_pages[_current])
	if first:
		first.grab_focus()
	UISound.play("hover")


func _first_focusable(n: Node) -> Control:
	for c in n.get_children():
		if c is Control and (c as Control).focus_mode == Control.FOCUS_ALL and (c as Control).visible:
			return c
		var deep := _first_focusable(c)
		if deep:
			return deep
	return null


func _page(holder: Control, rows: Array) -> Control:
	var scroll := ScrollContainer.new()
	UIKit.full_rect(scroll)
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	holder.add_child(scroll)
	var list := VBoxContainer.new()
	list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	list.add_theme_constant_override("separation", 4)
	scroll.add_child(list)
	for r in rows:
		list.add_child(_row(r))
	return scroll


func _row(r: Array) -> Control:
	var kind: String = r[0]
	var row := PanelContainer.new()
	row.focus_mode = Control.FOCUS_ALL
	var n := StyleBoxFlat.new()
	n.bg_color = Color(1, 1, 1, 0.025)
	n.content_margin_left = 22
	n.content_margin_right = 22
	n.content_margin_top = 12
	n.content_margin_bottom = 12
	var h := n.duplicate() as StyleBoxFlat
	h.bg_color = Color(0.80, 0.64, 0.38, 0.12)
	h.border_color = UIKit.BRASS
	h.border_width_left = 3
	row.add_theme_stylebox_override("panel", n)
	var line := HBoxContainer.new()
	line.add_theme_constant_override("separation", 20)
	line.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.add_child(line)
	var name_label := UIKit.label(r[1], 21, UIKit.BONE, UIKit.BODY_MEDIUM)
	name_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	line.add_child(name_label)
	var key: String = r[2]
	var desc: String = r[r.size() - 1]
	var adjust: Callable
	match kind:
		"slider":
			var s := HSlider.new()
			s.min_value = r[3]
			s.max_value = r[4]
			s.step = r[5]
			s.value = Settings.get_value(key)
			s.custom_minimum_size = Vector2(260, 24)
			s.focus_mode = Control.FOCUS_NONE
			s.size_flags_vertical = Control.SIZE_SHRINK_CENTER
			var v := UIKit.label("", 19, UIKit.PARCHMENT, UIKit.CONDENSED_BOLD)
			v.custom_minimum_size.x = 64
			v.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
			var fmt := func(x: float) -> String:
				if key == "fov":
					return "%d°" % int(x)
				if key in ["mouse_sensitivity", "pad_look"]:
					return "%.2f" % x
				return "%d%%" % int(round(x * 100.0))
			v.text = fmt.call(s.value)
			s.value_changed.connect(func(x):
				v.text = fmt.call(x)
				Settings.set_value(key, x))
			line.add_child(s)
			line.add_child(v)
			adjust = func(dir: int): s.value += s.step * dir * (5 if s.step < 0.05 else 1)
		"toggle", "choice":
			var options: Array = ["Off", "On"] if kind == "toggle" else r[3]
			var get_index := func() -> int:
				var val = Settings.get_value(key)
				return (1 if val else 0) if kind == "toggle" else int(val)
			var sel := HBoxContainer.new()
			sel.add_theme_constant_override("separation", 14)
			sel.custom_minimum_size.x = 260 + 64 + 20
			sel.alignment = BoxContainer.ALIGNMENT_END
			var left := _arrow("‹")
			var val_label := UIKit.label(options[get_index.call()].to_upper(), 19, UIKit.PARCHMENT, UIKit.CONDENSED_BOLD)
			val_label.custom_minimum_size.x = 120
			val_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
			var right := _arrow("›")
			sel.add_child(left)
			sel.add_child(val_label)
			sel.add_child(right)
			line.add_child(sel)
			adjust = func(dir: int):
				var idx := wrapi(get_index.call() + dir, 0, options.size())
				Settings.set_value(key, idx == 1 if kind == "toggle" else idx)
				val_label.text = options[idx].to_upper()
				UISound.play("hover")
			left.pressed.connect(adjust.bind(-1))
			right.pressed.connect(adjust.bind(1))
			row.gui_input.connect(func(e):
				if e is InputEventMouseButton and e.pressed and e.button_index == MOUSE_BUTTON_LEFT:
					adjust.call(1))
	row.mouse_entered.connect(func(): row.grab_focus())
	row.focus_entered.connect(func():
		row.add_theme_stylebox_override("panel", h)
		_desc.text = desc
		UISound.play("hover"))
	row.focus_exited.connect(func(): row.add_theme_stylebox_override("panel", n))
	row.gui_input.connect(func(e):
		if e.is_action_pressed("ui_left"):
			adjust.call(-1)
			row.accept_event()
		elif e.is_action_pressed("ui_right"):
			adjust.call(1)
			row.accept_event())
	return row


func _arrow(t: String) -> Button:
	var b := Button.new()
	b.text = t
	b.flat = true
	b.focus_mode = Control.FOCUS_NONE
	b.add_theme_font_override("font", UIKit.TITLE_FONT)
	b.add_theme_font_size_override("font_size", 26)
	b.add_theme_color_override("font_color", UIKit.BRASS)
	b.add_theme_color_override("font_hover_color", Color.WHITE)
	return b


func _controls_page(holder: Control) -> Control:
	var scroll := ScrollContainer.new()
	UIKit.full_rect(scroll)
	holder.add_child(scroll)
	var list := VBoxContainer.new()
	list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	list.add_theme_constant_override("separation", 4)
	scroll.add_child(list)
	var binds := [
		["Move / Steer horse", "W A S D", "LS"], ["Look / Aim", "Mouse", "RS"], ["Fire", "Left mouse", "RT"], ["Aim down the sights", "Right mouse (hold)", "LT"],
		["Sprint / Horse gallop", "Shift (hold)", "L3"], ["Quickstep dodge", "Ctrl / Alt", "B"], ["Jump / Horse jump", "Space", "A"],
		["Fan the hammer", "F", "RB"], ["Pistol-whip parry", "Q", "Y"], ["Reload", "R", "X"], ["Choose a special round", "X (hold)", "LB"],
		["Drink a tonic (heals 45)", "T", "DU"], ["Inspect revolver", "V", "R3"], ["Tip your hat", "G", "DD"],
		["Interact / Mount horse", "E", "X"], ["Dismount / Leave", "E", "B"], ["Whistle for horse", "H", "DL"], ["Journal & Map", "J", "DR"], ["Pause", "Esc", "MENU"],
	]
	for b in binds:
		var row := PanelContainer.new()
		var s := StyleBoxFlat.new()
		s.bg_color = Color(1, 1, 1, 0.025)
		s.content_margin_left = 22
		s.content_margin_right = 22
		s.content_margin_top = 12
		s.content_margin_bottom = 12
		row.add_theme_stylebox_override("panel", s)
		var line := HBoxContainer.new()
		row.add_child(line)
		var l := UIKit.label(b[0], 21, UIKit.BONE, UIKit.BODY_MEDIUM)
		l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		line.add_child(l)
		line.add_theme_constant_override("separation", 14)
		var k := UIKit.key_cap(b[1], 16)
		k.never_pad = true
		line.add_child(k)
		var slot := CenterContainer.new()
		slot.custom_minimum_size.x = 64
		var c := UIKit.key_cap("", 16, b[2])
		c.always_pad = true
		slot.add_child(c)
		line.add_child(slot)
		list.add_child(row)
	return scroll


func _unhandled_input(event: InputEvent) -> void:
	if not is_visible_in_tree():
		return
	if event.is_action_pressed("ui_cancel"):
		close()
		get_viewport().set_input_as_handled()
	elif event is InputEventKey and event.pressed and not event.echo:
		if event.keycode == KEY_Q:
			_select(_current - 1)
			get_viewport().set_input_as_handled()
		elif event.keycode == KEY_E:
			_select(_current + 1)
			get_viewport().set_input_as_handled()


func close() -> void:
	Settings.save()
	UISound.play("back")
	closed.emit()
