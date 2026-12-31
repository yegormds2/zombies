extends RefCounted

# Draw on the unscaled HUD. The game's physics clock freezes every animation
# when a shop or pause menu is open.
const HAND = preload("res://art/dance.png")
const SPIDER = preload("res://art/enemies/spider.png")
const MAGE = preload("res://art/enemies/mage.png")
const DJ = preload("res://art/enemies/dead_air.png")
const DISCS = preload("res://art/encore.png")

func banner(ui):
	var game = ui.game
	var w = game.waves
	var upcoming = w.wave+1 if w.rest>0 else w.wave
	if not w.ANNOUNCEMENTS.has(upcoming):
		return
	var t = w.BREAK-w.rest
	var out = smoothstep(0,0.66,w.elapsed) if w.rest<=0 else 0.0
	if out>=1:
		return
	var title = w.ANNOUNCEMENTS[upcoming][0]
	if upcoming==20:
		var fade = smoothstep(w.BANNER_DELAY,0.85,t)*(1-out)
		var y0 = 106-48*smoothstep(1.9,3.3,t)-(1-fade)*170
		ui.box(35,y0-10,410,61,ui.GLASS)
		ui.box(35,y0-10,410,2,ui.ICE)
		ui.box(35,y0+49,410,2,ui.ROSE)
		ui.center(y0,title,ui.PAPER,4)
		ui.center(y0+34,"03   /   ROOFTOP    >    LUNAR OUTPOST 07",ui.SUN)
		return
	if upcoming==15:
		var slide = smoothstep(w.BANNER_DELAY,0.8,t)*(1-out)
		if slide<=0:
			return
		var cy = 108-49*smoothstep(1.8,3.4,t)-100*(1-slide)
		ui.box(19,cy-11,442,65,ui.GLASS)
		for i in 30:
			var y0 = cy-11+fposmod(i*19+t*54,49)
			ui.text(27+i*14,y0,"01"[i%2],Color("235348"))
		ui.box(19,cy-11,442,2,game.matrix.GREEN)
		ui.box(19,cy+52,221,2,game.matrix.BLUE)
		ui.box(240,cy+52,221,2,game.matrix.RED)
		ui.center(cy+2,title,ui.INK,4)
		ui.center(cy,title,game.matrix.GREEN,4)
		ui.center(cy+37,"ONE CHOICE   /   TWO FUTURES",ui.PAPER)
		return
	var spider = upcoming==5
	var duel = upcoming==10
	var tint = Color("87ff69") if spider else (ui.SUN if duel else Color("d276ff"))
	var icon = SPIDER if spider else (DJ if duel else MAGE)
	if upcoming==11:
		tint = Color("ff7538")
		icon = preload("res://art/enemies/dragon0.png")
	var rise = smoothstep(w.BANNER_DELAY,0.85,t)
	if rise<=0:
		return
	var pulse = game.runtime*6.7
	var y = roundi(104-110*(1-rise)-43*smoothstep(1.9,3.3,t)-65*out)
	var x = 240+roundi(sin(game.player.yaw)*9)
	var strength = rise*(1-out)
	var width = roundi((title.length()*12+56)*strength)
	ui.box(x-width,y-10,width*2,55,Color(0.04,0.02,0.12,0.88*strength))
	for s in [-1,1]:
		var edge = x+s*width
		ui.box(x-width,y-10 if s<0 else y+43,width*2,2,Color(tint,strength))
		for j in 5:
			var size = roundi(4+absf(sin(pulse+0.66*j))*11)
			ui.box(edge+s*(4+j*4),y+14-size,2,size*2,Color(ui.ROSE,strength))
		var frame = int(game.runtime*6)%2
		var cell = Vector2(96,96) if duel else Vector2(48,64)
		var xx = x+s*(title.length()*12+27+roundi(out*105))
		var yy = y+roundi(sin(pulse+s)*4)
		var dims = Vector2(46,46) if duel else Vector2(39,52)
		if upcoming==11:
			cell = Vector2(96,64)
			dims = Vector2(54,36)
		if spider:
			dims = Vector2(47,44)
			ui.box(xx,0,1,maxi(0,yy+12),Color(tint,0.65*strength))
		ui.draw_texture_rect_region(icon,Rect2(Vector2(xx,yy+12)-dims*0.5,dims),Rect2(Vector2(frame*cell.x,0),cell),Color(1,1,1,strength))
	for i in title.length():
		var enter = smoothstep(0.2+i*0.043,0.6+i*0.043,t)
		var dx = i-title.length()*0.5
		var px = x+roundi(dx*(24+out*26))
		var py = roundi(y+sin(pulse-i*0.64)*2-55*(1-enter)+out*(80 if i%2 else -80))
		var a = enter*(1-out)
		ui.text(px+2,py+4,title[i],Color(ui.ROSE,a),4)
		ui.text(px-1,py+1,title[i],Color(tint,a),4)
		ui.text(px,py-1,title[i],Color(ui.PAPER,a*0.86),4)
	if w.rest>0:
		var tip = "JUMP THE BITE" if spider else ("DODGE THE BEAT" if duel else "STRAFE THE FIRE")
		if upcoming==11:
			tip = "DODGE THE BREATH  /  WATCH THE SKY"
		ui.text(x-3*tip.length(),y+33,tip,Color(tint,strength))
	elif duel:
		warp(ui,1-out)

