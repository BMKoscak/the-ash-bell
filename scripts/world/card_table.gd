class_name CardTable
extends Node3D
## Twenty-one with Old Quill in the saloon, for silver. He deals, he draws to sixteen and stands on
## seventeen, and he pays three for two on a natural. When his purse is empty the game is over for good.

const TABLE := Vector3(2.6, Interiors.FLOOR, -1.2)
const TOP := 0.785
const DEALER := 4.0                     # which side of the table he sits, radians
const PURSE := 24
const SIZE := Vector2(0.070, 0.098)
const DECK := preload("res://assets/models/hero/cards/deck.jpg")
const TALK := {
	"sit": ["cards_sit", "Sit down, Harlan. The dead won't play me, and the living can't afford to."],
	"win": ["cards_win", "Take it. I was only minding it."],
	"lose": ["cards_lose", "House has it. The house always has it, till it burns."],
	"push": ["cards_push", "Even. That's the worst of the three."],
	"natural": ["cards_natural", "Twenty-one off the top. Your grandfather did that. We stopped playing him."],
	"broke": ["cards_broke", "That's the last of it. Keep the table warm for me."],
}

var main: Node
var quill: Folk
var state := "idle"                     # idle, bet, play, deal, end
var bet := 1
var _deck: Array = []
var _mine: Array = []
var _his: Array = []
var _cards: Array = []
var _coins: Node3D
var _hp := 0
var _back: Transform3D
var _t := 0.0
var _mat_cache := {}


static func setup(m: Node, room: Node3D) -> CardTable:
	var c := CardTable.new()
	c.name = "Card table"
	c.main = m
	room.add_child(c)
	c.position = TABLE
	return c


func _ready() -> void:
	Journal.ensure()
	var seat := Vector3(sin(DEALER), 0, cos(DEALER)) * 0.90
	quill = Folk.make(main, "quill", to_global(seat), ["sit", "idle"], self)
	quill.settle("sit")
	quill.face_now(global_position)
	main.touch.add(self, _words, _sit, 1.75, 0.70, Vector3(0, TOP, 0))


func purse() -> int:
	return PURSE - Journal.job("cards_won")


func _words() -> String:
	if state != "idle" or is_instance_valid(main.player.study):
		return ""
	return "Play twenty-one with Old Quill" if purse() > 0 else ""


func words() -> String:
	match state:
		"bet": return "Leave   ·   %s  stake %d silver of %d   ·   %s to deal" % [Pad.words("Mouse wheel", "{DV}"), bet, Journal.silver, Pad.words("Click", "{A}")]
		"play": return "Stand on %d   ·   %s for another card" % [total(_mine), Pad.words("Click", "{A}")]
		"end": return "Leave   ·   %s to play again" % Pad.words("Click", "{A}")
	return "..."


func _sit() -> void:
	if Journal.silver < 1:
		main.hud.show_message("He looks at your empty hands. One silver to sit down.", 3.0)
		return
	main.player.study = self
	main.player.hero.stowed = true
	_back = main.player.camera.transform
	_hp = main.player.health
	_t = 0.0
	state = "bet"
	bet = clampi(bet, 1, _most())
	if not Journal.has("cards_met"):
		Journal.collect("cards_met")
		_talk("sit")


func _most() -> int:
	return maxi(1, mini(5, mini(Journal.silver, purse())))


func _talk(what: String) -> void:
	quill.say(TALK[what][0], TALK[what][1], false)


func turn(rel: Vector2) -> void:
	_glance = (_glance + rel * 0.0012).clamp(Vector2(-0.35, -0.30), Vector2(0.35, 0.22))

var _glance := Vector2.ZERO


func wheel(up: bool) -> void:
	if state == "bet":
		bet = clampi(bet + (1 if up else -1), 1, _most())
		main.lootables.sound("coins", to_global(Vector3(0, TOP, 0)), -14.0, 1.3)


