class_name Tales
extends Errand
## Three longer side jobs, each of which ends with something Wren can put on the Colt:
##   The Deputy's Watch     follow a dead man on his rounds, stand with him, and see him home
##   A Fair Hanging         a plank that knocks, twelve jurors who never left, and one right name
##   The Lamp on the Tower  a light the dead stand still for, and what to do about it
## How far each has got is in the Journal, as with every side job (steps in SideJobs.JOBS).

# ------------------------------------------------------------------ I. the deputy
const HESTER_AT := Vector2(9.0, 3.4)
## Where he stops on his rounds, what he looks at, and what he says there.
const ROUNDS := [
	[Vector2(21.6, 2.0), Vector2(18.0, 0.0), "cole_round_0", "Back door's fast."],
	[Vector2(6.2, -8.6), Vector2(0.0, -12.0), "cole_round_1", "Ten o'clock. All's well."],
	[Vector2(-7.0, -24.6), Vector2(-10.0, -18.5), "cole_round_2", "Get that lamp out, Mr. Pike. You're wasting oil."],
	[Vector2(-7.6, -40.5), Vector2(-13.0, -37.0), "cole_round_3", "Evening, boys."],
	[Vector2(-48.0, -53.0), Vector2(-60.0, -60.0), "cole_round_4", "Three horses. Shod. No light showing."],
	[Vector2(-88.0, -70.0), Vector2(-96.0, -76.0), "cole_round_5", "Here. Here's where I turned my back."],
]
const GRAVE := Vector2(-84.0, -74.0)
var hester: Folk
var cole: Folk
var _stop := 0
var _wait := 0.0
var _dark := 0.0
var _flame: OmniLight3D
var _shot := false
var _stage_built := {}
var _cairn: Node3D

# ------------------------------------------------------------------ II. the jury
const TULL_AT := Vector2(23.5, 15.5)
const CLUES := {
	"fair_ledger": ["Hollis's ledger, the back page", "Jury's table, the 14th. Nine bottles. Nobody asked the price.\n\nPaid ahead and in full by Lem. Rudd, foreman, in new silver.\n\nHe said not to write it down. So I am writing it down."],
	"fair_drawer": ["Evidence, the matter of T. Averill", "One halter, found hung in Averill's barn. The rope is new. I have known that family twenty years and they never owned a new rope.\n\nOne grey mare, reported stolen off L. Creed on the 9th. Not found.\n\nForeman of the jury: Lemuel Rudd, dealer in horses.\n\nI asked for another foreman. I was told there wasn't time."],
	"fair_bill": ["Bill of sale, pinned under a ticket stub", "Sold on the 9th, one grey mare, to L. Rudd, for new silver and a promise. The promise was that if anybody asked, she was stolen.\n\nSomebody asked.\n\nI am on the noon stage and I am not proud of it.\n\nLyle Creed"],
}
const NAMES := [["averill", "Tom Averill"], ["creed", "Lyle Creed"], ["rudd", "Lemuel Rudd"]]
var tull: Folk
var _jury: Array = []
var _rudd: Node
var _wrong := 0
var _knock := 6.0

# ------------------------------------------------------------------ III. the lamp
var ines: Folk
var _lamp: Node3D
var _beam: SpotLight3D
var _cone: MeshInstance3D
var _sleepers: Array = []
var _sweep := 0.0
var _tower: Node3D



func setup(m: Node) -> void:
	super(m)
	name = "Tales"
	add_child(Warmer.new())
	m.player.hero.discharged.connect(func(_s, _d) -> void: _shot = true)
	for id in CLUES:
		_clue_spot(id)


func stage(job: String) -> int:
	return Journal.job(job)


func over(job: String) -> bool:
	return stage(job) >= SideJobs.JOBS[job].steps.size() - 1


## [place, words] for the map and the compass, for every tale begun and not done.
func marks() -> Array:
	var out := []
	match stage("watch"):
		1: out.append([cole.global_position if is_instance_valid(cole) and cole.visible else _v3(ROUNDS[_stop][0]), "The deputy's lantern"])
		2, 3: out.append([_v3(ROUNDS[5][0]), "The cut-bank"])
		4: out.append([_v3(HESTER_AT), "Hester Cole"])
	match stage("fair"):
		1:
			for id in CLUES:
				if not Journal.has(id):
					out.append([_clue_at(id), {"fair_ledger": "Hollis's ledger", "fair_drawer": "The sheriff's desk", "fair_bill": "Way station"}[id]])
		2, 3: out.append([_v3(Frontier.SITES.hanging_tree.pos), "The Hanging Tree"])
		4: out.append([_v3(TULL_AT), "Amos Tull"])
	match stage("lamp"):
		1: out.append([_tower_at(), "The light on the tower"])
		2: out.append([_wagon_at(), "Ines Vidal"])
	return out


