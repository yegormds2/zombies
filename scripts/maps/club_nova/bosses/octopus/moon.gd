extends "res://scripts/maps/club_nova/bosses/octopus/moon_world.gd"

enum { OFF, WATCH, FLIGHT, LAND, BLASTERS, SABERS, HOUNDS, MIXED, DROP, PLANT, RUN,
	RUINS, SEARCH, UFO, CRASH, OCTOPUS, KEY, ESCORT, LIFTOFF, RETURN, FINALE }
const MOON_DIR = Vector3(1,0.58,-0.2)
const ROOF = Vector2(22.5,64.5)
const HITS = 6
const FUSE = 14.0
const DJ_MAX = 240
const DROP_POINT = Vector2(61.5,27.5)
var state = OFF
var time = 0.0
var home
var land
var original
var original_yaw
var original_pitch
var loaded = false
var hits = 0
var dj_hp = DJ_MAX
var next_charge = 0.0
var next_plasma = 0.0
var next_beam = 0.0
var next_ammo = 0.0
var beam_time = 0.0
var squads = 0
var landing = Vector2.ZERO
var plasma = []
var impact = Vector3.ZERO
var octo
var wave_size = 0
var failure = ""
var launch_yaw
var launch_pitch
var display = preload("res://scripts/maps/club_nova/bosses/octopus/moon_hud.gd").new()

func active():
	return state!=OFF

func locked():
	return state in [WATCH,FLIGHT,LAND,LIFTOFF,RETURN,FINALE]

func defending():
	return state==UFO

func reset(game):
	state = OFF
	failure = ""
	loaded = false
	home = null
	land = null
	octo = null
	game.cam.far = 44
	var mat = game.club.night.sky.sky_material
	mat.set_shader_parameter("launch",false)
	mat.set_shader_parameter("fracture",0.0)
	clear_world()

func clear_world():
	hide()
	for item in get_children():
		item.queue_free()
	traders.clear()
	legs.clear()
	plasma.clear()

func phase(next,game):
	state = next
	time = 0
	game.timer = 0
	if locked() or next in [BLASTERS,UFO,KEY]:
		game.release_controls()
	if next in [BLASTERS,SABERS,HOUNDS,MIXED]:
		wave_size = 30 if next==MIXED else 10
		game.waves.pending = wave_size
		game.waves.delay = 1.8 if next==BLASTERS else 2.5
		game.audio.wave_cue(true)

func enter(game):
	home = game.grid
	original = game.player.pos
	original_yaw = game.player.yaw
	original_pitch = game.player.pitch
	land = Grid.new()
	build_world(land,game)
	show()
	game.cam.far = 118
	game.club.night.sky.sky_material.set_shader_parameter("launch",true)
	game.stage.teleport(game,ROOF,0,0)
	game.player.bob = 0
	game.player.eye = 1.55
	game.player.motion = 0
	launch_yaw = 0.0
	launch_pitch = 0.0
	phase(WATCH,game)

func start_flight(game,back):
	phase(RETURN if back else FLIGHT,game)
	game.club.hide()
	terrain.hide()
	voyage.show()
	game.cam.environment = sky
	sky.sky.sky_material.set_shader_parameter("transit",true)
	game.audio.play("warp")

func touchdown(game):
	voyage.hide()
	terrain.show()
	sky.sky.sky_material.set_shader_parameter("transit",false)
	game.grid = land
	phase(LAND,game)
	game.stage.teleport(game,Grid.PAD,0,0)
	craft.position = Vector3(29,9,41)
	flag.show()

func camera(game):
	match state:
		FLIGHT,RETURN: fly(game.cam,time,state==RETURN)
		LAND:
			var f = smoothstep(0,1.85,time)
			game.cam.position = Vector3(28,8,47).lerp(land.at(Grid.PAD,1.55),f)
			game.cam.look_at(Vector3(23,1.65,35))
		LIFTOFF:
			game.cam.position = land.at(Grid.SHIP+Vector2(12,7),4+time*3)
			game.cam.look_at(craft.position+Vector3.UP*2)
		FINALE: ending_camera(game,time)

