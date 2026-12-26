class_name Chapter7
extends Node
## Chapter VII, "Number Nine": the night train that went into Coffin Creek on Christmas Eve 1888
## with forty-three aboard, and never stopped running. Wren telephones the old halt with what they
## did: Tolland stood behind the telegraph key while they sent "line clear" over a trestle they knew
## was out. Eli boards, goes forward car by car, puts the angry passengers down and lets the patient
## ones off, fights the Conductor on the ore flats, and with Wren's brother Daniel at the firebox
## pulls the brake and rings the engine bell three times, a train's length short of the drop.

const START := Vector3(4.4, 0.0, 52.9)
const PHONE := Vector3(6.02, 1.45, 58.6)
const GATE := Vector3(1.9, 0.0, 65.0)
const SPEED := 22.0
const COUNTDOWN := 85.0
const SIT_FWD := 0.30            # the sitting pose carries the hips this far behind the root

const LINES := {
	"n9_phone_1": "Wren: Eli. Before you get on that train, there's something I've got to tell you. And I can't say it looking at you.",
	"n9_phone_2": "Wren: I was on the telegraph key that night. The trestle was out. I knew it was out. Tolland stood behind my chair with his hand on my shoulder... and I sent two words. Line clear.",
	"n9_phone_3": "Wren: My brother Danny was firing that engine. He was nineteen. It still runs, Eli. Every night, right past my window. Stop it. Please.",
	"n9_phone_4": "Wren: The engine bell is one of Tolland's. Cinder silver. That's what holds them. Somebody living has to pull the brake... and ring that bell out. Three times.",
	"vail_aboard": "The Conductor: All aboard! All aboard!",
	"n9_eli_board": "Eli: Stove's warm. Coffee's warm. Nobody's been aboard this thing in three years.",
	"vail_tickets": "The Conductor: Tickets... please.",
	"vail_seat": "The Conductor: Good evening, sir. You are aboard Number Nine, and we are running four minutes late. Nobody... leaves their seat.",
	"n9_eli_wire": "Eli: \"Trestle out at Coffin Creek. Hold Number Nine.\" It's signed for. He knew. He knew... and he let her run.",
	"vail_mail": "The Conductor: You have been reading the company's mail. I had the cord in my hand, sir. I looked at my watch. We had never once been late.",
	"n9_eli_wait": "Eli: These ones aren't fighting. They're just waiting for somebody to punch their ticket.",
	"n9_fare_drummer": "The drummer: Buttons and hooks. That's my line. I promised my wife I'd be home to light the tree. Is this it? Is this my stop?",
	"n9_fare_lady": "The lady: I kept asking him, is it much farther? He always said, just around the bend, ma'am. Thank you, dear. I'm so tired of sitting.",
	"n9_fare_miner": "The miner: Drew my last pay that morning. Every cent's still in my boot. You take it, son. It don't spend where I'm going.",
	"n9_fare_soldier": "The soldier: I wrote my mother I'd be in on the night train. I guess she's quit meeting it by now.",
	"n9_fare_child": "A child: Mister? The man said I was little enough to ride for free. Does that mean I don't get to get off?",
	"n9_eli_first": "Eli: No, ma'am. It means you get to go first.",
	"vail_fares": "The Conductor: Those fares are mine to collect! Come out onto the open cars, sir. We shall settle yours.",
	"vail_tunnel": "The Conductor: Mind your head, sir. Tunnel.",
	"n9_dan_warm": "Daniel: You ain't one of his. You're warm. Trestle's two minutes on, mister, and that brake won't move for a dead man's hand!",
	"n9_dan_shoot": "Daniel: She's dragging! Now the bell! Shoot the bell!",
	"n9_dan_one": "Daniel: That's one!",
	"n9_dan_two": "Daniel: Two! Again, mister! Again!",
	"vail_stop": "Ambrose Vail: Is this... my stop?",
}
const PHONE_CALL := ["n9_phone_1", "n9_phone_2", "n9_phone_3", "n9_phone_4"]
## Who still sits in the diner, waiting to be let off. The child's seat is empty but for a doll.
const FARES := [
	{"id": "drummer", "who": "the drummer", "model": "western_cowboy_rigged.glb", "row": 3, "side": 1.0, "end": -1.0, "tall": 1.74},
	{"id": "lady", "who": "the lady in the veil", "model": "res://assets/models/actors/choir.glb", "row": 2, "side": -1.0, "end": 1.0, "tall": 1.64},
	{"id": "miner", "who": "the miner", "model": "res://assets/models/actors/foreman.glb", "row": 1, "side": 1.0, "end": 1.0, "tall": 1.76},
	{"id": "soldier", "who": "the soldier", "model": "creepy_villager.glb", "row": 1, "side": -1.0, "end": -1.0, "tall": 1.78},
	{"id": "child", "who": "the empty seat", "model": "", "row": 0, "side": 1.0, "end": -1.0, "tall": 1.1},
]
const TELEGRAM := "WESTERN DIVISION   ·   24 DEC 1888   ·   9.52 PM\n\nTO CONDUCTOR NO. 9, EASTBOUND\n\nTRESTLE OUT AT COFFIN CREEK STOP HOLD NUMBER NINE AT RED HOLLOW STOP DO NOT PROCEED STOP\n\nRECEIVED AND SIGNED FOR:  A. VAIL\n\nBeneath it, in another hand:\n\"The castings must reach the foundry by morning. The line is clear.   S. T.\""

var main: Node
var train: NumberNine
var country: RailCountry
## halt, board, aboard, coach, mail, sorting, diner, flats, boss, engine, cab, bell, last, done
var stage := "halt"
var halt: Node3D
var mara: Node3D
var daniel: Node3D
var vail: Node3D
var fares := {}
var punched: Array = []
var clock := 0.0
var bells := 0
var _sitters: Array = []
var _wave := 0
var _foes: Array = []
var _voice: AudioStreamPlayer
var _said := {}
var _loops := {}
var _moon: DirectionalLight3D
var _env: Environment
var _fill: OmniLight3D
var _snow_fall: GPUParticles3D
var _streaks: GPUParticles3D
var _phone_ring: AudioStreamPlayer3D
var _gate_block: StaticBody3D
var _wall_ahead: StaticBody3D
var _speed_tw: Tween
var _dark := 0.0
var _dawn := 0.0
var _calling := false
var _t := 0.0
var _q := 2
var _cam_base := 0.0
var _shake_t := 0.0
var _tunnel_due := false
var _tunnel_said := false
var _last_tick := -1
var _fare_talking := false
var _bell_glow: OmniLight3D
var _aboard := {}


# ------------------------------------------------------------------ building

func setup(m: Node) -> void:
	main = m
	name = "Chapter VII director"
	_q = clampi(int(Settings.data.get("quality", 2)), 0, 3)
	_env = main.world_environment.environment
	_night()
	country = RailCountry.new()
	main.level_root.add_child(country)
	country.build()
	train = NumberNine.new()
	main.level_root.add_child(train)
	train.build()
	train.bell_body.set_meta("on_shot", _bell_hit)
	_build_halt()
	_build_weather()
	_seat_the_coach()
	_seat_the_diner()
	_build_daniel()
	_wall_ahead = train.block("Nobody passes yet", Vector3(-1.9, 0, -2.0), Vector3(1.9, 3, -1.7), NumberNine.RAILS)
	for id in ["train_inside", "train_outside", "train_tunnel"]:
		var p := AudioStreamPlayer.new()
		var s := (load("res://audio/sfx/%s.ogg" % id) as AudioStreamOggVorbis).duplicate() as AudioStreamOggVorbis
		s.loop = true
		p.stream = s
		p.bus = "Ambience"
		p.volume_db = -60.0
		add_child(p)
		_loops[id] = p
	Nav.area = AABB(Vector3(-3.0, -1.0, -61.0), Vector3(6.0, 4.0, 127.0))
	Nav.radius = 0.3
	_arm_when_baked()


func _arm_when_baked() -> void:
	while not Nav.ready:
		await get_tree().process_frame
		if not is_instance_valid(train):
			return
	train.arm_doors()