func _v3(p: Vector2) -> Vector3:
	return Vector3(p.x, Frontier.height(p.x, p.y), p.y)


var _slow_t := 0.0

func _process(delta: float) -> void:
	if main == null or not main.game_started:
		return
	_slow_t += delta
	if _slow_t > 0.4:
		_slow_t = 0.0
		_people()
	if is_instance_valid(cole):
		_walk_rounds(delta)
	if is_instance_valid(_lamp):
		_sweep_lamp(delta)
	if is_instance_valid(tull) and stage("fair") == 0:
		_knock -= delta
		if _knock < 0.0:
			_knock = randf_range(9.0, 16.0)
			if far(_v3(TULL_AT)) < 16.0 and not talking:
				_knocking()
	_shot = false


func _knocking() -> void:
	for k in 3:
		sound("deep_knock.wav", _v3(TULL_AT) + Vector3(1.2, 0.8, 0.4), -6.0, 1.7)
		await get_tree().create_timer(0.42, false).timeout


## Who is out: Hester until her brother is seen to, then Tull. Never both.
func _people() -> void:
	var quiet: bool = street_safe()
	var w := stage("watch")
	var want_hester: bool = quiet and not Journal.has("watch_told")
	if want_hester and hester == null and far(_v3(HESTER_AT)) < 60.0:
		hester = Folk.make(main, "hester", ground(HESTER_AT.x, HESTER_AT.y), ["idle", "talk", "fold", "walk"])
		hester.face_now(Vector3(0, 0, 3))
		hester.settle("fold")
		spot(hester, _hester_words, _hester_talk, 2.6, 0.72, Vector3(0, 1.45, 0))
	elif hester and not talking and (Journal.has("watch_told") or not quiet) and far(hester.global_position) > 26.0:
		_send_off(hester)
		hester = null
	if quiet and tull == null and hester == null and not over("fair") and (over("watch") or w == 0 and stage("fair") > 0) and far(_v3(TULL_AT)) < 60.0:
		tull = Folk.make(main, "tull", ground(TULL_AT.x, TULL_AT.y), ["idle", "talk", "use", "walk"])
		_bench(ground(TULL_AT.x + 1.0, TULL_AT.y + 0.2))
		tull.face_now(Vector3(TULL_AT.x + 2.0, 0, TULL_AT.y))
		spot(tull, _tull_words, _tull_talk, 2.6, 0.72, Vector3(0, 1.45, 0))
	elif tull and not talking and over("fair") and far(tull.global_position) > 30.0:
		_send_off(tull)
		tull = null
	if w in [1, 2, 3] and cole == null and quiet and far(_v3(ROUNDS[_stop if w == 1 else 5][0])) < 80.0:
		_wake_cole()
	if stage("fair") in [2, 3] and _jury.is_empty() and far(_v3(Frontier.SITES.hanging_tree.pos)) < 90.0:
		_seat_jury()
	if stage("lamp") <= 2 and ines == null and far(_wagon_at()) < 170.0:
		_pitch_wagon()


func _send_off(f: Folk) -> void:
	for s in main.touch.spots.duplicate():
		if typeof(s.at) == TYPE_OBJECT and is_instance_valid(s.at) and s.at == f:
			main.touch.drop(s)
	f.queue_free()


func _hester_words() -> String:
	if talking or not unscripted():
		return ""
	match stage("watch"):
		0, 4: return "Talk to Hester Cole"
		5: return "" if Journal.has("watch_told") else "Talk to Hester Cole"
	return "" if hester.speaking() else "Ask Hester again"


func _hester_talk() -> void:
	match stage("watch"):
		0:
			talk(hester, [["f", "hester_ask_0", "You're out late, Mr. Harlan. So is he."], ["e", "eli_watch_0", "So is who?"],
				["f", "hester_ask_1", "Nathan. My brother. He was deputy here until the fall, and he's been dead since. He still does his rounds."],
				["f", "hester_ask_2", "He doesn't hurt anybody. He tries the doors. I hear him at mine, and I hold my breath till he's satisfied."],
				["f", "hester_ask_3", "Follow his lantern for me. Not close. See where it is he's trying to get to."]], func() -> void:
				if stage("watch") == 0:
					_stop = 0
					main.side_jobs._advance("watch", 1))
		4:
			talk(hester, [["f", "hester_lay_0", "I didn't hear him tonight."], ["e", "eli_watch_told", "He's done, ma'am. He got as far as the wash, and he stood his ground there."],
				["f", "hester_lay_1", "Then it's locked up. You keep that star, Mr. Harlan. I'd only polish it."]], func() -> void:
				Journal.collect("watch_told")
				main.side_jobs._finish("watch"))
		_:
			hester.say("hester_again", "Behind the jail. He always starts behind the jail.")


