class_name Townsfolk
extends Node3D
## The living who are still indoors in Red Hollow (chapters I, III and VI): Wren at her counter, the
## barkeep, the hotel clerk, the storekeeper, and an old man waiting at the depot for a train. Each
## has something to say in every chapter, one line per knock on the counter. Also the papers people
## left lying about in the rooms.

const NOTE_READER := preload("res://scripts/ui/note_reader.gd")
const PEOPLE := "res://assets/models/actors/%s.glb"
const U1 := "res://assets/anim/ual1.glb"
const U2 := "res://assets/anim/ual2.glb"
## who: room, model, height, where (room space), which way they look, resting pose.
const FOLK := {
	"wren": ["gunsmith", "wren", 1.68, Vector3(0.75, Interiors.FLOOR, -1.75), Vector3(0.4, 0, 3.0), "idle"],
	"hollis": ["saloon", "barkeep", 1.80, Vector3(-2.3, Interiors.FLOOR, -3.95), Vector3(-1.6, 0, 3.0), "idle"],
	"finch": ["hotel", "clerk", 1.72, Vector3(-0.5, Interiors.FLOOR, -3.75), Vector3(0.0, 0, 3.0), "idle"],
	"pike": ["general_store", "townsman", 1.74, Vector3(0.6, Interiors.FLOOR, -3.75), Vector3(0.6, 0, 3.0), "fold"],
	"cobb": ["depot", "farmer", 1.76, Vector3(1.72, Interiors.FLOOR, 5.0), Vector3(5.0, 0, 5.0), "sit"],
}
const NAMES := {"wren": "Wren", "hollis": "Hollis", "finch": "Mr. Finch", "pike": "Pike", "cobb": "Old Cobb"}
const LINES := {
	1: {
		"wren": ["Door's open, Eli. Mind the glass. I've been shooting past it since sundown.",
			"The wire's dead past Saltwell. Something answers, but it's no operator. It only taps back whatever I send.",
			"Find me cinder-silver and lay the Colt on my bench. I'll make it something they remember."],
		"hollis": ["On the house. Money's no good to me tonight, and neither's the house.",
			"They come in, you know. The dead. Sit down at their old tables and wait to be served.",
			"That piano plays itself around three. Same four bars. I've quit asking it to stop."],
		"finch": ["Welcome to the Grand. We have every room available. We have had every room available since the bell.",
			"Your sister kept number four, on the street side. Paid through the ninth of October. I haven't let it since.",
			"Do go up, if you like. The bed's made. It has stayed made."],
		"pike": ["Take the cartridges. I'd only be selling them to a man with nothing left to buy.",
			"Funny thing. The dead walk straight past the food. It's the clocks they stop and look at."],
		"cobb": ["Eastbound's late. She's never been this late.",
			"My girl's coming in on Number Nine. She'll want somebody on the platform."],
	},
	3: {
		"wren": ["Every lamp in town went at once. Not blown out. Drunk.",
			"I've fourteen people upstairs over the saloon, and they all think you know what you're doing. Don't tell them.",
			"Colt's running dry, isn't it? I can hear it from here. Put it on the bench."],
		"hollis": ["Oil's full, wick's trimmed, and it won't take a match. You explain that to me.",
			"My father built this bar out of the old chapel's pews. I never did like how quiet it was."],
		"finch": ["Somebody rang for service. Number six. Number six has been empty since March.",
			"I went up. The bell pull was still swinging."],
		"pike": ["Fourteen folk and one jar of peaches. I've had better inventories.",
			"There was a man in a grey coat bought every candle I had. Paid in old silver. I never saw him leave."],
		"cobb": ["Hear that? That's her whistle, out at Coffin Creek. They always sound for the trestle.",
			"They tell me to come inside. And if she steps down, and there's nobody here?"],
	},
	6: {
		"wren": ["The Father says hold till dawn. I've got three arc lamps, a box of fuses, and a very bad feeling.",
			"When this is done, I owe you the truth about one night on the key. Not now. When this is done."],
		"hollis": ["If the shutters go, I've a shotgun and eleven bottles. I'll start with the bottles."],
		"finch": ["I have moved the register upstairs. If we are all to die, it ought to be in order.",
			"Three knocks last night, from number four. I knocked back. God forgive me, I knocked back."],
		"pike": ["No charge tonight. If there's a tomorrow, we'll call it credit."],
		"cobb": ["Christmas soon. She'll be on the Christmas train. I had it wrong before, that's all."],
	},
}
## Papers lying about: room, where, kicker, heading, text.
const PAPERS := [
	["hotel", Vector3(-6.35, Interiors.UPSTAIRS + 0.80, 1.35), "On the washstand, number four", "M. Harlan, in pencil",
		"Tuesday. Mr. Tolland's map is wrong, and I think he knows it is wrong.\n\nThe street in Red Hollow bends twice for no reason. No creek, no ledge, no property line. I paced it out by lamplight and drew it, and I have seen that drawing before. It was in Grandfather's desk.\n\nI have written to Eli and told him not to come. That ought to bring him.\n\nWednesday, 8 October. Going down in the morning to see the lower gallery for myself. Back by supper."],
	["hotel", Vector3(-4.75, Interiors.UPSTAIRS + 0.80, -4.75), "On the desk, number six", "To the management",
		"Sir,\n\nI travel in bells: school, chapel, locomotive and dinner. I have slept beside my samples for nineteen years, and they have never troubled me.\n\nLast night at ten past three, every one of them rang inside the case. Then the one on your chapel answered.\n\nI am leaving by the back stair. You may keep the samples. Kindly do not forward them.\n\nT. Abel, Philadelphia"],
	["gunsmith", Vector3(3.45, Interiors.FLOOR + 0.80, 1.45), "Pinned over the telegraph key", "From Danny",
		"Sis,\n\nThey have made me fireman on Number Nine! Eleven tons of coal a night and I am as black as your bench. Mr. Vail says I have the makings.\n\nWe pass your window at nine fifty-two. I will lean on the whistle, two long and a short, so you know it's me, and you put your lamp up so I know it's you.\n\nHome for Christmas, or near enough.\n\nD."],
	["depot", Vector3(1.38, Interiors.FLOOR + 0.80, -6.85), "On the operator's desk", "Notice to all agents",
		"WESTERN DIVISION, 2 JAN 1889\n\nThe Coffin Creek trestle will not be rebuilt. Red Hollow is struck from the timetable with immediate effect.\n\nAgents will return all tickets, lamps and clocks.\n\nAgents reporting trains after this date will be considered to be drinking."],
	["depot", Vector3(-2.45, Interiors.FLOOR + 0.80, -5.2), "In the ticket drawer", "Unclaimed",
		"One return, Red Hollow to Saltwell and back. Issued 9 October 1891 to a young lady with a surveyor's case.\n\nThe agent has written underneath, in a careful hand:\n\nThere has been no agent here since '89. I do not know who sold this. I do not know who I am writing it down for."],
	["saloon", Vector3(3.1, Interiors.FLOOR + 0.785, 2.35), "Under a glass on the card table", "I O U",
		"I O U one soul, payable on demand.\n\nWe laughed about it. He was a polite old fellow in a grey coat, and he folded a full house to win it.\n\nHe said he would send a bell when he wanted paying."],
]

