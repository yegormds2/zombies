extends Node2D

const ClubNova = preload("res://scripts/maps/club_nova/map.gd")
const Dust = preload("res://scripts/maps/de_dust_2x2/map.gd")
const Difficulty = preload("res://scripts/core/difficulty.gd")
const BADGES = preload("res://art/perk_icons.png")
const TYPE = preload("res://art/type.png")
const DUSK = preload("res://art/dusk.png")
const LOGO = preload("res://art/logo.png")
const WEAPON_TEXTURES = [
	preload("res://art/weapons/pistol.png"),
	preload("res://art/weapons/shotgun.png"),
	preload("res://art/weapons/smg.png"),
	preload("res://art/weapons/rifle.png"),
	preload("res://art/weapons/blade.png"),
]
const MOD_TEXTURES = [
	preload("res://art/weapons/pistol_mod.png"),
	preload("res://art/weapons/shotgun_mod.png"),
	preload("res://art/weapons/smg_mod.png"),
	preload("res://art/weapons/rifle_mod.png"),
	preload("res://art/weapons/blade_mod.png"),
]
const ICE = Color("4ffaff")
const ROSE = Color("ff3185")
const SUN = Color("ffbe55")
const PAPER = Color("fff5ef")
const DIM = Color("af98d7")
const INK = Color("0b071e")
const GLASS = Color("0b071edc")
const LEVEL_COLORS = [Color("80ff87"),SUN,Color("ff505e")]
const TAGLINES = ["ENJOY THE PARTY","FEEL THE PRESSURE","WELCOME TO HELL"]
var MENUS = {
	"maps":[ClubNova.TITLE,Dust.TITLE,"BACK"],
	"difficulty":Difficulty.NAMES+["BACK"],
	"main":["PLAY","PROFILE","HOW TO PLAY","SETTINGS","RECORDS","BENCHMARK","ENEMIES","MUSIC","QUIT"],
	"confirm":["YES","NO"],
	"pause":["RESUME","SETTINGS","HOW TO PLAY","RESTART","MAIN MENU"],
	"over":["RETRY","MAIN MENU"],
	"encore":["KEEP PLAYING","EXIT RUN"],"cleared":["RETRY","MAIN MENU"],
	"stats":["BACK"],"results":["BACK"],"guide":["BACK"]
}
var game
var showtime = ClubNova.Show.new()
var profile = preload("res://scripts/ui/profile_menu.gd").new()
var index = 0
var music = preload("res://scripts/ui/music.gd").new()
var gallery = preload("res://scripts/ui/gallery.gd").new()

func _ready():
	var night = Sprite2D.new()
	night.centered = false
	night.show_behind_parent = true
	night.texture = preload("res://art/skyline.png")
	night.material = ShaderMaterial.new()
	night.material.shader = preload("res://scripts/ui/night.gdshader")
	night.material.set_shader_parameter("palms",preload("res://art/palms.png"))
	night.name = "Night"
	add_child(night)
	profile.setup(self)

func box(x,y,w,h,c):
	draw_rect(Rect2(x,y,w,h),c)

func text(x,y,value,c=PAPER,s=1):
	var cursor = x
	for i in value.length():
		var n = value.unicode_at(i)-32
		if n>0 and n<96:
			draw_texture_rect_region(TYPE,Rect2(cursor,y,6*s,8*s),Rect2(n%16*6,floori(n/16.0)*8,6,8),c)
		cursor += 6*s

func center(y,value,c=PAPER,s=1):
	text(240-value.length()*3*s,y,value,c,s)

func count():
	if game.mode=="music":
		return music.BACK+1
	if game.mode=="enemies":
		return gallery.size()+2
	if game.mode=="profile":
		return profile.BACK+1
	if game.mode=="defense":
		return game.defense.NAMES.size()+1
	if game.mode=="perks":
		return game.perks.NAMES.size()+1
	if game.mode=="settings":
		return game.settings.TITLES.size()+1
	return MENUS.get(game.mode,[]).size()

func bounds(i):
	match game.mode:
		"music": return music.bounds(i)
		"enemies": return gallery.bounds(i)
		"confirm": return Rect2(147+96*i,147,90,23)
		"profile": return profile.bounds(i)
		"maps":
			return Rect2(108,55+i*52,264,45) if i<2 else Rect2(158,220,164,18)
		"perks","defense":
			if i==count()-1:
				return Rect2(334,229,80,17)
			if game.mode=="defense":
				return Rect2(66,49+i*58,348,52)
			return Rect2(66,44+i*30,348,28)
		"difficulty":
			if i==count()-1:
				return Rect2(158,220,164,18)
			return Rect2(108,61+i*49,264,42)
		"main": return Rect2(22,116+14*i,154,13)
		"pause": return Rect2(158,93+22*i,164,18)
		"over","encore","cleared": return Rect2(158,184+22*i,164,18)
		"settings": return Rect2(95,37+13*i,290,12)
	return Rect2(158,220,164,18)

