extends Node3D
class_name Spirits
## Desert spirits: four animals made of ember-light that wait at places on the basin.
## Walk up to one and it tells part of the story Red Hollow buried, then gives a hint
## that leads to something worth finding. Each one is a voiced, three-line telling.

const REACH := 4.6
const SHOW_NEAR := 70.0
const SPIRIT_SHADER := preload("res://shaders/desert_spirit.gdshader")

## site, local offset from the site centre, model, scale, hover height, hint cache offset, silver
const SPIRITS := {
	"fox": {"site": "hanging_tree", "at": Vector2(9, -6), "model": "fox", "scale": 0.45, "hover": 0.0,
		"title": "the Ash Fox", "cache": Vector2(-4, 5), "silver": 10, "cache_prop": "red_stone",
		"color": Color(1.0, 0.5, 0.18)},
	"owl": {"site": "san_bartolo", "at": Vector2(-22, -8), "model": "owl", "scale": 0.2, "hover": 1.7,
		"title": "the Bell Owl", "cache": Vector2(10, -14), "silver": 6, "cache_prop": "",
		"color": Color(0.75, 0.85, 1.0)},
	"wolf": {"site": "tolland_mine", "at": Vector2(-14, 16), "model": "wolf", "scale": 0.55, "hover": 0.0,
		"title": "the Lantern Wolf", "cache": Vector2(16, 12), "silver": 8, "cache_prop": "",
		"color": Color(1.0, 0.62, 0.3)},
	"stag": {"site": "harlan_homestead", "at": Vector2(18, -10), "model": "stag", "scale": 0.62, "hover": 0.0,
		"title": "the Cinder Stag", "cache": Vector2(-10, -16), "silver": 8, "cache_prop": "",
		"color": Color(0.95, 0.75, 1.0)},
}

const TEXT := {
	"spirit_fox_0": "You walk loud for a man hunting ghosts. Sit. The tree remembers... and so do I.",
	"spirit_fox_1": "They hanged a prospector here for finding silver that was never his to find. He swore the ground would ring for him. It did.",
	"spirit_fox_2": "He hid his last poke under the flat red stone where the rope's shadow falls. Take it. He has no use for silver now.",
	"spirit_owl_0": "Before the padres, before the Tollands, a bell was cast in this valley... from metal no one dug.",
	"spirit_owl_1": "The padres found it buried, upside down, and they were afraid. So they hung it high, and rang it only for the dead.",
	"spirit_owl_2": "There are two bells, scout. One calls. One answers. Ring the cracked one... and listen for the town.",
	"spirit_wolf_0": "Forty men went down the Tolland on the last shift. Thirty-nine came up... wearing the faces of the forty.",
	"spirit_wolf_1": "The foreman counted twice and kept quiet. Silver pays well for silence.",
	"spirit_wolf_2": "Out by the railroad cut there's a shaft they sealed from the inside. Whatever sealed it is still holding the door. Go armed.",
	"spirit_stag_0": "Hush now, child. Under this wash there was a town... older than any name you know.",
	"spirit_stag_1": "They called it Cinder Rest, and they made a promise to the ground. When the ground came to collect, they gave it a church instead.",
	"spirit_stag_2": "Watch the one who keeps the door. A shepherd who counts his flock at night... is not always counting to keep them.",
}

var main: Node
var player: Node3D
var hud
var spirits := {}        # id -> {node, mats, anim, pos, state, reveal, ...}
var caches := {}         # id -> {node, pos}
var focus := ""
var focus_cache := ""
var _voice: AudioStreamPlayer
var _hum: Dictionary = {}
var _glint: Texture2D
var _telling := ""


func setup(m: Node, glint: Texture2D) -> void:
	main = m
	player = m.get("player")
	hud = m.get("hud")
	_glint = glint
	_voice = AudioStreamPlayer.new()
	_voice.name = "Spirit voice"
	_voice.bus = "Voice"
	add_child(_voice)
	for id in SPIRITS:
		if Journal.has("spirit_" + id):
			_place_cache(id)
			continue
		_build_spirit(id)


