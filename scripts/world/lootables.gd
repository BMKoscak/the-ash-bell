class_name Lootables
extends Node
## Furniture that opens: drawers, lids, doors and flaps with a hand on them, what lies inside, and the
## locks that keep some of it shut. Every find is taken once and stays taken in the save.

const KIT := "res://assets/models/town/lootables.glb"
const KEEPS := "res://assets/models/hero/keepsakes.glb"

## Moving parts: [names, axis ("x","y","z" turns, "+z","-z" slides), amount, words, seconds, sound]
const PARTS := {
	"strongbox": [[["Lid"], "x", -1.75, "strongbox", 0.8, "lid"]],
	"safe": [[["Door"], "y", -1.95, "safe", 1.1, "iron"]],
	"dresser": [[["Drawer1"], "+z", 0.27, "drawer", 0.5, "drawer"], [["Drawer2"], "+z", 0.27, "drawer", 0.5, "drawer"], [["Drawer3"], "+z", 0.27, "drawer", 0.5, "drawer"]],
	"clerk_desk": [[["Drawer1"], "-z", 0.29, "drawer", 0.5, "drawer"], [["Drawer2"], "-z", 0.29, "drawer", 0.5, "drawer"], [["Drawer3"], "-z", 0.29, "drawer", 0.5, "drawer"],
		[["Drawer4"], "-z", 0.29, "drawer", 0.5, "drawer"], [["Drawer5"], "-z", 0.29, "drawer", 0.5, "drawer"], [["Drawer6"], "-z", 0.29, "drawer", 0.5, "drawer"]],
	"cupboard": [[["DoorL", "DoorR"], "y", -1.75, "cupboard", 0.7, "door"]],
	"wardrobe": [[["DoorL", "DoorR"], "y", -1.75, "wardrobe", 0.8, "door"]],
	"trunk": [[["Lid"], "x", -1.65, "trunk", 0.8, "lid"]],
	"cash_register": [[["Drawer"], "+z", 0.20, "till", 0.25, "till"]],
	"stove": [[["Door"], "y", -1.9, "stove", 0.5, "iron"]],
	"satchel": [[["Flap"], "x", -2.3, "satchel", 0.4, "cloth"]],
	"coat_heap": [[["Flap"], "z", 1.5, "coat", 0.5, "cloth"]],
}
const SFX := {
	"drawer": ["loot_drawer", "loot_drawer_shut"], "lid": ["loot_lid", "loot_lid_shut"], "door": ["loot_cupboard", "loot_cupboard_shut"],
	"iron": ["loot_iron_door", "loot_iron_door"], "till": ["loot_till", "loot_drawer_shut"], "cloth": ["loot_cloth", "loot_cloth"],
}
const KEYS := {"key_store": "the storekeeper's key", "key_wren": "Wren's little brass key"}
const NOISE := 45.0              # how far a shot-off lock is heard by the dead

var main: Node


func setup(m: Node) -> void:
	main = m
	name = "Lootables"
	m.add_child(self)
	for r in m.rooms:
		LootPlaces.furnish(self, r, m.chapter)
	LootPlaces.wild(self, m.chapter)


## Puts a piece down. `finds` has one list per moving part; a find is [kind, value, ...]:
## ["cartridges", n], ["tonic"], ["silver", n], ["salt"|"powder"|"slug", n], ["key", id],
## ["paper", title, text], ["keep", piece]. `lock`: {"key": id} or {"dial": [14, 6, 31]}.
func put(parent: Node3D, piece: String, pos: Vector3, yaw: float, id: String, finds := [], lock := {}) -> Node3D:
	var n := PropKit.place(parent, piece, pos, yaw, KIT)
	n.remove_meta("kit")         # its parts move: nothing may join them
	var box := {"node": n, "piece": piece, "id": id, "lock": lock, "shut": not lock.is_empty() and not Journal.has("open_" + id)}
	var pad := _part(n, "Padlock")
	if pad:
		pad.visible = lock.has("key") and box.shut
		if pad.visible:
			_shootable(box, pad)
	var defs: Array = PARTS[piece]
	for i in defs.size():
		var d: Array = defs[i]
		var joints := []
		for w in d[0]:
			var j := _part(n, w)
			if j:
				joints.append(j)
				for mi in j.find_children("*", "MeshInstance3D", true, false):
					mi.set_meta("no_auto_collide", true)
		var p := {"box": box, "def": d, "joints": joints, "rest": joints.map(func(j): return j.transform), "open": false, "moving": false, "in": []}
		_fill(p, n, i, finds[i] if i < finds.size() else [])
		# Fixed where the handle is when shut, so the prompt doesn't swing away with the door.
		var hold: Vector3 = n.global_transform.affine_inverse() * ((joints[0] as Node3D).global_transform * _handle(piece, d))
		p.spot = main.touch.add(n, _words.bind(p), _use.bind(p), 1.75, 0.86, hold)
	return n


