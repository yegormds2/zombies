extends RefCounted

const ITEMS = {"S":"TIDAL  /  SHOTGUN","T":"STATIC  /  SMG","R":"ORBIT  /  RIFLE","U":"UPGRADE","H":"ARMOR","M":"AMMO","Q":"AMMO",
	"A":"SERVICE","D":"SERVICE","B":"STORAGE","G":"POWER ROOM","E":"BAR","F":"COURTYARD","X":"BLAST MOD / 15% ON KILL",
	"V":"2F VIP","L":"3F POOL"}
const WEAPON_UPGRADE_PRICES = [2000,5000,10000]
const PRICES = {"S":850,"T":620,"R":1300,"U":WEAPON_UPGRADE_PRICES[0],"H":250,"M":180,"Q":180,"A":420,"D":420,"B":300,"G":450,"E":500,"F":680,"X":1250,
	"V":450,"L":700}
const ARMOR_UPGRADES = [700,1200]
const SLOTS = {"S":1,"T":2,"R":3}
const AMMO_STATIONS = ["M","Q"]
const GRENADE = "GRENADE"
const GRENADE_PRICE = 90
const GRENADE_STOCK = 2
var grenade_wave = -1
var grenades_bought = 0
# Clubgoer, runner, bouncer, mage, spider, fan, DJ. Keep the original
# scoring scale so existing local records are still comparable.
const KILL_CASH = [25,30,50,45,20,10,750]
const KILL_SCORE = [100,125,190,170,85,120,2500]
const HEAD_CASH = 10
var points = 250
var score = 0
var kills = 0
var heads = 0
var spent = 0

func reward_kill(kind,head):
	kills += 1
	points += KILL_CASH[kind]
	score += KILL_SCORE[kind]
	if head:
		heads += 1
		points += HEAD_CASH
		score += 45

func reward_wave(wave):
	var cash = 30+wave*5
	points += cash
	score += 75+wave*15
	return cash

func cost(code,w,p,repair=false):
	if code==GRENADE:
		return GRENADE_PRICE
	if code=="U":
		return WEAPON_UPGRADE_PRICES[mini(w.level[w.slot],WEAPON_UPGRADE_PRICES.size()-1)]
	if code=="H":
		if repair:
			return (p.armor_max()-p.armor)*2
		if p.armor_level>0 and p.armor_level<=ARMOR_UPGRADES.size():
			return ARMOR_UPGRADES[p.armor_level-1]
	return PRICES[code]

func blocked(code,w,p,repair=false):
	if code==GRENADE and w.grenades>=w.GRENADE_CAP:
		return "GRENADES FULL"
	if code == "U" and w.level[w.slot] >= w.MAX_LEVEL:
		return "MAX LEVEL"
	if code == "X" and w.blast_mod[w.slot]:
		return "INSTALLED"
	if code=="H":
		if repair:
			if p.armor_level==0:
				return "BUY ARMOR FIRST"
			if p.armor>=p.armor_max():
				return "ARMOR FULL"
		elif p.armor_level>=p.ARMOR_CAP.size()-1:
			return "MAX LEVEL"
	if code in AMMO_STATIONS and (w.slot == 4 or w.reserve[w.slot] >= w.reserve_limit(w.slot)):
		return "NO AMMO NEEDED"
	if SLOTS.has(code) and w.owned[SLOTS[code]]:
		return "OWNED"
	return ""

func label(code,w,p,repair=false):
	if code==GRENADE:
		return GRENADE
	if code=="U" and w.level[w.slot]<w.MAX_LEVEL:
		var upgrade = "MOD L%d  +46%% DMG" % (w.level[w.slot]+1)
		if w.slot!=4:
			upgrade += "  MAG %d  RESERVE %d" % [w.mag_limit(w.slot,1),w.reserve_limit(w.slot,1)]
		return upgrade
	if code!="H":
		return ITEMS[code]
	if repair:
		return "REPAIR ARMOR"
	if p.armor_level>=p.ARMOR_CAP.size()-1:
		return "ARMOR"
	var next = p.armor_level+1
	return ("BUY" if next==1 else "UPGRADE")+" ARMOR L%d / %d" % [next,p.ARMOR_CAP[next]]

func grenade_issue(w,wave):
	if grenade_wave==wave and grenades_bought>=GRENADE_STOCK:
		return "GRENADE STOCK NEXT WAVE"
	return blocked(GRENADE,w,null)

func purchase(code,game,secondary=false):
	if secondary:
		if code in AMMO_STATIONS:
			code = GRENADE
		elif code!="H":
			return
	var repair = secondary and code=="H"
	var w = game.weapon
	var issue = grenade_issue(w,game.waves.wave) if code==GRENADE else blocked(code,w,game.player,repair)
	if issue != "":
		game.notice(issue)
		return
	var price = cost(code,w,game.player,repair)
	var item = label(code,w,game.player,repair)
	if points < price:
		game.notice("NEED  %d  MORE" % (price-points))
		game.audio.play("click")
		return
	points -= price
	spent += price
	if code==GRENADE:
		w.grenades += 1
		if grenade_wave!=game.waves.wave:
			grenade_wave = game.waves.wave
			grenades_bought = 0
		grenades_bought += 1
	elif game.grid.GATES.contains(code):
		game.grid.unlock(code)
		game.grid.rebuild(game.player.pos)
		game.club.open(code)
	elif SLOTS.has(code):
		var i = SLOTS[code]
		w.owned[i] = true
		w.select(i)
	elif code == "H":
		if not repair:
			game.player.armor_level += 1
		game.player.armor = game.player.armor_max()
		game.player.absorbed = 0
	elif code == "U":
		w.upgrade()
	elif code == "X":
		w.blast_mod[w.slot] = true
	else:
		w.reserve[w.slot] = w.reserve_limit(w.slot)
	game.audio.play("buy")
	game.notice(item+"    -"+str(price))
