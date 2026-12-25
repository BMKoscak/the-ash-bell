class_name Chapter9
extends LateChapter
## Chapter IX, "Saltwell": Red Hollow's own street, painted and lamplit, with everybody home.
## Talk to three of them. At six o'clock the lamps go out, and the town shows what it is.

const K := PropKit.SALT
const START := Vector3(0.8, 0.0, 36.0)
const MAYOR_AT := Vector3(2.9, 0.0, -30.2)
const SWING := Vector3(7.6, 0.0, -29.4)
const REGISTER := Vector3(7.5, 0.0, -14.6)
const ROUNDS := 3
const PEOPLE := "res://assets/models/actors/%s.glb"
## [who, model, height, stands at, looks at, how, walks to]
const FOLK := [
	["keeper", "townsman", 1.77, Vector3(-9.0, 0, -15.4), Vector3(-2.0, 0, -12.0), "talk"],
	["clerk", "clerk", 1.72, Vector3(8.7, 0, -14.0), Vector3(2.0, 0, -13.0), "idle"],
	["", "farmer", 1.80, Vector3(-9.2, 0, 2.6), Vector3(-9.0, 0, 6.0), "talk"],
	["", "townsman", 1.74, Vector3(-9.0, 0, 4.4), Vector3(-9.2, 0, 1.0), "fold"],
	["", "clerk", 1.70, Vector3(9.2, 0, 1.0), Vector3(0.0, 0, 4.0), "fold"],
	["", "farmer", 1.76, Vector3(3.2, 0, -7.4), Vector3(4.6, 0, -8.2), "talk"],
	["", "townsman", 1.79, Vector3(4.6, 0, -8.3), Vector3(3.0, 0, -7.2), "idle"],
	["", "farmer", 1.75, Vector3(-3.6, 0, -25.6), Vector3(0.0, 0, -29.0), "fold"],
	["", "townsman", 1.73, Vector3(-4.8, 0, 14.0), Vector3(-4.8, 0, -8.0), "walk", Vector3(-4.8, 0, -9.0)],
	["", "farmer", 1.78, Vector3(5.6, 0, -4.0), Vector3(5.6, 0, 20.0), "walk", Vector3(5.6, 0, 17.0)]]
const LAMPS := [Vector3(-7.3, 0, 21), Vector3(7.3, 0, 21), Vector3(-7.3, 0, 9.4), Vector3(7.3, 0, 8.4), Vector3(-7.3, 0, -9.2), Vector3(7.3, 0, -9.0),
	Vector3(-7.3, 0, -26.4), Vector3(4.6, 0, -26.6)]
const WAVES := [
	[Vector3(-4.0, 0, -20.0), Vector3(4.4, 0, -20.0), Vector3(-5.8, 0, -8.0), Vector3(5.6, 0, -6.0), Vector3(0.6, 0, -4.0)],
	[Vector3(-6.0, 0, -23.0), Vector3(6.0, 0, -23.0), Vector3(-5.0, 0, 2.0), Vector3(5.0, 0, 3.0), Vector3(-2.0, 0, -26.0), Vector3(2.4, 0, 6.0)]]

var asked := {}
var rounds := 0
var mara: Node3D
var folk: Array = []
var swing: Node3D
var _lamps: Array = []
var _flames: Array = []
var _moon: DirectionalLight3D
var _wave_n := 0
var _ayes: Array = []
var _cords: Array = []
var _busy := false
var _hinted := false
var _night := false
var _walkers: Array = []


# ------------------------------------------------------------------ building

