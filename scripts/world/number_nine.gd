class_name NumberNine
extends Node3D
## The Tolland & Eastern night train, end to end: caboose, coach, mail car, diner, three ore flats,
## tender and engine, all standing still at the origin while RailCountry slides past. The engine
## points toward -Z and every floor is at y 0. Holds the solid parts, lamps, doors, moving gear,
## smoke and sparks; the story belongs to Chapter7.

const CARS := {"caboose": 60.0, "coach": 44.9, "mail": 26.3, "diner": 7.7}
const FLATS := [-10.05, -26.95, -43.85]
const TENDER := -55.05
const LOCO := -58.95
const RAIL := -1.25
const HALF := {"caboose": 4.5, "coach": 8.0, "mail": 8.0, "diner": 8.0}
const BELL := Vector3(0.0, 2.56, LOCO - 4.45)
const BRAKE := Vector3(-1.0, 1.0, LOCO - 1.3)
const STACK := Vector3(0.0, 3.55, LOCO - 7.1)
const RAILS := 2                 # collision layer 2: stops people, lets bullets by
const WARM := Color(1.0, 0.66, 0.34)

var solids: Node3D
var doors := {}                  # "coach_rear" -> {hinge, body, open, dir, z}
var lamps := {}                  # car -> [{light, glow, base, phase}]
var dim := {}                    # car -> 0..1, how much of the lamps' light is left
var tint := {}                   # car -> lamp colour
var bell: Node3D
var bell_body: StaticBody3D
var brake_lever: Node3D
var box_lid: Node3D
var braking := false:
	set(v):
		braking = v
		for s in _sparks:
			s.emitting = v
var firebox: OmniLight3D
var headlight: SpotLight3D

var _axles: Array = []           # [node, radius]
var _drivers: Array[Node3D] = []
var _rods: Array = []            # {side, rod, main, cross, phase}
var _roll := 0.0
var _swing := 0.0
var _hangers: Array[Node3D] = []
var _sparks: Array[GPUParticles3D] = []
var _smoke: GPUParticles3D
var _steam: Array[GPUParticles3D] = []
var _t := 0.0
var _q := 2


func build() -> void:
	name = "Number Nine"
	set_meta("no_auto_collide", true)
	_q = clampi(int(Settings.data.get("quality", 2)), 0, 3)
	solids = Node3D.new()
	solids.name = "Solids"
	add_child(solids)
	for car in CARS:
		_car(car, CARS[car])
	for z in FLATS:
		_put("flatcar", Vector3(0, 0, z))
		for s in [-1.0, 1.0]:
			_truck(z + 5.6 * s)
	_floor_plan()
	_furnish_caboose()
	_furnish_coach()
	_furnish_mail()
	_furnish_diner()
	_furnish_flats()
	_engine()
	_snow_shelter()


func _put(piece: String, at: Vector3, yaw := 0.0) -> Node3D:
	return PropKit.place(self, piece, at, yaw, PropKit.TRAIN)


## An unseen solid box. `layer` RAILS stops people but not bullets.
func block(title: String, a: Vector3, b: Vector3, layer := 1, kind := "wood") -> StaticBody3D:
	var body := StaticBody3D.new()
	body.name = title
	body.collision_layer = layer
	body.collision_mask = 0
	body.set_meta("surface", kind)
	var cs := CollisionShape3D.new()
	var sh := BoxShape3D.new()
	sh.size = (b - a).abs()
	cs.shape = sh
	body.add_child(cs)
	body.position = (a + b) * 0.5
	solids.add_child(body)
	return body


# ------------------------------------------------------------------ cars

static var _pane: ShaderMaterial

## Gives every clear pane in a car the glass that shows its lamps from far off.
static func light_windows(car: Node3D) -> void:
	if _pane == null:
		_pane = ShaderMaterial.new()
		_pane.shader = load("res://shaders/lit_glass.gdshader")
	for mi in car.find_children("*", "MeshInstance3D", true, false):
		for i in (mi as MeshInstance3D).get_surface_override_material_count():
			var m := (mi as MeshInstance3D).get_active_material(i)
			if m and "clear" in m.resource_name.to_lower():
				(mi as MeshInstance3D).set_surface_override_material(i, _pane)

