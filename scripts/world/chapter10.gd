class_name Chapter10
extends LateChapter
## Chapter X, "The Great Bell". Down a stair cut in the salt, across a floor the Bell rings over,
## to the man who hung it. Then the last round.

const K := PropKit.SALT
const START := Vector3(0.6, 5.98, 59.5)
const HANG := Vector3(0, 10.0, 0)
const HARLAN_AT := Vector3(0.0, 0.0, 6.4)
const EVERY := 11.0            # seconds from one toll to the next
const FRONT := 13.0            # how fast the ring of it crosses the floor
const REACH := 27.0
const PEOPLE := "res://assets/models/actors/%s.glb"
const U1 := "res://assets/anim/ual1.glb"
const U2 := "res://assets/anim/ual2.glb"
const MOVES := {"idle": [U1, "Idle_Talking"], "still": [U1, "Idle"], "kneel": [U1, "Fixing_Kneeling"]}

var mara: Node3D
var harlan: Node3D             # the old man himself, once the fight has gone out of him
var bell: Node3D
var clapper: Node3D
var crack: Node3D
var stones: Array[Vector3] = []
var pilgrims: Array = []       # {node, lamp, light, to}
var _swing := 0.34             # how far the Bell goes over, in radians
var _phase := 0.0
var _struck := 0
var _rings: Array = []         # {node, r, hit}
var _bell_light: OmniLight3D
var _busy := false
var _armed := false            # the trigger answers
var _fired := false
var _waited := 0.0
var _hinted := false
var _open_for := 0.0
var _rope: Node3D
var _was_alone := false


# ------------------------------------------------------------------ building

func _build() -> void:
	name = "Chapter X director"
	stage = "descend"
	_light()
	_cavern()
	_stair()
	_hang_the_bell()
	_stand_the_stones()
	main.set_caches([Vector3(-1.5, 5.96, 56.0), Vector3(-15.5, 0, 6.0), Vector3(15.5, 0, 5.0), Vector3(-9.0, 0, -13.5), Vector3(10.0, 0, -13.0), Vector3(3.6, 0, 22.0)])
	var p: Node3D = main.player
	p.reset_view()
	p.global_position = START
	Nav.area = AABB(Vector3(-28.0, -1.5, -28.0), Vector3(56.0, 6.0, 60.0))
	mara = person(main.MARA, 1.66, START + Vector3(-1.5, 0, -1.6), Vector3(0, 5.98, 40), MOVES, "idle")
	mara.name = "Mara (Great Bell)"
	_keep_light(mara)
	loop_at("cavern_loop", Vector3(0, 6, 0), -9.0, 30.0)
	_people.call_deferred()


func _put(piece: String, at: Vector3, yaw := 0.0, size := 1.0) -> Node3D:
	var n := PropKit.place(main.level_root, piece, at, yaw, K)
	n.scale = Vector3.ONE * size
	if piece.begins_with("gallery") or piece.begins_with("salt_drift") or piece == "cut_step":
		n.set_meta("no_auto_collide", true)      # hollow or soft: a box round it would brick the passage up
	return n


func _light() -> void:
	_env.background_mode = Environment.BG_COLOR
	_env.background_color = Color(0.012, 0.015, 0.020)
	_env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	_env.ambient_light_color = Color(0.66, 0.69, 0.76)
	_env.ambient_light_energy = 0.20
	_env.reflected_light_source = Environment.REFLECTION_SOURCE_DISABLED
	_env.sdfgi_enabled = false
	_env.set_meta("wants_sdfgi", false)
	_env.tonemap_exposure = 1.05
	_env.fog_enabled = true
	_env.fog_light_color = Color(0.13, 0.145, 0.17)
	_env.fog_light_energy = 0.7
	_env.fog_density = 0.007
	_env.fog_sky_affect = 1.0
	_env.volumetric_fog_enabled = true
	_env.volumetric_fog_density = 0.011
	_env.volumetric_fog_albedo = Color(0.80, 0.84, 0.92)
	_env.glow_enabled = true
	_env.glow_intensity = 0.7
	_env.glow_bloom = 0.05
	# One long shaft of moon from a crack in the salt, down over the Bell.
	main.sun_light.visible = false
	var s := SpotLight3D.new()
	s.name = "Shaft"
	s.light_color = Color(0.80, 0.87, 1.0)
	s.light_energy = 14.0
	s.light_volumetric_fog_energy = 2.2
	s.spot_range = 44.0
	s.spot_angle = 26.0
	s.spot_attenuation = 0.7
	s.spot_angle_attenuation = 0.6
	s.shadow_enabled = true
	main.level_root.add_child(s)
	s.look_at_from_position(Vector3(-7.0, 21.0, 9.0), Vector3(0.6, 0, -0.6), Vector3.UP)
	var l := OmniLight3D.new()
	l.name = "Eli's lantern"
	l.light_color = Color(1.0, 0.70, 0.42)
	l.light_energy = 0.9
	l.light_cull_mask = 0xFFFFF & ~HeroRevolver.VIEW_LAYER
	l.omni_range = 9.0
	l.omni_attenuation = 1.3
	l.shadow_enabled = _q >= 2
	l.light_volumetric_fog_energy = 0.1
	l.position = Vector3(-0.45, 1.35, -0.2)
	main.player.add_child(l)
	var hand := OmniLight3D.new()
	hand.light_color = Color(1.0, 0.72, 0.46)
	hand.light_energy = 0.30
	hand.omni_range = 3.0
	hand.light_cull_mask = HeroRevolver.VIEW_LAYER
	hand.light_volumetric_fog_energy = 0.0
	hand.position = Vector3(-0.7, 2.1, 0.1)
	main.player.add_child(hand)


## A little warm light that goes with a face, so nobody talks out of a black hole.
func _keep_light(n: Node3D) -> void:
	var l := lamp(Vector3(0.7, 1.75, -1.3), Color(1.0, 0.82, 0.62), 0.55, 3.4, false, n)
	l.light_volumetric_fog_energy = 0.0


