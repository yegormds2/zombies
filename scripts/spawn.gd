extends RefCounted

var cursor = 0

func next(grid,player,pool):
	var best = null
	var high = -INF
	var n = grid.spawns.size()
	for j in n:
		var pt = grid.spawns[(j+cursor)%n]
		if not grid.costs.has(Vector2i(pt)):
			continue
		var distance = pt.distance_to(player.pos)
		if distance < 5:
			continue
		# Prefer a short pursuit on this floor, even with all routes open.
		var score = 22.0-absf(11.0-grid.costs[Vector2i(pt)])*0.72
		if player.forward().dot((pt-player.pos).normalized()) > 0.55:
			score += 4
		for e in pool.live:
			if e.pos.distance_squared_to(pt) < 2.0:
				score -= 8
		score += randf()*8
		if score > high:
			high = score
			best = pt
	cursor += 1
	return best
