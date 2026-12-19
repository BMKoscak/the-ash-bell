class_name Chapter4
extends Node
## Chapter IV, "Cinder Rest": under the chapel crypt, a whole town buried whole. Same street,
## same chapel, a hundred years older than Red Hollow and preserved in ash. Mara maps it from the
## foot of the stair while Eli reads what the town left behind. Then the candles in the old chapel
## light themselves, the Hollow Choir comes out of the dark, and their Deacon steps out to meet him.

const STAIR_FOOT := Vector3(0.0, 0.0, 27.0)
const MARA_SPOT := Vector3(-1.6, 0.0, 28.6)
const DEACON_POS := Vector3(0.0, 0.0, -33.5)
const CHAPEL_DOOR := Vector3(0.0, 0.0, -29.0)
const DOOR_RANGE := 3.6
const MARKERS := [
	{"id": "sign", "at": Vector3(3.2, 0.0, 18.5), "prompt": "Brush the ash off the sign",
		"head": "Cinder Rest", "body": "A painted board on two posts, the letters cut deep enough to survive the ash:\n\nCINDER REST\nFounded 1702 by the Company of the Bell\nPop. 211\n\nSomebody has carved a newer line underneath, in a rougher hand: \"Pop. 0. Let it sleep.\"",
		"mara": ["mara_rest_sign", "Mara: 1702. Red Hollow's charter says 1866. They built the new town right on top of this one."]},
	{"id": "ledger", "at": Vector3(-5.6, 0.0, -1.5), "prompt": "Open the ledger on the bar",
		"head": "The Last Night's Tab", "body": "The saloon ledger lies open where the barkeep left it. The last page is dated the 9th of October, 1771.\n\nEvery name on it owes the same thing: \"one bell-night, paid in full.\"\n\nThe ink of the last entry runs off the edge of the page, as if the hand writing it stopped mid-word.",
		"mara": ["mara_rest_ledger", "Mara: Bell-night. That's the same word on my token. Whatever they paid, they all paid it the same night."]},
	{"id": "mould", "at": Vector3(19.8, 0.0, -22.6), "prompt": "Look at the bell mould",
		"head": "The Founder's Mould", "body": "Half buried in the smithy floor: the clay mould of a great bell, cracked open like an egg. Whatever was poured into it is gone.\n\nAround the rim, pressed into the clay before it was fired, is the Mark, and under it a maker's name: \"The Bellwright.\"\n\nThe ash inside the mould has been swept. Recently.",
		"mara": ["mara_rest_mould", "Mara: The Bell was cast here, Eli. Down here. And somebody's been sweeping this floor."]},
]
const CANDLES := [Vector3(-1.6, 0.0, -30.2), Vector3(1.7, 0.0, -30.1), Vector3(-0.8, 0.0, -30.8), Vector3(0.9, 0.0, -31.0), Vector3(-2.3, 0.0, -31.4), Vector3(2.2, 0.0, -31.5)]
const WAVES := [
	{"choir": [Vector3(-7.0, 0.0, -14.0), Vector3(7.0, 0.0, -16.0), Vector3(-6.0, 0.0, -22.0), Vector3(6.5, 0.0, -9.0)], "husk": [Vector3(-3.0, 0.0, -6.0), Vector3(3.0, 0.0, -4.0)]},
	{"choir": [Vector3(-6.5, 0.0, 4.0), Vector3(6.5, 0.0, 2.0), Vector3(-5.0, 0.0, -25.0), Vector3(5.0, 0.0, -26.0), Vector3(0.0, 0.0, -20.0)], "husk": []},
]

var main: Node
var read := {}
var stage := 0          # 0 reading, 1 choir waves, 2 deacon, 3 deacon down, 4 done
var wave_index := -1
var _wave: Array = []
var _candle_lights: Array[OmniLight3D] = []
var _candle_flames: Array[Node3D] = []
var _markers := {}
var _voice: AudioStreamPlayer
var _glint: Texture2D
var _t := 0.0
var mara: Node3D


func setup(m: Node) -> void:
	main = m
	name = "Chapter IV director"
	_entomb_light()
	_ash_everything()
	_build_cavern()
	_build_stair()
	_build_ashfall()
	_build_candles()
	_glint = _make_glint()
	for mk in MARKERS:
		_place_marker(mk)
	mara = main._spawn_street_mara(MARA_SPOT, STAIR_FOOT + Vector3(0, 0, -10), "Idle_Torch")
	mara.name = "Mara (mapping)"


