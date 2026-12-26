class_name Journal
extends RefCounted
## What Eli has found on the frontier, kept across chapters and sessions in user://frontier.cfg:
## places discovered, collectibles picked up, cinder-silver carried, gunsmith upgrades bought.

const PATH := "user://frontier.cfg"
const DATA := "res://data/frontier.json"

static var discovered: Array = []
static var collected: Array = []
static var silver := 0
static var upgrades: Array = []        # the first bench's six upgrades; ColtKit.migrate turns them into parts
static var parts: Array = []           # Colt parts owned, "slot:id"
static var fitted: Dictionary = {}     # slot -> id on the gun now
static var rounds: Dictionary = {"silver": 4, "salt": 4, "powder": 2}   # special cartridges carried
static var range_best: Dictionary = {}   # shooting course -> best score and medal
static var engraved := "E. HARLAN"     # what is cut along the barrel
static var jobs: Dictionary = {}     # side job id -> stage (0 = not started)
static var tack: Array = []          # horse gear owned, "slot:id"
static var dressed: Dictionary = {}  # slot -> id on the horse now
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
		parts = cf.get_value("journal", "parts", [])
		fitted = cf.get_value("journal", "fitted", {})
		rounds = cf.get_value("journal", "rounds", rounds)
		range_best = cf.get_value("journal", "range", {})
		engraved = cf.get_value("journal", "engraved", engraved)
		tack = cf.get_value("journal", "tack", [])
		dressed = cf.get_value("journal", "dressed", {})
		ColtKit.migrate()


static func save() -> void:
	var cf := ConfigFile.new()
	cf.set_value("journal", "discovered", discovered)
	cf.set_value("journal", "collected", collected)
	cf.set_value("journal", "silver", silver)
	cf.set_value("journal", "upgrades", upgrades)
	cf.set_value("journal", "jobs", jobs)
	cf.set_value("journal", "parts", parts)
	cf.set_value("journal", "fitted", fitted)
	cf.set_value("journal", "rounds", rounds)
	cf.set_value("journal", "range", range_best)
	cf.set_value("journal", "engraved", engraved)
	cf.set_value("journal", "tack", tack)
	cf.set_value("journal", "dressed", dressed)
	cf.save(PATH)


static func reset() -> void:
	discovered = []
	collected = []
	silver = 0
	upgrades = []
	parts = []
	fitted = {}
	rounds = {"silver": 4, "salt": 4, "powder": 2}
	range_best = {}
	tack = []
	dressed = {}
	ColtKit.forget()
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
		ColtKit.migrate()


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


static func spend(cost: int) -> bool:
	ensure()
	if silver < cost:
		return false
	silver -= cost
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
