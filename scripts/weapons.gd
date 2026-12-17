extends RefCounted

const NAMES = ["LUX / PISTOL","TIDAL / SHOTGUN","STATIC / SMG","ORBIT / RIFLE","SHARD / BLADE"]
const CAP = [12,6,32,20,0]
const MAX_LEVEL = 3
const SPARE_MAGS = 6
const STOCK_COLORS = [Color("4ffaff"), Color("ffad39"), Color("ff3185"), Color("afff52"), Color("4ffaff")]
const MOD_COLORS = [Color("b883ff"), Color("ff6550"), Color("a0ffe5")]
const DAMAGE = [35,19,22,62,82]
const SPREAD = [0.008,0.099,0.031,0.003,0.0]
const DELAY = [0.235,0.78,0.083,0.172,0.49]
const LOAD = [1.16,1.93,1.44,1.68,0.0]
const KICK = [0.042,0.092,0.024,0.055,0.012]
const BASE_FOV = 72.0
const ZOOM = [1.35,1.22,1.45,2.15,1.0]
const AIM_TIME = [0.15,0.20,0.16,0.22,0.16]
const AIM_SPREAD = [0.32,0.60,0.48,0.18,1.0]
const STARTING_GRENADES = 2
const GRENADE_CAP = 4
const BLAST_MOD_CHANCE = 0.15
var aim_held = false
var aim_progress = 0.0
var aim = 0.0
var slot = 0
var owned = [true,false,false,false,true]
var mags = CAP.duplicate()
var reserve = [72,36,192,100,0]
var grenades = STARTING_GRENADES
var level = [0,0,0,0,0]
var blast_mod = [false,false,false,false,false]
var cooldown = 0.0
var shots = 1
var reload_factor = 1.0
var loading = 0.0
var swap = 0.0
var blast = 0.0
var hit = 0.0
var crit = false

func cancel_aim():
	aim_held = false
	aim_progress = 0
	aim = 0

func zoom():
	return lerpf(1.0,ZOOM[slot],aim)

func field_of_view():
	if aim==0:
		return BASE_FOV
	return rad_to_deg(2.0*atan(tan(deg_to_rad(BASE_FOV*0.5))/zoom()))

func spread_for(player):
	var spread = SPREAD[slot]*(1.0+0.42*player.motion)
	if player.eye < 1.05:
		spread *= 0.68
	return spread*lerpf(1.0,AIM_SPREAD[slot],aim)

func select(i):
	if owned[i] and slot != i:
		aim_progress = 0
		aim = 0
		slot = i
		loading = 0
		swap = 0.24
		blast = 0

func cycle(step):
	var i = (slot+step+5)%5
	while not owned[i]:
		i = (i+step+5)%5
	select(i)

func mag_limit(i,extra_levels=0):
	return roundi(CAP[i]*(1.0+0.5*(level[i]+extra_levels)))

func reserve_limit(i,extra_levels=0):
	return mag_limit(i,extra_levels)*SPARE_MAGS

func upgrade():
	# Fill the new space only, preserving any rounds already spent.
	var old_mag = mag_limit(slot)
	var old_reserve = reserve_limit(slot)
	level[slot] += 1
	mags[slot] += mag_limit(slot)-old_mag
	reserve[slot] += reserve_limit(slot)-old_reserve

func ammo_target():
	# Favor the equipped slot, then the lowest fraction of spare magazines.
	if reserve[slot]<reserve_limit(slot):
		return slot
	var best = -1
	var lowest = 1.0
	for i in 4:
		if owned[i]:
			var ratio = float(reserve[i])/reserve_limit(i)
			if ratio<lowest:
				lowest = ratio
				best = i
	return best

func collect_ammo(i):
	var amount = mini(mag_limit(i),reserve_limit(i)-reserve[i])
	reserve[i] += amount
	return amount

func reload_duration():
	return LOAD[slot]*reload_factor

func refill(audio):
	if loading <= 0 and reserve[slot] > 0 and mags[slot] < mag_limit(slot):
		loading = reload_duration()
		audio.play("load")

