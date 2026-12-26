class_name CreditsRoll
extends Control
## The end. A sheet of old paper; a pen draws the places and the people of the story, one picture
## after another, and the names stand beside them. The theme that began in the last scene runs on
## underneath. When the last picture is dry there is one more page.

signal finished

const PICTURES := "res://assets/credits/%s.png"
const DRAW_SECONDS := 15.0
const CLOSED := {"dawn": "end_dawn", "rope": "end_rope", "": "end_dawn"}

## picture -> the pages that stand beside it. A page is [role, name, name, ...], several to a page.
const SPREADS := [
	["chapel", [
		[["A game by", "Blind Dragon Studios"]],
		[["Direction and design", "Blind Dragon Studios"], ["Code, story and dialogue", "Written with AI assistants"]],
		[["Built in", "Godot Engine 4.8"], ["Physics", "Jolt Physics"], ["Terrain", "Terrain3D by Tokisan Games"]]]],
	["rider", [
		[["Eli", "who came looking"], ["Mara", "who was already here"]],
		[["Wren", "gunsmith"], ["Father Sandoval", "priest of Red Hollow"], ["Tolland", "of the bell works"]],
		[["Mr. Finch", "the Grand Hotel"], ["Hollis", "the saloon"], ["Pike", "the store"], ["Old Cobb", "the depot"]],
		[["Also in the cast", "Daniel Wren · the storekeeper", "a clerk · a girl · a pilgrim", "four spirits of the basin"], ["Every voice", "performed with ElevenLabs"]]]],
	["foreman", [
		[["I", "The Cinder Marshal"], ["II", "The Bell-Wraith Foreman"]],
		[["III", "The Undertaker"], ["IV", "The Deacon"], ["V", "The Cantor"]],
		[["Character bodies", "tegnemaskin · velesi · patromes", "atomizr · human being", "ALTEREGO · Kasit Studio", "Leonardo Carvalho"], ["Sketchfab", "CC BY 4.0"]],
		[["Character animation", "Universal Animation Library 1 and 2", "by Quaternius, CC0"], ["Spirit animals", "Quaternius, CC0", "Owl by Poly by Google, CC BY 3.0"]]]],
	["train", [
		[["VI", "The Precentor"], ["VII", "The Conductor"]],
		[["The Colt", "Guy in a Poncho, CC BY 4.0"], ["Eli's hands", "DJMaesen, CC BY 4.0"]],
		[["The Ash Bell", "\"Bell near Udzo Monastery\"", "by Nik, CC BY 4.0"], ["Eli's horse", "henry_7, CC BY 4.0"]],
		[["Out on the frontier", "choppar · DanielGrps · Chenchanchong", "donnichols · Strifey7 · steve_Emfore", "Yag1z · PickledCactusAlan"], ["Sketchfab", "CC BY 4.0"]]]],
	["smelter", [
		[["VIII", "The Smelter"], ["IX", "Mayor Pell"], ["X", "The Bellwright"]],
		[["Modelled in Blender for this game", "Red Hollow and its interiors", "the chapel and the crypt", "the Red Vein mine · Number Nine"]],
		[["Modelled in Blender for this game", "Tolland Bell Works · Saltwell", "the Great Bell", "every boss, coat, hat and beard"]],
		[["Western town kit", "\"Wild West Town\"", "by vinish, CC BY 4.0"], ["Stagecoach and cowgirl", "Mint, CC0"]]]],
	["bell", [
		[["Scans, textures and skies", "Poly Haven, CC0"], ["with thanks to", "Rajil Jose Macatangay · James Ray Cock", "Rico Cilliers · Greg Zaal", "Jenelle van Heerden", "Jarod Guest · Sergej Majboroda"]],
		[["Score", "composed with ElevenLabs Music", "and Google Flow Music"], ["Traditional", "Silent Night · Auld Lang Syne", "Jingle Bells"]],
		[["Sound", "ElevenLabs sound effects", "and our own synthesis"], ["Chapter art", "Nano Banana 3"]],
		[["Typefaces", "Cinzel · Cormorant · Barlow · Rye", "SIL Open Font License"], ["Every asset and its licence", "ASSET_CREDITS.md, beside the game"]]]],
	["", [
		[["For everyone who has kept", "one more day"]],
		[["Thank you", "for playing"]]]]]