var main: Node3D
var folk := {}        # who -> {node, room, said, home}
var _papers: Array = []
var _voice: AudioStreamPlayer3D
var _speaker := ""


func setup(game: Node3D) -> void:
	main = game
	_voice = AudioStreamPlayer3D.new()
	_voice.bus = "Voice"
	_voice.unit_size = 6.0
	_voice.max_distance = 30.0
	add_child(_voice)
	var here := {}
	for r in main.rooms:
		here[r.id] = r
	for p in PAPERS:
		if here.has(p[0]):
			var at: Vector3 = (here[p[0]] as Node3D).to_global(p[1])
			var sheet := PropKit.place(self, "letter_bundle", at, randf() * TAU, PropKit.SITES)
			sheet.set_meta("no_auto_collide", true)
			_papers.append({"at": at, "data": p})
	if not LINES.has(main.chapter) or Game.epilogue:
		return
	await get_tree().physics_frame
	for who in FOLK:
		var f: Array = FOLK[who]
		if here.has(f[0]):
			_person(who, f, here[f[0]])


func _person(who: String, f: Array, room: Node3D) -> void:
	var n := Node3D.new()
	n.name = NAMES[who]
	n.set_meta("no_auto_collide", true)
	add_child(n)
	n.global_position = room.to_global(f[3])
	var file := PEOPLE % f[1]
	var m := ActorRig.load_character(file, f[2])
	m.name = "Body"
	m.rotation.y = PI
	n.add_child(m)
	ActorRig.retarget_cached(U1, "Idle", m, file, "p_idle")
	ActorRig.retarget_cached(U1, "Idle_Talking", m, file, "p_talk")
	if f[5] == "fold":
		ActorRig.retarget_cached(U2, "Idle_FoldArms", m, file, "p_fold")
	elif f[5] == "sit":
		ActorRig.retarget_cached(U1, "Sitting_Idle", m, file, "p_sit")
	var ap := ActorRig.player_of(m)
	for a in ap.get_animation_list():
		ap.get_animation(a).loop_mode = Animation.LOOP_LINEAR
	main._face(n, room.to_global(f[4]))
	ap.play("p_" + f[5])
	ap.seek(randf() * ap.current_animation_length)
	for mi in m.find_children("*", "MeshInstance3D", true, false):
		(mi as MeshInstance3D).visibility_range_end = 45.0
	var body := StaticBody3D.new()
	body.collision_layer = 2
	body.collision_mask = 0
	var cs := CollisionShape3D.new()
	var cap := CapsuleShape3D.new()
	cap.radius = 0.32
	cap.height = 1.7
	cs.shape = cap
	cs.position.y = 0.86
	body.add_child(cs)
	n.add_child(body)
	folk[who] = {"node": n, "body": m, "said": 0, "rest": "p_" + f[5], "yaw": n.rotation.y}