func _night() -> void:
	NightTown._sky_and_light(_env, main.sun_light)
	_moon = main.sun_light.get_parent().get_node("Moonlight")
	_moon.rotation_degrees = Vector3(-38.0, 62.0, 0.0)
	_moon.light_color = Color(0.70, 0.79, 1.0)
	_moon.light_energy = 0.95
	_moon.shadow_enabled = true
	_moon.directional_shadow_max_distance = 70.0
	_moon.light_volumetric_fog_energy = 0.5
	# The world moves; a baked bounce would smear along behind it, on Ultra too.
	_env.sdfgi_enabled = false
	_env.set_meta("wants_sdfgi", false)
	_env.adjustment_enabled = true
	_env.adjustment_saturation = 0.86
	_env.volumetric_fog_albedo = Color(0.58, 0.62, 0.72)
	_env.volumetric_fog_density = 0.0035
	# Haze has to lie on the sky as well, or everything far off stands white against black.
	_env.fog_sky_affect = 0.75
	_env.volumetric_fog_sky_affect = 1.0
	var ca := main.world_environment.camera_attributes as CameraAttributesPractical
	if ca:
		ca.auto_exposure_scale = 0.24
		ca.auto_exposure_max_sensitivity = 180.0
	_light(0.0, 0.0)


## Night, tunnel dark and Christmas morning, all from two numbers.
func _light(dark: float, dawn: float) -> void:
	_dark = dark
	_dawn = dawn
	_env.background_energy_multiplier = lerpf(0.10, 0.62, dawn) * (1.0 - 0.9 * dark)
	_env.ambient_light_energy = lerpf(0.20, 0.42, dawn) * (1.0 - 0.86 * dark)
	_env.tonemap_exposure = lerpf(1.2, 1.05, dawn)
	_env.fog_light_color = Color(0.042, 0.056, 0.098).lerp(Color(0.62, 0.42, 0.34), dawn)
	_env.fog_density = lerpf(0.0058, 0.0032, dawn)
	_env.fog_sun_scatter = 0.25 * dawn
	if _env.sky and _env.sky.sky_material is PanoramaSkyMaterial:
		(_env.sky.sky_material as PanoramaSkyMaterial).energy_multiplier = lerpf(0.10, 0.75, dawn)
	_moon.light_energy = 0.95 * (1.0 - dark) * (1.0 - dawn)
	_moon.shadow_enabled = _moon.light_energy > 0.02
	var sun: DirectionalLight3D = main.sun_light
	sun.visible = dawn > 0.01
	if sun.visible:
		# Up ahead, over the far side of Coffin Creek.
		sun.rotation_degrees = Vector3(-7.0, 186.0, 0.0)
		sun.light_color = Color(1.0, 0.62, 0.38)
		sun.light_energy = 1.5 * dawn
		sun.shadow_enabled = true
		sun.directional_shadow_max_distance = 90.0


func _build_halt() -> void:
	halt = Node3D.new()
	halt.name = "Red Hollow halt"
	halt.position = Vector3(0, 0, 60)
	main.level_root.add_child(halt)
	halt.set_meta("no_auto_collide", true)
	PropKit.place(halt, "halt", Vector3.ZERO, 0.0, PropKit.TRAIN)
	PropKit.place(halt, "halt_snow", Vector3.ZERO, 0.0, PropKit.TRAIN)
	PropKit.place(halt, "semaphore", Vector3(-3.4, 0, -16.0), 0.0, PropKit.TRAIN)
	PropKit.place(halt, "telephone", Vector3(6.17, 1.45, -1.4), -PI * 0.5, PropKit.TRAIN)
	for s in [[Vector3(2.05, -0.3, -7.5), Vector3(6.4, 0.0, 7.5), "Platform floor", 1], [Vector3(6.1, 0, -3.3), Vector3(6.4, 3, 3.3), "Shelter wall", 1],
			[Vector3(4.8, 0, -3.3), Vector3(6.2, 3, -3.1), "Shelter wall", 1], [Vector3(4.8, 0, 3.1), Vector3(6.2, 3, 3.3), "Shelter wall", 1],
			[Vector3(5.6, 0, -1.2), Vector3(6.1, 0.5, 1.2), "Bench", 1], [Vector3(6.4, 0, -7.6), Vector3(6.7, 3, 7.6), "Edge", 2],
			[Vector3(2.0, 0, -7.7), Vector3(6.6, 3, -7.5), "Edge", 2], [Vector3(2.0, 0, 7.5), Vector3(6.6, 3, 7.7), "Edge", 2],
			[Vector3(1.9, 0, -7.6), Vector3(2.1, 3, 4.35), "Edge", 2], [Vector3(1.9, 0, 5.65), Vector3(2.1, 3, 7.6), "Edge", 2]]:
		var body := StaticBody3D.new()
		body.name = s[2]
		body.collision_layer = s[3]
		body.collision_mask = 0
		body.set_meta("surface", "wood")
		var cs := CollisionShape3D.new()
		var sh := BoxShape3D.new()
		sh.size = (s[1] - s[0]).abs()
		cs.shape = sh
		body.add_child(cs)
		body.position = (s[0] + s[1]) * 0.5
		halt.add_child(body)
	var plank := PropKit.place(halt, "gangplank", Vector3(1.62, 0.0, 5.0), PI * 0.5, PropKit.TRAIN)
	plank.name = "Boarding plank"
	train.block("Boarding floor", Vector3(1.1, -0.2, 64.4), Vector3(2.2, 0.0, 65.6))
	# The caboose's own step rails leave a gap on this side until he is aboard.
	for b in train.solids.get_children():
		if String(b.name).begins_with("Platform rail") and b.position.x > 0.0 and b.position.z > 64.0:
			b.collision_layer = 0
			_gate_block = b
	for spot in [Vector3(4.0, 2.05, -2.2), Vector3(4.0, 2.05, 2.2)]:
		var lamp := PropKit.place(halt, "car_lamp", spot, 0.0, PropKit.TRAIN)
		var l := OmniLight3D.new()
		l.light_color = NumberNine.WARM
		l.light_energy = 2.0
		l.omni_range = 8.0
		l.shadow_enabled = _q >= 1 and spot.z > 0.0
		l.position.y = -0.55
		lamp.add_child(l)
	mara = main._spawn_street_mara(Vector3(3.6, 0, 60.4), Vector3(2.9, 0, 54.0), "Idle_Torch")
	mara.name = "Mara (halt)"
	mara.reparent(halt)
	_phone_ring = AudioStreamPlayer3D.new()
	_phone_ring.stream = load("res://audio/sfx/old_phone.ogg")
	_phone_ring.unit_size = 5.0
	_phone_ring.bus = "SFX"
	_phone_ring.position = Vector3(6.0, 1.45, -1.4)
	halt.add_child(_phone_ring)
	country.ride(halt)


func _build_weather() -> void:
	var hi: float = [0.35, 0.6, 1.0, 1.4][_q]
	_snow_fall = Winter.snowfall(int(1500 * hi), Vector3(16, 0.5, 16), 9.0)
	main.level_root.add_child(_snow_fall)
	_snow_fall.position = Vector3(3, 9, 58)
	# Under way the same snow comes level and fast.
	_streaks = Winter.snowfall(int(2600 * hi), Vector3(13, 5.5, 4), 5.0)
	_streaks.name = "Driven snow"
	_streaks.lifetime = 1.9
	_streaks.preprocess = 1.9
	_streaks.emitting = false
	_streaks.transform_align = GPUParticles3D.TRANSFORM_ALIGN_Z_BILLBOARD_Y_TO_VELOCITY
	_streaks.visibility_aabb = AABB(Vector3(-20, -10, -8), Vector3(40, 20, 60))
	var pm := _streaks.process_material as ParticleProcessMaterial
	pm.direction = Vector3(0.02, -0.06, 1.0)
	pm.spread = 1.6
	pm.initial_velocity_min = SPEED * 0.92
	pm.initial_velocity_max = SPEED * 1.12
	pm.turbulence_enabled = false   # at this speed it only throws the streaks askew
	var qm := _streaks.draw_pass_1 as QuadMesh
	qm.size = Vector2(0.026, 0.42)
	(qm.material as StandardMaterial3D).billboard_mode = BaseMaterial3D.BILLBOARD_DISABLED
	(qm.material as StandardMaterial3D).cull_mode = BaseMaterial3D.CULL_DISABLED
	(qm.material as StandardMaterial3D).albedo_color.a = 0.55
	main.level_root.add_child(_streaks)
	# A breath of moonlight that goes where he goes, so black coats read against black hills.
	_fill = OmniLight3D.new()
	_fill.name = "Eli's lantern"
	_fill.light_color = Color(1.0, 0.72, 0.46)
	_fill.light_energy = 0.5
	_fill.omni_range = 5.5
	_fill.position = Vector3(-0.3, 1.1, -0.2)
	main.player.add_child(_fill)


