extends Control
## Title screen: press-any-key, main list, chapter select, settings, credits, quit.

const MENU_VIDEO := "res://assets/video/menu_loop.ogv"
const MENU_ART := "res://assets/ui/the_ash_bell_title_art.jpg"
const LOGO := "res://assets/brand/the_ash_bell_logo.png"
const MENU_MUSIC := "res://audio/red_hollow_theme.wav"
const SETTINGS_PANEL := preload("res://scripts/ui/settings_panel.gd")
const SOUNDTRACK_PANEL := preload("res://scripts/ui/soundtrack_panel.gd")

static var _attract_done := false

var _bg_art: TextureRect
var _video: VideoStreamPlayer
var _music: AudioStreamPlayer
var _wind: AudioStreamPlayer
var _attract: Control
var _main: Control
var _list: VBoxContainer
var _chapters: Control
var _chapter_grid: GridContainer
var _credits: Control
var _settings: Control
var _soundtrack: Control
var _confirm: Control
var _grain_overlay: ColorRect
var _music_tw: Tween
var _logo: VBoxContainer
var _t := 0.0
var _credits_scroll: Control
var _credits_y := 0.0


func _ready() -> void:
	set_meta("manages_fade", true)
	UIKit.full_rect(self)
	theme = UIKit.theme()
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	get_tree().paused = false
	_build_background()
	_build_logo()
	_build_main()
	_build_chapters()
	_build_credits()
	_build_attract()
	_grain_overlay = UIKit.film_grain(0.03)
	_grain_overlay.visible = bool(Settings.get_value("film_grain")) and OS.has_environment("ASHBELL_STILL_MENU")
	add_child(_grain_overlay)
	Settings.changed.connect(func():
		if _grain_overlay:
			_grain_overlay.visible = bool(Settings.get_value("film_grain")) and OS.has_environment("ASHBELL_STILL_MENU"))
	_music = AudioStreamPlayer.new()
	_music.bus = "Music"
	var theme_path: String = Winter.MENU_THEME if Winter.on() else MENU_MUSIC
	if ResourceLoader.exists(theme_path):
		var orig = load(theme_path)
		var stream = orig.duplicate() if orig is AudioStreamWAV else orig
		if stream is AudioStreamWAV:
			stream.loop_mode = AudioStreamWAV.LOOP_FORWARD
			stream.loop_begin = 0
			stream.loop_end = int(stream.get_length() * stream.mix_rate)
		elif stream is AudioStreamOggVorbis:
			stream.loop = true
		_music.stream = stream
	_music.volume_db = -40.0
	add_child(_music)
	_music.play()
	create_tween().tween_property(_music, "volume_db", -8.0, 3.0)
	_wind = AudioStreamPlayer.new()
	_wind.bus = "Ambience"
	if ResourceLoader.exists("res://audio/sfx/red_hollow_wind_loop.wav"):
		var orig_w = load("res://audio/sfx/red_hollow_wind_loop.wav")
		var w = orig_w.duplicate() if orig_w is AudioStreamWAV else orig_w
		w.loop_mode = AudioStreamWAV.LOOP_FORWARD
		w.loop_begin = 0
		w.loop_end = int(w.get_length() * w.mix_rate)
		_wind.stream = w
		_wind.volume_db = -20.0
		add_child(_wind)
		_wind.play()
	if _attract_done:
		_attract.visible = false
		_show_main(false)
	else:
		_main.visible = false
		_logo.modulate.a = 0.0
	Game.fade_to(0.0, 1.4)


# ------------------------------------------------------------ building

