extends GPUParticles3D
## The root of a Vfx.fire(): its child layers (core, smoke, heat haze) follow `emitting`
## immediately on enter and whenever toggled, without polling every frame.

var _last_emit := true


func _ready() -> void:
	_sync_children()


func _process(_delta: float) -> void:
	if emitting != _last_emit:
		_sync_children()


func _sync_children() -> void:
	_last_emit = emitting
	for c in get_children():
		if c is GPUParticles3D:
			(c as GPUParticles3D).emitting = emitting
		elif c is MeshInstance3D:
			(c as MeshInstance3D).visible = emitting and int(Settings.data.get("quality", 2)) >= 2
