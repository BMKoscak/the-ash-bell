class_name Checkpoint
extends RefCounted
## Where Eli stands in the chapter: `stage()` names the last thing he finished, main saves a
## snapshot whenever that name changes, and `restore()` puts the chapter back to it after a death
## or from "Continue". Nothing is saved mid-wave, so a retry always starts a fight from its top.


static func stage(m: Node) -> String:
	match int(m.chapter):
		1:
			if m.ch1_ride_to_mine: return "ride"
			if m.marshal.dead: return "bell" if m.siege_state >= m.SIEGE_DONE else ("siege%d" % maxi(1, m.siege_state) if m.siege_state > 0 else "chapel")
			return "boss" if m.boss_revealed else ""
		2:
			if m.marshal.dead: return "cage"
			return "boss" if m.boss_revealed else ""
		3:
			if m.marshal.dead: return "crypt"
			if m.boss_revealed: return "boss"
			if m.ch3.hunt: return "hunt"
			if m.ch3.lit.has(true): return "fires" if m.ch3.wave_alive() == 0 else "-"
			return "" if m.ch3.prep_done.is_empty() else "prep%d" % m.ch3.prep_done.size()
		4:
			match m.ch4.stage:
				0: return "" if m.ch4.read.is_empty() else "read%d" % m.ch4.read.size()
				1: return "wave%d" % maxi(0, m.ch4.wave_index)
				2: return "boss"
				3: return "door"
		5:
			match m.ch5.stage:
				0: return "" if m.ch5.taken.is_empty() else "taken%d" % m.ch5.taken.size()
				1: return "hymn"
				2: return "boss" if m.marshal.active else "-"
				3: return "fork"
		6:
			match m.ch6.stage:
				1: return "lamps%d%s" % [m.ch6.lit.count(true), m.ch6.feeder_thrown]
				2: return "ready"
				3: return "wave%d" % maxi(0, m.ch6.wave_index)
				4: return "boss" if m.marshal.active else "-"
				5: return "talk"
			return ""
		7:
			match m.ch7.stage:
				"halt", "board": return ""
				"aboard": return "aboard" if m.player.global_position.z < 64.2 else ""
				"mail": return "mail"
				"diner": return "diner%d" % m.ch7.punched.size()
				"flats": return "flat"
				"boss": return "boss" if m.marshal.active else "-"
				"engine": return "engine"
				"last": return "last"
		8, 9, 10:
			return m.late.checkpoint()
	return "-"


static func snapshot(m: Node, name: String) -> Dictionary:
	var p: Node3D = m.player
	var d := {"chapter": m.chapter, "stage": name, "pos": p.global_position, "yaw": p.rotation.y,
		"health": p.health, "ammo": p.reserve_ammo + p.clip_ammo, "tonics": p.tonics, "caches": m.ammo_cache_taken.duplicate()}
	match int(m.chapter):
		3: d["done"] = m.ch3.prep_done.duplicate(); d["lit"] = Array(m.ch3.lit)
		4: d["done"] = m.ch4.read.duplicate()
		5: d["done"] = m.ch5.taken.duplicate()
		6: d["feeder"] = m.ch6.feeder_thrown; d["lit"] = Array(m.ch6.lit); d["ward"] = m.ch6.sandoval.health
		7: d["done"] = m.ch7.punched.duplicate()
		8, 9, 10: d["done"] = m.late.done_list()
	return d


