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

var main: Node
var lit: Array[bool] = [false, false, false]
var fire_nodes: Array[Node3D] = []
var fires_done := false
## Set a few seconds after the last fire: only then does Boot Hill wake.
var hunt := false
var crypt_open := false
var _wave: Array = []
var _street_lamps: Array[OmniLight3D] = []
var _voice: AudioStreamPlayer


func setup(m: Node) -> void:
	main = m
	name = "Chapter III director"
	_darken_town()
	for i in FIRES.size():
		fire_nodes.append(_build_signal_fire(FIRES[i], i))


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
	env.background_energy_multiplier *= 0.32
	env.ambient_light_energy *= 0.55
	env.tonemap_exposure *= 0.92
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
	var iron := StandardMaterial3D.new()
	iron.albedo_color = Color(0.13, 0.1, 0.08)
	iron.metallic = 0.8
	iron.roughness = 0.7
	# A tall iron post with a fire basket: reads from across the street, lit or not.
	var post := MeshInstance3D.new()
	var pm := CylinderMesh.new()
	pm.top_radius = 0.06
	pm.bottom_radius = 0.09
	pm.height = 2.2
	post.mesh = pm
	post.material_override = iron
	post.position.y = 1.1
	root.add_child(post)
	var base := MeshInstance3D.new()
	var bm := CylinderMesh.new()
	bm.top_radius = 0.28
	bm.bottom_radius = 0.42
	bm.height = 0.14
	base.mesh = bm
	base.material_override = iron
	base.position.y = 0.07
	root.add_child(base)
	var basket := MeshInstance3D.new()
	var km := CylinderMesh.new()
	km.top_radius = 0.48
	km.bottom_radius = 0.26
	km.height = 0.42
	km.cap_top = false
	basket.mesh = km
	basket.material_override = iron
	basket.position.y = 2.35
	root.add_child(basket)
	var wood := MeshInstance3D.new()
	var wm := CylinderMesh.new()
	wm.top_radius = 0.4
	wm.bottom_radius = 0.3
	wm.height = 0.25
	wood.mesh = wm
	var cold := StandardMaterial3D.new()
	cold.albedo_color = Color(0.2, 0.14, 0.09)
	cold.roughness = 1.0
	wood.material_override = cold
	wood.name = "Kindling"
	wood.position.y = 2.42
	root.add_child(wood)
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
	light.shadow_enabled = true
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
	if not fires_done:
		return "Light the signal fires on Main Street (%d/3)" % lit.count(true)
	if not main.marshal.dead:
		return "Boot Hill: find whoever is digging"
	return "Open the chapel crypt"


## Nearest unlit fire within reach, or -1.
func fire_in_reach(pos: Vector3) -> int:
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


func light_fire(i: int) -> void:
	if lit[i]:
		return
	lit[i] = true
	var f := fire_nodes[i]
	(f.get_node("Flames") as GPUParticles3D).emitting = true
	(f.get_node("Embers") as GPUParticles3D).emitting = true
	f.get_node("Unlit marker").queue_free()
	var kindling := f.get_node("Kindling") as MeshInstance3D
	var coal := StandardMaterial3D.new()
	coal.albedo_color = Color(0.1, 0.03, 0.01)
	coal.emission_enabled = true
	coal.emission = Color(1.0, 0.38, 0.08)
	coal.emission_energy_multiplier = 3.5
	kindling.material_override = coal
	var light := f.get_node("Signal light") as OmniLight3D
	main.create_tween().tween_property(light, "light_energy", 5.5, 1.2).set_trans(Tween.TRANS_EXPO).set_ease(Tween.EASE_OUT)
	light.set_meta("base_energy", 5.5)
	light.set_meta("flicker_phase", randf() * TAU)
	main.get_tree().create_timer(1.3).timeout.connect(func() -> void: main.lantern_lights.append(light))
	main.play_sfx_at(preload("res://audio/sfx/lantern_fire.wav"), f.global_position + Vector3(0, 2.5, 0), 2.0, 0.8)
	main.play_sfx_at(preload("res://audio/sfx/bell_toll.wav"), f.global_position + Vector3(0, 6, -20), -10.0, 1.25)
	# The street lamps near it come back on, one after another.
	var k := 0
	for l in _street_lamps:
		if not l.visible and l.global_position.distance_to(f.global_position) < 14.0:
			var lamp := l
			main.get_tree().create_timer(0.6 + 0.35 * k).timeout.connect(func() -> void: lamp.visible = true)
			k += 1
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
				_voice.bus = "Cinematic"
				add_child(_voice)
			_voice.stream = load(path)
			_voice.play())
