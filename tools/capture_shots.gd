extends Node
## Free-camera stills of a level. Run muted:
##   Godot --audio-driver Dummy --path . res://tools/capture_shots.tscn -- <out_dir> <chapter> "px,py,pz>lx,ly,lz" ...
var out := ""
var shots := []
var t := 0.0
var idx := 0
var cam: Camera3D
var next_t := 3.0
var busy := false

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	var a := OS.get_cmdline_user_args()
	out = a[0]
	Game.chapter_to_load = int(a[1])
	Game.play_intro = false
	for s in a.slice(2):
		var parts: PackedStringArray = s.split(">")
		var p := parts[0].split_floats(",")
		var l := parts[1].split_floats(",")
		# Optional: ">fx;fx" (kind|x,y,z|nx,ny,nz or ash|x,y,z) and ">wait" seconds before the still.
		shots.append([Vector3(p[0], p[1], p[2]), Vector3(l[0], l[1], l[2]), parts[2] if parts.size() > 2 else "", float(parts[3]) if parts.size() > 3 else 1.2])
	DisplayServer.window_set_size(Vector2i(1920, 1080))
	_go.call_deferred()

func _go() -> void:
	var root := get_tree().root
	get_tree().current_scene = null
	get_parent().remove_child(self)
	root.add_child(self)
	get_tree().change_scene_to_file("res://main.tscn")

func _process(d: float) -> void:
	t += d
	var m := get_tree().current_scene
	if m == null or not m.get("game_started"):
		return
	if cam == null:
		for e in get_tree().get_nodes_in_group("enemy"):
			e.set_process(false); e.set_physics_process(false)
		var hud = m.get("hud")
		if hud: hud.visible = false
		var p = m.get("player")
		if p: p.process_mode = Node.PROCESS_MODE_DISABLED; p.hero.visible = false
		if OS.has_environment("BOSS_DEBUG"):
			var b = m.get("marshal")
			for mi in b.find_children("*", "MeshInstance3D", true, false):
				var om = mi.get_surface_override_material(0) if mi.mesh and mi.mesh.get_surface_count() > 0 else null
				print("MESH ", mi.name, " vis=", mi.visible, " over=", om.get_class() if om else "-", " alb=", om.albedo_color if om is BaseMaterial3D else "", " tex=", om.albedo_texture != null if om is BaseMaterial3D else "", " emis=", om.emission_enabled if om is BaseMaterial3D else "", " ovl=", mi.material_overlay.shader.resource_path if mi.material_overlay is ShaderMaterial else "-", " mo=", mi.material_override.get_class() if mi.material_override else "-")
		if OS.has_environment("NO_OVERLAY"):
			for mi in m.get("marshal").find_children("*", "MeshInstance3D", true, false):
				mi.material_overlay = null
		if OS.has_environment("NO_LIGHTS"):
			for l in m.get("marshal").find_children("*", "Light3D", true, false):
				l.visible = false
		cam = Camera3D.new()
		cam.fov = 60.0
		m.add_child(cam)
		cam.make_current()
		next_t = t + float(shots[0][3])
		_place()
		return
	if t >= next_t and not busy:
		busy = true
		await _snap("%s/shot_%02d.jpg" % [out, idx])
		idx += 1
		if idx >= shots.size():
			get_tree().quit()
			return
		_place()
		next_t = t + float(shots[idx][3])
		busy = false

func _place() -> void:
	var cp: Vector3 = shots[idx][0]
	var l: Vector3 = shots[idx][1]
	if OS.has_environment("CAP_REL"):
		# Heights given above the ground under each point.
		cp.y += Realism.height_at(cp.x, cp.z)
		l.y += Realism.height_at(l.x, l.z)
	cam.global_position = cp
	cam.look_at(l, Vector3.UP)
	var fx: String = shots[idx][2]
	if fx == "":
		return
	await get_tree().create_timer(0.6).timeout
	for e in fx.split(";"):
		var f := e.split("|")
		var p := f[1].split_floats(",")
		if f[0] == "ash":
			Vfx.ash_burst(get_tree().current_scene, Vector3(p[0], p[1], p[2]), 1.0)
		else:
			var n := f[2].split_floats(",")
			Vfx.impact(get_tree().current_scene, Vector3(p[0], p[1], p[2]), Vector3(n[0], n[1], n[2]), f[0])

func _snap(path: String) -> void:
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_jpg(path, 0.88)
	print("CAP ", path.get_file())
