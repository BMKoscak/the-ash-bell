class_name Epilogue
extends RefCounted
## The morning after. One rider leaves Red Hollow, and the chapel bell moves.

static func dawn(m: Node) -> void:
	var env: Environment = m.world_environment.environment
	env.fog_light_color = Color(0.80, 0.62, 0.52)
	env.fog_density = 0.0032
	env.volumetric_fog_density = 0.010
	env.background_energy_multiplier = 0.55
	env.ambient_light_energy = 0.42
	m.sun_light.light_color = Color(1.0, 0.70, 0.46)
	m.sun_light.light_energy = 1.0
	# The same sun as the sunset he rode in under, on the other side of the town.
	env.sky_rotation.y += PI
	m.sun_light.rotate_y(PI)
	Winter.settle(0.72)


static func run(m: Node) -> void:
	m.hud.visible = false
	m.marshal.visible = false
	m.marshal.set_active(false)
	if m.horse:
		m.horse.visible = false
		m.horse.process_mode = Node.PROCESS_MODE_DISABLED
	m._set_ambience_track(m.TOWN_AMBIENCE_PATH)
	var rider := _rider(m)
	var from := 2.0
	var feet := func(z: float) -> void:
		rider.global_position = m._ground_at(Vector3(0.7, 0, z))
	feet.call(from)
	var d: CineDirector = m._cine_start("last_morning")
	var b: Vector3 = m.bell_position
	d.shot(7.0, Vector3(-3.4, 2.4, -22.0), Vector3(0.4, 1.8, 6.0), Vector3(-2.6, 2.2, -17.0), Vector3(0.6, 1.9, 12.0), 46.0, 42.0)
	d.shot(8.0, [rider, Vector3(1.5, 1.5, -5.4)], [rider, Vector3(0, 2.0, 6.0)], [rider, Vector3(1.1, 1.9, -6.6)], [rider, Vector3(0, 2.0, 6.0)], 40.0, 38.0)
	d.shot(7.0, [rider, Vector3(-6.5, 0.7, 3.0)], [rider, Vector3(0, 1.6, 0.4)], [rider, Vector3(-6.0, 0.8, 0.6)], [rider, Vector3(0, 1.6, 0.0)], 36.0, 34.0)
	# Over the rooftops after him; then in at the belfry, where nobody is standing.
	d.shot(6.0, Vector3(-3.6, 11.6, -36.0), Vector3(0.5, 6.4, -14.0), Vector3(-3.3, 11.2, -34.6), Vector3(0.5, 6.0, -12.0), 48.0, 40.0)
	d.shot(9.0, b + Vector3(0.9, 11.1, -4.6), b + Vector3(0.1, 10.25, 0), b + Vector3(0.55, 10.9, -3.7), b + Vector3(0.12, 10.2, 0), 44.0, 38.0)
	# He is most of the way to the edge of the street by the time the last shot begins.
	var go := m.create_tween()
	go.tween_method(feet, 2.0, 24.0, 22.0)
	d.beat(22.0, func() -> void:
		var on := m.create_tween()
		on.tween_method(feet, 24.0, 32.0, 7.6)
		on.tween_callback(func() -> void: _halt(rider)))
	d.beat(29.6, func() -> void:
		if m.ash_bell_node:
			m.ash_bell_node.shove(2.3))
	await m._play_cine("last_morning", d)
	await Game.fade_to(1.0, 0.05)
	m._set_ambience_track("")
	m._cine_finish()
	m.player.gun_root.visible = false
	await m.get_tree().create_timer(2.2).timeout
	var roll := CreditsRoll.new()
	roll.ending = "dawn"
	m.canvas.add_child(roll)
	Game.fade_to(0.0, 1.2)
	await roll.finished
	Game.busy = false
	Game.goto_main_menu()


static func _halt(r: Node3D) -> void:
	for ap in r.find_children("*", "AnimationPlayer", true, false):
		if ap.has_animation("Skeleton|1 Ilde"):
			ap.play("Skeleton|1 Ilde", 0.5)


## Seen from behind and a long way off, which is the only way anybody ever saw him.
static func _rider(m: Node) -> Node3D:
	return build_rider(m.level_root)


static func build_rider(under: Node, file := "res://assets/models/actors/eli.glb", his_own := true) -> Node3D:
	var root := Node3D.new()
	root.name = "Rider"
	root.set_meta("no_auto_collide", true)
	under.add_child(root)
	root.rotation.y = 0.0
	var h := Horse.MODEL.instantiate() as Node3D
	h.scale = Vector3.ONE * 0.12        # what RiderPose is measured for
	root.add_child(h)
	if his_own:
		HorseGear.dress(h)
	for ap in h.find_children("*", "AnimationPlayer", true, false):
		for a in ap.get_animation_list():
			if "Walk" in a and not "Back" in a:
				ap.get_animation(a).loop_mode = Animation.LOOP_LINEAR
				ap.play(a)
				ap.speed_scale = 0.8
				break
	var man := ActorRig.load_character(file, 1.80)
	man.name = "Body"
	root.add_child(man)
	ActorRig.retarget_cached("res://assets/anim/ual1.glb", "Idle", man, file, "ual_idle")
	var ap := ActorRig.player_of(man)
	if ap and ap.has_animation("ual_idle"):
		ap.get_animation("ual_idle").loop_mode = Animation.LOOP_LINEAR
		ap.play("ual_idle")
	var seat := RiderPose.new()
	seat.name = "In the saddle"
	ActorRig.skeleton_of(man).add_child(seat)
	seat.setup(root, ActorRig.skeleton_of(h))
	return root
