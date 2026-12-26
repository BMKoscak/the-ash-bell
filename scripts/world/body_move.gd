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
	_then = Callable()
	_off = Vector2.ZERO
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
	cam.rotation = Vector3(clampf(look.x, -1.35, 1.25), 0.0, look.z)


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
	legs.pose(sp * pelvis, sp * _at("foot_l"), sp * _at("foot_r"), sp.basis * dir.rotated(Vector3.UP, toe.y), sp.basis * dir.rotated(Vector3.UP, -toe.y), toe.z)


func _hands(sp: Transform3D) -> void:
	var l := []
	var r := []
	for g in _grips:
		var w := smoothstep(g[0] - 0.16, g[0], _t) * (1.0 - smoothstep(g[1], g[1] + 0.2, _t))
		if w <= 0.0:
			continue
		var e := [sp * (g[3] as Vector3), (sp.basis * (g[4] as Vector3)).normalized(), w]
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

const HORN := Vector3(0.0, 2.02, -0.20)
const STIRRUP := Vector3(0.335, 1.045, -0.27)
const RIDE_EYE := Vector3(0.0, 2.52, 0.12)     # Horse.SADDLE plus the riding camera height
const RIDE_HIPS := Vector3(0.52, 0.0, 0.02)


## From whichever side of him Eli is on: hand to the horn, near foot in the stirrup, up, over, down.
func mount_up(horse: Node3D, then: Callable) -> void:
	_begin("mount", 1.75, horse)
	var sp := _space().affine_inverse()
	var eye := _eye_here(sp)
	var look := _look_here(sp)
	var s := -1.0 if eye.x < 0.0 else 1.0
	var face := s * PI * 0.5          # square to the saddle
	look.y = face + wrapf(look.y - face, -PI, PI)
	var g := sp * player.global_position
	_tracks = {
		"eye": [[0.0, eye], [0.42, Vector3(s * 0.74, 1.60, -0.10)], [0.66, Vector3(s * 0.70, 1.50, -0.08)], [1.05, Vector3(s * 0.50, 2.44, 0.02)], [1.32, Vector3(s * 0.12, 2.62, 0.10)], [1.55, RIDE_EYE - Vector3(0, 0.06, 0)], [1.75, RIDE_EYE]],
		"look": [[0.0, look], [0.40, Vector3(-0.62, face * 0.92, 0.0)], [0.66, Vector3(-0.50, face * 0.86, s * 0.03)], [1.05, Vector3(-0.62, face * 0.55, s * 0.10)], [1.34, Vector3(-0.30, face * 0.16, s * 0.05)], [1.75, Vector3(-0.06, 0.0, 0.0)]],
		"hips": [[0.0, Vector3(0.72, look.y, 0.08)], [0.42, Vector3(0.70, face * 0.8, 0.10)], [1.05, Vector3(0.66, face * 0.6, 0.10)], [1.40, Vector3(0.55, 0.0, 0.05)], [1.75, RIDE_HIPS]],
		"toe": [[0.0, Vector3(0.0, 0.1, 0.2)], [1.05, Vector3(0.0, 0.1, 0.4)], [1.5, Vector3(0.12, 0.25, 0.9)]],
	}
	var stir := Vector3(s * STIRRUP.x, STIRRUP.y, STIRRUP.z)
	var over := Vector3(-s * STIRRUP.x, STIRRUP.y, STIRRUP.z)
	var ground := g.y + 0.11
	var near := [[0.0, Vector3(eye.x, ground, eye.z)], [0.30, Vector3(s * 0.66, 0.80, -0.12)], [0.50, stir + Vector3(s * 0.05, 0.03, 0)], [0.60, stir], [1.75, stir]]
	var far := [[0.0, Vector3(eye.x + s * 0.12, ground, eye.z + 0.1)], [0.45, Vector3(s * 0.72, ground, 0.10)], [0.68, Vector3(s * 0.72, ground, 0.12)], [0.98, Vector3(s * 0.62, 1.55, 0.62)], [1.18, Vector3(s * 0.10, 2.10, 0.78)], [1.38, Vector3(-s * 0.46, 1.62, 0.30)], [1.60, over], [1.75, over]]
	_tracks["foot_l"] = near if s < 0.0 else far
	_tracks["foot_r"] = far if s < 0.0 else near
	_grips = [[0.34, 1.52, "l", HORN, Vector3(0.0, 1.0, -0.25)]]
	_sound(0.30, "res://audio/sfx/saddle_creak.ogg", -5.0)
	_sound(1.46, "res://audio/sfx/saddle_creak.ogg", -8.0, 0.85)
	_cue(0.70, func() -> void: horse.set("lean", s * 0.045))
	_cue(1.46, func() -> void:
		horse.set("lean", 0.0)
		horse.set("_land_bump_v", 0.55))
	_then = then


