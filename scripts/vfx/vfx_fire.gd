extends GPUParticles3D
## The root of a Vfx.fire(): its child layers (core, smoke, heat haze) follow `emitting`.

func _process(_delta: float) -> void:
	for c in get_children():
		if c is GPUParticles3D:
			if (c as GPUParticles3D).emitting != emitting:
				(c as GPUParticles3D).emitting = emitting
		elif c is MeshInstance3D:
			(c as MeshInstance3D).visible = emitting
