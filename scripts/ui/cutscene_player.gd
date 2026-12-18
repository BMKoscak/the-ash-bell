extends Control
## Plays one cutscene: a video (Ogg Theora) when present, else still shots with slow camera
## moves. Letterboxed, subtitled, hold any skip key to skip.
##
## data = {
##   "video": "res://assets/video/cutscenes/prologue.ogv",     (optional)
##   "shots": [{"image": "res://...jpg", "seconds": 6.0, "zoom": [1.0, 1.12], "pan": [[0,0],[0.03,-0.01]]}],
##   "music": "res://audio/...",                               (optional, under stills only)
##   "lines": [{"at": 0.5, "for": 4.0, "who": "Mara", "text": "..."}],
##   "card": {"at": 1.0, "for": 4.0, "kicker": "Chapter I", "title": "The Ash Bell"}   (optional)
## }

signal finished

const SKIP_HOLD := 1.0

var data: Dictionary = {}
var cutscene_id := ""

var _t := 0.0
var _length := 0.0
var _video: VideoStreamPlayer
var _video_done := false
var _shot_rects: Array[TextureRect] = []
var _shots: Array = []
var _shot_starts: Array[float] = []
var _music: AudioStreamPlayer
var _sub_name: Label
var _sub_text: Label
var _sub_box: VBoxContainer
var _card: VBoxContainer
var _skip_row: HBoxContainer
var _skip_ring: Control
var _skip_hold := 0.0
var _skip_visible_t := -10.0
var _done := false
var _bars: Array[ColorRect] = []
var _voice: AudioStreamPlayer
var _spoken := {}


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	UIKit.full_rect(self)
	theme = UIKit.theme()
	mouse_filter = Control.MOUSE_FILTER_STOP
	var live := bool(data.get("live", false))
	if live:
		# In-engine scene: the world keeps running underneath; only bars and subtitles here.
		_length = float(data.get("length", 8.0))
	else:
		var bg := ColorRect.new()
		bg.color = Color.BLACK
		UIKit.full_rect(bg)
		add_child(bg)

		var video_path: String = data.get("video", "")
		if video_path != "" and ResourceLoader.exists(video_path):
			_video = VideoStreamPlayer.new()
			_video.stream = load(video_path)
			_video.expand = true
			_video.bus = "Cinematic"
			UIKit.full_rect(_video)
			add_child(_video)
			_video.finished.connect(func() -> void: _video_done = true)
			_video.play()
			_length = _video.get_stream_length() if _video.get_stream_length() > 0.0 else float(data.get("length", 30.0))
		else:
			_build_shots()

	if data.has("music") and ResourceLoader.exists(data.music):
		_music = AudioStreamPlayer.new()
		_music.stream = load(data.music)
		_music.bus = "Music"
		# Under a filmed clip the score sits beneath the clip's own ambience.
		_music.volume_db = -14.0 if _video else -8.0
		add_child(_music)
		_music.play(float(data.get("music_from", 0.0)))

	# Letterbox bars (2.39:1) slide in.
	for top in [true, false]:
		var bar := ColorRect.new()
		bar.color = Color.BLACK
		bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
		bar.anchor_right = 1.0
		if top:
			bar.anchor_bottom = 0.0
		else:
			bar.anchor_top = 1.0
			bar.anchor_bottom = 1.0
		add_child(bar)
		_bars.append(bar)
	if Settings.get_value("film_grain"):
		add_child(UIKit.film_grain(0.05))

	_build_card()
	_build_subtitles()
	_build_skip()
	resized.connect(_layout)
	_layout()


func _build_shots() -> void:
	_shots = data.get("shots", [])
	var t := 0.0
	for s in _shots:
		_shot_starts.append(t)
		t += float(s.get("seconds", 6.0))
		var rect := TextureRect.new()
		if ResourceLoader.exists(s.get("image", "")):
			rect.texture = load(s.image)
		rect.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		rect.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
		rect.modulate.a = 0.0
		rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
		add_child(rect)
		_shot_rects.append(rect)
	_length = maxf(t, float(data.get("length", 0.0)))
	if _length <= 0.0:
		_length = 8.0


