extends Node
## Game flow: save data, scene changes with fades and loading, cutscenes.

const SAVE_PATH := "user://save.cfg"
const MAIN_MENU := "res://scenes/main_menu.tscn"
const GAMEPLAY := "res://main.tscn"
const CUTSCENE_DATA := "res://data/cutscenes.json"
const CUTSCENE_PLAYER := preload("res://scripts/ui/cutscene_player.gd")
const LOADING_SCREEN := preload("res://scripts/ui/loading_screen.gd")

const CHAPTERS := [
	{
		"id": 1,
		"name": "Chapter I",
		"title": "The Ash Bell",
		"place": "Red Hollow  ·  1891",
		"blurb": "The chapel bell rang by itself, and the dead came back into the street. The Cinder Marshal keeps the chapel shut.",
		"art": "res://assets/ui/chapter_1.jpg",
		"intro": "prologue",
	},
	{
		"id": 2,
		"name": "Chapter II",
		"title": "The Red Vein",
		"place": "Beneath Red Hollow",
		"blurb": "The bell answered. Something knocked back from under the chapel floor. Mara is down there, and so is the Foreman.",
		"art": "res://assets/ui/chapter_2.jpg",
		"intro": "descent",
	},
	{
		"id": 3,
		"name": "Chapter III",
		"title": "Lights in Red Hollow",
		"place": "Red Hollow  ·  After dark",
		"blurb": "Every lamp in town is out and the dead walk Main Street. Light the signal fires for the survivors, then find out who is digging on Boot Hill.",
		"art": "res://assets/ui/chapter_3.jpg",
		"intro": "lights_intro",
	},
	{
		"id": 4,
		"name": "Chapter IV",
		"title": "Cinder Rest",
		"place": "Beneath the chapel  ·  1702",
		"blurb": "Under the crypt lies a whole town, buried whole in ash. Same street, same chapel, a hundred years older than Red Hollow. Somebody still lights its candles.",
		"art": "res://assets/ui/chapter_4.jpg",
		"intro": "cinder_rest_intro",
	},
	{
		"id": 5,
		"name": "Chapter V",
		"title": "The Choir",
		"place": "Cinder Rest  ·  the night after",
		"blurb": "The Hollow Choir walk the buried street in procession, lanterns swinging. Under the hoods are faces from Red Hollow. Take what they keep, and find the Cantor who keeps their time.",
		"art": "res://assets/ui/chapter_5.jpg",
		"intro": "choir_intro",
	},
	{
		"id": 6,
		"name": "Chapter VI",
		"title": "Sandoval's Confession",
		"place": "Red Hollow  ·  the third nightfall",
		"blurb": "Back above ground, Father Sandoval is waiting at the bell with the truth: he sang with the Choir, and Red Hollow was built to keep the Bell buried. Tonight the Choir comes for him.",
		"art": "res://assets/ui/chapter_6.jpg",
		"intro": "confession_intro",
	},
	{
		"id": 7,
		"name": "Chapter VII",
		"title": "Number Nine",
		"place": "Red Hollow halt  ·  Christmas Eve",
		"blurb": "A night train went into Coffin Creek with forty-three aboard, and it has run every night since. Board it, find out who sent it over a broken trestle, and stop it before it goes in again.",
		"art": "res://assets/ui/chapter_7.jpg",
		"intro": "number_nine_intro",
	},
	{
		"id": 8,
		"name": "Chapter VIII",
		"title": "The Foundry",
		"place": "Tolland Bell Works  ·  December",
		"blurb": "Smoke in the east, and one set of tracks in the snow. Somebody is still paying Tolland to pour bells, and the men on his night shift have been dead since August.",
		"art": "res://assets/ui/chapter_8.jpg",
		"intro": "foundry_intro",
	},
	{
		"id": 9,
		"name": "Chapter IX",
		"title": "Saltwell",
		"place": "Saltwell  ·  The day before New Year's Eve",
		"blurb": "A town with every lamp lit and nobody asking questions. The street runs the same way as Red Hollow's. The people are kind. They have been dead eleven years.",
		"art": "res://assets/ui/chapter_9.jpg",
		"intro": "saltwell_intro",
	},
	{
		"id": 10,
		"name": "Chapter X",
		"title": "The Great Bell",
		"place": "Under the salt  ·  New Year's Eve",
		"blurb": "Every bell on the line answers to one, and it hangs under the salt. The man who built it has been waiting to meet his family.",
		"art": "res://assets/ui/chapter_10.jpg",
		"intro": "great_bell_intro",
	},
]

