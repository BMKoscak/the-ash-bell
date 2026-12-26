extends Control
## Wren's bench. Left: the twelve things she can change. Beside it: what there is for the one picked.
## Whatever is under the cursor is on the gun under the lamp already, so nothing is paid for unseen.

signal closed

var _slots: VBoxContainer
var _options: VBoxContainer
var _scroll: ScrollContainer
var _head: Label
var _silver_label: Label
var _name: Label
var _detail: Label
var _stats: VBoxContainer
var _action: Label
var _voice: AudioStreamPlayer
var _slot := ""
var _focus_option := -1
var _bench: Node
var _edit: LineEdit
var _dragging := false
var lending := false        # at the range: nothing is bought, anything can be tried


func _wren(line: String) -> void:
	_voice.stream = load("res://audio/vo/wren_bench_%s.ogg" % line)
	_voice.play()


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
	_bench = get_tree().get_first_node_in_group("bench_colt")
	var shade := UIKit.side_shade(true, 0.94, 0.46)      # a gilt barrel must not shine through the words
	(shade.texture as GradientTexture2D).gradient.set_offset(1, 0.78)
	(shade.texture as GradientTexture2D).gradient.set_color(1, Color(0.01, 0.01, 0.012, 0.86))
	add_child(shade)
	var col := VBoxContainer.new()
	col.position = Vector2(110, 84)
	col.add_theme_constant_override("separation", 4)
	add_child(col)
	col.add_child(UIKit.caps("Wren's range  ·  nothing to pay" if lending else "Wren's bench  ·  Main Street", 17, UIKit.BRASS, 6))
	col.add_child(UIKit.title("On loan" if lending else "Gunsmith", 56, UIKit.BONE, 8))
	col.add_child(UIKit.rule(260, Color(UIKit.BRASS, 0.6), 1))
	_silver_label = UIKit.label("", 21, UIKit.PARCHMENT, UIKit.BODY_MEDIUM)
	col.add_child(_silver_label)

	_slots = VBoxContainer.new()
	_slots.position = Vector2(88, 262)
	_slots.add_theme_constant_override("separation", 0)
	add_child(_slots)
	for slot in ColtKit.SLOTS:
		if slot == "barrel" or slot == "finish":
			var h := UIKit.caps("How it shoots" if slot == "barrel" else "How it looks", 14, UIKit.BRASS, 4)
			var pad := MarginContainer.new()
			pad.add_theme_constant_override("margin_left", 26)
			pad.add_theme_constant_override("margin_top", 0 if slot == "barrel" else 18)
			pad.add_theme_constant_override("margin_bottom", 5)
			pad.add_child(h)
			_slots.add_child(pad)
		var b := UIKit.menu_button(ColtKit.SLOT_NAMES[slot], 20, true)
		b.name = slot
		b.custom_minimum_size.x = 250
		b.focus_entered.connect(_show_slot.bind(slot))
		b.pressed.connect(_enter_options)
		_slots.add_child(b)
	if not lending:
		var rb := UIKit.menu_button("Special rounds", 20, true)
		rb.name = "rounds"
		rb.custom_minimum_size.x = 250
		rb.focus_entered.connect(_show_slot.bind("rounds"))
		rb.pressed.connect(_enter_options)
		_slots.add_child(rb)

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

	var foot := UIKit.hint_bar([["Enter", "Choose"], ["Drag", "Turn the gun"], ["Esc", "Back"]])
	foot.anchor_top = 1.0
	foot.anchor_bottom = 1.0
	foot.offset_left = 110
	foot.offset_top = -70
	foot.offset_bottom = -40
	add_child(foot)
	_voice = AudioStreamPlayer.new()
	_voice.bus = "Voice"
	_voice.process_mode = Node.PROCESS_MODE_ALWAYS
	add_child(_voice)
	if not lending:
		_wren("hello")
	_money()
	(_slots.get_node("barrel") as Button).grab_focus()


func _money() -> void:
	var frags := Journal.tally("fragments").x
	_silver_label.text = "Cinder-silver carried: %d" % Journal.silver
	if frags > 0:
		_silver_label.text += "   ·   Bell fragments: %d, off the blessed and cinder rounds" % frags


func _show_slot(slot: String) -> void:
	_focus_option = -1
	if slot != _slot:
		_slot = slot
		_rebuild()
	if _bench:
		_bench.look_at_slot("load" if slot == "rounds" else slot)
		_bench.try_on({})
	for b in _slots.get_children():
		if b is Button:
			b.add_theme_color_override("font_color", UIKit.BRASS if String(b.name) == slot else Color(UIKit.PARCHMENT, 0.78))
	if slot == "rounds":
		_describe_rounds("silver")
	else:
		_describe(ColtKit.option(slot, ColtKit.fitted(slot)))


