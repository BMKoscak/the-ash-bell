extends Node
## Saves every animation conversion the game needs (see ActorRig.retarget_cached), so none happens
## in play. Run after changing a character or a move list:  bash tools/bake_anims.sh
func _ready() -> void:
	var E := load("res://scripts/enemy.gd")
	for spec in [["marshal"], ["foreman"], ["undertaker"], ["choir"], ["deacon"], ["cantor"], ["precentor"],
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
	print("BAKED ", DirAccess.get_files_at(OS.get_environment("ASHBELL_BAKE")).size())
	get_tree().quit()

func _one(anim: String, file: String, as_name: String) -> void:
	var m := ActorRig.load_character(file, 1.7)
	ActorRig.retarget_cached("res://assets/anim/ual1.glb", anim, m, file, as_name)
	m.free()
