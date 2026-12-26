class_name StreetLife
extends Errand
## The people of Red Hollow who still go out of doors, and what they go out to do. When a shot is
## fired they run in; when the Colt is held on them they say so; when something of Eli's doing has
## changed the town, they have heard. Before trouble the street is empty and a door slams.

## who: the chapters he is out in, where his errand takes him [[place, how he stands, how long], ...],
## how he walks, the door he runs for, and his lines by chapter.
const OUT := {
	"emmett": {"in": [1, 3], "round": [[Vector2(-26.6, -28.6), "sweep", 14.0], [Vector2(-31.6, -29.4), "rail", 9.0], [Vector2(-25.6, -25.6), "sweep", 12.0]],
		"walk": "walk", "speed": 1.1, "home": Vector2(-29.0, -24.4), "carry": "broom",
		"lines": {1: ["I sweep it every morning, and every morning there's ash.", "Horse of yours has more sense than most people. He won't drink from the town trough."],
			3: ["They leave the horses be. I've thought about that a good deal.", "Go easy with the lamp in here. It's all hay."]}},
	"jory": {"in": [1, 3, 6], "round": [[Vector2(-8.4, -13.6), "idle", 6.0], [Vector2(-20.6, 15.2), "idle", 8.0]],
		"walk": "carry", "speed": 0.95, "home": Vector2(-9.4, -18.5), "carry": "crate",
		"lines": {1: ["Pike pays by the crate. I haven't told him they're empty.", "Something was walking on the depot roof last night. It had boots on."],
			3: ["Fourteen upstairs, and every one of them wants soup.", "If you hear a train, you didn't."],
			6: ["Planks for the shutters. Planks for the door. We'll be out of planks before we're out of dead."]}},
	"nell": {"in": [1], "round": [[Vector2(26.2, -12.0), "use", 11.0], [Vector2(28.4, -12.0), "use", 9.0], [Vector2(24.6, -13.2), "idle", 6.0]],
		"walk": "walk", "speed": 1.1, "home": Vector2(23.6, -16.6), "carry": "",
		"lines": {1: ["It'll never dry. I hang it out so there's one thing in this town that looks right.", "That coat wants mending, Mr. Harlan. So do you."]}},
	"dobbs": {"in": [1], "round": [[Vector2(5.6, 19.0), "idle", 7.0], [Vector2(5.8, -14.0), "fold", 10.0]],
		"walk": "push", "speed": 0.8, "home": Vector2(9.0, 9.0), "carry": "hand_cart",
		"lines": {1: ["Coal, nails and one coffin handle. That's the day's trade.", "I was at the smithy when it rang. The anvil answered. I shut up early."]}},
	"odette": {"in": [1, 3], "round": [[Vector2(-9.0, 2.6), "fold", 16.0], [Vector2(-9.2, -3.2), "rail", 12.0]],
		"walk": "walk", "speed": 1.1, "home": Vector2(-9.9, 0.4), "carry": "",
		"lines": {1: ["Ten years I've sung in there. The dead are the first ones to sit and listen.", "If you're going in, wipe your boots. We're not beaten yet."],
			3: ["They took the lights, so I've been singing in the dark. It's not so different.", "Someone out here was humming along last night. He had the harmony."]}},
}
## Once, when it is so: [who, what has to be true, line].
const NEWS := [
	["odette", "watch", "Nobody tried my door last night. I lay awake waiting for it."],
	["emmett", "fair", "I heard about Rudd. I sold him that rope. I've been sick about it for two years."],
	["jory", "hunts", "You got all six of Ruskin's? My ma used to say Kate would come if I didn't eat."],
	["dobbs", "bounties", "Three graves filled in on the hill this morning. I didn't do it. I'd have charged."],
]
const AIMED := {"emmett": "Whoa, now. Whoa.", "jory": "I'm not dead! Look, I'm sweating!", "nell": "Put that down before you hurt the sheets.",
	"dobbs": "Mister, I've got a wife somewhere.", "odette": "Point it at somebody who's dead already, honey."}
const CROWS := [Vector3(-10.2, 0, 3.4), Vector3(-10.2, 0, 4.1), Vector3(-10.2, 0, -5.8), Vector3(10.4, 0, -14.0), Vector3(10.4, 0, -21.4), Vector3(10.4, 0, 1.2)]

