extends RefCounted

const Spawner = preload("res://scripts/maps/club_nova/enemies/spawn.gd")
const ANNOUNCEMENTS = {
	5:["WEB RUSH","intro_spiders"],
	8:["HEX CHOIR","intro_mages"],
	10:["DEAD AIR","intro_boss"],
	11:["DRAGON TIME","intro_dragons"],
	15:["ENTER THE MATRIX","intro_matrix"],
	20:["TIME TO LAUNCH","intro_launch"],
	80:["HEX ENCORE","intro_mages"],
}
const BREAK = 9.0
const BANNER_DELAY = 0.18
const CACHE_POS = Vector2(38.5,16.5)
const ENCORE_EVENTS = ["FLANK ATTACK","ARMORED CHOIR","SPIDER ESCORT"]
var raid = preload("res://scripts/maps/club_nova/bosses/octopus/pool_raid.gd").new()
var cache: Sprite3D
var spawner = Spawner.new()
var wave = 0
var pending = 0
var active_goal = 0
var rest = 4.0
var delay = 0.0
var elapsed = 0.0

func setup_cache(world):
	cache = Sprite3D.new()
	cache.texture = preload("res://art/supply.png")
	cache.pixel_size = 0.038
	cache.billboard = BaseMaterial3D.BILLBOARD_FIXED_Y
	cache.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
	cache.alpha_cut = SpriteBase3D.ALPHA_CUT_DISCARD
	cache.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	cache.hide()
	world.add_child(cache)

func update_cache(game):
	if not cache.visible:
		return
	cache.position.y = 0.85+0.12*sin(elapsed*6)
	var offset = CACHE_POS-game.player.pos
	var distance = offset.length()
	if distance>1.2 or game.player.hp<=0:
		return
	if game.grid.wall(game.player.pos,offset.normalized(),distance)<distance:
		return
	cache.hide()
	var slot = game.weapon.ammo_target()
	if slot>=0:
		game.weapon.collect_ammo(slot)
		game.weapon.collect_ammo(slot)
	game.money.points += 250
	game.audio.play("supply")
	game.notice("COURTYARD CACHE   +$250")

func encounter():
	if wave>=13 and wave!=80 and wave%3==1:
		return floori((wave-13)/3.0)%ENCORE_EVENTS.size()
	return -1

func count_for(round_no):
	if round_no in [10,15,20]:
		return 0
	if round_no>=31:
		return 155+3*(round_no-31)
	return 5+3*round_no

func ingress():
	var index = count_for(wave)-pending
	if wave==3 and index<3:
		return 2 if index==0 else 1
	if (wave==6 and index<6) or (encounter()==0 and index<12):
		return -1 if index%2==0 else 1
	return 0

func species(roll):
	if wave>20 and wave!=80 and roll>=0.76:
		return preload("res://scripts/maps/club_nova/enemies/enemy.gd").BLASTER+mini(2,int((roll-0.76)/0.08))
	if wave==11:
		return 7
	if wave==5:
		return 4
	if wave in [8,80]:
		return 3
	var index = count_for(wave)-pending
	if wave==3 and index<3:
		return 2 if index==0 else 1
	if wave==6 and index<6:
		return 1 if index%2==1 else 0
	if index<12:
		match encounter():
			0: return 1 if index%3!=0 else 0
			1: return 2 if index%2==0 else 3
			2: return 4 if index%2==0 else 1
	var first_dragon = 12 if encounter()>=0 else 2
	if wave>11 and (index==first_dragon or (index>first_dragon and roll>=0.55 and roll<0.68)):
		return 7
	if wave>8 and (index==0 or roll<0.13):
		return 3
	if wave>5 and (index==1 or (roll>=0.13 and roll<0.29)):
		return 4
	if wave>=3 and roll>=0.29 and roll<0.29+minf(0.22,wave*0.038):
		return 2
	return 1 if wave>=2 and roll>0.73 else 0

func complete(game):
	rest = BREAK
	cache.hide()
	game.wave_transition()
	var cash = game.money.reward_wave(wave)
	var bonus = {10:2000,15:5000,20:10000}.get(wave,0)
	game.money.points += bonus
	if bonus>0:
		game.notice("WAVE CLEAR +$%d   /   BOSS BONUS +$%d" % [cash,bonus])
	else:
		game.notice("FLOOR CLEAR    +$%d" % cash)

func update(dt,game,cap):
	if rest > 0:
		var previous_rest = rest
		rest -= dt
		if rest > 0:
			var upcoming = wave+1
			if ANNOUNCEMENTS.has(upcoming) and previous_rest>=BREAK-BANNER_DELAY and rest<BREAK-BANNER_DELAY:
				game.audio.play_banner(ANNOUNCEMENTS[upcoming][1])
			return
		rest = 0
		wave += 1
		elapsed = 0
		pending = count_for(wave)
		active_goal = 0
		delay = 0
		game.wave_transition()
		if wave==10:
			game.stage.enter(game)
			return
		if wave==20:
			game.moon.enter(game)
			return
		if wave==15:
			game.matrix.enter(game)
			return
		var arrivals = raid.count_for(wave)
		if arrivals>0:
			raid.begin(game,arrivals)
			return
		match wave:
			3: game.notice("BOUNCER AT THE FRONT   /   RUNNERS FLANK")
			6: game.notice("TWO-SIDED ATTACK")
			7:
				cache.position = game.grid.at(CACHE_POS,0.85)
				cache.show()
				game.notice("COURTYARD CACHE   /   OPTIONAL")
			_:
				var event = encounter()
				if event>=0:
					game.notice(ENCORE_EVENTS[event])
				elif not ANNOUNCEMENTS.has(wave):
					game.notice("WAVE  %02d" % wave)
	else:
		elapsed += dt
	if wave==10:
		if game.stage.tick(dt,game,cap):
			complete(game)
		return
	if wave==20:
		if game.moon.tick(dt,game,cap):
			raid.enabled = true
			complete(game)
			game.menu("encore")
		return
	if wave==15:
		if game.matrix.tick(dt,game):
			complete(game)
		return
	raid.update(dt,game,wave)
	if is_instance_valid(raid.root) and not raid.deployed:
		return
	update_cache(game)
	if pending == 0:
		if game.pool.live.is_empty():
			complete(game)
		return
	var limit = mini(cap,game.pool.MAX_ACTIVE)
	# Keep the two introductory ranged encounters manageable.
	if wave==8:
		limit = mini(limit,6)
	elif wave==11:
		limit = mini(limit,9)
	# Pace the opening group. In waves with a reserve, replace every casualty
	# on the next physics tick, independently of the opening spawn timer.
	if count_for(wave)<=limit:
		active_goal = game.pool.live.size()
	active_goal = mini(active_goal,limit)
	delay -= dt
	if delay<=0 and active_goal<limit:
		active_goal += 1
		delay = maxf(0.22,1.04-wave*0.074)
	while pending>0 and game.pool.live.size()<active_goal:
		var pt = spawner.next(game.grid,game.player,game.pool,ingress())
		if pt==null or not game.pool.spawn(pt,species(randf()),wave,game.grid.elevation(pt.y)):
			return
		pending -= 1
