extends Chapter4
class_name Chapter5
## Chapter V, The Choir. The same buried street, the night after the Deacon fell. The Hollow
## Choir walk it in procession with lanterns: living people from Red Hollow under the hoods.
## Eli can slip past them, put one down quietly from behind, or shoot (and bring them all).
## Take their hymnal, their roll of names and the Cantor's fork case, then follow the hymn to
## the old bell frame, where the Cantor conducts the dead with a fork of bell metal.

const START := Vector3(0.0, 0.0, -23.5)
const MARA_HIDE := Vector3(-4.9, 0.0, -33.3)   # behind the tower's shoulder
const FRAME_SPOT := Vector3(0.0, 0.0, -25.8)     # directly beside the old bell frame
const REVEAL_RANGE := 11.0
const ITEMS := [
	{"id": "hymnal", "at": Vector3(-5.4, 0.0, 12.5), "prompt": "Take the hymnal from the lectern",
		"head": "The Choir's Hymnal", "body": "Hand-copied, the ink still tacky on the last page.\n\n\"When the bell is rung beneath,\nthe town above shall sleep;\nand all who keep the time with us\nare given what they keep.\"\n\nThe margins are full of tally marks. Hundreds of them. Someone has been counting nights.",
		"mara": ["mara_choir_hymnal", "Mara: They're not trying to stop it. They're waiting for it. Counting the nights."]},
	{"id": "roll", "at": Vector3(5.6, 0.0, -10.5), "prompt": "Read the roll on the desk",
		"head": "Roll of the Hollow Choir", "body": "Names, each signed in its owner's hand.\n\nAbel & Ruth Hale. Josiah Pruitt. The Widow Carr. Hollis Dean, telegraph. Martha Oakes.\n\nAnd near the top, in a careful priest's script:\n\n\"T. Sandoval. Cantor, 1871. Keeper of the Door.\"",
		"mara": ["mara_choir_roll", "Mara: The Hales. Pruitt. The telegraph man. And Tomas Sandoval, in his own hand."]},
	{"id": "forkcase", "at": Vector3(6.0, 0.0, 20.6), "prompt": "Open the velvet case",
		"head": "The Fork Case", "body": "A long case of black velvet, worn shiny at the clasp. The shape pressed into the lining is a tuning fork as long as a forearm.\n\nThe case is empty. Ash in the velvet glitters red where the fork lay: bell metal, cut from the Bell itself.",
		"mara": ["mara_choir_fork", "Mara: It's empty. A fork cut from bell metal. Whoever carries it can make the dead keep time."]},
]
## Walking routes for the procession, and three watchers who stand by what they guard.
const ROUTES := [
	[Vector3(-4.0, 0.0, 19.0), Vector3(-4.0, 0.0, 4.0), Vector3(3.6, 0.0, 4.0), Vector3(3.6, 0.0, 19.0)],
	[Vector3(3.2, 0.0, -4.0), Vector3(3.2, 0.0, -19.0)],
	[Vector3(-4.6, 0.0, -9.0), Vector3(-4.6, 0.0, 9.0)],
	[Vector3(0.4, 0.0, 14.0), Vector3(0.4, 0.0, -12.0)],
	[Vector3(5.4, 0.0, 7.0), Vector3(5.4, 0.0, 23.0)],
	[Vector3(-2.4, 0.0, -1.5), Vector3(2.6, 0.0, -1.5)],
	[Vector3(-3.0, 0.0, 14.8)],
	[Vector3(4.6, 0.0, -13.6)],
	[Vector3(4.2, 0.0, 18.0)],
]
const SIGHT := 14.0
const CONE := 0.57          # cos(55°)
const TAKEDOWN := 1.9
const GUNSHOT_HEARD := 28.0
const BELL_REACH := 22.0

var patrol: Array[Dictionary] = []
var taken := {}
var _items := {}
var _last_clip := -1
var _alarm_cool := 0.0
var _seen_once := false
var _pulse_t := 7.0
var _pulse: MeshInstance3D
var _pulse_left := -1.0
var _chant_t := 4.0
var cantor: Node3D


