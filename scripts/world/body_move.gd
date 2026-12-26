class_name BodyMove
extends Node
## The things Eli does with his whole body, seen through his own eyes: into the saddle and out of it,
## up onto a train, up a ladder, over a wall, down onto a stool. Each is a handful of keys for his eyes,
## feet and hands in the space of the thing he is climbing, and runs without a cut from where he stands
## to where he ends.

signal finished(kind: String)

const STAND := 1.62

var player: CharacterBody3D
var legs: EliLegs
var kind := ""                  # what he is in the middle of
var seated := {}                # where he is sitting or leaning, while he is
var _t := 0.0
var _dur := 1.0
var _anchor: Node3D             # moves are played in this one's space (or in _frame's, if there is none)
var _frame := Transform3D.IDENTITY
var _tracks := {}               # eye, look (pitch, yaw, roll), foot_l, foot_r, toe (pitch, yaw), knees
var _grips := []                # [from, to, side, at, along]
var _cues := []                 # [time, Callable]
var _then := Callable()
var _off := Vector2.ZERO        # how far he has turned his head from where the move looks
var _ladder := {}
var _pins := []                 # [track, where it really is this moment, from, to]
var _undo := Callable()         # puts back what a move had taken hold of, if it is broken off
var _left_at := Vector3.INF     # where the last tick put him
var _roused := false            # hit while sitting down


func _init(p: CharacterBody3D) -> void:
	player = p
	name = "BodyMove"


func _ready() -> void:
	legs = EliLegs.new()
	legs.name = "Legs"
	add_child(legs)


func busy() -> bool:
	return kind != "" or not seated.is_empty() or not _ladder.is_empty()


## Hands are taken: nothing may be fired or loaded.
func hands_full() -> bool:
	return kind != "" or not _ladder.is_empty()


func _space() -> Transform3D:
	if is_instance_valid(_anchor):
		var t := _anchor.global_transform
		return Transform3D(t.basis.orthonormalized(), t.origin)
	return _frame


func _eye_here(inv: Transform3D) -> Vector3:
	return inv * (player.global_position + Vector3(0, player.camera.position.y, 0))


func _look_here(inv: Transform3D) -> Vector3:
	var yaw := wrapf(player.rotation.y - _yaw_of(inv.affine_inverse()), -PI, PI)
	return Vector3(player.look_pitch, yaw, 0.0)


static func _yaw_of(t: Transform3D) -> float:
	return atan2(t.basis.z.x, t.basis.z.z)


func _begin(what: String, length: float, anchor: Node3D, frame := Transform3D.IDENTITY) -> void:
	kind = what
	_t = 0.0
	_dur = length
	_anchor = anchor
	_frame = frame
	_tracks = {}
	_grips = []
	_cues = []
	_pins = []
	_then = Callable()
	_undo = Callable()
	_off = Vector2.ZERO
	_left_at = player.global_position
	player.velocity = Vector3.ZERO
	if player._collider:
		player._collider.disabled = true
	player.hero.want_ads = false
	player.hero.abort_reload()


## Mouse movement during a move: he may look about a little, and it eases back out.
func turn_head(rel: Vector2) -> void:
	if kind != "":
		_off = (_off + rel).clamp(Vector2(-0.5, -0.35), Vector2(0.5, 0.35))


func tick(delta: float) -> void:
	if _left_at.is_finite() and player.global_position.distance_to(_left_at) > 0.6:
		cancel()          # somebody else has put him elsewhere: a cutscene, a restart
		return
	_step(delta)
	_left_at = player.global_position if busy() else Vector3.INF


## Breaks off whatever he was at, leaving him on his feet where he is.
func cancel() -> void:
	if not busy():
		return
	kind = ""
	seated = {}
	_ladder = {}
	_then = Callable()
	if is_instance_valid(rocker):
		rocker.rotation.x = 0.0
	rocker = null
	player.hero.stowed = false
	_roused = false
	_left_at = Vector3.INF
	player.hero.grip_l = []
	player.hero.grip_r = []
	player.camera.position = Vector3(0, STAND, 0)
	player.camera.rotation.z = 0.0
	legs.visible = false
	if player._collider:
		player._collider.disabled = player.mount != null
	if _undo.is_valid():
		_undo.call()
	_undo = Callable()


## Out of sight for a cutscene; the next tick brings them back.
func hide_limbs() -> void:
	legs.visible = false
	player.hero.grip_l = []
	player.hero.grip_r = []


## Puts a run-up of `d` seconds in front of a move already laid out.
func _delay(d: float, eye: Vector3, look: Vector3) -> void:
	_dur += d
	for name in _tracks:
		for k in _tracks[name]:
			if k[0] > 0.0:
				k[0] += d
	for g in _grips:
		g[0] += d
		g[1] += d
	for pin in _pins:
		pin[2] += d
		pin[3] += d
	for c in _cues:
		c[0] += d
	(_tracks["eye"] as Array).insert(1, [d, eye])
	(_tracks["look"] as Array).insert(1, [d, look])


func _step(delta: float) -> void:
	if not _ladder.is_empty() and kind == "":
		_climb(delta)
		return
	if not seated.is_empty() and kind == "":
		_sit_still(delta)
		return
	var was := _t
	_t = minf(_t + delta, _dur)
	for c in _cues:
		if was <= c[0] and _t > c[0]:
			(c[1] as Callable).call()
	var sp := _space()
	_off *= exp(-delta * 1.6)
	var fade := 1.0 - smoothstep(_dur - 0.35, _dur, _t)
	_place(sp, _at("eye"), _at("look") + Vector3(_off.y, _off.x, 0.0) * fade)
	_feet(sp)
	_hands(sp)
	player.hero.move_speed = 0.0
	player.hero.sprinting = false
	if _t >= _dur:
		var what := kind
		kind = ""
		player.hero.grip_l = []
		player.hero.grip_r = []
		player.look_pitch = player.camera.rotation.x
		if player._collider:
			player._collider.disabled = player.mount != null
		var go := _then
		_then = Callable()
		_undo = Callable()
		if go.is_valid():
			go.call()
		if not busy() and player.mount == null:
			legs.visible = false
		finished.emit(what)


