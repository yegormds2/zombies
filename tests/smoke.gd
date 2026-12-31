extends RefCounted

var failures = 0

func check(ok,label):
	if not ok:
		failures += 1
		push_error("FAIL  "+label)

func run(game):
	club_roster(game)
	await difficulty_modes(game)
	await preload("res://tests/dust.gd").new().run(game,self)
	await profiles(game)
	await new_menus(game)
	dragon_flight(game)
	fire_slide(game)
	music_transitions(game)
	wave_music(game)
	special_wave_music(game)
	club_sound(game)
	progression(game)
	xbox_controls(game)
	wave_scenarios(game)
	large_wave(game)
	encore(game)
	await matrix_routes(game)
	await moon_route(game)
	powerup_drops(game)
	await perk_bar(game)
	survival(game)
	grenades(game)
	await defenses(game)
	blast_mod(game)
	ammo_upgrades(game)
	weapon_mod_feedback(game)
	game.start()
	var grid = game.grid
	var w = game.weapon
	var pool = game.pool
	var p = game.player
	check(grid.clear_at(p.pos,0.23),"spawn")
	check(is_equal_approx(grid.wall(p.pos,p.forward(),30),10.5),"north wall")
	check(not grid.costs.has(Vector2i(1,8)),"bar locked")
	game.money.points = 99999
	p.pos = Vector2(9.5,14.5)
	p.yaw = -PI/2
	game.interaction.scan(game)
	check(game.interaction.code=="E","door prompt")
	game.money.purchase("E",game)
	check(grid.costs.has(Vector2i(1,8)) and not game.club.gates.E.visible,"bar open")
	for code in grid.GATES:
		if code != "E":
			game.money.purchase(code,game)
	check(grid.costs.size()==grid.cells.size(),"full map navigation")
	for code in ["S","R","T","U"]:
		game.money.purchase(code,game)
	check(w.owned.count(true)==5 and w.level[2]==1,"purchases")
	check(p.hurt(21) and not p.hurt(21),"hit protection")
	game.money.purchase("H",game)
	check(p.hp==79 and p.armor==50,"armor purchase does not heal")
	game.start()
	w = game.weapon
	check(game.club.gates.E.visible and game.money.points==250 and not w.owned[1],"restart")
	check(game.club.gates.V.visible and game.club.gates.L.visible and game.grid.doors.has(Vector2i(11,27)) and game.grid.doors.has(Vector2i(6,48)),"restart locks upper floors")
	pool.spawn(Vector2(15.5,16.5),0,1)
	w.fire(game)
	check(w.mags[0]==11 and game.money.kills==1,"headshot")
	w.refill(game.audio)
	w.tick(2.0,game.audio)
	check(w.mags[0]==12 and w.reserve[0]==71,"reload")
	game.waves.update(4.5,game,1)
	game.waves.update(4.5,game,1)
	check(pool.live.size()==1 and game.waves.pending==7,"queue cap")
	game.eliminate(pool.live[0],false)
	game.waves.update(0.1,game,1)
	check(pool.live.size()==1 and game.waves.pending==6,"queue resumes")
	for i in 4:
		game.settings.values[1] = i
		game.resize()
		var expected = game.settings.SIZES[i] if i<3 else Vector2i(game.screen.size)
		check(game.view.size==expected,"preset "+str(i))
	expansion(game)
	aiming(game)
	game.start(true)
	for i in game.bench.LOADS.size():
		game.bench.phase = i
		game.bench.begin_stage(game)
		for j in 120:
			game.bench.elapsed += 1.0/60
			game.bench.simulate(1.0/60,game)
		check(game.pool.dragons>0 and game.player.hp==100 and game.effects.patches.size()>0,"benchmark fire effects and dragons")
		check(pool.live.size()==game.bench.LOADS[i],"crowd")
		for e in pool.live:
			check(game.grid.clear_at(e.pos,0.205),"collision")
	game.start()
	game.money.purchase("H",game)
	game.weapon.reserve[0] -= 12
	game.pickups.drop(game.player.pos,game.player.ground)
	game.damage(7,game.player.pos+Vector2.RIGHT,4)
	game.weapon.fire(game)
	for frame in 3:
		await game.get_tree().process_frame
	game.menu("main")
	print("NEON SMOKE  ",failures," failures")
	await game.shutdown(1 if failures else 0)

func club_roster(game):
	var roster = game.ClubNova.Roster
	var pool = game.pool
	for kind in roster.TYPES:
		var stats = roster.TYPES[kind]
		for texture in stats.textures:
			check(pool.spawn(Vector2.ZERO,kind,1),"spawn species %d" % kind)
			var enemy = pool.live.back()
			check(enemy.sprite.texture==texture,"sprite variant %d" % kind)
			check(enemy.max_hp==roundi(stats.hp*pool.health_percent/100.0),"base health %d" % kind)
	pool.reset()

func new_menus(game):
	var ui = game.ui
	var music = ui.music
	game.menu("main")
	ui.index = 6
	ui.keypress(KEY_ENTER)
	ui.index = 7
	ui.keypress(KEY_ENTER)
	await game.get_tree().process_frame
	check(game.mode=="enemies" and ui.gallery.opened==7,"dragon gallery description")
	ui.index = ui.gallery.MARSHAL
	ui.keypress(KEY_ENTER)
	await game.get_tree().process_frame
	check(ui.gallery.opened==ui.gallery.MARSHAL,"marshal gallery description")
	game.back()
	game.back()
	ui.index = 7
	ui.keypress(KEY_ENTER)
	ui.index = 1
	ui.keypress(KEY_ENTER)
	await game.get_tree().process_frame
	check(game.mode=="music" and game.audio.preview.playing,"music preview")
	ui.index = music.TRACKS.find(game.matrix.CALM)
	ui.keypress(KEY_RIGHT)
	check(game.audio.run_bpm==80 and game.audio.run_music.stream==game.matrix.CALM,"select blue route music")
	ui.index = music.IMPORT
	ui.keypress(KEY_ENTER)
	check(music.dialog.visible,"open audio browser")
	music.dialog.hide()
	ui.index = 1
	ui.keypress(KEY_RIGHT)
	check(game.audio.run_bpm==144 and music.selected==1,"select Static Riot")
	music.import_track(ProjectSettings.globalize_path("res://sound/dragon.ogg"),game)
	check(music.selected==music.CUSTOM and game.audio.run_music.stream==music.custom,"import Ogg")
	ui.index = music.TEMPO
	ui.keypress(KEY_LEFT)
	var saved_tempo = music.bpm
	game.save.load_profile(1)
	music.load_profile(game)
	check(music.selected==0 and music.custom==null,"profile music is independent")
	game.save.load_profile(0)
	music.load_profile(game)
	check(music.selected==music.CUSTOM and game.audio.run_bpm==saved_tempo,"restore wave track and BPM")
	music.select(0,game)
	game.back()
	check(not game.audio.preview.playing and game.audio.run_bpm==128,"restore stock wave audio")
	game.start()
	var player = game.player
	game._notification(Node.NOTIFICATION_WM_CLOSE_REQUEST)
	await game.get_tree().process_frame
	check(game.mode=="confirm" and game.confirmation=="quit","confirm window close")
	game.back()
	check(game.mode=="play" and game.player==player,"resume after cancel")
	game.menu("pause")
	ui.index = 4
	ui.keypress(KEY_ENTER)
	check(game.mode=="confirm","confirm exit to title")
	ui.keypress(KEY_LEFT)
	ui.keypress(KEY_ENTER)
	check(game.mode=="main","confirmed exit to title")

func dragon_flight(game):
	game.start()
	var dt = 1.0/60
	var p = game.player
	var pool = game.pool
	var fx = game.effects
	var textures = {}
	for i in 5:
		pool.spawn(p.pos+Vector2.UP*2,7,11)
		textures[pool.live.back().sprite.texture] = true
	pool.spawn(p.pos,0,11)
	check(textures.size()==5 and pool.live[0].hp==pool.live.back().hp,"five dragon sheets and standard HP")
	pool.reset()
	pool.spawn(p.pos+Vector2.UP*2,7,11)
	var e = pool.live[0]
	for step in 82:
		fx.update(dt,game)
		pool.update(dt,game,false)
	check(e.flight>0 and e.flight<1 and e.breath>0 and fx.embers>0 and p.hp<100,"indoor breath")
	p.pos = Vector2(31.5,15.5)
	e.pos = Vector2(37.5,15.5)
	game.grid.rebuild(p.pos)
	var launched = false
	for step in 240:
		fx.update(dt,game)
		pool.update(dt,game,true)
		for orb in fx.orbs:
			if orb.life>0 and orb.dragon:
				launched = true
				break
	check(e.flight>3 and launched and e.breath==0,"rise and throw plasma in courtyard")
	game.bonuses.ally_pos = e.pos
	game.bonuses.find_route(game)
	check(game.bonuses.target==null,"runner cannot bite flying targets at altitude")
	game.hit_enemy(e,e.hp)
	check(game.money.kills==1,"dragon reward")

func fire_slide(game):
	game.start()
	var p = game.player
	var origin = Vector2(10.5,15.5)
	var dt = 1.0/60
	p.pos = origin
	p.travel(dt,game.grid,Vector2.RIGHT,6,true,false)
	check(p.sliding==0,"crouch without sprint")
	p.cancel_slide()
	p.pos = origin
	for i in 32:
		p.travel(dt,game.grid,Vector2.RIGHT,6,true,true)
	var normal = p.pos.distance_to(origin)
	check(p.sliding==0 and normal>3 and normal<5,"one regular slide per press")
	p.cancel_slide()
	p.pos = origin
	game.money.points = 2000
	game.perks.buy(game.perks.FIRE_SLIDE,game)
	var fx = game.effects
	game.pool.spawn(origin+Vector2.RIGHT,0,12)
	var trail_target = game.pool.live[0]
	for i in 60:
		p.travel(dt,game.grid,Vector2.RIGHT,6,true,true)
		if p.slide_end:
			game.pool.spawn(p.pos+Vector2.UP*0.6,0,1)
			game.pool.spawn(p.pos+Vector2.DOWN*1.4,0,1)
		fx.update(dt,game)
		if p.slide_end:
			break
	check(p.pos.distance_to(origin)>normal*1.8 and fx.slide_blast.ring.visible,"extended fire slide")
	check(trail_target.hp<trail_target.max_hp and game.pool.live.size()==2 and game.pool.live.back().hp==66,"burn trail and point blank blast")
	p.slide_end = false
	for i in 170:
		fx.update(dt,game)
	check(fx.patches.is_empty() and not fx.slide_blast.ring.visible,"temporary fire")
	game.menu("main")

