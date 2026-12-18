extends SceneTree
## Bakes the frontier heightmap (801 x 801 floats, 2 m spacing) to
## res://assets/frontier/heightmap.res. Re-run after editing Frontier's height function.
func _init() -> void:
	var t := Time.get_ticks_msec()
	Frontier.setup()
	var n := Frontier.GRID
	var hm := PackedFloat32Array()
	hm.resize(n * n)
	for zi in n:
		for xi in n:
			hm[zi * n + xi] = Frontier.height_analytic(-Frontier.HALF + xi * Frontier.STEP, -Frontier.HALF + zi * Frontier.STEP)
	var img := Image.create_from_data(n, n, false, Image.FORMAT_RF, hm.to_byte_array())
	var err := ResourceSaver.save(img, Frontier.HEIGHTMAP)
	print("baked ", n, "x", n, " err=", err, " ms=", Time.get_ticks_msec() - t)
	quit()