func _car(car: String, z: float) -> void:
	var h: float = HALF[car]
	light_windows(_put(car, Vector3(0, 0, z)))
	_put("caboose_snow" if car == "caboose" else "coach_snow", Vector3(0, 0, z))
	for s in [-1.0, 1.0]:
		_truck(z + (h - 2.0) * s)
		# End bulkhead with its doorway, then the open platform and the gangway across the coupling.
		var ez: float = z + h * s
		for x in [-1.0, 1.0]:
			block("Bulkhead", Vector3(0.55 * x, 0, ez - 0.07), Vector3(1.9 * x, 2.8, ez + 0.07))
			block("Platform rail", Vector3(1.12 * x, 0, ez + 0.05 * s), Vector3(1.3 * x, 2.4, ez + 0.95 * s), RAILS)
		block("Lintel", Vector3(-0.55, 2.1, ez - 0.07), Vector3(0.55, 2.8, ez + 0.07))
		_door("%s_%s" % [car, "rear" if s > 0 else "front"], Vector3(-0.52, 0, ez - 0.02 * s), s)
	for x in [-1.0, 1.0]:
		block("Car wall", Vector3(1.68 * x, 0, z - h), Vector3(1.9 * x, 2.8, z + h))
	block("Car roof", Vector3(-1.9, 2.75, z - h), Vector3(1.9, 2.9, z + h))
	lamps[car] = []
	dim[car] = 1.0
	tint[car] = WARM
	var n := 2 if car == "caboose" else 4
	for i in n:
		var lz := z + (float(i) - (n - 1) * 0.5) * (h * 2.0 / n)
		var hung := _put("car_lamp", Vector3(0, 2.74, lz))
		_hangers.append(hung)
		for mi in hung.find_children("*", "MeshInstance3D", true, false):
			(mi as MeshInstance3D).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		var l := OmniLight3D.new()
		l.name = "Car lamp light"
		l.light_color = WARM
		l.light_energy = 2.6
		l.omni_range = 7.0
		l.omni_attenuation = 1.0
		l.light_volumetric_fog_energy = 0.5
		l.position = Vector3(0, -0.52, 0)
		l.shadow_enabled = _q >= 2 and i % 2 == 0
		l.distance_fade_enabled = true
		l.distance_fade_begin = 26.0
		l.distance_fade_length = 6.0
		l.distance_fade_shadow = 14.0
		hung.add_child(l)
		lamps[car].append({"light": l, "base": 2.6, "phase": randf() * TAU})


func _truck(z: float) -> void:
	_put("truck", Vector3(0, 0, z))
	for s in [-0.8, 0.8]:
		_axles.append([_put("wheelset", Vector3(0, RAIL + 0.45, z + s)), 0.45])


func _door(id: String, hinge_at: Vector3, s: float) -> void:
	var hinge := _put("car_door", hinge_at)
	var body := StaticBody3D.new()
	body.name = "Car door"
	body.collision_layer = 0      # solid once the walking floor is baked, so the bake sees doorways
	body.collision_mask = 0
	body.set_meta("surface", "wood")
	var cs := CollisionShape3D.new()
	var sh := BoxShape3D.new()
	sh.size = Vector3(1.04, 2.07, 0.06)
	cs.shape = sh
	cs.position = Vector3(0.52, 1.035, 0)
	body.add_child(cs)
	hinge.add_child(body)
	doors[id] = {"hinge": hinge, "body": body, "open": false, "side": s, "at": hinge_at + Vector3(0.52, 1.0, 0)}


func arm_doors() -> void:
	for id in doors:
		if not doors[id].open:
			doors[id].body.collision_layer = 1


func open_door(id: String, at_once := false) -> void:
	var d: Dictionary = doors[id]
	if d.open:
		return
	d.open = true
	d.body.collision_layer = 0
	var turn: float = deg_to_rad(172.0) * float(d.side)
	if at_once:
		d.hinge.rotation.y = turn
		return
	var tw := create_tween()
	tw.tween_property(d.hinge, "rotation:y", turn, 0.85).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)


