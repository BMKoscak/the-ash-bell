class_name Interiors
extends Node3D
## The rooms behind Red Hollow's open doors: saloon, general store and jail. The hollow shells come
## from tools/blender/build_town.py, the furniture from tools/blender/build_interiors.py. Local
## space is the building's own: street door toward +Z, floor at FLOOR.

const KIT := "res://assets/models/town/interiors.glb"
const FLOOR := 0.335
const CEILING := 3.44
const WALL := 0.2
## Door centre and clear width along the front, in local x. Under 1.5 m the walking map closes up.
const ROOMS := {"saloon": Vector2(0.0, 1.5), "general_store": Vector2(0.0, 1.6), "sheriff": Vector2(-0.72, 1.6)}
## Rummaged finds, one or two a room: what, how many, where.
const FINDS := {
	"saloon": [["tonic", 1, Vector3(-1.2, 1.44, -3.1)]],
	"general_store": [["cartridges", 6, Vector3(1.6, 1.3, -2.45)], ["tonic", 1, Vector3(-4.2, FLOOR, 3.6)]],
	"sheriff": [["cartridges", 8, Vector3(-2.7, 1.15, -2.5)]],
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
	_box(body, Vector3(w, h - CEILING, d), Vector3(0, (h + CEILING) * 0.5, 0))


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


func at_piano(who: Node3D) -> bool:
	return _piano != null and not _piano.playing and who.global_position.distance_to(to_global(PIANO)) < 2.1


func play_piano() -> void:
	_piano.play()


## Lamplight where the lamps are. No shadow maps: the walls hold the reach in well enough.
func _light(energy: float) -> void:
	var at: Array = {"saloon": [Vector3(-3.0, 2.5, -0.6), Vector3(3.4, 2.4, 0.4), Vector3(-2.9, 2.2, -3.9)],
		"general_store": [Vector3(0.2, 2.4, 0.4), Vector3(-1.0, 2.3, -3.6)], "sheriff": [Vector3(-1.9, 1.9, -1.9), Vector3(2.4, 2.3, 0.8)]}[id]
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
