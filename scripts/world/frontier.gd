class_name Frontier
extends RefCounted
## The Red Hollow basin: about 1.6 km of high desert ringed by mesas, with the stage road
## and trails linking the town to the Act I sites. Heights are one analytic function
## (noise + mesa ring + buttes + washes), flattened along the roads and under each site,
## so props, collision and the mesh all agree.

const HALF := 800.0          # half the map width, metres
const STEP := 2.0            # terrain grid spacing
const CHUNK := 100.0         # chunk size, metres
const RING := Vector2(690.0, 720.0)  # mesa ring radii (x, z)
const ROAD_HALF := 4.2       # flattened half-width of the stage road

## Act I sites (see docs/ACT1_FRONTIER.md). radius = flattened pad.
const SITES := {
	"red_hollow": {"pos": Vector2(0, 0), "radius": 0.0, "title": "Red Hollow"},
	"tolland_mine": {"pos": Vector2(351, -500), "radius": 30.0, "title": "Tolland Silver Mine"},
	"railroad_cut": {"pos": Vector2(-400, -420), "radius": 34.0, "title": "Railroad Cut"},
	"dry_creek_ranch": {"pos": Vector2(-520, 60), "radius": 46.0, "title": "Dry Creek Ranch"},
	"harlan_homestead": {"pos": Vector2(-330, 430), "radius": 30.0, "title": "Harlan Homestead"},
	"san_bartolo": {"pos": Vector2(80, 540), "radius": 34.0, "title": "San Bartolo Mission", "lift": 11.0},
	"way_station": {"pos": Vector2(500, 120), "radius": 36.0, "title": "Stage Way Station"},
	"hanging_tree": {"pos": Vector2(-210, 205), "radius": 14.0, "title": "The Hanging Tree"},
}

## Buttes inside the basin: landmarks to navigate by. (x, z, radius, height)
const BUTTES := [
	Vector4(260, -170, 46, 38), Vector4(-250, -130, 36, 54), Vector4(310, 380, 52, 28),
	Vector4(-420, -170, 30, 44), Vector4(150, 300, 24, 22),
]

## Roads as polylines (x, z). The first is the stage road.
const ROADS := [
	[Vector2(0, 44), Vector2(28, 105), Vector2(150, 150), Vector2(330, 132), Vector2(500, 120), Vector2(640, 104)],
	[Vector2(0, 44), Vector2(-18, 160), Vector2(26, 330), Vector2(80, 515)],
	[Vector2(-18, 160), Vector2(-120, 250), Vector2(-210, 210), Vector2(-330, 410)],
	[Vector2(-30, 14), Vector2(-60, 22), Vector2(-180, 44), Vector2(-360, 34), Vector2(-500, 60)],
	[Vector2(14, -46), Vector2(30, -70), Vector2(64, -140), Vector2(190, -300), Vector2(300, -430), Vector2(338, -482)],
	[Vector2(-36, -2), Vector2(-90, -70), Vector2(-200, -250), Vector2(-390, -405)],
]

static var enabled := false
static var _n_base: FastNoiseLite
static var _n_hill: FastNoiseLite
static var _n_detail: FastNoiseLite
static var _n_wash: FastNoiseLite
static var _road_grid := PackedFloat32Array()   # distance to nearest road, 4 m cells
const RG_CELL := 4.0
static var _rg_n := 0


static func setup() -> void:
	if _n_base != null:
		enabled = true
		return
	_n_base = _noise(1891, 0.0016, 3)
	_n_hill = _noise(77, 0.006, 4)
	_n_detail = _noise(5, 0.045, 2)
	_n_wash = _noise(1066, 0.0038, 2)
	_bake_roads()
	_load_heightmap()
	enabled = true


static func _noise(s: int, f: float, oct: int) -> FastNoiseLite:
	var n := FastNoiseLite.new()
	n.seed = s
	n.noise_type = FastNoiseLite.TYPE_SIMPLEX_SMOOTH
	n.frequency = f
	n.fractal_octaves = oct
	return n