func shut_door(id: String) -> void:
	var d: Dictionary = doors[id]
	d.open = false
	d.body.collision_layer = 1
	create_tween().tween_property(d.hinge, "rotation:y", 0.0, 0.35).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)


## One floor from the back step to the cab, and the unseen rails that keep people on it.
func _floor_plan() -> void:
	for car in CARS:
		var z: float = CARS[car]
		var h: float = HALF[car]
		block("Car floor", Vector3(-1.72, -0.25, z - h - 1.0), Vector3(1.72, 0.0, z + h + 1.0))
	for z in FLATS:
		block("Flatcar floor", Vector3(-1.8, -0.25, z - 8.0), Vector3(1.8, 0.0, z + 8.0))
		for x in [-1.0, 1.0]:
			block("Flatcar edge", Vector3(1.78 * x, 0, z - 8.0), Vector3(2.1 * x, 3.0, z + 8.0), RAILS)
	# Couplings: [front edge of the rear car, rear edge of the next].
	for g in [[54.5, 53.9], [35.9, 35.3], [17.3, 16.7], [-1.3, -2.05], [-18.05, -18.95], [-34.95, -35.85], [-51.85, -52.35], [-57.75, -58.75]]:
		var mid: float = (g[0] + g[1]) * 0.5
		_put("gangplank", Vector3(0, 0.0, mid))
		block("Gangplank floor", Vector3(-1.2, -0.25, g[1] - 0.1), Vector3(1.2, 0.0, g[0] + 0.1), 1, "metal")
		for x in [-1.0, 1.0]:
			block("Gangway rail", Vector3(0.72 * x, 0, g[1] - 0.05), Vector3(1.9 * x, 3.0, g[0] + 0.05), RAILS)
	block("Tender floor", Vector3(-0.7, -0.25, TENDER - 2.75), Vector3(0.7, 0.0, TENDER + 2.75))
	for x in [-1.0, 1.0]:
		block("Tender tank", Vector3(0.61 * x, 0, TENDER - 2.7), Vector3(1.65 * x, 1.75, TENDER + 2.7), 1, "metal")
		block("Tender rail", Vector3(0.61 * x, 1.75, TENDER - 2.7), Vector3(1.65 * x, 3.4, TENDER + 2.7), RAILS)
	block("Back step rail", Vector3(-1.2, 0, 65.55), Vector3(1.2, 2.4, 65.7), RAILS)


func _furnish_caboose() -> void:
	var z: float = CARS.caboose
	_put("conductor_desk", Vector3(1.38, 0, z + 1.6), -PI * 0.5)
	block("Desk", Vector3(1.05, 0, z + 1.05), Vector3(1.7, 1.2, z + 2.15))
	for sz in [-3.2, -2.3]:
		_put("seat", Vector3(-0.78, 0, z + sz), PI)
	block("Bench", Vector3(-1.7, 0, z - 3.6), Vector3(-0.8, 0.5, z - 1.95))
	PropKit.scan(self, "Lantern_01", Vector3(1.32, 0.78, z + 1.25), 0.4, 1.0)
	_put("carpet_bag", Vector3(-1.35, 0.48, z - 2.4), 1.2)
	_put("speaking_tube", Vector3(1.69, 1.1, z + 3.4))
	# The stove he keeps lit for nobody.
	PropKit.place(self, "stove", Vector3(1.2, 0, z - 2.2), -PI * 0.5, "res://assets/models/town/interiors.glb")
	block("Stove", Vector3(0.9, 0, z - 2.7), Vector3(1.7, 1.2, z - 1.7), 1, "metal")
	var glow := OmniLight3D.new()
	glow.light_color = Color(1.0, 0.42, 0.14)
	glow.light_energy = 1.3
	glow.omni_range = 3.2
	glow.position = Vector3(0.75, 0.55, z - 2.2)
	add_child(glow)


const COACH_ROWS := [-5.6, -4.2, -2.8, -1.4, 0.0, 1.4, 2.8, 4.2, 5.6]

