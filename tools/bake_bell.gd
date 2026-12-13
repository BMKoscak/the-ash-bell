extends SceneTree
## Cuts the scanned Udzo bell (one fused mesh) into a three-part rig and saves it as
## res://assets/models/sk/bell/ash_bell_rig.tscn:
##   Beam (fixed) / Swing (pivot under the beam) > Body (bell + chains) / Swing > ClapperPivot > Clapper (clapper + rope)
## Run once: Godot --headless --path . -s tools/bake_bell.gd
const SRC := "res://assets/models/sk/bell_src/bell_near_udzo_monastery.glb"
const OUT := "res://assets/models/sk/bell/"
const SCALE := 0.4
const BEAM_Y := 1.42        # scan units: above this is the oak beam
const LIP_Y := -1.68        # below this is only the rope
const CLAPPER_R := 0.42     # near the bell's axis and below the crown: clapper
const CLAPPER_TOP := 0.25

func _init() -> void:
	var root: Node3D = (load(SRC) as PackedScene).instantiate()
	var mi: MeshInstance3D = root.find_children("*", "MeshInstance3D", true, false)[0]
	var g := Transform3D.IDENTITY
	var n: Node = mi
	while n:
		if n is Node3D: g = (n as Node3D).transform * g
		n = n.get_parent()
	var arr := mi.mesh.surface_get_arrays(0)
	var mat := mi.mesh.surface_get_material(0)
	if mi.get_surface_override_material(0): mat = mi.get_surface_override_material(0)
	var v: PackedVector3Array = arr[Mesh.ARRAY_VERTEX]
	var nr: PackedVector3Array = arr[Mesh.ARRAY_NORMAL]
	var uv: PackedVector2Array = arr[Mesh.ARRAY_TEX_UV]
	var tg: PackedFloat32Array = arr[Mesh.ARRAY_TANGENT] if arr[Mesh.ARRAY_TANGENT] != null else PackedFloat32Array()
	var idx: PackedInt32Array = arr[Mesh.ARRAY_INDEX]
	var pts := PackedVector3Array(); pts.resize(v.size())
	var nrm := PackedVector3Array(); nrm.resize(v.size())
	for i in v.size():
		pts[i] = g * v[i]
		nrm[i] = (g.basis * nr[i]).normalized()
	# Bell axis: centroid of the body band; beam direction: principal axis of the beam in xz.
	var axis := Vector2.ZERO; var c := 0
	var bsum := Vector2.ZERO; var bc := 0
	for q in pts:
		if q.y > -1.2 and q.y < 0.3:
			axis += Vector2(q.x, q.z); c += 1
		if q.y > BEAM_Y + 0.2:
			bsum += Vector2(q.x, q.z); bc += 1
	axis /= c
	var bmean := bsum / bc
	var sxx := 0.0; var sxz := 0.0; var szz := 0.0
	for q in pts:
		if q.y > BEAM_Y + 0.2:
			var d := Vector2(q.x, q.z) - bmean
			sxx += d.x * d.x; sxz += d.x * d.y; szz += d.y * d.y
	var ang := 0.5 * atan2(2.0 * sxz, sxx - szz)   # beam direction angle in xz
	print("axis ", axis, " beam angle deg ", rad_to_deg(ang))
	# Normalise: bell axis at origin, beam along X, pivot (beam underside) at y = 0, scaled.
	var basis := Basis(Vector3.UP, ang)   # rotates beam dir onto +X
	var to_rig := Transform3D(Basis.from_scale(Vector3.ONE * SCALE), Vector3.ZERO) * Transform3D(basis, Vector3.ZERO) * Transform3D(Basis(), -Vector3(axis.x, BEAM_Y, axis.y))
	# Split triangles by centroid.
	var parts := {"beam": PackedInt32Array(), "body": PackedInt32Array(), "clapper": PackedInt32Array()}
	for t in range(0, idx.size(), 3):
		var cen := (pts[idx[t]] + pts[idx[t + 1]] + pts[idx[t + 2]]) / 3.0
		var r := Vector2(cen.x, cen.z).distance_to(axis)
		var part := "body"
		if cen.y > BEAM_Y:
			part = "beam"
		elif cen.y < LIP_Y or (r < CLAPPER_R and cen.y < CLAPPER_TOP):
			part = "clapper"
		parts[part].append_array([idx[t], idx[t + 1], idx[t + 2]])
	var rig := Node3D.new()
	rig.name = "AshBellRig"
	var swing := Node3D.new(); swing.name = "Swing"
	var clap_pivot := Node3D.new(); clap_pivot.name = "ClapperPivot"
	# Clapper hangs from the inside of the crown.
	var crown_y := (CLAPPER_TOP + 0.05 - BEAM_Y) * SCALE
	clap_pivot.position = Vector3(0, crown_y, 0)
	var meshes := {}
	for part in parts:
		var ids: PackedInt32Array = parts[part]
		var remap := {}
		var nv := PackedVector3Array(); var nn := PackedVector3Array(); var nu := PackedVector2Array(); var nt := PackedFloat32Array()
		var ni := PackedInt32Array()
		var offset := Vector3(0, crown_y, 0) if part == "clapper" else Vector3.ZERO
		for k in ids:
			if not remap.has(k):
				remap[k] = nv.size()
				nv.append(to_rig * pts[k] - offset)
				nn.append((to_rig.basis * nrm[k]).normalized())
				nu.append(uv[k])
				if tg.size() > 0:
					var tv := (to_rig.basis * (g.basis * Vector3(tg[k * 4], tg[k * 4 + 1], tg[k * 4 + 2]))).normalized()
					nt.append_array([tv.x, tv.y, tv.z, tg[k * 4 + 3]])
			ni.append(remap[k])
		var a := []; a.resize(Mesh.ARRAY_MAX)
		a[Mesh.ARRAY_VERTEX] = nv; a[Mesh.ARRAY_NORMAL] = nn; a[Mesh.ARRAY_TEX_UV] = nu; a[Mesh.ARRAY_INDEX] = ni
		if nt.size() > 0: a[Mesh.ARRAY_TANGENT] = nt
		var am := ArrayMesh.new()
		am.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a)
		am.surface_set_material(0, mat)
		var lo := Vector3(INF, INF, INF); var hi := -lo
		for p in nv: lo = lo.min(p); hi = hi.max(p)
		print(part, " tris ", ni.size() / 3, " verts ", nv.size(), " box ", lo, " .. ", hi)
		ResourceSaver.save(am, OUT + "bell_%s.res" % part)
		meshes[part] = load(OUT + "bell_%s.res" % part)
	var beam := MeshInstance3D.new(); beam.name = "Beam"; beam.mesh = meshes.beam
	var body := MeshInstance3D.new(); body.name = "Body"; body.mesh = meshes.body
	var clap := MeshInstance3D.new(); clap.name = "Clapper"; clap.mesh = meshes.clapper
	rig.add_child(beam); beam.owner = rig
	rig.add_child(swing); swing.owner = rig
	swing.add_child(body); body.owner = rig
	swing.add_child(clap_pivot); clap_pivot.owner = rig
	clap_pivot.add_child(clap); clap.owner = rig
	var ps := PackedScene.new()
	ps.pack(rig)
	print("save ", ResourceSaver.save(ps, OUT + "ash_bell_rig.tscn"))
	quit()
