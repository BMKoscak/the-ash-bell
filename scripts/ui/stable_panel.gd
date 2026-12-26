extends Control
## The livery's board: five things to change on the horse, and whatever is under the cursor is on him already.

signal closed

var _slots: VBoxContainer
var _options: VBoxContainer
var _head: Label
var _silver: Label
var _name: Label
var _detail: Label
var _stats: VBoxContainer
var _action: Label
var _slot := ""
var _in_options := false
var _bench: Node
var _dragging := false


## The right stick turns what is on the bench.
func pad_drag(by: Vector2) -> void:
	if _bench and not get_viewport().gui_get_focus_owner() is LineEdit:
		_bench.drag(by)


func _ready() -> void:
	add_to_group("pad_drag")
	process_mode = Node.PROCESS_MODE_ALWAYS
	UIKit.full_rect(self)
	theme = UIKit.theme()
	Journal.ensure()
	_bench = get_tree().get_first_node_in_group("bench_horse")
	var col := VBoxContainer.new()
	col.position = Vector2(110, 84)
	col.add_theme_constant_override("separation", 4)
	add_child(col)
	col.add_child(UIKit.caps("Emmett's yard  ·  Red Hollow", 17, UIKit.BRASS, 6))
	col.add_child(UIKit.title("Livery", 56, UIKit.BONE, 8))
	col.add_child(UIKit.rule(260, Color(UIKit.BRASS, 0.6), 1))
	_silver = UIKit.label("", 21, UIKit.PARCHMENT, UIKit.BODY_MEDIUM)
	col.add_child(_silver)
	_slots = VBoxContainer.new()
	_slots.position = Vector2(88, 290)
	_slots.add_theme_constant_override("separation", 0)
	add_child(_slots)
	for slot in HorseGear.SLOTS:
		var b := UIKit.menu_button(HorseGear.SLOT_NAMES[slot], 24, true)
		b.name = slot
		b.custom_minimum_size.x = 250
		b.focus_entered.connect(_show_slot.bind(slot))
		b.pressed.connect(_enter)
		_slots.add_child(b)
	_head = UIKit.caps("", 14, UIKit.BRASS, 4)
	_head.position = Vector2(394, 262)
	add_child(_head)
	_options = VBoxContainer.new()
	_options.position = Vector2(368, 290)
	_options.add_theme_constant_override("separation", 0)
	add_child(_options)
	var card := VBoxContainer.new()
	card.position = Vector2(394, 590)
	card.custom_minimum_size.x = 470
	card.add_theme_constant_override("separation", 6)
	add_child(card)
	_name = UIKit.title("", 32, UIKit.BONE, 4)
	card.add_child(_name)
	_detail = UIKit.label("", 23, UIKit.PARCHMENT, UIKit.SERIF_ITALIC)
	_detail.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	card.add_child(_detail)
	_stats = VBoxContainer.new()
	_stats.add_theme_constant_override("separation", 1)
	card.add_child(_stats)
	_action = UIKit.caps("", 17, UIKit.BRASS, 3)
	card.add_child(_action)
	var foot := UIKit.hint_bar([["Enter", "Choose"], ["Drag", "Walk round him"], ["Esc", "Back"]])
	foot.anchor_top = 1.0
	foot.anchor_bottom = 1.0
	foot.offset_left = 110
	foot.offset_top = -70
	foot.offset_bottom = -40
	add_child(foot)
	_money()
	(_slots.get_child(0) as Button).grab_focus()


func _money() -> void:
	_silver.text = "Cinder-silver carried: %d" % Journal.silver


func _show_slot(slot: String) -> void:
	_in_options = false
	if slot != _slot:
		_slot = slot
		_rebuild()
	if _bench:
		_bench.look_at_slot(slot)
		_bench.try_on({})
	for b in _slots.get_children():
		b.add_theme_color_override("font_color", UIKit.BRASS if String(b.name) == slot else Color(UIKit.PARCHMENT, 0.78))
	_describe(HorseGear.option(slot, HorseGear.fitted(slot)))


