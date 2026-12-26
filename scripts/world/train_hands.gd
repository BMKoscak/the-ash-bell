class_name TrainHands
extends Node
## Aboard Number Nine: a hand to the brass by every car door while he steps across a coupling, and the
## coach seats nobody is sitting in.

var main: Node
var _bars: Array[Vector3] = []       # foot of each grab iron beside a door
var _held := -1
var _w := 0.0
var _at := Vector3.ZERO


func setup(m: Node) -> void:
	main = m
	name = "Train hands"
	for car in NumberNine.CARS:
		var h: float = NumberNine.HALF[car]
		for s: float in [-1.0, 1.0]:
			for x: float in [-0.66, 0.66]:
				_bars.append(Vector3(x, 0.95, NumberNine.CARS[car] + (h + 0.09) * s))
	var z: float = NumberNine.CARS.coach
	for r in NumberNine.COACH_ROWS:
		for s: float in [-1.0, 1.0]:
			m.climbs.seat_at(Vector3(1.10 * s, 0.51, z + r - 0.03 * s), Vector3(0, 0, -s), _free)


## Nobody dead or living in it already.
func _free(at: Vector3) -> bool:
	for e in main.ch7._sitters:
		if is_instance_valid(e) and Vector2(e.global_position.x - at.x, e.global_position.z - at.z).length() < 0.62:
			return false
	return true


func _physics_process(delta: float) -> void:
	var p: Node3D = main.player
	var hero: HeroRevolver = p.hero
	if p.body.busy() or not p.active:
		_w = 0.0
		_held = -1
		return
	# Only a bar ahead of or beside his left shoulder, and only while the hand has nothing better to do.
	var free: bool = hero.busy in ["", "recock"] and hero.ads < 0.2 and p.drink_left <= 0.0
	var best := -1
	var near := 0.78
	if free and p.velocity.length() > 0.4:
		for i in _bars.size():
			var to: Vector3 = p.to_local(_bars[i])
			var d := Vector2(to.x + 0.30, to.z + 0.12).length()
			if to.x < 0.05 and d < near:
				near = d
				best = i
	if best != _held and _w <= 0.0:
		_held = best
		if best >= 0:
			_at = Vector3(_bars[best].x, clampf(p.global_position.y + 1.22, 1.0, 1.5), _bars[best].z)
			main.play_sfx_at(preload("res://audio/sfx/grab_iron.ogg"), _at, -17.0, randf_range(0.95, 1.08))
	_w = move_toward(_w, 1.0 if best == _held and best >= 0 else 0.0, delta * 5.0)
	if _held >= 0:
		hero.grip_l = [_at, Vector3.UP, smoothstep(0.0, 1.0, _w)] if _w > 0.0 else []
