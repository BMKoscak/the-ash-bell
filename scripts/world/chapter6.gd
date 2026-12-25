class_name Chapter6
extends Node
## Chapter VI, "Sandoval's Confession": back up in Red Hollow, the third night. Father Sandoval
## waits at the chapel bell and tells Eli and Mara the truth: he sang with the Hollow Choir, and Red
## Hollow was laid on top of Cinder Rest on purpose, to keep the Bell asleep. The Choir is coming
## for him tonight. Eli throws Wren's three arc-lamp switches (the white light burns the dead),
## then holds the chapel while the dead and the Choir come for the priest. Their Precentor leads
## the last wave.

const START := Vector3(0.0, 0.0, -20.5)
const SANDOVAL_POS := Vector3(1.9, 0.0, -25.4)
const MARA_POS := Vector3(-2.1, 0.0, -25.8)
const TALK_RANGE := 3.2
const PRECENTOR_POS := Vector3(0.0, 0.0, 18.0)
const LAMPS := [
	{"at": Vector3(6.2, 0.0, 11.8), "right": true},
	{"at": Vector3(-6.2, 0.0, 0.5), "right": false},
	{"at": Vector3(6.2, 0.0, -12.5), "right": true},
]
const FEEDER_SITE := "railroad_cut"
const FEEDER_OFF := Vector2(12.0, 8.0)
const LAMP_BURN_RANGE := 7.0
const LAMP_BURN_DPS := 9.0
const SWITCH_REACH := 2.2
const WREN_LAMP_LINES := [
	["wren_arc_1", "Wren: That's one! Carbon's catching... there! Lord, that's bright."],
	["wren_arc_2", "Wren: Two! The dead won't stand in it, Eli. Look at them shy off."],
	["wren_arc_3", "Wren: Three! That's every lamp I've got. Get back to the Father. They're coming."],
]
const WAVES := [
	{"husk": [Vector3(-3.0, 0.0, 24.0), Vector3(2.5, 0.0, 25.0), Vector3(0.0, 0.0, 27.0), Vector3(-5.0, 0.0, 21.0), Vector3(5.0, 0.0, 22.0)],
		"choir": [Vector3(-9.5, 0.0, 4.0)], "arson": []},
	{"grave": 4, "choir": [Vector3(9.5, 0.0, -6.0)], "arson": [Vector3(-9.5, 0.0, -8.0), Vector3(9.5, 0.0, 6.0)]},
	{"husk": [Vector3(-2.0, 0.0, 24.0), Vector3(3.0, 0.0, 26.0), Vector3(-4.5, 0.0, 22.0)], "grave": 3,
		"choir": [Vector3(-9.5, 0.0, 2.0), Vector3(9.5, 0.0, -2.0)], "arson": [Vector3(-9.5, 0.0, -14.0), Vector3(9.5, 0.0, -16.0), Vector3(0.0, 0.0, 26.0)]},
]

var main: Node
## 0 hear Sandoval, 1 throw the lamp switches, 2 waiting at the chapel, 3 siege waves,
## 4 the Precentor, 5 Precentor down (speak to Sandoval), 6 done
var stage := 0
var wave_index := -1
var lit: Array[bool] = [false, false, false]
var feeder_thrown := false
var _feeder_node: Node3D
var _feeder_blade: Node3D
var _feeder_pos := Vector3.ZERO
var sandoval: Ward
var mara: Node3D
var _wave: Array = []
var _lamps: Array[Dictionary] = []
var _burn_t := 0.0
var _voice: AudioStreamPlayer
var _hum: AudioStream
var _clunk: AudioStream
var _t := 0.0
var _wave_pause := 0.0
var _hurt_said := 0.0


