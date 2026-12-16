extends RefCounted

const LOADS = [10,25,50]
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
	game.effects.reset()
	sim_usec = 0
	steps = 0
	game.player.pos = game.grid.start
	game.grid.rebuild(game.player.pos)
	var list = []
	for cell in game.grid.costs:
		var at = game.grid.center(cell)
		if at.y<27 and at.distance_to(game.player.pos) > 4:
			list.append(at)
	for i in LOADS[phase]:
		game.pool.spawn(list[(i*37)%list.size()],i%5,5)
	elapsed = 0
	previous_read = 0
	samples.clear()
	rss = 0
	last = Time.get_ticks_usec()

func tick(game):
	var now = Time.get_ticks_usec()
	var ms = (now-last)*0.001
	last = now
	elapsed += ms*0.001
	game.player.yaw = sin(elapsed*1.2)*1.26
	game.player.pos = Vector2(15.5+sin(elapsed*1.55)*3.2,19.6)
	game.player.camera(game.cam)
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
		"display":DisplayServer.get_name(),"results":rows
	}
	var file = FileAccess.open(OUTPUT,FileAccess.WRITE)
	if file:
		file.store_string(JSON.stringify(report,"  "))
		file.close()
		saved = true
		print(ProjectSettings.globalize_path(OUTPUT))
	return true
