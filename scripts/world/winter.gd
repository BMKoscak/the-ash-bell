class_name Winter
extends Node3D
## The Long Night: Red Hollow at Christmas, from 15 December to 6 January by the player's own calendar
## (or whenever they choose, in Settings). A rare snow falls on the desert. The town put up a tree
## before the bell rang and never lit it: Eli finds the six keepsakes the families meant to hang,
## lights the candles, and for the length of one carol the living and the dead stand still together.
## A parcel comes down out of the sky, and there are rockets for the New Year.

const KIT := "res://assets/models/town/winter.glb"
const NOTE_READER := preload("res://scripts/ui/note_reader.gd")
const TREE := Vector3(10.1, 0.0, -8.0)
const RACK := Vector3(-9.3, 0.0, -10.4)
const SNOWMAN := Vector3(-8.0, 0.0, -13.2)
const SLEIGH := Vector3(6.6, 0.0, 22.5)
const GIFT := Vector3(4.4, 0.0, -9.4)
const CAROL := "res://audio/silent_night.ogg"
const AULD := "res://audio/auld_lang_syne.ogg"
const KEEP_REACH := 2.4

## id: [what it is, where the note says it is, the line it carries]
const KEEPSAKES := {
	"wren": ["Wren's gun-steel star", "the workbench in Wren's shop", "Wren: This one's mine. Cut it from the first barrel I ever ruined. Pa hung it anyway. Said crooked things shine too."],
	"sheriff": ["the Sheriff's cell key", "the desk in the jail", "The Sheriff: Christmas Eve, I open the cells. Every year. Man ought to walk home one night a year. If I ain't here to do it... somebody turn the key."],
	"piano": ["the piano man's ivory key", "the saloon, on the piano", "The piano man: I only ever knew the one carol. Played it bad, thirty-one winters. They sang so loud you never could tell."],
	"child": ["a slice of dried orange", "the gate of Boot Hill", "A child: Dear Papa. Mama says the mine is keeping you late. I saved you half my orange. It's getting old now. Come home soon."],
	"sandoval": ["Father Sandoval's candle", "the foot of the Ash Bell", "Father Sandoval: Forty men. Forty candles. I light one more than I should... and I never tell them who it is for."],
	"mara": ["Mara's wooden bell", "the porch of the Grand Hotel", "Mara: For Eli. If you're reading this, you came home for Christmas. You're late. You're always late. Come in out of the cold."],
}
const ORDER := ["piano", "sheriff", "mara", "wren", "sandoval", "child"]

var main: Node
var player: Node3D
var hud
var focus := ""
var tree: Node3D
var singing := false
var wants_waypoint := false
var _keeps := {}          # id -> {node, pos}
var _spots := {}          # candles, keepsakes, star (tree space)
var _flames: ShaderMaterial
var _tree_lights: Array = []
var _star: Node3D
var _note: Node3D
var _gift: Node3D
var _snow: GPUParticles3D
var _voice: AudioStreamPlayer
var _choir: AudioStreamPlayer
var _fire: Fireworks
var _stilled: Array = []
var _show_until := 0.0
var _hello := 9.0
var _night := -1.0        # how far the sky has gone from dusk to midnight
var _dusk := {}
var _stars: ShaderMaterial
var _sleigh_t := -1.0
var _team: Node3D
var _snowman: StaticBody3D
var _kit := {}


# ---------------------------------------------------------------- when

static func on() -> bool:
	match int(Settings.data.get("winter", 0)):
		1: return true
		2: return false
	if OS.has_environment("ASHBELL_WINTER"):
		return OS.get_environment("ASHBELL_WINTER") == "1"
	var d := Time.get_date_dict_from_system()
	return (int(d.month) == 12 and int(d.day) >= 15) or (int(d.month) == 1 and int(d.day) <= 6)


## Ground and roofs share one material each, so they are told every time a level is built.
static func settle(amount: float) -> void:
	Realism.terrain_material().set_shader_parameter("snow", amount)
	Realism.grime_overlay().set_shader_parameter("snow", amount)
	FrontierTerrain.material().set_shader_parameter("snow", amount)


## Flakes around a moving point. Lamps light them; roofs stop them.
static func snowfall(count: int, extent := Vector3(16, 0.5, 16), high := 9.0) -> GPUParticles3D:
	var p := GPUParticles3D.new()
	p.name = "Snowfall"
	p.amount = count
	p.lifetime = 8.5
	p.preprocess = 8.5
	p.local_coords = false
	p.fixed_fps = 60
	p.visibility_aabb = AABB(Vector3(-extent.x - 6, -high - 6, -extent.z - 6), Vector3(extent.x * 2 + 12, high + 16, extent.z * 2 + 12))
	var pm := ParticleProcessMaterial.new()
	pm.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_BOX
	pm.emission_box_extents = extent
	pm.direction = Vector3(0.25, -1, 0.1)
	pm.spread = 12.0
	pm.initial_velocity_min = 0.9
	pm.initial_velocity_max = 1.7
	pm.gravity = Vector3(0.05, -0.05, 0.02)
	pm.turbulence_enabled = true
	pm.turbulence_noise_strength = 0.55
	pm.turbulence_noise_scale = 4.0
	pm.turbulence_influence_min = 0.02
	pm.turbulence_influence_max = 0.07
	pm.scale_min = 0.45
	pm.scale_max = 1.35
	pm.collision_mode = ParticleProcessMaterial.COLLISION_HIDE_ON_CONTACT
	pm.color_ramp = Vfx._ramp([[0.0, Color(1, 1, 1, 0)], [0.08, Color(1, 1, 1, 1)], [0.9, Color(1, 1, 1, 1)], [1.0, Color(1, 1, 1, 0)]])
	p.process_material = pm
	var q := QuadMesh.new()
	q.size = Vector2(0.042, 0.042)
	var m := StandardMaterial3D.new()
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.shading_mode = BaseMaterial3D.SHADING_MODE_PER_VERTEX
	m.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
	m.vertex_color_use_as_albedo = true
	m.albedo_color = Color(0.95, 0.97, 1.0, 0.9)
	m.albedo_texture = Vfx.soft_tex()
	m.emission_enabled = true
	m.emission = Color(0.20, 0.24, 0.32)
	m.emission_energy_multiplier = 0.9
	m.disable_receive_shadows = true
	q.material = m
	p.draw_pass_1 = q
	p.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return p