func _furnish_coach() -> void:
	var z: float = CARS.coach
	var right: Array[Transform3D] = []
	var left: Array[Transform3D] = []
	var racks: Array[Transform3D] = []
	var drapes: Array[Transform3D] = []
	for r in COACH_ROWS:
		right.append(Transform3D(Basis.IDENTITY, Vector3(0.78, 0, z + r)))
		left.append(Transform3D(Basis(Vector3.UP, PI), Vector3(-0.78, 0, z + r)))
		for s in [-1.0, 1.0]:
			# The cushion, then the thin back behind it: enough cover to crouch a shot past.
			var back: float = 0.27 * s
			block("Seat", Vector3(0.80 * s, 0, z + r - 0.3), Vector3(1.70 * s, 0.48, z + r + 0.32))
			block("Seat back", Vector3(0.80 * s, 0.48, z + r + back - 0.05), Vector3(1.70 * s, 1.03, z + r + back + 0.05))
			drapes.append(Transform3D(Basis(Vector3.UP, 0.0 if s > 0 else PI), Vector3(1.69 * s, 0, z + r + 0.35)))
			if int(r * 10) % 28 == 0:
				racks.append(Transform3D(Basis(Vector3.UP, 0.0 if s > 0 else PI), Vector3(1.34 * s, 2.02, z + r)))
	RailCountry.many(self, "seat", right)
	RailCountry.many(self, "seat", left)
	RailCountry.many(self, "luggage_rack", racks)
	RailCountry.many(self, "curtain", drapes, false)
	for spot in [[Vector3(1.5, 2.06, z - 2.8), 0.1], [Vector3(-1.5, 2.06, z + 2.8), 1.7], [Vector3(-1.5, 2.06, z), 0.2]]:
		_put("carpet_bag", spot[0], spot[1])


func _furnish_mail() -> void:
	var z: float = CARS.mail
	for r in [-5.6, 0.6, 4.0]:
		_put("mail_rack", Vector3(1.0, 0, z + r))
		block("Mail rack", Vector3(1.0, 0, z + r - 1.6), Vector3(1.7, 2.1, z + r + 1.6))
	var k := 0
	for spot in [Vector3(-1.3, 0, z + 6.4), Vector3(-1.25, 0, z + 5.7), Vector3(-1.35, 0, z + 1.4), Vector3(-1.2, 0, z + 0.7), Vector3(-1.35, 0, z - 6.3), Vector3(1.3, 0, z - 7.4)]:
		_put("mail_sack", spot, 1.1 * k)
		block("Mail sack", spot + Vector3(-0.28, 0, -0.26), spot + Vector3(0.28, 0.75, 0.26))
		k += 1
	for s in [-1.0, 1.0]:
		block("Freight door", Vector3(1.68 * s, 0, z - 3.4), Vector3(1.9 * s, 2.4, z - 1.8))
		_put("sliding_door", Vector3(1.80 * s, 0, z - 2.6), PI * 0.5 * s)
	_put("strongbox", Vector3(-1.32, 0, z - 4.6), -PI * 0.5)
	box_lid = _put("strongbox_lid", Vector3(-1.60, 0.51, z - 4.6), -PI * 0.5)
	block("Strongbox", Vector3(-1.7, 0, z - 5.1), Vector3(-1.0, 0.55, z - 4.1), 1, "metal")
	_put("conductor_desk", Vector3(-1.40, 0, z + 3.4), PI * 0.5)
	block("Desk", Vector3(-1.7, 0, z + 2.85), Vector3(-1.1, 1.2, z + 3.95))


const TABLE_ROWS := [-4.6, -1.6, 1.4, 4.4]

func _furnish_diner() -> void:
	var z: float = CARS.diner
	for r in TABLE_ROWS:
		for s in [-1.0, 1.0]:
			_put("dining_table", Vector3(0.74 * s, 0, z + r), 0.0 if s > 0 else PI)
			block("Dining table", Vector3(0.76 * s, 0, z + r - 0.4), Vector3(1.7 * s, 0.8, z + r + 0.4))
			for e in [-1.0, 1.0]:
				_put("dining_chair", Vector3(1.22 * s, 0, z + r + 0.66 * e), 0.0 if e > 0 else PI)
				block("Dining chair", Vector3(1.0 * s, 0, z + r + 0.48 * e), Vector3(1.44 * s, 0.48, z + r + 0.92 * e))
	# Christmas Eve of eighty-eight, still hung.
	PropKit.place(self, "pine_tree", Vector3(1.15, 0, z - 7.1), 0.7, Winter.KIT).scale = Vector3.ONE * 0.42
	block("Tree", Vector3(0.8, 0, z - 7.5), Vector3(1.6, 1.6, z - 6.7))
	for s in [-1.0, 1.0]:
		for r in [-6.1, -3.1, -0.1, 2.9, 5.9]:
			PropKit.place(self, "wreath", Vector3(1.64 * s, 1.55, z + r), -PI * 0.5 * s, Winter.KIT).scale = Vector3.ONE * 0.55