func _wake_cole() -> void:
	var w := stage("watch")
	if w > 1:
		_stop = 5
	var at: Vector2 = ROUNDS[_stop][0]
	cole = Folk.make(main, "cole", ground(at.x, at.y), ["idle", "talk", "stiff", "patrol", "lantern", "aim", "kneel", "death"])
	cole.pace_anim = "patrol"
	cole.speed = 1.55
	cole.looks = false
	cole.settle("lantern")
	_flame = lantern(cole)
	_wait = 3.0
	spot(cole, func() -> String: return "Walk him home to Hester" if stage("watch") == 3 and not talking else "", _walk_home, 2.6, 0.70, Vector3(0, 1.4, 0))
	if w == 2:
		_bank_fight()
	elif w == 3:
		_choice()


## He goes on by himself. Crowd him, or fire near him, and the lantern goes out; hang too far back and he waits.
func _walk_rounds(delta: float) -> void:
	if stage("watch") == 2:
		_cole_fights(delta)
		return
	if stage("watch") != 1:
		return
	var d := far(cole.global_position)
	if _dark > 0.0:
		if d > 9.0 and calm():
			_dark -= delta
		if _dark <= 0.0:
			var at: Vector2 = ROUNDS[_stop][0]
			cole.global_position = ground(at.x, at.y)
			cole.visible = true
			_flame.visible = true
			cole.settle("lantern")
			_wait = 3.0
			sound("fire_ignite.wav", cole.global_position + Vector3(0, 1, 0), -16.0, 1.5)
		return
	if not calm():
		return
	if (d < 4.2 and _wait <= 0.0) or d < 2.4 or (_shot and d < 45.0):
		_dark = 5.0
		cole.halt()
		cole.visible = false
		_flame.visible = false
		Vfx.ash_burst(main, cole.global_position, 0.6, true)
		sound("ash_fold.ogg", cole.global_position, -8.0, 1.2)
		main.hud.show_message("The lantern is out. Give him room, and he'll light it again.", 4.0)
		return
	if cole.going():
		if d > 42.0:
			cole.halt()
			_wait = 0.8
		return
	_wait -= delta
	if _wait > 0.0 or d > 34.0:
		return
	var here: Vector2 = ROUNDS[_stop][0]
	if Vector2(cole.global_position.x - here.x, cole.global_position.z - here.y).length() > 1.0:
		cole.walk_to(ground(here.x, here.y), _arrived)       # he had stopped to wait on the way
		return
	if _stop < ROUNDS.size() - 1:
		_stop += 1
		var to: Vector2 = ROUNDS[_stop][0]
		cole.walk_to(ground(to.x, to.y), _arrived)


func _arrived() -> void:
	var r: Array = ROUNDS[_stop]
	cole.face(_v3(r[1]))
	cole.say(r[2], r[3], false)
	_wait = 6.0
	if _stop == 0 or _stop == 2:
		sound("lock_rattle.ogg", cole.global_position + Vector3(0, 1, 0), -10.0)
	if _stop == ROUNDS.size() - 1:
		await get_tree().create_timer(4.0, false).timeout
		if is_instance_valid(cole) and stage("watch") == 1:
			main.side_jobs._advance("watch", 2)
			_bank_fight()


func _bank_fight() -> void:
	if main.side_jobs.groups.has("watch"):
		return
	cole.say("cole_stand", "On your feet, mister. They never did come alone.", false)
	var c := _v3(ROUNDS[5][0])
	for k in 5:
		var a := -2.6 + k * 0.62
		var p := c + Vector3(cos(a) * 9.5, 0, sin(a) * 9.5)
		await get_tree().create_timer(0.35, false).timeout
		if not is_inside_tree():
			return
		raise("watch", ground(p.x, p.z, 3.0), {"up": true, "model": ENEMY.OUTLAW if k % 2 == 0 else ENEMY.DROVER, "variant": "gunhand" if k in [0, 4] else "", "name": "Horse thief"})


## The dead deputy still has his gun out, and he still can shoot.
func _cole_fights(delta: float) -> void:
	_wait -= delta
	var near: Node3D = null
	for e in main.side_jobs.groups.get("watch", []):
		if is_instance_valid(e) and not e.dead and (near == null or e.global_position.distance_to(cole.global_position) < near.global_position.distance_to(cole.global_position)):
			near = e
	if near == null:
		if main.side_jobs.groups.get("watch", []).size() >= 5:
			main.side_jobs._advance("watch", 3)
			_choice()
		return
	cole.face(near.global_position)
	cole.settle("aim")
	if _wait <= 0.0:
		_wait = randf_range(1.9, 2.8)
		var a := cole.global_position + Vector3(0, 1.42, 0) + (near.global_position - cole.global_position).normalized() * 0.7
		var to := near.global_position + Vector3(0, 1.2, 0)
		sound("enemy_shot.ogg", a, -1.0, 1.08)
		Vfx.impact(main, a, (to - a).normalized(), "metal")
		player._spawn_tracer(a, to)
		near.take_blow(17, a, "belt")