func warp(ui,amount):
	for i in 32:
		var ray = Vector2.RIGHT.rotated(i*TAU/32)
		var r = 18+(1-amount)*232+i%4*9
		ui.draw_line(Vector2(240,135)+ray*r,Vector2(240,135)+ray*(r+95),ui.ROSE if i%2 else ui.ICE,3)
	ui.box(0,0,480,270,Color(0.64,0.16,1,amount*0.45))

func stage_hud(ui):
	var game = ui.game
	var stage = game.stage
	var boss = stage.boss
	var color = stage.COLORS[stage.phase]
	ui.box(117,8,246,26,ui.GLASS)
	ui.center(11,"DJ DEAD AIR   /   %d   %s" % [stage.phase+1,stage.PHASES[stage.phase]],color)
	ui.box(122,22,236,7,Color("5a194e"))
	ui.box(122,22,236.0*boss.hp/boss.max_hp,7,color)
	for x in [200,279]:
		ui.box(x,22,2,7,ui.INK)
	if stage.shield>0:
		ui.center(40,"REMIXING   /   SHIELDED",ui.SUN)
	elif boss.windup>0:
		var note = stage.attack==0
		ui.box(149,35,182,15,ui.GLASS)
		var hint = "SHOOT THE LIT DECK" if stage.deck.visible else ("NOTE   /   STEP ASIDE" if note else "VINYL   /   JUMP")
		ui.center(39,hint,ui.ROSE if note else ui.ICE)
		ui.draw_texture_rect_region(DISCS,Rect2(131,34,17,17),Rect2(0,32*stage.attack,32,32))
	if game.player.dance>0:
		var left = game.player.dance
		var beat = (3.0-left)*TAU*game.audio.BOSS_BPM/60
		for s in [-1,1]:
			var pos = Vector2(240+s*(132+sin(beat)*22),201+s*cos(beat)*17)
			ui.draw_set_transform(pos,s*0.18+sin(beat)*0.17,Vector2(-s,1))
			ui.draw_texture_rect_region(HAND,Rect2(-55,-66,110,148),Rect2(int(beat*0.62)%4*48,0,48,64))
			ui.draw_set_transform(Vector2.ZERO,0,Vector2.ONE)
		ui.box(148,156,184,30,ui.GLASS)
		ui.center(160,"DANCE!   %.1f" % left,ui.ROSE,2)
		ui.box(155,179,170*left/3,3,ui.ICE)