## Off the way he got on: far leg back over, down, both boots on the ground a pace clear of him.
func step_down(horse: Node3D, to: Vector3, then: Callable) -> void:
	_begin("dismount", 1.35, horse)
	var sp := _space().affine_inverse()
	var end := sp * (to + Vector3(0, STAND, 0))
	var s := -1.0 if end.x < 0.0 else 1.0
	var look := _look_here(sp)
	var face := s * PI * 0.5
	look.y = wrapf(look.y, -PI, PI)
	var ground := end.y - STAND + 0.11
	_tracks = {
		"eye": [[0.0, _eye_here(sp)], [0.30, Vector3(s * 0.14, 2.62, 0.02)], [0.62, Vector3(s * 0.52, 2.42, 0.0)], [0.98, Vector3(s * 0.84, end.y - 0.10, 0.02)], [1.35, end]],
		"look": [[0.0, look], [0.34, Vector3(-0.60, face * 0.35, -s * 0.05)], [0.68, Vector3(-0.62, face * 0.70, s * 0.06)], [1.0, Vector3(-0.42, face * 0.78, 0.0)], [1.35, Vector3(-0.08, face * 0.55, 0.0)]],
		"hips": [[0.0, RIDE_HIPS], [0.62, Vector3(0.66, face * 0.6, 0.10)], [1.35, Vector3(0.74, face * 0.6, 0.08)]],
		"toe": [[0.0, Vector3(0.12, 0.25, 0.9)], [0.5, Vector3(0.0, 0.1, 0.4)], [1.35, Vector3(0.0, 0.1, 0.2)]],
	}
	var stir := Vector3(s * STIRRUP.x, STIRRUP.y, STIRRUP.z)
	var over := Vector3(-s * STIRRUP.x, STIRRUP.y, STIRRUP.z)
	var near := [[0.0, stir], [0.88, stir], [1.08, Vector3(s * 0.80, 0.72, -0.10)], [1.30, Vector3(end.x - s * 0.05, ground, end.z - 0.08)]]
	var far := [[0.0, over], [0.22, Vector3(-s * 0.46, 1.62, 0.30)], [0.40, Vector3(s * 0.10, 2.10, 0.78)], [0.62, Vector3(s * 0.62, 1.50, 0.55)], [0.92, Vector3(s * 0.82, ground, 0.16)], [1.35, Vector3(end.x + s * 0.05, ground, end.z + 0.10)]]
	_tracks["foot_l"] = near if s < 0.0 else far
	_tracks["foot_r"] = far if s < 0.0 else near
	_grips = [[0.16, 0.92, "l", HORN, Vector3(0.0, 1.0, -0.25)]]
	_sound(0.10, "res://audio/sfx/saddle_creak.ogg", -7.0, 1.08)
	_cue(0.45, func() -> void: horse.set("lean", s * 0.045))
	_cue(0.95, func() -> void:
		horse.set("lean", 0.0)
		player._play_sfx("footstep", 0.8, 0.86))
	_cue(1.24, func() -> void: player._play_sfx("footstep", 0.92, 0.98))
	_then = then