## Rasterise the road network into a coarse distance grid (cheap to sample later).
static func _bake_roads() -> void:
	_rg_n = int(HALF * 2.0 / RG_CELL) + 1
	_road_grid.resize(_rg_n * _rg_n)
	_road_grid.fill(999.0)
	var band := 40.0
	for road in ROADS:
		for i in road.size() - 1:
			var a: Vector2 = road[i]
			var b: Vector2 = road[i + 1]
			var x0 := int((minf(a.x, b.x) - band + HALF) / RG_CELL)
			var x1 := int((maxf(a.x, b.x) + band + HALF) / RG_CELL) + 1
			var z0 := int((minf(a.y, b.y) - band + HALF) / RG_CELL)
			var z1 := int((maxf(a.y, b.y) + band + HALF) / RG_CELL) + 1
			for gz in range(maxi(z0, 0), mini(z1, _rg_n)):
				for gx in range(maxi(x0, 0), mini(x1, _rg_n)):
					var p := Vector2(gx * RG_CELL - HALF, gz * RG_CELL - HALF)
					var d := _seg_dist(p, a, b)
					var k := gz * _rg_n + gx
					if d < _road_grid[k]:
						_road_grid[k] = d


static func _seg_dist(p: Vector2, a: Vector2, b: Vector2) -> float:
	var ab := b - a
	var t := clampf((p - a).dot(ab) / maxf(ab.length_squared(), 0.0001), 0.0, 1.0)
	return p.distance_to(a + ab * t)


## Distance to the nearest road (bilinear from the baked grid).
static func road_distance(x: float, z: float) -> float:
	var fx := clampf((x + HALF) / RG_CELL, 0.0, _rg_n - 1.001)
	var fz := clampf((z + HALF) / RG_CELL, 0.0, _rg_n - 1.001)
	var ix := int(fx)
	var iz := int(fz)
	var tx := fx - ix
	var tz := fz - iz
	var k := iz * _rg_n + ix
	var a := lerpf(_road_grid[k], _road_grid[k + 1], tx)
	var b := lerpf(_road_grid[k + _rg_n], _road_grid[k + _rg_n + 1], tx)
	return lerpf(a, b, tz)


## 0 inside the basin, rising to 1 on the mesa tops.
static func ring_t(x: float, z: float) -> float:
	return Vector2(x / RING.x, z / RING.y).length()


static func _mesa(x: float, z: float) -> float:
	# Bays and headlands: the rim wanders in and out by up to ~60 m.
	var r := ring_t(x, z) + _n_base.get_noise_2d(x * 1.6 + 900.0, z * 1.6) * 0.085 + _n_hill.get_noise_2d(x * 0.4, z * 0.4) * 0.03
	var s := smoothstep(0.865, 0.915, r)
	# Strata: two ledges on the way up read as layered sandstone.
	var ledge := smoothstep(0.885, 0.89, r) * 0.08 + smoothstep(0.905, 0.91, r) * 0.06
	# Mesa tops vary in height; erosion gullies cut the face.
	var top := 70.0 + _n_hill.get_noise_2d(x * 0.15, z * 0.15) * 40.0
	var gully := (1.0 - smoothstep(0.0, 0.12, absf(_n_detail.get_noise_2d(x * 0.12, z * 0.12)))) * s * (1.0 - s) * 4.0 * 22.0
	return (s + ledge) * top - gully + smoothstep(0.93, 1.1, r) * 30.0


static func _buttes(x: float, z: float) -> float:
	var h := 0.0
	for b in BUTTES:
		var d := Vector2(x - b.x, z - b.y).length() + _n_detail.get_noise_2d(x * 0.3, z * 0.3) * 6.0
		var s := 1.0 - smoothstep(b.z * 0.78, b.z, d)
		var talus := (1.0 - smoothstep(b.z, b.z * 1.6, d)) * 0.16
		h = maxf(h, b.w * maxf(s, talus * (1.0 - s)))
	return h