func objective_text() -> String:
	match stage:
		0: return "Read what Cinder Rest left behind (%d/3)" % read.size()
		1: return "The Hollow Choir: survive (%d/%d)" % [wave_index + 1, WAVES.size()]
		2: return "Defeat the Deacon"
		3: return "Enter the old chapel"
	return ""


# ------------------------------------------------------------------ the buried town

## No sky, no sun, no moon: only ember veins in the roof, the stair light and lanterns.
func _entomb_light() -> void:
	var env: Environment = main.world_environment.environment
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color(0.01, 0.008, 0.007)
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color(0.40, 0.41, 0.44)
	env.ambient_light_energy = 0.3
	env.reflected_light_source = Environment.REFLECTION_SOURCE_DISABLED
	env.sdfgi_enabled = false
	env.tonemap_exposure = 0.95
	env.fog_enabled = true
	env.fog_light_color = Color(0.13, 0.13, 0.135)
	env.fog_light_energy = 0.6
	env.fog_density = 0.018
	env.fog_sky_affect = 1.0
	env.volumetric_fog_enabled = true
	env.volumetric_fog_density = 0.028
	env.volumetric_fog_albedo = Color(0.5, 0.46, 0.43)
	env.volumetric_fog_emission = Color(0.03, 0.028, 0.028)
	env.volumetric_fog_emission_energy = 0.5
	env.glow_enabled = true
	env.glow_intensity = 0.9
	env.glow_bloom = 0.08
	if main.sun_light:
		main.sun_light.visible = false
	# Eli's lantern: the one warm light he carries through the whole town.
	var lamp := OmniLight3D.new()
	lamp.name = "Eli's lantern"
	lamp.light_color = Color(1.0, 0.68, 0.4)
	lamp.light_energy = 1.35
	lamp.omni_range = 12.0
	lamp.omni_attenuation = 1.3
	lamp.shadow_enabled = true
	lamp.light_volumetric_fog_energy = 0.15
	lamp.position = Vector3(-0.45, 1.35, -0.2)
	main.player.add_child(lamp)


func _ash_everything() -> void:
	var noise := FastNoiseLite.new()
	noise.seed = 1702
	noise.frequency = 0.025
	noise.fractal_octaves = 5
	var tex := NoiseTexture2D.new()
	tex.width = 512
	tex.height = 512
	tex.seamless = true
	tex.noise = noise
	var ash := ShaderMaterial.new()
	ash.shader = preload("res://shaders/ash_coat.gdshader")
	ash.set_shader_parameter("ash_noise", tex)
	for mi in main.level_root.find_children("*", "MeshInstance3D", true, false):
		var n := String(mi.name).to_lower()
		if n.contains("glow") or n.contains("flame") or n.contains("window"):
			continue
		(mi as MeshInstance3D).material_overlay = ash
	# The Bell itself is long gone from here: only its frame stands at the chapel.
	for n in main.level_root.find_children("*Ash Bell*", "", true, false):
		if n is Node3D and not String(n.name).to_lower().contains("frame"):
			(n as Node3D).visible = false
	# The street lamps and lit windows of Red Hollow have no counterpart down here, nor do the
	# daylight dust devils or a telegraph line in 1702.
	for l in main.level_root.find_children("*", "Light3D", true, false):
		l.visible = false
	for l in main.find_children("*", "Light3D", false, false):
		if l != main.sun_light:
			l.visible = false
	for c in main.level_root.get_children():
		var cn := String(c.name)
		if cn.begins_with("Street dust devil") or cn.begins_with("Sunlit Dust") or cn.to_lower().contains("telegraph"):
			c.queue_free()
	var terrain := main.level_root.get_node_or_null("DesertTerrain") as MeshInstance3D
	if terrain:
		var g := StandardMaterial3D.new()
		g.albedo_texture = load("res://assets/textures/pbr/gravelly_sand/diff.jpg")
		g.albedo_color = Color(0.42, 0.40, 0.38)
		g.normal_enabled = true
		g.normal_texture = load("res://assets/textures/pbr/gravelly_sand/nor.jpg")
		g.roughness = 1.0
		g.uv1_triplanar = true
		g.uv1_world_triplanar = true
		g.uv1_scale = Vector3.ONE * 0.4
		terrain.material_override = g