func _part(n: Node3D, called: String) -> Node3D:
	for c in n.find_children("*", "Node3D", true, false):
		var s := String(c.name)
		if s == called or (s.begins_with(called) and s.trim_prefix(called)[0] in ["_", "."] and not s.contains("mesh")):
			return c
	return null


## Where the hand goes and the eye looks, in the first joint's own space.
func _handle(piece: String, d: Array) -> Vector3:
	match piece:
		"strongbox": return Vector3(0, 0.02, 0.40)
		"trunk": return Vector3(0, 0.05, 0.46)
		"safe": return Vector3(0.30, 0.0, 0.04)
		"cupboard", "wardrobe": return Vector3(0.45, 1.0 if piece == "wardrobe" else 0.8, 0.04)
		"stove": return Vector3(0.20, 0.0, 0.03)
		"satchel": return Vector3(0, 0.0, 0.10)
		"coat_heap": return Vector3(0.20, 0.05, 0.0)
	return Vector3(0, 0, -0.03 if d[1] == "-z" else 0.03)


func _fill(p: Dictionary, n: Node3D, i: int, list: Array) -> void:
	var slots := []
	for c in (p.joints[0] as Node3D).find_children("Slot*", "Node3D", true, false):
		slots.append(c)
	if slots.is_empty():
		for c in n.find_children("Slot*", "Node3D", false, false):
			slots.append(c)
	for k in list.size():
		var id := "loot_%s_%d_%d" % [p.box.id, i, k]
		if Journal.has(id):
			continue
		var f: Array = list[k]
		var look := _picture(f)
		var slot: Node3D = slots[k % slots.size()] if not slots.is_empty() else n
		slot.add_child(look)
		look.rotation.y = float(hash(id) % 100) / 100.0 - 0.5
		if k >= slots.size() and not slots.is_empty():
			look.position += Vector3(0.05, 0.0, 0.04)
		look.visible = p.box.piece in ["coat_heap"]
		p.in.append({"id": id, "find": f, "node": look})


static func _picture(f: Array) -> Node3D:
	var n: Node3D
	match f[0]:
		"cartridges", "salt", "powder", "slug":
			n = PropKit.make("cartridge_box", PropKit.COMBAT)
		"tonic":
			n = PropKit.make("tonic_bottle", PropKit.COMBAT)
			n.rotation.z = PI * 0.5
			var lay := Node3D.new()
			lay.add_child(n)
			n.position = Vector3(0.10, 0.045, 0)
			return lay
		"silver":
			n = PropKit.make("coins_heap" if int(f[1]) > 3 else "coins_few", KIT)
		"key":
			n = PropKit.make("key_brass" if f[1] == "key_wren" else "key_iron", KIT)
		"paper":
			n = PropKit.make("letters", KIT)
		"keep":
			n = PropKit.make(f[1], KEEPS)
		_:
			n = Node3D.new()
	return n


static func label(f: Array) -> String:
	match f[0]:
		"cartridges": return "%d cartridges" % f[1]
		"slug": return "%d silver rounds" % f[1]
		"salt": return "%d salt rounds" % f[1]
		"powder": return "%d powderheads" % f[1]
		"tonic": return "the bottle of bitters"
		"silver": return "%d silver" % f[1]
		"key": return KEYS.get(f[1], "the key")
		"paper": return "the letter"
		"keep": return Examine.THINGS[f[1]].name
	return "it"


