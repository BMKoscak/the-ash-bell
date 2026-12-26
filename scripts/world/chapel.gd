class_name Chapel
extends Node3D
## Red Hollow's chapel, built in Blender (tools/blender/build_chapel.py): a nave you can walk into,
## the Ash Bell turning in its open tower with a rope to pull, and the crypt under the altar step,
## a real stair and passage in the ground. Local space: the middle of the front door sill at
## ground level, the nave running toward -Z. The kit's own numbers are repeated here for the colliders.

signal rope_pulled

const KIT := "res://assets/models/town/chapel.glb"
const AT := Vector3(0.0, 0.0, -32.4)
const FLOOR := 0.35
const CHANCEL := 0.65
const X := 4.2
const Y0 := 2.85          # nave front wall
const Y1 := 16.05         # nave back wall
const TOWER := Vector2(3.5, 3.0)
const MOUTH := Rect2(-0.74, 8.3, 1.48, 3.25)
const STEP_AT := 12.5     # chancel step
const BELL_Y := 11.3
const ROPE := Vector3(0.58, 0.0, -2.22)
const RISE := 0.2
const RUN := 0.29
const STEPS := 25
const DEEP := FLOOR - RISE * STEPS
const FOOT := 8.3 + RUN * STEPS
const HALF := 1.3         # passage half width
const OSSUARY := Vector2(4.6, FOOT + 28.6)
const OSSUARY_R := 4.3
const GATE := Vector2(4.6, FOOT + 41.0)
const COAT := Vector3(-3.0, CHANCEL, -15.82)
const HYMNAL := Vector3(1.9, CHANCEL, -14.9)

var main: Node
var bell: AshBell
var alive := true
var has_crypt := false
var crypt_open := false
var locked := ""              # why the doors will not move, or empty
var doors_open := false
var gate: Node3D
var _doors: Array = []        # [hinge, side, shape]
var _slab: Node3D
var _slab_shape: CollisionShape3D
var _sun_glass: SpotLight3D
var _torches: Array = []      # [root, light, fire, lit]
var _lights: Array = []       # [light, energy, phase]
var _flames: Array = []
var _rope: Node3D
var _rope_y := 0.0
var _creak: AudioStreamPlayer3D
var _path: Array[Vector2] = []
var _t := 0.0
var _slam_at := -1.0
var _sun_e := -1.0
var _deep := 0.0
var _was_deep := false
var _sky: Array = []
var _lantern_e := -1.0


static func build(m: Node, opts := {}) -> Chapel:
	var c := Chapel.new()
	c.name = "Chapel"
	c.main = m
	c.alive = opts.get("alive", true)
	c.has_crypt = opts.get("crypt", false)
	c.set_meta("no_auto_collide", true)
	c.position = AT
	m.level_root.add_child(c)
	c._shell()
	c._furnish(opts.get("coat", false))
	c._lay_slab()
	if opts.get("bell", true):
		c._hang_bell()
	if c.has_crypt:
		c._crypt()
	c._light_it(opts.get("night", false))
	return c


# ------------------------------------------------------------------ building

func _box(body: StaticBody3D, size: Vector3, pos: Vector3, rot := Vector3.ZERO) -> CollisionShape3D:
	var cs := CollisionShape3D.new()
	var b := BoxShape3D.new()
	b.size = size
	cs.shape = b
	cs.position = pos
	cs.rotation = rot
	body.add_child(cs)
	return cs


func _body(named: String) -> StaticBody3D:
	var b := StaticBody3D.new()
	b.name = named
	add_child(b)
	return b


func _put(piece: String, at: Vector3, yaw := 0.0) -> Node3D:
	return PropKit.place(self, piece, at, yaw, KIT)