var ending := ""                # "dawn", "rope", or "" when opened from the title screen
var _paper: ShaderMaterial
var _pic: TextureRect
var _ink: ShaderMaterial
var _side: VBoxContainer
var _music: AudioStreamPlayer
var _pen: AudioStreamPlayer
var _t := 0.0
var _over := false


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	UIKit.full_rect(self)
	theme = UIKit.theme()
	clip_contents = true
	var bg := ColorRect.new()
	UIKit.full_rect(bg)
	_paper = ShaderMaterial.new()
	_paper.shader = load("res://shaders/credits_paper.gdshader")
	bg.material = _paper
	add_child(bg)
	_pic = TextureRect.new()
	_pic.anchor_left = 0.045
	_pic.anchor_right = 0.625
	_pic.anchor_top = 0.09
	_pic.anchor_bottom = 0.91
	_pic.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_pic.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	_ink = ShaderMaterial.new()
	_ink.shader = load("res://shaders/ink_drawing.gdshader")
	_pic.material = _ink
	add_child(_pic)
	_side = VBoxContainer.new()
	_side.anchor_left = 0.655
	_side.anchor_right = 0.955
	_side.anchor_top = 0.12
	_side.anchor_bottom = 0.88
	_side.alignment = BoxContainer.ALIGNMENT_CENTER
	_side.add_theme_constant_override("separation", 4)
	add_child(_side)
	_pen = AudioStreamPlayer.new()
	_pen.bus = "SFX"
	_pen.volume_db = -60.0
	if ResourceLoader.exists("res://audio/sfx/pen_scratch.ogg"):
		_pen.stream = load("res://audio/sfx/pen_scratch.ogg")
		_pen.stream.loop = true
	add_child(_pen)
	var room := 185.0
	if Game.score_left() > 60.0:
		room = Game.score_left() - 6.0
	else:
		_music = AudioStreamPlayer.new()
		_music.stream = load("res://audio/%s.ogg" % CLOSED[ending])
		_music.bus = "Music"
		_music.volume_db = -5.0
		add_child(_music)
		_music.play(100.0 if ending == "" else 0.0)
	_run(clampf(room, 165.0, 236.0))


func _run(total: float) -> void:
	if not await _wait(1.2):
		return
	var pages := 0
	for s in SPREADS:
		pages += (s[1] as Array).size()
	var each := (total - 1.2 - SPREADS.size() * 1.6) / pages
	for s in SPREADS:
		var which: String = s[0] if s[0] != "" else ("rope" if ending == "rope" else "belfry")
		_pic.texture = load(PICTURES % which)
		_ink.set_shader_parameter("clock", 0.0)
		_ink.set_shader_parameter("wash", 0.0)
		var draw := create_tween()
		draw.tween_method(func(v: float) -> void: _ink.set_shader_parameter("clock", v), 0.0, 1.0, DRAW_SECONDS)
		_scratch(true)
		draw.tween_callback(_scratch.bind(false))
		for p in s[1]:
			_page(p)
			if not await _wait(each - 0.7):
				return
			create_tween().tween_property(_side, "modulate:a", 0.0, 0.7)
			if not await _wait(0.7):
				return
		create_tween().tween_method(func(v: float) -> void: _ink.set_shader_parameter("wash", v), 0.0, 1.0, 1.5)
		if not await _wait(1.6):
			return
	if ending != "" and not await _one_more_page():
		return
	_end()


func _page(groups: Array) -> void:
	for c in _side.get_children():
		_side.remove_child(c)
		c.queue_free()
	var dark := Color(0.115, 0.075, 0.050)
	var rust := Color(0.42, 0.16, 0.07)
	for g in groups:
		var role := UIKit.caps(g[0], 19, rust, 4)
		role.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		_side.add_child(role)
		for i in range(1, g.size()):
			var l := UIKit.label(g[i], 46 if i == 1 and g.size() < 4 else 33, dark, UIKit.SERIF_ITALIC)
			l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
			_side.add_child(l)
		var gap := Control.new()
		gap.custom_minimum_size.y = 30
		_side.add_child(gap)
	_side.modulate.a = 0.0
	create_tween().tween_property(_side, "modulate:a", 1.0, 1.1)


