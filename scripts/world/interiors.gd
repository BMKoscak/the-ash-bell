class_name Interiors
extends Node3D
## The rooms behind Red Hollow's open doors: saloon, general store, jail, the Grand Hotel on two
## floors, Wren's gunsmith shop and the train depot. The hollow shells come from
## tools/blender/build_town.py and build_rooms.py, the furniture from build_interiors.py and build_rooms.py. Local
## space is the building's own: street door toward +Z, floor at FLOOR.

const KIT := "res://assets/models/town/interiors.glb"
const NEW := "res://assets/models/town/rooms.glb"
const FLOOR := 0.335
const UPSTAIRS := 3.655          # the hotel's second floor
const CEILING := 3.44
const WALL := 0.2
## Door centre and clear width along the front, in local x. Under 1.5 m the walking map closes up.
const ROOMS := {"saloon": Vector2(0.0, 1.5), "general_store": Vector2(0.0, 1.6), "sheriff": Vector2(-0.72, 1.6),
	"hotel": Vector2(0.0, 1.6), "gunsmith": Vector2(-2.18, 1.3), "depot": Vector2(99, 0)}
## Rummaged finds, one or two a room: what, how many, where.
const FINDS := {
	"saloon": [["tonic", 1, Vector3(-1.2, 1.44, -3.1)]],
	"general_store": [["cartridges", 6, Vector3(1.6, 1.3, -2.45)], ["tonic", 1, Vector3(-4.2, FLOOR, 3.6)]],
	"sheriff": [["cartridges", 8, Vector3(-2.7, 1.15, -2.5)]],
	"hotel": [["tonic", 1, Vector3(-6.3, 4.45, 1.55)], ["cartridges", 6, Vector3(-4.7, 4.5, -4.5)]],
	"gunsmith": [["cartridges", 12, Vector3(0.9, 1.32, -3.75)]],
	"depot": [["tonic", 1, Vector3(2.75, 0.62, -1.7)], ["cartridges", 6, Vector3(-2.6, 1.2, -5.6)]],
}

const PIANO := Vector3(6.0, 1.2, 0.6)

var id := ""
var _creak: AudioStreamPlayer3D
var _piano: AudioStreamPlayer3D
var _hinges: Array = []     # [node, side, angle, speed]


static func has_room(building: String) -> bool:
	return ROOMS.has(building)


## Walls, floor and ceiling as separate colliders in place of one solid block.
static func shell_collision(body: StaticBody3D, building: String, w: float, d: float, wall_h: float) -> void:
	var gap: Vector2 = ROOMS[building]
	var floor_body := StaticBody3D.new()
	floor_body.name = "Room floor"
	body.add_child(floor_body)
	_box(floor_body, Vector3(w, 0.4, d), Vector3(0, FLOOR - 0.2, 0))
	# A sliver of ramp takes the sill, so nobody trips on the way in.
	var rise := FLOOR - 0.22
	var run := 0.42
	_box(floor_body, Vector3(gap.y, 0.05, sqrt(rise * rise + run * run)), Vector3(gap.x, 0.22 + rise * 0.5 - 0.025, d * 0.5 + run * 0.5), atan2(rise, run))
	var h := wall_h + 0.4
	_box(body, Vector3(WALL, h, d), Vector3(-w * 0.5 + WALL * 0.5, h * 0.5, 0))
	_box(body, Vector3(WALL, h, d), Vector3(w * 0.5 - WALL * 0.5, h * 0.5, 0))
	_box(body, Vector3(w, h, WALL), Vector3(0, h * 0.5, -d * 0.5 + WALL * 0.5))
	var a := gap.x - gap.y * 0.5 + w * 0.5
	var b := w * 0.5 - gap.x - gap.y * 0.5
	_box(body, Vector3(a, h, WALL), Vector3(-w * 0.5 + a * 0.5, h * 0.5, d * 0.5 - WALL * 0.5))
	_box(body, Vector3(b, h, WALL), Vector3(w * 0.5 - b * 0.5, h * 0.5, d * 0.5 - WALL * 0.5))
	var head := 2.75
	_box(body, Vector3(gap.y, h - head, WALL), Vector3(gap.x, (h + head) * 0.5, d * 0.5 - WALL * 0.5))
	if building == "hotel":
		_upstairs(body, w, d)
		return
	_box(body, Vector3(w, h - CEILING, d), Vector3(0, (h + CEILING) * 0.5, 0))


