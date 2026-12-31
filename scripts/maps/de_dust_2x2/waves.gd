extends RefCounted

const Roster = preload("res://scripts/maps/de_dust_2x2/enemies/roster.gd")
# Each card pairs a wave title with the enemy and a short counterplay tip.
const ANNOUNCEMENTS = {
	1:[Roster.MUMIYA,"SANDS AWAKEN","STAY OUT OF AXE RANGE"],
	2:[Roster.TERRORIST,"NUNCHAKU RUSH","TAKE HIM OUT AT RANGE"],
	3:[Roster.STEROIDOS,"HEAVY HITTER","BACK UP AND AIM FOR THE HEAD"],
	5:[Roster.SCORPION,"VENOM STRIKE","JUMP THE STING  /  WARDEN AHEAD"],
	8:[Roster.DESERT_MAGE,"DESERT HEX","SIDESTEP THE FIREBALLS"],
	11:[Roster.DRONE,"SHOCK SQUAD","LOOK UP AND DODGE BLUE ORBS"]
}
const WARDEN_ALERT = [Roster.WARDEN,"WARDEN ALERT","HE SPEEDS UP AT HALF HEALTH"]

var spawner = preload("res://scripts/maps/club_nova/enemies/spawn.gd").new()
var warden = preload("res://scripts/maps/de_dust_2x2/bosses/warden.gd").new()
var wave = 0
var rest = 4.0
var pending = 0
var delay = 0.0
var cache

func briefing(upcoming):
	return ANNOUNCEMENTS.get(upcoming,WARDEN_ALERT if upcoming%5==0 else [])

func update(dt,game,cap):
	if rest>0:
		rest = maxf(0,rest-dt)
		if rest>0: return
		wave += 1
		pending = 5+wave*3
		delay = 0
		game.wave_transition()
		game.notice("WARDEN INBOUND  /  KEEP MOVING" if wave%5==0 else "WAVE  %02d" % wave)
	warden.tick(game)
	var pool = game.pool
	if pending==0:
		if pool.live.is_empty():
			rest = 9.0
			game.wave_transition()
			game.notice("SECTOR CLEAR  /  +$%d" % game.money.reward_wave(wave))
		return
	delay -= dt
	if delay>0 or pool.live.size()>=mini(cap,pool.MAX_ACTIVE): return
	var index = 5+wave*3-pending
	var point = spawner.next(game.grid,game.player,pool,1 if index%2 else -1)
	if point==null: return
	var kind = Roster.pick(wave,index)
	if pool.spawn(point,kind,wave,game.grid.floor_at(point)):
		var enemy = pool.live.back()
		if kind==Roster.WARDEN:
			warden.enter(enemy,wave,pool.health_percent)
		pending -= 1
		delay = maxf(0.18,0.94-wave*0.075)
