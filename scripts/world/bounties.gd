class_name Bounties
extends Errand
## Dell Ruskin's six papers, one after another, from the way station. Each of them was good at one
## thing alive and has had nothing to do since but practise it:
##   Teague     goes from smoke to smoke        Hollow     stands among the scarecrows
##   Loomises   both down together, or neither  Kate       shoots from a long way off
##   Ketteridge wears a boiler plate            Boone      one ride, then one draw
## Stage 2i+1 is hunting the i-th, 2i+2 is carrying his token back to Ruskin.

const RUSKIN_AT := Vector2(2.6, -4.2)      # beside the board, in the way station's own space
const HUNTS := [
	{"id": "teague", "name": "Silas Teague", "at": Vector2(380, 20), "pay": 5, "token": "Teague's touch-hole pick",
		"paper": "SILAS TEAGUE, powder man.\n\nBlew the Tolland payroll in '87 with the clerk still sitting on it. Blew himself up in '88.\n\nLast seen in the draw north of here, lighting pots. Where there's one smoke he's in another.\n\n5 in silver."},
	{"id": "hollow", "name": "The Hollow Man", "at": Vector2(-250, 480), "pay": 6, "token": "A sack with two holes cut in it",
		"paper": "NAME NOT KNOWN. Goes by HOLLOW.\n\nCrow-scarer by trade. Four farms south of the homestead, and at every one they found one more scarecrow than they put up.\n\nDon't turn your back on the field to count.\n\n6 in silver."},
	{"id": "loomis", "name": "Cal and Roy Loomis", "at": Vector2(-60, 420), "pay": 7, "token": "One rope, two nooses",
		"paper": "CAL LOOMIS and ROY LOOMIS, brothers.\n\nHanged off the one rope. The hangman was saving money.\n\nThree men have put Cal down and two have put Roy down, and it never took, because the other one always goes back for him.\n\n7 in silver, for the pair."},
	{"id": "kate", "name": "Ivory Kate", "at": Vector2(120, -260), "pay": 8, "token": "A brass eyeglass",
		"paper": "KATHERINE VOSS, called IVORY KATE.\n\nShot nine men on the mesa road and never once from near enough to be heard.\n\nYou will see the glass shine. That's all the warning anybody got. Keep something solid in front of you, and don't stand and look for her.\n\n8 in silver."},
	{"id": "ketteridge", "name": "Big Tom Ketteridge", "at": Vector2(-470, -330), "pay": 9, "token": "A boiler rivet as big as a thumb",
		"paper": "THOMAS KETTERIDGE, boiler-maker.\n\nWears the front of a locomotive boiler and walks into gunfire to hear it ring.\n\nA boiler has a front. That's all a boiler has.\n\n9 in silver."},
	{"id": "boone", "name": "Lucius Boone", "at": Vector2(430, -250), "pay": 12, "token": "Boone's last cartridge",
		"paper": "LUCIUS BOONE.\n\nEleven men, all of them facing him. He'd ride by once so they knew who it was. Then he'd get down.\n\nHe's got manners, for what it's worth. Wait for the bird.\n\n12 in silver, and I'll throw in what he was buried with."},
]
const DONE := 13

var ruskin: Folk
var _built := -1              # which hunt is laid out on the ground
var _props: Node3D
var _who: Array = []          # the wanted man (or brothers)
var _tick := 0.0
var _clock := 0.0
var _marks: Array = []        # pots, scarecrows or perches
var _where := 0
var _phase := 0
var _token: Node3D
var _horse: Node3D
var _crow: Node3D
var _drawn := false
var _seen_shot := false


func setup(m: Node) -> void:
	super(m)
	name = "Bounties"
	m.player.hero.discharged.connect(func(_s, _d) -> void: _seen_shot = true)


func stage() -> int:
	return Journal.job("hunts")


## The hunt under way, or -1.
func at_hunt() -> int:
	var s := stage()
	return (s - 1) / 2 if s % 2 == 1 and s < DONE else -1


func marks() -> Array:
	var h := at_hunt()
	if h >= 0:
		return [[_v3(HUNTS[h].at), HUNTS[h].name]]
	if stage() > 0 and stage() < DONE:
		return [[_station(RUSKIN_AT), "Dell Ruskin"]]
	return []


func _v3(p: Vector2) -> Vector3:
	return Vector3(p.x, Frontier.height(p.x, p.y), p.y)