func _furnish_flats() -> void:
	# Crates to fight round: never closing the way, never leaving a clear lane from end to end.
	for spot in [[0, 1.05, 4.6, 0.0], [0, -1.1, 1.0, 0.06], [0, 1.1, -2.9, -0.05], [0, -1.05, -6.2, 0.0],
			[1, 1.05, 5.2, 0.04], [1, -1.05, -0.4, 0.0], [1, 1.1, -5.6, 0.05], [2, -1.05, 5.8, 0.0], [2, 1.08, 0.2, -0.04]]:
		var at := Vector3(spot[1], 0, FLATS[spot[0]] + spot[2])
		_put("ore_crate", at, spot[3])
		block("Ore crate", at + Vector3(-0.57, 0, -0.8), at + Vector3(0.57, 1.09, 0.8))
	for spot in [[0, -1.2, 5.9], [1, 1.25, 1.8], [2, 1.2, -5.4]]:
		var at := Vector3(spot[1], 0, FLATS[spot[0]] + spot[2])
		PropKit.scan(self, "wooden_crate_01", at, 0.6 * spot[2], 1.0)
		block("Crate", at + Vector3(-0.42, 0, -0.42), at + Vector3(0.42, 0.95, 0.42))
	for z in FLATS:
		var hung := PropKit.scan(self, "Lantern_01", Vector3(1.66, 0.0, z + 7.6), 0.3, 1.2)
		var l := OmniLight3D.new()
		l.light_color = WARM
		l.light_energy = 1.7
		l.omni_range = 7.5
		l.shadow_enabled = _q >= 2
		l.position = Vector3(0, 0.35, 0)
		l.distance_fade_enabled = true
		l.distance_fade_begin = 34.0
		l.distance_fade_length = 8.0
		hung.add_child(l)


# ------------------------------------------------------------------ the engine