func pointer(screen_position,click,dir):
	var point = to_local(screen_position)
	if game.mode=="profile" and profile.name_field.visible:
		if not click or bounds(profile.NAME).has_point(point):
			return
		profile.finish_edit(true)
		queue_redraw()
	for i in count():
		if bounds(i).has_point(point):
			index = i
			queue_redraw()
			if click:
				if game.mode=="music":
					if i==music.TEMPO:
						dir = -1 if point.x<263 else 1
					elif i<=music.CUSTOM:
						dir = 1 if point.x>=335 else 0
				if game.mode=="profile":
					if i==profile.SELECT and point.x<350:
						dir = -1
					elif i in [profile.JACKET,profile.LIGHT] and point.x>=285:
						var swatch = clampi(floori((point.x-285)/23),0,5)
						dir = swatch-(profile.skin.x if i==profile.JACKET else profile.skin.y)
				activate(dir)
			return

func keypress(key):
	if game.mode=="profile" and profile.name_field.visible:
		if key==KEY_ENTER:
			profile.finish_edit(true)
			queue_redraw()
		return
	if count()==0:
		return
	if key in [KEY_LEFT,KEY_A,KEY_RIGHT,KEY_D]:
		var direction = -1 if key in [KEY_LEFT,KEY_A] else 1
		if game.mode=="confirm":
			index = 1-index
		elif game.mode=="enemies":
			index = posmod(index+direction,count())
		elif game.mode=="music" and (index==music.TEMPO or (index<=music.CUSTOM and direction>0)):
			activate(direction)
	if game.mode=="enemies" and key in [KEY_UP,KEY_W,KEY_DOWN,KEY_S]:
		index = gallery.vertical(index,key in [KEY_DOWN,KEY_S])
		queue_redraw()
		return
	match key:
		KEY_UP,KEY_W: index = posmod(index-1,count())
		KEY_DOWN,KEY_S: index = (index+1)%count()
		KEY_LEFT,KEY_A:
			if game.mode=="settings" or (game.mode=="profile" and index in [profile.SELECT,profile.JACKET,profile.LIGHT]):
				activate(-1)
		KEY_RIGHT,KEY_D:
			if game.mode=="settings" or (game.mode=="profile" and index in [profile.SELECT,profile.JACKET,profile.LIGHT]):
				activate(1)
		KEY_SPACE,KEY_ENTER,KEY_KP_ENTER: activate(0 if game.mode=="music" else 1)
	queue_redraw()

func activate(dir):
	if game.mode=="music":
		music.activate(game,dir)
		return
	if game.mode=="enemies":
		gallery.activate(self)
		return
	if game.mode=="confirm":
		game.answer(index==0)
		return
	if game.mode=="profile":
		game.audio.play("click",0.52)
		profile.activate(self,dir)
		return
	if game.mode in ["perks","defense"]:
		if dir>0:
			if index==count()-1:
				game.menu("play")
			elif game.mode=="defense":
				game.defense.buy(game,index)
			else:
				game.perks.buy(index,game)
			queue_redraw()
		return
	game.audio.play("click",0.52)
	if game.mode=="settings":
		queue_redraw()
		if index==count()-1:
			game.menu(game.back_to)
		else:
			game.settings.change(index,dir,game.save)
			game.settings.apply(game)
		return
	match MENUS[game.mode][index]:
		"PLAY": game.menu("maps")
		"PROFILE": game.menu("profile")
		ClubNova.TITLE, Dust.TITLE:
			game.selected_map = ClubNova if index==0 else Dust
			game.menu("difficulty")
		"EASY","NORMAL","HARD":
			game.save.choose(index)
			game.start()
		"RESTART","RETRY": game.confirm("restart")
		"ENEMIES": game.menu("enemies")
		"MUSIC": game.menu("music")
		"RESUME","KEEP PLAYING": game.menu("play")
		"EXIT RUN": game.finish_run()
		"SETTINGS","RECORDS","HOW TO PLAY":
			game.back_to = game.mode
			game.menu({"SETTINGS":"settings","RECORDS":"stats","HOW TO PLAY":"guide"}[MENUS[game.mode][index]])
		"BENCHMARK": game.start(true)
		"MAIN MENU":
			if game.mode=="pause":
				game.confirm("main")
			else:
				game.menu("main")
		"QUIT": game.shutdown()
		"BACK": game.back()

func map_rows():
	for i in 2:
		var rect = bounds(i)
		var active = index==i
		var tint = ICE if i==0 else SUN
		var y = rect.position.y
		draw_rect(rect,tint if active else Color("201334"))
		if i==0:
			draw_texture_rect(DUSK,Rect2(110,y+2,73,41),false)
		else:
			dust_preview(y+2)
		text(193,y+9,MENUS["maps"][i].to_upper(),INK if active else tint,2)
		text(193,y+30,"MIAMI  /  1986" if i==0 else "T BASE  /  DUSK",INK if active else DIM)
		if active: text(354,y+15,">",INK,2)
	if index==1:
		center(171,"MID OR LONG  /  BOTH LEAD TO A",SUN)
		center(187,"WARDEN EVERY 5 WAVES",DIM)
	elif index==0:
		center(171,"THREE FLOORS  /  OPEN GATES",ICE)
		center(187,"DEAD AIR ON WAVE 10",DIM)