func _station(off: Vector2) -> Vector3:
	return _v3(Frontier.SITES.way_station.pos + off)


func _process(delta: float) -> void:
	if main == null or not main.game_started:
		return
	_tick += delta
	if _tick > 0.4:
		_tick = 0.0
		_lay_out()
	if _built >= 0 and unscripted():
		call("_run_" + HUNTS[_built].id, delta)
	_seen_shot = false


func _lay_out() -> void:
	var quiet: bool = calm()
	if ruskin == null and quiet and stage() < DONE and far(_station(RUSKIN_AT)) < 90.0:
		var p := _station(RUSKIN_AT)
		ruskin = Folk.make(main, "ruskin", ground(p.x, p.z), ["idle", "talk", "fold", "use"])
		ruskin.face_now(_station(Vector2(3.0, 6.0)))
		ruskin.settle("fold")
		spot(ruskin, _ruskin_words, _ruskin_talk, 2.8, 0.72, Vector3(0, 1.45, 0))
	var h := at_hunt()
	if _built != h:
		if _built >= 0 and h != -1:
			_clear()
		if h >= 0 and far(_v3(HUNTS[h].at)) < 120.0:
			_built = h
			_props = Node3D.new()
			_props.name = "Hunt " + HUNTS[h].id
			main.level_root.add_child(_props)
			if Journal.has("hunt_down_" + HUNTS[h].id):
				_drop(_v3(HUNTS[h].at))
			else:
				call("_set_" + HUNTS[h].id, HUNTS[h].at)
	elif h >= 0 and _built == h and far(_v3(HUNTS[h].at)) > 190.0 and _token == null:
		_clear()                      # ridden off: it is all as it was when he comes back


func _clear() -> void:
	for e in _who:
		if is_instance_valid(e) and not e.dead:
			e.queue_free()
	for id in ["hunt", "hunt_b"]:
		main.side_jobs.groups.erase(id)
	if is_instance_valid(_props):
		_props.queue_free()
	if is_instance_valid(_horse):
		_horse.queue_free()
	_who.clear()
	_marks.clear()
	_built = -1
	_phase = 0
	_where = 0
	_clock = 0.0
	_token = null


func _ruskin_words() -> String:
	if talking or not unscripted():
		return ""
	if stage() == 0:
		return "Talk to Dell Ruskin"
	if stage() >= DONE:
		return ""
	if stage() % 2 == 0:
		return "Hand over %s" % String(HUNTS[stage() / 2 - 1].token).to_lower()
	return "" if ruskin.speaking() else "Look at the paper again"


func _ruskin_talk() -> void:
	var s := stage()
	if s == 0:
		talk(ruskin, [["f", "ruskin_ask_0", "You're the one who's been putting them back. Good. I pay for that."],
			["f", "ruskin_ask_1", "The board's got three. I've got six more that I don't care to hang where they might read it."],
			["e", "eli_hunt_0", "Why's a station agent buying the dead?"],
			["f", "ruskin_ask_2", "I sold every one of them a ticket out of here. I'd like to feel I'd finished the job."]], func() -> void: _paper(0))
	elif s % 2 == 1:
		main.side_jobs._read(["Wanted", HUNTS[s / 2].paper], "Ruskin's papers  ·  %d of 6" % (s / 2 + 1))
	else:
		var h: Dictionary = HUNTS[s / 2 - 1]
		var says: String = ["That's a dentist's trick, a pick like that. He always did have steady hands.",
			"I'll burn that, if it's all the same to you.",
			"Both of them? Well. They'd have hated going one at a time.",
			"I sold her that glass. She said it was for birds.",
			"He rang like a church, I expect.",
			"So he waited for the bird. I'm glad. Here, this was in his coat when they buried him, and it's no use to me."][s / 2 - 1]
		talk(ruskin, [["f", "ruskin_pay_%d" % (s / 2 - 1), says]], func() -> void:
			Journal.add_silver(h.pay)
			sound("silver_pickup.wav", ruskin.global_position + Vector3(0, 1.2, 0), 0.0, 0.8)
			main.hud.show_message("%s  ·  +%d cinder-silver  ·  %d carried" % [h.name, h.pay, Journal.silver], 4.5)
			if s / 2 < HUNTS.size():
				_paper(s / 2)
			else:
				ColtKit.give("load", "martyr")
				Journal.set_job("hunts", DONE)
				eli("eli_hunt_done", "That's the last of your tickets, Mr. Ruskin.", 1.0)
				await get_tree().create_timer(4.6, false).timeout
				if is_inside_tree():
					main.hud.show_message("Martyr's load. Wren can start loading it.", 4.5))


