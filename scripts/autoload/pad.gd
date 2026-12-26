extends Node
## The controller. It is turned into the keys and the mouse the game already listens to, so everything that can be
## done with one can be done with the other, and whoever touched his hands last decides which buttons are drawn.

signal changed
const MARK := 99                   # the device number on everything sent from here, so it is never mistaken for a hand
const DEAD := 0.17
const NAMES := {
	"A": ["A", "Cross"], "B": ["B", "Circle"], "X": ["X", "Square"], "Y": ["Y", "Triangle"], "LB": ["LB", "L1"], "RB": ["RB", "R1"],
	"LT": ["LT", "L2"], "RT": ["RT", "R2"], "LS": ["Left stick", "Left stick"], "RS": ["Right stick", "Right stick"],
	"L3": ["Left stick click", "L3"], "R3": ["Right stick click", "R3"], "MENU": ["Menu", "Options"],
	"DU": ["D-pad up", "D-pad up"], "DD": ["D-pad down", "D-pad down"], "DL": ["D-pad left", "D-pad left"], "DR": ["D-pad right", "D-pad right"],
	"DV": ["D-pad", "D-pad"],
}
## Keyboard cap -> controller button.
const CAPS := {
	"Q": "Y", "R": "X", "T": "DU", "F": "RB", "V": "R3", "H": "DL", "J": "DR", "X": "LB", "G": "DD", "LMB": "RT",
	"ENTER": "A", "ESC": "B", "SPACE": "X", "DRAG": "RS", "Q / E": "LB+RB",
}
const FACE := {"A": Color(0.45, 0.72, 0.36), "B": Color(0.80, 0.30, 0.24), "X": Color(0.34, 0.56, 0.80), "Y": Color(0.86, 0.68, 0.26)}

var on := false
var sony := false
var player: Node                   # set by the player and the HUD themselves
var hud: Node
var _dev := 0
var _down := {}                    # button -> what it is holding: ["key", code] or ["mouse", index]
var _axis := {}
var _sprint := false
var _nav := Vector2i.ZERO
var _nav_t := 0.0
var _x_t := -1.0
var _trig := {JOY_AXIS_TRIGGER_LEFT: false, JOY_AXIS_TRIGGER_RIGHT: false}
var _was_play := false
var _shake := 0.0
var _mark: Node3D
var _mark_t := 0.0
var _away := false
var _hid := false


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	process_priority = -100
	for a in InputMap.get_actions():
		if String(a).begins_with("ui_"):
			var all := InputMap.action_get_events(a)
			InputMap.action_erase_events(a)
			for e in all:
				if not (e is InputEventJoypadButton or e is InputEventJoypadMotion):
					var same: InputEvent = e.duplicate()
					same.device = -1           # the keyboard, or the controller speaking for it
					InputMap.action_add_event(a, same)
	Input.joy_connection_changed.connect(_plugged)


func _notification(what: int) -> void:
	if what == NOTIFICATION_APPLICATION_FOCUS_OUT:
		_away = true
		_let_go()
	elif what == NOTIFICATION_APPLICATION_FOCUS_IN:
		_away = false


func _plugged(device: int, there: bool) -> void:
	if there or device != _dev or not on:
		return
	_let_go()
	_axis.clear()
	if playing() and is_instance_valid(player) and player.active:
		_tap(KEY_ESCAPE)
	_set_on(false)


func playing() -> bool:
	return Input.mouse_mode == Input.MOUSE_MODE_CAPTURED


func _studying() -> bool:
	return is_instance_valid(player) and is_instance_valid(player.study)


func _riding() -> bool:
	return is_instance_valid(player) and player.mount != null


func _set_on(yes: bool) -> void:
	if on == yes:
		return
	on = yes
	if yes:
		var n := Input.get_joy_name(_dev).to_lower()
		sony = n.contains("ps") or n.contains("dualsense") or n.contains("dualshock") or n.contains("sony") or n.contains("playstation")
	changed.emit()


# ------------------------------------------------------------------ what comes in

