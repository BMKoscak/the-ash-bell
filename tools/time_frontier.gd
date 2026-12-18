extends SceneTree
func _init() -> void:
	var t := Time.get_ticks_msec()
	Frontier.setup()
	print("setup ms ", Time.get_ticks_msec() - t)
	t = Time.get_ticks_msec()
	var n := 801
	var acc := 0.0
	for zi in n:
		for xi in n:
			acc += Frontier.height(-800.0 + xi * 2.0, -800.0 + zi * 2.0)
	print("801^2 heights ms ", Time.get_ticks_msec() - t, " ", acc)
	quit()