func _engine() -> void:
	_put("tender", Vector3(0, 0, TENDER))
	for s in [-1.4, 1.4]:
		_truck(TENDER + s)
	_put("locomotive", Vector3(0, 0, LOCO))
	for z in [-2.9, -5.1]:
		var d := _put("driver", Vector3(0, -0.40, LOCO + z))
		_drivers.append(d)
	for z in [-6.75, -8.1]:
		_axles.append([_put("wheelset", Vector3(0, RAIL + 0.45, LOCO + z)), 0.45])
	for s in [1.0, -1.0]:
		_rods.append({"side": s, "rod": _put("side_rod", Vector3(1.07 * s, 0, 0)), "main": _put("main_rod", Vector3(1.17 * s, 0, 0)),
			"cross": _put("crosshead", Vector3(1.22 * s, -0.40, LOCO - 5.35)), "phase": 0.0 if s > 0 else PI * 0.5})
	bell = _put("engine_bell", BELL)
	bell_body = StaticBody3D.new()
	bell_body.name = "Engine bell"
	bell_body.collision_mask = 0
	bell_body.set_meta("surface", "metal")
	var cs := CollisionShape3D.new()
	var sh := SphereShape3D.new()
	sh.radius = 0.44
	cs.shape = sh
	bell_body.add_child(cs)
	bell_body.position = BELL + Vector3(0, -0.24, 0)
	add_child(bell_body)
	_put("brake_valve", BRAKE * Vector3(1, 0, 1))
	brake_lever = _put("brake_lever", BRAKE)
	# The cab: floor, sides, backhead, and the gap in front out to the running board.
	block("Cab floor", Vector3(-1.62, -0.25, LOCO - 2.1), Vector3(1.62, 0.0, LOCO + 0.3), 1, "wood")
	for x in [-1.0, 1.0]:
		block("Cab side", Vector3(1.58 * x, 0, LOCO - 2.05), Vector3(1.72 * x, 1.02, LOCO + 0.15), 1, "wood")
		block("Cab window", Vector3(1.58 * x, 1.02, LOCO - 2.05), Vector3(1.72 * x, 3.0, LOCO + 0.15), RAILS)
	block("Backhead", Vector3(-0.72, 0, LOCO - 2.1), Vector3(0.66, 2.7, LOCO - 1.62), 1, "metal")
	block("Cab front", Vector3(-1.62, 0, LOCO - 2.1), Vector3(-0.72, 2.7, LOCO - 2.0), 1, "wood")
	block("Boiler", Vector3(-0.72, 0.3, LOCO - 7.75), Vector3(0.70, 1.95, LOCO - 2.1), 1, "metal")
	block("Domes", Vector3(-0.36, 1.95, LOCO - 3.4), Vector3(0.36, 2.9, LOCO - 2.6), 1, "metal")
	block("Running board floor", Vector3(1.0, 0.1, LOCO - 7.2), Vector3(1.75, 0.42, LOCO - 2.7), 1, "metal")
	block("Running board edge", Vector3(1.74, 0, LOCO - 7.2), Vector3(1.95, 3.0, LOCO - 2.0), RAILS)
	block("Board end", Vector3(0.7, 0, LOCO - 6.3), Vector3(1.8, 3.0, LOCO - 6.2), RAILS)
	var ramp := block("Board step floor", Vector3(0.95, -0.1, -0.45), Vector3(1.75, 0.0, 0.45), 1, "metal")
	ramp.position = Vector3(1.35, 0.17, LOCO - 2.30)
	ramp.rotation.x = 0.50
	firebox = OmniLight3D.new()
	firebox.name = "Firebox"
	firebox.light_color = Color(1.0, 0.44, 0.13)
	firebox.light_energy = 3.2
	firebox.omni_range = 6.5
	firebox.shadow_enabled = _q >= 1
	firebox.position = Vector3(0, 0.75, LOCO - 1.25)
	add_child(firebox)
	headlight = SpotLight3D.new()
	headlight.name = "Headlight"
	headlight.light_color = Color(1.0, 0.86, 0.62)
	headlight.light_energy = 14.0
	headlight.light_volumetric_fog_energy = 0.8
	headlight.spot_range = 95.0
	headlight.spot_angle = 27.0
	headlight.spot_attenuation = 0.7
	headlight.shadow_enabled = _q >= 2
	headlight.position = Vector3(0, 2.5, LOCO - 8.4)
	headlight.rotation.x = deg_to_rad(-7.0)
	add_child(headlight)
	# What the lamp spills back over the pilot and the smokebox.
	var spill := OmniLight3D.new()
	spill.light_color = headlight.light_color
	spill.light_energy = 1.6
	spill.omni_range = 7.5
	spill.light_volumetric_fog_energy = 0.0
	spill.position = Vector3(0.9, 1.7, LOCO - 12.2)
	add_child(spill)
	_smoke = _plume(STACK, 300 if _q >= 2 else 150, 4.6, 5.2, Color(0.34, 0.34, 0.37), 0.34)
	for s in [-1.0, 1.0]:
		_steam.append(_plume(Vector3(1.25 * s, -0.35, LOCO - 7.6), 18, 1.1, 0.35, Color(0.8, 0.84, 0.9), 0.32))
	for z in [CARS.caboose, CARS.coach, CARS.mail, CARS.diner, FLATS[0], FLATS[1], FLATS[2], TENDER, LOCO - 4.0]:
		for s in [-1.0, 1.0]:
			_sparks.append(_spark(Vector3(0.78 * s, RAIL + 0.05, z)))


static var _billows: StandardMaterial3D

