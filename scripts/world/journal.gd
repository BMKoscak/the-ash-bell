class_name Journal
extends RefCounted
## What Eli has found on the frontier, kept across chapters and sessions in user://frontier.cfg:
## places discovered, collectibles picked up, cinder-silver carried, gunsmith upgrades bought.

const PATH := "user://frontier.cfg"
const DATA := "res://data/frontier.json"

static var discovered: Array = []
static var collected: Array = []
static var silver := 0
static var upgrades: Array = []
static var jobs: Dictionary = {}     # side job id -> stage (0 = not started)
static var _loaded := false
static var _data: Dictionary = {}


static func ensure() -> void:
	if _loaded:
		return
	_loaded = true
	var cf := ConfigFile.new()
	if cf.load(PATH) == OK:
		discovered = cf.get_value("journal", "discovered", [])
		collected = cf.get_value("journal", "collected", [])
		silver = int(cf.get_value("journal", "silver", 0))
		upgrades = cf.get_value("journal", "upgrades", [])
		jobs = cf.get_value("journal", "jobs", {})


static func save() -> void:
	var cf := ConfigFile.new()
	cf.set_value("journal", "discovered", discovered)
	cf.set_value("journal", "collected", collected)
	cf.set_value("journal", "silver", silver)
	cf.set_value("journal", "upgrades", upgrades)
	cf.set_value("journal", "jobs", jobs)
	cf.save(PATH)


static func reset() -> void:
	discovered = []
	collected = []
	silver = 0
	upgrades = []
	jobs = {}
	_loaded = true
	save()


## A new story from the first page: everything Eli can find, hear or be asked to do is out there again.
## The Colt keeps what Wren has done to it, and the silver stays in his pocket.
static func new_story() -> void:
	ensure()
	keep_colt()
	discovered = []
	collected = []
	jobs = {}
	save()


## Chapter I on its own, from the chapter list: the town has its Christmas back, the frontier stays as it was.
static func new_christmas() -> void:
	ensure()
	keep_colt()
	collected = collected.filter(func(id): return not String(id).begins_with("winter_"))
	save()


static func keep_colt() -> void:
	if collected.has("winter_gift") and not upgrades.has("winter_colt"):
		upgrades.append("winter_colt")


static func data() -> Dictionary:
	if _data.is_empty():
		var f := FileAccess.open(DATA, FileAccess.READ)
		if f:
			_data = JSON.parse_string(f.get_as_text())
	return _data


static func has(id: String) -> bool:
	ensure()
	return collected.has(id)


static func collect(id: String) -> void:
	ensure()
	if not collected.has(id):
		collected.append(id)
		save()


static func discover(site_id: String) -> bool:
	ensure()
	if discovered.has(site_id):
		return false
	discovered.append(site_id)
	save()
	return true


static func add_silver(n: int) -> void:
	ensure()
	silver += n
	save()


static func job(id: String) -> int:
	ensure()
	return int(jobs.get(id, 0))


static func set_job(id: String, stage: int) -> void:
	ensure()
	jobs[id] = stage
	save()


static func has_upgrade(id: String) -> bool:
	ensure()
	return upgrades.has(id)


static func buy(id: String, cost: int) -> bool:
	ensure()
	if upgrades.has(id) or silver < cost:
		return false
	silver -= cost
	upgrades.append(id)
	save()
	return true


## Counts for the journal: [found, total] per kind.
static func tally(kind: String) -> Vector2i:
	ensure()
	var prefix: String = {"pages": "page_", "graves": "grave_", "fragments": "frag_", "silver": "nugget_"}[kind]
	var total: int = {"pages": 12, "graves": 20, "fragments": 6, "silver": Discovery.NUGGETS}[kind]
	var n := 0
	for id in collected:
		if String(id).begins_with(prefix):
			n += 1
	return Vector2i(n, total)