func _input(e: InputEvent) -> void:
	if e.device == MARK:
		return
	if e is InputEventJoypadButton:
		_dev = e.device
		_set_on(true)
		if _away:
			return
		if e.pressed:
			_press(e.button_index)
		else:
			_lift(e.button_index)
	elif e is InputEventJoypadMotion:
		if e.device != _dev and absf(e.axis_value) < 0.5:
			return
		_dev = e.device
		_axis[e.axis] = e.axis_value
		if absf(e.axis_value) > 0.4:
			_set_on(true)
		if _trig.has(e.axis) and not _away:
			var held: bool = e.axis_value > (0.3 if _trig[e.axis] else 0.45)
			if held != _trig[e.axis]:
				_trig[e.axis] = held
				if held:
					_press(100 + e.axis)
				else:
					_lift(100 + e.axis)
	elif (e is InputEventKey and e.pressed) or (e is InputEventMouseButton and e.pressed) or (e is InputEventMouseMotion and e.relative.length() > 3.0):
		_set_on(false)
		if _hid:
			_hid = false
			if Input.mouse_mode == Input.MOUSE_MODE_HIDDEN:
				Input.mouse_mode = Input.MOUSE_MODE_VISIBLE


func _hold(button: int, kind: String, code: int) -> void:
	_lift(button)
	_down[button] = [kind, code]
	_send(kind, code, true)


func _lift(button: int) -> void:
	if button == JOY_BUTTON_X:
		_x_t = -1.0
	if _down.has(button):
		var d: Array = _down[button]
		_down.erase(button)
		_send(d[0], d[1], false)


func _let_go() -> void:
	for b in _down.keys():
		_lift(b)
	if _sprint:
		_sprint = false
		_send("key", KEY_SHIFT, false)
	_nav = Vector2i.ZERO


func _send(kind: String, code: int, down: bool) -> void:
	if kind == "key":
		var k := InputEventKey.new()
		k.device = MARK
		k.keycode = code as Key
		k.physical_keycode = code as Key
		k.pressed = down
		Input.parse_input_event(k)
	else:
		var b := InputEventMouseButton.new()
		b.device = MARK
		b.button_index = code as MouseButton
		b.pressed = down
		b.position = get_viewport().get_mouse_position()
		b.global_position = b.position
		Input.parse_input_event(b)


func _tap(code: int) -> void:
	_send("key", code, true)
	_send("key", code, false)


func _click(index: int) -> void:
	_send("mouse", index, true)
	_send("mouse", index, false)


func _press(b: int) -> void:
	if not playing():
		_press_menu(b)
		return
	var study := _studying()
	match b:
		JOY_BUTTON_A:
			if study:
				_click(MOUSE_BUTTON_LEFT)
			else:
				_hold(b, "key", KEY_SPACE)
		JOY_BUTTON_B:
			_hold(b, "key", KEY_E if study or _riding() else KEY_CTRL)
		JOY_BUTTON_X:
			if study:
				_hold(b, "key", KEY_E)
			elif _riding():
				_tap(KEY_R)
			else:
				_hold(b, "key", KEY_E)
				if not (is_instance_valid(hud) and hud.prompt_key() == "E"):
					_tap(KEY_R)
				else:
					_x_t = 0.0           # held on past whatever it did: he means the cylinder
		JOY_BUTTON_Y: _hold(b, "key", KEY_Q)
		JOY_BUTTON_LEFT_SHOULDER: _hold(b, "key", KEY_X)
		JOY_BUTTON_RIGHT_SHOULDER: _hold(b, "key", KEY_F)
		JOY_BUTTON_LEFT_STICK:
			_sprint = not _sprint
			_send("key", KEY_SHIFT, _sprint)
		JOY_BUTTON_RIGHT_STICK: _tap(KEY_V)
		JOY_BUTTON_DPAD_UP:
			if study:
				_click(MOUSE_BUTTON_WHEEL_UP)
			else:
				_tap(KEY_T)
		JOY_BUTTON_DPAD_DOWN:
			if study:
				_click(MOUSE_BUTTON_WHEEL_DOWN)
			else:
				_tap(KEY_G)
		JOY_BUTTON_DPAD_LEFT: _tap(KEY_H)
		JOY_BUTTON_DPAD_RIGHT, JOY_BUTTON_BACK: _tap(KEY_J)
		JOY_BUTTON_START: _tap(KEY_ESCAPE)
		100 + JOY_AXIS_TRIGGER_RIGHT: _hold(b, "mouse", MOUSE_BUTTON_LEFT)
		100 + JOY_AXIS_TRIGGER_LEFT:
			_hold(b, "mouse", MOUSE_BUTTON_RIGHT)
			_find_mark()