# ---------------------------------------------------------------- building

func setup(m: Node, glint: Texture2D) -> void:
	main = m
	player = m.get("player")
	hud = m.get("hud")
	name = "The Long Night"
	set_meta("no_auto_collide", true)
	_voice = _player("Voice", 0.0)
	_choir = _player("Music", -2.0)
	_fire = Fireworks.new()
	add_child(_fire)
	_spots = JSON.parse_string(FileAccess.get_file_as_string("res://data/winter_tree.json"))
	_snow = snowfall([1100, 2200, 4200, 6500][clampi(int(Settings.data.get("quality", 2)), 0, 3)])
	add_child(_snow)
	_roof_stops()
	_build_tree()
	_dress_porches()
	_build_yard()
	_place_keepsakes(glint)
	if Journal.has("winter_lit") and not Journal.has("winter_gift"):
		_drop_gift(true)
	for r in m.get("rooms"):
		if r.id == "saloon" and r._piano:
			r._piano.stream = load("res://audio/sfx/saloon_piano_winter.ogg")


func _player(bus: String, db: float) -> AudioStreamPlayer:
	var a := AudioStreamPlayer.new()
	a.bus = bus
	a.volume_db = db
	add_child(a)
	return a


func _prop(id: String, at: Vector3, yaw := 0.0, s := Vector3.ONE, parent: Node3D = null) -> Node3D:
	var n := PropKit.place(parent if parent else self, id, at, yaw, KIT)
	n.remove_meta("kit")
	n.scale = s
	return n


func _solid(size: Vector3, at: Vector3, yaw := 0.0) -> StaticBody3D:
	var b := StaticBody3D.new()
	var cs := CollisionShape3D.new()
	var sh := BoxShape3D.new()
	sh.size = size
	cs.shape = sh
	cs.position.y = size.y * 0.5
	b.add_child(cs)
	b.position = at
	b.rotation.y = yaw
	add_child(b)
	return b


## No snow falls indoors or under the awnings: one box a building, porch included.
func _roof_stops() -> void:
	for b in [[Vector3(-14.25, 2.0, 0), Vector3(12.3, 3.2, 14.3)], [Vector3(-14.25, 2.0, -18.5), Vector3(12.3, 3.2, 11.3)],
			[Vector3(13.55, 2.0, 11.6), Vector3(10.9, 3.2, 8.7)], [Vector3(-27.9, 2.0, 13.5), Vector3(12.0, 3.4, 17.0)], [Vector3(13.75, 2.0, 0), Vector3(11.3, 3.2, 9.3)], [Vector3(14.75, 2.0, -18.5), Vector3(13.3, 3.2, 14.3)],
			[Vector3(0, 2.4, -38.0), Vector3(7.6, 4.8, 12.0)]]:
		var c := GPUParticlesCollisionBox3D.new()
		c.position = b[0]
		c.size = b[1]
		add_child(c)


## Every candle flame on the tree in one draw call; `lit` climbs it from 0 to 1.
static func flames(spots: Dictionary, lit: float) -> MultiMeshInstance3D:
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_custom_data = true
	var q := QuadMesh.new()
	q.size = Vector2(0.20, 0.30)
	var mat := ShaderMaterial.new()
	mat.shader = load("res://shaders/tree_flames.gdshader")
	mat.set_shader_parameter("lit", lit)
	q.material = mat
	mm.mesh = q
	mm.instance_count = spots.candles.size()
	for i in mm.instance_count:
		var c: Array = spots.candles[i]
		mm.set_instance_transform(i, Transform3D(Basis.IDENTITY, Vector3(c[0], c[1] + 0.10, c[2])))
		mm.set_instance_custom_data(i, Color(randf(), (c[1] - 1.0) / 6.4, 0, 0))
	var mi := MultiMeshInstance3D.new()
	mi.multimesh = mm
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return mi


