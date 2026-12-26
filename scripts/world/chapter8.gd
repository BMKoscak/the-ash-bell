class_name Chapter8
extends LateChapter
## Chapter VIII, "The Foundry": over the snow to the Tolland Bell Works. Fight in through the yard,
## shut the wind off the furnace at three valves, hear Tolland out in his glass office, and put down
## what his night shift has turned into.
## The hall is centred on the origin with its door toward +Z; the furnace stands at the far end.

const K := PropKit.FOUNDRY
const START := Vector3(1.6, 0.0, 77.0)
const FURNACE := Vector3(0.0, 0.0, -21.0)
const OFFICE := Vector3(6.5, 0.0, -21.5)
const DECK := 4.2
const OFFICE_DOOR := Vector3(9.6, DECK, -19.0)
const LEDGER := Vector3(5.0, 0.0, -9.6)
const BOSS_AT := Vector3(0.0, 0.0, -13.0)
const FRESH_BELL := Vector3(-7.0, 0.0, 8.0)
const RUN_FROM := -17.4
const RUN_TO := 10.6
const FIRE := Color(1.0, 0.42, 0.12)
## [valve, which way it faces, the dead that answer for it]
const VALVES := [
	[Vector3(-11.6, 0, 14.0), PI * 0.5, [Vector3(-3.0, 0, 6.0), Vector3(4.0, 0, 17.0), Vector3(-8.0, 0, 3.0)], [4, 10, 22]],
	[Vector3(11.6, 0, -2.0), -PI * 0.5, [Vector3(4.5, 0, 6.0), Vector3(9.0, 0, 13.0), Vector3(-4.0, 0, -3.0), Vector3(6.0, 0, -11.0)], [13, 16, 7, 52]],
	[Vector3(-9.4, 0, -20.6), 0.0, [Vector3(-9.0, 0, -10.0), Vector3(-3.4, 0, -12.0), Vector3(4.0, 0, -9.0), Vector3(-4.0, 0, 2.0), Vector3(9.0, 0, -8.0)], [1, 22, 31, 34, 52]]]
const YARD := [[Vector3(4.6, 0, 52.0), 4], [Vector3(-7.0, 0, 47.0), 1], [Vector3(9.5, 0, 42.0), 10], [Vector3(-9.0, 0, 37.0), 22],
	[Vector3(5.0, 0, 34.0), 13], [Vector3(-14.0, 0, 52.0), 7]]
const TANKS := [Vector3(-5, 5.2, -1), Vector3(5, 5.2, -1), Vector3(-5, 5.2, 12), Vector3(5, 5.2, 12)]
const REFILL := 18.0

var heat := 1.0
var shut := 0
var mara: Node3D
var tolland: Node3D
var _wheels: Array = []
var _molten: ShaderMaterial
var _branch: ShaderMaterial
var _bell_skin: ShaderMaterial
var _run_lights: Array = []
var _tap_light: OmniLight3D
var _office_light: OmniLight3D
var _tanks: Array = []
var _ledger: Node3D
var _runner_solid: Array = []
var _burn := 0.0
var _phase := 1
var _snow: GPUParticles3D
var _turning := false
var _soft := 0.0
var _hinted := false


# ------------------------------------------------------------------ building

func _build() -> void:
	name = "Chapter VIII director"
	stage = "yard"
	_sky()
	Realism.build_terrain(main.level_root, 230.0, 62.0)
	Winter.settle(1.0)
	_molten = _hot(1.0)
	_branch = _hot(0.0)
	_build_yard()
	_build_hall()
	_build_office()
	main.set_caches([Vector3(7.6, 0, 56.0), Vector3(9.8, 0, 24.0), Vector3(-10.8, 0, -5.5), Vector3(10.8, 0, 7.0), Vector3(-2.6, 0, 22.5)])
	var p: Node3D = main.player
	p.set_snow(true)
	p.reset_view()
	p.global_position = START
	Nav.area = AABB(Vector3(-21.0, -1.5, -26.0), Vector3(42.0, 8.0, 86.0))
	_open_channels()


## The channels are solid only while the floor is being mapped, so the dead go round by the bridges.
func _open_channels() -> void:
	while not Nav.ready:
		await get_tree().process_frame
		if not is_instance_valid(main):
			return
	for b in _runner_solid:
		b.queue_free()
	_runner_solid.clear()


func _hot(h: float) -> ShaderMaterial:
	var m := ShaderMaterial.new()
	m.shader = preload("res://shaders/molten.gdshader")
	m.set_shader_parameter("noise_tex", Vfx.noise_tex())
	m.set_shader_parameter("heat", h)
	return m


## An hour before sunrise, overcast, with the only colour in the country coming out of one door.
func _sky() -> void:
	NightTown._sky_and_light(_env, main.sun_light)
	var moon: DirectionalLight3D = main.sun_light.get_parent().get_node("Moonlight")
	moon.rotation_degrees = Vector3(-34.0, 38.0, 0.0)
	moon.light_color = Color(0.66, 0.77, 1.0)
	moon.light_energy = 0.62
	moon.shadow_enabled = true
	moon.directional_shadow_max_distance = 80.0
	main.sun_light.visible = false
	_env.sdfgi_enabled = false
	_env.set_meta("wants_sdfgi", false)
	_env.background_energy_multiplier = 0.20
	_env.ambient_light_energy = 0.26
	_env.fog_light_color = Color(0.070, 0.085, 0.130)
	_env.fog_density = 0.0060
	_env.fog_sky_affect = 0.6
	_env.volumetric_fog_density = 0.010
	_env.volumetric_fog_albedo = Color(0.62, 0.62, 0.68)
	_env.volumetric_fog_sky_affect = 0.6
	_env.tonemap_exposure = 1.15
	if _env.sky and _env.sky.sky_material is PanoramaSkyMaterial:
		(_env.sky.sky_material as PanoramaSkyMaterial).energy_multiplier = 0.22


func _put(piece: String, at: Vector3, yaw := 0.0, kit := K, snowy := false) -> Node3D:
	var n := PropKit.place(main.level_root, piece, at, yaw, kit)
	repaint(n, "molten", _molten)
	if snowy:
		dress(n, coat(Color(0.80, 0.85, 0.93), 0.04, 1.3))
	return n