func dust_preview(y):
	for i in 41:
		box(110,y+i,73,1,Color("674592").lerp(Color("ffb45e"),minf(1,i/25.0)))
	draw_circle(Vector2(156,y+17),9,Color("ffe894"))
	for i in 9:
		var h = 9+(i*11)%10
		box(110+i*8,y+41-h,9,h,Color("984253"))
	box(119,y+10,6,25,Color("582845"))
	box(118,y+12,8,2,INK)
	draw_circle(Vector2(122,y+10),3,INK)
	box(110,y+27,73,14,Color("422039"))
	box(142,y+25,25,16,Color("f09c59"))
	text(149,y+26,"A",Color("a72439"),2)
	box(166,y+31,14,10,Color("964433"))
	box(167,y+32,12,8,Color("d78343"))
	draw_line(Vector2(167,y+32),Vector2(178,y+39),INK)
	draw_line(Vector2(178,y+32),Vector2(167,y+39),INK)

func buttons():
	var first = 0
	if game.mode=="maps":
		map_rows()
		first = 2
	for i in range(first,count()):
		var rect = bounds(i)
		var x = rect.position.x
		var y = rect.position.y
		var active = i==index
		if game.mode=="difficulty" and i<Difficulty.NAMES.size():
			var tint = LEVEL_COLORS[i]
			var ink = INK if active else tint
			draw_rect(rect,tint if active else Color("201334"))
			box(x,y,3,42,PAPER if active else tint)
			if active:
				text(x+6,y+12,">",ink)
			text(x+17,y+6,Difficulty.NAMES[i],ink,2)
			text(x+17,y+26,TAGLINES[i],INK if active else DIM)
			text(x+184,y+10,"HP   %3d%%" % Difficulty.HEALTH[i],ink)
			text(x+184,y+24,"DMG  %3d%%" % Difficulty.DAMAGE[i],ink)
			continue
		draw_rect(rect,ICE if active else GLASS)
		box(x,y,2,rect.size.y,PAPER if active else ROSE)
		var c = INK if active else PAPER
		var ty = y+floori((rect.size.y-7)*0.5)
		if active:
			text(x+6,ty,">",c)
		if game.mode=="settings":
			if i==count()-1:
				text(x+17,ty,"BACK",c)
			else:
				text(x+17,ty,game.settings.TITLES[i],c)
				text(x+201,ty,game.settings.label(i),c if active else ICE)
		else:
			text(x+17,ty,MENUS[game.mode][i],c)

func rows(labels,values,y):
	for i in labels.size():
		text(127,y+i*17,labels[i],DIM)
		var v = str(values[i])
		text(353-6*v.length(),y+i*17,v,ICE)

func badge(i,x,y,size,tint=Color.WHITE):
	if i==game.perks.FIRE_SLIDE:
		var step = size/8.0
		box(x,y,size,size,Color("521529"))
		for j in 6:
			var h = [3,5,4,7,5,3][j]
			box(x+(j+1)*step,y+(8-h)*step,step,(h-1)*step,Color("ff6326"))
			if j in [2,3,4]:
				box(x+(j+1)*step,y+5*step,step,2*step,SUN)
		return
	draw_texture_rect_region(BADGES,Rect2(x,y,size,size),Rect2(i*16,0,16,16),tint)

func shop_menu():
	var defense = game.mode=="defense"
	var perks = game.perks
	var cash = game.money.points
	box(0,0,480,270,Color("07031ba6"))
	box(56,13,368,243,INK)
	box(56,13,368,2,ROSE)
	box(56,254,368,2,ICE)
	text(66,23,"DUST" if game.on_dust() else "NOVA",ROSE,2)
	text(126,23,"DEFENSE" if defense else ("PERKS" if game.on_dust() else "PERK BAR"),PAPER,2)
	text(323,23,"$%06d" % cash,SUN,2)
	var hint = "A BUY" if game.pad.active else "ENTER / CLICK TO BUY"
	var missing = 0
	if defense:
		defense_rows()
		if index<game.defense.NAMES.size():
			missing = game.defense.PRICES[index][0]-cash
	else:
		perk_rows()
		hint += "   +   LASTS THIS RUN"
		if index<perks.NAMES.size() and not perks.owned[index]:
			missing = perks.PRICE[index]-cash
	if missing>0:
		hint = "NEED $%d MORE" % missing
	text(66,234,hint,DIM)
	var back = index==count()-1
	draw_rect(bounds(count()-1),ICE if back else Color("251b42"))
	text(344,234,"B / BACK" if game.pad.active else "ESC / BACK",INK if back else ICE)

func perk_rows():
	var perks = game.perks
	var cash = game.money.points
	for i in perks.NAMES.size():
		var row = bounds(i)
		var y = row.position.y
		var c = perks.COLOR[i]
		draw_rect(row,Color("392452") if index==i else Color("1d1234"))
		if index==i:
			draw_rect(row,c,false,1)
		box(66,y,3,row.size.y,c)
		badge(i,74,y+3,24)
		text(106,y+5,perks.NAMES[i],c)
		text(106,y+17,perks.INFO[i],PAPER)
		var price = perks.PRICE[i]
		var tag = "OWNED" if perks.owned[i] else "$"+str(price)
		text(405-tag.length()*6,y+5,tag,c if perks.owned[i] else (SUN if cash>=price else ROSE))