func _shell() -> void:
	var model := _put("chapel", Vector3.ZERO)
	for mi in model.find_children("*", "MeshInstance3D", true, false):
		if String(mi.name).contains("chapel_mesh"):
			(mi as MeshInstance3D).material_overlay = Realism.grime_overlay()
		if not alive:       # nothing shines through that glass but rock
			for i in (mi as MeshInstance3D).mesh.get_surface_count():
				var sm := (mi as MeshInstance3D).mesh.surface_get_material(i) as BaseMaterial3D
				if sm and sm.resource_name.contains("glass"):
					sm = sm.duplicate()
					sm.emission_energy_multiplier *= 0.05
					sm.albedo_color = Color(0.45, 0.45, 0.45)
					(mi as MeshInstance3D).set_surface_override_material(i, sm)
	var walls := _body("Chapel boards wall")
	var h := 6.0
	for s in [-1.0, 1.0]:
		_box(walls, Vector3(0.2, h, Y1 - Y0), Vector3(s * (X - 0.1), h * 0.5, -(Y0 + Y1) * 0.5))
		_box(walls, Vector3(X - TOWER.x * 0.5, h, 0.2), Vector3(s * (X + TOWER.x * 0.5) * 0.5, h * 0.5, -Y0 - 0.1))
		_box(walls, Vector3(0.2, 12.0, TOWER.y), Vector3(s * (TOWER.x * 0.5 - 0.1), 6.0, -TOWER.y * 0.5))
		_box(walls, Vector3(TOWER.x * 0.5 - 0.82, 12.0, 0.2), Vector3(s * (TOWER.x * 0.5 + 0.82) * 0.5, 6.0, -0.1))
		_box(walls, Vector3(TOWER.x * 0.5 - 1.0, h, 0.24), Vector3(s * (TOWER.x * 0.5 + 1.0) * 0.5, h * 0.5, -Y0 - 0.1))
		_box(walls, Vector3(X - 0.3 - 1.05, 1.1, 0.2), Vector3(s * (X - 0.3 + 1.05) * 0.5, FLOOR + 0.55, -(STEP_AT + 0.5)))
	_box(walls, Vector3(X * 2.0, h, 0.2), Vector3(0, h * 0.5, -Y1 + 0.1))
	_box(walls, Vector3(1.64, 9.0, 0.2), Vector3(0, FLOOR + 2.6 + 4.5, -0.1))
	_box(walls, Vector3(2.0, 3.0, 0.24), Vector3(0, FLOOR + 3.1 + 1.5, -Y0 - 0.1))
	var f := _body("Chapel wood floor")
	var plank := func(x0: float, x1: float, a: float, b: float, thick := 0.3, top := FLOOR) -> void:
		_box(f, Vector3(x1 - x0, thick, b - a), Vector3((x0 + x1) * 0.5, top - thick * 0.5, -(a + b) * 0.5))
	var m := MOUTH
	plank.call(-X, m.position.x, Y0, Y1)
	plank.call(m.end.x, X, Y0, Y1)
	plank.call(m.position.x, m.end.x, 0.0, m.position.y)
	plank.call(m.position.x, m.end.x, m.end.y, Y1, 0.07)
	plank.call(-TOWER.x * 0.5, m.position.x, 0.0, Y0)
	plank.call(m.end.x, TOWER.x * 0.5, 0.0, Y0)
	plank.call(-X, X, STEP_AT + 0.32, Y1, 0.3, CHANCEL)
	var a := atan2(0.3, 0.55)
	_box(f, Vector3(X * 2.0, 0.05, 0.63), Vector3(0, FLOOR + 0.15 - 0.025, -(STEP_AT + 0.06)), Vector3(a, 0, 0))
	var out := atan2(FLOOR, 0.95)
	_box(f, Vector3(2.7, 0.05, 1.02), Vector3(0, FLOOR * 0.5 - 0.02, 0.47), Vector3(out, 0, 0))
	for s in [-1.0, 1.0]:
		var hinge := model.find_child("door_l" if s < 0.0 else "door_r", true, false) as Node3D
		var leaf := StaticBody3D.new()
		leaf.name = "Chapel door wood"
		hinge.add_child(leaf)
		var cs := _box(leaf, Vector3(0.79, 2.5, 0.08), Vector3(-s * 0.4, 1.25, 0))
		cs.disabled = true          # the walking map is baked with the way in open
		_doors.append([hinge, s, cs])
	(func() -> void:
		for d in _doors:
			(d[2] as CollisionShape3D).disabled = doors_open).call_deferred()
	_creak = AudioStreamPlayer3D.new()
	_creak.stream = load("res://audio/sfx/chapel_door.ogg") if ResourceLoader.exists("res://audio/sfx/chapel_door.ogg") else load("res://audio/sfx/saloon_doors.ogg")
	_creak.bus = "SFX"
	_creak.unit_size = 6.0
	_creak.position = Vector3(0, 1.4, 0)
	add_child(_creak)