func _paper(i: int) -> void:
	ruskin.play("use")
	main.side_jobs._advance("hunts", i * 2 + 1)
	main.side_jobs._read(["Wanted", HUNTS[i].paper], "Ruskin's papers  ·  %d of 6" % (i + 1))


## He is down for good: what he leaves lies where he fell.
func _fell(e: Node3D) -> void:
	Journal.collect("hunt_down_" + HUNTS[_built].id)
	await get_tree().create_timer(1.6, false).timeout
	if is_inside_tree() and is_instance_valid(_props):
		_drop(e.global_position if is_instance_valid(e) else _v3(HUNTS[_built].at))


func _drop(at: Vector3) -> void:
	var g := ground(at.x, at.z, 2.0)
	_token = _bundle()
	_props.add_child(_token)
	_token.global_position = g
	light(_token, Vector3(0, 0.5, 0), Color(1.0, 0.66, 0.34), 0.8, 3.0)
	var h: Dictionary = HUNTS[_built]
	spot(g + Vector3(0, 0.25, 0), func() -> String: return "Take " + String(h.token).to_lower() if is_instance_valid(_token) else "", func() -> void:
		_token.queue_free()
		_token = null
		sound("loot_cloth.ogg", g, -4.0)
		main.side_jobs._advance("hunts", stage() + 1), 2.3, 0.6)


## A dead man's coat, rolled, with the thing on top of it.
func _bundle() -> Node3D:
	var n := Node3D.new()
	n.set_meta("no_auto_collide", true)
	n.add_child(PropKit.make("coat_heap", Lootables.KIT))
	return n


func _man(model: String, at: Vector2, o := {}, group := "hunt") -> Node:
	var p := ground(at.x, at.y, 3.0)
	o.model = ENEMY.ACTORS + model + ".glb"
	o.named = true
	var e = raise(group, p, o)
	_who.append(e)
	return e


func _hold(e: Node, on: bool) -> void:
	e.scripted = on


# ------------------------------------------------------------------ 1. Teague
func _set_teague(c: Vector2) -> void:
	for k in 5:
		var a := k * TAU / 5.0 + 0.3
		var p := ground(c.x + cos(a) * (11.0 + (k % 2) * 5.0), c.y + sin(a) * (11.0 + (k % 2) * 5.0), 3.0)
		PropKit.place(_props, "smoke_pot", p, a, LIFE)
		var smoke := Vfx._fire_smoke(0.5, 0.9)
		smoke.amount = 34
		_props.add_child(smoke)
		smoke.global_position = p + Vector3(0, 0.55, 0)
		light(_props, Vector3.ZERO, Color(1.0, 0.42, 0.14), 1.0, 5.0).global_position = p + Vector3(0, 0.7, 0)
		_marks.append(p)
	var e = _man("teague", Vector2(_marks[0].x, _marks[0].z), {"name": "Silas Teague", "variant": "thrower", "health": 230, "damage": 14, "speed": 2.2})
	e.died.connect(_fell.bind(e))
	_phase = 230


## Every third of him that goes, he goes with it: into the pot and out of another.
func _run_teague(delta: float) -> void:
	var e = _who[0] if not _who.is_empty() else null
	if not is_instance_valid(e) or e.dead or not e.active:
		return
	_clock += delta
	if (e.health < _phase - 58 or _clock > 13.0) and e.state in ["approach", "recover"]:
		_phase = e.health
		_clock = 0.0
		var best := 0
		for i in _marks.size():
			var d := far(_marks[i])
			if i != _where and d > 7.0 and d < 24.0 and (best == _where or randf() < 0.5):
				best = i
		_where = best
		_puff(e.global_position)
		e.global_position = _marks[best] + Vector3(0.9, 0.1, 0.4)
		_puff(e.global_position)
		e._special_cd = 0.7


func _puff(at: Vector3) -> void:
	Vfx.ash_burst(main, at, 1.5, true)
	sound("powder_burst.ogg", at + Vector3(0, 1, 0), -4.0, randf_range(0.9, 1.1))


