extends Node2D

const Difficulty = preload("res://scripts/difficulty.gd")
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
const MENUS = {
	"difficulty":Difficulty.NAMES+["BACK"],
	"main":["PLAY","HOW TO PLAY","SETTINGS","RECORDS","BENCHMARK","QUIT"],
	"pause":["RESUME","SETTINGS","HOW TO PLAY","RESTART","MAIN MENU"],
	"over":["RETRY","MAIN MENU"],
	"encore":["KEEP PLAYING","BANK SCORE"],"cleared":["RETRY","MAIN MENU"],
	"stats":["BACK"],"results":["BACK"],"guide":["BACK"]
}
var game
var showtime = preload("res://scripts/show.gd").new()
var index = 0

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
	if game.mode=="perks":
		return game.perks.NAMES.size()+1
	if game.mode=="settings":
		return game.settings.TITLES.size()+1
	return MENUS.get(game.mode,[]).size()

func bounds(i):
	match game.mode:
		"perks":
			if i==count()-1:
				return Rect2(334,229,80,17)
			return Rect2(66,48+i*33,348,40 if i==game.perks.WIDOW else 30)
		"difficulty":
			if i==count()-1:
				return Rect2(158,220,164,18)
			return Rect2(108,61+i*49,264,42)
		"main": return Rect2(22,119+19*i,154,16)
		"pause": return Rect2(158,93+22*i,164,18)
		"over","encore","cleared": return Rect2(158,184+22*i,164,18)
		"settings": return Rect2(95,37+13*i,290,12)
	return Rect2(158,220,164,18)

func pointer(click,dir):
	for i in count():
		if bounds(i).has_point(get_local_mouse_position()):
			index = i
			queue_redraw()
			if click:
				activate(dir)
			return

func keypress(key):
	if count()==0:
		return
	match key:
		KEY_UP,KEY_W: index = posmod(index-1,count())
		KEY_DOWN,KEY_S: index = (index+1)%count()
		KEY_LEFT,KEY_A:
			if game.mode=="settings":
				activate(-1)
		KEY_RIGHT,KEY_D:
			if game.mode=="settings":
				activate(1)
		KEY_SPACE,KEY_ENTER,KEY_KP_ENTER: activate(1)
	queue_redraw()

func activate(dir):
	if game.mode=="perks":
		if dir>0:
			if index==count()-1:
				game.menu("play")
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
		"PLAY":
			game.back_to = "main"
			game.menu("difficulty")
		"EASY","NORMAL","HARD":
			game.save.choose(index)
			game.start()
		"RESTART","RETRY": game.start()
		"RESUME","KEEP PLAYING": game.menu("play")
		"BANK SCORE": game.finish_run()
		"SETTINGS","RECORDS","HOW TO PLAY":
			game.back_to = game.mode
			game.menu({"SETTINGS":"settings","RECORDS":"stats","HOW TO PLAY":"guide"}[MENUS[game.mode][index]])
		"BENCHMARK": game.start(true)
		"MAIN MENU": game.menu("main")
		"QUIT": game.shutdown()
		"BACK": game.menu("main" if game.mode=="results" else game.back_to)

func buttons():
	for i in count():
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
	draw_texture_rect_region(BADGES,Rect2(x,y,size,size),Rect2(i*16,0,16,16),tint)