func _solid(size: Vector3, at: Vector3, yaw := 0.0) -> void:
	var b := get_node_or_null("Pew wood") as StaticBody3D
	if b == null:
		b = _body("Pew wood")
	_box(b, size, at + Vector3(0, size.y * 0.5, 0), Vector3(0, yaw, 0))


func _furnish(coat: bool) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 1702
	for k in 5:
		for s in [-1.0, 1.0]:
			var d: float = Y0 + 1.0 + k * 1.02
			var at := Vector3(s * 2.45, FLOOR, -d)
			var yaw := rng.randf_range(-0.03, 0.03)
			if not alive and (k + int(s)) % 3 == 1:       # a hundred years of nobody straightening them
				yaw = rng.randf_range(-0.5, 0.5)
			var p := _put("pew", at, yaw + PI)      # backs to the door
			if not alive and k == 2 and s > 0.0:
				p.rotation = Vector3(-1.45, 0.2, 0)
				p.position += Vector3(0, 0.26, 0.2)
			_solid(Vector3(2.4, 0.95, 0.6), at, yaw)
	for k in 2:
		for s in [-1.0, 1.0]:
			_put("pew", Vector3(s * 2.95, FLOOR, -9.4 - k * 1.25), PI).scale.x = 0.82
			_solid(Vector3(2.0, 0.95, 0.6), Vector3(s * 2.95, FLOOR, -9.4 - k * 1.25))
	_put("altar", Vector3(0, CHANCEL, -14.75))
	_solid(Vector3(2.4, 1.05, 0.9), Vector3(0, CHANCEL, -14.75))
	_put("pulpit", Vector3(-2.9, CHANCEL, -13.7), 0.5)
	_solid(Vector3(1.2, 1.5, 1.2), Vector3(-2.9, CHANCEL, -13.7), 0.5)
	_put("font", Vector3(3.2, FLOOR, -4.0 + 0.55))
	_solid(Vector3(0.7, 0.95, 0.7), Vector3(3.2, FLOOR, -3.45))
	var stands := [Vector3(-1.65, CHANCEL, -14.9), Vector3(1.65 if not coat else 2.9, CHANCEL, -15.1)]
	var tall := [0.11, 0.15, 0.13, 0.17, 0.12, 0.14, 0.10]
	for at in stands:
		var st := _put("candle_stand", at)
		for k in 7:
			_flame(st, Vector3((k - 3) * 0.15, 1.335 + 0.05 * (3 - absi(k - 3)) + tall[k] + 0.012, 0.0))
	for at in [Vector3(-3.65, FLOOR, -12.0), Vector3(3.6, FLOOR, -12.1), Vector3(-1.45, FLOOR, -1.0), Vector3(0.9, 1.69, -14.42), Vector3(-0.85, 1.69, -14.4)]:
		var wax := _put("candles_wax", at, rng.randf() * TAU)
		for q in [[0.0, 0.0, 0.22], [0.09, 0.03, 0.15], [-0.08, 0.05, 0.18], [0.03, -0.09, 0.1], [-0.06, -0.07, 0.13]]:
			_flame(wax, Vector3(q[0], q[2] + 0.012, -q[1]))
	if alive:
		for z in [-5.6, -10.4]:
			PropKit.place(self, "wheel_lamp", Vector3(0, 4.9, z), 0.3, Interiors.KIT)
	if coat:
		_put("priest_coat", COAT).name = "Sandoval's coat"
		var tbl := PropKit.scan(self, "small_wooden_table_01", HYMNAL, 0.2)
		PropKit.place(self, "open_book", HYMNAL + Vector3(0, PropKit.top_of(tbl) + 0.005, 0), 0.3, PropKit.CINDER).name = "Hymnal"
		_solid(Vector3(0.6, 0.75, 0.6), HYMNAL)


func _flame(under: Node3D, at: Vector3) -> void:
	var f := CandleFlame.make(0.055, false)
	f.position = at
	under.add_child(f)
	_flames.append(f)


func _lamp(at: Vector3, color: Color, energy: float, reach: float, shadow := false) -> OmniLight3D:
	var l := OmniLight3D.new()
	l.position = at
	l.light_color = color
	l.light_energy = energy
	l.omni_range = reach
	l.omni_attenuation = 1.2
	l.light_volumetric_fog_energy = 0.4
	l.shadow_enabled = shadow and int(Settings.data.get("quality", 2)) >= 1
	l.distance_fade_enabled = true
	l.distance_fade_begin = 26.0
	l.distance_fade_length = 8.0
	l.distance_fade_shadow = 14.0
	add_child(l)
	_lights.append([l, energy, randf() * TAU])
	return l


