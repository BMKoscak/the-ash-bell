class_name LootPlaces
extends RefCounted
## What stands where and what is in it: the rooms of Red Hollow, the same rooms in the towns that
## copy it, and the trunks, satchels and dead men's coats out on the land and under it.

const F := Interiors.FLOOR
const U := Interiors.UPSTAIRS

## [piece, where, yaw, id, finds per part, lock]
const TOWN := {
	"saloon": [
		["stove", Vector3(5.9, F, -3.7), -0.7, "saloon_stove", [[["keep", "dice"]]]],
		["cash_register", Vector3(-5.1, F + 1.093, -3.35), PI, "saloon_till", [[["silver", 3], ["paper", "Slate, Hollis's hand", "Owed and not paid:\n\nDeputy Cole, 2 whiskies.\nT. Averill, 1 whisky, drunk standing, the night before they took him to the tree. I have not the heart to rub it out.\nThe tall gentleman in black, nothing. He never orders. He asks the time and he leaves."]]]],
		["strongbox", Vector3(-6.35, F, -4.35), 0.0, "saloon_box", [[["silver", 6], ["slug", 3], ["keep", "pocket_watch"]]], {"key": "key_store"}],
	],
	"general_store": [
		["stove", Vector3(4.3, F, -0.4), -1.2, "store_stove", [[]]],
		["cash_register", Vector3(2.05, F + 0.95, -2.85), PI, "store_till", [[["silver", 2], ["key", "key_store"]]]],
		["cupboard", Vector3(-5.15, F, 3.95), PI * 0.5, "store_cupboard", [[["cartridges", 6], ["tonic"], ["salt", 3]]]],
		["trunk", Vector3(4.65, F, -3.9), -0.3, "store_trunk", [[["keep", "toy_horse"], ["silver", 1]]]],
	],
	"sheriff": [
		["clerk_desk", Vector3(-2.3, F, -2.5), 0.0, "jail_desk", [[["cartridges", 6]], [], [["paper", "Night book, Red Hollow jail", "11 o'clock. Quiet.\n12. Bell. Nobody up there. Went and looked.\n1 o'clock. Bell again. Sent Cole.\n2 o'clock. Cole not back.\n3. Somebody walking his rounds with his lantern, trying the doors in his order. I called his name down the street and he touched his hat, and did not turn round."]], [["keep", "photograph"]], [["silver", 1]], []]],
		["safe", Vector3(-3.85, F, -3.85), 0.55, "jail_safe", [[["silver", 8], ["powder", 3], ["keep", "tin_star"]]], {"dial": [14, 6, 31]}],
		["stove", Vector3(3.2, F, 2.9), -2.2, "jail_stove", [[["paper", "Half a page, burned at one side", "...cannot in conscience hang a man on the word of three who were drunk and one who was paid. If the verdict is nailed to the chapel door it will be nailed there over my name, and I will...\n\nThe rest is ash."]]]],
	],
	"hotel": [
		["wardrobe", Vector3(-6.45, U, 4.55), PI * 0.5, "hotel_wardrobe", [[["keep", "locket"], ["silver", 2]]]],
		["clerk_desk", Vector3(-5.0, U, -4.75), PI, "hotel_desk", [[["key", "key_wren"]], [], [["paper", "Letter, never posted", "Dear Lottie,\n\nThe hotel is clean and the beds are good and I will be home Friday, only every night at the same hour a man in the corridor tries my door, politely, and when I ask who it is he gives my own name.\n\nI have told him I am coming home Friday. He says so is he."]], [["cartridges", 6]], [], [["salt", 2]]]],
		["dresser", Vector3(-3.3, U, -5.0), 0.0, "hotel_dresser", [[["silver", 1]], [["keep", "wedding_ring"]], []]],
		["trunk", Vector3(3.5, F, -4.75), 0.1, "hotel_trunk", [[["tonic"], ["keep", "music_box"]]]],
	],
	"gunsmith": [
		["stove", Vector3(-0.35, F, -3.35), 0.2, "wren_stove", [[]]],
		["strongbox", Vector3(3.35, F, -3.25), -PI * 0.5, "wren_box", [[["slug", 4], ["powder", 2], ["keep", "bullet_mould"]]], {"key": "key_wren"}],
	],
	"depot": [
		["stove", Vector3(-2.55, F, -0.6), 1.4, "depot_stove", [[]]],
		["clerk_desk", Vector3(-2.55, F, -5.6), PI * 0.5, "depot_desk", [[["silver", 2]], [], [["paper", "Telegraph form, not sent", "TO THE SUPERINTENDENT, TOLLAND LINE\n\nNUMBER NINE PASSED THROUGH 4.17 DID NOT STOP STOP\nNO SUCH TRAIN ON MY SHEET STOP\nALL WINDOWS LIT STOP ALL SEATS TAKEN STOP\nPASSENGERS LOOKING STRAIGHT AHEAD STOP\nREQUEST TRANSFER STOP"]], [["cartridges", 6]], [], []]],
		["trunk", Vector3(-2.7, F, 6.4), PI * 0.5, "depot_trunk", [[["salt", 3], ["keep", "harmonica"]]]],
	],
}
## In the towns that are not Red Hollow the same furniture holds only what the dead have no use for.
const BARE := {
	"saloon_till": [[["silver", 2]]], "saloon_box": [[["slug", 2], ["cartridges", 6]]], "store_cupboard": [[["cartridges", 6]]],
	"store_trunk": [[["silver", 2]]], "jail_desk": [[["cartridges", 6]], [], [], [["silver", 1]]], "hotel_wardrobe": [[["silver", 2]]],
	"hotel_desk": [[], [], [], [["salt", 2]]], "hotel_trunk": [[["powder", 2]]], "wren_box": [[["slug", 3]]],
	"depot_desk": [[["silver", 1]]], "depot_trunk": [[["cartridges", 6]]],
}
## Out on the land, from the middle of each place: [site, x, z, piece, yaw, id, finds, lock]
const LAND := [
	["dry_creek_ranch", 7.5, -6.0, "trunk", 0.6, "ranch_trunk", [[["cartridges", 8], ["silver", 2]]]],
	["harlan_homestead", 6.0, 7.0, "satchel", 1.1, "home_satchel", [[["silver", 2], ["tonic"]]]],
	["san_bartolo", -7.0, 8.0, "coat_heap", 0.4, "mission_coat", [[["keep", "rosary"], ["silver", 1]]]],
	["way_station", -8.0, 7.0, "strongbox", 0.3, "station_box", [[["silver", 7], ["powder", 3]]], {"key": "none"}],
	["way_station", 8.5, -5.0, "satchel", -0.8, "station_satchel", [[["keep", "wanted_poster"], ["cartridges", 6]]]],
	["railroad_cut", 7.0, 9.0, "trunk", 1.9, "cut_trunk", [[["salt", 3], ["silver", 2]]]],
	["tolland_mine", 8.0, 9.0, "satchel", 0.2, "adit_satchel", [[["cartridges", 6], ["keep", "compass"]]]],
	["hanging_tree", 6.5, 4.0, "coat_heap", 2.2, "tree_coat", [[["silver", 2], ["slug", 2]]]],
]
## Elsewhere, near where a bottle was already left standing: [bottle, x, z, piece, yaw, id, finds]
const NEAR := {
	2: [[0, 0.7, -0.9, "coat_heap", 0.7, "mine_coat", [[["keep", "miners_tag"], ["silver", 1]]]], [1, -0.4, 1.0, "satchel", 1.2, "mine_satchel", [[["cartridges", 6]]]]],
	7: [[1, 0.0, 1.2, "satchel", 0.4, "nine_satchel", [[["cartridges", 6], ["silver", 2]]]], [3, 0.1, 1.2, "satchel", -0.5, "nine_satchel2", [[["slug", 2]]]]],
	8: [[1, 0.6, -1.4, "trunk", PI * 0.5, "works_trunk", [[["powder", 3], ["silver", 3]]]], [2, 0.2, 1.4, "coat_heap", 0.9, "works_coat", [[["cartridges", 6]]]]],
	10: [[1, 0.8, 1.2, "coat_heap", 1.7, "bell_coat", [[["cartridges", 8]]]], [2, -0.8, 1.2, "satchel", 0.3, "bell_satchel", [[["slug", 3], ["salt", 3]]]]],
}


static func furnish(l: Lootables, r: Interiors, chapter: int) -> void:
	var home := chapter in [1, 3, 6]
	for p in TOWN.get(r.id, []):
		var id: String = p[3]
		var lock: Dictionary = p[5] if p.size() > 5 else {}
		if home:
			l.put(r, p[0], p[1], p[2], id, p[4], lock)
		else:
			l.put(r, p[0], p[1], p[2], "c%d_%s" % [chapter, id], BARE.get(id, []), {"key": "none"} if lock.has("key") else {})


static func wild(l: Lootables, chapter: int) -> void:
	var m := l.main
	if Frontier.enabled and chapter in [1, 3, 6]:
		for p in LAND:
			var c: Vector2 = Frontier.SITES[p[0]].pos
			var x := c.x + float(p[1])
			var z := c.y + float(p[2])
			l.put(m.level_root, p[3], Vector3(x, Frontier.height(x, z), z), p[4], p[5], p[6], p[7] if p.size() > 7 else {})
	for p in NEAR.get(chapter, []):
		var at: Vector3 = m.TONIC_SPOTS[chapter][p[0]]
		l.put(m.level_root, p[3], at + Vector3(p[1], 0, p[2]), p[4], p[5], p[6])