## A straight wall on the floor plan from a to b, open where a gap [distance along, width] says so.
static func _run(body: StaticBody3D, a: Vector2, b: Vector2, y: float, h: float, gaps := [], thick := WALL) -> void:
	var dir := (b - a).normalized()
	var stops: Array = [0.0]
	for g in gaps:
		stops.append_array([g[0] - g[1] * 0.5, g[0] + g[1] * 0.5])
		var over: Vector2 = a + dir * float(g[0])
		var top := y + 2.15
		_slab(body, over, dir, g[1], (top + y + h) * 0.5, y + h - top, thick)
	stops.append(a.distance_to(b))
	for i in range(0, stops.size(), 2):
		var l: float = stops[i + 1] - stops[i]
		if l > 0.02:
			_slab(body, a + dir * (stops[i] + l * 0.5), dir, l, y + h * 0.5, h, thick)


static func _slab(body: StaticBody3D, at: Vector2, dir: Vector2, length: float, y: float, h: float, thick: float) -> void:
	var cs := CollisionShape3D.new()
	var b := BoxShape3D.new()
	b.size = Vector3(length, h, thick)
	cs.shape = b
	cs.position = Vector3(at.x, y, at.y)
	cs.rotation.y = -dir.angle()
	body.add_child(cs)


static func _prism(body: StaticBody3D, x0: float, x1: float, side: PackedVector2Array) -> void:
	var pts := PackedVector3Array()
	for p in side:
		pts.append(Vector3(x0, p.y, p.x))
		pts.append(Vector3(x1, p.y, p.x))
	var cs := CollisionShape3D.new()
	var s := ConvexPolygonShape3D.new()
	s.points = pts
	cs.shape = s
	body.add_child(cs)


## The hotel's second floor: the deck round the stairwell, the stair itself, corridor and rooms.
static func _upstairs(body: StaticBody3D, w: float, d: float) -> void:
	var deck := StaticBody3D.new()
	deck.name = "Upstairs floor wood"
	body.add_child(deck)
	var t := UPSTAIRS - CEILING
	var y := CEILING + t * 0.5
	_box(deck, Vector3(5.28 + w * 0.5, t, d), Vector3((5.28 - w * 0.5) * 0.5, y, 0))
	_box(deck, Vector3(w * 0.5 - 5.28, t, d * 0.5 + 0.05), Vector3((w * 0.5 + 5.28) * 0.5, y, (0.05 - d * 0.5) * 0.5))
	_box(deck, Vector3(w * 0.5 - 5.28, t, d * 0.5 - 3.05), Vector3((w * 0.5 + 5.28) * 0.5, y, (3.05 + d * 0.5) * 0.5))
	_prism(deck, 5.33, 6.8, PackedVector2Array([Vector2(4.42, FLOOR - 0.02), Vector2(0.05, UPSTAIRS), Vector2(0.05, FLOOR - 0.02)]))
	# Handrail, open side.
	_prism(body, 5.33, 5.41, PackedVector2Array([Vector2(4.32, FLOOR), Vector2(4.32, FLOOR + 1.2), Vector2(0.05, UPSTAIRS + 1.0), Vector2(0.05, UPSTAIRS)]))
	var h := 3.4
	_run(body, Vector2(-6.82, 0.06), Vector2(5.3, 0.06), UPSTAIRS, h, [[2.5, 1.05]], 0.14)
	_run(body, Vector2(6.82, -1.56), Vector2(-6.82, -1.56), UPSTAIRS, h, [[10.3, 1.05]], 0.14)
	_run(body, Vector2(-1.55, 5.3), Vector2(-1.55, 0.1), UPSTAIRS, h, [], 0.14)
	_run(body, Vector2(5.24, 5.3), Vector2(5.24, 0.1), UPSTAIRS, h, [], 0.14)
	_run(body, Vector2(0, -1.6), Vector2(0, -5.3), UPSTAIRS, h, [], 0.14)
	_box(body, Vector3(w, 0.4, d), Vector3(0, UPSTAIRS + h + 0.2, 0))