func setup(m: Node) -> void:
	main = m
	name = "Chapter V director"
	_entomb_light()
	_ash_everything()
	_build_cavern()
	_build_stair()
	_build_ashfall()
	_build_candles()
	for l in _candle_lights:
		l.light_energy = 0.12
	for f in _candle_flames:
		f.visible = true
	_glint = _make_glint()
	for it in ITEMS:
		_place_marker(it)
		_items[it.id] = _markers[it.id]
	main.chapel.set_lit(true)
	main.chapel.locked = "Chained since you were last here. The chain is new."
	mara = main._spawn_street_mara(MARA_HIDE, START + Vector3(0, 0, 10), "Idle_Torch")
	mara.name = "Mara (hiding)"
	_spawn_procession()
	_last_clip = int(main.player.get("clip_ammo"))


func active_waypoint() -> Dictionary:
	if stage == 0:
		return _nearest(ITEMS, taken, {"hymnal": "Their hymnal", "roll": "Their roll", "forkcase": "The fork case"})
	if stage == 1:
		return {"active": true, "pos": Vector2(FRAME_SPOT.x, FRAME_SPOT.z), "label": "The hymn"}
	if stage == 3 and is_instance_valid(cantor):
		return {"active": true, "pos": Vector2(cantor.global_position.x, cantor.global_position.z), "label": "The fork"}
	return {"active": false, "pos": Vector2.ZERO, "label": ""}


func objective_text() -> String:
	match stage:
		0: return "Take what the Choir keeps (%d/3). Stay out of their lanterns" % taken.size()
		1: return "Follow the hymn to the old bell frame"
		2: return "Silence the Cantor"
		3: return "Take the Cantor's fork"
	return ""


# ------------------------------------------------------------------ the procession

func _spawn_procession() -> void:
	var k := 0
	for route in ROUTES:
		var at: Vector3 = route[0]
		var e: Node3D = main._make_enemy("choir", main._ground_at(at), 500 + k)
		main.husks.erase(e)    # the Choir wakes by sight, not by distance
		e.set_active(false)
		var mark := Label3D.new()
		mark.text = "?"
		mark.font_size = 96
		mark.pixel_size = 0.004
		mark.billboard = BaseMaterial3D.BILLBOARD_ENABLED
		mark.no_depth_test = true
		mark.outline_size = 12
		mark.modulate = Color(1.0, 0.78, 0.3, 0.0)
		mark.position = Vector3(0, 2.25, 0)
		e.add_child(mark)
		patrol.append({"e": e, "route": route, "i": 1 % route.size(), "wait": randf_range(0.0, 2.0),
			"sus": 0.0, "mark": mark, "alerted": false, "face": randf() * TAU})
		if route.size() == 1:
			_face_to(e, Vector3(0, 0, 1).rotated(Vector3.UP, patrol[-1].face))
		k += 1


func _face_to(e: Node3D, dir: Vector3) -> void:
	dir.y = 0.0
	if dir.length() > 0.01:
		e.look_at(e.global_position + dir, Vector3.UP)


func _forward(e: Node3D) -> Vector3:
	var f := -e.global_basis.z
	f.y = 0.0
	return f.normalized()


func _sees(e: Node3D, eye_to: Vector3) -> bool:
	var space: PhysicsDirectSpaceState3D = main.get_world_3d().direct_space_state
	var q := PhysicsRayQueryParameters3D.create(e.global_position + Vector3(0, 1.6, 0), eye_to)
	q.exclude = [e.get_rid(), main.player.get_rid()]
	return space.intersect_ray(q).is_empty()


func _walk_patrol(p: Dictionary, delta: float) -> void:
	var e: Node3D = p.e
	var route: Array = p.route
	if route.size() == 1:
		# A watcher: stands guard and turns his head slowly across the street.
		p.face += delta * 0.32
		_face_to(e, Vector3(0, 0, 1).rotated(Vector3.UP, sin(p.face) * 0.9))
		e.play_anim("idle")
		return
	if p.wait > 0.0:
		p.wait -= delta
		e.play_anim("idle")
		return
	var target: Vector3 = route[p.i]
	var to := target - e.global_position
	to.y = 0.0
	if to.length() < 0.35:
		p.i = (p.i + 1) % route.size()
		p.wait = randf_range(1.2, 3.2)
		return
	var step := to.normalized() * 1.25 * delta
	var next: Vector3 = e.global_position + step
	next.y = main._ground_at(next).y
	e.global_position = next
	_face_to(e, to)
	e.play_anim("patrol", 0.95)