## `eye` and `look` are in the move's own space; the player's node goes wherever puts his eyes there.
func _place(sp: Transform3D, eye: Vector3, look: Vector3) -> void:
	var cam: Camera3D = player.camera
	cam.position = Vector3(0, cam.position.y, 0)
	player.global_position = sp * eye - Vector3(0, cam.position.y, 0)
	player.rotation.y = _yaw_of(sp) + look.y
	player.look_pitch = look.x
	var shake: float = player.camera_shake
	cam.rotation = Vector3(clampf(look.x + sin(player.motion_time * 33.0) * shake * 0.06, -1.35, 1.25), 0.0, look.z + sin(player.motion_time * 29.0) * shake * 0.10)


func _feet(sp: Transform3D) -> void:
	if not _tracks.has("foot_l"):
		legs.visible = false
		return
	var hips := _at("hips")
	var yaw := hips.y
	var eye := _at("eye")
	var b := Basis(Vector3.UP, yaw)
	var pelvis := Transform3D(b, eye + Vector3(0, -hips.x, 0) + b * Vector3(0, 0, hips.z))
	var toe := _at("toe") if _tracks.has("toe") else Vector3.ZERO
	var dir := b * Vector3(0, toe.x, -1.0)
	legs.pose(sp * pelvis, _foot(sp, "foot_l"), _foot(sp, "foot_r"), sp.basis * dir.rotated(Vector3.UP, toe.y), sp.basis * dir.rotated(Vector3.UP, -toe.y), toe.z)


func _foot(sp: Transform3D, track: String) -> Vector3:
	var at := sp * _at(track)
	for pin in _pins:
		if pin[0] == track:
			var w := smoothstep(pin[2] - 0.12, pin[2], _t) * (1.0 - smoothstep(pin[3], pin[3] + 0.12, _t))
			at = at.lerp((pin[1] as Callable).call(), w)
	return at


func _hands(sp: Transform3D) -> void:
	var l := []
	var r := []
	for g in _grips:
		var w := smoothstep(g[0] - 0.16, g[0], _t) * (1.0 - smoothstep(g[1], g[1] + 0.2, _t))
		if w <= 0.0:
			continue
		var e := [g[3].call() if g[3] is Callable else sp * (g[3] as Vector3), (sp.basis * (g[4] as Vector3)).normalized(), w]
		if g[2] == "l" and (l.is_empty() or l[2] < w):
			l = e
		elif g[2] == "r" and (r.is_empty() or r[2] < w):
			r = e
	player.hero.grip_l = l
	player.hero.grip_r = r


## Keys are [time, Vector3]; the way between them runs smoothly through each without stopping.
func _at(track: String) -> Vector3:
	var k: Array = _tracks[track]
	if k.size() == 1 or _t <= k[0][0]:
		return k[0][1]
	var i := 0
	while i < k.size() - 2 and _t > k[i + 1][0]:
		i += 1
	if _t >= k[-1][0]:
		return k[-1][1]
	var a: Array = k[i]
	var b: Array = k[i + 1]
	var h: float = b[0] - a[0]
	var u := (_t - float(a[0])) / h
	var ma := _slope(k, i) * h
	var mb := _slope(k, i + 1) * h
	var u2 := u * u
	var u3 := u2 * u
	return (a[1] as Vector3) * (2.0 * u3 - 3.0 * u2 + 1.0) + ma * (u3 - 2.0 * u2 + u) + (b[1] as Vector3) * (3.0 * u2 - 2.0 * u3) + mb * (u3 - u2)


func _slope(k: Array, i: int) -> Vector3:
	if i <= 0 or i >= k.size() - 1:
		return Vector3.ZERO
	var before: Vector3 = (k[i][1] - k[i - 1][1]) / maxf(k[i][0] - k[i - 1][0], 0.001)
	var after: Vector3 = (k[i + 1][1] - k[i][1]) / maxf(k[i + 1][0] - k[i][0], 0.001)
	var out := Vector3.ZERO
	for c in 3:           # no overshoot past a key
		if before[c] * after[c] > 0.0:
			out[c] = signf(before[c]) * minf(absf(before[c] + after[c]) * 0.5, 2.0 * minf(absf(before[c]), absf(after[c])))
	return out


func _cue(at: float, act: Callable) -> void:
	_cues.append([at, act])


func _sound(at: float, file: String, vol := -6.0, pitch := 1.0) -> void:
	if not ResourceLoader.exists(file):
		return
	_cue(at, func() -> void:
		var main := player.get_parent()
		if main.has_method("play_sfx_at"):
			main.play_sfx_at(load(file), player.global_position + Vector3(0, 1.0, 0), vol, pitch))


# ------------------------------------------------------------------ the horse

const RIDE_EYE := Vector3(0.0, 2.38, -0.10)     # Horse.SADDLE plus the riding camera height
const RIDE_HIPS := Vector3(0.72, 0.0, 0.03)
const TREAD := Vector3(0.0, 0.92, -0.27)        # his ankle with the boot in the iron, about
const ANKLE := Vector3(0.0, 0.112, 0.07)        # from the iron to the ankle above it
const HORN_BAR := Vector3(0.0, 1.0, -0.25)


func _iron(horse: Node3D, s: float) -> Callable:
	return func() -> Vector3: return horse.stirrup(s) + horse.global_basis * ANKLE