func _press_menu(b: int) -> void:
	var line := get_viewport().gui_get_focus_owner() as LineEdit
	match b:
		JOY_BUTTON_A: _hold(b, "key", KEY_ENTER)
		JOY_BUTTON_B, JOY_BUTTON_START: _tap(KEY_ESCAPE)
		JOY_BUTTON_X:
			if line:
				_letter(line, 0, -1)
			else:
				_hold(b, "key", KEY_SPACE)
		JOY_BUTTON_LEFT_SHOULDER: if line == null: _tap(KEY_Q)
		JOY_BUTTON_RIGHT_SHOULDER: if line == null: _tap(KEY_E)
		JOY_BUTTON_Y, JOY_BUTTON_BACK: _tap(KEY_F20)      # "press any key" means any


# ------------------------------------------------------------------ sticks

func _stick(x: int, y: int) -> Vector2:
	var v := Vector2(_axis.get(x, 0.0), _axis.get(y, 0.0))
	var l := v.length()
	return Vector2.ZERO if l < DEAD else v / l * minf((l - DEAD) / (0.95 - DEAD), 1.0)


func _process(delta: float) -> void:
	_feel(delta)
	if not on or _away:
		return
	var play := playing()
	if play != _was_play:
		_was_play = play
		_let_go()
		if play:
			_hid = false
		elif DisplayServer.window_is_focused():
			# The arrow lies where a menu can't be under it, and out of sight.
			Input.warp_mouse(get_viewport().get_visible_rect().size - Vector2(2, 2))
	if not play and Input.mouse_mode == Input.MOUSE_MODE_VISIBLE:
		Input.mouse_mode = Input.MOUSE_MODE_HIDDEN
		_hid = true
	if play:
		_look(delta)
	else:
		_menu(delta)


func _look(delta: float) -> void:
	if _x_t >= 0.0:
		_x_t += delta
		if _x_t > 0.45:
			_x_t = -1.0
			_tap(KEY_R)
	if _sprint and _stick(JOY_AXIS_LEFT_X, JOY_AXIS_LEFT_Y).length() < 0.35:
		_sprint = false
		_send("key", KEY_SHIFT, false)
	if not is_instance_valid(player):
		return
	var s := _stick(JOY_AXIS_RIGHT_X, JOY_AXIS_RIGHT_Y)
	var want := Vector2.ZERO               # radians this frame, right and down
	if s != Vector2.ZERO:
		var pull := s.length()
		var rate := pull * pull * 0.75 + pull * 0.25
		want = s.normalized() * rate * Vector2(3.3, 2.1) * float(Settings.get_value("pad_look")) * delta
		if player.hero and player.hero.ads > 0.4:
			want *= 0.48
	if Settings.get_value("pad_assist") and player.active and not _studying():
		if want != Vector2.ZERO and _nearest(3.6, 48.0) != null:
			want *= 0.55
		if _mark_t > 0.0:
			_mark_t -= delta
			if is_instance_valid(_mark) and not _mark.dead:
				want += _off_by(_mark) * (1.0 - exp(-delta * 16.0))
	if want == Vector2.ZERO:
		return
	var px := want / (0.0022 * float(Settings.get_value("mouse_sensitivity")))
	if _mark_t > 0.0 and Settings.get_value("invert_y") and s == Vector2.ZERO:
		px.y = -px.y
	var m := InputEventMouseMotion.new()
	m.device = MARK
	m.relative = px
	m.screen_relative = px
	get_viewport().push_input(m)


