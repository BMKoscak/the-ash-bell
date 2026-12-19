class_name CandleFlame
extends RefCounted
## A flame for candles, braziers and lanterns: a shader quad plus a few rising embers.

static var _shader: Shader

static func make(height := 0.075, embers := true) -> Node3D:
	if _shader == null:
		_shader = load("res://shaders/candle_flame.gdshader")
	var root := Node3D.new()
	root.name = "Flame"
	var q := MeshInstance3D.new()
	var qm := QuadMesh.new()
	qm.size = Vector2(height * 0.55, height)
	q.mesh = qm
	var mat := ShaderMaterial.new()
	mat.shader = _shader
	mat.set_shader_parameter("seed", randf() * 10.0)
	q.material_override = mat
	q.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	q.position.y = height * 0.38
	root.add_child(q)
	if embers:
		var p := GPUParticles3D.new()
		p.amount = 3
		p.lifetime = 1.6
		p.randomness = 0.6
		var pm := ParticleProcessMaterial.new()
		pm.direction = Vector3(0, 1, 0)
		pm.spread = 12.0
		pm.initial_velocity_min = 0.04
		pm.initial_velocity_max = 0.12
		pm.gravity = Vector3(0, 0.02, 0)
		pm.scale_min = 0.4
		pm.scale_max = 1.0
		pm.turbulence_enabled = true
		pm.turbulence_noise_strength = 0.4
		p.process_material = pm
		var dot := QuadMesh.new()
		dot.size = Vector2(0.006, 0.006)
		var dm := StandardMaterial3D.new()
		dm.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		dm.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
		dm.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
		dm.albedo_color = Color(1.0, 0.55, 0.2)
		dot.material = dm
		p.draw_pass_1 = dot
		p.position.y = height * 0.8
		root.add_child(p)
	return root