## Near hand to the horn, the other over the seat; mirrored on his right side.
func _saddle_grips(horse: Node3D, s: float, from: float, to: float) -> void:
	var near := "l" if s < 0.0 else "r"
	var far := "r" if s < 0.0 else "l"
	_cue(0.02, func() -> void: player.hero.stowed = true)      # the Colt goes home before he reaches
	_cue(to + 0.05, func() -> void: player.hero.stowed = false)
	_grips = [[from, to, near, func() -> Vector3: return horse.tack("horn"), HORN_BAR],
		[from + 0.12, to - 0.30, far, func() -> Vector3: return horse.tack("cantle") + horse.global_basis * Vector3(s * 0.05, 0.03, 0.0), Vector3(-s * 0.35, 0.10, -1.0) if far == "r" else Vector3(-s * 0.35, 0.10, -1.0)]]


## From whichever side of him Eli is on: hand to the horn, near foot in the stirrup, up, over, down.
func mount_up(horse: Node3D, then: Callable) -> void:
	_begin("mount", 1.75, horse)
	_undo = func() -> void: if is_instance_valid(horse): horse.stand_for(null)
	var sp := _space().affine_inverse()
	var eye := _eye_here(sp)
	var look := _look_here(sp)
	var s := -1.0 if eye.x < 0.0 else 1.0
	var face := s * PI * 0.5          # square to the saddle
	look.y = face + wrapf(look.y - face, -PI, PI)
	var ground := (sp * player.global_position).y + 0.11
	var low := ground - 0.11 + STAND
	_tracks = {
		"eye": [[0.0, eye], [0.40, Vector3(s * 0.70, low - 0.03, -0.16)], [0.68, Vector3(s * 0.56, low - 0.07, -0.16)], [1.05, Vector3(s * 0.42, 2.24, -0.04)], [1.32, Vector3(s * 0.12, 2.47, -0.06)], [1.55, RIDE_EYE - Vector3(0, 0.05, 0)], [1.75, RIDE_EYE]],
		"look": [[0.0, look], [0.30, Vector3(-0.62, face * 0.90, 0.0)], [0.58, Vector3(-0.28, face * 0.84, s * 0.03)], [0.80, Vector3(-0.16, face * 0.76, s * 0.07)], [1.08, Vector3(-0.60, face * 0.52, s * 0.10)], [1.34, Vector3(-0.42, face * 0.16, s * 0.05)], [1.75, Vector3(-0.10, 0.0, 0.0)]],
		"hips": [[0.0, Vector3(0.73, look.y, 0.08)], [0.42, Vector3(0.71, face * 0.8, 0.10)], [1.05, Vector3(0.72, face * 0.6, 0.10)], [1.40, Vector3(0.72, 0.0, 0.05)], [1.75, RIDE_HIPS]],
		"toe": [[0.0, Vector3(0.0, 0.1, 0.2)], [1.05, Vector3(0.0, 0.1, 0.4)], [1.5, Vector3(0.12, 0.25, 0.9)]],
	}
	var stir := Vector3(s * 0.32, TREAD.y, TREAD.z)
	var over := Vector3(-s * 0.32, TREAD.y, TREAD.z)
	var near := [[0.0, Vector3(eye.x, ground, eye.z)], [0.28, Vector3(s * 0.64, 0.72, -0.16)], [0.48, stir + Vector3(s * 0.06, 0.03, 0)], [0.58, stir], [1.75, stir]]
	var far := [[0.0, Vector3(eye.x + s * 0.12, ground, eye.z + 0.1)], [0.42, Vector3(s * 0.74, ground, 0.04)], [0.68, Vector3(s * 0.74, ground, 0.06)], [0.98, Vector3(s * 0.62, 1.42, 0.52)], [1.18, Vector3(s * 0.10, 1.90, 0.62)], [1.38, Vector3(-s * 0.46, 1.45, 0.20)], [1.60, over], [1.75, over]]
	_tracks["foot_l"] = near if s < 0.0 else far
	_tracks["foot_r"] = far if s < 0.0 else near
	_pins = [["foot_l" if s < 0.0 else "foot_r", _iron(horse, s), 0.56, 9.0], ["foot_r" if s < 0.0 else "foot_l", _iron(horse, -s), 1.60, 9.0]]
	_saddle_grips(horse, s, 0.40, 1.42)
	_sound(0.46, "res://audio/sfx/saddle_creak.ogg", -5.0)
	_sound(0.72, "res://audio/sfx/cloth_climb.ogg", -12.0, 0.95)
	_sound(1.46, "res://audio/sfx/saddle_creak.ogg", -8.0, 0.85)
	_cue(0.68, func() -> void: horse.set("lean", s * 0.055))
	_cue(1.40, func() -> void:
		horse.set("lean", 0.0)
		horse.set("_land_bump_v", 0.55))
	_then = then
	# From his head or his tail he walks round to the stirrup first, not through him.
	if absf(eye.z + 0.16) > 0.7 or absf(eye.x) > 1.35:
		var way := Vector3(s * maxf(0.95, minf(absf(eye.x), 1.2)), low - 0.02, clampf(eye.z, -0.9, 0.75))
		_delay(clampf(eye.distance_to(way) * 0.35 + 0.18, 0.2, 0.7), way, Vector3(-0.35, face, 0.0))