## How far right and down of the sights his chest is, in radians.
func _off_by(e: Node3D) -> Vector2:
	var cam: Camera3D = player.camera
	var p := cam.global_transform.affine_inverse() * (e.global_position + Vector3(0, 1.2, 0))
	return Vector2(atan2(p.x, -p.z), -atan2(p.y, Vector2(p.x, p.z).length()))


func _nearest(degrees: float, reach: float) -> Node3D:
	var best: Node3D = null
	var least := deg_to_rad(degrees)
	var cam: Camera3D = player.camera
	for e in get_tree().get_nodes_in_group("enemy"):
		if e.dead or not e.active or not e.visible:
			continue
		var d: float = cam.global_position.distance_to(e.global_position)
		if d > reach:
			continue
		var off := _off_by(e).length()
		if off < least + 0.35 / maxf(d, 1.0):
			least = off
			best = e
	return best


## Bringing the sights up beside somebody brings them onto him, if there is nothing in the way.
func _find_mark() -> void:
	_mark_t = 0.0
	if not Settings.get_value("pad_assist") or not is_instance_valid(player) or not player.active:
		return
	_mark = _nearest(7.0, 42.0)
	if _mark == null:
		return
	var from: Vector3 = player.camera.global_position
	var q := PhysicsRayQueryParameters3D.create(from, _mark.global_position + Vector3(0, 1.2, 0), 1)
	q.exclude = [player.get_rid()]
	var hit: Dictionary = player.get_world_3d().direct_space_state.intersect_ray(q)
	if hit.is_empty() or hit.collider == _mark or _mark.is_ancestor_of(hit.collider):
		_mark_t = 0.2


# ------------------------------------------------------------------ menus

func _menu(delta: float) -> void:
	var v := _stick(JOY_AXIS_LEFT_X, JOY_AXIS_LEFT_Y)
	var way := Vector2i.ZERO
	if v.length() > 0.5:
		way = Vector2i(int(signf(v.x)), 0) if absf(v.x) > absf(v.y) else Vector2i(0, int(signf(v.y)))
	for d in [[JOY_BUTTON_DPAD_UP, Vector2i.UP], [JOY_BUTTON_DPAD_DOWN, Vector2i.DOWN], [JOY_BUTTON_DPAD_LEFT, Vector2i.LEFT], [JOY_BUTTON_DPAD_RIGHT, Vector2i.RIGHT]]:
		if Input.is_joy_button_pressed(_dev, d[0]):
			way = d[1]
	_nav_t -= delta
	if way != _nav:
		_nav = way
		_nav_t = 0.36
		if way != Vector2i.ZERO:
			_step(way)
	elif way != Vector2i.ZERO and _nav_t <= 0.0:
		_nav_t = 0.09
		_step(way)
	var r := _stick(JOY_AXIS_RIGHT_X, JOY_AXIS_RIGHT_Y)
	if r != Vector2.ZERO:
		get_tree().call_group("pad_drag", "pad_drag", r * 620.0 * delta)
		var sc := _scroller()
		if sc:
			sc.scroll_vertical += int(roundf(r.y * 1100.0 * delta))


func _step(way: Vector2i) -> void:
	var f := get_viewport().gui_get_focus_owner()
	if f is LineEdit:
		if way.y != 0:
			_letter(f, -way.y, 0)
		else:
			_letter(f, 0, way.x)
		return
	if f == null or not f.is_visible_in_tree():
		for c: Control in get_tree().root.find_children("*", "Control", true, false):
			if c.focus_mode == Control.FOCUS_ALL and c.is_visible_in_tree() and not (c is ScrollContainer):
				c.grab_focus()
				return
		return
	_tap({Vector2i.UP: KEY_UP, Vector2i.DOWN: KEY_DOWN, Vector2i.LEFT: KEY_LEFT, Vector2i.RIGHT: KEY_RIGHT}[way])


func _scroller() -> ScrollContainer:
	var f: Node = get_viewport().gui_get_focus_owner()
	while f:
		if f is ScrollContainer:
			return f
		f = f.get_parent()
	for c: ScrollContainer in get_tree().root.find_children("*", "ScrollContainer", true, false):
		if c.is_visible_in_tree():
			return c
	return null


