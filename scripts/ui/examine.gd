class_name Examine
extends Node3D
## A thing held up to the eyes in the light of wherever he stands. The mouse turns it, the wheel
## brings it nearer, a click opens it if it opens. The world goes on: a blow and he drops it back.

## name, turn (how it is first held), far (m), open (part, axis, angle), back (the side with something
## to say: a direction in its own space), line/say for Eli, and "keep" if it is worth the pocket.
const THINGS := {
	"pocket_watch": {"name": "a stopped watch", "text": "Seventeen past four.", "far": 0.24, "open": ["Lid", "y", -2.0], "line": "eli_keep_watch", "say": "Eli: Stopped at seventeen past four. Every clock in this town did."},
	"photograph": {"name": "a photograph", "text": "On the back: Ada, the 14th of June. Six years wed, and she is 31 today.", "far": 0.30, "back": Vector3(0, 0, -1), "line": "eli_keep_photo", "say": "Eli: Fourteen. Six. Thirty-one. A man who can't trust his own memory."},
	"wanted_poster": {"name": "a wanted paper", "text": "Silas Crook, fifteen dollars. Somebody has written PAID across the foot.", "far": 0.46, "line": "eli_keep_poster", "say": "Eli: Fifteen dollars. I've had boots worth more."},
	"harmonica": {"name": "a mouth organ", "text": "The reeds are full of ash.", "far": 0.24, "line": "eli_keep_harp", "say": "Eli: My father played one of these. Badly."},
	"bullet_mould": {"name": "a bullet mould", "text": "Forty-five calibre. The cavity is still bright with silver.", "far": 0.26, "open": ["Half", "y", 0.9], "line": "eli_keep_mould", "say": "Eli: Somebody was casting silver before I ever got here."},
	"music_box": {"name": "a music box", "text": "It plays the tune the bell plays, slowed down.", "far": 0.30, "open": ["Lid", "x", -1.6], "line": "eli_keep_box", "say": "Eli: I know that tune. Mara hums it."},
	"wedding_ring": {"name": "a wedding ring", "text": "Cut inside the band: UNTIL.", "far": 0.18, "line": "eli_keep_ring", "say": "Eli: Until. Just until."},
	"miners_tag": {"name": "a miner's tag", "text": "Red Vein, number 114. The board at the shaft still has it down as below.", "far": 0.22, "line": "eli_keep_tag", "say": "Eli: Number one-fourteen. Never handed in."},
	"locket": {"name": "a locket", "text": "A young man in a cap. The other half is empty.", "far": 0.20, "open": ["Lid", "y", -2.2], "line": "eli_keep_locket", "say": "Eli: She wore him till the clasp gave."},
	"compass": {"name": "a compass", "text": "North is behind you. The needle does not care.", "far": 0.24, "open": ["Lid", "y", -2.0], "line": "eli_keep_compass", "say": "Eli: That isn't north. That's the bell."},
	"toy_horse": {"name": "a wooden horse", "text": "Under the base, in a child's hand: BISCUIT.", "far": 0.32, "back": Vector3(0, -1, 0), "line": "eli_keep_horse", "say": "Eli: Biscuit. That's a good name for a horse."},
	"rosary": {"name": "a rosary", "text": "One bead worn flat. The same prayer, over and over.", "far": 0.36, "line": "eli_keep_rosary", "say": "Eli: One bead's worn flat. He kept coming back to the same prayer."},
	"tin_star": {"name": "a tin star", "text": "The pin is bent. It was torn off, not taken off.", "far": 0.22, "line": "eli_keep_star", "say": "Eli: Torn off. He didn't hand it in."},
	"dice": {"name": "a pair of dice", "text": "Both are weighted. They fall on seven.", "far": 0.20, "line": "eli_keep_dice", "say": "Eli: Loaded. Whoever owned these died rich or quick."},
}

var main: Node
var piece := ""
var source: Node3D
var taken: Callable
var _thing: Node3D
var _hold: Node3D
var _t := 0.0
var _out := -1.0
var _hp := 0
var _far := 0.28
var _open := false
var _said := false
var _from: Transform3D
var _turned := 0.0


static func begin(m: Node, what: String, from: Node3D, on_taken: Callable) -> void:
	if is_instance_valid(m.player.study):
		return
	var x := Examine.new()
	x.main = m
	x.piece = what
	x.source = from
	x.taken = on_taken
	m.player.study = x
	m.player.camera.add_child(x)


