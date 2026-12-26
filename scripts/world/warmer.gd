class_name Warmer
extends Node
## Reads the people of the frontier off the disk while nothing is happening, and keeps them, so nobody's
## first step out of a door stops the game for a third of a second.

var _want: Array[String] = []
var _on := ""
var _held: Array = []


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	for id in Folk.PEOPLE:
		_want.append("res://assets/models/actors/%s.glb" % Folk.PEOPLE[id][1])
	for w in ["teague", "hollow", "loomis_cal", "loomis_roy", "kate", "ketteridge", "boone"]:
		_want.append("res://assets/models/actors/%s.glb" % w)


func _process(_delta: float) -> void:
	if _on == "":
		if _want.is_empty():
			set_process(false)
			return
		_on = _want.pop_front()
		if not ResourceLoader.exists(_on) or ResourceLoader.load_threaded_request(_on) != OK:
			_on = ""
		return
	match ResourceLoader.load_threaded_get_status(_on):
		ResourceLoader.THREAD_LOAD_LOADED:
			_held.append(ResourceLoader.load_threaded_get(_on))
			_on = ""
		ResourceLoader.THREAD_LOAD_FAILED, ResourceLoader.THREAD_LOAD_INVALID_RESOURCE:
			_on = ""
