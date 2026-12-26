class_name ColtKit
extends RefCounted
## Everything Wren can do to Eli's Colt. Six slots change how it shoots, six change how it looks;
## one choice per slot, swapped at the bench as often as he likes. `dress` puts a set of choices on
## any copy of the gun: the one in his hand, and the one under the lamp while he makes up his mind.

const PARTS := "res://assets/models/hero/colt_parts.glb"
const SLOTS := ["barrel", "cylinder", "hammer", "grip", "sight", "load", "finish", "stock", "engraving", "name", "charm", "wrap"]
const SLOT_NAMES := {"barrel": "Barrel", "cylinder": "Cylinder", "hammer": "Hammer", "grip": "Grip", "sight": "Sights", "load": "Belt load",
	"finish": "Finish", "stock": "Grip panels", "engraving": "Engraving", "name": "Name", "charm": "Charm", "wrap": "Wrap"}
const STATS := {"damage": "damage", "far": "damage past fifteen paces", "boss": "damage to the great dead", "spread": "hip spread", "recoil": "recoil",
	"cock": "cocking speed", "fan": "fanning speed", "reload": "loading speed", "aim": "speed to the sights", "whip": "pistol-whip", "last": "damage, last round"}
const LESS_IS_BETTER := ["spread", "recoil"]

