extends Node3D

# The arena has its own navigation graph. The club graph (including paid
# doors) stays intact while the player is away.
const Grid = preload("res://scripts/maps/club_nova/world/grid.gd")
const Enemy = preload("res://scripts/maps/club_nova/enemies/enemy.gd")
const Shot = preload("res://scripts/maps/club_nova/bosses/dead_air/stage_shots.gd")
const COVER = [Vector2i(5,8),Vector2i(16,8),Vector2i(5,13),Vector2i(16,13)]
const PHASES = ["SOUND CHECK","FAN CLUB","FINAL REMIX"]
const FAN_LIMIT = [0,3,8]
const FAN_INTERVAL = [0.0,4.3,1.35]
const COLORS = [Color("33faff"),Color("ff3788"),Color("ffba44")]
var arena
var home
var return_pos
var return_yaw
var return_pitch
var boss
var shots
var phase = 0
var shield = 0.0
var ride = preload("res://scripts/maps/club_nova/bosses/dead_air/ride.gd").new()
var clock = 0.0
var next_attack = 0.0
var next_fan = 0.0
var next_cache = 0.0
var pattern = 0
var attack = 0
var deck: Sprite3D
var aim = Vector2.ZERO
var meters = MultiMesh.new()

func build(club):
	var rows = []
	for z in 20:
		var row = ""
		for x in 22:
			var tile = Vector2i(x,z)
			if x in [0,21] or z in [0,19] or tile in COVER:
				row += "#"
			elif x in [2,19] and z in [2,16]:
				row += "s"
			else:
				row += "@" if tile==Vector2i(11,15) else "."
		rows.append(row)
	arena = Grid.new(rows)
	club.begin()
	for x in range(1,21):
		for z in range(1,19):
			var rim = x in [1,20] or z in [1,18]
			var c = COLORS[1] if rim else (Color("6532bc") if (x+z)%2 else Color("163f88"))
			club.flat(Vector3(x+0.5,0,z+0.5),1,1,3,c)
	for t in COVER:
		var base = Vector3(t.x+0.5,0,t.y+0.5)
		for i in 3:
			club.block(base+Vector3.UP*(i+0.5),1,1,1,Color.WHITE,6)
		club.block(base+Vector3.UP*3.02,1.04,0.06,1.04,COLORS[0])
	# A floating stage with a surrounding audience, raised lighting rigs
	# and a striped sun. Each side has its own local right and up axes.
	for i in 4:
		var n = Vector3.FORWARD.rotated(Vector3.UP,i*PI/2)
		var r = n.cross(Vector3.UP)
		var edge = Vector3(11,0,10)+n*(9 if i%2==0 else 10)
		var span = 20 if i%2==0 else 18
		club.panel(edge+Vector3.UP*0.39,r,span,0.78,4)
		club.panel(edge+Vector3.UP*0.8,r,span,0.09,0,COLORS[i%2])
		for j in 4:
			var crowd = Sprite3D.new()
			crowd.texture = preload("res://art/crowd.png")
			crowd.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
			crowd.alpha_cut = SpriteBase3D.ALPHA_CUT_DISCARD
			crowd.pixel_size = 0.073
			crowd.rotation.y = i*PI/2
			crowd.position = edge+n*3+Vector3.UP*1.5+r*(j-1.5)*7
			add_child(crowd)
		for j in 24:
			var h = 1.1+absf(sin(j*39.1))*3.6
			club.panel(edge+n*6+r*(j-11.5)*1.25+Vector3.UP*h/2,r,1.2,h,1,Color("842ba0"))
		for j in 42:
			var sky = edge+n*10+r*(sin(j*17.16)*22)+Vector3.UP*(4+absf(cos(j*3.9))*14)
			club.panel(sky,r,0.08,0.08,0,COLORS[j%3])
		for side in [-1,1]:
			var post = edge+n*0.7+r*side*8.3
			for j in 5:
				club.block(post+Vector3.UP*(0.9+j*1.8),1.8,1.8,1.8,Color("dfb7ff"),6)
			club.panel(post-n*0.94+Vector3.UP*4.5,r,0.1,9,0,COLORS[i%2])
			var a = post-n*0.5+Vector3.UP*8.6
			var b = a-r*side*12+Vector3.UP*4.5
			club.quad(a,b,b+Vector3.UP*0.08,a+Vector3.UP*0.08,0,COLORS[(i+1)%2])
		club.panel(edge+n*0.5+Vector3.UP*8.9,r,17,0.24,0,COLORS[i%2])
	club.panel(Vector3(11,7,-8),Vector3.RIGHT,13,13,11)
	club.finish().reparent(self)
	var mesh = BoxMesh.new()
	mesh.size = Vector3(0.36,1,0.3)
	var material = StandardMaterial3D.new()
	material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	material.vertex_color_use_as_albedo = true
	mesh.material = material
	meters.transform_format = MultiMesh.TRANSFORM_3D
	meters.use_colors = true
	meters.mesh = mesh
	meters.instance_count = 28
	for j in meters.instance_count:
		meters.set_instance_color(j,COLORS[j%3])
	var bars = MultiMeshInstance3D.new()
	bars.multimesh = meters
	bars.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(bars)
	get_parent().add_child(ride)
	ride.build(club)
	shots = Shot.new(self)
	deck = Sprite3D.new()
	deck.texture = preload("res://art/bonus_speaker.png")
	deck.pixel_size = 0.016
	deck.billboard = BaseMaterial3D.BILLBOARD_FIXED_Y
	deck.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
	deck.alpha_cut = SpriteBase3D.ALPHA_CUT_DISCARD
	deck.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	deck.hide()
	add_child(deck)
	hide()

