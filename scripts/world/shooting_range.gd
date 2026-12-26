class_name ShootingRange
extends Node3D
## Wren's range, on the open ground behind her shop. Three courses chalked on three slates, targets
## that fall and get up again, and every part on her bench to try before it is paid for. Powder and
## lead on the firing line are on her account: what Eli walked in with, he walks out with.

const KIT := "res://assets/models/frontier/range.glb"
const LINE := Vector3(25.2, 0, 12.0)       # the middle of the counter; targets lie to the east
const HAND := preload("res://assets/fonts/Rye-Regular.ttf")
## Course, how it is done, gold / silver / bronze, and whether a small number is the good one.
const COURSES := {
	"bottles": {"name": "Bottles", "how": "Eight on the rail. Fastest to clear it.", "marks": [7.0, 11.0, 17.0], "unit": "s", "low": true},
	"plates": {"name": "The quick", "how": "They stand up, they don't stay up. Two for the head.", "marks": [20, 15, 9], "unit": "", "low": false},
	"runner": {"name": "Runner", "how": "Half a minute at a moving man. Three for the gong.", "marks": [24, 17, 10], "unit": "", "low": false},
}
const PAY := [4, 2, 1]                     # silver for gold, silver and bronze, once each

var main: Node
var course := ""
var score := 0.0
var on_line := false
var _t := 0.0
var _plates: Array = []
var _runner := {}
var _gong: Node3D
var _gong_v := 0.0
var _bottles: Array = []
var _slates := {}
var _up_next := 0.0
var _left := 0
var _kept := {}
var _rng := RandomNumberGenerator.new()


func setup(m: Node) -> void:
	main = m
	name = "Wren's range"
	set_meta("no_auto_collide", true)
	_rng.seed = 7
	var g := func(x: float, z: float) -> Vector3: return Vector3(x, Realism.height_at(x, z), z)
	_solid(PropKit.place(self, "stall", g.call(LINE.x, LINE.z), PI * 0.5, KIT), [
		[Vector3(4.5, 0.9, 0.66), Vector3(0, 0.45, 0.0)], [Vector3(0.12, 2.5, 0.12), Vector3(-2.35, 1.25, 0.45)], [Vector3(0.12, 2.5, 0.12), Vector3(2.35, 1.25, 0.45)],
		[Vector3(0.12, 2.6, 0.12), Vector3(-2.35, 1.3, -1.75)], [Vector3(0.12, 2.6, 0.12), Vector3(2.35, 1.3, -1.75)]])
	for z in [7.6, 12.0, 16.4]:
		_solid(PropKit.place(self, "butt", g.call(53.5, z), -PI * 0.5, KIT), [[Vector3(4.3, 1.75, 0.5), Vector3(0, 0.87, 0.0)], [Vector3(4.0, 1.0, 1.6), Vector3(0, 0.5, -1.0)]])
	_solid(PropKit.place(self, "bottle_rail", g.call(34.0, 9.4), -PI * 0.5, KIT), [[Vector3(4.0, 0.1, 0.17), Vector3(0, 0.97, 0)]])
	var spots := [Vector2(38.0, 13.2), Vector2(41.5, 15.6), Vector2(43.0, 11.4), Vector2(46.5, 8.4), Vector2(47.5, 14.0), Vector2(50.0, 10.6)]
	for s in spots:
		_plates.append(_plate(PropKit.place(self, "plate_husk", g.call(s.x, s.y), -PI * 0.5, KIT)))
	for k in 2:
		PropKit.place(self, "runner_rail", g.call(44.6, 9.6 + k * 4.9), PI * 0.5, KIT)
	_runner = _plate(PropKit.place(self, "plate_runner", g.call(44.6, 12.0), -PI * 0.5, KIT))
	_gong = PropKit.place(self, "gong", g.call(51.2, 13.0), -PI * 0.5, KIT)
	var gb := _target(_gong.find_child("Swing*", true, false), Vector3(0.55, 0.55, 0.04), Vector3(0, -0.74, 0))
	gb.set_meta("on_shot", func(_at: Vector3) -> void: _hit_gong())
	var i := 0
	for id in COURSES:
		var sl := PropKit.place(self, "slate", g.call(21.6 + i * 1.35, 8.35), 0.0, KIT)
		sl.rotation.y = 0.0
		_solid(sl, [[Vector3(1.0, 1.9, 0.5), Vector3(0, 0.95, -0.1)]])
		_slates[id] = _chalk(sl, id)
		main.touch.add(sl.global_position + Vector3(0, 1.28, 0), _slate_words.bind(id), start.bind(id), 2.4, 0.86)
		i += 1
	main.touch.add(LINE + Vector3(0.0, 1.0, 0.0), func() -> String: return "Try Wren's parts on the Colt" if course == "" and not _trouble() else "", _try_parts, 1.9, 0.72)
	_sign(g.call(11.4, 6.6))
	for f in [Vector2(36.2, 6.4), Vector2(36.2, 17.4), Vector2(48.6, 5.8), Vector2(48.6, 17.6)]:
		NightTown._fire_barrel(main, self, g.call(f.x, f.y))
		# Four more lights throwing shadows across open ground cost a good deal and show very little.
		(get_child(-1).find_child("Barrel fire", true, false) as OmniLight3D).shadow_enabled = false
	for z in [10.6, 13.4]:
		var lamp := OmniLight3D.new()
		lamp.position = g.call(24.8, z) + Vector3(0, 2.25, 0)
		lamp.light_color = Color(1.0, 0.70, 0.40)
		lamp.light_energy = 1.1
		lamp.omni_range = 6.5
		lamp.distance_fade_enabled = true
		lamp.distance_fade_begin = 38.0
		add_child(lamp)
		PropKit.place(self, "wheel_lamp", lamp.position + Vector3(0, 0.34, 0), 0.0, Interiors.KIT).scale = Vector3.ONE * 0.45
	_set_bottles(false)
	for p in _plates:
		_drop(p, true)
	_drop(_runner, true)


