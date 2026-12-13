extends Node
## Free-camera stills of a level. Run muted:
##   Godot --audio-driver Dummy --path . res://tools/capture_shots.tscn -- <out_dir> <chapter> "px,py,pz>lx,ly,lz" ...
var out := ""
var shots := []
var t := 0.0
var idx := 0
var cam: Camera3D
var next_t := 3.0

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
		shots.append([Vector3(p[0], p[1], p[2]), Vector3(l[0], l[1], l[2])])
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
		next_t = t + 1.0
		_place()
		return
	if t >= next_t:
		_snap("%s/shot_%02d.jpg" % [out, idx])
		idx += 1
		if idx >= shots.size():
			get_tree().quit()
			return
		_place()
		next_t = t + 1.2

func _place() -> void:
	cam.global_position = shots[idx][0]
	cam.look_at(shots[idx][1], Vector3.UP)

func _snap(path: String) -> void:
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_jpg(path, 0.88)
	print("CAP ", path.get_file())