## Broad rises some sites sit on (the mission on its hill).
static func _lifts(x: float, z: float) -> float:
	var h := 0.0
	for id in SITES:
		var s: Dictionary = SITES[id]
		if s.has("lift"):
			var d := Vector2(x, z).distance_to(s.pos)
			h += s.lift * (1.0 - smoothstep(s.radius * 0.8, s.radius * 3.2, d))
	return h


## Low-frequency ground the roads and pads follow.
static func _base(x: float, z: float) -> float:
	return _n_base.get_noise_2d(x, z) * 16.0 + _n_hill.get_noise_2d(x, z) * 3.5


const HEIGHTMAP := "res://assets/frontier/heightmap.res"
const GRID := int(HALF * 2.0 / STEP) + 1   # 801
static var _hm := PackedFloat32Array()


## Ground height: bilinear from the baked heightmap (tools/bake_frontier.gd), else analytic.
static func height(x: float, z: float) -> float:
	if _hm.is_empty():
		if _n_base == null:
			setup()
		if _hm.is_empty():
			return height_analytic(x, z)
	var fx := clampf((x + HALF) / STEP, 0.0, GRID - 1.001)
	var fz := clampf((z + HALF) / STEP, 0.0, GRID - 1.001)
	var ix := int(fx)
	var iz := int(fz)
	var tx := fx - ix
	var tz := fz - iz
	var k := iz * GRID + ix
	# Match the mesh's triangle split (0,1,2 / 2,1,3).
	if tx + tz <= 1.0:
		return _hm[k] + (_hm[k + 1] - _hm[k]) * tx + (_hm[k + GRID] - _hm[k]) * tz
	return _hm[k + GRID + 1] + (_hm[k + GRID] - _hm[k + GRID + 1]) * (1.0 - tx) + (_hm[k + 1] - _hm[k + GRID + 1]) * (1.0 - tz)


static func heights() -> PackedFloat32Array:
	if _hm.is_empty():
		setup()
	return _hm


static func _load_heightmap() -> void:
	if ResourceLoader.exists(HEIGHTMAP):
		var img: Image = load(HEIGHTMAP)
		if img and img.get_width() == GRID:
			_hm = img.get_data().to_float32_array()


static func height_analytic(x: float, z: float) -> float:
	if _n_base == null:
		setup()
	var base := _base(x, z)
	var full := base + _n_detail.get_noise_2d(x, z) * 0.9
	# Washes: dry creek beds where a noise ridge crosses zero.
	var w := absf(_n_wash.get_noise_2d(x, z))
	full -= (1.0 - smoothstep(0.0, 0.06, w)) * 3.2
	full += _buttes(x, z) + _lifts(x, z)
	# Roads cut and fill to the smooth base.
	var rd := road_distance(x, z)
	var rw := 1.0 - smoothstep(ROAD_HALF, ROAD_HALF + 9.0, rd)
	full = lerpf(full, base - 0.12, rw)
	# Site pads.
	for id in SITES:
		var s: Dictionary = SITES[id]
		if s.radius <= 0.0:
			continue
		var p: Vector2 = s.pos
		var d := Vector2(x - p.x, z - p.y).length()
		var pw := 1.0 - smoothstep(s.radius, s.radius + 22.0, d)
		if pw > 0.0:
			full = lerpf(full, _base(p.x, p.y) + _lifts(p.x, p.y), pw)
	full += _mesa(x, z)
	# Red Hollow sits flat; the basin rises gently away from it.
	var tw := smoothstep(34.0, 95.0, Realism.town_distance(x, z))
	return full * tw - 0.06


## Ground slope (0 flat .. 1 vertical) from central differences.
static func slope(x: float, z: float) -> float:
	var e := 1.5
	var dx := height(x + e, z) - height(x - e, z)
	var dz := height(x, z + e) - height(x, z - e)
	var n := Vector3(-dx, 2.0 * e, -dz).normalized()
	return 1.0 - n.y


static func site_pos(id: String) -> Vector3:
	var p: Vector2 = SITES[id].pos
	return Vector3(p.x, height(p.x, p.y), p.y)