func _build() -> void:
	name = "Chapter IX director"
	stage = "arrive"
	Winter.settle(0.86)
	_evening()
	var arch := _put("town_arch", Vector3(0, 0, 27.5))
	arch.set_meta("no_auto_collide", true)
	for s in [-1.0, 1.0]:
		block("Arch post", Vector3(4.2 * s, 0, 27.3), Vector3(4.6 * s, 5, 27.7), "wood")
	for at in LAMPS:
		_put("street_lamp", at, randf() * 0.3)
		_lamps.append(lamp(at + Vector3(0, 2.95, 0), Color(1.0, 0.72, 0.42), 2.1, 9.0, _q >= 2 and absf(at.z) < 10.0))
	for d in [[0, Vector3(-9.6, -0.1, 12.6), 0.2], [1, Vector3(9.8, -0.1, 9.8), 1.2], [2, Vector3(-15.5, -0.2, 24.0), 0.4], [2, Vector3(15.0, -0.2, 26.0), 2.0], [0, Vector3(-9.8, -0.1, -10.4), 1.4],
			[1, Vector3(5.2, -0.1, 24.0), 0.3], [0, Vector3(9.9, -0.1, -8.4), 0.1], [1, Vector3(-6.4, -0.1, -31.5), 0.8], [2, Vector3(12.5, -0.2, -35.0), 1.0]]:
		_put("salt_drift_%d" % d[0], d[1], d[2])
	for c in [Vector3(-8.9, 0, 14.8), Vector3(5.4, 0, 28.2), Vector3(-5.2, 0, 28.0), Vector3(-7.4, 0, -29.6), Vector3(10.4, 0, -31.6), Vector3(9.0, 0, 11.4)]:
		_put("salt_crystals", c, randf() * TAU)
	_put("swing_frame", SWING, 0.35)
	swing = _put("swing_seat", SWING + Vector3(0, 2.75, 0), 0.35)
	swing.set_meta("no_auto_collide", true)
	var doll := PropKit.place(swing, "doll", Vector3(0.0, -2.18, 0.0), 0.0, PropKit.TRAIN)
	doll.set_meta("no_auto_collide", true)
	_put("register_stand", REGISTER, -PI * 0.5)
	_bell_target()
	var p: Node3D = main.player
	p.set_snow(true)
	p.reset_view()
	p.global_position = START
	mara = main._spawn_street_mara(Vector3(-1.3, 0, 33.6), Vector3(0.0, 0, 20.0), "Idle")
	mara.name = "Mara (Saltwell)"
	_people.call_deferred()


func _put(piece: String, at: Vector3, yaw := 0.0) -> Node3D:
	var n := PropKit.place(main.level_root, piece, at, yaw, K)
	if piece.begins_with("salt_"):
		dress(n, coat(Color(0.90, 0.88, 0.87), 2.2, 1.6))
	return n


## Last light, and warm with it: this is the kindest the whole country has looked.
func _evening() -> void:
	_env.fog_light_color = Color(0.80, 0.56, 0.40)
	_env.fog_density = 0.0022
	_env.volumetric_fog_density = 0.007
	_env.volumetric_fog_albedo = Color(0.95, 0.88, 0.80)
	_env.background_energy_multiplier = 0.62
	_env.ambient_light_energy = 0.55
	main.sun_light.light_color = Color(1.0, 0.62, 0.36)
	main.sun_light.light_energy = 1.15
	main.sun_light.rotation_degrees = Vector3(-9.0, 118.0, 0.0)


func _nightfall() -> void:
	if _night:
		return
	_night = true
	NightTown._sky_and_light(_env, main.sun_light)
	_moon = main.sun_light.get_parent().get_node("Moonlight")
	_moon.rotation_degrees = Vector3(-48.0, 32.0, 0.0)
	_moon.light_color = Color(0.66, 0.80, 0.98)
	_moon.light_energy = 0.75
	_moon.shadow_enabled = true
	_moon.directional_shadow_max_distance = 70.0
	main.sun_light.visible = false
	_env.background_energy_multiplier = 0.30
	_env.fog_light_color = Color(0.13, 0.17, 0.20)
	_env.fog_density = 0.0085
	_env.volumetric_fog_density = 0.013
	for l in _lamps:
		l.light_color = Color(0.62, 0.86, 0.80)
		l.light_energy = 1.7


func _people() -> void:
	await get_tree().physics_frame
	if not is_instance_valid(main) or _night:
		return
	for f in FOLK:
		var u1 := "res://assets/anim/ual1.glb"
		var walks: bool = f[5] == "walk"
		var moves := {"idle": [u1, "Idle"], "talk": [u1, "Idle_Talking"], "fold": ["res://assets/anim/ual2.glb", "Idle_FoldArms"]}
		if walks:
			moves["walk"] = [u1, "Walk_Formal"]
		var n := person(PEOPLE % f[1], f[2], main._ground_at(f[3]), f[4], moves, f[5])
		n.name = "Townsman" if f[0] == "" else String(f[0]).capitalize()
		var ap := ActorRig.player_of(n.get_node("Body"))
		if ap and ap.is_playing():
			ap.seek(randf() * ap.current_animation_length)
		var body := StaticBody3D.new()
		body.collision_layer = 2
		body.collision_mask = 0
		var cs := CollisionShape3D.new()
		var cap := CapsuleShape3D.new()
		cap.radius = 0.32
		cap.height = 1.75
		cs.shape = cap
		cs.position.y = 0.88
		body.add_child(cs)
		n.add_child(body)
		folk.append(n)
		if walks:
			_walkers.append({"node": n, "a": n.global_position, "b": main._ground_at(f[6]), "to_b": true})


