extends RefCounted

const PAD_SPEED = 12
const AIM_ASSIST = 13
const TITLES = ["PRESET","RESOLUTION","ENEMY LIMIT","EFFECTS","SCANLINES","FPS LIMIT","VSYNC","SHOW FPS","FULLSCREEN","MUSIC","SOUND FX","MOUSE SPEED","STICK SPEED","AIM ASSIST"]
const SIZES = [Vector2i(320,180),Vector2i(480,270),Vector2i(640,360)]
const CAPS = [10,16,25,30,40,50,60,75,preload("res://scripts/maps/club_nova/enemies/pool.gd").MAX_ACTIVE]
const RATES = [0,30,60,90,120,144]
var steps = [4,4,CAPS.size(),4,2,6,2,2,2,11,11,20,20,3]
var values = [1,1,CAPS.size()-1,1,0,2,0,1,0,5,8,7,9,1]

func read(save):
	for i in values.size():
		values[i] = clampi(save.cfg.get_value("settings",TITLES[i],values[i]),0,steps[i]-1)
	# Older presets wrote their own cap. Keep a separately chosen lower limit.
	if not save.cfg.has_section_key("settings",TITLES[2]):
		var previous = save.cfg.get_value("settings","ACTIVE LIMIT",-1)
		if previous in range(6) and previous!=[1,3,4,5][values[0]]:
			values[2] = previous

func change(i,direction,save):
	values[i] = posmod(values[i]+direction,steps[i])
	if i == 0:
		var preset = values[0]
		values[1] = preset
		values[3] = preset
		values[4] = 0
	for k in values.size():
		save.cfg.set_value("settings",TITLES[k],values[k])
	save.flush()

func label(i):
	var v = values[i]
	match i:
		0: return ["ULTRA LOW","LOW","MEDIUM","HIGH"][v]
		1: return ["320X180","480X270","640X360","NATIVE"][v]
		2: return str(CAPS[v])
		3: return ["MINIMAL","LOW","MEDIUM","FULL"][v]
		5: return str(RATES[v]) if v else "OFF"
		9,10: return str(v*10)+"%"
		11,PAD_SPEED: return str(v+1)
		AIM_ASSIST: return ["OFF","LOW","STANDARD"][v]
	return "ON" if v else "OFF"

func apply(game):
	Engine.max_fps = RATES[values[5]]
	if DisplayServer.get_name() != "headless":
		DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_ENABLED if values[6] else DisplayServer.VSYNC_DISABLED)
		var mode = DisplayServer.WINDOW_MODE_FULLSCREEN if values[8] else DisplayServer.WINDOW_MODE_WINDOWED
		if DisplayServer.window_get_mode() != mode:
			DisplayServer.window_set_mode(mode)
	game.audio.volume(values[9],values[10])
	game.resize()