func _light_it(night: bool) -> void:
	var warm := Color(1.0, 0.64, 0.34)
	_lamp(Vector3(0.0, 2.5, -13.7), warm, 1.5, 7.5, true).name = "Altar light"
	if alive:
		_lamp(Vector3(0.0, 3.9, -5.6), warm, 1.5, 8.0)
		_lamp(Vector3(0.0, 3.9, -10.4), warm, 1.3, 8.0)
		_lamp(Vector3(-0.9, 1.4, -1.1), warm, 0.55, 5.0)
	if bell:
		var up := _lamp(Vector3(-1.3, 9.95, -1.7), warm, 1.6, 5.5)
		up.name = "Belfry lantern"
		up.distance_fade_begin = 90.0
		PropKit.scan(self, "vintage_oil_lamp", Vector3(-1.3, 9.67, -1.7), 0.4, 1.0)
	# What little light the walls let in is the room's own, not the sky's.
	_probe(Vector3(0, 4.6, -(Y0 + Y1) * 0.5), Vector3(X * 2.0 - 0.3, 9.0, Y1 - Y0 - 0.2), Color(0.55, 0.42, 0.33) if not night else Color(0.40, 0.35, 0.36), 0.36 if alive else 0.14)
	_probe(Vector3(0, 5.6, -1.45), Vector3(TOWER.x - 0.3, 10.8, TOWER.y - 0.2), Color(0.5, 0.42, 0.36), 0.30 if alive else 0.12)
	if not alive:
		return
	# The low sun, or the moon, laid through the lancets onto the floor.
	var sun: DirectionalLight3D = main.sun_light
	var dir := -sun.global_transform.basis.z
	var side := -1.0 if dir.x > 0.0 else 1.0
	_sun_glass = SpotLight3D.new()
	_sun_glass.name = "Light through the glass"
	_sun_glass.light_projector = load("res://assets/textures/glass_gobo.png")
	_sun_glass.light_color = Color(1.0, 0.86, 0.68) if not night else Color(0.55, 0.68, 1.0)
	_sun_glass.light_energy = 14.0 if not night else 3.0
	_sun_glass.light_volumetric_fog_energy = 2.2 if not night else 2.0
	_sun_glass.spot_range = 17.0
	_sun_glass.spot_angle = 30.0
	_sun_glass.spot_attenuation = 0.4
	_sun_glass.spot_angle_attenuation = 0.2
	_sun_glass.shadow_enabled = false
	_sun_glass.distance_fade_enabled = true
	_sun_glass.distance_fade_begin = 24.0
	_sun_glass.distance_fade_length = 6.0
	# Only the chapel itself catches it: there is no shadow to keep it out of the ground below.
	_sun_glass.light_cull_mask = 1 << 12
	for mi in find_children("*", "VisualInstance3D", true, false):
		if not String(mi.name).begins_with("crypt"):
			(mi as VisualInstance3D).layers |= 1 << 12
	add_child(_sun_glass)
	_sun_glass.position = Vector3(side * 10.4, 7.2, -8.2)
	_sun_glass.look_at(global_transform * Vector3(-side * 1.2, 0.4, -8.2), Vector3.UP)


func _probe(at: Vector3, size: Vector3, ambient: Color, energy: float) -> void:
	var p := ReflectionProbe.new()
	p.position = at
	p.size = size
	p.interior = true
	p.box_projection = true
	p.ambient_mode = ReflectionProbe.AMBIENT_COLOR
	p.ambient_color = ambient
	p.ambient_color_energy = energy
	p.max_distance = 30.0
	p.intensity = 0.6
	p.blend_distance = 0.1
	add_child(p)


func _hang_bell() -> void:
	bell = AshBell.new()
	bell.name = "Ash Bell"
	bell.tower = true
	bell.position = Vector3(0, BELL_Y, -TOWER.y * 0.5)
	add_child(bell)
	_rope = _put("chapel_rope", Vector3(ROPE.x, BELL_Y, ROPE.z))
	_rope_y = BELL_Y


# ------------------------------------------------------------------ the crypt