func expansion(game):
	game.start()
	var dt = 1.0/60
	var grid = game.grid
	var pool = game.pool
	var w = game.weapon
	var fx = game.effects
	var p = game.player
	for slot in 5:
		w.owned[slot] = true
		w.select(slot)
		w.tick(1.0,game.audio)
		w.fire(game)
		var count = 0
		for trail in fx.trails:
			if trail.age>=0:
				check(trail.slot==slot,"trail color")
				count += 1
		check(count==[1,8,1,1,0][slot],"trail count "+str(slot))
		fx.update(0.25,game)
	for trail in fx.trails:
		check(trail.age<0,"trails expire")
	# Each purchase opens both stairways for that floor.
	for landing in [["V",450,26.5,[11.5,21.5]],["L",700,47.5,[6.5,29.5]]]:
		var code = landing[0]
		var price = landing[1]
		var z = landing[2]
		for x in landing[3]:
			p.pos = Vector2(x,z)
			p.yaw = PI
			game.interaction.scan(game)
			check(game.interaction.code==code and "$%d" % price in game.interaction.prompt,"floor purchase prompt "+code)
			check(not grid.clear_at(p.pos+Vector2.DOWN,0.23) and grid.wall(p.pos,Vector2.DOWN,2.0)==0.5,"closed stairway "+str(x))
		game.money.points = price-1
		station_key(game,KEY_E)
		check(game.money.points==price-1 and game.club.gates[code].visible,"unaffordable floor "+code)
		game.money.points = price
		station_key(game,KEY_E)
		check(game.money.points==0 and not game.club.gates[code].visible,"floor purchase "+code)
		for x in landing[3]:
			var start = Vector2(x,z)
			var at = start
			for i in 90:
				at = grid.slide(at,Vector2(0,0.1),0.23)
			check(is_equal_approx(grid.elevation(at.y)-grid.elevation(z),4.0),"stairs "+str(x))
			check(is_equal_approx(grid.wall(start,Vector2.DOWN,9,grid.elevation(z)+1.5,0),3.5),"stair cover")
			check(grid.wall(start,Vector2.DOWN,9,grid.elevation(z)+1.5,0.5)==9,"stair aim")
	p.yaw = 0
	p.pos = Vector2(17.5,65.5)
	p.ground = 8
	grid.rebuild(p.pos)
	p.camera(game.cam)
	pool.spawn(Vector2(17.5,62.5),0,1,8)
	w.select(0)
	w.trace(game,Vector2.UP,0)
	check(pool.live.is_empty(),"upper floor hit")
	pool.spawn(grid.start,1,3)
	var runner = pool.live[0]
	for i in 1800:
		pool.update(dt,game,true)
		if runner.pos.distance_to(p.pos)<1.2:
			break
	check(runner.ground==8 and runner.pos.distance_to(p.pos)<1.2,"pursuit to roof")
	pool.reset()
	p.pos = grid.start
	p.ground = 0
	grid.rebuild(p.pos)
	pool.spawn(Vector2(15.5,14.5),3,3)
	var mage = pool.live[0]
	mage.attack = 0
	for i in 12:
		pool.update(dt,game,false)
	check(mage.windup>0 and fx.orbs[0].life==0,"visible warning")
	for i in 45:
		pool.update(dt,game,false)
	check(fx.orbs[0].life>0,"fireball cast")
	for i in 65:
		fx.update(dt,game)
	check(p.hp==78 and fx.orbs[0].life<=0,"fireball hit once")
	pool.reset()
	p.pain = 0
	fx.cast(Vector3(15.5,1,8.5),grid.at(p.pos,1))
	for i in 115:
		fx.update(dt,game)
	check(p.hp==78 and fx.orbs[0].life<=0,"wall stops fire")
	fx.cast(Vector3(15.5,1,14.5),grid.at(p.pos,1))
	p.pos.x += 2
	for i in 85:
		fx.update(dt,game)
	check(p.hp==78,"strafe avoids fire")
	p.pos = grid.start
	pool.spawn(p.pos+Vector2.UP*0.8,4,2)
	pool.live[0].attack = 0
	p.lift = 0.6
	pool.update(dt,game,false)
	check(p.venom==0,"jump over bite")
	p.lift = 0
	pool.update(dt,game,false)
	check(p.hp==69 and p.venom>1.8,"bite slow")
	p.update(0.1,grid,game.audio)
	check(p.flinch()>0,"damage animation")
	for i in 120:
		p.update(dt,grid,game.audio)
	check(p.venom==0 and p.flinch()==0,"full recovery")
	fx.cast(grid.at(p.pos+Vector2.UP,1),grid.at(p.pos,1))
	game.start()
	check(fx.orbs[0].life==0 and game.player.hp==100,"clear projectiles on restart")
	print("EXPANSION  ",grid.costs.size()," reachable tiles from spawn")

func aim_button(game,pressed):
	var event = InputEventMouseButton.new()
	event.button_index = MOUSE_BUTTON_RIGHT
	event.pressed = pressed
	game._input(event)

func aiming(game):
	var dt = 1.0/60
	for slot in 5:
		game.start()
		var w = game.weapon
		w.owned[slot] = true
		w.select(slot)
		w.tick(0.3,game.audio)
		var spread = w.spread_for(game.player)
		aim_button(game,true)
		game._physics_process(dt)
		if slot==4:
			check(w.aim==0 and game.cam.fov==72,"blade has no zoom")
			continue
		check(w.aim>0 and w.aim<1,"smooth aim")
		for i in 15:
			game._physics_process(dt)
		check(w.aim==1 and game.cam.fov<72,"zoom "+str(slot))
		check(w.spread_for(game.player)<spread,"aim spread")
		check(game.ui.muzzle()==Vector2(240,150),"aligned sight "+str(slot))
		w.fire(game)
		check(game.effects.trails[(game.effects.cursor+15)%16].start==game.ui.muzzle(),"aligned flash")
		check(game.player.kick<w.KICK[slot],"aim recoil")
		w.refill(game.audio)
		for i in 10:
			game._physics_process(dt)
		check(w.aim==0 and game.cam.fov==72,"lower while reloading")
		w.tick(2.0,game.audio)
		for i in 16:
			game._physics_process(dt)
		check(w.aim==1,"resume after reload while held")
		aim_button(game,false)
		for i in 10:
			game._physics_process(dt)
		check(w.aim==0 and game.cam.fov==72,"release aim")
		aim_button(game,true)
		w.tick(0.3,game.audio)
		w.select(4)
		game._physics_process(dt)
		check(w.aim==0 and game.cam.fov==72,"switch to blade")
	game.start()
	aim_button(game,true)
	for i in 16:
		game._physics_process(dt)
	game.menu("pause")
	game.menu("play")
	check(not game.weapon.aim_held and game.weapon.aim==0 and game.cam.fov==72,"pause clears aim")

func music_transitions(game):
	var mixer = game.audio
	mixer._process(1.0)
	check(mixer.menu_music.playing and not mixer.run_music.playing,"menu theme")
	check(mixer.menu_music.stream.loop and mixer.run_music.stream.loop,"music loops")
	check(mixer.run_music.stream!=mixer.menu_music.stream,"separate tracks")
	game.start()
	mixer._process(0.28)
	check(mixer.menu_music.playing and mixer.run_music.playing,"music crossfade")
	mixer._process(1.0)
	check(mixer.run_music.playing and not mixer.menu_music.playing,"game theme")
	mixer.volume(5,8)
	var normal = mixer.run_music.volume_db
	game.menu("pause")
	game.back_to = "pause"
	game.menu("settings")
	mixer._process(1.0)
	check(mixer.run_music.playing and mixer.run_music.volume_db<normal,"pause lowers music")
	game.menu("play")
	mixer._process(1.0)
	check(is_equal_approx(mixer.run_music.volume_db,normal),"resume volume")
	game.menu("over")
	mixer._process(0.1)
	game.start()
	mixer._process(1.0)
	check(mixer.run_music.playing and not mixer.menu_music.playing,"quick retry")
	game.menu("main")
	mixer._process(1.0)
	check(mixer.menu_music.playing and not mixer.run_music.playing,"return to menu")
	mixer.volume(0,8)
	check(mixer.run_music.volume_db<=-90 and mixer.menu_music.volume_db<=-90,"music muted")
	mixer.volume(game.settings.values[9],game.settings.values[10])
	game.back_to = "main"

func wave_music(game):
	var mixer = game.audio
	mixer.volume(5,8)
	game.start()
	mixer._process(1.0)
	var waves = game.waves
	waves.update(4.1,game,1)
	check(mixer.cue.playing and mixer.cue.stream==mixer.samples.wave,"first wave cue")
	var dj = game.club.dj
	check(dj.is_inside_tree() and game.cam.is_position_in_frustum(dj.global_position),"DJ visible from spawn")
	check(dj.frame<8 and is_equal_approx(mixer.sfx,0.64),"silent DJ mixes with softer effects")
	game.menu("pause")
	check(mixer.cue.stream_paused,"pause cue")
	game.menu("play")
	check(not mixer.cue.stream_paused,"resume cue")
	mixer.cue.stop()
	# Empty the active pool while the queue still has enemies.
	for i in 7:
		game.eliminate(game.pool.live[0],false)
		waves.update(1.2,game,1)
	check(waves.pending==0 and not mixer.cue.playing,"no early clear during spawns")
	waves.update(0.1,game,1)
	check(waves.rest<=0 and mixer.target_level==1,"last survivor keeps music playing")
	game.eliminate(game.pool.live[0],false)
	waves.update(0.01,game,1)
	check(waves.rest==9 and mixer.cue.playing and mixer.cue.stream==mixer.samples.wave_clear,"clear cue")
	mixer._process(0.4)
	check(mixer.run_music.stream_paused and not mixer.menu_music.playing and mixer.break_music.playing and mixer.break_music.stream.loop,"intermission loop")
	mixer.cue.stop()
	game.menu("pause")
	game.back_to = "pause"
	game.menu("settings")
	mixer.volume(8,8)
	mixer._process(1.0)
	var paused_volume = mixer.break_music.volume_db
	game.menu("play")
	mixer._process(1.0)
	waves.update(8.9,game,1)
	check(mixer.run_music.stream_paused and mixer.run_music.volume_db<=-90 and mixer.break_music.volume_db>paused_volume and not mixer.cue.playing,"break survives pause and settings")
	waves.update(0.11,game,1)
	mixer._process(0.4)
	check(waves.wave==2 and mixer.cue.playing and mixer.cue.stream==mixer.samples.wave,"next wave cue")
	check(mixer.run_music.playing and not mixer.run_music.stream_paused and mixer.run_music.volume_db>-90 and not mixer.break_music.playing,"next wave resumes music")
	game.menu("main")
	mixer._process(1.0)
	check(mixer.menu_music.playing and not mixer.cue.playing,"menu stops announcements")
	mixer.volume(game.settings.values[9],game.settings.values[10])
	game.back_to = "main"

func material_surfaces(root,material):
	var count = 0
	for child in root.get_children():
		if child is MeshInstance3D:
			for i in child.mesh.get_surface_count():
				if child.mesh.surface_get_material(i)==material:
					count += 1
	return count