func _build_yard() -> void:
	for z in [32.0, 40.0, 48.0, 56.0]:
		_put("yard_wall", Vector3(-21.0, 0, z), PI * 0.5, K, true)
		_put("yard_wall", Vector3(21.0, 0, z), PI * 0.5, K, true)
	for x in [-17.2, -8.0, 8.0, 16.0]:
		_put("yard_wall", Vector3(x if x > -17.0 else -16.0, 0, 60.0), 0.0, K, true)
	for s in [-1.0, 1.0]:
		_put("yard_wall", Vector3(17.4 * s, 0, 28.0), 0.0, K, true)
		_put("gate_post", Vector3(3.6 * s, 0, 60.0), 0.0, K, true)
		_put("gate_leaf", Vector3(3.25 * s, 0, 59.7), (PI * 0.62 if s > 0.0 else PI * 0.42), K, false)
		block("Edge", Vector3(23.0 * s, -1, 58.0), Vector3(23.4 * s, 5, 84.0), "stone", 1)
	block("Edge", Vector3(-24, -1, 83.6), Vector3(24, 5, 84.0))
	_put("slag_heap", Vector3(-15.0, 0, 41.0), 0.4, K, true)
	_put("coke_heap", Vector3(15.2, 0, 50.0), 1.1, K, true)
	_put("coke_heap", Vector3(16.0, 0, 34.5), 0.2, K, true)
	_put("chimney", Vector3(-17.6, 0, 20.0), 0.0, K, true)
	_put("flask_stack", Vector3(9.0, 0, 37.2), 0.3, K, true)
	_put("pig_stack", Vector3(6.6, 0, 45.0), 0.9, K, true)
	_put("pig_stack", Vector3(-8.0, 0, 56.4), 0.1, K, true)
	_put("bell_mould", Vector3(-8.5, 0, 32.0), 0.0, K, true)
	# The spur comes in through the gate; one flatcar is already loaded.
	for i in 5:
		_put("track_20", Vector3(-1.5, 1.42, 40.0 + i * 20.0), 0.0, PropKit.TRAIN, true)
	_put("flatcar", Vector3(-1.5, 1.42, 43.0), 0.0, PropKit.TRAIN, true)
	for z in [39.4, 46.0]:
		_put("bell_cradle", Vector3(-1.5, 1.42, z), 0.0)
		_put("tower_bell", Vector3(-1.5, 3.52, z), 0.0)
		block("Bell on the car", Vector3(-2.7, 1.4, z - 1.3), Vector3(-0.3, 3.9, z + 1.3), "metal")
	for x in [-3.6, 3.6]:
		lamp(Vector3(x, 4.3, 60.6), Color(1.0, 0.74, 0.46), 1.0, 9.0, x > 0.0)
	lamp(Vector3(0.0, 4.6, 29.5), FIRE, 2.8, 15.0, true)
	_put("speaking_tube", Vector3(4.35, 0.0, 60.5), 0.0)
	_plume(Vector3(-17.6, 25.6, 20.0), 70, 15.0, 5.5, Color(0.20, 0.16, 0.15), 0.85)
	_plume(Vector3(0.0, 14.8, -21.0), 60, 12.0, 4.2, Color(0.30, 0.17, 0.12), 0.8)
	lamp(Vector3(0.0, 17.5, -21.0), FIRE, 9.0, 22.0)
	_snow = Winter.snowfall([500, 900, 1500, 2100][_q], Vector3(16, 0.5, 16), 9.0)
	main.level_root.add_child(_snow)
	_tracks()
	mara = main._spawn_street_mara(Vector3(-4.6, 0, 74.5), Vector3(1.0, 0, 77.0), "Idle")
	mara.name = "Mara (yard)"
	var h := (Horse.MODEL as PackedScene).instantiate() as Node3D
	h.name = "Horse"
	h.scale = Vector3.ONE * Horse.SCALE
	h.position = Vector3(-6.3, -0.06, 75.4)
	h.rotation.y = 0.6
	main.level_root.add_child(h)
	HorseGear.dress(h)
	var ap := ActorRig.player_of(h)
	if ap:
		ap.get_animation("Skeleton|2 Ilde").loop_mode = Animation.LOOP_LINEAR
		ap.play("Skeleton|2 Ilde")


## One set of boot prints, his, coming up out of the south.
func _tracks() -> void:
	var tex := Vfx.soft_tex()
	var m := StandardMaterial3D.new()
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.albedo_color = Color(0.05, 0.07, 0.12, 0.95)
	m.albedo_texture = tex
	m.roughness = 1.0
	var q := PlaneMesh.new()
	q.size = Vector2(0.24, 0.52)
	q.material = m
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.mesh = q
	mm.instance_count = 110
	for i in 110:
		var z := START.z + 1.2 + i * 0.52
		var x := START.x + sin(i * 0.09) * 0.9 + (0.13 if i % 2 else -0.13)
		mm.set_instance_transform(i, Transform3D(Basis(Vector3.UP, cos(i * 0.09) * 0.14), Vector3(x, Realism.height_at(x, z, 62.0) + 0.022, z)))
	var mi := MultiMeshInstance3D.new()
	mi.name = "Boot tracks"
	mi.multimesh = mm
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	main.level_root.add_child(mi)


