class_name ColtDangle
extends Node3D
## Something hung from the Colt on a short thong: a weight on a string that lags behind the hand,
## swings, and settles. Works on real time so it still moves under Wren's lamp while the game is paused.

var length := 0.03
var _bob := Vector3.INF
var _old := Vector3.ZERO
var _spin := 0.0
var _acc := 0.0


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	process_priority = 50


func _process(delta: float) -> void:
	if not is_visible_in_tree():
		_bob = Vector3.INF
		return
	var pin := global_position
	# He walks, the camera turns: a swing that kept all of that would stand straight out behind.
	if not _bob.is_finite() or _bob.distance_to(pin) > length * 12.0:
		_bob = pin + Vector3.DOWN * length
		_old = _bob
	_acc = minf(_acc + delta, 0.05)
	while _acc > 0.0:
		var dt := 1.0 / 120.0
		_acc -= dt
		var v := (_bob - _old) * 0.965
		_old = _bob
		_bob += v.limit_length(length * 0.35) + Vector3.DOWN * 4.0 * dt * dt
		_bob = pin + (_bob - pin).normalized() * length
	var down := (_bob - pin).normalized()
	var side := global_basis.x if false else (get_parent() as Node3D).global_basis.x
	var x := (side - down * side.dot(down)).normalized()
	_spin = lerpf(_spin, clampf((_bob - _old).dot(side) * 260.0, -1.2, 1.2), minf(1.0, delta * 5.0))
	var b := Basis(x, -down, x.cross(-down).normalized())
	global_basis = (Basis(down, _spin) * b).orthonormalized()