## Off the way he got on: far leg back over, down, both boots on the ground a pace clear of him.
func step_down(horse: Node3D, to: Vector3, then: Callable) -> void:
	_begin("dismount", 1.45, horse)
	_undo = func() -> void: if is_instance_valid(horse): horse.stand_for(null)
	var sp := _space().affine_inverse()
	var end := sp * (to + Vector3(0, STAND, 0))
	var s := -1.0 if end.x < 0.0 else 1.0
	var look := _look_here(sp)
	var face := s * PI * 0.5
	look.y = wrapf(look.y, -PI, PI)
	var ground := end.y - STAND + 0.11
	_tracks = {
		"eye": [[0.0, _eye_here(sp)], [0.30, Vector3(s * 0.12, 2.46, -0.08)], [0.64, Vector3(s * 0.46, 2.22, -0.06)], [1.04, Vector3(s * 0.80, end.y - 0.10, lerpf(-0.10, end.z, 0.3))], [1.45, end]],
		"look": [[0.0, look], [0.34, Vector3(-0.66, face * 0.35, -s * 0.05)], [0.70, Vector3(-0.52, face * 0.70, s * 0.06)], [1.06, Vector3(-0.30, face * 0.78, 0.0)], [1.45, Vector3(-0.06, face * 0.55, 0.0)]],
		"hips": [[0.0, RIDE_HIPS], [0.64, Vector3(0.71, face * 0.6, 0.10)], [1.45, Vector3(0.74, face * 0.6, 0.08)]],
		"toe": [[0.0, Vector3(0.12, 0.25, 0.9)], [0.5, Vector3(0.0, 0.1, 0.4)], [1.45, Vector3(0.0, 0.1, 0.2)]],
	}
	var stir := Vector3(s * 0.32, TREAD.y, TREAD.z)
	var over := Vector3(-s * 0.32, TREAD.y, TREAD.z)
	var near := [[0.0, stir], [0.92, stir], [1.14, Vector3(s * 0.80, maxf(0.62, ground + 0.2), -0.12)], [1.38, Vector3(end.x - s * 0.05, ground, end.z - 0.08)]]
	var far := [[0.0, over], [0.22, Vector3(-s * 0.46, 1.45, 0.20)], [0.42, Vector3(s * 0.10, 1.90, 0.62)], [0.66, Vector3(s * 0.62, 1.32, 0.48)], [0.98, Vector3(s * 0.80, ground, 0.10)], [1.45, Vector3(end.x + s * 0.05, ground, end.z + 0.10)]]
	_tracks["foot_l"] = near if s < 0.0 else far
	_tracks["foot_r"] = far if s < 0.0 else near
	_pins = [["foot_l" if s < 0.0 else "foot_r", _iron(horse, s), -1.0, 0.92], ["foot_r" if s < 0.0 else "foot_l", _iron(horse, -s), -1.0, 0.06]]
	_saddle_grips(horse, s, 0.20, 1.02)
	_sound(0.10, "res://audio/sfx/saddle_creak.ogg", -7.0, 1.08)
	_cue(0.45, func() -> void: horse.set("lean", s * 0.055))
	_cue(0.98, func() -> void:
		horse.set("lean", 0.0)
		player._play_sfx("footstep", 0.8, 0.86))
	_cue(1.34, func() -> void: player._play_sfx("footstep", 0.92, 0.98))
	_then = then


## Every frame in the saddle: legs round him, feet in the stirrups, the free hand on the reins.
func ride(horse: Node3D) -> void:
	var t := horse.global_transform
	var sp := Transform3D(t.basis.orthonormalized(), t.origin)
	var bob := Vector3(player.camera.position.x, player.camera.position.y - (RIDE_EYE.y - Horse.SADDLE.y), 0)
	var pelvis := Transform3D(Basis(), RIDE_EYE + Vector3(0, -RIDE_HIPS.x, RIDE_HIPS.z) + bob)
	var up := sp.basis * ANKLE
	legs.pose(sp * pelvis, horse.stirrup(-1.0) + up, horse.stirrup(1.0) + up, sp.basis * Vector3(-0.28, 0.12, -1.0), sp.basis * Vector3(0.28, 0.12, -1.0), 0.9)
	var hero: HeroRevolver = player.hero
	var w := (1.0 - smoothstep(0.0, 0.5, hero.ads)) if hero.busy in ["", "recock", "draw", "whip"] and player.drink_left <= 0.0 else 0.0
	_rein_w = move_toward(_rein_w, w, get_physics_process_delta_time() * 5.0)
	# He gathers them as he asks for more, and leans them over into a turn.
	var pull := clampf(float(horse.get("speed")) / 14.0, 0.0, 1.0)
	var at := Vector3(-0.045 - clampf(float(horse.get("turn_vel")), -1.0, 1.0) * 0.07, 1.93 + bob.y * 0.6, -0.42 - 0.06 * pull + (0.10 if horse.get("_braking") else 0.0))
	hero.grip_l = [sp * at, (sp.basis * Vector3(0.35, 1.0, -0.15)).normalized(), _rein_w] if _rein_w > 0.0 else []
	horse.set("rein_hand", at if _rein_w > 0.6 else Vector3.INF)

var _rein_w := 0.0


# ------------------------------------------------------------------ walls, ledges and steps