func _build_tree() -> void:
	tree = _prop("pine_tree", TREE, -PI * 0.5)
	_solid(Vector3(2.0, 5.0, 2.0), TREE)
	_star = _prop("tree_star", Vector3(_spots.star[0], _spots.star[1], _spots.star[2]), 0.0, Vector3.ONE, tree)
	var f := flames(_spots, 0.0)
	_flames = ((f.multimesh.mesh as QuadMesh).material) as ShaderMaterial
	tree.add_child(f)
	for spec in [[Vector3(0, 2.2, 2.9), Color(1.0, 0.62, 0.28), 4.2, 9.0], [Vector3(2.5, 3.6, 0.6), Color(1.0, 0.60, 0.26), 2.6, 7.0],
			[Vector3(-2.5, 3.6, 0.6), Color(1.0, 0.60, 0.26), 2.6, 7.0], [Vector3(0, 8.0, 0.7), Color(1.0, 0.80, 0.46), 4.0, 12.0]]:
		var l := OmniLight3D.new()
		l.position = spec[0]
		l.light_color = spec[1]
		l.omni_range = spec[3]
		l.light_energy = 0.0
		l.light_volumetric_fog_energy = 1.6
		l.visible = false
		l.set_meta("full", spec[2])
		tree.add_child(l)
		_tree_lights.append(l)
	_set_lit(1.0 if Journal.has("winter_lit") else 0.0)
	for k in ORDER.size():
		if Journal.has("winter_hung_" + ORDER[k]):
			_hang(k)
	# Wren's note, nailed to a post at the kerb where nobody can miss it.
	_note = Node3D.new()
	_note.position = TREE + Vector3(-3.0, 0, -1.9)
	add_child(_note)
	PropKit.place(_note, "lamp_post", Vector3.ZERO, PI).scale = Vector3(0.7, 0.48, 0.7)
	var paper := Label3D.new()
	paper.text = "THE TREE\n\nTAKE A LOOK\nBEFORE YOU GO"
	paper.font = main.SIGN_FONT
	paper.font_size = 40
	paper.pixel_size = 0.00072
	paper.modulate = Color(0.12, 0.06, 0.04)
	paper.outline_size = 0
	paper.shaded = true
	paper.position = Vector3(-0.137, 1.22, 0)
	paper.rotation.y = -PI * 0.5
	_note.add_child(paper)
	var sheet := MeshInstance3D.new()
	var sm := BoxMesh.new()
	sm.size = Vector3(0.012, 0.40, 0.30)
	sheet.mesh = sm
	var pm := StandardMaterial3D.new()
	pm.albedo_texture = load("res://assets/textures/pbr/rough_linen/diff.jpg")
	pm.albedo_color = Color(0.98, 0.90, 0.72)
	pm.roughness = 0.95
	sheet.material_override = pm
	sheet.position = Vector3(-0.129, 1.22, 0)
	_note.add_child(sheet)
	_solid(Vector3(0.2, 1.6, 0.2), _note.position)
	# Parcels under the lowest branches.
	_prop("presents", TREE + Vector3(-1.9, 0, -1.7), 0.7)
	_prop("presents", TREE + Vector3(-1.6, 0, 1.9), 2.6, Vector3.ONE * 0.85)


## Fir rope between the posts, wreaths by the doors, ice on the eaves, drifts at the walls.
func _dress_porches() -> void:
	for b in [["saloon", -1, 0.0, 14.0, true], ["general_store", -1, -18.5, 11.0, false], ["sheriff", 1, 0.0, 9.0, false], ["hotel", 1, -18.5, 14.0, true], ["gunsmith", 1, 11.6, 8.4, false]]:
		var side: float = b[1]
		var w: float = b[3]
		var yaw := PI * 0.5 if side < 0.0 else -PI * 0.5
		var n := roundi(w / 3.2) | 1
		var step := (w - 0.2) / n
		var x := side * (8.1 + 0.10)
		for k in n:
			var z: float = b[2] - w * 0.5 + 0.1 + step * (k + 0.5)
			_prop("garland", Vector3(x, 3.46, z), yaw, Vector3(step * 0.5, 1.0, 1.0))
		var m := int(w / 2.0)
		for k in m:
			var z: float = b[2] - w * 0.5 + (k + 0.5) * w / m
			# Hung from the lip itself: the awning's falling edge, or the balcony deck's.
			_prop("icicles", Vector3(side * (8.09 if b[4] else 7.88), 3.74 if b[4] else 3.60, z), yaw + (PI if k % 2 else 0.0), Vector3(w / m * 0.5, randf_range(0.7, 1.1), 1.0))
		# Wreath on the wall beside the way in.
		var wall_x := side * (8.1 + 2.3 - 0.05)
		for dz in ([-3.35, -1.0] if b[0] == "gunsmith" else [-1.75, 1.75]):
			_prop("wreath", Vector3(wall_x, 2.15, b[2] + dz + (-0.72 if b[0] == "sheriff" else 0.0)), yaw, Vector3.ONE * 0.9)
	for x in [-1.36, 1.36]:
		_prop("wreath", Vector3(x, 2.3, -32.3), 0.0, Vector3.ONE)
	for d in [["drift_a", Vector3(-19.0, 0, 7.15), 0.0], ["drift_a", Vector3(-13.6, 0, -7.1), 0.0], ["drift_b", Vector3(-17.2, 0, -7.1), 0.0],
			["drift_a", Vector3(-13.0, 0, -24.1), 0.0], ["drift_a", Vector3(14.4, 0, -11.4), PI], ["drift_b", Vector3(13.6, 0, 4.6), PI],
			["drift_a", Vector3(4.6, 0, -37.0), PI * 0.5], ["drift_b", Vector3(-4.6, 0, -38.2), -PI * 0.5], ["drift_b", Vector3(4.6, 0, -44.4), PI * 0.5]]:
		_prop(d[0], d[1], d[2] + PI, Vector3(1, randf_range(0.8, 1.15), 1))


