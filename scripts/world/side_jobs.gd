class_name SideJobs
extends Node3D
## Act I side jobs out on the frontier. Each job is a short chain of steps kept in the Journal
## (Journal.job(id) is the step reached; the last step means done):
##   Strays           Dry Creek Ranch: clear the dead out of the corral, find the rancher
##   The Undelivered  way station: pry the strongbox, chase three letters, hand them to Wren
##   Survey Stakes    railroad cut: follow Mara's stakes to a sealed shaft, put down what comes up
##   The Second Bell  San Bartolo: find the tower key, ring the bell, lay the risen back down
##   Bounties         way station board: hunt three hanged outlaws who walked out of Boot Hill
## The dead for each job are spawned only while Eli is near, and only while that step needs them.

const ENEMY := preload("res://scripts/enemy.gd")
const NOTE_READER := preload("res://scripts/ui/note_reader.gd")
const REACH := 2.6
const WAKE := 26.0
const SPAWN_NEAR := 130.0

const JOBS := {
	"strays": {"title": "Strays", "site": "dry_creek_ranch", "reward": 5,
		"steps": ["", "Clear the dead out of the Dry Creek corral", "Find the rancher", ""]},
	"undelivered": {"title": "The Undelivered", "site": "way_station", "reward": 6,
		"steps": ["", "Find the three letters blown off the stage", "Take the letters to Wren in Red Hollow", ""]},
	"survey": {"title": "Survey Stakes", "site": "railroad_cut", "reward": 5,
		"steps": ["", "Follow Mara's stakes toward the cliffs", "Put down what came up the shaft", "Read Mara's mark at the shaft", ""]},
	"second_bell": {"title": "The Second Bell", "site": "san_bartolo", "reward": 8,
		"steps": ["", "Find the key to the San Bartolo bell", "Ring the mission bell", "Lay the risen back down", ""]},
	"bounties": {"title": "Bounties", "site": "way_station", "reward": 0,
		"steps": ["", "Hunt the three risen outlaws", "Claim the bounties at the way station board", ""]},
	"hunts": {"title": "Ruskin's Papers", "site": "way_station", "reward": 0,
		"steps": ["", "Hunt Silas Teague among his smokes", "Take what he left to Dell Ruskin", "Find the Hollow Man in the scarecrow field", "Take what he left to Dell Ruskin", "Put down both Loomis brothers together", "Take the rope to Dell Ruskin", "Hunt Ivory Kate on the mesa road", "Take her eyeglass to Dell Ruskin", "Get behind Big Tom Ketteridge's boiler plate", "Take what he left to Dell Ruskin", "Meet Lucius Boone, and wait for the bird", "Take what he left to Dell Ruskin", ""]},
	"watch": {"title": "The Deputy's Watch", "site": "red_hollow", "reward": 4,
		"steps": ["", "Follow the deputy's lantern, and not too close", "Stand with him at the cut-bank", "Lay him down there, or walk him home", "Tell Hester Cole", ""]},
	"fair": {"title": "A Fair Hanging", "site": "hanging_tree", "reward": 4,
		"steps": ["", "Find out who paid for the verdict", "Name him to the jury at the Hanging Tree", "Put down Lemuel Rudd", "Tell Amos Tull", ""]},
	"lamp": {"title": "The Lamp on the Tower", "site": "railroad_cut", "reward": 5,
		"steps": ["", "Climb to the light on the railroad's water tower", "Tell Ines Vidal", ""]},
}
const LINES := {
	"eli_job_strays_start": "Eli: Steers all facing the mesa... and nobody's fed them in a week.",
	"eli_job_strays_done": "Eli: Rest easy, Ezra. I'll tell Wren.",
	"eli_job_undelivered_start": "Eli: Somebody wanted the cash and left the mail. Wind's got the rest.",
	"eli_job_undelivered_done": "Eli: Three letters home. Least somebody's news got through.",
	"eli_job_survey_start": "Eli: Mara's flags. Red cloth... same as she always tied.",
	"eli_job_survey_done": "Eli: Sealed from the inside. Mara, what did you find out here?",
	"eli_job_second_bell_start": "Eli: Bell's still up there. Somebody locked the rope away, though.",
	"eli_job_second_bell_done": "Eli: It answered. Red Hollow's bell answered it.",
	"eli_job_bounties_start": "Eli: Hanged once already. Guess it didn't take.",
	"eli_job_bounties_done": "Eli: That's the last of them. Boot Hill can keep 'em this time.",
}
const ORDER := ["strays", "undelivered", "survey", "second_bell", "bounties", "hunts", "watch", "fair", "lamp"]

