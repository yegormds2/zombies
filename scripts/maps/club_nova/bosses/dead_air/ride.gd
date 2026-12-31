extends Node3D

enum { OFF, PARKED, LAUNCH, CHASE, LOST, HAMMER, FINISH }
const PARK = Vector2(11,10)
const DURATION = 40.0
const MIN_GAP = 10.0
const MAX_GAP = 32.0
const HITS = 15
const RELOAD = 1.65
const GEAR = ["MIC","DECK","CABLE"]
const WIDTH = [0.82,1.45,1.32]

class Throw:
	var model: Node3D
	var kind: int
	var origin: Vector3
	var target: float
	var age: float
	var flight: float

var state = OFF
var time = 0.0
var bike
var rider
var hall = Node3D.new()
var dj = Sprite3D.new()
var record
var hammer
var props: Array[Throw] = []
var engine = AudioStreamPlayer.new()
var parking_spot = PARK
var gap = MIN_GAP
var speed = 0.0
var road = 0.0
var steer = 0.0
var slowdown = 0.0
var next_throw = 0.0
var thrown = 0
var reload = 0.0
var flash = 0.0
var impact = Vector3.ZERO
var hits = 0
var swing = 0.0
var recoil = 0.0
var reach = 0.0

func build(club):
	var models = preload("res://scripts/maps/club_nova/bosses/dead_air/ride_models.gd").new(club)
	add_child(hall)
	models.corridor(hall)
	bike = models.cruiser(self)
	record = models.vinyl(self)
	hammer = models.hammer(self)
	for kind in GEAR.size():
		var prop = Throw.new()
		prop.kind = kind
		prop.model = models.gear(self,kind)
		props.append(prop)
	dj.texture = preload("res://art/enemies/dead_air.png")
	dj.hframes = 4
	dj.pixel_size = 0.034
	dj.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
	dj.alpha_cut = SpriteBase3D.ALPHA_CUT_DISCARD
	add_child(dj)
	engine.stream = preload("res://sound/cruiser.ogg")
	engine.stream.loop = true
	add_child(engine)
	reset()

func reset():
	state = OFF
	hide()
	engine.stop()
	for prop in props:
		prop.model.hide()
	for part in [dj,record,hall,hammer]:
		part.hide()
	if rider:
		rider.queue_free()
		rider = null

func park(game):
	game.pool.reset()
	game.effects.reset()
	game.pickups.reset()
	game.audio.reset_calls()
	game.release_controls()
	game.player.dance = 0
	game.timer = 0
	for spark in game.sparks:
		spark[0].hide()
		spark[2] = 0
	state = PARKED
	time = 0
	show()
	bike.show()
	parking_spot = PARK
	if game.player.pos.distance_to(PARK)<2.0:
		parking_spot += Vector2.DOWN*4
	bike.position = game.grid.at(parking_spot)
	bike.rotation = Vector3(0,1.15,0)
	var offset = parking_spot-game.player.pos
	if offset.length()>0.5:
		game.player.yaw = atan2(offset.x,-offset.y)
		game.player.pitch = -atan2(0.55,offset.length())
	game.audio.play("warp")

func can_mount(game):
	var offset = parking_spot-game.player.pos
	return offset.length()<=2.4 and game.grid.wall(game.player.pos,offset.normalized(),offset.length())>=offset.length()

func interact(game):
	if state==PARKED and can_mount(game):
		state = LAUNCH
		time = 0
		game.release_controls()
		game.audio.play("warp")
	elif state==LOST:
		start_chase(game)

func start_chase(game):
	game.stage.hide()
	game.release_controls()
	if not rider:
		var models = preload("res://scripts/maps/club_nova/bosses/dead_air/ride_models.gd").new(game.club)
		var save = game.save
		rider = models.rider(bike,save.JACKETS[save.jacket],save.LIGHTS[save.light])
	state = CHASE
	time = 0
	road = 0
	steer = 0
	speed = 12
	gap = 14
	next_throw = 2.5
	thrown = 0
	slowdown = 0
	flash = 0
	reload = 0
	hits = 0
	bike.transform = Transform3D.IDENTITY
	dj.rotation = Vector3.ZERO
	dj.frame = 0
	hall.position.z = 5
	dj.position = Vector3(0,2.3,-gap)
	record.position = Vector3(0,0.55,-gap)
	for part in [bike,rider,hall,dj,record]:
		part.show()
	for prop in props:
		prop.model.hide()
	engine.volume_db = linear_to_db(maxf(0.00001,game.audio.sfx*0.32))
	engine.play()
	camera(game.cam)

