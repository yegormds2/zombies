extends RefCounted

const LOADS = [10,25,50]
const ZONES = ["DANCE FLOOR","VIP EAST","ROOFTOP"]
const STARTS = [Vector2(12.5,19.6),Vector2(38,46.5),Vector2(13,69.5)]
const TYPES = [7,0,1,2,3,4,7,1,0,3]
var shot_delay = 0.0
var direction = 1.0
const OUTPUT = "user://benchmark.json"
var rows = []
var phase = 0
var elapsed = 0.0
var last = 0
var samples = PackedFloat64Array()
var rss = 0
var previous_read = 0.0
var saved = false
var sim_usec = 0
var steps = 0

func memory_kib():
	var file = FileAccess.open("/proc/self/status",FileAccess.READ)
	if file:
		for i in 60:
			var line = file.get_line()
			if line.begins_with("VmRSS:"):
				return line.to_int()
	return 0

func begin_stage(game):
	game.pool.reset()
	game.bonuses.reset()
	game.effects.reset()
	sim_usec = 0
	steps = 0
	for code in ["F","V","L"]:
		game.grid.unlock(code)
		game.club.open(code)
	game.waves.wave = 12
	game.waves.rest = 0
	game.player.pos = STARTS[phase]
	game.player.ground = game.grid.elevation(game.player.pos.y)
	game.player.cancel_slide()
	game.player.velocity = Vector2.ZERO
	game.player.fire_slide = true
	game.perks.owned[game.perks.FIRE_SLIDE] = true
	game.player.pain = 0
	direction = 1.0
	shot_delay = 0
	game.grid.rebuild(game.player.pos)
	var list = []
	for cell in game.grid.costs:
		var at = game.grid.center(cell)
		var distance = at.distance_to(game.player.pos)
		if distance>4 and distance<14 and at.y<game.player.pos.y and game.grid.elevation(at.y)==game.player.ground:
			list.append(at)
	for i in LOADS[phase]:
		var at = list[floori(i*list.size()/float(LOADS[phase]))]
		game.pool.spawn(at,TYPES[i%TYPES.size()],12,game.grid.elevation(at.y))
	elapsed = 0
	previous_read = 0
	samples.clear()
	rss = 0
	last = Time.get_ticks_usec()

func simulate(dt,game):
	var p = game.player
	var w = game.weapon
	if p.pos.x>=STARTS[phase].x+8:
		direction = -1.0
	elif p.pos.x<=STARTS[phase].x:
		direction = 1.0
	var slide = fmod(elapsed,3.2)<0.85
	p.travel(dt,game.grid,Vector2.RIGHT*direction,2.5,slide,true)
	p.eye = move_toward(p.eye,0.72 if p.sliding>0 else 1.55,dt*7)
	p.pain = maxf(0,0.48-fmod(elapsed,2.2))
	p.source = p.pos+Vector2.UP
	p.kick *= exp(-14*dt)
	w.tick(dt,game.audio)
	var bonus = game.bonuses
	bonus.update(dt,game)
	shot_delay -= dt
	if elapsed>=4.5 and elapsed<7.0:
		bonus.remaining[bonus.SPEAKER] = 7.0-elapsed
		bonus.fire(game,true)
	elif shot_delay<=0:
		shot_delay = 0.29
		p.kick += w.KICK[0]
		w.blast = 0.1
		var end = p.pos+p.forward()*game.grid.wall(p.pos,p.forward(),18)
		game.effects.shot(game.ui.muzzle(),game.grid.at(end,p.eye),0,w.accent())
	game.grid.rebuild(p.pos)
	game.effects.update(dt,game,true)
	game.pool.update(dt,game,true)

func tick(game):
	var now = Time.get_ticks_usec()
	var ms = (now-last)*0.001
	last = now
	elapsed += ms*0.001
	game.player.yaw = sin(elapsed*1.2)*1.26
	game.player.pitch = 0.19 if phase==2 else -0.08
	if elapsed < 1.5:
		return false
	samples.append(ms)
	if elapsed-previous_read > 0.25:
		previous_read = elapsed
		rss = maxi(rss,memory_kib())
	if elapsed < 9.5:
		return false
	samples.sort()
	var n = samples.size()
	var total = 0.0
	for value in samples:
		total += value
	var row = {
		"zone":ZONES[phase],"dragons":game.pool.dragons,
		"enemies":game.pool.live.size(),"frames":n,"avg_fps":1000*n/total,
		"min_fps":1000.0/maxf(0.001,samples[n-1]),"mean_ms":total/n,
		"median_ms":samples[floori(n*0.5)],"p95_ms":samples[floori(n*0.95)],
		"p99_ms":samples[floori(n*0.99)],"worst_ms":samples[n-1],
		"peak_sampled_rss_kib":rss,"engine_static_bytes":OS.get_static_memory_usage(),
		"mean_simulation_step_ms":0.001*sim_usec/maxi(1,steps),
		"draw_calls_last_frame":Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME)
	}
	rows.append(row)
	print(JSON.stringify(row))
	phase += 1
	if phase < LOADS.size():
		begin_stage(game)
		return false
	var report = {
		"date":Time.get_datetime_string_from_system(),"cpu":OS.get_processor_name(),
		"gpu":RenderingServer.get_video_adapter_name(),"os":OS.get_name()+" "+OS.get_version(),
		"godot":Engine.get_version_info().string,"resolution":str(game.view.size),
		"fps_cap":Engine.max_fps,"vsync_requested":game.settings.values[6],
		"wave_bpm":game.audio.run_bpm,"display":DisplayServer.get_name(),"results":rows
	}
	var file = FileAccess.open(OUTPUT,FileAccess.WRITE)
	if file:
		file.store_string(JSON.stringify(report,"  "))
		file.close()
		saved = true
		print(ProjectSettings.globalize_path(OUTPUT))
	return true