func _choice() -> void:
	cole.settle("lantern")
	cole.looks = true
	if _cairn == null:
		_cairn = Node3D.new()
		add_child(_cairn)
		_cairn.global_position = _v3(GRAVE)
		FrontierSites.scan(_cairn, "namaqualand_stones_01", 0.0, 0.0, 0.4, 1.2)
		var sp := PropKit.scan(_cairn, "rusted_spade_01", Vector3(1.0, 0.1, 0.3), 1.1, 1.0)
		sp.set_meta("no_auto_collide", true)
		light(_cairn, Vector3(0, 0.8, 0), Color(1.0, 0.7, 0.42), 0.5, 4.0)
		spot(_cairn.global_position + Vector3(0, 0.5, 0), func() -> String: return "Lay him down here" if stage("watch") == 3 and not talking else "", _lay_him_down, 2.4, 0.6)
	talk(cole, [["f", "cole_after_0", "That's the lot of them. That's all three, and the two that came after."],
		["f", "cole_after_1", "There was a door I hadn't tried. I can't seem to find the road back to it."]])


func _star() -> void:
	var n := cole.model.find_child("Star*", true, false) as Node3D
	if n:
		n.visible = false
	sound("silver_pickup.wav", cole.global_position + Vector3(0, 1.3, 0), -4.0, 1.1)
	ColtKit.give("charm", "star")


func _lay_him_down() -> void:
	talking = true
	eli("eli_watch_lay", "You've done your rounds, Deputy. It's all locked up.")
	cole.speed = 1.2
	cole.walk_to(ground(GRAVE.x + 0.4, GRAVE.y + 0.9), func() -> void:
		cole.say("cole_lay", "All's well, then.", false)
		cole.settle("kneel")
		await get_tree().create_timer(3.4, false).timeout
		_star()
		_flame.visible = false
		to_ash(cole)
		cole = null
		talking = false
		main.hud.show_message("The deputy's star. Wren can hang it on the Colt.", 4.5)
		main.side_jobs._advance("watch", 4))


func _walk_home() -> void:
	talking = true
	main.player.active = false
	await Game.fade_to(1.0, 1.4)
	if not is_inside_tree():
		return
	if player.mount:
		player.set_mount(null)
	if hester == null:
		hester = Folk.make(main, "hester", ground(HESTER_AT.x, HESTER_AT.y), ["idle", "talk", "fold", "walk"])
		spot(hester, _hester_words, _hester_talk, 2.6, 0.72, Vector3(0, 1.45, 0))
	var h := ground(HESTER_AT.x, HESTER_AT.y)
	hester.global_position = h
	cole.global_position = ground(HESTER_AT.x - 2.0, HESTER_AT.y + 0.5)
	player.global_position = ground(HESTER_AT.x - 3.6, HESTER_AT.y + 3.0) + Vector3(0, 0.05, 0)
	if main.horse:
		main.horse.global_position = ground(-1.5, 9.0) + Vector3(0, 0.1, 0)
	var look := (h + Vector3(-0.8, 0, 0.2)) - player.global_position
	player.rotation.y = atan2(-look.x, -look.z)
	player.look_pitch = 0.0
	hester.face_now(cole.global_position)
	cole.face_now(h)
	hester.settle("idle")
	await get_tree().create_timer(0.6).timeout
	Game.fade_to(0.0, 1.6)
	main.player.active = true
	for l in [[hester, "hester_home_0", "You're late, Nathan."], [cole, "cole_home_0", "I know it. Last door."],
			[hester, "hester_home_1", "It's locked. I locked it myself. Go on to bed."], [cole, "cole_home_1", "All's well, then."]]:
		var secs: float = (l[0] as Folk).say(l[1], l[2], false)
		await get_tree().create_timer(secs + 0.7, false).timeout
		if not is_inside_tree() or not is_instance_valid(cole):
			return
	_star()
	_flame.visible = false
	to_ash(cole)
	cole = null
	await get_tree().create_timer(1.8, false).timeout
	hester.face(player.global_position)
	hester.say("hester_home_2", "He never once took that off. You have it. Hang it somewhere it can see the street.")
	Journal.collect("watch_told")
	talking = false
	main.side_jobs._finish("watch")