## cost in silver; `from` marks one that can't be bought, only found; `s` multiplies the stats.
const OPTIONS := {
	"barrel": [
		{"id": "cavalry", "name": "Cavalry 7½ inch", "cost": 0, "text": "The barrel it left Hartford with. No tricks to it.", "s": {}},
		{"id": "sheriff", "name": "Sheriff's 5 inch", "cost": 6, "text": "Cut down past the ejector and crowned again. Quick up to the eye, and it forgets things far off.", "s": {"aim": 1.45, "cock": 1.08, "far": 0.75, "spread": 1.15}},
		{"id": "long", "name": "Long Artillery", "cost": 6, "text": "Off a dead cavalryman, two inches over regulation. Shots go where they're sent.", "s": {"spread": 0.6, "far": 1.12, "aim": 0.85}},
		{"id": "octagon", "name": "Octagon", "cost": 10, "text": "Rifle stock, eight flats, half again the weight. It stays down when it goes off.", "s": {"recoil": 0.65, "damage": 1.08, "aim": 0.78}},
		{"id": "bell", "name": "Bell bronze", "cost": 0, "from": "The Deacon carries the bronze for it", "text": "Turned from cinder-silver bell metal. The great dead hear it before they feel it.", "s": {"boss": 1.25, "damage": 1.06, "recoil": 1.2}},
	],
	"cylinder": [
		{"id": "fluted", "name": "Fluted", "cost": 0, "text": "Six chambers, six flutes. As Colt made it.", "s": {}},
		{"id": "loader", "name": "Brass-ringed", "cost": 5, "text": "Chamfered chambers, a stiffer gate spring and a cut-down ejector. Rounds fall home.", "s": {"reload": 1.35}},
		{"id": "unfluted", "name": "Unfluted", "cost": 8, "text": "No flutes means thicker walls, and thicker walls take a bigger charge.", "s": {"damage": 1.15, "cock": 0.9, "fan": 0.9}},
		{"id": "racer", "name": "Lightened", "cost": 7, "text": "Drilled wherever it could spare the steel. It spins like a coin.", "s": {"fan": 1.3, "cock": 1.12, "recoil": 1.15}},
		{"id": "foundry", "name": "Foundry", "cost": 0, "from": "Something in the Foundry keeps it warm", "text": "Red ore run into the steel. The sixth round goes out angrier than the other five.", "s": {"last": 2.0, "reload": 0.92}},
	],
	"hammer": [
		{"id": "stock", "name": "Factory spur", "cost": 0, "text": "Worn smooth by his father's thumb.", "s": {}},
		{"id": "slick", "name": "Slicked", "cost": 5, "text": "Lighter mainspring, polished bolt, and a knurl that doesn't slip in the wet.", "s": {"cock": 1.4, "fan": 1.2}},
		{"id": "fanning", "name": "Fanning spur", "cost": 6, "text": "Wide as a spoon. Made for the heel of the other hand.", "s": {"fan": 1.6, "spread": 0.9, "cock": 0.92}},
		{"id": "bisley", "name": "Bisley", "cost": 6, "text": "Low spur, for target men. The thumb never leaves the grip, so neither does the aim.", "s": {"cock": 1.2, "recoil": 0.85, "aim": 1.1}},
		{"id": "choir", "name": "Choir bone", "cost": 0, "from": "The Precentor's hand, or part of it", "text": "Carved from what the Precentor beat time with. It falls a breath before he means it to.", "s": {"cock": 1.55, "fan": 1.35, "recoil": 1.1}},
	],
	"grip": [
		{"id": "stock", "name": "Plow handle", "cost": 0, "text": "Rolls in the hand when it fires, the way they all do.", "s": {}},
		{"id": "checkered", "name": "Checkered", "cost": 4, "text": "Cut in diamonds, and it sits deeper in the palm.", "s": {"recoil": 0.7}},
		{"id": "birdshead", "name": "Bird's head", "cost": 5, "text": "Rounded off short. It comes up fast and kicks for it.", "s": {"aim": 1.35, "recoil": 1.15}},
		{"id": "weighted", "name": "Brass butt", "cost": 5, "text": "A pound of brass and a lanyard ring. Nobody gets up from it.", "s": {"whip": 1.8, "recoil": 0.85, "aim": 0.92}},
	],
	"sight": [
		{"id": "blade", "name": "Blade", "cost": 0, "text": "A fin of steel and a groove to look down.", "s": {}},
		{"id": "bead", "name": "Brass bead", "cost": 4, "text": "Catches what light there is. The eye finds it first.", "s": {"aim": 1.25}},
		{"id": "target", "name": "Target sights", "cost": 7, "text": "Tall ramp and a buckhorn. Slow to settle, and worth the wait.", "s": {"far": 1.35, "aim": 0.85}},
		{"id": "ember", "name": "Ember pin", "cost": 0, "from": "Hidden out on the frontier", "text": "A splinter of red ore set in glass. It glows, down where nothing else does.", "s": {"aim": 1.2, "far": 1.12}},
	],
	"load": [
		{"id": "plain", "name": "Black powder .45", "cost": 0, "text": "Forty grains and a prayer.", "s": {}},
		{"id": "blessed", "name": "Blessed rounds", "cost": 6, "disc": 2, "text": "Father Sandoval's water, and a cross filed into every nose.", "s": {"damage": 1.35}},
		{"id": "cinder", "name": "Cinder rounds", "cost": 8, "disc": 3, "text": "Shavings of red ore under the ball. The dead he hits keep burning for three seconds.", "s": {"burn": 1.0}},
		{"id": "hot", "name": "Hot load", "cost": 7, "text": "Too much powder, on purpose.", "s": {"damage": 1.55, "recoil": 1.7, "spread": 1.35}},
		{"id": "martyr", "name": "Martyr's load", "cost": 0, "from": "Owed to whoever finishes the last bounty", "text": "Blessed first, then burned. Father Sandoval won't say whose idea it was.", "s": {"damage": 1.25, "burn": 1.0, "recoil": 1.1}},
	],
	"finish": [
		{"id": "worn", "name": "Worn blue", "cost": 0, "text": "Thirty years of holster leather."},
		{"id": "case", "name": "Case-hardened", "cost": 6, "text": "Bone charcoal and cold water. No two ever come out the same."},
		{"id": "black", "name": "Coffin black", "cost": 5, "text": "Boiled in salts until it stopped shining."},
		{"id": "nickel", "name": "Nickel", "cost": 5, "text": "Bright as a church plate."},
		{"id": "copper", "name": "Blood copper", "cost": 7, "text": "Goes darker where he holds it."},
		{"id": "gold", "name": "Gold wash", "cost": 12, "text": "Wren thinks it's vulgar. She did it beautifully."},
		{"id": "winter", "name": "Winter silver", "cost": 0, "from": "Under a Christmas tree in Red Hollow", "text": "Mara's present: silver, with holly cut into it."},
	],
	"stock": [
		{"id": "walnut", "name": "Walnut", "cost": 0, "text": "Oiled, dented, his."},
		{"id": "ivory", "name": "Old ivory", "cost": 6, "text": "Yellow as piano keys, and cracked along the grain."},
		{"id": "horn", "name": "Black horn", "cost": 4, "text": "Steer horn, buffed until it looks wet."},
		{"id": "stag", "name": "Stag", "cost": 5, "text": "Antler with the bark left on."},
		{"id": "pearl", "name": "Pearl", "cost": 9, "text": "Won off a gambler who swore it was lucky."},
		{"id": "oak", "name": "Chapel oak", "cost": 0, "from": "Someone in Red Hollow is keeping a piece", "text": "From the door of the Red Hollow chapel. The nail holes are still in it."},
	],
	"engraving": [
		{"id": "none", "name": "None", "cost": 0, "text": "Plain steel."},
		{"id": "scrolls", "name": "Scrollwork", "cost": 5, "text": "Vine and leaf, the long way down."},
		{"id": "thorns", "name": "Wire and roses", "cost": 6, "text": "Fence wire. Dead flowers. She had a bad winter."},
		{"id": "bells", "name": "Bells", "cost": 7, "text": "Filled with bronze. Twelve of them; he counted."},
	],
	"name": [
		{"id": "none", "name": "Unsigned", "cost": 0, "text": "Nothing on the barrel but wear."},
		{"id": "custom", "name": "Your name", "cost": 3, "text": "Up to fourteen letters along the barrel. Pick it again to change them."},
	],
	"charm": [
		{"id": "none", "name": "None", "cost": 0, "text": "Nothing to catch on a holster."},
		{"id": "coin", "name": "Silver peso", "cost": 3, "text": "Somebody's last one."},
		{"id": "feather", "name": "Raven feather", "cost": 3, "text": "It turned up on the bench. Wren doesn't keep birds."},
		{"id": "bullet", "name": "The one that missed", "cost": 0, "from": "Three golds on Wren's range", "text": "Dug out of a door, an inch from his ear."},
		{"id": "bell", "name": "Little bell", "cost": 5, "text": "Cast without a voice. He checked."},
		{"id": "star", "name": "Deputy's star", "cost": 0, "from": "Pinned to someone who doesn't need it", "text": "The Red Hollow deputy's. He'd have wanted it out in the air."},
	],
	"wrap": [
		{"id": "none", "name": "None", "cost": 0, "text": "Bare metal."},
		{"id": "cord", "name": "Leather cord", "cost": 3, "text": "Seven turns and a tail."},
		{"id": "bandana", "name": "Red bandana", "cost": 4, "text": "The same cloth Mara tied to her survey stakes."},
		{"id": "rosary", "name": "Rosary", "cost": 5, "text": "Bone beads, one silver in nine."},
	],
}
## What the six upgrades of the first bench became.
const OLD := {"blessed": ["load", "blessed"], "incendiary": ["load", "cinder"], "hammer": ["hammer", "slick"], "loader": ["cylinder", "loader"],
	"barrel": ["barrel", "long"], "grips": ["grip", "checkered"], "winter_colt": ["finish", "winter"]}
