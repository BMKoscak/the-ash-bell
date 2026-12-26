class_name AshBody
extends Node
## What being shot does to one of the dead, from the first hole to the heap of ash: where each round
## went in, which part was thrown back, the limb that breaks off, the knee that gives, the crawl, the
## fall and the burning down after. The enemy decides what he does; this decides what state he is in.

const LIMBS := {"arm_l": ["hand_l", "arm_l"], "arm_r": ["hand_r", "arm_r"], "leg_l": ["shin_l"], "leg_r": ["shin_r"]}
const WIDE := {"hand_l": 0.13, "arm_l": 0.15, "hand_r": 0.13, "arm_r": 0.15, "shin_l": 0.13, "shin_r": 0.13}
const HOLE := {"belt": 0.040, "silver": 0.056, "salt": 0.024, "powder": 0.075, "whip": 0.0, "fire": 0.0}
const ARM_BREAKS := 40.0             # harm one arm takes before it goes
const LEG_BREAKS := 34.0
const BLEED := 5.0                   # what a crawler loses a second: he never crawls for long
const CRAWL := 0.75

var foe: CharacterBody3D
var skin: AshSkin
var rig: BodyRig
var mode := ""                       # "", "down", "rise", "crawl", "dead", "ash"
var living := false                  # the Choir: men, not cinders
var boss := false
var met := {}                        # where the last shot went in
var _harm := {}
var _t := 0.0
var _knock_cd := 0.0
var _burn := 0.0
var _heap: AshHeap
var _embers: GPUParticles3D
var _smoke: GPUParticles3D
var _shape: CollisionShape3D
var _tall_shape: Shape3D
var _bleed := 0.0
var _bite := 0.0
var _way := Vector3.FORWARD          # the way the last blow was going
var _round := "belt"
var _far := 5.0
var _tint := Color(1.0, 0.36, 0.08)
var _rise_len := 1.0
static var _low: SphereShape3D


static func attach(to: CharacterBody3D) -> AshBody:
	var sk := ActorRig.skeleton_of(to.get("character_model")) if to.get("character_model") else null
	if sk == null:
		return null
	var b := AshBody.new()
	b.name = "Body"
	b.foe = to
	var kind: String = to.get("archetype")
	b.living = kind == "choir"
	b.boss = not kind in ["husk", "choir"]
	b.skin = AshSkin.new(to.get("character_model"), sk, randf_range(0.34, 0.44) if kind == "husk" else 0.0, randf_range(0.0, 50.0))
	if b.boss and to.get("fury"):
		b._tint = (to.get("fury") as BossFury).tint
	b.skin.tint(b._tint, b.living)
	to.add_child(b)
	b.rig = BodyRig.new()
	b.rig.setup(to.get("character_model"), sk, b.skin)
	b.rig.stiff = 0.34 if b.boss else 1.0
	b.rig.settled.connect(b._settled)
	for c in to.get_children():
		if c is CollisionShape3D:
			b._shape = c
			b._tall_shape = c.shape
	if not b.rig.ok():
		push_warning("No body rig for " + kind)
	return b


func _fx() -> AshFx:
	return AshFx.here(get_tree().current_scene)


# ------------------------------------------------------------------ a shot

## Where a line goes into him. `head` when the enemy has already called it a head shot.
func aim(from: Vector3, dir: Vector3, head: bool) -> Dictionary:
	met = rig.meet(from, dir)
	if head and not met.is_empty() and met.zone != "head":
		var h := rig.place("head")
		var mid := h.origin + h.basis.y * 0.10 * rig.tall
		var close := from + dir * (mid - from).dot(dir)
		var off := (close - mid).limit_length(0.10 * rig.tall)
		met = {"part": "head", "zone": "head", "at": mid + off - dir * sqrt(maxf(0.0, 0.0144 * rig.tall * rig.tall - off.length_squared())), "on": true}
		met.bind = rig.to_bind("head", met.at)
	_way = dir
	_far = from.distance_to(met.at) if not met.is_empty() else 5.0
	return met