## A dome of rock over the whole town, 34 m to the roof, with smouldering silver veins.
func _build_cavern() -> void:
	var dome := MeshInstance3D.new()
	dome.name = "Cavern"
	var sm := SphereMesh.new()
	sm.radius = 1.0
	sm.height = 2.0
	sm.radial_segments = 96
	sm.rings = 48
	dome.mesh = sm
	dome.scale = Vector3(62.0, 34.0, 78.0)
	dome.position = Vector3(0.0, -2.0, -4.0)
	var noise := FastNoiseLite.new()
	noise.seed = 9
	noise.frequency = 0.012
	noise.fractal_octaves = 3
	var vt := NoiseTexture2D.new()
	vt.width = 512
	vt.height = 512
	vt.seamless = true
	vt.noise = noise
	var mat := ShaderMaterial.new()
	mat.shader = preload("res://shaders/cavern_rock.gdshader")
	mat.set_shader_parameter("rock_albedo", load("res://assets/textures/pbr/rock_wall_10/diff.jpg"))
	mat.set_shader_parameter("rock_normal", load("res://assets/textures/pbr/rock_wall_10/nor.jpg"))
	mat.set_shader_parameter("vein_noise", vt)
	dome.material_override = mat
	dome.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	main.level_root.add_child(dome)
	# The walls stop Eli: an elliptical ring of colliders just inside the rock.
	var walls := StaticBody3D.new()
	walls.name = "Cavern walls"
	main.level_root.add_child(walls)
	for k in 48:
		var a := TAU * float(k) / 48.0
		var p := Vector3(cos(a) * 52.0, 4.0, -4.0 + sin(a) * 66.0)
		var cs := CollisionShape3D.new()
		var b := BoxShape3D.new()
		b.size = Vector3(9.5, 12.0, 2.0)
		cs.shape = b
		cs.position = p
		cs.rotation.y = -a + PI * 0.5
		walls.add_child(cs)
	# Ember light from the veins: a few low red glows around the walls so the rock reads.
	for k in 10:
		var a := TAU * float(k) / 10.0 + 0.2
		var l := OmniLight3D.new()
		l.light_color = Color(1.0, 0.26, 0.07)
		l.light_energy = 0.6
		l.omni_range = 18.0
		l.shadow_enabled = false
		l.light_volumetric_fog_energy = 0.4
		l.position = Vector3(cos(a) * 46.0, 7.0 + float(k % 3) * 4.0, -4.0 + sin(a) * 58.0)
		main.level_root.add_child(l)


## The way down: stone steps out of the roof at the south end, lit from the crypt above.
func _build_stair() -> void:
	var stair := Node3D.new()
	stair.name = "Crypt stair"
	main.level_root.add_child(stair)
	var stone := Realism.pbr("clay_block_wall", 2.0, Color(0.5, 0.47, 0.44))
	var body := StaticBody3D.new()
	stair.add_child(body)
	for i in 26:
		var step := MeshInstance3D.new()
		var bm := BoxMesh.new()
		bm.size = Vector3(3.2, 0.42, 0.9)
		step.mesh = bm
		step.material_override = stone
		step.position = Vector3(0.0, 0.21 + i * 0.42, 31.0 + i * 0.75)
		stair.add_child(step)
		var cs := CollisionShape3D.new()
		var b := BoxShape3D.new()
		b.size = bm.size
		cs.shape = b
		cs.position = step.position
		body.add_child(cs)
	for side in [-1.0, 1.0]:
		var wall := MeshInstance3D.new()
		var wm := BoxMesh.new()
		wm.size = Vector3(0.6, 13.0, 21.0)
		wall.mesh = wm
		wall.material_override = stone
		wall.position = Vector3(side * 1.9, 5.5, 40.5)
		stair.add_child(wall)
	var shaft := SpotLight3D.new()
	shaft.name = "Crypt light"
	shaft.light_color = Color(1.0, 0.62, 0.32)
	shaft.light_energy = 2.4
	shaft.spot_range = 30.0
	shaft.spot_angle = 26.0
	shaft.light_volumetric_fog_energy = 2.2
	shaft.shadow_enabled = true
	shaft.position = Vector3(0.0, 13.0, 44.0)
	stair.add_child(shaft)
	shaft.look_at(STAIR_FOOT + Vector3(0, 0, 3), Vector3.UP)


