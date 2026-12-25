class_name SurfaceDetail
extends RefCounted
## The kits' small metals, papers and ropes come out of Blender as one flat colour. This gives each the
## grain of what it is, projected from three sides, so a door handle or a stove holds up at arm's length.
## A material is shared by everything that wears it, so each is touched once however many props there are.

const PBR := "res://assets/textures/pbr/%s/%s.jpg"
## name -> [texture set, tiles per metre, bump, use its colour too]
const KINDS := {
	"door_brass": ["metal_plate_02", 3.0, 0.35, false], "brass": ["metal_plate_02", 3.0, 0.35, false], "gold_leaf": ["metal_plate_02", 4.0, 0.3, false],
	"bright_steel": ["metal_plate_02", 2.6, 0.4, false], "tin": ["metal_plate_02", 2.0, 0.5, false], "black_iron": ["metal_plate_02", 2.2, 0.8, false],
	"rusted_iron": ["metal_plate_02", 1.8, 1.0, true], "old_bronze": ["metal_plate_02", 2.4, 0.6, false],
	"hemp_rope": ["rough_linen", 9.0, 1.0, true], "rope_cord": ["rough_linen", 9.0, 1.0, true], "twine": ["rough_linen", 12.0, 0.8, true],
	"old_paper": ["clay_plaster", 2.5, 0.35, true], "telegram_paper": ["clay_plaster", 2.5, 0.3, true],
	"ice": ["clay_plaster", 3.0, 0.6, false], "oxblood_leather": ["clay_plaster", 5.0, 0.5, false], "church_wax": ["clay_plaster", 5.0, 0.4, false],
}

static var _mean := {}


static func apply(root: Node) -> void:
	for n in root.find_children("*", "MeshInstance3D", true, false):
		var mesh := (n as MeshInstance3D).mesh
		if mesh == null:
			continue
		for i in mesh.get_surface_count():
			var m := mesh.surface_get_material(i) as StandardMaterial3D
			if m:
				enrich(m)


static func enrich(m: StandardMaterial3D) -> void:
	if m.has_meta("detailed") or not KINDS.has(m.resource_name) or m.albedo_texture:
		return
	m.set_meta("detailed", true)
	var k: Array = KINDS[m.resource_name]
	m.uv1_triplanar = true
	m.uv1_scale = Vector3.ONE * float(k[1])
	m.normal_enabled = true
	m.normal_texture = load(PBR % [k[0], "nor"])
	m.normal_scale = k[2]
	m.roughness_texture = load(PBR % [k[0], "rough"])
	m.roughness_texture_channel = BaseMaterial3D.TEXTURE_CHANNEL_GRAYSCALE
	# The map varies the sheen but must not change how shiny the thing is overall.
	m.roughness = clampf(m.roughness / maxf(_average(k[0], "rough").get_luminance(), 0.2), 0.0, 1.0)
	if k[3]:
		m.albedo_texture = load(PBR % [k[0], "diff"])
		var c := _average(k[0], "diff")
		var a := m.albedo_color
		m.albedo_color = Color(minf(a.r / maxf(c.r, 0.15), 1.6), minf(a.g / maxf(c.g, 0.15), 1.6), minf(a.b / maxf(c.b, 0.15), 1.6), a.a)


static func _average(set_name: String, map: String) -> Color:
	var key := set_name + map
	if not _mean.has(key):
		var c := Color(0.6, 0.6, 0.6)
		var tex := load(PBR % [set_name, map]) as Texture2D
		var img := tex.get_image() if tex else null
		if img:
			if img.is_compressed():
				img.decompress()
			img.resize(1, 1, Image.INTERPOLATE_TRILINEAR)
			c = img.get_pixel(0, 0)
		_mean[key] = c
	return _mean[key]
