class_name Chapter3
extends Node
## Chapter III, "Lights in Red Hollow": the town after the mine. Every lamp is out and the dead
## walk Main Street. Eli lights three signal fires for the survivors in the telegraph office;
## each one wakes the street around it. Then the Undertaker is found digging on Boot Hill,
## and when he falls the chapel crypt opens on its own.

const FIRES := [Vector3(-4.2, 0.0, 8.5), Vector3(4.6, 0.0, -6.5), Vector3(4.2, 0.0, -21.0)]
const WREN_LINES := [
	["wren_fire_1", "Wren: That's one! Watch the dirt, they're coming up through it!"],
	["wren_fire_2", "Wren: Two! I can see it from the window!"],
	["wren_fire_3", "Wren: Three! Lord, look at them run... Eli. Somebody's up on Boot Hill. Digging."],
]
const UNDERTAKER_POS := Vector3(-12.5, 0.0, -33.0)
const CRYPT_PROMPT_RANGE := 4.2
const CRYPT_POS := Vector3(0.0, 0.35, -42.1)   # the slab before the altar
const PREP_ITEMS := [
	{"id": "oil", "site": "way_station", "off": Vector2(6.0, 6.0), "prompt": "Take the lamp oil & telegraph fuses", "label": "Stage Way Station", "msg": "Lamp oil & fuses recovered. Check the mission bell at San Bartolo next."},
	{"id": "seal", "site": "san_bartolo", "off": Vector2(0.0, 10.0), "prompt": "Take the San Bartolo crypt seal", "label": "San Bartolo Mission", "msg": "Crypt seal recovered. Ride back to Red Hollow and light the signal fires."},
]

var main: Node
var lit: Array[bool] = [false, false, false]
var fire_nodes: Array[Node3D] = []
var prep_done := {}
var _prep_nodes := {}
var fires_done := false
## Set a few seconds after the last fire: only then does Boot Hill wake.
var hunt := false
var crypt_open := false
var _wave: Array = []
var _street_lamps: Array[OmniLight3D] = []
var _voice: AudioStreamPlayer
var _skip_prep := false


func setup(m: Node) -> void:
	main = m
	name = "Chapter III director"
	_darken_town()
	for i in FIRES.size():
		fire_nodes.append(_build_signal_fire(FIRES[i], i))
	_skip_prep = OS.has_environment("ASHBELL_FAST_CH3")
	if not _skip_prep and Frontier.enabled:
		_build_prep_items()
	else:
		for it in PREP_ITEMS:
			prep_done[it.id] = true


func _build_prep_items() -> void:
	var g := Gradient.new()
	g.set_color(0, Color(1, 0.88, 0.55, 1))
	g.set_color(1, Color(1, 0.65, 0.25, 0))
	var gt := GradientTexture2D.new()
	gt.gradient = g
	gt.fill = GradientTexture2D.FILL_RADIAL
	gt.fill_from = Vector2(0.5, 0.5)
	gt.fill_to = Vector2(0.5, 0.0)
	gt.width = 64
	gt.height = 64
	for it in PREP_ITEMS:
		var sp: Vector2 = Frontier.SITES[it.site].pos + (it.off as Vector2)
		var y := Frontier.height(sp.x, sp.y)
		var n := Node3D.new()
		n.name = "Ch3 prep " + String(it.id)
		main.level_root.add_child(n)
		n.global_position = Vector3(sp.x, y, sp.y)
		if it.id == "oil":
			PropKit.gothic(n, "SM_Crate_Roped", Vector3.ZERO, 0.4, 0.55)
		else:
			var k := PropKit.make("iron_key", PropKit.SITES)
			k.scale = Vector3.ONE * 2.2
			k.position.y = 0.08
			n.add_child(k)
		var glint := Sprite3D.new()
		glint.texture = gt
		glint.billboard = BaseMaterial3D.BILLBOARD_ENABLED
		glint.pixel_size = 0.005
		glint.position.y = 1.05
		glint.shaded = false
		n.add_child(glint)
		var l := OmniLight3D.new()
		l.light_color = Color(1.0, 0.72, 0.35)
		l.light_energy = 1.2
		l.omni_range = 6.0
		l.position.y = 1.2
		n.add_child(l)
		_prep_nodes[it.id] = n


func prep_in_reach(pos: Vector3) -> Dictionary:
	for it in PREP_ITEMS:
		if prep_done.has(it.id):
			continue
		var n: Node3D = _prep_nodes.get(it.id)
		if n and Vector2(pos.x - n.global_position.x, pos.z - n.global_position.z).length() < 3.4:
			return it
	return {}