func _words(p: Dictionary) -> String:
	if p.moving or is_instance_valid(main.player.study):
		return ""
	var d: Array = p.def
	if p.box.shut:
		if p.box.lock.has("dial"):
			return "Try the dial"
		return "Unlock the " + d[3] if Journal.has(p.box.lock.key) else "Locked. A key, or a bullet"
	if not p.open:
		return ("Search the " if d[3] in ["coat", "satchel"] else "Open the ") + d[3]
	if not p.in.is_empty():
		var f: Array = p.in[0].find
		return ("Look at " if f[0] == "keep" else "Read " if f[0] == "paper" else "Take ") + label(f)
	return "Shut the " + d[3] if not d[3] in ["coat", "satchel"] else ""


func _use(p: Dictionary) -> void:
	if p.moving:
		return
	var box: Dictionary = p.box
	var at: Vector3 = main.touch.where(p.spot)
	if box.shut:
		if box.lock.has("dial"):
			SafeDial.begin(main, box, _part(box.node, "Dial"), _unlock.bind(box))
		elif Journal.has(box.lock.key):
			main.player.hero.reach(at, "take")
			sound("lock_key", at)
			await get_tree().create_timer(0.55).timeout
			_unlock(box)
		else:
			main.player.hero.reach(at, "push")
			sound("lock_rattle", at)
			_wake(at, 7.0)
		return
	if not p.open:
		move(p, true)
	elif not p.in.is_empty():
		_take(p)
	else:
		move(p, false)


func move(p: Dictionary, open: bool) -> void:
	var d: Array = p.def
	p.moving = true
	main.player.hero.reach(main.touch.where(p.spot), "pull" if open else "push")
	await get_tree().create_timer(0.16).timeout
	if not is_instance_valid(p.joints[0]):
		return
	sound(SFX[d[5]][0 if open else 1], (p.joints[0] as Node3D).global_position)
	for f in p.in:
		f.node.visible = true
	var tw := create_tween().set_parallel()
	for i in p.joints.size():
		var rest: Transform3D = p.rest[i]
		var goal := rest
		if d[1] == "+z" or d[1] == "-z":
			goal = rest.translated_local(Vector3(0, 0, d[2] * (1.0 if d[1] == "+z" else -1.0)))
		else:
			var axis: Vector3 = {"x": Vector3.RIGHT, "y": Vector3.UP, "z": Vector3.BACK}[d[1]]
			goal = rest * Transform3D(Basis(axis, d[2] * (-1.0 if i == 1 else 1.0)), Vector3.ZERO)
		var from: Transform3D = (p.joints[i] as Node3D).transform
		var to := goal if open else rest
		var j: Node3D = p.joints[i]
		tw.tween_method(func(k: float) -> void: j.transform = from.interpolate_with(to, k), 0.0, 1.0, d[4] * (1.0 + 0.12 * i)) \
			.set_trans(Tween.TRANS_BACK if open and d[1].length() == 1 else Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT if open else Tween.EASE_IN)
	var flag := _part(p.box.node, "Flag") if p.box.piece == "cash_register" else null
	if flag:
		tw.tween_property(flag, "rotation:x", -0.5 if open else 0.0, 0.2)
	await tw.finished
	p.open = open
	p.moving = false
	if open and p.in.is_empty() and not Journal.has("dust_" + p.box.id):
		main.hud.show_message(["Nothing but dust.", "Empty. Somebody was here first.", "Mouse droppings and a button."][hash(p.box.id) % 3], 1.8)


func _take(p: Dictionary) -> void:
	var f: Dictionary = p.in[0]
	if f.find[0] == "keep":
		Examine.begin(main, f.find[1], f.node, func() -> void:
			p.in.erase(f)
			Journal.collect(f.id)
			if is_instance_valid(f.node):
				f.node.queue_free())
		return
	if f.find[0] == "tonic" and main.player.tonics >= main.player.tonics_most():
		main.hud.show_message("Eli can't carry another bottle.", 2.0)
		return
	p.in.erase(f)
	Journal.collect(f.id)
	main.player.hero.take(f.node)
	f.node.queue_free()
	p.moving = true
	give(f.find, main.touch.where(p.spot))
	await get_tree().create_timer(0.3).timeout
	p.moving = false


