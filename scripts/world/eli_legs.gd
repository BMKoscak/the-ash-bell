class_name EliLegs
extends Node3D
## The legs under the camera, for the moments he can see them: a foot in the stirrup, boots on a
## ladder, knees at a bar. Two bones a side, solved from the hip to wherever the ankle has to be.

const SCENE := "res://assets/models/hero/eli_legs.glb"
const THIGH := 0.44
const SHIN := 0.42

var _parts := {}       # side -> [thigh, shin, boot]


func _ready() -> void:
	top_level = true
	visible = false
	var src := (load(SCENE) as PackedScene).instantiate() as Node3D
	for s: float in [-1.0, 1.0]:
		var set_of: Array[Node3D] = []
		for n: String in ["thigh", "shin", "boot"]:
			var p := Node3D.new()
			var m := src.find_child(n + "_mesh*", true, false).duplicate() as MeshInstance3D
			m.transform = Transform3D()
			m.set_meta("no_auto_collide", true)
			m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON
			p.add_child(m)
			add_child(p)
			set_of.append(p)
		_parts[s] = set_of
	src.free()


## Everything in world space: the middle of the pelvis with -Z the way it faces, and for each side the
## ankle and which way the toes point. `knees` spreads them (0 together, 1 round a horse).
func pose(pelvis: Transform3D, ankle_l: Vector3, ankle_r: Vector3, toes_l: Vector3, toes_r: Vector3, knees := 0.2) -> void:
	visible = true
	global_transform = Transform3D()
	for s: float in [-1.0, 1.0]:
		var ankle := ankle_l if s < 0.0 else ankle_r
		var toes := (toes_l if s < 0.0 else toes_r).normalized()
		var hip := pelvis * Vector3(0.095 * s, 0.0, 0.0)
		var to := ankle - hip
		var d := clampf(to.length(), 0.16, (THIGH + SHIN) * 0.998)
		var dir := to.normalized()
		var along := (THIGH * THIGH - SHIN * SHIN + d * d) / (2.0 * d)
		var bend := pelvis.basis * Vector3(s * knees, 0.12, -1.0)
		bend = (bend - dir * bend.dot(dir)).normalized()
		var knee := hip + dir * along + bend * sqrt(maxf(THIGH * THIGH - along * along, 0.0))
		var end := hip + dir * d
		var p: Array = _parts[s]
		(p[0] as Node3D).global_transform = Transform3D(_limb(knee - hip, bend, s), hip)
		(p[1] as Node3D).global_transform = Transform3D(_limb(end - knee, bend, s), knee)
		var side := toes.cross(Vector3.UP).normalized()
		(p[2] as Node3D).global_transform = Transform3D(Basis(side * -s, side.cross(toes).normalized(), -toes), end)


## A limb hangs down its own -Y with its front to -Z; the right one is the left one mirrored.
func _limb(down: Vector3, front: Vector3, s: float) -> Basis:
	var y := -down.normalized()
	var z := -(front - y * front.dot(y)).normalized()
	return Basis(y.cross(z) * -s, y, z)