## Up onto, or over, something between knee and chest height. `top` is where the boots end; `lip` the
## edge the hand goes to.
func vault(lip: Vector3, top: Vector3, then := Callable()) -> void:
	var ahead := top - player.global_position
	ahead.y = 0.0
	var f := Transform3D(Basis.looking_at(ahead.normalized()), player.global_position)
	_begin("vault", 0.72, null, f)
	var sp := f.affine_inverse()
	var eye := _eye_here(sp)
	var look := _look_here(sp)
	var e := sp * lip
	var end := sp * top
	var up := e.y
	var k := maxf(up, end.y)
	_tracks = {
		"eye": [[0.0, eye], [0.16, eye + Vector3(0, -0.14, -0.10)], [0.46, Vector3(0.05, k + 1.18, lerpf(e.z, end.z, 0.35))], [0.72, end + Vector3(0, STAND, 0)]],
		"look": [[0.0, look], [0.20, Vector3(-0.42, look.y * 0.5, 0.0)], [0.46, Vector3(-0.30, look.y * 0.2, -0.07)], [0.72, Vector3(-0.05, 0.0, 0.0)]],
		"hips": [[0.0, Vector3(0.72, 0, 0.10)], [0.46, Vector3(0.62, 0, 0.22)], [0.72, Vector3(0.74, 0, 0.08)]],
		"foot_l": [[0.0, Vector3(-0.1, 0.11, 0.0)], [0.22, Vector3(-0.1, 0.10, -0.05)], [0.48, Vector3(-0.14, k + 0.22, lerpf(e.z, end.z, 0.2))], [0.72, end + Vector3(-0.1, 0.11, 0.12)]],
		"foot_r": [[0.0, Vector3(0.1, 0.11, 0.0)], [0.32, Vector3(0.13, k + 0.16, e.z + 0.10)], [0.48, Vector3(0.13, k + 0.13, e.z - 0.10)], [0.72, end + Vector3(0.1, 0.11, -0.10)]],
	}
	_grips = [[0.15, 0.46, "l", e + Vector3(-0.24, 0.035, -0.05), Vector3(-1.0, 0.0, 0.0)]]
	_sound(0.12, "res://audio/sfx/cloth_climb.ogg", -8.0)
	_cue(0.62, func() -> void: player._play_sfx("footstep", 0.85, 0.92))
	_then = then


## Up onto a train (or down off it): a hand on the grab rail and a boot on the iron step first.
## `rail` is the middle of an upright the left hand can take, `step` the tread.
func board(rail: Vector3, step: Vector3, to: Vector3, anchor: Node3D = null, then := Callable()) -> void:
	var from := player.global_position
	var ahead := to - from
	ahead.y = 0.0
	var f := Transform3D(Basis.looking_at(ahead.normalized()), from)
	if anchor:
		f = Transform3D(anchor.global_basis.orthonormalized(), anchor.global_position)
	_begin("board", 1.35, anchor, f)
	var sp := _space().affine_inverse()
	var yaw := _yaw_of(sp * Transform3D(Basis.looking_at(ahead.normalized()), Vector3.ZERO))
	var eye := _eye_here(sp)
	var look := _look_here(sp)
	look.y = yaw + wrapf(look.y - yaw, -PI, PI)
	var st := sp * step
	var end := sp * to
	var g := sp * from
	var fw := sp.basis * ahead.normalized()
	var rt := fw.cross(Vector3.UP)
	var down := end.y < g.y - 0.2
	var near := st - fw * 0.30 + Vector3(0, STAND - 0.10, 0)
	var glance := -0.66 if down else -0.50
	_tracks = {
		"eye": [[0.0, eye], [0.38, near.lerp(eye, 0.25) + Vector3(0, -0.04, 0)], [0.80, st + fw * 0.06 + Vector3(0, STAND + 0.02, 0) - rt * 0.07], [1.35, end + Vector3(0, STAND, 0)]],
		"look": [[0.0, look], [0.36, Vector3(glance, yaw + 0.12, 0.0)], [0.82, Vector3(glance * 0.7, yaw + 0.06, 0.05)], [1.35, Vector3(-0.04, yaw, 0.0)]],
		"hips": [[0.0, Vector3(0.73, yaw, 0.08)], [0.80, Vector3(0.68, yaw, 0.14)], [1.35, Vector3(0.74, yaw, 0.08)]],
		"foot_r": [[0.0, g + rt * 0.1 + Vector3(0, 0.11, 0)], [0.26, g.lerp(st, 0.55) + rt * 0.1 + Vector3(0, 0.40, 0)], [0.46, st + rt * 0.09 + Vector3(0, 0.11, 0)], [0.86, st + rt * 0.09 + Vector3(0, 0.11, 0)], [1.12, st.lerp(end, 0.6) + rt * 0.1 + Vector3(0, 0.34, 0)], [1.30, end + rt * 0.1 + Vector3(0, 0.11, 0)]],
		"foot_l": [[0.0, g - rt * 0.1 + Vector3(0, 0.11, 0)], [0.50, g - rt * 0.1 + Vector3(0, 0.12, 0)], [0.76, st - rt * 0.1 + Vector3(0, 0.36, 0)], [0.98, end - rt * 0.1 - fw * 0.05 + Vector3(0, 0.11, 0)], [1.35, end - rt * 0.1 + Vector3(0, 0.11, 0)]],
	}
	_grips = [[0.30, 1.02, "l", sp * rail, Vector3.UP]]
	_cue(0.02, func() -> void: player.hero.stowed = true)       # or its barrel swings across the sky
	_cue(1.05, func() -> void: player.hero.stowed = false)
	_sound(0.30, "res://audio/sfx/grab_iron.ogg", -8.0)
	_cue(0.46, func() -> void: player._play_sfx("footstep", 0.92, 0.98))
	_cue(0.98, func() -> void: player._play_sfx("footstep", 0.84, 0.90))
	_then = then


# ------------------------------------------------------------------ levers, gates and doors

