class_name DrawBudget
extends RefCounted
## Run once when a level is finished: joins the dozens of little pieces each kit prop is modelled
## from into one mesh per prop, and stops drawing things too far away to make out. Without it the
## processor spends longer listing props than the graphics card spends drawing them.

## Pieces something moves, lights or hides later; they and everything under them stay separate.
const KEEP := ["blade", "bell", "globe", "flame", "casebench", "press", "kindling", "muzzle",
	"headboard", "door", "swing", "clapper", "wheel", "glint", "lid"]
## Metres of view distance per metre of size, by quality.
const REACH := [70.0, 100.0, 140.0, 155.0]

static var _merged := {}


static func apply(root: Node3D) -> void:
	var before := root.find_children("*", "MeshInstance3D", true, false).size()
	for n in root.find_children("*", "Node3D", true, false):
		if n.has_meta("kit") and is_instance_valid(n) and not n.is_queued_for_deletion():
			_join(n as Node3D)
	var reach: float = REACH[clampi(int(Settings.data.get("quality", 2)), 0, 3)]
	var after := 0
	for mi in root.find_children("*", "MeshInstance3D", true, false):
		if mi.is_queued_for_deletion():
			continue
		after += 1
		if mi.mesh == null or mi.visibility_range_end > 0.0 or mi.skin != null:
			continue
		var box: AABB = mi.global_transform * mi.get_aabb()
		var size := box.get_longest_axis_size()
		if size < 0.6:
			mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		var far := maxf(30.0, size * reach)
		if _indoors(mi):
			far = 21.0
		if far < 700.0:
			mi.visibility_range_end = far + size * 0.5
			mi.visibility_range_end_margin = far * 0.08
	print("DrawBudget: %d meshes -> %d" % [before, after])


static func _indoors(n: Node) -> bool:
	while n != null:
		if n is Interiors:
			return true
		n = n.get_parent()
	return false


static func _kept(n: Node, top: Node) -> bool:
	while n != top:
		var s := String(n.name).to_lower()
		for k in KEEP:
			if s.contains(k):
				return true
		if n.get_script() != null:
			return true
		n = n.get_parent()
	return false


static func _join(prop: Node3D) -> void:
	if prop.get_script() != null or not prop.visible:
		return
	var pieces: Array[MeshInstance3D] = []
	var key := String(prop.get_meta("kit"))
	for c in prop.find_children("*", "MeshInstance3D", true, false):
		var mi := c as MeshInstance3D
		if mi.mesh == null or mi.material_override or mi.material_overlay or not mi.is_visible_in_tree() or mi.skin or _kept(mi, prop):
			continue
		if mi.get_children().any(func(x): return not x is MeshInstance3D):
			continue
		if mi.has_meta("kit") or _nested(mi, prop):
			continue
		pieces.append(mi)
	if pieces.size() < 3:
		return
	var parts := pieces.map(func(m): return String(prop.get_path_to(m)))
	key += str(hash(parts))
	if not _merged.has(key):
		_merged[key] = _merge(pieces, prop)
	var one := MeshInstance3D.new()
	one.name = "Joined"
	one.mesh = _merged[key]
	one.cast_shadow = pieces[0].cast_shadow
	prop.add_child(one)
	for m in pieces:
		# A piece may still carry kept children; those move up to the prop before it goes.
		for ch in m.get_children():
			if ch is Node3D and not (ch in pieces):
				ch.reparent(prop, true)
	for m in pieces:
		m.set_meta("joined_into", one)
		m.queue_free()


## Belongs to another kit prop standing inside this one, which joins its own pieces.
static func _nested(n: Node, top: Node) -> bool:
	n = n.get_parent()
	while n != top:
		if n.has_meta("kit"):
			return true
		n = n.get_parent()
	return false


static func _merge(pieces: Array[MeshInstance3D], prop: Node3D) -> Mesh:
	var by_mat := {}
	var inv := prop.global_transform.affine_inverse()
	for m in pieces:
		for s in m.mesh.get_surface_count():
			var mat := m.get_active_material(s)
			if not by_mat.has(mat):
				var st := SurfaceTool.new()
				st.begin(Mesh.PRIMITIVE_TRIANGLES)
				by_mat[mat] = st
			(by_mat[mat] as SurfaceTool).append_from(m.mesh, s, inv * m.global_transform)
	var im := ImporterMesh.new()
	var tris := 0
	for mat in by_mat:
		var arrays: Array = (by_mat[mat] as SurfaceTool).commit_to_arrays()
		im.add_surface(Mesh.PRIMITIVE_TRIANGLES, arrays, [], {}, mat)
		tris += (arrays[Mesh.ARRAY_INDEX] as PackedInt32Array).size() / 3 if arrays[Mesh.ARRAY_INDEX] != null else 0
	if tris > 600:
		im.generate_lods(25.0, 60.0, [])
	return im.get_mesh()