func _cavern() -> void:
	var dome := MeshInstance3D.new()
	dome.name = "Salt cavern"
	var sm := SphereMesh.new()
	sm.radius = 1.0
	sm.height = 2.0
	sm.radial_segments = 96
	sm.rings = 48
	dome.mesh = sm
	dome.scale = Vector3(34.0, 25.0, 34.0)
	dome.position = Vector3(0, -2.0, 0)
	var mat := ShaderMaterial.new()
	mat.shader = preload("res://shaders/cavern_rock.gdshader")
	mat.set_shader_parameter("rock_albedo", load("res://assets/textures/pbr/rock_wall_10/diff.jpg"))
	mat.set_shader_parameter("rock_normal", load("res://assets/textures/pbr/rock_wall_10/nor.jpg"))
	mat.set_shader_parameter("vein_noise", Vfx.noise_tex())
	mat.set_shader_parameter("tint", Color(1.0, 0.98, 0.96))
	mat.set_shader_parameter("lift", 0.42)
	mat.set_shader_parameter("vein_color", Color(1.0, 0.72, 0.36))
	mat.set_shader_parameter("vein_energy", 0.5)
	mat.set_shader_parameter("door", Vector2(2.4, 3.95))
	dome.material_override = mat
	dome.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	main.level_root.add_child(dome)
	# The floor: the kit's own salt, laid flat and drifted up against the walls.
	var ground := MeshInstance3D.new()
	ground.name = "Salt floor"
	var pm := PlaneMesh.new()
	pm.size = Vector2(80, 80)
	ground.mesh = pm
	ground.position.y = -0.03
	var salt := _salt_material()
	if salt:
		salt.uv1_triplanar = true
		salt.uv1_world_triplanar = true
		salt.uv1_scale = Vector3.ONE * 0.22
		ground.material_override = salt
	main.level_root.add_child(ground)
	block("Cavern floor", Vector3(-36, -1, -36), Vector3(36, 0, 39), "sand")
	_put("dais", Vector3.ZERO)
	var ring := StaticBody3D.new()
	ring.name = "Cavern walls"
	ring.set_meta("surface", "stone")
	main.level_root.add_child(ring)
	for i in 40:
		var a := TAU * i / 40.0
		var p := Vector3(cos(a) * 28.5, 4.0, sin(a) * 28.5)
		if absf(p.x) < 2.6 and p.z > 0.0:
			continue
		var cs := CollisionShape3D.new()
		var b := BoxShape3D.new()
		b.size = Vector3(4.7, 10.0, 1.6)
		cs.shape = b
		cs.position = p
		cs.rotation.y = -a + PI * 0.5
		ring.add_child(cs)
	var r := RandomNumberGenerator.new()
	r.seed = 1771
	for i in 18:
		var a := TAU * (i + 0.5) / 18.0
		if absf(wrapf(a - PI * 0.5, -PI, PI)) < 0.17:
			continue
		var far := Vector3(cos(a), 0, sin(a))
		_put("salt_drift_2", far * r.randf_range(27.5, 30.0) + Vector3(0, -0.25, 0), -a + PI * 0.5 + r.randf_range(-0.3, 0.3), r.randf_range(1.0, 1.5))
		if i % 3 == 0:
			_put("salt_column", far * 25.5, r.randf() * TAU)
			drum("Salt column", far * 25.5, 2.2, 12.0, "stone")
		elif i % 3 == 1:
			var at := far * r.randf_range(22.0, 24.0)
			_put("salt_spike", at, r.randf() * TAU, r.randf_range(0.8, 1.35))
			drum("Salt spike", at, 0.7, 3.0, "stone")
		else:
			_put("salt_crystals", far * r.randf_range(20.5, 23.0), r.randf() * TAU, r.randf_range(0.9, 1.6))
	for i in 16:
		var a := r.randf() * TAU
		var d := r.randf_range(9.0, 25.0)
		var y := 25.0 * sqrt(maxf(0.0, 1.0 - d * d / (34.0 * 34.0))) - 2.0
		_put("salt_fang", Vector3(cos(a) * d, y + 0.3, sin(a) * d), r.randf() * TAU, r.randf_range(0.7, 1.4))
	lamp(Vector3(0, 13.5, -13), Color(0.76, 0.84, 1.0), 2.0, 26.0)
	lamp(Vector3(-17, 6, 12), Color(0.84, 0.88, 1.0), 1.1, 18.0)
	lamp(Vector3(17, 6, 10), Color(1.0, 0.86, 0.68), 1.1, 18.0)
	_dust()


func _salt_material() -> StandardMaterial3D:
	var bit := PropKit.make("salt_drift_1", K)
	for mi in bit.find_children("*", "MeshInstance3D", true, false):
		for i in mi.mesh.get_surface_count():
			var m: Material = mi.mesh.surface_get_material(i)
			if m is StandardMaterial3D:
				bit.queue_free()
				return m.duplicate()
	bit.queue_free()
	return null


## Salt coming down off the roof, always, like the first minute of snow.
func _dust() -> void:
	var p := GPUParticles3D.new()
	p.name = "Saltfall"
	p.amount = [180, 320, 520, 760][_q]
	p.lifetime = 12.0
	p.preprocess = 12.0
	p.visibility_aabb = AABB(Vector3(-30, -20, -30), Vector3(60, 26, 60))
	var pm := ParticleProcessMaterial.new()
	pm.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_BOX
	pm.emission_box_extents = Vector3(24, 0.5, 26)
	pm.gravity = Vector3(0, -0.35, 0)
	pm.turbulence_enabled = true
	pm.turbulence_noise_strength = 0.5
	pm.turbulence_noise_scale = 3.0
	pm.scale_min = 0.4
	pm.scale_max = 1.2
	p.process_material = pm
	var q := QuadMesh.new()
	q.size = Vector2(0.03, 0.03)
	var m := StandardMaterial3D.new()
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
	m.albedo_texture = Vfx.soft_tex()
	m.albedo_color = Color(0.92, 0.94, 1.0, 0.8)
	m.shading_mode = BaseMaterial3D.SHADING_MODE_PER_VERTEX
	q.material = m
	p.draw_pass_1 = q
	p.position = Vector3(0, 14, 0)
	main.level_root.add_child(p)


