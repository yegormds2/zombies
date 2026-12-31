extends "res://scripts/maps/club_nova/bosses/marshal/matrix_world.gd"

enum { OFF, CHOICE, OFFICE, AGENT, COPIES, GIANT, PHONE_CALL, ESCAPE }
const BUG_GOAL = 20
const ROCKETS = 8
const PARK = preload("res://art/park.png")
const BATTLES = [preload("res://art/siege.png"),preload("res://art/winter.png")]
const CALM = preload("res://sound/day_off.ogg")
const ALARM = preload("res://sound/red_alert.ogg")
const OFFER = preload("res://sound/offer.ogg")
const FAREWELL = preload("res://sound/escape.ogg")
var state = OFF
var home
var return_pos
var return_yaw
var return_pitch
var music = AudioStreamPlayer.new()
var voice = AudioStreamPlayer.new()
var bell = AudioStreamPlayer3D.new()
var time = 0.0
var focus = -1
var battle
var fixed = 0
var next_bug = 0.0
var coffee = 0.0
var next_supply = 0.0
var transition = 0.0
var next_stomp = 0.0
var ring_radius = 0.0
var ring_passed = false
var next_drop = 0.0
var loaded = false
var rocket_velocity = Vector3.ZERO
var display = preload("res://scripts/maps/club_nova/bosses/marshal/matrix_hud.gd").new()

func _ready():
	add_child(music)
	add_child(voice)
	add_child(bell)
	bell.stream = preload("res://sound/phone_ring.ogg")
	bell.stream.loop = true
	bell.position = Vector3(PHONE.x,1.55,PHONE.y)
	bell.unit_size = 13.0
	bell.max_distance = 42
	for room in [chamber,office,avenue]:
		add_child(room)
		room.hide()
	hide()

func active():
	return state!=OFF

func seated():
	return state in [CHOICE,OFFICE,ESCAPE]

func has_launcher():
	return state==GIANT and loaded

func reset():
	state = OFF
	home = null
	music.stop()
	voice.stop()
	bell.stop()
	hide()

func mix(game):
	var suspended = game.mode!="play"
	for v in [music,voice,bell]:
		v.stream_paused = suspended
	music.volume_db = linear_to_db(maxf(0.00001,game.audio.music_gain*0.88))
	voice.volume_db = linear_to_db(maxf(0.00001,game.audio.sfx))
	bell.volume_db = linear_to_db(maxf(0.00001,game.audio.sfx*0.76))

func track(stream):
	if music.stream==stream and music.playing:
		return
	music.stream = stream
	if stream:
		stream.loop = true
		music.play()

func say(stream):
	voice.stream = stream
	voice.play()

func phase(next,game):
	state = next
	time = 0
	focus = -1
	transition = 0.42
	game.timer = 0
	game.release_controls()
	chamber.visible = next==CHOICE
	office.visible = next==OFFICE
	avenue.visible = next>=AGENT
	game.audio.play("warp",0.6)

func enter(game):
	if not street:
		build(game.club)
	home = game.grid
	var p = game.player
	return_pos = p.pos
	return_yaw = p.yaw
	return_pitch = p.pitch
	game.club.hide()
	game.cam.environment = null
	game.grid = street
	game.stage.teleport(game,SEAT,0,0)
	p.eye = 1.55
	p.bob = 0
	p.motion = 0
	p.camera(game.cam)
	street.rebuild(p.pos)
	show()
	phase(CHOICE,game)
	mix(game)
	say(OFFER)
	battle = BATTLES.pick_random()
	projection.hide()
	fixed = 0
	coffee = 0
	loaded = false
	for item in [wave_ring,marker,drop,rocket,phone_light]:
		item.hide()

func leave(game):
	game.grid = home
	game.club.show()
	game.cam.environment = game.club.night
	game.defense.clear_arena()
	game.stage.teleport(game,return_pos,return_yaw,return_pitch)
	reset()

