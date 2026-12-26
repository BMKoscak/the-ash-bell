class_name KeyCap
extends PanelContainer
## One key of a hint. With a controller in hand it is that controller's button instead.

var key := "":
	set(v):
		if v != key:
			key = v
			_show()
var pad := ""                      # a button of its own, where the usual one would be wrong
var size_px := 15
var always_pad := false            # the page of controls shows both, side by side
var never_pad := false
var _label: Label
var _style: StyleBox
var _was := ""


func _init(k := "", px := 15, box: StyleBox = null, l: Label = null) -> void:
	size_px = px
	_style = box
	_label = l
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	if box:
		add_theme_stylebox_override("panel", box)
	if l:
		add_child(l)
	key = k


func _ready() -> void:
	Pad.changed.connect(_show)
	_show()


func _process(_delta: float) -> void:
	if key == "E" and Pad.on and _button() != _was:      # it moves to another finger in the saddle
		_show()


func _button() -> String:
	if not is_inside_tree() or never_pad or not (Pad.on or always_pad):
		return ""
	return pad if pad != "" else Pad.button_for(key)


func _show() -> void:
	if _label == null:
		return
	_was = _button()
	_label.text = key.to_upper()
	_label.visible = _was == ""
	if _was == "":
		add_theme_stylebox_override("panel", _style)
		custom_minimum_size = Vector2.ZERO
	else:
		add_theme_stylebox_override("panel", StyleBoxEmpty.new())
		custom_minimum_size = Vector2(Pad.width(_was, size_px * 1.75), size_px * 1.75)
	queue_redraw()


func _draw() -> void:
	if _was != "":
		Pad.draw_button(self, Vector2(0, size.y * 0.5), _was, size_px * 1.75)