const OUTLAWS := [
	{"id": "jubal_crane", "name": "Jubal Crane", "at": Vector2(-150.0, -250.0), "reward": 6,
		"where": "the north washes"},
	{"id": "hettie_marsh", "name": "Hettie Marsh", "at": Vector2(220.0, 300.0), "reward": 6,
		"where": "the south flats toward the mission"},
	{"id": "cyrus_vane", "name": "Cyrus Vane", "at": Vector2(-470.0, -170.0), "reward": 8,
		"where": "out past Dry Creek"},
]

const LETTERS := [
	{"at": Vector2(34.0, 12.0), "to": "Mrs. Ada Pruett, Red Hollow"},
	{"at": Vector2(52.0, -4.0), "to": "Wren Ashby, gunsmith, Red Hollow"},
	{"at": Vector2(26.0, 30.0), "to": "The Sheriff, Red Hollow (unopened)"},
]

const TEXT := {
	"strongbox": ["Wells, Fargo & Co. strongbox", "Pried open with a bar and left. The cash is gone, but whoever did it took nothing else.\n\nThe waybill is still pinned inside the lid: three letters for Red Hollow, care of the general store.\n\nThe box is empty. The wind has had them for a week."],
	"rancher": ["Ezra Dunn, Dry Creek", "Writing this by the lamp.\n\nThe herd won't settle since the bell. Tuesday the steers walked into the corral on their own and stood all night facing the mesa, every one of them.\n\nWednesday the dead came for them. I shot what I could.\n\nIf somebody finds this: the brand book is under the stove, and the dog's name is Gus. Tell Wren I'm sorry about what I owe her."],
	"shaft": ["Mara's mark", "Chalked on the windlass post in Mara's hand:\n\n\"Stake 9. Not Tolland's. Square-hewn timber, pegged, no nails: older than the mine by fifty years at least. Sealed from the INSIDE. Whoever planked this shut was down there when they did it.\"\n\nUnder it, scratched later and shakier:\n\n\"It answers when the chapel rings.\""],
	"key": ["The tower key", "Wrapped in a rotten altar cloth under a grave marked with nothing but a small carved bell.\n\nAn iron key, long as a hand, the bow worn smooth. Somebody buried it on purpose and somebody else kept the grave tidy."],
	"bell": ["What the bell said", "When the San Bartolo bell rang, the Red Hollow chapel bell answered it from across the basin, a half-tone flat.\n\nThe dead in the campo santo got up, and when they fell again they fell facing north-east, all of them, toward the Tolland mine.\n\nTwo bells. Mara's pages talk about a third."],
	"posters": ["Wanted: risen or otherwise", "JUBAL CRANE, HETTIE MARSH, CYRUS VANE.\n\nHanged at the cottonwood in '84, '86 and '89. Buried on Boot Hill. All three graves found open the morning after the chapel bell.\n\nSighted: Crane in the north washes. Marsh on the south flats toward the mission. Vane out past Dry Creek.\n\nBring back the brass tag each was buried with. Paid in silver at this station."],
}

var main: Node
var player: Node3D
var hud
var groups := {}             # job id -> Array of enemies
var outlaws := {}            # outlaw id -> enemy
var spots: Array = []        # interactables: {id, kind, pos, node, job}
var focus := -1
var _tick := 0.0
var _glint: Texture2D
var _bell: Node3D
var _shaft_pos := Vector3.ZERO
var _board_pos := Vector3.ZERO
var _rancher_pos := Vector3.ZERO


