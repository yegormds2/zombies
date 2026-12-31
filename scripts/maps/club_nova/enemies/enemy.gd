extends "res://scripts/maps/club_nova/enemies/roster.gd"

const BOSS = DEAD_AIR
const OCTOPUS_OUTSIDE = 1.18
const OCTOPUS_INSIDE = 0.56
var pool_octopus = false
var hunts_dj = false
var elite = false
var stats: Dictionary
const HEALTH_BAR_DURATION = 2.0
var variant = 0
var flight = 0.0
var breath = 0.0
var ranged = false
var ground = 0.0
var windup = 0.0
var aim = Vector3.ZERO
var casting = false
var pos = Vector2.ZERO
var dest = Vector2.ZERO
var speed = 0.0
var hp = 0
var max_hp = 0
var health_bar_time = 0.0
var kind = 0
var role = 0
var height = 1.9
var radius = 0.36
var attack = 0.0
var think = 0.0
var call_delay = 0.0
var flash = 0.0
var phase = 0.0
var dead = 0.0
var sprite
var health_bar: Sprite3D
var web: Sprite3D
var web_time = 0.0
var wire_time = 0.0
var push = Vector2.ZERO
var knockback = Vector2.ZERO

func wake(at, species, wave, index, health_percent, types=TYPES):
	pos = at
	dest = pos
	kind = species
	pool_octopus = false
	elite = false
	stats = types[kind]
	role = stats.get("role",kind)
	hunts_dj = false
	windup = 0
	casting = false
	flight = 0.78 if role==DRAGON else 0.0
	breath = 0.0
	ranged = false
	variant = 0
	height = stats.height
	radius = stats.radius
	speed = stats.speed * minf(1.7,1+wave*0.032)
	# Keep early breakpoints. Later rounds lean more on enemy combinations.
	var early = mini(wave,30)
	var growth = 100+12*(early-1)+3*maxi(0,early-10)+4*maxi(0,wave-30)
	max_hp = stats.hp if role==BOSS else floori(stats.hp*growth/100.0)
	max_hp = roundi(max_hp*health_percent/100.0)
	hp = max_hp
	web_time = 0.0
	wire_time = 0.0
	health_bar_time = 0.0
	think = (index%9)*0.012
	phase = index*2.3
	flash = 0
	dead = 0
	attack = 0.55
	call_delay = 0.0
	push = Vector2.ZERO
	knockback = Vector2.ZERO

func hurt(amount: int) -> void:
	hp -= amount
	flash = 0.09
	health_bar_time = HEALTH_BAR_DURATION

func resize_octopus(grid):
	var size = OCTOPUS_OUTSIDE if grid.outside(Vector2i(pos)) else OCTOPUS_INSIDE
	height = stats.height*size
	radius = stats.radius*size

func can_touch(game,offset,dist):
	var reach = radius+0.43 if pool_octopus else (2.35 if role==OCTOPUS else 1.12)
	return absf(game.player.ground-ground)<3 and role not in [BOSS,DRAGON] and dist<reach and (role not in [SPIDER,HOUND] or game.player.lift<0.48) and game.grid.wall(pos,offset.normalized(),dist)>=dist

func mouth():
	return Vector3(pos.x,ground+height*0.4,pos.y)

func fly(dt,game,offset,dist):
	var grid = game.grid
	var p = game.player
	var outdoors = grid.outside(Vector2i(p.pos))
	var sky = outdoors and grid.outside(Vector2i(pos))
	phase += dt*9
	var altitude = (3.25 if sky else 0.78)+0.13*sin(phase*0.5)
	flight = move_toward(flight,altitude,dt*3.2)
	if not grid.outside(Vector2i(pos)):
		flight = minf(flight,4.0-height-0.12)
	ground = grid.standing_floor(pos,ground-flight)+flight
	var origin = mouth()
	if breath>0:
		breath = maxf(0,breath-dt)
		var dir = origin.direction_to(aim)
		var reach = game.effects.breathe(origin,dir,grid,phase)
		var body = grid.at(p.pos,p.lift+p.eye*0.72)-origin
		var along = body.dot(dir)
		if along>0 and along<=reach and (body-dir*along).length()<0.33+along*0.20:
			if dist==0 or grid.wall(pos,offset/dist,dist,origin.y,body.y/dist)>=dist:
				return 12
		return 0
	if windup>0:
		windup -= dt
		if windup<=0:
			if ranged:
				game.effects.cast(origin,aim,true)
			else:
				breath = 0.78
			game.audio.play("flare",0.48)
			attack = 2.35
			think = 0
		return 0
	if think<=0:
		think = 0.10
		dest = grid.waypoint(pos,p.pos)
		var target = grid.at(p.pos,p.lift+p.eye*0.72)
		var visible = dist>0.01 and grid.wall(pos,offset/dist,dist,origin.y,(target.y-origin.y)/dist)>=dist
		casting = visible and (sky or not outdoors) and dist<(9.0 if sky else 2.1)
		if visible and attack<=0 and ((sky and flight>2.5 and dist<17) or (not outdoors and origin.distance_to(target)<2.85)):
			aim = target
			ranged = sky
			windup = 0.52
			return 0
	if casting:
		if dist<(4.0 if sky else 0.95):
			pos = grid.slide(pos,-offset.normalized()*dt*2,0.205)
		return 0
	return -1