## Coal smoke seen at house size: full, rounded puffs. The gunsmoke texture turns to lace at that scale.
static func _billow() -> StandardMaterial3D:
	if _billows:
		return _billows
	var size := 128
	var img := Image.create(size * 2, size * 2, false, Image.FORMAT_RGBA8)
	var n := FastNoiseLite.new()
	n.noise_type = FastNoiseLite.TYPE_SIMPLEX_SMOOTH
	n.fractal_type = FastNoiseLite.FRACTAL_FBM
	n.fractal_octaves = 3
	n.fractal_gain = 0.38
	n.frequency = 0.013
	for cell in 4:
		n.seed = 5 + cell * 9
		for y in size:
			for x in size:
				var u := (x + 0.5) / size * 2.0 - 1.0
				var v := (y + 0.5) / size * 2.0 - 1.0
				var nv := n.get_noise_2d(x, y) * 0.5 + 0.5
				var r := sqrt(u * u + v * v) + (nv - 0.5) * 0.55
				var a := pow(1.0 - smoothstep(0.22, 1.02, r), 1.1) * (1.0 - smoothstep(0.8, 1.0, sqrt(u * u + v * v)))
				var shade := clampf(0.78 + (nv - (n.get_noise_2d(x - 9.0, y - 11.0) * 0.5 + 0.5)) * 0.9 - v * 0.14, 0.5, 1.0)
				img.set_pixel((cell % 2) * size + x, (cell / 2) * size + y, Color(shade, shade, shade, a))
	img.generate_mipmaps()
	_billows = Vfx.smoke_material(Color(1, 1, 1, 1)).duplicate()
	_billows.albedo_texture = ImageTexture.create_from_image(img)
	_billows.backlight_enabled = true       # moonlight comes through it, or it is a black hole from behind
	_billows.backlight = Color(0.55, 0.58, 0.66)
	return _billows


func _plume(at: Vector3, amount: int, life: float, size: float, color: Color, alpha: float) -> GPUParticles3D:
	var p := GPUParticles3D.new()
	p.name = "Plume"
	p.position = at
	p.amount = amount
	p.lifetime = life
	p.preprocess = life
	p.local_coords = true
	p.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	p.visibility_aabb = AABB(Vector3(-9, -3, -6), Vector3(18, 22, 110))
	var pm := ParticleProcessMaterial.new()
	pm.direction = Vector3(0, 1, 0)
	pm.spread = 10.0
	pm.initial_velocity_min = 3.4
	pm.initial_velocity_max = 5.2
	pm.gravity = Vector3(0, 0.2, 0)
	pm.damping_min = 0.6
	pm.damping_max = 1.2
	pm.angle_min = 0.0
	pm.angle_max = 360.0
	pm.angular_velocity_min = -40.0
	pm.angular_velocity_max = 40.0
	pm.anim_offset_max = 1.0
	pm.scale_min = 0.8
	pm.scale_max = 1.4
	pm.scale_curve = Vfx._curve_tex([Vector2(0, 0.4), Vector2(0.25, 1.4), Vector2(1, 3.9)])
	pm.scale_curve.curve.max_value = 4.0
	pm.color_ramp = Vfx._ramp([[0.0, Color(color.r * 1.6, color.g * 1.25, color.b, 0.0)], [0.06, Color(color, alpha)], [0.45, Color(color, alpha * 0.5)], [1.0, Color(color, 0.0)]])
	p.process_material = pm
	var q := QuadMesh.new()
	q.size = Vector2.ONE * size
	q.material = _billow()
	p.draw_pass_1 = q
	add_child(p)
	return p


func _spark(at: Vector3) -> GPUParticles3D:
	var p := GPUParticles3D.new()
	p.name = "Brake sparks"
	p.position = at
	p.amount = 40
	p.lifetime = 0.55
	p.emitting = false
	p.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	p.visibility_aabb = AABB(Vector3(-3, -1, -2), Vector3(6, 4, 12))
	p.transform_align = GPUParticles3D.TRANSFORM_ALIGN_Y_TO_VELOCITY
	var pm := ParticleProcessMaterial.new()
	pm.direction = Vector3(signf(at.x) * 0.25, 0.28, 1.0)
	pm.spread = 16.0
	pm.initial_velocity_min = 7.0
	pm.initial_velocity_max = 16.0
	pm.gravity = Vector3(0, -9.0, 0)
	pm.scale_min = 0.5
	pm.scale_max = 1.2
	pm.color_ramp = Vfx._ramp([[0.0, Color(1, 0.95, 0.75, 1)], [0.5, Color(1, 0.5, 0.12, 1)], [1.0, Color(0.6, 0.08, 0.0, 0)]])
	p.process_material = pm
	var q := QuadMesh.new()
	q.size = Vector2(0.018, 0.30)
	q.material = Vfx._glow_material(Color(1.0, 0.62, 0.22), 7.0)
	p.draw_pass_1 = q
	add_child(p)
	return p


