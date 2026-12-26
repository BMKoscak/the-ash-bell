extends Control
## Wren's bench in her shop, the Colt laid on the felt: spend cinder-silver on upgrades to the Colt.

signal closed

const UPGRADES := [
	{"id": "blessed", "name": "Blessed rounds", "cost": 6, "frag_disc": 2, "text": "Father Sandoval's water and a cross filed into every nose. Each shot does a third more harm to the dead."},
	{"id": "hammer", "name": "Slicked hammer", "cost": 5, "frag_disc": 0, "text": "Lighter mainspring, polished bolt. Cocking between shots and fanning are 40% faster."},
	{"id": "loader", "name": "Loading gate spring", "cost": 5, "frag_disc": 0, "text": "A stiffer gate spring and a cut-down ejector. Reloading one round at a time is a third faster."},
	{"id": "barrel", "name": "Long barrel", "cost": 6, "frag_disc": 0, "text": "A 7½-inch Artillery barrel off a dead cavalryman. Shots from the hip wander 40% less."},
	{"id": "grips", "name": "Engraved grips", "cost": 4, "frag_disc": 0, "text": "Checkered walnut that sits deeper in the palm. Recoil kicks the sights 30% less."},
	{"id": "incendiary", "name": "Cinder rounds", "cost": 8, "frag_disc": 3, "text": "Shavings of red ore packed under the ball. The dead you hit keep burning for three seconds."},
]


func _cost_of(u: Dictionary) -> int:
	var c := int(u.cost)
	var disc := int(u.get("frag_disc", 0))
	if disc > 0 and Journal.tally("fragments").x > 0:
		c = maxi(2, c - mini(disc, Journal.tally("fragments").x))
	return c

var _list: VBoxContainer
var _silver_label: Label
var _detail: Label
var _voice: AudioStreamPlayer


func _wren(line: String) -> void:
	_voice.stream = load("res://audio/vo/wren_bench_%s.ogg" % line)
	_voice.play()


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	UIKit.full_rect(self)
	theme = UIKit.theme()
	Journal.ensure()
	var col := VBoxContainer.new()
	col.position = Vector2(110, 110)
	col.add_theme_constant_override("separation", 4)
	add_child(col)
	col.add_child(UIKit.caps("Wren's bench  ·  Main Street", 17, UIKit.BRASS, 6))
	col.add_child(UIKit.title("Gunsmith", 60, UIKit.BONE, 8))
	col.add_child(UIKit.rule(260, Color(UIKit.BRASS, 0.6), 1))
	_silver_label = UIKit.label("", 22, UIKit.PARCHMENT, UIKit.BODY_MEDIUM)
	col.add_child(_silver_label)
	var g := Control.new()
	g.custom_minimum_size.y = 20
	col.add_child(g)
	_list = VBoxContainer.new()
	_list.add_theme_constant_override("separation", 2)
	col.add_child(_list)

	_detail = UIKit.label("", 23, UIKit.PARCHMENT, UIKit.SERIF_ITALIC)
	_detail.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_detail.anchor_left = 1.0
	_detail.anchor_right = 1.0
	_detail.offset_left = -640
	_detail.offset_right = -110
	_detail.offset_top = 760
	add_child(_detail)

	var foot := UIKit.hint_bar([["Enter", "Buy"], ["Esc", "Back"]])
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
	_wren("hello")
	_rebuild(0)


func _rebuild(focus: int) -> void:
	for c in _list.get_children():
		c.queue_free()
	var frags := Journal.tally("fragments").x
	_silver_label.text = "Cinder-silver: %d   ·   Bell fragments: %d (discounts Blessed & Cinder rounds)" % [Journal.silver, frags] if frags > 0 else "Cinder-silver carried: %d" % Journal.silver
	for i in UPGRADES.size():
		var u: Dictionary = UPGRADES[i]
		var owned := Journal.has_upgrade(u.id)
		var price := _cost_of(u)
		var label := "%s   %s" % [u.name, "· fitted" if owned else "· %d silver" % price]
		var b := UIKit.menu_button(label, 24, true)
		if owned:
			b.add_theme_color_override("font_color", Color(UIKit.BRASS, 0.8))
		elif Journal.silver < price:
			b.add_theme_color_override("font_color", Color(UIKit.MUTED, 0.7))
		b.focus_entered.connect(func(): _detail.text = u.text)
		b.pressed.connect(func(): _buy(i))
		_list.add_child(b)
	await get_tree().process_frame
	if _list.get_child_count() > focus:
		(_list.get_child(focus) as Button).grab_focus()


func _buy(i: int) -> void:
	var u: Dictionary = UPGRADES[i]
	if Journal.has_upgrade(u.id):
		return
	var price := _cost_of(u)
	if Journal.buy(u.id, price):
		UISound.play("objective", -4.0)
		_wren("buy")
		_detail.text = "%s fitted.  %s" % [u.name, u.text]
	else:
		UISound.play("back")
		_wren("short")
		_detail.text = "Wren shakes her head. \"That's %d silver, Eli. You've got %d.\"" % [price, Journal.silver]
	_rebuild(i)


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("ui_cancel"):
		get_viewport().set_input_as_handled()
		UISound.play("back")
		closed.emit()
