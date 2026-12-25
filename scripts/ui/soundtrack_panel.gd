extends Control
## Soundtrack: listen to the whole score from the menu, and find the MP3 copy that ships
## beside the game (Soundtrack/ next to the .exe) or on the itch.io page.

signal closed
signal playing_changed(is_playing: bool)

const TRACKS_JSON := "res://data/soundtrack.json"
const STORE_URL := "https://blind-dragon-studios.itch.io/the-ash-bell"

var _tracks: Array = []
var _rows: Array[Button] = []
var _player: AudioStreamPlayer
var _current := -1
var _now_title: Label
var _now_note: Label
var _time: Label
var _bar: ProgressBar
var _play_btn: Button


func _ready() -> void:
	UIKit.full_rect(self)
	theme = UIKit.theme()
	process_mode = Node.PROCESS_MODE_ALWAYS
	var f := FileAccess.open(TRACKS_JSON, FileAccess.READ)
	if f:
		var parsed = JSON.parse_string(f.get_as_text())
		if parsed is Array:
			for t in parsed:
				if ResourceLoader.exists(String(t.file)):
					_tracks.append(t)
	_player = AudioStreamPlayer.new()
	_player.bus = "Music"
	_player.finished.connect(func(): _play(( _current + 1) % maxi(_tracks.size(), 1)))
	add_child(_player)

	var dim := ColorRect.new()
	dim.color = Color(0, 0, 0, 0.55)
	UIKit.full_rect(dim)
	add_child(dim)
	var root := VBoxContainer.new()
	root.add_theme_constant_override("separation", 0)
	UIKit.full_rect(root)
	root.offset_left = 110
	root.offset_right = -110
	root.offset_top = 90
	root.offset_bottom = -92
	add_child(root)
	root.add_child(UIKit.caps("Original score", 18, UIKit.BRASS, 8))
	root.add_child(UIKit.title("Soundtrack", 52, UIKit.BONE, 6))
	var gap := Control.new()
	gap.custom_minimum_size.y = 22
	root.add_child(gap)

	var body := HBoxContainer.new()
	body.size_flags_vertical = Control.SIZE_EXPAND_FILL
	body.add_theme_constant_override("separation", 70)
	root.add_child(body)

	# Track list.
	var scroll := ScrollContainer.new()
	scroll.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	scroll.size_flags_stretch_ratio = 1.3
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	scroll.follow_focus = true
	body.add_child(scroll)
	var list := VBoxContainer.new()
	list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	list.add_theme_constant_override("separation", 0)
	scroll.add_child(list)
	for i in _tracks.size():
		var b := UIKit.menu_button("%02d   %s" % [i + 1, _tracks[i].title], 20)
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		b.pressed.connect(_play.bind(i))
		b.focus_entered.connect(_preview_note.bind(i))
		list.add_child(b)
		_rows.append(b)

	# Now playing.
	var side := VBoxContainer.new()
	side.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	side.add_theme_constant_override("separation", 12)
	body.add_child(side)
	side.add_child(UIKit.caps("Now playing", 15, UIKit.MUTED, 5))
	_now_title = UIKit.title("—", 34, UIKit.BONE, 4)
	_now_title.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	side.add_child(_now_title)
	_now_note = UIKit.label("Pick a track to listen.", 21, UIKit.PARCHMENT, UIKit.SERIF_ITALIC)
	_now_note.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	side.add_child(_now_note)
	_bar = ProgressBar.new()
	_bar.show_percentage = false
	_bar.custom_minimum_size.y = 4
	_bar.max_value = 1.0
	var bg := StyleBoxFlat.new()
	bg.bg_color = Color(1, 1, 1, 0.1)
	var fill := StyleBoxFlat.new()
	fill.bg_color = UIKit.BRASS
	_bar.add_theme_stylebox_override("background", bg)
	_bar.add_theme_stylebox_override("fill", fill)
	_bar.gui_input.connect(_on_bar_input)
	side.add_child(_bar)
	_time = UIKit.caps("0:00 / 0:00", 15, UIKit.MUTED, 2)
	side.add_child(_time)
	var controls := HBoxContainer.new()
	controls.add_theme_constant_override("separation", 10)
	side.add_child(controls)
	var prev := UIKit.action_button("Prev")
	prev.pressed.connect(func(): _play(posmod(_current - 1, _tracks.size())))
	controls.add_child(prev)
	_play_btn = UIKit.action_button("Play", true)
	_play_btn.pressed.connect(_toggle)
	controls.add_child(_play_btn)
	var nxt := UIKit.action_button("Next")
	nxt.pressed.connect(func(): _play((_current + 1) % _tracks.size()))
	controls.add_child(nxt)
	var spacer := Control.new()
	spacer.custom_minimum_size.y = 26
	side.add_child(spacer)
	side.add_child(UIKit.caps("Take it with you", 15, UIKit.MUTED, 5))
	var dl_note := UIKit.label("The full score ships as MP3 files in the Soundtrack folder beside the game, and as a separate download on the store page.", 18, UIKit.MUTED, UIKit.BODY_FONT)
	dl_note.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	side.add_child(dl_note)
	var dl_row := HBoxContainer.new()
	dl_row.add_theme_constant_override("separation", 10)
	side.add_child(dl_row)
	var open := UIKit.action_button("Open soundtrack folder")
	open.pressed.connect(_open_folder)
	dl_row.add_child(open)
	var store := UIKit.action_button("Store page")
	store.pressed.connect(func(): OS.shell_open(STORE_URL))
	dl_row.add_child(store)

	var foot := UIKit.hint_bar([["Enter", "Play"], ["Space", "Pause"], ["Esc", "Back"]])
	foot.anchor_top = 1.0
	foot.anchor_bottom = 1.0
	foot.offset_left = 110
	foot.offset_top = -60
	foot.offset_bottom = -30
	add_child(foot)
	if not _rows.is_empty():
		_rows[0].grab_focus.call_deferred()