## Boxes to walk into and to stop a bullet, in the prop's own space.
func _solid(prop: Node3D, boxes: Array) -> void:
	var b := StaticBody3D.new()
	b.name = "Range timber"
	prop.add_child(b)
	for x in boxes:
		var cs := CollisionShape3D.new()
		var sh := BoxShape3D.new()
		sh.size = x[0]
		cs.shape = sh
		cs.position = x[1]
		b.add_child(cs)


func _target(on: Node3D, size: Vector3, at: Vector3) -> StaticBody3D:
	var b := StaticBody3D.new()
	b.name = "Iron target"
	b.add_to_group("shootable")
	on.add_child(b)
	var cs := CollisionShape3D.new()
	var sh := BoxShape3D.new()
	sh.size = size
	cs.shape = sh
	cs.position = at
	b.add_child(cs)
	return b


func _plate(prop: Node3D) -> Dictionary:
	var hinge := prop.find_child("PlateSwing*", true, false) as Node3D
	var p := {"prop": prop, "hinge": hinge, "up": true, "since": 0.0, "head": 0.0}
	var body := _target(hinge, Vector3(0.46, 1.28, 0.03), Vector3(0, 0.64, 0))
	var cs := CollisionShape3D.new()
	var sh := BoxShape3D.new()
	sh.size = Vector3(0.24, 0.42, 0.03)
	cs.shape = sh
	cs.position = Vector3(0, 1.49, 0)
	body.add_child(cs)
	p.body = body
	body.set_meta("on_shot", func(at: Vector3) -> void: _hit_plate(p, at))
	return p


func _hit_plate(p: Dictionary, at: Vector3) -> void:
	if not p.up:
		return
	var head: bool = (p.hinge as Node3D).to_local(at).y > 1.29
	_ring(p.prop.global_position + Vector3(0, 1.0, 0), 1.15 if head else 0.92)
	_drop(p)
	if course != "":
		_points(2.0 if head else 1.0, head)
	if course == "":            # shot at for the pleasure of it: it gets up again
		get_tree().create_timer(2.2, false).timeout.connect(func() -> void:
			if course == "" and is_instance_valid(self):
				_raise(p))
	elif course == "runner":
		p.back = 1.1


func _points(n: float, head := false) -> void:
	score += n
	main.hud.hit_marker(true, head)
	main.hud.show_message("%s  ·  %d" % [COURSES[course].name, int(score)], 1.2)


func _hit_gong() -> void:
	_gong_v += 4.2
	_ring(_gong.global_position + Vector3(0, 1.2, 0), 0.55, 3.0)
	if course == "runner":
		_points(3.0)