func camera(cam):
	if state in [CHASE,LOST]:
		cam.fov = 63+speed*0.19
		cam.position = Vector3(bike.position.x*0.57,3.0,4.45)
		cam.rotation = Vector3(-0.255,0,-steer*0.032+sin(time*55)*slowdown*0.028)
	elif state in [HAMMER,FINISH]:
		cam.fov = 65
		cam.position = Vector3(reach,1.7,0)
		cam.rotation = Vector3(recoil*0.08,0,0)

func throw_gear(game):
	var prop = props[thrown%props.size()]
	thrown += 1
	prop.origin = dj.position
	prop.target = bike.position.x
	prop.age = 0
	prop.flight = lerpf(1.95,1.12,time/DURATION)
	prop.model.position = prop.origin
	prop.model.show()
	game.audio.play("vinyl",0.42)

func fire(game):
	reload = RELOAD
	flash = 0.16
	var nearest = null
	for prop in props:
		if not prop.model.visible or absf(prop.target-bike.position.x)>WIDTH[prop.kind]:
			continue
		if nearest==null or prop.model.position.z>nearest.model.position.z:
			nearest = prop
	impact = bike.position+Vector3(0,1,-28)
	if nearest!=null:
		impact = nearest.model.position
		nearest.model.hide()
		game.audio.play("flare",0.65)
	game.audio.play("1",0.55)

func advance_gear(dt,game):
	for prop in props:
		if not prop.model.visible:
			continue
		prop.age += dt
		var t = minf(1,prop.age/prop.flight)
		prop.model.position = prop.origin.lerp(Vector3(prop.target,1,0),t)
		prop.model.position.y += 1.25*sin(t*PI)
		prop.model.rotation = Vector3(0.35*sin(t*TAU),0.22,t*TAU*1.5)
		if t>=1:
			prop.model.hide()
			if absf(prop.target-bike.position.x)<=WIDTH[prop.kind]:
				slowdown = 1.0
				speed *= 0.5
				game.audio.play("pop")
				game.audio.play("pain",0.42)

func drive(dt,game,gas,axis,shoot):
	time = minf(DURATION,time+dt)
	if DURATION-time<0.000001:
		time = DURATION
	var progress = time/DURATION
	var pace = lerpf(12,26,progress)
	steer = move_toward(steer,axis,dt*7)
	bike.position.x = clampf(bike.position.x+steer*dt*7.5,-4.55,4.55)
	bike.rotation.z = -steer*0.31
	bike.rotation.y = -steer*0.12
	slowdown = maxf(0,slowdown-dt)
	var desired = (pace+3.5)*gas*(1.0-slowdown*0.53)
	speed = move_toward(speed,desired,dt*15)
	gap = maxf(MIN_GAP,gap+(pace-speed)*dt)
	road = fposmod(road+dt*speed,8.0)
	hall.position.z = 5+road
	engine.pitch_scale = 0.68+speed*0.038
	engine.volume_db = linear_to_db(maxf(0.00001,game.audio.sfx*0.32))
	next_throw -= dt
	dj.position = Vector3(2.95*sin(time*1.28),2.4+0.16*sin(time*5),-gap)
	dj.frame = 2 if next_throw<0.35 else int(time*6)%2
	record.position = dj.position-Vector3.UP*1.78
	record.rotation.z = 0.12*cos(time*1.28)
	if next_throw<=0:
		throw_gear(game)
		next_throw = lerpf(2.75,0.88,progress)
	flash = maxf(0,flash-dt)
	reload = maxf(0,reload-dt)
	if shoot and reload<=0:
		fire(game)
	advance_gear(dt,game)
	if gap>=MAX_GAP or time>=DURATION:
		engine.stop()
		game.release_controls()
		if gap>=MAX_GAP:
			state = LOST
		else:
			start_hammer(game)