## Taken off the bosses, by the chapter each one ends.
const BOSS_PARTS := {4: ["barrel", "bell"], 6: ["hammer", "choir"], 8: ["cylinder", "foundry"]}

static var loan := {}                 # parts lent on the range, over what he owns
static var _stats := {}
static var _kit: Node3D
static var _mats := {}
static var _tips := {}


static func option(slot: String, id: String) -> Dictionary:
	for o in OPTIONS[slot]:
		if o.id == id:
			return o
	return OPTIONS[slot][0]


static func owns(slot: String, id: String) -> bool:
	return id == OPTIONS[slot][0].id or Journal.parts.has(slot + ":" + id)


static func fitted(slot: String) -> String:
	Journal.ensure()
	if loan.has(slot):
		return loan[slot]
	return String(Journal.fitted.get(slot, OPTIONS[slot][0].id))


static func price(slot: String, id: String) -> int:
	var o := option(slot, id)
	var c := int(o.cost)
	if o.has("disc") and Journal.tally("fragments").x > 0:
		c = maxi(2, c - mini(int(o.disc), Journal.tally("fragments").x))
	return c


static func give(slot: String, id: String) -> bool:
	Journal.ensure()
	if owns(slot, id):
		return false
	Journal.parts.append(slot + ":" + id)
	Journal.save()
	return true


