extends RefCounted
## The shots 3.1 adds. "go" sets the scene before the camera rolls; an event "do" is a call. r is the recorder.

static func gun(r, kinds: Array) -> void:
	var h = r.p.hero
	for i in 6:
		h.chambers[i] = h.LIVE
		h.loads[i] = "belt"
	for i in kinds.size():
		h.loads[posmod(h._chamber_at(0.0) - i, 6)] = kinds[i]
	h._update_rounds()

static func dressed() -> void:
	Journal.engraved = "E HARLAN"
	for k in {"finish": "case", "stock": "ivory", "engraving": "scrolls", "charm": "feather", "barrel": "cavalry"}.keys():
		var v: String = {"finish": "case", "stock": "ivory", "engraving": "scrolls", "charm": "feather", "barrel": "cavalry"}[k]
		ColtKit.give(k, v)
		ColtKit.fit(k, v)

static func foes(r, at: Array, on := true, hp := 0) -> Array:
	var out := []
	for i in at.size():
		var e = r.m._make_husk(r.m._ground_at(at[i]), 700 + i)
		e.set_active(on)
		if hp > 0: e.health = hp
		out.append(e)
	return out

static func spot(r, words: String) -> Dictionary:
	for s in r.m.touch.spots:
		var w: String = s.words.call() if s.words is Callable else s.words
		if w.to_lower().contains(words): return s
	return {}

static func box(r, id: String) -> Dictionary:
	for s in r.m.touch.spots:
		var a: Array = s.act.get_bound_arguments()
		if not a.is_empty() and a[0] is Dictionary and a[0].has("box") and String(a[0].box.id).contains(id): return {"s": s, "n": a[0].box.node}
	return {}

static func stand(r, at: Vector3, look: Vector3) -> void:
	r.p.global_position = at
	r.p.velocity = Vector3.ZERO
	r.shot.aim_at = look
	r.snap(look)

