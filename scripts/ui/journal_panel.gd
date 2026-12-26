extends Control
## Eli's journal, opened from the pause menu: a hand-shaded map of the Red Hollow basin with
## the places he has found, what he has collected, and Mara's survey pages to re-read.

signal closed

const MAP_SIZE := 192
static var _map_tex: Texture2D
static var waypoint_pos := Vector2.ZERO
static var side_marks: Array = []
static var waypoint_active := false
static var waypoint_label := ""

var player_pos := Vector3.ZERO
var _reader_col: VBoxContainer


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	UIKit.full_rect(self)
	theme = UIKit.theme()
	Journal.ensure()

	var root := HBoxContainer.new()
	UIKit.full_rect(root)
	root.offset_left = 110
	root.offset_right = -110
	root.offset_top = 110
	root.offset_bottom = -110
	root.add_theme_constant_override("separation", 60)
	add_child(root)

	# Left: the map.
	var left := VBoxContainer.new()
	left.add_theme_constant_override("separation", 10)
	root.add_child(left)
	left.add_child(UIKit.caps("Journal  ·  Red Hollow basin", 17, UIKit.BRASS, 6))
	var holder := Control.new()
	holder.custom_minimum_size = Vector2(760, 760)
	left.add_child(holder)
	var map := TextureRect.new()
	map.texture = map_texture()
	map.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	map.stretch_mode = TextureRect.STRETCH_SCALE
	UIKit.full_rect(map)
	map.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	holder.add_child(map)
	var marks := _Marks.new()
	UIKit.full_rect(marks)
	marks.player_pos = player_pos
	marks.wp_active = waypoint_active
	marks.sides = side_marks
	marks.wp_pos = waypoint_pos
	marks.wp_label = waypoint_label
	holder.add_child(marks)

	# Right: tallies and pages.
	var right := VBoxContainer.new()
	right.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	right.add_theme_constant_override("separation", 8)
	root.add_child(right)
	right.add_child(UIKit.title("Field notes", 52, UIKit.BONE, 6))
	right.add_child(UIKit.rule(260, Color(UIKit.BRASS, 0.6), 1))
	var g := Control.new()
	g.custom_minimum_size.y = 10
	right.add_child(g)
	var places := 0
	for id in Frontier.SITES:
		if id != "red_hollow" and Journal.discovered.has(id):
			places += 1
	for row in [
		["Places found", "%d / %d" % [places, Frontier.SITES.size() - 1]],
		["Mara's survey pages", "%d / %d" % [Journal.tally("pages").x, 12]],
		["Grave markers read", "%d / %d" % [Journal.tally("graves").x, 20]],
		["Bell fragments", "%d / %d" % [Journal.tally("fragments").x, 6]],
		["Desert spirits heard", "%d / %d" % [Spirits.journal_count().x, Spirits.journal_count().y]],
		["Cinder-silver carried", str(Journal.silver)],
	]:
		var h := HBoxContainer.new()
		var a := UIKit.label(row[0], 22, UIKit.PARCHMENT, UIKit.BODY_MEDIUM)
		a.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		h.add_child(a)
		h.add_child(UIKit.label(row[1], 22, UIKit.BONE, UIKit.CONDENSED_BOLD))
		right.add_child(h)
	var g2 := Control.new()
	g2.custom_minimum_size.y = 18
	right.add_child(g2)
	var scroll := ScrollContainer.new()
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	right.add_child(scroll)
	_reader_col = VBoxContainer.new()
	_reader_col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_reader_col.add_theme_constant_override("separation", 14)
	scroll.add_child(_reader_col)
	var jl := SideJobs.journal_lines()
	_reader_col.add_child(UIKit.caps("Side jobs", 15, UIKit.BRASS, 5))
	if jl.is_empty():
		var nj := UIKit.label("Nothing taken on yet. People out on the basin need things done: try the ranch, the way station and the railroad camp.", 19, UIKit.MUTED, UIKit.SERIF_ITALIC)
		nj.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		_reader_col.add_child(nj)
	for line in jl:
		var h := HBoxContainer.new()
		var a := UIKit.label(line[0], 20, UIKit.MUTED if line[2] else UIKit.BRASS, UIKit.BODY_SEMIBOLD)
		a.custom_minimum_size.x = 210
		h.add_child(a)
		var b := UIKit.label(line[1], 19, UIKit.MUTED if line[2] else UIKit.PARCHMENT, UIKit.BODY_MEDIUM)
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		b.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		h.add_child(b)
		_reader_col.add_child(h)
	var g3 := Control.new()
	g3.custom_minimum_size.y = 14
	_reader_col.add_child(g3)
	_reader_col.add_child(UIKit.caps("Survey pages", 15, UIKit.BRASS, 5))
	var any := false
	for p in Journal.data().get("pages", []):
		if not Journal.has(p.id):
			continue
		any = true
		_reader_col.add_child(UIKit.label(p.title, 20, UIKit.BRASS, UIKit.BODY_SEMIBOLD))
		var t := UIKit.label(p.text, 19, UIKit.PARCHMENT, UIKit.SERIF_ITALIC)
		t.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		_reader_col.add_child(t)
	if not any:
		var none := UIKit.label("Mara left pages along her survey route. None found yet: look for paper weighted down with a stone near the places she worked.", 19, UIKit.MUTED, UIKit.SERIF_ITALIC)
		none.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		_reader_col.add_child(none)

	var foot := UIKit.hint_bar([["Esc", "Back"]])
	foot.anchor_top = 1.0
	foot.anchor_bottom = 1.0
	foot.offset_left = 110
	foot.offset_top = -70
	foot.offset_bottom = -40
	add_child(foot)


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("ui_cancel") or (event is InputEventKey and event.pressed and not event.echo and event.keycode == KEY_J):
		get_viewport().set_input_as_handled()
		UISound.play("back")
		closed.emit()


