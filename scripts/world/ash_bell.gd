class_name AshBell
extends Node3D
## The Ash Bell, cast in Blender (tools/blender/build_chapel.py): bronze with a line of raised
## lettering, an iron clapper on a leather strap, and in the chapel tower an oak headstock with its
## rope wheel. The bell is a damped pendulum; the clapper is a second one hung inside it. Swing the
## bell and the clapper lags, catches up and strikes the lip: every toll is a real strike, at the
## angle where the iron ball meets the bronze, so sound, light and shake follow the motion.

signal struck(strength: float)

const GRAVITY := 9.8
const BELL_LENGTH := 0.75      # metres, axle to the centre of swing
const CLAPPER_PIVOT := 0.33    # under the axle
const CLAPPER_LENGTH := 0.86   # its pivot to the ball
const RIM_LIMIT := 0.478       # radians the clapper leans before the ball meets the bronze
const BELL_DAMP := 0.18
const CLAPPER_DAMP := 0.12
const RESTITUTION := 0.3

## Hung in the chapel tower (headstock and wheel) or from the plain oak beam of the street frame.
var tower := false
var swing: Node3D
var clapper: Node3D
var theta := 0.0      # bell angle about the axle
var omega := 0.0
var psi := 0.0        # clapper angle in the world
var psi_v := 0.0
var _drive := 0.0     # extra torque while someone pulls the rope
var _drive_t := 0.0
var _last_strike := -1.0
var _time := 0.0


func _ready() -> void:
	set_meta("no_auto_collide", true)
	swing = Node3D.new()
	swing.name = "Swing"
	add_child(swing)
	PropKit.place(swing, "chapel_bell", Vector3.ZERO, 0.0, Chapel.KIT)
	clapper = Node3D.new()
	clapper.name = "ClapperPivot"
	clapper.position.y = -CLAPPER_PIVOT
	swing.add_child(clapper)
	PropKit.place(clapper, "chapel_clapper", Vector3.ZERO, 0.0, Chapel.KIT)
	if tower:
		PropKit.place(swing, "chapel_headstock", Vector3.ZERO, 0.0, Chapel.KIT)
	else:
		PropKit.place(self, "oak_beam", Vector3(0, 0.12, 0), 0.0, PropKit.CINDER)


## Pulls the rope for `seconds`, working the swing up to `amplitude` radians and holding it there.
func ring(amplitude: float = 0.45, seconds: float = 0.6) -> void:
	_drive = amplitude
	_drive_t = seconds


## Current swing amplitude, from the pendulum's energy.
func amplitude() -> float:
	var e := 0.5 * omega * omega + GRAVITY / BELL_LENGTH * (1.0 - cos(theta))
	return acos(clampf(1.0 - e * BELL_LENGTH / GRAVITY, -1.0, 1.0))


## Gives the bell a direct shove, for a bell that "rings on its own".
func shove(speed: float) -> void:
	omega += speed


func _physics_process(delta: float) -> void:
	_time += delta
	# Pulling: push in the direction the bell already moves, the way a ringer times the rope.
	var push := 0.0
	if _drive_t > 0.0:
		_drive_t -= delta
		if amplitude() < _drive:
			push = 5.0 * (signf(omega) if absf(omega) > 0.05 else 1.0)
	var alpha := -GRAVITY / BELL_LENGTH * sin(theta) - BELL_DAMP * omega + push
	omega += alpha * delta
	theta += omega * delta
	# Clapper: a pendulum hung from a point that rides with the bell, so the pivot's own
	# acceleration drags on it. That is what makes it lag.
	var rel := psi - theta
	var beta := (-GRAVITY * sin(psi) - CLAPPER_PIVOT * (alpha * cos(rel) + omega * omega * sin(rel))) / CLAPPER_LENGTH - CLAPPER_DAMP * (psi_v - omega)
	psi_v += beta * delta
	psi += psi_v * delta
	rel = psi - theta
	if absf(rel) > RIM_LIMIT:
		var side := signf(rel)
		psi = theta + side * RIM_LIMIT
		var closing := (psi_v - omega) * side
		if closing > 0.0:
			psi_v = omega - side * closing * RESTITUTION
			if closing > 0.35 and _time - _last_strike > 0.25:
				_last_strike = _time
				struck.emit(clampf(closing / 2.5, 0.15, 1.0))
	swing.rotation.x = theta
	clapper.rotation.x = psi - theta