# ------------------------------------------------------------------ A Fair Hanging

func _bench(at: Vector3) -> void:
	var b := PropKit.place(main.level_root, "sawhorses", at, 1.2, LIFE)
	var o := PropKit.place(main.level_root, "oak_plank", at + Vector3(0, 0.83, 0), 1.2, LIFE)
	o.set_meta("no_auto_collide", true)
	b.name = "Tull's bench"
	light(b, Vector3(0.3, 1.9, 0.6), Color(1.0, 0.72, 0.42), 1.1, 6.0)


func _tull_words() -> String:
	if talking or not unscripted():
		return ""
	match stage("fair"):
		0, 4: return "Talk to Amos Tull"
		5: return ""
	return "" if tull.speaking() else "Ask Tull again"


func _tull_talk() -> void:
	match stage("fair"):
		0:
			_knocking()
			talk(tull, [["f", "tull_ask_0", "There. You heard that. Tell me you heard that."],
				["f", "tull_ask_1", "That board's off the chapel door. They nailed the verdict to it. Tom Averill, guilty, to hang Friday."],
				["f", "tull_ask_2", "I hung the door new and kept that piece. I meant it for a bench. It knocks, Mr. Harlan. Nights. From the wrong side."],
				["e", "eli_fair_0", "Did he do it?"],
				["f", "tull_ask_3", "Twelve men said so, in nine minutes, over a horse. Find out what those nine minutes cost, and who paid. Then go and tell them. They're still at the tree."]], func() -> void:
				if stage("fair") == 0:
					main.side_jobs._advance("fair", 1))
		4:
			talk(tull, [["f", "tull_done_0", "It's quit. An hour ago, like a man setting down a load."], ["e", "eli_fair_told", "It was Rudd. They know it now."],
				["f", "tull_done_1", "There's a pair of grips in that board, if your gunsmith minds the nail holes. I'd like it to go somewhere it can't be a door again."]], func() -> void:
				ColtKit.give("stock", "oak")
				main.hud.show_message("Chapel oak. Wren can cut it into grips.", 4.5)
				main.side_jobs._finish("fair"))
		_:
			tull.say("tull_again", "Hollis poured for that jury. The sheriff kept a drawer on it. And Creed took the stage out the same day.")


func _room(id: String) -> Node3D:
	for r in main.rooms:
		if r.id == id:
			return r
	return null


func _clue_at(id: String) -> Vector3:
	match id:
		"fair_ledger":
			var r := _room("saloon")
			return r.to_global(Vector3(-1.75, Interiors.FLOOR + 1.12, -3.35)) if r else Vector3(-12, 1.4, 0)
		"fair_drawer":
			var r := _room("sheriff")
			return r.to_global(DESK) if r else Vector3(13, 1.1, 0)
	var w: Vector2 = Frontier.SITES.way_station.pos + Vector2(-7.4, -5.6)
	return _v3(w) + Vector3(0, 0.80, 0)

const DESK := Vector3(-2.55, Interiors.FLOOR + 0.795, -2.42)


func _clue_spot(id: String) -> void:
	var words: String = {"fair_ledger": "Turn to the back of the ledger", "fair_drawer": "Read the Averill papers", "fair_bill": "Read the bill of sale"}[id]
	var paper: Node3D = null
	if stage("fair") <= 1 and not Journal.has(id):
		paper = PropKit.make("wanted_sheet", LIFE)
		paper.set_meta("no_auto_collide", true)
		add_child(paper)
		paper.scale = Vector3.ONE * 0.62
		paper.global_position = _clue_at(id)
		paper.rotation = Vector3(-PI * 0.5, 0.0, 0.5)
		paper.visible = false
	var s := {}
	s = spot(_clue_at(id), func() -> String:
		var on: bool = stage("fair") == 1 and not Journal.has(id)
		if is_instance_valid(paper):
			paper.visible = on
		return words if on else "", func() -> void:
			Journal.collect(id)
			main.side_jobs._read(CLUES[id], "A Fair Hanging")
			if is_instance_valid(paper):
				paper.visible = false
			var left := CLUES.keys().filter(func(k): return not Journal.has(k)).size()
			if left == 0:
				eli("eli_fair_know", "Rudd. He bought the horse and he bought the jury.", 1.2)
				main.side_jobs._advance("fair", 2)
			else:
				main.hud.show_message("A Fair Hanging  ·  %d more to read" % left, 3.5), 2.0, 0.72)