func defense_rows():
	var shop = game.defense
	var controls = ["LEFT","RIGHT"] if game.pad.active else ["T","B"]
	var details = ["AUTO FIRE  /  UPGRADE RANGE AND DAMAGE","SLOWS AND HURTS ENEMIES  /  REPAIRABLE"]
	for i in shop.NAMES.size():
		var rect = bounds(i)
		var y = rect.position.y
		var color = shop.COLORS[i]
		draw_rect(rect,Color("392452") if index==i else Color("1d1234"))
		if index==i:
			draw_rect(rect,color,false,1)
		box(66,y,3,rect.size.y,color)
		if i==shop.TURRET:
			box(76,y+18,15,9,color)
			box(91,y+20,8,3,color)
			box(81,y+27,5,6,color)
			box(76,y+33,15,3,color)
		elif i==shop.WIRE:
			for x in [75,95]:
				box(x,y+17,3,20,color)
			for h in [21,30]:
				box(76,y+h,21,2,color)
				text(81,y+h-3,"XX",color)
		text(106,y+7,shop.NAMES[i],color)
		text(106,y+21,details[i],PAPER)
		var price = shop.PRICES[i][0]
		var tag = "$"+str(price)
		var info = "IN PACK  %d    /    [%s] PLACE" % [shop.stock[i],controls[i]]
		text(106,y+35,info,DIM)
		text(405-tag.length()*6,y+7,tag,SUN if game.money.points>=price else ROSE)

func perk_hud():
	var perks = game.perks
	var x = 9
	for i in perks.owned.size():
		if not perks.owned[i]:
			continue
		var charging = i==perks.WIDOW and perks.remaining>0
		badge(i,x,55,16,Color("786294") if charging else Color.WHITE)
		if charging:
			box(x,72,16,9,INK)
			text(x+2,73,"%02d" % ceili(perks.remaining),PAPER)
			box(x,81,16*(1.0-perks.remaining/perks.COOLDOWN),2,perks.COLOR[i])
		x += 19