## The middle of the passage as the kit lays it: a spline through four points.
func _spine() -> void:
	var pts: Array[Vector2] = [Vector2(0, FOOT), Vector2(0, FOOT + 9.0), Vector2(4.6, FOOT + 16.5), Vector2(4.6, FOOT + 24.0)]
	for i in 3:
		var a := pts[maxi(0, i - 1)]
		var d := pts[mini(3, i + 2)]
		for k in 26:
			_path.append(pts[i].cubic_interpolate(pts[i + 1], a, d, k / 26.0))
	_path.append(pts[3])


func _along(s: float) -> Array:
	var run := 0.0
	for i in _path.size() - 1:
		var l := _path[i].distance_to(_path[i + 1])
		if run + l >= s:
			var t := (_path[i + 1] - _path[i]) / l
			return [_path[i] + t * (s - run), t, Vector2(t.y, -t.x)]
		run += l
	var e := (_path[-1] - _path[-2]).normalized()
	return [_path[-1], e, Vector2(e.y, -e.x)]


func _crypt() -> void:
	_spine()
	var model := _put("crypt", Vector3.ZERO)
	for mi in model.find_children("*", "MeshInstance3D", true, false):
		var g := mi as GeometryInstance3D
		var web := String(mi.name).contains("web")
		g.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF if web else GeometryInstance3D.SHADOW_CASTING_SETTING_DOUBLE_SIDED
		if web:
			var wm := StandardMaterial3D.new()
			wm.albedo_texture = load("res://assets/textures/cobweb.png")
			wm.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
			wm.cull_mode = BaseMaterial3D.CULL_DISABLED
			wm.roughness = 1.0
			wm.backlight_enabled = true
			wm.backlight = Color(0.3, 0.25, 0.2)
			g.material_override = wm
	var b := _body("Crypt stone")
	var run := RUN * STEPS
	var drop := RISE * STEPS
	var tilt := atan2(drop, run)
	_box(b, Vector3(1.7, 0.3, Vector2(run, drop).length() + 0.3), Vector3(0, FLOOR - drop * 0.5 - 0.15 / cos(tilt) + 0.03, -(8.3 + run * 0.5)), Vector3(-tilt, 0, 0))
	for s in [-1.0, 1.0]:
		_box(b, Vector3(0.3, 6.4, run + 0.7), Vector3(s * 0.96, FLOOR - 3.35, -(8.3 + run * 0.5 + 0.1)))
		_box(b, Vector3(0.75, 3.0, 0.3), Vector3(s * 1.13, DEEP + 1.5, -(FOOT + 0.28)))
		_box(b, Vector3(0.3, 3.0, 0.5), Vector3(OSSUARY.x + s * (HALF + 0.17), DEEP + 1.5, -(OSSUARY.y - OSSUARY_R + 0.3)))
		_box(b, Vector3(0.3, 3.0, GATE.y - OSSUARY.y - OSSUARY_R + 0.6), Vector3(OSSUARY.x + s * (HALF + 0.12), DEEP + 1.5, -(GATE.y + OSSUARY.y + OSSUARY_R) * 0.5))
	_box(b, Vector3(1.8, 6.0, 0.3), Vector3(0, FLOOR - 3.2, -8.14))
	_box(b, Vector3(16.0, 0.4, GATE.y - FOOT + 4.0), Vector3(3.5, DEEP - 0.2, -(GATE.y + FOOT) * 0.5))
	for i in range(0, _path.size() - 1, 3):
		var j := mini(i + 3, _path.size() - 1)
		var d := _path[j] - _path[i]
		var n := Vector2(d.y, -d.x).normalized()
		var c := (_path[i] + _path[j]) * 0.5
		for s in [-1.0, 1.0]:
			var p: Vector2 = c + n * s * (HALF + 0.1)
			_box(b, Vector3(0.3, 3.0, d.length() + 0.25), Vector3(p.x, DEEP + 1.5, -p.y), Vector3(0, -atan2(d.x, d.y), 0))
	for i in 28:
		var a := TAU * (i + 0.5) / 28.0
		if absf(sin(a)) > cos(asin(HALF / OSSUARY_R)) + 0.005:
			continue
		_box(b, Vector3(0.6, 3.0, 1.05), Vector3(OSSUARY.x + cos(a) * (OSSUARY_R + 0.02), DEEP + 1.5, -(OSSUARY.y + sin(a) * (OSSUARY_R + 0.02))), Vector3(0, a, 0))
	_box(b, Vector3(1.3, 1.0, 2.4), Vector3(OSSUARY.x, DEEP + 0.5, -OSSUARY.y))
	gate = Node3D.new()
	gate.name = "Gate to Cinder Rest"
	gate.position = Vector3(GATE.x - 0.71, DEEP, -GATE.y)
	add_child(gate)
	PropKit.place(gate, "crypt_gate", Vector3.ZERO, 0.0, KIT)
	_box(b, Vector3(2.0, 2.6, 0.3), Vector3(GATE.x, DEEP + 1.3, -GATE.y - 0.05))
	# Torches on the ribs, turn about; two in the ossuary, two in the old cutting, one on the stair.
	var sides := [1.0, -1.0, 1.0, -1.0]
	for k in 4:
		var q := _along(1.3 + 5.2 * k)
		var out: Vector2 = q[2] * sides[k]
		var p: Vector2 = q[0] + out * (HALF - 0.14)
		_torch(Vector3(p.x, DEEP + 1.72, -p.y), Vector3(-out.x, 0, out.y))
	for a in [PI * 0.125, PI * 0.875, PI * 1.125, PI * 1.875]:
		_torch(Vector3(OSSUARY.x + cos(a) * 3.96, DEEP + 1.9, -(OSSUARY.y + sin(a) * 3.96)), Vector3(-cos(a), 0, sin(a)))
	_torch(Vector3(-0.72, FLOOR - 0.75, -12.0), Vector3(1, 0, 0))
	_torch(Vector3(GATE.x - 1.2, DEEP + 1.75, -(GATE.y - 4.6)), Vector3(1, 0, 0))
	_torch(Vector3(GATE.x + 1.08, DEEP + 1.95, -(GATE.y - 0.34)), Vector3(0, 0, 1))
	for at in [Vector3(OSSUARY.x - 0.3, DEEP + 0.965, -OSSUARY.y + 0.85), Vector3(OSSUARY.x + 0.28, DEEP + 0.965, -OSSUARY.y - 0.8), Vector3(OSSUARY.x + 1.6, DEEP, -OSSUARY.y - 2.6)]:
		var wax := _put("candles_wax", at, randf() * TAU)
		for r in [[0.0, 0.0, 0.22], [-0.08, 0.05, 0.18], [-0.06, -0.07, 0.13]]:
			_flame(wax, Vector3(r[0], r[2] + 0.012, -r[1]))
	_lamp(Vector3(OSSUARY.x, DEEP + 1.7, -OSSUARY.y), Color(1.0, 0.62, 0.32), 0.7, 5.0)
	_probe(Vector3(2.3, DEEP + 2.0, -(FOOT + GATE.y) * 0.5), Vector3(14.0, 4.2, GATE.y - FOOT + 3.0), Color(0.34, 0.24, 0.17), 0.13)
	_probe(Vector3(0, FLOOR - 2.6, -(8.3 + run * 0.5 + 0.6)), Vector3(2.4, 4.9, run + 0.6), Color(0.36, 0.26, 0.18), 0.16)