func _ring(at: Vector3, pitch: float, db := 0.0) -> void:
	var f := "res://audio/sfx/plate_ring.ogg"
	main.play_sfx_at(load(f if ResourceLoader.exists(f) else "res://audio/sfx/parry_clang.wav"), at, db, pitch * _rng.randf_range(0.97, 1.03), 14.0)


func _drop(p: Dictionary, quiet := false) -> void:
	p.up = false
	var tw := create_tween()
	tw.tween_property(p.hinge, "rotation:x", -PI * 0.47, 0.01 if quiet else 0.20).set_ease(Tween.EASE_IN).set_trans(Tween.TRANS_QUAD)
	if not quiet:
		tw.tween_property(p.hinge, "rotation:x", -PI * 0.44, 0.07)
		tw.tween_property(p.hinge, "rotation:x", -PI * 0.47, 0.07)


func _raise(p: Dictionary) -> void:
	p.up = true
	p.since = 0.0
	var tw := create_tween()
	tw.tween_property(p.hinge, "rotation:x", 0.0, 0.16).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_BACK)


func _set_bottles(up: bool) -> void:
	for b in _bottles:
		if is_instance_valid(b):
			b.queue_free()
	_bottles = []
	if not up:
		return
	for k in 8:
		var at := Vector3(34.0 + _rng.randf_range(-0.04, 0.04), 0, 9.4 - 1.75 + k * 0.5 + _rng.randf_range(-0.07, 0.07))
		var b := PropKit.place(self, "bottle", Vector3(at.x, Realism.height_at(34.0, 9.4) + 1.02, at.z), _rng.randf() * TAU, KIT)
		var body := _target(b, Vector3(0.10, 0.30, 0.10), Vector3(0, 0.15, 0))
		body.set_meta("on_shot", func(_p: Vector3) -> void: _smash(b))
		_bottles.append(b)


func _smash(b: Node3D) -> void:
	if not is_instance_valid(b) or b.is_queued_for_deletion():
		return
	var at := b.global_position
	_bottles.erase(b)
	b.queue_free()
	shatter(main.level_root, at, main)
	if course == "bottles":
		main.hud.hit_marker(true, false)
		if _bottles.is_empty():
			_finish()


## A bottle coming to pieces: shards that fall, bounce and lie there a while.
static func shatter(parent: Node, at: Vector3, m: Node) -> void:
	m.play_sfx_at(load("res://audio/sfx/flask_burst.ogg"), at, -2.0, randf_range(1.1, 1.3), 10.0)
	for k in 9:
		var r := RigidBody3D.new()
		r.mass = 0.02
		r.collision_layer = 0
		r.collision_mask = 1
		var cs := CollisionShape3D.new()
		var sh := BoxShape3D.new()
		sh.size = Vector3(0.03, 0.006, 0.03)
		cs.shape = sh
		r.add_child(cs)
		r.add_child(PropKit.make("shard_" + ["a", "b", "c"][k % 3], KIT))
		parent.add_child(r)
		r.global_position = at + Vector3(randf_range(-0.03, 0.03), 0.04 + k * 0.022, randf_range(-0.03, 0.03))
		r.linear_velocity = Vector3(randf_range(0.3, 2.6), randf_range(0.4, 2.6), randf_range(-1.6, 1.6))
		r.angular_velocity = Vector3(randf_range(-20, 20), randf_range(-20, 20), randf_range(-20, 20))
		m.get_tree().create_timer(9.0 + randf() * 3.0, false).timeout.connect(func() -> void:
			if is_instance_valid(r):
				r.queue_free())


# ------------------------------------------------------------------ the courses

func _slate_words(id: String) -> String:
	return "" if course != "" or _trouble() else "Shoot: %s" % COURSES[id].name


## Nobody plays at bottles with the dead in the street.
func _trouble() -> bool:
	return get_tree().get_nodes_in_group("enemy").any(func(e): return not e.dead and e.active and e.visible and e.global_position.distance_to(main.player.global_position) < 60.0)


func start(id: String) -> void:
	course = id
	score = 0.0
	_t = -3.0
	_left = 14
	_up_next = 0.4
	_set_bottles(id == "bottles")
	for p in _plates:
		_drop(p)
	if id == "runner":
		_runner.back = 0.0
	main.player.hero.reset_full()
	main.hud.show_message("%s  %s" % [COURSES[id].name + ".", COURSES[id].how], 3.0)
	UISound.play("objective", -4.0)