## From the salt flat down: a level passage, twenty-seven steps, and the mouth of the cavern.
func _stair() -> void:
	const LOW := 38.5
	for i in 27:
		_put("cut_step", Vector3(0, 0.22 * (i + 1), LOW + 0.5 * i + 0.25))
	ramp("Cut stair", Vector3(0, 0.0, LOW - 0.25), Vector3(0, 5.94, LOW + 13.25), 4.4, "stone")
	block("Upper passage floor", Vector3(-2.4, 4.94, LOW + 13.2), Vector3(2.4, 5.94, 66), "stone")
	for s in [-1.0, 1.0]:
		block("Passage wall", Vector3(2.15 * s, -1, 30.2), Vector3(3.2 * s, 12, 66), "stone")
	block("Passage end", Vector3(-3, 4, 62.4), Vector3(3, 12, 63.4), "stone")
	_put("gallery_6", Vector3(0, 0, 35.7))
	_put("gallery_6", Vector3(0, 0.02, 37.6), PI)
	for f in [["salt_spike", 3.1, 32.2, 1.1], ["salt_spike", -3.2, 32.4, 1.25], ["salt_crystals", 2.7, 31.4, 1.0], ["salt_crystals", -2.8, 31.6, 1.2], ["salt_drift_2", 5.2, 32.2, 0.9], ["salt_drift_2", -5.4, 32.2, 1.0]]:
		_put(f[0], Vector3(f[1], -0.1, f[2]), f[1] * 1.7, f[3])
	for z in [54.6, 60.6]:
		_put("gallery_6", Vector3(0, 5.94, z))
	var lean := atan2(5.94, 13.5)
	for t in [0.2, 0.5, 0.79]:
		var g := _put("gallery_6", Vector3(0, 5.94 * t, LOW + 13.5 * t))
		g.rotation.x = -lean
		if t > 0.7:
			g.scale = Vector3(1.14, 1.14, 1.0)      # its mouth goes round the level passage, not inside it
	var top := MeshInstance3D.new()
	top.name = "Upper passage floor"
	var tm := BoxMesh.new()
	tm.size = Vector3(4.9, 0.3, 14.4)
	top.mesh = tm
	top.material_override = (main.level_root.get_node("Salt floor") as MeshInstance3D).material_override
	top.position = Vector3(0, 5.94 - 0.15, 58.9)
	top.set_meta("no_auto_collide", true)
	main.level_root.add_child(top)
	# The way in has come down behind them.
	var fall := top.duplicate() as MeshInstance3D
	fall.name = "Fallen salt"
	fall.scale = Vector3(1.2, 1.0, 0.4)
	fall.rotation.x = deg_to_rad(68.0)
	fall.position = Vector3(0, 7.3, 64.6)
	main.level_root.add_child(fall)
	_put("salt_drift_2", Vector3(0.4, 5.6, 64.2), 0.1, 1.0)
	for f in [[-1.3, 5.7, 63.2, 1.3], [0.3, 5.6, 63.7, 1.7], [1.6, 5.8, 63.1, 1.2], [-0.5, 6.6, 64.0, 1.5], [1.0, 6.9, 64.2, 1.6]]:
		_put("salt_crystals", Vector3(f[0], f[1], f[2]), f[0] * 3.1, f[3])
	# Bigger passages round the joints, so no seam between two lengths looks out on nothing.
	_put("gallery_6", Vector3(0, -0.4, 39.6)).scale = Vector3(1.22, 1.3, 0.9)
	_put("gallery_6", Vector3(0, 5.2, 52.2)).scale = Vector3(1.4, 1.24, 1.0)
	_put("gallery_6", Vector3(0, -0.3, 36.3)).scale = Vector3(1.1, 1.17, 0.9)
	lamp(Vector3(0, 8.7, 51.6), Color(1.0, 0.72, 0.44), 0.9, 5.0)
	_put("salt_spike", Vector3(-1.7, 5.9, 62.2), 0.4, 0.9)
	_put("salt_spike", Vector3(1.8, 5.9, 62.6), 2.4, 1.1)
	for at in [Vector3(-1.9, 5.94, 57.8), Vector3(1.9, 5.94, 53.0), Vector3(-1.9, 3.1, 45.4), Vector3(1.9, 0.0, 36.6), Vector3(-1.9, 0, 33.4)]:
		_put("pilgrim_lamp", at)
		lamp(at + Vector3(0, 0.55, 0), Color(1.0, 0.70, 0.40), 1.0, 6.5)


func _hang_the_bell() -> void:
	_put("great_frame", Vector3.ZERO)
	for s in [-1.0, 1.0]:
		block("Bell tower", Vector3(3.75 * s, 0, -3.9), Vector3(5.0 * s, 11.5, 3.9), "wood")
	bell = Node3D.new()
	bell.name = "The Great Bell"
	main.level_root.add_child(bell)
	bell.position = HANG
	for piece in ["great_bell", "great_yoke"]:
		PropKit.place(bell, piece, Vector3.ZERO, 0.0, K).set_meta("no_auto_collide", true)
	crack = PropKit.place(bell, "bell_crack", Vector3.ZERO, 0.0, K)
	crack.set_meta("no_auto_collide", true)
	crack.visible = false
	clapper = PropKit.place(main.level_root, "great_clapper", HANG, 0.0, K)
	clapper.set_meta("no_auto_collide", true)
	var t := drum("Great Bell", Vector3(0, 4.75, 0), 3.2, 5.0)
	t.set_meta("on_shot", _bell_shot)
	_bell_light = lamp(Vector3(0, 5.4, 0), Color(1.0, 0.74, 0.40), 1.4, 13.0, true)
	_rope = _put("bell_rope", Vector3(-2.5, 9.15, 2.6))
	_rope.set_meta("no_auto_collide", true)
	_rope.scale = Vector3(0.68, 1.0, 0.68)
	lamp(Vector3(0, 3.2, 9.0), Color(1.0, 0.80, 0.56), 0.9, 11.0)


func _stand_the_stones() -> void:
	for i in 8:
		var a := TAU * (i + 0.5) / 8.0
		stones.append(Vector3(cos(a) * 10.6, 0, sin(a) * 10.6))
	for d in [14.0, -14.0, 62.0, -62.0, 118.0, -118.0]:
		var a := PI * 0.5 + deg_to_rad(d)
		stones.append(Vector3(cos(a) * 18.4, 0, sin(a) * 18.4))
	for s in stones:
		var yaw := atan2(s.x, s.z)
		_put("shelter", s, yaw)
		var b := block("Standing stone", Vector3(-1.35, 0, -0.5), Vector3(1.35, 3.2, 0.5))
		b.position = s + Vector3(0, 1.6, 0)
		b.rotation.y = yaw


# ------------------------------------------------------------------ the ones who were called

func _people() -> void:
	await get_tree().physics_frame
	if not is_instance_valid(main) or _fired:
		return
	var r := RandomNumberGenerator.new()
	r.seed = 206
	var files := ["townsman", "farmer", "clerk", "farmer", "townsman"]
	for i in 14:
		var walks := i >= 10
		var a := PI * 0.5 + (i - 4.5) * 0.52
		var to := Vector3(cos(a) * 15.0, 0, sin(a) * 15.0)
		var at := to
		if walks:
			at = [Vector3(1.0, 0, 34.0), Vector3(-1.0, 0, 31.5), Vector3(1.1, 5.94, 53.2), Vector3(-0.9, 5.94, 55.4)][i - 10]
			to = Vector3([4.5, -4.5, 3.0, -3.2][i - 10], 0, 15.6)
		var moves := {"idle": [U2, "Idle_Lantern"], "walk": [U1, "Walk_Formal"], "still": [U1, "Idle"]}
		var n := person(PEOPLE % files[i % 5], r.randf_range(1.64, 1.82), at, Vector3(0, at.y, 0), moves, "walk" if walks else "idle")
		n.name = "Pilgrim"
		dress(n, coat(Color(0.62, 0.60, 0.58), 0.08, 0.5))
		var ap := ActorRig.player_of(n.get_node("Body"))
		if ap and ap.is_playing():
			ap.seek(r.randf() * ap.current_animation_length)
		var lit := PropKit.place(main.level_root, "pilgrim_lamp", at, 0.0, K)
		lit.set_meta("no_auto_collide", true)
		var glow := lamp(Vector3(0, 0.25, 0), Color(1.0, 0.68, 0.36), 0.75, 4.2, false, lit)
		pilgrims.append({"node": n, "lamp": lit, "light": glow, "to": to, "walks": walks, "held": true})