# ------------------------------------------------------------------ 2. Hollow
func _set_hollow(c: Vector2) -> void:
	for k in 9:
		var p := ground(c.x + ((k % 3) - 1) * 8.5 + sin(k * 2.4) * 1.6, c.y + (k / 3 - 1) * 8.5 + cos(k * 1.7) * 1.6, 3.0)
		_marks.append(p)
		if k != 4:
			PropKit.place(_props, "scarecrow", p, k * 1.9, LIFE)
	for k in 2:
		var crow := PropKit.make("crow", LIFE)
		_props.add_child(crow)
		crow.global_position = _marks[k * 5 + 1] + Vector3(0.62, 1.52, 0.0)
	var e = _man("hollow", Vector2(_marks[4].x, _marks[4].z), {"name": "The Hollow Man", "health": 210, "damage": 16, "speed": 4.0})
	main.side_jobs.groups.erase("hunt")       # nobody wakes him but himself
	e._give(e.character_model, e.husk_model, {"scare": [ENEMY.UAL1, "A_TPose"]})
	_stuffed(e, true)
	e.died.connect(_fell.bind(e))
	_where = 4


## While Eli looks he is one more scarecrow. While Eli doesn't, he is one row nearer.
func _run_hollow(delta: float) -> void:
	var e = _who[0] if not _who.is_empty() else null
	if not is_instance_valid(e) or e.dead:
		return
	if e.active:
		if _phase == 0 and e.health < 110 and e.state in ["approach", "recover"]:
			_phase = 1                    # once more into the field
			_puff(e.global_position)
			main.side_jobs.groups.erase("hunt")
			e.remove_meta("hunting")
			e.set_active(false)
			e.velocity = Vector3.ZERO
			_stuffed(e, true)
			_where = _far_mark()
			e.global_position = _marks[_where] + Vector3(0.7, 0.05, 0.7)
			_clock = 0.0
		return
	var to: Vector3 = e.global_position - player.global_position
	var d := to.length()
	if d > 45.0:
		return
	var seen: bool = (-player.camera.global_basis.z).dot((to + Vector3(0, 0.0, 0)).normalized()) > 0.62
	if e.health < e.max_health and _phase == 0 or e.health < 105 and _phase == 1 or d < 3.4 or (d < 7.0 and not seen):
		_stuffed(e, false)
		main.side_jobs.groups["hunt"] = [e]
		e.set_meta("hunting", true)
		e.set_active(true)
		if d < 7.0:
			sound("husk_attack.wav", e.global_position + Vector3(0, 1.6, 0), 0.0, 0.7)
		return
	_clock += 0.0 if seen else delta
	if _clock > 1.4:
		_clock = 0.0
		var step: Vector3 = player.global_position + to.normalized() * maxf(5.0, d - 6.0)
		e.global_position = ground(step.x, step.z, 3.0)
		e.look_at(Vector3(player.global_position.x, e.global_position.y, player.global_position.z), Vector3.UP)
		sound("loot_cloth.ogg", e.global_position + Vector3(0, 1, 0), -10.0, 0.7)


## Arms out, eyes shut, nothing in there.
func _stuffed(e: Node, on: bool) -> void:
	_hold(e, on)
	e.play_anim("scare" if on else "idle", 1.0, true)
	for o in e._eyes.get_children():
		o.visible = not on
	if e.boss_glow:
		e.boss_glow.visible = not on


func _far_mark() -> int:
	var best := 0
	for i in _marks.size():
		if far(_marks[i]) > far(_marks[best]):
			best = i
	return best


# ------------------------------------------------------------------ 3. the Loomises
const TOGETHER := 12.0

func _set_loomis(c: Vector2) -> void:
	for i in 2:
		_brother(i, c + Vector2(-1.6 + i * 3.2, 0.0), 125)
	light(_props, Vector3.ZERO, Color(1.0, 0.56, 0.24), 1.2, 8.0).global_position = _v3(c) + Vector3(0, 1.2, 2.0)
	PropKit.scan(_props, "stone_fire_pit", _v3(c + Vector2(0, 2.0)), 0.4, 1.0)
	var f := Vfx.fire(Vector3.ZERO, 0.3, 0.8)
	_props.add_child(f)
	f.global_position = _v3(c + Vector2(0, 2.0)) + Vector3(0, 0.12, 0)