## The mark, the jolt and what flies off. Called before the harm is counted.
func shot(harm: float, kind: String) -> void:
	_round = kind
	if met.is_empty():
		return
	var zone: String = met.zone
	var r: float = HOLE.get(kind, 0.04) * randf_range(0.88, 1.12) * (0.85 if zone.begins_with("arm") or zone == "head" else 1.0)
	if boss or living:
		r = minf(r, 0.046)
	if r > 0.0:
		skin.hole(met.bind, r, kind == "silver")
	skin.flash(met.bind, 0.35 if living else (0.7 if boss else 1.0))
	rig.jolt(zone, _way, met.at, {"silver": 0.8, "powder": 1.5}.get(kind, 1.0) * lerpf(1.2, 0.8, clampf(_far / 25.0, 0.0, 1.0)))
	if rig.limp:
		rig.shove(met.part, _way * 2.6)
	_fx().wound(met.at, _way, zone, kind, living, _tint)
	_harm[zone] = float(_harm.get(zone, 0.0)) + harm


## After the harm is counted and he is still up: limbs that go, knees that give.
func tell() -> void:
	if met.is_empty():
		return
	var zone: String = met.zone
	var hurt: float = _harm.get(zone, 0.0)
	if boss:
		# A great one is harder: past a tenth of his strength in one place, a piece of him goes there.
		if hurt > float(foe.get("max_health")) * 0.10:
			_harm[zone] = 0.0
			_spall(met.at, 1.0)
			rig.jolt(zone, _way, met.at, 2.4)
		return
	if living:
		if zone.begins_with("leg"):
			knock(zone)
		return
	if zone.begins_with("arm") and hurt >= ARM_BREAKS:
		sever(zone)
	elif zone.begins_with("leg"):
		if hurt >= LEG_BREAKS:
			sever(zone)
		knock(zone)


func _spall(at: Vector3, size: float) -> void:
	var fx := _fx()
	fx.puff("ash", at, -_way + Vector3.UP * 0.4, 1.0, size)
	fx.puff("char", at, -_way + Vector3.UP * 0.5, 1.0, size)
	fx.puff("spark", at, Vector3.UP, 1.0, size)
	fx.puff("cloth", at, Vector3.UP, 1.0, size)
	fx.sound("limb_break", at, -1.0, 1.0, "impact_wood")


## A limb goes to ash and scraps where it was hit; the stump is left alight.
func sever(zone: String, high := false) -> bool:
	if living or boss or not LIMBS.has(zone) or not rig.ok():
		return false
	var parts: Array = LIMBS[zone]
	var p: String = parts[parts.size() - 1 if high else 0]
	if rig.gone.has(parts[0]):
		return false
	var frame: Transform3D = rig._frames[p]
	if not skin.cut(frame.origin, frame.basis.y, WIDE[p]):
		return false
	var t := rig.place(p)
	var l: float = rig._long[p] * rig.tall
	var fx := _fx()
	for i in 3:
		var at := t.origin + t.basis.y * l * (0.15 + 0.45 * i)
		fx.puff("ash", at, _way + Vector3.UP * 0.3, 0.6, 0.8)
		if i < 2:
			fx.puff("char", at, _way + Vector3.UP * 0.7, 1.0, 1.0)
			fx.puff("cloth", at, _way + Vector3.UP * 0.5, 0.8, 1.0)
	fx.puff("spark", t.origin, t.basis.y + Vector3.UP * 0.5, 1.0, 1.1)
	fx.flash(t.origin, _tint, 1.2, 3.0, 0.3)
	fx.sound("limb_break", t.origin, 0.0, 1.0, "impact_wood")
	rig.gone[p] = true
	rig.gone[parts[0]] = true
	if zone.begins_with("leg"):
		rig.gone["foot" + p.right(2)] = true
	if zone == "arm_r":
		_disarm()
	return true