func _build_yard() -> void:
	_prop("rocket_rack", RACK, PI * 0.5)
	_solid(Vector3(0.5, 0.9, 1.9), RACK)
	_snowman = _solid(Vector3(0.9, 1.9, 0.9), SNOWMAN, 0.0)
	_snowman.name = "Snowman"
	_prop("snowman", Vector3.ZERO, PI * 0.42, Vector3.ONE, _snowman)
	_snowman.set_meta("on_shot", _shoot_snowman)
	_prop("sleigh", SLEIGH, 2.7)
	_solid(Vector3(1.1, 1.3, 2.3), SLEIGH, 2.7)
	_prop("drift_b", SLEIGH + Vector3(0.9, 0, -0.6), 1.2, Vector3(0.8, 0.5, 0.9))


func _place_keepsakes(glint: Texture2D) -> void:
	var at := {
		"wren": main.GUNSMITH_BENCH + Vector3(-0.12, 0.93, -0.62),
		"child": Vector3(-12.1, 0.02, -30.3),
		"sandoval": Vector3(-2.3, 0.02, -28.6),
		"mara": Vector3(9.75, 0.24, -21.2),
	}
	for r in main.get("rooms"):
		if r.id == "saloon":
			at["piano"] = r.to_global(Vector3(6.2, 1.62, 0.75))
		elif r.id == "sheriff":
			at["sheriff"] = r.to_global(Vector3(-2.05, 1.16, -2.45))
	for id in ORDER:
		if Journal.has("winter_hung_" + id) or Journal.has("winter_keep_" + id) or not at.has(id):
			continue
		var pos: Vector3 = at[id]
		var n := Node3D.new()
		n.position = pos
		add_child(n)
		var on_floor := pos.y < 0.5
		var base := 0.0
		if on_floor:
			# A crate to stand on, so it sits at eye level for a man looking down a street.
			PropKit.scan(n, "wooden_crate_02", Vector3.ZERO, 0.3, 0.55)
			base = _top(n)
		var k := _prop("keep_" + id, Vector3(0, base + (0.17 if id != "sandoval" else 0.09), 0), 0.4, Vector3.ONE * 1.7, n)
		k.name = "Keepsake"
		_prop("window_candle", Vector3(0.16, base, 0.10), 0.0, Vector3.ONE * 0.9, n)
		var f := CandleFlame.make(0.09, false)
		f.position = Vector3(0.16, base + 0.175, 0.10)
		n.add_child(f)
		var l := OmniLight3D.new()
		l.light_color = Color(1.0, 0.72, 0.40)
		l.light_energy = 1.1
		l.omni_range = 3.0
		l.position = Vector3(0.1, base + 0.45, 0.3)
		l.distance_fade_enabled = true
		l.distance_fade_begin = 30.0
		n.add_child(l)
		if glint:
			var g := Sprite3D.new()
			g.name = "Glint"
			g.texture = glint
			g.billboard = BaseMaterial3D.BILLBOARD_ENABLED
			g.pixel_size = 0.0045
			g.modulate = Color(1.0, 0.86, 0.55, 0.9)
			g.shaded = false
			g.position.y = base + 0.45
			n.add_child(g)
		_keeps[id] = {"node": n, "pos": pos, "keep": k, "y": k.position.y}


func _top(n: Node3D) -> float:
	return PropKit.top_of(n) if n.is_inside_tree() else 0.5


func _hang(k: int) -> void:
	var s: Array = _spots.keepsakes[k]
	_prop("keep_" + ORDER[k], Vector3(s[0], s[1] - 0.09, s[2]), atan2(s[0], s[2]), Vector3.ONE * 1.7, tree)


func _set_lit(t: float) -> void:
	_flames.set_shader_parameter("lit", t)
	for i in _tree_lights.size():
		var l: OmniLight3D = _tree_lights[i]
		var e := clampf(t * 1.6 - (0.6 if i == 3 else 0.12 * i), 0.0, 1.0)
		l.visible = e > 0.0
		l.light_energy = float(l.get_meta("full")) * e
	var glow := clampf((t - 0.86) / 0.14, 0.0, 1.0)
	for mi in _star.find_children("*", "MeshInstance3D", true, false):
		var m := StandardMaterial3D.new()
		m.albedo_color = Color(0.86, 0.78, 0.58)
		m.metallic = 0.9
		m.roughness = 0.28
		m.emission_enabled = glow > 0.0
		m.emission = Color(1.0, 0.72, 0.32)
		m.emission_energy_multiplier = 2.6 * glow
		mi.material_override = m


# ---------------------------------------------------------------- what the player can do

func held() -> int:
	return ORDER.filter(func(id): return Journal.has("winter_keep_" + id) and not Journal.has("winter_hung_" + id)).size()


func found() -> int:
	return ORDER.filter(func(id): return Journal.has("winter_keep_" + id)).size()


func hung() -> int:
	return ORDER.filter(func(id): return Journal.has("winter_hung_" + id)).size()


## Quiet enough to light a tree: no boss walking, no siege.
func _peace() -> bool:
	var boss = main.get("marshal")
	if is_instance_valid(boss) and boss.get("active") and not boss.get("dead"):
		return false
	var s: int = main.siege_state
	return not (s >= 1 and s < main.SIEGE_DONE)


func prompt() -> Array:
	match focus:
		"": return ["", ""]
		"note": return ["E", "Read the note"]
		"hang": return ["E", "Hang the keepsake" if held() == 1 else "Hang %d keepsakes" % held()]
		"light": return ["E", "Light the tree"]
		"gift": return ["E", "Open the parcel"]
		"rockets": return ["E", "Light the New Year rockets"]
	return ["E", "Take " + String(KEEPSAKES[focus][0])]