## What was on the table after the pen was put down. Nobody is sitting there.
func _one_more_page() -> bool:
	_pic.texture = null
	_side.visible = false
	if not await _wait(3.5):
		return false
	var lines := VBoxContainer.new()
	lines.anchor_left = 0.17
	lines.anchor_right = 0.86
	lines.anchor_top = 0.20
	lines.anchor_bottom = 0.86
	lines.add_theme_constant_override("separation", 14)
	add_child(lines)
	if ending == "dawn":
		if not await _write(lines, "Eli,", 64, 0.5) or not await _wait(0.9):
			return false
		if not await _write(lines, "You left the lamp burning again.", 64, 2.6) or not await _wait(1.6):
			return false
		if not await _write(lines, "I put it out. Go on.", 64, 1.9) or not await _wait(1.8):
			return false
		if not await _write(lines, "                                                                      M.", 64, 0.7) or not await _wait(3.0):
			return false
		var tw := create_tween()       # and the candle goes, all by itself
		var dark := ColorRect.new()
		dark.color = Color(0, 0, 0, 0)
		UIKit.full_rect(dark)
		add_child(dark)
		tw.tween_property(dark, "color:a", 1.0, 0.5)
		return await _wait(3.0)
	for i in 6:
		if not await _write(lines, ["Tomorrow.", "Tomorrow.", "Tomorrow, I promise.", "Tomorrow.", "Tomorrow", "Tomor"][i], 58, 1.0 - i * 0.09) or not await _wait(0.42 - i * 0.05):
			return false
	if not await _wait(3.2):
		return false
	# The next line is in another hand.
	if not await _write(lines, "It is only heavy at first.", 46, 2.4, load("res://assets/fonts/Cinzel.ttf")) or not await _wait(1.4):
		return false
	var knock := AudioStreamPlayer.new()
	knock.stream = load("res://audio/sfx/bell_knocks.wav") if ResourceLoader.exists("res://audio/sfx/bell_knocks.wav") else load("res://audio/sfx/bell_knocks.ogg")
	knock.bus = "SFX"
	add_child(knock)
	knock.play()
	return await _wait(3.4)


func _write(into: Control, text: String, size: int, secs: float, font: Font = null) -> bool:
	var l := UIKit.label(text, size, Color(0.10, 0.065, 0.045), font if font else UIKit.SERIF_ITALIC)
	l.visible_ratio = 0.0
	into.add_child(l)
	_scratch(true)
	create_tween().tween_property(l, "visible_ratio", 1.0, secs)
	var ok := await _wait(secs)
	_scratch(false)
	return ok


func _scratch(on: bool) -> void:
	if _pen.stream == null:
		return
	if on and not _pen.playing:
		_pen.play(randf() * 6.0)
	create_tween().tween_property(_pen, "volume_db", -17.0 if on else -60.0, 0.12 if on else 0.2)


func _flame(v: float) -> void:
	_paper.set_shader_parameter("flame", v)


## False when the credits were closed meanwhile.
func _wait(secs: float) -> bool:
	await get_tree().create_timer(maxf(secs, 0.01), true).timeout
	return is_instance_valid(self) and is_inside_tree() and not _over


func _process(delta: float) -> void:
	_t += delta
	_flame(0.72 + 0.28 * (0.5 + 0.5 * sin(_t * 2.1) * sin(_t * 5.3 + 1.0)))
	_paper.set_shader_parameter("aspect", Vector2(size.x / maxf(size.y, 1.0), 1.0))


func _unhandled_input(e: InputEvent) -> void:
	if ending != "" and _t > 4.0 and e.is_action_pressed("ui_cancel"):
		get_viewport().set_input_as_handled()
		_end()


func _end() -> void:
	if _over:
		return
	_over = true
	if ending == "":
		finished.emit()
		return
	Game.score("", 0.0, 2.5)
	if _music:
		create_tween().tween_property(_music, "volume_db", -50.0, 2.5)
	await Game.fade_to(1.0, 2.5)
	finished.emit()