func setup(m: Node, glint: Texture2D) -> void:
	main = m
	hud = main.get("hud")
	_glint = glint
	Journal.ensure()
	_board_pos = _site_point("way_station", Vector2(4.5, -2.6))
	_rancher_pos = _site_point("dry_creek_ranch", Vector2(-2.4, -16.4))
	_build_shaft()
	_place_rancher()
	for b in get_tree().get_nodes_in_group("mission_bell"):
		_bell = b
	if _bell:
		_hang_bell_rope()
	_refresh_spots()


## The facade faces Red Hollow (-Z); the bell rope hangs down its front to a cleat by the door.
func _bell_rope_foot() -> Vector3:
	var bp := _bell.global_position + Vector3(0.0, 0.0, -1.5)
	return Vector3(bp.x, Frontier.height(bp.x, bp.z), bp.z)


func _hang_bell_rope() -> void:
	var foot := _bell_rope_foot()
	var top := _bell.global_position + Vector3(0.0, -0.5, -0.35)
	var rope := MeshInstance3D.new()
	var cm := CylinderMesh.new()
	var len := top.distance_to(foot + Vector3(0, 0.9, 0))
	cm.top_radius = 0.018
	cm.bottom_radius = 0.018
	cm.height = len
	cm.radial_segments = 6
	rope.mesh = cm
	var mat := StandardMaterial3D.new()
	mat.resource_name = "hemp_rope"
	mat.albedo_color = Color(0.36, 0.28, 0.18)
	mat.roughness = 0.95
	SurfaceDetail.enrich(mat)
	rope.material_override = mat
	rope.name = "Bell rope"
	add_child(rope)
	var mid := (top + foot + Vector3(0, 0.9, 0)) * 0.5
	rope.global_position = mid
	var dir := (top - (foot + Vector3(0, 0.9, 0))).normalized()
	rope.global_basis = Basis(Quaternion(Vector3.UP, dir))


# ------------------------------------------------------------------ places
func _site_point(site: String, local: Vector2) -> Vector3:
	var c: Vector2 = Frontier.SITES[site].pos
	return Vector3(c.x + local.x, Frontier.height(c.x + local.x, c.y + local.y), c.y + local.y)


func _stake_local(k: int) -> Vector2:
	var d := Vector2(-0.35, -0.94).normalized()
	return Vector2(-4, -10) + d * (k * 14.0) + Vector2(sin(k * 1.3) * 3.0, 0)


func _build_shaft() -> void:
	var local := _stake_local(9) + Vector2(2.0, -4.0)
	_shaft_pos = _site_point("railroad_cut", local)
	var n := PropKit.make("sealed_shaft", PropKit.SITES)
	n.name = "Sealed shaft"
	n.position = _shaft_pos + Vector3(0, -0.05, 0)
	n.rotation.y = 0.35
	add_child(n)
	for k in 5:
		var a := k * 1.3
		SetDressing.place(n, ["namaqualand_boulder_04", "rock_07", "namaqualand_rocks_01"][k % 3],
			Vector3(cos(a) * 3.4, 0, sin(a) * 3.4), a, 0.7 + (k % 2) * 0.4, false, false)


func _place_rancher() -> void:
	if Journal.job("strays") >= 3:
		return
	var path := "res://assets/models/sk/zombie_miner.glb"
	if not ResourceLoader.exists(path):
		return
	var c := (load(path) as PackedScene).instantiate() as Node3D
	c.name = "Ezra Dunn"
	c.scale = Vector3.ONE * 0.9
	c.rotation = Vector3(-PI / 2.0, 2.4, 0.0)
	c.position = _rancher_pos + Vector3(0, 0.16, 0)
	add_child(c)
	for mi in c.find_children("*", "MeshInstance3D", true, false):
		var m := mi as MeshInstance3D
		for si in m.mesh.get_surface_count():
			var src := m.get_active_material(si) as StandardMaterial3D
			if src:
				var d := src.duplicate() as StandardMaterial3D
				d.albedo_color *= Color(0.55, 0.5, 0.45)
				m.set_surface_override_material(si, d)