func _build_card() -> void:
	if not data.has("card"):
		return
	_card = VBoxContainer.new()
	_card.alignment = BoxContainer.ALIGNMENT_CENTER
	_card.add_theme_constant_override("separation", 12)
	_card.mouse_filter = Control.MOUSE_FILTER_IGNORE
	UIKit.full_rect(_card)
	var c: Dictionary = data.card
	var kicker := UIKit.shadowed(UIKit.caps(c.get("kicker", ""), 20, UIKit.BRASS, 8))
	kicker.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_card.add_child(kicker)
	var t := UIKit.shadowed(UIKit.title(c.get("title", ""), 74, UIKit.BONE, 10), 0.9)
	t.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_card.add_child(t)
	if c.has("sub"):
		var s := UIKit.shadowed(UIKit.label(c.sub, 26, UIKit.PARCHMENT, UIKit.SERIF_ITALIC))
		s.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		_card.add_child(s)
	_card.modulate.a = 0.0
	add_child(_card)


func _build_subtitles() -> void:
	_sub_box = VBoxContainer.new()
	_sub_box.alignment = BoxContainer.ALIGNMENT_END
	_sub_box.add_theme_constant_override("separation", 2)
	_sub_box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_sub_name = UIKit.shadowed(UIKit.caps("", 17, UIKit.BRASS, 3), 0.95)
	_sub_name.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_sub_box.add_child(_sub_name)
	var sub_size: int = [24, 28, 34][clampi(int(Settings.get_value("subtitle_size")), 0, 2)]
	_sub_text = UIKit.shadowed(UIKit.label("", sub_size, UIKit.BONE, UIKit.BODY_MEDIUM), 0.95)
	_sub_text.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_sub_text.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_sub_box.add_child(_sub_text)
	_sub_box.modulate.a = 0.0
	add_child(_sub_box)


func _build_skip() -> void:
	_skip_row = HBoxContainer.new()
	_skip_row.add_theme_constant_override("separation", 12)
	_skip_row.alignment = BoxContainer.ALIGNMENT_END
	_skip_row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_skip_ring = Control.new()
	_skip_ring.custom_minimum_size = Vector2(26, 26)
	_skip_ring.draw.connect(_draw_ring)
	_skip_row.add_child(_skip_ring)
	_skip_row.add_child(UIKit.caps("Hold  to skip", 16, UIKit.PARCHMENT, 3))
	_skip_row.modulate.a = 0.0
	add_child(_skip_row)


func _draw_ring() -> void:
	var c := _skip_ring.size * 0.5
	_skip_ring.draw_arc(c, 11.0, 0.0, TAU, 40, Color(1, 1, 1, 0.22), 2.0, true)
	if _skip_hold > 0.0:
		_skip_ring.draw_arc(c, 11.0, -PI * 0.5, -PI * 0.5 + TAU * (_skip_hold / SKIP_HOLD), 40, UIKit.BRASS, 2.5, true)


func _layout() -> void:
	var s := size
	var bar_h := maxf(0.0, (s.y - s.x / 2.39) * 0.5)
	_bars[0].offset_bottom = bar_h
	_bars[1].offset_top = -bar_h
	_sub_box.position = Vector2(s.x * 0.15, s.y - bar_h - 150)
	_sub_box.size = Vector2(s.x * 0.7, 130)
	_skip_row.position = Vector2(s.x - 320, s.y - maxf(bar_h, 40) * 0.5 - 16)
	_skip_row.size = Vector2(280, 32)
	for r in _shot_rects:
		r.pivot_offset = s * 0.5
		r.size = s
	if _card:
		_card.set_deferred("size", s)