func club_sound(game):
	game.start()
	var mixer = game.audio
	var club = game.club
	var w = game.waves
	mixer.volume(5,8)
	mixer._process(1)
	check(game.cam.environment==club.night and club.night.background_mode==Environment.BG_SKY,"outdoor sky active")
	check(club.night.sky.sky_material.get_shader_parameter("wisps").seamless,"seamless cloud layers")
	check(material_surfaces(club,club.city)==2,"courtyard and rooftop each have a city surface")
	check(material_surfaces(club,club.speaker_mat)==1,"club speakers share one animated surface")
	check(material_surfaces(game.stage,club.speaker_mat)==1,"stage speakers animate too")
	club.pulse(4.0,false)
	check(club.speaker_frame==7 and club.speaker_mat.uv1_offset==Vector3(0.75,0.5,0),"speaker kick")
	club.pulse(4.9,false)
	check(club.speaker_frame==0 and club.speaker_mat.uv1_offset==Vector3.ZERO,"speaker relaxes")
	club.pulse(6.0,true)
	check(club.speaker_frame==3,"quieter break pulse")
	var voices = {}
	for i in 8:
		game.pool.reset()
		game.runtime = 2.0*i
		game.pool.spawn(game.player.pos+Vector2.UP*3,i,1)
		game.pool.update(0.02,game,false)
		var v = mixer.calls[i]
		check(v.playing and v.stream.get_length()>0.4,"enemy call "+str(i))
		voices[v.stream] = true
		check(not mixer.enemy_call(i,3,game.runtime+0.4),"repeat delay")
	check(voices.size()==8,"distinct enemy signatures")
	mixer.volume(5,0)
	check(not mixer.enemy_call(0,1,99) and not mixer.calls[6].playing,"sound fx mutes calls")
	mixer.volume(5,8)
	for i in 5:
		game.pool.reset()
		var p = game.player
		p.hp = 100
		p.pain = 0
		game.pool.spawn(p.pos+Vector2.UP*0.8,i,1)
		game.pool.live[0].attack = 0
		game.pool.update(0.02,game,false)
		check(p.hp==100-[18,13,33,14,9][i],"contact damage "+str(i))
	game.pool.reset()
	w.wave = 9
	w.complete(game)
	mixer._process(1)
	w.update(9.1,game,10)
	mixer._process(1)
	check(mixer.boss_music.playing and mixer.boss_music.stream.loop and mixer.boss_music.volume_db>-60,"boss track")
	check(mixer.run_music.stream_paused and not mixer.break_music.playing and mixer.target_boss==1,"normal track suspended")
	var full_level = mixer.boss_music.volume_db
	game.menu("pause")
	mixer._process(1)
	check(mixer.boss_music.playing and mixer.boss_music.volume_db<full_level,"lower boss mix on pause")
	game.menu("play")
	mixer.volume(0,8)
	check(mixer.boss_music.volume_db<=-90,"music slider mutes boss")
	mixer.volume(5,8)
	game.stage.reset(game)
	game.grid = game.ClubNova.Grid.new()
	game.pool.reset()
	w.complete(game)
	mixer._process(1)
	check(not mixer.boss_music.playing and mixer.break_music.playing,"break after boss")
	w.update(9.1,game,10)
	mixer._process(1)
	check(mixer.run_music.playing and not mixer.run_music.stream_paused and not mixer.boss_music.playing,"regular wave track restored")
	mixer.volume(game.settings.values[9],game.settings.values[10])

func special_wave_music(game):
	var mixer = game.audio
	mixer.volume(5,8)
	for upcoming in [5,8,10,11,15,80]:
		game.start()
		var waves = game.waves
		waves.wave = upcoming-1
		waves.complete(game)
		waves.update(0.1,game,1)
		check(not mixer.banner_music.playing and not mixer.cue.playing,"special cue waits for banner %d" % upcoming)
		waves.update(0.1,game,1)
		var key = waves.ANNOUNCEMENTS[upcoming][1]
		check(mixer.banner_music.playing and mixer.banner_music.stream==mixer.BANNER_TRACKS[key],"special banner cue %d" % upcoming)
		game.menu("pause")
		check(mixer.banner_music.stream_paused,"pause special cue")
		game.menu("play")
		check(not mixer.banner_music.stream_paused,"resume special cue")
		mixer.volume(0,8)
		check(mixer.banner_music.volume_db<=-90 and mixer.break_music.volume_db<=-90,"music setting mutes special and break tracks")
		mixer.volume(5,8)
		game.menu("main")
		mixer._process(1.0)
		check(not mixer.banner_music.playing and not mixer.break_music.playing,"leaving a special break stops its music")
	mixer.volume(game.settings.values[9],game.settings.values[10])

func station_key(game,key):
	var event = InputEventKey.new()
	event.pressed = true
	event.physical_keycode = key
	game._input(event)

func defenses(game):
	game.start()
	var d = game.defense
	var p = game.player
	var bank = game.money
	bank.points = 30000
	bank.purchase("V",game)
	bank.purchase("L",game)
	p.pos = Vector2(20.5,69.5)
	p.ground = 8
	p.yaw = PI
	game.interaction.scan(game)
	check(game.grid.costs.has(Vector2i(p.pos)) and game.interaction.code=="defense","reachable rooftop shop")
	var balance = bank.points
	station_key(game,KEY_E)
	check(game.mode=="defense" and game.ui.count()==3,"DEFENSE shop opens")
	await game.get_tree().process_frame
	station_key(game,KEY_ENTER)
	station_key(game,KEY_DOWN)
	station_key(game,KEY_ENTER)
	station_key(game,KEY_ESCAPE)
	check(d.stock==[1,1] and bank.points==balance-1300,"buy defense kits")
	station_key(game,KEY_T)
	check(d.stock==[1,1] and d.club_units.is_empty(),"wall blocks placement without losing kit")
	p.pos = Vector2(10.95,14.5)
	p.ground = 0
	p.yaw = -PI/2
	station_key(game,KEY_T)
	station_key(game,KEY_B)
	check(d.stock==[0,1] and d.club_units.size()==1,"turret placement and overlap rejection")
	var turret = d.club_units[0]
	var first_model = turret.turret_top
	var first_parts = first_model.get_child_count()
	var head = turret.head
	p.pitch = -0.4
	station_key(game,KEY_E)
	var second_model = turret.turret_top
	var second_parts = second_model.get_child_count()
	check(turret.tier==1 and not is_instance_valid(first_model) and second_parts>first_parts,"first upgrade replaces turret geometry")
	station_key(game,KEY_E)
	check(turret.tier==2 and not is_instance_valid(second_model) and turret.turret_top.get_child_count()>second_parts and turret.head==head,"final upgrade replaces geometry and keeps the aiming head")
	game.pool.spawn(Vector2(7.5,14.5),0,1)
	var protected_enemy = game.pool.live[0]
	game.pool.spawn(Vector2(13.5,14.5),2,1)
	var exposed = game.pool.live[1]
	d.update(0.1,game)
	check(protected_enemy.hp==protected_enemy.max_hp and exposed.hp==exposed.max_hp-70,"turret respects closed gates")
	game.pool.reset()
	p.pos = Vector2(15.5,17.5)
	p.yaw = 0
	station_key(game,KEY_B)
	var wire = d.club_units[1]
	station_key(game,KEY_E)
	check(wire.tier==1 and wire.charges==35,"upgrade wire durability")
	wire.charges = 1
	game.pool.spawn(wire.pos,2,10)
	var enemy = game.pool.live[0]
	d.update(0.1,game)
	check(enemy.wire_time>0 and enemy.hp<enemy.max_hp and wire.charges==0 and not wire.head.visible,"wire snares and breaks")
	bank.points = 174
	station_key(game,KEY_F)
	check(wire.charges==0 and bank.points==174,"repair requires funds")
	bank.points = 500
	station_key(game,KEY_F)
	station_key(game,KEY_F)
	check(wire.charges==35 and wire.head.visible and bank.points==325,"repair broken wire only once")
	bank.points = 3000
	station_key(game,KEY_E)
	check(wire.tier==2 and wire.charges==55,"final wire upgrade")
	p.pos = Vector2(20.5,69.5)
	p.ground = 8
	p.yaw = PI
	game.pad_button(JOY_BUTTON_RIGHT_STICK)
	game.pad_button(JOY_BUTTON_A)
	game.pad_button(JOY_BUTTON_DPAD_DOWN)
	game.pad_button(JOY_BUTTON_DPAD_DOWN)
	game.pad_button(JOY_BUTTON_A)
	check(game.mode=="play" and d.stock==[1,0],"controller buys turret and exits DEFENSE")
	game.stage.enter(game)
	game.pad_button(JOY_BUTTON_DPAD_LEFT)
	check(d.arena_units.size()==1 and d.club_units.size()==2 and not turret.is_visible_in_tree(),"arena and club defenses stay separate")
	game.start()
	check(d.stock==[0,0] and d.club_units.is_empty() and d.arena_units.is_empty(),"new run clears defenses")

func ammo_upgrades(game):
	game.start()
	var w = game.weapon
	var bank = game.money
	game.player.pos = Vector2(31.5,2.5)
	game.interaction.scan(game)
	check("MAG 18  RESERVE 108" in game.interaction.prompt,"MOD previews upgraded capacity")
	station_key(game,KEY_E)
	check(w.mag_limit(0)==12 and w.reserve[0]==72,"unaffordable MOD grants no ammo")
	bank.points = 75000
	game.perks.buy(game.perks.DOUBLESHOT,game)
	game.perks.buy(game.perks.FAST_RELOAD,game)
	for i in 4:
		w.owned[i] = true
		w.select(i)
		w.tick(1.0,game.audio)
		w.mags[i] -= 2
		w.reserve[i] = w.reserve_limit(i)-5
		w.refill(game.audio)
		for tier in range(1,4):
			var price = [2000,5000,10000][tier-1]
			var balance = bank.points
			game.interaction.scan(game)
			check(game.interaction.prompt.ends_with("$"+str(price)),"MOD displays the next level price")
			station_key(game,KEY_E)
			check(bank.points==balance-price,"MOD charges the displayed price")
			var capacity = w.CAP[i]+[6,3,16,10][i]*tier
			check(w.mag_limit(i)==capacity and w.reserve_limit(i)==6*capacity,"MOD capacity by level")
			check(w.mags[i]==capacity-2 and w.reserve[i]==6*capacity-5,"MOD grants only extra rounds")
		var paid = bank.spent
		station_key(game,KEY_E)
		check(bank.spent==paid and w.level[i]==3,"no fourth MOD")
		w.tick(2.0,game.audio)
		check(w.mags[i]==w.mag_limit(i) and w.reserve[i]==w.reserve_limit(i)-7,"reload across upgrade")
		w.reserve[i] = 0
		check(w.collect_ammo(i)==w.mag_limit(i),"upgraded ammo case")
		bank.purchase("M",game)
		check(w.reserve[i]==w.reserve_limit(i),"upgraded AMMO station")
		w.fire(game)
		w.fire(game)
		check(w.mags[i]==w.mag_limit(i)-1 and w.reserve[i]==w.reserve_limit(i),"DoubleShot spends one round and respects cooldown")
		w.tick(1.0,game.audio)
		w.mags[i] = 1
		w.fire(game)
		check(w.mags[i]==0 and w.reserve[i]==w.reserve_limit(i),"DoubleShot on last round")
	w.select(4)
	station_key(game,KEY_E)
	check(w.level[4]==1 and w.mags[4]==0 and w.reserve[4]==0,"blade stays ammo-free")
	game.start()
	check(game.weapon.mag_limit(0)==12 and game.weapon.reserve_limit(2)==192,"restart resets capacities")

func weapon_mod_feedback(game):
	game.start()
	var w = game.weapon
	game.audio.volume(5,8)
	game.money.points = 100000
	for slot in w.owned.size():
		w.owned[slot] = true
		w.select(slot)
		for tier in range(4):
			if tier>0:
				game.money.purchase("U",game)
			w.tick(2.0,game.audio)
			var voice = game.audio.voices[game.audio.cursor]
			var trail = game.effects.trails[game.effects.cursor]
			var key = str(slot) if tier==0 else "mod_%d_%d" % [slot,tier]
			w.fire(game)
			check(voice.playing and voice.stream==game.audio.samples[key],"attack uses the current MOD sound")
			if slot!=4:
				var color = w.STOCK_COLORS[slot] if tier==0 else w.MOD_COLORS[tier-1]
				check(trail.age==0 and trail.color==color,"tracer stores its weapon's MOD color")
	game.audio.volume(game.settings.values[9],game.settings.values[10])
	game.start()
	check(game.weapon.shot_sound()=="0","restart restores stock attack sound")