# ------------------------------------------------------------------ interactables
func _refresh_spots() -> void:
	for s in spots:
		if is_instance_valid(s.node):
			s.node.queue_free()
	spots.clear()
	var und := Journal.job("undelivered")
	if und == 0:
		_spot("strongbox", "undelivered", _site_point("way_station", Vector2(10.0, 6.5)), "", false)
	if und == 1:
		for i in LETTERS.size():
			if not Journal.has("letter_%d" % i):
				_spot("letter_%d" % i, "undelivered", _site_point("way_station", LETTERS[i].at), "letter_bundle")
	if und == 2:
		var b: Vector3 = (main.get_script() as Script).get_script_constant_map()["GUNSMITH_BENCH"]
		_spot("deliver", "undelivered", Vector3(b.x - 0.9, b.y, b.z), "", false)
	if Journal.job("strays") == 2:
		_spot("rancher", "strays", _rancher_pos, "", true)
	if Journal.job("survey") == 3:
		_spot("shaft", "survey", _shaft_pos + Vector3(1.8, 0, -0.6), "", true)
	var sb := Journal.job("second_bell")
	if sb == 1:
		_spot("key", "second_bell", _site_point("san_bartolo", Vector2(20.0, -2.6)), "iron_key")
	if sb == 2 and _bell:
		var rp := _bell_rope_foot()
		_spot("bell", "second_bell", rp, "", false)
	var bo := Journal.job("bounties")
	if bo < 3:
		_spot("board", "bounties", _board_pos, "", false)
	if bo >= 1:
		for o in OUTLAWS:
			if Journal.job("bounty_" + o.id) == 1:
				_spot("tag_" + o.id, "bounties", _outlaw_drop(o), "bounty_tag")


func _outlaw_drop(o: Dictionary) -> Vector3:
	var e = outlaws.get(o.id)
	if e != null and is_instance_valid(e):
		var p: Vector3 = e.global_position
		return Vector3(p.x, Frontier.height(p.x, p.z), p.z)
	return Vector3(o.at.x, Frontier.height(o.at.x, o.at.y), o.at.y)


func _spot(id: String, kind_job: String, pos: Vector3, variant: String, glint := true) -> void:
	var n := Node3D.new()
	n.name = "Job " + id
	n.position = pos
	add_child(n)
	if variant != "":
		var prop := PropKit.make(variant, PropKit.SITES)
		prop.scale = Vector3.ONE * (1.6 if variant != "letter_bundle" else 1.3)
		prop.rotation.y = float(hash(id) % 628) / 100.0
		n.add_child(prop)
	if glint and _glint:
		var g := Sprite3D.new()
		g.texture = _glint
		g.billboard = BaseMaterial3D.BILLBOARD_ENABLED
		g.pixel_size = 0.005
		g.modulate = Color(1.0, 0.8, 0.55, 0.8)
		g.alpha_cut = SpriteBase3D.ALPHA_CUT_DISABLED
		g.shaded = false
		g.position.y = 0.4
		g.name = "Glint"
		n.add_child(g)
	spots.append({"id": id, "job": kind_job, "pos": pos, "node": n, "glint": n.get_node_or_null("Glint"), "phase": randf() * TAU})


func prompt() -> Array:
	if focus < 0:
		return ["", ""]
	var id: String = spots[focus].id
	if id.begins_with("letter_"):
		return ["E", "Pick up the letter"]
	if id.begins_with("tag_"):
		return ["E", "Take the outlaw's brass tag"]
	match id:
		"strongbox": return ["E", "Search the strongbox"]
		"deliver": return ["E", "Hand Wren the letters"]
		"rancher": return ["E", "Search the rancher"]
		"shaft": return ["E", "Read the mark on the windlass"]
		"key": return ["E", "Dig at the bell-marked grave"]
		"bell": return ["E", "Ring the San Bartolo bell"]
		"board":
			if Journal.job("bounties") == 0:
				return ["E", "Read the wanted posters"]
			var carried := _tags_carried()
			if carried > 0:
				return ["E", "Claim %d bount%s" % [carried, "y" if carried == 1 else "ies"]]
			return ["", ""]
	return ["", ""]


