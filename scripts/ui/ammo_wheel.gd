class_name AmmoWheel
extends Control
## Held open with X: four kinds of round round a cylinder, picked by leaning the mouse that way.
## The world runs slow while it is up.

signal picked(kind: String)

const SLOW := 0.22
var open := false
var holder: Node            # whose hand it is
var _aim := Vector2.ZERO
var _pick := 0
var _w := 0.0
var _icons := {}


func _ready() -> void:
	UIKit.full_rect(self)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	process_mode = Node.PROCESS_MODE_ALWAYS
	visible = false


## Alt-tabbed away with X down: the key never comes up, so let go of it here.
func _notification(what: int) -> void:
	if what == NOTIFICATION_APPLICATION_FOCUS_OUT and open:
		close(false)


func _exit_tree() -> void:
	close(false)


func show_wheel(now: String) -> void:
	open = true
	visible = true
	_aim = Vector2.ZERO
	_pick = maxi(0, Cartridges.KINDS.find(now))
	Engine.time_scale = SLOW
	UISound.play("hover")


func lean(by: Vector2) -> void:
	_aim = (_aim + by).limit_length(90.0)
	if _aim.length() < 26.0:
		return
	var i := posmod(int(round((_aim.angle() + PI * 0.5) / (PI * 0.5))), 4)
	if i != _pick:
		_pick = i
		UISound.play("hover")


func close(take: bool) -> void:
	if not open:
		return
	open = false
	Engine.time_scale = 1.0
	if take:
		picked.emit(Cartridges.KINDS[_pick])


func _process(delta: float) -> void:
	var real := delta / maxf(Engine.time_scale, 0.01)
	_w = move_toward(_w, 1.0 if open else 0.0, real * 7.0)
	if _w <= 0.0 and not open:
		visible = false
	if open and (get_tree().paused or (holder and not bool(holder.get("active")))):      # paused or dead: the key's release goes elsewhere
		close(false)
	if open and Engine.time_scale > SLOW:
		Engine.time_scale = SLOW
	queue_redraw()


func _draw() -> void:
	var c := size * 0.5
	var k := _w * _w * (3.0 - 2.0 * _w)
	draw_rect(Rect2(Vector2.ZERO, size), Color(0.02, 0.015, 0.01, 0.42 * k))
	var r := 150.0 * lerpf(0.86, 1.0, k)
	# The drum: a steel disc with four chambers cut in it.
	draw_circle(c, r + 62.0, Color(0.045, 0.038, 0.032, 0.80 * k))
	draw_arc(c, r + 62.0, 0, TAU, 96, Color(UIKit.BRASS, 0.55 * k), 2.0, true)
	draw_arc(c, r + 55.0, 0, TAU, 96, Color(UIKit.BRASS, 0.18 * k), 1.0, true)
	for i in 24:
		var a := TAU * i / 24.0
		draw_line(c + Vector2.from_angle(a) * (r + 55.0), c + Vector2.from_angle(a) * (r + 61.0), Color(UIKit.BRASS, 0.30 * k), 1.0, true)
	for i in 4:
		var kind: String = Cartridges.KINDS[i]
		var info: Dictionary = Cartridges.INFO[kind]
		var n := -1 if kind == "belt" else Cartridges.count(kind)
		var on := i == _pick
		var a := -PI * 0.5 + i * PI * 0.5
		var at := c + Vector2.from_angle(a) * (r - 28.0)
		if on:
			draw_arc(c, r + 58.0, a - 0.62, a + 0.62, 32, Color(info.tint, 0.95 * k), 7.0, true)
		draw_circle(at, 55.0, Color(0.012, 0.010, 0.009, 0.92 * k))
		draw_arc(at, 55.0, 0, TAU, 64, Color(info.tint if on else UIKit.BRASS, (0.95 if on else 0.30) * k), 2.5 if on else 1.2, true)
		_round(at, info.tint, kind, (1.0 if n != 0 else 0.30) * k * (1.0 if on else 0.75), 1.12 if on else 0.95)
		if n >= 0:
			draw_circle(at + Vector2(38, 38), 15.0, Color(0.05, 0.04, 0.035, k))
			draw_string(UIKit.CONDENSED_BOLD, at + Vector2(24, 46), str(n), HORIZONTAL_ALIGNMENT_CENTER, 28, 22, Color(UIKit.BONE if n > 0 else UIKit.EMBER, k))
	var info: Dictionary = Cartridges.INFO[Cartridges.KINDS[_pick]]
	var f := UIKit.TITLE_FONT
	draw_circle(c, 62.0, Color(0.045, 0.038, 0.032, k))
	draw_string(f, c + Vector2(-80, 7), String(info.name).to_upper(), HORIZONTAL_ALIGNMENT_CENTER, 160, 19, Color(UIKit.BONE, k))
	var y := c.y + r + 104.0
	draw_string(UIKit.BODY_MEDIUM, Vector2(c.x - 449, y + 1), info.text, HORIZONTAL_ALIGNMENT_CENTER, 900, 25, Color(0, 0, 0, 0.8 * k))
	draw_string(UIKit.BODY_MEDIUM, Vector2(c.x - 450, y), info.text, HORIZONTAL_ALIGNMENT_CENTER, 900, 25, Color(UIKit.BONE, k))


## One cartridge standing up: rimmed brass case, crimp, and the ball that gives it its name.
func _round(at: Vector2, tint: Color, kind: String, alpha: float, s: float) -> void:
	var brass := Color(0.78, 0.56, 0.25, alpha)
	var dark := Color(0.40, 0.26, 0.10, alpha)
	var pale := Color(1.0, 0.86, 0.55, alpha)
	var w := 11.0 * s
	var top := at.y - 6.0 * s
	var foot := at.y + 34.0 * s
	draw_rect(Rect2(at.x - w, top, w * 2.0, foot - top), brass)
	draw_rect(Rect2(at.x - w, top, w * 0.45, foot - top), dark)
	draw_rect(Rect2(at.x + w * 0.62, top, w * 0.38, foot - top), dark)
	draw_rect(Rect2(at.x - w * 0.35, top, w * 0.35, foot - top), pale)
	draw_rect(Rect2(at.x - w * 1.2, foot, w * 2.4, 4.0 * s), brass)
	draw_line(Vector2(at.x - w, top + 5.0 * s), Vector2(at.x + w, top + 5.0 * s), dark, 1.5)
	var ball := Color(0.42, 0.42, 0.45) if kind == "belt" else tint
	var pts := PackedVector2Array()
	for i in 17:
		var t := i / 16.0 * PI
		pts.append(Vector2(at.x - cos(t) * w * 0.95, top - pow(sin(t), 0.72) * 24.0 * s))
	draw_colored_polygon(pts, Color(ball, alpha))
	draw_line(Vector2(at.x - w * 0.3, top - 3.0 * s), Vector2(at.x - w * 0.12, top - 17.0 * s), Color(1, 1, 1, 0.55 * alpha), 2.5 * s, true)
	if kind == "salt":
		for i in 9:
			draw_rect(Rect2(at + Vector2(-7.0 + (i % 3) * 5.5, -24.0 + int(i / 3.0) * 5.5) * s, Vector2(3, 3) * s), Color(0.62, 0.58, 0.52, alpha))
	elif kind == "powder":
		draw_line(Vector2(at.x - w * 0.8, top - 5.0 * s), Vector2(at.x + w * 0.8, top - 5.0 * s), Color(0.12, 0.05, 0.03, alpha), 3.0 * s)
