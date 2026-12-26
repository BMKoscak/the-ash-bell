class_name BenchHorse
extends Node3D
## The horse in the livery yard, looked over while the hostler talks prices: he wears whatever the panel is
## trying on him. The same calls as BenchColt, so the panels work alike.

const VIEW := {"": [Vector3(0, 1.25, -0.25), 0.55, 3.7], "coat": [Vector3(0, 1.25, -0.30), 0.50, 3.7], "saddle": [Vector3(0, 1.45, -0.15), 0.75, 2.3],
	"blanket": [Vector3(0, 1.30, -0.10), 1.05, 2.4], "bags": [Vector3(0, 1.35, 0.30), 1.95, 2.4], "tack": [Vector3(0, 1.35, -0.75), 0.15, 2.4]}

var cam: Camera3D
var _model: Node3D
var _look := Vector3(0, 1.25, -0.25)
var _turn := 0.55
var _dist := 3.7
var _by_hand := Vector2.ZERO
var _slot := ""
var _lights: Array[Light3D] = []


func _ready() -> void:
	name = "Horse at the livery"
	process_mode = Node.PROCESS_MODE_ALWAYS
	set_meta("no_auto_collide", true)
	add_to_group("bench_horse")
	cam = Camera3D.new()
	cam.fov = 40.0
	add_child(cam)
	for l in [[Vector3(-2.2, 2.6, -2.0), Color(1.0, 0.82, 0.60), 4.6], [Vector3(2.4, 2.0, -0.4), Color(0.66, 0.78, 1.0), 2.4], [Vector3(0.4, 2.9, 2.4), Color(1.0, 0.90, 0.78), 3.2]]:
		var o := OmniLight3D.new()
		o.position = l[0]
		o.light_color = l[1]
		o.light_energy = l[2]
		o.light_size = 0.4
		o.omni_range = 5.5
		add_child(o)
		_lights.append(o)
	visible = false


func open(on: bool) -> void:
	visible = on
	cam.current = on
	if on:
		if _model == null:
			_model = Horse.MODEL.instantiate()
			_model.scale = Vector3.ONE * Horse.SCALE
			_model.rotation.y = PI
			add_child(_model)
			var ap: AnimationPlayer = _model.find_children("*", "AnimationPlayer", true, false)[0]
			ap.get_animation("Skeleton|1 Ilde").loop_mode = Animation.LOOP_LINEAR
			ap.play("Skeleton|1 Ilde")
		_by_hand = Vector2.ZERO
		look_at_slot("")
		_turn = 0.2
		_dist = 4.2
		try_on({})
	elif _model:
		_model.queue_free()
		_model = null


func try_on(what: Dictionary) -> void:
	if _model:
		HorseGear.dress(_model, what)


func look_at_slot(slot: String) -> void:
	_slot = slot
	_by_hand = Vector2.ZERO


func drag(by: Vector2) -> void:
	_by_hand += Vector2(by.x * 0.008, by.y * 0.004)
	_by_hand.y = clampf(_by_hand.y, -0.25, 0.7)


func _process(delta: float) -> void:
	if not visible:
		return
	var v: Array = VIEW[_slot]
	var k := 1.0 - exp(-delta * 4.0)
	_look = _look.lerp(v[0], k)
	_dist = lerpf(_dist, v[2], k)
	_turn = lerpf(_turn, float(v[1]) - _by_hand.x, k)
	var up := 0.16 + _by_hand.y
	# Round his near side, from the head (0) to the tail (PI); he stands right of the middle, clear of the words.
	var out := Vector3(-sin(_turn) * cos(up), sin(up), -cos(_turn) * cos(up))
	var right := out.cross(Vector3.UP).normalized() * -1.0
	var shift := right * _dist * -0.33
	cam.look_at_from_position(global_transform * (_look + out * _dist + shift), global_transform * (_look + shift))