func move(dt,game):
	if role==BOSS:
		flash -= dt
		return 0
	var trapped = minf(dt,maxf(web_time,wire_time))
	wire_time = maxf(0.0,wire_time-dt)
	web_time = maxf(0.0,web_time-dt)
	var grid = game.grid
	var player = game.player
	if hunts_dj and game.moon.defending():
		return game.moon.raid(self,game,dt-0.7*trapped)
	var shot_height = height*0.34 if pool_octopus else 1.46
	var offset = player.pos-pos
	var dist = offset.length()
	think -= dt
	attack -= dt
	flash -= dt
	health_bar_time = maxf(0.0,health_bar_time-dt)
	if role==DRAGON:
		var result = stats.flight_ai.fly(self,dt,game,offset,dist) if stats.has("flight_ai") else fly(dt,game,offset,dist)
		if result>=0:
			return result
	if windup>0:
		windup -= dt
		if windup<=0:
			if role==FAN:
				game.stage.shots.launch(pos,Vector2(aim.x,aim.z),game.stage.shots.PACKET)
				game.audio.play("pop",0.48)
			elif role==OCTOPUS:
				for i in range(-2,3):
					game.effects.cast(Vector3(pos.x,ground+shot_height,pos.y),aim+Vector3(i*1.3,0,i*0.83),true)
				game.audio.play("bass_blast")
			elif game.effects.cast(Vector3(pos.x,ground+shot_height,pos.y),aim,role==BLASTER):
				game.audio.play("flare",0.55)
			attack = 2.1 if role==BLASTER else 2.65
			think = 0
		return 0
	if think <= 0:
		think += (0.08 if dist < 8 else 0.17)
		dest = grid.waypoint(pos,player.pos,ground-flight)
		casting = false
		if role==FAN and dist<7 and grid.wall(pos,offset.normalized(),dist)>=dist:
			casting = dist<2.6
			if attack<=0:
				aim = grid.at(player.pos)
				windup = 0.52
				return 0
		if role in [MAGE,BLASTER,OCTOPUS] and dist>2.6 and dist<(22 if role!=MAGE else 15):
			var origin = Vector3(pos.x,ground+shot_height,pos.y)
			var target = Vector3(player.pos.x,player.ground+player.lift+player.eye*0.7,player.pos.y)
			if grid.wall(pos,offset/dist,dist,origin.y,(target.y-origin.y)/dist)>=dist:
				casting = dist < 8.5 and role!=OCTOPUS
				if attack<=0:
					aim = target
					windup = 0.35 if role==BLASTER else 0.68
					game.audio.play("hex",0.52)
					return 0
		if dist < 6 and absf(player.ground-ground)<3:
			var axis = offset.normalized()
			var edge = axis.orthogonal()*0.23
			if grid.wall(pos+edge,axis,dist) >= dist and grid.wall(pos-edge,axis,dist) >= dist:
				dest = player.pos
	if role not in [FAN,DRAGON] and attack<=0 and can_touch(game,offset,dist):
		attack = stats.cooldown
		return stats.damage
	if casting:
		return 0
	dt -= trapped*0.70
	var delta = pos.move_toward(dest,speed*dt)-pos
	if dist < 0.75 and role!=DRAGON and absf(player.ground-ground)<3:
		delta = -offset.normalized()*dt*1.8
	pos = grid.slide(pos,delta+push*dt,0.205,ground-flight)
	ground = grid.standing_floor(pos,ground-flight)+flight
	if pool_octopus:
		resize_octopus(grid)
	if role!=DRAGON:
		phase += dt*speed*4.0
	return 0