## Every frame in the saddle: legs round him, feet in the stirrups, the free hand on the reins.
func ride(horse: Node3D) -> void:
	var t := horse.global_transform
	var sp := Transform3D(t.basis.orthonormalized(), t.origin)
	var bob := Vector3(0, player.camera.position.y - (RIDE_EYE.y - 1.40), 0)
	var roll: float = horse.get("_roll")
	var tip := Basis(Vector3.BACK, roll) * Basis(Vector3.RIGHT, -float(horse.get("_pitch")))
	var pelvis := Transform3D(Basis(), RIDE_EYE + Vector3(0, -RIDE_HIPS.x, RIDE_HIPS.z) + bob)
	var swing: float = sin(player.motion_time * 7.0) * 0.012 * clampf(absf(horse.get("speed")) / 7.0, 0.0, 1.0)
	var l := tip * Vector3(-STIRRUP.x, STIRRUP.y, STIRRUP.z + swing)
	var r := tip * Vector3(STIRRUP.x, STIRRUP.y, STIRRUP.z - swing)
	legs.pose(sp * pelvis, sp * l, sp * r, sp.basis * Vector3(-0.28, 0.12, -1.0), sp.basis * Vector3(0.28, 0.12, -1.0), 0.9)
	var hero: HeroRevolver = player.hero
	var w := (1.0 - smoothstep(0.0, 0.5, hero.ads)) if hero.busy in ["", "recock", "draw", "whip"] and player.drink_left <= 0.0 else 0.0
	_rein_w = move_toward(_rein_w, w, get_physics_process_delta_time() * 5.0)
	# He gathers them as he asks for more, and leans them over into a turn.
	var pull := clampf(float(horse.get("speed")) / 14.0, 0.0, 1.0)
	var at := Vector3(-0.055 - clampf(float(horse.get("turn_vel")), -1.0, 1.0) * 0.07, 2.13 + bob.y * 0.6, -0.27 - 0.07 * pull + (0.10 if horse.get("_braking") else 0.0))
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
	_sound(0.30, "res://audio/sfx/grab_iron.ogg", -8.0)
	_cue(0.46, func() -> void: player._play_sfx("footstep", 0.92, 0.98))
	_cue(0.98, func() -> void: player._play_sfx("footstep", 0.84, 0.90))
	_then = then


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
	_ladder = {"f": f, "h": h, "high": high, "top": top, "phase": h / RUNG, "last": int(h / RUNG)}
	_tracks = {"eye": [[0.0, eye], [_dur, Vector3(0, h + 1.55, 0.02)]], "look": [[0.0, look], [_dur, Vector3(0.10 if not from_top else -0.3, 0.0, 0.0)]]}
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
	if Input.is_key_pressed(KEY_SPACE) or h < 0.05:
		_let_go(f * Vector3(0, maxf(h - 0.05, 0.0), 0.12))
		return
	if h > float(_ladder.high) - 0.62:
		_top_out()
		return
	_ladder.h = h
	var ph := h / RUNG
	if int(ph) != int(_ladder.last):
		_ladder.last = int(ph)
		player._play_sfx("footstep", 1.05, 1.18)
	# Opposite hand and foot move together, one rung-pair at a time.
	var pull := absf(sin(ph * PI * 0.5)) * 0.03 * signf(absf(go))
	var cam: Camera3D = player.camera
	cam.position = Vector3(0, STAND, 0)
	player.global_position = f * Vector3(sin(ph * PI) * 0.028, h + 1.55 - pull, 0.02) - Vector3(0, STAND, 0)
	var home := _yaw_of(f)
	player.rotation.y = home + clampf(wrapf(player.rotation.y - home, -PI, PI), -1.1, 1.1)
	cam.rotation = Vector3(player.look_pitch, 0.0, sin(ph * PI) * 0.018)
	var hands := []
	var feet := []
	for s in [0.0, 1.0]:
		hands.append(_limb_on_rung(ph + s, h + 1.62))
		feet.append(_limb_on_rung(ph + 1.0 - s, h + 0.10))
	var b := f.basis
	player.hero.grip_l = [f * Vector3(-0.16, hands[0].x, -0.36 + hands[0].y), b * Vector3(-1.0, 0.0, 0.0), 1.0]
	player.hero.grip_r = [f * Vector3(0.16, hands[1].x, -0.36 + hands[1].y), b * Vector3(1.0, 0.0, 0.0), 1.0]
	var pelvis := Transform3D(b, f * Vector3(0, h + 0.88, 0.14))
	legs.pose(pelvis, f * Vector3(-0.12, feet[0].x + 0.115, -0.22 + feet[0].y), f * Vector3(0.12, feet[1].x + 0.115, -0.22 + feet[1].y), b * Vector3(-0.1, 0.0, -1.0), b * Vector3(0.1, 0.0, -1.0), 0.35)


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
	_sound(_dur * 0.8, "res://audio/sfx/saddle_creak.ogg", -16.0, 0.8)
	_then = func() -> void:
		player._collider.disabled = true
		seated = {"f": f, "eye": down, "stood": stood, "lean": lean, "rest": rest, "t": 0.0, "sec": 0.0}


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
	var cam: Camera3D = player.camera
	cam.position = Vector3(0, STAND, 0)
	player.global_position = f * (seated.eye + Vector3(0, breathe, 0)) - Vector3(0, STAND, 0)
	cam.rotation = Vector3(player.look_pitch, 0.0, 0.0)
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


## Shaken loose by a blow: whatever he was at, he is on his feet and free to move.
func knock_loose() -> void:
	if not seated.is_empty() and kind == "":
		get_up()