func _seat_jury() -> void:
	var c: Vector2 = Frontier.SITES.hanging_tree.pos
	var models := [ENEMY.MINER, ENEMY.DROVER, ENEMY.OUTLAW, ENEMY.ACTORS + "farmer.glb", ENEMY.ACTORS + "barkeep.glb", ENEMY.DROVER]
	for k in 7:
		var a := 0.35 + k * 0.42
		var p := ground(c.x + cos(a) * 6.4, c.y + sin(a) * 6.4, 3.0)
		var head: bool = k == 3
		var e = raise("", p, {"model": ENEMY.ACTORS + "townsman.glb" if head else models[k % 6], "named": head, "name": "Lemuel Rudd" if head else "Juror", "variant": "gunhand" if head else "",
			"health": 270 if head else 68, "damage": 15 if head else 9, "speed": 1.9 if head else 1.5})
		e.look_at(Vector3(c.x, p.y, c.y), Vector3.UP)
		if head:
			_rudd = e
			e.died.connect(_rudd_down)
		_jury.append(e)
	main.side_jobs.groups["fair"] = []
	for i in 3:
		var a := 3.7 + i * 0.75
		var p := ground(c.x + cos(a) * 4.6, c.y + sin(a) * 4.6, 3.0)
		var st := PropKit.place(self, "tally_stump", p, a, LIFE)
		var sheet := PropKit.make("wanted_sheet", LIFE)
		st.add_child(sheet)
		sheet.position = Vector3(0, 0.475, 0)
		sheet.rotation = Vector3(-PI * 0.5, 0, 0)
		sheet.set_meta("no_auto_collide", true)
		var l := Label3D.new()
		l.text = String(NAMES[i][1]).replace(" ", "\n").to_upper()
		l.font = UIKit.TITLE_FONT
		l.font_size = 40
		l.pixel_size = 0.0017
		l.modulate = Color(0.12, 0.05, 0.03)
		l.outline_size = 0
		l.shaded = true
		l.position = Vector3(0, 0, 0.012)
		sheet.add_child(l)
		sheet.look_at_from_position(sheet.global_position, sheet.global_position + Vector3.DOWN, Vector3(cos(a), 0, sin(a)) * -1.0)
		spot(p + Vector3(0, 0.55, 0), _name_words.bind(i), _name_him.bind(i), 2.0, 0.72)
	light(self, Vector3.ZERO, Color(1.0, 0.58, 0.28), 1.6, 13.0).global_position = _v3(c) + Vector3(0, 2.6, 0)
	if stage("fair") == 3:
		_rudd_rises()
	else:
		_greet()


func _greet() -> void:
	while is_inside_tree() and far(_v3(Frontier.SITES.hanging_tree.pos)) > 12.0:
		await get_tree().create_timer(0.5, false).timeout
	if not is_inside_tree() or stage("fair") != 2:
		return
	_jury_says("jury_ask_0", "We've been sat a long while, mister. We can't agree.")
	await get_tree().create_timer(5.0, false).timeout
	if is_inside_tree() and stage("fair") == 2:
		_jury_says("jury_ask_1", "Somebody took that horse. Say the name, and we'll go.")


func _jury_says(id: String, text: String) -> void:
	main.speech.say(id, "The jury: " + text, 0.0, 8.0)


func _name_words(i: int) -> String:
	if stage("fair") != 2 or alive("fair") > 0 or talking:
		return ""
	return "Name " + String(NAMES[i][1])


func _name_him(i: int) -> void:
	if NAMES[i][0] == "rudd":
		main.side_jobs._advance("fair", 3)
		_jury_says("jury_right", "Lemuel. You were sat at the head of the table.")
		_rudd_rises()
		return
	_wrong += 1
	_jury_says("jury_wrong_%d" % mini(_wrong - 1, 1), ["No. That's what we said the last time.", "You're guessing. So were we."][mini(_wrong - 1, 1)])
	var n := 0
	for e in _jury:
		if is_instance_valid(e) and not e.dead and e != _rudd and n < 2:
			n += 1
			main.side_jobs.groups["fair"].append(e)
			e.set_meta("hunting", true)
	_jury = _jury.filter(func(e): return is_instance_valid(e) and not e in main.side_jobs.groups["fair"])


func _rudd_rises() -> void:
	for e in _jury:
		if is_instance_valid(e) and not e.dead and e != _rudd:
			await get_tree().create_timer(0.32, false).timeout
			if not is_inside_tree():
				return
			if is_instance_valid(e):
				to_ash(e)
	if not is_instance_valid(_rudd):
		return
	main.speech.say("rudd_0", "Rudd: It was a horse. It was one damned horse!", 0.4, 8.0)
	await get_tree().create_timer(1.4, false).timeout
	if is_instance_valid(_rudd):
		main.side_jobs.groups["fair_rudd"] = [_rudd]
		_rudd.set_meta("hunting", true)