func collect_prep(it: Dictionary) -> void:
	if prep_done.has(it.id):
		return
	prep_done[it.id] = true
	var n: Node3D = _prep_nodes.get(it.id)
	if n:
		main.player.hero.take(n)
		n.queue_free()
	_prep_nodes.erase(it.id)
	if ResourceLoader.exists("res://audio/sfx/silver_pickup.wav"):
		main.play_sfx_at(load("res://audio/sfx/silver_pickup.wav"), main.player.global_position + Vector3(0, 1.2, 0), -4.0)
	main.hud.show_message(String(it.msg), 5.0)
	if prep_done.size() >= PREP_ITEMS.size():
		main.hud.show_message("Everything's ready. Ride back to Red Hollow to light the signal fires.", 5.0)
	main._set_objective(objective_text())


func active_waypoint() -> Dictionary:
	for it in PREP_ITEMS:
		if not prep_done.has(it.id):
			var sp: Vector2 = Frontier.SITES[it.site].pos + (it.off as Vector2)
			return {"active": true, "pos": sp, "label": String(it.label)}
	if not fires_done:
		for i in FIRES.size():
			if not lit[i]:
				return {"active": true, "pos": Vector2(FIRES[i].x, FIRES[i].z), "label": "Signal fire %d" % (i + 1)}
	if not main.marshal.dead:
		return {"active": true, "pos": Vector2(UNDERTAKER_POS.x, UNDERTAKER_POS.z), "label": "Boot Hill"}
	return {"active": true, "pos": Vector2(CRYPT_POS.x, CRYPT_POS.z), "label": "Chapel crypt"}


## The lamps have gone out: only windows of the telegraph office and the barrel fires remain.
func _darken_town() -> void:
	var root: Node3D = main.level_root
	for l in root.find_children("*", "OmniLight3D", true, false):
		if String(l.name).begins_with("Street lantern"):
			_street_lamps.append(l)
			l.visible = false
		elif String(l.name).begins_with("Lamplit interior") and l.position.x > 0.0:
			l.visible = false
	var env: Environment = main.world_environment.environment
	# Later in the night than Chapter I: the afterglow is nearly gone.
	if env.sky and env.sky.sky_material is PanoramaSkyMaterial:
		(env.sky.sky_material as PanoramaSkyMaterial).energy_multiplier = 0.16
	env.background_energy_multiplier *= 0.32
	env.ambient_light_energy *= 0.55
	env.tonemap_exposure *= 0.92
	if main.world_environment and main.world_environment.camera_attributes is CameraAttributesPractical:
		(main.world_environment.camera_attributes as CameraAttributesPractical).auto_exposure_max_sensitivity = 140.0
	if env.fog_enabled:
		env.fog_light_color = env.fog_light_color.darkened(0.45)
	if env.volumetric_fog_enabled:
		env.volumetric_fog_albedo = env.volumetric_fog_albedo.darkened(0.4)
	if main.sun_light:
		main.sun_light.light_energy *= 0.3


func _build_signal_fire(at: Vector3, i: int) -> Node3D:
	var root := Node3D.new()
	root.name = "Signal fire %d" % (i + 1)
	main.level_root.add_child(root)
	root.global_position = main._ground_at(at)
	# A tall iron brazier on a tripod with an open strap basket of kindling.
	var brazier := PropKit.make("signal_brazier")
	root.add_child(brazier)
	var body := StaticBody3D.new()
	var cs := CollisionShape3D.new()
	var sh := CylinderShape3D.new()
	sh.radius = 0.3
	sh.height = 2.6
	cs.shape = sh
	cs.position.y = 1.3
	body.add_child(cs)
	root.add_child(body)
	var flames := NightTown._flames(Vector3(0, 2.55, 0), 0.38, 140, 1.7)
	flames.name = "Flames"
	flames.emitting = false
	root.add_child(flames)
	var embers := NightTown._ember_spout(Vector3(0, 3.0, 0))
	embers.name = "Embers"
	embers.emitting = false
	root.add_child(embers)
	var light := OmniLight3D.new()
	light.name = "Signal light"
	light.position = Vector3(0, 3.0, 0)
	light.light_color = Color(1.0, 0.5, 0.18)
	light.light_energy = 0.0
	light.light_volumetric_fog_energy = 2.5
	light.omni_range = 16.0
	light.shadow_enabled = int(Settings.data.get("quality", 2)) >= 1
	light.distance_fade_enabled = true
	light.distance_fade_begin = 34.0
	light.distance_fade_shadow = 24.0
	light.distance_fade_length = 8.0
	root.add_child(light)
	# A faint marker glow so the unlit post is findable in the dark.
	var hint := OmniLight3D.new()
	hint.name = "Unlit marker"
	hint.position = Vector3(0, 2.4, 0)
	hint.light_color = Color(0.55, 0.65, 1.0)
	hint.light_energy = 0.6
	hint.omni_range = 3.0
	root.add_child(hint)
	return root


func objective_text() -> String:
	if prep_done.size() < PREP_ITEMS.size():
		return "Gather fuel & crypt seal on the frontier (%d/2) — H: Horse, J: Map" % prep_done.size()
	if not fires_done:
		return "Light the signal fires on Main Street (%d/3)" % lit.count(true)
	if not main.marshal.dead:
		return "Boot Hill: find whoever is digging"
	return "Go down into the crypt" if crypt_open else "Take the seal to the slab before the chapel altar"


