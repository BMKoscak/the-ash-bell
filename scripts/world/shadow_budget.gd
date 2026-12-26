class_name ShadowBudget
extends Node
## A dozen lamps, fires and arc beams all redrawing their shadows is what slows a street fight down
## most. Only the few nearest the camera (counting how far each one reaches) throw shadows at a
## time; the others fade theirs out over half a second, far enough away that nobody sees it go.

## How many at once, by graphics quality.
const MOST := [0, 2, 4, 8]

var _lamps: Array = []     # {light, want}
var _t := 0.0


static func apply(main: Node, root: Node) -> void:
	var b := ShadowBudget.new()
	b.name = "ShadowBudget"
	for l in root.find_children("*", "Light3D", true, false):
		if not l is DirectionalLight3D and (l as Light3D).shadow_enabled:
			b._lamps.append({"light": l, "want": true})
	main.add_child(b)
	b._choose()
	for s in b._lamps:
		s.light.shadow_enabled = s.want
		s.light.shadow_opacity = 1.0 if s.want else 0.0


func _choose() -> void:
	var cam := get_viewport().get_camera_3d()
	if cam == null:
		return
	var at := cam.global_position
	var ahead := -cam.global_basis.z
	var near := []
	for i in range(_lamps.size() - 1, -1, -1):
		var l = _lamps[i].light
		if not is_instance_valid(l):
			_lamps.remove_at(i)
			continue
		var lamp := l as Light3D
		_lamps[i].want = false
		if not lamp.is_visible_in_tree() or lamp.light_energy <= 0.01:
			continue
		var d := lamp.global_position - at
		var reach: float = lamp.omni_range if lamp is OmniLight3D else lamp.spot_range
		var score := d.length() - reach * 0.5
		if d.dot(ahead) < -reach:
			score += 14.0                              # wholly behind him
		if lamp.shadow_enabled:
			score -= 2.0                               # the ones already lit up keep their place
		if lamp.distance_fade_enabled and d.length() > lamp.distance_fade_shadow + lamp.distance_fade_length:
			continue
		near.append([score, _lamps[i]])
	near.sort_custom(func(a, b): return a[0] < b[0])
	var most: int = MOST[clampi(int(Settings.data.get("quality", 2)), 0, 3)]
	for i in mini(most, near.size()):
		near[i][1].want = true


func _process(delta: float) -> void:
	_t -= delta
	if _t <= 0.0:
		_t = 0.25
		_choose()
	for s in _lamps:
		var l = s.light
		if not is_instance_valid(l):
			continue
		if s.want:
			if not l.shadow_enabled:
				l.shadow_enabled = true
			if l.shadow_opacity < 1.0:
				l.shadow_opacity = minf(1.0, l.shadow_opacity + delta * 2.0)
		elif l.shadow_enabled:
			l.shadow_opacity = maxf(0.0, l.shadow_opacity - delta * 2.0)
			if l.shadow_opacity <= 0.0:
				l.shadow_enabled = false