## Ash still falling from the roof, a hundred years on.
func _build_ashfall() -> void:
	var p := GPUParticles3D.new()
	p.name = "Ashfall"
	p.amount = 900
	p.lifetime = 14.0
	p.preprocess = 14.0
	p.visibility_aabb = AABB(Vector3(-40, -4, -50), Vector3(80, 34, 100))
	var pm := ParticleProcessMaterial.new()
	pm.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_BOX
	pm.emission_box_extents = Vector3(22.0, 0.5, 40.0)
	pm.gravity = Vector3(0.0, -0.45, 0.0)
	pm.initial_velocity_min = 0.0
	pm.initial_velocity_max = 0.15
	pm.turbulence_enabled = true
	pm.turbulence_noise_strength = 0.6
	pm.turbulence_noise_scale = 3.0
	pm.scale_min = 0.5
	pm.scale_max = 1.3
	p.process_material = pm
	var q := QuadMesh.new()
	q.size = Vector2(0.035, 0.035)
	var m := StandardMaterial3D.new()
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
	m.albedo_color = Color(0.72, 0.68, 0.64, 0.75)
	m.shading_mode = BaseMaterial3D.SHADING_MODE_PER_VERTEX
	q.material = m
	p.draw_pass_1 = q
	p.position = Vector3(0.0, 16.0, -4.0)
	main.level_root.add_child(p)


## Fresh candles at the old chapel door: dark until Cinder Rest has been read.
func _build_candles() -> void:
	var wax := StandardMaterial3D.new()
	wax.albedo_color = Color(0.86, 0.80, 0.66)
	wax.roughness = 0.55
	wax.subsurf_scatter_enabled = true
	wax.subsurf_scatter_strength = 0.4
	var flame_m := StandardMaterial3D.new()
	flame_m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	flame_m.albedo_color = Color(1.0, 0.75, 0.35)
	flame_m.emission_enabled = true
	flame_m.emission = Color(1.0, 0.58, 0.2)
	flame_m.emission_energy_multiplier = 6.0
	flame_m.billboard_mode = BaseMaterial3D.BILLBOARD_FIXED_Y
	for i in CANDLES.size():
		var root := Node3D.new()
		root.name = "Choir candles %d" % i
		main.level_root.add_child(root)
		root.global_position = main._ground_at(CANDLES[i])
		for k in 5:
			var c := MeshInstance3D.new()
			var cm := CylinderMesh.new()
			var h := randf_range(0.18, 0.42)
			cm.top_radius = 0.028
			cm.bottom_radius = 0.032
			cm.height = h
			c.mesh = cm
			c.material_override = wax
			var off := Vector3(randf_range(-0.22, 0.22), h * 0.5, randf_range(-0.22, 0.22))
			c.position = off
			root.add_child(c)
			var f := MeshInstance3D.new()
			var fq := QuadMesh.new()
			fq.size = Vector2(0.03, 0.06)
			f.mesh = fq
			f.material_override = flame_m
			f.position = off + Vector3(0, h * 0.5 + 0.035, 0)
			f.visible = false
			root.add_child(f)
			_candle_flames.append(f)
		var l := OmniLight3D.new()
		l.light_color = Color(1.0, 0.62, 0.3)
		l.light_energy = 0.0
		l.omni_range = 5.0
		l.position = Vector3(0, 0.45, 0)
		root.add_child(l)
		_candle_lights.append(l)


func _make_glint() -> Texture2D:
	var g := Gradient.new()
	g.set_color(0, Color(1, 1, 1, 1))
	g.set_color(1, Color(1, 1, 1, 0))
	var t := GradientTexture2D.new()
	t.gradient = g
	t.fill = GradientTexture2D.FILL_RADIAL
	t.fill_from = Vector2(0.5, 0.5)
	t.fill_to = Vector2(0.5, 0.0)
	t.width = 64
	t.height = 64
	return t


func _place_marker(mk: Dictionary) -> void:
	var n := Node3D.new()
	n.name = "Marker " + String(mk.id)
	main.level_root.add_child(n)
	n.global_position = main._ground_at(mk.at)
	var g := Sprite3D.new()
	g.texture = _glint
	g.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	g.pixel_size = 0.0022
	g.modulate = Color(1.0, 0.8, 0.55, 0.85)
	g.shaded = false
	g.no_depth_test = false
	g.position.y = 0.9
	n.add_child(g)
	var l := OmniLight3D.new()
	l.light_color = Color(1.0, 0.75, 0.45)
	l.light_energy = 0.35
	l.omni_range = 2.2
	l.position.y = 0.9
	n.add_child(l)
	_build_marker_prop(n, String(mk.id))
	_markers[mk.id] = n


