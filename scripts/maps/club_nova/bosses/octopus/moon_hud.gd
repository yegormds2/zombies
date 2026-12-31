extends RefCounted

func bar(ui,y,label,ratio,tint):
	ui.box(122,y,236,21,ui.GLASS)
	ui.center(y+3,label,tint)
	ui.box(128,y+14,224,3,ui.DIM)
	ui.box(128,y+14,224*ratio,3,tint)

func flight(ui,t,back):
	var f = clampf(t/10.0,0,1)
	for i in 84:
		var axis = Vector2.from_angle(i*2.4)
		var r = fposmod(i*38.14+t*t*4.2,260)
		var pos = Vector2(240,135)+axis*(r+17)
		ui.draw_line(pos,pos+axis*(1+f*r*0.12),Color(ui.ICE,0.5*f+0.18),1)
	ui.box(0,0,480,29,ui.GLASS)
	ui.text(13,11,"NOVA   /   07",ui.ICE)
	ui.center(11,"LUNA   >   EARTH" if back else "EARTH   >   LUNA")
	ui.text(396,11,"T + %04.1f S" % t,ui.SUN)
	ui.box(0,223,480,47,ui.GLASS)
	ui.text(17,235,"DIST    %06d KM" % int(384400*f*f),ui.ICE)
	ui.text(345,235,"SPEED   %05d KM/S" % int(76880*f),ui.SUN)
	ui.center(235,"ORBITAL TRANSFER")
	ui.box(17,251,446,4,ui.DIM)
	ui.box(17,251,446*f*f,4,ui.ICE)
	for i in 11:
		ui.box(17+i*44.5,250,1,6,ui.INK)

func scene(ui,m):
	var game = ui.game
	var t = m.time
	match m.state:
		m.WATCH:
			ui.box(105,18,270,42,ui.GLASS)
			ui.center(25,"WATCH THE MOON",ui.ICE,2)
			ui.center(45,"AUTO LOCK   /   %02d" % maxi(0,ceili(10-t)),ui.SUN)
			var ray = game.cam.basis.inverse()*m.MOON_DIR
			var axis = Vector2(ray.x,-ray.y).normalized()
			arrow(ui,axis,ui.SUN)
			ui.draw_arc(Vector2(240,135),5,0,TAU,20,ui.PAPER)
		m.FLIGHT,m.RETURN: flight(ui,t,m.state==m.RETURN)
		_:
			ui.box(0,0,480,24,ui.INK)
			ui.box(0,245,480,25,ui.INK)
			if m.state==m.LAND:
				ui.center(253,"SEA OF SILENCE   /   LUNAR OUTPOST 07",ui.ICE)
			elif m.state==m.LIFTOFF:
				ui.center(253,"CREW   02 / 02      DESTINATION   EARTH",ui.SUN)
			elif m.state==m.FINALE:
				if t<2:
					ui.center(253,"DJ   /   YOU CAME BACK FOR ME!",ui.SUN)
				elif t>5.4:
					ui.center(253,"LAST NIGHT ON THE MOON",ui.ICE)
				if absf(t-4.56)<0.4:
					ui.box(0,24,480,221,Color(1,0.86,0.72,0.62*(1-absf(t-4.56)/0.4)))

func arrow(ui,axis,color):
	var tip = Vector2(240,135)+axis*37
	var side = axis.orthogonal()*5
	ui.draw_colored_polygon(PackedVector2Array([tip+axis*8,tip-axis*5-side,tip-axis*2,tip-axis*5+side]),color)

func guide(ui,m,label,action=""):
	var g = ui.game
	var pos = g.player.pos
	var target = m.target()
	var close = action!="" and m.in_reach(g)
	if close:
		label = ("[R3] " if g.pad.active else "[E] ")+action
	else:
		var waypoint = m.land.guide(pos,target)
		arrow(ui,(waypoint-pos).normalized().rotated(-g.player.yaw),ui.SUN)
		label += "   /   %02d M" % ceili(pos.distance_to(target))
	ui.box(240-label.length()*3-6,86,label.length()*6+12,15,ui.GLASS)
	ui.center(90,label,ui.ICE if close else ui.SUN)