func _carry(delta: float) -> void:
	for p in pilgrims:
		var n: Node3D = p.node
		if not is_instance_valid(n) or not n.visible:
			continue
		if p.walks:
			var way: Vector3 = p.to
			if n.global_position.z > 19.0:
				way = Vector3(clampf(p.to.x, -1.0, 1.0), 0, 18.9)
			var d := way - n.global_position
			d.y = 0.0
			if d.length() < 0.25:
				if way == p.to:
					p.walks = false
					act(n, "idle", 1.0, 0.6)
			else:
				var pl: Vector3 = main.player.global_position
				if Vector2(pl.x - n.global_position.x, pl.z - n.global_position.z).length() > 1.3 or pl.z > n.global_position.z:
					n.global_position += d.normalized() * 0.62 * delta
				var z := n.global_position.z
				n.global_position.y = clampf((z - 38.25) / 13.5, 0.0, 1.0) * 5.94
				n.rotation.y = lerp_angle(n.rotation.y, atan2(-d.x, -d.z), minf(1.0, delta * 2.0))
		if p.held:
			(p.lamp as Node3D).global_position = hand_of(n, "R") + Vector3(0, -0.34, 0)


# ------------------------------------------------------------------ what to do next

func objective_text() -> String:
	match stage:
		"descend": return "Follow the pilgrims down"
		"cross": return "Reach the Great Bell. When it tolls, get behind a stone"
		"boss": return "Defeat the Bellwright"
	return ""


func goal() -> Vector3:
	match stage:
		"descend": return Vector3(0, 0, 27)
		"cross": return HARLAN_AT
	return Vector3.INF


func goal_name() -> String:
	return "Way down" if stage == "descend" else "The Great Bell"


func checkpoint() -> String:
	match stage:
		"descend": return ""
		"cross": return "cross" if not _busy else "-"
		"boss": return "boss" if main.marshal.active else "-"
		"last": return "last"
	return "-"


func place_boss(b: Node3D) -> void:
	b.global_position = HARLAN_AT


func begin(resuming: bool) -> void:
	if not resuming:
		say("bw_far_1", 5.0)


func resume(at: String, _done: Array) -> void:
	mara.visible = false
	match at:
		"cross":
			stage = "cross"
		"boss":
			stage = "coming"
			Checkpoint._later(main, 1.5, _fight)
		"last":
			main.marshal.lie_dead()
			main.marshal.visible = false
			_swing = 0.0
			_kneel()
			_last()


# ------------------------------------------------------------------ every frame

func process(delta: float) -> void:
	clock += delta
	_ring_it(delta)
	_carry(delta)
	var p: Vector3 = main.player.global_position
	match stage:
		"descend":
			if p.z < 41.0:
				say("bw_far_2")
			if p.z < 29.0:
				stage = "cross"
				_phase = EVERY - 4.0
				say("b10_toll", 0.6)
				announce()
		"cross":
			if not _busy and Vector2(p.x, p.z).distance_to(Vector2(HARLAN_AT.x, HARLAN_AT.z)) < 6.2:
				_truth()
			elif clock > 5.0 and p.distance_to(Vector3(0, 0, 15)) < 6.0 and not _voice_busy():
				say("b10_pil")
		"boss":
			_open_for = maxf(0.0, _open_for - delta)
			main.marshal.armor = 1.9 if _open_for > 0.0 else 0.75
		"last":
			_vigil(delta)


func _voice_busy() -> bool:
	return _voice != null and _voice.playing


## Eleven seconds over and eleven back: it goes to the end of its swing, and there the clapper lands.
func _ring_it(delta: float) -> void:
	var a := 0.0
	var pace := EVERY
	if stage == "boss" and main.marshal.fury:
		pace = [EVERY, EVERY, 9.5, 8.0][clampi(main.marshal.fury.phase, 0, 3)]
	if _swing > 0.001:
		_phase += delta
		if _phase >= pace:
			_phase -= pace
			_struck += 1
			_toll()
		# Slack water in the middle of the swing, a long lean at each end.
		var side := 1.0 if _struck % 2 == 0 else -1.0
		a = -side * cos(PI * smoothstep(0.0, 1.0, _phase / pace)) * _swing
	bell.rotation.x = lerp_angle(bell.rotation.x, a, minf(1.0, delta * 6.0))
	clapper.rotation.x = lerp_angle(clapper.rotation.x, a * 1.55, minf(1.0, delta * 4.0))
	for r in _rings.duplicate():
		r.r += FRONT * delta
		var n: MeshInstance3D = r.node
		n.scale = Vector3(r.r, 1.0, r.r)
		var fade: float = 1.0 - r.r / REACH
		(n.material_override as ShaderMaterial).set_shader_parameter("power", 0.9 * sqrt(maxf(0.0, fade)))
		var p: Vector3 = main.player.global_position
		var d := Vector2(p.x, p.z).length()
		if not r.hit and r.r >= d:
			r.hit = true
			if p.y < 2.5 and d < REACH - 1.0 and main.player.active and stage in ["cross", "boss"]:
				if _sheltered(p):
					shake(0.12)
				else:
					main.player.take_damage(24 if stage == "boss" else 18)
					shake(0.7)
		if r.r >= REACH:
			n.queue_free()
			_rings.erase(r)


## A stone between him and the Bell: close behind it, and not off to one side.
func _sheltered(p: Vector3) -> bool:
	var at := Vector2(p.x, p.z)
	for s in stones:
		var c := Vector2(s.x, s.z)
		var out := c.normalized()
		var behind := (at - c).dot(out)
		if behind > 0.2 and behind < 5.0 and absf((at - c).dot(out.orthogonal())) < 1.55:
			return true
	return false


func _toll() -> void:
	var near_it := clampf(1.0 - main.player.global_position.length() / 70.0, 0.2, 1.0)
	play("great_toll", HANG, 2.0, 1.0, 40.0)
	shake(0.35 * near_it)
	var tw := create_tween()
	tw.tween_property(_bell_light, "light_energy", 6.5, 0.07)
	tw.tween_property(_bell_light, "light_energy", 1.4, 1.6)
	var n := MeshInstance3D.new()
	n.name = "Toll"
	n.mesh = BossFury._sleeve(1.0, 1.0, 2.6, 96)
	var m := ShaderMaterial.new()
	m.shader = preload("res://shaders/boss_aura.gdshader")
	m.set_shader_parameter("noise_tex", Vfx.noise_tex())
	m.set_shader_parameter("tint", Color(1.0, 0.78, 0.40))
	m.set_shader_parameter("power", 0.9)
	m.set_shader_parameter("bright", 1.1)
	n.material_override = m
	n.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	n.position = Vector3(0, 1.3, 0)
	main.level_root.add_child(n)
	_rings.append({"node": n, "r": 0.5, "hit": false})
	if stage == "boss" and main.marshal.active and not main.marshal.fury.changing():
		main.marshal.stun(2.2)
		_open_for = 3.0
		if not _hinted:
			_hinted = true
			main.hud.show_message("He stops to listen to it. That's when to hit him.", 4.0)