func _plume(at: Vector3, amount: int, life: float, size: float, color: Color, alpha: float) -> GPUParticles3D:
	var p := GPUParticles3D.new()
	p.name = "Smoke plume"
	p.amount = amount
	p.lifetime = life
	p.preprocess = life
	p.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	p.visibility_aabb = AABB(Vector3(-20, -2, -20), Vector3(70, 70, 40))
	var pm := ParticleProcessMaterial.new()
	pm.direction = Vector3(0.12, 1, 0)
	pm.spread = 7.0
	pm.initial_velocity_min = 2.6
	pm.initial_velocity_max = 3.6
	pm.gravity = Vector3(0.16, 0.05, 0)
	pm.angle_max = 360.0
	pm.angular_velocity_min = -14.0
	pm.angular_velocity_max = 14.0
	pm.anim_offset_max = 1.0
	pm.scale_min = 0.7
	pm.scale_max = 1.2
	pm.scale_curve = Vfx._curve_tex([Vector2(0, 0.18), Vector2(0.3, 0.55), Vector2(1, 1.0)])
	pm.color_ramp = Vfx._ramp([[0.0, Color(color.r * 2.6, color.g * 1.5, color.b, 0.0)], [0.05, Color(color.r * 1.7, color.g * 1.2, color.b, alpha)], [0.4, Color(color, alpha * 0.6)], [1.0, Color(color, 0.0)]])
	p.process_material = pm
	var q := QuadMesh.new()
	q.size = Vector2.ONE * size
	q.material = Vfx.smoke_material(Color.WHITE)
	p.draw_pass_1 = q
	p.position = at
	main.level_root.add_child(p)
	return p


func _build_hall() -> void:
	var shell := _put("hall_shell", Vector3.ZERO)
	shell.set_meta("no_auto_collide", true)
	for mi in shell.find_children("*", "MeshInstance3D", true, false):
		for i in mi.mesh.get_surface_count():
			var src: Material = mi.mesh.surface_get_material(i)
			if src and src.resource_name == "works_roof":
				# Snow on the slates outside, none on the rafters inside: only that surface gets a coat.
				var w := src.duplicate() as BaseMaterial3D
				w.next_pass = coat(Color(0.80, 0.85, 0.93), 0.0, 1.3)
				mi.set_surface_override_material(i, w)
			elif src and src.resource_name == "window_dusk" and src is BaseMaterial3D:
				var g := src.duplicate() as BaseMaterial3D
				g.emission_energy_multiplier *= 0.28
				g.albedo_color = g.albedo_color.darkened(0.6)
				mi.set_surface_override_material(i, g)
	_put("hall_sign", Vector3(0, 6.9, 26.45))
	var f := _put("hall_floor", Vector3.ZERO)
	f.set_meta("no_auto_collide", true)
	block("Hall floor", Vector3(-13.4, -0.4, -26.2), Vector3(13.4, 0.0, 26.2))
	for w in [[Vector3(-14.2, 0, -26.4), Vector3(-13.0, 9, 26.4)], [Vector3(13.0, 0, -26.4), Vector3(14.2, 9, 26.4)], [Vector3(-13.4, 0, -27.0), Vector3(13.4, 9, -25.9)],
			[Vector3(-13.4, 0, 25.9), Vector3(-3.1, 9, 26.5)], [Vector3(3.1, 0, 25.9), Vector3(13.4, 9, 26.5)]]:
		block("Hall wall", w[0], w[1])
	var cup := _put("cupola", FURNACE)
	cup.set_meta("no_auto_collide", true)
	drum("Furnace", FURNACE, 2.25, 9.0)
	var z := RUN_FROM + 2.0
	while z < RUN_TO:
		_put("runner_4", Vector3(0, 0, z)).set_meta("no_auto_collide", true)
		_put("runner_4_molten", Vector3(0, 0, z)).set_meta("no_auto_collide", true)
		z += 4.0
	_runner_solid.append(block("Channel", Vector3(-0.62, 0, RUN_FROM), Vector3(0.62, 0.6, RUN_TO)))
	for spot in [Vector3(-7, 0, 8), Vector3(7, 0, 8), Vector3(-7, 0, -8), Vector3(7, 0, -8)]:
		_put("casting_pit", spot).set_meta("no_auto_collide", true)
		var side := signf(spot.x)
		for x in [2.6, 4.6]:
			var r := _put("runner_4", Vector3(x * side, -0.004 * x, spot.z), PI * 0.5)
			r.scale.z = 0.55
			r.set_meta("no_auto_collide", true)
			var g := _put("runner_4_molten", Vector3(x * side, -0.004 * x, spot.z), PI * 0.5)
			g.scale.z = 0.55
			g.set_meta("no_auto_collide", true)
			repaint(g, "molten", _branch)
		if spot != FRESH_BELL:
			_put("bell_mould", spot)
	# The third casting, broken out of its mould tonight.
	_put("bell_cradle", FRESH_BELL)
	var bell := _put("tower_bell", FRESH_BELL + Vector3(0, 2.1, 0))
	_bell_skin = ShaderMaterial.new()
	_bell_skin.shader = preload("res://shaders/hot_metal.gdshader")
	_bell_skin.set_shader_parameter("noise_tex", Vfx.noise_tex())
	for mi in bell.find_children("*", "MeshInstance3D", true, false):
		for i in mi.mesh.get_surface_count():
			mi.set_surface_override_material(i, _bell_skin)
	lamp(FRESH_BELL + Vector3(0.6, 1.4, 1.9), Color(1.0, 0.30, 0.08), 1.5, 5.0)
	block("Fresh bell", FRESH_BELL + Vector3(-1.2, 0, -1.3), FRESH_BELL + Vector3(1.2, 2.6, 1.3), "metal")
	for b in [-13.0, -3.6, 4.4]:
		_put("plate_bridge", Vector3(0, 0, b)).set_meta("no_auto_collide", true)
		block("Plate bridge", Vector3(-0.95, 0.0, b - 0.75), Vector3(0.95, 0.20, b + 0.75), "metal")
		for s in [-1.0, 1.0]:
			ramp("Bridge lip", Vector3(1.55 * s, 0.0, b), Vector3(0.95 * s, 0.20, b), 1.5)
	_put("crane", Vector3(0, 0, -6)).set_meta("no_auto_collide", true)
	_put("great_ladle", Vector3(3.6, 7.6, -6)).set_meta("no_auto_collide", true)
	for i in 7:
		for s in [-1.0, 1.0]:
			_put("blast_main", Vector3(12.45 * s, 3.6, -20.0 + 6.0 * i)).set_meta("no_auto_collide", true)
	for v in VALVES:
		_put("blast_valve", v[0], v[1])
		var w := _put("valve_hand", v[0] + Vector3(0, 1.32, 0.62).rotated(Vector3.UP, v[1]), v[1])
		w.set_meta("no_auto_collide", true)
		_wheels.append(w)
		lamp(v[0] + Vector3(0, 3.1, 1.6).rotated(Vector3.UP, v[1]), Color(1.0, 0.72, 0.42), 2.0, 5.5)
	for i in TANKS.size():
		_build_tank(i)
	_put("flask_stack", Vector3(-10.2, 0, 21.5), 0.2)
	_put("flask_stack", Vector3(7.4, 0, 18.4), 1.3)
	_put("flask_stack", Vector3(-9.0, 0, -14.4), -0.4)
	_put("pig_stack", Vector3(5.4, 0, 21.8), 0.4)
	_put("pig_stack", Vector3(-5.2, 0, 19.0), 1.2)
	_put("pig_stack", LEDGER, 0.3)
	_put("sand_heap", Vector3(-10.3, 0, 2.0), 0.7)
	_put("sand_heap", Vector3(10.2, 0, 13.0), 2.0)
	for lz in [21.0, 6.0, -9.0]:
		for s in [-1.0, 1.0]:
			_put("work_lamp", Vector3(8.4 * s, 6.4, lz)).set_meta("no_auto_collide", true)
			lamp(Vector3(8.4 * s, 4.7, lz), Color(1.0, 0.76, 0.48), 4.2, 12.5, s * lz > 0.0 and _q >= 2)
	for lz in [-13.0, -5.0, 3.0, 9.0]:
		_run_lights.append(lamp(Vector3(0, 0.9, lz), FIRE, 2.6, 9.0, lz == -5.0))
	_tap_light = lamp(Vector3(0, 2.0, -16.4), FIRE, 6.0, 16.0, true)
	_tap_light.add_child(_sparks())
	loop_at("foundry_loop", Vector3(0, 3, -17), 2.0, 14.0)