func blast_mod(game):
	game.start()
	var w = game.weapon
	var p = game.player
	var pool = game.pool
	var effects = game.effects
	p.pos = Vector2(35.5,2.5)
	p.yaw = 0
	game.interaction.scan(game)
	check(game.interaction.code=="X" and "$1250" in game.interaction.prompt,"BLAST has its own station")
	game.money.points = 1249
	station_key(game,KEY_E)
	check(not w.blast_mod[0] and game.money.points==1249,"BLAST requires funds")
	game.money.points = 3000
	station_key(game,KEY_E)
	station_key(game,KEY_E)
	check(w.blast_mod[0] and not w.blast_mod[4] and game.money.points==1750,"BLAST installs once on equipped weapon")
	w.select(4)
	station_key(game,KEY_E)
	check(w.blast_mod[4] and game.money.points==500,"BLAST can be purchased separately for the blade")
	w.select(0)
	p.pos = Vector2(9.5,17.5)
	p.camera(game.cam)
	var triggered = false
	var skipped = false
	for trial in 64:
		pool.reset()
		effects.reset()
		pool.spawn(Vector2(9.5,14.5),0,1)
		pool.live[0].hp = 1
		pool.spawn(Vector2(10.5,14.5),2,1)
		var nearby = pool.live[1]
		pool.spawn(Vector2(9.5,13.5),0,1)
		var weak = pool.live[2]
		weak.hp = 1
		pool.spawn(Vector2(7.5,14.5),2,1)
		var behind_gate = pool.live[3]
		pool.spawn(Vector2(10.5,11.5),2,1)
		var outside = pool.live[4]
		var kills = game.money.kills
		seed(trial)
		w.trace(game,p.forward(),0.0)
		if effects.corpse_blasts[0].ring.visible:
			triggered = true
			check(nearby.hp<nearby.max_hp and weak.hp<=0 and game.money.kills==kills+2,"BLAST damages neighbors and credits splash kills")
			check(behind_gate.hp==behind_gate.max_hp and outside.hp==outside.max_hp and p.hp==p.max_hp,"BLAST respects cover and radius and spares player")
			check(effects.corpse_blast_cursor==1,"splash kill does not chain")
		else:
			skipped = true
			check(game.money.kills==kills+1 and nearby.hp==nearby.max_hp,"BLAST can skip a direct kill")
		if triggered and skipped:
			break
	randomize()
	check(triggered and skipped,"an upgraded weapon can trigger or skip the blast")
	game.start()
	check(not game.weapon.blast_mod.has(true) and not effects.corpse_blasts[0].ring.visible,"restart clears BLAST upgrades and effects")

func grenades(game):
	game.start()
	var w = game.weapon
	var pool = game.pool
	var effects = game.effects
	check(w.grenades==2,"two starting grenades")
	pool.spawn(Vector2(15.5,14.5),0,1)
	pool.spawn(Vector2(18.85,14.5),2,100)
	var bouncer = pool.live[1]
	pool.spawn(Vector2(20.5,14.5),2,100)
	var outside_blast = pool.live[2]
	station_key(game,KEY_G)
	game._physics_process(1.0/60)
	check(w.grenades==1 and effects.grenades[0].body.visible,"G throws and consumes one grenade")
	check(pool.live.size()==3,"grenade waits for its fuse")
	for i in 60:
		effects.update(1.0/60,game)
	check(game.money.kills==2 and game.money.heads==0,"grenade kills give normal credit")
	check(bouncer.hp==0 and bouncer in pool.fading,"grenade kills a high-wave bouncer at the edge of the blast")
	check(outside_blast.hp==outside_blast.max_hp,"enemies outside the blast survive")

	pool.reset()
	effects.reset()
	pool.spawn(Vector2(7.5,14.5),2,1)
	var behind_gate = pool.live[0]
	pool.spawn(Vector2(10.5,14.5),2,1)
	var in_front_of_gate = pool.live[1]
	effects.launch_grenade(Vector3(9.5,1.0,14.5),Vector3(-9,3,0))
	for i in 60:
		effects.update(1.0/60,game)
	check(effects.grenades[0].body.position.x>9.0 and in_front_of_gate.hp==0 and behind_gate.hp==behind_gate.max_hp,"closed gate stops grenade and blast")

	game.player.pos = Vector2(21.5,23.5)
	game.player.yaw = PI/2
	w.select(4)
	game.interaction.scan(game)
	check(game.interaction.code=="Q" and "[F] GRENADE  $500" in game.interaction.prompt,"AMMO shows grenade price with blade equipped")
	game.money.points = 499
	station_key(game,KEY_F)
	check(game.money.points==499 and w.grenades==1,"unaffordable grenade leaves inventory intact")
	game.money.points = 2000
	for i in 4:
		station_key(game,KEY_F)
	check(w.grenades==4 and game.money.points==500 and game.money.spent==1500,"buy three grenades in the same wave, capped by capacity")
	w.select(0)
	w.reserve[0] = 1
	station_key(game,KEY_E)
	check(w.reserve[0]==w.reserve_limit(0) and game.money.points==320,"E still buys firearm ammo")

	game.start()
	game.weapon.grenades = 0
	station_key(game,KEY_G)
	game._physics_process(1.0/60)
	check(game.weapon.grenades==0 and not effects.grenades[0].body.visible,"empty inventory cannot throw")
	game.start()
	station_key(game,KEY_G)
	game._physics_process(1.0/60)
	game.start()
	check(game.weapon.grenades==2 and not effects.grenades[0].body.visible and not effects.grenades[0].ring.visible,"restart clears thrown grenades and restores starting supply")

	var stage = game.stage
	stage.enter(game)
	var boss = stage.boss
	var origin = Vector3(boss.pos.x,1.0,boss.pos.y+0.5)
	var velocity = Vector3(0,0,-0.4)
	stage.shield = 1.1
	effects.launch_grenade(origin,velocity)
	for i in 60:
		effects.update(1.0/60,game)
	check(boss.hp==boss.max_hp and stage.phase==0,"boss shield blocks grenade damage")
	stage.shield = 0
	effects.launch_grenade(origin,velocity)
	for i in 60:
		effects.update(1.0/60,game)
	check(boss.hp<boss.max_hp and stage.phase==0,"grenade damages exposed boss")
	stage.phase = 2
	boss.hp = 2
	effects.launch_grenade(origin,velocity)
	for i in 60:
		effects.update(1.0/60,game)
	check(boss.hp==1 and boss in pool.live and game.money.kills==0,"grenade cannot finish the boss")
	game.start()

func survival(game):
	game.start()
	var p = game.player
	var bank = game.money
	var loot = game.pickups
	var w = game.weapon
	var dt = 1.0/60
	p.yaw = PI
	game.interaction.scan(game)
	check(game.interaction.code=="H" and "BUY ARMOR" in game.interaction.prompt,"armor sign near spawn")
	station_key(game,KEY_F)
	check(bank.points==250,"no repair before armor")
	station_key(game,KEY_E)
	check(p.armor_level==1 and p.armor==50 and bank.points==0,"first armor")
	game.damage(20,p.pos+Vector2.UP,0)
	check(p.hp==92 and p.armor==38,"armor absorption")
	game.interaction.scan(game)
	check("[F] REPAIR  $24" in game.interaction.prompt,"repair quote")
	station_key(game,KEY_F)
	check(bank.points==0 and p.armor==38,"cannot afford repair")
	bank.points = 2024
	station_key(game,KEY_F)
	check(bank.points==2000 and p.armor==50 and p.hp==92,"repair only restores armor")
	station_key(game,KEY_F)
	check(bank.points==2000,"no charge for full armor")
	station_key(game,KEY_E)
	check(bank.points==1300 and p.armor==100,"armor level two")
	station_key(game,KEY_E)
	station_key(game,KEY_E)
	check(p.armor_level==3 and p.armor==150 and bank.points==100,"max level and cap")
	p.armor = 3
	p.pain = 0
	game.damage(17,p.pos+Vector2.UP,3)
	check(p.armor==0 and p.hp==78,"armor overflow from mage")
	station_key(game,KEY_F)
	check(p.armor==0 and bank.points==100,"broken armor still costs repair")
	bank.points = 300
	station_key(game,KEY_F)
	check(p.armor==150 and bank.points==0,"repair broken armor at max level")
	for i in 300:
		p.update(dt,game.grid,game.audio)
	check(p.hp==78,"five second delay")
	for i in 30:
		p.update(dt,game.grid,game.audio)
	check(p.hp==88,"regen rate")
	game.damage(10,p.pos+Vector2.UP,4)
	check(p.hp==84 and p.armor==144 and p.venom>0,"bite interrupts healing")
	p.recover(4.9)
	check(p.hp==84,"damage resets regen delay")
	p.recover(2.0)
	check(p.hp==100 and p.armor==144,"regen caps and does not repair armor")
	p.pain = 0
	p.hurt(500)
	p.recover(15)
	check(p.hp==0,"no regeneration after death")

	game.start()
	p = game.player
	w = game.weapon
	check(p.armor_level==0 and p.armor==0,"fresh run without armor")
	loot.rng.seed = 816
	var dropped = 0
	for i in 50:
		game.pool.spawn(p.pos+Vector2.UP,i%4,1)
		game.eliminate(game.pool.live[0],false)
		if loot.cases[0].sprite.visible:
			dropped += 1
		loot.reset()
	check(dropped>0 and dropped<50,"occasional drops via kills")
	game.pool.reset()
	loot.drop(p.pos,0)
	loot.update(dt,game)
	check(loot.cases[0].sprite.visible,"save drop if all reserves full")
	w.reserve[0] = 50
	loot.update(dt,game)
	check(w.reserve[0]==62 and not loot.cases[0].sprite.visible,"walk over case")
	w.owned[2] = true
	w.reserve[2] = 0
	loot.drop(p.pos,0)
	loot.update(dt,game)
	check(w.reserve[0]==72 and w.reserve[2]==0,"selected slot and reserve cap")
	w.select(4)
	loot.drop(p.pos,0)
	loot.update(dt,game)
	check(w.reserve[2]==32 and w.reserve[4]==0,"fallback with blade")
	p.pos = Vector2(14.75,9.55)
	loot.drop(Vector2(15.38,10.25),0)
	loot.update(dt,game)
	check(w.reserve[2]==32,"no pickup through wall")
	loot.update(26.0,game)
	check(not loot.cases[0].sprite.visible,"loot expiry")
	loot.drop(Vector2(18,65),8)
	check(loot.cases[0].sprite.position.y>8,"roof drop elevation")
	game.start()
	check(not loot.cases[0].sprite.visible and loot.timer==0,"restart clears supplies")