func perk_menu():
	var perks = game.perks
	var cash = game.money.points
	box(0,0,480,270,Color("07031ba6"))
	box(56,13,368,243,INK)
	box(56,13,368,2,ROSE)
	box(56,254,368,2,ICE)
	text(66,23,"NOVA",ROSE,2)
	text(126,23,"PERK BAR",PAPER,2)
	text(323,23,"$%06d" % cash,SUN,2)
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
		if i==perks.WIDOW:
			text(106,y+28,"WEB LASTS 5S  /  RECHARGES IN 25S",c)
		var price = perks.PRICE[i]
		var tag = "OWNED" if perks.owned[i] else "$"+str(price)
		text(405-tag.length()*6,y+5,tag,c if perks.owned[i] else (SUN if cash>=price else ROSE))
	var hint = "ENTER / CLICK TO BUY   +   LASTS THIS RUN"
	if index<perks.NAMES.size() and not perks.owned[index] and perks.PRICE[index]>cash:
		hint = "NEED $%d MORE" % (perks.PRICE[index]-cash)
	text(66,234,hint,DIM)
	var back = index==count()-1
	draw_rect(bounds(count()-1),ICE if back else Color("251b42"))
	text(344,234,"ESC / BACK",INK if back else ICE)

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
	if mode=="perks":
		perk_menu()
		return
	if mode=="main":
		draw_texture(DUSK,Vector2.ZERO)
		draw_texture(LOGO,Vector2(15,26))
		text(23,12,"MIAMI   /   1986",ICE)
		text(23,105,"CLUB NOVA   +   ENDLESS SURVIVAL",SUN)
		text(24,247,"BEST  %06d" % s.stat(level,"score"),DIM)
		center(247,Difficulty.NAMES[level],LEVEL_COLORS[level])
		text(347,247,"WAVE RECORD  %02d" % s.stat(level,"wave"),PAPER)
	elif mode=="benchmark":
		box(0,0,480,24,GLASS)
		center(8,"BENCHMARK   /   %02d INFECTED   /   ESC TO STOP" % game.pool.live.size(),ICE)
		box(0,22,480*game.bench.elapsed/9.5,2,ROSE)
		return
	else:
		if mode not in ["pause","over","encore","cleared"]:
			draw_texture(DUSK,Vector2.ZERO)
		box(0,0,480,270,Color("07031bc4"))
		box(82,14,316,239,GLASS)
		box(82,14,316,2,ROSE)
		box(82,252,316,1,ICE)
		match mode:
			"difficulty":
				center(30,"SELECT DIFFICULTY",ICE,2)
			"settings":
				center(24,"SETTINGS   /   LEFT - RIGHT TO CHANGE",ICE)
				center(238,"D-PAD LEFT / RIGHT TO CHANGE" if game.pad.active else "CLICK TO ADVANCE   /   RIGHT CLICK TO REVERSE",DIM)
			"pause":
				center(44,"PAUSED  /  "+Difficulty.NAMES[level],LEVEL_COLORS[level],2)
				center(69,"WAVE %02d   /   %d KILLS" % [game.waves.wave,game.money.kills])
			"encore":
				center(36,"DEAD AIR DEFEATED",ICE,2)
				center(74,"CONTINUE TO WAVE 11 OR BANK THIS RUN.")
				rows(["SCORE","WAVE","KILLS"],[game.money.score,game.waves.wave,game.money.kills],100)
			"over","cleared":
				center(31,"SCORE BANKED" if mode=="cleared" else "SIGNAL LOST",ROSE,2)
				var m = game.money
				rows(["SCORE","WAVE","KILLS","HEADSHOT KILLS","SPENT","TIME","BEST / "+Difficulty.NAMES[level]],[m.score,game.waves.wave,m.kills,m.heads,m.spent,clock(),s.stat(level,"score")],59)
				center(236,"R  /  QUICK RETRY",SUN)
			"stats":
				center(39,"LOCAL RECORDS",ICE,2)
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
				var lines = ["SURVIVE THE NIGHT. AIM HIGH FOR DOUBLE DAMAGE.","GOLD BOXES GIVE AMMO. WALK OVER THEM.","HP RETURNS AFTER 5 SECONDS WITHOUT DAMAGE.","WASD   MOVE     SHIFT  RUN    CTRL  CROUCH","SPACE  JUMP     RMB    AIM    LMB   ATTACK","R      RELOAD   1-5 / WHEEL   SWITCH","E      BUY      ESC    PAUSE  F11   SCREEN","ARMOR  E BUY / UPGRADE    F REPAIR","G      THROW GRENADE    F BUY AT AMMO","STAIRS BEHIND SPAWN / 2F VIP / 3F POOL","BAR - SHOTGUN   YARD - RIFLE   VOLT - MOD / BLAST","SPIDERS SLOW YOU. JUMP TO DODGE BITES.","MAGE RAISING FIRE? STRAFE TO EVADE.","E AT THE STAND RIGHT OF THE DJ FOR PERKS."]
				if game.pad.active:
					lines[3] = "LS  MOVE   RS  LOOK   CLICK LS  SPRINT"
					lines[4] = "A   JUMP   B   CROUCH   LT AIM   RT FIRE"
					lines[5] = "X   RELOAD   LB / RB   SWITCH WEAPON"
					lines[6] = "R3  BUY / OPEN   MENU  PAUSE"
					lines[7] = "R3  BUY ARMOR   D-PAD DOWN  REPAIR"
					lines[8] = "Y   THROW GRENADE   D-PAD DOWN AT AMMO"
					lines[13] = "R3 AT THE STAND RIGHT OF THE DJ FOR PERKS."
				for i in lines.size():
					text(101,53+11*i,lines[i],SUN if i in [0,8,13] else PAPER)
			"results":
				center(34,"BENCHMARK",ICE,2)
				text(100,75,"ENEMIES   AVG FPS   MIN FPS    P95 MS   RSS MB",SUN)
				for i in game.bench.rows.size():
					var r = game.bench.rows[i]
					text(100,95+20*i,"%2d       %7.1f   %7.1f   %7.2f   %6.1f" % [r.enemies,r.avg_fps,r.min_fps,r.p95_ms,r.peak_sampled_rss_kib/1024.0])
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
	var dest = Rect2(tip-PIVOT*VIEW_SCALE,FRAME_SIZE*VIEW_SCALE)
	draw_texture_rect_region(texture,dest,source)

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
	var w = game.weapon
	var p = game.player
	var waves = game.waves
	game.effects.draw(self,game.cam)
	var bonuses = game.bonuses
	var speaker = bonuses.speaker_active()
	if p.dance<=0 and not speaker:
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
		var red = Color(1,0.06,0.19,p.pain*0.58)
		for j in 4:
			draw_rect(Rect2(j*3,j*3,480-j*6,270-j*6),red,false,3)
			red.a *= 0.63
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
	text(16,29,"ON AIR" if game.grid.arena else "%02d LEFT" % remaining,DIM)
	var floor_name = "THE VOID" if game.grid.arena else "1F  NOVA"
	if p.pos.y>=56:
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
	if p.venom>0:
		box(9,194,110,16,GLASS)
		text(15,197,"VENOM  -18% SPEED",Color.GREEN_YELLOW)
		box(15,206,98*p.venom/1.85,2,Color.GREEN_YELLOW)
	box(368,9,103,23,GLASS)
	text(374,14,"$%06d" % game.money.points,SUN,2)
	box(368,34,103,15,GLASS)
	text(374,38,"[G] GRENADES %d/%d" % [w.grenades,w.GRENADE_CAP],ICE if w.grenades else DIM)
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
	text(339,234,"SUPER SPEAKER" if speaker else w.NAMES[w.slot]+"  +"+str(w.level[w.slot]),ICE if speaker else w.accent())
	if speaker:
		text(339,245,"BASS",PAPER,2)
	elif w.slot==4:
		text(339,245,"MELEE",PAPER,2)
	else:
		text(339,245,"%02d / %03d" % [w.mags[w.slot],w.reserve[w.slot]],SUN if w.mags[w.slot]<=3 else PAPER,2)
	if not speaker and w.blast_mod[w.slot]:
		text(435,248,"BLAST",SUN)
	if not speaker and p.dance<=0 and w.loading>0:
		center(158,"RELOADING",PAPER)
		box(211,168,58*(1-w.loading/w.reload_duration()),2,ICE)
	elif not speaker and p.dance<=0 and w.slot!=4 and w.mags[w.slot]==0:
		center(158,"R  RELOAD" if w.reserve[w.slot]>0 else "EMPTY  /  5  BLADE",SUN)
	if game.interaction.prompt!="":
		var t = game.interaction.prompt
		box(232-3*t.length(),182,16+6*t.length(),17,GLASS)
		center(187,t,ICE)
	if game.timer>0:
		var special_break = waves.rest>0 and waves.ANNOUNCEMENTS.has(waves.wave+1)
		center(112 if special_break else 67,game.message,SUN)
	if game.grid.arena:
		showtime.stage_hud(self)
	if waves.cache.visible:
		var offset = waves.CACHE_POS-p.pos
		center(82,"CACHE   %dM%s" % [ceili(offset.length()),"   /   OPEN YARD GATE" if not game.grid.costs.has(Vector2i(waves.CACHE_POS)) else ""],SUN)
		var dir = offset.normalized().rotated(-p.yaw)
		var tip = Vector2(240,101)
		draw_colored_polygon(PackedVector2Array([tip+dir*7,tip-dir*4+dir.orthogonal()*4,tip-dir*4-dir.orthogonal()*4]),SUN)
	showtime.banner(self)

func _draw():
	if game==null:
		return
	if game.mode=="play":
		hud()
	else:
		menus()
	if game.settings.values[7]:
		text(426,37,"%3d FPS" % Engine.get_frames_per_second(),ICE)