func _lay_slab() -> void:
	_slab = _put("crypt_slab", Vector3(0, FLOOR + 0.045, -(MOUTH.position.y + MOUTH.size.y * 0.5)))
	var top := _body("Crypt slab stone")
	_slab_shape = _box(top, Vector3(1.5, 0.2, 3.29), Vector3(0, FLOOR - 0.08, _slab.position.z))


func _torch(at: Vector3, facing: Vector3) -> void:
	var r := _put("crypt_torch", at, atan2(facing.x, facing.z))
	var fire := Vfx.fire(Vector3(0, 0.02, 0.2), 0.07, 0.34, 9)
	# Low vaults: a full plume would climb through the floor and stand in front of the altar.
	var soot := fire.get_node_or_null("Smoke") as GPUParticles3D
	if soot:
		soot.free()
	r.add_child(fire)
	fire.visible = false
	fire.emitting = false
	var l := OmniLight3D.new()
	l.light_color = Color(1.0, 0.56, 0.24)
	l.light_energy = 0.0
	l.omni_range = 7.0
	l.omni_attenuation = 1.1
	l.light_volumetric_fog_energy = 0.6
	l.shadow_enabled = int(Settings.data.get("quality", 2)) >= 1
	l.distance_fade_enabled = true
	l.distance_fade_begin = 15.0
	l.distance_fade_length = 5.0
	l.distance_fade_shadow = 8.0
	l.position = Vector3(0, 0.24, 0.3)
	r.add_child(l)
	_torches.append([r, l, fire, false])


