class_name Discovery
extends Node3D
## Exploration on the frontier: names each site the first time Eli reaches it, and places the
## things worth finding (Mara's survey pages, grave markers, fragments of the San Bartolo bell,
## cinder-silver nuggets). Each one glints faintly, shows a prompt up close, and goes into the
## Journal when taken. Pages, graves and fragments open the note reader.

const NUGGETS := 30
const REACH := 2.3
const NOTE_READER := preload("res://scripts/ui/note_reader.gd")

var main: Node
var player: Node3D
var items: Array = []        # {id, kind, pos: Vector3, node, data}
var focus := -1
var _site_check := 0.0
var _glint_tex: Texture2D
var _t := 0.0


func setup(m: Node) -> void:
	main = m
	Journal.ensure()
	_glint_tex = _make_glint()
	var d := Journal.data()
	for p in d.get("pages", []):
		_spawn("page", p)
	for g in d.get("graves", []):
		_spawn("grave", g)
	for f in d.get("fragments", []):
		_spawn("fragment", f)
	for n in _nugget_spots():
		_spawn("silver", n)


func _site_pos(site: String, at: Array) -> Vector3:
	var c: Vector2 = Frontier.SITES[site].pos
	var x := c.x + float(at[0])
	var z := c.y + float(at[1])
	return Vector3(x, Frontier.height(x, z), z)


## Thirty nuggets: four near each wild site, the rest along the mesa foot and in the washes.
func _nugget_spots() -> Array:
	var out := []
	var rng := RandomNumberGenerator.new()
	rng.seed = 30
	var k := 0
	for id in Frontier.SITES:
		if id == "red_hollow":
			continue
		for j in 3:
			var a := rng.randf() * TAU
			var r := rng.randf_range(22.0, 48.0)
			out.append({"id": "nugget_%02d" % k, "site": id, "at": [cos(a) * r, sin(a) * r]})
			k += 1
	while k < NUGGETS:
		var a := rng.randf() * TAU
		var t := rng.randf_range(0.45, 0.82)
		var x := sin(a) * Frontier.RING.x * t
		var z := cos(a) * Frontier.RING.y * t
		if Frontier.road_distance(x, z) < 6.0 or Realism.town_distance(x, z) < 80.0:
			continue
		out.append({"id": "nugget_%02d" % k, "site": "red_hollow", "at": [x, z]})
		k += 1
	return out


func _spawn(kind: String, d: Dictionary) -> void:
	var id: String = d.id
	if Journal.has(id):
		return
	var pos := _site_pos(d.site, d.at)
	var n := Node3D.new()
	n.name = id
	n.position = pos
	n.rotation.y = float(hash(id) % 628) / 100.0
	add_child(n)
	match kind:
		"page":
			var pc_path := "res://assets/models/ph/postcard_set_01/postcard_set_01.gltf"
			if ResourceLoader.exists(pc_path):
				var pc := (load(pc_path) as PackedScene).instantiate() as Node3D
				pc.scale = Vector3.ONE * 1.15
				pc.position.y = 0.02
				n.add_child(pc)
			else:
				var paper := MeshInstance3D.new()
				var q := QuadMesh.new()
				q.size = Vector2(0.22, 0.3)
				paper.mesh = q
				var m := StandardMaterial3D.new()
				m.albedo_color = Color(0.78, 0.71, 0.56)
				m.roughness = 0.95
				m.cull_mode = BaseMaterial3D.CULL_DISABLED
				paper.material_override = m
				paper.rotation = Vector3(-PI * 0.5 + 0.08, 0, 0.1)
				paper.position.y = 0.03
				n.add_child(paper)
			var stone := SetDressing.place(n, "namaqualand_stones_01", Vector3(0.04, 0, 0.05), 0.0, 0.25, false, false)
			if stone:
				stone.position.y = 0.0
		"grave":
			var g := PropKit.make("grave_board", PropKit.BOOT_HILL)
			n.add_child(g)
			var mound := PropKit.make("grave_cairn_b", PropKit.BOOT_HILL)
			mound.position = Vector3(0, -0.05, 1.1)
			n.add_child(mound)
		"fragment":
			n.add_child(PropKit.make("bell_fragment", PropKit.SITES))
		"silver":
			var nug := PropKit.make("silver_nugget", PropKit.SITES)
			nug.scale = Vector3.ONE * 1.6
			n.add_child(nug)
	var glint := Sprite3D.new()
	glint.texture = _glint_tex
	glint.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	glint.pixel_size = 0.004
	glint.modulate = Color(1.0, 0.85, 0.6, 0.0)
	glint.alpha_cut = SpriteBase3D.ALPHA_CUT_DISABLED
	glint.no_depth_test = false
	glint.shaded = false
	glint.position.y = 0.35 if kind != "grave" else 1.1
	glint.name = "Glint"
	n.add_child(glint)
	items.append({"id": id, "kind": kind, "pos": pos, "node": n, "glint": glint, "data": d, "phase": randf() * TAU})