## Train depot: waiting room and office, town door on -X, platform on +X.
static func depot_collision(body: StaticBody3D) -> void:
	var deck := StaticBody3D.new()
	deck.name = "Depot floor boardwalk"
	body.add_child(deck)
	_box(deck, Vector3(7.0, 0.4, 15.0), Vector3(0, FLOOR - 0.2, 0))
	_box(deck, Vector3(4.4, 0.4, 19.0), Vector3(5.7, 0.325 - 0.2, 0))
	var a := atan2(0.33, 1.42)
	var l := sqrt(0.33 * 0.33 + 1.42 * 1.42)
	for s in [-1.0, 1.0]:
		_box(deck, Vector3(2.0, 0.1, l), Vector3(5.9, 0.165 - 0.05, s * (9.5 + 0.71)), s * a)
	var ramp := CollisionShape3D.new()
	var rb := BoxShape3D.new()
	rb.size = Vector3(l, 0.1, 2.0)
	ramp.shape = rb
	ramp.position = Vector3(-3.5 - 0.71, 0.17 - 0.05, 2.1)
	ramp.rotation.z = a
	deck.add_child(ramp)
	var h := 3.9
	_run(body, Vector2(3.4, 7.5), Vector2(3.4, -7.5), 0.0, h, [[5.4, 1.6]])
	_run(body, Vector2(-3.4, -7.5), Vector2(-3.4, 7.5), 0.0, h, [[9.6, 1.4]])
	_run(body, Vector2(-3.5, 7.4), Vector2(3.5, 7.4), 0.0, h)
	_run(body, Vector2(-3.5, -7.4), Vector2(3.5, -7.4), 0.0, h)
	_run(body, Vector2(3.32, -2.4), Vector2(-3.32, -2.4), FLOOR, 3.1, [[5.75, 0.95]], 0.14)
	_box(body, Vector3(7.0, 0.5, 15.0), Vector3(0, CEILING + 0.25, 0))
	for k in 6:
		_box(body, Vector3(0.18, 2.8, 0.18), Vector3(6.8, 1.7, 7.6 - k * 3.04))


static func _box(body: StaticBody3D, size: Vector3, pos: Vector3, tilt := 0.0) -> void:
	var cs := CollisionShape3D.new()
	var b := BoxShape3D.new()
	b.size = size
	cs.shape = b
	cs.position = pos
	cs.rotation.x = tilt
	body.add_child(cs)


## `alive`: lamps burn. In Cinder Rest the same rooms are a hundred years dead.
static func furnish(root: Node3D, building: String, at: Transform3D, model: Node3D, alive: bool, glow := 1.7) -> Interiors:
	var r := Interiors.new()
	r.name = "Room " + building
	r.id = building
	r.transform = at
	root.add_child(r)
	match building:
		"saloon": r._saloon()
		"general_store": r._store()
		"sheriff": r._jail()
		"hotel": r._hotel(alive)
		"gunsmith": r._gunsmith()
		"depot": r._depot()
	for side in [["swing_left", -1.0], ["swing_right", 1.0]]:
		var h := model.find_child(side[0], true, false) as Node3D
		if h:
			r._hinges.append([h, side[1], 0.0, 0.0])
	if not r._hinges.is_empty():
		r._creak = r._voice("res://audio/sfx/saloon_doors.ogg", Vector3(0, 1.4, 5.0), -6.0)
	if building == "saloon":
		r._piano = r._voice("res://audio/sfx/saloon_piano.ogg", PIANO, -2.0)
	# Nothing in here is seen from down the street, and no sun reaches it: draw it only close by.
	for mi in r.find_children("*", "MeshInstance3D", true, false):
		(mi as MeshInstance3D).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		(mi as MeshInstance3D).visibility_range_end = 48.0
	if alive:
		r._light(glow)
	else:
		for mi in r.find_children("*", "MeshInstance3D", true, false):
			for i in (mi as MeshInstance3D).mesh.get_surface_count():
				var m := (mi as MeshInstance3D).mesh.surface_get_material(i)
				if m and m.resource_name == "lamp_glow_glass":
					var cold := m.duplicate() as BaseMaterial3D
					cold.emission_enabled = false
					cold.albedo_color = Color(0.12, 0.11, 0.10)
					(mi as MeshInstance3D).set_surface_override_material(i, cold)
	return r