static func journal_count() -> Vector2i:
	var n := 0
	for id in SPIRITS:
		if Journal.has("spirit_" + id):
			n += 1
	return Vector2i(n, SPIRITS.size())


func _site_point(site: String, local: Vector2) -> Vector3:
	var c: Vector2 = Frontier.SITES[site].pos
	return Vector3(c.x + local.x, Frontier.height(c.x + local.x, c.y + local.y), c.y + local.y)


func _build_spirit(id: String) -> void:
	var s: Dictionary = SPIRITS[id]
	var root := Node3D.new()
	root.name = "Spirit " + id
	var pos := _site_point(s.site, s.at)
	root.position = pos + Vector3(0, s.hover, 0)
	add_child(root)
	var model := (load("res://assets/models/spirits/%s.glb" % s.model) as PackedScene).instantiate() as Node3D
	model.scale = Vector3.ONE * float(s.scale)
	root.add_child(model)
	var mat := ShaderMaterial.new()
	mat.shader = SPIRIT_SHADER
	mat.set_shader_parameter("core_color", s.color)
	mat.set_shader_parameter("rim_color", s.color.lerp(Color(1, 1, 1), 0.55))
	mat.set_shader_parameter("seed", float(hash(id) % 100) / 10.0)
	mat.set_shader_parameter("reveal", 0.0)
	for mi in model.find_children("*", "MeshInstance3D", true, false):
		(mi as MeshInstance3D).material_override = mat
		(mi as MeshInstance3D).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var anim: AnimationPlayer = null
	var aps := model.find_children("*", "AnimationPlayer", true, false)
	if aps.size() > 0:
		anim = aps[0]
		for a in ["Idle_2", "Idle", "Eating"]:
			if anim.has_animation(a):
				anim.get_animation(a).loop_mode = Animation.LOOP_LINEAR
		if anim.has_animation("Idle"):
			anim.play("Idle")
	# Light it throws on the sand, and embers lifting off it.
	var light := OmniLight3D.new()
	light.light_color = s.color
	light.light_energy = 0.0
	light.omni_range = 7.0
	light.position.y = 0.8
	root.add_child(light)
	var embers := GPUParticles3D.new()
	embers.amount = 40
	embers.lifetime = 2.6
	embers.position.y = 0.6
	var pm := ParticleProcessMaterial.new()
	pm.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_SPHERE
	pm.emission_sphere_radius = 0.6
	pm.direction = Vector3(0, 1, 0)
	pm.spread = 35.0
	pm.initial_velocity_min = 0.2
	pm.initial_velocity_max = 0.7
	pm.gravity = Vector3(0, 0.15, 0)
	pm.scale_min = 0.5
	pm.scale_max = 1.2
	var grad := Gradient.new()
	grad.set_color(0, Color(s.color.r, s.color.g, s.color.b, 0.0))
	grad.add_point(0.15, Color(1, 0.9, 0.7, 1.0))
	grad.set_color(grad.get_point_count() - 1, Color(s.color.r, s.color.g, s.color.b, 0.0))
	var gt := GradientTexture1D.new()
	gt.gradient = grad
	pm.color_ramp = gt
	embers.process_material = pm
	var q := QuadMesh.new()
	q.size = Vector2(0.035, 0.035)
	var em := StandardMaterial3D.new()
	em.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	em.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	em.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
	em.vertex_color_use_as_albedo = true
	em.albedo_texture = _glint
	q.material = em
	embers.draw_pass_1 = q
	embers.emitting = false
	root.add_child(embers)
	# A low wind-chime hum so you hear it before you see it.
	var hum := AudioStreamPlayer3D.new()
	var hum_path := "res://audio/sfx/spirit_hum.ogg"
	if ResourceLoader.exists(hum_path):
		hum.stream = load(hum_path)
		hum.unit_size = 6.0
		hum.max_distance = 45.0
		hum.volume_db = -6.0
		hum.bus = "SFX" if AudioServer.get_bus_index("SFX") >= 0 else "Master"
		hum.position.y = 0.8
		root.add_child(hum)
	spirits[id] = {"node": root, "mat": mat, "anim": anim, "pos": pos, "state": "hidden", "reveal": 0.0,
		"light": light, "embers": embers, "hum": hum, "base_y": root.position.y, "idle_t": 4.0}