func _bell_shot(at: Vector3) -> void:
	if stage == "last":
		return
	main.play_sfx_at(sfx("train_bell_hit"), at, 2.0, 0.42, 26.0)


# ------------------------------------------------------------------ the Bellwright

func _truth() -> void:
	_busy = true
	stage = "truth"
	main._fade_out_music(1.5)
	if not await scene("great_bell_truth", _stage_truth):
		return
	mara.visible = false
	hand_back(Vector3(0.8, 0.05, 16.0), HARLAN_AT + Vector3(0, 1.2, 0))
	_busy = false
	_fight()


func _fight() -> void:
	stage = "boss"
	clock = 0.0
	_phase = 0.0
	main.marshal.global_position = HARLAN_AT
	wake_boss(main.BELLWRIGHT_MUSIC_PATH)


func summoned(count: int) -> void:
	for i in mini(count, 4):
		var a: float = [0.5, 2.6, -0.5, 3.7][i]
		rise(Vector3(cos(a) * 14.0, 0, sin(a) * 14.0), [1, 4, 6, 9][i])


func boss_down() -> void:
	stage = "down"
	main.combat_music_started = false
	for e in main._live_husks():
		e.call("_die")
	main._fade_out_music(1.5)
	create_tween().tween_property(self, "_swing", 0.0, 9.0)
	announce(false)
	if not await wait(7.0):
		return
	if not await scene("great_bell_offer", _stage_offer):
		return
	_last()


## The old man on his knees by the rope, with nothing left in him but the asking.
func _kneel() -> void:
	main.marshal.visible = false
	if harlan == null:
		harlan = person(PEOPLE % "bellwright", 1.80, Vector3(-2.7, 0, 5.2), Vector3(0.4, 0, 12.0), MOVES, "kneel")
		harlan.name = "Josiah Harlan"
		hold(harlan, "kneel", 0.9, 3.8)
		look_up(harlan, Vector3(0.6, 1.9, 11.0))
		_keep_light(harlan)


# ------------------------------------------------------------------ the last round

## No music, nothing on the screen, one round in the gun. It waits as long as he does.
func _last() -> void:
	stage = "last"
	_busy = true
	_waited = 0.0
	_armed = false
	_swing = 0.0
	main._fade_out_music(1.5)
	main._set_ambience_track("")
	var p: Node3D = main.player
	mara.visible = true
	mara.global_position = Vector3(-0.55, 0, 9.3)
	act(mara, "idle")
	p.reset_view()
	p.global_position = Vector3(0.25, 0.05, 10.95)
	p.velocity = Vector3.ZERO
	main._face(p, Vector3(-0.45, 0.05, 9.3))
	main._face(mara, p.global_position)
	p.set_active(false)
	p.gun_root.visible = true
	var g: HeroRevolver = p.hero
	g.reset_full()
	for i in 6:
		g.chambers[i] = HeroRevolver.EMPTY
	g.chambers[g._chamber_at(0.0)] = HeroRevolver.LIVE
	g._update_rounds()
	g.sprinting = true           # the gun hangs at his side while she talks
	main.hud.visible = false
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
	Game.fade_to(0.0, 2.4)
	Game.score("end_lonely", -9.0, 4.0)
	var t := _whisper(["b10_f1", "b10_f2", "b10_f3", "b10_f4"], 2.6, 1.5)
	if not await wait(t + 0.3):
		return
	# She goes down on one knee and knocks on the floor, the way he heard it from above.
	act(mara, "kneel", 0.8, 0.6)
	if not await wait(1.3):
		return
	play("bell_knocks", mara.global_position + Vector3(0, 0.1, 0), 3.0, 1.0, 10.0)
	if not await wait(3.0):
		return
	act(mara, "idle", 0.8, 0.9)
	if not await wait(0.7):
		return
	if not await wait(_whisper(["b10_f5"], 0.0, 0.0) + 0.4):
		return
	_waited = 0.0
	_armed = true
	_offer_both()


## Speaks without putting anything on the screen but the words themselves.
func _whisper(ids: Array, delay: float, gap: float) -> float:
	for id in ids:
		delay = say(id, delay, false) + gap
	return delay


func _vigil(delta: float) -> void:
	var p: Node3D = main.player
	if p.active:
		p.set_active(false)      # the pause menu hands him back his legs; not here
	main.hud.visible = true      # for the subtitles alone
	main.hud.only_words = true
	if not is_instance_valid(mara) or not mara.visible or _fired:
		return
	if not _armed:
		return
	var before := _waited
	_waited += delta
	for k in [[32.0, "b10_f6"], [72.0, "b10_f7"], [125.0, "b10_f8"]]:
		if before < k[0] and _waited >= k[0]:
			_whisper([k[1]], 0.0, 0.0)


func _unhandled_input(e: InputEvent) -> void:
	if stage != "last" or main.game_paused or not main.game_started:
		return
	var p: Node3D = main.player
	if e is InputEventMouseMotion and Input.mouse_mode == Input.MOUSE_MODE_CAPTURED and not (_fired and not _was_alone):
		var sens := 0.0016 * float(Settings.get_value("mouse_sensitivity"))
		var inv := -1.0 if Settings.get_value("invert_y") else 1.0
		p.rotation.y -= e.relative.x * sens
		p.look_pitch = clampf(p.look_pitch - e.relative.y * sens * inv, -1.0, 1.1)
		p.camera.rotation.x = p.look_pitch
		p.hero.look_delta += e.relative
	elif e is InputEventMouseButton and e.pressed and e.button_index == MOUSE_BUTTON_LEFT:
		pull()
	elif e.is_action_pressed("interact"):
		stay()
	elif e is InputEventKey and e.pressed and not e.echo and e.keycode == KEY_ESCAPE:
		get_viewport().set_input_as_handled()
		p.pause_requested.emit()


