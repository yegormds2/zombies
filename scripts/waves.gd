extends RefCounted

const Spawner = preload("res://scripts/spawn.gd")
const ANNOUNCEMENTS = {
	5:["WEB RUSH","intro_spiders"],
	8:["HEX CHOIR","intro_mages"],
	10:["DEAD AIR","intro_boss"],
	80:["HEX ENCORE","intro_mages"],
}
const BREAK = 9.0
const BANNER_DELAY = 0.18
var spawner = Spawner.new()
var wave = 0
var pending = 0
var rest = 4.0
var delay = 0.0
var elapsed = 0.0

func species(roll):
	if wave==5:
		return 4
	if wave in [8,80]:
		return 3
	if wave>8 and (pending==5+wave*3 or roll<0.13):
		return 3
	if wave>5 and (pending==4+wave*3 or (roll>=0.13 and roll<0.29)):
		return 4
	if wave>=3 and roll>=0.29 and roll<0.29+minf(0.22,wave*0.038):
		return 2
	return 1 if wave>=2 and roll>0.73 else 0

func complete(game):
	rest = BREAK
	game.wave_transition()
	var cash = game.money.reward_wave(wave)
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
		pending = 0 if wave==10 else 5+wave*3
		delay = 0
		game.wave_transition()
		if wave==10:
			game.stage.enter(game)
			return
		if not ANNOUNCEMENTS.has(wave):
			game.notice("WAVE  %02d" % wave)
	else:
		elapsed += dt
	if wave==10:
		if game.stage.tick(dt,game,cap):
			complete(game)
		return
	if pending == 0:
		if game.pool.live.is_empty():
			complete(game)
		return
	# Stagger the all-mage chorus so the room is never filled with volleys.
	var limit = mini(cap,6) if wave in [8,80] else cap
	delay -= dt
	if delay > 0 or game.pool.live.size() >= limit:
		return
	var pt = spawner.next(game.grid,game.player,game.pool)
	if pt == null:
		delay = 0.15
		return
	game.pool.spawn(pt,species(randf()),wave,game.grid.elevation(pt.y))
	pending -= 1
	delay = maxf(0.22,1.04-wave*0.074)