## Father Sandoval, standing his ground at the chapel bell. The Choir's arsonists come for him,
## not for Eli: enemies take him as their target and he takes the blows like the player does.
class Ward:
	extends CharacterBody3D
	signal fell
	signal hurt
	var health := 160
	var max_health := 160
	var model: Node3D
	var _ap: AnimationPlayer
	var _flash := 0.0
	## How much of a blow lands. Less while the Precentor keeps Eli busy.
	var frailty := 1.0
	var _calm := 0.0
	var _mend := 0.0

	func take_damage(amount: int) -> void:
		if health <= 0:
			return
		health = maxi(0, health - maxi(1, int(round(amount * frailty))))
		_calm = 0.0
		_flash = 0.25
		hurt.emit()
		if _ap and _ap.has_animation("hit"):
			_ap.play("hit")
			_ap.queue("idle")
		if health == 0:
			if _ap and _ap.has_animation("death"):
				_ap.play("death")
			fell.emit()

	func _process(delta: float) -> void:
		_flash = maxf(0.0, _flash - delta)
		# Left alone a while he gets his breath back, though never all of it.
		_calm += delta
		if _calm > 5.0 and health > 0 and health < max_health * 0.7:
			_mend += delta * 5.0
			if _mend >= 1.0:
				health += int(_mend)
				_mend = fmod(_mend, 1.0)


func setup(m: Node) -> void:
	main = m
	name = "Chapter VI director"
	_hum = _load_sfx("res://audio/sfx/arc_hum.ogg")
	if _hum is AudioStreamOggVorbis:
		_hum = _hum.duplicate()
		(_hum as AudioStreamOggVorbis).loop = true
	_clunk = _load_sfx("res://audio/sfx/knife_switch.ogg")
	_build_sandoval()
	mara = main._spawn_street_mara(MARA_POS, MARA_POS + Vector3(0.4, 0, 6.0), "Idle_Torch")
	mara.name = "Mara (chapel)"
	for i in LAMPS.size():
		_lamps.append(_build_lamp(i))
	_build_feeder_switch()
	_build_barricades()
	_deep_night()


func _build_feeder_switch() -> void:
	if not Frontier.enabled or OS.has_environment("ASHBELL_FAST_CH6"):
		feeder_thrown = true
		return
	var fp: Vector2 = Frontier.SITES[FEEDER_SITE].pos + FEEDER_OFF
	_feeder_pos = Vector3(fp.x, Frontier.height(fp.x, fp.y), fp.y)
	_feeder_node = PropKit.make("switch_box", PropKit.SIEGE)
	_feeder_node.name = "Main telegraph feeder"
	main.level_root.add_child(_feeder_node)
	_feeder_node.global_position = _feeder_pos
	_feeder_blade = _feeder_node.find_child("Blade", true, false) as Node3D
	var glow := OmniLight3D.new()
	glow.light_color = Color(0.55, 0.78, 1.0)
	glow.light_energy = 1.6
	glow.omni_range = 8.0
	glow.position = Vector3(0.0, 1.8, 0.0)
	_feeder_node.add_child(glow)


func feeder_in_reach(pos: Vector3) -> bool:
	return stage == 1 and not feeder_thrown and _feeder_node != null and Vector2(pos.x - _feeder_pos.x, pos.z - _feeder_pos.z).length() < 3.0


func throw_feeder() -> void:
	if feeder_thrown:
		return
	feeder_thrown = true
	if _feeder_blade:
		create_tween().tween_property(_feeder_blade, "rotation_degrees:x", -65.0, 0.25)
	if _clunk:
		main.play_sfx_at(_clunk, _feeder_pos + Vector3(0, 1.3, 0), -2.0, 0.9)
	main.hud.show_message("Main feeder engaged. Ride back to Red Hollow and throw the three arc-lamp switches.", 5.0)
	main._set_objective(objective_text())


func active_waypoint() -> Dictionary:
	if stage == 1 and not feeder_thrown and _feeder_node != null:
		return {"active": true, "pos": Vector2(_feeder_pos.x, _feeder_pos.z), "label": "Main feeder · Railroad Cut"}
	if stage == 1:
		for i in LAMPS.size():
			if not lit[i]:
				return {"active": true, "pos": Vector2(LAMPS[i].at.x, LAMPS[i].at.z), "label": "Arc lamp %d" % (i + 1)}
	if stage == 2 or stage == 5:
		return {"active": true, "pos": Vector2(SANDOVAL_POS.x, SANDOVAL_POS.z), "label": "Father Sandoval"}
	return {"active": false, "pos": Vector2.ZERO, "label": ""}