var who := {}                # id -> {f, step, wait, scared, said, news, prop}
var _crows: Array = []
var _line: Node3D
var _tick := 0.0
var _shot_at := -100.0
var _clock := 0.0
var _held := 0.0
var _slammed := false


func setup(m: Node) -> void:
	super(m)
	name = "Street life"
	m.player.hero.discharged.connect(func(_s, _d) -> void:
		_shot_at = _clock
		_scatter())
	_dress_yard()
	_line = PropKit.place(self, "washing_line", ground(27.3, -12.6), 0.06, LIFE)
	_line.set_meta("no_auto_collide", true)
	PropKit.place(self, "basket", ground(25.4, -12.0), 0.4, LIFE)


func _dress_yard() -> void:
	var y := Node3D.new()
	y.name = "Livery yard"
	add_child(y)
	FrontierSites.fence_run(y, Vector2(-34.6, -30.4), Vector2(-24.6, -30.4))
	FrontierSites.kit(y, "trough", -33.6, -26.6, PI * 0.5)
	FrontierSites.yard(y, "haystack", -33.2, -28.9, 0.7)
	FrontierSites.yard(y, "saddle_rail", -25.4, -29.6, 0.05)
	PropKit.place(y, "crate", ground(-24.9, -24.6), 0.3, LIFE)
	var board := PropKit.place(y, "wanted_sheet", ground(-25.2, -24.15) + Vector3(0, 1.45, 0.0), PI, LIFE)
	board.set_meta("no_auto_collide", true)


func _process(delta: float) -> void:
	if main == null or not main.game_started:
		return
	_clock += delta
	_sway()
	_tick += delta
	if _tick > 0.35:
		_tick = 0.0
		_who_is_out()
		_birds()
	for id in who:
		_live(id, delta)
	_held_on(delta)


func _sway() -> void:
	if far(_line.global_position) > 45.0:
		return
	for i in 5:
		var c := _line.get_node_or_null("Cloth%d" % (i + 1)) as Node3D
		if c == null:
			c = _line.find_child("Cloth%d" % (i + 1), true, false) as Node3D
		if c:
			c.rotation.x = 0.10 + sin(_clock * 1.3 + i * 0.9) * 0.10 + sin(_clock * 2.9 + i * 2.1) * 0.04


func _who_is_out() -> void:
	var fine: bool = street_safe() and _clock - _shot_at > 35.0
	if not street_safe() and not _slammed and main.chapter == 1 and player.active and far(Vector3(0, 0, 26)) < 12.0:
		_slammed = true            # they have seen him coming, and what is behind him
		sound("door_shut.ogg", Vector3(9.2, 1.4, 11.6), 2.0, 0.9)
		await get_tree().create_timer(0.8, false).timeout
		if is_inside_tree():
			sound("door_shut.ogg", Vector3(-9.4, 1.4, -18.5), 0.0, 1.05)
	for id in OUT:
		var o: Dictionary = OUT[id]
		if not main.chapter in o["in"]:
			continue
		if fine and not who.has(id):
			var at: Vector2 = o.round[0][0]
			if far(_v(at)) < 95.0 and (far(_v(at)) > 14.0 or _clock < 6.0):
				_send_out(id)
		elif not fine and who.has(id) and not who[id].scared:
			_run_in(id)


func _v(p: Vector2) -> Vector3:
	return Vector3(p.x, 0.0, p.y)