func menus():
	var mode = game.mode
	var s = game.save
	var level = s.difficulty
	if mode=="music":
		music.draw(self)
		return
	if mode=="enemies":
		gallery.draw(self)
		return
	if mode=="confirm":
		box(0,0,480,270,Color("09051fc2"))
		box(117,88,246,96,INK)
		box(117,88,246,2,ROSE)
		center(100,"ARE YOU SURE?",PAPER,2)
		var prompt = {"restart":"RESTART THIS RUN","quit":"QUIT THE GAME","main":"RETURN TO MAIN MENU"}
		center(127,prompt[game.confirmation],DIM)
		for i in MENUS.confirm.size():
			var r = bounds(i)
			draw_rect(r,ICE if index==i else Color("261943"))
			var label = MENUS.confirm[i]
			text(r.get_center().x-label.length()*3,r.position.y+8,label,INK if index==i else PAPER)
		return
	if mode=="profile":
		profile.draw(self)
		return
	if mode in ["perks","defense"]:
		shop_menu()
		return
	if mode=="main":
		draw_texture(LOGO,Vector2(15,26))
		text(23,12,"NEON OUTBREAK   /   1986",ICE)
		text(23,105,"2 MAPS   +   ENDLESS SURVIVAL",SUN)
		box(282,12,184,24,GLASS)
		box(282,12,4,24,s.LIGHTS[s.light])
		profile.draw_name(self,295,28,165,s.profile_name(s.active),PAPER)
		text(24,247,"BEST  %06d" % s.stat(level,"score"),DIM)
		center(247,Difficulty.NAMES[level],LEVEL_COLORS[level])
		text(347,247,"WAVE RECORD  %02d" % s.stat(level,"wave"),PAPER)
	elif mode=="benchmark":
		hud()
		vignette(game.player.pain)
		box(0,0,480,24,GLASS)
		center(8,"BENCHMARK  /  %s  /  %02d ENEMIES  /  ESC TO STOP" % [game.bench.ZONES[game.bench.phase],game.pool.live.size()],ICE)
		box(0,22,480*game.bench.elapsed/9.5,2,ROSE)
		return
	else:
		box(0,0,480,270,Color("07031bc4"))
		box(82,14,316,239,GLASS)
		box(82,14,316,2,ROSE)
		box(82,252,316,1,ICE)
		match mode:
			"maps":
				center(30,"SELECT MAP",ICE,2)
			"difficulty":
				center(30,"SELECT DIFFICULTY",ICE,2)
			"settings":
				center(24,"SETTINGS   /   LEFT - RIGHT TO CHANGE",ICE)
				center(238,"D-PAD LEFT / RIGHT TO CHANGE" if game.pad.active else "CLICK TO ADVANCE   /   RIGHT CLICK TO REVERSE",DIM)
			"pause":
				center(44,"PAUSED  /  "+Difficulty.NAMES[level],LEVEL_COLORS[level],2)
				center(69,"WAVE %02d   /   %d KILLS" % [game.waves.wave,game.money.kills])
			"encore":
				center(36,"MOON DESTROYED",ICE,2)
				center(58,"DJ RESCUED   /   +$10000",SUN)
				center(74,"CONTINUE TO WAVE 21 OR SAVE YOUR SCORE AND EXIT.")
				rows(["SCORE","WAVE","KILLS"],[game.money.score,game.waves.wave,game.money.kills],100)
			"over","cleared":
				var reason = game.moon.failure if game.moon.failure!="" else "SIGNAL LOST"
				center(31,"SCORE BANKED" if mode=="cleared" else reason,ROSE,2)
				var m = game.money
				rows(["SCORE","WAVE","KILLS","HEADSHOT KILLS","SPENT","TIME","BEST / "+Difficulty.NAMES[level]],[m.score,game.waves.wave,m.kills,m.heads,m.spent,clock(),s.stat(level,"score")],59)
				center(236,"R  /  QUICK RETRY",SUN)
			"stats":
				center(39,"LOCAL RECORDS",ICE,2)
				profile.draw_name(self,108,72,260,s.profile_name(s.active),PAPER)
				var columns = [228,270,330,376]
				var keys = ["score","wave","kills","runs"]
				text(108,82,"MODE",DIM)
				for col in 4:
					var title = keys[col].to_upper()
					text(columns[col]-title.length()*6,82,title,DIM)
				for i in Difficulty.NAMES.size():
					var y = 105+i*31
					box(100,y-6,282,21,Color("201334"))
					text(108,y,Difficulty.NAMES[i],LEVEL_COLORS[i])
					for col in 4:
						var value = str(s.stat(i,keys[col]))
						text(columns[col]-value.length()*6,y,value,PAPER)
			"guide":
				center(30,"HOW TO PLAY",ICE,2)
				var lines = ["SURVIVE THE NIGHT. AIM HIGH FOR DOUBLE DAMAGE.","GOLD BOXES GIVE AMMO. WALK OVER THEM.","HP RETURNS AFTER 5 SECONDS WITHOUT DAMAGE.","WASD   MOVE     SHIFT  RUN    ALT   CROUCH","SPACE  JUMP     RMB    AIM    LMB   ATTACK","R      RELOAD   1-5 / WHEEL   SWITCH","E      BUY      ESC    PAUSE  F11   SCREEN","ARMOR  E BUY / UPGRADE    F REPAIR","G      THROW GRENADE    F BUY AT AMMO","NOVA  /  STAIRS BEHIND SPAWN TO VIP AND POOL","DUST  /  START AT T BASE. FOLLOW MID OR LONG.","JUMP OVER SPIDERS AND SCORPIONS TO AVOID VENOM.","DUST  /  DODGE DRONE ORBS TO AVOID SHOCK.","PERKS  /  NOVA VIP BAR OR DUST T BASE"]
				if game.pad.active:
					lines[3] = "LS  MOVE   RS  LOOK   CLICK LS  SPRINT"
					lines[4] = "A   JUMP   B   CROUCH   LT AIM   RT FIRE"
					lines[5] = "X   RELOAD   LB / RB   SWITCH WEAPON"
					lines[6] = "R3  BUY / OPEN   MENU  PAUSE"
					lines[7] = "R3  BUY ARMOR   D-PAD DOWN  REPAIR"
					lines[8] = "Y   THROW GRENADE   D-PAD DOWN AT AMMO"
				lines.append("DEFENSE: D-PAD LEFT TURRET / RIGHT WIRE" if game.pad.active else "DEFENSE: T PLACE TURRET / B PLACE WIRE")
				lines.append("SPRINT + B TO SLIDE" if game.pad.active else "SHIFT + MOVE + ALT   SLIDE")
				for i in lines.size():
					text(101,50+11*i,lines[i],SUN if i in [0,8,13,14] else PAPER)
			"results":
				center(34,"BENCHMARK",ICE,2)
				text(94,75,"ZONE          MOBS  AVG FPS  MIN FPS   P95 MS  MB",SUN)
				for i in game.bench.rows.size():
					var r = game.bench.rows[i]
					text(94,95+20*i,"%-12s  %2d  %7.1f  %7.1f  %7.2f %4d" % [r.zone,r.enemies,r.avg_fps,r.min_fps,r.p95_ms,roundi(r.peak_sampled_rss_kib/1024.0)])
				center(177,"SAVED  /  USER://BENCHMARK.JSON" if game.bench.saved else "SAVE FAILED",ICE)
				center(193,"FPS LIMIT AND VSYNC FOLLOW SETTINGS",DIM)
	buttons()

func clock():
	return "%02d:%02d" % [floori(game.runtime/60),int(game.runtime)%60]

# The atlas and every muzzle flash use the same pivot. When aiming,
# the optical center sits 10 source pixels above it, on the reticle.
const PIVOT = Vector2(64,30)
const FRAME_SIZE = Vector2(128,120)
const VIEW_SCALE = 1.5
const RETICLE = Vector2(240,135)
const HIP = [Vector2(264,180),Vector2(263,174),Vector2(264,177),Vector2(263,176),Vector2(288,189)]