func interact() -> bool:
	if focus < 0 or prompt()[1] == "":
		return false
	var s: Dictionary = spots[focus]
	var id: String = s.id
	focus = -1
	if id.begins_with("letter_"):
		Journal.collect(id)
		_sfx("res://audio/sfx/paper_pickup.wav", s.pos)
		var got := 0
		for i in LETTERS.size():
			if Journal.has("letter_%d" % i):
				got += 1
		hud.show_message("Letter for %s  ·  %d / 3" % [LETTERS[int(id.substr(7))].to, got], 3.5)
		if got >= LETTERS.size():
			_advance("undelivered", 2)
		_refresh_spots()
		return true
	if id.begins_with("tag_"):
		Journal.set_job("bounty_" + id.substr(4), 2)
		_sfx("res://audio/sfx/silver_pickup.wav", s.pos)
		var who: String = _outlaw(id.substr(4)).name
		hud.show_message("%s's tag  ·  take it to the way station board" % who, 4.0)
		if _tags_left_to_take() == 0 and Journal.job("bounties") == 1:
			_advance("bounties", 2)
		_refresh_spots()
		return true
	match id:
		"strongbox":
			_read(TEXT.strongbox, "The Undelivered")
			_advance("undelivered", 1)
		"deliver":
			main.speech.say("wren_letters", "Wren: \"Ada's been waiting on hers since spring. Here: for your trouble.\"")
			_finish("undelivered")
		"rancher":
			_read(TEXT.rancher, "Strays")
			_finish("strays")
		"shaft":
			_read(TEXT.shaft, "Survey Stakes")
			_finish("survey")
		"key":
			_read(TEXT.key, "The Second Bell")
			_advance("second_bell", 2)
		"bell":
			_ring_bell()
		"board":
			if Journal.job("bounties") == 0:
				_read(TEXT.posters, "Bounties")
				_advance("bounties", 1)
			else:
				_claim()
	_refresh_spots()
	return true


# ------------------------------------------------------------------ steps
func _advance(job: String, stage: int) -> void:
	var was := Journal.job(job)
	Journal.set_job(job, stage)
	var j: Dictionary = JOBS[job]
	if was == 0:
		hud.show_title_card("Side job", j.title)
		UISound.play("objective", -6.0)
		if LINES.has("eli_job_%s_start" % job):
			_say("eli_job_%s_start" % job, 1.6)
	var step: String = j.steps[stage]
	if step != "":
		get_tree().create_timer(6.4 if was == 0 else 0.1, false).timeout.connect(func():
			hud.show_message("%s  ·  %s" % [j.title, step], 5.0))


func _say(line: String, delay: float) -> void:
	get_tree().create_timer(delay, false).timeout.connect(func():
		main.speech.say(line, LINES.get(line, "")))


func _finish(job: String) -> void:
	var j: Dictionary = JOBS[job]
	Journal.set_job(job, j.steps.size() - 1)
	var reward: int = j.reward
	if reward > 0:
		Journal.add_silver(reward)
	hud.show_title_card("Side job complete", j.title)
	UISound.play("objective", -4.0)
	if LINES.has("eli_job_%s_done" % job):
		_say("eli_job_%s_done" % job, 2.4)
	if reward > 0:
		get_tree().create_timer(7.2, false).timeout.connect(func():
			hud.show_message("+%d cinder-silver  ·  %d carried" % [reward, Journal.silver], 4.0))


func _ring_bell() -> void:
	_sfx("res://audio/sfx/bell_toll.wav", _bell.global_position + Vector3(0, 3, 0), 4.0, 0.86)
	var tw := create_tween()
	var r0 := _bell.rotation.x
	for k in 4:
		var amp := 0.5 * (1.0 - k * 0.22)
		tw.tween_property(_bell, "rotation:x", r0 + amp, 0.55).set_trans(Tween.TRANS_SINE)
		tw.tween_property(_bell, "rotation:x", r0 - amp, 0.55).set_trans(Tween.TRANS_SINE)
	tw.tween_property(_bell, "rotation:x", r0, 0.6).set_trans(Tween.TRANS_SINE)
	# Red Hollow's bell answers from across the basin, a half-tone flat.
	get_tree().create_timer(2.6, false).timeout.connect(func():
		_sfx("res://audio/sfx/bell_toll.wav", player.global_position + Vector3(-60, 40, -200), 0.0, 0.81))
	_advance("second_bell", 3)
	get_tree().create_timer(1.2, false).timeout.connect(func(): _spawn_job("second_bell", true))