func tick(dt,audio):
	cooldown -= dt
	swap = maxf(0,swap-dt)
	blast = maxf(0,blast-dt)
	hit -= dt
	var aiming = aim_held and slot!=4 and loading<=0 and swap<=0
	aim_progress = move_toward(aim_progress,1.0 if aiming else 0.0,dt/(AIM_TIME[slot] if aiming else 0.13))
	aim = smoothstep(0.0,1.0,aim_progress)
	if loading > 0:
		loading -= dt
		if loading <= 0:
			var n = mini(mag_limit(slot)-mags[slot],reserve[slot])
			mags[slot] += n
			reserve[slot] -= n
			audio.play("click")

func accent():
	return STOCK_COLORS[slot] if level[slot]==0 else MOD_COLORS[level[slot]-1]

func shot_sound():
	return str(slot) if level[slot]==0 else "mod_%d_%d" % [slot,level[slot]]

func fire(game):
	if cooldown > 0 or loading > 0 or swap > 0:
		return
	if slot != 4 and mags[slot] == 0:
		refill(game.audio)
		if loading == 0:
			game.audio.play("click")
			cooldown = 0.32
			game.notice("EMPTY   /   5  BLADE")
		return
	# DoubleShot multiplies traces only. Charge once per firing cycle.
	if slot != 4:
		mags[slot] -= 1
	cooldown = DELAY[slot]
	blast = 0.19 if slot == 4 else 0.1
	game.audio.play(shot_sound())
	var p = game.player
	crit = false
	var spread = spread_for(p)
	var pellets = 1 if slot==4 else shots*(8 if slot==1 else 1)
	for pellet in pellets:
		var dir = p.forward().rotated(randf_range(-spread,spread))
		var slope = tan(clampf(p.pitch+p.kick+randf_range(-spread,spread),-1.54,1.54))
		trace(game,dir,slope)
	p.kick += KICK[slot]*lerpf(1.0,0.65,aim)

func throw_grenade(game):
	if grenades == 0:
		game.notice("NO GRENADES   /   BUY AT AMMO")
		game.audio.play("click")
		return
	var p = game.player
	var forward = p.forward()*cos(p.pitch)*9.0
	var velocity = Vector3(forward.x,3.0+sin(p.pitch)*7.0,forward.y)
	if game.effects.launch_grenade(game.cam.position,velocity):
		grenades -= 1
		game.audio.play("4",0.45)

func trace(game,dir,slope):
	var pos = game.player.pos
	var near = game.grid.wall(pos,dir,2.05 if slot == 4 else 42.0,game.cam.position.y,slope)
	var target = null
	var head = false
	for e in game.pool.live:
		var diff = e.pos-pos
		var t = dir.dot(diff)
		if t <= 0 or t >= near:
			continue
		var h = game.cam.position.y+slope*t-e.ground
		var top = h > e.height*0.77
		var width = e.radius*(0.74 if top else 1.0)
		if slot == 4:
			width += 0.37
		if absf(dir.cross(diff)) <= width and h >= 0 and h <= e.height:
			near = t
			target = e
			head = top
	if slot!=4 and game.grid.arena and not game.grid.lunar:
		var deck_distance = game.stage.deck_hit(game.cam.position,dir,slope,near)
		if deck_distance<near:
			var impact = Vector3(pos.x+dir.x*deck_distance,game.cam.position.y+slope*deck_distance,pos.y+dir.y*deck_distance)
			game.effects.shot(game.ui.muzzle(),impact,slot,accent())
			hit = 0.14
			game.stage.interrupt(game)
			return
	if slot!=4:
		var impact = Vector3(pos.x+dir.x*near,game.cam.position.y+slope*near,pos.y+dir.y*near)
		game.effects.shot(game.ui.muzzle(),impact,slot,accent())
	if target != null:
		hit = 0.14
		crit = crit or head
		var killed = game.hit_enemy(target,int(DAMAGE[slot]*(1+level[slot]*0.46)*(2 if head else 1)),head)
		if killed and blast_mod[slot] and randf()<BLAST_MOD_CHANCE:
			var origin = Vector3(target.pos.x,target.ground+target.height*0.5,target.pos.y)
			game.effects.corpse_blast(origin,game)