func _build_background() -> void:
	var black := ColorRect.new()
	black.color = Color.BLACK
	UIKit.full_rect(black)
	add_child(black)
	if not OS.has_environment("ASHBELL_STILL_MENU"):
		var scene := MenuScene.new()
		add_child(scene)
		add_child(scene.grade_layer())
		var toll := AudioStreamPlayer.new()
		toll.bus = "SFX"
		toll.stream = load("res://audio/sfx/bell_toll.wav")
		toll.volume_db = -14.0
		add_child(toll)
		scene.bell.struck.connect(func(_s): toll.play())
	elif ResourceLoader.exists(MENU_VIDEO):
		_video = VideoStreamPlayer.new()
		_video.stream = load(MENU_VIDEO)
		_video.expand = true
		_video.loop = true
		_video.volume_db = -80.0
		UIKit.full_rect(_video)
		add_child(_video)
		_video.play()
	else:
		_bg_art = TextureRect.new()
		_bg_art.texture = load(MENU_ART)
		_bg_art.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		_bg_art.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
		UIKit.full_rect(_bg_art)
		add_child(_bg_art)
	add_child(_dust_particles())
	add_child(UIKit.side_shade(true, 0.94, 0.62))
	add_child(UIKit.vignette(0.75))


func _dust_particles() -> CPUParticles2D:
	var p := CPUParticles2D.new()
	p.amount = 140
	p.lifetime = 14.0
	p.preprocess = 14.0
	p.position = Vector2(-200, 450)
	p.emission_shape = CPUParticles2D.EMISSION_SHAPE_RECTANGLE
	p.emission_rect_extents = Vector2(50, 600)
	p.direction = Vector2(1, -0.12)
	p.spread = 14.0
	p.gravity = Vector2(0, 3)
	p.initial_velocity_min = 60.0
	p.initial_velocity_max = 190.0
	p.scale_amount_min = 0.8
	p.scale_amount_max = 3.0
	var ramp := Gradient.new()
	ramp.set_color(0, Color(1.0, 0.86, 0.66, 0.0))
	ramp.add_point(0.2, Color(1.0, 0.82, 0.60, 0.35))
	ramp.add_point(0.8, Color(1.0, 0.75, 0.50, 0.25))
	ramp.set_color(ramp.get_point_count() - 1, Color(1.0, 0.7, 0.45, 0.0))
	p.color_ramp = ramp
	return p


func _build_logo() -> void:
	_logo = VBoxContainer.new()
	_logo.add_theme_constant_override("separation", 0)
	_logo.position = Vector2(84, 70)
	_logo.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_logo)
	if ResourceLoader.exists(LOGO):
		# The game's logo: bell emblem over the Cinzel wordmark (tools/make_logo.py).
		var img := TextureRect.new()
		img.texture = load(LOGO)
		img.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		img.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT
		img.custom_minimum_size = Vector2(520, 309)
		img.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_logo.add_child(img)
		return
	_logo.add_child(UIKit.shadowed(UIKit.caps("A Red Hollow Story", 18, UIKit.BRASS, 9)))
	var t := UIKit.shadowed(UIKit.title("THE ASH", 96, UIKit.BONE, 10), 0.9)
	t.add_theme_constant_override("line_spacing", -20)
	_logo.add_child(t)
	var t2 := UIKit.shadowed(UIKit.title("BELL", 96, UIKit.BONE, 22), 0.9)
	_logo.add_child(t2)
	var r := UIKit.rule(300, Color(UIKit.BRASS, 0.7), 2)
	_logo.add_child(r)