func give(f: Array, at: Vector3) -> void:
	var said := "%s." % label(f).capitalize()
	match f[0]:
		"cartridges": said = "%d rounds." % main.player.find_cartridges(f[1])
		"tonic": main.player.add_tonic(1)
		"silver":
			Journal.add_silver(f[1])
			sound("coins", at)
		"slug": Cartridges.add("silver", f[1])
		"salt", "powder": Cartridges.add(f[0], f[1])
		"key":
			Journal.collect(f[1])
			sound("coins", at, -10.0, 1.4)
		"paper":
			sound("paper_pickup", at)
			read(f[1], f[2])
			return
	if f[0] in ["cartridges", "salt", "powder", "slug"]:
		main.play_sfx_at(main.AMMO_PICKUP_SFX, at, -4.0)
	main.hud.show_message(said[0].to_upper() + said.substr(1), 2.0)


func _unlock(box: Dictionary) -> void:
	box.shut = false
	Journal.collect("open_" + box.id)
	var pad := _part(box.node, "Padlock")
	if pad and pad.visible:
		pad.visible = false
		_fly(pad, Vector3.UP * 0.4)
		for c in pad.get_children():
			if c is StaticBody3D:
				c.queue_free()


## A bullet takes the lock off, and every dead man in the street hears it.
func _shootable(box: Dictionary, pad: Node3D) -> void:
	var b := StaticBody3D.new()
	b.name = "Padlock metal"
	b.add_to_group("shootable")
	var cs := CollisionShape3D.new()
	var s := BoxShape3D.new()
	s.size = Vector3(0.14, 0.16, 0.12)
	cs.shape = s
	b.add_child(cs)
	pad.add_child(b)
	b.set_meta("on_shot", func(at: Vector3) -> void:
		if not box.shut:
			return
		box.shut = false
		Journal.collect("open_" + box.id)
		pad.visible = false
		_fly(pad, (pad.global_position - main.player.global_position).normalized() * 2.0 + Vector3.UP * 2.5)
		sound("lock_shot", at, 0.0)
		_wake(at, NOISE)
		b.queue_free())


func _fly(pad: Node3D, v: Vector3) -> void:
	var r := RigidBody3D.new()
	r.collision_layer = 0
	r.mass = 0.4
	var cs := CollisionShape3D.new()
	var s := BoxShape3D.new()
	s.size = Vector3(0.07, 0.09, 0.03)
	cs.shape = s
	r.add_child(cs)
	main.add_child(r)
	r.global_position = pad.global_position + Vector3(0, 0, 0.0)
	r.add_child(PropKit.make("padlock", KIT))
	r.linear_velocity = v
	r.angular_velocity = Vector3(randf_range(-9, 9), randf_range(-9, 9), randf_range(-9, 9))
	get_tree().create_timer(12.0).timeout.connect(r.queue_free)


func _wake(at: Vector3, far: float) -> void:
	for e in get_tree().get_nodes_in_group("enemy"):
		if e is Node3D and e.visible and not e.get("dead") and not e.get("active") and not e.has_meta("rising") and e.global_position.distance_to(at) < far:
			e.set_meta("hunting", true)
			e.set_active(true)


func read(title: String, body: String, kicker := "FOUND PAPER") -> void:
	var r = preload("res://scripts/ui/note_reader.gd").new()
	r.kicker = kicker
	r.heading = title
	r.body = body
	var layer := CanvasLayer.new()
	layer.layer = 40
	layer.process_mode = Node.PROCESS_MODE_ALWAYS
	layer.add_child(r)
	get_tree().root.add_child(layer)
	r.closed.connect(func(): layer.queue_free())