func _ready() -> void:
	var d: Dictionary = THINGS[piece]
	_far = d.far
	_hp = main.player.health
	_hold = Node3D.new()
	add_child(_hold)
	_thing = PropKit.make(piece, Lootables.KEEPS)
	_thing.set_meta("no_auto_collide", true)
	_hold.add_child(_thing)
	# Held by its middle.
	var box := AABB()
	var first := true
	for mi: MeshInstance3D in _thing.find_children("*", "MeshInstance3D", true, false):
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		var b := (_thing.global_transform.affine_inverse() * mi.global_transform) * mi.get_aabb()
		box = b if first else box.merge(b)
		first = false
	_thing.position = -box.get_center()
	# A little of the sky or the lamp always finds it, wherever he is.
	var l := OmniLight3D.new()
	l.position = Vector3(-0.22, 0.24, 0.12)
	l.light_color = Color(1.0, 0.84, 0.64)
	l.light_energy = 0.16
	l.omni_range = 0.9
	l.light_volumetric_fog_energy = 0.0
	add_child(l)
	_from = global_transform.affine_inverse() * source.global_transform if is_instance_valid(source) else Transform3D(Basis.IDENTITY, Vector3(0, -0.4, -0.4))
	if is_instance_valid(source):
		source.visible = false
	main.player.hero.stowed = true
	main.player.hero.reach(global_transform * _palm(), "clasp")
	main.lootables.sound("pocket", global_position, -8.0)


## Where his fingers hold it from: under it and a little to the left.
func _palm() -> Vector3:
	return Vector3(-0.045, -0.055, -_far)


func _exit_tree() -> void:
	if is_instance_valid(main.player):
		main.player.hero.stowed = false
		if main.player.hero._reach_kind == "clasp":
			main.player.hero._reach_kind = "take"


func words() -> String:
	var o := ""
	if THINGS[piece].has("open"):
		o = "   ·   " + Pad.words("Click", "{A}") + " to " + ("shut" if _open else "open")
	return "Keep it   ·   " + Pad.words("Mouse", "{RS}") + " to turn" + o


func turn(rel: Vector2) -> void:
	_hold.basis = Basis(Vector3.UP, rel.x * 0.008) * Basis(Vector3.RIGHT, rel.y * 0.008) * _hold.basis
	_hold.basis = _hold.basis.orthonormalized()
	_turned += rel.length()


func click() -> void:
	var d: Dictionary = THINGS[piece]
	if not d.has("open"):
		return
	var part: Node3D = main.lootables._part(_thing, d.open[0])
	if part == null:
		return
	_open = not _open
	main.lootables.sound("ornament_0", global_position, -12.0, 1.5)
	create_tween().tween_property(part, "rotation:" + d.open[1], d.open[2] if _open else 0.0, 0.45).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	if piece == "music_box" and _open:
		main.lootables.sound("music_box_tune", global_position, -6.0)
		var cyl: Node3D = main.lootables._part(_thing, "Cylinder")
		if cyl:
			create_tween().tween_property(cyl, "rotation:x", TAU * 2.0, 12.0)


func wheel(up: bool) -> void:
	_far = clampf(_far + (-0.02 if up else 0.02), float(THINGS[piece].far) * 0.62, float(THINGS[piece].far) * 1.3)


func _process(delta: float) -> void:
	_t += delta
	var d: Dictionary = THINGS[piece]
	var goal := Transform3D(Basis.IDENTITY, Vector3(0.0, -0.015 + sin(_t * 1.3) * 0.0015, -_far))
	if _out < 0.0:
		var h: Node3D = main.player.hero
		if h._reach_kind == "clasp":
			h._reach_at = global_transform * _palm()
			h._reach_t = minf(h._reach_t, 1.0)
		var k := 1.0 - exp(-delta * 9.0)
		if _t < delta * 1.5:
			_hold.position = _from.origin
			_hold.basis = Basis(Vector3.UP, 0.5)
		_hold.position = _hold.position.lerp(goal.origin, k)
	else:
		_out += delta
		_hold.position = _hold.position.lerp(Vector3(-0.16, -0.42, -0.18), 1.0 - exp(-delta * 9.0))
		if _out > 0.4:
			queue_free()
		return
	var needle: Node3D = main.lootables._part(_thing, "Needle") if piece == "compass" else null
	if needle:
		# It points at the bell, wherever north may be.
		var to: Vector3 = _hold.global_basis.inverse() * (main.bell_position - global_position)
		needle.rotation.z = lerp_angle(needle.rotation.z, atan2(-to.x, to.y) + sin(_t * 5.0) * 0.04, delta * 4.0)
	# Said once he has seen what there is to see: the far side, the inside, or simply long enough.
	if not _said:
		var seen := _t > 1.6
		if d.has("back"):
			seen = _t > 0.8 and (_hold.basis * (d.back as Vector3)).z > 0.72
		elif d.has("open"):
			seen = _open and _t > 0.8
		if seen:
			_said = true
			main.hud.show_message(d.text, 6.0)
			main.speech.say(d.line, d.say)
	if main.player.health < _hp:
		_drop()
	elif Input.is_action_just_pressed("interact") and _t > 0.5:
		_keep()


func _keep() -> void:
	_out = 0.0
	main.player.study = null
	main.player.hero.stowed = false
	main.player.hero.reach(global_transform * Vector3(-0.12, -0.25, -0.25), "take")
	main.lootables.sound("pocket", global_position, -6.0)
	Journal.collect("keep_" + piece)
	taken.call()
	if not _said:
		main.hud.show_message(THINGS[piece].text, 5.0)


func _drop() -> void:
	main.player.study = null
	if is_instance_valid(source):
		source.visible = true
	queue_free()