func muzzle():
	var w = game.weapon
	var p = game.player
	var offset = p.flinch()
	var sway = Vector2(sin(p.stride)*p.bob*6,absf(cos(p.stride))*p.bob*5)
	var hit_shift = Vector2(p.lean*7,11)*offset
	var resting = HIP[w.slot].lerp(RETICLE+Vector2(0,10)*VIEW_SCALE,w.aim)
	var tip = resting+(sway+hit_shift)*(1.0-w.aim)
	if w.loading > 0:
		tip.y += sin(PI*w.loading/w.reload_duration())*84
	if w.slot==4:
		tip.x -= sin(w.blast*PI/0.19)*80
	tip.y += w.swap*330-w.blast*lerpf(85,16,w.aim)
	return tip.round()

func gun():
	var w = game.weapon
	var tip = muzzle()
	if w.slot!=4 and w.blast>0.045:
		var span = [13,25,10,18][w.slot]*lerpf(1.0,0.42,w.aim)
		var color = w.accent()
		box(tip.x-span,tip.y-2,span*2,4,color)
		box(tip.x-2,tip.y-span,4,span*2,color)
		box(tip.x-3,tip.y-3,6,6,PAPER)
	var frame = 0 if w.slot == 4 else roundi(w.aim*7)
	var tier = w.level[w.slot]
	var texture = WEAPON_TEXTURES[w.slot] if tier==0 else MOD_TEXTURES[w.slot]
	var source = Rect2(Vector2(frame*FRAME_SIZE.x,maxi(0,tier-1)*FRAME_SIZE.y),FRAME_SIZE)
	var recoil = game.player.kick if w.slot!=4 else 0.0
	var scale_factor = VIEW_SCALE*(1.0+recoil*0.56)
	var dest = Rect2(tip-PIVOT*scale_factor,FRAME_SIZE*scale_factor)
	draw_texture_rect_region(texture,dest,source)
	# Follow the wrist anchors used by tools/art.py through all eight aim poses.
	if w.slot in [1,2,3]:
		sleeve(dest.position,Vector2(54,56),-1,scale_factor)
	var wrist = Vector2(80,75)
	if w.slot!=4:
		var aim = frame/7.0
		wrist.x = 72+roundi([19,26,22,24][w.slot]*(1-aim))
		wrist.y = [65,76,68,74][w.slot]+16-roundi(11*aim)
	sleeve(dest.position,wrist,1,scale_factor)

func sleeve(origin,wrist,side,scale_factor):
	var save = game.save
	var coat = save.JACKETS[save.jacket]
	var neon = save.LIGHTS[save.light]
	draw_set_transform(origin+wrist*scale_factor,0,Vector2(side,1)*scale_factor)
	draw_colored_polygon(PackedVector2Array([Vector2(-2,25),Vector2(19,14),Vector2(30,31),Vector2(4,43)]),coat)
	draw_line(Vector2(-1,26),Vector2(20,15),neon,3)
	draw_line(Vector2(2,33),Vector2(23,22),coat.darkened(0.5),4)
	draw_line(Vector2(4,35),Vector2(26,24),coat.lightened(0.28),1)
	draw_set_transform(Vector2.ZERO)

func bonus_hud(bonuses,p):
	var y = 87
	for i in bonuses.remaining.size():
		var left = bonuses.remaining[i]
		if left<=0:
			continue
		box(9,y,122,14,GLASS)
		text(13,y+3,"%s  %02d" % [bonuses.NAMES[i],ceili(left)],SUN if i==0 else ICE)
		box(9,y+12,122*left/bonuses.DURATIONS[i],2,ROSE if i==0 else ICE)
		y += 17
	if bonuses.speaker_active():
		var recoil = bonuses.flash/0.46
		var sway = sin(p.stride)*p.bob*4
		draw_texture_rect(bonuses.ART[1],Rect2(231+sway,161+17*recoil,131,131),false)
	if bonuses.flash>0:
		var travel = 1.0-bonuses.flash/0.46
		for i in 3:
			var radius = 22+travel*251+i*14
			var center_point = Vector2(240,135)
			var c = Color(ICE if i%2==0 else ROSE,(1.0-travel)*0.7)
			draw_arc(center_point,radius,PI*0.07,PI*1.93,36,c,2)

