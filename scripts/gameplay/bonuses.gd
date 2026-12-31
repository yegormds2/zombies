extends RefCounted

enum { RUSH, SPEAKER }
const CHANCES = [0.007, 0.005]
const DURATIONS = [13.0, 15.0]
const NAMES = ["RABID RUNNER", "SUPER SPEAKER"]
const ART = [
	preload("res://art/bonus_rush.png"),
	preload("res://art/bonus_speaker.png"),
]
const WAVE_RANGE = 9.0
const WAVE_ANGLE = 0.64

class Drop:
	var sprite: Sprite3D
	var pos = Vector2.ZERO
	var ground = 0.0
	var age = 0.0
	var kind = 0

var drops: Array[Drop] = []
var rng = RandomNumberGenerator.new()
var dropped_wave = -1
var remaining = [0.0, 0.0]
var ally: Sprite3D
var ally_ground = 0.0
var ally_pos = Vector2.ZERO
var route: Array[Vector2] = []
var target
var repath = 0.0
var strike = 0.0
var shot = 0.0
var flash = 0.0

func make_sprite(world):
	var sprite = Sprite3D.new()
	sprite.billboard = BaseMaterial3D.BILLBOARD_FIXED_Y
	sprite.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
	sprite.alpha_cut = SpriteBase3D.ALPHA_CUT_DISCARD
	sprite.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	sprite.hide()
	world.add_child(sprite)
	return sprite

func _init(world):
	for i in 4:
		var item = Drop.new()
		item.sprite = make_sprite(world)
		drops.append(item)
	ally = make_sprite(world)
	ally.texture = ART[RUSH]
	ally.hframes = 3
	ally.pixel_size = 0.03

func reset():
	for item in drops:
		item.sprite.hide()
	remaining.fill(0.0)
	dropped_wave = -1
	ally.hide()
	target = null
	route.clear()
	repath = 0.0
	strike = 0.0
	shot = 0.0
	flash = 0.0

func speaker_active():
	return remaining[SPEAKER]>0

func roll_kind(roll, wave):
	var multiplier = 0.25 if wave>20 else 1.0
	if roll<CHANCES[RUSH]*multiplier:
		return RUSH
	if roll<(CHANCES[RUSH]+CHANCES[SPEAKER])*multiplier:
		return SPEAKER
	return -1

func on_kill(enemy,game):
	var wave = game.waves.wave
	if game.mode!="play" or game.grid.arena or wave<=0 or (wave==10 and not game.on_dust()) or wave==dropped_wave:
		return
	var kind = roll_kind(rng.randf(),wave)
	if kind>=0:
		dropped_wave = wave
		drop(kind,enemy.pos,enemy.ground-enemy.flight)

func drop(kind,pos,ground):
	var item = drops[0]
	for candidate in drops:
		if not candidate.sprite.visible:
			item = candidate
			break
		if candidate.age>item.age:
			item = candidate
	item.kind = kind
	item.pos = pos
	item.ground = ground
	item.age = 0.0
	item.sprite.hframes = 1
	item.sprite.texture = ART[kind]
	item.sprite.hframes = 3 if kind==RUSH else 1
	item.sprite.frame = 0
	item.sprite.pixel_size = 0.019
	item.sprite.position = Vector3(pos.x,ground+0.84,pos.y)
	item.sprite.show()

func activate(item,game):
	var kind = item.kind
	item.sprite.hide()
	remaining[kind] = DURATIONS[kind]
	game.audio.play("supply")
	game.notice(NAMES[kind]+"   /   ACTIVE")
	if kind==RUSH:
		ally_pos = item.pos
		ally_ground = item.ground
		repath = 0
		strike = 0
		ally.position = Vector3(ally_pos.x,ally_ground+0.96,ally_pos.y)
		ally.show()
	else:
		shot = 0
		game.weapon.cancel_aim()

func update(dt,game):
	if game.grid.arena or (game.waves.wave==10 and not game.on_dust()) or game.player.hp<=0:
		return
	for i in remaining.size():
		remaining[i] = maxf(0.0,remaining[i]-dt)
	shot = maxf(0.0,shot-dt)
	flash = maxf(0.0,flash-dt)
	var player = game.player
	for item in drops:
		if not item.sprite.visible:
			continue
		item.age += dt
		if item.age>=25.0:
			item.sprite.hide()
			continue
		item.sprite.position.y = item.ground+0.85+0.17*sin(item.age*7)
		item.sprite.modulate = Color.WHITE.lerp(Color("9bfaff"),0.5+0.5*sin(item.age*8))
		var offset = item.pos-player.pos
		var dist = offset.length()
		if remaining[item.kind]<=0 and dist<=1.2 and absf(player.ground-item.ground)<0.75:
			if game.grid.wall(player.pos,offset.normalized(),dist)>=dist:
				activate(item,game)
	if remaining[RUSH]>0:
		update_ally(dt,game)
	elif ally.visible:
		ally.hide()
		target = null
		route.clear()