func _voice(path: String, at: Vector3, db: float) -> AudioStreamPlayer3D:
	var a := AudioStreamPlayer3D.new()
	a.stream = load(path)
	a.position = at
	a.volume_db = db
	a.bus = "SFX"
	a.unit_size = 5.0
	a.max_distance = 45.0
	add_child(a)
	return a


const SIZES := {"saloon": Vector2(14, 10), "general_store": Vector2(11, 10), "sheriff": Vector2(9, 9), "hotel": Vector2(14, 11), "gunsmith": Vector2(8.4, 8.6), "depot": Vector2(7, 15)}

func contains(p: Vector3) -> bool:
	var q := to_local(p)
	var s: Vector2 = SIZES[id]
	return absf(q.x) < s.x * 0.5 and absf(q.z) < s.y * 0.5 and q.y > -0.5 and q.y < 8.0


func at_piano(who: Node3D) -> bool:
	return _piano != null and not _piano.playing and who.global_position.distance_to(to_global(PIANO)) < 2.1


func play_piano() -> void:
	_piano.play()


## Lamplight where the lamps are. No shadow maps: the walls hold the reach in well enough.
func _light(energy: float) -> void:
	var at: Array = {"saloon": [Vector3(-3.0, 2.5, -0.6), Vector3(3.4, 2.4, 0.4), Vector3(-2.9, 2.2, -3.9)],
		"general_store": [Vector3(0.2, 2.4, 0.4), Vector3(-1.0, 2.3, -3.6)], "sheriff": [Vector3(-1.9, 1.9, -1.9), Vector3(2.4, 2.3, 0.8)],
		"hotel": [Vector3(0.0, 2.4, 1.2), Vector3(0.55, 1.9, -2.7), Vector3(-6.0, 5.0, 1.9), Vector3(-5.4, 5.0, -4.3), Vector3(1.6, 5.7, -0.75)],
		"gunsmith": [Vector3(1.0, 2.4, 0.9), Vector3(-3.4, 1.75, 0.0), Vector3(3.3, 2.0, 2.4)],
		"depot": [Vector3(0.0, 2.5, 3.4), Vector3(1.0, 2.1, -6.2), Vector3(5.6, 2.6, 2.0)]}[id]
	for i in at.size():
		var l := OmniLight3D.new()
		l.name = "Room lamp %d" % i
		l.position = at[i]
		l.light_color = Color(1.0, 0.64, 0.34)
		l.light_energy = energy * (0.7 if i > 0 else 1.0)
		l.omni_range = 6.5
		l.omni_attenuation = 1.2
		l.light_volumetric_fog_energy = 0.3
		l.distance_fade_enabled = true
		l.distance_fade_begin = 24.0
		l.distance_fade_length = 8.0
		add_child(l)


func _put(piece: String, x: float, z: float, yaw := 0.0, y := FLOOR) -> Node3D:
	return PropKit.place(self, piece, Vector3(x, y, z), yaw, KIT)


func _new(piece: String, x: float, z: float, yaw := 0.0, y := FLOOR) -> Node3D:
	return PropKit.place(self, piece, Vector3(x, y, z), yaw, NEW)


func _seat(x: float, z: float, yaw: float, fallen := false) -> void:
	var c := _put("chair", x, z, yaw)
	if fallen:
		c.rotation = Vector3(-PI * 0.5, yaw, 0)
		c.position.y = FLOOR + 0.22


func _table(x: float, z: float, seats: Array, turn := 0.0) -> void:
	_put("poker_table", x, z, turn)
	for a in seats:
		_seat(x + sin(a) * 0.98, z + cos(a) * 0.98, a + PI)