func _finish() -> void:
	var id := course
	course = ""
	var c: Dictionary = COURSES[id]
	var got: float = _t if c.low else score
	var medal := -1
	for k in 3:
		if (got <= float(c.marks[k])) if c.low else (got >= float(c.marks[k])):
			medal = k
			break
	Journal.ensure()
	var best: Dictionary = Journal.range_best.get(id, {})
	var paid: int = best.get("medal", 3)
	var silver := 0
	if medal >= 0 and medal < paid:
		for k in range(medal, paid):
			if k < 3:
				silver += PAY[k]
	var better: bool = best.is_empty() or (got < float(best.score) if c.low else got > float(best.score))
	Journal.range_best[id] = {"score": got if better else float(best.score), "medal": mini(medal if medal >= 0 else 3, paid)}
	Journal.silver += silver
	Journal.save()
	var words := "%s:  %s" % [c.name, _figure(got, c)]
	if medal >= 0:
		words += "  ·  %s" % ["Gold", "Silver", "Bronze"][medal]
	if silver > 0:
		words += "  ·  %d cinder-silver from Wren" % silver
	main.hud.show_message(words, 5.0)
	UISound.play("objective" if medal >= 0 else "back")
	_say("gold" if medal == 0 else ("good" if medal > 0 else "miss"))
	for s in _slates:
		_write(_slates[s], s)
	_set_bottles(false)
	get_tree().create_timer(1.5, false).timeout.connect(func() -> void:
		if course == "" and is_instance_valid(self):
			for p in _plates:
				_raise(p))
	if Journal.range_best.size() == 3 and Journal.range_best.values().all(func(b): return int(b.medal) == 0) and ColtKit.give("charm", "bullet"):
		main._found_part(["charm", "bullet"], 5.5)


func _figure(v: float, c: Dictionary) -> String:
	return ("%.1f s" % v) if c.low else ("%d" % int(v))


func _say(what: String) -> void:
	var f := "res://audio/vo/wren_range_%s.ogg" % what
	var words: String = {"gold": "Wren: Well. I'll be charging you more for being good at it.", "good": "Wren: That'll do. The gun was never the trouble, then.",
		"miss": "Wren: The barn's still standing, so that's something.", "loan": "Wren: Anything on the bench. It comes back when you do."}[what]
	if ResourceLoader.exists(f):
		main.play_sfx_at(load(f), Vector3(19.8, 1.6, 11.0), 2.0, 1.0, 16.0)
	main.hud.show_line(words, 4.0)


func _process(delta: float) -> void:
	var p: Node3D = main.player
	var at := p.global_position
	var here: bool = at.x > 19.3 and at.x < LINE.x + 1.2 and at.z > 6.4 and at.z < 17.0 and p.mount == null
	if here != on_line:
		_step(here)
	if absf(_gong_v) > 0.001 or absf(_gong_a) > 0.001:
		_gong_v += (-_gong_a * 14.0 - _gong_v * 0.7) * delta
		_gong_a += _gong_v * delta
		(_gong.find_child("Swing*", true, false) as Node3D).rotation.x = -_gong_a * 0.35
	if course == "":
		return
	if not here:
		main.hud.show_message("Stay behind the counter while you're shooting.", 3.0)
		course = ""
		_set_bottles(false)
		return
	var before := _t
	_t += delta
	if _t < 0.0:
		if ceili(-before) != ceili(-_t) or before == -3.0:
			main.hud.show_message(str(ceili(-_t)), 0.9)
			UISound.play("hover")
		return
	if before < 0.0:
		_ring(_gong.global_position, 0.8, -6.0)
		main.hud.show_message("Shoot.", 0.8)
		if course == "runner":
			_raise(_runner)
	match course:
		"bottles":
			if _t > 60.0:
				_finish()
		"plates":
			for pl in _plates:
				if pl.up:
					pl.since += delta
					if pl.since > 1.65:
						_drop(pl)
			_up_next -= delta
			if _up_next <= 0.0:
				if _left <= 0:
					if not _plates.any(func(x): return x.up):
						_finish()
					return
				var down := _plates.filter(func(x): return not x.up and x.get("last", -9.0) < _t - 1.0)
				if not down.is_empty():
					var pick: Dictionary = down[_rng.randi() % down.size()]
					pick.last = _t
					_raise(pick)
					_left -= 1
				_up_next = lerpf(0.75, 1.25, _left / 14.0)
		"runner":
			var z := 12.05 + sin(_t * 1.15 + sin(_t * 0.6) * 1.3) * 4.3
			(_runner.prop as Node3D).position.z = z
			if not _runner.up:
				_runner.back = float(_runner.get("back", 0.0)) - delta
				if _runner.back <= 0.0:
					_raise(_runner)
			if _t > 30.0:
				_drop(_runner)
				_finish()