func _load_sfx(path: String) -> AudioStream:
	return load(path) if ResourceLoader.exists(path) else null


func objective_text() -> String:
	match stage:
		0: return "Hear Father Sandoval out"
		1:
			if not feeder_thrown and _feeder_node != null:
				return "Throw the main feeder at Railroad Cut (H: Horse, J: Map)"
			return "Throw Wren's arc-lamp switches (%d/3)" % lit.count(true)
		2: return "Return to Sandoval at the chapel"
		3: return "Protect Sandoval: the Choir is coming (%d/%d)  ·  Sandoval %d%%" % [wave_index + 1, WAVES.size(), _ward_pct()]
		4: return "Defeat the Precentor  ·  Sandoval %d%%" % _ward_pct()
		5: return "Speak to Sandoval"
	return ""


func _ward_pct() -> int:
	# In steps of five, so the line does not tick while he gets his breath back.
	return int(ceil(20.0 * float(sandoval.health) / float(sandoval.max_health))) * 5 if sandoval else 0


# ------------------------------------------------------------------ cast and set

func _build_sandoval() -> void:
	sandoval = Ward.new()
	sandoval.name = "Father Sandoval"
	main.level_root.add_child(sandoval)
	sandoval.global_position = main._ground_at(SANDOVAL_POS)
	var model := ActorRig.load_character("sandoval.glb", 1.76)
	sandoval.add_child(model)
	sandoval.model = model
	# The scan's suit is lacquered: dull the cloth to wool. His black felt hat stays on.
	for mi in model.find_children("*", "MeshInstance3D", true, false):
		var m := mi as MeshInstance3D
		for si in m.mesh.get_surface_count():
			var src := m.get_active_material(si) as StandardMaterial3D
			if src:
				var d := src.duplicate() as StandardMaterial3D
				d.roughness = maxf(d.roughness, 0.82)
				d.metallic = 0.0
				d.metallic_specular = 0.25
				m.set_surface_override_material(si, d)
	var moves := {"idle": "Idle_Talking", "hit": "Hit_Chest", "death": "Death01", "pray": "Idle_Torch"}
	for key in moves:
		ActorRig.retarget_cached("res://assets/anim/ual1.glb", moves[key], model, "sandoval.glb", key)
	var ap := ActorRig.player_of(model)
	sandoval._ap = ap
	if ap and ap.has_animation("idle"):
		ap.get_animation("idle").loop_mode = Animation.LOOP_LINEAR
		ap.play("idle")
	main._face(sandoval, SANDOVAL_POS + Vector3(-0.6, 0, 6.0))
	sandoval.rotate_y(PI)    # the scan faces +Z
	var lamp := OmniLight3D.new()
	lamp.name = "Sandoval's lantern"
	lamp.light_color = Color(1.0, 0.66, 0.38)
	lamp.light_energy = 0.9
	lamp.omni_range = 3.4
	lamp.position = Vector3(0.5, 1.4, 0.6)
	sandoval.add_child(lamp)
	_add_collar(model)
	sandoval.fell.connect(_on_sandoval_fell)
	sandoval.hurt.connect(on_ward_hurt)


## A white band collar at his throat: he is still the town's priest.
func _add_collar(model: Node3D) -> void:
	var sk := ActorRig.skeleton_of(model)
	var neck := ActorRig.find_bone(sk, "CC_Base_NeckTwist01") if sk else -1
	if neck < 0:
		return
	var att := BoneAttachment3D.new()
	att.bone_idx = neck
	sk.add_child(att)
	var collar := PropKit.make("clerical_collar", PropKit.SIEGE)
	att.add_child(collar)
	var sc := ActorRig._relative_transform(model, sk).basis.get_scale()
	collar.scale = Vector3(1.0 / maxf(sc.x, 0.0001), 1.0 / maxf(sc.y, 0.0001), 1.0 / maxf(sc.z, 0.0001))
	collar.position = Vector3(0.0, 0.0, 0.012) * collar.scale