func _claim() -> void:
	var paid := 0
	for o in OUTLAWS:
		if Journal.job("bounty_" + o.id) == 2:
			Journal.set_job("bounty_" + o.id, 3)
			paid += int(o.reward)
	if paid == 0:
		return
	Journal.add_silver(paid)
	_sfx("res://audio/sfx/silver_pickup.wav", _board_pos, 0.0, 0.8)
	hud.show_message("Bounty paid  ·  +%d cinder-silver  ·  %d carried" % [paid, Journal.silver], 4.5)
	var all := true
	for o in OUTLAWS:
		if Journal.job("bounty_" + o.id) != 3:
			all = false
	if all:
		_finish("bounties")


func _tags_carried() -> int:
	var n := 0
	for o in OUTLAWS:
		if Journal.job("bounty_" + o.id) == 2:
			n += 1
	return n


func _tags_left_to_take() -> int:
	var n := 0
	for o in OUTLAWS:
		if Journal.job("bounty_" + o.id) < 2:
			n += 1
	return n


func _outlaw(id: String) -> Dictionary:
	for o in OUTLAWS:
		if o.id == id:
			return o
	return {}


# ------------------------------------------------------------------ the dead
func _job_points(job: String) -> Array:
	match job:
		"strays":
			return [[_site_point("dry_creek_ranch", Vector2(6, 2)), 0], [_site_point("dry_creek_ranch", Vector2(14, 0)), 1],
				[_site_point("dry_creek_ranch", Vector2(20, 9)), 0], [_site_point("dry_creek_ranch", Vector2(9, 12)), 1],
				[_site_point("dry_creek_ranch", Vector2(18, 14)), 0]]
		"survey":
			var out := []
			for k in 3:
				var a := 0.6 + k * 2.1
				out.append([_shaft_pos + Vector3(cos(a) * 6.0, 0, sin(a) * 6.0), k % 2])
			return out
		"second_bell":
			var out := []
			for k in 5:
				out.append([_site_point("san_bartolo", Vector2(15.0 + (k % 3) * 3.6, -7.5 + int(k / 3) * 5.0)), k % 2])
			return out
	return []


func _spawn_job(job: String, rise := false) -> void:
	if groups.has(job):
		return
	var list := []
	var models := [ENEMY.MINER, ENEMY.DROVER]
	for pt in _job_points(job):
		var e = ENEMY.new()
		e.name = "%s husk" % job
		e.set("archetype", "husk")
		e.set("husk_model", models[pt[1]])
		add_child(e)
		var p: Vector3 = pt[0]
		e.global_position = Vector3(p.x, Frontier.height(p.x, p.z), p.z)
		e.rotation.y = randf() * TAU
		e.setup(player)
		e.set_active(false)
		if rise:
			e.call("rise_up")
			e.set_meta("hunting", true)
			e.set_active(true)
		list.append(e)
	groups[job] = list


