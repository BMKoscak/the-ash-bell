class_name Climbs
extends Node
## Ladders with something at the top of them, and every seat in the game a man may take. The towers and
## the barn come from tools/blender/build_climbs.py; chairs, pews and benches are found where they stand.

const KIT := "res://assets/models/frontier/climbs.glb"
const RAILS := 2                # layer that stops Eli and nothing else

## Where on a piece he sits, in its own space, and whether he looks out along its +Z or -Z.
const SEATS := {
	"chair": [[Vector3(0, 0.47, 0.03), 1.0]],
	"armchair": [[Vector3(0, 0.51, 0.08), 1.0]],
	"settee": [[Vector3(-0.45, 0.51, 0.06), 1.0], [Vector3(0.45, 0.51, 0.06), 1.0]],
	"wait_bench": [[Vector3(-0.55, 0.46, 0.24), 1.0], [Vector3(0.55, 0.46, 0.24), 1.0], [Vector3(-0.55, 0.46, -0.24), -1.0], [Vector3(0.55, 0.46, -0.24), -1.0]],
	"pew": [[Vector3(-0.60, 0.47, 0.06), 1.0], [Vector3(0.60, 0.47, 0.06), 1.0]],
	"bar_stool": [[Vector3(0, 0.74, 0), 1.0]],
	"log_seat": [[Vector3(-0.42, 0.44, 0), 1.0], [Vector3(0.42, 0.44, 0), 1.0]],
	"Rockingchair_01": [[Vector3(0, 0.53, 0.12), 1.0]],
}

var main: Node
var seats := Touch.new()
var tower: Node3D
var barn: Node3D


func setup(m: Node) -> void:
	main = m
	name = "Climbs"
	seats.main = m
	add_child(seats)
	if m.discovery:
		_water_tower()
		_hay_barn()
		_camp_logs()
		_porch_chair()
	elif m.chapter == 2:
		_staging()
	elif m.chapter == 7:
		var hands := TrainHands.new()
		add_child(hands)
		hands.setup(m)
	for r in m.rooms:
		if r.id == "saloon":
			_bar(r)
	_find_seats(m.level_root)


# ------------------------------------------------------------------ building

func _kit(piece: String, pos: Vector3, yaw: float) -> Node3D:
	var n := PropKit.place(main.level_root, piece, pos, yaw, KIT)
	n.set_meta("no_auto_collide", true)
	return n


static func _body(root: Node3D, named: String, rails := false) -> StaticBody3D:
	var b := StaticBody3D.new()
	b.name = named
	if rails:
		b.collision_layer = RAILS
		b.set_meta("no_climb", true)
	b.set_meta("no_auto_collide", true)
	root.add_child(b)
	return b


static func _box(b: StaticBody3D, size: Vector3, at: Vector3) -> void:
	var cs := CollisionShape3D.new()
	var s := BoxShape3D.new()
	s.size = size
	cs.shape = s
	cs.position = at
	b.add_child(cs)


## A ladder on `root`: its middle `x`, its plane `z`, `high` to the deck. He faces -Z to climb it.
func ladder(root: Node3D, x: float, z: float, high: float, deck_in := 0.62) -> void:
	var foot := root.global_transform * Vector3(x, 0, z + 0.36)
	var top := root.global_transform * Vector3(x, high, z - deck_in)
	var into := -root.global_basis.z
	main.touch.add(root, func() -> String:
		return "Climb the ladder" if main.player.global_position.y < root.global_position.y + 0.9 and root.to_local(main.player.global_position).z > z else "",
		func() -> void: main.player.body.take_ladder(foot, top, into), 1.5, 0.62, Vector3(x, 1.4, z))
	main.touch.add(root, func() -> String:
		return "Climb down" if main.player.global_position.y > root.global_position.y + high - 0.4 else "",
		func() -> void: main.player.body.take_ladder(foot, top, into, true), 1.35, 0.62, Vector3(x, high + 0.45, z))


