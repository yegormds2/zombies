extends RefCounted

const MAGE = 3
const SPIDER = 4
const FAN = 5
const BOSS = 6
const BOSS_HP = 13500
const BASE_HP = [66,47,197,92,32,44]
const COOLDOWN = [1.18,0.83,1.52,1.3,1.32]
const CONTACT = [18,13,33,14,9]
const HEALTH_BAR_DURATION = 2.0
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
var push = Vector2.ZERO
var knockback = Vector2.ZERO

func wake(at, species, wave, index, health_percent):
	pos = at
	dest = pos
	kind = species
	windup = 0
	casting = false
	height = [1.9,1.78,2.22,2.08,0.67,1.86,3.65][kind]
	radius = [0.36,0.32,0.51,0.39,0.55,0.4,1.28][kind]
	speed = [1.62,3.38,1.1,1.56,3.15,2.16,0.0][kind] * minf(1.7,1+wave*0.032)
	# Keep early breakpoints. Later rounds lean more on enemy combinations.
	var early = mini(wave,30)
	var growth = 100+12*(early-1)+3*maxi(0,early-10)+4*maxi(0,wave-30)
	max_hp = BOSS_HP if kind==BOSS else floori(BASE_HP[kind]*growth/100.0)
	max_hp = roundi(max_hp*health_percent/100.0)
	hp = max_hp
	web_time = 0.0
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
	return kind!=BOSS and dist<1.12 and (kind!=SPIDER or game.player.lift<0.48) and game.grid.wall(pos,offset.normalized(),dist)>=dist

func move(dt,game):
	if kind==BOSS:
		flash -= dt
		return 0
	var trapped = minf(dt,web_time)
	web_time = maxf(0.0,web_time-dt)
	var grid = game.grid
	var player = game.player
	var offset = player.pos-pos
	var dist = offset.length()
	think -= dt
	attack -= dt
	flash -= dt
	health_bar_time = maxf(0.0,health_bar_time-dt)
	if windup>0:
		windup -= dt
		if windup<=0:
			if kind==FAN:
				game.stage.shots.launch(pos,Vector2(aim.x,aim.z),game.stage.shots.PACKET)
				game.audio.play("pop",0.48)
			elif game.effects.cast(grid.at(pos,1.46),aim):
				game.audio.play("flare",0.55)
			attack = 2.65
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
		if kind==MAGE and dist>2.6 and dist<15:
			var origin = grid.at(pos,1.46)
			var target = grid.at(player.pos,player.lift+player.eye*0.7)
			if grid.wall(pos,offset/dist,dist,origin.y,(target.y-origin.y)/dist)>=dist:
				casting = dist < 8.5
				if attack<=0:
					aim = target
					windup = 0.68
					game.audio.play("hex",0.52)
					return 0
		if dist < 6:
			var axis = offset.normalized()
			var edge = axis.orthogonal()*0.23
			if grid.wall(pos+edge,axis,dist) >= dist and grid.wall(pos-edge,axis,dist) >= dist:
				dest = player.pos
	if kind!=FAN and attack<=0 and can_touch(game,offset,dist):
		attack = COOLDOWN[kind]
		return CONTACT[kind]
	if casting:
		return 0
	dt -= trapped*0.70
	var delta = pos.move_toward(dest,speed*dt)-pos
	if dist < 0.75:
		delta = -offset.normalized()*dt*1.8
	pos = grid.slide(pos,delta+push*dt,0.205)
	ground = grid.elevation(pos.y)
	phase += dt*speed*4.0
	return 0