## Chapter the gameplay scene should build when it loads.
var chapter_to_load := 1
## Whether the gameplay scene should play the chapter's intro cutscene first.
var play_intro := true
var unlocked_chapter := 1
var completed := false
var deaths := 0
## Last checkpoint reached (see Checkpoint), {} at the start of a chapter.
var checkpoint := {}

var _fade_layer: CanvasLayer
var _fade: ColorRect
var _overlay_layer: CanvasLayer
var _cutscenes := {}
var busy := false


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	_load_save()
	_overlay_layer = CanvasLayer.new()
	_overlay_layer.layer = 60
	add_child(_overlay_layer)
	_fade_layer = CanvasLayer.new()
	_fade_layer.layer = 120
	add_child(_fade_layer)
	_fade = ColorRect.new()
	_fade.color = Color(0, 0, 0, 0)
	_fade.mouse_filter = Control.MOUSE_FILTER_IGNORE
	UIKit.full_rect(_fade)
	_fade_layer.add_child(_fade)
	if FileAccess.file_exists(CUTSCENE_DATA):
		var parsed = JSON.parse_string(FileAccess.get_file_as_string(CUTSCENE_DATA))
		if parsed is Dictionary:
			_cutscenes = parsed


# ---------------------------------------------------------------- save data

func has_save() -> bool:
	return FileAccess.file_exists(SAVE_PATH)


func _load_save() -> void:
	var cfg := ConfigFile.new()
	if cfg.load(SAVE_PATH) != OK:
		return
	unlocked_chapter = cfg.get_value("progress", "chapter", 1)
	completed = cfg.get_value("progress", "completed", false)
	deaths = cfg.get_value("progress", "deaths", 0)
	endings = Array(cfg.get_value("progress", "endings", ["dawn"] if completed else []))
	var cp = cfg.get_value("progress", "checkpoint", {})
	checkpoint = cp if cp is Dictionary else {}


func save_progress(chapter: int, finished: bool = false) -> void:
	unlocked_chapter = maxi(unlocked_chapter, chapter)
	completed = completed or finished
	var cfg := ConfigFile.new()
	cfg.set_value("progress", "chapter", unlocked_chapter)
	cfg.set_value("progress", "completed", completed)
	cfg.set_value("progress", "deaths", deaths)
	cfg.set_value("progress", "endings", endings)
	cfg.set_value("progress", "checkpoint", checkpoint)
	cfg.set_value("progress", "saved_at", Time.get_datetime_string_from_system())
	cfg.save(SAVE_PATH)


func last_saved_text() -> String:
	var cfg := ConfigFile.new()
	if cfg.load(SAVE_PATH) != OK:
		return ""
	var c: int = cfg.get_value("progress", "chapter", 1)
	var ch: Dictionary = CHAPTERS[clampi(c, 1, CHAPTERS.size()) - 1]
	return "%s  ·  %s" % [ch.name, ch.title]


func chapter_info(n: int) -> Dictionary:
	return CHAPTERS[clampi(n, 1, CHAPTERS.size()) - 1]


# ---------------------------------------------------------------- flow

func new_game() -> void:
	unlocked_chapter = maxi(unlocked_chapter, 1)
	Journal.new_story()
	start_chapter(1, true)


func continue_game() -> void:
	start_chapter(int(checkpoint.get("chapter", unlocked_chapter)), false)


## From the pause menu: the whole chapter again, from its first step.
func restart_chapter() -> void:
	checkpoint = {}
	retry_chapter()


func start_chapter(n: int, with_intro: bool = true) -> void:
	epilogue = false
	if n == 1 and with_intro:
		Journal.new_christmas()
	chapter_to_load = n
	play_intro = with_intro
	if with_intro or int(checkpoint.get("chapter", 0)) != n:
		checkpoint = {}
	save_progress(n)
	change_scene(GAMEPLAY, chapter_info(n))


## Red Hollow, the morning after: the first chapter's street with nobody left in it.
var epilogue := false
var endings: Array = []        # "dawn", "rope": the ones this player has seen

func saw_ending(id: String) -> void:
	if not endings.has(id):
		endings.append(id)
	save_progress(CHAPTERS.size(), true)


## Back to the one round left in the gun, to do the other thing with it.
func replay_ending() -> void:
	checkpoint = {"chapter": 10, "stage": "last", "pos": Vector3(0.25, 0.05, 10.95), "yaw": 0.0, "health": 100, "ammo": 30, "tonics": 0}
	start_chapter(10, false)