## A parchment relief map of the basin built from the baked heightmap (cached).
static func map_texture() -> Texture2D:
	if _map_tex:
		return _map_tex
	Frontier.setup()
	var img := Image.create(MAP_SIZE, MAP_SIZE, false, Image.FORMAT_RGB8)
	var paper := Color(0.80, 0.72, 0.56)
	var ink := Color(0.30, 0.20, 0.12)
	var step := Frontier.HALF * 2.0 / MAP_SIZE
	for py in MAP_SIZE:
		for px in MAP_SIZE:
			var x := -Frontier.HALF + (px + 0.5) * step
			var z := -Frontier.HALF + (py + 0.5) * step
			var h := Frontier.height(x, z)
			var hx := Frontier.height(x + step, z) - h
			var hz := Frontier.height(x, z + step) - h
			var shade := clampf(0.5 - (hx * 0.7 + hz * 0.5) / step * 0.9, 0.0, 1.0)
			var c := paper.lerp(ink, (1.0 - shade) * 0.55)
			if fmod(h + 400.0, 12.0) < 0.9 and absf(hx) + absf(hz) > 0.08:
				c = c.lerp(ink, 0.35)   # contour lines
			if Frontier.road_distance(x, z) < 3.2:
				c = c.lerp(Color(0.45, 0.22, 0.12), 0.7)
			var hash_v := sin(px * 12.9898 + py * 78.233) * 43758.5453
			c = c.darkened((hash_v - floorf(hash_v)) * 0.05)
			var e := minf(minf(px, py), minf(MAP_SIZE - 1 - px, MAP_SIZE - 1 - py)) / 18.0
			c = c.lerp(Color(0.25, 0.16, 0.09), clampf(1.0 - e, 0.0, 1.0) * 0.6)
			img.set_pixel(px, py, c)
	_map_tex = ImageTexture.create_from_image(img)
	return _map_tex