func _saloon() -> void:
	_put("backbar", -2.9, -4.52)
	_put("bar", -2.9, -3.2)
	_put("spittoon", -5.4, -2.6)
	_put("spittoon", 0.35, -2.7)
	_put("piano", 6.4, 0.6, -PI * 0.5)
	_seat(5.5, 0.6, PI * 0.5)
	_put("stove", 5.9, -3.7, -0.7)
	_table(-4.4, 1.7, [0.4, 2.2, 4.4], 0.3)
	_table(2.9, 2.5, [0.9, 2.9, 5.0], 1.1)
	_table(2.6, -1.2, [1.2, 4.0], 2.0)
	_seat(0.9, 0.9, 0.7, true)
	_put("wheel_lamp", -3.2, 0.6, 0.0, CEILING)
	_put("wheel_lamp", 3.2, 0.6, 0.8, CEILING)
	_put("goods_shelf", 2.2, -4.55)
	PropKit.scan(self, "wooden_crate_02", Vector3(6.2, FLOOR, 3.9), 0.4, 1.0)
	_new("cash_register", -5.1, -3.35, PI, FLOOR + 1.093)
	_new("roulette", 4.1, -3.0, 0.0)
	_new("elk_head", -6.76, 1.6, PI * 0.5, FLOOR + 1.9)
	_new("painting_a", 6.76, 2.9, -PI * 0.5, FLOOR + 1.75)
	_new("painting_b", 6.76, -1.6, -PI * 0.5, FLOOR + 1.75)
	_new("wall_clock", 0.35, -4.74, 0.0, FLOOR + 2.0)


func _store() -> void:
	for z in [-3.0, -0.65, 1.7]:
		_put("goods_shelf", -5.05, z, PI * 0.5)
	_put("goods_shelf", -2.6, -4.56)
	_put("goods_shelf", 0.4, -4.56)
	_put("goods_shelf", 3.3, -4.56)
	_put("counter", 0.9, -2.7)
	_put("sacks", 3.9, 3.7, 0.3)
	_put("sacks", -4.0, 4.2, 2.8)
	_put("stove", 4.3, -0.4, -1.2)
	_seat(3.5, 0.6, 2.4)
	_put("wheel_lamp", 0.4, 0.6, 0.3, CEILING)
	PropKit.scan(self, "wooden_crate_01", Vector3(4.6, FLOOR, 1.9), 0.2, 1.0)
	PropKit.scan(self, "wooden_bucket_01", Vector3(-1.6, FLOOR, -1.9), 1.0, 1.0)
	PropKit.scan(self, "wooden_axe", Vector3(5.05, FLOOR, 1.0), 0.0, 1.0)
	_new("hanging_goods", 0.9, -1.5, 0.0, CEILING)
	_new("hanging_goods", -3.0, 1.8, PI * 0.5, CEILING)
	_new("cash_register", 2.05, -2.85, PI, FLOOR + 0.95)
	_new("ladder", -4.6, 3.1, PI * 0.5)
	_new("painting_b", 5.26, 2.9, -PI * 0.5, FLOOR + 1.7)


func _jail() -> void:
	# The cell takes the back right corner: bars across its front, more bars down its open side.
	var front := _put("cell", 2.6, -1.2)
	front.set_meta("no_auto_collide", true)
	var side := _put("cell", 0.9, -2.85, PI * 0.5)
	side.set_meta("no_auto_collide", true)
	var bars := StaticBody3D.new()
	bars.name = "Cell bars iron"
	add_child(bars)
	_box(bars, Vector3(2.4, 3.05, 0.08), Vector3(2.1, FLOOR + 1.5, -1.2))
	_box(bars, Vector3(0.08, 3.05, 3.4), Vector3(0.9, FLOOR + 1.5, -2.85))
	var shut := _put("cell_door", 0.9, -3.6, PI * 0.5)
	shut.set_meta("no_auto_collide", true)
	var open := _put("cell_door", 4.28, -1.15, -1.75)
	open.set_meta("no_auto_collide", true)
	_put("bunk", 2.9, -3.85)
	PropKit.scan(self, "wooden_bucket_02", Vector3(1.3, FLOOR, -1.6), 0.0, 1.0)
	_put("desk", -2.3, -2.5)
	_seat(-2.3, -3.35, 0.0)
	_put("gun_rack", -4.24, 0.4, PI * 0.5)
	_put("posters", -2.4, -4.29)
	_put("stove", 3.2, 2.9, -2.2)
	_seat(2.2, 2.2, 0.9)
	_put("spittoon", -1.2, -1.8)
	PropKit.scan(self, "vintage_oil_lamp", Vector3(-1.75, FLOOR + 0.79, -2.45), 0.4, 1.0)
	_new("wall_clock", -0.35, -4.26, 0.0, FLOOR + 1.95)
	_new("coffee_pot", 3.2, 2.9, 0.6, FLOOR + 1.05)
	_new("elk_head", -4.26, 2.7, PI * 0.5, FLOOR + 1.9)


