extends RefCounted

# The drone follows the street graph even while airborne. Keep the floor
# separate from hover height where the upper and lower routes overlap.
static func fly(e,dt,game,offset,dist):
	var grid = game.grid
	var p = game.player
	var floor_y = e.ground-e.flight
	e.phase += 12*dt
	e.flight = move_toward(e.flight,2.55+0.16*sin(e.phase*0.25),dt*3.2)
	e.ground = floor_y+e.flight
	var origin = e.mouth()
	if e.windup>0:
		e.windup -= dt
		if e.windup<=0:
			game.effects.cast(origin,e.aim,false,true)
			game.audio.play("warp",0.44)
			e.attack = e.stats.cooldown
			e.think = 0
		return 0
	if e.think<=0:
		e.think = 0.1
		e.dest = grid.waypoint(e.pos,p.pos,floor_y)
		var target = Vector3(p.pos.x,p.ground+p.lift+p.eye*0.72,p.pos.y)
		var visible = dist>0.04 and dist<17 and grid.wall(e.pos,offset/dist,dist,origin.y,(target.y-origin.y)/dist)>=dist
		e.casting = (visible and dist<9) or (dist<=0.04 and absf(floor_y-p.ground)<1)
		if visible and e.attack<=0 and e.flight>2:
			e.aim = target
			e.windup = 0.48
			game.audio.play("hex",0.36)
			return 0
	if e.casting:
		if dist<4:
			var retreat = -offset.normalized() if dist>0.04 else Vector2.RIGHT
			e.pos = grid.slide(e.pos,retreat*dt*2,0.205,floor_y)
			e.ground = grid.standing_floor(e.pos,floor_y)+e.flight
		return 0
	return -1