func interact() -> bool:
	match focus:
		"": return false
		"note": _read_note()
		"hang": _hang_all()
		"light":
			if _peace():
				_light_tree()
			else:
				hud.show_message("Not yet. Put the dead down first.", 3.0)
		"gift": _open_gift()
		"rockets":
			if _peace():
				new_year()
			else:
				hud.show_message("Not yet. Put the dead down first.", 3.0)
		_: _take(focus)
	focus = ""
	return true


## Where the compass should point once the note has been read.
func waypoint() -> Dictionary:
	if not wants_waypoint or singing:
		return {}
	if held() > 0 and found() == ORDER.size() or hung() == ORDER.size() and not Journal.has("winter_lit"):
		return {"active": true, "pos": Vector2(TREE.x, TREE.z), "label": "The Christmas tree"}
	if Journal.has("winter_lit") and not Journal.has("winter_gift") and _gift:
		return {"active": true, "pos": Vector2(GIFT.x, GIFT.z), "label": "A parcel"}
	if Journal.has("winter_gift") and not Journal.has("winter_rockets"):
		return {"active": true, "pos": Vector2(RACK.x, RACK.z), "label": "New Year rockets"}
	var best := {}
	var near := INF
	for id in _keeps:
		var p: Vector3 = _keeps[id].pos
		var d := Vector2(p.x - player.global_position.x, p.z - player.global_position.z).length()
		if d < near:
			near = d
			best = {"active": true, "pos": Vector2(p.x, p.z), "label": String(KEEPSAKES[id][0]).capitalize()}
	return best


func _read_note() -> void:
	var r = NOTE_READER.new()
	r.kicker = "Nailed up by the tree"
	r.heading = "Christmas Eve, 1891"
	var left := ""
	for id in ORDER:
		left += "\n%s  %s: %s" % ["✓" if Journal.has("winter_keep_" + id) else "·", String(KEEPSAKES[id][0]).left(1).to_upper() + String(KEEPSAKES[id][0]).substr(1), KEEPSAKES[id][1]]
	r.body = "Every house hangs one thing. That's the custom. Then we light it and sing till the lamps go out.\n\nThe bell rang before we got to it. If you're still walking, hang them for us:\n%s\n\nWren" % left
	main.hud.get_parent().add_child(r)
	wants_waypoint = true
	Journal.collect("winter_note")


func _take(id: String) -> void:
	var k: Dictionary = _keeps[id]
	Journal.collect("winter_keep_" + id)
	wants_waypoint = true
	player.hero.take(k.node)
	(k.node as Node3D).queue_free()
	_keeps.erase(id)
	main.play_sfx_at(load("res://audio/sfx/ornament_%d.ogg" % (found() % 2)), k.pos, 0.0, 1.0, 8.0)
	_say("winter_" + id, KEEPSAKES[id][2])
	var n := found()
	get_tree().create_timer(_voice.stream.get_length() + 0.8).timeout.connect(func() -> void:
		if n == ORDER.size():
			hud.show_message("All six keepsakes. Take them to the tree.", 4.5)
		else:
			hud.show_message("%d of %d keepsakes for the tree." % [n, ORDER.size()], 3.5))


func _say(file: String, text: String) -> void:
	_voice.stream = load("res://audio/vo/%s.ogg" % file)
	_voice.play()
	if text != "":
		hud.show_line(text, _voice.stream.get_length() + 0.5)


func _hang_all() -> void:
	for k in ORDER.size():
		var id: String = ORDER[k]
		if Journal.has("winter_keep_" + id) and not Journal.has("winter_hung_" + id):
			Journal.collect("winter_hung_" + id)
			_hang(k)
			get_tree().create_timer(0.16 * k).timeout.connect(func() -> void:
				main.play_sfx_at(load("res://audio/sfx/ornament_%d.ogg" % (k % 2)), TREE + Vector3(-2, 1.6, 0), 0.0, 0.9 + 0.05 * k, 8.0))
	wants_waypoint = true
	if hung() < ORDER.size():
		hud.show_message("%d of %d hung. The tree is waiting on the rest." % [hung(), ORDER.size()], 3.5)


## The last of the sunset goes and the stars come out; everything is measured from the chapter's own light.
func _nightfall(t: float) -> void:
	var env: Environment = main.world_environment.environment
	var sun: DirectionalLight3D = main.sun_light
	if _dusk.is_empty():
		_dusk = {"bg": env.background_energy_multiplier, "amb": env.ambient_light_energy, "fog": env.fog_light_color, "sun": sun.light_energy, "vol": sun.light_volumetric_fog_energy, "inj": env.volumetric_fog_ambient_inject}
		var dome := MeshInstance3D.new()
		var s := SphereMesh.new()
		s.radius = 900.0
		s.height = 1800.0
		s.radial_segments = 48
		s.rings = 24
		_stars = ShaderMaterial.new()
		_stars.shader = load("res://shaders/night_stars.gdshader")
		_stars.render_priority = -100
		s.material = _stars
		dome.mesh = s
		dome.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		dome.gi_mode = GeometryInstance3D.GI_MODE_DISABLED
		add_child(dome)
	_night = t
	env.background_energy_multiplier = lerpf(_dusk.bg, _dusk.bg * 0.035, t)
	env.ambient_light_energy = lerpf(_dusk.amb, _dusk.amb * 9.0, t)
	env.fog_light_color = (_dusk.fog as Color).lerp(Color(0.035, 0.05, 0.10), t)
	env.volumetric_fog_ambient_inject = lerpf(_dusk.inj, 0.05, t)
	sun.light_energy = lerpf(_dusk.sun, 0.0, t)
	sun.visible = t < 0.99
	var moon := sun.get_parent().get_node_or_null("Moonlight") as DirectionalLight3D
	if moon:
		moon.light_energy = lerpf(0.22, 0.42, t)
	_stars.set_shader_parameter("fade", smoothstep(0.35, 1.0, t))