## A name, one letter at a time: up and down turn the last letter over, right cuts another, left takes one away.
const LETTERS := " ABCDEFGHIJKLMNOPQRSTUVWXYZ0123456789.'-&"

func _letter(line: LineEdit, turn: int, along: int) -> void:
	var t := line.text.to_upper()
	if along > 0:
		if t.length() < line.max_length:
			t += "A"
	elif along < 0:
		t = t.left(-1) if t.length() > 0 else ""
	elif t == "":
		t = "A"
	else:
		t = t.left(-1) + LETTERS[posmod(LETTERS.find(t.right(1)) + turn, LETTERS.length())]
	line.text = t
	line.caret_column = t.length()
	line.deselect()
	line.text_changed.emit(t)
	UISound.play("hover")


# ------------------------------------------------------------------ in the hands

## The camera already knows every blow, blast and landing; the hands get the same news.
func _feel(delta: float) -> void:
	if not is_instance_valid(player):
		_shake = 0.0
		return
	var s: float = player.camera_shake
	if s > _shake + 0.015:
		var by := s - _shake
		rumble(clampf(by * 6.0, 0.15, 1.0), clampf(by * 4.5, 0.0, 1.0), clampf(0.10 + by * 0.9, 0.1, 0.5))
	_shake = s


func rumble(light: float, heavy: float, seconds: float) -> void:
	if on and not _away and not get_tree().paused and Settings.get_value("pad_rumble"):
		Input.start_joy_vibration(_dev, light, heavy, seconds)


# ------------------------------------------------------------------ what is drawn

## The words for a hint: one way for the keyboard, one for the controller, with {A}, {RT} and so on named for the pad he holds.
func words(keys: String, pad: String) -> String:
	if not on:
		return keys
	for b in NAMES:
		pad = pad.replace("{" + b + "}", NAMES[b][1 if sony else 0])
	return pad


## "[T|{DU}]" in a line is T for one and the arrow for the other.
func either(text: String) -> String:
	var re := RegEx.create_from_string("\\[([^|\\]]*)\\|([^\\]]*)\\]")
	return words(re.sub(text, "$1", true), re.sub(text, "$2", true))


func button_for(cap: String) -> String:
	cap = cap.to_upper()
	if cap == "E":
		return "B" if playing() and (_studying() or _riding()) else "X"
	return CAPS.get(cap, "")


static func width(id: String, h: float) -> float:
	if id.contains("+"):
		var w := -h * 0.2
		for part in id.split("+"):
			w += width(part, h) + h * 0.2
		return w
	return h * (1.5 if id in ["LB", "RB", "LT", "RT", "MENU"] else 1.0)