func _send_out(id: String) -> void:
	var o: Dictionary = OUT[id]
	var moves := ["idle", "talk", "walk", "jog", "no", o.walk]
	for r in o.round:
		var stand: String = "push" if r[1] == "sweep" else r[1]
		if not stand in moves:
			moves.append(stand)
	var at: Vector2 = o.round[0][0]
	var f := Folk.make(main, id, ground(at.x, at.y), moves)
	f.pace_anim = o.walk if o.walk != "push" else "walk"
	f.speed = o.speed
	var w := {"f": f, "step": 0, "wait": randf_range(3.0, 9.0), "scared": false, "said": 0, "news": false, "prop": null, "going": false}
	who[id] = w
	match o.carry:
		"crate":
			var c := PropKit.make("crate", LIFE)
			c.scale = Vector3.ONE * 0.62
			f.add_child(c)
			c.position = Vector3(0, 0.92, -0.42)
			c.set_meta("no_auto_collide", true)
			w.prop = c
		"broom":
			var b := PropKit.make("broom", LIFE)
			f.add_child(b)
			b.position = Vector3(0.05, 0.02, -0.55)
			b.rotation = Vector3(0.42, 0, 0.10)
			b.set_meta("no_auto_collide", true)
			w.prop = b
		"hand_cart":
			var c := PropKit.make("hand_cart", LIFE)
			f.add_child(c)
			c.position = Vector3(0, 0, -1.25)
			c.set_meta("no_auto_collide", true)
			w.prop = c
	_stand(id)
	spot(f, func() -> String: return "" if talking or w.scared or f.speaking() else "Talk to " + f.title, _chat.bind(id), 2.3, 0.74, Vector3(0, 1.45, 0))


func _stand(id: String) -> void:
	var w: Dictionary = who[id]
	var r: Array = OUT[id].round[w.step]
	w.f.settle("push" if r[1] == "sweep" else r[1])
	if r[1] == "sweep":
		w.f.ap.speed_scale = 0.55


## The next place he has to be.
func _live(id: String, delta: float) -> void:
	var w: Dictionary = who[id]
	var f: Folk = w.f
	if not is_instance_valid(f) or w.scared:
		return
	if w.prop and OUT[id].carry == "broom":
		w.prop.visible = f.rest == "push" and not f.going()
		w.prop.rotation.z = 0.10 + sin(_clock * 2.6) * 0.13
	if f.going() or talking or f.speaking() or far(f.global_position) < 2.6:
		return
	w.wait -= delta
	if w.wait > 0.0:
		return
	var rounds: Array = OUT[id].round
	w.step = (w.step + 1) % rounds.size()
	w.wait = float(rounds[w.step][2]) * randf_range(0.7, 1.4)
	var to: Vector2 = rounds[w.step][0]
	f.walk_to(ground(to.x, to.y), func() -> void:
		f.face(_v(Vector2(to.x, to.y)) + (Vector3(0, 0, -3) if id in ["nell", "emmett"] else Vector3(-signf(to.x) * 3.0, 0, 0)))
		_stand(id))


func _chat(id: String) -> void:
	var w: Dictionary = who[id]
	var f: Folk = w.f
	f.halt()
	w.wait = maxf(w.wait, 7.0)
	f.face(player.global_position)
	for n in NEWS:
		if n[0] == id and not w.news and not Journal.has("news_" + n[1]) and Journal.job(n[1]) >= SideJobs.JOBS[n[1]].steps.size() - 1:
			w.news = true
			Journal.collect("news_" + n[1])
			f.say("%s_news" % id, n[2])
			return
	var lines: Array = OUT[id].lines[main.chapter]
	var k: int = w.said % lines.size()
	w.said += 1
	f.say("%s_%d_%d" % [id, main.chapter, k], lines[k])


## The Colt held on one of them, on purpose, for most of a second.
func _held_on(delta: float) -> void:
	if player.hero.ads < 0.6 or talking:
		_held = 0.0
		return
	for id in who:
		var f: Folk = who[id].f
		if not is_instance_valid(f) or who[id].scared:
			continue
		var to: Vector3 = f.global_position + Vector3(0, 1.2, 0) - player.camera.global_position
		if to.length() < 12.0 and to.normalized().dot(-player.camera.global_basis.z) > 0.99:
			_held += delta
			if _held > 0.7:
				_held = -20.0
				f.halt()
				f.face(player.global_position)
				f.settle("no")
				f.say(id + "_aimed", AIMED[id], false)
				await get_tree().create_timer(3.2, false).timeout
				if is_instance_valid(f) and who.has(id) and not who[id].scared:
					_stand(id)
			return
	_held = minf(_held, 0.0)


func _scatter() -> void:
	for id in who:
		if is_instance_valid(who[id].f) and far(who[id].f.global_position) < 40.0 and not who[id].scared:
			_run_in(id)
	for c in _crows:
		if is_instance_valid(c) and far(c.global_position) < 60.0:
			_fly(c)