static func fit(slot: String, id: String) -> void:
	Journal.ensure()
	Journal.fitted[slot] = id
	_stats.clear()
	Journal.save()
	for h in (Engine.get_main_loop() as SceneTree).get_nodes_in_group("hero_colt"):
		h.call("refit")


## On the range anything on the bench may be tried; an empty hand gives it all back.
static func lend(what: Dictionary) -> void:
	loan = what
	_stats.clear()
	for h in (Engine.get_main_loop() as SceneTree).get_nodes_in_group("hero_colt"):
		h.call("refit")


## The product of one stat over everything fitted; 1.0 is the gun as it came. "burn" is 0 or 1.
static func stat(name: String) -> float:
	if _stats.is_empty():
		_stats = stats_of({})
	return float(_stats.get(name, 0.0 if name == "burn" else 1.0))


static func stats_of(override: Dictionary) -> Dictionary:
	var out := {"burn": 0.0}
	for slot in SLOTS:
		var s: Dictionary = option(slot, String(override.get(slot, fitted(slot)))).get("s", {})
		for k in s:
			if k == "burn":
				out.burn = 1.0
			else:
				out[k] = float(out.get(k, 1.0)) * float(s[k])
	return out


static func forget() -> void:
	_stats.clear()


## Brings a journal from before the parts up to date: what he paid for he owns, and it is on the gun.
static func migrate() -> void:
	var moved := false
	for u in OLD:
		var slot: String = OLD[u][0]
		var id: String = OLD[u][1]
		if Journal.upgrades.has(u) and not Journal.parts.has(slot + ":" + id):
			Journal.parts.append(slot + ":" + id)
			if not Journal.fitted.has(slot):
				Journal.fitted[slot] = id
			moved = true
	# Bosses already behind him left theirs too.
	for ch in BOSS_PARTS:
		if Game.unlocked_chapter > ch and not Journal.parts.has("%s:%s" % BOSS_PARTS[ch]):
			Journal.parts.append("%s:%s" % BOSS_PARTS[ch])
	if moved:
		_stats.clear()


# ------------------------------------------------------------------ putting it on a gun

## Dresses `colt` (an instance of colt_hero.glb) in what is fitted, with `override` tried on top.
static func dress(colt: Node3D, override := {}) -> void:
	var pick := {}
	for slot in SLOTS:
		pick[slot] = String(override.get(slot, fitted(slot)))
	if _kit == null or not is_instance_valid(_kit):
		_kit = (load(PARTS) as PackedScene).instantiate() as Node3D
	for old in colt.find_children("*", "Node3D", true, false):
		if old.has_meta("colt_part") and is_instance_valid(old):
			old.get_parent().remove_child(old)
			old.queue_free()
	var node := func(n: String) -> Node3D: return colt.find_child(n, true, false) as Node3D
	var body: Node3D = node.call("Frame").get_parent()
	var stock_look: bool = pick.grip == "stock" and pick.stock == "walnut"
	node.call("Barrel").visible = pick.barrel == "cavalry"
	node.call("FrontSight").visible = pick.sight == "blade"
	node.call("Grips").visible = stock_look
	node.call("GripFrame").visible = stock_look
	_bare(node.call("Hammer"), pick.hammer != "stock")
	var shift: float = {"sheriff": 0.055, "long": -0.055}.get(pick.barrel, 0.0)
	for n in ["FrontSight", "Muzzle"]:
		var s: Node3D = node.call(n)
		if not s.has_meta("own_z"):
			s.set_meta("own_z", s.position.z)
		s.position.z = float(s.get_meta("own_z")) + shift
	if pick.barrel != "cavalry":
		_put(body, "barrel__" + pick.barrel)
	if pick.cylinder != "fluted":
		_put(node.call("Cylinder"), "cylinder__" + pick.cylinder)
	if pick.hammer != "stock":
		_put(node.call("Hammer"), "hammer__" + pick.hammer)
	if not stock_look:
		_put(body, "grip__" + pick.grip)
	if pick.sight != "blade":
		_put(body, "sight__" + pick.sight).position.z += shift
	if pick.sight == "target":
		_put(body, "rear__target")
	if pick.wrap != "none":
		_put(body, "wrap__" + pick.wrap)
		_hang(body, "tail__" + pick.wrap, Vector3(0.0091, 0.0985, -0.068), 0.030)
	if pick.charm != "none":
		_hang(body, "charm__" + pick.charm, Vector3(0.0, 0.0735, -0.0425), 0.032)
	if pick.name == "custom":
		_sign(body, String(override.get("engraved", Journal.engraved)), pick.barrel, pick.finish)
	_paint(colt, pick)