func _watch(p: Dictionary, delta: float) -> void:
	var e: Node3D = p.e
	var pl: Node3D = main.player
	var to: Vector3 = pl.global_position - e.global_position
	to.y = 0.0
	var dist := to.length()
	var rate := 0.0
	var speed := Vector2(pl.velocity.x, pl.velocity.z).length()
	if dist < SIGHT and _forward(e).dot(to.normalized()) > CONE and _sees(e, pl.global_position + Vector3(0, 1.4, 0)):
		rate = lerpf(2.4, 0.45, clampf((dist - 3.0) / (SIGHT - 3.0), 0.0, 1.0))
	if dist < 2.4 or (speed > 4.6 and dist < 7.0):
		rate = maxf(rate, 1.6)
	if rate > 0.0:
		p.sus = minf(1.0, p.sus + rate * delta)
	else:
		p.sus = maxf(0.0, p.sus - 0.3 * delta)
	var mark: Label3D = p.mark
	mark.modulate.a = clampf(p.sus * 1.6, 0.0, 1.0)
	mark.modulate = Color(1.0, lerpf(0.78, 0.2, p.sus), lerpf(0.3, 0.1, p.sus), mark.modulate.a)
	if p.sus >= 1.0:
		_raise_alarm(p)
	elif p.sus > 0.35:
		# Stops and stares into the dark where he thought he saw something.
		_face_to(e, to)
		e.play_anim("idle")
		if not bool(p.get("asked", false)):
			p.asked = true
			_choir_line(e, "choir_suspicious_%d" % (randi() % 2))
	else:
		p.asked = false
		_walk_patrol(p, delta)


func _choir_line(e: Node3D, id: String) -> void:
	var path := "res://audio/vo/%s.ogg" % id
	if ResourceLoader.exists(path):
		e.call("_say", load(path), true, 1.0)


func _raise_alarm(p: Dictionary) -> void:
	var e: Node3D = p.e
	print_verbose("Choir alarm raised by ", e.name, " at ", e.global_position)
	(p.mark as Label3D).text = "!"
	(p.mark as Label3D).modulate = Color(1.0, 0.18, 0.1, 1.0)
	_choir_line(e, "choir_alert_%d" % (randi() % 2))
	if _alarm_cool <= 0.0:
		_alarm_cool = 4.0
		main.play_sfx_at(load("res://audio/sfx/handbell_alarm.ogg"), e.global_position + Vector3(0, 1.5, 0), 0.0, 1.0, 45.0)
		main.hud.show_message("A hand-bell rings out down the street. The Choir knows you're here.", 3.5)
		main.combat_music_started = true
		main._set_music_track(main.SIEGE_MUSIC_PATH, main.MINE_MUSIC_PATH)
		if not _seen_once:
			_seen_once = true
			_say("mara_choir_seen", "Mara: They've seen you! Get out of the light, or end it fast!", 1.2)
	_alert_near(e.global_position, BELL_REACH)
	_alert(p)


func _alert(p: Dictionary) -> void:
	if p.alerted or not is_instance_valid(p.e) or p.e.dead:
		return
	p.alerted = true
	p.sus = 1.0
	(p.mark as Label3D).text = "!"
	(p.mark as Label3D).modulate = Color(1.0, 0.18, 0.1, 1.0)
	var mark: Label3D = p.mark
	get_tree().create_timer(2.5, false).timeout.connect(func() -> void:
		if is_instance_valid(mark):
			mark.visible = false)
	p.e.set_active(true)


func _alert_near(at: Vector3, reach: float) -> void:
	for p in patrol:
		if not p.alerted and is_instance_valid(p.e) and not p.e.dead and p.e.global_position.distance_to(at) < reach:
			_alert(p)


## The unaware cultist Eli is standing right behind, if any.
func takedown_target(pos: Vector3) -> Node3D:
	if stage >= 2:
		return null
	for p in patrol:
		if p.alerted or not is_instance_valid(p.e) or p.e.dead:
			continue
		var e: Node3D = p.e
		var to := pos - e.global_position
		to.y = 0.0
		if to.length() < TAKEDOWN and _forward(e).dot(to.normalized()) < -0.35:
			return e
	return null