## The third night proper: the afterglow is gone, the moon is up, and the street is lit only
## by lanterns, barrels and Wren's arc lamps.
func _deep_night() -> void:
	var env: Environment = main.world_environment.environment
	env.background_energy_multiplier = 0.09
	env.ambient_light_energy = 0.07
	env.tonemap_exposure = 1.18
	env.fog_light_color = Color(0.07, 0.08, 0.13)
	env.volumetric_fog_albedo = Color(0.5, 0.52, 0.62)
	env.adjustment_enabled = true
	env.adjustment_saturation = 0.82
	# Auto exposure would lift the darker night straight back to dusk: cap how far it opens up.
	var ca := main.world_environment.camera_attributes as CameraAttributesPractical
	if ca:
		ca.auto_exposure_scale = 0.22
		ca.auto_exposure_max_sensitivity = 160.0
	if env.sky and env.sky.sky_material is PanoramaSkyMaterial:
		(env.sky.sky_material as PanoramaSkyMaterial).energy_multiplier = 0.09
	var sun: DirectionalLight3D = main.sun_light
	if sun:
		sun.light_color = Color(0.9, 0.42, 0.25)
		sun.light_energy = 0.12
		sun.light_volumetric_fog_energy = 0.6
		var moon := sun.get_parent().get_node_or_null("Moonlight") as DirectionalLight3D
		if moon:
			moon.light_energy = 0.3
			moon.shadow_enabled = false


func _build_lamp(i: int) -> Dictionary:
	var spec: Dictionary = LAMPS[i]
	var root := Node3D.new()
	root.name = "Arc lamp %d" % (i + 1)
	main.level_root.add_child(root)
	root.global_position = main._ground_at(spec.at)
	var lamp := PropKit.make("arc_lamp", PropKit.SIEGE)
	root.add_child(lamp)
	if spec.right:
		lamp.rotation.y = PI
	var arm_dir := -1.0 if spec.right else 1.0
	var globe: MeshInstance3D = null
	for mi in lamp.find_children("*", "MeshInstance3D", true, false):
		if String(mi.name).begins_with("Globe") and not String(mi.name).begins_with("GlobeRing"):
			globe = mi
	var body := StaticBody3D.new()
	var cs := CollisionShape3D.new()
	var sh := CylinderShape3D.new()
	sh.radius = 0.32
	sh.height = 5.6
	cs.shape = sh
	cs.position.y = 2.8
	body.add_child(cs)
	root.add_child(body)
	var head := Vector3(0.95 * arm_dir, 5.42, 0.0)
	var spot := SpotLight3D.new()
	spot.name = "Arc beam"
	spot.light_color = Color(0.86, 0.92, 1.0)
	spot.light_energy = 0.0
	spot.spot_range = 16.0
	spot.spot_angle = 58.0
	spot.spot_attenuation = 0.6
	spot.shadow_enabled = int(Settings.data.get("quality", 2)) >= 1
	spot.position = head
	spot.rotation_degrees = Vector3(-90, 0, 0)
	root.add_child(spot)
	var glow := OmniLight3D.new()
	glow.name = "Arc glow"
	glow.light_color = Color(0.8, 0.88, 1.0)
	glow.light_energy = 0.0
	glow.omni_range = 7.5
	glow.position = head + Vector3(0, -0.3, 0)
	root.add_child(glow)
	# The switch box stands at the curb side of the lamp, facing the street.
	var sw := PropKit.make("switch_box", PropKit.SIEGE)
	var sw_at: Vector3 = spec.at + Vector3(1.1 * arm_dir, 0.0, 0.9)
	main.level_root.add_child(sw)
	sw.global_position = main._ground_at(sw_at)
	sw.rotation.y = PI * 0.5 * arm_dir
	var blade := sw.find_child("Blade", true, false) as Node3D
	var hum := AudioStreamPlayer3D.new()
	hum.stream = _hum
	hum.bus = "Ambience"
	hum.volume_db = -14.0
	hum.unit_size = 4.0
	hum.max_distance = 30.0
	hum.position = head
	root.add_child(hum)
	return {"root": root, "spot": spot, "glow": glow, "globe": globe, "switch": sw, "switch_at": sw_at,
		"blade": blade, "hum": hum, "at": spec.at, "head": root.global_position + head}