func start_hammer(game):
	state = HAMMER
	time = 0
	reach = 0
	swing = 0
	recoil = 0
	flash = 0
	bike.hide()
	record.hide()
	for prop in props:
		prop.model.hide()
	dj.position = Vector3(0,1.65,-3.5)
	hammer.show()
	game.audio.play("warp")
	update_hammer(0,game,0,false)

func aligned():
	return absf(dj.position.x-reach)<1.05

func update_hammer(dt,game,axis,attack):
	time += dt
	reach = clampf(reach+axis*dt*8,-4.1,4.1)
	recoil = maxf(0,recoil-dt*4.2)
	swing = maxf(0,swing-dt)
	var target = 3.35*sin(time*1.65)+0.45*sin(time*4.8)
	dj.position.x = move_toward(dj.position.x,target,dt*(3.0+hits*0.23)*(1-recoil))
	dj.position.y = 1.65+absf(sin(time*6))*0.18+recoil*0.5
	dj.position.z = -3.5-recoil*1.25
	dj.rotation.z = sin(time*8)*0.09+recoil*0.64
	dj.frame = 3 if recoil>0.35 else int(time*6)%2
	if attack and swing<=0:
		swing = 0.48
		game.audio.play("4")
		if aligned():
			hits += 1
			recoil = 1
			game.audio.play("bass_blast",0.68)
			if hits==HITS:
				state = FINISH
				time = 0
				game.audio.play("warp")
	var arc = sin(PI*pow(1-swing/0.48,0.55))
	hammer.position = Vector3(reach+0.94-arc*0.8,0.74+arc*0.7,-1.6-arc*0.9)
	hammer.rotation = Vector3(-0.22-arc*1.27,0.2,-0.34+arc*0.5)

func tick(dt,game):
	var stick = game.pad.centered(game.pad.move)
	var axis = int(Input.is_physical_key_pressed(KEY_D))-int(Input.is_physical_key_pressed(KEY_A))
	var steer_input = clampf(axis+stick.x,-1,1)
	var attack = game.trigger or game.held or game.pad.armed[1]
	match state:
		PARKED:
			time += dt
		LAUNCH:
			time += dt
			if time>=0.8:
				start_chase(game)
		CHASE:
			var gas = Input.is_physical_key_pressed(KEY_W) or stick.y < -0.25 or game.pad.armed[0]
			drive(dt,game,1.0 if gas else 0.0,steer_input,attack)
		HAMMER:
			update_hammer(dt,game,steer_input,attack)
		FINISH:
			time += dt
			dj.position.y += dt*8
			dj.position.z -= dt*16
			dj.rotation.z += dt*13
			return time>=1.45
	return false

func screen_point(game,at):
	return game.cam.unproject_position(at)*Vector2(480,270)/Vector2(game.view.size)

func transition(ui,amount):
	# Interlocking strips close over the arena, then pull apart over the road.
	for i in 18:
		var width = 484*smoothstep(0.0,1.0,amount*1.3-i*0.017)
		var x = 0 if i%2 else 480-width
		ui.box(x,15*i,width,15,ui.INK)
		if width>0:
			ui.box(width-4 if i%2 else x,i*15,4,15,ui.ICE if i%2 else ui.ROSE)

