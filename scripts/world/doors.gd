class_name Doors
extends Node
## The street doors of the rooms that can be entered: hung on their hinges, opened and shut by hand,
## shouldered open by the dead, and pushed by the living.

## Room: [x, z, turn about Y so the leaf's own +Z looks out to the street, width, leaves, leaf]
const HUNG := {
	"general_store": [[0.0, 5.0, 0.0, 1.6, 2, "door_glazed"]],
	"sheriff": [[-0.72, 4.5, 0.0, 1.3, 1, "door_panel"]],
	"hotel": [[0.0, 5.5, 0.0, 1.6, 2, "door_glazed"]],
	"gunsmith": [[-2.18, 4.3, 0.0, 1.3, 1, "door_glazed"]],
	"depot": [[3.5, 2.1, PI * 0.5, 1.6, 2, "door_panel"], [-3.5, 2.1, -PI * 0.5, 1.4, 2, "door_panel"]],
}
const WIDE := 1.78              # radians, folded back against the inside wall
const HEIGHT := {"door_glazed": 2.42, "door_panel": 2.42}

var main: Node
var doors: Array = []


func setup(m: Node) -> void:
	main = m
	name = "Doors"
	m.add_child(self)
	for r in m.rooms:
		for d in HUNG.get(r.id, []):
			_hang(r, d)


func _hang(room: Node3D, d: Array) -> void:
	var frame := Node3D.new()
	frame.name = "Doorway"
	frame.position = Vector3(d[0], Interiors.FLOOR + 0.005, d[1])
	frame.rotation.y = d[2]
	room.add_child(frame)
	var door := {"frame": frame, "leaves": [], "open": 0.0, "goal": 0.0, "speed": 0.0, "hurry": false, "shut_at": 0.0}
	var n: int = d[4]
	var w: float = d[3] / n
	for i in n:
		var left := i == 0
		var hinge := Node3D.new()
		hinge.name = "Hinge"
		hinge.position = Vector3((-0.5 if left else 0.5) * float(d[3]), 0, -0.12)
		frame.add_child(hinge)
		var leaf := PropKit.make(d[5], Lootables.KIT)
		leaf.remove_meta("kit")
		leaf.set_meta("no_auto_collide", true)
		# The kit's leaf runs from its hinge along +X; the right-hand one is the same leaf turned about.
		leaf.scale = Vector3((w - 0.004) / 0.776, 2.345 / float(HEIGHT[d[5]]), 1.0)
		if not left:
			leaf.rotation.y = PI
		hinge.add_child(leaf)
		var body := AnimatableBody3D.new()
		body.name = "Door wood"
		body.sync_to_physics = false
		body.collision_layer = 1
		body.set_meta("no_auto_collide", true)
		var cs := CollisionShape3D.new()
		var b := BoxShape3D.new()
		b.size = Vector3(w - 0.02, 2.34, 0.05)
		cs.shape = b
		cs.position = Vector3(w * (0.5 if left else -0.5), 1.17, 0)
		body.add_child(cs)
		hinge.add_child(body)
		door.leaves.append({"hinge": hinge, "side": 1.0 if left else -1.0, "shape": cs})
	doors.append(door)
	door.spot = main.touch.add(frame, _words.bind(door), _use.bind(door), 2.0, 0.80, Vector3(0, 1.05, -0.12))


func _words(d: Dictionary) -> String:
	if absf(d.open - d.goal) > 0.15:
		return ""
	if d.goal > 0.5:
		# Standing in the doorway he can't shut it on himself.
		var q: Vector3 = (d.frame as Node3D).to_local(main.player.global_position)
		return "Shut the door" if absf(q.z + 0.12) > 0.6 else ""
	return "Open the door"


func _use(d: Dictionary) -> void:
	var open: bool = d.goal < 0.5
	main.player.hero.reach(main.touch.where(d.spot), "push" if open else "pull")
	await get_tree().create_timer(0.14).timeout
	swing(d, open)


func swing(d: Dictionary, open: bool, hurry := false) -> void:
	if (d.goal > 0.5) == open:
		return
	d.goal = 1.0 if open else 0.0
	d.hurry = hurry
	var at: Vector3 = d.frame.global_position + Vector3(0, 1.1, 0)
	main.lootables.sound("door_burst" if hurry else "door_open" if open else "door_shut", at, 0.0 if hurry else -3.0)


func _process(delta: float) -> void:
	for d in doors:
		var f: Node3D = d.frame
		if f.global_position.distance_to(main.player.global_position) > 60.0:
			continue
		# The dead don't knock, and people let themselves in.
		if d.goal < 0.5:
			for g in ["enemy", "folk"]:
				for n in get_tree().get_nodes_in_group(g):
					if not (n is Node3D) or not n.visible or n.get("dead") == true or (g == "enemy" and n.get("active") != true):
						continue
					var q := f.to_local((n as Node3D).global_position)
					if absf(q.x) < 1.1 and absf(q.z) < 1.25 and absf(q.y) < 1.5:
						swing(d, true, g == "enemy")
		if absf(d.open - d.goal) < 0.001 and absf(d.speed) < 0.01:
			continue
		var pull := 130.0 if d.hurry else 26.0
		d.speed += ((d.goal - d.open) * pull - d.speed * (13.0 if d.hurry else 8.2)) * minf(delta, 0.03)
		d.open += d.speed * minf(delta, 0.03)
		if d.open < 0.0:
			d.open = 0.0
			d.speed = 0.0
		for l in d.leaves:
			l.hinge.rotation.y = d.open * WIDE * l.side
			# While it swings it pushes nobody through a wall.
			l.shape.disabled = absf(d.open - d.goal) > 0.06
