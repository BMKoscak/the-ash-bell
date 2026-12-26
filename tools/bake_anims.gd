extends Node
## Saves every animation conversion the game needs (see ActorRig.retarget_cached), so none happens
## in play. Run after changing a character or a move list:  bash tools/bake_anims.sh
func _ready() -> void:
	var E := load("res://scripts/enemy.gd")
	for spec in [["marshal"], ["foreman"], ["undertaker"], ["choir"], ["deacon"], ["cantor"], ["precentor"], ["conductor"], ["smelter"], ["mayor"], ["bellwright"],
			["husk", E.MINER], ["husk", E.DROVER], ["husk", E.OUTLAW]]:
		var e = E.new()
		e.set("archetype", spec[0])
		if spec.size() > 1:
			e.set("husk_model", spec[1])
		add_child(e)
		await get_tree().process_frame
		e.queue_free()
	var mara := "res://assets/models/actors/mara.glb"
	for a in ["Idle", "Idle_Talking", "Idle_Torch"]:
		_one(a, mara, "talk")
	_one("Idle", mara, "idle")
	for k in {"idle": "Idle_Talking", "hit": "Hit_Chest", "death": "Death01", "pray": "Idle_Torch"}.values():
		_one(k, "sandoval.glb", k)
	var u2 := "res://assets/anim/ual2.glb"
	for who in ["tolland", "clerk", "townsman", "farmer", "barkeep", "wren"]:
		var f := "res://assets/models/actors/%s.glb" % who
		for a in ["Idle", "Idle_Talking", "Walk_Formal"]:
			_one(a, f, a)
		_one("Idle_FoldArms", f, "fold", u2)
		_one("Idle_Lantern", f, "lantern", u2)
	_one("Sitting_Idle", "res://assets/models/actors/farmer.glb", "sit")
	for who in ["eli", "eli_mid", "eli_old"]:
		for a in ["Idle", "Idle_Talking", "Idle_Torch", "Sitting_Idle", "Walk_Formal"]:
			_one(a, "res://assets/models/actors/%s.glb" % who, a)
	for a in ["Idle", "Idle_Talking", "Fixing_Kneeling"]:
		_one(a, "res://assets/models/actors/bellwright.glb", a)
	for a in ["Interact", "Walk_Formal", "Fixing_Kneeling"]:
		_one(a, mara, a)
	# Townsfolk, outlaws and side-job people: "donor|animation|character", one a line.
	for l in FileAccess.get_file_as_string("res://tools/bake_list.txt").split("\n", false):
		var f := l.strip_edges().split("|")
		if f.size() == 3:
			_one(f[1], f[2], f[1], f[0])
	print("BAKED ", DirAccess.get_files_at(OS.get_environment("ASHBELL_BAKE")).size())
	get_tree().quit()

func _one(anim: String, file: String, as_name: String, donor := "res://assets/anim/ual1.glb") -> void:
	var m := ActorRig.load_character(file, 1.7)
	ActorRig.retarget_cached(donor, anim, m, file, as_name)
	m.free()