func _brother(i: int, at: Vector2, hp: int, up := false) -> void:
	var e = _man(["loomis_cal", "loomis_roy"][i], at, {"name": ["Cal Loomis", "Roy Loomis"][i], "variant": "gunhand" if i == 1 else "", "health": hp, "damage": 15, "speed": 2.5 if i == 0 else 1.7, "up": up}, "hunt")
	e.set_meta("brother", i)
	e.died.connect(_brother_down.bind(e))


func _brother_down(e: Node3D) -> void:
	var other = null
	for w in _who:
		if is_instance_valid(w) and not w.dead and w.get_meta("brother") != e.get_meta("brother"):
			other = w
	if other == null:
		_fell(e)
		_phase = 2
		return
	_where = e.get_meta("brother")
	_clock = 0.01
	_marks = [e.global_position]
	main.hud.show_message("%s is down. Put the other one down before he comes back for him." % e.name, 4.0)


func _run_loomis(delta: float) -> void:
	if _clock <= 0.0 or _phase == 2:
		return
	_clock += delta
	if _clock > TOGETHER:
		_clock = 0.0
		var p: Vector3 = _marks[0]
		_brother(_where, Vector2(p.x, p.z), 80, true)
		main.speech.say("loomis_up_%d" % _where, ["Cal: Quit lying there, he says. So I quit.", "Roy: Pull, Cal. I'm up. I'm up."][_where], 0.6, 6.0)


# ------------------------------------------------------------------ 4. Kate
func _set_kate(c: Vector2) -> void:
	for k in 4:
		var a := k * TAU / 4.0 + 0.7
		var p := ground(c.x + cos(a) * 34.0, c.y + sin(a) * 34.0, 6.0)
		FrontierSites.scan(_props, "namaqualand_boulder_0%d" % (3 + k), p.x + cos(a) * -1.3, p.z + sin(a) * -1.3, a, 1.0)
		_marks.append(p)
	# Something to be behind, in the middle where the road goes through.
	for k in 7:
		var a := k * 0.9 + 0.2
		var r := 5.0 + (k % 3) * 4.5
		FrontierSites.scan(_props, "namaqualand_boulder_0%d" % (3 + k % 4), c.x + cos(a) * r, c.y + sin(a) * r, a * 2.0, 1.25)
	AutoCollide.apply(_props)
	var e = _man("kate", Vector2(_marks[0].x, _marks[0].z), {"name": "Ivory Kate", "variant": "gunhand", "health": 190, "damage": 14, "speed": 1.6})
	main.side_jobs.groups.erase("hunt")
	_hold(e, true)
	e.play_anim("aim")
	if e._gun_prop:
		(e._gun_prop.get_child(0) as Node3D).scale = Vector3(1.0, 1.0, 2.1)
	var glass := light(e, Vector3(0.0, 1.55, -0.5), Color(1.0, 0.95, 0.82), 0.0, 6.0)
	glass.name = "Glass"
	e.died.connect(_fell.bind(e))
	_phase = 190
	_clock = -3.0


## The glass shines, the line settles, and then she fires where he was a quarter-second ago.
func _run_kate(delta: float) -> void:
	var e = _who[0] if not _who.is_empty() else null
	if not is_instance_valid(e) or e.dead:
		return
	var d := far(e.global_position)
	if d > 75.0 or player.health <= 0:
		return
	e.look_at(Vector3(player.global_position.x, e.global_position.y, player.global_position.z), Vector3.UP)
	var glass := e.get_node("Glass") as OmniLight3D
	if e.health < _phase - 45 or d < 9.0:
		_phase = e.health
		_clock = -2.4
		glass.light_energy = 0.0
		if e._aim_line:
			e._aim_line.visible = false
		_puff(e.global_position)
		var best := _where
		for i in _marks.size():
			if i != _where and far(_marks[i]) > 18.0 and (best == _where or randf() < 0.5):
				best = i
		_where = best
		e.global_position = _marks[_where]
		e.state = "approach"
		return
	_clock += delta
	if _clock < 0.0:
		return
	var windup := 1.9 * Settings.by_difficulty(Settings.WINDUP)
	if _clock < windup:
		if _clock - delta < 0.0:
			sound("colt_hammer_cock.wav", e.global_position + Vector3(0, 1.5, 0), 4.0, 0.8)
		e.state = "aim"
		if _clock < windup - 0.26:
			e._locked = player.global_position + Vector3(0, 1.25, 0)
		glass.light_energy = 5.0 * pow(absf(sin(_clock * 5.0)), 6.0)
		e._draw_aim(_clock / windup)
	else:
		glass.light_energy = 0.0
		var a: Vector3 = e._muzzle()
		if a.distance_to(e._locked) < 58.0:
			e._shoot()
		if e._aim_line:
			e._aim_line.visible = false
		_clock = -randf_range(1.6, 2.6)