# ------------------------------------------------------------------ what a hand can do here

func local(p: Vector3) -> Vector3:
	return to_local(p)


func inside(p: Vector3) -> bool:
	var q := to_local(p)
	return absf(q.x) < X and q.z < 0.0 and q.z > -Y1 and q.y > -0.3


## Which echo belongs here: "nave", "crypt" or "" outside.
func where(p: Vector3) -> String:
	return "crypt" if underground(p) else ("nave" if inside(p) else "")


func underground(p: Vector3) -> bool:
	return has_crypt and to_local(p).y < -0.4 and to_local(p).z < -8.3


func at_doors(p: Vector3) -> bool:
	var q := to_local(p)
	return not doors_open and absf(q.x) < 1.3 and q.z > -1.7 and q.z < 1.9


func at_rope(p: Vector3) -> bool:
	return bell != null and Vector2(p.x - AT.x - ROPE.x, p.z - AT.z - ROPE.z).length() < 1.5 and to_local(p).y > -0.3


func at_slab(p: Vector3) -> bool:
	var q := to_local(p)
	return has_crypt and not crypt_open and absf(q.x) < 2.4 and q.z < -6.9 and q.z > -12.8


func at_gate(p: Vector3) -> bool:
	var q := to_local(p)
	return has_crypt and q.y < DEEP + 1.5 and Vector2(q.x - GATE.x, q.z + GATE.y).length() < 2.2


func rope_hand() -> Vector3:
	return to_global(Vector3(ROPE.x, FLOOR + 1.35, ROPE.z))


func open_doors(burst := false) -> void:
	if doors_open:
		return
	doors_open = true
	_creak.pitch_scale = 1.35 if burst else randf_range(0.95, 1.05)
	_creak.play()
	for d in _doors:
		(d[2] as CollisionShape3D).set_deferred("disabled", true)
		var tw := create_tween()
		tw.tween_property(d[0], "rotation:y", -d[1] * deg_to_rad(88.0), 0.35 if burst else 1.5).set_trans(Tween.TRANS_BACK if burst else Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
	if burst:
		main._dust_puff(to_global(Vector3(0, 0.6, 0.5)))


func shut_doors(quick := true) -> void:
	if not doors_open:
		return
	doors_open = false
	for d in _doors:
		var tw := create_tween()
		tw.tween_property(d[0], "rotation:y", 0.0, 0.28 if quick else 1.4).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
		tw.tween_callback(func() -> void: (d[2] as CollisionShape3D).disabled = doors_open)
	get_tree().create_timer(0.27, false).timeout.connect(func() -> void: main.play_sfx_at(preload("res://audio/sfx/deep_knock.wav"), to_global(Vector3(0, 1.4, 0)), -3.0, 1.5))


## Shuts them behind whoever just walked out, once the doorway is clear.
func shut_after(seconds: float) -> void:
	_slam_at = _t + seconds


## One pull on the rope. The bell answers in its own time.
func pull() -> void:
	bell.ring(0.54, 1.5)
	rope_pulled.emit()


## The slab drops a hand's breadth and grinds back under the nave floor.
func open_slab(seconds := 6.5) -> void:
	if crypt_open or not has_crypt:
		return
	crypt_open = true
	var home := _slab.position
	if seconds <= 0.0:
		_slab.visible = false
		_slab_shape.set_deferred("disabled", true)
		return
	var tw := create_tween()
	tw.tween_property(_slab, "position:y", home.y - 0.26, seconds * 0.22).set_trans(Tween.TRANS_BOUNCE).set_ease(Tween.EASE_OUT)
	tw.tween_interval(seconds * 0.06)
	tw.tween_property(_slab, "position:z", home.z + 3.27, seconds * 0.72).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	tw.tween_callback(func() -> void:
		_slab.visible = false
		_slab_shape.disabled = true)
	for k in 7:
		get_tree().create_timer(seconds * (0.05 + 0.13 * k), false).timeout.connect(func() -> void:
			main._dust_puff(to_global(Vector3(0.72 * (1.0 if k % 2 else -1.0), FLOOR, home.z + 1.2 - k * 0.38)), 0.2))


func light_torches() -> void:
	for t in _torches:
		_ignite(t, false)


func _ignite(t: Array, loud := true) -> void:
	if t[3]:
		return
	t[3] = true
	t[2].visible = true
	t[2].emitting = true
	if loud:
		main.play_sfx_at(preload("res://audio/sfx/fire_ignite.wav"), (t[0] as Node3D).global_position, -9.0, randf_range(1.1, 1.3))
	var l: OmniLight3D = t[1]
	var tw := create_tween()
	tw.tween_property(l, "light_energy", 2.6, 0.14)
	tw.tween_property(l, "light_energy", 1.55, 0.7)
	tw.tween_callback(func() -> void: _lights.append([l, 1.55, randf() * TAU]))


func open_gate(seconds := 1.6) -> void:
	main.play_sfx_at(_creak.stream, gate.global_position + Vector3(0.7, 1.2, 0), 0.0, 0.7)
	create_tween().tween_property(gate, "rotation:y", deg_to_rad(68.0), seconds).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)