## The very top of the front sight, in the gun's own space.
static func sight_tip(colt: Node3D) -> Vector3:
	var best := Vector3(0, -INF, 0)
	var inv := colt.global_transform.affine_inverse()
	for mi: MeshInstance3D in colt.find_children("*", "MeshInstance3D", true, false):
		if mi.mesh == null or not (mi.name == "FrontSight" and mi.visible or _part_of(mi, colt).begins_with("sight__")):
			continue
		var key := mi.mesh.get_rid()
		if not _tips.has(key):
			var top := Vector3(0, -INF, 0)
			var n := 0
			for i in mi.mesh.get_surface_count():
				for v: Vector3 in mi.mesh.surface_get_arrays(i)[Mesh.ARRAY_VERTEX]:
					if v.y > top.y + 0.0002:
						top = v
						n = 1
					elif v.y > top.y - 0.0002:      # the middle of a flat top, not one corner of it
						n += 1
						top.x += (v.x - top.x) / n
			_tips[key] = top
		var t := inv * mi.global_transform * (_tips[key] as Vector3)
		if t.y > best.y:
			best = t
	return best if best.y > 0.0 else Vector3(0, 0.1293, 0)


static func _bare(m: MeshInstance3D, on: bool) -> void:
	if not m.has_meta("own_mesh"):
		m.set_meta("own_mesh", m.mesh)
	m.mesh = null if on else m.get_meta("own_mesh")


static func _put(on: Node3D, id: String) -> Node3D:
	var src := _kit.find_child(id, true, false) as Node3D
	var n := src.duplicate() as Node3D
	n.set_meta("colt_part", id)
	n.owner = null
	on.add_child(n)
	for mi in n.find_children("*", "MeshInstance3D", true, false):
		(mi as MeshInstance3D).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return n


static func _hang(on: Node3D, id: String, at: Vector3, length: float) -> void:
	var d := ColtDangle.new()
	d.name = id
	d.set_meta("colt_part", id)
	d.position = at
	d.length = length
	on.add_child(d)
	var m := _put(d, id)
	m.remove_meta("colt_part")
	m.rotation.y = 0.75


static func _sign(on: Node3D, text: String, barrel: String, finish: String) -> void:
	if text.strip_edges() == "":
		return
	var root := Node3D.new()
	root.set_meta("colt_part", "name")
	on.add_child(root)
	for side in [-1.0, 1.0]:
		var l := Label3D.new()
		l.text = text
		l.font = UIKit.TITLE_FONT
		l.font_size = 72
		l.outline_size = 10
		l.outline_modulate = Color(0.02, 0.02, 0.025, 0.85) if finish in ["black", "worn", "case"] else Color(1, 1, 1, 0.0)
		l.pixel_size = 0.000078
		l.shaded = true
		l.double_sided = false
		l.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
		l.modulate = Color(0.92, 0.70, 0.30) if finish in ["black", "worn", "case"] else Color(0.03, 0.03, 0.035)
		l.render_priority = 2
		l.rotation.y = PI * 0.5 * side
		l.position = Vector3(side * (0.0100 if barrel == "octagon" else 0.00985), 0.1150, -0.122)
		root.add_child(l)