## The town's barricades across the side alleys, dressed with scanned western props.
func _build_barricades() -> void:
	for idx in 4:
		var spots := [[Vector3(-8.6, 0.0, -20.0), PI * 0.5], [Vector3(8.6, 0.0, -21.0), -PI * 0.5], [Vector3(-3.4, 0.0, 17.5), 0.15], [Vector3(3.6, 0.0, 18.4), -0.2]]
		var spot: Array = spots[idx]
		var b := PropKit.make("barricade", PropKit.SIEGE)
		main.level_root.add_child(b)
		b.global_position = main._ground_at(spot[0])
		b.rotation.y = spot[1]
		var side_pt: Vector3 = main._ground_at(spot[0] + Vector3(1.9, 0, 0.5).rotated(Vector3.UP, spot[1]))
		if idx % 2 == 0:
			PropKit.gothic(main.level_root, "SM_Wheel_Solo", side_pt, spot[1] + 0.3, 0.75)
		else:
			PropKit.gothic(main.level_root, "SM_Crate_Roped", side_pt, spot[1] + 0.25, 0.55)
		if idx == 2:
			PropKit.gothic(main.level_root, "SM_Cart_Broken", main._ground_at(Vector3(-5.8, 0.0, 19.6)), 0.7, 0.55)


# ------------------------------------------------------------------ play

func process(delta: float) -> void:
	_t += delta
	_hurt_said = maxf(0.0, _hurt_said - delta)
	for i in _lamps.size():
		if lit[i]:
			var L: Dictionary = _lamps[i]
			var flick := 1.0 + 0.06 * sin(_t * 37.0 + i) + 0.04 * sin(_t * 91.0 + i * 3.0)
			(L.spot as SpotLight3D).light_energy = 6.0 * flick
			(L.glow as OmniLight3D).light_energy = 2.4 * flick
	_burn_t -= delta
	if _burn_t <= 0.0:
		_burn_t = 0.5
		_burn_the_dead()
	if stage == 3:
		_wave_pause = maxf(0.0, _wave_pause - delta)
		if _wave_pause <= 0.0 and wave_alive() == 0:
			if wave_index + 1 < WAVES.size():
				_start_wave(wave_index + 1)
			else:
				stage = 4
				main._reveal_precentor()
		main._set_objective(objective_text(), false)
	elif stage == 4:
		main._set_objective(objective_text(), false)


## White carbon light: the dead caught in it smoulder and drop. The living Choir only squint.
func _burn_the_dead() -> void:
	for i in _lamps.size():
		if not lit[i]:
			continue
		var at: Vector3 = _lamps[i].at
		for e in main._live_husks():
			if String(e.get("archetype")) != "husk" or not bool(e.get("active")):
				continue
			var d := Vector2(e.global_position.x - at.x, e.global_position.z - at.z).length()
			if d < LAMP_BURN_RANGE:
				e.call("take_damage", int(LAMP_BURN_DPS * 0.5))
				Vfx.smoulder_tick(main.get_tree().current_scene, e.global_position)


func switch_in_reach(pos: Vector3) -> int:
	if stage != 1 or (not feeder_thrown and _feeder_node != null):
		return -1
	for i in _lamps.size():
		if not lit[i] and Vector2(pos.x - _lamps[i].switch_at.x, pos.z - _lamps[i].switch_at.z).length() < SWITCH_REACH:
			return i
	return -1


## A lamp already burning at a checkpoint.
func light_lamp(i: int) -> void:
	lit[i] = true
	if _lamps[i].blade:
		(_lamps[i].blade as Node3D).rotation.x = deg_to_rad(-2.0)
	_strike(i)