func interact(game):
	if state==PHONE_CALL and game.player.pos.distance_to(PHONE)<2.15:
		phase(ESCAPE,game)
		bell.stop()
		say(FAREWELL)
	elif state in [CHOICE,OFFICE]:
		game.trigger = true

# Intersect the crosshair ray with a target's vertical plane. This also
# works at native resolution, with letterboxing and with controller look.
func pointing(cam,at,half):
	var ray = -cam.basis.z
	if ray.z>=-0.001:
		return false
	var depth = (at.z-cam.position.z)/ray.z
	var delta = cam.position+ray*depth-at
	return depth>0 and absf(delta.x)<=half.x and absf(delta.y)<=half.y

func choice(game):
	host.frame = int(time*8)%4 if voice.playing else (3 if fmod(time,3.6)<0.12 else 0)
	var hover = -1
	for i in 2:
		var pill = pills[i]
		pill.position.y = 1.34+0.037*sin(time*3+i*PI)
		pill.rotation.y = sin(time*2)*0.44
		if pointing(game.cam,pill.position,Vector2(0.36,0.31)):
			hover = i
		pill.scale = Vector3.ONE*(1.29 if hover==i else 1.0)
	projection.frame = int(time*7)%6
	if hover!=focus:
		focus = hover
		projection.visible = focus>=0
		if focus>=0:
			var side = focus*2-1
			projection.texture = PARK if focus==0 else battle
			projection.position = Vector3(11.5+side*1.92,2.33,17.67)
			projection.rotation.y = -side*0.46
			track(CALM if focus==0 else ALARM)
		else:
			track(null)
	if not game.trigger or focus<0:
		return
	voice.stop()
	game.player.yaw = 0
	game.player.pitch = 0
	game.player.camera(game.cam)
	if focus==0:
		phase(OFFICE,game)
		next_bug = 0.0
		for bug in bugs:
			bug.hide()
		cup.position = MUG
	else:
		begin_fight(AGENT,game)

func debug_office(dt,game):
	var p = game.player
	coffee = maxf(0,coffee-dt)
	# A sip freezes new bugs and restores health, without removing existing targets.
	var sip = sin(clampf((3.0-coffee)/1.1,0,1)*PI)
	cup.position = MUG.lerp(game.cam.position-game.cam.basis.z*0.54+Vector3.DOWN*0.19,sip)
	if coffee<=0:
		next_bug -= dt
	var empty = []
	focus = -1
	for i in bugs.size():
		var bug = bugs[i]
		if not bug.visible:
			empty.append(i)
			continue
		bug.frame = int(time*9+i)%2
		var hover = pointing(game.cam,bug.position,Vector2(0.124,0.10))
		bug.modulate = Color("9dffff") if hover else Color.WHITE
		if hover:
			focus = i
	if next_bug<=0 and not empty.is_empty() and coffee<=0:
		var count = mini(1+floori(fixed/7.0),empty.size())
		for j in count:
			var i = randi_range(0,empty.size()-1)
			bugs[empty.pop_at(i)].show()
		next_bug = 1.22-0.047*fixed
	if coffee<=0 and pointing(game.cam,MUG,Vector2(0.25,0.18)):
		focus = bugs.size()
	if game.trigger and focus>=0:
		if focus==bugs.size():
			coffee = 3.0
			p.hp = mini(p.max_hp,p.hp+25)
			game.audio.play("supply")
		else:
			bugs[focus].hide()
			fixed += 1
			game.audio.play("click")
			if fixed==BUG_GOAL:
				return true
	return false

func spawn_agent(game,at,hp,size):
	var pool = game.pool
	pool.spawn(at,pool.Enemy.BOSS,15)
	var e = pool.live.back()
	e.max_hp = hp if state==GIANT else roundi(hp*pool.health_percent/100.0)
	e.hp = e.max_hp
	e.height = size
	e.radius = size*0.255
	e.speed = 3.4 if state==AGENT else 2.0
	e.sprite.texture = pool.Enemy.MARSHAL
	e.sprite.pixel_size = size/94.0
	e.sprite.modulate = Color("88dbff") if state==COPIES else Color.WHITE
	e.attack = 0.9+0.36*pool.live.size()
	e.phase = randf()*6
	pool.draw_enemy(e)