func watch(dt,game):
	var p = game.player
	if time<10:
		if game.pad.active:
			game.pad.look(dt,game)
		launch_yaw = p.yaw
		launch_pitch = p.pitch
	else:
		var f = smoothstep(10.0,11.0,time)
		p.yaw = lerp_angle(launch_yaw,atan2(MOON_DIR.x,-MOON_DIR.z),f)
		p.pitch = lerpf(launch_pitch,asin(MOON_DIR.normalized().y),f)
	p.camera(game.cam)
	if (-game.cam.basis.z).dot(MOON_DIR.normalized())>0.994:
		start_flight(game,false)

func fight(dt,game,cap):
	var w = game.waves
	if w.pending==0 and game.pool.live.is_empty():
		if state==MIXED:
			phase(DROP,game)
			payload.position = land.at(Grid.BOMB,15)
			payload.show()
			game.audio.play("supply")
		else:
			phase(state+1,game)
		return
	w.delay -= dt
	if w.pending<=0 or w.delay>0 or game.pool.live.size()>=mini(cap,16):
		return
	var point = w.spawner.next(land,game.player,game.pool)
	var species = Enemy.BLASTER+((wave_size-w.pending)%3 if state==MIXED else state-BLASTERS)
	if point!=null and game.pool.spawn(point,species,20,land.floor_at(point)):
		w.pending -= 1
		w.delay = 0.34 if state==MIXED else 0.62

func target():
	match state:
		DROP: return Grid.BOMB
		PLANT: return Grid.CORE
		RUN: return Grid.SAFE
		RUINS: return Grid.MAP
		SEARCH,KEY: return Grid.DJ
		ESCORT: return Grid.SHIP
		UFO: return DROP_POINT
	return Vector2.ZERO

func in_reach(game):
	if state==DROP and payload.position.y>1:
		return false
	if state==RUINS and time<1.7:
		return false
	var p = game.player.pos
	var offset = target()-p
	return offset.length()<2.1 and land.wall(p,offset.normalized(),offset.length())>=offset.length()

func interact(game):
	if state not in [DROP,PLANT,RUINS,KEY,ESCORT] or not in_reach(game):
		return false
	match state:
		DROP:
			payload.hide()
			phase(PLANT,game)
		PLANT:
			payload.position = land.at(Grid.CORE,0.66)
			payload.show()
			phase(RUN,game)
		RUINS:
			chart.hide()
			land.rebuild_base(false,true,game.player.pos)
			wall.hide()
			rescue.show()
			phase(SEARCH,game)
		KEY:
			free_dj()
			phase(ESCORT,game)
		ESCORT:
			if craft.position.y>0.01 or dj.position.distance_to(craft.position)>4.8:
				game.notice("WAIT FOR DJ AND ROCKET")
				return true
			game.defense.clear_arena()
			game.stage.teleport(game,Grid.SHIP,0,0)
			dj.hide()
			phase(LIFTOFF,game)
	game.audio.play("buy")
	return true

func demolish(game):
	var p = game.player
	if not land.safe(p.pos):
		failure = "CAUGHT IN THE BLAST"
		p.hp = 0
		return
	base.hide()
	payload.hide()
	debris.show()
	blast.show()
	chart.show()
	game.defense.clear_arena()
	game.effects.reset()
	game.pickups.reset()
	game.audio.play("bass_blast")
	land.rebuild_base(false,false,p.pos)
	phase(RUINS,game)

func invade(game):
	phase(UFO,game)
	# Frame the descending ship even when entering the crater from behind.
	var dir = Vector3(65,10,15)-game.cam.position
	game.player.yaw = atan2(dir.x,-dir.z)
	game.player.pitch = 0.36
	hits = HITS
	dj_hp = DJ_MAX
	next_charge = 1.3
	next_beam = 4
	next_plasma = 2.8
	next_ammo = 7
	squads = 0
	beam_time = 0
	loaded = false
	saucer.show()
	saucer.position = Vector3(65,26,15)
	game.audio.play("warp")