# ------------------------------------------------------------------ 5. Ketteridge
class Plated extends "res://scripts/enemy.gd":
	var plate := 150
	func take_shot(amount: int, from: Vector3, dir: Vector3, point: Vector3, kind := "belt") -> String:
		var zone := hit_zone(from, dir, point)
		if plate > 0 and zone == "body" and dir.dot(-global_basis.z) < -0.25:
			plate -= amount
			get_tree().current_scene.play_sfx_at(load("res://audio/sfx/plate_ring.ogg"), point, 0.0, randf_range(0.9, 1.1))
			Vfx.impact(get_tree().current_scene, point, -dir, "metal")
			if plate <= 0:
				var p := character_model.find_child("*late*", true, false) as Node3D
				if p:
					p.visible = false
				Vfx.ash_burst(get_tree().current_scene, global_position, 0.8, true)
				stun(2.2)
			return "plate"
		return super(amount, from, dir, point, kind)

func _set_ketteridge(c: Vector2) -> void:
	var e = _man("ketteridge", c, {"script": Plated, "name": "Big Tom Ketteridge", "health": 320, "damage": 22, "speed": 1.9})
	e._specials = ["charge", "slam"]
	e.died.connect(_fell.bind(e))
	for k in 6:
		var a := k * 1.05
		FrontierSites.scan(_props, "namaqualand_boulder_0%d" % (3 + k % 4), c.x + cos(a) * 11.0, c.y + sin(a) * 11.0, a, 1.3)
	AutoCollide.apply(_props)


func _run_ketteridge(_delta: float) -> void:
	pass


# ------------------------------------------------------------------ 6. Boone
func _set_boone(c: Vector2) -> void:
	FrontierSites.scan(_props, "dead_tree_trunk_02", c.x, c.y + 5.0, 0.6, 1.0)
	_crow = PropKit.make("crow", LIFE)
	_props.add_child(_crow)
	_crow.global_position = _v3(c + Vector2(0, 5.0)) + Vector3(0, 0.55, 0)
	_horse = Epilogue.build_rider(main.level_root, ENEMY.ACTORS + "boone.glb", false)
	_horse.name = "Boone, riding by"
	_ashen(_horse)
	_phase = 0
	_clock = 0.0
	_horse.visible = false
	_horse.global_position = _v3(c)


## The coat of a horse four years in the ground.
func _ashen(r: Node3D) -> void:
	var m := StandardMaterial3D.new()
	m.albedo_color = Color(0.09, 0.08, 0.08, 0.62)
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.roughness = 1.0
	m.emission_enabled = true
	m.emission = Color(0.35, 0.10, 0.03)
	m.emission_energy_multiplier = 0.18
	for mi in r.get_child(0).find_children("*", "MeshInstance3D", true, false):
		(mi as MeshInstance3D).material_overlay = m


const RIDE := 7.5
var _ride: Array[Vector2] = [Vector2.ZERO, Vector2.RIGHT]

## Out of the dark, past the end of Eli's nose, and round to where the two of them can stand off.
func _line_up(c: Vector2) -> void:
	var p := Vector2(player.global_position.x, player.global_position.z)
	var ahead := (c - p).normalized()
	var side := ahead.orthogonal()
	_ride = [p + ahead * 26.0 - side * 58.0, p + ahead * 15.0 + side * 3.0]


func _place_ride(t: float) -> void:
	var from := _ride[0]
	var to := _ride[1]
	var k := 1.0 - pow(1.0 - clampf(t / RIDE, 0.0, 1.0), 1.5)
	var p := from.lerp(to, k)
	_horse.global_position = _v3(p)
	var ahead := _v3(from.lerp(to, k + 0.01)) - _horse.global_position
	_horse.rotation = Vector3(-atan2(ahead.y, Vector2(ahead.x, ahead.z).length()), atan2(ahead.x, ahead.z), 0)
	for ap in _horse.get_child(0).find_children("*", "AnimationPlayer", true, false):
		for a in ap.get_animation_list():
			if a.ends_with("|Run") or a.ends_with("|Gallop"):
				ap.get_animation(a).loop_mode = Animation.LOOP_LINEAR
				if ap.current_animation != a:
					ap.play(a)
				ap.speed_scale = lerpf(1.1, 0.55, k)