func _light_tree() -> void:
	Journal.collect("winter_lit")
	singing = true
	main._fade_out_music(2.0)
	main.play_sfx_at(load("res://audio/sfx/candles_light.ogg"), TREE + Vector3(-2, 3, 0), 0.0, 1.0, 20.0)
	create_tween().tween_method(_nightfall, 0.0, 1.0, 9.0).set_trans(Tween.TRANS_SINE)
	create_tween().tween_method(_set_lit, 0.0, 1.0, 5.2).set_trans(Tween.TRANS_SINE)
	if hud.has_method("show_title_card"):
		get_tree().create_timer(5.6).timeout.connect(func() -> void: hud.show_title_card("Red Hollow  ·  Christmas Eve, 1891", "The Long Night"))
	get_tree().create_timer(4.2).timeout.connect(_carol)


## Somewhere behind the shutters, the town is singing. The dead stop to listen.
func _carol() -> void:
	_choir.stream = load(CAROL)
	_choir.volume_db = -1.0
	_choir.play()
	get_tree().create_timer(12.0).timeout.connect(func() -> void:
		_say("eli_winter_sing", "Eli: Listen to that. They're singing. They've been hiding from the dead for weeks... and they're singing."))
	get_tree().create_timer(24.0).timeout.connect(func() -> void:
		if not _stilled.is_empty():
			hud.show_message("Even the dead have stopped to listen.", 5.0))
	get_tree().create_timer(66.0).timeout.connect(func() -> void: _sleigh_t = 0.0)
	get_tree().create_timer(_choir.stream.get_length()).timeout.connect(_carol_over)


## Nothing lifts a hand while the music lasts, whatever woke it.
func _hold_the_dead() -> void:
	player.set("hurt_cooldown", 0.5)
	for e in get_tree().get_nodes_in_group("enemy"):
		if e.get("active") and not e.get("dead") and e.has_method("set_active"):
			e.set_active(false)
			if not _stilled.has(e):
				_stilled.append(e)


func _carol_over() -> void:
	singing = false
	for e in _stilled:
		if is_instance_valid(e) and not e.get("dead"):
			e.set_active(true)
	_stilled.clear()
	main._pack_calm = 0.0
	main._set_music_track(main.CONFESSION_MUSIC_PATH if main.chapter == 6 else main.TOWN_MUSIC_PATH, main.TITLE_MUSIC_PATH)


# ---------------------------------------------------------------- the visitor

## Two ember stags and a red sleigh, low over the rooftops from the north, gone behind the church.
func _build_team() -> void:
	_team = Node3D.new()
	_team.scale = Vector3.ONE * 1.25
	add_child(_team)
	var sl := _prop("sleigh", Vector3.ZERO, 0.0, Vector3.ONE * 1.5, _team)
	sl.position = Vector3(0, -0.6, 0)
	for i in 4:
		var s := (load("res://assets/models/spirits/stag.glb") as PackedScene).instantiate() as Node3D
		s.scale = Vector3.ONE * 0.75
		s.position = Vector3(-1.1 if i % 2 == 0 else 1.1, 0.0, -5.4 - 3.6 * int(i / 2))
		s.rotation.y = PI
		_team.add_child(s)
		var mat := ShaderMaterial.new()
		mat.shader = Spirits.SPIRIT_SHADER
		mat.set_shader_parameter("core_color", Color(1.0, 0.62, 0.26))
		mat.set_shader_parameter("rim_color", Color(1.0, 0.92, 0.72))
		mat.set_shader_parameter("intensity", 0.8)
		mat.set_shader_parameter("seed", float(i) * 2.3)
		for mi in s.find_children("*", "MeshInstance3D", true, false):
			(mi as MeshInstance3D).material_override = mat
			(mi as MeshInstance3D).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		for ap in s.find_children("*", "AnimationPlayer", true, false):
			for a in ["Gallop", "Run", "Walk"]:
				if ap.has_animation(a):
					ap.get_animation(a).loop_mode = Animation.LOOP_LINEAR
					ap.play(a)
					ap.seek(randf() * 0.4)
					break
	var dust := GPUParticles3D.new()
	dust.amount = 420
	dust.lifetime = 3.2
	dust.local_coords = false
	dust.position = Vector3(0, -0.6, 1.5)
	dust.visibility_aabb = AABB(Vector3(-60, -40, -60), Vector3(120, 80, 120))
	var pm := ParticleProcessMaterial.new()
	pm.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_BOX
	pm.emission_box_extents = Vector3(1.0, 0.3, 5.0)
	pm.spread = 180.0
	pm.initial_velocity_max = 0.9
	pm.gravity = Vector3(0, -0.9, 0)
	pm.scale_min = 0.3
	pm.scale_max = 1.3
	pm.color_ramp = Vfx._ramp([[0.0, Color(1, 0.86, 0.6, 1)], [0.4, Color(1, 0.55, 0.18, 0.9)], [1.0, Color(1, 0.4, 0.1, 0)]])
	dust.process_material = pm
	var q := QuadMesh.new()
	q.size = Vector2(0.42, 0.42)
	var m := Fireworks._spark_mat(2.4)
	m.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
	q.material = m
	dust.draw_pass_1 = q
	_team.add_child(dust)
	var l := OmniLight3D.new()
	l.light_color = Color(1.0, 0.74, 0.42)
	l.light_energy = 5.0
	l.omni_range = 26.0
	l.position = Vector3(0, 1.5, -3.0)
	_team.add_child(l)


