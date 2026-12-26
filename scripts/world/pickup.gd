class_name Pickup
extends Node3D
## Something small worth stepping over: cartridges off the dead, or a bottle of Wren's bitters.
## Taken by walking onto it. Loot fades after a while; placed bottles stay until found.

var kind := "cartridges"
var amount := 4
var main: Node
var _t := 0.0
var _placed := false
var _full_said := -10.0


static func drop(m: Node, what: String, at: Vector3, n: int, placed := false) -> Pickup:
	var p := Pickup.new()
	p.kind = what
	p.amount = n
	p.main = m
	p._placed = placed
	p.name = "Pickup " + what
	m.add_child(p)
	p.global_position = at
	p.rotation.y = randf() * TAU
	p.add_child(PropKit.make("tonic_bottle" if what == "tonic" else "cartridge_box", PropKit.COMBAT))
	var l := OmniLight3D.new()
	l.light_color = Color(1.0, 0.72, 0.38)
	l.light_energy = 0.35
	l.omni_range = 1.5
	l.position.y = 0.35
	l.shadow_enabled = false
	p.add_child(l)
	return p


func _process(delta: float) -> void:
	_t += delta
	if not _placed and _t > 45.0:
		queue_free()
		return
	if not main.game_started or not is_instance_valid(main.player):
		return
	var d: Vector3 = main.player.global_position - global_position
	if Vector2(d.x, d.z).length() > 1.25 or absf(d.y) > 2.0:
		return
	if kind == "tonic":
		if not main.player.add_tonic(amount):
			if _t - _full_said > 6.0:
				_full_said = _t
				main.hud.show_message("Eli can't carry another bottle.", 2.0)
			return
		main.hud.show_message(Pad.words("A bottle of Wren's bitters. Press [T] to drink.", "A bottle of Wren's bitters. Press {DU} to drink."), 3.0)
	else:
		main.hud.show_message("%d rounds." % main.player.find_cartridges(amount), 1.4)
	main.player.hero.take(get_child(0))
	main.play_sfx_at(main.AMMO_PICKUP_SFX, global_position + Vector3(0, 0.6, 0), -4.0)
	queue_free()