func takedown(e: Node3D) -> void:
	for p in patrol:
		if is_instance_valid(p.e) and p.e == e:
			(p.mark as Label3D).visible = false
			p.alerted = true
	e.set("silent", true)
	e.take_damage(999)
	main.play_sfx_at(load("res://audio/sfx/takedown.ogg"), e.global_position + Vector3(0, 1.0, 0), 0.0, 1.0, 12.0)
	main.player.camera_shake = maxf(main.player.camera_shake, 0.18)
	main.hud.hit_marker(true)
	_spawn_dust_ring(e.global_position, 0.35, 24)
	main.hud.show_message("He folds without a sound. His lantern gutters out in the ash.", 2.6)
	for c in e.find_children("*", "OmniLight3D", true, false):
		var tw := create_tween()
		tw.tween_property(c, "light_energy", 0.0, 1.2)


func alerted_alive() -> int:
	var n := 0
	for p in patrol:
		if p.alerted and is_instance_valid(p.e) and not p.e.dead:
			n += 1
	return n


# ------------------------------------------------------------------ props for what they keep

func _build_marker_prop(n: Node3D, id: String) -> void:
	match id:
		"hymnal":
			PropKit.place(n, "lectern", Vector3.ZERO, PI, PropKit.CINDER)
			var book := PropKit.place(n, "open_book", Vector3(0, 1.085, 0.02), PI, PropKit.CINDER)
			book.rotation_degrees.x = 22.0
			n.get_child(0).position.y = 1.65
		"roll":
			var desk := PropKit.scan(n, "vintage_wooden_drawer_01", Vector3.ZERO, PI * 0.5)
			var top := PropKit.top_of(desk)
			PropKit.place(n, "choir_roll", Vector3(0, top, 0), 0.15, PropKit.CINDER)
			PropKit.scan(n, "wooden_candlestick", Vector3(0.32, top, -0.18), 0.0)
			n.get_child(0).position.y = top + 0.55
		"forkcase":
			var tbl := PropKit.scan(n, "small_wooden_table_01", Vector3.ZERO, 0.4)
			var ttop := PropKit.top_of(tbl) if tbl.is_inside_tree() else 0.72
			var fc := PropKit.place(n, "fork_case", Vector3(0.0, ttop, 0.0), 0.4, PropKit.CINDER)
			var bench := fc.find_child("CaseBench", true, false) as Node3D
			if bench:
				bench.visible = false
			n.get_child(0).position.y = ttop + 0.65
		_:
			super._build_marker_prop(n, id)


# ------------------------------------------------------------------ play

func process(delta: float) -> void:
	_t += delta
	_alarm_cool = maxf(0.0, _alarm_cool - delta)
	for id in _markers:
		var n: Node3D = _markers[id]
		if is_instance_valid(n):
			var g := n.get_child(0) as Sprite3D
			g.modulate.a = 0.55 + 0.35 * sin(_t * 2.4 + hash(id) % 7)
	for i in _candle_lights.size():
		_candle_lights[i].light_energy = 0.045 + 0.009 * sin(_t * 9.0 + i * 1.7) + 0.005 * sin(_t * 23.0 + i)
	if main._cine_running or main._reveal_running:
		return
	# A shot is heard the length of the street.
	var clip := int(main.player.get("clip_ammo"))
	if clip < _last_clip and stage < 2:
		_alert_near(main.player.global_position, GUNSHOT_HEARD)
		if alerted_alive() > 0 and _alarm_cool <= 0.0:
			_alarm_cool = 4.0
			main._set_music_track(main.SIEGE_MUSIC_PATH, main.MINE_MUSIC_PATH)
	_last_clip = clip
	if stage <= 1:
		for p in patrol:
			if p.alerted or not is_instance_valid(p.e) or p.e.dead:
				continue
			if p.e.active:
				_alert(p)
				continue
			_watch(p, delta)
	if stage == 1:
		_chant_t -= delta
		if _chant_t <= 0.0:
			_chant_t = randf_range(5.0, 8.0)
			var c := "res://audio/vo/choir_chant_%d.ogg" % (randi() % 4)
			if ResourceLoader.exists(c):
				main.play_sfx_at(load(c), FRAME_SPOT + Vector3(0, 1.6, 0), -4.0, randf_range(0.9, 1.0), 30.0)
		if main.player.global_position.distance_to(main._ground_at(FRAME_SPOT)) < REVEAL_RANGE:
			stage = 2
			main.call("_reveal_cantor")
	if stage == 2 and is_instance_valid(cantor) and not cantor.dead and bool(cantor.get("active")):
		_fork_pulse(delta)