# The charged launcher has a single trace against the disc and its canopy.
func fire(game):
	if not loaded or state!=UFO:
		return
	var ray = -game.cam.basis.z
	var offset = saucer.position-game.cam.position
	var size = Vector3(5.35,2,5.35)
	var local = offset/size
	var axis = (ray/size).normalized()
	var hit = local.dot(axis)>0 and local.cross(axis).length_squared()<=1
	var end = game.cam.position+ray*(offset.length() if hit else 60)
	game.effects.shot(Vector2(315,193),end,3,Color(GOLD))
	game.effects.show_blast(game.effects.slide_blast,end)
	game.audio.play("bass_blast")
	game.player.kick += 0.08
	game.release_controls()
	loaded = false
	next_charge = 2.2
	if not hit:
		game.notice("MISS   /   COLLECT ANOTHER CHARGE")
		return
	game.weapon.hit = 0.16
	hits -= 1
	if hits<=0:
		impact = saucer.position
		phase(CRASH,game)
		beam.hide()
		for item in plasma:
			item.orb.queue_free()
			item.ring.queue_free()
		plasma.clear()
		for e in game.pool.live.duplicate():
			game.pool.retire(e)

func raid(e,game,dt):
	e.attack -= dt
	e.flash -= dt
	e.health_bar_time = maxf(0,e.health_bar_time-dt)
	e.phase += dt*e.speed*4
	if e.pos.distance_to(Grid.DJ)>1.7:
		e.pos = e.pos.move_toward(Grid.DJ,e.speed*dt)
	elif e.attack<=0:
		dj_hp = maxi(0,dj_hp-12)
		e.attack = 1.8
		game.audio.play("pain",0.45)
		if dj_hp==0:
			failure = "DJ LOST"
			game.player.hp = 0
			game.notice("DJ LOST")
	return 0

func fire_plasma(game):
	var start = saucer.position+Vector3.DOWN*1.6
	var dest = land.at(game.player.pos,0.12)
	var orb = ball(rescue,start,0.57,"ff5838")
	ball(orb,Vector3.ZERO,0.61,WHITE).scale.y = 0.36
	var ring = group(rescue,dest)
	for i in 20:
		var a = i*TAU/20
		box(ring,Vector3(4.5*sin(a),0,4.5*cos(a)),Vector3(0.83,0.08,0.12),ROSE).rotation.y = a
	plasma.append({"orb":orb,"ring":ring,"target":dest,"start":start})
	game.audio.play("hex")

func update_plasma(dt,game):
	for shot in plasma.duplicate():
		var orb = shot.orb
		orb.position = orb.position.move_toward(shot.target,dt*6.6)
		orb.rotation.x += dt*7
		shot.ring.rotation.y += dt*1.3
		for i in 5:
			game.effects.ember(orb.position.lerp(shot.start,i*0.04),Vector3.ONE*(0.47-i*0.07),Color(ROSE))
		if orb.position.distance_to(shot.target)<0.01:
			var origin = Vector2(shot.target.x,shot.target.z)
			var d = origin.distance_to(game.player.pos)
			if d<4.5:
				game.damage(roundi(lerpf(92,43,d/4.5)),origin,Enemy.BLASTER)
			game.effects.show_blast(game.effects.slide_blast,shot.target)
			game.audio.play("bass_blast")
			shot.ring.queue_free()
			orb.queue_free()
			plasma.erase(shot)

func drop_squad(dt,game,cap):
	next_beam -= dt
	if next_beam<=0:
		next_beam = 6.7
		beam_time = 1.45
		landing = Vector2(saucer.position.x,saucer.position.z)
		beam.position = land.at(landing)
		beam.show()
		game.audio.play("warp",0.55)
	if beam_time<=0:
		return
	beam.scale.y = saucer.position.y
	beam.rotation.y += 5*dt
	beam_time -= dt
	if beam_time<=0:
		beam.hide()
		for i in 3:
			if game.pool.live.size()>=mini(10,cap):
				break
			var pos = landing+Vector2(i-1,0)
			if game.pool.spawn(pos,Enemy.BLASTER+(squads+i)%3,20):
				game.pool.live.back().hunts_dj = i==0
		squads += 1

func invasion(dt,game,cap):
	var x = move_toward(saucer.position.x,64.5+sin(time*0.46)*7,dt*3.6)
	if beam_time>0:
		x = landing.x
	saucer.position = Vector3(x,10+16*(1-smoothstep(0,2,time))+sin(time*1.7),15)
	saucer.rotation.y += dt
	next_plasma -= dt
	if next_plasma<=0:
		next_plasma = 3.4
		fire_plasma(game)
	update_plasma(dt,game)
	drop_squad(dt,game,cap)
	if loaded:
		return
	next_charge -= dt
	if next_charge>0:
		return
	if not charge.visible:
		charge.show()
		game.audio.play("supply")
	var f = clampf(-next_charge/0.85,0,1)
	charge.position = land.at(Grid.DJ,1.7).lerp(land.at(DROP_POINT,0.68),f)+Vector3.UP*1.8*sin(f*PI)
	charge.rotation.y += dt*3
	if f>=1 and game.player.pos.distance_to(DROP_POINT)<1.5:
		charge.hide()
		loaded = true
		game.release_controls()
		game.audio.play("load")

