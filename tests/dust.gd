extends RefCounted

func run(game,suite):
	game.menu("maps")
	game.ui.keypress(KEY_DOWN)
	await game.get_tree().process_frame
	game.ui.keypress(KEY_ENTER)
	suite.check(game.mode=="difficulty" and game.selected_map==game.Dust,"dust map selection")
	game.ui.keypress(KEY_ENTER)
	await game.get_tree().process_frame
	suite.check(game.on_dust() and not game.club.visible and game.cam.environment==game.district.sky,"dust scene")
	var g = game.grid
	var p = game.player
	suite.check(g.zone(p.pos,p.ground)=="T BASE" and g.clear_at(g.start,0.23),"dust base")
	suite.check(g.costs.size()==g.links.size() and g.spawns.size()>30,"all streets reachable")
	for tile in g.shops:
		var usable = false
		for d in g.DIRS:
			if g.cells.has(tile+d):
				p.pos = g.center(tile+d)
				p.ground = g.floor_at(p.pos)
				p.yaw = Vector2.UP.angle_to(-Vector2(d))
				game.interaction.scan(game)
				if game.interaction.code==g.shops[tile]:
					usable = true
					break
		suite.check(usable,"dust shop "+str(tile))
	var mid = Vector2(28.5,21.5)
	g.rebuild(mid,0)
	suite.check(g.costs[Vector2i(mid)]>30,"no path through bridge slab")
	suite.check(g.wall(mid,Vector2.RIGHT,4,2,1)==2 and g.wall(mid,Vector2.DOWN,4,6,-1)==1.5,"bridge shot blockers")
	for path in [[Vector2(23.5,21.5),Vector2.RIGHT,0.0],[Vector2(28.5,25.5),Vector2.UP,4.5]]:
		var pos = path[0]
		var ground = path[2]
		for i in 80:
			pos = g.slide(pos,path[1]*0.1,0.23,ground)
			ground = g.standing_floor(pos,ground)
		suite.check(pos.distance_to(path[0]+path[1]*8)<0.002 and ground==path[2],"bridge crossing")
	# A pursuer in the tunnel should not bite through the deck, then
	# should follow its target across the lower road.
	p.pos = mid
	p.ground = g.DECK
	g.rebuild(p.pos,p.ground)
	game.pool.spawn(mid,1,1,0.0)
	var runner = game.pool.live.back()
	suite.check(not runner.can_touch(game,Vector2.ZERO,0),"no bite through deck")
	p.pos = Vector2(36.5,21.5)
	p.ground = 0
	g.rebuild(p.pos,p.ground)
	for i in 155:
		runner.move(1.0/60,game)
	suite.check(runner.pos.x>34 and runner.ground==0,"runner uses tunnel")
	game.start()
	suite.check(game.on_dust() and game.player.pos==g.start and game.waves.wave==0,"dust restart")
	check_roster(game,suite)
	game.start()
	var w = game.waves
	for upcoming in w.ANNOUNCEMENTS:
		var card = w.briefing(upcoming)
		var stats = game.Dust.Roster.TYPES[card[0]]
		suite.check(stats.debut==upcoming,"dust banner matches debut "+stats.name)
		suite.check(card[1].length()<=15 and card[2].length()<=31,"dust banner fits "+stats.name)
	suite.check(w.briefing(4).is_empty() and w.briefing(5)[2].contains("WARDEN"),"dust joint warning")
	suite.check(w.briefing(10)[0]==game.Dust.Roster.WARDEN and w.briefing(15)==w.briefing(10),"recurring warden warning")
	for wave in range(1,12):
		w.update(10,game,50)
		suite.check(w.wave==wave and game.pool.live.size()==1,"dust wave "+str(wave))
		if wave==8:
			suite.check(w.ANNOUNCEMENTS[8][0]==4 and game.pool.live[0].kind==4,"dust mage banner and debut on wave 8")
		if wave%5==0:
			var boss = w.warden.body
			suite.check(boss!=null and boss.elite,"warden spawn")
			game.hit_enemy(boss,ceili(boss.max_hp*0.55))
			w.update(0,game,50)
			suite.check(w.warden.enraged and boss.speed>3,"warden rage")
			await game.get_tree().process_frame
		for i in 45:
			if w.rest>0: break
			for enemy in game.pool.live.duplicate():
				game.hit_enemy(enemy,enemy.hp)
			w.update(1,game,50)
		suite.check(w.rest>0 and w.warden.body==null,"dust wave clear")
	game.menu("enemies")
	game.ui.index = game.ui.gallery.size()
	game.ui.keypress(KEY_ENTER)
	game.ui.keypress(KEY_ENTER)
	await game.get_tree().process_frame
	suite.check(game.ui.gallery.dust and game.ui.gallery.opened==0,"dust gallery")
	game.ui.index = game.ui.gallery.size()
	game.ui.keypress(KEY_ENTER)
	game.menu("maps")
	game.ui.keypress(KEY_ENTER)
	game.ui.keypress(KEY_ENTER)
	suite.check(not game.on_dust() and game.club.visible and game.cam.environment==game.club.night,"dust back to club")
	game.pool.spawn(game.grid.start,3,8)
	suite.check(game.pool.live[0].role==3 and game.pool.live[0].sprite.texture==game.ClubNova.Roster.TYPES[3].textures[0],"club roster restored")
	game.menu("main")

func check_roster(game,suite):
	var roster = game.Dust.Roster
	var first = {}
	var valid = true
	for wave in range(1,101):
		for i in 5+wave*3:
			var id = roster.pick(wave,i)
			if not first.has(id):
				first[id] = wave
			if (id==roster.WARDEN)!=(i==0 and wave%5==0):
				valid = false
	suite.check(valid and first=={0:1,1:2,2:3,3:5,4:8,6:5,7:11},"dust debuts and sole boss")
	var pool = game.pool
	var p = game.player
	var fx = game.effects
	for id in roster.TYPES:
		pool.spawn(p.pos+Vector2.UP*5,id,roster.TYPES[id].debut)
		var e = pool.live.back()
		suite.check(e.kind==id and e.sprite.texture==roster.TYPES[id].textures[0],"dust sprite "+str(id))
	pool.reset()
	pool.spawn(p.pos+Vector2.UP*0.8,3,5)
	pool.live[0].attack = 0
	pool.update(0.02,game,false)
	suite.check(p.venom>0 and p.shock==0,"scorpion sting")
	for id in [7,4]:
		pool.reset()
		p.venom = 0
		p.shock = 0
		p.pain = 0
		p.hp = 100
		pool.spawn(p.pos+Vector2.UP*5,id,roster.TYPES[id].debut)
		var e = pool.live[0]
		for i in 95:
			e.move(1.0/60,game)
		var orb = fx.orbs[0]
		suite.check(orb.life>0 and orb.electric==(id==7) and not orb.dragon,"projectile type "+str(id))
		for i in 75:
			fx.update(1.0/60,game)
		suite.check(p.hp<100 and (p.shock>0)==(id==7) and p.venom==0,"projectile impact "+str(id))