func _bell_target() -> void:
	var t := drum("Saltwell bell", main.bell_position + Vector3(0, 1.45, 0), 0.62, 1.3)
	t.set_meta("on_shot", _bell_hit)


func place_boss(b: Node3D) -> void:
	b.global_position = MAYOR_AT


# ------------------------------------------------------------------ what to do next

func objective_text() -> String:
	match stage:
		"arrive": return "Talk to the people of Saltwell (%d/3)" % asked.size()
		"waves": return "Put down the neighbors"
		"boss": return "Defeat the Mayor of Saltwell"
		"ring": return "Put three rounds in the bell (%d/3)" % rounds
	return ""


func goal() -> Vector3:
	match stage:
		"arrive":
			for g in [["keeper", FOLK[0][3]], ["clerk", REGISTER], ["girl", SWING]]:
				if not asked.has(g[0]):
					return g[1]
		"ring": return main.bell_position
	return Vector3.INF


func goal_name() -> String:
	if stage == "ring":
		return "The bell"
	return {0: "Storekeeper", 1: "Hotel register", 2: "Swing"}.get(["keeper", "clerk", "girl"].find(_next()), "")


func _next() -> String:
	for g in ["keeper", "clerk", "girl"]:
		if not asked.has(g):
			return g
	return ""


func spot(at: Vector3) -> Dictionary:
	if stage != "arrive" or _busy:
		return {}
	if not asked.has("keeper") and near(at, FOLK[0][3], 2.6):
		return {"text": "Talk to the storekeeper", "do": _ask.bind("keeper", ["s9_keep_1"])}
	if not asked.has("clerk") and near(at, REGISTER, 2.1):
		return {"text": "Read the hotel register", "do": _ask.bind("clerk", ["s9_clerk_1", "s9_eli_book", "s9_mara_book"])}
	if not asked.has("girl") and near(at, SWING, 2.6):
		return {"text": "Stop by the swing", "do": _ask.bind("girl", ["s9_girl_1"])}
	return {}


func checkpoint() -> String:
	match stage:
		"arrive": return "arrive" if not _busy else "-"
		"waves": return "dark"
		"boss": return "boss" if main.marshal.active else "-"
		"ring": return "ring"
	return "-"


func done_list() -> Array:
	return asked.keys()


func resume(at: String, done: Array) -> void:
	for d in done:
		asked[d] = true
	if at == "arrive":
		return
	_go_dark()
	mara.visible = false
	match at:
		"dark":
			main.marshal.visible = true
			_first_wave()
		"boss":
			stage = "coming"
			Checkpoint._later(main, 1.5, _fight)
		"ring":
			main.marshal.visible = true
			main.marshal.global_position = main._ground_at(Vector3(3.0, 0, -22.0))
			main.marshal.lie_dead()
			stage = "ring"


# ------------------------------------------------------------------ every frame

func process(delta: float) -> void:
	clock += delta
	if is_instance_valid(swing):
		swing.rotation.x = sin(clock * 1.95) * (0.30 if not _night else 0.0)
	for w in _walkers:
		_stroll(w, delta)
	match stage:
		"arrive":
			var p: Vector3 = main.player.global_position
			if not _busy:
				for n in folk:
					if n.name in ["Keeper", "Clerk"] and n.global_position.distance_to(p) < 7.0:
						_turn(n, p, delta)
		"waves":
			if foes_down():
				_wave_n += 1
				if _wave_n < WAVES.size():
					wave(WAVES[_wave_n], 40 + _wave_n * 9)
				else:
					_fight()
		"boss":
			_vote(delta)