# ------------------------------------------------------------------ the passengers

func _seat(e: Node3D, x: float, z: float, facing_back: bool) -> void:
	var f := 1.0 if facing_back else -1.0      # +Z or -Z
	e.global_position = Vector3(x, 0.0, z + SIT_FWD * f)
	e.rotation.y = PI if facing_back else 0.0


## Nine of the forty-three, sitting straight up with their hands on their knees.
func _seat_the_coach() -> void:
	var z: float = NumberNine.CARS.coach
	var i := 0
	for spot in [[1, 1.42], [3, -1.42], [2, 1.02], [4, 1.42], [5, -1.02], [6, 1.42], [7, -1.42], [8, 1.1], [0, -1.1]]:
		var e: Node3D = main._make_husk(Vector3(0, 0, z), 40 + i * 5 + (1 if i % 2 == 0 else 0))
		main.husks.erase(e)
		e.set("variant", "")
		e.set_physics_process(false)
		e.set("scripted", true)
		e.process_mode = Node.PROCESS_MODE_PAUSABLE
		e.set_collision_layer_value(1, false)
		_seat(e, spot[1], z + NumberNine.COACH_ROWS[8 - int(spot[0])], spot[1] < 0.0)
		e.call("play_anim", "sit", 1.0, true)
		_sitters.append(e)
		i += 1


func _rise(e: Node3D, delay: float) -> void:
	await get_tree().create_timer(delay, false).timeout
	if not is_instance_valid(e) or not main.game_started:
		return
	e.call("play_anim", "stand", 1.15, true)
	main.play_sfx_at(main.GRAVE_RISE_SFX, e.global_position + Vector3(0, 1, 0), -9.0, randf_range(1.0, 1.15))
	var aisle := Vector3(0.0, 0.05, e.global_position.z + (0.35 if e.global_position.x > 0 else -0.35))
	var tw := e.create_tween()
	tw.tween_interval(0.7)
	tw.tween_property(e, "global_position", aisle, 0.85).set_trans(Tween.TRANS_SINE)
	await tw.finished
	if not is_instance_valid(e):
		return
	e.set_collision_layer_value(1, true)
	e.set_physics_process(true)
	e.set("scripted", false)
	main.husks.append(e)
	e.set_active(true)


func _wake_wave() -> void:
	var sizes := [3, 3, 3]
	_foes.clear()
	for k in sizes[_wave]:
		if _sitters.is_empty():
			break
		# The nearest first, so nobody comes at his back out of a row he has already passed.
		_sitters.sort_custom(func(a, b): return a.global_position.z > b.global_position.z)
		var e: Node3D = _sitters.pop_front()
		_foes.append(e)
		_rise(e, 0.5 + k * 0.7)
	_wave += 1


func _seat_the_diner() -> void:
	var z: float = NumberNine.CARS.diner
	for f in FARES:
		var at := Vector3(1.22 * f.side, 0, z + NumberNine.TABLE_ROWS[f.row] + 0.66 * f.end)
		var root := Node3D.new()
		root.name = "Fare " + f.id
		main.level_root.add_child(root)
		root.position = at
		if f.model != "":
			var m := ActorRig.load_character(f.model, f.tall)
			root.add_child(m)
			ActorRig.retarget_cached("res://assets/anim/ual1.glb", "Sitting_Idle", m, f.model, "sit")
			var ap := ActorRig.player_of(m)
			if ap and ap.has_animation("sit"):
				ap.get_animation("sit").loop_mode = Animation.LOOP_LINEAR
				ap.play("sit")
				ap.seek(randf() * 2.0)
				ap.speed_scale = 0.7
			# Scans face +Z: turn each to look across the table.
			m.rotation.y = PI if f.end > 0 else 0.0
			m.position.z = -SIT_FWD * f.end
			_ghost(m, f.id)
		else:
			var doll := PropKit.place(root, "doll", Vector3(0, 0.50, 0), 0.0 if f.end < 0 else PI, PropKit.TRAIN)
			doll.scale = Vector3.ONE * 1.1
		var l := OmniLight3D.new()
		l.name = "Cold light"
		l.light_color = Color(0.55, 0.78, 1.0)
		l.light_energy = 0.38
		l.omni_range = 2.2
		l.position = Vector3(-0.35 * f.side, 1.35, -0.45 * f.end)
		root.add_child(l)
		fares[f.id] = root


## Three years in the cold: the colour gone out of their clothes, frost on the shoulders.
func _ghost(m: Node3D, id: String) -> void:
	for mi in m.find_children("*", "MeshInstance3D", true, false):
		for si in (mi as MeshInstance3D).mesh.get_surface_count():
			var src := (mi as MeshInstance3D).get_active_material(si) as BaseMaterial3D
			if src == null:
				continue
			var d := src.duplicate() as BaseMaterial3D
			d.albedo_color = d.albedo_color * (Color(0.13, 0.13, 0.17) if id == "lady" else Color(0.60, 0.68, 0.80))
			d.albedo_color.a = 1.0
			d.roughness = maxf(d.roughness, 0.8)
			d.rim_enabled = true
			d.rim = 0.7
			d.rim_tint = 0.1
			if id == "soldier":
				d.emission_enabled = false
			(mi as MeshInstance3D).set_surface_override_material(si, d)


func _build_daniel() -> void:
	daniel = Node3D.new()
	daniel.name = "Daniel Wren"
	main.level_root.add_child(daniel)
	daniel.position = Vector3(-0.62, 0.0, NumberNine.LOCO - 0.55)
	var file := "gunnar_gunslinger.glb"
	var m := ActorRig.load_character(file, 1.72)
	daniel.add_child(m)
	for a in [["Idle_Talking", "talk"], ["Idle", "idle"]]:
		ActorRig.retarget_cached("res://assets/anim/ual1.glb", a[0], m, file, a[1])
	var ap := ActorRig.player_of(m)
	if ap and ap.has_animation("talk"):
		ap.get_animation("talk").loop_mode = Animation.LOOP_LINEAR
		ap.play("talk")
	m.rotation.y = deg_to_rad(28.0)
	_ghost(m, "daniel")


## Shows once, behind the loading screen, whatever would otherwise be drawn for the first time in
## the middle of play and hold the picture for a second: every kind of country, the gold, a fading
## passenger, the ring of the bell.
func warm() -> void:
	var cam: Camera3D = main.player.camera
	var ghosts := []
	for id in ["drummer", "lady", "miner", "child"]:
		var g: Node3D = fares[id].duplicate()
		main.level_root.add_child(g)
		g.global_position = cam.global_transform * Vector3(ghosts.size() - 1.0, -1.5, -4.0)
		for mi in g.find_children("*", "GeometryInstance3D", true, false):
			mi.transparency = 0.5
		g.add_child(_gold(Vector3(0, 0.9, 0), 60, 0.4))
		ghosts.append(g)
	Vfx.impact(main, cam.global_transform * Vector3(0, 0, -3), Vector3.UP, "metal")
	_ring_wave()
	train.braking = true
	var before := {}
	for kind in country._pool:
		for n in country._pool[kind]:
			before[n] = n.position
			n.position = Vector3(0, 0, 40.0)
			n.visible = true
	for _f in 5:
		await RenderingServer.frame_post_draw
	for n in before:
		n.visible = false
		n.position = before[n]
	train.braking = false
	for g in ghosts:
		g.queue_free()