## A step up to something, the left hand round it, and it gives: `pull` is how far the hand carries it.
## `moved` is called with 0..1 as it goes, swings the thing itself and says where the hand is then. With `through` he walks on in.
func work(at: Vector3, bar: Vector3, pull: Vector3, then: Callable, moved := Callable(), through := Vector3.INF) -> void:
	var ahead := at - player.global_position
	ahead.y = 0.0
	if ahead.length() < 0.05:
		ahead = -player.global_basis.z
	ahead = ahead.normalized()
	var f := Transform3D(Basis.looking_at(ahead), player.global_position)
	var walk := through.is_finite()
	_begin("work", 1.55 if not walk else 2.35, null, f)
	var sp := f.affine_inverse()
	var eye := _eye_here(sp)
	var look := _look_here(sp)
	var p := sp * at
	var by := sp.basis * pull
	var stand := Vector3(p.x + 0.20, STAND, minf(p.z + 0.62, 0.35))
	var pitch := clampf(atan2(p.y - STAND, maxf(stand.z - p.z, 0.3)) * 0.62, -0.7, 0.5)
	_tracks = {
		"eye": [[0.0, eye], [0.42, stand], [0.62, stand + by * 0.1], [1.20, stand + by * 0.35 + Vector3(0, -0.03, 0)], [1.55, stand + by * 0.2]],
		"look": [[0.0, look], [0.36, Vector3(pitch, 0.16, 0.0)], [1.20, Vector3(pitch * 0.9, 0.14, 0.03)], [1.55, Vector3(pitch * 0.4, 0.05, 0.0)]],
	}
	if walk:
		var end := sp * through + Vector3(0, STAND, 0)
		_tracks["eye"].append([1.95, stand.lerp(end, 0.55) + Vector3(0.02, -0.03, 0)])
		_tracks["eye"].append([2.35, end])
		_tracks["look"].append([2.35, Vector3(-0.08, _yaw_of(sp * Transform3D(Basis.looking_at((through - f * stand) * Vector3(1, 0, 1)), Vector3.ZERO)), 0.0)])
		_cue(1.75, func() -> void: player._play_sfx("footstep", 0.90, 0.98))
		_cue(2.25, func() -> void: player._play_sfx("footstep", 0.86, 0.94))
	var far := maxf(0.0, Vector2(stand.x - eye.x, stand.z - eye.z).length() - 0.7) * 0.32
	var k := func() -> float: return smoothstep(0.60 + far, 1.22 + far, _t)
	_grips = [[0.44, 1.30, "l", func() -> Vector3:
		return moved.call(k.call()) if moved.is_valid() else at + pull * float(k.call()), sp.basis * bar]]
	_cue(0.20, func() -> void: player._play_sfx("footstep", 0.92, 1.0))
	if far > 0.05:
		_delay(far, eye.lerp(stand, 0.72), Vector3(pitch * 0.6, 0.06, 0.0))
	_then = func() -> void:
		if moved.is_valid():
			moved.call(1.0)
		then.call()


# ------------------------------------------------------------------ ladders

const RUNG := 0.30

## Takes hold of a ladder: `foot` is the ground in front of it, `top` where the boots go when he steps
## off, `into` the way he faces while climbing it. W and S climb, Space lets go.
func take_ladder(foot: Vector3, top: Vector3, into: Vector3, from_top := false) -> void:
	var f := Transform3D(Basis.looking_at(Vector3(into.x, 0, into.z).normalized()), foot)
	var high := (f.affine_inverse() * top).y
	var h := 0.30 if not from_top else high - 0.95
	_begin("ladder_on", 0.55 if not from_top else 0.95, null, f)
	var sp := f.affine_inverse()
	var eye := _eye_here(sp)
	var look := _look_here(sp)
	_ladder = {"f": f, "h": h, "high": high, "top": top, "phase": h / RUNG, "last": int(h / RUNG), "low": 0.0}
	# The ground may lie a little higher than the ladder's own foot.
	var down := PhysicsRayQueryParameters3D.create(f * Vector3(0, 1.0, 0.1), f * Vector3(0, -0.6, 0.1), 3, [player.get_rid()])
	var hit := player.get_world_3d().direct_space_state.intersect_ray(down)
	if not hit.is_empty():
		_ladder.low = clampf((sp * (hit.position as Vector3)).y, -0.6, 0.6)
	_tracks = {"eye": [[0.0, eye], [_dur, Vector3(0, h + 1.55, 0.02)]], "look": [[0.0, look], [_dur, Vector3(0.10 if not from_top else -0.3, 0.0, 0.0)]]}
	var on := _rungs(h)
	var g := sp * player.global_position
	_tracks["hips"] = [[0.0, Vector3(0.73, look.y, 0.08)], [_dur, Vector3(0.67, 0.0, 0.12)]]
	for i in 2:
		var x := -0.12 if i == 0 else 0.12
		_tracks["foot_l" if i == 0 else "foot_r"] = [[0.0, Vector3(eye.x + x, g.y + 0.11, eye.z)], [_dur * (0.62 if i == 0 else 0.95), on[2 + i]]]
		_grips.append([_dur * (0.45 if i == 0 else 0.7), 9.0, "l" if i == 0 else "r", on[i], Vector3(-1.0 if i == 0 else 1.0, 0, 0)])
	_sound(_dur * 0.4, "res://audio/sfx/ladder_rung.ogg", -10.0)
	if from_top:
		_tracks["eye"] = [[0.0, eye], [0.40, Vector3(0, high + 1.30, -0.10)], [_dur, Vector3(0, h + 1.55, 0.02)]]
		_tracks["look"] = [[0.0, look], [0.40, Vector3(-0.75, look.y * 0.4, 0.0)], [_dur, Vector3(-0.3, 0.0, 0.0)]]
	_then = func() -> void: player._collider.disabled = true


func on_ladder() -> bool:
	return not _ladder.is_empty()