func _stroll(w: Dictionary, delta: float) -> void:
	var n: Node3D = w.node
	if not is_instance_valid(n) or not n.visible:
		return
	var to: Vector3 = w.b if w.to_b else w.a
	var d := to - n.global_position
	d.y = 0.0
	if d.length() < 0.4:
		w.to_b = not w.to_b
		return
	if n.global_position.distance_to(main.player.global_position) < 1.5:
		return
	n.global_position += d.normalized() * 1.12 * delta
	_turn(n, to, delta)


func _turn(n: Node3D, to: Vector3, delta: float) -> void:
	var d := to - n.global_position
	n.rotation.y = lerp_angle(n.rotation.y, atan2(-d.x, -d.z), minf(1.0, delta * 3.5))


# ------------------------------------------------------------------ the kind part

func _ask(who: String, lines: Array) -> void:
	_busy = true
	asked[who] = true
	if who == "clerk":
		mara.global_position = main._ground_at(Vector3(5.2, 0, -12.6))
		main._face(mara, REGISTER)
		mara.rotate_y(PI)
	var secs := talk(lines, 0.2)
	if who == "girl":
		loop_swing_creak()
	announce(false)
	if not await wait(secs):
		return
	_busy = false
	if asked.size() == 3 and stage == "arrive":
		if await wait(1.2):
			_six()


func loop_swing_creak() -> void:
	for i in 4:
		play("saloon_doors", SWING + Vector3(0, 2.6, 0), -20.0, 1.7)
		if not await wait(1.6):
			return


## Six o'clock. The chapel strikes, the lamps go out one after another, and when there is light
## again the people have turned round.
func _six() -> void:
	stage = "six"
	announce()
	say("may_six")
	for i in 6:
		main.play_sfx_at(main.BELL_TOLL_SFX, main.bell_position + Vector3(0, 3, 0), 0.0, 0.82, 30.0)
		if main.ash_bell_node:
			main.ash_bell_node.shove(1.6)
		if i < 4:
			for k in 2:
				var l: OmniLight3D = _lamps[i * 2 + k]
				create_tween().tween_property(l, "light_energy", 0.0, 0.25)
		if i == 2:
			main._fade_out_music(1.5)
		if not await wait(0.95):
			return
	main.player.set_active(false)
	main.hud.visible = false
	await Game.fade_to(1.0, 0.25)
	if not main.game_started:
		return
	_go_dark()
	if not await wait(0.8):
		return
	main.play_sfx_at(main.DEEP_KNOCK_SFX, main.player.global_position, 0.0, 0.7)
	if not await scene("saltwell_mayor", _stage_mayor):
		return
	hand_back(Vector3(0.6, 0.05, -14.0), Vector3(0, 1, -28))
	mara.visible = false
	_first_wave()


func _go_dark() -> void:
	_nightfall()
	for n in folk:
		n.visible = false
		n.process_mode = Node.PROCESS_MODE_DISABLED
		for b in n.find_children("*", "StaticBody3D", true, false):
			b.collision_layer = 0


## The people he passed, standing exactly where they stood.
func _first_wave() -> void:
	stage = "waves"
	_wave_n = 0
	var out := []
	for i in FOLK.size():
		if i in [2, 4, 7, 8, 9]:
			var e: Node3D = main._make_husk(FOLK[i][3], [1, 4, 6, 9, 10][[2, 4, 7, 8, 9].find(i)])
			main._face(e, main.player.global_position)
			e.set_active(true)
			out.append(e)
	_foes = out
	main.combat_music_started = true
	main._set_music_track(main.MARSHAL_MUSIC_PATH, main.MARSHAL_MUSIC_PATH)
	announce()


# ------------------------------------------------------------------ the Mayor

func _fight() -> void:
	stage = "boss"
	clock = 0.0
	main.marshal.global_position = main._ground_at(MAYOR_AT + Vector3(-0.6, 0, 3.4))
	wake_boss(main.MAYOR_MUSIC_PATH)


func summoned(count: int) -> void:
	var p: Vector3 = main.player.global_position
	for i in mini(count, 4):
		var side := -1.0 if i % 2 else 1.0
		var at := Vector3(6.2 * side, 0, clampf(p.z + [-7.0, -4.0, 6.0, 9.0][i], -26.0, 18.0))
		_ayes.append(rise(at, [1, 4, 6, 9][i]))
	if not _hinted:
		_hinted = true
		main.hud.show_message("The ayes carry him. Put his neighbors down and he'll bleed.", 4.0)


