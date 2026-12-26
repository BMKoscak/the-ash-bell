class_name Speech
extends Node
## Everything Eli, Mara and the rest say while he is playing goes through here, so nobody talks over
## anybody else, no line is cut off by the next one, and the words on screen last as long as the voice.

## What Eli says to himself, word for word as recorded.
const ELI := {
	"eli_mara_call": "Eli: Mara. Mara, can you hear me?",
	"eli_chapel": "Eli: The chapel. That's where it starts.",
	"eli_graves": "Eli: The graves. They're coming up out of the graves!",
	"eli_kill_0": "Eli: Stay down.",
	"eli_kill_1": "Eli: Back to the dirt with you.",
	"eli_light": "Eli: Come on. Light, light.",
	"eli_lowhp": "Eli: Not yet. Not yet.",
	"eli_reload": "Eli: Come on, come on!",
	"eli_rest_choir": "Eli: These ones are breathing. They're alive!",
	"eli_winter_start": "Eli: Snow. In Red Hollow. They got the tree up, at least... and then nobody was left to light it.",
}

var main: Node
var voice: AudioStreamPlayer
var _clock := 0.0
var _queue: Array = []        # {id, text, at, until}
var _now := ""                # what is on the screen while the voice runs
var _left := 0.0              # for a line with no recording: how long it stays up


func setup(m: Node) -> void:
	main = m
	name = "Speech"
	voice = AudioStreamPlayer.new()
	voice.name = "Voice"
	voice.bus = "Voice"
	add_child(voice)


## Queues a line. It waits for whoever is speaking, but not for ever: after `keep` seconds the moment
## has passed and it is dropped.
func say(id: String, text: String, delay := 0.0, keep := 14.0) -> void:
	_queue.append({"id": id, "text": text, "at": _clock + delay, "until": _clock + delay + keep})


func busy() -> bool:
	return voice.playing or _left > 0.0 or main.hud.speaking()


func hush() -> void:
	_queue.clear()
	_left = 0.0
	voice.stop()


func _process(delta: float) -> void:
	_clock += delta
	_left = maxf(0.0, _left - delta)
	if main._cine_running:
		if voice.playing or not _queue.is_empty():
			hush()             # the scene has its own voices
		return
	if main._reveal_running:
		voice.stop()           # a boss is making himself known; what waits, waits
		_left = 0.0
		return
	if not main.game_started:
		_queue.clear()         # a line already begun is let finish under the fade
		return
	if voice.playing and main.hud.speaking() and main.hud.words() != _now:
		voice.stop()           # somebody he is standing in front of has started talking
	if busy():
		return
	for q in _queue:
		if q.at <= _clock:
			_queue.erase(q)
			if _clock <= q.until:
				_speak(q)
			return


func _speak(q: Dictionary) -> void:
	var path := "res://audio/vo/%s.ogg" % q.id
	var secs := 1.8 + String(q.text).length() * 0.05
	if ResourceLoader.exists(path):
		voice.stream = load(path)
		voice.play()
		secs = voice.stream.get_length()
	else:
		_left = secs
	_now = q.text
	if q.text != "":
		main.hud.show_line(q.text, secs + 0.4)