func combat(ui,m):
	var game = ui.game
	var p = game.player
	var count = game.waves.pending+game.pool.live.size()
	match m.state:
		m.BLASTERS,m.SABERS,m.HOUNDS,m.MIXED:
			var name = ["BLASTERS","SABERS","HOUNDS","MIXED ASSAULT"][m.state-m.BLASTERS]
			bar(ui,10,"%s   /   %02d LEFT" % [name,count],float(count)/m.wave_size,ui.ICE)
			if m.time<2:
				ui.center(85,name,ui.SUN,2)
		m.DROP: guide(ui,m,"BOMB   /   OUTSIDE","TAKE BOMB")
		m.PLANT: guide(ui,m,"REACTOR   /   BASE 2F","PLANT BOMB")
		m.RUN:
			var safe = m.land.safe(p.pos)
			bar(ui,10,("SAFE" if safe else "EVACUATE")+"   /   %02d S" % ceili(m.FUSE-m.time),1-m.time/m.FUSE,ui.ICE if safe else ui.ROSE)
			if not safe:
				guide(ui,m,"RUN OUTSIDE TO SAFETY")
		m.RUINS:
			if m.time<1.7:
				ui.box(0,0,480,270,Color(1,0.7,0.32,0.72*(1-m.time/1.7)))
			else:
				guide(ui,m,"DJ MAP   /   RUINS","TAKE DJ MAP")
		m.SEARCH:
			guide(ui,m,"FIND DJ   /   EAST CRATER")
			# North-up chart of both sectors and the joining corridor.
			ui.box(10,90,86,57,ui.GLASS)
			ui.draw_rect(Rect2(13,96,46,46),ui.DIM,false)
			ui.draw_rect(Rect2(59,104,32,31),ui.ICE,false)
			ui.box(57,116,5,8,ui.INK)
			ui.text(73,109,"DJ",ui.SUN)
			var dot = Vector2(13,96)
			ui.draw_circle(dot+m.Grid.DJ,2.1,ui.ROSE)
			ui.draw_circle(dot+p.pos,1.8,ui.ICE)
			ui.draw_line(dot+p.pos,dot+p.pos+p.forward()*5,ui.ICE)
		m.UFO:
			bar(ui,8,"MOON INVADERS   /   %d HITS LEFT" % m.hits,float(m.hits)/m.HITS,ui.ROSE)
			bar(ui,31,"DEFEND DJ   /   %d HP" % m.dj_hp,float(m.dj_hp)/m.DJ_MAX,ui.ICE)
			if m.time<2.2:
				ui.center(84,"MOON INVADERS",ui.SUN,2)
			elif m.loaded:
				ui.box(132,86,216,15,ui.GLASS)
				ui.center(90,"AIM UP AT UFO    "+("[RT]" if game.pad.active else "[LMB]")+" FIRE",ui.SUN)
				var ray = game.cam.basis.inverse()*(m.saucer.position-game.cam.position)
				if ray.z>0 or Vector2(ray.x,ray.y).length()>3.5:
					arrow(ui,Vector2(ray.x,-ray.y).normalized(),ui.ROSE)
			elif m.charge.visible:
				guide(ui,m,"PICK UP BLAST CHARGE")
			else:
				ui.box(158,86,164,15,ui.GLASS)
				ui.center(90,"DJ PREPARING NEXT CHARGE",ui.SUN)
			for shot in m.plasma:
				if p.pos.distance_to(Vector2(shot.target.x,shot.target.z))<4.5:
					ui.center(109,"PLASMA   /   MOVE!",ui.ROSE,2)
					break
		m.CRASH: ui.center(90,"UFO DOWN",ui.SUN,2)
		m.OCTOPUS:
			bar(ui,10,"OCTOPUS   /   USE YOUR WEAPONS",float(m.octo.hp)/m.octo.max_hp,ui.ROSE)
			var dir = p.pos.direction_to(m.octo.pos).rotated(-p.yaw)
			if dir.y> -0.7:
				arrow(ui,dir,ui.ROSE)
		m.KEY: guide(ui,m,"KEY ACQUIRED   /   FREE DJ","UNLOCK CAGE")
		m.ESCORT: guide(ui,m,"ESCORT DJ TO ROCKET","BOARD WITH DJ")