func _build_main() -> void:
	_main = Control.new()
	UIKit.full_rect(_main)
	_main.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_main)
	_list = VBoxContainer.new()
	_list.add_theme_constant_override("separation", 2)
	_list.position = Vector2(88, 430)
	_list.custom_minimum_size = Vector2(520, 0)
	_main.add_child(_list)
	if Game.has_save():
		var cont := _entry("Continue", Game.continue_game)
		var sub := UIKit.caps(Game.last_saved_text(), 15, UIKit.MUTED, 3)
		sub.position = Vector2(0, 0)
		var holder := VBoxContainer.new()
		holder.add_theme_constant_override("separation", -6)
		_list.remove_child(cont)
		holder.add_child(cont)
		var m := MarginContainer.new()
		m.add_theme_constant_override("margin_left", 24)
		m.add_theme_constant_override("margin_bottom", 6)
		m.add_child(sub)
		holder.add_child(m)
		_list.add_child(holder)
	_entry("New Game", _on_new_game)
	_entry("Chapters", func(): _open(_chapters))
	_entry("Settings", _open_settings)
	_entry("Soundtrack", _open_soundtrack)
	_entry("Credits", func(): _open(_credits))
	_entry("Quit", Game.quit_game)

	var foot := UIKit.hint_bar([["Enter", "Select"], ["Esc", "Back"]])
	foot.anchor_top = 1.0
	foot.anchor_bottom = 1.0
	foot.offset_left = 110
	foot.offset_top = -70
	foot.offset_bottom = -40
	_main.add_child(foot)
	var studio := VBoxContainer.new()
	studio.anchor_left = 1.0
	studio.anchor_right = 1.0
	studio.anchor_top = 1.0
	studio.anchor_bottom = 1.0
	studio.offset_left = -420
	studio.offset_right = -60
	studio.offset_top = -86
	studio.offset_bottom = -36
	studio.alignment = BoxContainer.ALIGNMENT_END
	_main.add_child(studio)
	var s1 := UIKit.title("BLIND DRAGON STUDIOS", 16, Color(UIKit.PARCHMENT, 0.7), 5)
	s1.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	studio.add_child(s1)
	var s2 := UIKit.caps("v" + str(ProjectSettings.get_setting("application/config/version", "1.0")), 13, UIKit.DIM, 3)
	s2.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	studio.add_child(s2)


func _entry(text: String, cb: Callable) -> Button:
	var b := UIKit.menu_button(text, 30)
	b.pressed.connect(cb)
	_list.add_child(b)
	return b


func _build_attract() -> void:
	_attract = Control.new()
	UIKit.full_rect(_attract)
	add_child(_attract)
	var col := VBoxContainer.new()
	col.anchor_left = 0.0
	col.anchor_right = 1.0
	col.anchor_top = 1.0
	col.anchor_bottom = 1.0
	col.offset_top = -190
	col.offset_bottom = -110
	col.alignment = BoxContainer.ALIGNMENT_CENTER
	_attract.add_child(col)
	var l := UIKit.shadowed(UIKit.caps("Press any key", 22, UIKit.BONE, 10))
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.name = "Press"
	col.add_child(l)


func _build_chapters() -> void:
	_chapters = Control.new()
	UIKit.full_rect(_chapters)
	_chapters.visible = false
	add_child(_chapters)
	var dim := ColorRect.new()
	dim.color = Color(0.015, 0.014, 0.016, 0.62)
	UIKit.full_rect(dim)
	_chapters.add_child(dim)
	var margin := MarginContainer.new()
	UIKit.full_rect(margin)
	margin.add_theme_constant_override("margin_left", 90)
	margin.add_theme_constant_override("margin_right", 90)
	margin.add_theme_constant_override("margin_top", 72)
	margin.add_theme_constant_override("margin_bottom", 86)
	_chapters.add_child(margin)
	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation", 10)
	margin.add_child(col)
	col.add_child(UIKit.caps("Story", 17, UIKit.BRASS, 8))
	col.add_child(UIKit.title("Chapters", 48, UIKit.BONE, 6))
	col.add_child(UIKit.rule(280, Color(UIKit.BRASS, 0.5), 1))
	var gap := Control.new()
	gap.custom_minimum_size.y = 12
	col.add_child(gap)
	var scroll := ScrollContainer.new()
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	scroll.follow_focus = true
	col.add_child(scroll)
	_chapter_grid = GridContainer.new()
	_chapter_grid.columns = 4
	_chapter_grid.add_theme_constant_override("h_separation", 24)
	_chapter_grid.add_theme_constant_override("v_separation", 22)
	_chapter_grid.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	scroll.add_child(_chapter_grid)
	for ch in Game.CHAPTERS:
		_chapter_grid.add_child(_chapter_card(ch))
	var foot := UIKit.hint_bar([["Enter", "Play chapter"], ["Esc", "Back"]])
	foot.anchor_top = 1.0
	foot.anchor_bottom = 1.0
	foot.offset_left = 90
	foot.offset_top = -62
	foot.offset_bottom = -32
	_chapters.add_child(foot)