func perk_bar(game):
	game.start()
	var p = game.player
	var pool = game.pool
	var w = game.weapon
	var perks = game.perks
	var bank = game.money
	p.pos = Vector2(18,11)
	p.yaw = 0
	station_key(game,KEY_E)
	check(game.mode=="play","old perk counter is closed")
	bank.points = bank.PRICES["V"]
	game.money.purchase("V",game)
	check(game.grid.costs.has(Vector2i(42,36)),"VIP purchase opens the route to the perk bar")
	bank.points = 250
	bank.spent = 0
	game.audio.wave_cue(true)
	p.pos = Vector2(43,37)
	p.ground = 4
	station_key(game,KEY_E)
	check(game.mode=="perks" and game.club.bartender.hframes==8 and game.club.bartender.position.y>4,"upstairs bartender menu")
	await game.get_tree().process_frame
	game._physics_process(1.0)
	check(game.waves.rest==4.0 and game.audio.cue.stream_paused,"perk bar pauses combat")
	station_key(game,KEY_ENTER)
	check(not perks.owned[0] and bank.points==250,"insufficient funds")
	bank.points = 10000
	p.hp = 68
	w.mags[0] -= 1
	w.refill(game.audio)
	for i in 6:
		station_key(game,KEY_ENTER)
		station_key(game,KEY_ENTER)
		station_key(game,KEY_DOWN)
	check(perks.owned.count(true)==6 and p.fire_slide and bank.points==0 and bank.spent==10000 and bank.score==0,"one purchase per perk")
	check(p.hp==168 and p.max_hp==200 and p.speed_factor==1.25,"jagger and agility")
	p.recover(2.0)
	check(p.hp==200 and not p.regenerating(),"regen to increased cap")
	check(is_equal_approx(w.loading,0.58) and is_equal_approx(w.reload_duration(),0.58),"faster current and future reloads")
	station_key(game,KEY_ESCAPE)
	check(game.mode=="play","leave perk bar")
	w.tick(0.6,game.audio)
	p.pos = game.grid.start
	p.ground = 0
	p.camera(game.cam)
	pool.spawn(p.pos+Vector2.UP*4,2,1)
	w.fire(game)
	check(pool.live[0].hp==197-70 and w.mags[0]==11,"two hits for one round")
	pool.reset()
	game.damage(9,p.pos+Vector2.UP*5,3)
	check(p.hp==191 and perks.remaining==0,"projectile does not activate widow")
	p.pain = 0
	p.pos = Vector2(13.5,17.5)
	game.grid.rebuild(p.pos)
	pool.spawn(p.pos+Vector2.DOWN*0.8,2,1)
	pool.spawn(p.pos+Vector2.RIGHT*3,0,1)
	pool.spawn(p.pos+Vector2.LEFT*3,0,1)
	pool.spawn(p.pos+Vector2.RIGHT*4.1,0,1)
	pool.spawn(p.pos+Vector2.UP*2,1,1)
	pool.live.back().hp = 10
	var near = pool.live[1]
	var behind = pool.live[2]
	var far_enemy = pool.live[3]
	near.think = 0
	game._physics_process(0.05)
	check(pool.live.size()==3 and bank.kills==2 and p.hp==191,"instant contact kill and lethal splash")
	check(near.hp==46 and near.web.visible and is_equal_approx(near.web_time,4.95) and behind.hp==66 and far_enemy.hp==66,"web, radius and line of sight")
	check(is_equal_approx(near.pos.x,16.5-near.speed*0.05*0.3),"web slows movement")
	check(perks.remaining==25.0,"widow cooldown starts at 25s")
	await game.get_tree().process_frame
	near.web_time = 0.01
	pool.update(0.02,game,false)
	check(not near.web.visible and near.web_time==0,"web expires")
	pool.reset()
	pool.spawn(p.pos+Vector2.DOWN*0.8,4,1)
	perks.tick(perks.remaining-0.1,game)
	check(pool.live.size()==1,"widow still recharging")
	p.lift = 0.6
	perks.tick(0.1,game)
	check(pool.live.size()==1 and perks.remaining==0,"jumped spider does not spend charge")
	p.lift = 0
	perks.tick(0.01,game)
	check(pool.live.is_empty() and perks.remaining==25,"widow rearmed")
	game.start()
	check(game.perks.owned.count(true)==0 and game.player.max_hp==100 and game.weapon.shots==1,"perk reset")

func progression(game):
	game.start()
	var bank = game.money
	var pool = game.pool
	var w = game.waves
	pool.spawn(Vector2(15.5,16.5),0,1)
	game.eliminate(pool.live[0],true)
	check(bank.points==285 and bank.score==145 and bank.heads==1,"cash and legacy headshot score")
	w.wave = 1
	w.complete(game)
	check(bank.points==320 and bank.score==235 and "+$35" in game.message,"wave cash matches notice")
	for wave in [1,5,10,11,20]:
		pool.spawn(Vector2(15.5,16.5),0,wave)
		check(pool.live[0].hp=={1:66,5:97,10:137,11:147,20:236}[wave],"health curve wave "+str(wave))
		pool.reset()
	# Even the highest paying eligible kill on every roll cannot fund
	# a maxed SMG and all six perks before the portal.
	var richest = game.Economy.new()
	for n in range(1,10):
		for i in 5+n*3:
			richest.reward_kill(2,true)
		richest.reward_wave(n)
	var wallet = richest.points
	bank.points = 50000
	for code in ["A","G","T","U","U","U"]:
		bank.purchase(code,game)
	var gear = bank.spent
	for i in game.perks.PRICE.size():
		game.perks.buy(i,game)
	check(gear==18490 and bank.spent==28490 and wallet<bank.spent,"full setup exceeds pre-boss budget")

func encore(game):
	game.start()
	var w = game.waves
	var pool = game.pool
	for n in [1,2,3,4,5,6,7,8,9,11,12,80]:
		w.wave = n-1
		w.rest = 0.01
		w.pending = 0
		var seen = {}
		for i in w.count_for(n):
			w.update(1.1,game,1)
			if pool.live.size()!=1:
				check(false,"wave queue stalled on "+str(n))
				return
			seen[pool.live[0].kind] = true
			pool.reset()
		if n==6:
			# The scripted opening replaces the guaranteed spider slot.
			w.pending = w.count_for(n)-6
			check(w.species(0.2)==4,"spiders eligible after wave 6 opening")
			w.pending = 0
		else:
			check(seen.has(4)==(n>=5 and n not in [8,11,80]),"spider unlock wave "+str(n))
		check(seen.has(3)==(n>=8 and n!=11),"mage unlock wave "+str(n))
		check(seen.has(7)==(n in [11,12]),"dragon unlock wave "+str(n))
		if n in [5,8,11,80]:
			check(seen.size()==1 and w.ANNOUNCEMENTS.has(n),"exclusive wave "+str(n))
		w.update(0.01,game,1)
		check(w.rest==9,"special wave break")
	var stage = game.stage
	var shots = stage.shots
	var p = game.player
	var home = game.grid
	game.money.points = 5000
	game.money.purchase("E",game)
	game.perks.buy(game.perks.WIDOW,game)
	p.pos = Vector2(12.5,38.5)
	p.ground = 4
	p.yaw = 1.2
	w.wave = 9
	w.rest = 0.01
	w.update(0.02,game,10)
	check(game.cam.environment==null,"boss arena keeps its own backdrop")
	check(game.grid.arena and not game.club.visible and stage.visible and pool.live.size()==1,"boss portal")
	check(game.grid.costs.size()==game.grid.cells.size() and game.grid.clear_at(p.pos,0.23),"stage navigation")
	var boss = stage.boss
	check(boss.kind==boss.BOSS and boss.hp==13500 and game.interaction.code=="","DJ encounter")
	var spawn = p.pos
	p.pos = boss.pos+Vector2.DOWN*0.9
	game.perks.tick(0.1,game)
	check(boss.hp==13500 and game.perks.remaining==0,"no instant boss kill")
	p.pos = spawn
	stage.next_attack = 0
	stage.perform(0.02,game)
	check(stage.attack==shots.NOTE and boss.windup>0,"note telegraph")
	stage.perform(0.91,game)
	game.held = true
	for i in 150:
		shots.tick(1.0/60,game)
		if p.dance>0:
			break
	check(p.dance==3 and not game.held,"incoming note starts dance and cancels attack")
	station_key(game,KEY_5)
	station_key(game,KEY_G)
	aim_button(game,true)
	check(game.weapon.slot==0 and not game.grenade_trigger and not game.weapon.aim_held,"dance input locked")
	station_key(game,KEY_ESCAPE)
	game._physics_process(0.5)
	check(game.mode=="pause" and p.dance==3,"pause freezes dance")
	station_key(game,KEY_ESCAPE)
	shots.launch(p.pos+Vector2.UP,p.pos,shots.VINYL)
	shots.tick(0.12,game)
	check(p.hp==77 and p.dance==3,"vinyl hits while dancing")
	for i in 179:
		p.update(1.0/60,game.grid,game.audio)
	check(p.dance>0 and p.pos==spawn,"forced dance stays in place")
	p.update(1.0/60,game.grid,game.audio)
	check(p.dance==0,"dance ends after three seconds")
	station_key(game,KEY_5)
	check(game.weapon.slot==4,"control restored")
	p.pos = Vector2(5.5,10)
	shots.launch(Vector2(5.5,7),p.pos,shots.NOTE)
	for i in 35:
		shots.tick(1.0/60,game)
	check(p.dance==0,"speaker cover stops notes")
	p.pos = spawn
	game.hit_enemy(boss,9999)
	game.hit_enemy(boss,9999)
	check(boss.hp==9000 and stage.phase==1 and stage.shield>0,"second phase gate")
	w.update(0.4,game,10)
	check(pool.live.size()==2 and pool.live.back().kind==boss.FAN,"fan rush")
	var fan = pool.live.back()
	fan.pos = p.pos+Vector2.UP*3
	fan.attack = 0
	fan.think = 0
	fan.move(0.01,game)
	check(fan.windup>0,"fan toss warning")
	fan.move(0.55,game)
	for i in 36:
		shots.tick(1.0/60,game)
	check(p.hp==65,"foil packet hits")
	stage.perform(0.8,game)
	game.hit_enemy(boss,4500)
	check(stage.phase==2 and boss.hp==4500,"third phase gate")
	stage.pattern = 1
	stage.perform(1.2,game)
	stage.perform(0.8,game)
	var discs = 0
	for shot in shots.pool:
		if shot.sprite.visible and shot.kind==shots.VINYL:
			discs += 1
	check(discs==5,"final remix vinyl spread")
	stage.pattern = 2
	stage.next_attack = 0
	stage.perform(0.03,game)
	check(stage.deck.visible and boss.windup>1,"special vinyl volley exposes deck")
	game.weapon.select(0)
	p.pos = Vector2(stage.deck.position.x, stage.deck.position.z+2.5)
	p.camera(game.cam)
	var to_deck = stage.deck.position-game.cam.position
	var flat = Vector2(to_deck.x,to_deck.z)
	game.weapon.trace(game,flat.normalized(),to_deck.y/flat.length())
	check(not stage.deck.visible and boss.windup==0 and stage.next_attack>1,"shooting console interrupts volley")
	p.pos = spawn
	p.camera(game.cam)
	shots.clear()
	stage.next_attack = 100
	w.update(0.36,game,10)
	w.update(1.34,game,10)
	check(pool.live.size()==3,"final phase spawn spacing")
	w.update(0.02,game,10)
	check(pool.live.size()==4,"fast fan reinforcements")
	for i in 6:
		w.update(1.36,game,5)
	check(pool.live.size()==5,"fans respect active enemy limit")
	for i in 6:
		w.update(1.36,game,10)
	check(pool.live.size()==9,"up to eight final phase fans and the DJ")
	game.hit_enemy(boss,4500)
	w.update(0.01,game,10)
	var ride = stage.ride
	check(ride.state==ride.PARKED and pool.live.is_empty(),"boss defeat clears fans and spawns cruiser")
	p.pos = Vector2(11,15)
	station_key(game,KEY_E)
	check(ride.state==ride.PARKED,"must walk up to cruiser")
	p.pos = ride.parking_spot+Vector2.DOWN
	station_key(game,KEY_E)
	check(ride.state==ride.LAUNCH,"mount cruiser")
	w.update(0.81,game,10)
	check(ride.state==ride.CHASE and not stage.visible and ride.hall.visible,"corridor replaces arena")
	game.menu("pause")
	game._physics_process(2)
	check(ride.time==0 and ride.engine.stream_paused,"pause freezes chase")
	game.menu("play")
	ride.throw_gear(game)
	ride.drive(0.01,game,1.0,0,true)
	check(not ride.props[0].model.visible and ride.reload>0,"bike cannon destroys microphone")
	ride.throw_gear(game)
	ride.advance_gear(2,game)
	check(ride.slowdown>0 and ride.speed<10,"deck impact slows cruiser")
	ride.throw_gear(game)
	ride.bike.position.x = 3.0
	ride.slowdown = 0
	ride.advance_gear(2,game)
	check(ride.slowdown==0,"swerve avoids cable")
	for i in 240:
		if ride.state!=ride.CHASE:
			break
		w.update(1.0/60,game,10)
	check(ride.state==ride.LOST and w.rest==0,"coasting loses the chase without completing wave")
	station_key(game,KEY_E)
	check(ride.state==ride.CHASE and ride.time==0 and ride.thrown==0,"retry starts at cruiser checkpoint")
	game.pad.armed[0] = true
	var min_gap = INF
	var frames = 0
	for i in 2400:
		# Alternate direction whenever a new throw locks onto the bike.
		game.pad.move.x = 1.0 if ride.thrown%2==0 else -1.0
		w.update(1.0/60,game,10)
		frames += 1
		min_gap = minf(min_gap,ride.gap)
		if ride.state!=ride.CHASE:
			break
	game.pad.move = Vector2.ZERO
	check(frames==2400 and ride.state==ride.HAMMER,"full 40-second chase")
	check(min_gap>=ride.MIN_GAP and ride.thrown>20 and ride.speed>28,"gap and escalating pace")
	check(ride.state==ride.HAMMER and ride.hammer.visible and not ride.engine.playing,"hammer finale")
	ride.reach = 4
	game.trigger = true
	game._physics_process(0.01)
	check(ride.hits==0,"missed swing does not count")
	for i in 15:
		w.update(0.5,game,10)
		ride.reach = ride.dj.position.x
		game.trigger = true
		game._physics_process(0.01)
		check(ride.hits==i+1 and game.mode=="play","hammer connects once per swing")
	check(ride.state==ride.FINISH,"fifteen hits finish the DJ")
	var before_bonus = game.money.points
	w.update(1.8,game,10)
	check(game.money.points==before_bonus+2080,"first boss bonus and wave reward")
	check(game.cam.environment==game.club.night,"restore club sky after chase")
	check(game.grid==home and game.club.visible and not stage.visible and w.rest==9,"return to club")
	check(p.pos==Vector2(12.5,38.5) and p.ground==4 and p.yaw==1.2,"return to same floor and direction")
	check(game.perks.owned[4] and not game.club.gates.E.visible and p.hp==65,"return retains perks, gates and damage")
	check(game.mode=="play","wave 10 continues without final menu")
	w.update(9.1,game,10)
	check(game.mode=="play" and w.wave==11 and pool.live.size()==1 and w.pending==37,"normal waves resume")
	w.wave = 20
	var runs_before = game.save.stat(game.save.difficulty,"runs")
	game.menu("encore")
	game.ui.index = 1
	game.ui.activate(1)
	game.finish_run()
	check(game.mode=="cleared" and game.save.stat(game.save.difficulty,"runs")==runs_before+1,"bank score closes the run exactly once")
	game.start()
	game.waves.wave = 9
	game.waves.update(4.1,game,10)
	game.start()
	check(game.cam.environment==game.club.night,"restore club sky on restart")
	check(not stage.visible and not game.grid.arena and stage.boss==null and game.club.visible,"restart in arena")