## He has pulled it. The gun comes up past her to the Bell, and stays there a moment, and goes.
func pull() -> void:
	if not _armed or _fired:
		return
	_fired = true
	_armed = false
	Game.checkpoint = {}
	Game.score("", 0.0, 1.8)      # nothing at all under the shot
	_drop_hint()
	var p: Node3D = main.player
	if _voice:
		_voice.stop()
	p.hero.sprinting = false
	p.hero.want_ads = true
	var aim: Vector3 = Vector3(1.0, 6.3, 2.6) - p.camera.global_position
	var yaw: float = p.rotation.y + wrapf(atan2(-aim.x, -aim.z) - p.rotation.y, -PI, PI)
	var pitch := atan2(aim.y, Vector2(aim.x, aim.z).length())
	var tw := create_tween().set_parallel().set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	tw.tween_property(p, "rotation:y", yaw, 2.3)
	tw.tween_property(p, "look_pitch", pitch, 2.3)
	tw.tween_property(p.camera, "rotation:x", pitch, 2.3)
	if not await wait(3.3):
		return
	p.hero.request_fire()
	if not await wait(0.06):
		return
	_break()


func _break() -> void:
	var p: Node3D = main.player
	var at := HANG + Vector3(1.2, -3.6, 2.6)
	crack.visible = true
	main.play_sfx_at(sfx("bell_crack"), at, 4.0, 1.0, 40.0)
	shake(1.0)
	Vfx.impact(main, at, Vector3(0.3, -0.1, 0.9).normalized(), "metal")
	var tw := create_tween()
	tw.tween_property(_bell_light, "light_energy", 16.0, 0.08)
	tw.tween_property(_bell_light, "light_energy", 0.7, 5.0)
	create_tween().tween_property(bell, "rotation:x", 0.05, 0.2)
	p.hero.want_ads = false
	p.hero.sprinting = true
	# His eyes come back down to her.
	if not await wait(2.6):
		return
	var to: Vector3 = mara.global_position + Vector3(0, 1.45, 0) - p.camera.global_position
	var yaw: float = p.rotation.y + wrapf(atan2(-to.x, -to.z) - p.rotation.y, -PI, PI)
	var pitch := atan2(to.y, Vector2(to.x, to.z).length())
	var back := create_tween().set_parallel().set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	back.tween_property(p, "rotation:y", yaw, 2.4)
	back.tween_property(p, "look_pitch", pitch, 2.4)
	back.tween_property(p.camera, "rotation:x", pitch, 2.4)
	for i in pilgrims.size():
		_lay_down(pilgrims[i], 0.4 + i * 0.42)
	if not await wait(4.4):
		return
	if harlan:
		fold(harlan)
	if not await wait(3.0):
		return
	var t := _whisper(["b10_f9"], 0.0, 0.0)
	if not await wait(t + 1.6):
		return
	_was_alone = true
	fold(mara)
	Game.score("end_dawn", -3.0, 0.0)
	if not await wait(8.5):
		return
	main._end_play()
	main.game_won = true
	Game.saw_ending("dawn")
	await Game.fade_to(1.0, 3.5)
	Game.busy = false
	Game.start_epilogue()


# ------------------------------------------------------------------ the other way

var _hint: HBoxContainer

## Two quiet lines, low on the screen, once she has been waiting a while. Nothing says which is right.
func _offer_both() -> void:
	if not await wait(9.0) or not _armed:
		return
	_hint = HBoxContainer.new()
	_hint.alignment = BoxContainer.ALIGNMENT_CENTER
	_hint.add_theme_constant_override("separation", 90)
	_hint.set_anchors_preset(Control.PRESET_BOTTOM_WIDE)
	_hint.offset_top = -92.0
	_hint.offset_bottom = -60.0
	for w in [["LMB", "The Bell"], ["E", "Her hand"]]:
		var pair := HBoxContainer.new()
		pair.add_theme_constant_override("separation", 14)
		pair.add_child(UIKit.key_cap(w[0]))
		pair.add_child(UIKit.shadowed(UIKit.label(w[1], 28, UIKit.BONE, UIKit.SERIF_ITALIC), 1.0))
		_hint.add_child(pair)
	_hint.modulate.a = 0.0
	main.canvas.add_child(_hint)
	_hint.create_tween().tween_property(_hint, "modulate:a", 0.85, 3.0)


func _drop_hint() -> void:
	if is_instance_valid(_hint):
		var h := _hint
		var tw := h.create_tween()
		tw.tween_property(h, "modulate:a", 0.0, 0.5)
		tw.tween_callback(h.queue_free)
	_hint = null


## He lets the gun hang and takes her hand instead.
func stay() -> void:
	if not _armed or _fired:
		return
	_fired = true
	_armed = false
	Game.checkpoint = {}
	Game.score("", 0.0, 3.0)
	_drop_hint()
	var p: Node3D = main.player
	if _voice:
		_voice.stop()
	var to: Vector3 = mara.global_position + Vector3(0, 1.32, 0) - p.camera.global_position
	var yaw: float = p.rotation.y + wrapf(atan2(-to.x, -to.z) - p.rotation.y, -PI, PI)
	var pitch := atan2(to.y, Vector2(to.x, to.z).length())
	var tw := create_tween().set_parallel().set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	tw.tween_property(p, "rotation:y", yaw, 1.6)
	tw.tween_property(p, "look_pitch", pitch, 1.6)
	tw.tween_property(p.camera, "rotation:x", pitch, 1.6)
	tw.tween_property(p, "global_position", p.global_position + Vector3(to.x, 0, to.z).normalized() * 0.55, 2.2)
	if not await wait(1.5):
		return
	p.hero.reach(mara.global_position + Vector3(0.12, 1.12, 0.16), "clasp")
	if not await wait(0.6):
		return
	var t := _whisper(["b10_s1"], 0.0, 0.0)
	if not await wait(t + 0.7):
		return
	t = _whisper(["b10_s2"], 0.0, 0.0)
	if not await wait(t + 0.6):
		return
	main.hud.only_words = false
	Game.score("end_rope", -4.0, 0.0)
	if not await scene("great_bell_stay", _stage_stay):
		return
	main.hud.visible = false
	_stranger = false
	main._end_play()
	main.game_won = true
	Game.saw_ending("rope")
	Game.fade_to(1.0, 0.0)
	main.player.gun_root.visible = false
	await get_tree().create_timer(2.4).timeout
	var roll := CreditsRoll.new()
	roll.ending = "rope"
	main.canvas.add_child(roll)
	Game.fade_to(0.0, 1.2)
	await roll.finished
	Game.busy = false
	Game.goto_main_menu()


const AT_ROPE := Vector3(-2.28, 0.0, 4.72)
const HOLDING := {"idle": [U1, "Idle_Talking"], "still": [U1, "Idle"], "hold": [U1, "Idle_Torch"], "sit": [U1, "Sitting_Idle"]}
var _stranger := false         # the last shot is seen over somebody else's gun