func _sparks() -> GPUParticles3D:
	var p := GPUParticles3D.new()
	p.name = "Tap sparks"
	p.amount = [20, 40, 70, 110][_q]
	p.lifetime = 1.3
	p.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	p.visibility_aabb = AABB(Vector3(-6, -3, -3), Vector3(12, 8, 12))
	p.transform_align = GPUParticles3D.TRANSFORM_ALIGN_Z_BILLBOARD_Y_TO_VELOCITY
	var pm := BossFury.spark_process(FIRE, 1.5, 5.0)
	pm.direction = Vector3(0, 1, 0.8)
	pm.spread = 38.0
	p.process_material = pm
	p.draw_pass_1 = BossFury.spark_quad(0.035)
	p.position = Vector3(0, -1.2, -0.8)
	return p


func _build_tank(i: int) -> void:
	var at: Vector3 = TANKS[i]
	var n := _put("quench_tank", at)
	n.set_meta("no_auto_collide", true)
	var body := drum("Quench tank", at + Vector3(0, -0.2, 0), 1.05, 1.7)
	body.set_meta("on_shot", _tank_hit.bind(i))
	_tanks.append({"at": at, "full": true, "t": 0.0, "node": n})


func _build_office() -> void:
	var o := _put("office", OFFICE)
	o.set_meta("no_auto_collide", true)
	var x0 := OFFICE.x - 4.2
	var x1 := OFFICE.x + 4.2
	block("Office deck", Vector3(x0, DECK - 0.25, -24.7), Vector3(x1, DECK - 0.01, -18.3), "wood")
	for w in [[Vector3(x0 + 0.1, DECK, -24.6), Vector3(x0 + 0.3, DECK + 3, -19.5)], [Vector3(x1 - 0.3, DECK, -24.6), Vector3(x1 - 0.1, DECK + 3, -19.5)],
			[Vector3(x0, DECK, -24.7), Vector3(x1, DECK + 3, -24.4)], [Vector3(x0, DECK, -19.7), Vector3(9.05, DECK + 3, -19.5)],
			[Vector3(x0 + 1.2, DECK, -18.45), Vector3(x1, DECK + 1.1, -18.3)], [Vector3(x0 - 0.05, DECK, -19.6), Vector3(x0 + 0.03, DECK + 1.1, -18.3)],
			[Vector3(x1 - 0.03, DECK, -19.6), Vector3(x1 + 0.05, DECK + 1.1, -18.3)]]:
		block("Office wall", w[0], w[1], "wood")
	for px in [x0 + 0.2, x1 - 0.2]:
		for pz in [-24.5, -18.4]:
			block("Office post", Vector3(px - 0.16, 0, pz - 0.16), Vector3(px + 0.16, DECK - 0.3, pz + 0.16), "metal")
	ramp("Office stair", Vector3(x0 + 0.6, 0.0, -11.7), Vector3(x0 + 0.6, DECK, -18.35), 1.1)
	for s in [0.0, 1.2]:
		var rail := ramp("Stair rail", Vector3(x0 + s, 0.5, -11.9), Vector3(x0 + s, DECK + 0.5, -18.35), 0.08)
		rail.collision_layer = 1
	_put("desk", Vector3(5.5, DECK, -22.4)).set_meta("no_auto_collide", true)
	_put("filing_cabinet", Vector3(3.6, DECK, -24.0)).set_meta("no_auto_collide", true)
	_put("filing_cabinet", Vector3(5.0, DECK, -24.0)).set_meta("no_auto_collide", true)
	var tel := _put("telephone", Vector3(8.0, DECK + 1.45, -24.42), 0.0, PropKit.TRAIN)
	tel.set_meta("no_auto_collide", true)
	_put("speaking_tube", Vector3(6.9, DECK, -24.42)).set_meta("no_auto_collide", true)
	_office_light = lamp(Vector3(6.4, DECK + 2.3, -21.8), Color(1.0, 0.84, 0.64), 1.05, 7.5, _q >= 2)
	_ledger = _put("order_ledger", Vector3(5.85, DECK + 0.81, -22.3), 0.2)
	_ledger.set_meta("no_auto_collide", true)
	tolland = person("res://assets/models/actors/tolland.glb", 1.78, Vector3(5.5, DECK, -23.5), OFFICE_DOOR,
		{"idle": ["res://assets/anim/ual1.glb", "Idle"], "talk": ["res://assets/anim/ual1.glb", "Idle_Talking"], "fold": ["res://assets/anim/ual2.glb", "Idle_FoldArms"]}, "fold")
	tolland.name = "Tolland"


