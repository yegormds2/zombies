extends RefCounted

var cursor = 0

func next(grid,player,pool,side=0):
	var best = null
	var high = -INF
	var preferred = null
	var preferred_score = -INF
	var n = grid.spawns.size()
	var right = player.forward().rotated(PI/2)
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
		var match_direction = (pt-player.pos).normalized().dot(player.forward())>0.55 if side==2 else side!=0 and (pt-player.pos).dot(right)*side>1.5
		if match_direction and score>preferred_score:
			preferred_score = score
			preferred = pt
		if score > high:
			high = score
			best = pt
	cursor += 1
	return preferred if preferred!=null else best
