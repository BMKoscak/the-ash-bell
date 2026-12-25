class_name LateChapter
extends Node
## What the last three chapters share: a stage name, a fight held as a list of foes, spoken lines
## from data/lines.json, notes to read, the dead coming up out of the floor, and the way out.
## main.gd talks to whichever one is running through `late`.

const LINES_FILE := "res://data/lines.json"
static var _lines := {}

var main: Node
var stage := ""
var clock := 0.0
## `_foes = [self]` holds a fight open until the next wave is really out: this node is never dead.
var dead := false
var _foes: Array = []
var _voice: AudioStreamPlayer
var _said := {}
var _env: Environment
var _q := 2


func setup(m: Node) -> void:
	main = m
	_q = clampi(int(Settings.data.get("quality", 2)), 0, 3)
	_env = main.world_environment.environment
	_build()


# ------------------------------------------------------------------ for each chapter to fill in

func _build() -> void: pass
func process(_delta: float) -> void: pass
func stage_intro(_d: CineDirector) -> void: pass
func begin(_resuming: bool) -> void: pass
func boss_down() -> void: pass
func summoned(_count: int) -> void: pass
func resume(_at: String, _done: Array) -> void: pass
func objective_text() -> String: return ""
func checkpoint() -> String: return ""
func done_list() -> Array: return []
## Whatever he could put his hand to from here: {text, do}. Empty when nothing.
func spot(_at: Vector3) -> Dictionary: return {}
func goal() -> Vector3: return Vector3.INF
func goal_name() -> String: return "Way on"
func warm() -> void: pass
func place_boss(_b: Node3D) -> void: pass


func active_waypoint() -> Dictionary:
	var g := goal()
	return {"active": g != Vector3.INF, "pos": Vector2(g.x, g.z) if g != Vector3.INF else Vector2.ZERO, "label": goal_name()}


# ------------------------------------------------------------------ speech and sound

static func line(id: String) -> Dictionary:
	if _lines.is_empty():
		_lines = JSON.parse_string(FileAccess.get_file_as_string(LINES_FILE))
	return _lines.get(id, {})


static func length(id: String) -> float:
	var path := "res://audio/vo/%s.ogg" % id
	return (load(path) as AudioStream).get_length() if ResourceLoader.exists(path) else 3.0


## Says a line with its subtitle. Returns how long it runs, delay included.
func say(id: String, delay := 0.0, once := true) -> float:
	if once and _said.has(id):
		return 0.0
	_said[id] = true
	var secs := length(id)
	_speak(id, delay, secs)
	return delay + secs


func _speak(id: String, delay: float, secs: float) -> void:
	if delay > 0.0:
		await get_tree().create_timer(delay, false).timeout
	if not is_instance_valid(main) or not main.game_started:
		return
	if _voice == null:
		_voice = AudioStreamPlayer.new()
		_voice.bus = "Voice"
		add_child(_voice)
	var path := "res://audio/vo/%s.ogg" % id
	if ResourceLoader.exists(path):
		_voice.stream = load(path)
		_voice.play()
	var l := line(id)
	main.hud.show_message("%s: %s" % [l.get("who", ""), l.get("text", "")], secs + 0.5)


## Several lines one after another; returns the whole length.
func talk(ids: Array, delay := 0.0, gap := 0.45) -> float:
	for id in ids:
		if _said.has(id):
			continue
		delay = say(id, delay) + gap
	return delay


func wait(secs: float) -> bool:
	await get_tree().create_timer(secs, false).timeout
	return is_instance_valid(main) and main.game_started


func sfx(id: String) -> AudioStream:
	for ext in ["ogg", "wav"]:
		var p := "res://audio/sfx/%s.%s" % [id, ext]
		if ResourceLoader.exists(p):
			return load(p)
	return null


func play(id: String, at: Vector3, db := 0.0, pitch := 1.0, unit := 14.0) -> void:
	main.play_sfx_at(sfx(id), at, db, pitch, unit)


## A looping sound that belongs to a place.
func loop_at(id: String, at: Vector3, db := 0.0, unit := 9.0) -> AudioStreamPlayer3D:
	var p := AudioStreamPlayer3D.new()
	var s := sfx(id).duplicate()
	if s is AudioStreamOggVorbis:
		s.loop = true
	p.stream = s
	p.bus = "Ambience"
	p.volume_db = db
	p.unit_size = unit
	p.max_distance = 90.0
	p.position = at
	p.autoplay = true
	main.level_root.add_child(p)
	return p