func _near(at: Vector3, reach: float) -> bool:
	var p: Vector3 = main.player.global_position
	return absf(p.y - at.y) < 1.6 and Vector2(p.x - at.x, p.z - at.z).length() < reach


## [key, words] for whoever or whatever is in reach.
func prompt() -> Array:
	for s in _papers:
		if _near(s.at - Vector3(0, 0.8, 0), 1.7) and _looking(s.at, 0.8):
			return ["E", "Read the paper", s]
	for who in folk:
		var n: Node3D = folk[who].node
		if _near(n.global_position, 3.2) and _looking(n.global_position + Vector3(0, 1.4, 0), 0.72):
			if _voice.playing:
				return ["", ""]
			return ["E", "Talk to %s" % NAMES[who], who]
	return ["", ""]


func _looking(at: Vector3, how: float) -> bool:
	var cam: Camera3D = main.player.camera
	return (at - cam.global_position).normalized().dot(-cam.global_basis.z) > how


func interact() -> void:
	var what: Array = prompt()
	if what.size() < 3:
		return
	if what[2] is String:
		_talk(what[2])
		return
	var p: Array = what[2].data
	var r = NOTE_READER.new()
	r.kicker = p[2]
	r.heading = p[3]
	r.body = p[4]
	main.hud.get_parent().add_child(r)


func _talk(who: String) -> void:
	var f: Dictionary = folk[who]
	var says: Array = LINES[main.chapter][who]
	var i: int = f.said % says.size()
	f.said += 1
	_speaker = who
	var path := "res://audio/vo/t%d_%s_%d.ogg" % [main.chapter, who, i + 1]
	var secs := 1.5 + String(says[i]).length() * 0.055
	if ResourceLoader.exists(path):
		_voice.stream = load(path)
		_voice.global_position = (f.node as Node3D).global_position + Vector3(0, 1.55, 0)
		_voice.play()
		secs = _voice.stream.get_length()
	main.hud.show_line("%s: %s" % [NAMES[who], says[i]], secs + 0.5)
	if f.rest != "p_sit":
		ActorRig.player_of(f.body).play("p_talk", 0.35)
	get_tree().create_timer(secs, false).timeout.connect(func() -> void:
		if is_instance_valid(self) and is_instance_valid(f.node):
			ActorRig.player_of(f.body).play(f.rest, 0.5)
			_speaker = "")


## Whoever is talking turns to him, then back to the door.
func _process(delta: float) -> void:
	for who in folk:
		var f: Dictionary = folk[who]
		if f.rest == "p_sit":
			continue
		var n: Node3D = f.node
		var to: Vector3 = main.player.global_position - n.global_position
		var want: float = f.yaw
		if who == _speaker or Vector2(to.x, to.z).length() < 3.2:
			want = f.yaw + clampf(angle_difference(f.yaw, atan2(-to.x, -to.z)), -1.1, 1.1)
		n.rotation.y = lerp_angle(n.rotation.y, want, 1.0 - exp(-delta * 3.0))