# ------------------------------------------------------------------ speech

func say(id: String, delay := 0.0, once := true) -> void:
	if once and _said.has(id):
		return
	_said[id] = true
	if delay > 0.0:
		await get_tree().create_timer(delay, false).timeout
	if not is_instance_valid(main) or not main.game_started:
		return
	var path := "res://audio/vo/%s.ogg" % id
	var len := 4.0
	if _voice == null:
		_voice = AudioStreamPlayer.new()
		_voice.bus = "Voice"
		add_child(_voice)
	if ResourceLoader.exists(path):
		_voice.stream = load(path)
		len = _voice.stream.get_length()
		_voice.play()
	main.hud.show_message(LINES[id], len + 0.5)


func _sfx(id: String) -> AudioStream:
	return load("res://audio/sfx/%s.ogg" % id)


# ------------------------------------------------------------------ what to do next

func objective_text() -> String:
	match stage:
		"halt": return "Answer the telephone in the shelter"
		"board": return "Board Number Nine"
		"aboard": return "Go forward through the train"
		"coach": return "Put the passengers down"
		"mail": return "Find the conductor's strongbox in the mail car"
		"sorting": return "Clear the mail car"
		"diner": return "Punch the tickets of those who are waiting (%d/%d)" % [punched.size(), FARES.size()]
		"flats": return "Fight your way forward across the ore flats"
		"boss": return "Defeat the Conductor"
		"engine": return "Climb over the tender to the engine"
		"cab": return "Pull the brake  ·  Coffin Creek in %s" % _clock_text()
		"bell": return "Climb out along the boiler and shoot the engine bell (%d/3)  ·  %s" % [bells, _clock_text()]
		"last": return "One ticket left. Walk back to the Conductor"
	return ""


func _clock_text() -> String:
	var s := maxi(0, int(ceil(clock)))
	return "%d:%02d" % [s / 60, s % 60]


## Whatever he could put his hand to from here: {key text, what it does}. Empty when nothing.
func spot(at: Vector3) -> Dictionary:
	match stage:
		"halt":
			if not _calling and _near(at, PHONE, 2.3):
				return {"text": "Answer the telephone", "do": _answer}
		"board":
			if _near(at, GATE, 1.7):
				return {"text": "Board Number Nine", "do": _depart}
		"mail":
			if _near(at, _box(), 2.0):
				return {"text": "Open the strongbox", "do": _open_box}
		"diner":
			var f := _fare_near(at)
			if f != "" and not _fare_talking:
				return {"text": "Punch the ticket of %s" % _fare(f).who, "do": _punch.bind(f)}
		"cab":
			if clock < COUNTDOWN - 4.0 and _near(at, NumberNine.BRAKE, 2.6):
				return {"text": "Pull the brake", "do": _pull_brake}
		"last":
			if vail and _near(at, vail.global_position, 2.4):
				return {"text": "Punch Ambrose Vail's ticket", "do": _finish}
	return {}


func _near(a: Vector3, b: Vector3, r: float) -> bool:
	return Vector2(a.x - b.x, a.z - b.z).length() < r


func _box() -> Vector3:
	return Vector3(-1.2, 0, NumberNine.CARS.mail - 4.6)


func _fare(id: String) -> Dictionary:
	for f in FARES:
		if f.id == id:
			return f
	return {}


func _fare_near(at: Vector3) -> String:
	var best := ""
	var d := 1.75
	for id in fares:
		if punched.has(id) or (id == "child" and punched.size() < FARES.size() - 1):
			continue
		var gap := Vector2(at.x - fares[id].position.x, at.z - fares[id].position.z).length()
		if gap < d:
			d = gap
			best = id
	return best


func active_waypoint() -> Dictionary:
	var g := goal()
	return {"active": g != Vector3.INF, "pos": Vector2(g.x, g.z) if g != Vector3.INF else Vector2.ZERO,
		"label": {"halt": "Telephone", "board": "Number Nine", "mail": "Strongbox", "diner": "Waiting passenger", "cab": "Brake", "bell": "Engine bell", "last": "Ambrose Vail"}.get(stage, "Engine")}


func goal() -> Vector3:
	match stage:
		"halt": return Vector3(PHONE.x - 0.7, 0, PHONE.z)
		"board": return Vector3(2.6, 0, GATE.z)
		"aboard": return Vector3(0, 0, NumberNine.CARS.coach + 4.0)
		"mail": return _box() + Vector3(0.5, 0, 0)
		"diner":
			for f in FARES:
				if not punched.has(f.id):
					return Vector3(0.0, 0, fares[f.id].position.z)
		"flats": return Vector3(0, 0, -34.0)
		"engine": return Vector3(0.4, 0, NumberNine.LOCO - 0.5)
		"cab": return Vector3(-0.2, 0, NumberNine.LOCO - 1.1)
		"bell": return Vector3(1.36, 0.42, NumberNine.LOCO - 3.6)
		"last": return vail.global_position if vail else Vector3.ZERO
	return Vector3.INF


# ------------------------------------------------------------------ every frame

func _process(delta: float) -> void:
	if train == null:
		return
	_t += delta
	train.run(delta, country.speed)
	_carry()
	var cam := get_viewport().get_camera_3d()
	var at: Vector3 = cam.global_position if cam else main.player.global_position
	var fast := clampf(country.speed / SPEED, 0.0, 1.0)
	# The hills rock, not the train: his feet stay on level boards and the horizon does the work.
	country.rotation.z = (sin(_t * 1.35) * 0.0032 + sin(_t * 3.1) * 0.0014) * fast
	country.position.y = sin(_t * 9.0) * 0.006 * fast
	_streaks.global_position = Vector3(0, 3.0, at.z - 24.0)
	_snowing(_streaks, fast > 0.35 and _dark < 0.4 and _dawn < 0.5)
	_snowing(_snow_fall, fast < 0.35 and _dawn < 0.4)
	_snow_fall.global_position = Vector3(at.x, 9.0, at.z)
	var dark := country.cover_at(at.z)
	if absf(dark - _dark) > 0.002:
		_light(lerpf(_dark, dark, minf(1.0, delta * 9.0)), _dawn)
	var indoors: bool = _in_car(at) and not main.get("_cine_running")
	_mix("train_inside", (-7.0 if indoors else -60.0) if fast > 0.1 else -60.0, delta)
	_mix("train_outside", (-60.0 if _dark > 0.5 else (-22.0 if indoors else -6.0)) if fast > 0.1 else -60.0, delta)
	_mix("train_tunnel", -5.0 if _dark > 0.5 and fast > 0.1 else -60.0, delta)
	for id in _loops:
		_loops[id].pitch_scale = lerpf(0.6, 1.0, fast)


func _carry() -> void:
	for n in _aboard:
		if is_instance_valid(n):
			n.position.z = _aboard[n] + train.position.z


func _snowing(p: GPUParticles3D, on: bool) -> void:
	if p.emitting != on:
		p.emitting = on


func _in_car(at: Vector3) -> bool:
	for car in NumberNine.CARS:
		if absf(at.z - NumberNine.CARS[car]) < NumberNine.HALF[car]:
			return absf(at.x) < 1.9 and at.y < 3.0
	return false


func _mix(id: String, db: float, delta: float) -> void:
	var p: AudioStreamPlayer = _loops[id]
	p.volume_db = move_toward(p.volume_db, db, delta * 70.0)
	if p.volume_db > -58.0 and not p.playing:
		p.play(randf() * 8.0)
	elif p.volume_db <= -58.0 and p.playing:
		p.stop()