func _rudd_down() -> void:
	if stage("fair") < 4:
		main.side_jobs._advance("fair", 4)
		eli("eli_fair_done", "Not guilty, Tom.", 2.2)


# ------------------------------------------------------------------ The Lamp on the Tower

func _tower_at() -> Vector3:
	return main.climbs.tower.global_position if main.climbs and is_instance_valid(main.climbs.tower) else _v3(Vector2(-410, -443))


## The dark side of the tower from the ladder: where the light looks, and where the road used to be.
func _ahead() -> Vector3:
	return -(main.climbs.tower.global_basis.z.normalized()) if main.climbs and is_instance_valid(main.climbs.tower) else Vector3(0, 0, 1)


func _wagon_at() -> Vector3:
	var p := _tower_at() + _ahead() * 74.0
	return Vector3(p.x, Frontier.height(p.x, p.z), p.z)


func _pitch_wagon() -> void:
	var at := _wagon_at()
	var yard := Node3D.new()
	yard.name = "Vidal wagon"
	add_child(yard)
	yard.global_position = Vector3(at.x, 0.0, at.z)
	yard.position.y = 0.0
	var back := atan2(-_ahead().x, -_ahead().z)
	var wagon := FrontierSites.model(yard, "covered_wagon", 3.4, 1.0, back + 0.7, 0.0)
	wagon.rotation.z = 0.07        # the axle went
	FrontierSites.camp(yard, -1.2, 1.8, 1)
	PropKit.place(yard, "crate", Vector3(1.2, Frontier.height(at.x + 1.2, at.z - 1.0), -1.0), 0.4, LIFE)
	PropKit.place(yard, "basket", Vector3(1.9, Frontier.height(at.x + 1.9, at.z - 0.4), -0.4), 1.4, LIFE)
	ines = Folk.make(main, "ines", _v3(Vector2(at.x - 0.4, at.z - 1.2)), ["idle", "talk", "fold", "warm"])
	ines.face_now(_tower_at())
	ines.settle("fold")
	spot(ines, _ines_words, _ines_talk, 2.6, 0.72, Vector3(0, 1.45, 0))
	if stage("lamp") <= 1:
		_light_lamp()


func _ines_words() -> String:
	if talking or not unscripted():
		return ""
	match stage("lamp"):
		0, 2: return "Talk to Ines Vidal"
		3: return ""
	return "" if ines.speaking() else "Ask Ines again"


func _ines_talk() -> void:
	match stage("lamp"):
		0:
			talk(ines, [["f", "ines_ask_0", "Don't walk toward it."], ["e", "eli_lamp_0", "Toward what?"],
				["f", "ines_ask_1", "The light. There's no train, and no water in that tank, and every night it's lit. My mules went at it like it was home, till the axle broke."],
				["f", "ines_ask_2", "Then I saw what's in the grass. All round it, standing. When the light goes over them, they stop. When it's past, they don't."],
				["f", "ines_ask_3", "Put it out, or leave it. But go up there and see which. I can't sleep with it looking at me."]], func() -> void:
				if stage("lamp") == 0:
					main.side_jobs._advance("lamp", 1))
		2:
			var out: bool = Journal.has("lamp_out")
			talk(ines, ([["f", "ines_out", "It's dark. Listen to that. I'd forgotten there were crickets."]] if out else
				[["f", "ines_burn", "It's still burning."], ["e", "eli_lamp_told", "That's only oil now. They'll stand there as long as somebody fills it."],
				["f", "ines_burn_1", "Then I'll fill it when I pass. There's worse work."]]), func() -> void: main.side_jobs._finish("lamp"))
		_:
			ines.say("ines_again", "Go when it's on them. Stand when it's on you. That's how I got the water in.")


