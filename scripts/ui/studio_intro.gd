extends Control
## Boot: Blind Dragon Studios logo film, then the title screen. Any key skips.

const VIDEO := "res://assets/video/studio_intro.ogv"
const NEXT := "res://scenes/main_menu.tscn"

var _video: VideoStreamPlayer
var _t := 0.0
var _leaving := false


func _ready() -> void:
	set_meta("manages_fade", true)
	UIKit.full_rect(self)
	Input.mouse_mode = Input.MOUSE_MODE_HIDDEN
	var bg := ColorRect.new()
	bg.color = Color.BLACK
	UIKit.full_rect(bg)
	add_child(bg)
	if not ResourceLoader.exists(VIDEO):
		_leave.call_deferred()
		return
	_video = VideoStreamPlayer.new()
	_video.stream = load(VIDEO)
	_video.expand = true
	_video.bus = "Cinematic"
	UIKit.full_rect(_video)
	add_child(_video)
	_video.finished.connect(_leave)
	_video.play()
	Game.fade_to(0.0, 0.4)
	# Warm the menu while the logo plays.
	ResourceLoader.load_threaded_request(NEXT)


func _process(delta: float) -> void:
	_t += delta


func _input(event: InputEvent) -> void:
	if _t < 0.5:
		return
	if (event is InputEventKey or event is InputEventMouseButton or event is InputEventJoypadButton) and event.is_pressed():
		_leave()


func _leave() -> void:
	if _leaving:
		return
	_leaving = true
	await Game.fade_to(1.0, 0.5)
	if _video:
		_video.stop()
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	# Skipped early: let the loader finish by itself, since waiting inside load_threaded_get can lock up.
	while ResourceLoader.load_threaded_get_status(NEXT) == ResourceLoader.THREAD_LOAD_IN_PROGRESS:
		await get_tree().process_frame
	var packed = ResourceLoader.load_threaded_get(NEXT) if ResourceLoader.load_threaded_get_status(NEXT) != ResourceLoader.THREAD_LOAD_INVALID_RESOURCE else load(NEXT)
	get_tree().change_scene_to_packed(packed)