func _process(delta: float) -> void:
	if _done:
		return
	_t += minf(delta, CineDirector.MAX_STEP)
	# Stills: crossfade and drift.
	for i in _shot_rects.size():
		var start: float = _shot_starts[i]
		var shot: Dictionary = _shots[i]
		var dur := float(shot.get("seconds", 6.0))
		var local := (_t - start) / dur
		var fade_in := 1.0 if i == 0 and _t > 0.0 else smoothstep(0.0, 0.9 / dur, local)
		if i == 0:
			fade_in = smoothstep(0.0, 1.2, _t)
		var fade_out := 1.0 - smoothstep(1.0 - 0.9 / dur, 1.0, local) if i < _shot_rects.size() - 1 else 1.0
		var a := clampf(fade_in * fade_out, 0.0, 1.0) if local >= 0.0 and local <= 1.15 else 0.0
		if i == _shot_rects.size() - 1 and local > 1.0:
			a = 1.0
		_shot_rects[i].modulate.a = a
		if a > 0.0:
			var k := clampf(local, 0.0, 1.0)
			k = k * k * (3.0 - 2.0 * k) * 0.6 + k * 0.4
			var z: Array = shot.get("zoom", [1.02, 1.12])
			var zoom := lerpf(float(z[0]), float(z[1]), k)
			_shot_rects[i].scale = Vector2(zoom, zoom)
			var p: Array = shot.get("pan", [[0, 0], [0, 0]])
			var from := Vector2(p[0][0], p[0][1])
			var to := Vector2(p[1][0], p[1][1])
			_shot_rects[i].position = from.lerp(to, k) * size
	# Title card.
	if _card:
		var c: Dictionary = data.card
		var at := float(c.get("at", 1.0))
		var dur := float(c.get("for", 4.0))
		_card.modulate.a = smoothstep(at, at + 1.2, _t) * (1.0 - smoothstep(at + dur - 1.0, at + dur, _t))
	# Voice: each line speaks once, from audio/vo/<cutscene>_<index>.ogg when it exists.
	var lines: Array = data.get("lines", [])
	for i in lines.size():
		if not _spoken.has(i) and _t >= float(lines[i].at):
			_spoken[i] = true
			_speak("res://audio/vo/%s_%d.ogg" % [cutscene_id, i])
	if _music and _voice and _voice.playing:
		_music.volume_db = move_toward(_music.volume_db, -22.0, delta * 30.0)
	# Subtitles.
	var line: Dictionary = {}
	for l in lines:
		if _t >= float(l.at) and _t < float(l.at) + float(l.get("for", 3.5)):
			line = l
	if Settings.get_value("subtitles") and not line.is_empty():
		_sub_name.text = String(line.get("who", "")).to_upper()
		_sub_name.visible = _sub_name.text != ""
		_sub_text.text = line.text
		var la := float(line.at)
		var lf := float(line.get("for", 3.5))
		_sub_box.modulate.a = smoothstep(la, la + 0.3, _t) * (1.0 - smoothstep(la + lf - 0.3, la + lf, _t))
	else:
		_sub_box.modulate.a = move_toward(_sub_box.modulate.a, 0.0, delta * 4.0)
	# Skip.
	var holding := Input.is_key_pressed(KEY_SPACE) or Input.is_key_pressed(KEY_ENTER) or Input.is_key_pressed(KEY_ESCAPE) \
		or Input.is_mouse_button_pressed(MOUSE_BUTTON_LEFT) or Input.is_joy_button_pressed(0, JOY_BUTTON_A)
	if holding and _t > 0.4:
		_skip_hold += delta
		_skip_visible_t = _t
	else:
		_skip_hold = move_toward(_skip_hold, 0.0, delta * 2.5)
	_skip_row.modulate.a = move_toward(_skip_row.modulate.a, 1.0 if _t - _skip_visible_t < 2.5 else 0.0, delta * 3.0)
	_skip_ring.queue_redraw()
	if _skip_hold >= SKIP_HOLD:
		_finish()
		return
	if _music:
		var tail := _length - _t
		if tail < 1.5:
			_music.volume_db = lerpf(-40.0, -14.0 if _video else -8.0, clampf(tail / 1.5, 0.0, 1.0))
	# A filmed cutscene holds on black for any title card still showing.
	if _video and not _video_done and _length > 0.0 and _t >= _length + 0.75:
		_video_done = true
	var card_end := 0.0
	if data.has("card"):
		card_end = float(data.card.get("at", 1.0)) + float(data.card.get("for", 4.0))
	if (_video == null and _t >= _length) or (_video_done and _t >= card_end):
		_finish()


func _input(event: InputEvent) -> void:
	if event is InputEventKey or event is InputEventMouseButton or event is InputEventJoypadButton:
		if event.is_pressed():
			_skip_visible_t = _t
		get_viewport().set_input_as_handled()


func _speak(path: String) -> void:
	if not ResourceLoader.exists(path):
		return
	if _voice == null:
		_voice = AudioStreamPlayer.new()
		_voice.name = "Voice"
		_voice.bus = "Cinematic"
		_voice.process_mode = Node.PROCESS_MODE_ALWAYS
		add_child(_voice)
	_voice.stream = load(path)
	_voice.play()


func _finish() -> void:
	if _done:
		return
	_done = true
	if _voice:
		_voice.stop()
	if _video:
		_video.paused = true
	finished.emit()