func clear_path(grid,origin,dest,radius):
	var delta = dest-origin
	var axis = delta.normalized()
	var edge = axis.orthogonal()*radius
	var dist = delta.length()
	return grid.wall(origin+edge,axis,dist)>=dist and grid.wall(origin-edge,axis,dist)>=dist

func find_route(game):
	route.clear()
	target = null
	# Search once for the nearest reachable enemy, using the same open
	# thresholds and stairs as the player and the crowd.
	var goals = {}
	for enemy in game.pool.live:
		if not enemy.elite and enemy.role!=enemy.BOSS and enemy.flight<1.45:
			goals[game.grid.node_at(enemy.pos,enemy.ground)] = enemy
	if goals.is_empty():
		return
	var start = game.grid.node_at(ally_pos,ally_ground)
	var frontier = [start]
	var prev = {start:start}
	var index = 0
	while index<frontier.size():
		var tile = frontier[index]
		index += 1
		if goals.has(tile):
			target = goals[tile]
			while tile!=start:
				route.push_front(game.grid.center(tile))
				tile = prev[tile]
			return
		for next in game.grid.links.get(tile,[]):
			if not prev.has(next):
				prev[next] = tile
				frontier.append(next)

func update_ally(dt,game):
	strike = maxf(0.0,strike-dt)
	repath -= dt
	if repath<=0:
		find_route(game)
		repath = 0.34
	var moving = false
	if target!=null and game.pool.live.has(target):
		var grid = game.grid
		var offset = target.pos-ally_pos
		var direct = absf(target.ground-ally_ground)<3 and clear_path(grid,ally_pos,target.pos,0.19)
		if strike<=0 and direct and offset.length_squared()<0.81 and target.flight<1.45:
			target.hurt(target.hp)
			game.eliminate(target,false,false)
			game.audio.play("4",0.55)
			strike = 0.20
			repath = 0
		elif not route.is_empty() or direct:
			var dest = target.pos if direct else route[0]
			var delta = (dest-ally_pos).limit_length(8.0*dt)
			var next = grid.slide(ally_pos,delta,0.20,ally_ground)
			ally_ground = grid.standing_floor(next,ally_ground)
			moving = next!=ally_pos
			ally_pos = next
			if not direct and next.distance_squared_to(dest)<0.012:
				route.pop_front()
	ally.position = Vector3(ally_pos.x,ally_ground+0.96+0.05*sin(game.runtime*27),ally_pos.y)
	ally.frame = 2 if strike>0 else (int(game.runtime*15)%2 if moving else 0)

func fire(game,visual_only=false):
	if not speaker_active() or shot>0 or game.grid.arena or (game.waves.wave==10 and not game.on_dust()):
		return
	shot = 0.70
	flash = 0.46
	game.audio.play("bass_blast",1.12)
	var p = game.player
	var forward = game.cam.get_camera_transform().basis.z * -1
	for enemy in game.pool.live.duplicate():
		var offset = enemy.pos-p.pos
		var dist = offset.length()
		var height = enemy.ground+enemy.height*0.55-game.cam.position.y
		var ray = Vector3(offset.x,height,offset.y)
		if ray.length_squared()>WAVE_RANGE*WAVE_RANGE or enemy.elite or enemy.role==enemy.BOSS:
			continue
		if dist>0.5 and ray.normalized().dot(forward)<WAVE_ANGLE:
			continue
		var axis = offset.normalized()
		if game.grid.wall(p.pos,axis,dist,game.cam.position.y,height/maxf(0.001,dist))<dist:
			continue
		if visual_only:
			enemy.flash = 0.09
			continue
		enemy.knockback = (axis if dist>0.001 else p.forward())*18
		enemy.hurt(enemy.hp)
		game.eliminate(enemy,false,false)

func shake(cam):
	if flash>0:
		var strength = flash/0.46
		cam.rotate_object_local(Vector3.BACK,0.035*sin(flash*101)*strength)
		cam.rotate_object_local(Vector3.RIGHT,0.025*cos(flash*82)*strength)