func _rebuild() -> void:
	for c in _options.get_children():
		_options.remove_child(c)
		c.queue_free()
	_head.text = String(HorseGear.SLOT_NAMES[_slot]).to_upper()
	for o in HorseGear.OPTIONS[_slot]:
		var id: String = o.id
		var on := HorseGear.fitted(_slot) == id
		var have := HorseGear.owns(_slot, id)
		var b := UIKit.menu_button("%s   · %s" % [o.name, "on him" if on else ("owned" if have else "%d silver" % o.cost)], 20, true)
		b.custom_minimum_size.x = 420
		b.focus_entered.connect(_try.bind(id))
		b.pressed.connect(_choose.bind(id))
		if on:
			b.add_theme_color_override("font_color", UIKit.BRASS)
		elif not have and Journal.silver < int(o.cost):
			b.add_theme_color_override("font_color", Color(UIKit.MUTED, 0.7))
		_options.add_child(b)
	var home := _slots.get_node(_slot) as Button
	for b: Button in _options.get_children():
		b.focus_neighbor_left = b.get_path_to(home)
	home.focus_neighbor_right = home.get_path_to(_options.get_child(0))


func _index(id: String) -> int:
	return HorseGear.OPTIONS[_slot].find(HorseGear.option(_slot, id))


func _enter() -> void:
	UISound.play("confirm")
	(_options.get_child(_index(HorseGear.fitted(_slot))) as Button).grab_focus()


func _try(id: String) -> void:
	_in_options = true
	if _bench:
		_bench.try_on({_slot: id})
	_describe(HorseGear.option(_slot, id))


func _describe(o: Dictionary) -> void:
	_name.text = o.name
	_detail.text = o.text
	for c in _stats.get_children():
		_stats.remove_child(c)
		c.queue_free()
	for line in lines_of(o.get("s", {})):
		_stats.add_child(UIKit.label(line, 21, Color(0.62, 0.78, 0.52), UIKit.BODY_MEDIUM))
	if HorseGear.fitted(_slot) == o.id:
		_action.text = "ON HIM"
	elif HorseGear.owns(_slot, o.id):
		_action.text = "YOURS: PUT IT ON HIM"
	else:
		_action.text = "%d SILVER" % o.cost


static func lines_of(s: Dictionary) -> Array:
	var out := []
	for k in s:
		match k:
			"mend": out.append("Mends you to %d in the saddle, away from a fight" % s[k])
			"box": out.append("%d cartridges in the saddlebag" % s[k])
			"tonics": out.append("Carry %d more tonic%s" % [s[k], "" if int(s[k]) == 1 else "s"])
			_:
				var d := int(round((float(s[k]) - 1.0) * 100.0))
				out.append("%s%d%%  %s" % ["+" if d > 0 else "−", absi(d), HorseGear.STATS[k]])
	return out


func _choose(id: String) -> void:
	var o := HorseGear.option(_slot, id)
	if not HorseGear.owns(_slot, id):
		if not Journal.spend(int(o.cost)):
			UISound.play("back")
			_detail.text = "Emmett looks at your hand, then at the horse. \"%d,\" he says. You have %d." % [o.cost, Journal.silver]
			return
		HorseGear.buy(_slot, id)
	HorseGear.fit(_slot, id)
	UISound.play("objective", -4.0)
	_money()
	_rebuild()
	(_options.get_child(_index(id)) as Button).grab_focus()


func _input(event: InputEvent) -> void:
	if event is InputEventMouseButton and event.button_index in [MOUSE_BUTTON_LEFT, MOUSE_BUTTON_RIGHT]:
		_dragging = event.pressed and event.position.x > size.x * 0.42
	elif event is InputEventMouseMotion and _dragging and _bench:
		_bench.drag(event.relative)


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("ui_cancel"):
		get_viewport().set_input_as_handled()
		UISound.play("back")
		if _in_options:
			(_slots.get_node(_slot) as Button).grab_focus()
		else:
			closed.emit()
