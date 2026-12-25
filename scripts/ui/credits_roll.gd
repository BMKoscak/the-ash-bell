class_name CreditsRoll
extends Control
## The end: the title alone on black, then the names, then the title screen.

signal finished

const LINES := [
	["title", "THE ASH BELL"], ["gap"],
	["head", "A Blind Dragon Studios game"], ["gap"],
	["role", "Game direction"], ["name", "Blind Dragon Studios"],
	["role", "Score"], ["name", "Original cues made with ElevenLabs Music and Google Flow Music"],
	["role", "Voices"], ["name", "Performed with ElevenLabs voices"],
	["role", "Sound design"], ["name", "ElevenLabs sound effects"],
	["role", "Code, story and dialogue"], ["name", "Written with AI assistants"],
	["role", "The Ash Bell"], ["name", "\"Bell near Udzo Monastery\" by Nik (CC BY 4.0)"],
	["role", "Key art"], ["name", "Nano Banana 3"],
	["role", "Bosses, revolver, foundry, train and salt kits"], ["name", "Custom work in Blender"],
	["role", "Western town kit"], ["name", "\"Wild West Town\" by vinish (CC BY 4.0)"],
	["role", "Character animation"], ["name", "Universal Animation Library 1 & 2 by Quaternius (CC0)"],
	["role", "Textures, lantern, barrels, boulders, shrubs"], ["name", "Poly Haven (CC0)"],
	["role", "Typefaces"], ["name", "Cinzel · Barlow · Cormorant (SIL Open Font License)"],
	["role", "Engine"], ["name", "Godot Engine 4.8"], ["gap"],
	["head", "Full asset credits ship in ASSET_CREDITS.md"], ["gap"], ["gap"],
	["title2", "Thank you for playing."]]

var _box: VBoxContainer
var _title: Label
var _music: AudioStreamPlayer
var _t := 0.0
var _y := 0.0
var _over := false


static func fill(box: VBoxContainer, lines: Array) -> void:
	for l in lines:
		var lab: Label
		match l[0]:
			"title": lab = UIKit.title(l[1], 60, UIKit.BONE, 10)
			"title2": lab = UIKit.label(l[1], 30, UIKit.PARCHMENT, UIKit.SERIF_ITALIC)
			"head": lab = UIKit.label(l[1], 24, UIKit.PARCHMENT, UIKit.SERIF_ITALIC)
			"role": lab = UIKit.caps(l[1], 15, UIKit.BRASS, 5)
			"name": lab = UIKit.label(l[1], 22, UIKit.BONE, UIKit.BODY_MEDIUM)
			"gap": lab = UIKit.label(" ", 30)
		lab.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		box.add_child(lab)


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	UIKit.full_rect(self)
	theme = UIKit.theme()
	clip_contents = true
	var bg := ColorRect.new()
	bg.color = Color.BLACK
	UIKit.full_rect(bg)
	add_child(bg)
	_title = UIKit.title("THE ASH BELL", 84, UIKit.BONE, 16)
	_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_title.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	UIKit.full_rect(_title)
	_title.modulate.a = 0.0
	add_child(_title)
	_box = VBoxContainer.new()
	_box.add_theme_constant_override("separation", 10)
	_box.anchor_left = 0.5
	_box.anchor_right = 0.5
	_box.offset_left = -480
	_box.offset_right = 480
	_box.visible = false
	add_child(_box)
	fill(_box, LINES.slice(2))
	_music = AudioStreamPlayer.new()
	_music.stream = load("res://audio/last_morning.ogg")
	_music.bus = "Music"
	_music.volume_db = -6.0
	add_child(_music)
	_music.play()


func _process(delta: float) -> void:
	_t += delta
	_title.modulate.a = smoothstep(1.0, 3.5, _t) * (1.0 - smoothstep(8.0, 10.0, _t))
	if _t < 10.0 or _over:
		return
	if not _box.visible:
		_box.visible = true
		_y = size.y
	_y -= delta * size.y * 0.055
	_box.position.y = _y
	if _y < -_box.size.y * 1.0 - 40.0:
		_end()


func _unhandled_input(e: InputEvent) -> void:
	if _t > 4.0 and e.is_action_pressed("ui_cancel"):
		get_viewport().set_input_as_handled()
		_end()


func _end() -> void:
	if _over:
		return
	_over = true
	var tw := create_tween()
	tw.tween_property(_music, "volume_db", -50.0, 2.5)
	await Game.fade_to(1.0, 2.5)
	finished.emit()