## The Colt goes with the hand that held it.
func _disarm() -> void:
	var gun: Node3D = foe.get("_gun_prop")
	if gun:
		foe.set("_gun_prop", null)
		_shed(gun, 0.9)
		(foe.get("_specials") as Array).erase("aim")
		if foe.get("state") == "aim":
			foe.call("_end_special", 2.0, 4.0)
	var lamp: Node3D = foe.get("_lamp")
	if lamp:
		foe.set("_lamp", null)
		_shed(lamp, 1.4)


## Something he wore or carried falls by itself and lies there a while.
func _shed(n: Node3D, weight: float) -> void:
	var box := AABB()
	var any := false
	var inv := n.global_transform.affine_inverse()
	for mi in n.find_children("*", "MeshInstance3D", true, false):
		if not (mi as MeshInstance3D).is_visible_in_tree():
			continue
		var b := (inv * (mi as MeshInstance3D).global_transform) * (mi as MeshInstance3D).get_aabb()
		box = b if not any else box.merge(b)
		any = true
	var body := RigidBody3D.new()
	body.collision_layer = 0
	body.collision_mask = 1
	body.mass = weight
	body.angular_damp = 1.2
	var at := n.global_transform
	var sc := at.basis.get_scale()
	var shape := CollisionShape3D.new()
	var bs := BoxShape3D.new()
	bs.size = (box.size * sc).clamp(Vector3.ONE * 0.03, Vector3.ONE * 0.6)
	shape.shape = bs
	shape.position = box.get_center() * sc
	body.add_child(shape)
	get_tree().current_scene.add_child(body)
	body.global_transform = Transform3D(at.basis.orthonormalized(), at.origin)
	n.top_level = false
	n.reparent(body, false)
	n.transform = Transform3D(Basis.from_scale(sc), Vector3.ZERO)
	body.add_collision_exception_with(foe)
	body.linear_velocity = foe.velocity * 0.5 + _way * 0.9 + Vector3(randf_range(-0.6, 0.6), 1.2, randf_range(-0.6, 0.6))
	body.angular_velocity = Vector3(randf_range(-5, 5), randf_range(-5, 5), randf_range(-5, 5))
	for l in n.find_children("*", "Light3D", true, false):
		body.create_tween().tween_property(l, "light_energy", 0.0, 5.0)
	var tw := body.create_tween()
	tw.tween_interval(40.0)
	tw.tween_property(n, "scale", Vector3.ONE * 0.01, 1.0)
	tw.tween_callback(body.queue_free)


# ------------------------------------------------------------------ down, up, and along the ground

func busy() -> bool:
	return mode in ["down", "rise", "crawl"]


## A leg goes from under him. He gets up again if he still has two.
func knock(zone: String) -> void:
	if foe.get("dead") or foe.get("scripted") or foe.get("_climbing") or boss:
		return
	var lame := rig.gone.has("shin_l") or rig.gone.has("shin_r")
	if mode == "crawl" or mode == "down" or (_knock_cd > 0.0 and not lame):
		return
	var s := zone.right(2)
	var push := {"shin" + s: _way * 3.2, "leg" + s: _way * 1.6, "chest": -_way * 0.5}
	if not rig.collapse(foe.velocity * 0.8, push, Vector3.UP.cross(_way) * -1.1, 0.75, 0.25, [foe, foe.get("player")]):
		return
	mode = "down"
	_t = 0.0
	_knock_cd = 6.0
	foe.call("_end_special", 2.0, 4.0)
	foe.set("_poise", 0.0)
	_lie_low(true)


func _lie_low(on: bool) -> void:
	if _shape == null:
		return
	if _low == null:
		_low = SphereShape3D.new()
		_low.radius = 0.5
	_shape.shape = _low if on else _tall_shape
	_shape.position = Vector3(0, 0.45, 0) if on else Vector3(0, 0.93, 0)