func shake(amount: float) -> void:
	main.player.camera_shake = maxf(main.player.camera_shake, amount)


# ------------------------------------------------------------------ building

## An invisible wall or floor between two corners.
func block(label: String, a: Vector3, b: Vector3, surface := "stone", layer := 1, parent: Node = null) -> StaticBody3D:
	var body := StaticBody3D.new()
	body.name = label
	body.collision_layer = layer
	body.collision_mask = 0
	body.set_meta("surface", surface)
	var cs := CollisionShape3D.new()
	var sh := BoxShape3D.new()
	sh.size = (b - a).abs()
	cs.shape = sh
	body.add_child(cs)
	body.position = (a + b) * 0.5
	(parent if parent else main.level_root).add_child(body)
	return body


func drum(label: String, at: Vector3, radius: float, tall: float, surface := "metal") -> StaticBody3D:
	var body := StaticBody3D.new()
	body.name = label
	body.collision_mask = 0
	body.set_meta("surface", surface)
	var cs := CollisionShape3D.new()
	var sh := CylinderShape3D.new()
	sh.radius = radius
	sh.height = tall
	cs.shape = sh
	body.add_child(cs)
	body.position = at + Vector3(0, tall * 0.5, 0)
	main.level_root.add_child(body)
	return body


func ramp(label: String, low: Vector3, high: Vector3, wide: float, surface := "metal") -> StaticBody3D:
	var body := StaticBody3D.new()
	body.name = label
	body.collision_mask = 0
	body.set_meta("surface", surface)
	var cs := CollisionShape3D.new()
	var sh := BoxShape3D.new()
	sh.size = Vector3(wide, 0.2, low.distance_to(high))
	cs.shape = sh
	body.add_child(cs)
	main.level_root.add_child(body)
	body.look_at_from_position((low + high) * 0.5, high, Vector3.UP)
	body.position -= body.basis.y * 0.1
	return body


func lamp(at: Vector3, color: Color, energy: float, reach: float, shadow := false, parent: Node = null) -> OmniLight3D:
	var l := OmniLight3D.new()
	l.light_color = color
	l.light_energy = energy
	l.omni_range = reach
	l.shadow_enabled = shadow and _q >= 1
	l.distance_fade_enabled = true
	l.distance_fade_begin = 55.0
	l.distance_fade_length = 15.0
	l.distance_fade_shadow = 32.0
	l.light_volumetric_fog_energy = 0.6
	l.position = at
	(parent if parent else main.level_root).add_child(l)
	return l


## A white coat on whatever faces up, laid over a prop's own materials.
static var _coats := {}
static func coat(color: Color, film: float, top: float, soot := 0.0) -> ShaderMaterial:
	var key := "%s %.2f %.2f" % [color.to_html(), film, top]
	if not _coats.has(key):
		var m := ShaderMaterial.new()
		m.shader = preload("res://shaders/ash_coat.gdshader")
		m.set_shader_parameter("ash_noise", Vfx.noise_tex())
		m.set_shader_parameter("ash_color", color)
		m.set_shader_parameter("film", film)
		m.set_shader_parameter("top_amount", top)
		m.set_shader_parameter("soot_amount", soot)
		_coats[key] = m
	return _coats[key]


static func dress(n: Node, over: Material) -> void:
	for mi in n.find_children("*", "MeshInstance3D", true, false):
		(mi as MeshInstance3D).material_overlay = over


## Swaps every surface whose material carries this name.
static func repaint(n: Node, called: String, with: Material) -> int:
	var hits := 0
	for mi in n.find_children("*", "MeshInstance3D", true, false):
		for i in mi.mesh.get_surface_count() if mi.mesh else 0:
			var src: Material = mi.mesh.surface_get_material(i)
			if src and src.resource_name == called:
				mi.set_surface_override_material(i, with)
				hits += 1
	return hits


# ------------------------------------------------------------------ people and the dead

## A person who isn't fighting: a character file with a few moves, standing where he is put.
func person(file: String, tall: float, at: Vector3, face: Vector3, anims: Dictionary, first := "idle") -> Node3D:
	var root := Node3D.new()
	root.set_meta("no_auto_collide", true)
	main.level_root.add_child(root)
	root.global_position = at
	var m := ActorRig.load_character(file, tall)
	m.name = "Body"
	m.rotation.y = PI
	root.add_child(m)
	for key in anims:
		ActorRig.retarget_cached(anims[key][0], anims[key][1], m, file, "ual_" + key)
	var ap := ActorRig.player_of(m)
	for key in anims:
		if ap and ap.has_animation("ual_" + key):
			ap.get_animation("ual_" + key).loop_mode = Animation.LOOP_NONE if anims[key].size() > 2 else Animation.LOOP_LINEAR
	main._face(root, face)
	act(root, first)
	return root


