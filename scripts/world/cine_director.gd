class_name CineDirector
extends Node
## Runs an in-engine cutscene: a list of camera shots across the real level, plus timed beats
## (sounds, animations, crumbling husks). Shots are authored as start/end camera positions and
## look targets; a target can be a fixed point or a node (followed live, with an offset).
## A faint handheld drift keeps the camera from feeling like a tween.

signal done

var camera: Camera3D
var _shots: Array = []      # {at, dur, p0, l0, p1, l1, fov0, fov1, ease}
var _beats: Array = []      # {at, fn}
var _t := 0.0
var _length := 0.0
var _running := false
var _shake := 0.0
var _noise := FastNoiseLite.new()
var _handoff_from := Transform3D()
var _handoff: Camera3D       # when set, the last `_handoff_len` seconds ease into this camera
var _handoff_len := 0.0
var _sfx: Array[AudioStreamPlayer] = []


func _ready() -> void:
	_noise.frequency = 0.35
	camera = Camera3D.new()
	camera.name = "CineCamera"
	camera.near = 0.05
	camera.far = 600.0
	add_child(camera)
	for i in 4:
		var p := AudioStreamPlayer.new()
		p.bus = "Cinematic"
		add_child(p)
		_sfx.append(p)


## Appends a shot after the previous one. Targets: Vector3, or [Node3D, Vector3 offset].
func shot(dur: float, p0, l0, p1, l1, fov0: float = 40.0, fov1: float = -1.0, ease_k: float = 1.0) -> void:
	var at := _length
	_shots.append({"at": at, "dur": dur, "p0": p0, "l0": l0, "p1": p1, "l1": l1, "fov0": fov0, "fov1": fov1 if fov1 > 0.0 else fov0, "ease": ease_k})
	_length += dur


func beat(at: float, fn: Callable) -> void:
	_beats.append({"at": at, "fn": fn, "fired": false})


func sound(at: float, stream: AudioStream, pitch: float = 1.0, db: float = 0.0) -> void:
	beat(at, func() -> void:
		for p in _sfx:
			if not p.playing:
				p.stream = stream
				p.pitch_scale = pitch
				p.volume_db = db
				p.play()
				return
	)


func shake(at: float, amount: float) -> void:
	beat(at, func() -> void: _shake = maxf(_shake, amount))


## The final `seconds` of the cutscene glide into `cam` so gameplay picks up without a cut.
func hand_off_to(cam: Camera3D, seconds: float) -> void:
	_handoff = cam
	_handoff_len = seconds


func run() -> void:
	_t = 0.0
	_running = true
	camera.current = true
	_apply(0.0)


func stop() -> void:
	_running = false
	for p in _sfx:
		p.stop()


func length() -> float:
	return _length


func _process(delta: float) -> void:
	if not _running:
		return
	_t += delta
	for b in _beats:
		if not b.fired and _t >= b.at:
			b.fired = true
			(b.fn as Callable).call()
	_shake = move_toward(_shake, 0.0, delta * 0.8)
	_apply(_t)
	if _t >= _length:
		_running = false
		done.emit()


func _apply(t: float) -> void:
	if _shots.is_empty():
		return
	var s: Dictionary = _shots[_shots.size() - 1]
	for sh in _shots:
		if t < sh.at + sh.dur:
			s = sh
			break
	var k := clampf((t - s.at) / s.dur, 0.0, 1.0)
	var e := lerpf(k, k * k * (3.0 - 2.0 * k), s.ease)
	var pos: Vector3 = _point(s.p0).lerp(_point(s.p1), e)
	var look: Vector3 = _point(s.l0).lerp(_point(s.l1), e)
	camera.fov = lerpf(s.fov0, s.fov1, e)
	var xf := Transform3D(Basis(), pos).looking_at(look, Vector3.UP) if not pos.is_equal_approx(look) else Transform3D(Basis(), pos)
	# Handheld: slow drift, plus any shake from a beat.
	var n := Vector3(_noise.get_noise_2d(t * 20.0, 0.0), _noise.get_noise_2d(0.0, t * 20.0), _noise.get_noise_2d(t * 20.0, 50.0))
	var amp := 0.004 + _shake * 0.05
	xf.basis = xf.basis * Basis.from_euler(n * amp * 2.0)
	xf.origin += xf.basis * (n * amp * 0.5)
	if _handoff and is_instance_valid(_handoff) and t > _length - _handoff_len:
		var h := smoothstep(_length - _handoff_len, _length, t)
		xf = xf.interpolate_with(_handoff.global_transform, h)
		camera.fov = lerpf(camera.fov, _handoff.fov, h)
	camera.global_transform = xf


func _point(v) -> Vector3:
	if v is Vector3:
		return v
	if v is Array and v.size() == 2 and is_instance_valid(v[0]):
		return (v[0] as Node3D).global_position + (v[1] as Vector3)
	return Vector3.ZERO
