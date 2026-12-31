extends RefCounted

const LAUNCHER = preload("res://art/weapons/launcher.png")

func portal(ui,m):
	if m.transition<=0:
		return
	var amount = m.transition/0.42
	for i in 40:
		var h = (0.67+0.33*cos(i*13.1))*amount*280
		ui.box(i*12,0,12,h,Color("082437"))
		ui.box(i*12,h,12,3,m.GREEN)
	ui.box(0,0,480,270,Color(0.2,1,0.82,amount*0.32))

func desk(ui,m):
	var pad = ui.game.pad.active
	var click = "[RT]" if pad else "[LMB]"
	var tint = ui.ICE
	ui.box(0,0,480,36,ui.GLASS)
	ui.box(0,229,480,41,ui.GLASS)
	if m.state==m.CHOICE:
		ui.center(6,"THE SWITCHMAN",m.GREEN)
		ui.center(21,"MAKE A CHOICE. BLUE ONE OR RED ONE?")
		if m.focus>=0:
			tint = m.PILL_COLORS[m.focus]
			ui.center(235,"BLUE   /   A QUIET LIFE" if m.focus==0 else "RED   /   OPEN WAR",tint)
			ui.center(251,click+"  TAKE PILL")
		else:
			ui.center(238,"AIM AT A PILL TO PREVIEW YOUR FUTURE",m.GREEN)
			ui.center(252,"BLUE                          RED",ui.DIM)
	elif m.state==m.OFFICE:
		ui.center(6,"NOVA SOFTWARE    /    BUGS FIXED   %02d / %02d" % [m.fixed,m.BUG_GOAL],m.GREEN)
		ui.box(110,21,260,6,ui.INK)
		ui.box(110,21,260*m.fixed/float(m.BUG_GOAL),6,m.GREEN)
		ui.center(237,click+"  FIX BUG      /      AIM RIGHT FOR COFFEE")
		if m.coffee>0:
			ui.center(251,"COFFEE BREAK   /   %d" % ceili(m.coffee),ui.SUN)
		elif m.focus==m.bugs.size():
			ui.center(251,click+"  DRINK COFFEE   /   +25 HP",ui.SUN)
		else:
			ui.center(251,"LOOK AROUND WITH THE RIGHT STICK" if pad else "MOVE MOUSE TO LOOK AROUND",ui.DIM)
	else:
		ui.center(13,"INCOMING CALL   /   LINE 15",m.GREEN)
		ui.center(236,"TIME TO ESCAPE THE MATRIX.",m.GREEN)
		ui.center(250,"YOU WON THIS BATTLE.")
	if m.state!=m.ESCAPE:
		ui.draw_circle(Vector2(240,135),4,ui.INK)
		ui.draw_circle(Vector2(240,135),2,tint if m.focus<0 else ui.SUN)
	portal(ui,m)

func waypoint(ui,target,label,color):
	var p = ui.game.player
	var offset = (target-p.pos).rotated(-p.yaw)
	var dist = offset.length()
	ui.box(157,184,166,17,ui.GLASS)
	ui.center(189,"%s   %d M" % [label,ceili(dist)],color)
	var dir = offset.normalized()
	var at = Vector2(240,135)+dir*39
	if dist>0.1:
		ui.draw_colored_polygon(PackedVector2Array([at+dir*7,at-dir*5+dir.orthogonal()*5,at-dir*5-dir.orthogonal()*5]),color)

func combat(ui,m):
	var game = ui.game
	var live = game.pool.live
	var p = game.player
	ui.box(119,7,242,31,ui.GLASS)
	if m.state==m.PHONE_CALL:
		ui.center(12,"INCOMING CALL",m.GREEN)
		ui.center(25,"FIND THE PHONE BOOTH")
		if p.pos.distance_to(m.PHONE)<2.15:
			ui.center(187,"[R3] ANSWER" if game.pad.active else "[E] ANSWER",m.GREEN,2)
		else:
			waypoint(ui,m.PHONE,"PHONE",m.GREEN)
	elif not live.is_empty():
		var e = live[0]
		var label = "01   /   AGENT MARSHAL"
		var fraction = float(e.hp)/e.max_hp
		if m.state==m.COPIES:
			label = "02   /   COPIES LEFT   %02d / 10" % live.size()
			fraction = live.size()/10.0
		if m.state==m.GIANT:
			label = "03   /   TITAN    %d RPG HITS LEFT" % e.hp
			if m.has_launcher():
				ui.center(183,"[RT] FIRE RPG" if game.pad.active else "[LMB] FIRE RPG",m.GREEN)
			elif m.marker.visible:
				waypoint(ui,Vector2(m.marker.position.x,m.marker.position.z),"RPG",m.GREEN)
			elif not m.rocket.visible:
				ui.center(190,"WAIT FOR THE NEXT RPG DROP",ui.SUN)
			var distance = p.pos.distance_to(Vector2(m.wave_ring.position.x,m.wave_ring.position.z))-m.ring_radius
			if m.wave_ring.visible and not m.ring_passed and distance<3.5:
				ui.center(78,"JUMP NOW",ui.ROSE,2)
			elif e.windup>0:
				ui.center(78,"STOMP INCOMING",ui.SUN)
		ui.center(12,label,m.GREEN)
		ui.box(126,26,228,5,ui.INK)
		ui.box(126,26,228*fraction,5,ui.ROSE)
	portal(ui,m)

func launcher(ui):
	ui.draw_texture_rect(LAUNCHER,Rect2(253,153,187,140),false)
