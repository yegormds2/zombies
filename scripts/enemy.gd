extends RefCounted

const MAGE = 3
const SPIDER = 4
const FAN = 5
const BOSS = 6
const DRAGON = 7
const BLASTER = 8
const SABER = 9
const HOUND = 10
const OCTOPUS = 11
var hunts_dj = false
const BOSS_HP = 13500
const BASE_HP = [66,47,197,92,32,44,BOSS_HP,66,54,74,34,1800]
const COOLDOWN = [1.18,0.83,1.52,1.3,1.32,0,0,0,1.2,1.05,0.78,1.55]
const CONTACT = [18,13,33,14,9,0,0,0,14,31,15,42]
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

func wake(at, species, wave, index, health_percent):
	pos = at
	dest = pos
	kind = species
	hunts_dj = false
	windup = 0
	casting = false
	flight = 0.78 if kind==DRAGON else 0.0
	breath = 0.0
	ranged = false
	variant = 0
	height = [1.9,1.78,2.22,2.08,0.67,1.86,3.65,1.34,1.96,2.15,1.02,4.25][kind]
	radius = [0.36,0.32,0.51,0.39,0.55,0.4,1.28,0.52,0.41,0.43,0.52,1.92][kind]
	speed = [1.62,3.38,1.1,1.56,3.15,2.16,0.0,2.34,1.53,2.10,3.54,1.42][kind] * minf(1.7,1+wave*0.032)
	# Keep early breakpoints. Later rounds lean more on enemy combinations.
	var early = mini(wave,30)
	var growth = 100+12*(early-1)+3*maxi(0,early-10)+4*maxi(0,wave-30)
	max_hp = BOSS_HP if kind==BOSS else floori(BASE_HP[kind]*growth/100.0)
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

func can_touch(game,offset,dist):
	return kind not in [BOSS,DRAGON] and dist<(2.35 if kind==OCTOPUS else 1.12) and (kind not in [SPIDER,HOUND] or game.player.lift<0.48) and game.grid.wall(pos,offset.normalized(),dist)>=dist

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
	ground = grid.floor_at(pos)+flight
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
	if kind==BOSS:
		flash -= dt
		return 0
	var trapped = minf(dt,maxf(web_time,wire_time))
	wire_time = maxf(0.0,wire_time-dt)
	web_time = maxf(0.0,web_time-dt)
	var grid = game.grid
	var player = game.player
	if hunts_dj and game.moon.defending():
		return game.moon.raid(self,game,dt-0.7*trapped)
	var offset = player.pos-pos
	var dist = offset.length()
	think -= dt
	attack -= dt
	flash -= dt
	health_bar_time = maxf(0.0,health_bar_time-dt)
	if kind==DRAGON:
		var result = fly(dt,game,offset,dist)
		if result>=0:
			return result
	if windup>0:
		windup -= dt
		if windup<=0:
			if kind==FAN:
				game.stage.shots.launch(pos,Vector2(aim.x,aim.z),game.stage.shots.PACKET)
				game.audio.play("pop",0.48)
			elif kind==OCTOPUS:
				for i in range(-2,3):
					game.effects.cast(grid.at(pos,1.46),aim+Vector3(i*1.3,0,i*0.83),true)
				game.audio.play("bass_blast")
			elif game.effects.cast(grid.at(pos,1.46),aim,kind==BLASTER):
				game.audio.play("flare",0.55)
			attack = 2.1 if kind==BLASTER else 2.65
			think = 0
		return 0
	if think <= 0:
		think += (0.08 if dist < 8 else 0.17)
		dest = grid.waypoint(pos,player.pos)
		casting = false
		if kind==FAN and dist<7 and grid.wall(pos,offset.normalized(),dist)>=dist:
			casting = dist<2.6
			if attack<=0:
				aim = grid.at(player.pos)
				windup = 0.52
				return 0
		if kind in [MAGE,BLASTER,OCTOPUS] and dist>2.6 and dist<(22 if kind!=MAGE else 15):
			var origin = grid.at(pos,1.46)
			var target = grid.at(player.pos,player.lift+player.eye*0.7)
			if grid.wall(pos,offset/dist,dist,origin.y,(target.y-origin.y)/dist)>=dist:
				casting = dist < 8.5 and kind!=OCTOPUS
				if attack<=0:
					aim = target
					windup = 0.35 if kind==BLASTER else 0.68
					game.audio.play("hex",0.52)
					return 0
		if dist < 6:
			var axis = offset.normalized()
			var edge = axis.orthogonal()*0.23
			if grid.wall(pos+edge,axis,dist) >= dist and grid.wall(pos-edge,axis,dist) >= dist:
				dest = player.pos
	if kind not in [FAN,DRAGON] and attack<=0 and can_touch(game,offset,dist):
		attack = COOLDOWN[kind]
		return CONTACT[kind]
	if casting:
		return 0
	dt -= trapped*0.70
	var delta = pos.move_toward(dest,speed*dt)-pos
	if dist < 0.75 and kind!=DRAGON:
		delta = -offset.normalized()*dt*1.8
	pos = grid.slide(pos,delta+push*dt,0.205)
	ground = grid.floor_at(pos)+flight
	if kind!=DRAGON:
		phase += dt*speed*4.0
	return 0