func place_boss(b: Node3D) -> void:
	b.global_position = BOSS_AT
	b.armor = 0.7
	b.bled.connect(func(_at: Vector3) -> void: _hotter())


# ------------------------------------------------------------------ what to do next

func objective_text() -> String:
	match stage:
		"yard": return "Get into the bell works"
		"valves": return "Shut the three blast valves (%d/3)" % shut
		"wave": return "Put down the night shift"
		"office": return "Climb to Tolland's office"
		"boss": return "Defeat the Smelter"
		"ledger": return "Take up the order ledger"
	return ""


func goal() -> Vector3:
	match stage:
		"yard": return Vector3(0, 0, 27.0)
		"valves", "wave": return VALVES[mini(shut, 2)][0]
		"office": return OFFICE_DOOR if main.player.global_position.y > 0.6 or near(main.player.global_position, Vector3(2.9, 0, -11.4), 2.4) else Vector3(2.9, 0, -11.4)
		"ledger": return LEDGER
	return Vector3.INF


func goal_name() -> String:
	return {"yard": "Bell works", "valves": "Blast valve", "wave": "Blast valve", "office": "Tolland", "ledger": "Order ledger"}.get(stage, "")


func spot(at: Vector3) -> Dictionary:
	match stage:
		"valves":
			if not _turning and near(at, VALVES[shut][0], 2.3):
				return {"text": "Shut the blast valve", "do": _shut_valve}
		"office":
			if near(at, OFFICE_DOOR, 1.7):
				return {"text": "Go in", "do": _meet_tolland}
		"ledger":
			if near(at, LEDGER, 2.2):
				return {"text": "Take up the order ledger", "do": _finish}
	return {}


func checkpoint() -> String:
	match stage:
		"yard": return "gate" if main.player.global_position.z < 58.0 and _yard_clear() else ""
		"valves": return "valves%d" % shut
		"office": return "office"
		"boss": return "boss" if main.marshal.active else "-"
		"ledger": return "ledger"
	return "-"


func _yard_clear() -> bool:
	return main._live_husks().is_empty()


func begin(resuming: bool) -> void:
	if not resuming:
		for y in YARD:
			main._make_husk(y[0], y[1])
	if not resuming and not Game.play_intro:
		say("f8_mara_horse", 1.5)


func resume(at: String, _done: Array) -> void:
	for id in ["tol_tube_1", "tol_tube_2", "f8_eli_valves"]:
		_said[id] = true
	if at == "gate":
		return
	if at.begins_with("valves"):
		shut = int(at.trim_prefix("valves"))
		stage = "valves"
	else:
		shut = 3
		stage = "office"
	for i in shut:
		_wheels[i].rotate_object_local(Vector3.BACK, -TAU * 1.5)
	_set_heat([1.0, 0.72, 0.48, 0.26][shut], 0.0)
	if at in ["boss", "ledger"]:
		tolland.visible = false
		_drop_ledger()
	if at == "boss":
		_set_heat(1.0, 0.0)
		main.marshal.global_position = BOSS_AT
		stage = "coming"
		Checkpoint._later(main, 1.5, _fight)
	elif at == "ledger":
		main.marshal.visible = true
		main.marshal.global_position = main._ground_at(Vector3(-3.4, 0, -4.0))
		main.marshal.lie_dead()
		stage = "ledger"


# ------------------------------------------------------------------ every frame

func process(delta: float) -> void:
	clock += delta
	var p: CharacterBody3D = main.player
	var at := p.global_position
	var indoors := absf(at.x) < 13.4 and absf(at.z) < 26.4
	_snow.global_position = Vector3(at.x, 9.0, maxf(at.z, 45.0) if indoors else maxf(at.z, 43.0))
	_scald(delta, at)
	for t in _tanks:
		if not t.full:
			t.t -= delta
			if t.t <= 0.0:
				t.full = true
				play("quench", t.at, -16.0, 1.6)
	if _soft > 0.0:
		_soft -= delta
		if _soft <= 0.0 and is_instance_valid(main.marshal):
			main.marshal.armor = 0.7
	match stage:
		"yard":
			if at.z < 58.5:
				say("tol_tube_1")
			if at.z < 38.0:
				say("tol_tube_2")
			if at.z < 28.4:
				stage = "valves"
				say("f8_eli_valves", 0.4)
				announce()
		"wave":
			if foes_down():
				stage = "valves" if shut < 3 else "office"
				if shut == 3:
					say("tol_valve_3", 0.6)
				elif shut == 1:
					say("tol_valve_2", 0.8)
				announce()
		"boss":
			if not _hinted and main.marshal.active and clock > 9.0:
				_hinted = true
				say("f8_quench")


## Standing in the pour.
func _scald(delta: float, at: Vector3) -> void:
	_burn -= delta
	if _burn > 0.0 or at.y > 0.16 or heat < 0.2:
		return
	var main_run := absf(at.x) < 0.44 and at.z > RUN_FROM and at.z < RUN_TO
	var side_run: bool = _phase > 1 and absf(at.x) < 5.2 and (absf(at.z - 8.0) < 0.44 or absf(at.z + 8.0) < 0.44)
	if main_run or side_run:
		_burn = 0.5
		main.player.take_damage(12)
		Vfx.impact(main, at + Vector3(0, 0.15, 0), Vector3.UP, "metal")
		main.play_sfx_at(main.LANTERN_FIRE_SFX, at, -4.0, 1.4)


func _set_heat(to: float, secs: float) -> void:
	var set_it := func(v: float) -> void:
		heat = v
		_molten.set_shader_parameter("heat", v)
		for l in _run_lights:
			l.light_energy = 2.6 * v
		_tap_light.light_energy = 6.0 * v
	if secs <= 0.0:
		set_it.call(to)
	else:
		create_tween().tween_method(set_it, heat, to, secs).set_trans(Tween.TRANS_SINE)