func powerup_drops(game):
	game.start()
	var bonus = game.bonuses
	var p = game.player
	var pool = game.pool
	game.waves.wave = 2
	var winning_state = bonus.rng.state
	for i in 3000:
		winning_state = bonus.rng.state
		if bonus.roll_kind(bonus.rng.randf(),2)==bonus.RUSH:
			break
	check(bonus.roll_kind(0.0069,20)==bonus.RUSH and bonus.roll_kind(0.008,20)==bonus.SPEAKER
		and bonus.roll_kind(0.0121,20)==-1,"bonus odds through wave 20")
	check(bonus.roll_kind(0.00174,21)==bonus.RUSH and bonus.roll_kind(0.00176,21)==bonus.SPEAKER
		and bonus.roll_kind(0.00299,21)==bonus.SPEAKER and bonus.roll_kind(0.00301,21)==-1,"quarter bonus odds after wave 20")
	bonus.rng.state = winning_state
	p.pos = Vector2(10.5,11.5)
	pool.spawn(p.pos,0,2)
	game.eliminate(pool.live[0],false)
	check(bonus.dropped_wave==2 and bonus.drops[0].sprite.visible,"bonus drops on ordinary kill")
	bonus.rng.state = winning_state
	pool.spawn(Vector2(13.5,11.5),0,2)
	bonus.on_kill(pool.live[0],game)
	check(not bonus.drops[1].sprite.visible,"only one bonus per wave")
	bonus.update(0.0,game)
	check(bonus.remaining[bonus.RUSH]==13 and bonus.ally.visible,"runner activates on approach")
	game.waves.wave = 3
	bonus.rng.state = winning_state
	for i in 180:
		bonus.update(1.0/60,game)
	check(pool.live.is_empty() and bonus.dropped_wave==2,"runner routes around speakers and kills without chaining drops")
	bonus.update(10.01,game)
	check(not bonus.ally.visible and bonus.remaining[bonus.RUSH]==0,"runner expires")

	p.pos = Vector2(15.5,15.5)
	p.camera(game.cam)
	bonus.drop(bonus.SPEAKER,p.pos,p.ground)
	bonus.update(0,game)
	check(bonus.speaker_active() and bonus.remaining[bonus.SPEAKER]==15,"speaker activates on approach")
	pool.spawn(Vector2(15.5,12.5),2,3)
	pool.spawn(Vector2(15.5,8.5),0,3)
	pool.spawn(Vector2(15.5,17.5),0,3)
	var victim = pool.live[0]
	var ammo = game.weapon.mags[0]
	game.trigger = true
	game.waves.rest = 0
	game.waves.pending = 0
	game._physics_process(1.0/60)
	check(pool.live.size()==2 and victim.knockback.length()>0 and victim.pos.y<12.5,"bass fires forward, launches targets and respects walls")
	check(game.weapon.mags[0]==ammo and bonus.flash>0 and bonus.dropped_wave==2,"bass uses no ammo and drops no new bonus")
	bonus.update(15.0,game)
	check(not bonus.speaker_active() and game.weapon.mags[0]==ammo,"speaker expires with original loadout")
	bonus.drop(bonus.SPEAKER,p.pos,p.ground)
	bonus.update(0,game)
	bonus.drop(bonus.RUSH,Vector2(15.5,18.5),0)
	game.stage.enter(game)
	game.waves.wave = 10
	check(not bonus.speaker_active() and not bonus.drops[0].sprite.visible and not bonus.ally.visible,"portal clears active and unclaimed bonuses")
	bonus.rng.state = winning_state
	bonus.on_kill(game.stage.boss,game)
	check(not bonus.drops[0].sprite.visible,"boss arena forbids drops")
	game.start()

func aim_at(game,point):
	var p = game.player
	p.kick = 0
	p.bob = 0
	p.camera(game.cam)
	var dir = point-game.cam.position
	p.yaw = atan2(dir.x,-dir.z)
	p.pitch = atan2(dir.y,Vector2(dir.x,dir.z).length())
	p.camera(game.cam)

func enter_matrix(game):
	game.start()
	game.grid.unlock("F")
	game.club.open("F")
	game.waves.wave = 14
	game.waves.rest = 0.01
	game.waves.update(0.02,game,90)
	check(game.matrix.state==game.matrix.CHOICE and game.waves.pending==0 and not game.club.visible,"wave 15 replaces normal wave")
	check(game.matrix.voice.playing and game.audio.run_music.stream_paused,"choice speech and music handoff")

func matrix_routes(game):
	var m = game.matrix
	var dt = 1.0/60
	enter_matrix(game)
	var p = game.player
	var start = game.money.points
	var home = m.home
	for i in [1,0]:
		aim_at(game,m.pills[i].position)
		game._physics_process(dt)
		check(m.focus==i and m.projection.visible and m.music.playing,"aim at pill to preview")
		check(m.music.stream==(m.CALM if i==0 else m.ALARM),"distinct preview songs")
		await game.get_tree().process_frame
	game.trigger = true
	game._physics_process(dt)
	check(m.state==m.OFFICE and m.office.visible,"blue office")
	game.menu("pause")
	var clock = m.time
	game._physics_process(1.0)
	check(m.time==clock and m.music.stream_paused,"pause office")
	game.menu("play")
	p.hp = 60
	aim_at(game,m.MUG)
	station_key(game,KEY_E)
	game._physics_process(dt)
	check(m.coffee>0 and p.hp==85,"coffee break")
	await game.get_tree().process_frame
	game._physics_process(3.0)
	for i in 20:
		game._physics_process(1.3)
		for bug in m.bugs:
			if bug.visible:
				aim_at(game,bug.position)
				game.trigger = true
				game._physics_process(dt)
				break
		check(m.fixed==i+1,"fix bug "+str(i+1))
	check(not m.active() and game.grid==home and game.waves.rest==9 and game.club.visible,"blue returns to club")
	check(game.money.points==start+5105 and not game.club.gates.F.visible,"wave 15 cash and retained gate")
	game.waves.update(9.1,game,90)
	check(game.waves.wave==16 and game.pool.live.size()==1,"waves resume after office")
	enter_matrix(game)
	p = game.player
	aim_at(game,m.pills[1].position)
	game.trigger = true
	game._physics_process(dt)
	check(m.state==m.AGENT and game.pool.live.size()==1,"red avenue")
	var hp = game.pool.live[0].hp
	check(hp==roundi(2500*game.pool.health_percent/100.0) and m.ROCKETS==8,"double Matrix boss health")
	for phase in [m.AGENT,m.COPIES]:
		game._physics_process(dt)
		check(game.pickups.cases.any(func(item): return item.sprite.visible),"street ammo")
		await game.get_tree().process_frame
		var targets = game.pool.live.duplicate()
		for enemy in targets:
			if phase==m.COPIES:
				check(enemy.hp==roundi(310*game.pool.health_percent/100.0) and enemy.hp<hp,"double copy HP")
			p.pos = enemy.pos+Vector2.DOWN*1.1
			p.camera(game.cam)
			for shot in 130:
				if enemy.hp<=0:
					break
				game.weapon.trace(game,Vector2.UP,0)
			check(enemy.hp<=0,"hitscan defeats agent")
		game._physics_process(dt)
		if phase==m.AGENT:
			check(m.state==m.COPIES and game.pool.live.size()==10,"ten copies")
	check(m.state==m.GIANT and game.pool.live.size()==1,"giant phase")
	var giant = game.pool.live[0]
	for frame in 75:
		game._physics_process(dt)
	check(giant.height>7.7,"giant grows from the last copy")
	game.hit_enemy(giant,999999)
	check(giant.hp==m.ROCKETS,"giant resists conventional weapons")
	p.pos = giant.pos+Vector2(0,3 if giant.pos.y<13 else -3)
	game.grid.rebuild(p.pos)
	var before = p.hp
	m.next_stomp = 0
	m.stomp(0.4,game,giant)
	check(p.hp<before,"stomp hits grounded player")
	p.pain = 0
	p.lift = 0.62
	m.next_stomp = 0
	before = p.hp
	m.stomp(0.4,game,giant)
	check(p.hp==before,"jump clears shockwave")
	p.lift = 0
	p.hp = 100
	for i in m.ROCKETS:
		if i>0:
			m.next_drop = 0
			m.air_drop(dt,game)
		check(m.drop.visible and m.drop.position.y>4.0,"RPG falls from above")
		p.pos = Vector2(m.drop.position.x,m.drop.position.z)
		m.air_drop(2,game)
		check(m.has_launcher(),"RPG pickup")
		p.pos = Vector2(11.5,13)
		aim_at(game,game.grid.at(giant.pos,3.2))
		game.trigger = true
		game.held = true
		game._physics_process(dt)
		check(not game.held,"release trigger after RPG launch")
		for step in 50:
			if not m.rocket.visible:
				break
			game._physics_process(dt)
		check(giant.hp==m.ROCKETS-i-1,"rocket impact "+str(i+1))
	game._physics_process(dt)
	check(m.state==m.PHONE_CALL and m.bell.playing,"booth rings after giant")
	station_key(game,KEY_E)
	check(m.state==m.PHONE_CALL,"answer requires proximity")
	p.pos = m.PHONE+Vector2.DOWN*0.8
	station_key(game,KEY_E)
	check(m.state==m.ESCAPE and m.voice.playing and not m.bell.playing,"answer booth")
	await game.get_tree().process_frame
	before = game.money.points
	game._physics_process(m.FAREWELL.get_length()+1)
	check(game.money.points==before+5105 and game.waves.rest==9 and not m.active(),"street bonus and return")
	game._physics_process(dt)
	check(game.money.points==before+5105,"no duplicate reward")
	enter_matrix(game)
	game.start()
	check(game.club.visible and not m.visible and not m.voice.playing and not game.grid.arena,"restart clears matrix")