func _chapter_card(ch: Dictionary) -> Button:
	var locked: bool = ch.id > Game.unlocked_chapter and not Game.completed
	var b := Button.new()
	b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	b.custom_minimum_size = Vector2(360, 366)
	b.clip_contents = true
	b.focus_mode = Control.FOCUS_ALL
	b.disabled = locked
	var n := StyleBoxFlat.new()
	n.bg_color = Color(0.025, 0.023, 0.025, 0.78)
	n.border_color = Color(1, 1, 1, 0.14)
	n.set_border_width_all(1)
	n.set_corner_radius_all(3)
	var h := n.duplicate() as StyleBoxFlat
	h.border_color = UIKit.BRASS
	h.bg_color = Color(0.06, 0.05, 0.04, 0.88)
	h.set_border_width_all(2)
	b.add_theme_stylebox_override("normal", n)
	b.add_theme_stylebox_override("disabled", n)
	b.add_theme_stylebox_override("hover", h)
	b.add_theme_stylebox_override("focus", h)
	b.add_theme_stylebox_override("pressed", h)
	var inner := VBoxContainer.new()
	UIKit.full_rect(inner)
	inner.add_theme_constant_override("separation", 0)
	inner.mouse_filter = Control.MOUSE_FILTER_IGNORE
	b.add_child(inner)
	var art := TextureRect.new()
	var path: String = ch.art if ResourceLoader.exists(ch.art) else MENU_ART
	art.texture = load(path)
	art.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	art.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	art.custom_minimum_size.y = 178
	art.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	art.size_flags_vertical = Control.SIZE_EXPAND_FILL
	art.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var base_mod := Color(0.32, 0.32, 0.34) if locked else Color(0.84, 0.84, 0.84)
	art.modulate = base_mod
	inner.add_child(art)
	var pad := MarginContainer.new()
	pad.mouse_filter = Control.MOUSE_FILTER_IGNORE
	pad.add_theme_constant_override("margin_left", 20)
	pad.add_theme_constant_override("margin_right", 20)
	pad.add_theme_constant_override("margin_top", 12)
	pad.add_theme_constant_override("margin_bottom", 14)
	inner.add_child(pad)
	var info := VBoxContainer.new()
	info.add_theme_constant_override("separation", 3)
	info.mouse_filter = Control.MOUSE_FILTER_IGNORE
	pad.add_child(info)
	info.add_child(UIKit.caps(ch.name + ("   ·   locked" if locked else ("   ·   " + str(ch.get("place", "")))), 13, UIKit.BRASS if not locked else UIKit.DIM, 3))
	info.add_child(UIKit.title(ch.title, 25, UIKit.BONE if not locked else UIKit.DIM, 3))
	var bl := UIKit.label(ch.blurb if not locked else "Reach this chapter in the story to replay it.", 15, UIKit.MUTED)
	bl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	bl.max_lines_visible = 4
	bl.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	info.add_child(bl)
	b.mouse_entered.connect(func(): if not b.disabled: b.grab_focus())
	b.focus_entered.connect(func():
		UISound.play("hover")
		art.modulate = Color.WHITE if not locked else base_mod)
	b.focus_exited.connect(func(): art.modulate = base_mod)
	b.pressed.connect(func():
		UISound.play("start", -2.0)
		_music_out()
		Game.start_chapter(ch.id, true))
	return b