func soundtrack_dir() -> String:
	return OS.get_executable_path().get_base_dir().path_join("Soundtrack")


func _open_folder() -> void:
	var dir := soundtrack_dir()
	if DirAccess.dir_exists_absolute(dir):
		OS.shell_open(dir)
	else:
		OS.shell_open(STORE_URL)


func _preview_note(i: int) -> void:
	if _current < 0:
		_now_note.text = String(_tracks[i].get("note", ""))


func _play(i: int) -> void:
	if _tracks.is_empty():
		return
	_current = i
	var stream = load(String(_tracks[i].file))
	if stream is AudioStreamWAV:
		stream = stream.duplicate()
		stream.loop_mode = AudioStreamWAV.LOOP_DISABLED
	elif stream is AudioStreamOggVorbis or stream is AudioStreamMP3:
		stream = stream.duplicate()
		stream.loop = false
	_player.stream = stream
	_player.play()
	_now_title.text = String(_tracks[i].title).to_upper()
	_now_note.text = String(_tracks[i].get("note", ""))
	for r in _rows.size():
		_rows[r].add_theme_color_override("font_color", UIKit.BRASS if r == i else Color(UIKit.PARCHMENT, 0.78))
	_play_btn.text = "PAUSE"
	playing_changed.emit(true)


func _toggle() -> void:
	if _current < 0:
		_play(0)
		return
	_player.stream_paused = not _player.stream_paused
	_play_btn.text = "PLAY" if _player.stream_paused else "PAUSE"
	playing_changed.emit(not _player.stream_paused)


func _on_bar_input(event: InputEvent) -> void:
	if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT and _player.stream:
		var k := clampf(event.position.x / maxf(_bar.size.x, 1.0), 0.0, 1.0)
		_player.seek(k * _player.stream.get_length())


func _process(_delta: float) -> void:
	if _player.stream and _player.playing:
		var len := _player.stream.get_length()
		var pos := _player.get_playback_position()
		_bar.value = pos / maxf(len, 0.01)
		_time.text = "%s / %s" % [_mmss(pos), _mmss(len)]


static func _mmss(s: float) -> String:
	return "%d:%02d" % [int(s) / 60, int(s) % 60]


func close() -> void:
	_player.stop()
	playing_changed.emit(false)
	closed.emit()
	queue_free()


func _unhandled_input(event: InputEvent) -> void:
	if not is_visible_in_tree():
		return
	if event.is_action_pressed("ui_cancel"):
		close()
		get_viewport().set_input_as_handled()
	elif event is InputEventKey and event.pressed and not event.echo and event.keycode == KEY_SPACE:
		_toggle()
		get_viewport().set_input_as_handled()
