extends Node
## Interface sounds: hover ticks, confirms, back, pause whooshes.

const SOUNDS := {
	"hover": "res://audio/ui/ui_hover.wav",
	"confirm": "res://audio/ui/ui_confirm.wav",
	"back": "res://audio/ui/ui_back.wav",
	"pause": "res://audio/ui/ui_pause.wav",
	"start": "res://audio/ui/ui_start.wav",
	"objective": "res://audio/ui/ui_objective.wav",
}

var _players: Array[AudioStreamPlayer] = []
var _streams := {}
var _last_hover_ms := 0
var muted_until_ms := 0


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	for i in 6:
		var p := AudioStreamPlayer.new()
		p.bus = "UI"
		add_child(p)
		_players.append(p)
	for k in SOUNDS:
		if ResourceLoader.exists(SOUNDS[k]):
			_streams[k] = load(SOUNDS[k])


func play(id: String, volume_db: float = -6.0) -> void:
	var now := Time.get_ticks_msec()
	if now < muted_until_ms or not _streams.has(id):
		return
	if id == "hover":
		if now - _last_hover_ms < 45:
			return
		_last_hover_ms = now
		volume_db -= 6.0
	for p in _players:
		if not p.playing:
			p.stream = _streams[id]
			p.volume_db = volume_db
			p.pitch_scale = randf_range(0.97, 1.03) if id == "hover" else 1.0
			p.play()
			return
	# All voices busy: steal the first slot so rapid confirmations never go silent.
	var steal := _players[0]
	steal.stream = _streams[id]
	steal.volume_db = volume_db
	steal.pitch_scale = randf_range(0.97, 1.03) if id == "hover" else 1.0
	steal.play()


## Suppress hover ticks while a screen grabs initial focus.
func hush(ms: int = 150) -> void:
	muted_until_ms = Time.get_ticks_msec() + ms
