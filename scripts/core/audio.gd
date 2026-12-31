extends Node

var samples = {}
var voices = []
var cursor = 0
const FADE_SECONDS = 0.65
const CLUB_BPM = 128.0
const BOSS_BPM = 160.0
const CALLS = ["clubgoer","runner","bouncer","mage","spider","fan","dead_air","dragon"]
var calls = []
var next_call = 0.0
var repeat_after = []
var boss_music
var output_latency = 0.0
var boss_blend = 0.0
var target_boss = 0.0
const BANNER_TRACKS = {
	"intro_spiders":preload("res://sound/intro_spiders.ogg"),
	"intro_mages":preload("res://sound/intro_mages.ogg"),
	"intro_dragons":preload("res://sound/intro_dragons.ogg"),
	"intro_matrix":preload("res://sound/intro_matrix.ogg"),
	"intro_launch":preload("res://sound/warp.ogg"),
	"intro_boss":preload("res://sound/intro_boss.ogg"),
}
var preview
var run_bpm = CLUB_BPM
var in_matrix = false
var menu_music
var run_music
var break_music
var banner_music
var music_gain = 0.0
var blend = 0.0
var target = 0.0
var break_blend = 0.0
var target_break = 0.0
var level = 1.0
var target_level = 1.0
var hum
var cue
var sfx = 0.8

func voice():
	var v = AudioStreamPlayer.new()
	add_child(v)
	return v

func setup():
	output_latency = AudioServer.get_output_latency()
	for key in ["0","1","2","3","4","load","click","step","pain","buy","wave","wave_clear","kill","hex","flare","bite","supply","note","vinyl","pop","warp","bass_blast"]:
		samples[key] = load("res://sound/"+key+".ogg")
	for slot in 5:
		for tier in range(1,4):
			var key = "mod_%d_%d" % [slot,tier]
			samples[key] = load("res://sound/"+key+".ogg")
	for key in CALLS:
		var call_voice = voice()
		call_voice.stream = load("res://sound/"+key+".ogg")
		calls.append(call_voice)
		repeat_after.append(0.0)
	for i in 12:
		voices.append(voice())
	# Keep the wave cue independent of the rotating combat sound pool.
	preview = voice()
	preview.finished.connect(apply_mix)
	cue = voice()
	banner_music = voice()
	menu_music = loop_voice(preload("res://sound/afterglow.ogg"))
	run_music = loop_voice(preload("res://sound/midnight_run.ogg"))
	boss_music = loop_voice(preload("res://sound/overdrive.ogg"))
	break_music = loop_voice(preload("res://sound/wave_break.ogg"))
	hum = loop_voice(preload("res://sound/hum.ogg"))
	menu_music.play()
	hum.play()
	set_process(false)

func loop_voice(stream):
	var v = voice()
	stream.loop = true
	v.stream = stream
	v.volume_db = -100.0
	return v

func volume(track,effects):
	sfx = effects*0.08
	if sfx==0:
		for v in calls:
			v.stop()
	set_process(true)
	cue.volume_db = linear_to_db(maxf(0.00001,sfx*0.36))
	music_gain = track*0.049
	apply_mix()
	banner_music.volume_db = linear_to_db(maxf(0.00001,music_gain*0.9))
	hum.volume_db = linear_to_db(maxf(0.00001,sfx*0.42))

func wave_cue(starting):
	cue.stream = samples["wave" if starting else "wave_clear"]
	if sfx>0:
		cue.play()

func play_banner(key):
	banner_music.stream = BANNER_TRACKS[key]
	banner_music.play()

func reset_calls():
	next_call = 0
	repeat_after.fill(0.0)
	for v in calls:
		v.stop()

func enemy_call(kind,distance,now):
	if kind>=8:
		kind = [3,2,4,7][kind-8]
	# Reserve a voice for each species. Leave gaps for attack warnings.
	if sfx==0 or now<next_call or now<repeat_after[kind]:
		return false
	var v = calls[kind]
	next_call = now+0.32
	repeat_after[kind] = now+1.65
	v.volume_db = linear_to_db(sfx*lerpf(0.95,0.34,clampf(distance/15.0,0,1)))
	v.pitch_scale = randf_range(0.93,1.07)
	v.play()
	return true

func beats():
	var track = boss_music if target_boss>0 else (break_music if target_break>0 else run_music)
	var bpm = BOSS_BPM if target_boss>0 else (CLUB_BPM if target_break>0 else run_bpm)
	var seconds = track.get_playback_position()+AudioServer.get_time_since_last_mix()-output_latency
	return maxf(0.0,seconds)*bpm/60.0

func soundtrack(mode,back_to,intermission=false,boss=false,matrix=false):
	var paused = mode in ["pause","perks","defense","encore","confirm"] or (mode in ["guide","settings"] and back_to=="pause")
	target = 1.0 if mode in ["play","benchmark"] or paused else 0.0
	in_matrix = matrix and not intermission and target==1.0
	target_level = 0.38 if paused else 1.0
	target_break = 1.0 if target==1.0 and intermission else 0.0
	target_boss = 1.0 if target==1.0 and boss and not intermission else 0.0
	for v in calls:
		v.stream_paused = paused
	cue.stream_paused = paused
	banner_music.stream_paused = paused
	if target==0.0:
		cue.stop()
		reset_calls()
	if target_break==0.0:
		banner_music.stop()
	var incoming = menu_music
	if target==1.0:
		incoming = break_music if target_break==1.0 else (boss_music if target_boss==1.0 else run_music)
	incoming.stream_paused = in_matrix
	if not in_matrix and not incoming.playing:
		incoming.play()
	# Always settle the mix, even when two screen changes occur within a frame.
	set_process(true)

func _process(dt):
	blend = move_toward(blend,target,dt/FADE_SECONDS)
	boss_blend = move_toward(boss_blend,target_boss,dt*3.0)
	break_blend = move_toward(break_blend,target_break,dt*3.0)
	level = move_toward(level,target_level,dt*3.0)
	apply_mix()
	if blend==target and boss_blend==target_boss and break_blend==target_break and level==target_level:
		if target==0.0:
			run_music.stop()
			break_music.stop()
		else:
			menu_music.stop()
		if target_boss==0.0:
			boss_music.stop()
		if target_break==0.0:
			break_music.stop()
		if target_break>0 or target_boss>0 or in_matrix:
			# Keep the normal track's playhead through the entire boss fight.
			run_music.stream_paused = true
		set_process(false)

func apply_mix():
	# Equal-power crossfade. Only decode both streams during the transition.
	var gain = music_gain*level
	preview.volume_db = linear_to_db(maxf(0.00001,gain))
	menu_music.volume_db = -100 if preview.playing else linear_to_db(maxf(0.00001,gain*cos(blend*PI*0.5)))
	var game_gain = gain*sin(blend*PI*0.5)
	var break_angle = break_blend*PI*0.5
	var combat_gain = game_gain*cos(break_angle)
	run_music.volume_db = linear_to_db(maxf(0.00001,combat_gain*cos(boss_blend*PI*0.5)))
	boss_music.volume_db = linear_to_db(maxf(0.00001,combat_gain*sin(boss_blend*PI*0.5)))
	break_music.volume_db = linear_to_db(maxf(0.00001,game_gain*sin(break_angle)*0.65))

func play(key,gain=1.0):
	if sfx==0:
		return
	var v = voices[cursor]
	cursor = (cursor+1)%voices.size()
	v.stream = samples[key]
	v.volume_db = linear_to_db(sfx*gain)
	v.pitch_scale = randf_range(0.94,1.05)
	v.play()