func _make_glint() -> Texture2D:
	var s := 64
	var img := Image.create(s, s, false, Image.FORMAT_RGBA8)
	for y in s:
		for x in s:
			var dx := (x - s * 0.5) / (s * 0.5)
			var dy := (y - s * 0.5) / (s * 0.5)
			var r := sqrt(dx * dx + dy * dy)
			var star := maxf(0.0, 1.0 - absf(dx) * 9.0) * maxf(0.0, 1.0 - absf(dy)) + maxf(0.0, 1.0 - absf(dy) * 9.0) * maxf(0.0, 1.0 - absf(dx))
			var a := clampf(maxf(0.0, 1.0 - r) ** 3 + star * 0.6, 0.0, 1.0)
			img.set_pixel(x, y, Color(1, 1, 1, a))
	return ImageTexture.create_from_image(img)


func _process(delta: float) -> void:
	if player == null or not is_instance_valid(player):
		player = main.get("player")
		if player == null:
			return
	_t += delta
	var pp := player.global_position
	# Glints: a slow twinkle that only shows within ~30 m, so the land doesn't sparkle.
	focus = -1
	var best := REACH
	for i in items.size():
		var it: Dictionary = items[i]
		var node: Node3D = it.node
		if node == null:
			continue
		var d2 := pp.distance_squared_to(it.pos)
		var g: Sprite3D = it.get("glint")
		if d2 > 34.0 * 34.0:
			if g and g.visible:
				g.visible = false
			continue
		var d := sqrt(d2)
		if g:
			var tw := pow(maxf(0.0, sin(_t * 1.7 + it.phase)), 6.0)
			g.modulate.a = tw * clampf(1.0 - (d - 6.0) / 26.0, 0.0, 1.0) * 0.9
			g.visible = true
		if d < best:
			best = d
			focus = i
	_site_check -= delta
	if _site_check <= 0.0:
		_site_check = 0.5
		_check_sites(pp)


var _in_town := true
var _coyote_t := 35.0
const SITE_LINES := {
	"san_bartolo": "Eli: San Bartolo. Older than the padres ever said... and the bell's still hanging up there.",
	"tolland_mine": "Eli: Tolland's mine. Mara went down this hole with the night shift.",
	"railroad_cut": "Eli: Railroad cut. Mara's stakes... she walked this whole line by herself.",
	"dry_creek_ranch": "Eli: Dry Creek. Windmill's still turning. Nobody left to drink.",
	"harlan_homestead": "Eli: The Harlan place. Two graves... and the door left open.",
	"way_station": "Eli: Way station. Stage went over, and nobody ever came to set it right.",
	"hanging_tree": "Eli: Rope's new. Somebody keeps tending it.",
}