## Called every physics tick in place of his own thinking. True while he is not on his feet.
func holds(delta: float) -> bool:
	_knock_cd = maxf(0.0, _knock_cd - delta)
	if not busy():
		return false
	_t += delta
	match mode:
		"down":
			foe.velocity = Vector3.ZERO
			if rig.limp:
				_shape.global_position = rig.middle() + Vector3(0, 0.12, 0)
			elif _t > 1.0 or _t > 9.0:
				_settled()
		"rise":
			_sink(delta)
			if _t > _rise_len * 0.45 and is_instance_valid(foe.get("player")):
				_turn_to_him(delta * 5.0)
			if _t >= _rise_len:
				mode = ""
				rig.lift = 0.0
				_lie_low(false)
				foe.set("_anim_now", "")
				foe.set("state", "recover")
				foe.set("timer", 0.15)
		"crawl":
			_crawl(delta)
	return true


func _sink(delta: float) -> void:
	foe.velocity = Vector3(0, 0.0 if foe.is_on_floor() else foe.velocity.y - 22.0 * delta, 0)
	foe.move_and_slide()


func _turn_to_him(k: float) -> void:
	var to: Vector3 = (foe.get("player") as Node3D).global_position - foe.global_position
	if Vector2(to.x, to.z).length() > 0.2:
		foe.global_rotation = Vector3(0, lerp_angle(foe.global_rotation.y, atan2(-to.x, -to.z), clampf(k, 0.0, 1.0)), 0)


## Brings the man's own node to where his body has got to, without moving the body.
func _follow(anim_key: String, turn_with: bool) -> void:
	var mid := rig.middle()
	var q := PhysicsRayQueryParameters3D.create(mid + Vector3(0, 0.35, 0), mid - Vector3(0, 3.0, 0), 1)
	var skip: Array[RID] = []
	for e in get_tree().get_nodes_in_group("enemy"):
		if e is CollisionObject3D:
			skip.append(e.get_rid())
	if is_instance_valid(foe.get("player")):
		skip.append((foe.get("player") as CollisionObject3D).get_rid())
	q.exclude = skip
	var floor_hit := foe.get_world_3d().direct_space_state.intersect_ray(q)
	(foe.get("pivot") as Node3D).rotation = Vector3.ZERO
	foe.global_position = floor_hit.position + Vector3(0, 0.02, 0) if not floor_hit.is_empty() else Vector3(mid.x, minf(mid.y, foe.global_position.y), mid.z)
	if anim_key == "":
		return
	foe.call("_play_anim", anim_key, 1.0, true)
	var way := rig.lying_way() * Vector3(1, 0, 1)
	if turn_with and way.length() > 0.12:
		# The way this animation lies, against the way he lies.
		var sk := rig.get_skeleton()
		var lies: Vector3 = (sk.global_basis * (sk.get_bone_global_pose(rig.bones["CC_Base_Head"]).origin - sk.get_bone_global_pose(rig.bones["CC_Base_Hip"]).origin)) * Vector3(1, 0, 1)
		if lies.length() > 0.1:
			foe.rotate_y(lies.normalized().signed_angle_to(way.normalized(), Vector3.UP))


func _settled() -> void:
	if mode == "dead":
		_lie_still()
		return
	if mode != "down":
		return
	if rig.fell:
		foe.set("health", 0)
		foe.call("_die")
		return
	_t = 0.0
	if rig.gone.has("shin_l") or rig.gone.has("shin_r"):
		_follow("crawl", true)
		mode = "crawl"
		_lie_low(true)
		rig.ground = foe.global_position.y
		return
	_follow("rise", true)
	var a: AnimationPlayer = foe.get("anim")
	_rise_len = 1.6
	if a and a.is_playing():
		_rise_len = a.current_animation_length / 1.15
		a.speed_scale = 1.15
	mode = "rise"
	_lie_low(false)