func _climb(delta: float) -> void:
	var f: Transform3D = _ladder.f
	var go := Input.get_axis("move_back", "move_forward")
	if Input.is_action_pressed("sprint"):
		go *= 1.45
	var h: float = _ladder.h
	h += go * 1.55 * delta
	if Input.is_key_pressed(KEY_SPACE) or h < float(_ladder.low) + 0.05:
		_let_go(f * Vector3(0, maxf(h - 0.05, float(_ladder.low) + 0.02), 0.12))
		return
	if h > float(_ladder.high) - 0.62:
		_top_out()
		return
	_ladder.h = h
	var ph := h / RUNG
	if int(ph) != int(_ladder.last):
		_ladder.last = int(ph)
		if ResourceLoader.exists("res://audio/sfx/ladder_rung.ogg"):
			player.get_parent().play_sfx_at(load("res://audio/sfx/ladder_rung.ogg"), player.global_position + Vector3(0, 0.6, 0), -11.0, randf_range(0.9, 1.1))
		else:
			player._play_sfx("footstep", 1.05, 1.18)
	# Opposite hand and foot move together, one rung-pair at a time.
	var pull := absf(sin(ph * PI * 0.5)) * 0.03 * signf(absf(go))
	var cam: Camera3D = player.camera
	cam.position = Vector3(0, STAND, 0)
	player.global_position = f * Vector3(sin(ph * PI) * 0.028, h + 1.55 - pull, 0.02) - Vector3(0, STAND, 0)
	var home := _yaw_of(f)
	player.rotation.y = home + clampf(wrapf(player.rotation.y - home, -PI, PI), -1.1, 1.1)
	cam.rotation = Vector3(player.look_pitch, 0.0, sin(ph * PI) * 0.018)
	var at := _rungs(h)
	var b := f.basis
	player.hero.grip_l = [f * (at[0] as Vector3), b * Vector3(-1.0, 0.0, 0.0), 1.0]
	player.hero.grip_r = [f * (at[1] as Vector3), b * Vector3(1.0, 0.0, 0.0), 1.0]
	var pelvis := Transform3D(b, f * Vector3(0, h + 0.88, 0.14))
	legs.pose(pelvis, f * (at[2] as Vector3), f * (at[3] as Vector3), b * Vector3(-0.1, 0.0, -1.0), b * Vector3(0.1, 0.0, -1.0), 0.35)


## Left hand, right hand, left ankle, right ankle with his boots `h` up the ladder, in its own space.
func _rungs(h: float) -> Array:
	var ph := h / RUNG
	var out := []
	for s: float in [0.0, 1.0]:
		var on := _limb_on_rung(ph + s, h + 1.62)
		out.append(Vector3(-0.16 + 0.32 * s, on.x, -0.36 + on.y))
	for s: float in [0.0, 1.0]:
		var on := _limb_on_rung(ph + 1.0 - s, h + 0.10)
		out.append(Vector3(-0.12 + 0.24 * s, on.x + 0.115, -0.22 + on.y))
	return out


## Height and how far off the ladder a hand or foot is: it holds a rung while he rises past it, then
## lets go and takes the one two above.
func _limb_on_rung(ph: float, reach: float) -> Vector2:
	var cyc := fposmod(ph, 2.0)
	var base := reach - (cyc - 0.7) * RUNG
	var rung := roundf((reach - (cyc - 0.7) * RUNG) / RUNG) * RUNG
	if cyc < 1.4:
		return Vector2(rung, 0.0)
	var u := (cyc - 1.4) / 0.6
	return Vector2(lerpf(rung if is_equal_approx(rung, base) else base, base + 2.0 * RUNG, smoothstep(0.0, 1.0, u)), sin(u * PI) * 0.06)


func _let_go(at: Vector3) -> void:
	_ladder = {}
	player.hero.grip_l = []
	player.hero.grip_r = []
	legs.visible = false
	player.global_position = at
	player.camera.rotation.z = 0.0
	player._collider.disabled = false


func _top_out() -> void:
	var f: Transform3D = _ladder.f
	var top: Vector3 = f.affine_inverse() * (_ladder.top as Vector3)
	var hold: Dictionary = _ladder
	_begin("ladder_off", 0.80, null, f)
	var sp := f.affine_inverse()
	var eye := _eye_here(sp)
	var look := _look_here(sp)
	_ladder = hold
	_tracks = {
		"eye": [[0.0, eye], [0.38, Vector3(0, top.y + 1.10, -0.20)], [0.80, top + Vector3(0, STAND, 0)]],
		"look": [[0.0, look], [0.38, Vector3(-0.45, look.y * 0.4, 0.05)], [0.80, Vector3(-0.05, 0, 0)]],
	}
	var from := _rungs(float(hold.h))
	_tracks["hips"] = [[0.0, Vector3(0.67, 0.0, 0.12)], [0.80, Vector3(0.74, 0.0, 0.08)]]
	_tracks["foot_l"] = [[0.0, from[2]], [0.30, Vector3(-0.12, top.y + 0.02, -0.16)], [0.52, top + Vector3(-0.10, 0.11, 0.25)], [0.80, top + Vector3(-0.10, 0.11, 0.0)]]
	_tracks["foot_r"] = [[0.0, from[3]], [0.42, Vector3(0.12, top.y - 0.10, -0.16)], [0.74, top + Vector3(0.10, 0.11, 0.0)]]
	_grips = [[0.05, 0.5, "l", Vector3(-0.24, top.y + 0.03, -0.42), Vector3(-1, 0, 0)], [0.05, 0.42, "r", Vector3(0.24, top.y + 0.03, -0.42), Vector3(1, 0, 0)]]
	_sound(0.1, "res://audio/sfx/cloth_climb.ogg", -10.0)
	_cue(0.72, func() -> void: player._play_sfx("footstep", 0.9, 0.96))
	_then = func() -> void: _ladder = {}


# ------------------------------------------------------------------ sitting and leaning