func _build_credits() -> void:
	_credits = Control.new()
	UIKit.full_rect(_credits)
	_credits.visible = false
	_credits.clip_contents = true
	add_child(_credits)
	var dim := ColorRect.new()
	dim.color = Color(0, 0, 0, 0.6)
	UIKit.full_rect(dim)
	_credits.add_child(dim)
	_credits_scroll = VBoxContainer.new()
	_credits_scroll.add_theme_constant_override("separation", 10)
	_credits_scroll.anchor_left = 0.5
	_credits_scroll.anchor_right = 0.5
	_credits_scroll.offset_left = -400
	_credits_scroll.offset_right = 400
	_credits.add_child(_credits_scroll)
	var lines := [
		["title", "THE ASH BELL"],
		["gap"],
		["head", "A Blind Dragon Studios game"],
		["gap"],
		["role", "Game direction"], ["name", "Blind Dragon Studios"],
		["role", "Score"], ["name", "Original cues composed with Google Flow Music and ElevenLabs Music"],
		["role", "Voices"], ["name", "Performed with ElevenLabs voices"],
		["role", "Sound design"], ["name", "ElevenLabs sound effects"],
		["role", "The Ash Bell"], ["name", "\"Bell near Udzo Monastery\" by Nik (CC BY 4.0)"],
		["role", "Cinematics & key art"], ["name", "Generated with Google Flow"],
		["role", "Boss, revolver and prop modelling"], ["name", "Blender"],
		["role", "Western town kit"], ["name", "\"Wild West Town\" by vinish (CC BY 4.0)"],
		["role", "Characters and stagecoach"], ["name", "CC0 western assets"],
		["role", "Character animation"], ["name", "Universal Animation Library 1 & 2 by Quaternius (CC0)"],
		["role", "Textures, lantern, barrels, boulders, shrubs"], ["name", "Poly Haven (CC0)"],
		["role", "Typefaces"], ["name", "Cinzel · Barlow · Cormorant (SIL Open Font License)"],
		["role", "Engine"], ["name", "Godot Engine 4.8"],
		["gap"],
		["head", "Full asset credits ship in ASSET_CREDITS.md"],
		["gap"], ["gap"],
		["title2", "Thank you for playing."],
	]
	for l in lines:
		var lab: Label
		match l[0]:
			"title": lab = UIKit.title(l[1], 60, UIKit.BONE, 10)
			"title2": lab = UIKit.label(l[1], 30, UIKit.PARCHMENT, UIKit.SERIF_ITALIC)
			"head": lab = UIKit.label(l[1], 24, UIKit.PARCHMENT, UIKit.SERIF_ITALIC)
			"role": lab = UIKit.caps(l[1], 15, UIKit.BRASS, 5)
			"name": lab = UIKit.label(l[1], 22, UIKit.BONE, UIKit.BODY_MEDIUM)
			"gap":
				lab = UIKit.label(" ", 30)
		lab.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		_credits_scroll.add_child(lab)
	var foot := UIKit.hint_bar([["Esc", "Back"]])
	foot.anchor_top = 1.0
	foot.anchor_bottom = 1.0
	foot.offset_left = 110
	foot.offset_top = -70
	foot.offset_bottom = -40
	_credits.add_child(foot)


# ------------------------------------------------------------ navigation

func _show_main(animated: bool = true) -> void:
	_main.visible = true
	for page in [_chapters, _credits]:
		page.visible = false
	if _settings:
		_settings.queue_free()
		_settings = null
	if _soundtrack:
		_soundtrack.queue_free()
		_soundtrack = null
	_logo.visible = true
	if animated:
		_logo.modulate.a = 0.0
		_main.modulate.a = 0.0
		var tw := create_tween().set_parallel()
		tw.tween_property(_logo, "modulate:a", 1.0, 0.6)
		tw.tween_property(_main, "modulate:a", 1.0, 0.55).set_delay(0.12)
		var i := 0
		for c in _list.get_children():
			(c as Control).modulate.a = 0.0
			tw.tween_property(c, "modulate:a", 1.0, 0.42).set_delay(0.08 + i * 0.045).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
			i += 1
	UISound.hush(200)
	_focus_first(_list)


func _focus_first(n: Node) -> void:
	for c in n.get_children():
		if c is Button and not c.disabled:
			c.grab_focus()
			return
		if c is Container:
			for cc in c.get_children():
				if cc is Button and not cc.disabled:
					cc.grab_focus()
					return


func _open(page: Control) -> void:
	_main.visible = false
	_logo.visible = false
	page.visible = true
	page.modulate.a = 0.0
	create_tween().tween_property(page, "modulate:a", 1.0, 0.35)
	if page == _credits:
		_credits_y = size.y
	UISound.hush(200)
	if page == _chapters and _chapter_grid:
		_focus_first(_chapter_grid)
	else:
		_focus_first(page.get_child(0) if page.get_child_count() > 0 else page)