## The railroad's tank at the end of track, its spout over the rails. From the deck you can read the
## whole survey line.
func _water_tower() -> void:
	var site: Vector2 = Frontier.SITES["railroad_cut"].pos
	var dir := Vector2(-0.62, -0.78).normalized()
	var at := site + Vector2(14, 18) + dir * 43.0 + Vector2(-dir.y, dir.x) * 4.9
	var y := INF
	for o in [Vector2.ZERO, Vector2(1.9, 1.9), Vector2(-1.9, 1.9), Vector2(1.9, -1.9), Vector2(-1.9, -1.9)]:
		y = minf(y, Frontier.height(at.x + o.x, at.y + o.y))
	var n := _kit("water_tower", Vector3(at.x, y, at.y), atan2(dir.x, dir.y))
	tower = n
	var b := _body(n, "Water tower")
	_box(b, Vector3(5.2, 0.22, 5.2), Vector3(0, 4.69, 0))
	for x: float in [-1.0, 0.0, 1.0]:
		for z: float in [-1.0, 0.0, 1.0]:
			if x != 0.0 or z != 1.0:
				_box(b, Vector3(0.34, 4.6, 0.34), Vector3(x * 1.83, 2.3, z * 1.83))
	_box(b, Vector3(0.62, 4.6, 0.08), Vector3(0, 2.3, 2.66))
	var tank := CollisionShape3D.new()
	var cyl := CylinderShape3D.new()
	cyl.radius = 1.55
	cyl.height = 4.2
	tank.shape = cyl
	tank.position = Vector3(0, 6.9, 0)
	b.add_child(tank)
	var r := _body(n, "Water tower rail", true)
	for s: float in [-1.0, 1.0]:
		_box(r, Vector3(0.10, 2.2, 5.2), Vector3(s * 2.54, 5.9, 0))
		_box(r, Vector3(2.12, 2.2, 0.10), Vector3(s * 1.48, 5.9, 2.54))
	_box(r, Vector3(5.2, 2.2, 0.10), Vector3(0, 5.9, -2.54))
	ladder(n, 0.0, 2.66, 4.8)
	var spot := Marker3D.new()          # something is hidden here (see ColtKit's rare finds)
	spot.name = "EmberSightSpot"
	spot.position = Vector3(-0.35, 4.82, -2.02)
	n.add_child(spot)
	_leave("cartridges", n.global_transform * Vector3(2.05, 4.83, -1.7), 12)


## Behind the livery. Hay in the loft, and a door over the back lots.
const BARN := Vector3(-27.0, 0.0, -4.6)
const BARN_YAW := PI * 0.5

func _hay_barn() -> void:
	var at := BARN
	at.y = Realism.height_at(at.x, at.z)
	var n := _kit("hay_barn", at, BARN_YAW)
	barn = n
	var b := _body(n, "Hay barn")
	for s: float in [-1.0, 1.0]:
		_box(b, Vector3(0.12, 4.2, 6.5), Vector3(s * 3.71, 2.1, 0))
		_box(b, Vector3(2.88, 5.2, 0.12), Vector3(s * 2.19, 2.6, -3.31))
		_box(b, Vector3(0.24, 4.1, 0.24), Vector3(s * 3.6, 2.05, 3.2))
		# the roof, for shot and for rain
		var roof := CollisionShape3D.new()
		var rs := BoxShape3D.new()
		rs.size = Vector3(4.5, 0.08, 7.3)
		roof.shape = rs
		roof.position = Vector3(s * 2.07, 4.9, 0)
		roof.rotation.z = -s * atan2(1.82, 4.15)
		b.add_child(roof)
	_box(b, Vector3(1.5, 2.72, 0.12), Vector3(0, 1.36, -3.31))
	_box(b, Vector3(0.22, 5.4, 0.22), Vector3(0, 2.7, 0))
	_box(b, Vector3(7.1, 0.22, 3.3), Vector3(0, 2.59, -1.55))
	_box(b, Vector3(0.62, 2.5, 0.08), Vector3(2.2, 1.25, 0.20))
	_box(b, Vector3(2.4, 0.80, 1.9), Vector3(-1.7, 0.40, -1.6))
	_box(b, Vector3(2.2, 0.75, 1.7), Vector3(-1.9, 3.08, -1.75))
	var r := _body(n, "Hay barn rail", true)
	_box(r, Vector3(5.3, 2.0, 0.10), Vector3(-0.9, 3.7, 0.05))
	_box(r, Vector3(0.9, 2.0, 0.10), Vector3(3.1, 3.7, 0.05))
	_box(r, Vector3(1.5, 1.9, 0.10), Vector3(0, 3.65, -3.30))
	ladder(n, 2.2, 0.20, 2.7)
	_leave("tonic", n.global_transform * Vector3(-3.1, 2.71, -2.95), 1)