## Roofs keep the weather out: falling snow dies where these boxes begin.
func _snow_shelter() -> void:
	for car in CARS:
		var c := GPUParticlesCollisionBox3D.new()
		c.size = Vector3(3.9, 4.6, HALF[car] * 2.0 + 1.7)
		c.position = Vector3(0, 1.0, CARS[car])
		add_child(c)
	var cab := GPUParticlesCollisionBox3D.new()
	cab.size = Vector3(3.5, 4.0, 3.0)
	cab.position = Vector3(0, 0.8, LOCO - 0.8)
	add_child(cab)


# ------------------------------------------------------------------ running

## Turns the gear for `speed` m/s and lets lamps and smoke answer to it.
func run(delta: float, speed: float) -> void:
	_t += delta
	var d := speed * delta
	for a in _axles:
		a[0].rotation.x -= d / float(a[1])
	_roll -= d / 0.85
	for w in _drivers:
		w.rotation.x = _roll
	for r in _rods:
		var pin := Vector2(cos(_roll + r.phase), sin(_roll + r.phase)) * 0.30     # y, z
		var rear := Vector3(1.07 * r.side, -0.40 + pin.x, LOCO - 2.9 + pin.y)
		r.rod.position = rear
		var small_z: float = rear.z - sqrt(maxf(0.1, 2.3 * 2.3 - pin.x * pin.x))
		r.main.position = Vector3(1.17 * r.side, rear.y, rear.z)
		r.main.rotation.x = atan2(-pin.x, 2.3)
		r.cross.position.z = small_z
	# Smoke lies back along the roofs the faster she runs.
	var lean := clampf(speed / 22.0, 0.0, 1.0)
	(_smoke.process_material as ParticleProcessMaterial).gravity = Vector3(0.15, 0.35, 3.0 * lean)
	(_smoke.process_material as ParticleProcessMaterial).direction = Vector3(0, 1.0, 3.4 * lean)
	(_smoke.process_material as ParticleProcessMaterial).initial_velocity_max = 5.2 + 13.0 * lean
	(_smoke.process_material as ParticleProcessMaterial).initial_velocity_min = 3.4 + 12.0 * lean
	for s in _steam:
		(s.process_material as ParticleProcessMaterial).gravity = Vector3(0, 0.6, 16.0 * lean)
	_swing = lerpf(_swing, 0.0, delta * 0.8)
	var rock := 0.035 * lean
	for i in _hangers.size():
		_hangers[i].rotation.z = sin(_t * 2.1 + i) * rock
		_hangers[i].rotation.x = sin(_t * 3.3 + i * 0.7) * rock * 0.6 + sin(_t * 5.0) * _swing
	for car in lamps:
		for L in lamps[car]:
			var f: float = 0.93 + 0.05 * sin(_t * 13.0 + L.phase) + 0.05 * sin(_t * 29.0 + L.phase * 3.0)
			L.light.light_energy = L.base * f * float(dim[car])
			L.light.light_color = tint[car]
	firebox.light_energy = 3.2 * (0.85 + 0.2 * sin(_t * 9.0) * sin(_t * 23.0) + 0.1 * sin(_t * 41.0))
	bell.rotation.x = lerpf(bell.rotation.x, sin(_t * 1.7) * 0.05 * lean, delta * 2.0) + sin(_t * 6.0) * _ring * 0.5
	_ring = move_toward(_ring, 0.0, delta * 0.5)


var _ring := 0.0

func ring() -> void:
	_ring = 1.0


## The train checks: every lamp goes swinging.
func jolt() -> void:
	_swing = 0.4


func set_smoke(on: bool) -> void:
	_smoke.emitting = on