func throw_switch(i: int) -> void:
	if lit[i]:
		return
	lit[i] = true
	var L: Dictionary = _lamps[i]
	var blade := L.blade as Node3D
	if blade:
		var tw := blade.create_tween()
		tw.tween_property(blade, "rotation:x", deg_to_rad(-2.0), 0.18).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_IN)
	if _clunk:
		main.play_sfx_at(_clunk, L.switch_at + Vector3(0, 1.3, 0), 0.0)
	# The carbons strike: a stutter of sparks, then the arc holds.
	main.get_tree().create_timer(0.35).timeout.connect(func() -> void:
		_strike(i))
	var line: Array = WREN_LAMP_LINES[lit.count(true) - 1]
	_say(line[0], line[1], 1.4)
	if lit.count(true) == lit.size():
		stage = 2
		main.get_tree().create_timer(5.5).timeout.connect(func() -> void:
			_say("sandoval_ready", "Sandoval: Eli! Here, by the bell. Listen... you can hear them singing.", 0.0))
	main._set_objective(objective_text())


func _strike(i: int) -> void:
	var L: Dictionary = _lamps[i]
	var spot := L.spot as SpotLight3D
	var glow := L.glow as OmniLight3D
	var tw := spot.create_tween()
	for k in 4:
		tw.tween_property(spot, "light_energy", 11.0, 0.04)
		tw.tween_property(spot, "light_energy", 0.0, 0.07)
	var g := L.globe as MeshInstance3D
	if g:
		var mat := StandardMaterial3D.new()
		mat.albedo_color = Color(0.95, 0.97, 1.0)
		mat.emission_enabled = true
		mat.emission = Color(0.85, 0.92, 1.0)
		mat.emission_energy_multiplier = 6.0
		mat.roughness = 0.1
		g.material_override = mat
	glow.light_energy = 2.4
	(L.hum as AudioStreamPlayer3D).play()
	_sparks(L.head)
	if _clunk:
		main.play_sfx_at(_clunk, L.head, -4.0, 1.8)


func _sparks(at: Vector3) -> void:
	var p := GPUParticles3D.new()
	p.amount = 60
	p.lifetime = 1.1
	p.one_shot = true
	p.explosiveness = 0.9
	var pm := ParticleProcessMaterial.new()
	pm.direction = Vector3(0, -1, 0)
	pm.spread = 70.0
	pm.initial_velocity_min = 2.0
	pm.initial_velocity_max = 5.5
	pm.gravity = Vector3(0, -9.8, 0)
	pm.scale_min = 0.5
	pm.scale_max = 1.2
	var gt := GradientTexture1D.new()
	var gr := Gradient.new()
	gr.set_color(0, Color(1.0, 0.97, 0.85, 1.0))
	gr.set_color(1, Color(1.0, 0.45, 0.1, 0.0))
	gt.gradient = gr
	pm.color_ramp = gt
	p.process_material = pm
	var q := QuadMesh.new()
	q.size = Vector2(0.03, 0.03)
	var qm := StandardMaterial3D.new()
	qm.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	qm.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
	qm.vertex_color_use_as_albedo = true
	qm.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	qm.disable_fog = true
	q.material = qm
	p.draw_pass_1 = q
	main.add_child(p)
	p.global_position = at
	p.emitting = true
	p.finished.connect(p.queue_free)


func near_sandoval(pos: Vector3) -> bool:
	return Vector2(pos.x - SANDOVAL_POS.x, pos.z - SANDOVAL_POS.z).length() < TALK_RANGE


## Back at the bell with every lamp burning: the siege starts.
func begin_siege() -> void:
	if stage != 2:
		return
	stage = 3
	main.combat_music_started = true
	main._set_music_track(main.SIEGE_MUSIC_PATH, main.MARSHAL_MUSIC_PATH)
	main.hud.show_message("A hymn comes down Main Street, and the dead walk in time with it.", 4.0)
	_say("sandoval_siege", "Sandoval: Keep them off the steps, my son. I will not run from them again.", 1.0)
	_start_wave(0)


