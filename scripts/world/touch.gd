class_name Touch
extends Node
## Everything small that Eli can put a hand to: drawers, chests, doors, people's dogs, the range's
## slates. Each spot says where it is, what the prompt reads and what happens; the one he is looking
## straightest at, within reach, is offered.

var main: Node
var spots: Array = []
var focus: Dictionary = {}


## `at` is a Vector3 or a Node3D (then `off` is added in its space). `words` is text or a Callable
## that gives it; empty words mean not now.
func add(at, words, act: Callable, reach := 1.9, look := 0.80, off := Vector3.ZERO) -> Dictionary:
	var s := {"at": at, "words": words, "act": act, "reach": reach, "look": look, "off": off}
	spots.append(s)
	return s


func drop(s: Dictionary) -> void:
	spots.erase(s)
	if focus == s:
		focus = {}


func where(s: Dictionary) -> Vector3:
	if s.at is Vector3:
		return s.at
	if not is_instance_valid(s.at) or not (s.at as Node3D).is_inside_tree():
		return Vector3.INF
	return (s.at as Node3D).global_transform * (s.off as Vector3)


## [key, words] for the best of them, and remembers which.
func prompt() -> Array:
	focus = {}
	var p: Node3D = main.player
	if p.mount != null:
		return ["", ""]
	var cam: Camera3D = p.camera
	var eye := cam.global_position
	var best := -2.0
	var words := ""
	for s in spots:
		var at := where(s)
		if not at.is_finite() or Vector2(at.x - eye.x, at.z - eye.z).length() > float(s.reach) or absf(at.y - eye.y) > 2.2:
			continue
		var d := (at - eye).normalized().dot(-cam.global_basis.z)
		if d < float(s.look) or d <= best:
			continue
		var w: String = s.words.call() if s.words is Callable else s.words
		if w == "":
			continue
		best = d
		words = w
		focus = s
	return ["E", words] if words != "" else ["", ""]


func interact() -> void:
	if not focus.is_empty():
		(focus.act as Callable).call()