static func act(root: Node3D, key: String, speed := 1.0, blend := 0.3) -> void:
	var ap := ActorRig.player_of(root.get_node("Body")) if root and root.has_node("Body") else null
	if ap and ap.has_animation("ual_" + key):
		ap.play("ual_" + key, blend)
		ap.speed_scale = speed


## Stays inside one stretch of a clip, back and forth, for the ones that begin and end on their feet.
static func hold(root: Node3D, key: String, from: float, to: float) -> void:
	var ap := ActorRig.player_of(root.get_node("Body")) if root and root.has_node("Body") else null
	if ap and ap.has_animation("ual_" + key):
		ap.get_animation("ual_" + key).loop_mode = Animation.LOOP_PINGPONG
		ap.play_section("ual_" + key, from, to)
		ap.speed_scale = 0.45


## Lifts somebody's face towards a point, as far as a neck goes.
func look_up(root: Node3D, at: Vector3, how_far := 0.8) -> void:
	var found := root.find_children("*", "Skeleton3D", true, false)
	if found.is_empty():
		return
	var sk: Skeleton3D = found[0]
	for i in sk.get_bone_count():
		if "Head" in sk.get_bone_name(i) and not "End" in sk.get_bone_name(i):
			var spot := Marker3D.new()
			root.add_child(spot)
			spot.global_position = at
			var look := LookAtModifier3D.new()
			look.bone_name = sk.get_bone_name(i)
			look.forward_axis = SkeletonModifier3D.BONE_AXIS_PLUS_Z
			look.influence = how_far
			sk.add_child(look)
			look.target_node = look.get_path_to(spot)
			return


## One of the dead gathered up out of the floor.
func rise(at: Vector3, i: int, model := "") -> Node3D:
	var e: Node3D = main._make_husk(at, i)
	Vfx.ash_burst(main, e.global_position, 0.8)
	main.play_sfx_at(main.GRAVE_RISE_SFX, e.global_position, -5.0, randf_range(0.95, 1.1))
	var secs: float = e.call("rise_up")
	main.husks.erase(e)
	get_tree().create_timer(maxf(0.4, secs), false).timeout.connect(func() -> void:
		if is_instance_valid(e) and not e.dead:
			main.husks.append(e)
			e.set_active(true))
	return e


func wave(points: Array, first: int, gap := 0.35) -> void:
	_foes = [self]
	var out := []
	for i in points.size():
		out.append(rise(points[i], first + i))
		if not await wait(gap):
			return
	_foes = out


func foes_down() -> bool:
	for e in _foes:
		if is_instance_valid(e) and not e.dead:
			return false
	return true


func announce(loud := true) -> void:
	main._set_objective(objective_text(), loud)


static func near(a: Vector3, b: Vector3, r: float) -> bool:
	return Vector2(a.x - b.x, a.z - b.z).length() < r and absf(a.y - b.y) < 2.6


## A person gone to ash where he stands: grey from the feet up, then a breath of it, then nobody.
func fold(n: Node3D) -> void:
	if not is_instance_valid(n) or not n.visible:
		return
	var grey := coat(Color(0.56, 0.54, 0.53), 0.0, 0.3).duplicate() as ShaderMaterial
	dress(n, grey)
	var tw := create_tween()
	tw.tween_method(func(v: float) -> void: grey.set_shader_parameter("film", v), 0.0, 1.6, 1.1)
	play("ash_fold", n.global_position + Vector3(0, 1, 0), -9.0, randf_range(0.85, 1.2))
	await tw.finished
	if not is_instance_valid(n):
		return
	_drift(n.global_position)
	var tw2 := create_tween().set_parallel()
	for mi in n.find_children("*", "GeometryInstance3D", true, false):
		tw2.tween_property(mi, "transparency", 1.0, 0.55)
	await tw2.finished
	if is_instance_valid(n):
		n.visible = false