## Every neighbor still standing votes for him, and a bullet hardly counts against that.
func _vote(_delta: float) -> void:
	var b: Node3D = main.marshal
	var up := []
	for e in _ayes:
		if is_instance_valid(e) and not e.dead:
			up.append(e)
	_ayes = up
	b.armor = 1.0 if up.is_empty() else 0.22
	while _cords.size() < 4:
		var c := MeshInstance3D.new()
		var cyl := CylinderMesh.new()
		cyl.top_radius = 0.018
		cyl.bottom_radius = 0.018
		cyl.height = 1.0
		cyl.radial_segments = 6
		cyl.material = Vfx._glow_material(Color(0.55, 1.0, 0.85), 2.4)
		c.mesh = cyl
		c.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		main.level_root.add_child(c)
		_cords.append(c)
	for i in 4:
		var c: MeshInstance3D = _cords[i]
		c.visible = i < up.size() and not b.dead
		if c.visible:
			var from: Vector3 = up[i].global_position + Vector3(0, 1.25, 0)
			var to: Vector3 = b.global_position + Vector3(0, 1.45, 0)
			var d := to - from
			var y := d.normalized()
			var x := y.cross(Vector3.UP).normalized()
			var w := 1.0 + 0.5 * sin(clock * 9.0 + i)
			c.global_transform = Transform3D(Basis(x * w, y * d.length(), x.cross(y) * w), (from + to) * 0.5)


func boss_down() -> void:
	stage = "ring"
	for c in _cords:
		c.visible = false
	for e in main._live_husks():
		e.call("_die")
	main._set_music_track(main.SALTWELL_MUSIC_PATH, main.TOWN_MUSIC_PATH)
	say("s9_bell", 6.0)
	announce()
	var p: Node3D = main.player
	p.reserve_ammo = maxi(p.reserve_ammo, 6)


func _bell_hit(at: Vector3) -> void:
	var b: AshBell = main.ash_bell_node
	b.shove(2.6)
	main.play_sfx_at(sfx("train_bell_hit"), at, 0.0, 0.8)
	if stage != "ring":
		return
	rounds += 1
	play("great_toll", main.bell_position + Vector3(0, 2, 0), -3.0, 1.35, 30.0)
	shake(0.3)
	EnemyShot.eruption(main, main._ground_at(main.bell_position + Vector3(0, 0, 0.6)), Color(1.0, 0.86, 0.6), 1.8)
	for l in _lamps:
		var tw := create_tween()
		tw.tween_property(l, "light_energy", 4.2, 0.08)
		tw.tween_property(l, "light_color", Color(0.62, 0.86, 0.80).lerp(Color(1.0, 0.72, 0.42), rounds / 3.0), 0.4)
		tw.tween_property(l, "light_energy", 1.7, 0.8)
	announce(false)
	if rounds >= ROUNDS:
		stage = "done"
		if await wait(2.4):
			finish("saltwell_end", _stage_end, 10)


# ------------------------------------------------------------------ scenes

func stage_intro(d: CineDirector) -> void:
	var m := mara.global_position
	var h := Vector3(0, 1.5, 0)
	main._hide_lantern_for(d, 28.0)
	d.shot(6.8, Vector3(3.4, 1.0, 39.5), Vector3(-0.4, 4.2, 27.0), Vector3(1.8, 1.5, 33.0), Vector3(-0.2, 3.6, 12.0), 46.0, 42.0)
	d.shot(7.4, m + Vector3(0.9, 1.56, -1.75), m + h, m + Vector3(0.65, 1.56, -1.4), m + h, 34.0, 28.0)
	d.shot(7.8, Vector3(3.4, 2.1, 20.0), Vector3(-1.5, 1.6, -12.0), Vector3(1.6, 5.2, 6.0), Vector3(0.0, 2.8, -30.0), 50.0, 44.0)
	d.shot(6.0, SWING + Vector3(-3.6, 1.1, 3.4), SWING + Vector3(0, 1.0, 0), SWING + Vector3(-2.4, 0.95, 2.3), SWING + Vector3(0, 0.85, 0), 40.0, 34.0)


