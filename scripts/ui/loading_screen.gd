extends Control
## Chapter loading screen: art, chapter name, a line of story or a tip, a thin progress rule.

const TIPS := [
	"Hurt? Press [T|{DU}] to drink a tonic. It heals 45, takes a moment, and a blow will knock it out of your hand.",
	"Tonics are the small brown bottles. You can carry three: check the shelves in the saloon and the store.",
	"Every boss telegraphs its strike. Pistol-whip ([Q|{Y}]) the moment the swing begins and it staggers.",
	"Hold [right mouse|{LT}] to aim down the iron sights. Press [F|{RB}] to fan the hammer: all six, fast and wild.",
	"Six rounds in the cylinder. Firing interrupts a reload if something gets too close.",
	"A quickstep through an attack is safer than running from it.",
	"Ammunition caches are marked with a lantern. Take them before the fight starts.",
	"The dead fear the bell. Mara knew that before anyone else did.",
]

var info: Dictionary = {}
var _bar: ColorRect
var _bar_bg: ColorRect
var _shown := 0.0
var _target := 0.0
var _art: TextureRect
var _t := 0.0
var _spinner: Control


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	UIKit.full_rect(self)
	theme = UIKit.theme()
	var bg := ColorRect.new()
	bg.color = Color(0.02, 0.018, 0.02)
	UIKit.full_rect(bg)
	add_child(bg)
	_art = TextureRect.new()
	var art_path: String = info.get("art", "")
	if ResourceLoader.exists(art_path):
		_art.texture = load(art_path)
	elif art_path != "none" and ResourceLoader.exists("res://assets/ui/the_ash_bell_title_art.jpg"):
		_art.texture = load("res://assets/ui/the_ash_bell_title_art.jpg")
	_art.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_art.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	_art.modulate = Color(0.75, 0.72, 0.70)
	UIKit.full_rect(_art)
	add_child(_art)
	add_child(UIKit.side_shade(true, 0.92, 0.75))
	add_child(UIKit.vignette(0.7))

	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation", 10)
	col.anchor_top = 1.0
	col.anchor_bottom = 1.0
	col.offset_left = 110
	col.offset_right = 900
	col.offset_top = -330
	col.offset_bottom = -90
	col.alignment = BoxContainer.ALIGNMENT_END
	add_child(col)
	col.add_child(UIKit.caps(info.get("name", ""), 20, UIKit.BRASS, 8))
	col.add_child(UIKit.shadowed(UIKit.title(info.get("title", ""), 64, UIKit.BONE, 8)))
	col.add_child(UIKit.caps(info.get("place", ""), 16, UIKit.MUTED, 4))
	var spacer := Control.new()
	spacer.custom_minimum_size.y = 14
	col.add_child(spacer)
	var blurb := UIKit.label(info.get("blurb", ""), 24, UIKit.PARCHMENT, UIKit.SERIF_ITALIC)
	blurb.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	blurb.custom_minimum_size.x = 700
	col.add_child(blurb)

	var tip_row := HBoxContainer.new()
	tip_row.anchor_left = 1.0
	tip_row.anchor_right = 1.0
	tip_row.anchor_top = 1.0
	tip_row.anchor_bottom = 1.0
	tip_row.offset_left = -640
	tip_row.offset_right = -110
	tip_row.offset_top = -132
	tip_row.offset_bottom = -92
	tip_row.add_theme_constant_override("separation", 14)
	tip_row.alignment = BoxContainer.ALIGNMENT_END
	add_child(tip_row)
	var tip := UIKit.label(Pad.either(TIPS[randi() % TIPS.size()]), 16, UIKit.MUTED, UIKit.BODY_FONT)
	tip.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	tip.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	tip.custom_minimum_size.x = 420
	tip_row.add_child(tip)
	_spinner = Control.new()
	_spinner.custom_minimum_size = Vector2(28, 28)
	_spinner.draw.connect(_draw_spinner)
	tip_row.add_child(_spinner)

	_bar_bg = ColorRect.new()
	_bar_bg.color = Color(1, 1, 1, 0.08)
	_bar_bg.anchor_top = 1.0
	_bar_bg.anchor_bottom = 1.0
	_bar_bg.anchor_right = 1.0
	_bar_bg.offset_left = 110
	_bar_bg.offset_right = -110
	_bar_bg.offset_top = -56
	_bar_bg.offset_bottom = -55
	add_child(_bar_bg)
	_bar = ColorRect.new()
	_bar.color = UIKit.BRASS
	_bar.position = Vector2.ZERO
	_bar.size = Vector2(0, 1)
	_bar_bg.add_child(_bar)
	if Settings.get_value("film_grain"):
		add_child(UIKit.film_grain(0.035))


func set_progress(p: float) -> void:
	_target = clampf(p, 0.0, 1.0)


func _draw_spinner() -> void:
	var c := _spinner.size * 0.5
	var a := _t * 3.4
	_spinner.draw_arc(c, 10.0, a, a + PI * 1.3, 24, Color(UIKit.BRASS, 0.85), 2.0, true)


func _process(delta: float) -> void:
	_t += delta
	_shown = move_toward(_shown, _target, delta * 1.4)
	_bar.size = Vector2(_bar_bg.size.x * _shown, 1)
	_art.scale = Vector2.ONE * (1.04 + _t * 0.006)
	_art.pivot_offset = size * 0.5
	_spinner.queue_redraw()