## Every few seconds the Cantor strikes his fork: a ring of sound that hurts close up.
var _shocked := false

func _fork_pulse(delta: float) -> void:
	if _pulse_left >= 0.0:
		_pulse_left -= delta
		var k := 1.0 - _pulse_left / 1.2
		_pulse.global_position = cantor.global_position + Vector3(0, 0.15, 0)
		_pulse.scale = Vector3(1.0, 1.0, 1.0) * 8.0
		(_pulse.material_override as ShaderMaterial).set_shader_parameter("progress", k)
		var pd: float = main.player.global_position.distance_to(cantor.global_position)
		if not _shocked and pd < 9.5 and k * 8.0 * 0.95 >= pd:
			_shocked = true
			_screen_shock(1.0 if pd < 7.5 else 0.5)
		if _pulse_left < 0.0:
			_pulse.visible = false
			var d: float = main.player.global_position.distance_to(cantor.global_position)
			if d < 7.5:
				main.player.take_damage(15)
				main.hud.show_message("The note goes through your teeth.", 1.6)
		return
	_pulse_t -= delta
	if _pulse_t > 0.0 or main.player.global_position.distance_to(cantor.global_position) > 12.0:
		return
	_pulse_t = randf_range(7.0, 10.0)
	if _pulse == null:
		_pulse = MeshInstance3D.new()
		var pm := PlaneMesh.new()
		pm.size = Vector2(2.0, 2.0)
		_pulse.mesh = pm
		var mat := ShaderMaterial.new()
		mat.shader = load("res://shaders/fork_shockwave.gdshader")
		_pulse.material_override = mat
		_pulse.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		main.level_root.add_child(_pulse)
	(_pulse.material_override as ShaderMaterial).set_shader_parameter("progress", 0.0)
	_spawn_dust_ring(cantor.global_position)
	_pulse.visible = true
	_shocked = false
	_pulse_left = 1.2
	cantor.call("play_anim", "summon", 1.4, true)
	main.play_sfx_at(load("res://audio/sfx/fork_strike.ogg"), cantor.global_position + Vector3(0, 1.6, 0), 0.0, 1.0, 30.0)
	main.play_sfx_at(load("res://audio/sfx/fork_shockwave.ogg"), cantor.global_position + Vector3(0, 0.5, 0), -1.0, 1.0, 35.0)


## Ash kicked up off the street in a ring as the note goes out.
func _spawn_dust_ring(at: Vector3, power := 1.0, count := 90) -> void:
	var p := GPUParticles3D.new()
	p.one_shot = true
	p.amount = count
	p.lifetime = 1.6
	p.explosiveness = 0.95
	var pm := ParticleProcessMaterial.new()
	pm.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_RING
	pm.emission_ring_axis = Vector3.UP
	pm.emission_ring_radius = 0.8
	pm.emission_ring_inner_radius = 0.6
	pm.emission_ring_height = 0.05
	pm.direction = Vector3(1, 0.25, 0)
	pm.spread = 180.0
	pm.flatness = 0.85
	pm.initial_velocity_min = 4.5 * power
	pm.initial_velocity_max = 6.5 * power
	pm.damping_min = 3.0
	pm.damping_max = 4.0
	pm.gravity = Vector3(0, -0.6, 0)
	pm.scale_min = 0.6
	pm.scale_max = 1.6
	var ramp := Gradient.new()
	ramp.set_color(0, Color(0.26, 0.24, 0.23, 0.45))
	ramp.set_color(1, Color(0.18, 0.17, 0.16, 0.0))
	var gt := GradientTexture1D.new()
	gt.gradient = ramp
	pm.color_ramp = gt
	p.process_material = pm
	var puff := QuadMesh.new()
	puff.size = Vector2(0.9, 0.9)
	var dm := StandardMaterial3D.new()
	dm.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	dm.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	dm.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
	dm.vertex_color_use_as_albedo = true
	dm.albedo_texture = load("res://assets/vfx/smoke_puff.png") if ResourceLoader.exists("res://assets/vfx/smoke_puff.png") else null
	dm.disable_fog = true
	dm.albedo_color = Color(0.34, 0.31, 0.28, 0.6)
	puff.material = dm
	p.draw_pass_1 = puff
	main.level_root.add_child(p)
	p.global_position = at + Vector3(0, 0.2, 0)
	p.emitting = true
	get_tree().create_timer(2.5, false).timeout.connect(p.queue_free)