func _stage_mayor(d: CineDirector) -> void:
	var b: Node3D = main.marshal
	b.visible = true
	b.set("scripted", true)
	var at: Vector3 = main._ground_at(MAYOR_AT)
	b.global_position = at
	main._face(b, Vector3(0.4, 0, -16.0))
	b.call("play_anim", "talk")
	var face := at + Vector3(0, 1.72, 0)
	mara.visible = false
	var step: Vector3 = main._ground_at(Vector3(-2.6, 0, -30.6))
	mara = person(main.MARA, 1.66, step, Vector3(-1.4, 0, -20.0), {"idle": ["res://assets/anim/ual1.glb", "Idle_Talking"], "rest": ["res://assets/anim/ual1.glb", "Idle_Torch"]}, "idle")
	lamp(Vector3(0.5, 1.8, -1.4), Color(0.80, 0.95, 0.92), 0.6, 3.2, false, mara).light_volumetric_fog_energy = 0.0
	main._hide_lantern_for(d, 46.0)
	main.player.global_position = Vector3(0.6, 0.05, -10.0)
	var watch := []
	for i in FOLK.size():
		var e: Node3D = main._make_husk(FOLK[i][3], [1, 2, 4, 5, 6, 8, 9, 10, 12, 13][i])
		main._face(e, Vector3(0.6, 0, -13.0))
		watch.append(e)
	d.shot(4.2, Vector3(-1.8, 2.0, -20.0), Vector3(3.6, 1.2, -4.0), Vector3(1.4, 2.0, -20.0), Vector3(-3.2, 1.3, 0.0), 50.0, 46.0)
	d.shot(5.6, at + Vector3(-1.5, 0.9, 4.6), at + Vector3(0, 1.4, 0), at + Vector3(-1.1, 1.2, 3.4), at + Vector3(0, 1.5, 0), 42.0, 36.0)
	d.shot(6.6, at + Vector3(-0.75, 1.72, 1.7), face, at + Vector3(-0.5, 1.72, 1.35), face, 32.0, 27.0)
	d.shot(4.8, Vector3(-7.0, 1.5, 6.6), Vector3(-9.1, 1.4, 3.4), Vector3(-6.4, 1.5, 5.4), Vector3(-9.1, 1.45, 3.2), 42.0, 36.0)
	d.shot(8.6, at + Vector3(0.9, 1.6, 1.7), face, at + Vector3(0.55, 1.68, 1.3), face, 34.0, 27.0)
	d.shot(7.4, step + Vector3(0.75, 1.5, 1.7), step + Vector3(0, 1.45, 0), step + Vector3(0.5, 1.52, 1.35), step + Vector3(0, 1.5, 0), 34.0, 27.0)
	d.shot(3.2, step + Vector3(3.0, 2.2, 5.0), step + Vector3(0.6, 1.2, 0), step + Vector3(2.6, 2.0, 4.4), step + Vector3(0.6, 1.2, 0), 44.0, 42.0)
	d.shot(5.6, Vector3(1.8, 2.8, -26.0), Vector3(0.4, 1.0, -8.0), Vector3(0.8, 4.6, -28.0), Vector3(0.0, 1.0, -8.0), 54.0, 60.0)
	d.beat(41.8, func() -> void: b.call("play_anim", "taunt", 0.8, true))
	d.sound(44.3, main.HUSK_SFX if "HUSK_SFX" in main else main.GRAVE_RISE_SFX, 0.8, -4.0)
	d.on_cleanup(func() -> void:
		for e in watch:
			if is_instance_valid(e):
				main.husks.erase(e)
				e.queue_free()
		if is_instance_valid(b):
			b.call("play_anim", "idle"))


