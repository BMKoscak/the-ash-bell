class_name Cartridges
extends RefCounted
## The rounds that aren't on the belt: what each is for, how many Eli carries, and what they do
## where they land. Carried counts live in the Journal, so they come along between chapters.

const KINDS := ["belt", "silver", "salt", "powder"]
const MOST := 12
const INFO := {
	"belt": {"name": "Belt", "text": "Whatever Wren loads for you.", "tint": Color(0.80, 0.60, 0.30), "cost": 0},
	"silver": {"name": "Silver", "text": "Goes clean through one of the dead and into the next.", "tint": Color(0.88, 0.90, 0.96), "cost": 3},
	"salt": {"name": "Rock salt", "text": "Close in, a whole room. It hurts little and stops them where they stand.", "tint": Color(0.96, 0.93, 0.86), "cost": 2},
	"powder": {"name": "Powderhead", "text": "Bursts where it lands. Mind how close that is.", "tint": Color(1.0, 0.42, 0.18), "cost": 4},
}


static var lent := {}      # Wren's own, on her range: counted apart, so none of them reach the journal


static func count(kind: String) -> int:
	if not lent.is_empty():
		return int(lent.get(kind, 0))
	Journal.ensure()
	return int(Journal.rounds.get(kind, 0))


static func add(kind: String, n: int) -> void:
	if not lent.is_empty():
		lent[kind] = clampi(count(kind) + n, 0, MOST)
		return
	Journal.ensure()
	Journal.rounds[kind] = clampi(count(kind) + n, 0, MOST)
	Journal.save()


## Salt: a cone of it, close. Holds the small dead in place, checks the great ones.
static func salt(scene: Node, from: Vector3, dir: Vector3) -> Array:
	var hit := []
	var bodies: Array[RID] = []      # only walls stop the salt, not the dead themselves
	for e in scene.get_tree().get_nodes_in_group("enemy") + scene.get_tree().get_nodes_in_group("player"):
		if e is CollisionObject3D:
			bodies.append(e.get_rid())
	for e in scene.get_tree().get_nodes_in_group("enemy"):
		if not (e is Node3D) or bool(e.get("dead")) or not e.visible:
			continue
		var to: Vector3 = (e as Node3D).global_position + Vector3(0, 1.1, 0) - from
		var d := to.length()
		if d > 11.0 or to.normalized().dot(dir) < lerpf(0.80, 0.965, d / 11.0):
			continue
		var q := PhysicsRayQueryParameters3D.create(from, from + to * 0.96, 1)
		q.exclude = bodies
		if not AutoCollide.line_of_fire((e as Node3D).get_world_3d().direct_space_state, q).is_empty():
			continue
		var small: bool = String(e.get("archetype")) in ["husk", "choir"]
		e.take_blow(int(lerpf(26.0, 10.0, d / 11.0)) if small else 14, from, "salt")
		if not bool(e.get("dead")) and e.has_method("stun"):
			e.stun(3.2 if small else 0.9)
		Vfx.impact(scene, (e as Node3D).global_position + Vector3(0, 1.2, 0), -dir, "stone")
		hit.append(e)
	return hit


## A powderhead going off: everything near it takes some, and so does he.
static func burst(scene: Node, at: Vector3, who: Node3D) -> Array:
	var hit := []
	for e in scene.get_tree().get_nodes_in_group("enemy"):
		if not (e is Node3D) or bool(e.get("dead")) or not e.visible:
			continue
		var d := ((e as Node3D).global_position + Vector3(0, 1.0, 0)).distance_to(at)
		if d > 4.2:
			continue
		var small: bool = String(e.get("archetype")) in ["husk", "choir"]
		e.take_blow(int(lerpf(120.0, 30.0, d / 4.2)) if small else int(lerpf(70.0, 20.0, d / 4.2)), at, "powder")
		hit.append(e)
	var near := (who.global_position + Vector3(0, 1.0, 0)).distance_to(at)
	if near < 3.0:
		who.call("take_damage", int(lerpf(34.0, 8.0, near / 3.0)))
	Vfx.explosion(scene, at)
	who.set("camera_shake", maxf(float(who.get("camera_shake")), lerpf(0.42, 0.06, clampf(near / 22.0, 0.0, 1.0))))
	return hit