## Something physical to read at each marker, so the glint sits on an object.
func _build_marker_prop(n: Node3D, id: String) -> void:
	var wood := StandardMaterial3D.new()
	wood.albedo_color = Color(0.36, 0.33, 0.30)
	wood.roughness = 0.95
	var clay := StandardMaterial3D.new()
	clay.albedo_color = Color(0.30, 0.22, 0.18)
	clay.roughness = 1.0
	var paper := StandardMaterial3D.new()
	paper.albedo_color = Color(0.62, 0.57, 0.47)
	paper.roughness = 0.9
	match id:
		"sign":
			for side in [-1.0, 1.0]:
				_box(n, Vector3(0.09, 1.7, 0.09), Vector3(side * 0.85, 0.85, 0), wood, Vector3(0, 0, side * 2.0))
			_box(n, Vector3(2.0, 0.62, 0.06), Vector3(0, 1.35, 0.02), wood, Vector3(0, 0, -3.0))
			var t := Label3D.new()
			t.text = "CINDER REST\nFOUNDED 1702"
			t.font_size = 46
			t.pixel_size = 0.0042
			t.modulate = Color(0.78, 0.73, 0.64)
			t.outline_size = 0
			t.position = Vector3(0, 1.36, 0.06)
			t.rotation_degrees.z = -3.0
			n.add_child(t)
			n.get_child(0).position.y = 1.9
		"ledger":
			_box(n, Vector3(0.9, 0.78, 0.6), Vector3(0, 0.39, 0), wood)
			for side in [-1.0, 1.0]:
				_box(n, Vector3(0.24, 0.025, 0.32), Vector3(side * 0.12, 0.8, 0), paper, Vector3(0, 0, -side * 5.0))
			_box(n, Vector3(0.5, 0.015, 0.34), Vector3(0, 0.786, 0), clay)
			n.get_child(0).position.y = 1.25
		"mould":
			var m := MeshInstance3D.new()
			var c := CylinderMesh.new()
			c.top_radius = 0.55
			c.bottom_radius = 1.05
			c.height = 1.6
			c.radial_segments = 24
			m.mesh = c
			m.material_override = clay
			m.position = Vector3(0, 0.8, 0)
			n.add_child(m)
			var cap := MeshInstance3D.new()
			var sp := SphereMesh.new()
			sp.radius = 0.55
			sp.height = 0.55
			sp.is_hemisphere = true
			cap.mesh = sp
			cap.material_override = clay
			cap.position = Vector3(0, 1.6, 0)
			n.add_child(cap)
			n.get_child(0).position.y = 2.5


func _box(n: Node3D, size: Vector3, at: Vector3, mat: Material, rot := Vector3.ZERO) -> void:
	var b := MeshInstance3D.new()
	var bm := BoxMesh.new()
	bm.size = size
	b.mesh = bm
	b.material_override = mat
	b.position = at
	b.rotation_degrees = rot
	n.add_child(b)


# ------------------------------------------------------------------ play

func process(delta: float) -> void:
	_t += delta
	for id in _markers:
		var n: Node3D = _markers[id]
		if is_instance_valid(n):
			var g := n.get_child(0) as Sprite3D
			g.modulate.a = 0.55 + 0.35 * sin(_t * 2.4 + hash(id) % 7)
	for i in _candle_lights.size():
		if _candle_lights[i].light_energy > 0.0:
			_candle_lights[i].light_energy = 0.5 + 0.1 * sin(_t * 9.0 + i * 1.7) + 0.05 * sin(_t * 23.0 + i)
	if stage == 1 and wave_index >= 0 and wave_alive() == 0:
		if wave_index + 1 < WAVES.size():
			_start_wave(wave_index + 1)
		else:
			_deacon_steps_out()


func marker_in_reach(pos: Vector3) -> Dictionary:
	if stage != 0:
		return {}
	for mk in MARKERS:
		if read.has(mk.id):
			continue
		var n: Node3D = _markers.get(mk.id)
		if n and Vector2(pos.x - n.global_position.x, pos.z - n.global_position.z).length() < 2.4:
			return mk
	return {}


func read_marker(mk: Dictionary) -> void:
	read[mk.id] = true
	var n: Node3D = _markers.get(mk.id)
	if n:
		n.queue_free()
	_markers.erase(mk.id)
	main.play_sfx_at(load("res://audio/sfx/paper_pickup.wav"), main.player.global_position + Vector3(0, 1.2, 0), -4.0)
	var r = preload("res://scripts/ui/note_reader.gd").new()
	r.kicker = "Cinder Rest"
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
		if read.size() == MARKERS.size():
			_candles_light())