func hud(ui):
	var game = ui.game
	var pad = game.pad.active
	if state in [PARKED,LAUNCH]:
		ui.center(33,"TIME TO RIDE",ui.SUN,3)
		var offset = parking_spot-game.player.pos
		var angle = wrapf(atan2(offset.x,-offset.y)-game.player.yaw,-PI,PI)
		var label = ("R3" if pad else "E")+"  /  MOUNT CRUISER"
		if not can_mount(game):
			label = "CRUISER   %d M" % ceili(offset.length())
			if absf(angle)>0.35:
				label = "<   "+label if angle<0 else label+"   >"
		ui.box(136,207,208,24,ui.GLASS)
		ui.center(215,label,ui.ICE)
		if state==LAUNCH:
			ui.showtime.warp(ui,time/0.8)
			transition(ui,time/0.8)
		return
	if state==LOST:
		ui.box(0,0,480,270,ui.GLASS)
		ui.center(97,"SIGNAL LOST",ui.ROSE,3)
		ui.center(143,"DJ DEAD AIR GOT AWAY",ui.PAPER)
		ui.center(168,("R3" if pad else "E")+"  /  RETRY CHASE",ui.SUN,2)
		return
	if state==FINISH:
		ui.showtime.warp(ui,smoothstep(0.5,1.45,time))
		ui.center(80,"SET OVER",ui.SUN,3)
		return
	if state==HAMMER:
		ui.box(114,8,252,40,ui.GLASS)
		ui.center(14,"SUPER HAMMER   %02d / %d" % [hits,HITS],ui.SUN,2)
		for i in HITS:
			ui.box(121+i*16,35,14,5,ui.ICE if i<hits else ui.DIM)
		var color = ui.ICE if aligned() else ui.ROSE
		ui.box(233,134,14,2,color)
		ui.box(239,128,2,14,color)
		if not aligned():
			ui.center(163,"<  LEFT" if dj.position.x<reach else "RIGHT  >",ui.SUN)
		ui.box(93,239,294,20,ui.GLASS)
		ui.center(245,"LS MOVE    RT SMASH" if pad else "A / D OR MOUSE TO LINE UP    LMB SMASH",ui.PAPER)
		if recoil>0:
			ui.center(63,"KLANG!" if hits%2 else "BONK!",ui.ICE,2)
		if time<0.55:
			ui.showtime.warp(ui,1-time/0.55)
		return
	ui.box(10,9,117,37,ui.GLASS)
	ui.text(17,20,"%03d KM/H" % roundi(speed*3.6),ui.ICE,2)
	ui.box(350,9,120,37,ui.GLASS)
	var danger = gap>23
	ui.text(357,15,"GAP %02d/%d M" % [floori(gap),int(MAX_GAP)],ui.ROSE if danger else ui.PAPER)
	ui.box(357,31,106,6,ui.DIM)
	ui.box(357,31,106*(gap-MIN_GAP)/(MAX_GAP-MIN_GAP),6,ui.ROSE if danger else ui.SUN)
	if danger:
		ui.center(51,"GAS IT!",ui.ROSE,2)
	elif slowdown>0:
		ui.center(51,"SLOWED",ui.SUN,2)
	for prop in props:
		if prop.model.visible:
			var at = screen_point(game,prop.model.position)
			var lined_up = absf(prop.target-bike.position.x)<=WIDTH[prop.kind]
			var color = ui.ROSE if lined_up else ui.ICE
			var dest = screen_point(game,Vector3(prop.target,0,-1.6))
			ui.draw_line(dest-Vector2(16,0),dest+Vector2(16,0),color,3)
			var name_tag = GEAR[prop.kind]
			ui.box(at.x-3*name_tag.length()-3,at.y-26,6*name_tag.length()+6,13,ui.GLASS)
			ui.text(at.x-3*name_tag.length(),at.y-23,name_tag,color)
	if flash>0:
		var end = screen_point(game,impact)
		ui.draw_line(screen_point(game,bike.position+Vector3(0,1.5,-1)),end,ui.SUN,3)
		ui.draw_arc(end,24*(1-flash/0.16),0,TAU,16,ui.ICE,2)
	ui.box(10,227,100,33,ui.GLASS)
	ui.text(17,233,"BIKE CANNON",ui.SUN)
	ui.box(17,247,86,5,ui.DIM)
	ui.box(17,247,86*(1-reload/RELOAD),5,ui.ICE)
	if time<7:
		ui.box(118,239,277,21,ui.GLASS)
		ui.center(246,"LT GAS   LS STEER   RT FIRE" if pad else "W GAS   A / D STEER   LMB FIRE",ui.PAPER)
	if time<0.65:
		transition(ui,1-time/0.65)
	elif DURATION-time<0.55:
		ui.showtime.warp(ui,1-(DURATION-time)/0.55)
	var left = ceili(DURATION-time)
	ui.box(185,9,110,37,ui.GLASS)
	ui.center(16,"%02d:%02d" % [floori(left/60.0),left%60],ui.SUN if left<=5 else ui.PAPER,3)