func _place_cache(id: String) -> void:
	if Journal.has("spiritcache_" + id):
		return
	var s: Dictionary = SPIRITS[id]
	var pos := _site_point(s.site, s.cache)
	var n := Node3D.new()
	n.name = "Spirit cache " + id
	n.position = pos
	add_child(n)
	var prop := PropKit.scan(n, "treasure_chest", Vector3.ZERO, float(hash(id) % 628) / 100.0, 0.55)
	if s.cache_prop == "red_stone":
		# The flat red stone the fox spoke of, pushed half aside.
		PropKit.scan(n, "namaqualand_boulder_03", Vector3(0.9, -0.15, 0.3), 0.6, 0.35)
	if _glint:
		var g := Sprite3D.new()
		g.texture = _glint
		g.billboard = BaseMaterial3D.BILLBOARD_ENABLED
		g.pixel_size = 0.006
		g.modulate = Color(1.0, 0.75, 0.45, 0.9)
		g.alpha_cut = SpriteBase3D.ALPHA_CUT_DISABLED
		g.shaded = false
		g.position.y = 0.9
		g.name = "Glint"
		n.add_child(g)
	caches[id] = {"node": n, "pos": pos, "glint": n.get_node_or_null("Glint")}
	if prop == null:
		pass


func _physics_process(delta: float) -> void:
	if player == null or not is_instance_valid(player):
		return
	var pp := player.global_position
	focus = ""
	focus_cache = ""
	var best := REACH
	for id in spirits:
		var sp: Dictionary = spirits[id]
		var d := Vector2(pp.x - sp.pos.x, pp.z - sp.pos.z).length()
		var root: Node3D = sp.node
		match sp.state:
			"hidden":
				if d < SHOW_NEAR:
					sp.state = "forming"
					(sp.embers as GPUParticles3D).emitting = true
					if sp.hum.stream:
						sp.hum.play()
			"forming":
				sp.reveal = minf(1.0, sp.reveal + delta * 0.45)
				if sp.reveal >= 1.0:
					sp.state = "waiting"
				if d > SHOW_NEAR + 10.0:
					sp.state = "fading_out"
			"waiting", "telling":
				if sp.state == "waiting" and d > SHOW_NEAR + 10.0:
					sp.state = "fading_out"
			"fading_out":
				sp.reveal = maxf(0.0, sp.reveal - delta * 0.6)
				if sp.reveal <= 0.0:
					sp.state = "hidden"
					(sp.embers as GPUParticles3D).emitting = false
					if sp.hum.playing:
						sp.hum.stop()
			"leaving":
				sp.reveal = maxf(0.0, sp.reveal - delta * 0.35)
				root.position += -root.global_basis.z * delta * 0.8 * (0.0 if SPIRITS[id].model == "owl" else 1.0)
				root.position.y += delta * (0.9 if SPIRITS[id].model == "owl" else 0.0)
				if sp.reveal <= 0.0:
					root.queue_free()
					spirits.erase(id)
					return
		if sp.state == "hidden" and d > SHOW_NEAR + 2.0:
			continue
		(sp.mat as ShaderMaterial).set_shader_parameter("reveal", sp.reveal)
		(sp.light as OmniLight3D).light_energy = sp.reveal * (1.6 if sp.state == "telling" else 1.0)
		# Hover and turn toward Eli once he's close.
		if SPIRITS[id].hover > 0.0:
			root.position.y = float(sp.base_y) + sin(Time.get_ticks_msec() / 900.0) * 0.18
		if sp.state in ["waiting", "telling", "forming"] and d < 18.0:
			var want := atan2(pp.x - root.global_position.x, pp.z - root.global_position.z)
			root.rotation.y = lerp_angle(root.rotation.y, want, delta * 2.5)
		_idle_variety(sp, delta)
		if sp.state == "waiting" and d < best and _telling == "":
			best = d
			focus = id
	for id in caches:
		var c: Dictionary = caches[id]
		var d2 := pp.distance_squared_to(c.pos)
		if d2 < 2.4 * 2.4:
			focus_cache = id
		var g: Sprite3D = c.get("glint")
		if g and d2 < 45.0 * 45.0:
			g.visible = true
			g.modulate.a = 0.6 + 0.35 * sin(Time.get_ticks_msec() / 260.0)
		elif g and g.visible:
			g.visible = false


