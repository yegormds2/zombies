extends RefCounted

var failures = 0

func check(ok,label):
	if not ok:
		failures += 1
		push_error("FAIL  "+label)

func run(game):
	await difficulty_modes(game)
	music_transitions(game)
	wave_music(game)
	special_wave_music(game)
	club_sound(game)
	progression(game)
	xbox_controls(game)
	wave_scenarios(game)
	encore(game)
	powerup_drops(game)
	await perk_bar(game)
	survival(game)
	grenades(game)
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
			pool.update(1.0/60,game,true)
			game.effects.update(1.0/60,game,true)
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

func speaker_surfaces(root,material):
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
	check(speaker_surfaces(club,club.speaker_mat)==1,"club speakers share one animated surface")
	check(speaker_surfaces(game.stage,club.speaker_mat)==1,"stage speakers animate too")
	club.pulse(4.0,false)
	check(club.speaker_frame==7 and club.speaker_mat.uv1_offset==Vector3(0.75,0.5,0),"speaker kick")
	club.pulse(4.9,false)
	check(club.speaker_frame==0 and club.speaker_mat.uv1_offset==Vector3.ZERO,"speaker relaxes")
	club.pulse(6.0,true)
	check(club.speaker_frame==3,"quieter break pulse")
	var voices = {}
	for i in 7:
		game.pool.reset()
		game.runtime = 2.0*i
		game.pool.spawn(game.player.pos+Vector2.UP*3,i,1)
		game.pool.update(0.02,game,false)
		var v = mixer.calls[i]
		check(v.playing and v.stream.get_length()>0.4,"enemy call "+str(i))
		voices[v.stream] = true
		check(not mixer.enemy_call(i,3,game.runtime+0.4),"repeat delay")
	check(voices.size()==7,"distinct enemy signatures")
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
	game.grid = game.Grid.new()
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
	for upcoming in [5,8,10,80]:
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
	check(game.interaction.code=="Q" and "[F] GRENADE" in game.interaction.prompt,"AMMO shows grenade purchase with blade equipped")
	game.money.points = 89
	station_key(game,KEY_F)
	check(game.money.points==89 and w.grenades==1,"unaffordable grenade leaves inventory intact")
	game.money.points = 500
	for i in 4:
		station_key(game,KEY_F)
	check(w.grenades==4 and game.money.points==230 and game.money.spent==270,"buy three grenades in the same wave, capped by capacity")
	w.select(0)
	w.reserve[0] = 1
	station_key(game,KEY_E)
	check(w.reserve[0]==w.reserve_limit(0) and game.money.points==50,"E still buys firearm ammo")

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
	p.pos = Vector2(18,8.5)
	p.yaw = PI
	station_key(game,KEY_E)
	check(game.mode=="play","no buying through back of booth")
	game.audio.wave_cue(true)
	p.pos = Vector2(18,11)
	p.yaw = 0
	station_key(game,KEY_E)
	check(game.mode=="perks" and game.club.bartender.hframes==8,"bartender menu")
	await game.get_tree().process_frame
	game._physics_process(1.0)
	check(game.waves.rest==4.0 and game.audio.cue.stream_paused,"perk bar pauses combat")
	station_key(game,KEY_ENTER)
	check(not perks.owned[0] and bank.points==250,"insufficient funds")
	bank.points = 8000
	p.hp = 68
	w.mags[0] -= 1
	w.refill(game.audio)
	for i in 5:
		station_key(game,KEY_ENTER)
		station_key(game,KEY_ENTER)
		station_key(game,KEY_DOWN)
	check(perks.owned.count(true)==5 and bank.points==0 and bank.spent==8000 and bank.score==0,"one purchase per perk")
	check(p.hp==168 and p.max_hp==200 and p.speed_factor==1.25,"jagger and agility")
	p.recover(2.0)
	check(p.hp==200 and not p.regenerating(),"regen to increased cap")
	check(is_equal_approx(w.loading,0.58) and is_equal_approx(w.reload_duration(),0.58),"faster current and future reloads")
	station_key(game,KEY_ESCAPE)
	check(game.mode=="play","leave perk bar")
	w.tick(0.6,game.audio)
	p.pos = game.grid.start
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
	# a maxed SMG and all five perks before the portal.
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
	check(gear==18490 and bank.spent==26490 and wallet<bank.spent,"full setup exceeds pre-boss budget")

func encore(game):
	game.start()
	var w = game.waves
	var pool = game.pool
	for n in [1,2,3,4,5,6,7,8,9,11,80]:
		w.wave = n-1
		w.rest = 0.01
		w.pending = 0
		var seen = {}
		for i in 5+3*n:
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
			check(seen.has(4)==(n>=5 and n not in [8,80]),"spider unlock wave "+str(n))
		check(seen.has(3)==(n>=8),"mage unlock wave "+str(n))
		if n in [5,8,80]:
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
	check(stage.victory>0 and pool.live.is_empty(),"boss defeat clears fans")
	w.update(1.8,game,10)
	check(game.grid==home and game.club.visible and not stage.visible and w.rest==9,"return to club")
	check(p.pos==Vector2(12.5,38.5) and p.ground==4 and p.yaw==1.2,"return to same floor and direction")
	check(game.perks.owned[4] and not game.club.gates.E.visible and p.hp==65,"return retains perks, gates and damage")
	check(game.mode=="encore","victory pauses at decision")
	game._physics_process(15)
	check(w.wave==10 and w.rest==9,"decision freezes wave timer")
	game.ui.activate(1)
	w.update(9.1,game,10)
	check(game.mode=="play" and w.wave==11 and pool.live.size()==1 and w.pending==37,"normal waves resume")
	w.wave = 10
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
		if bonus.roll_kind(bonus.rng.randf())==bonus.RUSH:
			break
	check(bonus.roll_kind(0.0069)==bonus.RUSH and bonus.roll_kind(0.008)==bonus.SPEAKER and bonus.roll_kind(0.0121)==-1,"bonus odds")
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
	check(w.count_for(20)==65 and w.count_for(70)==90 and w.count_for(80)==245,"late wave pacing with wave 80 exception")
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
	check(game.mode=="difficulty","A opens difficulty")
	pad_press(game,JOY_BUTTON_B)
	check(game.mode=="main","B cancels difficulty")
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

func difficulty_modes(game):
	game.save.cfg.clear()
	game.save.cfg.set_value("record","score",123)
	game.save.difficulty = 0
	for i in 3:
		game.menu("main")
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
