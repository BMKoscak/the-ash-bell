class_name GhostTrain
extends Node3D
## Number Nine, seen from a long way off: on some nights in Red Hollow a train with lit windows goes
## across the desert where nobody ever laid a rail, whistles once, and is gone. Chapters III and VI,
## years before anybody tells Eli what it is.

const FIRST := 75.0
const AGAIN := 330.0
const RUN := 420.0               # how far it goes before it fades
const SPEED := 24.0
const FADE := 40000.0
const NEAR := 58.0               # how far from the player its line passes, at least
const CONSIST := [["locomotive", 0.0], ["tender", 3.9], ["flatcar", 13.6], ["diner", 32.0], ["mail", 50.6], ["coach", 69.2], ["caboose", 84.3]]

var main: Node
var _cars: Array[Node3D] = []
var _fades: Array[BaseMaterial3D] = []
var _lights: Array = []
var _next := FIRST
var _from := Vector2.ZERO
var _dir := Vector2.RIGHT
var _gone := -1.0
var _noise: AudioStreamPlayer3D
var _said := false
var _pale: ShaderMaterial
var _smoke: GPUParticles3D


func setup(m: Node) -> void:
	main = m
	name = "Ghost train"
	visible = false
	set_meta("no_auto_collide", true)
	for c in CONSIST:
		var n := Node3D.new()
		n.set_meta("back", c[1])
		add_child(n)
		NumberNine.light_windows(PropKit.place(n, c[0], Vector3.ZERO, 0.0, PropKit.TRAIN))
		if c[0] in ["diner", "mail", "coach", "caboose"]:
			_light(n, Vector3(0, 1.9, 0), Color(1.0, 0.62, 0.3), 16.0, 14.0)
		_cars.append(n)
	var beam := SpotLight3D.new()
	beam.light_color = Color(1.0, 0.86, 0.62)
	beam.light_energy = 16.0
	beam.light_volumetric_fog_energy = 4.0
	beam.spot_range = 90.0
	beam.spot_angle = 20.0
	beam.position = Vector3(0, 2.5, -9.0)
	_cars[0].add_child(beam)
	_lights.append([beam, 16.0])
	_light(_cars[0], Vector3(0, 0.9, -0.8), Color(1.0, 0.35, 0.1), 4.0, 9.0)
	# Moonlight that is not falling on it from anywhere.
	var pale := ShaderMaterial.new()
	pale.shader = Shader.new()
	pale.shader.code = """shader_type spatial;
render_mode blend_add, unshaded, depth_draw_never;
uniform float seen = 0.0;
void fragment() {
	float rim = pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), 2.0);
	ALBEDO = vec3(0.35, 0.62, 1.0) * (0.05 + 0.35 * rim) * seen;
}
"""
	_pale = pale
	# It comes and goes grain by grain. True transparency would show the seats through the walls and
	# draw the far side of a car over the near one.
	var own := {}
	for mi in find_children("*", "MeshInstance3D", true, false):
		for i in (mi as MeshInstance3D).get_surface_override_material_count():
			var src := (mi as MeshInstance3D).get_active_material(i) as BaseMaterial3D
			if src == null:
				continue
			if not own.has(src):
				var d := src.duplicate() as BaseMaterial3D
				d.distance_fade_mode = BaseMaterial3D.DISTANCE_FADE_PIXEL_DITHER
				own[src] = d
				_fades.append(d)
			(mi as MeshInstance3D).set_surface_override_material(i, own[src])
	for g in find_children("*", "GeometryInstance3D", true, false):
		g.gi_mode = GeometryInstance3D.GI_MODE_DISABLED
		g.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		g.visibility_range_end = 0.0
		g.material_overlay = pale
	var puffer := NumberNine.new()
	_cars[0].add_child(puffer)
	puffer.set_process(false)
	_smoke = puffer._plume(NumberNine.STACK - Vector3(0, 0, NumberNine.LOCO), 220, 6.0, 5.6, Color(0.42, 0.50, 0.62), 0.32)
	_smoke.local_coords = false
	_smoke.preprocess = 0.0
	_smoke.emitting = false
	_smoke.visibility_aabb = AABB(Vector3(-40, -10, -40), Vector3(80, 50, 200))
	_noise = AudioStreamPlayer3D.new()
	var s := (load("res://audio/sfx/train_outside.ogg") as AudioStreamOggVorbis).duplicate() as AudioStreamOggVorbis
	s.loop = true
	_noise.stream = s
	_noise.unit_size = 34.0
	_noise.max_distance = 600.0
	_noise.bus = "SFX"
	_cars[2].add_child(_noise)