func click() -> void:
	if state == "bet":
		_deal()
	elif state == "play":
		_hit()
	elif state == "end":
		_clear()
		if Journal.silver < 1 or purse() < 1:
			_leave()
		else:
			state = "bet"
			bet = clampi(bet, 1, _most())


static func total(hand: Array) -> int:
	var n := 0
	var aces := 0
	for c in hand:
		var v: int = c % 13
		n += 11 if v == 0 else mini(10, v + 1)
		aces += 1 if v == 0 else 0
	while n > 21 and aces > 0:
		n -= 10
		aces -= 1
	return n


func _deal() -> void:
	if not Journal.spend(bet):
		return
	state = "deal"
	_deck = range(52)
	_deck.shuffle()
	_mine = []
	_his = []
	_coins = PropKit.make("coins_heap" if bet > 3 else "coins_few", Lootables.KIT)
	add_child(_coins)
	_coins.position = Vector3(sin(DEALER + PI), 0, cos(DEALER + PI)) * 0.16 + Vector3(0, TOP, 0)
	main.lootables.sound("coins", _coins.global_position, -6.0)
	main.lootables.sound("cards_shuffle", global_position + Vector3(0, TOP, 0), -4.0)
	await _pause(0.9)
	for i in 2:
		await _give(_mine, true, true)
		await _give(_his, false, i == 0)
	if _left():
		return
	if total(_mine) == 21:
		await _finish()
	else:
		state = "play"


func _pause(s: float) -> void:
	await get_tree().create_timer(s, false).timeout


func _hit() -> void:
	state = "deal"
	await _give(_mine, true, true)
	if _left():
		return
	if total(_mine) >= 21:
		await _finish()
	else:
		state = "play"


func _stand() -> void:
	state = "deal"
	await _finish()


## A blow in the middle of a hand: he is up and away from the table, and his stake goes with him.
func _left() -> bool:
	if main.player.study == self:
		return false
	if state != "idle" or not _cards.is_empty():
		_clear()
		state = "idle"
	if bet > 0:
		Journal.add_silver(bet)
	return true


## Slides one off the deck to its place, face up or down.
func _give(hand: Array, mine: bool, up: bool) -> void:
	var c: int = _deck.pop_back()
	hand.append(c)
	var side := DEALER + (PI if mine else 0.0)
	var out := Vector3(sin(side), 0, cos(side))
	var across := Vector3(out.z, 0, -out.x) * (1.0 if mine else -1.0)
	var n := _card(c)
	add_child(n)
	var from := Vector3(sin(DEALER), 0, cos(DEALER)) * 0.28 + Vector3(sin(DEALER + PI * 0.5), 0, cos(DEALER + PI * 0.5)) * 0.2
	var to := out * 0.30 + across * (hand.size() * 0.056 - 0.11) + Vector3(0, TOP + 0.002 + hand.size() * 0.0012, 0)
	var face := Basis(Vector3.UP, DEALER + PI) * Basis(Vector3.UP, (hash(c) % 9 - 4) * 0.012)
	var tw := create_tween().set_parallel()
	n.position = from + Vector3(0, TOP + 0.02, 0)
	n.basis = face * Basis(Vector3.BACK, PI)
	tw.tween_property(n, "position", to, 0.26).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	if up:
		tw.tween_method(func(k: float) -> void:
			n.basis = face * Basis(Vector3.BACK, PI * (1.0 - k))
			n.position.y = to.y + sin(k * PI) * 0.04, 0.0, 1.0, 0.30)
	_cards.append({"node": n, "up": up, "face": face, "y": to.y})
	main.lootables.sound("card_deal", to_global(to), -6.0)
	await _pause(0.36)