func sound(id: String, at: Vector3, db := -4.0, pitch := 1.0) -> void:
	for ext in ["ogg", "wav"]:
		var path := "res://audio/sfx/%s.%s" % [id, ext]
		if ResourceLoader.exists(path):
			main.play_sfx_at(load(path), at, db, pitch * randf_range(0.96, 1.04), 4.0)
			return


## The strongbox's dial: he leans in, turns it with the mouse or A and D, and listens. Right, left,
## right; the wheel drops a shade deeper on each number, so it can be opened by ear as well.
class SafeDial extends Node:
	const MARKS := 50
	var main: Node
	var box: Dictionary
	var dial: Node3D
	var done: Callable
	var step := 0
	var at := 0.0
	var _back: Transform3D
	var _hp := 0
	var _t := 0.0
	var _figures: Array = []

	static func begin(m: Node, b: Dictionary, d: Node3D, then: Callable) -> void:
		var s := SafeDial.new()
		s.main = m
		s.box = b
		s.dial = d
		s.done = then
		m.player.study = s
		m.add_child(s)

	func _ready() -> void:
		_back = main.player.camera.transform
		_hp = main.player.health
		main.player.hero.stowed = true
		for k in range(0, MARKS, 10):     # the figures cut in the plate, so a number in a letter can be used
			var n := Label3D.new()
			n.text = str(k)
			n.font = preload("res://assets/fonts/BarlowCondensed-SemiBold.ttf")
			n.font_size = 40
			n.pixel_size = 0.00013
			n.modulate = Color(0.86, 0.80, 0.66)
			n.outline_size = 0
			n.shaded = true
			var a := TAU * k / MARKS
			n.position = Vector3(sin(a) * 0.0315, cos(a) * 0.0315, 0.0133)
			n.rotation.z = -a
			dial.add_child(n)
			_figures.append(n)
		main.player.hero.reach(dial.global_position + dial.global_basis.z * 0.03, "clasp")
		main.hud.show_message(Pad.words("Turn it with the mouse. Right, then left, then right.", "Turn it with the right stick. Right, then left, then right."), 4.0)

	func words() -> String:
		return "Leave it   ·   %02d" % posmod(roundi(at), MARKS)

	func turn(rel: Vector2) -> void:
		_spin(rel.x * 0.03)

	## Clockwise counts down on the plate and is "right".
	func _spin(marks: float) -> void:
		if done.is_null():
			return
		var was := roundi(at)
		at += marks
		dial.rotation.z = -at / MARKS * TAU
		var now := roundi(at)
		if now == was:
			return
		var right := now > was
		var num := posmod(now, MARKS)
		var want: int = box.lock.dial[step]
		var hit: bool = num == want and right == (step != 1)
		main.lootables.sound("dial_drop" if hit else "dial_tick", dial.global_position, 0.0 if hit else -9.0)
		if hit:
			step += 1
			if step >= box.lock.dial.size():
				_open()

	func _open() -> void:
		var go := done
		done = Callable()
		await get_tree().create_timer(0.5).timeout
		go.call()
		main.speech.say("eli_safe", "Eli: There she goes.")
		leave()

	func _process(delta: float) -> void:
		_t += delta
		var cam: Camera3D = main.player.camera
		var eye := dial.global_transform * Vector3(0.02, 0.06, 0.30)
		var goal := Transform3D(Basis.looking_at(dial.global_position - eye), eye)
		cam.global_transform = cam.global_transform.interpolate_with(goal, 1.0 - exp(-delta * 7.0))
		var h: Node3D = main.player.hero
		if h._reach_kind == "clasp":
			h._reach_at = dial.global_transform * Vector3(-0.045, -0.03, 0.03)
			h._reach_t = minf(h._reach_t, 1.0)
		var push := Input.get_axis("move_left", "move_right")
		if push != 0.0:
			_spin(push * delta * 9.0)
		if main.player.health < _hp or (Input.is_action_just_pressed("interact") and _t > 0.3):
			leave()

	func leave() -> void:
		if main.player.study == self:
			main.player.study = null
			main.player.camera.transform = _back
			main.player.hero.stowed = false
			main.player.hero._reach_kind = "take"
		queue_free()