class _Marks extends Control:
	var player_pos := Vector3.ZERO
	var wp_active := false
	var sides: Array = []
	var wp_pos := Vector2.ZERO
	var wp_label := ""

	func _to_map(x: float, z: float) -> Vector2:
		return Vector2((x + Frontier.HALF) / (Frontier.HALF * 2.0), (z + Frontier.HALF) / (Frontier.HALF * 2.0)) * size

	func _draw() -> void:
		var font := UIKit.CONDENSED_BOLD
		var ink := Color(0.22, 0.12, 0.07)
		var town := _to_map(0, 0)
		draw_rect(Rect2(town - Vector2(7, 7), Vector2(14, 14)), ink)
		draw_string(font, town + Vector2(12, 6), "RED HOLLOW", HORIZONTAL_ALIGNMENT_LEFT, -1, 17, ink)
		for id in Frontier.SITES:
			if id == "red_hollow":
				continue
			var s: Dictionary = Frontier.SITES[id]
			var p := _to_map(s.pos.x, s.pos.y)
			if Journal.discovered.has(id):
				draw_circle(p, 7.0, Color(0.55, 0.12, 0.06))
				draw_arc(p, 11.0, 0, TAU, 24, ink, 1.5)
				var title_txt := String(s.title).to_upper()
				if p.x > size.x - 165.0:
					draw_string(font, p + Vector2(-180, 6), title_txt, HORIZONTAL_ALIGNMENT_RIGHT, 166, 16, ink)
				else:
					draw_string(font, p + Vector2(14, 6), title_txt, HORIZONTAL_ALIGNMENT_LEFT, -1, 16, ink)
			else:
				draw_string(font, p - Vector2(5, -6), "?", HORIZONTAL_ALIGNMENT_LEFT, -1, 20, Color(ink, 0.6))
		# Wren's gunsmith bench mark inside Red Hollow.
		var bench := _to_map(14.7, 11.6)
		draw_circle(bench, 3.5, Color(0.80, 0.64, 0.38))
		# Active story waypoint pin.
		if wp_active:
			var wp := _to_map(wp_pos.x, wp_pos.y)
			var pts := PackedVector2Array([wp + Vector2(0, -11), wp + Vector2(9, 0), wp + Vector2(0, 11), wp + Vector2(-9, 0)])
			draw_colored_polygon(pts, Color(0.95, 0.72, 0.25))
			draw_arc(wp, 14.0, 0, TAU, 24, Color(0.95, 0.72, 0.25, 0.85), 2.0)
			if wp_label != "":
				var lx := wp.x - 180.0 if wp.x > size.x - 180.0 else wp.x + 16.0
				var al := HORIZONTAL_ALIGNMENT_RIGHT if wp.x > size.x - 180.0 else HORIZONTAL_ALIGNMENT_LEFT
				draw_string(font, Vector2(lx, wp.y - 12), wp_label.to_upper(), al, 164, 14, Color(0.95, 0.72, 0.25))
		for mk in sides:
			var sp := _to_map(mk[0].x, mk[0].z)
			draw_polyline(PackedVector2Array([sp + Vector2(0, -9), sp + Vector2(8, 0), sp + Vector2(0, 9), sp + Vector2(-8, 0), sp + Vector2(0, -9)]), Color(0.42, 0.10, 0.05), 2.5, true)
			var left := sp.x > size.x - 180.0
			draw_string(font, Vector2(sp.x - 194.0 if left else sp.x + 13.0, sp.y + 20), String(mk[1]).to_upper(), HORIZONTAL_ALIGNMENT_RIGHT if left else HORIZONTAL_ALIGNMENT_LEFT, 180, 14, Color(0.42, 0.10, 0.05))
		var pp := _to_map(player_pos.x, player_pos.z)
		draw_circle(pp, 6.0, Color(0.95, 0.85, 0.55))
		draw_arc(pp, 6.0, 0, TAU, 20, ink, 2.0)