func _card(c: int) -> Node3D:
	var n := Node3D.new()
	for back in [false, true]:
		var cell := Vector2i(c % 13, c / 13) if not back else Vector2i(0, 4)
		if not _mat_cache.has(cell):
			var m := StandardMaterial3D.new()
			m.albedo_texture = DECK
			m.uv1_scale = Vector3(1.0 / 13.0, 0.2, 1)
			m.uv1_offset = Vector3(cell.x / 13.0, cell.y * 0.2, 0)
			m.roughness = 0.62
			_mat_cache[cell] = m
		var mi := MeshInstance3D.new()
		var q := QuadMesh.new()
		q.size = SIZE
		mi.mesh = q
		mi.material_override = _mat_cache[cell]
		mi.rotation = Vector3(-PI * 0.5 if not back else PI * 0.5, 0, 0)
		mi.position.y = 0.0004 if not back else -0.0004
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		n.add_child(mi)
	return n


func _finish() -> void:
	# He turns his own over.
	for c in _cards.duplicate():
		if not c.up and is_instance_valid(c.node):
			c.up = true
			var n: Node3D = c.node
			var face: Basis = c.face
			var y: float = c.y
			create_tween().tween_method(func(k: float) -> void:
				n.basis = face * Basis(Vector3.BACK, PI * (1.0 - k))
				n.position.y = y + sin(k * PI) * 0.05, 0.0, 1.0, 0.35)
			main.lootables.sound("card_deal", n.global_position, -6.0)
			await _pause(0.55)
	if _left():
		return
	var me := total(_mine)
	var natural := me == 21 and _mine.size() == 2
	while me <= 21 and not natural and total(_his) < 17:
		await _pause(0.35)
		await _give(_his, false, true)
	if _left():
		return
	var him := total(_his)
	var won := 0
	var what := "lose"
	if me > 21:
		pass
	elif natural and not (him == 21 and _his.size() == 2):
		won = bet + ceili(bet * 1.5)
		what = "natural"
	elif him > 21 or me > him:
		won = bet * 2
		what = "win"
	elif me == him:
		won = bet
		what = "push"
	won = mini(won, bet + purse())
	Journal.set_job("cards_won", Journal.job("cards_won") + won - bet)
	if won > 0:
		Journal.add_silver(won)
		main.player.hero.reach(_coins.global_position, "take")
		main.lootables.sound("coins", _coins.global_position, -3.0)
	if is_instance_valid(_coins):
		_coins.queue_free()
	main.hud.show_message("%d against %d.  %s" % [me, him, {"lose": "The house takes %d." % bet, "push": "Your stake comes back.", "win": "You win %d." % (won - bet), "natural": "A natural. You win %d." % (won - bet)}[what]], 3.0)
	if purse() <= 0:
		what = "broke"
	if what in ["natural", "broke"] or randf() < 0.35:
		_talk(what)
	state = "end"


func _clear() -> void:
	for c in _cards:
		c.node.queue_free()
	_cards = []


func _leave() -> void:
	_clear()
	if is_instance_valid(_coins):
		_coins.queue_free()
	state = "idle"
	main.player.study = null
	main.player.hero.stowed = false
	main.player.camera.transform = _back


func _process(delta: float) -> void:
	if main.player.study != self:
		return
	_t += delta
	var out := Vector3(sin(DEALER + PI), 0, cos(DEALER + PI))
	var eye := to_global(out * 0.62 + Vector3(0, TOP + 0.44, 0))
	var goal := Transform3D(Basis.looking_at(to_global(Vector3(0, TOP, 0) + out * 0.20) - eye), eye)
	goal.basis = Basis(Vector3.UP, -_glance.x) * goal.basis * Basis(Vector3.RIGHT, -_glance.y)
	var cam: Camera3D = main.player.camera
	cam.global_transform = cam.global_transform.interpolate_with(goal, 1.0 - exp(-delta * 5.0))
	if main.player.health < _hp:
		_leave()
	elif Input.is_action_just_pressed("interact") and _t > 0.4:
		if state == "play":
			_stand()
		elif state in ["bet", "end"]:
			_leave()