var _gong_a := 0.0


## Onto the line, or off it: what he carried is put by, and handed back.
func _step(here: bool) -> void:
	on_line = here
	var p: Node3D = main.player
	if here:
		_kept = {"live": p.clip_ammo, "reserve": p.reserve_ammo, "loads": p.hero.loads.duplicate(), "chambers": p.hero.chambers.duplicate()}
		p.reserve_ammo = 99
		Cartridges.lent = {"belt": 0, "silver": Cartridges.MOST, "salt": Cartridges.MOST, "powder": Cartridges.MOST}
		if course == "":
			for pl in _plates:
				_raise(pl)
	else:
		p.reserve_ammo = _kept.reserve
		Cartridges.lent = {}
		p.hero.drop_reload()
		p.hero.loads.assign(_kept.loads)
		for k in 6:
			p.hero.chambers[k] = _kept.chambers[k]
		p.hero._update_rounds()
		if not ColtKit.loan.is_empty():
			ColtKit.lend({})
			main.hud.show_message("Wren's parts stay on her counter.", 3.0)
	p.clip_ammo = p.hero.live_count()
	p.ammo_changed.emit(p.clip_ammo, p.reserve_ammo)


func _try_parts() -> void:
	main._toggle_pause.call_deferred("range")
	_say("loan")


## Leaving by the menu or by dying mid-course leaves her things behind as well.
func _exit_tree() -> void:
	Cartridges.lent = {}
	if not ColtKit.loan.is_empty():
		ColtKit.loan = {}
		ColtKit.forget()


# ------------------------------------------------------------------ chalk

func _chalk(sl: Node3D, id: String) -> Array:
	var out := []
	for row in [[0.25, 62], [0.10, 30], [-0.03, 30], [-0.22, 40]]:
		var l := Label3D.new()
		l.font = HAND if row[1] == 62 else UIKit.SERIF_ITALIC
		l.font_size = row[1] * 2
		l.pixel_size = 0.00078
		l.width = 1080.0
		l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		l.modulate = Color(0.62, 0.62, 0.57)
		l.outline_size = 0
		l.shaded = false
		l.double_sided = false
		l.position = Vector3(0, 1.28 + row[0], 0.017 - row[0] * 0.105)
		l.rotation.x = -deg_to_rad(6.0)
		sl.add_child(l)
		out.append(l)
	_write(out, id)
	return out


func _write(rows: Array, id: String) -> void:
	var c: Dictionary = COURSES[id]
	Journal.ensure()
	var best: Dictionary = Journal.range_best.get(id, {})
	rows[0].text = c.name
	rows[1].text = c.how
	rows[2].text = "\nGold %s   Silver %s   Bronze %s" % [_figure(c.marks[0], c), _figure(c.marks[1], c), _figure(c.marks[2], c)]
	rows[3].text = "E. Harlan: %s" % ("not yet" if best.is_empty() else _figure(best.score, c))
	rows[3].modulate = [Color(0.80, 0.62, 0.25), Color(0.66, 0.69, 0.73), Color(0.62, 0.38, 0.22), Color(0.62, 0.62, 0.57)][int(best.get("medal", 3))]


## A board at the corner of the shop, so the way round is not a secret.
func _sign(at: Vector3) -> void:
	var s := PropKit.place(self, "town_sign", at, -PI * 0.5, PropKit.CINDER)
	s.scale = Vector3.ONE * 0.62
	var l := Label3D.new()
	l.text = "RANGE\nround the back"
	l.font = HAND
	l.font_size = 84
	l.pixel_size = 0.0036
	l.modulate = Color(0.10, 0.07, 0.05)
	l.outline_size = 0
	l.shaded = true
	l.double_sided = false
	l.position = Vector3(0, 1.35, 0.075)
	s.add_child(l)
