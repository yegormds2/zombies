extends RefCounted

enum { JAGGER, DOUBLESHOT, FAST_RELOAD, AGILITY, WIDOW, FIRE_SLIDE }
const NAMES = ["JAGGER FANTA","DOUBLESHOT","FAST RELOAD","AGILITY","SPIDER WIDOW","FIRE SLIDE"]
const PRICE = [1500,2000,1000,1000,2500,2000]
const COLOR = [Color("ff587f"),Color("ffbf48"),Color("52efff"),Color("67ffb3"),Color("dc91ff"),Color("ff8249")]
const INFO = [
	"+100 CURRENT HP AND MAX HP / REGEN TO 200",
	"FIRE TWO SHOTS FOR THE PRICE OF ONE ROUND",
	"HALF RELOAD TIME FOR ALL GUNS",
	"+25% MOVE SPEED / ALSO WHILE AIMING",
	"CONTACT KILL / 4M WEB / SLOW 5S / COOLDOWN 25S",
	"LONG SLIDE / FIRE TRAIL / POINT-BLANK BLAST",
]
const WEB_RADIUS = 4.0
const WEB_DAMAGE = 20
const WEB_DURATION = 5.0
const COOLDOWN = 25.0
var owned = [false,false,false,false,false,false]
var remaining = 0.0

func buy(i,game):
	var bank = game.money
	if owned[i] or bank.points<PRICE[i]:
		game.audio.play("click")
		return
	bank.points -= PRICE[i]
	bank.spent += PRICE[i]
	owned[i] = true
	match i:
		JAGGER:
			game.player.max_hp += 100
			game.player.hp += 100
		DOUBLESHOT:
			game.weapon.shots = 2
		FAST_RELOAD:
			game.weapon.reload_factor = 0.5
			game.weapon.loading *= 0.5
		FIRE_SLIDE:
			game.player.fire_slide = true
		AGILITY:
			game.player.speed_factor = 1.25
	game.audio.play("buy")
	game.notice(NAMES[i]+"   /   ACTIVE")

# Resolve contact before movement, outside the pool's forward iteration.
func tick(dt,game):
	if not owned[WIDOW]:
		return
	remaining = maxf(0.0,remaining-dt)
	if remaining>0.00001 or game.player.hp<=0:
		return
	remaining = 0.0
	var victim = null
	var origin = game.player.pos
	var nearest = INF
	for enemy in game.pool.live:
		var offset = origin-enemy.pos
		var dist = offset.length()
		if not enemy.elite and enemy.role!=enemy.OCTOPUS and dist<nearest and enemy.can_touch(game,offset,dist):
			victim = enemy
			nearest = dist
	if victim==null:
		return
	remaining = COOLDOWN
	game.hit_enemy(victim,victim.hp)
	var crowd = game.pool.live
	for i in range(crowd.size()-1,-1,-1):
		var enemy = crowd[i]
		var offset = enemy.pos-origin
		var dist = offset.length()
		if absf(enemy.ground-game.player.ground)<3 and dist<=WEB_RADIUS and game.grid.wall(origin,offset.normalized(),dist)>=dist:
			enemy.web_time = WEB_DURATION
			game.hit_enemy(enemy,WEB_DAMAGE)
	game.notice("SPIDER WIDOW   /   WEB BURST")
	game.audio.play("hex",0.68)