## The last shift's staging, up under the roof of the Red Vein.
const STAGING := Vector3(-11.2, 0.0, -9.7)
const STAGING_YAW := PI * 0.5

func _staging() -> void:
	var n := _kit("staging", STAGING, STAGING_YAW)
	var b := _body(n, "Staging")
	_box(b, Vector3(3.6, 0.2, 1.9), Vector3(0, 2.9, 0))
	for x: float in [-1.68, 1.68]:
		for z: float in [-0.83, 0.83]:
			_box(b, Vector3(0.2, 2.9, 0.2), Vector3(x, 1.45, z))
	_box(b, Vector3(0.62, 2.8, 0.08), Vector3(0.9, 1.4, 1.03))
	_box(b, Vector3(0.34, 0.42, 0.34), Vector3(-1.05, 3.2, -0.55))
	var r := _body(n, "Staging rail", true)
	for s: float in [-1.0, 1.0]:
		_box(r, Vector3(0.10, 2.0, 1.9), Vector3(s * 1.76, 4.0, 0))
	_box(r, Vector3(2.3, 2.0, 0.10), Vector3(-0.67, 4.0, 0.90))
	_box(r, Vector3(0.45, 2.0, 0.10), Vector3(1.57, 4.0, 0.90))
	_box(r, Vector3(3.6, 2.0, 0.10), Vector3(0, 4.0, -0.95))
	ladder(n, 0.9, 1.03, 3.0)
	_leave("cartridges", n.global_transform * Vector3(-0.5, 3.01, -0.1), 8)


func _leave(what: String, at: Vector3, n: int) -> void:
	Pickup.drop(main, what, at, n, true)


# ------------------------------------------------------------------ places to sit

func _camp_logs() -> void:
	for c in [["harlan_homestead", 4.0, 2.0, 2.6], ["railroad_cut", -5.0, 13.6, -1.6]]:
		var p: Vector2 = Frontier.SITES[c[0]].pos + Vector2(c[1], c[2])
		var a: float = c[3]
		var at := p + Vector2(cos(a), sin(a)) * 1.75
		var n := _kit("log_seat", Vector3(at.x, Frontier.height(at.x, at.y) - 0.02, at.y), atan2(p.x - at.x, p.y - at.y))
		_box(_body(n, "Camp log"), Vector3(1.7, 0.42, 0.42), Vector3(0, 0.21, 0))


func _porch_chair() -> void:
	var at := Vector3(-9.75, 0.33, 4.3)
	var c := PropKit.scan(main.level_root, "Rockingchair_01", at, PI * 0.5 - 0.15)
	c.set_meta("no_auto_collide", true)
	_box(_body(c, "Porch chair"), Vector3(0.56, 0.5, 0.6), Vector3(0, 0.27, 0.05))
	c.position.y = at.y - 0.10