func _rebuild() -> void:
	for c in _options.get_children():
		_options.remove_child(c)
		c.queue_free()
	if _slot == "rounds":
		_rebuild_rounds()
		return
	_head.text = String(ColtKit.SLOT_NAMES[_slot]).to_upper()
	for o in ColtKit.OPTIONS[_slot]:
		var id: String = o.id
		var b := UIKit.menu_button(_label_of(o), 20, true)
		b.custom_minimum_size.x = 420
		b.focus_entered.connect(_try.bind(id))
		b.pressed.connect(_choose.bind(id))
		if ColtKit.fitted(_slot) == id:
			b.add_theme_color_override("font_color", UIKit.BRASS)
		elif not ColtKit.owns(_slot, id) and (o.has("from") or Journal.silver < ColtKit.price(_slot, id)):
			b.add_theme_color_override("font_color", Color(UIKit.MUTED, 0.7))
		_options.add_child(b)
	# Left and right walk between the two lists.
	for b: Button in _options.get_children():
		b.focus_neighbor_left = b.get_path_to(_slots.get_node(_slot))
	(_slots.get_node(_slot) as Button).focus_neighbor_right = (_slots.get_node(_slot) as Button).get_path_to(_options.get_child(0))


## Silver, salt and powder by the three, for the wheel.
func _rebuild_rounds() -> void:
	_head.text = "THREE TO A PACKET"
	for kind in Cartridges.KINDS.slice(1):
		var info: Dictionary = Cartridges.INFO[kind]
		var b := UIKit.menu_button("%s   · %d silver   · carrying %d" % [info.name, info.cost, Cartridges.count(kind)], 20, true)
		b.custom_minimum_size.x = 420
		b.focus_entered.connect(func() -> void:
			_focus_option = Cartridges.KINDS.find(kind) - 1
			_describe_rounds(kind))
		b.pressed.connect(_buy_rounds.bind(kind))
		if Journal.silver < int(info.cost) or Cartridges.count(kind) >= Cartridges.MOST:
			b.add_theme_color_override("font_color", Color(UIKit.MUTED, 0.7))
		_options.add_child(b)
		b.focus_neighbor_left = b.get_path_to(_slots.get_node("rounds"))
	(_slots.get_node("rounds") as Button).focus_neighbor_right = (_slots.get_node("rounds") as Button).get_path_to(_options.get_child(0))


func _describe_rounds(kind: String) -> void:
	var info: Dictionary = Cartridges.INFO[kind]
	_name.text = info.name
	_detail.text = info.text
	for c in _stats.get_children():
		_stats.remove_child(c)
		c.queue_free()
	_stats.add_child(UIKit.label(Pad.words("Hold X in the field to choose what goes in the cylinder.", "Hold {LB} in the field to choose what goes in the cylinder."), 19, UIKit.PARCHMENT, UIKit.BODY_MEDIUM))
	_action.text = "ALL YOU CAN CARRY" if Cartridges.count(kind) >= Cartridges.MOST else "%d SILVER FOR THREE" % info.cost


func _buy_rounds(kind: String) -> void:
	if Cartridges.count(kind) >= Cartridges.MOST:
		UISound.play("back")
		return
	if not Journal.spend(int(Cartridges.INFO[kind].cost)):
		UISound.play("back")
		_wren("short")
		_detail.text = "Wren shakes her head. \"That's %d silver, Eli. You've got %d.\"" % [Cartridges.INFO[kind].cost, Journal.silver]
		return
	Cartridges.add(kind, 3)
	UISound.play("objective", -4.0)
	_money()
	var i := Cartridges.KINDS.find(kind) - 1
	_rebuild()
	(_options.get_child(i) as Button).grab_focus()


func _label_of(o: Dictionary) -> String:
	var tail := ""
	if lending and ColtKit.fitted(_slot) != o.id:
		tail = "" if ColtKit.owns(_slot, o.id) else "on loan"
	elif ColtKit.fitted(_slot) == o.id:
		tail = "on the gun"
	elif ColtKit.owns(_slot, o.id):
		tail = "owned"
	elif o.has("from"):
		tail = "not found"
	else:
		tail = "%d silver" % ColtKit.price(_slot, o.id)
	return "%s   · %s" % [o.name, tail] if tail != "" else o.name


func _enter_options() -> void:
	if _slot == "rounds":
		(_options.get_child(0) as Button).grab_focus()
		UISound.play("confirm")
		return
	for i in _options.get_child_count():
		if ColtKit.OPTIONS[_slot][i].id == ColtKit.fitted(_slot):
			(_options.get_child(i) as Button).grab_focus()
			UISound.play("confirm")


func _try(id: String) -> void:
	_focus_option = ColtKit.OPTIONS[_slot].find(ColtKit.option(_slot, id))
	if _bench:
		_bench.try_on({_slot: id})
	_describe(ColtKit.option(_slot, id))