func hud():
	var moon = game.moon
	if moon.locked():
		moon.display.scene(self,moon)
		return
	var matrix = game.matrix
	var launcher = matrix.has_launcher() or moon.loaded
	if matrix.seated():
		matrix.display.desk(self,matrix)
		return
	if game.stage.ride.state!=game.stage.ride.OFF:
		game.stage.ride.hud(self)
		return
	var w = game.weapon
	var p = game.player
	var waves = game.waves
	game.effects.draw(self,game.cam)
	var bonuses = game.bonuses
	var speaker = bonuses.speaker_active()
	if launcher:
		matrix.display.launcher(self)
	elif p.dance<=0 and not speaker and matrix.state!=matrix.PHONE_CALL:
		gun()
	bonus_hud(bonuses,p)
	if game.settings.values[4]:
		for i in range(0,270,2):
			box(0,i,480,1,Color("0a082426"))
	if p.pain>0:
		var bearing = (p.source-p.pos).normalized().rotated(-p.yaw)
		if bearing.is_zero_approx():
			bearing = Vector2.DOWN
		var tip = Vector2(240,135)+bearing*43
		var left = tip-bearing*6+bearing.orthogonal()*5
		var right = tip-bearing*6-bearing.orthogonal()*5
		draw_colored_polygon(PackedVector2Array([tip,left,right]),ROSE)

	var gap = 3+round(p.motion*2+p.kick*32)
	if w.aim>=0.75:
		box(238,133,4,4,INK)
		box(239,134,2,2,w.accent())
	for axis in [Vector2.RIGHT,Vector2.LEFT,Vector2.UP,Vector2.DOWN]:
		var start = Vector2(240,135)+axis*gap
		if w.aim<0.75:
			draw_line(start,start+axis*4,INK,2)
			draw_line(start,start+axis*4,PAPER,1)
		if w.hit>0:
			var diagonal = axis.rotated(PI/4)
			draw_line(Vector2(240,135)+diagonal*6,Vector2(240,135)+diagonal*10,SUN if w.crit else ROSE,2)
	box(9,9,94,29,GLASS)
	box(9,9,2,29,ROSE)
	text(16,14,"WAVE %02d" % waves.wave,ROSE,2)
	var remaining = waves.pending+game.pool.live.size()
	if waves.rest>0:
		center(37,"NEXT WAVE  /  %d" % ceili(waves.rest),SUN)
		if waves.wave==0:
			if game.pad.active:
				center(51,"LS MOVE   RS LOOK   RT FIRE   LT AIM   R3 BUY",PAPER)
			else:
				center(51,"WASD  MOVE   LMB  FIRE   RMB  AIM   G  GRENADE   E  BUY",PAPER)
	var subheading = "%02d LEFT" % remaining
	if matrix.active():
		subheading = "MATRIX"
	elif moon.active():
		subheading = "LUNAR OPS"
	elif game.grid.arena:
		subheading = "ON AIR"
	text(16,29,subheading,DIM)
	var floor_name = "NEW YORK" if matrix.active() else ("THE VOID" if game.grid.arena else "1F  NOVA")
	if game.on_dust():
		floor_name = game.grid.zone(p.pos,p.ground)
	elif game.grid.lunar:
		floor_name = "MOON" if game.grid.outside(Vector2i(p.pos)) else ("2F BASE" if p.ground>=3.99 else "1F BASE")
	elif p.pos.y>=56:
		floor_name = "3F  POOL"
	elif p.pos.y>=48:
		floor_name = "2F / 3F"
	elif p.pos.y>=35:
		floor_name = "2F  VIP"
	elif p.pos.y>=27:
		floor_name = "1F / 2F"
	box(9,39,66,12,GLASS)
	text(16,42,floor_name,ICE)
	var level = game.save.difficulty
	box(76,39,41,12,GLASS)
	text(96-3*Difficulty.NAMES[level].length(),42,Difficulty.NAMES[level],LEVEL_COLORS[level])
	perk_hud()
	if p.shock>0:
		box(9,175,110,16,GLASS)
		text(15,178,"DRONE SHOCK  -55%",ICE)
		box(15,187,98*p.shock/0.75,2,ICE)
	if p.venom>0:
		box(9,194,110,16,GLASS)
		text(15,197,"STING  -18% SPEED" if game.on_dust() else "VENOM  -18% SPEED",Color.GREEN_YELLOW)
		box(15,206,98*p.venom/1.85,2,Color.GREEN_YELLOW)
	box(368,9,103,23,GLASS)
	text(374,14,"$%06d" % game.money.points,SUN,2)
	box(368,34,103,15,GLASS)
	text(374,38,"[G] GRENADES %d/%d" % [w.grenades,w.GRENADE_CAP],ICE if w.grenades else DIM)
	var stock = game.defense.stock
	if stock[0]+stock[1]>0:
		box(368,50,103,24,GLASS)
		text(374,53,"%s TURRET %d" % ["[LEFT]" if game.pad.active else "[T]",stock[0]],SUN)
		text(374,63,"%s WIRE %d" % ["[RIGHT]" if game.pad.active else "[B]",stock[1]],ICE)
	if p.armor_level>0:
		box(9,211,110,18,GLASS)
		text(15,214,"ARMOR %d   %03d/%03d" % [p.armor_level,p.armor,p.armor_max()],ICE if p.armor else SUN)
		box(15,224,98,3,Color("21415e"))
		box(15,224,98.0*p.armor/p.armor_max(),3,ICE)
		if p.pain>0 and p.absorbed>0:
			box(15+98.0*p.armor/p.armor_max(),224,98.0*p.absorbed/p.armor_max(),3,Color(1,1,1,p.pain*2))
	box(9,230,110,31,GLASS)
	var healing = p.regenerating()
	text(15,234,"+ %03d" % p.hp,ROSE if p.hp<=30 else PAPER,2)
	if healing:
		text(80,238,"REGEN",Color.GREEN_YELLOW)
	elif p.regen_wait>0:
		text(80,238,"+ %dS" % ceili(p.regen_wait),DIM)
	box(15,252,98,4,Color("542340"))
	box(15,252,98.0*p.hp/p.max_hp,4,Color.GREEN_YELLOW if healing else ROSE)
	if p.pain>0:
		box(15,252,98.0*p.hp/p.max_hp,4,Color(1,0.95,0.9,p.pain*1.7))
	if game.pickups.timer>0:
		box(381,213,90,16,GLASS)
		text(387,217,game.pickups.message,SUN)
	box(333,230,138,31,GLASS)
	box(469,230,2,31,ICE)
	var weapon_label = "SUPER SPEAKER" if speaker else w.NAMES[w.slot]+"  +"+str(w.level[w.slot])
	if launcher:
		text(339,234,"BLAST CANNON" if moon.loaded else "RPG / HEAVY",matrix.GREEN)
	else:
		text(339,234,weapon_label,ICE if speaker else w.accent())
	if launcher:
		text(339,245,"01",SUN,2)
	elif speaker:
		text(339,245,"BASS",PAPER,2)
	elif w.slot==4:
		text(339,245,"MELEE",PAPER,2)
	else:
		text(339,245,"%02d / %03d" % [w.mags[w.slot],w.reserve[w.slot]],SUN if w.mags[w.slot]<=3 else PAPER,2)
	if not speaker and not launcher and w.blast_mod[w.slot]:
		text(435,248,"BLAST",SUN)
	if not launcher and not speaker and p.dance<=0 and w.loading>0:
		center(158,"RELOADING",PAPER)
		box(211,168,58*(1-w.loading/w.reload_duration()),2,ICE)
	elif not launcher and not speaker and p.dance<=0 and w.slot!=4 and w.mags[w.slot]==0:
		center(158,"R  RELOAD" if w.reserve[w.slot]>0 else "EMPTY  /  5  BLADE",SUN)
	if game.interaction.prompt!="":
		var t = game.interaction.prompt
		box(232-3*t.length(),182,16+6*t.length(),17,GLASS)
		center(187,t,ICE)
	var briefing = waves.briefing(waves.wave+1) if game.on_dust() and waves.rest>0 else []
	if game.timer>0:
		var special_break = not briefing.is_empty() or (waves.rest>0 and waves.ANNOUNCEMENTS.has(waves.wave+1))
		center(112 if special_break else 67,game.message,SUN)
	if matrix.active():
		matrix.display.combat(self,matrix)
	elif moon.active():
		moon.display.combat(self,moon)
	elif game.grid.arena:
		showtime.stage_hud(self)
	if waves.cache.visible:
		var offset = waves.CACHE_POS-p.pos
		center(82,"CACHE   %dM%s" % [ceili(offset.length()),"   /   OPEN YARD GATE" if not game.grid.costs.has(Vector2i(waves.CACHE_POS)) else ""],SUN)
		var dir = offset.normalized().rotated(-p.yaw)
		var tip = Vector2(240,101)
		draw_colored_polygon(PackedVector2Array([tip+dir*7,tip-dir*4+dir.orthogonal()*4,tip-dir*4-dir.orthogonal()*4]),SUN)
	if game.on_dust():
		if not briefing.is_empty():
			dust_banner(briefing)
		var boss = waves.warden.body
		if boss!=null:
			box(164,8,152,20,GLASS)
			center(11,"WARDEN / ENRAGED" if waves.warden.enraged else "WARDEN",ROSE if waves.warden.enraged else SUN)
			box(168,21,144.0*boss.hp/boss.max_hp,4,ROSE)
	elif not moon.active():
		showtime.banner(self)