## Called by main while Eli has control.
func process(delta: float) -> void:
	var p: CharacterBody3D = main.player
	var at := p.global_position
	if at.y < -3.0:
		# Off the train is off the train, but once is an accident.
		p.global_position = Vector3(0, 0.2, clampf(at.z, NumberNine.LOCO, 64.0))
		p.velocity = Vector3.ZERO
		p.take_damage(25)
	_open_ahead(at)
	match stage:
		"halt":
			if not _calling and not _phone_ring.playing:
				_phone_ring.play()
		"aboard":
			if at.z < 63.0:
				say("n9_eli_board")
			if at.z < NumberNine.CARS.coach + 5.4:
				_start_coach()
		"coach":
			if _foes_down():
				if _wave < 3:
					_wake_wave()
				else:
					_coach_quiet()
		"sorting":
			if _foes_down():
				stage = "diner"
				train.open_door("mail_front")
				train.open_door("diner_rear")
				_announce()
		"diner":
			if at.z < NumberNine.CARS.diner + 7.0:
				say("n9_eli_wait")
		"flats":
			if at.z < -3.0 and _wave < 10:
				_wave = 10
				_flat_wave([Vector3(0.0, 0, -14.6), Vector3(-1.0, 0, -16.9), Vector3(0.9, 0, -8.5)], 100)
			elif at.z < -19.5 and _wave == 10:
				_wave = 11
				_flat_wave([Vector3(0.4, 0, -31.0), Vector3(-0.9, 0, -33.5), Vector3(0.0, 0, -25.0), Vector3(0.8, 0, -28.6)], 103)
			elif _wave == 11 and _foes_down() and at.z < -29.0:
				stage = "reveal"
				_reveal()
		"boss":
			_tunnel_talk(at)
		"engine":
			if at.z < NumberNine.TENDER - 2.2:
				stage = "cab"
				clock = COUNTDOWN
				say("n9_dan_warm")
				_announce()
		"cab", "bell":
			clock -= delta
			var tick := int(ceil(clock))
			if tick != _last_tick:
				_last_tick = tick
				main._set_objective(objective_text(), false)
				if tick <= 10 and tick > 0:
					main.play_sfx_at(main.DEEP_KNOCK_SFX, at, -8.0, 1.6)
			if clock <= 0.0:
				p.take_damage(9999)
	if country.speed > 6.0:
		_shake_t -= delta
		if _shake_t <= 0.0:
			_shake_t = randf_range(1.1, 2.4)
			_nudge(0.035)


func _nudge(amount: float) -> void:
	if "camera_shake" in main.player:
		main.player.camera_shake = maxf(main.player.camera_shake, amount)


func _open_ahead(at: Vector3) -> void:
	if stage in ["halt", "board"]:
		return
	var free := ["caboose_rear", "caboose_front", "coach_rear"]
	if stage == "last" or stage in ["mail", "sorting", "diner", "flats", "boss", "engine", "cab", "bell"]:
		free += ["coach_front", "mail_rear"]
	if stage in ["last", "diner", "flats", "boss", "engine", "cab", "bell"]:
		free += ["mail_front", "diner_rear"]
	if stage in ["last", "flats", "boss", "engine", "cab", "bell"]:
		free += ["diner_front"]
	for id in free:
		var d: Dictionary = train.doors[id]
		if not d.open and absf(at.z - d.at.z) < 2.1:
			train.open_door(id)
			main.play_sfx_at(load("res://audio/sfx/door_creak.ogg") if ResourceLoader.exists("res://audio/sfx/door_creak.ogg") else null, d.at, -6.0, randf_range(0.9, 1.1))


func _foes_down() -> bool:
	for e in _foes:
		if is_instance_valid(e) and not e.dead:
			return false
	return true


func _announce() -> void:
	main._set_objective(objective_text())


# ------------------------------------------------------------------ the run

func _answer() -> void:
	_calling = true
	_phone_ring.stop()
	main.play_sfx_at(load("res://audio/sfx/knife_switch.ogg"), PHONE, -8.0, 1.4)
	var wait := 0.5
	for id in PHONE_CALL:
		say(id, wait)
		wait += (load("res://audio/vo/%s.ogg" % id) as AudioStream).get_length() + 0.45
	await get_tree().create_timer(wait, false).timeout
	if stage != "halt" or not main.game_started:
		return
	stage = "board"
	_announce()
	say("vail_aboard", 0.2)


func _depart() -> void:
	stage = "aboard"
	var p: Node3D = main.player
	# Left hand to the hood post, right boot on the plank, and up.
	p.body.board(Vector3(1.12, 1.12, 65.42), Vector3(1.42, 0.02, 65.02), Vector3(0.1, 0.05, 65.0))
	await get_tree().create_timer(1.5, false).timeout
	if p.global_position.x > 0.9:         # broken off half way: he is aboard all the same
		p.global_position = Vector3(0.1, 0.05, 65.0)
	_shut_the_gate()
	main.play_sfx_at(_sfx("train_whistle"), NumberNine.STACK, -1.0, 1.0, 40.0)
	await get_tree().create_timer(1.2, false).timeout
	if not is_instance_valid(train):
		return
	main.play_sfx_at(_sfx("train_lurch"), p.global_position, -3.0)
	_nudge(0.25)
	train.jolt()
	run_at(SPEED, 9.0)
	_announce()


func _shut_the_gate() -> void:
	if _gate_block:
		_gate_block.collision_layer = NumberNine.RAILS


func run_at(speed: float, seconds: float) -> void:
	if _speed_tw:
		_speed_tw.kill()
	if seconds <= 0.0:
		country.speed = speed
		return
	_speed_tw = create_tween()
	_speed_tw.tween_property(country, "speed", speed, seconds).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)


func _start_coach() -> void:
	stage = "coach"
	_wave = 0
	_foes.clear()
	train.shut_door("coach_rear")
	main.play_sfx_at(main.DEEP_KNOCK_SFX, Vector3(0, 1, 52.9), -3.0, 1.2)
	create_tween().tween_property(train, "dim:coach", 0.0, 0.25)
	say("vail_tickets", 0.8)
	_announce()
	_foes = [self]
	await get_tree().create_timer(3.2, false).timeout
	if not is_instance_valid(train) or stage != "coach":
		return
	train.tint["coach"] = Color(1.0, 0.16, 0.07)
	create_tween().tween_property(train, "dim:coach", 1.25, 0.8)
	_foes = []


## `_foes = [self]` holds the coach until the lamps come back: this node is never dead.
var dead := false


func _coach_quiet() -> void:
	stage = "mail"
	train.tint["coach"] = NumberNine.WARM
	create_tween().tween_property(train, "dim:coach", 0.55, 2.0)
	train.open_door("coach_front")
	train.open_door("mail_rear")
	say("vail_seat", 0.6)
	_announce()


func _open_box() -> void:
	stage = "sorting"
	create_tween().tween_property(train.box_lid, "rotation:x", -1.7, 0.5).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	main.play_sfx_at(load("res://audio/sfx/paper_pickup.wav"), main.player.global_position + Vector3(0, 1.2, 0), -4.0)
	_foes = [self]
	var r = preload("res://scripts/ui/note_reader.gd").new()
	r.kicker = "Number Nine  ·  Conductor's strongbox"
	r.heading = "A telegram, never delivered"
	r.body = TELEGRAM
	var layer := CanvasLayer.new()
	layer.layer = 40
	layer.process_mode = Node.PROCESS_MODE_ALWAYS
	layer.add_child(r)
	get_tree().root.add_child(layer)
	r.closed.connect(func() -> void:
		layer.queue_free()
		if is_instance_valid(main) and main.game_started:
			_after_telegram())


func _after_telegram() -> void:
	say("n9_eli_wire", 0.3)
	main.play_sfx_at(_sfx("telegraph_key"), Vector3(-1.2, 1.0, NumberNine.CARS.mail - 4.6), -8.0)
	await get_tree().create_timer(10.9, false).timeout
	if not main.game_started or stage != "sorting":
		return
	say("vail_mail")
	train.tint["mail"] = Color(1.0, 0.16, 0.07)
	var z: float = NumberNine.CARS.mail
	_foes = []
	for spec in [[Vector3(0, 0, z + 5.5), 201], [Vector3(-0.4, 0, z + 2.2), 202], [Vector3(0.2, 0, z - 6.9), 206]]:
		_foes.append(_from_ash(spec[0], spec[1]))
	main._set_objective(objective_text())
	main.hud.show_message(LINES["vail_mail"], 9.8)