func reset(game):
	game.defense.clear_arena()
	hide()
	deck.hide()
	game.club.show()
	game.cam.environment = game.club.night
	boss = null
	home = null
	ride.reset()
	shots.clear()

func teleport(game,pos,yaw,pitch):
	var p = game.player
	p.pos = pos
	p.cancel_slide()
	p.ground = game.grid.floor_at(pos)
	p.yaw = yaw
	p.pitch = pitch
	p.velocity = Vector2.ZERO
	p.lift = 0
	p.vy = 0
	p.dance = 0
	p.kick = 0
	p.camera(game.cam)
	game.release_controls()
	game.interaction.scan(game)
	game.pool.reset()
	game.effects.reset()
	game.pickups.reset()
	game.bonuses.reset()
	for spark in game.sparks:
		spark[0].hide()
		spark[2] = 0
	game.audio.play("warp",0.85)

func enter(game):
	home = game.grid
	return_pos = game.player.pos
	return_yaw = game.player.yaw
	return_pitch = game.player.pitch
	game.grid = arena
	game.club.hide()
	game.cam.environment = null
	show()
	teleport(game,arena.start,0,0)
	arena.rebuild(arena.start)
	game.pool.spawn(Vector2(11,3.6),Enemy.BOSS,10)
	boss = game.pool.live.back()
	clock = 0
	phase = 0
	shield = 0
	pattern = 0
	next_attack = 1.4
	next_fan = 6
	next_cache = 0
	game.timer = 0

func hit(game,amount):
	if shield>0:
		return
	# Never skip a phase, even when several pellets arrive on one tick.
	var threshold = roundi(boss.max_hp*(2-phase)/3.0)
	boss.hurt(mini(amount,boss.hp-threshold))
	if boss.hp==threshold and phase<2:
		phase += 1
		shield = 1.1
		boss.windup = 0
		pattern = 0
		next_attack = shield
		next_fan = 0.35
		game.audio.play("warp",0.7)
		game.notice("PHASE %d   /   " % (phase+1)+PHASES[phase])

func deck_hit(origin,dir,slope,near):
	if not deck.visible:
		return INF
	var offset = Vector2(deck.position.x,deck.position.z)-Vector2(origin.x,origin.z)
	var distance = dir.dot(offset)
	if distance<=0 or distance>=near or absf(dir.cross(offset))>0.52:
		return INF
	if absf(origin.y+slope*distance-deck.position.y)>0.52:
		return INF
	return distance

func interrupt(game):
	boss.windup = 0
	next_attack = 2.35
	deck.hide()
	game.audio.play("vinyl",0.75)
	game.notice("DECK JAMMED   /   VOLLEY CANCELED")

func perform(dt,game):
	var p = game.player
	shield = maxf(0,shield-dt)
	boss.sprite.modulate = Color("958ade") if shield>0 else COLORS[phase].lerp(Color.WHITE,0.74)
	boss.phase += dt*(4.26+phase)
	if boss.windup>0:
		boss.windup -= dt
		if boss.windup<=0:
			deck.hide()
			var spread = phase if attack==Shot.VINYL else 0
			for i in range(-spread,spread+1):
				shots.launch(boss.pos,aim,attack,i*0.21)
			game.audio.play("note" if attack==Shot.NOTE else "vinyl")
			next_attack = [1.85,1.48,1.08][phase]
		return
	boss.pos.x = move_toward(boss.pos.x,11+sin(clock*(0.55+phase*0.19))*5.4,dt*(3.2+phase*1.5))
	next_attack -= dt
	if next_attack<=0:
		attack = Shot.NOTE if pattern%[3,4,4][phase]==0 else Shot.VINYL
		pattern += 1
		aim = p.pos
		boss.windup = 0.85-phase*0.1
		if phase==2 and attack==Shot.VINYL and pattern%4==3:
			boss.windup = 1.25
			deck.position = Vector3(boss.pos.x+(1.85 if boss.pos.x<11 else -1.85),1.25,boss.pos.y+0.35)
			deck.show()
		game.audio.play("hex",0.44)

func tick(dt,game,cap):
	if ride.state!=ride.OFF:
		if ride.tick(dt,game):
			game.grid = home
			teleport(game,return_pos,return_yaw,return_pitch)
			reset(game)
			return true
		return false
	clock += dt
	var beat = game.audio.beats()
	for i in meters.instance_count:
		var h = 1.8+1.45*sin(beat*PI+i*0.64)+phase*0.33
		var at = Vector3(11+(i-13.5)*0.5,h*0.5,0.58)
		meters.set_instance_transform(i,Transform3D(Basis.from_scale(Vector3(1,h,1)),at))
	if boss.hp<=0:
		deck.hide()
		shots.clear()
		ride.park(game)
		return false
	perform(dt,game)
	next_cache -= dt
	if next_cache<=0:
		for x in [4.0,18.0]:
			game.pickups.drop(Vector2(x,11),0)
		next_cache = 12
	next_fan -= dt
	# The DJ also occupies one slot in the global crowd budget.
	if phase>0 and next_fan<=0 and game.pool.live.size()<mini(cap,1+FAN_LIMIT[phase]):
		var pt = game.waves.spawner.next(arena,game.player,game.pool)
		if pt!=null:
			game.pool.spawn(pt,Enemy.FAN,10)
			next_fan = FAN_INTERVAL[phase]
	shots.tick(dt,game)
	return false