## The town has been read: every candle at the chapel door catches at once, and the Choir comes.
func _candles_light() -> void:
	stage = 1
	main.hud.show_message("Down the street, every candle at the old chapel door catches at once.", 4.5)
	main.play_sfx_at(load("res://audio/sfx/bell_toll.wav"), CHAPEL_DOOR + Vector3(0, 4, 0), -6.0, 0.7, 30.0)
	var tw := create_tween().set_parallel(true)
	for l in _candle_lights:
		tw.tween_property(l, "light_energy", 0.5, 1.6)
	for f in _candle_flames:
		f.visible = true
	_say("mara_rest_candles", "Mara: Eli. Somebody lit those. Somebody's down here with us.", 2.4)
	get_tree().create_timer(6.0).timeout.connect(func() -> void: _start_wave(0))


func _start_wave(i: int) -> void:
	if not main.game_started:
		return
	wave_index = i
	_wave.clear()
	var w: Dictionary = WAVES[i]
	var k := 0
	for at in w.choir:
		var e: Node3D = main._make_enemy("choir", main._ground_at(at), 300 + i * 20 + k)
		e.set_active(true)
		_wave.append(e)
		k += 1
	for at in w.husk:
		var e: Node3D = main._make_husk(main._ground_at(at), 340 + i * 20 + k)
		_wave.append(e)
		main._rise_from_grave(e, 0.3 + k * 0.3)
		k += 1
	main._set_objective(objective_text())
	main._set_music_track(main.SIEGE_MUSIC_PATH, main.MINE_MUSIC_PATH)
	main.hud.show_message("Hooded figures with lanterns come out of the dark houses." if i == 0 else "More of them, from the far end of the street. The hymn gets louder.", 3.5)
	if i == 0:
		main.eli_says("eli_rest_choir", true)


func wave_alive() -> int:
	var n := 0
	for e in _wave:
		if is_instance_valid(e) and not e.dead:
			n += 1
	return n


func _deacon_steps_out() -> void:
	stage = 2
	main._set_objective(objective_text())
	main.hud.show_message("The chapel door opens. A tall man in a brass-collared robe steps into the candlelight.", 4.5)
	var d = main.marshal
	d.visible = true
	d.global_position = main._ground_at(CHAPEL_DOOR + Vector3(0, 0, -1.5))
	d.set_active(true)
	main.combat_music_started = true
	main._set_music_track(main.MARSHAL_MUSIC_PATH, main.MINE_MUSIC_PATH)
	var line := "res://audio/vo/deacon_taunt_0.ogg"
	if ResourceLoader.exists(line):
		d.call("_say", load(line), true, 1.0)


## The Deacon calls his flock out of the houses as he weakens.
func summon_choir(count: int) -> void:
	for k in count:
		var a := TAU * float(k) / float(count) + randf_range(-0.4, 0.4)
		var at: Vector3 = main.marshal.global_position + Vector3(cos(a) * 9.0, 0.0, sin(a) * 9.0)
		at.x = clampf(at.x, -7.0, 7.0)
		var e: Node3D = main._make_enemy("choir", main._ground_at(at), 400 + k + randi() % 60)
		e.set_active(true)


func deacon_down() -> void:
	stage = 3
	main._set_objective(objective_text())
	main._set_music_track(main.MINE_MUSIC_PATH, main.TITLE_MUSIC_PATH)
	main.hud.show_message("The Deacon's brass collar rings once on the stones, and the hymn stops.", 4.0)
	for e in main.get_tree().get_nodes_in_group("enemy"):
		if e != main.marshal and not e.dead and String(e.get("archetype")) == "choir":
			e.call("_die")
	_say("mara_rest_deacon", "Mara: The chapel. Whatever they're guarding is inside.", 4.5)


func door_in_reach(pos: Vector3) -> bool:
	return stage == 3 and Vector2(pos.x - CHAPEL_DOOR.x, pos.z - CHAPEL_DOOR.z).length() < DOOR_RANGE


func _say(id: String, text: String, delay: float) -> void:
	get_tree().create_timer(delay).timeout.connect(func() -> void:
		if not is_instance_valid(main):
			return
		main.hud.show_message(text, 4.8)
		var path := "res://audio/vo/%s.ogg" % id
		if ResourceLoader.exists(path):
			if _voice == null:
				_voice = AudioStreamPlayer.new()
				_voice.bus = "Cinematic"
				add_child(_voice)
			_voice.stream = load(path)
			_voice.play())