func vignette(pain):
	if pain<=0:
		return
	for i in 32:
		var fade = 1.0-i/32.0
		var red = Color(0.97,0.015,0.07,clampf(pain/0.48,0,1)*0.72*fade*fade)
		var d = i*2
		box(d,d,480-2*d,2,red)
		box(d,268-d,480-2*d,2,red)
		box(d,d+2,2,266-2*d,red)
		box(478-d,d+2,2,266-2*d,red)

func _draw():
	if game==null:
		return
	if game.mode=="play":
		hud()
		vignette(game.player.pain)
	else:
		menus()
	if game.settings.values[7]:
		text(426,37,"%3d FPS" % Engine.get_frames_per_second(),ICE)

func dust_banner(entry):
	var id = entry[0]
	var stats = Dust.Roster.TYPES[id]
	var sheet = stats.textures[0]
	var cell = Vector2(sheet.get_width()/4.0,sheet.get_height())
	var tint = SUN
	if id==Dust.Roster.SCORPION: tint = Color.GREEN_YELLOW
	if id==Dust.Roster.DRONE: tint = ICE
	if id in [Dust.Roster.DESERT_MAGE,Dust.Roster.WARDEN]: tint = ROSE
	var y = 63+roundi(sin(game.runtime*4))
	box(121,y,243,46,GLASS)
	box(121,y,3,46,tint)
	var dims = cell*minf(38.0/cell.y,44.0/cell.x)
	var rect = Rect2((Vector2(147,y+23)-dims/2).round(),dims.round())
	var frame = Rect2(Vector2(int(game.runtime*6)%2*cell.x,0),cell)
	draw_texture_rect_region(sheet,rect,frame,Color("ff8b37") if id==Dust.Roster.WARDEN else PAPER)
	text(171,y+3,stats.name,tint)
	text(171,y+13,entry[1],PAPER,2)
	text(171,y+34,entry[2],tint)