## Stools along the saloon's bar, and a place between them to lean.
func _bar(r: Node3D) -> void:
	for x: float in [-4.75, -3.1, -1.1]:
		var n := PropKit.place(r, "bar_stool", Vector3(x, Interiors.FLOOR, -2.52), PI, KIT)
		n.set_meta("no_auto_collide", true)
		_box(_body(n, "Bar stool"), Vector3(0.34, 0.74, 0.34), Vector3(0, 0.37, 0))
	var edge := r.to_global(Vector3(-4.0, Interiors.FLOOR + 1.09, -2.60))
	var into := -r.global_basis.z
	seats.add(edge + Vector3(0, 0.12, 0), func() -> String: return "" if danger() else "Lean on the bar",
		func() -> void: main.player.body.sit(edge, into, true, _rest), 1.25, 0.72)


func _find_seats(under: Node) -> void:
	for n: Node3D in under.find_children("*", "Node3D", true, false):
		var piece := String(n.get_meta("kit")).get_slice(".glb", 1) if n.has_meta("kit") else ("Rockingchair_01" if n.name.begins_with("Rockingchair_01") and not n is CollisionObject3D and not n is MeshInstance3D else "")
		if SEATS.has(piece) and n.global_basis.y.normalized().y > 0.96:
			for s in SEATS[piece]:
				_add_seat(n, s[0], s[1], piece.begins_with("Rocking"))


func _add_seat(n: Node3D, at: Vector3, way: float, rocks := false) -> void:
	seats.add(n, func() -> String: return "" if danger() or _taken(n, at) else "Sit down",
		func() -> void:
			main.player.body.sit(n.global_transform * at, n.global_basis.z * way, false, _rest)
			main.player.body.rocker = n if rocks else null, 1.45, 0.84, at + Vector3(0, 0.12, 0))


## Seats that are drawn many at once and have no node of their own (the train's coach).
func seat_at(at: Vector3, facing: Vector3, free := Callable()) -> void:
	seats.add(at + Vector3(0, 0.12, 0), func() -> String: return "" if danger() or (free.is_valid() and not free.call(at)) else "Sit down",
		func() -> void: main.player.body.sit(at, facing, false, _rest), 1.45, 0.84)


func _taken(n: Node3D, at: Vector3) -> bool:
	if main.townsfolk == null:
		return false
	var p := n.global_transform * at
	for who in main.townsfolk.folk:
		var f: Node3D = main.townsfolk.folk[who].node
		if is_instance_valid(f) and Vector2(f.global_position.x - p.x, f.global_position.z - p.z).length() < 0.7:
			return true
	return false


## Anybody up and about who means him harm.
func danger() -> bool:
	var p: Vector3 = main.player.global_position
	for e in get_tree().get_nodes_in_group("enemy"):
		if e.get("active") and not e.get("dead") and (e as Node3D).global_position.distance_to(p) < 34.0:
			return true
	return false


## Once a second while he sits: he gets his wind back, unless somebody comes.
func _rest() -> void:
	if danger():
		main.player.body.get_up()
	elif main.player.health < main.player.MAX_HEALTH:
		main.player.restore_health(2)


# ------------------------------------------------------------------ hands on the way out of a chapter

var _went := false

## Each of these plays the move once and then calls `go` again; true while that is still to come.
func _first(go: Callable) -> bool:
	if _went:
		return false
	return main.player.mount == null and go.is_valid()


## A hand to the timber and in under it, out of the snow.
func into_the_adit(go: Callable) -> bool:
	if main.player.body.busy():
		return true
	var mouth: Node3D = main.level_root.find_child("Tolland adit", true, false)
	if not _first(go) or mouth == null:
		return false
	var q: Vector3 = mouth.to_local(main.player.global_position)
	if q.z < 0.4 or q.z > 5.0 or absf(q.x) > 3.2:      # too far off for one step: the fade does it, as before
		return false
	var t := mouth.global_transform
	main.player.body.work(t * Vector3(-1.32, 1.42, 0.22), Vector3.UP, Vector3.ZERO, func() -> void:
		_went = true
		go.call(), Callable(), t * Vector3(0.0, 0.0, -1.7))
	return true