func _hotel(alive: bool) -> void:
	_new("reception", -0.6, -2.5)
	_new("key_rack", -0.6, -5.27)
	_new("rug", -4.5, 0.6, PI * 0.5)
	_new("rug", 0.0, 2.9, PI * 0.5)
	_new("fireplace", -6.33, 0.6, PI * 0.5)
	_new("elk_head", -6.40, 0.6, PI * 0.5, FLOOR + 2.1)
	_new("settee", -3.0, 0.6, -PI * 0.5)
	_new("armchair", -4.7, 2.7, PI - 0.25)
	_new("armchair", -4.7, -1.5, 0.3)
	_new("painting_a", 5.0, -5.28, 0.0, FLOOR + 1.8)
	_new("painting_b", 6.77, -2.4, -PI * 0.5, FLOOR + 1.7)
	_new("wall_clock", 1.15, -5.28, 0.0, FLOOR + 1.95)
	_new("baggage", 4.6, -4.6, 0.2)
	_new("settee", 2.9, 4.75, PI)
	_put("spittoon", 1.5, 4.8)
	_put("wheel_lamp", 0.0, 1.2, 0.3, CEILING)
	# Number four, on the street side.
	_new("hotel_bed", -2.75, 2.55, -PI * 0.5, UPSTAIRS)
	_new("washstand", -6.52, 1.55, PI * 0.5, UPSTAIRS)
	_new("wardrobe", -6.45, 4.55, PI * 0.5, UPSTAIRS)
	_new("rug", -4.9, 2.9, PI * 0.5, UPSTAIRS)
	_put("chair", -4.2, 4.7, PI * 0.9, UPSTAIRS)
	# Number six, at the back.
	_new("hotel_bed", -1.15, -4.15, 0.0, UPSTAIRS)
	_put("desk", -5.0, -4.75, PI, UPSTAIRS)
	_put("chair", -5.0, -3.95, PI, UPSTAIRS)
	_new("washstand", -6.52, -3.6, PI * 0.5, UPSTAIRS)
	_new("baggage", -1.3, -2.3, 0.3, UPSTAIRS)
	_new("painting_b", 0.6, -0.14, PI, UPSTAIRS + 1.7)
	if alive:
		var fire := Vfx.fire(Vector3(-6.35, FLOOR + 0.22, 0.6), 0.22, 0.5, 14)
		add_child(fire)
		var glow := FireGlow.new()
		glow.position = Vector3(-5.7, FLOOR + 0.6, 0.6)
		add_child(glow)


## Wren's shop: the case across the middle, the wall of guns behind it, her bench by the door.
func _gunsmith() -> void:
	_new("gun_wall", 2.15, -4.02)
	_new("gun_counter", 1.2, -0.6)
	_new("smith_bench", -3.58, 0.6, PI * 0.5)
	_new("treadle_lathe", -3.55, -2.3, PI * 0.5)
	_new("telegraph_desk", 3.58, 1.9, -PI * 0.5)
	_seat(2.85, 1.8, PI * 0.5)
	_put("stove", -0.35, -3.35, 0.2)
	_new("coffee_pot", -0.35, -3.35, 0.4, FLOOR + 1.05)
	_new("wall_clock", 3.97, 0.0 + 3.1, -PI * 0.5, FLOOR + 2.0)
	_new("painting_b", -3.97, 2.6, PI * 0.5, FLOOR + 1.75)
	_put("wheel_lamp", 0.6, 1.2, 0.5, CEILING)
	_put("gun_rack", -2.9, -4.06)
	_seat(-2.55, -0.9, -PI * 0.5 + 0.3)
	PropKit.scan(self, "wooden_crate_01", Vector3(3.4, FLOOR, -2.0), 0.15, 1.0)
	PropKit.scan(self, "wooden_bucket_01", Vector3(-3.7, FLOOR, -0.95), 0.0, 1.0)