func _light_lamp() -> void:
	var tower: Node3D = main.climbs.tower if main.climbs else null
	if not is_instance_valid(tower):
		return
	_tower = tower
	_lamp = PropKit.make("signal_lamp", LIFE)
	_lamp.set_meta("no_auto_collide", true)
	tower.add_child(_lamp)
	_lamp.position = Vector3(0.0, 4.80, -2.12)
	_lamp.rotation.y = PI
	var head := _lamp.find_child("Head", true, false) as Node3D
	_beam = SpotLight3D.new()
	_beam.light_color = Color(1.0, 0.66, 0.36)
	_beam.light_energy = 34.0
	_beam.spot_range = 95.0
	_beam.spot_angle = 11.0
	_beam.spot_attenuation = 0.7
	_beam.spot_angle_attenuation = 0.6
	_beam.shadow_enabled = true
	_beam.light_volumetric_fog_energy = 3.0
	head.add_child(_beam)
	_beam.position = Vector3(0, 0.24, 0.26)
	_beam.rotation = Vector3(deg_to_rad(-6.5), PI, 0)
	_cone = MeshInstance3D.new()
	var cm := CylinderMesh.new()
	cm.top_radius = 0.06
	cm.bottom_radius = 7.4
	cm.height = 60.0
	cm.cap_top = false
	cm.cap_bottom = false
	cm.radial_segments = 40
	_cone.mesh = cm
	var m := ShaderMaterial.new()
	m.shader = Shader.new()
	m.shader.code = "shader_type spatial;\nrender_mode unshaded, blend_add, cull_disabled, depth_draw_never, shadows_disabled;\nvoid fragment() { float edge = pow(abs(dot(NORMAL, VIEW)), 2.2); ALBEDO = vec3(1.0, 0.60, 0.28); ALPHA = edge * 0.085 * pow(1.0 - clamp(UV.y * 2.0, 0.0, 1.0), 1.6); }"
	_cone.material_override = m
	_cone.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_cone.set_meta("no_auto_collide", true)
	_beam.add_child(_cone)
	_cone.position = Vector3(0, 0, -30.0)
	_cone.rotation.x = PI * 0.5
	light(head, Vector3(0, 0.24, 0.3), Color(1.0, 0.5, 0.2), 2.4, 5.0)
	spot(_lamp, func() -> String: return "Put out the lamp" if stage("lamp") == 1 else "", _put_out, 1.7, 0.62, Vector3(0, 0.6, 0))
	var can := PropKit.scan(tower, "wooden_bucket_01", Vector3(1.25, 4.80, -2.15), 0.3, 0.8)
	can.set_meta("no_auto_collide", true)
	spot(can, func() -> String: return "Take the ember and light it with oil" if stage("lamp") == 1 else "", _leave_burning, 1.6, 0.62, Vector3(0, 0.3, 0))
	var a0 := atan2(_ahead().x, _ahead().z)
	for k in 9:
		var a := a0 + (-1.05 + 0.262 * k)
		var r := 22.0 + float((k * 7) % 5) * 6.5
		var p := _tower_at() + Vector3(sin(a) * r, 0, cos(a) * r)
		var e = raise("", ground(p.x, p.z, 4.0), {"name": "Sleeper", "speed": 1.55})
		e.rotation.y = a0 + PI
		_sleepers.append(e)


## Lit, they stand. Dark, they come: but only for a man who is near enough to be worth it.
func _sweep_lamp(delta: float) -> void:
	_sweep += delta
	var head := _lamp.find_child("Head", true, false) as Node3D
	var swing := sin(_sweep * 0.42) * 1.15
	head.rotation.y = swing
	var dir := -_beam.global_basis.z
	var from := _beam.global_position
	var a := Vector2(dir.x, dir.z).normalized()
	var p := player.global_position
	for e in _sleepers:
		if not is_instance_valid(e) or e.dead:
			continue
		var to := Vector2(e.global_position.x - from.x, e.global_position.z - from.z)
		var lit := to.normalized().dot(a) > 0.955
		var near: bool = e.global_position.distance_to(p) < 34.0
		var go: bool = not lit and unscripted() and (near or e.health < e.max_health)
		if e.active and not go:
			e.velocity = Vector3.ZERO
			e.set_active(false)
			e.play_anim("idle", 0.0 if lit else 1.0)
		elif go and not e.active:
			e.set_active(true)


func _ember() -> void:
	ColtKit.give("sight", "ember")
	sound("quench.ogg", _lamp.global_position + Vector3(0, 0.6, 0), -5.0)
	main.hud.show_message("A splinter of red ore, still lit. Wren can set it in the front sight.", 4.5)
	eli("eli_lamp_1", "Red ore. Burning like a coal, and nobody's fed it.", 0.8)


func _put_out() -> void:
	Journal.collect("lamp_out")
	_ember()
	_lamp.find_child("Ember", true, false).visible = false
	for l in _lamp.find_children("*", "Light3D", true, false):
		l.visible = false
	_cone.visible = false
	# Every one of them at once.
	main.side_jobs.groups["lamp"] = _sleepers.filter(func(e): return is_instance_valid(e) and not e.dead)
	for e in main.side_jobs.groups["lamp"]:
		e.set_meta("hunting", true)
	_sleepers.clear()
	_lamp = null
	main.side_jobs._advance("lamp", 2)


func _leave_burning() -> void:
	_ember()
	_beam.light_color = Color(1.0, 0.80, 0.52)
	for e in _sleepers:
		if is_instance_valid(e) and not e.dead:
			e.set_active(false)
			e.play_anim("idle", 0.0)
			e.velocity = Vector3.ZERO
	_sleepers.clear()              # they stand where they are, for good
	main.side_jobs._advance("lamp", 2)