func _shut_valve() -> void:
	_turning = true
	var i := shut
	play("valve_shut", VALVES[i][0] + Vector3(0, 1.3, 0), 0.0)
	var w: Node3D = _wheels[i]
	create_tween().tween_method(func(v: float) -> void: w.rotation = Vector3(0, VALVES[i][1], 0); w.rotate_object_local(Vector3.BACK, -v), 0.0, TAU * 1.5, 2.2).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	if not await wait(1.5):
		return
	shut += 1
	_turning = false
	stage = "wave"
	shake(0.18)
	_set_heat([1.0, 0.72, 0.48, 0.26][shut], 2.5)
	announce()
	if shut == 1:
		say("tol_valve_1", 0.8)
	_foes = [self]
	var out := []
	for k in VALVES[i][2].size():
		out.append(rise(VALVES[i][2][k], VALVES[i][3][k]))
		if not await wait(0.4):
			return
	_foes = out


# ------------------------------------------------------------------ Tolland, and what he made

func _meet_tolland() -> void:
	stage = "talk"
	if not await scene("foundry_office", _stage_office):
		return
	tolland.visible = false
	_drop_ledger()
	_office_light.light_energy = 0.0
	_set_heat(1.0, 0.0)
	main.marshal.global_position = BOSS_AT
	hand_back(Vector3(1.6, 0.05, 12.5), BOSS_AT)
	_fight()


func _drop_ledger() -> void:
	for mi in _ledger.find_children("*", "MeshInstance3D", true, false):
		for i in mi.mesh.get_surface_count():
			var src := mi.mesh.surface_get_material(i) as BaseMaterial3D
			if src and src.albedo_color.get_luminance() > 0.35 and mi.get_surface_override_material(i) == null:
				var page := src.duplicate() as BaseMaterial3D
				page.albedo_color = src.albedo_color.darkened(0.55)
				mi.set_surface_override_material(i, page)
	_ledger.position = LEDGER + Vector3(0.05, 0.55, 0.05)
	_ledger.rotation.y = 0.72


func _fight() -> void:
	stage = "boss"
	clock = 0.0
	wake_boss(main.SMELTER_MUSIC_PATH)


## Each time he breaks, more of the floor runs.
func _hotter() -> void:
	_phase += 1
	_set_heat(1.0 + 0.18 * _phase, 1.6)
	create_tween().tween_method(func(v: float) -> void: _branch.set_shader_parameter("heat", v), 0.0 if _phase == 2 else 1.0, 1.0 if _phase == 2 else 1.4, 2.4)
	if _phase == 2:
		for z in [-8.0, 8.0]:
			for s in [-1.0, 1.0]:
				_run_lights.append(lamp(Vector3(3.8 * s, 0.8, z), FIRE, 0.0, 7.0))
		main.hud.show_message("The side channels are running. Mind your feet.", 3.5)
	_phase_bursts()


func _phase_bursts() -> void:
	for i in 10:
		var z := randf_range(RUN_FROM + 1.0, RUN_TO - 1.0)
		EnemyShot.eruption(main, Vector3(0, 0.1, z), FIRE, 1.1)
		if not await wait(0.12):
			return


func summoned(count: int) -> void:
	var p: Vector3 = main.player.global_position
	for i in mini(count, 3):
		var a := TAU * i / 3.0 + randf()
		var at := Vector3(clampf(p.x + cos(a) * 7.0, -11.0, 11.0), 0, clampf(p.z + sin(a) * 7.0, -15.0, 22.0))
		rise(at, [4, 10, 22][i])


func _tank_hit(_at: Vector3, i: int) -> void:
	var t: Dictionary = _tanks[i]
	play("impact_metal", t.at, -8.0)
	if not t.full:
		return
	t.full = false
	t.t = REFILL
	var floor_at := Vector3(t.at.x, 0.05, t.at.z)
	play("quench", floor_at + Vector3(0, 1, 0), 2.0, 1.0, 22.0)
	_water(t.at + Vector3(0, -0.3, 0))
	var b: Node3D = main.marshal
	if stage != "boss" or b.dead or Vector2(b.global_position.x - t.at.x, b.global_position.z - t.at.z).length() > 3.3:
		_steam(floor_at, 0.6)
		return
	_steam(floor_at, 1.6)
	shake(0.5)
	if b.fury and b.fury.changing():
		return
	b.armor = 1.0
	b.take_damage(95)
	if b.dead or (b.fury and b.fury.changing()):
		return
	b.armor = 1.45
	_soft = 5.0
	b.stun(4.2)
	Game.hit_stop(0.09)
	main.hud.show_message("He's set hard. Now, while he can't move!", 2.6)
	var skin: ShaderMaterial = b.molten_skin
	if skin:
		var tw := create_tween()
		tw.tween_method(func(v: float) -> void: skin.set_shader_parameter("heat", v), 1.0, 0.12, 0.35)
		tw.tween_interval(3.4)
		tw.tween_method(func(v: float) -> void: skin.set_shader_parameter("heat", v), 0.12, 1.0, 1.2)


func _water(at: Vector3) -> Node:
	var p := GPUParticles3D.new()
	p.one_shot = true
	p.explosiveness = 0.55
	p.amount = 160
	p.lifetime = 1.1
	p.transform_align = GPUParticles3D.TRANSFORM_ALIGN_Z_BILLBOARD_Y_TO_VELOCITY
	p.visibility_aabb = AABB(Vector3(-4, -7, -4), Vector3(8, 9, 8))
	var pm := ParticleProcessMaterial.new()
	pm.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_BOX
	pm.emission_box_extents = Vector3(0.9, 0.2, 0.9)
	pm.direction = Vector3.DOWN
	pm.spread = 14.0
	pm.initial_velocity_min = 2.0
	pm.initial_velocity_max = 5.0
	pm.gravity = Vector3(0, -14, 0)
	pm.scale_min = 0.5
	pm.scale_max = 1.6
	pm.color_ramp = Vfx._ramp([[0.0, Color(0.75, 0.85, 1.0, 0.0)], [0.1, Color(0.80, 0.88, 1.0, 0.55)], [0.8, Color(0.85, 0.9, 1.0, 0.45)], [1.0, Color(1, 1, 1, 0)]])
	p.process_material = pm
	var q := QuadMesh.new()
	q.size = Vector2(0.09, 0.85)
	var m := StandardMaterial3D.new()
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.vertex_color_use_as_albedo = true
	m.albedo_texture = Vfx.soft_tex()
	m.roughness = 0.15
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	q.material = m
	p.draw_pass_1 = q
	main.level_root.add_child(p)
	p.global_position = at
	p.emitting = true
	p.finished.connect(p.queue_free)
	return p