## Nearest unlit fire within reach, or -1.
func fire_in_reach(pos: Vector3) -> int:
	if prep_done.size() < PREP_ITEMS.size():
		return -1
	for i in fire_nodes.size():
		if not lit[i] and Vector2(pos.x - fire_nodes[i].global_position.x, pos.z - fire_nodes[i].global_position.z).length() < 2.6:
			return i
	return -1


func wave_alive() -> int:
	var n := 0
	for e in _wave:
		if is_instance_valid(e) and not e.dead:
			n += 1
	return n


## `quiet` relights one from a checkpoint: no lines, no wave.
func light_fire(i: int, quiet := false) -> void:
	if lit[i]:
		return
	lit[i] = true
	var f := fire_nodes[i]
	(f.get_node("Flames") as GPUParticles3D).emitting = true
	(f.get_node("Embers") as GPUParticles3D).emitting = true
	f.get_node("Unlit marker").queue_free()
	var coal := StandardMaterial3D.new()
	coal.albedo_color = Color(0.1, 0.03, 0.01)
	coal.emission_enabled = true
	coal.emission = Color(1.0, 0.38, 0.08)
	coal.emission_energy_multiplier = 3.5
	var kindling := f.find_child("Kindling", true, false)
	if kindling:
		for m in kindling.find_children("*", "MeshInstance3D", true, false):
			(m as MeshInstance3D).material_override = coal
	var light := f.get_node("Signal light") as OmniLight3D
	main.create_tween().tween_property(light, "light_energy", 5.5, 1.2).set_trans(Tween.TRANS_EXPO).set_ease(Tween.EASE_OUT)
	light.set_meta("base_energy", 5.5)
	light.set_meta("flicker_phase", randf() * TAU)
	main.get_tree().create_timer(1.3).timeout.connect(func() -> void: main.lantern_lights.append(light))
	main.play_sfx_at(preload("res://audio/sfx/fire_ignite.wav"), f.global_position + Vector3(0, 2.5, 0), -2.0, 0.95)
	main.play_sfx_at(preload("res://audio/sfx/bell_toll.wav"), f.global_position + Vector3(0, 6, -20), -10.0, 1.25)
	# The street lamps near it come back on, one after another.
	var k := 0
	for l in _street_lamps:
		if not l.visible and l.global_position.distance_to(f.global_position) < 14.0:
			var lamp := l
			if quiet:
				lamp.visible = true
				continue
			main.get_tree().create_timer(0.6 + 0.35 * k).timeout.connect(func() -> void: lamp.visible = true)
			k += 1
	if quiet:
		return
	_say(WREN_LINES[i][0], WREN_LINES[i][1], 1.6)
	if lit.count(true) == 3:
		fires_done = true
		main.get_tree().create_timer(5.0).timeout.connect(func() -> void:
			if is_instance_valid(main):
				main.call("_chapter3_fires_done"))
	else:
		main.get_tree().create_timer(1.0).timeout.connect(func() -> void: _raise_wave(f.global_position, 3 + i))
	main._set_objective(objective_text())


## The dead claw up out of the street around a newly lit fire.
func _raise_wave(center: Vector3, count: int) -> void:
	if not main.game_started:
		return
	main.hud.show_message("The ground around the fire breaks open.", 2.5)
	for k in count:
		var ang := TAU * float(k) / float(count) + randf_range(-0.3, 0.3)
		var r := randf_range(5.5, 8.5)
		var at: Vector3 = center + Vector3(cos(ang) * r, 0.0, sin(ang) * r)
		at.x = clampf(at.x, -6.5, 6.5)
		var e: Node3D = main._make_husk(main._ground_at(at), 100 + k + lit.count(true) * 10)
		_wave.append(e)
		main._rise_from_grave(e, 0.25 + k * 0.4)


## The Undertaker calls Boot Hill up during his fight.
func summon_from_graves(count: int) -> void:
	var spots: Array = main._grave_spots
	if spots.is_empty():
		return
	for k in count:
		var e: Node3D = main._make_husk(spots[(k * 3 + randi() % 4) % spots.size()], 200 + k + randi() % 50)
		main._rise_from_grave(e, k * 0.3)


func _say(id: String, text: String, delay: float) -> void:
	main.get_tree().create_timer(delay).timeout.connect(func() -> void:
		if not is_instance_valid(main):
			return
		main.hud.show_message(text, 4.5)
		var path := "res://audio/vo/%s.ogg" % id
		if ResourceLoader.exists(path):
			if _voice == null:
				_voice = AudioStreamPlayer.new()
				_voice.bus = "Voice"
				add_child(_voice)
			_voice.stream = load(path)
			_voice.play())