## What is left of a person: a column of grey flecks that holds his shape a moment, then leans away.
func _drift(at: Vector3) -> void:
	var p := GPUParticles3D.new()
	p.amount = 720
	p.lifetime = 4.5
	p.one_shot = true
	p.explosiveness = 0.82
	p.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	p.visibility_aabb = AABB(Vector3(-3, -1.5, -3), Vector3(6, 6, 6))
	var pm := ParticleProcessMaterial.new()
	pm.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_BOX
	pm.emission_box_extents = Vector3(0.24, 0.82, 0.18)
	pm.direction = Vector3(0.5, 0.4, -0.2)
	pm.spread = 50.0
	pm.initial_velocity_min = 0.02
	pm.initial_velocity_max = 0.22
	pm.gravity = Vector3(0.14, 0.07, -0.08)
	pm.turbulence_enabled = true
	pm.turbulence_noise_strength = 0.55
	pm.turbulence_noise_scale = 2.4
	pm.scale_min = 0.35
	pm.scale_max = 1.3
	pm.color_ramp = Vfx._ramp([[0.0, Color(0.60, 0.58, 0.56, 1)], [0.6, Color(0.46, 0.45, 0.44, 0.9)], [1.0, Color(0.4, 0.4, 0.4, 0)]])
	p.process_material = pm
	var q := QuadMesh.new()
	q.size = Vector2(0.032, 0.032)
	var m := StandardMaterial3D.new()
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
	m.vertex_color_use_as_albedo = true
	m.albedo_texture = Vfx.soft_tex()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_PER_VERTEX
	q.material = m
	p.draw_pass_1 = q
	main.level_root.add_child(p)
	p.global_position = at + Vector3(0, 0.88, 0)
	p.emitting = true
	get_tree().create_timer(6.0, false).timeout.connect(p.queue_free)


## Where somebody's hand is right now.
static func hand_of(n: Node3D, side := "L") -> Vector3:
	var sk := ActorRig.skeleton_of(n)
	var i := ActorRig.find_bone(sk, "CC_Base_%s_Hand" % side) if sk else -1
	return sk.global_transform * sk.get_bone_global_pose(i).origin if i >= 0 else n.global_position + Vector3(0, 0.9, 0)


# ------------------------------------------------------------------ notes, scenes and the way out

func read_note(kicker: String, heading: String, body: String, then := Callable()) -> void:
	main.play_sfx_at(load("res://audio/sfx/paper_pickup.wav"), main.player.global_position + Vector3(0, 1.2, 0), -4.0)
	var r = preload("res://scripts/ui/note_reader.gd").new()
	r.kicker = kicker
	r.heading = heading
	r.body = body
	var layer := CanvasLayer.new()
	layer.layer = 40
	layer.process_mode = Node.PROCESS_MODE_ALWAYS
	layer.add_child(r)
	get_tree().root.add_child(layer)
	r.closed.connect(func() -> void:
		layer.queue_free()
		if then.is_valid() and is_instance_valid(main) and main.game_started:
			then.call())


## Plays a staged scene in the middle of play and hands control back. False if the player has left.
func scene(id: String, staging: Callable) -> bool:
	main.player.set_active(false)
	main.hud.visible = false
	await Game.fade_to(1.0, 0.35)
	var d: CineDirector = main._cine_start(id)
	staging.call(d)
	await main._play_cine(id, d)
	await Game.fade_to(1.0, 0.35)
	main._cine_finish()
	return main.game_started


func hand_back(at := Vector3.INF, look := Vector3.INF) -> void:
	var p: Node3D = main.player
	if at != Vector3.INF:
		p.global_position = at
		p.velocity = Vector3.ZERO
	if look != Vector3.INF:
		p.reset_view()
		main._face(p, look)
	main.hud.visible = true
	p.set_active(true)
	Game.fade_to(0.0, 0.6)


func wake_boss(track: String) -> void:
	var b: Node3D = main.marshal
	b.visible = true
	b.set("scripted", false)
	b.set_active(true)
	main.combat_music_started = true
	main._set_music_track(track, main.MARSHAL_MUSIC_PATH)
	announce()


## The end of the chapter: a last scene, then the next one begins.
func finish(id: String, staging: Callable, next: int) -> void:
	main._end_play()
	main.game_won = true
	Game.checkpoint = {}
	Game.save_progress(next)
	await Game.fade_to(1.0, 1.0)
	var d: CineDirector = main._cine_start(id)
	staging.call(d)
	await main._play_cine(id, d)
	await Game.fade_to(1.0, 1.2)
	main._cine_finish()
	Game.busy = false
	Game.start_chapter(next, true)