func _spawn_outlaw(o: Dictionary) -> void:
	var e = ENEMY.new()
	e.name = o.name
	e.set("archetype", "husk")
	e.set("husk_model", ENEMY.OUTLAW)
	add_child(e)
	e.health = 170
	e.max_health = 170
	e.attack_damage = 15
	e.approach_speed = 1.95
	e.scale = Vector3.ONE * 1.1
	e.global_position = Vector3(o.at.x, Frontier.height(o.at.x, o.at.y), o.at.y)
	e.rotation.y = randf() * TAU
	e.setup(player)
	e.set_active(false)
	var tag := Label3D.new()
	tag.text = String(o.name).to_upper()
	tag.font_size = 44
	tag.outline_size = 10
	tag.modulate = Color(0.95, 0.78, 0.5)
	tag.outline_modulate = Color(0.08, 0.03, 0.02, 0.9)
	tag.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	tag.position.y = 2.35
	tag.pixel_size = 0.004
	tag.name = "Name"
	tag.visible = false
	e.add_child(tag)
	e.died.connect(func():
		Journal.set_job("bounty_" + o.id, 1)
		tag.queue_free()
		hud.show_message("%s is down. Take the tag." % o.name, 4.0)
		get_tree().create_timer(0.4, false).timeout.connect(_refresh_spots))
	outlaws[o.id] = e
	# Two of the Boot Hill dead walk with each of them.
	var list := []
	for k in 2:
		var h = ENEMY.new()
		h.name = "%s's escort" % o.name
		h.set("archetype", "husk")
		h.set("husk_model", ENEMY.MINER)
		add_child(h)
		var a := k * PI + 0.8
		var hx: float = o.at.x + cos(a) * 4.0
		var hz: float = o.at.y + sin(a) * 4.0
		h.global_position = Vector3(hx, Frontier.height(hx, hz), hz)
		h.setup(player)
		h.set_active(false)
		list.append(h)
	groups["outlaw_" + o.id] = list


func live_hunting(pp: Vector3) -> int:
	var n := 0
	for job in groups:
		for e in groups[job]:
			if is_instance_valid(e) and not e.dead and e.active and pp.distance_to(e.global_position) < 18.0:
				n += 1
	for id in outlaws:
		var e = outlaws[id]
		if is_instance_valid(e) and not e.dead and e.active and pp.distance_to(e.global_position) < 18.0:
			n += 1
	return n


func _all_dead(job: String) -> bool:
	if not groups.has(job):
		return false
	for e in groups[job]:
		if is_instance_valid(e) and not e.dead:
			return false
	return true


# ------------------------------------------------------------------ loop
func _process(delta: float) -> void:
	if player == null or not is_instance_valid(player):
		player = main.get("player")
		if player == null:
			return
	var pp := player.global_position
	var t := Time.get_ticks_msec() / 1000.0
	focus = -1
	var best := REACH
	for i in spots.size():
		var s: Dictionary = spots[i]
		var flat := Vector2(pp.x - s.pos.x, pp.z - s.pos.z).length()
		var reach := 4.5 if s.id == "bell" else (3.2 if s.id in ["board", "deliver", "strongbox"] else REACH)
		if flat < reach and absf(pp.y - s.pos.y) < 4.0 and flat < best + (reach - REACH):
			best = flat - (reach - REACH)
			focus = i
		var d2 := pp.distance_squared_to(s.pos)
		var g: Sprite3D = s.get("glint")
		if g:
			if d2 < 48.0 * 48.0:
				g.visible = true
				var d := sqrt(d2)
				g.modulate.a = (0.35 + 0.55 * pow(maxf(0.0, sin(t * 1.9 + s.phase)), 4.0)) * clampf(1.0 - (d - 8.0) / 40.0, 0.0, 1.0)
			elif g.visible:
				g.visible = false
	_tick -= delta
	if _tick > 0.0:
		return
	_tick = 0.25
	var cinematic: bool = main.get("_cine_running") == true or main.get("_reveal_running") == true
	# Wake the dead that Eli gets close to; keep everyone still during cutscenes.
	for job in groups:
		for e in groups[job]:
			if is_instance_valid(e) and not e.dead:
				if cinematic:
					e.set_active(false)
				elif not e.active and (e.has_meta("hunting") or e.health < e.max_health or pp.distance_to(e.global_position) < WAKE):
					e.set_meta("hunting", true)      # once he has seen Eli, a cutscene only holds him up
					e.set_active(true)
	for id in outlaws:
		var e = outlaws[id]
		if is_instance_valid(e) and not e.dead:
			var near := pp.distance_to(e.global_position)
			var lbl := e.get_node_or_null("Name") as Label3D
			if lbl:
				lbl.visible = near < 40.0
			if cinematic:
				e.set_active(false)
			elif not e.active and (near < WAKE + 6.0 or e.health < e.max_health):
				e.set_active(true)
				hud.show_message("%s  ·  hanged in '%s, walking again" % [_outlaw(id).name, {"jubal_crane": "84", "hettie_marsh": "86", "cyrus_vane": "89"}[id]], 4.0)
	_check_steps(pp)