func _stage_end(d: CineDirector) -> void:
	main.marshal.visible = false
	main._hide_lantern_for(d, 46.0)
	main.player.global_position = Vector3(0.0, 0.05, 24.0)
	for l in _lamps:
		l.light_color = Color(1.0, 0.74, 0.46)
		l.light_energy = 1.9
	for i in folk.size():
		var n: Node3D = folk[i]
		n.process_mode = Node.PROCESS_MODE_INHERIT
		n.visible = true
		if i < FOLK.size():
			n.global_position = main._ground_at(FOLK[i][3])
		main._face(n, Vector3(0, 0, -16.0))
		act(n, "idle")
	_walkers.clear()
	var keep: Node3D = folk[0]
	var ka := keep.global_position
	main._face(keep, ka + Vector3(5, 0, 1.0))
	d.shot(6.6, ka + Vector3(2.1, 1.6, 0.9), ka + Vector3(0, 1.55, 0), ka + Vector3(1.6, 1.62, 0.65), ka + Vector3(0, 1.6, 0), 34.0, 29.0)
	d.shot(6.8, Vector3(-1.4, 2.4, -20.0), Vector3(1.0, 1.4, 0.0), Vector3(0.8, 4.4, -23.0), Vector3(0.4, 1.0, 2.0), 52.0, 56.0)
	for i in folk.size():
		d.beat(5.2 if i == 0 else 7.2 + i * 0.55, fold.bind(folk[i]))
	mara.visible = false
	var at: Vector3 = main._ground_at(Vector3(-1.2, 0, -21.0))
	mara = person(main.MARA, 1.66, at, at + Vector3(0.6, 0, 6.0), {"idle": ["res://assets/anim/ual1.glb", "Idle_Talking"], "still": ["res://assets/anim/ual1.glb", "Idle"]}, "still")
	lamp(Vector3(0.7, 1.7, -1.3), Color(1.0, 0.80, 0.60), 0.55, 3.2, false, mara).light_volumetric_fog_energy = 0.0
	var h := Vector3(0, 1.5, 0)
	var hand := hand_of(mara)
	d.shot(4.2, hand + Vector3(0.35, 0.12, 0.95), hand, hand + Vector3(0.25, 0.10, 0.75), hand, 32.0, 26.0)
	d.beat(14.2, func() -> void: _crumble(4.0))
	d.shot(9.4, at + Vector3(0.95, 1.58, 1.9), at + h, at + Vector3(0.65, 1.58, 1.45), at + h, 34.0, 28.0)
	d.beat(17.4, func() -> void: act(mara, "idle", 0.8))
	d.shot(5.4, at + Vector3(-1.6, 1.7, -2.4), at + Vector3(0.6, 1.4, 6.0), at + Vector3(-1.3, 1.65, -1.9), at + Vector3(0.5, 1.4, 6.0), 44.0, 40.0)
	d.shot(5.2, at + Vector3(0.75, 1.56, 1.35), at + h, at + Vector3(0.5, 1.56, 1.05), at + h, 32.0, 27.0)
	d.shot(7.0, at + Vector3(2.0, 1.9, 5.0), at + Vector3(0, 1.3, 0), at + Vector3(4.0, 7.5, 13.0), at + Vector3(0, 2.0, -4.0), 44.0, 52.0)
	d.sound(39.4, sfx("bell_knocks"), 0.8, -8.0)


## Three fingers of her left hand, for four seconds, are ash.
func _crumble(secs: float) -> void:
	var p := GPUParticles3D.new()
	p.amount = 60
	p.lifetime = 1.8
	p.local_coords = false
	var pm := ParticleProcessMaterial.new()
	pm.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_SPHERE
	pm.emission_sphere_radius = 0.045
	pm.direction = Vector3(0.4, -0.3, 0.2)
	pm.spread = 40.0
	pm.initial_velocity_min = 0.04
	pm.initial_velocity_max = 0.16
	pm.gravity = Vector3(0.12, -0.25, 0)
	pm.turbulence_enabled = true
	pm.turbulence_noise_strength = 0.4
	pm.scale_min = 0.4
	pm.color_ramp = Vfx._ramp([[0.0, Color(0.62, 0.60, 0.58, 1)], [0.7, Color(0.5, 0.48, 0.46, 0.9)], [1.0, Color(0.4, 0.4, 0.4, 0)]])
	p.process_material = pm
	var q := QuadMesh.new()
	q.size = Vector2(0.012, 0.012)
	var m := StandardMaterial3D.new()
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
	m.vertex_color_use_as_albedo = true
	q.material = m
	p.draw_pass_1 = q
	main.level_root.add_child(p)
	p.global_position = hand_of(mara) + Vector3(0, -0.05, 0)
	play("ash_fold", p.global_position, -14.0, 1.6)
	await get_tree().create_timer(secs, false).timeout
	if is_instance_valid(p):
		p.emitting = false