func begin_fight(next,game):
	phase(next,game)
	game.effects.reset()
	next_supply = 0
	if next==AGENT:
		spawn_agent(game,Vector2(11.5,5),2500,2.4)
	elif next==COPIES:
		# Revive as ten weaker bodies. Spawn away from the player's last shot.
		for z in [4.0,21.0]:
			for x in [2.5,7.5,11.5,15.5,20.5]:
				var pos = Vector2(x,z)
				if pos.distance_to(game.player.pos)<4.0:
					pos.y = 12
				spawn_agent(game,pos,310,2.04)
	elif next==GIANT:
		var z = 6 if game.player.pos.y>13 else 20
		spawn_agent(game,Vector2(11.5,z),ROCKETS,2.04)
		next_stomp = 2.8
		next_drop = 0.55

func street_agents(dt,game):
	var p = game.player
	for e in game.pool.live:
		e.health_bar_time = maxf(0,e.health_bar_time-dt)
		e.phase += dt*6.2
		e.attack -= dt
		var offset = p.pos-e.pos
		var dist = offset.length()
		var dir = offset.normalized()
		var visible = street.wall(e.pos,dir,dist)>=dist
		if e.windup>0:
			e.windup -= dt
			if e.windup<=0:
				game.effects.cast(street.at(e.pos,e.height*0.48),e.aim)
				game.audio.play("hex",0.38)
				e.attack = 1.5 if state==AGENT else 4.8
			continue
		if visible and e.attack<=0 and dist<20:
			e.aim = street.at(p.pos,p.lift+p.eye*0.73)
			e.windup = 0.56
			continue
		var step = e.pos.direction_to(street.waypoint(e.pos,p.pos))
		if visible and dist<8:
			step = dir.orthogonal()*sin(e.phase*0.26)
			if dist<3:
				step -= dir
		e.pos = street.slide(e.pos,(step.limit_length()*e.speed+e.push)*dt,0.24)

func supply_point(player):
	# Sample reachable road cells in front of the player, away from cover.
	var candidates = []
	for angle in [0.0,0.7,-0.7,1.45,-1.45,PI]:
		var dir = player.forward().rotated(angle)
		for dist in [3.0,4.5,6.0]:
			var pos = player.pos+dir*dist
			if street.clear_at(pos,0.42) and street.wall(player.pos,dir,dist)>=dist:
				candidates.append(pos)
		if angle==-0.7 and not candidates.is_empty():
			break
	return candidates.pick_random() if not candidates.is_empty() else player.pos

func stomp(dt,game,e):
	var p = game.player
	next_stomp -= dt
	if next_stomp<=0:
		next_stomp = 4.3
		e.windup = 0
		wave_ring.position = street.at(e.pos,0.105)
		wave_ring.show()
		ring_radius = 0
		ring_passed = false
		game.audio.play("bass_blast")
	elif next_stomp<=0.93:
		if e.windup<=0:
			game.audio.play("note")
		e.windup = next_stomp
	else:
		e.phase += dt*2.1
		var aim = street.waypoint(e.pos,p.pos)
		if e.pos.distance_to(p.pos)>2.6:
			e.pos = street.slide(e.pos,e.pos.direction_to(aim)*dt*1.12,0.28)
	if wave_ring.visible:
		ring_radius += dt*8.6
		wave_ring.scale = Vector3(ring_radius,4.0,ring_radius)
		var origin = Vector2(wave_ring.position.x,wave_ring.position.z)
		if not ring_passed and p.pos.distance_to(origin)<=ring_radius:
			ring_passed = true
			if p.lift<0.28:
				game.damage(29,origin,6)
		if ring_radius>33:
			wave_ring.hide()