func _fly(delta: float) -> void:
	if _team == null:
		_build_team()
		get_tree().create_timer(2.6).timeout.connect(func() -> void: _say("winter_claus", "\"Ho, ho, ho! Merry Christmas, Red Hollow! And keep your powder dry!\""))
	_sleigh_t += delta / 13.0
	var path := func(t: float) -> Vector3:
		return Vector3(lerpf(26.0, -16.0, t) + sin(t * PI) * 6.0, 23.0 - sin(t * PI) * 9.0 + t * t * 22.0, lerpf(58.0, -120.0, t))
	var here: Vector3 = path.call(_sleigh_t)
	_team.global_position = here
	_team.look_at(path.call(_sleigh_t + 0.02), Vector3.UP)
	_team.scale = Vector3.ONE * 1.25
	if _gift == null and _sleigh_t > 0.42:
		_drop_gift(false, here)
	if _sleigh_t >= 1.0:
		_sleigh_t = -1.0
		_team.queue_free()
		_team = null


func _drop_gift(landed: bool, from := Vector3.ZERO) -> void:
	_gift = Node3D.new()
	add_child(_gift)
	_gift.position = GIFT if landed else from
	_prop("presents", Vector3.ZERO, 0.4, Vector3.ONE, _gift)
	var l := OmniLight3D.new()
	l.light_color = Color(1.0, 0.80, 0.48)
	l.light_energy = 2.2
	l.omni_range = 5.0
	l.position.y = 0.9
	_gift.add_child(l)
	if not landed:
		var tw := create_tween()
		tw.tween_property(_gift, "position", GIFT, 1.9).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
		tw.parallel().tween_property(_gift, "rotation:y", 5.0, 1.9)
		tw.tween_callback(func() -> void:
			main.play_sfx_at(load("res://audio/sfx/snowman_smash.ogg"), GIFT, -3.0, 0.8, 10.0)
			_puffs(GIFT + Vector3(0, 0.2, 0), 46))


func _open_gift() -> void:
	Journal.collect("winter_gift")
	Journal.add_silver(25)
	if player.has_method("add_tonic"):
		player.add_tonic(1)
	_gift.queue_free()
	_gift = null
	main.play_sfx_at(load("res://audio/sfx/silver_pickup.wav"), GIFT, -2.0, 0.9, 8.0)
	_puffs(GIFT + Vector3(0, 0.4, 0), 24)
	if player.get("hero") and player.hero.has_method("wear_finish"):
		player.hero.wear_finish()
	hud.show_title_card("From the people of Red Hollow", "The Winter Colt")
	get_tree().create_timer(3.4).timeout.connect(func() -> void: hud.show_message("Silver plate, holly on the steel. +25 cinder-silver.", 5.0))
	wants_waypoint = true


# ---------------------------------------------------------------- New Year

## Seventy seconds of rockets over the chapel, timed to the song.
func new_year() -> void:
	if _show_until > _now():
		return
	_show_until = _now() + 74.0
	Journal.collect("winter_rockets")
	singing = true
	main._fade_out_music(1.5)
	_choir.stream = load(AULD)
	_choir.volume_db = -3.0
	get_tree().create_timer(1.2).timeout.connect(_choir.play)
	get_tree().create_timer(74.0).timeout.connect(_carol_over)
	var cols := [Fireworks.RED, Fireworks.GOLD, Fireworks.GREEN, Fireworks.BLUE, Fireworks.WHITE, Fireworks.VIOLET]
	var kinds := ["peony", "willow", "ring", "crackle", "palm", "peony"]
	var t := 0.4
	var i := 0
	while t < 66.0:
		var finale := t > 52.0
		var c: Color = cols[i % cols.size()]
		var kind: String = kinds[(i * 5 + int(i / 6)) % kinds.size()]
		var spread := 26.0 if t < 16.0 else 40.0
		var to := Vector3(sin(i * 2.4) * spread, 42.0 + 9.0 * sin(i * 1.7) + (6.0 if finale else 0.0), -70.0 + 10.0 * cos(i * 1.3))
		var from := RACK + Vector3(0, 1.2, (i % 7) * 0.24 - 0.7) if i < 7 else Vector3(sin(i * 3.1) * 14.0, 1.0, -56.0)
		var s := 1.0 + 0.25 * sin(i * 0.9) + (0.2 if finale else 0.0)
		if t < 17.5 or t > 25.0:
			get_tree().create_timer(t).timeout.connect(func() -> void: _fire.launch(from, to, c, kind, s, i % 2 == 0 or not finale))
		i += 1
		t += 1.5 if t < 16.0 else (0.95 if not finale else 0.36)
	get_tree().create_timer(19.0).timeout.connect(func() -> void: _fire.write("1892", Vector3(0, 40, -76), 62.0, Fireworks.GOLD))
	get_tree().create_timer(21.0).timeout.connect(func() -> void: _say("eli_winter_1892", "Eli: Eighteen ninety-two. Let's see if this one's kinder."))
	get_tree().create_timer(67.5).timeout.connect(func() -> void:
		for k in 5:
			_fire.burst(Vector3(-36.0 + k * 18.0, 42.0 + 6.0 * sin(k * 2.0), -68.0), Fireworks.GOLD, "willow", 1.35))
	get_tree().create_timer(70.0).timeout.connect(func() -> void: hud.show_message("Happy New Year.", 5.0))