static func shots() -> Dictionary:
	var gone := Vector3(30, 0, 30)
	var tap := func(r): r.tap("interact")
	var on := func(r): Input.action_press("move_forward")
	var off := func(r): Input.action_release("move_forward")
	return {
		"x_mine_mouth": {"ch": 1, "len": 8.0, "husks": "hide", "bait": gone,
			"cam": [[0.0, "node+4.6,1.1,15.0", "node+0,2.0,0", 40.0], [8.0, "node+1.2,1.5,7.5", "node+0,1.8,-2", 38.0]],
			"go": func(r): r.node = r.m.level_root.find_child("Tolland adit", true, false)},
		"x_mount": {"ch": 1, "len": 6.0, "husks": "hide", "fp": true, "bait": Vector3(98, 0, -2), "settle": 3.0,
			"go": func(r):
				dressed()
				var h = r.m.horse
				h.global_position = r.m._ground_at(Vector3(100, 0, -6)) + Vector3(0, 0.05, 0)
				h.look_at(h.global_position + Vector3(58, 0, -14), Vector3.UP)
				stand(r, h.global_transform * Vector3(-1.75, 0.05, 1.2), h.global_transform * Vector3(0.0, 1.35, -0.6)),
			"ev": [[0.5, "do", func(r): r.m._mount_up()], [2.0, "do", func(r): r.shot.aim_at = r.p.camera.global_position + Vector3(58, -1.0, -14)], [2.2, "do", on], [2.6, "do", func(r): Input.action_press("sprint")]]},
		"x_gallop": {"ch": 1, "len": 6.0, "husks": "hide", "bait": gone,
			"cam": [[0.0, "rider+-2.3,0.75,4.6", "rider+0,1.55,0.2", 40.0], [6.0, "rider+-3.6,1.2,1.4", "rider+0,1.7,0.2", 36.0]],
			"ev": [[0.0, "rider", Vector3(60, 0, 90), Vector3(20, 0, 132), 5.4]]},
		"x_door": {"ch": 1, "len": 4.0, "husks": "hide", "fp": true, "bait": Vector3(0, 0, 10), "settle": 3.0,
			"go": func(r):
				var s := spot(r, "open the door")
				var at: Vector3 = r.m.touch.where(s)
				var room: Node3D = r.m.rooms[2]
				var way: Vector3 = room.global_basis.z
				stand(r, Vector3(at.x, 0.3, at.z) + way * 1.5, Vector3(at.x, 1.35, at.z) - way * 9.0),
			"ev": [[0.1, "do", tap], [0.75, "do", on], [1.9, "do", off]]},
		"x_loot": {"ch": 1, "len": 4.0, "husks": "hide", "fp": true, "bait": Vector3(0, 0, 10), "settle": 3.0,
			"go": func(r):
				var b := box(r, "saloon_till")
				if b.is_empty(): b = box(r, "depot_trunk")
				var at: Vector3 = r.m.touch.where(b.s)
				stand(r, Vector3(at.x, 0.42, at.z) + b.n.global_basis.z * 0.62 - b.n.global_basis.x * 0.12, at + Vector3(0, -0.02, 0)),
			"ev": [[0.0, "do", tap]]},
		"x_street": {"ch": 1, "len": 5.0, "husks": "hide", "bait": Vector3(0, 0, 6), "settle": 9.0,
			"cam": [[0.0, "folk+2.5,1.4,1.3", "folk+0,1.3,0", 38.0], [5.0, "folk+1.9,1.45,0.7", "folk+0,1.42,0", 32.0]],
			"go": func(r):
				r.m.marshal.dead = true
				r.m.siege_state = 4
				r.folk = func():
					if not r.m.street.who.has("odette"): return null
					r.m.street.who.odette.wait = 99.0
					return r.m.street.who.odette.f},
		"x_dog": {"ch": 1, "len": 5.0, "husks": "hide", "fp": true, "bait": Vector3(0, 0, 10), "settle": 3.0,
			"go": func(r):
				var d: Node3D = r.get_tree().get_nodes_in_group("dog")[0]
				var at: Vector3 = r.m._ground_at(Vector3(1.5, 0, 14)) + Vector3(0, 0.03, 0)
				stand(r, at + Vector3(0, 0.1, 1.25), at + Vector3(0, 0.5, 0))
				r.shot.aim_fn = func():
					if d.state != "petted":
						d.state = "sit"
						d._t = 0.0
						d.global_position = at
						d.rotation = Vector3.ZERO
					return at + Vector3(0, 0.5, 0),
			"ev": [[0.0, "do", tap]]},
		"x_bench": {"ch": 1, "len": 6.5, "husks": "hide", "bait": gone, "free": true, "settle": 3.0,
			"go": func(r):
				r.m._bench.open(true)
				r.m._bench.look_at_slot("finish"),
			"ev": [[0.6, "part", "finish", "case"], [1.2, "part", "finish", "nickel"], [1.8, "part", "finish", "gold"], [2.4, "part", "barrel", "octagon"], [3.0, "part", "stock", "pearl"],
				[3.6, "part", "engraving", "bells"], [4.2, "part", "wrap", "rosary"], [4.8, "part", "charm", "star"]]},
		"x_range": {"ch": 1, "len": 5.0, "husks": "hide", "fp": true, "bait": Vector3(31.7, 0, 9.4), "settle": 2.5, "aim_at": Vector3(34, 1.2, 9.4),
			"go": func(r):
				dressed()
				r.shot.aim_fn = func():
					var b: Array = r.m.shooting_range._bottles.filter(func(x): return is_instance_valid(x) and not x.is_queued_for_deletion())
					return b[0].global_position + Vector3(0, 0.14, 0) if not b.is_empty() else Vector3(34, 1.2, 9.4)
				r.m.shooting_range._set_bottles(true),
			"ev": [[0.7, "fire"], [1.2, "fire"], [1.7, "fire"], [2.2, "fire"]]},
		"x_wheel": {"ch": 1, "len": 5.0, "husks": "hide", "fp": true, "bait": Vector3(0, 0, 26), "aim_at": Vector3(0, 1.4, 0),
			"go": func(r): Journal.rounds = {"silver": 9, "salt": 9, "powder": 9},
			"ev": [[0.3, "do", func(r): r.p._open_wheel()], [0.7, "do", func(r): r.p.wheel.lean(Vector2(60, 0))], [1.1, "do", func(r): r.p.wheel.lean(Vector2(-60, 60))], [1.4, "do", func(r): r.p.wheel.close(true)]]},
		"x_bounty": {"ch": 3, "len": 5.0, "husks": "hide", "fp": true, "bait": Vector3(0, 0, 10), "settle": 4.0,
			"go": func(r):
				var b = r.m.bounties
				var i := 0
				for k in b.HUNTS.size():
					if b.HUNTS[k].id == "loomis": i = k
				Journal.set_job("hunts", i * 2 + 1)
				var c: Vector3 = b._v3(b.HUNTS[i].at)
				stand(r, r.m._ground_at(c + Vector3(3, 0, 10)) + Vector3(0, 0.1, 0), c + Vector3(0, 1.4, 0))
				r.shot.aim_fn = func():
					for e in b._who:
						if is_instance_valid(e) and not e.dead: return e.global_position + Vector3(0, 1.3, 0)
					return c + Vector3(0, 1.4, 0),
			"ev": [[1.2, "fire"], [1.9, "fire"]]},
		"x_camp": {"ch": 1, "len": 6.0, "husks": "hide", "fp": true, "bait": Vector3(0, 0, 10), "settle": 3.0,
			"go": func(r):
				var c: Vector2 = Frontier.SITES.harlan_homestead.pos + Vector2(4.0, 2.0)
				var s: Vector2 = c + Vector2(cos(2.6), sin(2.6)) * 1.75
				var seat := Vector3(s.x, Frontier.height(s.x, s.y) + 0.42, s.y)
				var fire := Vector3(c.x, Frontier.height(c.x, c.y) + 0.3, c.y)
				stand(r, r.m._ground_at(fire.lerp(seat, 0.6)) + Vector3(0, 0.05, 0), fire)
				r.p.body.sit(seat, fire - seat)},
		"x_silver": {"ch": 1, "len": 5.0, "husks": "hide", "fp": true, "bait": Vector3(0, 0, 26), "aim_at": Vector3(0, 1.25, 12),
			"go": func(r):
				gun(r, ["silver", "silver", "silver"])
				foes(r, [Vector3(0, 0, 18.5), Vector3(0.1, 0, 17.0), Vector3(-0.1, 0, 15.5), Vector3(1.6, 0, 14), Vector3(-1.8, 0, 13)]),
			"ev": [[1.1, "fire"], [2.1, "fire"], [2.8, "fire"]]},
		"x_powder": {"ch": 3, "len": 5.0, "husks": "hide", "fp": true, "bait": Vector3(0, 0, 14), "aim_at": Vector3(0, 0.9, 3),
			"go": func(r):
				gun(r, ["powder", "powder", "powder"])
				foes(r, [Vector3(0, 0, 4.5), Vector3(1.0, 0, 4.0), Vector3(-1.0, 0, 4.1), Vector3(0.4, 0, 2.9), Vector3(-0.6, 0, 2.6), Vector3(2.4, 0, -1), Vector3(1.6, 0, -2)]),
			"ev": [[1.2, "fire"], [2.4, "fire"]]},
		"x_salt": {"ch": 1, "len": 5.0, "husks": "hide", "fp": true, "bait": Vector3(0, 0, 24),
			"go": func(r):
				gun(r, ["salt", "salt", "belt"])
				foes(r, [Vector3(0.2, 0, 15.5), Vector3(1.6, 0, 13.5)]),
			"ev": [[1.1, "fire"], [2.0, "fire"], [2.9, "fire"]]},
		"x_horse_fight": {"ch": 1, "len": 6.0, "husks": "hide", "fp": true, "bait": Vector3(98, 0, -2), "ride": true, "aim_at": Vector3(400, 26, -80),
			"go": func(r):
				dressed()
				foes(r, [Vector3(113, 0, -3.4), Vector3(119, 0, -9.6), Vector3(126, 0, -6.4), Vector3(132, 0, -12.8), Vector3(139, 0, -9.4), Vector3(147, 0, -16.4), Vector3(155, 0, -13.2)], true, 30),
			"ev": [[0.0, "ride"], [1.5, "fire"], [2.4, "fire"], [3.3, "fire"], [4.1, "fire"], [4.9, "fire"]]},
		"x_train_climb": {"ch": 7, "len": 5.0, "husks": "hide", "fp": true, "bait": Vector3(2.7, 0, 65.0), "settle": 3.0, "aim_at": Vector3(-1.5, 1.4, 65.0),
			"go": func(r):
				r.m.ch7._calling = true
				r.m.ch7.stage = "show"
				r.m.ch7.train.position.z = 0.0,
			"ev": [[0.3, "do", func(r): r.p.body.board(Vector3(1.12, 1.12, 65.42), Vector3(1.42, 0.02, 65.02), Vector3(0.1, 0.05, 65.0))], [1.9, "do", func(r): r.shot.aim_at = Vector3(0, 1.5, 40)]]},
		"x_vault": {"ch": 2, "len": 5.0, "husks": "hide", "fp": true, "bait": Vector3(0, 0, 15), "settle": 2.0, "aim_at": Vector3(0, 1.0, 2),
			"go": func(r):
				for x in [-0.95, 0.0, 0.95]:
					var c: Node3D = SetDressing.place(r.m.level_root, "wooden_crate_02", Vector3(x, 0, 11.6), 0.0, 1.0, true)
					r.fit(c, 0.95)
				r.p.health = 9999
				foes(r, [Vector3(0.4, 0, 3.6), Vector3(-1.1, 0, 1.0)], false),
			"ev": [[0.0, "do", on], [0.45, "vault", Vector3(0, 0.95, 12.0), Vector3(0, 0.05, 10.4)], [1.3, "do", off], [1.7, "fire"], [2.2, "fire"]]},
		"x_ash": {"ch": 3, "len": 4.0, "husks": "hide", "bait": Vector3(0.2, 0, 11), "settle": 2.0,
			"cam": [[0.0, "foe+1.3,0.9,-2.2", "foe+0,1.15,0", 44.0], [1.5, "foe+1.2,0.8,-2.1", "foe+0,1.0,0", 44.0], [2.6, "foe+1.0,0.7,-2.0", "foe+0,0.35,0", 42.0]],
			"go": func(r):
				r.foe = foes(r, [Vector3(0, 0, 3.0)], false)[0]
				r.foe.rotation.y = PI,
			"ev": [[0.9, "do", func(r): r.foe.take_damage(45)], [1.35, "do", func(r): r.foe.take_damage(400)]]},
		"x_campfire": {"ch": 3, "len": 9.0, "husks": "hide", "bait": gone, "settle": 2.5,
			"cam": [[0.0, "seat+2.3,0.9,2.2", "seat+0,0.95,0.2", 36.0], [9.0, "seat+1.5,1.0,1.9", "seat+0,1.0,0.1", 30.0]],
			"go": func(r):
				var c: Vector2 = Frontier.SITES.harlan_homestead.pos + Vector2(4.0, 2.0)
				var s: Vector2 = c + Vector2(cos(2.6), sin(2.6)) * 1.22
				r.sit_eli(Vector3(s.x, Frontier.height(s.x, s.y), s.y), Vector3(c.x, 0, c.y))},
		"x_mount_fight": {"ch": 1, "len": 5.0, "husks": "hide", "fp": true, "bait": Vector3(98, 0, -2), "ride": true, "aim_at": Vector3(400, 10, -80), "settle": 2.0,
			"go": func(r):
				var h = r.m.horse
				h.global_position = r.m._ground_at(Vector3(100, 0, -6)) + Vector3(0, 0.05, 0)
				h.look_at(h.global_position + Vector3(58, 0, -14), Vector3.UP)
				stand(r, h.global_transform * Vector3(-1.5, 0.05, 0.4), h.global_transform * Vector3(0.4, 1.35, -1.4))
				foes(r, [Vector3(112, 0, -6), Vector3(113, 0, -11.5), Vector3(119, 0, -9), Vector3(126, 0, -15)], true, 30),
			"ev": [[0.0, "do", func(r): r.m._mount_up()], [1.5, "do", on], [1.75, "fire"], [2.3, "fire"], [2.9, "fire"]]},
		"x_ladder": {"ch": 1, "len": 4.0, "husks": "hide", "fp": true, "bait": Vector3(0, 0, 10), "settle": 2.5,
			"go": func(r):
				var n: Node3D = r.m.climbs.tower
				stand(r, r.m._ground_at(n.global_transform * Vector3(0.1, 0, 3.9)) + Vector3(0, 0.05, 0), n.global_transform * Vector3(0, 1.6, 2.66)),
			"ev": [[0.0, "do", tap], [0.5, "do", on]]},
		"x_jump": {"ch": 1, "len": 5.0, "husks": "hide", "fp": true, "bait": Vector3(98, 0, -2), "ride": true, "aim_at": Vector3(400, 10, -80),
			"go": func(r): foes(r, [Vector3(122, 0, -5.5), Vector3(128, 0, -13)], true, 30),
			"ev": [[0.0, "ride"], [0.6, "key", KEY_SPACE, true], [0.85, "key", KEY_SPACE, false], [1.25, "fire"]]},
		"x_last_shot": {"ch": 3, "len": 4.0, "husks": "hide", "fp": true, "bait": Vector3(0.2, 0, 13), "settle": 2.0,
			"go": func(r):
				dressed()
				foes(r, [Vector3(0.0, 0, 6.5), Vector3(1.9, 0, 4.0), Vector3(-1.4, 0, 1.0)], true, 1),
			"ev": [[0.42, "fire"], [1.045, "fire"], [1.67, "fire"]]},
	}