func _near_site(pp: Vector3, site: String, extra := 0.0) -> bool:
	var s: Dictionary = Frontier.SITES[site]
	return Vector2(pp.x, pp.z).distance_to(s.pos) < float(s.radius) + extra


func _check_steps(pp: Vector3) -> void:
	# Strays: walking into Dry Creek starts it; the corral dead come with it.
	var st := Journal.job("strays")
	if st == 0 and _near_site(pp, "dry_creek_ranch", 12.0):
		_advance("strays", 1)
		st = 1
	if st == 1:
		if not groups.has("strays") and _near_site(pp, "dry_creek_ranch", SPAWN_NEAR):
			_spawn_job("strays")
		elif _all_dead("strays"):
			_advance("strays", 2)
			_refresh_spots()
	# Survey Stakes: the first flag starts it, the shaft brings the dead up.
	var sv := Journal.job("survey")
	var stake0 := _site_point("railroad_cut", _stake_local(0))
	if sv == 0 and pp.distance_to(stake0) < 12.0:
		_advance("survey", 1)
		sv = 1
	if sv == 1 and pp.distance_to(_shaft_pos) < 9.0:
		_advance("survey", 2)
		_spawn_job("survey", true)
		_sfx("res://audio/sfx/bell_toll.wav", _shaft_pos + Vector3(0, -8, 0), -4.0, 0.6)
		sv = 2
	if sv == 2:
		if not groups.has("survey") and pp.distance_to(_shaft_pos) < SPAWN_NEAR:
			_spawn_job("survey")
		elif _all_dead("survey"):
			_advance("survey", 3)
			_refresh_spots()
	# The Second Bell: finding the mission starts it.
	var sb := Journal.job("second_bell")
	if sb == 0 and Journal.discovered.has("san_bartolo") and _near_site(pp, "san_bartolo", 10.0):
		_advance("second_bell", 1)
		_refresh_spots()
	elif sb == 3:
		if not groups.has("second_bell") and _near_site(pp, "san_bartolo", SPAWN_NEAR):
			_spawn_job("second_bell")
		elif _all_dead("second_bell"):
			_read(TEXT.bell, "The Second Bell")
			_finish("second_bell")
	# The Undelivered starts at the strongbox, Bounties at the board (both on E).
	if Journal.job("bounties") >= 1:
		for o in OUTLAWS:
			if Journal.job("bounty_" + o.id) == 0 and not outlaws.has(o.id) \
					and Vector2(pp.x, pp.z).distance_to(o.at) < SPAWN_NEAR + 20.0:
				_spawn_outlaw(o)


func _sfx(path: String, pos: Vector3, db := -4.0, pitch := 1.0) -> void:
	main.call("play_sfx_at", load(path), pos, db, pitch, 30.0)


func _read(t: Array, kicker: String) -> void:
	_sfx("res://audio/sfx/paper_pickup.wav", player.global_position)
	var r = NOTE_READER.new()
	r.kicker = kicker
	r.heading = t[0]
	r.body = t[1]
	var layer := CanvasLayer.new()
	layer.layer = 40
	layer.process_mode = Node.PROCESS_MODE_ALWAYS
	layer.add_child(r)
	get_tree().root.add_child(layer)
	r.closed.connect(func(): layer.queue_free())


## For the journal: [title, current step] of every job started and not done, then the finished ones.
static func journal_lines() -> Array:
	var out := []
	for id in ORDER:
		var j: Dictionary = JOBS[id]
		var st := Journal.job(id)
		if st == 0:
			continue
		var done: bool = st >= j.steps.size() - 1
		var step: String = "Done" if done else String(j.steps[st])
		if id == "bounties" and not done:
			var n := 0
			for o in OUTLAWS:
				if Journal.job("bounty_" + o.id) >= 2:
					n += 1
			step += "  (%d / 3 tags)" % n
		out.append([j.title, step, done])
	return out