func start_epilogue() -> void:
	epilogue = true
	chapter_to_load = 1
	play_intro = false
	change_scene(GAMEPLAY, {"name": "1892", "title": "New Year's Day", "place": "Red Hollow", "blurb": "", "art": "none"}, 0.1)


func retry_chapter() -> void:
	deaths += 1
	save_progress(chapter_to_load)
	chapter_to_load = chapter_to_load
	play_intro = false
	change_scene(GAMEPLAY, chapter_info(chapter_to_load), 0.6)


func goto_main_menu() -> void:
	score("", 0.0, 1.0)
	epilogue = false
	change_scene(MAIN_MENU, {}, 0.8)


func quit_game() -> void:
	if busy:
		return
	busy = true
	await fade_to(1.0, 0.6)
	get_tree().quit()


## A few hundredths of a second where the world holds its breath, so a good shot lands. Lives here
## rather than in the level so a scene change can never leave time running slow.
func hit_stop(seconds: float) -> void:
	if Engine.time_scale < 1.0:
		return
	Engine.time_scale = 0.06
	await get_tree().create_timer(seconds, true, false, true).timeout
	Engine.time_scale = 1.0


## Longer than a hit stop: time drags for `seconds` of real time around something enormous.
var _slow_id := 0

func slow_motion(rate: float, seconds: float) -> void:
	_slow_id += 1
	var id := _slow_id
	Engine.time_scale = rate
	await get_tree().create_timer(seconds, true, false, true).timeout
	if id == _slow_id:
		Engine.time_scale = 1.0


func fade_to(alpha: float, seconds: float) -> void:
	var tw := create_tween().set_pause_mode(Tween.TWEEN_PAUSE_PROCESS)
	tw.tween_property(_fade, "color:a", alpha, seconds).set_trans(Tween.TRANS_SINE)
	await tw.finished


## The closing theme: begins in one scene and carries on through the next, under the credits.
var _score: AudioStreamPlayer
var _score_tw: Tween

func score(id: String, volume_db := -4.0, fade := 1.5) -> void:
	if _score == null:
		_score = AudioStreamPlayer.new()
		_score.bus = "Music"
		_score.process_mode = Node.PROCESS_MODE_ALWAYS
		add_child(_score)
	if _score_tw:
		_score_tw.kill()
	if id == "":
		if _score.playing:
			_score_tw = create_tween().set_pause_mode(Tween.TWEEN_PAUSE_PROCESS)
			_score_tw.tween_property(_score, "volume_db", -60.0, fade)
			_score_tw.tween_callback(_score.stop)
		return
	_score.stream = load("res://audio/%s.ogg" % id)
	_score.volume_db = -40.0 if fade > 0.05 else volume_db
	_score.play()
	_score_tw = create_tween().set_pause_mode(Tween.TWEEN_PAUSE_PROCESS)
	_score_tw.tween_property(_score, "volume_db", volume_db, maxf(fade, 0.01))


## How long the closing theme still has to run.
func score_left() -> float:
	return _score.stream.get_length() - _score.get_playback_position() if _score and _score.playing else 0.0


func _fade_audio_buses(target_linear: float, seconds: float) -> void:
	for bname in ["Music", "Ambience"]:
		if bname == "Music" and _score and _score.playing:
			continue            # the last theme plays on through the change of scene
		var idx := AudioServer.get_bus_index(bname)
		if idx < 0:
			continue
		var base := float(Settings.get_value(bname.to_lower()))
		var cur_db := AudioServer.get_bus_volume_db(idx)
		var end_db := linear_to_db(maxf(base * target_linear, 0.0001))
		var tw := create_tween().set_pause_mode(Tween.TWEEN_PAUSE_PROCESS)
		tw.tween_method(func(db: float): AudioServer.set_bus_volume_db(idx, db), cur_db, end_db, seconds)


var _loader: Control

## Called by the level when it is ready to be seen: fades the loading art out to black.
func lift_loader() -> void:
	if not is_instance_valid(_loader):
		return
	await fade_to(1.0, 0.45)
	_loader.queue_free()
	_loader = null


## Models, skies and sounds the current chapter uses, kept so a retry or the next chapter finds
## them already in memory.
var _held := {}