## `seat` is the top of what he sits on, `facing` the way he looks from it. A lean keeps him on his feet
## with a forearm on the counter. `rest` is called once a second while he stays.
func sit(seat: Vector3, facing: Vector3, lean := false, rest := Callable()) -> void:
	facing.y = 0.0
	var f := Transform3D(Basis.looking_at(facing.normalized()), seat)
	_begin("sit", 0.95 if not lean else 0.6, null, f)
	var sp := f.affine_inverse()
	var eye := _eye_here(sp)
	var look := _look_here(sp)
	var g := (sp * player.global_position).y
	var stood := player.global_position
	var down := Vector3(0, 0.76, 0.04) if not lean else Vector3(0.0, 1.46 + g, 0.0)
	var pitch := -0.10
	_tracks = {
		"eye": [[0.0, eye], [_dur * 0.45, Vector3(down.x * 0.5 + eye.x * 0.4, maxf(down.y + 0.45, eye.y - 0.10) if not lean else eye.y, lerpf(eye.z, -0.16, 0.7) if not lean else eye.z * 0.4)], [_dur * 0.85, down + Vector3(0, -0.035, 0)], [_dur, down]],
		"look": [[0.0, look], [_dur * 0.5, Vector3(-0.55 if not lean else -0.35, look.y * 0.3, 0.0)], [_dur, Vector3(pitch, 0.0, 0.0)]],
		"hips": [[0.0, Vector3(0.73, look.y * 0.5, 0.08)], [_dur, Vector3(0.70 if not lean else 0.72, 0.0, 0.06 if not lean else 0.14)]],
		"toe": [[0.0, Vector3(0, 0.15, 0.3)]],
		"foot_l": [[0.0, Vector3(eye.x - 0.1, g + 0.11, eye.z)], [_dur * 0.7, Vector3(-0.15, g + 0.11, -0.46 if not lean else 0.02)]],
		"foot_r": [[0.0, Vector3(eye.x + 0.1, g + 0.11, eye.z + 0.05)], [_dur * 0.85, Vector3(0.14, g + 0.11, -0.36 if not lean else 0.20)]],
	}
	if g > -0.36 and not lean:      # a low seat: legs out in front
		_tracks["foot_l"][1][1].z = -0.66
		_tracks["foot_r"][1][1].z = -0.54
	_sound(_dur * 0.8, "res://audio/sfx/sit_down.ogg", -9.0 if not lean else -18.0)
	_then = func() -> void:
		player._collider.disabled = true
		seated = {"f": f, "eye": down, "stood": stood, "lean": lean, "rest": rest, "t": 0.0, "sec": 0.0}
		if _roused:
			_roused = false
			get_up()


var rocker: Node3D              # the rocking chair under him, if it is one

func _sit_still(delta: float) -> void:
	var f: Transform3D = seated.f
	seated.t += delta
	seated.sec += delta
	if seated.sec >= 1.0:
		seated.sec = 0.0
		if (seated.rest as Callable).is_valid():
			(seated.rest as Callable).call()
	var home := _yaw_of(f)
	player.rotation.y = home + clampf(wrapf(player.rotation.y - home, -PI, PI), -1.5, 1.5)
	var breathe := sin(seated.t * 1.4) * 0.004
	var at: Vector3 = seated.eye + Vector3(0, breathe, 0)
	if is_instance_valid(rocker):
		var a := sin(seated.t * 1.75) * 0.05 * smoothstep(0.0, 2.0, seated.t)
		rocker.rotation.x = -a
		at = at.rotated(Vector3.RIGHT, a)
	if seated.lean:      # a forearm along the bar
		player.hero.grip_l = [f * Vector3(-0.20, 0.035, -0.40), f.basis * Vector3(0.9, 0.0, -0.35), smoothstep(0.0, 0.4, seated.t) * (1.0 - player.hero.ads)]
	var cam: Camera3D = player.camera
	cam.position = Vector3(0, STAND, 0)
	player.global_position = f * at - Vector3(0, STAND, 0)
	player.recoil_pitch = move_toward(player.recoil_pitch, 0.0, delta * 0.72)
	cam.rotation = Vector3(clampf(player.look_pitch + player.recoil_pitch, -1.35, 1.25), 0.0, 0.0)
	player.hero.want_ads = Input.is_mouse_button_pressed(MOUSE_BUTTON_RIGHT) and Input.mouse_mode == Input.MOUSE_MODE_CAPTURED
	_t = _dur
	_feet(f)
	player.hero.move_speed = 0.0
	if seated.t > 0.3 and (Input.get_vector("move_left", "move_right", "move_forward", "move_back").length() > 0.3 or Input.is_key_pressed(KEY_SPACE)):
		get_up()


func get_up() -> void:
	if seated.is_empty() or kind != "":
		return
	var f: Transform3D = seated.f
	var s := seated
	_begin("stand", 0.6, null, f)
	var sp := f.affine_inverse()
	var eye := _eye_here(sp)
	var look := _look_here(sp)
	var end: Vector3 = sp * (s.stood + Vector3(0, STAND, 0))
	_tracks = {
		"eye": [[0.0, eye], [0.24, Vector3(eye.x, eye.y + 0.16, eye.z - (0.16 if not s.lean else 0.0))], [0.6, end]],
		"look": [[0.0, look], [0.24, look + Vector3(-0.12, 0, 0)], [0.6, look]],
	}
	seated = {}
	player.hero.grip_l = []
	if is_instance_valid(rocker):
		rocker.rotation.x = 0.0
	rocker = null


## Shaken loose by a blow: whatever he was at, he is on his feet and free to move.
func knock_loose() -> void:
	if not seated.is_empty() and kind == "":
		get_up()
	elif kind == "sit":
		_roused = true
	elif not _ladder.is_empty() and kind == "":
		_ladder.h = maxf(0.06, float(_ladder.h) - 0.30)      # his boots slip a rung; his hands hold