func _depot() -> void:
	_new("ticket_window", 0.7, -2.32)
	_new("arrivals_board", -3.27, 4.1, PI * 0.5, FLOOR + 1.75)
	_new("wall_clock", 2.45, -2.32, 0.0, FLOOR + 2.0)
	_new("wait_bench", -1.15, 5.4, PI * 0.5)
	_new("wait_bench", 1.25, 5.4, PI * 0.5)
	_put("stove", -2.55, -0.6, 1.4)
	_new("coffee_pot", -2.55, -0.6, 1.0, FLOOR + 1.05)
	_new("baggage_scale", 2.75, -1.5, -PI * 0.5)
	_new("baggage", 2.5, 0.1, -PI * 0.5)
	_put("wheel_lamp", 0.0, 3.4, 0.2, CEILING)
	# The office behind the glass.
	_new("telegraph_desk", 1.0, -6.9)
	_seat(1.0, -6.1, PI)
	_put("desk", -2.55, -5.6, PI * 0.5)
	_seat(-1.7, -5.6, PI * 0.5 + 0.2)
	_new("key_rack", 3.27, -4.9, -PI * 0.5)
	_put("goods_shelf", 1.2, -2.72, PI)
	_put("spittoon", -0.4, 3.9)
	# Out on the platform.
	_new("wait_bench", 4.2, -4.6, PI * 0.5)
	_new("baggage", 4.6, 5.2, PI * 0.5 + 0.2)
	PropKit.scan(self, "wooden_crate_01", Vector3(4.3, 0.325, 7.6), 0.3, 1.0)
	PropKit.scan(self, "wooden_crate_02", Vector3(4.35, 0.325, 8.7), 1.1, 1.0)
	for z in [-6.0, 6.0]:
		_new("track_spur", 9.5, z, PI * 0.5, 0.0)
	_new("buffer_stop", 9.5, -12.1, -PI * 0.5, 0.0)
	_new("signal_mast", 11.3, 10.4, PI, 0.0)


## Batwing doors swing off whoever pushes through and flap to a stop.
func _process(delta: float) -> void:
	if _hinges.is_empty():
		return
	var push := 0.0
	var near := 99.0
	for n in get_tree().get_nodes_in_group("enemy") + get_tree().get_nodes_in_group("player"):
		var p := to_local((n as Node3D).global_position) - Vector3(ROOMS[id].x, 0, 0)
		if p.y > 3.0 or absf(p.x) > 1.0:
			continue
		var dz := p.z - 4.9
		if absf(dz) < 0.95 and absf(dz) < near:
			near = absf(dz)
			push = (1.0 - near / 0.95) * 1.9 * (-1.0 if dz > 0.0 else 1.0)
	if absf(push) > 0.35 and not _creak.playing:
		_creak.pitch_scale = randf_range(0.93, 1.07)
		_creak.play()
	for h in _hinges:
		var want: float = push * h[1]
		h[3] += ((want - h[2]) * 60.0 - h[3] * 3.2) * delta
		h[2] += h[3] * delta
		(h[0] as Node3D).rotation.y = h[2]


## Firelight in the hotel grate.
class FireGlow extends OmniLight3D:
	var _t := randf() * 9.0

	func _ready() -> void:
		light_color = Color(1.0, 0.52, 0.22)
		omni_range = 5.5
		light_volumetric_fog_energy = 0.2
		distance_fade_enabled = true
		distance_fade_begin = 22.0
		distance_fade_length = 8.0

	func _process(delta: float) -> void:
		_t += delta
		light_energy = 1.25 + 0.22 * sin(_t * 11.0) + 0.16 * sin(_t * 17.3 + 1.0) + 0.12 * sin(_t * 5.1)