## One of the dead gathered out of the soot on the boards.
func _from_ash(at: Vector3, i: int) -> Node3D:
	var e: Node3D = main._make_husk(at, i)
	Vfx.ash_burst(main, e.global_position, 0.8)
	main.play_sfx_at(main.GRAVE_RISE_SFX, e.global_position, -5.0, randf_range(0.95, 1.1))
	var len: float = e.call("rise_up")
	main.husks.erase(e)
	get_tree().create_timer(maxf(0.4, len), false).timeout.connect(func() -> void:
		if is_instance_valid(e) and not e.dead:
			main.husks.append(e))
	return e


func _punch(id: String) -> void:
	if punched.has(id):
		return
	punched.append(id)
	_fare_talking = true
	main.play_sfx_at(_sfx("ticket_punch"), main.player.global_position + Vector3(0, 1.2, 0), -3.0)
	say("n9_fare_" + id)
	var len := (load("res://audio/vo/n9_fare_%s.ogg" % id) as AudioStream).get_length()
	_announce()
	if id == "miner":
		main.player.add_reserve(12)
	if id == "child":
		say("n9_eli_first", len + 0.3)
		len += 5.0
	await get_tree().create_timer(len, false).timeout
	if not is_instance_valid(train) or not fares.has(id):
		return
	_fare_talking = false
	_let_go(fares[id])
	if punched.size() == FARES.size():
		await get_tree().create_timer(1.6, false).timeout
		if stage != "diner" or not main.game_started:
			return
		stage = "flats"
		_wave = 0
		train.tint["diner"] = Color(1.0, 0.16, 0.07)
		if _wall_ahead:
			_wall_ahead.queue_free()
			_wall_ahead = null
		train.open_door("diner_front")
		say("vail_fares")
		country.splice(["gorge"])
		_announce()


## Warm light, gold going up through the roof, and an empty chair.
func _let_go(n: Node3D) -> void:
	var l := n.get_node_or_null("Cold light") as OmniLight3D
	var tw := create_tween().set_parallel()
	if l:
		tw.tween_property(l, "light_color", Color(1.0, 0.78, 0.42), 0.6)
		tw.tween_property(l, "light_energy", 3.2, 0.7)
		tw.tween_property(l, "light_energy", 0.0, 1.6).set_delay(0.8)
	for mi in n.find_children("*", "GeometryInstance3D", true, false):
		tw.tween_property(mi, "transparency", 1.0, 1.5).set_delay(0.5)
	n.add_child(_gold(Vector3(0, 0.9, 0), 90, 0.35))
	main.play_sfx_at(main.BELL_TOLL_SFX, n.global_position, -20.0, 3.2)
	await get_tree().create_timer(4.0, false).timeout
	if is_instance_valid(n):
		n.visible = false


func _gold(at: Vector3, amount: int, radius: float) -> GPUParticles3D:
	var p := GPUParticles3D.new()
	p.name = "Gold"
	p.position = at
	p.amount = amount
	p.lifetime = 2.8
	p.one_shot = true
	p.explosiveness = 0.35
	p.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var pm := ParticleProcessMaterial.new()
	pm.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_SPHERE
	pm.emission_sphere_radius = radius
	pm.direction = Vector3.UP
	pm.spread = 24.0
	pm.initial_velocity_min = 0.3
	pm.initial_velocity_max = 1.1
	pm.gravity = Vector3(0, 0.35, 0)
	pm.turbulence_enabled = true
	pm.turbulence_noise_strength = 0.6
	pm.turbulence_influence_max = 0.12
	pm.scale_min = 0.4
	pm.scale_max = 1.2
	pm.color_ramp = Vfx._ramp([[0.0, Color(1, 0.85, 0.5, 0)], [0.15, Color(1, 0.82, 0.45, 1)], [1.0, Color(1, 0.5, 0.15, 0)]])
	p.process_material = pm
	var q := QuadMesh.new()
	q.size = Vector2(0.03, 0.03)
	var m := Vfx._glow_material(Color(1.0, 0.75, 0.35), 5.0)
	m.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
	m.albedo_texture = Vfx.soft_tex()
	q.material = m
	p.draw_pass_1 = q
	return p


func _flat_wave(points: Array, first: int) -> void:
	_foes = []
	for i in points.size():
		_foes.append(_from_ash(points[i], first + i))


# ------------------------------------------------------------------ the Conductor

const VAIL_AT := Vector3(0.0, 0.0, -47.5)

func _reveal() -> void:
	main.player.set_active(false)
	main.hud.visible = false
	var c: Node3D = main.marshal
	c.global_position = VAIL_AT
	c.visible = true
	main._face(c, Vector3(0, 0, 0))
	if Game.has_cutscene("conductor_reveal"):
		var d: CineDirector = main._cine_start("conductor_reveal")
		_stage_reveal(d)
		await main._play_cine("conductor_reveal", d)
		await Game.fade_to(1.0, 0.3)
		main._cine_finish()
		Game.fade_to(0.0, 0.5)
	if not main.game_started:
		return
	start_boss()
	main.hud.visible = true
	main.player.set_active(true)
	main.hud.show_message("When he hauls on the cord the whole train checks. Dodge or brace, or it throws you.", 5.0)


func start_boss() -> void:
	stage = "boss"
	var c: Node3D = main.marshal
	c.visible = true
	c.set("scripted", false)
	c.set_active(true)
	main.combat_music_started = true
	main._set_music_track(main.CONDUCTOR_MUSIC_PATH, main.MARSHAL_MUSIC_PATH)
	_announce()


func cord_pulled() -> void:
	var p: CharacterBody3D = main.player
	main.play_sfx_at(_sfx("train_lurch"), p.global_position, -1.0, 1.05)
	_nudge(0.35)
	train.jolt()
	train.braking = true
	run_at(13.0, 0.35)
	if p.is_on_floor() and not (p.has_method("is_parrying") and p.is_parrying()) and p.dash_timer <= 0.0:
		p.velocity += Vector3(randf_range(-1.0, 1.0), 2.6, -8.5)
	for e in main._live_husks():
		e.velocity += Vector3(0, 1.5, -5.0)
	await get_tree().create_timer(0.9, false).timeout
	if is_instance_valid(train):
		train.braking = false
		if stage == "boss":
			run_at(SPEED, 3.0)


## He calls on the line itself at two thirds of his strength, and on his passengers at one.
func summoned(_count: int) -> void:
	if not _said.has("tunnel"):
		_said["tunnel"] = true
		country.splice(["tunnel_in", "tunnel_mid", "tunnel_mid", "tunnel_mid", "tunnel_out"])
		_tunnel_due = true
	else:
		say("vail_aboard", 0.2, false)
		var z: float = main.player.global_position.z
		for i in 3:
			var at := Vector3([-0.9, 0.9, 0.0][i], 0, clampf(z + [9.0, 7.0, -10.0][i], -50.0, -4.0))
			_from_ash(at, 300 + [1, 2, 5][i])


func _tunnel_talk(at: Vector3) -> void:
	if _tunnel_due and not _tunnel_said:
		for s in country._live:
			if s.kind == "tunnel_in" and s.node.position.z + 15.0 > at.z - 95.0:
				_tunnel_said = true
				say("vail_tunnel")
				main.play_sfx_at(_sfx("train_whistle"), NumberNine.STACK, -3.0, 1.06, 40.0)


func conductor_down() -> void:
	stage = "engine"
	main._set_music_track(main.NUMBER_NINE_MUSIC_PATH, main.TOWN_MUSIC_PATH)
	for e in main._live_husks():
		e.call("_die")
	run_at(SPEED + 4.0, 4.0)
	_announce()
	main.hud.show_message("The Conductor is down. Nobody is slowing the train.", 4.0)


# ------------------------------------------------------------------ the brake and the bell