func large_wave(game):
	game.start()
	var pool = game.pool
	var w = game.waves
	var settings = game.Settings.new()
	var cap = settings.CAPS[settings.values[2]]
	check(cap==90 and pool.shadows.instance_count==90,"default crowd and shadow limit")
	var old = {"cfg":ConfigFile.new()}
	old.cfg.set_value("settings","ACTIVE LIMIT",3)
	settings.read(old)
	check(settings.label(2)=="90","upgrade former preset limit")
	old.cfg.set_value("settings","ACTIVE LIMIT",4)
	settings.read(old)
	check(settings.label(2)=="40","keep custom lower limit")
	old.cfg.set_value("settings","ENEMY LIMIT",settings.CAPS.size()-1)
	settings.read(old)
	check(settings.label(2)=="90","reload selected maximum")
	var dt = 1.0/60
	w.wave = 39
	w.rest = dt
	for i in 90:
		w.update(0.25,game,cap)
	check(w.wave==40 and pool.live.size()==90 and w.pending==92,"182 enemies split into crowd and reserve")
	if pool.live.size()!=90:
		return
	check(not pool.spawn(game.grid.start,0,w.wave),"hard limit also applies to direct spawns")
	pool.update(dt,game,true)
	check(pool.shadows.visible_instance_count==90,"full crowd can move and render shadows")
	for e in pool.live:
		check(game.grid.clear_at(e.pos,0.205),"crowded spawn stays inside navigation")
	for i in 2:
		game.eliminate(pool.live[0],false)
	w.update(dt,game,cap)
	check(pool.live.size()==90 and w.pending==90 and w.delay>0,"180 left after immediate double replacement")
	w.update(1.0,game,999)
	check(pool.live.size()==90 and w.pending==90,"full map holds reserve even with excessive cap")
	for n in [1,12,77]:
		for i in n:
			game.eliminate(pool.live[0],false)
		w.update(dt,game,cap)
		check(pool.live.size()==90 and game.money.kills+90+w.pending==182,"refill after multi-kills")
	check(w.pending==0 and w.rest==0,"no early clear when reserve runs out")
	for e in pool.live.duplicate():
		game.eliminate(e,false)
	w.update(dt,game,cap)
	check(game.money.kills==182 and w.rest==w.BREAK,"wave ends after all scheduled kills")
	game.start()
	check(game.pool.free_list.size()==90 and game.waves.pending==0,"full pool recovered on restart")

func wave_scenarios(game):
	game.start()
	var w = game.waves
	var p = game.player
	var pool = game.pool
	for wave in [3,6,13,16,19]:
		w.wave = wave-1
		w.rest = 0.01
		var roster = []
		for i in 3:
			w.update(1.5,game,1)
			roster.append(pool.live[0].kind if not pool.live.is_empty() else -1)
			pool.reset()
		var expected = {3:[2,1,1],6:[0,1,0],13:[0,1,1],16:[2,3,2],19:[4,1,4]}
		check(roster==expected[wave],"scripted opening roster "+str(wave))
	check(w.count_for(30)==95 and w.count_for(31)==155 and w.count_for(32)==158,"increase after wave 30")
	check(w.count_for(80)==302 and w.count_for(81)==305 and w.count_for(100)==362,"late waves keep growing")
	w.wave = 6
	w.rest = 0.01
	w.update(0.02,game,10)
	check(w.cache.visible and not game.grid.costs.has(Vector2i(w.CACHE_POS)),"courtyard objective behind gate")
	game.grid.unlock("F")
	game.grid.rebuild(p.pos)
	check(game.grid.costs.has(Vector2i(w.CACHE_POS)),"opening courtyard makes cache reachable")
	p.pos = w.CACHE_POS
	game.weapon.reserve[0] = 0
	w.update(0.02,game,10)
	check(not w.cache.visible and game.money.points==500 and game.weapon.reserve[0]==24,"cache rewards once on pickup")

func pad_axis(game,axis,value):
	var event = InputEventJoypadMotion.new()
	event.device = 7
	event.axis = axis
	event.axis_value = value
	game._input(event)

func pad_press(game,button):
	var event = InputEventJoypadButton.new()
	event.device = 7
	event.button_index = button
	event.pressed = true
	game._input(event)
	event.pressed = false
	game._input(event)

func xbox_controls(game):
	game.menu("main")
	pad_press(game,JOY_BUTTON_DPAD_DOWN)
	check(game.ui.index==1,"d-pad navigates menus")
	pad_axis(game,JOY_AXIS_LEFT_Y,-0.8)
	check(game.ui.index==0,"left stick navigates menus")
	pad_axis(game,JOY_AXIS_LEFT_Y,0)
	pad_press(game,JOY_BUTTON_A)
	check(game.mode=="maps","A opens map selection")
	pad_press(game,JOY_BUTTON_A)
	check(game.mode=="difficulty","A opens difficulty")
	pad_press(game,JOY_BUTTON_B)
	check(game.mode=="maps","B returns to map selection")
	pad_press(game,JOY_BUTTON_B)
	check(game.mode=="main","B cancels map selection")
	pad_press(game,JOY_BUTTON_A)
	pad_press(game,JOY_BUTTON_A)
	pad_press(game,JOY_BUTTON_A)
	check(game.mode=="play","A confirms difficulty")
	var p = game.player
	pad_axis(game,JOY_AXIS_LEFT_Y,-0.7)
	game._physics_process(0.05)
	check(p.pos.y<game.grid.start.y and p.velocity.length()<4.35,"analog movement")
	pad_axis(game,JOY_AXIS_LEFT_Y,0)
	pad_axis(game,JOY_AXIS_RIGHT_X,0.09)
	game._physics_process(0.05)
	check(p.yaw==0,"right stick deadzone")
	pad_axis(game,JOY_AXIS_RIGHT_X,0.7)
	game._physics_process(0.05)
	check(p.yaw>0,"right stick looks")
	pad_axis(game,JOY_AXIS_RIGHT_X,0)
	pad_axis(game,JOY_AXIS_TRIGGER_LEFT,0.9)
	pad_axis(game,JOY_AXIS_TRIGGER_RIGHT,0.9)
	game._physics_process(0.12)
	check(game.weapon.aim>0 and game.weapon.mags[0]==11,"LT aims and RT fires")
	pad_press(game,JOY_BUTTON_START)
	pad_press(game,JOY_BUTTON_B)
	game._physics_process(0.4)
	check(game.mode=="play" and game.weapon.aim==0 and game.weapon.mags[0]==11,"held triggers require a new press after pause")
	pad_axis(game,JOY_AXIS_TRIGGER_RIGHT,0)
	pad_axis(game,JOY_AXIS_TRIGGER_RIGHT,1)
	game._physics_process(0.1)
	check(game.weapon.mags[0]==10,"fresh RT press works")
	game._pad_connection(7,false)
	check(game.pad.move==Vector2.ZERO and not game.pad.armed[1],"disconnect releases controls")
	p.pos = Vector2(15.5,15.5)
	p.yaw = 0
	p.pitch = 0
	p.kick = 0
	p.camera(game.cam)
	game.pool.spawn(Vector2(15.7,11.5),2,1)
	var turn = Vector2(0.01,0)
	check(game.pad.assist_delta(game,turn,2).x<turn.x,"stick slows near visible enemy")
	check(game.pad.assist_delta(game,-turn,2)==-turn,"no drag when turning away")
	game.weapon.aim = 0.8
	check(game.pad.assist_delta(game,turn,2).y>0,"ADS adds bounded correction toward the body")
	game.pool.reset()
	game.pool.spawn(Vector2(15.7,8.5),2,1)
	check(game.pad.assist_delta(game,turn,2)==turn,"wall blocks aim assist")
	game.start()

func profiles(game):
	var original = game.save
	game.save = game.Save.new()
	var save = game.save
	save.path = "user://profiles_smoke.cfg"
	var ui = game.ui
	var profile = ui.profile
	ui.keypress(KEY_DOWN)
	ui.keypress(KEY_ENTER)
	check(game.mode=="profile" and save.stat(1,"score")==1000,"profile opens with legacy records")
	ui.keypress(KEY_DOWN)
	ui.keypress(KEY_ENTER)
	await game.get_tree().process_frame
	check(profile.name_field.visible,"new profile accepts a name")
	profile.name_field.text = "Неон"
	profile.finish_edit(true)
	ui.keypress(KEY_DOWN)
	ui.keypress(KEY_RIGHT)
	ui.keypress(KEY_DOWN)
	ui.keypress(KEY_LEFT)
	ui.keypress(KEY_DOWN)
	ui.keypress(KEY_ENTER)
	check(game.mode=="main" and save.active==1 and save.profile_name(1)=="Неон","create and activate named profile")
	check(save.stat(1,"score")==0 and save.jacket==1 and save.light==5,"new profile has independent records and skin")
	save.choose(1)
	var bank = game.Economy.new()
	bank.score = 777
	bank.kills = 18
	save.record(bank,4)
	var loaded = game.Save.new()
	loaded.cfg.load(save.path)
	loaded.load_profile(loaded.cfg.get_value("profiles","active"))
	check(loaded.active==1 and loaded.difficulty==1 and loaded.light==5 and loaded.jacket==1,"profile persists")
	check(loaded.stat(1,"score")==777 and loaded.stat(1,"wave")==4 and loaded.stat(1,"kills")==18 and loaded.stat(1,"runs")==1,"personal progress persists")
	check(save.save_profile(2," неон ",Vector2i.ZERO)!="" and save.profile_count()==2,"duplicate name rejected")
	game.menu("profile")
	ui.keypress(KEY_LEFT)
	ui.index = profile.APPLY
	ui.keypress(KEY_ENTER)
	check(save.active==0 and save.difficulty==0 and save.stat(1,"score")==1000 and save.jacket==0,"switch restores previous progress")
	game.save = original
	game.menu("main")