func _steam(at: Vector3, size: float) -> Node:
	var p := GPUParticles3D.new()
	p.one_shot = true
	p.explosiveness = 0.7
	p.amount = int(34 * size) + 10
	p.lifetime = 2.6
	p.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	p.visibility_aabb = AABB(Vector3(-6, -1, -6), Vector3(12, 10, 12))
	var pm := ParticleProcessMaterial.new()
	pm.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_SPHERE
	pm.emission_sphere_radius = 0.8
	pm.direction = Vector3.UP
	pm.spread = 70.0
	pm.initial_velocity_min = 1.5
	pm.initial_velocity_max = 5.5 * size
	pm.damping_min = 2.0
	pm.damping_max = 4.0
	pm.gravity = Vector3(0, 1.1, 0)
	pm.angle_max = 360.0
	pm.anim_offset_max = 1.0
	pm.scale_curve = Vfx._curve_tex([Vector2(0, 0.3), Vector2(0.3, 0.8), Vector2(1, 1.0)])
	pm.color_ramp = Vfx._ramp([[0.0, Color(0.9, 0.92, 0.96, 0.0)], [0.08, Color(0.88, 0.90, 0.95, 0.6)], [0.4, Color(0.80, 0.82, 0.88, 0.35)], [1.0, Color(0.7, 0.72, 0.8, 0.0)]])
	p.process_material = pm
	var q := QuadMesh.new()
	q.size = Vector2.ONE * 2.3 * size
	q.material = Vfx.smoke_material(Color.WHITE)
	p.draw_pass_1 = q
	main.level_root.add_child(p)
	p.global_position = at + Vector3(0, 0.6, 0)
	p.emitting = true
	p.finished.connect(p.queue_free)
	return p


func boss_down() -> void:
	stage = "ledger"
	for e in main._live_husks():
		e.call("_die")
	_set_heat(0.22, 4.0)
	create_tween().tween_method(func(v: float) -> void: _branch.set_shader_parameter("heat", v), 1.0, 0.0, 4.0)
	_phase = 1
	if main.marshal.molten_skin:
		create_tween().tween_method(func(v: float) -> void: main.marshal.molten_skin.set_shader_parameter("heat", v), 1.0, 0.08, 5.0)
	main._set_music_track(main.FOUNDRY_MUSIC_PATH, main.TOWN_MUSIC_PATH)
	announce()


func warm() -> void:
	var cam: Camera3D = main.player.camera
	var at := cam.global_transform * Vector3(0, -1.0, -5.0)
	var tried := [_water(at + Vector3(0, 2, 0)), _steam(at, 0.6)]
	main.marshal.visible = true
	main.marshal.global_position = at + Vector3(1.5, 0, 0)
	for _f in 4:
		await RenderingServer.frame_post_draw
	for n in tried:
		n.queue_free()
	main.marshal.visible = false
	main.marshal.global_position = BOSS_AT


# ------------------------------------------------------------------ scenes

func stage_intro(d: CineDirector) -> void:
	var m := mara.global_position
	var h := Vector3(0, 1.5, 0)
	main._hide_lantern_for(d, 28.0)
	# Back along the one line of prints, then the works, then Mara and the horse that won't stand.
	d.shot(7.6, Vector3(3.6, 0.75, 101.0), Vector3(1.4, 0.2, 90.0), Vector3(2.8, 1.5, 95.0), Vector3(0.4, 2.2, 70.0), 44.0, 38.0)
	d.shot(3.4, m + Vector3(1.3, 1.55, 1.5), m + h, m + Vector3(1.05, 1.55, 1.25), m + h, 34.0, 31.0)
	d.shot(8.0, Vector3(9.0, 3.2, 74.0), Vector3(-1.0, 6.0, 30.0), Vector3(5.0, 8.5, 66.0), Vector3(-1.0, 5.0, 20.0), 52.0, 46.0)
	d.shot(9.0, m + Vector3(2.4, 1.5, 0.9), m + Vector3(-0.9, 1.45, 0.4), m + Vector3(1.7, 1.55, 0.9), m + Vector3(-0.6, 1.5, 0.2), 40.0, 34.0)
	d.sound(19.4, Horse.NEIGH_SFX, 0.95, -8.0)
	d.sound(11.6, main.BELL_TOLL_SFX, 0.7, -18.0)