## For the nearest door, and it bangs behind them.
func _run_in(id: String) -> void:
	var w: Dictionary = who[id]
	var f: Folk = w.f
	w.scared = true
	if w.prop:
		if OUT[id].carry != "broom":
			var at: Transform3D = w.prop.global_transform       # dropped where he was
			f.remove_child(w.prop)
			add_child(w.prop)
			w.prop.global_transform = at
			var g := ground(at.origin.x, at.origin.z)
			var tw := create_tween()
			tw.tween_property(w.prop, "global_position:y", g.y, 0.28).set_ease(Tween.EASE_IN).set_trans(Tween.TRANS_QUAD)
			var left: Node3D = w.prop
			tw.tween_interval(40.0)
			tw.tween_callback(left.queue_free)
		else:
			w.prop.visible = false
	f.pace_anim = "jog"
	var h: Vector2 = OUT[id].home
	f.walk_to(ground(h.x, h.y), _gone_in.bind(id), 3.9)
	get_tree().create_timer(14.0, false).timeout.connect(func() -> void:
		if who.get(id, {}).get("f") == f:
			_gone_in(id))


func _gone_in(id: String) -> void:
	if not who.has(id):
		return
	var f: Folk = who[id].f
	who.erase(id)
	if not is_instance_valid(f):
		return
	if far(f.global_position) < 40.0:
		sound("door_shut.ogg", f.global_position + Vector3(0, 1.2, 0), -4.0, randf_range(0.92, 1.05))
	for s in main.touch.spots.duplicate():
		if s.at is Folk and s.at == f:
			main.touch.drop(s)
	f.queue_free()


# ------------------------------------------------------------------ the crows

func _birds() -> void:
	if not _crows.is_empty() or main.chapter == 6:
		for c in _crows:
			if is_instance_valid(c) and c.has_meta("sat") and far(c.global_position) < 5.5:
				_fly(c)
		return
	for at in CROWS:
		# Whatever is under him at the edge of the roof is what he sits on.
		var q := PhysicsRayQueryParameters3D.create(at + Vector3(0, 14, 0), at + Vector3(0, 1.5, 0), 1)
		var hit := get_world_3d().direct_space_state.intersect_ray(q)
		if hit.is_empty():
			continue
		var c := PropKit.make("crow", LIFE)
		c.set_meta("no_auto_collide", true)
		add_child(c)
		c.global_position = hit.position
		c.rotation.y = randf() * TAU
		c.set_meta("sat", hit.position)
		_crows.append(c)
	if _crows.is_empty():
		_crows.append(null)


func _fly(c: Node3D) -> void:
	if not c.has_meta("sat"):
		return
	var home: Vector3 = c.get_meta("sat")
	c.remove_meta("sat")
	var away := (home - player.global_position).normalized()
	away.y = 0.0
	var over := home + away * randf_range(26, 40) + Vector3(randf_range(-9, 9), randf_range(12, 18), randf_range(-9, 9))
	c.look_at(Vector3(over.x, c.global_position.y, over.z), Vector3.UP, true)
	if randf() < 0.5:
		sound("crow_caws.wav", home, -6.0, randf_range(0.9, 1.15))
	var l := c.find_child("WingL", true, false) as Node3D
	var r := c.find_child("WingR", true, false) as Node3D
	var flap := func(t: float) -> void:
		var a := sin(t * 24.0) * 0.95 + 0.15
		l.rotation.z = a
		r.rotation.z = -a
	var tw := create_tween()
	tw.tween_property(c, "global_position", over, 4.2).set_ease(Tween.EASE_IN).set_trans(Tween.TRANS_SINE)
	tw.parallel().tween_method(flap, 0.0, 4.2, 4.2)
	tw.tween_callback(c.hide)
	tw.tween_interval(randf_range(45, 80))
	tw.tween_callback(func() -> void:
		c.show()
		c.look_at(Vector3(home.x, c.global_position.y, home.z), Vector3.UP, true))
	tw.tween_property(c, "global_position", home, 4.6).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_SINE)
	tw.parallel().tween_method(flap, 0.0, 4.6, 4.6)
	tw.tween_callback(func() -> void:
		l.rotation.z = 0.0
		r.rotation.z = 0.0
		c.set_meta("sat", home))