func difficulty_modes(game):
	game.save.cfg.clear()
	game.save.cfg.set_value("record","score",123)
	game.save.difficulty = 0
	for i in 3:
		game.menu("main")
		game.ui.keypress(KEY_ENTER)
		check(game.mode=="maps" and game.ui.index==0,"Club Nova selected by default")
		await game.get_tree().process_frame
		game.ui.keypress(KEY_ENTER)
		check(game.mode=="difficulty" and game.ui.index==maxi(0,i-1),"last difficulty selected")
		await game.get_tree().process_frame
		if i>0:
			game.ui.keypress(KEY_DOWN)
		game.ui.keypress(KEY_ENTER)
		check(game.mode=="play" and game.save.difficulty==i,"difficulty confirmed")
		game.pool.spawn(game.player.pos,0,1)
		game.pool.spawn(game.player.pos,0,9)
		game.pool.spawn(game.player.pos,6,10)
		check(game.pool.live[0].hp==[66,83,99][i],"starting HP")
		check(game.pool.live[1].max_hp==[129,161,194][i],"wave HP before difficulty")
		check(game.pool.live[2].hp==[13500,16875,20250][i],"boss HP")
		game.damage(18,game.player.pos,0)
		check(game.player.hp==100-[18,22,25][i],"scaled contact")
		game.menu("pause")
		game.ui.index = 3
		game.ui.activate(1)
		check(game.mode=="confirm" and game.ui.index==1,"restart defaults to no")
		game.ui.keypress(KEY_ENTER)
		check(game.mode=="pause" and game.ui.index==3,"cancel restart")
		game.ui.activate(1)
		game.ui.keypress(KEY_LEFT)
		game.ui.keypress(KEY_ENTER)
		game.damage(23,game.player.pos,6)
		check(game.player.hp==100-[23,28,32][i],"scaled vinyl after restart")
		game.money.score = i*1000
		game.save.record(game.money,i+1)
	game.menu("stats")
	await game.get_tree().process_frame
	var saved = game.Save.new()
	check(saved.difficulty==2,"difficulty persisted")
	for i in 3:
		check(saved.stat(i,"score")==[123,1000,2000][i] and saved.stat(i,"wave")==i+1,"records separated")
	game.save.choose(0)
	game.menu("main")

func moon_route(game):
	game.start()
	var m = game.moon
	var w = game.waves
	var p = game.player
	var club = game.grid
	var origin = p.pos
	w.wave = 19
	w.rest = 0.1
	w.update(0.11,game,10)
	check(m.state==m.WATCH and p.ground==8 and club.clear_at(p.pos,0.22),"roof")
	m.tick(9.95,game,10)
	check(m.state==m.WATCH,"manual aim window")
	m.tick(1.1,game,10)
	check(m.state==m.FLIGHT and not game.club.visible,"auto launch")
	m.tick(9.95,game,10)
	m.camera(game)
	check(m.state==m.FLIGHT,"ten second flight")
	m.tick(0.06,game,10)
	m.tick(3,game,10)
	m.camera(game)
	check(m.state==m.LAND and m.flag.visible and game.pool.live.is_empty(),"flag before combat")
	m.tick(1.1,game,10)
	var grid = game.grid
	check(grid.lunar and grid.arena and grid.costs.size()==grid.cells.size(),"base reachable")
	check(grid.floor_at(grid.CORE)==4 and grid.floor_at(grid.BOMB)==0 and grid.safe(grid.SAFE),"lunar elevations")
	game.money.points = 50000
	p.pos = Vector2(28.5,12.5)
	p.yaw = 0
	game.interact(false)
	check(game.mode=="perks","alien trader opens perk menu")
	game.back()
	p.pos = Vector2(33.5,29.5)
	p.yaw = PI
	game.weapon.reserve[0] = 0
	game.interact(false)
	check(game.weapon.reserve[0]>0,"ammo in base")
	p.pos = grid.PAD
	p.yaw = 0
	game.defense.buy(game,0)
	game.defense.place(game,0)
	check(game.defense.arena_units.size()==1,"lunar turret")
	p.vy = 5.2
	p.update(0.1,grid,game.audio)
	var outdoors = p.lift
	p.lift = 0
	p.vy = 5.2
	p.pos = grid.CORE
	p.update(0.1,grid,game.audio)
	check(outdoors>p.lift and p.ground==4,"gravity only outside")
	p.pos = grid.PAD
	p.lift = 0
	p.ground = 0
	p.vy = 0
	for wave in [m.BLASTERS,m.SABERS,m.HOUNDS,m.MIXED]:
		var counts = [0,0,0]
		for step in 40:
			if m.state!=wave:
				break
			w.update(2.6,game,10)
			if not game.pool.live.is_empty():
				var e = game.pool.live.front()
				counts[e.kind-8] += 1
				game.pool.update(0.02,game,false)
				game.hit_enemy(e,100000)
		for i in 3:
			check(counts[i]==(10 if wave==m.MIXED or i==wave-m.BLASTERS else 0),"lunar enemy waves")
	check(m.state==m.DROP and grid.outside(Vector2i(grid.BOMB)),"bomb falls outside")
	m.tick(2.2,game,10)
	game.interact(false)
	check(m.state==m.DROP,"no remote pickup")
	p.pos = grid.BOMB
	game.interact(false)
	check(m.state==m.PLANT,"take bomb")
	p.pos = grid.CORE
	game.interact(false)
	check(m.state==m.RUN and not grid.safe(p.pos),"countdown")
	p.pos = grid.SAFE
	m.tick(m.FUSE,game,10)
	check(m.state==m.RUINS and not grid.intact and not grid.opened and not m.base.visible,"base detonates")
	check(game.defense.arena_units.is_empty(),"destroy lunar defenses")
	m.tick(2,game,10)
	p.pos = grid.MAP
	game.interact(false)
	check(grid.opened and grid.costs.has(Vector2i(grid.DJ)) and m.state==m.SEARCH,"unlock crater")
	p.pos = grid.DJ+Vector2.DOWN*3
	game._physics_process(0.02)
	check(m.state==m.UFO and m.cage.visible,"approach DJ")
	m.tick(2.5,game,10)
	m.fire_plasma(game)
	m.update_plasma(4,game)
	check(p.hp<p.max_hp,"plasma hit")
	p.hp = p.max_hp
	p.pain = 0
	m.fire_plasma(game)
	p.pos = m.DROP_POINT+Vector2.LEFT*9
	m.update_plasma(4,game)
	check(p.hp==p.max_hp,"escape plasma area")
	m.drop_squad(2,game,10)
	check(game.pool.live.size()==3,"beam squad")
	var raider = game.pool.live[0]
	raider.pos = grid.DJ
	raider.attack = 0
	game.pool.update(0.02,game,false)
	check(m.dj_hp<m.DJ_MAX,"DJ takes damage")
	p.pos = m.DROP_POINT
	m.tick(0.1,game,10)
	check(m.loaded,"pick up single charge")
	aim_at(game,game.grid.at(p.pos+Vector2.DOWN*5,1))
	m.fire(game)
	check(not m.loaded and m.hits==m.HITS,"miss consumes charge")
	for i in m.HITS:
		m.tick(3.2,game,10)
		p.hp = p.max_hp
		aim_at(game,m.saucer.position)
		m.fire(game)
		check(not m.loaded and m.hits==m.HITS-i-1,"hit UFO")
	check(m.state==m.CRASH,"crash")
	m.tick(2.8,game,10)
	check(m.state==m.OCTOPUS and game.pool.live.size()==1,"octopus emerges")
	var boss = m.octo
	p.pos = boss.pos+Vector2.DOWN*3
	p.camera(game.cam)
	game.weapon.trace(game,Vector2.UP,0)
	check(boss.hp<boss.max_hp,"standard guns damage octopus")
	game.hit_enemy(boss,100000)
	m.tick(0.1,game,10)
	check(m.state==m.KEY,"key drops")
	p.pos = grid.DJ
	game.interact(false)
	check(m.state==m.ESCORT and not m.cage.visible,"key opens cage")
	p.pos = grid.SHIP
	grid.rebuild(p.pos)
	for i in 420:
		m.tick(1.0/60,game,10)
	check(m.dj.position.distance_to(m.craft.position)<4.8,"DJ follows")
	game.interact(false)
	check(m.state==m.LIFTOFF,"board together")
	w.update(4,game,10)
	w.update(10.1,game,10)
	m.camera(game)
	check(m.state==m.FINALE and game.mode=="play","ending before decision")
	w.update(7.3,game,10)
	check(game.mode=="encore" and w.rest==9 and game.grid==club and p.pos==origin,"final choice")
	game._physics_process(15)
	check(w.rest==9,"decision freezes clock")
	game.ui.activate(1)
	w.update(9.1,game,10)
	check(game.mode=="play" and w.wave==21 and w.species(0.78)==8 and w.species(0.87)==9 and w.species(0.99)==10,"arcade enemies")
	check(w.raid.enabled and w.raid.root==null,"wave 21 has no UFO raid")
	var landings = {22:1,25:2,28:2,31:2,34:2,37:2,40:3,43:3,46:3,49:3,52:3,55:4,58:4}
	for round_no in range(22,59):
		check(w.raid.count_for(round_no)==landings.get(round_no,0),"UFO schedule wave "+str(round_no))
	for round_no in [22,25,40,55]:
		game.pool.reset()
		w.wave = round_no-1
		w.rest = 0.01
		w.update(0.02,game,10)
		check(w.raid.ships.size()==landings[round_no] and game.pool.live.is_empty(),"UFO approach")
		w.update(w.raid.APPROACH+0.01,game,10)
		check(game.pool.live.is_empty() and w.raid.ships[0][1].visible,"UFO beam before landing")
		w.update(w.raid.DESCENT,game,10)
		check(game.pool.live.size()==landings[round_no],"one boss per saucer")
		for enemy in game.pool.live:
			check(enemy.pool_octopus and club.clear_at(enemy.pos,0.22) and
				club.costs.has(Vector2i(enemy.pos)) and enemy.height>4.25,"reachable rooftop boss")
		var landed = game.pool.live[0]
		var outdoor_height = landed.height
		var outdoor_radius = landed.radius
		var landing = landed.pos
		landed.pos = origin
		landed.ground = club.floor_at(origin)
		game.pool.update(0.01,game,false)
		check(landed.height<4 and landed.height<outdoor_height and landed.radius<outdoor_radius,"octopus shrinks indoors")
		landed.pos = landing
		landed.ground = club.floor_at(landing)
		game.pool.update(0.01,game,false)
		check(boss.height==outdoor_height and boss.radius==outdoor_radius,"octopus grows outdoors")
		w.update(w.raid.DEPARTURE,game,10)
		check(w.raid.root==null and not m.visible,"saucers depart")
	w.wave = 57
	w.rest = 0.01
	game.pool.reset()
	w.update(0.02,game,10)
	var raid_root = w.raid.root
	game.start()
	check(raid_root.is_queued_for_deletion() and not game.waves.raid.enabled and not m.visible,"restart clears UFO raid")
	game.waves.wave = 19
	game.waves.update(5,game,10)
	aim_at(game,game.cam.position+m.MOON_DIR)
	m.tick(0.1,game,10)
	check(m.state==m.FLIGHT,"manual launch")
	m.touchdown(game)
	m.phase(m.RUN,game)
	game.player.pos = m.land.CORE
	m.tick(m.FUSE+1,game,10)
	check(game.player.hp==0,"blast danger")
	game.start()
	check(not game.grid.lunar and not m.active() and game.cam.far==44,"restart from lunar mission")
	await game.get_tree().process_frame