func _stage_office(d: CineDirector) -> void:
	var t := tolland
	var at := t.global_position
	var face := at + Vector3(0, 1.62, 0)
	var phone := Vector3(8.0, DECK + 1.5, -24.3)
	var b: Node3D = main.marshal
	main._hide_lantern_for(d, 54.0)
	main.player.global_position = Vector3(1.6, 0.05, 14.0)
	d.shot(6.3, Vector3(9.55, DECK + 1.65, -19.0), at + Vector3(0, 1.35, 0), Vector3(9.0, DECK + 1.62, -20.2), at + Vector3(0, 1.45, 0), 50.0, 42.0)
	d.shot(8.9, at + Vector3(1.15, 1.62, 1.7), face, at + Vector3(0.8, 1.62, 1.35), face, 32.0, 27.0)
	d.shot(4.0, phone + Vector3(-0.9, 0.15, 1.5), phone, phone + Vector3(-0.7, 0.12, 1.15), phone, 36.0, 32.0)
	d.shot(9.7, at + Vector3(1.75, 1.58, 0.35), face, at + Vector3(1.35, 1.60, 0.30), face, 32.0, 27.0)
	d.shot(5.2, phone + Vector3(-0.5, 0.05, 0.95), phone, phone + Vector3(-0.35, 0.05, 0.62), phone, 34.0, 30.0)
	d.shot(6.4, at + Vector3(1.5, 1.7, 2.1), at + Vector3(0, 1.5, 0), at + Vector3(1.1, 1.7, 1.7), face, 38.0, 32.0)
	d.shot(3.8, Vector3(-4.2, 1.0, -8.5), Vector3(0, 1.3, -16.0), Vector3(-3.4, 1.5, -9.5), Vector3(0, 1.5, -15.0), 52.0, 48.0)
	d.shot(5.8, [b, Vector3(0.9, 0.7, 4.2)], [b, Vector3(0, 1.9, 0)], [b, Vector3(0.5, 0.9, 3.3)], [b, Vector3(0, 2.1, 0)], 46.0, 40.0)
	d.shot(4.6, Vector3(-3.0, 1.3, -6.5), Vector3(4.0, 3.6, -17.0), Vector3(-3.6, 1.5, -5.6), Vector3(4.6, 3.8, -17.5), 58.0, 62.0)
	d.beat(0.05, func() -> void: act(t, "fold"))
	d.beat(9.0, func() -> void: act(t, "talk", 0.8))
	d.beat(19.2, func() -> void: main._face(t, phone))
	d.beat(19.2, func() -> void: act(t, "idle"))
	d.beat(34.0, func() -> void:
		main._face(t, Vector3(5.5, DECK, -10.0))
		act(t, "fold"))
	d.sound(39.6, sfx("train_lurch"), 0.6, -2.0)
	d.shake(39.7, 0.35)
	d.sound(41.4, sfx("fire_pillar"), 0.8, 0.0)
	d.shake(41.4, 0.8)
	b.set("scripted", true)
	d.beat(41.3, func() -> void:
		_set_heat(1.35, 0.4)
		b.visible = true
		b.global_position = Vector3(0, 0.0, -15.2)
		b.rotation = Vector3(0, PI, 0)
		b.call("play_anim", "climb", 0.9, true)
		for k in 5:
			EnemyShot.eruption(main, Vector3(randf_range(-1.2, 1.2), 0.1, -15.5 + randf_range(-0.8, 0.8)), FIRE, 1.3)
		EnemyShot.column(main, Vector3(0, 0, -15.4), FIRE, 7.0, 1.4, 1.2))
	d.beat(44.4, func() -> void: b.call("play_anim", "taunt", 0.7, true))
	d.beat(50.0, func() -> void:
		b.global_position = Vector3(2.6, 0, -14.6)
		main._face(b, Vector3(6.0, 0, -20.0))
		b.call("play_anim", "attack", 0.75, true))
	d.sound(51.0, sfx("boss_impact"), 0.7, 2.0)
	d.sound(51.05, sfx("impact_metal"), 0.55, 2.0)
	d.shake(51.0, 1.2)
	d.beat(51.0, func() -> void:
		_office_light.light_energy = 0.0
		t.visible = false
		EnemyShot.eruption(main, Vector3(5.2, DECK, -18.8), FIRE, 1.4)
		Vfx.ash_burst(main, Vector3(5.2, DECK + 1.0, -19.4), 1.6))
	d.on_cleanup(func() -> void:
		if is_instance_valid(b):
			b.visible = true
			b.global_position = BOSS_AT
			b.call("play_anim", "idle"))


func _finish() -> void:
	if stage != "ledger":
		return
	stage = "done"
	main.play_sfx_at(load("res://audio/sfx/paper_pickup.wav"), LEDGER + Vector3(0, 1, 0), -4.0)
	finish("foundry_end", _stage_end, 9)


func _stage_end(d: CineDirector) -> void:
	_drop_ledger()
	main._hide_lantern_for(d, 38.0)
	main.player.global_position = Vector3(10.0, 0.05, 20.0)
	main.marshal.visible = false
	var b := FRESH_BELL
	var stand := b + Vector3(0.35, 0, 1.72)
	mara.visible = false
	mara = person(main.MARA, 1.66, Vector3(3.4, 0.0, -7.7), LEDGER, {"idle": ["res://assets/anim/ual1.glb", "Idle_Talking"], "reach": ["res://assets/anim/ual1.glb", "Interact", 1]})
	var fill := lamp(Vector3(0.7, 1.7, -1.2), Color(1.0, 0.66, 0.42), 0.5, 3.0, false, mara)
	fill.light_volumetric_fog_energy = 0.0
	var l := _ledger.global_position
	var h := Vector3(0, 1.5, 0)
	d.shot(13.4, l + Vector3(0.55, 0.75, 0.75), l, l + Vector3(0.30, 0.55, 0.42), l + Vector3(0, 0, 0.02), 40.0, 30.0)
	d.shot(6.2, [mara, Vector3(1.0, 1.58, -1.3)], [mara, h], [mara, Vector3(0.75, 1.56, -1.05)], [mara, h], 34.0, 28.0)
	d.shot(4.2, b + Vector3(3.9, 1.5, 3.9), b + Vector3(0.2, 1.25, 0.9), b + Vector3(3.2, 1.45, 3.3), b + Vector3(0.2, 1.25, 1.0), 40.0, 34.0)
	d.shot(4.0, b + Vector3(-1.5, 1.4, 2.1), b + Vector3(0.2, 1.22, 1.2), b + Vector3(-1.25, 1.4, 1.95), b + Vector3(0.2, 1.24, 1.15), 36.0, 29.0)
	d.shot(6.4, [mara, Vector3(1.45, 1.56, 0.15)], [mara, h], [mara, Vector3(1.15, 1.55, 0.22)], [mara, h], 34.0, 27.0)
	d.shot(3.8, b + Vector3(6.5, 2.4, 6.5), b + Vector3(0.8, 1.2, 0), b + Vector3(8.0, 3.2, 8.5), b + Vector3(0.6, 1.4, 0), 44.0, 48.0)
	d.beat(19.5, func() -> void:
		mara.global_position = stand
		main._face(mara, b)
		act(mara, "idle"))
	d.beat(21.4, func() -> void: act(mara, "reach", 0.45))
	d.sound(23.2, sfx("quench"), 1.8, -22.0)
	d.beat(27.6, func() -> void:
		act(mara, "idle")
		main._face(mara, b + Vector3(7.0, 0, 3.0)))
	d.sound(31.8, main.DEEP_KNOCK_SFX, 0.8, -10.0)