func _now() -> float:
	return Time.get_ticks_msec() / 1000.0


# ---------------------------------------------------------------- the snowman

func _shoot_snowman(_at: Vector3) -> void:
	if not is_instance_valid(_snowman):
		return
	var body := _snowman
	_snowman = null
	main.play_sfx_at(load("res://audio/sfx/snowman_smash.ogg"), SNOWMAN + Vector3(0, 1, 0), 0.0, 1.0, 10.0)
	for y in [0.4, 1.0, 1.5]:
		_puffs(SNOWMAN + Vector3(0, y, 0), 40)
	# The hat comes down last.
	for mi in body.find_children("*", "MeshInstance3D", true, false):
		var n := String(mi.name).to_lower()
		if n.contains("felt") or n.contains("leather"):
			mi.reparent(self, true)
			var drop: Vector3 = mi.global_position
			var tw := create_tween()
			tw.tween_property(mi, "global_position", drop + Vector3(0.1, 0.7, 0.1), 0.28).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_QUAD)
			tw.tween_property(mi, "global_position", drop + Vector3(0.25, -1.52, 0.2), 0.62).set_ease(Tween.EASE_IN).set_trans(Tween.TRANS_QUAD)
	_prop("drift_b", SNOWMAN + Vector3(0, -0.02, 0.4), 0.3, Vector3(0.55, 0.7, 0.8))
	body.queue_free()
	if not Journal.has("winter_snowman"):
		Journal.collect("winter_snowman")
		Journal.add_silver(1)
		hud.show_message("He was wearing a badge. +1 cinder-silver, and no regrets.", 4.0)


func _puffs(at: Vector3, n: int) -> void:
	var p := GPUParticles3D.new()
	p.one_shot = true
	p.explosiveness = 0.95
	p.amount = n
	p.lifetime = 1.5
	var pm := ParticleProcessMaterial.new()
	pm.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_SPHERE
	pm.emission_sphere_radius = 0.25
	pm.direction = Vector3.UP
	pm.spread = 80.0
	pm.initial_velocity_min = 1.0
	pm.initial_velocity_max = 4.6
	pm.gravity = Vector3(0, -7, 0)
	pm.damping_min = 0.5
	pm.damping_max = 1.5
	pm.scale_min = 0.25
	pm.scale_max = 1.5
	pm.color_ramp = Vfx._ramp([[0.0, Color(1, 1, 1, 1)], [0.7, Color(1, 1, 1, 0.8)], [1.0, Color(1, 1, 1, 0)]])
	p.process_material = pm
	var q := QuadMesh.new()
	q.size = Vector2(0.16, 0.16)
	q.material = (_snow.draw_pass_1 as QuadMesh).material
	p.draw_pass_1 = q
	add_child(p)
	p.global_position = at
	p.emitting = true
	p.finished.connect(p.queue_free)


# ---------------------------------------------------------------- every frame

func _process(delta: float) -> void:
	if player == null or not is_instance_valid(player):
		return
	var cam := get_viewport().get_camera_3d()
	if cam:
		# Fall a little ahead of where the camera looks, so a galloping rider still rides into it.
		var ahead := -cam.global_basis.z
		_snow.global_position = cam.global_position + Vector3(ahead.x, 0, ahead.z) * 8.0 + Vector3(0, 9.0, 0)
	for id in _keeps:
		var k: Dictionary = _keeps[id]
		var keep: Node3D = k.keep
		keep.rotation.y += delta * 0.5
		var g := (k.node as Node3D).get_node_or_null("Glint") as Sprite3D
		if g:
			g.modulate.a = 0.45 + 0.35 * sin(Time.get_ticks_msec() / 280.0 + hash(id) % 7)
	if _sleigh_t >= 0.0:
		_fly(delta)
	if main.get("game_started") and not main.get("game_paused"):
		if _hello > 0.0 and not Journal.has("winter_lit") and _peace():
			_hello -= delta
			if _hello <= 0.0 and not Journal.has("winter_note"):
				main.eli_says("eli_winter_start")
				hud.show_message("Eli: Snow. In Red Hollow. They got the tree up, at least... and then nobody was left to light it.", 8.0)
	if _night < 0.0 and Journal.has("winter_lit") and not singing:
		_nightfall(1.0)
	if singing:
		_hold_the_dead()
	focus = ""
	var pp := player.global_position
	var best := KEEP_REACH
	for id in _keeps:
		var d: float = pp.distance_to(Vector3(_keeps[id].pos.x, pp.y, _keeps[id].pos.z))
		if d < best and absf(pp.y - _keeps[id].pos.y) < 2.4:
			best = d
			focus = id
	if focus != "" or singing:
		return
	var at_tree := Vector2(pp.x - TREE.x, pp.z - TREE.z).length()
	if _gift and _sleigh_t < 0.0 and pp.distance_to(GIFT) < 2.6:
		focus = "gift"
	elif held() > 0 and at_tree < 4.6:
		focus = "hang"
	elif hung() == ORDER.size() and not Journal.has("winter_lit") and at_tree < 4.6:
		focus = "light"
	elif pp.distance_to(_note.position) < 2.2 and not Journal.has("winter_lit"):
		focus = "note"
	elif Journal.has("winter_lit") and pp.distance_to(RACK) < 2.8 and _show_until < _now():
		focus = "rockets"