## Called at the end of _start_game, with the level built and Eli standing at the chapter's start.
static func restore(m: Node, d: Dictionary) -> void:
	var p: Node3D = m.player
	var st := String(d.stage)
	var at: Vector3 = d.pos
	if m.chapter == 5 and (st.begins_with("taken") or st == "hymn"):
		at = m._ground_at(Chapter5.START)   # the patrols are back on the street, so not among them
	p.global_position = at + Vector3(0, 0.05, 0)
	p.reset_view()
	p.rotation.y = d.yaw
	# Enough to fight with, never more than he had worked for otherwise.
	p.health = maxi(60, int(d.health))
	p.health_changed.emit(p.health, p.MAX_HEALTH)
	p.reserve_ammo = maxi(18, int(d.ammo) - int(p.clip_ammo))
	p.ammo_changed.emit(p.clip_ammo, p.reserve_ammo)
	p.tonics = maxi(1, int(d.tonics))
	p.tonics_changed.emit(p.tonics, 0.0)
	var caches: Array = d.get("caches", [])
	for i in mini(caches.size(), m.ammo_cache_taken.size()):
		if caches[i] and not m.ammo_cache_taken[i]:
			m._hide_ammo(i)
	match int(m.chapter):
		1:
			if st == "boss":
				_wake_boss(m)
			else:
				m.marshal.lie_dead()
				m.boss_revealed = true
				if st == "chapel":
					m.siege_state = 0
					m._set_objective("Reach the chapel and ring the Ash Bell", false)
				elif st == "bell":
					m.siege_state = m.SIEGE_DONE
					m._set_objective("Ring the Ash Bell", false)
				elif st == "ride":
					m.siege_state = m.SIEGE_DONE
					m.ch1_ride_to_mine = true
					m._set_objective("Ride north-east to the Tolland Silver Mine", false)
				else:
					m.siege_state = int(st.trim_prefix("siege"))
					m._set_music_track(m.SIEGE_MUSIC_PATH, m.MARSHAL_MUSIC_PATH)
					m._set_objective("Hold the chapel: the dead are coming for the bell (%d/3)" % m.siege_state, false)
					_later(m, 3.0, func(): m._spawn_siege_wave(m.siege_state))
		2:
			if st == "boss":
				_wake_boss(m)
			else:
				m.marshal.lie_dead()
				m.boss_revealed = true
				m._set_objective("Reach the lift cage and free Mara", false)
		3:
			for id in d.done:
				if not m.ch3.prep_done.has(id):
					m.ch3.prep_done[id] = true
					if m.ch3._prep_nodes.has(id):
						m.ch3._prep_nodes[id].queue_free()
						m.ch3._prep_nodes.erase(id)
			for i in 3:
				if d.lit[i]:
					m.ch3.light_fire(i, true)
			if st in ["hunt", "boss", "crypt"]:
				m.ch3.fires_done = true
				m.ch3.hunt = true
			if st == "boss":
				_wake_boss(m)
			elif st == "crypt":
				m.marshal.lie_dead()
				m.boss_revealed = true
			m._set_objective(m.ch3.objective_text(), false)
		4:
			for id in d.done:
				m.ch4.forget_marker(id)
			if not st.begins_with("read"):
				m.ch4.candles_now()
				if st.begins_with("wave"):
					m.ch4.stage = 1
					_later(m, 3.0, func(): m.ch4._start_wave(int(st.trim_prefix("wave"))))
				elif st == "boss":
					m.ch4._deacon_steps_out()
				else:
					m.marshal.global_position = m._ground_at(Chapter4.CHAPEL_DOOR + Vector3(2.5, 0, 6.0))
					m.marshal.visible = true
					m.marshal.lie_dead()
					m.ch4.stage = 3
			m._set_objective(m.ch4.objective_text(), false)
		5:
			for id in d.done:
				m.ch5.hide_item(id)
			if st in ["boss", "fork"]:
				for patrol in m.ch5.patrol:
					if is_instance_valid(patrol.e):
						patrol.e.queue_free()
				m.ch5.patrol.clear()
			if st == "hymn":
				m.ch5.stage = 1
			elif st == "boss":
				m.ch5.stage = 2
				_wake_boss(m, m.CHOIR_MUSIC_PATH)
			elif st == "fork":
				m.marshal.lie_dead()
				m.ch5.stage = 3
			m._set_objective(m.ch5.objective_text(), false)
		6:
			if d.feeder:
				m.ch6.feeder_thrown = true
			m.ch6.sandoval.health = maxi(110, int(d.ward))
			for i in 3:
				if d.lit[i]:
					m.ch6.light_lamp(i)
			if st.begins_with("lamps"):
				m.ch6.stage = 1
			elif st == "ready":
				m.ch6.stage = 2
			elif st.begins_with("wave"):
				# Held on a paused stage until the wave is really out, so an empty street isn't a win.
				var n := int(st.trim_prefix("wave"))
				m.ch6.wave_index = n
				m._set_music_track(m.SIEGE_MUSIC_PATH, m.MARSHAL_MUSIC_PATH)
				m.ch6.stage = 3
				m.ch6._wave_pause = 60.0
				_later(m, 3.0, func(): m.ch6._start_wave(n))
			elif st == "boss":
				m.ch6.stage = 4
				m.marshal.visible = true
				_wake_boss(m, m.CONFESSION_MUSIC_PATH)
			else:
				m.marshal.global_position = m._ground_at(Vector3(1.5, 0, 0))
				m.marshal.visible = true
				m.marshal.lie_dead()
				m.ch6.stage = 5
			m._set_objective(m.ch6.objective_text(), false)
		7:
			m.ch7.resume("diner" if st.begins_with("diner") else st, d.done)
			m._set_objective(m.ch7.objective_text(), false)
		8, 9, 10:
			m.late.resume(st, d.done)
			m._set_objective(m.late.objective_text(), false)


static func _wake_boss(m: Node, music := "") -> void:
	m.boss_revealed = true
	m.combat_music_started = true
	m.marshal.set("scripted", false)
	m._set_music_track(music if music != "" else (m.FOREMAN_MUSIC_PATH if m.chapter == 2 else m.MARSHAL_MUSIC_PATH), m.TOWN_MUSIC_PATH)
	_later(m, 1.5, func(): m.marshal.set_active(true))


static func _later(m: Node, seconds: float, what: Callable) -> void:
	m.get_tree().create_timer(seconds, false).timeout.connect(func() -> void:
		if is_instance_valid(m) and m.game_started:
			what.call())