func _describe(o: Dictionary) -> void:
	_name.text = o.name
	_detail.text = o.text
	for c in _stats.get_children():
		_stats.remove_child(c)
		c.queue_free()
	for line in lines_of(o.get("s", {})):
		var l := UIKit.label(line[0], 21, Color(0.62, 0.78, 0.52) if line[1] else Color(0.86, 0.42, 0.30), UIKit.BODY_MEDIUM)
		_stats.add_child(l)
	if ColtKit.fitted(_slot) == o.id:
		_action.text = "ON THE GUN" if not (_slot == "name" and o.id == "custom") else "CHOOSE AGAIN TO CHANGE THE LETTERS"
	elif lending:
		_action.text = "TRY IT ON THE LINE"
	elif ColtKit.owns(_slot, o.id):
		_action.text = "YOURS: FIT IT"
	elif o.has("from"):
		_action.text = String(o.from).to_upper()
	else:
		_action.text = "%d SILVER, FITTED" % ColtKit.price(_slot, o.id)


## Each stat a choice changes, in words, with whether that is good news.
static func lines_of(s: Dictionary) -> Array:
	var out := []
	for k in s:
		if k == "burn":
			out.append(["Sets the dead alight", true])
			continue
		var d := int(round((float(s[k]) - 1.0) * 100.0))
		var good: bool = (d < 0) == (k in ColtKit.LESS_IS_BETTER)
		out.append(["%s%d%%  %s" % ["+" if d > 0 else "−", absi(d), ColtKit.STATS[k]], good])
	out.sort_custom(func(a, b): return a[1] and not b[1])
	return out


func _choose(id: String) -> void:
	var o := ColtKit.option(_slot, id)
	var i: int = ColtKit.OPTIONS[_slot].find(o)
	if lending:
		var lent := ColtKit.loan.duplicate()
		lent[_slot] = id
		ColtKit.lend(lent)
		UISound.play("objective", -4.0)
		_rebuild()
		(_options.get_child(i) as Button).grab_focus()
		return
	if not ColtKit.owns(_slot, id):
		if o.has("from"):
			UISound.play("back")
			_detail.text = "\"That one I can't make, Eli. Bring it to me and I'll fit it.\""
			return
		var cost := ColtKit.price(_slot, id)
		if not Journal.spend(cost):
			UISound.play("back")
			_wren("short")
			_detail.text = "Wren shakes her head. \"That's %d silver, Eli. You've got %d.\"" % [cost, Journal.silver]
			return
		ColtKit.give(_slot, id)
		_wren("buy")
	if _slot == "name" and id == "custom":
		_letters()
	ColtKit.fit(_slot, id)
	UISound.play("objective", -4.0)
	_money()
	_rebuild()
	if _edit == null:
		(_options.get_child(i) as Button).grab_focus()


## What goes along the barrel, typed straight onto it.
func _letters() -> void:
	_edit = LineEdit.new()
	_edit.text = Journal.engraved
	_edit.max_length = 14
	_edit.alignment = HORIZONTAL_ALIGNMENT_CENTER
	_edit.add_theme_font_override("font", UIKit.TITLE_FONT)
	_edit.add_theme_font_size_override("font_size", 30)
	_edit.position = Vector2(394, 420)
	_edit.size = Vector2(400, 56)
	add_child(_edit)
	_edit.text_changed.connect(func(t: String) -> void:
		if _bench:
			_bench.try_on({"name": "custom", "engraved": t.to_upper()}))
	_edit.text_submitted.connect(func(_t): _letters_done(true))
	_edit.grab_focus.call_deferred()
	_edit.select_all.call_deferred()
	if Pad.on:
		_detail.text = Pad.words("", "Up and down turn the letter. Right cuts another, left takes one away. {A} when it's done.")


func _letters_done(keep: bool) -> void:
	if _edit == null:
		return
	if keep:
		Journal.engraved = _edit.text.strip_edges().to_upper()
		Journal.save()
	_edit.queue_free()
	_edit = null
	ColtKit.fit("name", "custom" if Journal.engraved != "" else "none")
	_rebuild()
	(_options.get_child(1) as Button).grab_focus()


func _input(event: InputEvent) -> void:
	if event is InputEventMouseButton and event.button_index in [MOUSE_BUTTON_LEFT, MOUSE_BUTTON_RIGHT]:
		_dragging = event.pressed and event.position.x > size.x * 0.42
	elif event is InputEventMouseMotion and _dragging and _bench:
		_bench.drag(event.relative)


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("ui_cancel"):
		get_viewport().set_input_as_handled()
		UISound.play("back")
		if _edit:
			_letters_done(false)
		elif _focus_option >= 0:
			(_slots.get_node(_slot) as Button).grab_focus()
		else:
			closed.emit()
