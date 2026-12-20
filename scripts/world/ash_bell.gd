class_name AshBell
extends Node3D
## The Ash Bell: a scanned bronze bell hung from an oak beam, rigged in three parts
## (see tools/bake_bell.gd). The bell is a damped pendulum on its chains; the clapper is a
## second, shorter pendulum hanging inside it. Swing the bell and the clapper lags behind,
## catches up and strikes the inside of the rim: every toll is a real strike, so sound,
## light and camera shake follow the motion instead of a timer.

signal struck(strength: float)

const RIG := preload("res://assets/models/sk/bell/ash_bell_rig.tscn")
const BELL_TRIPO := preload("res://assets/models/tripo/ash_bell_tripo.glb")
const GRAVITY := 9.8
const BELL_LENGTH := 0.62      # metres, pivot to the bell's centre of mass
const CLAPPER_LENGTH := 0.78   # pivot to the clapper ball (the rope adds weight below)
const RIM_LIMIT := 0.30        # radians the clapper can lean before it meets the bronze
const BELL_DAMP := 0.18
const CLAPPER_DAMP := 0.9
const RESTITUTION := 0.35

var swing: Node3D
var clapper: Node3D
var theta := 0.0      # bell angle about the beam
var omega := 0.0
var psi := 0.0        # clapper angle in the world
var psi_v := 0.0
var _drive := 0.0     # extra torque while someone pulls the rope
var _drive_t := 0.0
var _last_strike := -1.0
var _time := 0.0


func _ready() -> void:
	var rig := RIG.instantiate() as Node3D
	add_child(rig)
	swing = rig.get_node("Swing")
	clapper = rig.get_node("Swing/ClapperPivot")
	# The scan's beam is open at the back: a solid oak beam replaces it.
	(rig.get_node("Beam") as Node3D).visible = false
	(rig.get_node("Swing/Body") as Node3D).visible = false
	(rig.get_node("Swing/ClapperPivot/Clapper") as Node3D).visible = false
	var hero_bell := BELL_TRIPO.instantiate() as Node3D
	hero_bell.name = "AshBellTripo"
	# Match Swing/Body height (1.2336 m) and align top yoke at y = 0.0178.
	hero_bell.scale = Vector3.ONE * 1.2333
	hero_bell.position = Vector3(0.0, -1.2158, 0.0)
	swing.add_child(hero_bell)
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
	# Clapper: a pendulum hanging from a pivot that rides with the bell. The pivot's
	# acceleration pulls on it (that is what makes it lag), plus gravity and air damping.
	var pivot_acc := alpha * 0.2
	var beta := -GRAVITY / CLAPPER_LENGTH * sin(psi) - pivot_acc * cos(psi) / CLAPPER_LENGTH - CLAPPER_DAMP * (psi_v - omega) * 0.3
	psi_v += beta * delta
	psi += psi_v * delta
	# Contact with the inside of the rim.
	var rel := psi - theta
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