## Three winters at the same rope, and then a night with boots on the stair.
func _stage_stay(d: CineDirector) -> void:
	_kneel()
	main.marshal.process_mode = Node.PROCESS_MODE_DISABLED
	main.marshal.visible = false
	_rope.rotation.x = -0.312          # drawn toward him, as a pulled rope is
	main.player.global_position = Vector3(3.0, 0.05, 19.0)
	main._hide_lantern_for(d, 90.0)
	var men := []
	for who in ["eli", "eli_mid", "eli_old"]:
		var n := person(PEOPLE % who, 1.80, AT_ROPE, Vector3(-0.2, 0, 14.0), HOLDING, "sit" if who == "eli_old" else "hold")
		n.name = who
		n.visible = who == "eli"
		n.set_meta("grip_root", true)
		if who == "eli_old":
			n.global_position.x += 0.22
			RopeGrip.on(n, _rope, 1.22, 0.0).pull = 0.03
		else:
			RopeGrip.on(n, _rope).pull = 0.05
		look_up(n, AT_ROPE + Vector3(1.4, 1.1, 5.0), 0.5)
		var l := lamp(Vector3(0.9, 1.9, -1.6), Color(1.0, 0.80, 0.58), 0.22, 3.6, false, n)
		l.light_volumetric_fog_energy = 0.0
		men.append(n)
	var seat := PropKit.scan(main.level_root, "folding_wooden_stool", AT_ROPE + Vector3(0.22, 0, -0.1), 0.0, 1.0)
	seat.set_meta("no_auto_collide", true)
	seat.visible = false
	mara.visible = true
	mara.global_position = AT_ROPE + Vector3(1.0, 0, -0.45)
	main._face(mara, AT_ROPE)
	act(mara, "still", 0.6)
	# The lights the pilgrims leave: more of them every time we look.
	var lights := []
	for i in 26:
		var a := 0.35 + fmod(i * 2.399, 2.45)
		var r := 3.0 + 6.5 * sqrt((i + 0.5) / 26.0)
		var at := Vector3(cos(a) * r, 0, 3.0 + sin(a) * r)
		var c := PropKit.scan(main.level_root, "wooden_candlestick", at, i * 1.7, 1.0) if i % 3 else _put("pilgrim_lamp", at, i * 1.7)
		c.set_meta("no_auto_collide", true)
		c.visible = false
		lights.append(c)
	var glow := lamp(Vector3(0.5, 0.7, 9.5), Color(1.0, 0.66, 0.34), 0.0, 9.0)
	var e := AT_ROPE + Vector3(0, 1.62, 0)
	var turn := func(i: int) -> void:
		for k in 3:
			men[k].visible = k == i
		seat.visible = i == 2
		if harlan and i > 0:
			harlan.visible = false
		for k in lights.size():
			lights[k].visible = k < [0, 10, 26][i]
		glow.light_energy = [0.0, 0.5, 1.2][i]
	var dip := func(at: float) -> void:
		d.beat(at - 0.8, func() -> void: Game.fade_to(1.0, 0.7))
		d.beat(at + 0.35, func() -> void: Game.fade_to(0.0, 1.0))
	# 1: the old man lets go, and he takes hold.
	d.shot(6.6, Vector3(1.9, 1.15, 10.4), AT_ROPE + Vector3(0.1, 1.5, 0), Vector3(1.2, 1.2, 9.3), AT_ROPE + Vector3(0.1, 1.45, 0), 44.0, 38.0)
	d.shot(7.0, e + Vector3(0.95, -0.10, 1.75), e + Vector3(0, -0.06, 0), e + Vector3(0.68, -0.08, 1.35), e + Vector3(0, -0.04, 0), 34.0, 28.0)
	d.beat(5.0, func() -> void: fold(harlan))
	d.beat(6.2, func() -> void: create_tween().tween_property(self, "_swing", 0.30, 5.0))
	# 2: grey at the temples.
	dip.call(13.6)
	d.beat(13.6, func() -> void:
		turn.call(1)
		mara.global_position = AT_ROPE + Vector3(1.05, 0, -0.5)
		main._face(mara, AT_ROPE))
	d.shot(4.8, Vector3(0.6, 1.5, 11.6), Vector3(-0.9, 2.2, 4.0), Vector3(0.2, 1.45, 10.4), Vector3(-1.0, 1.9, 4.0), 46.0, 42.0)
	d.shot(4.8, e + Vector3(0.95, -0.10, 1.75), e + Vector3(0, -0.06, 0), e + Vector3(0.74, -0.09, 1.45), e + Vector3(0, -0.04, 0), 34.0, 30.0)
	# 3: an old man on a stool, and a girl who has not changed at all.
	dip.call(23.2)
	d.beat(23.2, func() -> void:
		turn.call(2)
		mara.global_position = AT_ROPE + Vector3(1.0, 0, -0.15)
		main._face(mara, AT_ROPE + Vector3(-0.1, 0, 0.5)))
	var o := AT_ROPE + Vector3(0.2, 1.18, 0)
	d.shot(4.4, Vector3(1.0, 2.2, 13.4), Vector3(-0.9, 3.0, 3.0), Vector3(0.6, 1.9, 11.8), Vector3(-1.0, 2.3, 3.0), 50.0, 44.0)
	d.shot(7.0, o + Vector3(1.0, 0.18, 2.3), o + Vector3(0.24, 0.12, 0), o + Vector3(0.75, 0.10, 1.75), o + Vector3(0.20, 0.10, 0), 36.0, 30.0)
	# 4: three knocks, and boots on the stair. The gun in the hand is not his.
	dip.call(34.6)
	d.beat(34.6, func() -> void:
		mara.global_position = AT_ROPE + Vector3(1.2, 0, -0.1)
		main._face(mara, Vector3(0, 0, 20))
		_be_the_stranger())
	d.sound(33.6, sfx("bell_knocks"), 0.9, -2.0)
	var top := Vector3(0.2, 7.55, 52.4)
	var foot := Vector3(0.1, 1.62, 36.0)
	d.shot(8.6, top, top + Vector3(-0.1, -1.9, -8.0), foot, foot + Vector3(-0.4, 0.9, -9.0), 60.0, 60.0, 0.4)
	d.shot(9.4, Vector3(0.8, 1.62, 17.5), AT_ROPE + Vector3(0.3, 1.9, 0), Vector3(0.1, 1.62, 9.6), o + Vector3(0.05, 0.02, 0), 58.0, 46.0, 0.7)
	for k in 15:
		var at := 35.4 + k * 0.52 if k < 15 else 0.0
		d.sound(at, load("res://audio/sfx/step_stone_%d.wav" % (k % 6)), 0.94 + 0.02 * (k % 4), -7.0)
	d.beat(52.0, func() -> void:
		create_tween().tween_property(self, "_swing", 0.0, 1.0)
		main.player.hero.want_ads = true)
	d.on_cleanup(func() -> void:
		_stranger = false
		for n in men + lights + [seat]:
			if is_instance_valid(n):
				n.queue_free())


