class_name SleeveEnd
extends RefCounted
## The scanned arms stop just short of the shoulder. When Eli reaches for a saddle horn or a rung that
## open end would show, so the sleeve is carried on back from its own edge in its own cloth.

const RINGS := 9
const LONG := 1.7            # in lengths of the upper arm
static var _made := {}


## A mesh on the same skeleton for the arm whose upper bone is `upper`, hidden until it is wanted.
static func grow(arms: MeshInstance3D, sk: Skeleton3D, upper: int, elbow: int) -> MeshInstance3D:
	var out := MeshInstance3D.new()
	out.name = "SleeveEnd%d" % upper
	out.set_meta("no_auto_collide", true)
	if not _made.has(upper):
		_made[upper] = _build(arms, sk, upper, elbow)
	out.mesh = _made[upper]
	arms.get_parent().add_child(out)
	out.transform = arms.transform
	out.skin = arms.skin
	out.skeleton = out.get_path_to(sk)
	out.layers = arms.layers
	out.cast_shadow = arms.cast_shadow
	out.material_override = arms.get_active_material(0)
	out.visible = false
	return out


static func _build(arms: MeshInstance3D, sk: Skeleton3D, upper: int, elbow: int) -> ArrayMesh:
	var arr := arms.mesh.surface_get_arrays(0)
	var vs: PackedVector3Array = arr[Mesh.ARRAY_VERTEX]
	var ns: PackedVector3Array = arr[Mesh.ARRAY_NORMAL]
	var uv: PackedVector2Array = arr[Mesh.ARRAY_TEX_UV]
	var ix: PackedInt32Array = arr[Mesh.ARRAY_INDEX]
	var bs: PackedInt32Array = arr[Mesh.ARRAY_BONES]
	var ws: PackedFloat32Array = arr[Mesh.ARRAY_WEIGHTS]
	var per := bs.size() / vs.size()
	var bind := -1
	for i in arms.skin.get_bind_count():
		var b := arms.skin.get_bind_bone(i)
		if b == upper or (b < 0 and arms.skin.get_bind_name(i) == sk.get_bone_name(upper)):
			bind = i
	# Where the arm runs, in the mesh's own space.
	var from_bone := arms.skin.get_bind_pose(bind).affine_inverse()
	var a := from_bone.origin
	var axis := from_bone * (sk.get_bone_rest(elbow).origin) - a
	var long := axis.length()
	axis /= long
	# Edges used once are the open end (vertices are split along the cloth's seams, so match by place).
	var id := {}
	var at := PackedInt32Array()
	for v in vs:
		var k := Vector3i(v * 200.0 / maxf(long / 30.0, 0.0001))
		if not id.has(k):
			id[k] = id.size()
		at.append(id[k])
	var used := {}
	for t in range(0, ix.size(), 3):
		for e in 3:
			var p := ix[t + e]
			var q := ix[t + (e + 1) % 3]
			var k := Vector2i(mini(at[p], at[q]), maxi(at[p], at[q]))
			used[k] = [p, q, ix[t + (e + 2) % 3], int(used[k][3]) + 1] if used.has(k) else [p, q, ix[t + (e + 2) % 3], 1]
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var n := 0
	for k in used:
		var e: Array = used[k]
		if int(e[3]) != 1:
			continue
		var ours := false
		for j in per:
			ours = ours or (bs[int(e[0]) * per + j] == bind and ws[int(e[0]) * per + j] > 0.5)
		if not ours or (vs[e[0]] - a).dot(axis) > long * 0.6:
			continue
		# The weave runs back over itself from the edge, so the join does not show.
		var mid: Vector2 = (uv[e[0]] + uv[e[1]]) * 0.5
		var in_to: Vector3 = vs[e[2]] - (vs[e[0]] + vs[e[1]]) * 0.5
		var step := (uv[e[2]] - mid) / maxf(in_to.length(), 0.001)
		var row := []
		for r in RINGS + 1:
			var back := long * LONG * r / RINGS
			var fold := pingpong(back, long * 0.35)
			var pts := []
			for c in 2:
				var v: Vector3 = vs[e[c]]
				var along := (v - a).dot(axis)
				var out := v - a - axis * along
				var wide := lerpf(1.0, 0.66, smoothstep(0.0, 0.45, float(r) / RINGS)) + 0.05 * sin(r * 2.1 + out.angle_to(Vector3.UP) * 3.0) * minf(r, 1)
				pts.append([a + axis * (along - back) + out * wide, out.normalized(), uv[e[c]] + step * fold])
			row.append(pts)
		for r in RINGS:
			for c in [[r, 1], [r, 0], [r + 1, 0], [r, 1], [r + 1, 0], [r + 1, 1]]:
				var p: Array = row[c[0]][c[1]]
				st.set_normal(p[1])
				st.set_uv(p[2])
				st.set_bones(PackedInt32Array([bind, 0, 0, 0]))
				st.set_weights(PackedFloat32Array([1, 0, 0, 0]))
				st.add_vertex(p[0])
		n += 1
	if n == 0:
		return ArrayMesh.new()
	st.generate_tangents()
	return st.commit()