## Draws one button with its left edge at `at.x` and its middle at `at.y`; gives back how wide it was.
func draw_button(ci: CanvasItem, at: Vector2, id: String, h: float, alpha := 1.0) -> float:
	if id.contains("+"):
		var x := 0.0
		for part in id.split("+"):
			x += draw_button(ci, at + Vector2(x, 0), part, h, alpha) + h * 0.2
		return x - h * 0.2
	var w := width(id, h)
	var c := at + Vector2(w * 0.5, 0)
	var r := h * 0.5
	var ink := Color(0.055, 0.047, 0.043, 0.92 * alpha)
	var bone := Color(UIKit.BONE, alpha)
	var rim := Color(UIKit.BRASS, alpha)
	var font: Font = UIKit.CONDENSED_BOLD
	if FACE.has(id):
		var tint := Color(FACE[id], alpha)
		ci.draw_circle(c, r, ink)
		ci.draw_arc(c, r - 1.0, 0.0, TAU, 32, tint, maxf(1.6, h * 0.075), true)
		if sony:
			var q := r * 0.46
			var t := maxf(1.8, h * 0.09)
			match id:
				"A":
					ci.draw_line(c - Vector2(q, q), c + Vector2(q, q), bone, t, true)
					ci.draw_line(c + Vector2(-q, q), c + Vector2(q, -q), bone, t, true)
				"B": ci.draw_arc(c, q * 1.12, 0.0, TAU, 28, bone, t, true)
				"X": ci.draw_rect(Rect2(c - Vector2(q, q), Vector2(q, q) * 2.0), bone, false, t)
				"Y": ci.draw_polyline(PackedVector2Array([c + Vector2(0, -q * 1.15), c + Vector2(q * 1.1, q * 0.8), c + Vector2(-q * 1.1, q * 0.8), c + Vector2(0, -q * 1.15)]), bone, t, true)
		else:
			_mid(ci, font, c, id, h * 0.72, Color(tint.lerp(Color.WHITE, 0.35), alpha))
	elif id in ["LB", "RB", "LT", "RT"]:
		var box := StyleBoxFlat.new()
		box.bg_color = ink
		box.border_color = rim
		box.set_border_width_all(maxi(1, int(h * 0.06)))
		box.set_corner_radius_all(int(h * 0.22))
		if id.ends_with("T"):
			box.corner_radius_top_left = int(h * 0.45)
			box.corner_radius_top_right = int(h * 0.45)
		ci.draw_style_box(box, Rect2(at.x, at.y - r * 0.86, w, h * 0.86))
		_mid(ci, font, c, NAMES[id][1 if sony else 0], h * 0.62, bone)
	elif id in ["LS", "RS", "L3", "R3"]:
		ci.draw_circle(c, r, ink)
		ci.draw_arc(c, r - 1.0, 0.0, TAU, 32, rim, maxf(1.4, h * 0.06), true)
		ci.draw_circle(c, r * 0.62, Color(0.20, 0.17, 0.15, alpha))
		_mid(ci, font, c, NAMES[id][1] if id.ends_with("3") else id.left(1), h * (0.5 if id.ends_with("3") else 0.6), bone)
	elif id == "MENU":
		ci.draw_circle(c, r, ink)
		ci.draw_arc(c, r - 1.0, 0.0, TAU, 32, rim, maxf(1.4, h * 0.06), true)
		for k in [-1, 0, 1]:
			ci.draw_line(c + Vector2(-r * 0.42, k * r * 0.3), c + Vector2(r * 0.42, k * r * 0.3), bone, maxf(1.5, h * 0.07))
	elif id.begins_with("D"):
		var a := h * 0.17
		var arms := {"DU": Vector2.UP, "DD": Vector2.DOWN, "DL": Vector2.LEFT, "DR": Vector2.RIGHT}
		ci.draw_rect(Rect2(c - Vector2(r, a), Vector2(h, a * 2.0)), ink)
		ci.draw_rect(Rect2(c - Vector2(a, r), Vector2(a * 2.0, h)), ink)
		var plus := PackedVector2Array()
		for p in [Vector2(-a, -r), Vector2(a, -r), Vector2(a, -a), Vector2(r, -a), Vector2(r, a), Vector2(a, a), Vector2(a, r), Vector2(-a, r), Vector2(-a, a), Vector2(-r, a), Vector2(-r, -a), Vector2(-a, -a), Vector2(-a, -r)]:
			plus.append(c + p)
		for k in arms:
			if k == id or (id == "DV" and k in ["DU", "DD"]):
				var d: Vector2 = arms[k]
				var side := Vector2(-d.y, d.x) * a * 0.86
				ci.draw_colored_polygon(PackedVector2Array([c + d * a * 1.2 - side, c + d * a * 1.2 + side, c + d * r * 0.93 + side, c + d * r * 0.93 - side]), bone)
		ci.draw_polyline(plus, rim, maxf(1.2, h * 0.055), true)
	return w


func _mid(ci: CanvasItem, font: Font, c: Vector2, text: String, size: float, col: Color) -> void:
	var s := int(size)
	var w := font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, s).x
	ci.draw_string(font, c + Vector2(-w * 0.5, (font.get_ascent(s) - font.get_descent(s)) * 0.5), text, HORIZONTAL_ALIGNMENT_LEFT, -1, s, col)
