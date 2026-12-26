class_name Habits
extends Node
## The small things a man does when nothing is trying to kill him: a whisky at Hollis's bar, a hand to
## his hat for somebody in the street, a word that gets a nod back.

const BAR := Vector3(-3.9, Interiors.FLOOR + 1.09, -2.95)      # the customers' side, in the saloon's space
const NODS := [["nod_0", "Evening."], ["nod_1", "Harlan."], ["nod_2", "Mind yourself out there."]]

var main: Node
var table: CardTable
var _glass: Node3D
var _drunk := 0.0
var _served := 0
var _tip := 0.0


func setup(m: Node) -> void:
	main = m
	name = "Habits"
	m.add_child(self)
	if not m.chapter in [1, 3, 6]:
		return
	for r in m.rooms:
		if r.id == "saloon":
			_glass = PropKit.place(r, "whisky_glass", BAR + Vector3(0, 0.005, -0.12), 0.0, Lootables.KIT)
			_glass.remove_meta("kit")
			_glass.set_meta("no_auto_collide", true)
			m.touch.add(r, _bar_words, _drink, 1.6, 0.955, BAR)
			table = CardTable.setup(m, r)


func _bar_words() -> String:
	if is_instance_valid(main.player.study) or main.player.drink_left > 0.0 or not _glass.visible:
		return ""
	return "Whisky   ·   1 silver"


func _drink() -> void:
	if not Journal.spend(1):
		main.hud.show_message("Hollis turns the glass over. One silver.", 2.5)
		return
	_glass.visible = false
	_served += 1
	main.lootables.sound("coins", main.touch.where(main.touch.focus) if not main.touch.focus.is_empty() else main.player.global_position, -8.0)
	var g := PropKit.make("whisky_glass", Lootables.KIT)
	main.player.hero.drink(g)
	await get_tree().create_timer(1.75, false).timeout
	main.player.restore_health(15)
	_drunk = minf(1.0, _drunk + 0.34)
	if _served == 1:
		main.speech.say("eli_whisky", "Eli: That's not whisky. That's lamp oil with a label.", 0.4)
	elif _served == 3:
		main.speech.say("eli_whisky_3", "Eli: Better. Can't feel my teeth.", 0.4)
	await get_tree().create_timer(3.5, false).timeout
	if is_instance_valid(_glass):
		main.lootables.sound("glass_down", _glass.global_position, -4.0)
		_glass.visible = _served < 6


func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and not event.echo and event.keycode == KEY_G:
		tip_hat()


## Hand to the brim and away; whoever he is looking at, and is near enough, answers it.
func tip_hat() -> void:
	var p: Node3D = main.player
	if _tip > 0.0 or not p.active or p.mount != null or is_instance_valid(p.study) or p.body.busy() or p.drink_left > 0.0:
		return
	_tip = 1.6
	p.hero.reach(p.camera.global_transform * Vector3(-0.09, 0.11, -0.31), "take")
	main.lootables.sound("loot_cloth", p.camera.global_position, -16.0, 1.3)
	var best: Node3D = null
	var near := 7.5
	for f in get_tree().get_nodes_in_group("folk"):
		var to: Vector3 = f.global_position + Vector3(0, 1.5, 0) - p.camera.global_position
		if to.length() < near and to.normalized().dot(-p.camera.global_basis.z) > 0.86:
			near = to.length()
			best = f
	if best == null:
		return
	await get_tree().create_timer(0.55, false).timeout
	if best is Folk and is_instance_valid(best):
		(best as Folk).nod()


## One heap in three has something in it worth a hand in the ashes.
const ASHES := [["cartridges", 2], ["cartridges", 3], ["cartridges", 2], ["silver", 1], ["", "Only ash. Still warm."], ["", "Buttons. A belt buckle. Nothing else."]]
var _sift := 0.0

func _heaps(delta: float) -> void:
	_sift -= delta
	if _sift > 0.0:
		return
	_sift = 0.6
	for h in get_tree().get_nodes_in_group("ash_heap"):
		if h.has_meta("sifted") or h._grown < 1.0:
			continue
		h.set_meta("sifted", true)
		if randf() < 0.34:
			var s := {"s": null}
			s.s = main.touch.add(h, "Search the ashes", _search_ashes.bind(h, s), 2.1, 0.72, Vector3(0, 0.12, 0))


func _search_ashes(h: Node3D, s: Dictionary) -> void:
	main.touch.drop(s.s)
	var at := h.global_position + Vector3(0, 0.12, 0)
	main.player.hero.reach(at, "take")
	main.lootables.sound("ash_step", at, -4.0, 1.2)
	await get_tree().create_timer(0.34, false).timeout
	var f: Array = ASHES[randi() % ASHES.size()]
	if f[0] == "":
		main.hud.show_message(f[1], 2.2)
	else:
		main.lootables.give(f, at)


func _process(delta: float) -> void:
	_heaps(delta)
	_tip = maxf(0.0, _tip - delta)
	_drunk = maxf(0.0, _drunk - delta / 70.0)
	if _drunk > 0.02 and main.player.active and not is_instance_valid(main.player.study):
		var t := Time.get_ticks_msec() / 1000.0
		var k := smoothstep(0.25, 1.0, _drunk)
		main.player.rotation.y += sin(t * 0.7) * 0.0009 * k
		main.player.camera.rotation.z = sin(t * 0.9) * 0.045 * k