func _start_wave(n: int) -> void:
	wave_index = n
	_wave.clear()
	_wave_pause = 3.0
	var w: Dictionary = WAVES[n]
	var k := 0
	for at in w.get("husk", []):
		var e: Node3D = main._make_husk(at, 600 + n * 20 + k)
		e.set_active(true)
		_wave.append(e)
		k += 1
	for g in w.get("grave", 0):
		var e: Node3D = main._make_husk(main._grave_spots[(g + n * 3) % main._grave_spots.size()], 640 + n * 20 + g)
		main._rise_from_grave(e, g * 0.4)
		_wave.append(e)
	for at in w.get("choir", []):
		var e: Node3D = main._make_enemy("choir", main._ground_at(at), 680 + n * 20 + k)
		e.set_active(true)
		_wave.append(e)
		k += 1
	for at in w.get("arson", []):
		var e: Node3D = main._make_enemy("choir", main._ground_at(at), 720 + n * 20 + k)
		e.setup(sandoval)
		e.set_meta("arsonist", true)
		e.set_active(true)
		_wave.append(e)
		k += 1
	var msgs := ["The first of them come up the street.", "Boot Hill opens again, and robes slip in from the alleys. Some go for the Father.", "All of them now. Watch the alleys: the ones with torches want Sandoval."]
	main.hud.show_message(msgs[n], 3.5)
	if n == 1:
		_say("mara_siege_alley", "Mara: Eli, the alleys! Two of them are going for the Father!", 2.0)
	elif n == 2:
		_say("sandoval_siege_hymn", "Sandoval: I know that hymn. I taught them that hymn.", 2.5)


func wave_alive() -> int:
	var n := 0
	for e in _wave:
		if is_instance_valid(e) and not e.dead:
			n += 1
	return n


func on_ward_hurt() -> void:
	if _hurt_said <= 0.0 and sandoval.health > 0:
		_hurt_said = 9.0
		_say("sandoval_hurt", "Sandoval: Eli! They're on me!", 0.0)


func _on_sandoval_fell() -> void:
	main.hud.show_message("Father Sandoval falls on the chapel steps. The hymn rises.", 4.0)
	main.get_tree().create_timer(1.6).timeout.connect(func() -> void:
		main._on_player_died())


func summon_choir(count: int) -> void:
	sandoval.frailty = 0.35
	for k in count:
		var a := TAU * float(k) / float(count) + randf_range(-0.4, 0.4)
		var at: Vector3 = main.marshal.global_position + Vector3(cos(a) * 8.0, 0.0, sin(a) * 8.0)
		at.x = clampf(at.x, -7.0, 7.0)
		var e: Node3D = main._make_enemy("choir", main._ground_at(at), 760 + k + randi() % 60)
		if k == 0:
			e.setup(sandoval)
			e.set_meta("arsonist", true)
		e.set_active(true)


func precentor_down() -> void:
	stage = 5
	main.combat_music_started = false
	main._set_music_track(main.TOWN_MUSIC_PATH, main.TITLE_MUSIC_PATH)
	main.hud.show_message("The Precentor's hymnal falls open in the dirt. Down the street, the singing stops.", 4.5)
	for e in main.get_tree().get_nodes_in_group("enemy"):
		if e != main.marshal and is_instance_valid(e) and not e.dead:
			e.call("_die")
	for e in main._live_husks():
		e.call("_die")
	main._set_objective(objective_text())
	_say("mara_siege_done", "Mara: It's over. Father... you'd better finish telling us.", 3.0)


func _say(id: String, text: String, delay: float) -> void:
	main.get_tree().create_timer(delay).timeout.connect(func() -> void:
		if not is_instance_valid(main):
			return
		main.hud.show_message(text, 4.8)
		var path := "res://audio/vo/%s.ogg" % id
		if ResourceLoader.exists(path):
			if _voice == null:
				_voice = AudioStreamPlayer.new()
				_voice.bus = "Voice"
				add_child(_voice)
			_voice.stream = load(path)
			_voice.play())


# ------------------------------------------------------------------ cutscenes