# ------------------------------------------------------------------ finishes
const FINISH := {     # albedo, roughness (on the scan's own map), roughness (new steel), specular, coat
	"worn": [Color(0.50, 0.53, 0.60), 1.0, 0.40, 0.45, 0.25],
	"black": [Color(0.022, 0.022, 0.026), 0.85, 0.46, 0.5, 0.35],
	"nickel": [Color(0.86, 0.84, 0.80), 0.38, 0.16, 0.7, 0.6],
	"copper": [Color(0.55, 0.17, 0.09), 0.62, 0.30, 0.6, 0.45],
	"gold": [Color(0.95, 0.66, 0.24), 0.45, 0.20, 0.7, 0.6],
	"winter": [Color(0.93, 0.93, 0.95), 0.42, 0.20, 0.7, 0.6],
	"case": [Color(0.075, 0.095, 0.16), 0.70, 0.28, 0.6, 0.5],
}


static func _paint(colt: Node3D, pick: Dictionary) -> void:
	var base := (colt.find_child("Frame", true, false) as MeshInstance3D).mesh.surface_get_material(0) as StandardMaterial3D
	var cut := _engraving(pick.engraving, pick.finish)
	for mi: MeshInstance3D in colt.find_children("*", "MeshInstance3D", true, false):
		if mi.mesh == null:
			continue
		var part := _part_of(mi, colt)
		if part == "":
			if not (mi.name in ["Frame", "Barrel", "Cylinder", "Ejector", "FrontSight", "GripFrame", "Grips", "Hammer", "LoadingGate", "Trigger"]):
				continue
			mi.material_override = _steel(base, pick.finish, true, mi.name == "Frame" or mi.name in ["LoadingGate", "Hammer"])
			mi.material_overlay = cut if mi.name in ["Frame", "Barrel", "Cylinder"] else null
			if mi.name == "Grips":
				mi.material_override = _steel(base, "worn", true, false)
			continue
		for i in mi.mesh.get_surface_count():
			var src := mi.mesh.surface_get_material(i)
			var n := src.resource_name if src else ""
			mi.set_surface_override_material(i, _named(n, base, pick, part, src))
		if part.begins_with("barrel__") or part.begins_with("cylinder__unfluted"):
			mi.material_overlay = cut if not String(mi.name).begins_with("Bore") else null


static func _part_of(n: Node, top: Node) -> String:
	while n and n != top:
		if n.has_meta("colt_part"):
			return String(n.get_meta("colt_part"))
		n = n.get_parent()
	return ""


static func _named(n: String, base: StandardMaterial3D, pick: Dictionary, part: String, src: Material) -> Material:
	match n:
		"scan_steel": return _steel(base, pick.finish, true, part.begins_with("hammer"))
		"plain_steel":
			# The sleeve sits right against the scanned steel: worn, it has to be as bright and as marked.
			if part == "cylinder__unfluted" and pick.finish == "worn":
				if not _mats.has("worn_sleeve"):
					var sleeve := (_steel(base, "worn", false, false) as StandardMaterial3D).duplicate() as StandardMaterial3D
					sleeve.albedo_color = Color(0.36, 0.37, 0.42)
					sleeve.roughness = 0.33
					_wear(sleeve, 0.35)
					_mats["worn_sleeve"] = sleeve
				return _mats["worn_sleeve"]
			return _steel(base, pick.finish, false, false)
		"polished": return _steel(base, "nickel", true, false)
		"grip": return _wood(pick.stock, pick.grip == "checkered")
	if _mats.has(n):
		return _mats[n]
	var m: StandardMaterial3D = (src as StandardMaterial3D).duplicate()
	match n:
		"brass", "bell_bronze", "silver", "lead":
			_wear(m, 0.10)
		"bandana":
			m.albedo_color = Color(0.36, 0.035, 0.03)
			m.normal_enabled = true
			m.normal_texture = _noise(0.5, true)
			m.normal_scale = 0.5
			m.uv1_triplanar = true
			m.uv1_scale = Vector3.ONE * 90.0
			m.cull_mode = BaseMaterial3D.CULL_DISABLED
		"leather", "bone":
			_wear(m, 0.35)
		"feather":
			m.cull_mode = BaseMaterial3D.CULL_DISABLED
			m.rim_enabled = true
			m.rim = 0.6
			m.rim_tint = 0.3
		"ember":
			m.albedo_color = Color(0.9, 0.2, 0.04)
			m.emission_enabled = true
			m.emission = Color(1.0, 0.30, 0.05)
			m.emission_energy_multiplier = 3.0
	_mats[n] = m
	return m


