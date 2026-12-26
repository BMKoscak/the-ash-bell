class_name HorseGear
extends RefCounted
## What the livery sells: five slots, one choice in each. Kept in the Journal (tack = owned "slot:id",
## dressed = slot -> id). The first choice of every slot is what he came with.

const SLOTS := ["coat", "saddle", "blanket", "bags", "tack"]
const SLOT_NAMES := {"coat": "Coat", "saddle": "Saddle", "blanket": "Blanket", "bags": "Bags", "tack": "Collar"}
const STATS := {"steady": "sway in your aim, mounted", "kick": "recoil, mounted", "mend": "mended in the saddle, out of a fight",
	"box": "cartridges in the saddlebag", "tonics": "tonic carried", "call": "speed to your whistle", "ear": "pace at the gallop"}
const LESS_IS_BETTER := ["steady", "kick"]
const OPTIONS := {
	"coat": [
		{"id": "paint", "name": "Paint", "cost": 0, "text": "As he came. Eli won him off a man who cried about it."},
		{"id": "bay", "name": "Bay", "cost": 4, "text": "Red brown, black to the knee. You could lose him in any herd."},
		{"id": "chestnut", "name": "Chestnut", "cost": 4, "text": "Brown all over, right down to the hoof."},
		{"id": "black", "name": "Black", "cost": 6, "text": "Not one white hair. The hostler had to check him by lamp."},
		{"id": "palomino", "name": "Palomino", "cost": 7, "text": "The colour of dry grass an hour before dark."},
		{"id": "grey", "name": "Dapple grey", "cost": 8, "text": "Ash fallen on slate. He suits the country now."}],
	"saddle": [
		{"id": "stock", "name": "Stock saddle", "cost": 0, "text": "Broke in by somebody with longer legs."},
		{"id": "roper", "name": "Roper's saddle", "cost": 6, "text": "Deep seat, high cantle. It holds you while you do something stupid.", "s": {"steady": 0.72}},
		{"id": "cavalry", "name": "Cavalry black", "cost": 9, "text": "Built for shooting off of. The last owner was shot off of it.", "s": {"steady": 0.60, "kick": 0.75}}],
	"blanket": [
		{"id": "none", "name": "None", "cost": 0, "text": "Leather on hide."},
		{"id": "army", "name": "Army grey", "cost": 4, "text": "Wool, one black stripe, and a burn the size of a pipe bowl.", "s": {"mend": 40}},
		{"id": "trade", "name": "Trade red", "cost": 6, "text": "Four points, woven tight enough to hold water.", "s": {"mend": 55}},
		{"id": "indigo", "name": "Indigo", "cost": 7, "text": "Ines Vidal's people wove it. She won't say how she came to sell it.", "s": {"mend": 65}}],
	"bags": [
		{"id": "none", "name": "Coat pockets", "cost": 0, "text": "A dozen loose rounds, and lint.", },
		{"id": "bags", "name": "Saddlebags", "cost": 6, "text": "Two bellied pouches. One buckle sticks.", "s": {"box": 24, "tonics": 1}},
		{"id": "roll", "name": "Bags and bedroll", "cost": 10, "text": "Everything a man needs to not come back.", "s": {"box": 36, "tonics": 2}}],
	"tack": [
		{"id": "none", "name": "None", "cost": 0, "text": "He comes when he's called. In his own time."},
		{"id": "collar", "name": "Silver collar", "cost": 8, "text": "Seven silver rounds across the breast. The dead shy from it, and he knows it.", "s": {"call": 1.7, "ear": 1.08}}],
}
const COATS := "res://assets/models/sk/horse/coats/%s.jpg"
const WEAVES := "res://assets/models/sk/horse/gear/blanket_%s.jpg"
const KIT := "res://assets/models/sk/horse/horse_gear.glb"
## Hide, mane and leather for each look: the mane is a grey picture, coloured here.
const MANE := {"paint": Color(1, 1, 1), "bay": Color(0.10, 0.08, 0.07), "chestnut": Color(0.44, 0.24, 0.13), "black": Color(0.08, 0.07, 0.07), "palomino": Color(1.0, 0.90, 0.70), "grey": Color(0.55, 0.55, 0.57)}
const LEATHER := {"stock": Color(1, 1, 1), "roper": Color(1.45, 0.86, 0.60), "cavalry": Color(0.30, 0.28, 0.28)}
const WORN := {"blanket": ["blanket", "BN_Spine_01"], "saddlebags": ["bags", "BN_Spine_00"], "bedroll": ["bags", "BN_Spine_01"], "breast_collar": ["tack", "BN_Spine_02"]}


static func option(slot: String, id: String) -> Dictionary:
	for o in OPTIONS[slot]:
		if o.id == id:
			return o
	return OPTIONS[slot][0]


static func owns(slot: String, id: String) -> bool:
	return id == OPTIONS[slot][0].id or Journal.tack.has(slot + ":" + id)


static func fitted(slot: String) -> String:
	Journal.ensure()
	return String(Journal.dressed.get(slot, OPTIONS[slot][0].id))


static func buy(slot: String, id: String) -> void:
	if not owns(slot, id):
		Journal.tack.append(slot + ":" + id)
		Journal.save()


static func fit(slot: String, id: String) -> void:
	Journal.dressed[slot] = id
	Journal.save()
	for h in (Engine.get_main_loop() as SceneTree).get_nodes_in_group("horse"):
		dress(h._model)