## The note reaching the camera: a refraction ring across the screen and a jolt.
func _screen_shock(strength: float) -> void:
	var layer := CanvasLayer.new()
	layer.layer = 5
	var rect := ColorRect.new()
	rect.set_anchors_preset(Control.PRESET_FULL_RECT)
	rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var mat := ShaderMaterial.new()
	mat.shader = load("res://shaders/screen_shock.gdshader")
	mat.set_shader_parameter("strength", 0.04 * strength)
	var cam := main.get_viewport().get_camera_3d()
	if cam and cantor and not cam.is_position_behind(cantor.global_position):
		var sp := cam.unproject_position(cantor.global_position + Vector3.UP)
		mat.set_shader_parameter("center", sp / main.get_viewport().get_visible_rect().size)
	rect.material = mat
	layer.add_child(rect)
	main.add_child(layer)
	main.player.camera_shake = maxf(main.player.camera_shake, 0.35 * strength)
	var tw := create_tween()
	tw.tween_method(func(v: float): mat.set_shader_parameter("progress", v), 0.0, 1.0, 0.75)
	tw.tween_callback(layer.queue_free)


func marker_in_reach(pos: Vector3) -> Dictionary:
	if stage == 0:
		for it in ITEMS:
			if not taken.has(it.id) and Vector2(pos.x - it.at.x, pos.z - it.at.z).length() < 2.0:
				return it
	if stage == 3 and is_instance_valid(cantor) and pos.distance_to(cantor.global_position) < 2.4:
		return {"id": "fork", "prompt": "Take the Cantor's fork"}
	return {}


func hide_item(id: String) -> void:
	taken[id] = true
	if _items.has(id) and is_instance_valid(_items[id]):
		(_items[id] as Node3D).get_child(0).visible = false
		for l in (_items[id] as Node3D).find_children("*", "OmniLight3D", false, false):
			l.visible = false


func read_marker(mk: Dictionary) -> void:
	if mk.id == "fork":
		stage = 4
		main.call("_finish_chapter5")
		return
	hide_item(mk.id)
	main.play_sfx_at(load("res://audio/sfx/paper_pickup.wav"), main.player.global_position + Vector3(0, 1.2, 0), -4.0)
	var r = preload("res://scripts/ui/note_reader.gd").new()
	r.kicker = "The Hollow Choir"
	r.heading = mk.head
	r.body = mk.body
	var layer := CanvasLayer.new()
	layer.layer = 40
	layer.process_mode = Node.PROCESS_MODE_ALWAYS
	layer.add_child(r)
	main.get_tree().root.add_child(layer)
	r.closed.connect(func() -> void:
		layer.queue_free()
		_say(mk.mara[0], mk.mara[1], 0.6)
		main._set_objective(objective_text())
		if taken.size() >= ITEMS.size():
			stage = 1
			main._set_objective(objective_text())
			_say("mara_choir_hymn", "Mara: Hear that? Singing. By the old bell frame, near the chapel.", 6.5))


## The Cantor taps the fork on his palm, and the dead climb out of the ash to keep time.
func summon_dead(count: int) -> void:
	for k in count:
		var a := TAU * float(k) / float(count) + randf_range(-0.3, 0.3)
		var at: Vector3 = cantor.global_position + Vector3(cos(a) * 6.5, 0.0, sin(a) * 6.5)
		at.x = clampf(at.x, -6.5, 6.5)
		var e: Node3D = main._make_husk(main._ground_at(at), 600 + k + randi() % 90)
		main._rise_from_grave(e, 0.25 + k * 0.3)


func cantor_down() -> void:
	stage = 3
	main._set_objective(objective_text())
	main._set_music_track(main.MINE_MUSIC_PATH, main.TITLE_MUSIC_PATH)
	main.hud.show_message("The fork rings on alone for a long moment after he falls, then stops.", 4.0)
	for e in main.get_tree().get_nodes_in_group("enemy"):
		if e != cantor and not e.dead:
			e.call("_die")
	if _pulse:
		_pulse.visible = false
	_say("mara_choir_cantor", "Mara: The fork. Take it, Eli. Before anyone else down here can.", 3.5)


func door_in_reach(_pos: Vector3) -> bool:
	return false