static func _wear(m: StandardMaterial3D, depth: float) -> void:
	m.normal_enabled = true
	m.normal_texture = _noise(0.02, true)
	m.normal_scale = depth
	m.uv1_triplanar = true
	m.uv1_scale = Vector3.ONE * 24.0


static func _noise(freq: float, bump: bool) -> NoiseTexture2D:
	var key := "noise%s%s" % [freq, bump]
	if not _mats.has(key):
		var t := NoiseTexture2D.new()
		t.width = 256
		t.height = 256
		t.seamless = true
		t.as_normal_map = bump
		t.bump_strength = 3.0
		var f := FastNoiseLite.new()
		f.frequency = freq
		f.fractal_octaves = 5
		t.noise = f
		_mats[key] = t
	return _mats[key]


static func _steel(base: StandardMaterial3D, finish: String, scan: bool, hardened: bool) -> Material:
	var key := "%s_%s_%s" % [finish, scan, hardened and finish == "case"]
	if _mats.has(key):
		return _mats[key]
	var f: Array = FINISH[finish]
	if finish == "case" and hardened:
		var sm := ShaderMaterial.new()
		sm.shader = load("res://shaders/colt_casehard.gdshader")
		sm.set_shader_parameter("normal_tex", base.normal_texture)
		sm.set_shader_parameter("orm_tex", base.roughness_texture)
		sm.set_shader_parameter("scan", 1.0 if scan else 0.0)
		_mats[key] = sm
		return sm
	var m := base.duplicate() as StandardMaterial3D
	m.albedo_color = f[0]
	m.roughness = f[1]
	m.metallic_specular = f[3]
	m.clearcoat_enabled = true
	m.clearcoat = f[4]
	m.clearcoat_roughness = 0.35 if finish == "worn" else 0.12
	if finish != "worn" and scan:
		m.albedo_texture = null
	if not scan:
		m.albedo_texture = null
		m.normal_texture = null
		m.roughness_texture = null
		m.metallic_texture = null
		m.ao_enabled = false
		m.metallic = 1.0
		m.roughness = f[2]
		if finish == "worn":
			m.albedo_color = Color(0.22, 0.225, 0.24)
		_wear(m, 0.12)
	_mats[key] = m
	return m


static func _wood(kind: String, checkered: bool) -> ShaderMaterial:
	var key := "grip_%s_%s" % [kind, checkered]
	if not _mats.has(key):
		var m := ShaderMaterial.new()
		m.shader = load("res://shaders/colt_grip.gdshader")
		m.set_shader_parameter("kind", ["walnut", "ivory", "horn", "stag", "pearl", "oak"].find(kind))
		m.set_shader_parameter("checker", 1.0 if checkered else 0.0)
		m.set_shader_parameter("wood", load("res://assets/textures/revolver_walnut_albedo.jpg"))
		_mats[key] = m
	return _mats[key]


static func _engraving(kind: String, finish: String) -> ShaderMaterial:
	if kind == "none":
		if finish != "winter":
			return null
		if not _mats.has("holly"):
			var h := ShaderMaterial.new()
			h.shader = load("res://shaders/holly_engraving.gdshader")
			_mats["holly"] = h
		return _mats["holly"]
	var dark: bool = finish in ["black", "worn", "case"]
	var key := "cut_%s_%s" % [kind, dark]
	if not _mats.has(key):
		var m := ShaderMaterial.new()
		m.shader = load("res://shaders/colt_engraving.gdshader")
		m.set_shader_parameter("tile", load("res://assets/models/hero/engraving/%s.png" % kind))
		m.set_shader_parameter("inlay", Color(0.62, 0.40, 0.16) if kind == "bells" else (Color(0.60, 0.61, 0.63) if dark else Color(0.03, 0.03, 0.035)))
		m.set_shader_parameter("metal", 1.0 if dark or kind == "bells" else 0.3)
		_mats[key] = m
	return _mats[key]