## No leg to stand on: he comes on over the ground by his hands, and is burning out as he does it.
func _crawl(delta: float) -> void:
	var p: CharacterBody3D = foe.get("player")
	_bleed += BLEED * delta
	if _bleed >= 5.0:
		_bleed -= 5.0
		met = {}
		_round = "fire"
		foe.set("health", int(foe.get("health")) - 5)
		if int(foe.get("health")) <= 0:
			foe.call("_die")
			return
	if not is_instance_valid(p) or _t < 0.5:
		_sink(delta)
		return
	rig.ground = foe.global_position.y
	_turn_to_him(delta * 1.8)
	var to := p.global_position - foe.global_position
	var flat := Vector2(to.x, to.z).length()
	_bite = maxf(0.0, _bite - delta)
	var a: AnimationPlayer = foe.get("anim")
	# He pulls, then drags: the ground goes by in heaves.
	var heave := 0.35 + 1.0 * absf(sin(_t * 2.2))
	var go := -foe.global_basis.z * CRAWL * heave if flat > 1.15 else Vector3.ZERO
	if a:
		a.speed_scale = 1.0 if flat > 1.15 else 0.4
	foe.velocity = Vector3(go.x, 0.0 if foe.is_on_floor() else foe.velocity.y - 22.0 * delta, go.z)
	foe.move_and_slide()
	if flat < 1.35 and absf(to.y) < 1.2 and _bite <= 0.0:
		_bite = 1.7
		p.call("take_damage", 6)
		foe.call("_say", foe.call("_attack_voice"))


# ------------------------------------------------------------------ dying

## The last of him. Which way he goes down depends on where the round went in and what round it was.
func fall() -> void:
	mode = "dead"
	_t = 0.0
	var zone: String = met.get("zone", "chest")
	var part: String = met.get("part", "chest")
	var near := lerpf(1.3, 0.75, clampf(_far / 22.0, 0.0, 1.0))
	var over := Vector3.UP.cross(_way * Vector3(1, 0, 1)).normalized()
	var push := {}
	var spin := Vector3.ZERO
	var will := 0.5
	var hold := 0.2
	var side := 0.0
	if not met.is_empty():
		side = clampf((met.at - rig.place("chest").origin).cross(_way).y * 6.0, -1.0, 1.0)
	match zone:
		"head":
			push = {"head": _way * 6.0 + Vector3.UP * 0.8, "chest": _way * 1.7}
			spin = over * 1.2 + Vector3.UP * side
			will = 0.10
			hold = 0.45
		"gut":
			push = {"pelvis": _way * 2.4, "chest": _way * 0.4, "head": -_way * 0.4}
			spin = -over * 3.0
			will = 0.8
			hold = 0.6
		"arm_l", "arm_r":
			push = {part: _way * 5.0, "chest": _way * 1.9}
			spin = over * 0.8 + Vector3.UP * side * 6.5
			will = 0.45
		"leg_l", "leg_r":
			push = {part: _way * 4.0, "chest": -_way * 0.6}
			spin = -over * 1.6
			will = 0.5
			hold = 0.0
		_:
			push = {"chest": _way * 3.4 + Vector3.UP * 0.4, "pelvis": _way * 1.3, "head": _way * 1.6}
			spin = over * 1.6 + Vector3.UP * side * 3.0
			will = 0.4
	match _round:
		"silver":
			near *= 0.55       # it goes through him and takes little of him along
		"salt":
			near *= 0.8
		"powder":
			push = {"all": _way * 4.6 + Vector3.UP * 3.4, part: _way * 2.0}
			spin = over * 5.0 + Vector3.UP * randf_range(-4.0, 4.0)
			will = 0.0
			hold = 0.0
			near = 1.0
			for z in ["arm_l", "arm_r", "leg_l", "leg_r"]:
				if randf() < 0.45:
					sever(z, randf() < 0.4)
		"fire":
			near = 0.3
			will = 0.9
			hold = 0.7
		"whip":
			near = 0.7
	if boss:
		near *= 0.55
		will = 1.1
		hold = 0.85
	elif zone.begins_with("arm") or zone.begins_with("leg"):
		sever(zone, zone.begins_with("arm") and _far < 6.0)
	for k in push:
		push[k] *= near
	if boss:
		foe.get("pivot").rotation = Vector3.ZERO
	var had := rig.limp
	if had:
		for k in push:
			if k != "all":
				rig.shove(k, push[k] * 0.7)
		rig._will = 0.0
	elif not rig.collapse(foe.velocity * 0.7, push, spin * near, will, hold, [foe, foe.get("player")]):
		_lie_still.call_deferred()
	var hat: Node = (foe.get("character_model") as Node).find_child("Miner hat", true, false)
	if hat and zone == "head" and not boss:
		_shed(hat, 0.5)
	if not boss:
		_disarm()
	for n in ["Boss embers", "Boss smoke"]:
		var p := (foe.get("pivot") as Node).get_node_or_null(n) as GPUParticles3D
		if p:
			p.emitting = false
	if boss:
		for m in foe.get("character_meshes"):
			if is_instance_valid(m):
				m.material_overlay = null
	_fx().sound("last_breath" if not living else "body_fall", rig.middle(), -4.0)


