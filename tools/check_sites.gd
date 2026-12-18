extends SceneTree
## Prints each site's ground, and where the mesa cliff starts along its bearing from town.
func _init() -> void:
	Frontier.setup()
	for id in Frontier.SITES:
		var p: Vector2 = Frontier.SITES[id].pos
		var dir := p.normalized() if p.length() > 1.0 else Vector2.ZERO
		var foot := Vector2.ZERO
		var r := p.length()
		while dir != Vector2.ZERO and r < 800.0:
			var q := dir * r
			if Frontier.slope(q.x, q.y) > 0.45:
				foot = q
				break
			r += 2.0
		print(id, " ring=", snappedf(Frontier.ring_t(p.x, p.y), 0.01), " h=", snappedf(Frontier.height_analytic(p.x, p.y), 0.1), " cliff_foot=", foot, " dist=", snappedf(foot.distance_to(p), 1.0))
	quit()