## Reads everything chapter `n` needs on worker threads, so the loading screen keeps moving and
## several cores share the work. The lists in data/preload.json are written by
## tools/build_preload.sh; anything missing from them is simply loaded later, on the spot.
func stream_chapter(n: int, loader: Control = null) -> void:
	var lists: Variant = JSON.parse_string(FileAccess.get_file_as_string("res://data/preload.json"))
	var want: Array = lists.get(str(n), []) if lists is Dictionary else []
	for k in _held.keys():
		if not k in want:
			_held.erase(k)
	var queue := want.filter(func(p): return not _held.has(p) and ResourceLoader.exists(p))
	var total := maxi(1, queue.size())
	var busy_with: Array = []
	var done := 0
	while not queue.is_empty() or not busy_with.is_empty():
		while busy_with.size() < 8 and not queue.is_empty():
			var p: String = queue.pop_front()
			if ResourceLoader.load_threaded_request(p) == OK:
				busy_with.append(p)
			else:
				done += 1
		for p in busy_with.duplicate():
			var st := ResourceLoader.load_threaded_get_status(p)
			if st == ResourceLoader.THREAD_LOAD_IN_PROGRESS:
				continue
			busy_with.erase(p)
			done += 1
			if st == ResourceLoader.THREAD_LOAD_LOADED:
				_held[p] = ResourceLoader.load_threaded_get(p)
		if loader:
			loader.set_progress(0.9 * done / total)
		await get_tree().process_frame


## Fade out, show a loading screen while the next scene streams in, fade back up.
func change_scene(path: String, loading_info: Dictionary = {}, fade_seconds: float = 0.9) -> void:
	if busy:
		return
	busy = true
	_fade_audio_buses(0.0, fade_seconds)
	await fade_to(1.0, fade_seconds)
	get_tree().paused = false
	var loader: Control = null
	if not loading_info.is_empty():
		loader = LOADING_SCREEN.new()
		loader.info = loading_info
		_overlay_layer.add_child(loader)
		await fade_to(0.0, 0.5)
	var started := Time.get_ticks_msec()
	if path == GAMEPLAY:
		await stream_chapter(chapter_to_load, loader)
	else:
		_held.clear()
	ResourceLoader.load_threaded_request(path, "", true)
	var progress := []
	while true:
		var status := ResourceLoader.load_threaded_get_status(path, progress)
		if loader:
			loader.set_progress(0.9 + 0.1 * (progress[0] if progress.size() > 0 else 0.0) if path == GAMEPLAY else (progress[0] if progress.size() > 0 else 0.0))
		if status == ResourceLoader.THREAD_LOAD_LOADED:
			break
		if status == ResourceLoader.THREAD_LOAD_FAILED or status == ResourceLoader.THREAD_LOAD_INVALID_RESOURCE:
			push_error("Failed to load " + path)
			_fade_audio_buses(1.0, 0.4)
			busy = false
			return
		await get_tree().process_frame
	var packed := ResourceLoader.load_threaded_get(path) as PackedScene
	if loader:
		loader.set_progress(1.0)
		# Let the art breathe a moment; long enough to read the line, short enough not to annoy.
		while Time.get_ticks_msec() - started < 2200:
			await get_tree().process_frame
		if path == GAMEPLAY:
			_loader = loader     # the level takes it down itself, once it is built and warm
			await get_tree().process_frame
		else:
			await fade_to(1.0, 0.45)
			loader.queue_free()
	get_tree().change_scene_to_packed(packed)
	await get_tree().process_frame
	await get_tree().process_frame
	_fade_audio_buses(1.0, 0.6)
	busy = false
	# The new scene may start a cutscene first; it fades itself in that case.
	if not get_tree().current_scene or not get_tree().current_scene.has_meta("manages_fade"):
		fade_to(0.0, 0.9)


# ---------------------------------------------------------------- cutscenes

func has_cutscene(id: String) -> bool:
	return _cutscenes.has(id)


## Plays a cutscene over everything. Await it: `await Game.play_cutscene("prologue")`.
func play_cutscene(id: String) -> void:
	if not _cutscenes.has(id):
		return
	var live := bool(_cutscenes[id].get("live", false))
	var was_paused := get_tree().paused
	if not live:
		get_tree().paused = true
	var mouse_mode := Input.mouse_mode
	Input.mouse_mode = Input.MOUSE_MODE_HIDDEN
	var player := CUTSCENE_PLAYER.new()
	player.data = _cutscenes[id]
	player.cutscene_id = id
	_overlay_layer.add_child(player)
	fade_to(0.0, 0.6)
	await player.finished
	if live:
		player.queue_free()
		Input.mouse_mode = mouse_mode
		return
	await fade_to(1.0, 0.35)
	player.queue_free()
	get_tree().paused = was_paused
	Input.mouse_mode = mouse_mode