## He has stopped. Everything that moved him is let go, and the fire has him.
func _lie_still() -> void:
	if mode != "dead":
		return
	mode = "ash"
	_t = 0.0
	if rig.fell:
		if not boss:
			foe.queue_free()
		return
	_fx().sound("body_fall", rig.middle(), -6.0, 1.0, "step_dust_0")
	var at := foe.global_position
	_follow("", false)
	rig.freeze(foe.get("anim"))
	# His node has moved under him; the pose is kept in the model's own space, so carry the model back.
	(foe.get("character_model") as Node3D).global_position += at - foe.global_position
	foe.set_physics_process(false)


func _process(delta: float) -> void:
	skin.cool(delta)
	if mode == "dead" and _t < 0.0:
		return
	if mode != "ash":
		return
	_t += delta
	if boss:
		# The great ones stay where they fell, burnt at the edges, and go out slowly.
		if _t < 9.0:
			_burn = minf(0.13, _t * 0.035)
			skin.burn(_burn)
			skin._push("glow", Color(_tint, clampf(1.15 - _t / 8.0, 0.0, 1.0)))
		return
	var wait := 5.0 if living else 0.7
	var span := 9.0 if living else 5.2
	if _t < wait:
		return
	var k := (_t - wait) / span
	if _heap == null:
		_kindle()
	skin.burn(k * 1.02)
	_heap.set_grown(smoothstep(0.25, 1.0, k))
	var mid := rig.middle()
	if _embers:
		_embers.global_position = mid + Vector3(0, 0.08, 0)
		_embers.amount_ratio = clampf(sin(clampf(k, 0.0, 1.0) * PI) * 1.2, 0.05, 1.0)
	if k >= 1.0:
		_heap.set_grown(1.0)
		_fx().release(_embers)
		_fx().release(_smoke)
		mode = "gone"
		foe.queue_free()


func _kindle() -> void:
	var mid := rig.middle()
	var way := rig.lying_way() * Vector3(1, 0, 1)
	way = way.normalized() if way.length() > 0.1 else Vector3.BACK
	var up := Vector3.UP
	var q := PhysicsRayQueryParameters3D.create(mid + Vector3(0, 0.4, 0), mid - Vector3(0, 1.2, 0), 1)
	q.exclude = [foe.get_rid()]
	var hit := foe.get_world_3d().direct_space_state.intersect_ray(q)
	var at := foe.global_position
	if not hit.is_empty():
		at = hit.position
		up = hit.normal if hit.normal.y > 0.6 else Vector3.UP
	var z := (way - up * way.dot(up)).normalized()
	var lie := Transform3D(Basis(up.cross(z), up, z), at)
	_heap = AshHeap.under(get_tree().current_scene, lie, _tint, living)
	if not living:
		_embers = _fx().lend("burn")
		if _embers:
			_embers.global_transform = lie
		_fx().sound("body_burn", at, -8.0)
	_smoke = _fx().lend("smoke")
	if _smoke:
		_smoke.global_transform = Transform3D(Basis(), at)


func _exit_tree() -> void:
	if is_instance_valid(AshFx._me):
		if is_instance_valid(_embers) and _embers.emitting:
			_embers.emitting = false
			_embers.remove_meta("lent")
		if is_instance_valid(_smoke) and _smoke.emitting:
			_smoke.emitting = false
			_smoke.remove_meta("lent")