func _check_sites(pp: Vector3) -> void:
	var town := Realism.town_distance(pp.x, pp.z) < 70.0
	if town and not _in_town:
		var info := Game.chapter_info(int(main.get("chapter")))
		main.get("hud").set_location("%s  ·  %s" % [info.name, info.place])
	_in_town = town
	# Now and then, far out on the flats, a coyote.
	_coyote_t -= 0.5
	if _coyote_t <= 0.0:
		_coyote_t = randf_range(45.0, 100.0)
		if not town:
			var a := randf() * TAU
			main.call("play_sfx_at", load("res://audio/sfx/coyote_howl.wav"), pp + Vector3(cos(a) * 160.0, 20.0, sin(a) * 160.0), 2.0, randf_range(0.92, 1.06), 90.0)
	for id in Frontier.SITES:
		if id == "red_hollow":
			continue
		var s: Dictionary = Frontier.SITES[id]
		var r: float = maxf(s.radius, 14.0) + 22.0
		if Vector2(pp.x, pp.z).distance_to(s.pos) < r and Journal.discover(id):
			var hud = main.get("hud")
			if hud:
				hud.show_title_card("Discovered", s.title)
				hud.set_location("%s  ·  Red Hollow basin" % s.title)
			main.call("play_sfx_at", load("res://audio/sfx/discovery_toll.wav"), pp + Vector3(0, 30, 0), -3.0, 1.0, 60.0)
			if SITE_LINES.has(id):
				var line: String = SITE_LINES[id]
				get_tree().create_timer(2.2, false).timeout.connect(func():
					main.call("eli_says", "eli_site_" + id, true)
					if hud:
						hud.show_line(line, 5.0))


## [key, text] for the HUD prompt, or ["", ""].
func prompt() -> Array:
	if focus < 0:
		return ["", ""]
	match items[focus].kind:
		"page":
			return ["E", "Read Mara's survey page"]
		"grave":
			return ["E", "Read the grave marker"]
		"fragment":
			return ["E", "Take the bell fragment"]
		"silver":
			return ["E", "Take the cinder-silver"]
	return ["", ""]


func interact() -> bool:
	if focus < 0:
		return false
	var it: Dictionary = items[focus]
	items.remove_at(focus)
	focus = -1
	Journal.collect(it.id)
	var node: Node3D = it.node
	var hud = main.get("hud")
	match it.kind:
		"silver":
			Journal.add_silver(1)
			main.call("play_sfx_at", load("res://audio/sfx/silver_pickup.wav"), it.pos, -6.0, randf_range(0.95, 1.05), 8.0)
			if hud:
				hud.show_message("Cinder-silver  ·  %d carried" % Journal.silver, 2.5)
			player.hero.take(node)
			node.queue_free()
		"page":
			_read(it.data.title, it.data.text, "Survey page  %d / 12" % Journal.tally("pages").x)
			player.hero.take(node)
			node.queue_free()
		"fragment":
			Journal.add_silver(2)
			_read(it.data.title, it.data.text, "Bell fragment  %d / 6" % Journal.tally("fragments").x)
			player.hero.take(node)
			node.queue_free()
		"grave":
			# Graves stay put; only the reading is collected.
			_read(it.data.name, it.data.text, "Grave marker  %d / 20" % Journal.tally("graves").x)
			var g := node.get_node_or_null("Glint")
			if g:
				g.queue_free()
	return true


func _read(title: String, body: String, kicker: String) -> void:
	main.call("play_sfx_at", load("res://audio/sfx/paper_pickup.wav"), player.global_position, -4.0, randf_range(0.95, 1.05), 6.0)
	var r = NOTE_READER.new()
	r.kicker = kicker
	r.heading = title
	r.body = body
	var layer := CanvasLayer.new()
	layer.layer = 40
	layer.process_mode = Node.PROCESS_MODE_ALWAYS
	layer.add_child(r)
	get_tree().root.add_child(layer)
	r.closed.connect(func(): layer.queue_free())