func crash(dt,game):
	var f = clampf(time/2.6,0,1)
	saucer.position = impact.lerp(Vector3(66,0,15),f*f)
	saucer.rotation.z = f*0.67
	saucer.rotation.y += dt*3.6
	for i in 8:
		game.effects.ember(saucer.position+Vector3(randf_range(-3,3),randf_range(0,4),0),Vector3.ONE*0.66,Color(GOLD))
	if time>=2.6:
		game.audio.play("bass_blast")
		game.effects.show_blast(game.effects.slide_blast,saucer.position)
		game.pool.spawn(Vector2(66,18),Enemy.OCTOPUS,20)
		octo = game.pool.live.back()
		phase(OCTOPUS,game)

func victory(game):
	game.effects.reset()
	craft.position = land.at(Grid.SHIP,20)
	game.audio.play("supply")
	phase(KEY,game)

func tick(dt,game,cap):
	time += dt
	var p = game.player
	if state>=LAND and state<=LIFTOFF:
		exhaust.visible = craft.position.y>0.15
		exhaust.scale.y = 0.88+sin(time*49)*0.12
		for trader in traders:
			trader.frame = int(time*3)%2
		dj.frame = int(time*6)%8
	if state>=SEARCH and state<=KEY and p.pos.distance_to(Grid.DJ)<1.5:
		var outward = Grid.DJ.direction_to(p.pos)
		p.pos = Grid.DJ+1.5*(Vector2.DOWN if outward.is_zero_approx() else outward)
	if state in [UFO,OCTOPUS]:
		next_ammo -= dt
		if next_ammo<=0:
			game.pickups.drop(Vector2(66,27),0)
			next_ammo = 8
	match state:
		WATCH: watch(dt,game)
		FLIGHT:
			if time>=10:
				touchdown(game)
		LAND:
			craft.position.y = (1-smoothstep(0,1.5,time))*9
			flag.position.y = -3.7*(1-smoothstep(1.65,2.7,time))
			if time>=4:
				phase(BLASTERS,game)
		BLASTERS,SABERS,HOUNDS,MIXED: fight(dt,game,cap)
		DROP:
			payload.position.y = maxf(0.69,15-4.6*time*time)
		RUN:
			if ceili(FUSE-time)<ceili(FUSE-time+dt):
				game.audio.play("note")
			if time>=FUSE:
				demolish(game)
		RUINS:
			blast.scale = Vector3.ONE*maxf(0.01,16*sin(PI*minf(1,time/1.65)))
			blast.visible = time<1.65
			chart.rotation.y = sin(time)*0.7
			chart.position.y = 1.15+sin(time*4)*0.15
		SEARCH:
			if p.pos.distance_to(Grid.DJ)<5:
				invade(game)
		UFO: invasion(dt,game,cap)
		CRASH: crash(dt,game)
		OCTOPUS:
			if octo.hp<=0:
				victory(game)
		KEY,ESCORT:
			craft.position.y = maxf(0,craft.position.y-dt*6)
			if state==ESCORT:
				walk_dj(game,dt,time)
		LIFTOFF:
			craft.position.y = 1.4*time*time
			if time>=3.5:
				start_flight(game,true)
		RETURN:
			if time>=10:
				voyage.hide()
				game.grid = home
				game.club.show()
				game.cam.environment = game.club.night
				game.stage.teleport(game,ROOF,0,0)
				build_ending(game)
				phase(FINALE,game)
		FINALE:
			for beat in [1.25,4.2]:
				if time>=beat and time-dt<beat:
					game.audio.play("pop" if beat<2 else "bass_blast")
			if time>=7.2:
				game.stage.teleport(game,original,original_yaw,original_pitch)
				game.cam.far = 44
				game.club.night.sky.sky_material.set_shader_parameter("fracture",1.0)
				clear_world()
				state = OFF
				return true
	return false