static func stat(what: String, plain: float) -> float:
	for slot in SLOTS:
		var s: Dictionary = option(slot, fitted(slot)).get("s", {})
		if s.has(what):
			return float(s[what])
	return plain


## Puts what is fitted on any instance of horse.glb, with `override` tried on over it.
static func dress(model: Node3D, override := {}) -> void:
	var pick := {}
	for slot in SLOTS:
		pick[slot] = String(override.get(slot, fitted(slot)))
	for mi: MeshInstance3D in model.find_children("*", "MeshInstance3D", true, false):
		if mi.mesh == null or mi.has_meta("gear"):
			continue
		for i in mi.mesh.get_surface_count():
			var src := mi.mesh.surface_get_material(i) as BaseMaterial3D
			if src == null:
				continue
			var kind := src.resource_name
			var m: BaseMaterial3D = null
			if kind.begins_with("Saddle") and pick.saddle != "stock":
				m = src.duplicate()
				m.albedo_color = src.albedo_color * (LEATHER[pick.saddle] as Color)
			elif kind.begins_with("Hair") and pick.coat != "paint":
				m = src.duplicate()
				m.albedo_color = src.albedo_color * (MANE[pick.coat] as Color)
			elif kind.begins_with("Horse") and not kind.begins_with("Horseshoe") and pick.coat != "paint":
				m = src.duplicate()
				m.albedo_texture = load(COATS % pick.coat)
			mi.set_surface_override_material(i, m)
	_hang(model, pick)


## Blanket, bags, roll and collar ride on his back bones, set where they were cut on him standing.
static func _hang(model: Node3D, pick: Dictionary) -> void:
	var sk := model.find_children("*", "Skeleton3D", true, false)[0] as Skeleton3D
	var worn: Dictionary = model.get_meta("gear") if model.has_meta("gear") else {}
	if worn.is_empty():
		if pick.blanket == "none" and pick.bags == "none" and pick.tack == "none":
			return
		worn = {}
		var kit := (load(KIT) as PackedScene).instantiate()
		var pose := _standing(model, sk)
		for id in WORN:
			var b := -1
			for i in sk.get_bone_count():
				if sk.get_bone_name(i).begins_with(WORN[id][1]):
					b = i
					break
			var at := BoneAttachment3D.new()
			at.name = "Gear " + String(id)
			at.set_meta("no_auto_collide", true)
			sk.add_child(at)
			at.bone_name = sk.get_bone_name(b)
			worn[id] = at
			var piece := kit.find_child(id, true, false) as Node3D
			piece.get_parent().remove_child(piece)
			piece.owner = null
			at.add_child(piece)
			piece.transform = (pose[b] as Transform3D).affine_inverse() * _to_bones(model, sk)
			for mi in piece.find_children("*", "MeshInstance3D", true, false):
				mi.set_meta("gear", true)
		kit.free()
		model.set_meta("gear", worn)
	worn.blanket.visible = pick.blanket != "none"
	worn.saddlebags.visible = pick.bags != "none"
	worn.bedroll.visible = pick.bags == "roll"
	worn.breast_collar.visible = pick.tack == "collar"
	if pick.blanket != "none":
		for mi: MeshInstance3D in worn.blanket.find_children("*", "MeshInstance3D", true, false):
			var m := StandardMaterial3D.new()
			m.albedo_texture = load(WEAVES % pick.blanket)
			m.roughness = 0.95
			m.cull_mode = BaseMaterial3D.CULL_DISABLED
			var src := mi.mesh.surface_get_material(0) as BaseMaterial3D
			if src and src.normal_texture:
				m.normal_enabled = true
				m.normal_texture = src.normal_texture
				m.normal_scale = 0.7
			mi.material_override = m


## The gear is cut in the space Horse stands in: metres, facing -Z, the model turned half round at SCALE.
static func _to_bones(model: Node3D, sk: Skeleton3D) -> Transform3D:
	var x := Transform3D.IDENTITY
	var n: Node3D = sk
	while n != model:
		x = n.transform * x
		n = n.get_parent()
	return (Transform3D(Basis(Vector3.UP, PI).scaled(Vector3.ONE * Horse.SCALE), Vector3.ZERO) * x).affine_inverse()


static var _pose := {}

## Every bone's place in the pose the gear was cut in, whatever he is doing now.
static func _standing(model: Node3D, sk: Skeleton3D) -> Dictionary:
	if not _pose.is_empty():
		return _pose
	var ap := model.find_children("*", "AnimationPlayer", true, false)[0] as AnimationPlayer
	var a := ap.get_animation("Skeleton|1 Ilde")
	var local := {}
	for i in sk.get_bone_count():
		local[i] = sk.get_bone_rest(i)
	for t in a.get_track_count():
		var b := sk.find_bone(String(a.track_get_path(t).get_concatenated_subnames()))
		if b < 0:
			continue
		var x: Transform3D = local[b]
		match a.track_get_type(t):
			Animation.TYPE_POSITION_3D: x.origin = a.position_track_interpolate(t, 0.5)
			Animation.TYPE_ROTATION_3D: x.basis = Basis(a.rotation_track_interpolate(t, 0.5)).scaled_local(x.basis.get_scale())
			Animation.TYPE_SCALE_3D: x.basis = x.basis.orthonormalized().scaled_local(a.scale_track_interpolate(t, 0.5))
		local[b] = x
	for i in sk.get_bone_count():
		var p := sk.get_bone_parent(i)
		_pose[i] = (_pose[p] * local[i]) if p >= 0 else local[i]
	return _pose