func _run_boone(delta: float) -> void:
	var c := _v3(HUNTS[5].at)
	match _phase:
		0:                             # he waits until he is looked for
			if far(c) < 30.0:
				_phase = 1
				_clock = 0.0
				_line_up(HUNTS[5].at)
				_horse.visible = true
				sound("horse_neigh.wav", _horse.global_position, 6.0, 0.62)
		1:                             # once past, so you know who it is
			_clock += delta
			_place_ride(_clock)
			if fmod(_clock, 0.34) < delta:
				sound("hoof_%d.wav" % (randi() % 5), _horse.global_position, 0.0, 0.8)
				Vfx.ash_burst(main, _horse.global_position, 0.35, true)
			if _clock > RIDE:
				_phase = 2
				_clock = 0.0
				var at := _horse.global_position
				to_ash(_horse)
				_horse = null
				var e = _man("boone", Vector2(at.x, at.z), {"name": "Lucius Boone", "variant": "gunhand", "health": 260, "damage": 20, "speed": 2.0})
				main.side_jobs.groups.erase("hunt")
				_hold(e, true)
				e.play_anim("idle")
				e.died.connect(_fell.bind(e))
				main.speech.say("boone_0", "Boone: Harlan. I've read about you. Stand off a little, and we'll wait for the bird.", 0.6, 8.0)
		2:                             # stand off, and wait
			var e = _who[0]
			if not is_instance_valid(e) or e.dead:
				_phase = 9
				return
			e.look_at(Vector3(player.global_position.x, e.global_position.y, player.global_position.z), Vector3.UP)
			_clock += delta
			var d := far(e.global_position)
			if e.health < e.max_health or _seen_shot and _clock > 1.0:
				main.speech.say("boone_early", "Boone: That's not how it's done.", 0.0, 3.0)
				_fight(e, 0.4)
				return
			if d < 7.0 or d > 34.0:
				_clock = minf(_clock, 5.0)
			if _clock > 8.5 + fmod(c.x, 3.0):
				_phase = 3
				_clock = 0.0
				sound("crow_caws.wav", _crow.global_position, 4.0)
				_fly()
		3:                             # the bird is up
			var e = _who[0]
			if not is_instance_valid(e) or e.dead:
				_phase = 9
				return
			_clock += delta
			e.look_at(Vector3(player.global_position.x, e.global_position.y, player.global_position.z), Vector3.UP)
			if e.health < e.max_health and not _drawn:
				_drawn = true              # beaten to it, fairly
				e.take_blow(maxi(e.health - 60, 1), player.global_position, "slug")
				main.speech.say("boone_1", "Boone: There. That's how it's done.", 0.1, 5.0)
				_fight(e, 2.6)
				return
			var quick := 1.15 * Settings.by_difficulty(Settings.WINDUP)
			if _clock > 0.35 and _clock - delta <= 0.35:
				e.play_anim("aim")
				e.state = "aim"
			if _clock < quick - 0.2:
				e._locked = player.global_position + Vector3(0, 1.25, 0)
			if _clock > quick:
				e._shoot()
				_fight(e, 0.9)


func _fight(e: Node, wait: float) -> void:
	_phase = 9
	_hold(e, false)
	e.state = "recover"
	e.timer = wait
	e._special_cd = wait + 0.8
	main.side_jobs.groups["hunt"] = [e]
	e.set_meta("hunting", true)
	e.set_active(true)


func _fly() -> void:
	var tw := create_tween().set_parallel(true)
	tw.tween_property(_crow, "global_position", _crow.global_position + Vector3(9, 11, -14), 3.2).set_ease(Tween.EASE_IN).set_trans(Tween.TRANS_SINE)
	var l := _crow.find_child("WingL", true, false) as Node3D
	var r := _crow.find_child("WingR", true, false) as Node3D
	tw.tween_method(func(t: float) -> void:
		l.rotation.z = sin(t * 26.0) * 0.9 + 0.2
		r.rotation.z = -sin(t * 26.0) * 0.9 - 0.2, 0.0, 3.2, 3.2)
	tw.chain().tween_callback(_crow.queue_free)