func _light(n: Node3D, at: Vector3, c: Color, energy: float, reach: float) -> void:
	var l := OmniLight3D.new()
	l.light_color = c
	l.light_energy = energy
	l.omni_range = reach
	l.position = at
	n.add_child(l)
	_lights.append([l, energy])


func _process(delta: float) -> void:
	if main == null or not main.game_started or not main.player.active:
		return
	if _gone < 0.0:
		_next -= delta
		# Never over a fight, and never while he is under a roof looking at a wall.
		if _next <= 0.0 and main._live_husks().is_empty() and not bool(main.marshal.get("active")):
			start()
		return
	_gone += SPEED * delta
	var seen := smoothstep(0.0, 60.0, _gone) * smoothstep(RUN + 90.0, RUN, _gone)
	# The engine's distance fade, stretched so wide that the whole train sits at one step of it.
	for d in _fades:
		d.distance_fade_min_distance = -FADE * seen
		d.distance_fade_max_distance = FADE * (1.0 - seen) + 0.01
	_pale.set_shader_parameter("seen", seen)
	_smoke.emitting = seen > 0.3
	for l in _lights:
		l[0].light_energy = l[1] * seen
	_noise.volume_db = linear_to_db(maxf(0.001, seen))
	for c in _cars:
		_place(c, _gone - float(c.get_meta("back")))
	if _gone > RUN + 95.0:
		_gone = -1.0
		_next = AGAIN * randf_range(0.8, 1.3)
		visible = false
		_noise.stop()


## Its line runs square across whatever he is looking at, well clear of the houses.
func start() -> void:
	var p: Vector3 = main.player.global_position
	var f: Vector3 = -main.player.global_basis.z
	var look := Vector2(f.x, f.z).normalized()
	_dir = Vector2(-look.y, look.x)
	var mid := Vector2(p.x, p.z) + look * NEAR
	while mid.dot(look) < 78.0 and mid.length() < 900.0:
		mid += look * 8.0         # past the last building on that side of town
	# Of the next hundred metres take the line with the fewest hills in front of it.
	var best := mid
	var hidden := INF
	for k in 9:
		var line := mid + look * (k * 10.0)
		var lost := k * 0.35
		for s in range(-4, 5):
			var a: Vector2 = line + _dir * (s * 28.0)
			var top := Frontier.height(a.x, a.y) + 2.2
			for t in [0.3, 0.45, 0.6, 0.75, 0.88]:
				var g := Vector2(p.x, p.z).lerp(a, t)
				if Frontier.height(g.x, g.y) > lerpf(p.y + 1.6, top, t):
					lost += 1.0
					break
		if lost < hidden:
			hidden = lost
			best = line
	mid = best
	_dir = _dir * (1.0 if randf() < 0.5 else -1.0)
	_from = mid - _dir * RUN * 0.5
	if absf(_from.x) > 640.0 or absf(_from.y) > 640.0 or absf(mid.x) > 640.0 or absf(mid.y) > 640.0:
		_next = 20.0
		return
	_gone = 0.0
	visible = true
	_noise.play()
	for c in _cars:
		_place(c, -float(c.get_meta("back")))
	await get_tree().create_timer(3.0, false).timeout
	if not is_instance_valid(main) or not main.game_started:
		return
	var at: Vector3 = _cars[0].global_position
	main.play_sfx_at(load("res://audio/sfx/train_whistle.ogg"), at, 2.0, 0.92, 60.0)
	if not _said:
		_said = true
		main.hud.show_message("A night train, windows lit. There are no rails out there.", 5.0)


func _place(c: Node3D, d: float) -> void:
	var a := _from + _dir * d
	var low := _from + _dir * (d - 12.0)
	var high := _from + _dir * (d + 12.0)
	# Smoothed ground, so the train takes the washes and hills as if there were a grade under it.
	var h0 := (Frontier.height(low.x, low.y) + Frontier.height(a.x, a.y)) * 0.5
	var h1 := (Frontier.height(high.x, high.y) + Frontier.height(a.x, a.y)) * 0.5
	c.global_position = Vector3(a.x, (h0 + h1) * 0.5 + 1.75, a.y)
	c.look_at(c.global_position + Vector3(_dir.x, clampf((h1 - h0) / 24.0, -0.12, 0.12), _dir.y), Vector3.UP)