func _be_the_stranger() -> void:
	var g: HeroRevolver = main.player.hero
	g.sprinting = false
	g.want_ads = false
	g.reset_full()
	main.player.gun_root.visible = true
	_stranger = true


## Carried in front of the lens for as long as we are looking through his eyes.
func _process(_delta: float) -> void:
	if _stranger and is_instance_valid(main._director):
		main.player.camera.global_transform = main._director.camera.global_transform


## Each of them puts the light down by his feet before he goes.
func _lay_down(p: Dictionary, delay: float) -> void:
	if not await wait(delay):
		return
	var n: Node3D = p.node
	if not is_instance_valid(n) or not n.visible:
		return
	p.held = false
	p.walks = false
	act(n, "still", 0.7, 0.5)
	var down := n.global_position - n.global_basis.z * 0.45
	create_tween().tween_property(p.lamp, "global_position", down, 1.1).set_trans(Tween.TRANS_SINE)
	if not await wait(1.3):
		return
	fold(n)


# ------------------------------------------------------------------ scenes

func stage_intro(d: CineDirector) -> void:
	var m := mara.global_position
	var h := Vector3(0, 1.5, 0)
	main._hide_lantern_for(d, 24.0)
	d.shot(6.4, Vector3(0.9, 7.7, 60.4), Vector3(-0.2, 6.9, 50.0), Vector3(0.6, 7.5, 58.0), Vector3(0, 5.6, 46.0), 50.0, 44.0)
	d.shot(4.6, m + Vector3(0.75, 1.55, -1.7), m + h, m + Vector3(0.5, 1.55, -1.35), m + h, 34.0, 28.0)
	d.shot(7.6, Vector3(1.0, 1.5, 28.5), Vector3(0, 5.6, 0), Vector3(0.2, 3.6, 20.5), Vector3(0, 6.6, 0), 60.0, 52.0)
	d.beat(18.0, func() -> void: main._face(mara, START))
	d.shot(6.0, START + Vector3(0.0, 1.62, 0.3), m + h, START + Vector3(-0.35, 1.62, 0.0), m + h, 36.0, 30.0)
	d.on_cleanup(func() -> void:
		get_tree().create_timer(1.0, false).timeout.connect(func() -> void:
			if stage in ["descend", "cross"]:
				mara.visible = stage == "descend"))


func _stage_truth(d: CineDirector) -> void:
	var b: Node3D = main.marshal
	b.visible = true
	b.set("scripted", true)
	b.global_position = HARLAN_AT
	main._face(b, Vector3(-0.2, 0, 14.0))
	b.call("play_anim", "talk")
	main.player.global_position = Vector3(2.6, 0.05, 20.0)
	main._hide_lantern_for(d, 80.0)
	var was := _swing
	create_tween().tween_property(self, "_swing", 0.12, 2.0)
	mara.visible = true
	mara.global_position = Vector3(-1.5, 0, 11.2)
	main._face(mara, HARLAN_AT)
	act(mara, "idle", 0.5)
	var h := HARLAN_AT + Vector3(0, 1.66, 0)
	var m := mara.global_position
	var mh := m + Vector3(0, 1.48, 0)
	_keep_light(b)
	d.shot(8.0, Vector3(1.4, 1.1, 17.0), Vector3(-0.2, 4.6, 0), Vector3(0.9, 1.4, 12.6), Vector3(0, 2.6, 4.0), 56.0, 44.0)                    # bw_1
	d.shot(11.2, h + Vector3(0.8, 0.02, 1.9), h, h + Vector3(0.45, 0.0, 1.35), h, 32.0, 26.0)                                                   # bw_2
	d.shot(8.8, Vector3(3.4, 2.6, 8.4), Vector3(0.2, 7.4, 0), Vector3(1.6, 1.6, 4.4), Vector3(0.2, 7.6, 0), 52.0, 46.0)                           # bw_3: her name on the bronze
	d.shot(6.2, h + Vector3(-0.95, -0.05, 1.7), h, h + Vector3(-0.65, 0.0, 1.3), h, 32.0, 27.0)                                                 # bw_4
	d.shot(4.0, Vector3(1.6, 1.7, 13.6), h + Vector3(0, -0.1, 0), Vector3(1.4, 1.7, 13.0), h, 36.0, 33.0)                                         # e5
	d.shot(11.4, h + Vector3(0.5, 0.02, 1.35), h, h + Vector3(0.25, 0.02, 0.95), h, 30.0, 23.0)                                                 # bw_6
	d.shot(2.6, mh + Vector3(1.9, 0.1, -2.6), mh, mh + Vector3(1.7, 0.1, -2.3), mh, 34.0, 32.0)                                                   # e7
	d.shot(9.8, mh + Vector3(0.55, 0.04, -1.5), mh, mh + Vector3(0.3, 0.03, -1.0), mh, 30.0, 23.0)                                              # m8, m9
	d.shot(7.4, h + Vector3(0.9, -0.5, 2.4), h, h + Vector3(0.5, -0.3, 1.6), h, 36.0, 28.0)                                                       # bw_11
	d.beat(60.6, func() -> void: b.call("play_anim", "taunt", 0.8, true))
	d.on_cleanup(func() -> void:
		create_tween().tween_property(self, "_swing", was, 3.0)
		if is_instance_valid(b):
			b.call("play_anim", "idle"))


func _stage_offer(d: CineDirector) -> void:
	_kneel()
	main.marshal.process_mode = Node.PROCESS_MODE_DISABLED
	main.marshal.visible = false
	_rope.rotation.x = -0.312          # drawn toward him, as a pulled rope is
	main.player.global_position = Vector3(3.0, 0.05, 19.0)
	main._hide_lantern_for(d, 24.0)
	mara.visible = true
	mara.global_position = Vector3(-0.2, 0, 9.6)
	main._face(mara, harlan.global_position)
	act(mara, "idle", 0.5)
	var k := harlan.global_position
	var h := k + (Vector3(0.4, 0, 12.0) - k).normalized() * 0.34 + Vector3(0, 0.94, 0)
	var mh := mara.global_position + Vector3(0, 1.48, 0)
	d.shot(6.2, Vector3(1.8, 1.7, 11.6), k + Vector3(0.3, 2.4, 0), Vector3(1.0, 1.5, 10.2), k + Vector3(0.2, 1.7, 0), 48.0, 40.0)
	d.shot(8.6, h + Vector3(1.05, -0.12, 1.55), h, h + Vector3(0.85, -0.16, 1.15), h, 34.0, 29.0)
	d.shot(6.2, mh + Vector3(0.7, 0.05, 1.5), mh, mh + Vector3(0.4, 0.05, 1.1), mh, 32.0, 25.0)
	main._face(mara, Vector3(0.6, 0, 14.0))