func _open_settings() -> void:
	_main.visible = false
	_logo.visible = false
	_settings = SETTINGS_PANEL.new()
	add_child(_settings)
	_settings.closed.connect(func(): _show_main())


func _open_soundtrack() -> void:
	_main.visible = false
	_logo.visible = false
	_soundtrack = SOUNDTRACK_PANEL.new()
	add_child(_soundtrack)
	_soundtrack.playing_changed.connect(func(on: bool):
		if _music_tw and _music_tw.is_running():
			_music_tw.kill()
		_music_tw = create_tween()
		_music_tw.tween_property(_music, "volume_db", -60.0 if on else -8.0, 0.8))
	_soundtrack.closed.connect(func(): _show_main())


func _on_new_game() -> void:
	if Game.has_save():
		_confirm_dialog("Start a new game?", "Your chapter progress stays unlocked, but the story starts again from the beginning.", "New game", _begin_new_game)
	else:
		_begin_new_game()


func _begin_new_game() -> void:
	UISound.play("start", -2.0)
	_music_out()
	Game.new_game()


func _music_out() -> void:
	var tw := create_tween().set_parallel()
	tw.tween_property(_music, "volume_db", -60.0, 1.2)
	if _wind.stream:
		tw.tween_property(_wind, "volume_db", -60.0, 1.2)


func _confirm_dialog(heading: String, body: String, ok_text: String, ok: Callable) -> void:
	_confirm = Control.new()
	UIKit.full_rect(_confirm)
	add_child(_confirm)
	var dim := ColorRect.new()
	dim.color = Color(0, 0, 0, 0.65)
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
	panel.offset_top = -130
	panel.offset_bottom = 130
	_confirm.add_child(panel)
	var m := MarginContainer.new()
	for side in ["left", "right", "top", "bottom"]:
		m.add_theme_constant_override("margin_" + side, 36)
	panel.add_child(m)
	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation", 14)
	m.add_child(col)
	col.add_child(UIKit.title(heading, 30, UIKit.BONE, 3))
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
		_focus_first(_list)


func _input(event: InputEvent) -> void:
	if _attract.visible:
		if (event is InputEventKey or event is InputEventMouseButton or event is InputEventJoypadButton) and event.is_pressed():
			_attract_done = true
			UISound.play("confirm")
			var tw := create_tween()
			tw.tween_property(_attract, "modulate:a", 0.0, 0.35)
			tw.tween_callback(func():
				_attract.visible = false
				_show_main())
			get_viewport().set_input_as_handled()
		return
	if event.is_action_pressed("ui_cancel"):
		if _confirm:
			_close_confirm()
			UISound.play("back")
		elif _chapters.visible or _credits.visible:
			UISound.play("back")
			_show_main()
		else:
			return
		get_viewport().set_input_as_handled()


func _process(delta: float) -> void:
	_t += delta
	if _bg_art:
		var k := 1.06 + 0.035 * sin(_t * 0.05)
		_bg_art.pivot_offset = size * Vector2(0.4, 0.5)
		_bg_art.scale = Vector2(k, k)
		var mp := get_viewport().get_mouse_position()
		var mouse := Vector2(mp.x / maxf(size.x, 1.0), mp.y / maxf(size.y, 1.0)) - Vector2(0.5, 0.5)
		_bg_art.position = _bg_art.position.lerp(-mouse * 18.0, delta * 2.0)
	if _attract.visible:
		var press := _attract.find_child("Press", true, false) as Label
		if press:
			press.modulate.a = 0.45 + 0.55 * (0.5 + 0.5 * sin(_t * 2.4))
		_logo.modulate.a = minf(1.0, _logo.modulate.a + delta * 0.6)
	if _credits.visible:
		_credits_y -= delta * 42.0
		_credits_scroll.position.y = _credits_y
		if _credits_y < -_credits_scroll.size.y:
			_credits_y = size.y