## Chapter VI intro, ~20.2 s: out of the crypt into the night yard, Sandoval waiting at the bell.
func stage_intro(d: CineDirector) -> void:
	var s := sandoval
	d.shot(5.5, Vector3(-4.5, 2.4, -16.0), SANDOVAL_POS + Vector3(-1.0, 1.4, 0.0), Vector3(-3.0, 1.8, -19.5), SANDOVAL_POS + Vector3(-0.8, 1.5, 0.0), 42.0, 36.0)
	d.shot(5.0, [s, Vector3(1.3, 1.6, 3.2)], [s, Vector3(0, 1.45, 0)], [s, Vector3(1.0, 1.6, 2.6)], [s, Vector3(0, 1.5, 0)], 36.0, 32.0)
	d.shot(4.8, [mara, Vector3(1.1, 1.6, 1.9)], [mara, Vector3(0, 1.5, 0)], [mara, Vector3(0.8, 1.6, 1.4)], [mara, Vector3(0, 1.5, 0)], 32.0, 28.0)
	d.shot(4.93, Vector3(0.0, 8.0, 6.0), Vector3(0.0, 0.5, -24.0), Vector3(0.0, 5.0, -6.0), Vector3(0.0, 1.0, -26.0), 46.0, 42.0)


## The confession, 41.0 s, at the bell with only Sandoval's lantern lit.
func stage_confession(d: CineDirector) -> void:
	var s := sandoval
	var ap := ActorRig.player_of(s.model)
	if ap and ap.has_animation("pray"):
		ap.play("pray")
	d.shot(9.5, [s, Vector3(-1.6, 1.55, 2.6)], [s, Vector3(0, 1.55, 0)], [s, Vector3(-1.1, 1.6, 1.9)], [s, Vector3(0, 1.6, 0)], 36.0, 31.0)
	d.shot(8.8, Vector3(0.0, 1.5, -21.5), main.bell_position + Vector3(0, 2.4, 0), Vector3(0.6, 1.4, -23.0), main.bell_position + Vector3(0, 2.8, 0), 40.0, 34.0)
	d.shot(8.5, [s, Vector3(1.1, 1.65, 2.6)], [s, Vector3(0, 1.5, 0)], [s, Vector3(0.8, 1.66, 2.1)], [s, Vector3(0, 1.55, 0)], 34.0, 30.0)
	d.shot(6.8, [mara, Vector3(-1.0, 1.6, 1.8)], [mara, Vector3(0, 1.5, 0)], [mara, Vector3(-0.7, 1.6, 1.3)], [mara, Vector3(0, 1.5, 0)], 32.0, 28.0)
	d.shot(7.4, Vector3(0.0, 3.5, 4.0), Vector3(0.0, 1.5, -24.0), Vector3(0.0, 2.2, -10.0), Vector3(0.0, 1.6, -25.0), 44.0, 38.0)
	d.on_cleanup(func() -> void:
		if ap and is_instance_valid(ap) and ap.has_animation("idle"):
			ap.play("idle"))


## The ending, ~28.1 s: Sandoval hands over the old Choir key and names the foundry door.
func stage_ending(d: CineDirector) -> void:
	var s := sandoval
	d.shot(7.2, [s, Vector3(1.4, 1.6, 2.4)], [s, Vector3(0, 1.5, 0)], [s, Vector3(1.0, 1.6, 1.8)], [s, Vector3(0, 1.55, 0)], 36.0, 31.0)
	d.shot(6.8, [s, Vector3(-1.1, 1.65, 2.6)], [s, Vector3(0, 1.5, 0)], [s, Vector3(-0.8, 1.66, 2.1)], [s, Vector3(0, 1.55, 0)], 34.0, 30.0)
	d.shot(6.5, [mara, Vector3(1.0, 1.6, 1.7)], [mara, Vector3(0, 1.5, 0)], [mara, Vector3(0.7, 1.6, 1.3)], [mara, Vector3(0, 1.5, 0)], 32.0, 28.0)
	d.shot(7.58, Vector3(0.0, 2.0, -18.0), main.bell_position + Vector3(0, 2.5, 0), Vector3(0.0, 6.0, -10.0), main.bell_position + Vector3(0, 1.0, -6.0), 42.0, 46.0)
	for k in 3:
		d.sound(21.0 + k * 2.2, main.BELL_TOLL_SFX, 0.55, -12.0)