func _idle_variety(sp: Dictionary, delta: float) -> void:
	var anim: AnimationPlayer = sp.anim
	if anim == null or sp.state == "leaving":
		return
	sp.idle_t -= delta
	if sp.idle_t <= 0.0:
		sp.idle_t = randf_range(5.0, 9.0)
		var pick: Array = ["Idle", "Idle_2"] if sp.state == "telling" else ["Idle", "Idle_2", "Eating", "Idle_2_HeadLow"]
		var a: String = pick[randi() % pick.size()]
		if anim.has_animation(a):
			anim.play(a, 0.5)


func prompt() -> Array:
	if focus_cache != "":
		return ["E", "Take what the spirit left"]
	if focus != "":
		return ["E", "Listen to " + String(SPIRITS[focus].title)]
	return ["", ""]


func interact() -> bool:
	if focus_cache != "":
		var id := focus_cache
		var s: Dictionary = SPIRITS[id]
		Journal.collect("spiritcache_" + id)
		Journal.add_silver(int(s.silver))
		hud.show_message("+%d cinder-silver" % int(s.silver), 3.0)
		main.call("play_sfx_at", load("res://audio/sfx/silver_pickup.wav"), caches[id].pos, -4.0, 0.9, 8.0)
		main.player.hero.take(caches[id].node)
		(caches[id].node as Node3D).queue_free()
		caches.erase(id)
		return true
	if focus == "":
		return false
	_tell(focus)
	return true


func _tell(id: String) -> void:
	_telling = id
	var sp: Dictionary = spirits[id]
	sp.state = "telling"
	var t := 0.4
	for k in 3:
		var line := "spirit_%s_%d" % [id, k]
		var path := "res://audio/vo/%s.ogg" % line
		var dur := 4.5
		var stream: AudioStream = load(path) if ResourceLoader.exists(path) else null
		if stream:
			dur = stream.get_length()
		get_tree().create_timer(t, false).timeout.connect(func() -> void:
			if stream:
				_voice.stream = stream
				_voice.play()
			hud.show_line(String(TEXT[line]), dur + 0.4))
		t += dur + 0.7
	get_tree().create_timer(t, false).timeout.connect(func() -> void: _finish(id))


func _finish(id: String) -> void:
	_telling = ""
	Journal.collect("spirit_" + id)
	var s: Dictionary = SPIRITS[id]
	hud.show_message("%s fades into the dark. Something was left nearby." % String(s.title).capitalize(), 4.0)
	_place_cache(id)
	if spirits.has(id):
		spirits[id].state = "leaving"
		var anim: AnimationPlayer = spirits[id].anim
		if anim and anim.has_animation("Walk"):
			anim.get_animation("Walk").loop_mode = Animation.LOOP_LINEAR
			anim.play("Walk", 0.4)