## The lock is off: his hand swings the iron gate and he goes through after it.
func through_crypt_gate(go: Callable) -> bool:
	if main.player.body.busy():
		return true
	if not _first(go):
		return false
	var gate: Node3D = main.chapel.gate
	var bar := Vector3(1.22, 1.12, 0.06)
	main.play_sfx_at(main.chapel._creak.stream, gate.global_position + Vector3(0.7, 1.2, 0), 0.0, 0.7)
	main.player.body.work(gate.global_transform * bar, Vector3.UP, Vector3(0, 0, -0.5), func() -> void:
		_went = true
		go.call(), func(k: float) -> Vector3:
			gate.rotation.y = deg_to_rad(76.0) * k
			return gate.global_transform * bar, gate.global_transform * Vector3(0.82, 0.0, -1.6))
	return true


## Over goes the lever by the lift cage.
func throw_cage_lever(go: Callable) -> void:
	var lever: Node3D = main.level_root.find_child("Cage lever*", true, false)
	var rest := lever.transform
	var foot := Vector3(0, -0.65, 0)
	var swing := func(k: float) -> Vector3:
		lever.transform = rest * Transform3D(Basis(), foot) * Transform3D(Basis(Vector3.RIGHT, 0.85 * k)) * Transform3D(Basis(), -foot)
		return lever.global_transform * Vector3(0, 0.60, 0)
	get_tree().create_timer(0.75, false).timeout.connect(func() -> void:
		main.play_sfx_at(preload("res://audio/sfx/lever_pull.ogg"), lever.global_position, -4.0, 0.85))
	main.player.body.work(lever.global_transform * Vector3(0, 0.60, 0), lever.global_basis.y, Vector3.ZERO, go, swing)


## The cage jerks, rattles and starts up the shaft with her in it.
func raise_cage(who: Node3D) -> void:
	var cage: Node3D = main.level_root.find_child("lift_cage", true, false)
	if cage == null:
		return
	main.play_sfx_at(preload("res://audio/sfx/cage_rise.ogg"), cage.global_position + Vector3(0, 2.0, 0), 0.0, 1.0, 14.0)
	var from := cage.position
	var her := who.position if is_instance_valid(who) else Vector3.ZERO
	var cam: Camera3D = main.player.camera
	var look := cam.rotation
	var body_yaw: float = main.player.rotation.y
	var to: Vector3 = cage.global_position - main.player.global_position
	var want := body_yaw + wrapf(atan2(-to.x, -to.z) - body_yaw, -PI, PI)
	# The tween runs on through the fade that follows.
	var tw := create_tween()
	tw.tween_method(func(t: float) -> void:
		if not is_instance_valid(cage):
			return
		var hold := smoothstep(0.0, 0.25, t) * (1.0 - 0.6 * smoothstep(0.8, 2.0, t))
		var y := 0.55 * maxf(0.0, t - 0.7) * maxf(0.0, t - 0.7)
		var rattle := Vector3(sin(t * 61.0) * 0.012, absf(sin(t * 43.0)) * 0.02, sin(t * 53.0) * 0.010) * hold
		cage.position = from + rattle + Vector3(0, y, 0)
		cage.rotation.z = sin(t * 9.0) * 0.008 * hold
		if is_instance_valid(who) and who.position.distance_to(her) < 2.4:
			who.position = her + rattle * 0.6 + Vector3(0, y, 0)
		main.player.rotation.y = lerp_angle(body_yaw, want, smoothstep(0.0, 0.8, t))
		cam.rotation.x = lerpf(look.x, 0.05 + y * 0.12, smoothstep(0.0, 0.8, t)) + sin(t * 47.0) * 0.004 * hold, 0.0, 3.2, 3.2)
	await get_tree().create_timer(1.5, false).timeout