## Puts lamps and flames out, or lights them again (the buried town keeps its own hours).
func set_lit(on: bool) -> void:
	for f in _flames:
		f.visible = on
	for l in _lights:
		l[0].visible = on


func _process(delta: float) -> void:
	_t += delta
	for l in _lights:
		l[0].light_energy = l[1] * (1.0 + 0.07 * sin(_t * 8.3 + l[2]) + 0.05 * sin(_t * 19.1 + l[2] * 2.3))
	if _rope and bell:
		_rope.position.y = _rope_y + sin(bell.theta) * 0.72
		_rope.rotation.z = sin(_t * 1.1) * 0.0016 + bell.omega * 0.0022
	if _slam_at > 0.0 and _t > _slam_at:
		var clear := true
		for n in get_tree().get_nodes_in_group("enemy") + get_tree().get_nodes_in_group("player"):
			var q := to_local((n as Node3D).global_position)
			clear = clear and not (absf(q.x) < 1.6 and q.z < 0.8 and q.z > -Y1)
		if clear:
			_slam_at = -1.0
			shut_doors()
	var p: Node3D = main.player
	if p == null:
		return
	var at := p.global_position
	# Under six metres of rock there is no moon, and a lantern in a closet does not need to be a bonfire.
	var sun: DirectionalLight3D = main.sun_light
	if has_crypt and sun:
		if _sun_e < 0.0:
			_sun_e = sun.light_energy
		var cam := get_viewport().get_camera_3d()
		_deep = move_toward(_deep, 1.0 if cam and underground(cam.global_position) else 0.0, delta * 1.6)
		if _deep > 0.0 or _was_deep:
			sun.light_energy = _sun_e * (1.0 - _deep)
			sun.visible = _deep < 1.0
			_was_deep = _deep > 0.0
			# Nor any sky: what is left between the torches is brown dark, not blue.
			var env: Environment = main.world_environment.environment
			if _sky.is_empty():
				_sky = [env.ambient_light_sky_contribution, env.ambient_light_color, env.ambient_light_energy, env.sdfgi_energy]
			env.ambient_light_sky_contribution = lerpf(_sky[0], 0.0, _deep)
			env.ambient_light_color = (_sky[1] as Color).lerp(Color(0.42, 0.28, 0.18), _deep)
			env.ambient_light_energy = lerpf(_sky[2], 0.10, _deep)
			env.sdfgi_energy = lerpf(_sky[3], 0.0, _deep)
	var lantern := p.get_node_or_null("Eli's lantern") as OmniLight3D
	if lantern:
		if _lantern_e < 0.0:
			_lantern_e = lantern.light_energy
		var q0 := to_local(at)
		var near := absf(q0.x) < X and q0.z < 2.5 and q0.z > -Y1
		lantern.light_energy = move_toward(lantern.light_energy, _lantern_e * (0.28 if near else 1.0), delta * 1.2)
	if underground(at):
		for t in _torches:
			if not t[3] and (t[0] as Node3D).global_position.distance_to(at) < 6.5:
				_ignite(t)
	if not doors_open and locked == "":
		for e in get_tree().get_nodes_in_group("enemy"):
			var q := to_local((e as Node3D).global_position)
			if e.get("active") and not e.get("dead") and absf(q.x) < 1.2 and absf(q.z) < 1.5:
				open_doors(true)
				break
