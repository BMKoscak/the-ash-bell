class_name BenchColt
extends Node3D
## The Colt held up under the lamp on Wren's bench: the gun as it would leave the shop with whatever
## the panel is trying on it. Turns with the mouse, and leans in on the part being talked about.

## Where the eye goes for each slot: a point on the gun (its own space), the turn, and how close.
const VIEW := {
	"": [Vector3(0, 0.075, -0.055), 0.25, 0.62], "barrel": [Vector3(0, 0.105, -0.130), 0.35, 0.50], "cylinder": [Vector3(0, 0.095, -0.030), 0.30, 0.38],
	"hammer": [Vector3(0, 0.100, 0.020), -0.45, 0.28], "grip": [Vector3(0, 0.055, 0.050), 0.15, 0.36], "stock": [Vector3(0, 0.050, 0.055), 0.10, 0.30],
	"sight": [Vector3(0, 0.115, -0.150), -0.75, 0.40], "load": [Vector3(0, 0.090, -0.040), 0.35, 0.45], "finish": [Vector3(0, 0.080, -0.050), 0.25, 0.56],
	"engraving": [Vector3(0, 0.095, -0.075), 0.12, 0.40], "name": [Vector3(0, 0.110, -0.095), 0.06, 0.26], "charm": [Vector3(0, 0.065, -0.055), 0.30, 0.43], "wrap": [Vector3(0, 0.080, -0.070), 0.25, 0.42]}

var colt: Node3D
var cam: Camera3D
var _turn := 0.25
var _tilt := 0.10
var _by_hand := Vector2.ZERO
var _look := Vector3(0, 0.075, -0.055)
var _dist := 0.62
var _slot := ""
var _t := 0.0
var _rounds: Array[Node3D] = []


func _ready() -> void:
	name = "Colt on the bench"
	process_mode = Node.PROCESS_MODE_ALWAYS
	set_meta("no_auto_collide", true)
	add_to_group("bench_colt")
	colt = HeroRevolver.COLT_SCENE.instantiate() as Node3D
	add_child(colt)
	cam = Camera3D.new()
	cam.fov = 34.0
	cam.near = 0.02
	add_child(cam)
	# Wren's lamp over one shoulder, the window over the other.
	for l in [[Vector3(-0.42, 0.50, 0.46), Color(1.0, 0.80, 0.56), 0.26, 0.22], [Vector3(0.50, 0.30, 0.10), Color(0.62, 0.76, 1.0), 0.17, 0.12], [Vector3(0.05, 0.42, -0.45), Color(1.0, 0.90, 0.78), 0.24, 0.10]]:
		var o := OmniLight3D.new()
		o.position = l[0]
		o.light_color = l[1]
		o.light_energy = l[2]
		o.light_size = l[3]
		o.omni_range = 1.4
		o.light_specular = 0.3
		add_child(o)
	visible = false


func open(on: bool) -> void:
	visible = on
	cam.current = on
	if on:
		_by_hand = Vector2.ZERO
		look_at_slot("")
		try_on({})
		_look = VIEW[""][0]
		_dist = 0.75


func try_on(what: Dictionary) -> void:
	ColtKit.dress(colt, what)


func look_at_slot(slot: String) -> void:
	_slot = slot
	_by_hand = Vector2.ZERO


func drag(by: Vector2) -> void:
	_by_hand += Vector2(by.x * 0.009, by.y * 0.006)
	_by_hand.y = clampf(_by_hand.y, -1.1, 1.1)


func _process(delta: float) -> void:
	if not visible:
		return
	_t += delta
	var v: Array = VIEW[_slot]
	var k := 1.0 - exp(-delta * 5.0)
	_look = _look.lerp(v[0], k)
	_dist = lerpf(_dist, v[2], k)
	_turn = lerpf(_turn, float(v[1]) + sin(_t * 0.45) * 0.10 + _by_hand.x, k)
	_tilt = lerpf(_tilt, 0.10 + sin(_t * 0.31) * 0.03 + _by_hand.y, k)
	# The barrel points left across the frame; the gun hangs right of the middle, clear of the words.
	var hold := Vector3(0.0, 0.17, 0.0)
	var turn := Basis(Vector3.RIGHT, _tilt) * Basis(Vector3.UP, PI * 0.5 - _turn)
	colt.transform = Transform3D(turn, hold - turn * _look)
	var right := _dist * 0.21
	cam.look_at_from_position(global_transform * Vector3(-right, 0.17 + _dist * 0.05, _dist), global_transform * Vector3(-right, 0.17, 0.0))