func _pull_brake() -> void:
	stage = "bell"
	bells = 0
	create_tween().tween_property(train.brake_lever, "rotation:y", -1.5, 0.35).set_trans(Tween.TRANS_BACK)
	main.play_sfx_at(_sfx("train_brake"), NumberNine.BRAKE, -1.0, 1.0, 20.0)
	_nudge(0.4)
	train.jolt()
	train.braking = true
	run_at(15.0, 3.0)
	say("n9_dan_shoot", 0.8)
	# Cinder silver answers to nothing but itself: the bell lights the boiler under it.
	_bell_glow = OmniLight3D.new()
	_bell_glow.light_color = Color(0.72, 0.86, 1.0)
	_bell_glow.light_energy = 0.0
	_bell_glow.omni_range = 4.5
	_bell_glow.position = NumberNine.BELL + Vector3(0.75, 0.35, 0.8)
	main.level_root.add_child(_bell_glow)
	create_tween().tween_property(_bell_glow, "light_energy", 1.8, 1.2)
	_announce()


func _bell_hit(_at: Vector3) -> void:
	if stage != "bell":
		if stage != "last":
			main.play_sfx_at(_sfx("train_bell_hit"), NumberNine.BELL, -10.0, 1.3, 14.0)
		return
	bells += 1
	train.ring()
	main.play_sfx_at(_sfx("train_bell_hit"), NumberNine.BELL, 0.0, [1.0, 0.94, 0.86][bells - 1], 30.0)
	Vfx.impact(main, NumberNine.BELL + Vector3(0.25, -0.2, 0.2), Vector3(0.4, 0.3, 1).normalized(), "metal")
	_nudge(0.2)
	_ring_wave()
	_announce()
	if bells == 1:
		say("n9_dan_one", 0.4)
	elif bells == 2:
		say("n9_dan_two", 0.4)
	elif bells == 3:
		stage = "stopping"
		_stop()


## Each ring goes down the train as a ring of white light, and lamps go gold behind it.
func _ring_wave() -> void:
	var l := OmniLight3D.new()
	l.light_color = Color(0.86, 0.93, 1.0)
	l.light_energy = 9.0
	l.omni_range = 26.0
	l.position = NumberNine.BELL
	main.level_root.add_child(l)
	var tw := l.create_tween()
	tw.tween_property(l, "light_energy", 0.0, 1.4)
	tw.tween_callback(l.queue_free)


func _stop() -> void:
	await get_tree().create_timer(0.7, false).timeout
	if not main.game_started:
		return
	main.player.set_active(false)
	main.hud.visible = false
	await Game.fade_to(1.0, 0.3)
	_place_brink(77.0)
	if Game.has_cutscene("number_nine_stop"):
		var d: CineDirector = main._cine_start("number_nine_stop")
		_stage_stop(d)
		await main._play_cine("number_nine_stop", d)
		await Game.fade_to(1.0, 0.6)
		main._cine_finish()
	if not main.game_started:
		return
	stand_still()
	main.player.global_position = Vector3(0.3, 0.05, NumberNine.TENDER - 1.0)
	main.player.rotation.y = PI
	main.player.reset_view()
	main.player.rotation.y = PI
	main.hud.visible = true
	main.player.set_active(true)
	Game.fade_to(0.0, 1.0)
	_announce()


## Lays the end of the line so that she needs `run` more metres to stop with her pilot over it.
func _place_brink(run: float) -> void:
	country.lay_brink(NumberNine.LOCO - 10.14 - 5.5, run)
	country.set_snow(1.0)


## Christmas morning on Coffin Creek: no smoke, no fire in the lamps, nobody aboard but one.
func stand_still() -> void:
	stage = "last"
	if _bell_glow:
		_bell_glow.queue_free()
		_bell_glow = null
	if _speed_tw:
		_speed_tw.kill()
	country.speed = 0.0
	train.braking = false
	train.set_smoke(false)
	_light(0.0, 1.0)
	main.world_environment.environment.adjustment_saturation = 1.0
	for car in train.dim:
		train.dim[car] = 0.35
		train.tint[car] = NumberNine.WARM
	if daniel:
		daniel.visible = false
	main.marshal.visible = false
	if vail == null:
		vail = load("res://scripts/enemy.gd").new()
		vail.name = "Ambrose Vail"
		vail.set("archetype", "conductor")
		main.add_child(vail)
		vail.remove_from_group("enemy")
		vail.global_position = Vector3(0.0, 0.0, NumberNine.FLATS[2] - 3.2)
		vail.set_active(false)
		vail.set("scripted", true)
		vail.set_collision_layer_value(1, false)
		vail.rotation.y = PI
		vail.call("play_anim", "kneel", 0.5, true)
	main._set_music_track(main.ENDING_MUSIC_PATH, main.TOWN_MUSIC_PATH)


## Straight to a later point of the run, for a retry from a checkpoint.
func resume(at: String, done: Array) -> void:
	_said["n9_eli_board"] = true
	_calling = true
	_phone_ring.stop()
	_shut_the_gate()
	if at == "last":
		_place_brink(0.0)
	run_at(SPEED, 0.0)
	country.advance(600.0)
	halt.visible = false
	stage = {"boss": "boss"}.get(at, at)
	if at != "aboard":
		for e in _sitters:
			e.queue_free()
		_sitters.clear()
		train.dim["coach"] = 0.55
	if at in ["flat", "boss", "engine", "last"]:
		for id in fares:
			fares[id].visible = false
			punched.append(id)
		if _wall_ahead:
			_wall_ahead.queue_free()
			_wall_ahead = null
	else:
		for id in done:
			punched.append(id)
			fares[id].visible = false
	match at:
		"flat":
			stage = "flats"
			_wave = 0
		"boss":
			main.marshal.global_position = VAIL_AT
			Checkpoint._later(main, 1.5, start_boss)
		"engine":
			main.marshal.visible = true
			main.marshal.global_position = VAIL_AT + Vector3(0.6, 0, 2)
			main.marshal.lie_dead()
			run_at(SPEED + 4.0, 0.0)
		"last":
			main.marshal.lie_dead()
			_place_brink(0.0)
			stand_still()


func _finish() -> void:
	if stage != "last":
		return
	stage = "done"
	main.play_sfx_at(_sfx("ticket_punch"), vail.global_position + Vector3(0, 1.2, 0), -2.0)
	say("vail_stop", 0.3)
	await get_tree().create_timer(3.0, false).timeout
	if not main.game_started:
		return
	main._end_play()
	main.game_won = true
	Game.checkpoint = {}
	Game.save_progress(8)
	await Game.fade_to(1.0, 0.9)
	if Game.has_cutscene("number_nine_end"):
		var d: CineDirector = main._cine_start("number_nine_end")
		_stage_end(d)
		await main._play_cine("number_nine_end", d)
		await Game.fade_to(1.0, 1.2)
		main._cine_finish()
	Game.busy = false
	Game.start_chapter(8, true)


# ------------------------------------------------------------------ cutscenes

## Chapter VII intro, 27 s: an empty platform that somebody has swept, and a headlight in the snow.
func stage_intro(d: CineDirector) -> void:
	train.position.z = 230.0
	# Everyone and everything aboard comes in with her.
	for n in _sitters + fares.values() + [daniel] + get_tree().get_nodes_in_group("ammo_cache") + main.find_children("*", "Pickup", true, false):
		if is_instance_valid(n):
			_aboard[n] = n.position.z
			n.position.z += 230.0
	country.speed = 0.0
	d.shot(6.6, Vector3(3.0, 1.0, 50.2), Vector3(4.6, 1.2, 58.0), Vector3(3.3, 1.45, 51.6), Vector3(4.6, 1.4, 60.0), 46.0, 40.0)
	d.shot(7.2, [mara, Vector3(-1.2, 1.6, -1.9)], [mara, Vector3(0, 1.48, 0)], [mara, Vector3(-0.8, 1.6, -1.5)], [mara, Vector3(0, 1.5, 0)], 34.0, 29.0)
	d.shot(7.2, Vector3(3.1, 1.5, 53.6), Vector3(0.6, 1.8, 90.0), Vector3(2.75, 1.6, 54.4), Vector3(0.0, 1.6, 80.0), 42.0, 36.0)
	d.shot(7.6, Vector3(3.4, 0.9, 49.0), Vector3(0.0, 1.8, 44.0), Vector3(4.2, 1.7, 53.5), Vector3(1.4, 1.5, 63.0), 60.0, 52.0)
	var move := func() -> void:
		var tw := train.create_tween()
		train.set_meta("arrive", tw)
		tw.tween_property(train, "position:z", 0.0, 13.0).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	d.beat(11.8, move)
	d.sound(11.8, _sfx("train_whistle"), 0.94, -6.0)
	d.sound(17.0, _sfx("train_arrive"), 1.0, -3.0)
	d.shake(18.0, 0.25)
	d.on_cleanup(func() -> void:
		if train.has_meta("arrive"):
			(train.get_meta("arrive") as Tween).kill()
		train.position.z = 0.0
		_carry()
		_aboard.clear())