func air_drop(dt,game):
	if not drop.visible:
		next_drop -= dt
		if next_drop<=0:
			var pt = supply_point(game.player)
			drop.position = street.at(pt,10.0)
			marker.position = street.at(pt,0.06)
			marker.show()
			drop.show()
			game.audio.play("supply")
		return
	drop.position.y = maxf(0.65,drop.position.y-dt*5.6)
	drop.rotation.y += dt*1.65
	if not loaded and drop.position.y<=0.66 and game.player.pos.distance_to(Vector2(drop.position.x,drop.position.z))<1.37:
		loaded = true
		next_drop = 3.0
		drop.hide()
		marker.hide()
		game.release_controls()
		game.audio.play("buy")
		game.notice("RPG LOADED   /   AIM AT THE GIANT")

func fire_rocket(game):
	if not has_launcher() or rocket.visible:
		return
	loaded = false
	rocket.position = game.cam.position
	var dir = -game.cam.basis.z
	rocket.quaternion = Quaternion(Vector3.UP,dir)
	rocket_velocity = dir*26
	rocket.show()
	game.release_controls()
	game.player.kick += 0.095
	game.audio.play("flare")

func fly_rocket(dt,game,e):
	if not rocket.visible:
		return
	var from = rocket.position
	var delta = rocket_velocity*dt
	var horizontal = Vector2(delta.x,delta.z)
	var length = maxf(horizontal.length(),0.0001)
	var start = Vector2(from.x,from.z)
	var wall = street.wall(start,horizontal/length,length,from.y,delta.y/length)
	var frac = clampf((e.pos-start).dot(horizontal)/(length*length),0,wall/length)
	var closest = from+delta*frac
	var hit = (start+horizontal*frac).distance_to(e.pos)<e.radius and closest.y>=0 and closest.y<=e.height
	rocket.position += delta*(frac if hit else wall/length)
	for i in 5:
		game.effects.ember(from-delta*i*0.42,Vector3.ONE*(0.19-0.02*i),Color("ff782b") if i%2 else GOLD)
	if hit or wall<length or rocket.position.y>18:
		rocket.hide()
		game.audio.play("bass_blast")
		game.effects.show_blast(game.effects.slide_blast,rocket.position)
		if hit:
			e.hurt(1)
			if e.hp<=0:
				game.eliminate(e,false,false)
			else:
				game.notice("DIRECT HIT   /   %d LEFT" % e.hp)
		else:
			game.notice("MISS   /   FIND THE NEXT RPG")

func street_tick(dt,game):
	if game.pool.live.is_empty():
		if state!=GIANT:
			begin_fight(state+1,game)
		else:
			phase(PHONE_CALL,game)
			game.effects.reset()
			for item in [marker,drop,wave_ring,rocket]:
				item.hide()
			track(null)
			bell.play()
			return
	next_supply -= dt
	if next_supply<=0:
		game.pickups.drop(supply_point(game.player),0)
		next_supply = 4.5
	if state==GIANT:
		var giant = game.pool.live[0]
		if giant.height<7.8:
			giant.height = lerpf(2.04,7.8,smoothstep(0,1.1,time))
			giant.radius = giant.height*0.255
			giant.sprite.pixel_size = giant.height/94.0
			for i in 18:
				var offset = Vector2.from_angle(i*TAU/18+time)*giant.radius
				var h = fmod(time*1.3+i*0.38,1.0)*giant.height
				game.effects.ember(street.at(giant.pos+offset,h),Vector3(0.055,0.52,0.055),GREEN)
		stomp(dt,game,giant)
		air_drop(dt,game)
		fly_rocket(dt,game,giant)
	else:
		street_agents(dt,game)

func tick(dt,game):
	time += dt
	transition = maxf(0,transition-dt)
	mix(game)
	if seated():
		if game.pad.active and state!=ESCAPE:
			game.pad.look(dt,game)
		game.player.camera(game.cam)
	match state:
		CHOICE: choice(game)
		OFFICE:
			if debug_office(dt,game):
				leave(game)
				return true
		AGENT,COPIES,GIANT: street_tick(dt,game)
		PHONE_CALL:
			phone_light.visible = fmod(time,0.62)<0.36
		ESCAPE:
			if time>=FAREWELL.get_length()+0.25:
				leave(game)
				return true
	return false