## 0-5 he stands on the last flat with his watch out, 5-9.6 close, 9.6-13 the cord and the jolt.
func _stage_reveal(d: CineDirector) -> void:
	var c: Node3D = main.marshal
	c.set("scripted", true)
	c.call("play_anim", "idle")
	main._hide_lantern_for(d, 13.0)
	main.player.global_position = Vector3(0.0, 0.05, -31.5)
	d.shot(4.6, Vector3(-3.4, 1.0, -39.0), [c, Vector3(0, 1.2, 0)], Vector3(-2.7, 1.5, -42.0), [c, Vector3(0, 1.5, 0)], 44.0, 38.0)
	d.shot(4.9, [c, Vector3(0.9, 1.75, 2.3)], [c, Vector3(0, 1.72, 0)], [c, Vector3(0.6, 1.78, 1.6)], [c, Vector3(0, 1.76, 0)], 34.0, 29.0)
	d.shot(3.4, Vector3(4.6, 3.8, -36.0), Vector3(0, 0.8, -46.0), Vector3(5.2, 4.6, -33.0), Vector3(0, 0.6, -44.0), 52.0, 56.0)
	d.beat(9.7, func() -> void:
		if is_instance_valid(c):
			c.call("play_anim", "summon", 1.0, true))
	d.sound(10.4, _sfx("train_lurch"), 1.0, -2.0)
	d.shake(10.5, 0.7)
	d.beat(10.4, func() -> void:
		train.jolt()
		train.braking = true)
	d.beat(11.6, func() -> void: train.braking = false)
	d.on_cleanup(func() -> void:
		train.braking = false
		if is_instance_valid(c):
			c.global_position = VAIL_AT
			c.call("play_anim", "idle"))


## Seven seconds of iron on iron, then quiet; Daniel; the sun.
func _stage_stop(d: CineDirector) -> void:
	country.speed = SPEED
	train.braking = true
	daniel.position = Vector3(1.1, 0.0, NumberNine.LOCO - 0.35)
	daniel.rotation.y = PI - deg_to_rad(40.0)
	var nose := NumberNine.LOCO - 10.2
	d.shot(3.4, Vector3(3.6, -0.5, NumberNine.LOCO - 1.0), Vector3(0.9, -0.5, NumberNine.LOCO - 6.0), Vector3(3.2, -0.3, NumberNine.LOCO - 4.5), Vector3(0.8, -0.5, NumberNine.LOCO - 9.0), 58.0, 52.0)
	d.shot(4.4, Vector3(7.0, 1.5, nose - 9.0), Vector3(0, 0.8, nose + 2.0), Vector3(9.5, 2.6, nose - 13.0), Vector3(0, 0.4, nose - 2.0), 46.0, 50.0)
	d.shot(6.4, Vector3(-16.0, 4.0, nose - 20.0), Vector3(0, -1.0, nose + 4.0), Vector3(-22.0, 6.5, nose - 26.0), Vector3(0, -2.0, nose + 8.0), 44.0, 40.0)
	d.shot(7.6, [daniel, Vector3(0.9, 1.6, -1.9)], [daniel, Vector3(0, 1.5, 0)], [daniel, Vector3(0.6, 1.62, -1.5)], [daniel, Vector3(0, 1.55, 0)], 38.0, 32.0)
	d.shot(5.6, Vector3(3.6, 1.9, NumberNine.LOCO + 5.0), [daniel, Vector3(0, 1.2, 0)], Vector3(4.4, 2.8, NumberNine.LOCO + 8.0), Vector3(0, 2.4, nose - 20.0), 46.0, 52.0)
	d.beat(0.01, func() -> void:
		if _speed_tw:
			_speed_tw.kill()
		country.speed = SPEED
		_speed_tw = create_tween()
		_speed_tw.tween_property(country, "speed", 0.0, 7.0).set_trans(Tween.TRANS_LINEAR))
	d.sound(0.02, _sfx("train_brake"), 1.0, -1.0)
	d.shake(0.1, 0.5)
	d.shake(6.8, 0.8)
	d.beat(7.0, func() -> void:
		train.braking = false
		train.set_smoke(false))
	d.beat(7.6, func() -> void:
		var tw := create_tween()
		tw.tween_method(func(v: float): _light(0.0, v), 0.0, 1.0, 13.0))
	d.beat(22.6, func() -> void: _let_go(daniel))
	for n in fares.values():
		n.visible = false
	d.on_cleanup(func() -> void:
		country.speed = 0.0)


## The ticket punched, the count, Wren's window, and the smoke in the east.
func _stage_end(d: CineDirector) -> void:
	var v: Node3D = vail
	main._hide_lantern_for(d, 26.0)
	main.player.global_position = Vector3(0, 0.05, -30.0)
	d.shot(6.2, v.global_position + Vector3(1.6, 1.5, 2.6), v.global_position + Vector3(0, 0.9, 0), v.global_position + Vector3(1.2, 1.3, 2.0), v.global_position + Vector3(0, 0.95, 0), 38.0, 33.0)
	d.shot(6.8, Vector3(15.0, 3.0, -12.0), Vector3(0, 0.8, -40.0), Vector3(19.0, 5.5, -26.0), Vector3(0, 0.0, -58.0), 46.0, 44.0)
	d.shot(12.2, Vector3(5.0, 3.2, -52.0), Vector3(0, 2.0, -110.0), Vector3(3.0, 6.5, -58.0), Vector3(0, 6.0, -200.0), 48.0, 36.0)
	d.beat(2.6, func() -> void:
		if is_instance_valid(v):
			Vfx.ash_burst(main, v.global_position, 1.4)
			v.add_child(_gold(Vector3(0, 0.9, 0), 160, 0.5))
			var tw := v.create_tween().set_parallel()
			for mi in v.find_children("*", "MeshInstance3D", true, false):
				(mi as MeshInstance3D).material_overlay = null
				tw.tween_property(mi, "transparency", 1.0, 1.8)
			for l in v.find_children("*", "Light3D", true, false):
				tw.tween_property(l, "light_energy", 0.0, 1.2))
	d.sound(6.4, main.BELL_TOLL_SFX, 0.8, -16.0)
	_foundry_smoke()


func _foundry_smoke() -> void:
	for i in 3:
		var p := train._plume(Vector3(-34.0 + i * 30.0, -12.0, -430.0), 90, 24.0, 7.0, Color(0.13, 0.10, 0.10), 0.7)
		p.visibility_aabb = AABB(Vector3(-60, -10, -60), Vector3(260, 240, 120))
		var pm := p.process_material as ParticleProcessMaterial
		pm.damping_min = 0.0
		pm.damping_max = 0.0
		pm.spread = 3.0
		pm.initial_velocity_min = 3.6
		pm.initial_velocity_max = 4.6
		pm.gravity = Vector3(0.22, 0.03, 0.0)
		var l := OmniLight3D.new()
		l.light_color = Color(1.0, 0.35, 0.1)
		l.light_energy = 12.0
		l.omni_range = 60.0
		l.position = p.position
		train.add_child(l)
