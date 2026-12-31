extends RefCounted

const NAMES = ["MIDNIGHT RUN","STATIC RIOT","OVERDRIVE","AFTERGLOW","WAVE BREAK",
	"WEB RUSH","HEX CHOIR","DEAD AIR","DRAGON TIME","ENTER THE MATRIX","DAY OFF","RED ALERT"]
const ROLES = ["WAVES","BIG BEAT","BOSS","MENU","BREAK","WAVE 05","WAVE 08","WAVE 10","WAVE 11","WAVE 15","BLUE","RED"]
const TRACKS = [preload("res://sound/midnight_run.ogg"),preload("res://sound/static_riot.ogg"),
	preload("res://sound/overdrive.ogg"),preload("res://sound/afterglow.ogg"),preload("res://sound/wave_break.ogg"),
	preload("res://sound/intro_spiders.ogg"),preload("res://sound/intro_mages.ogg"),
	preload("res://sound/intro_boss.ogg"),preload("res://sound/intro_dragons.ogg"),
	preload("res://sound/intro_matrix.ogg"),preload("res://sound/day_off.ogg"),preload("res://sound/red_alert.ogg")]
const BPM = {0:128.0,1:144.0,2:160.0,3:60.0/0.55,4:128.0,10:80.0,11:120.0}
const CUSTOM = 12
const IMPORT = CUSTOM+1
const TEMPO = IMPORT+1
const BACK = TEMPO+1
var dialog: FileDialog
var section = ""
var custom
var filename = ""
var bpm = 128
var selected = 0
var preview = -1
var note = ""

func bounds(i):
	if i<=CUSTOM:
		return Rect2(62,52+i*12,356,11)
	return [Rect2(62,210,134,18),Rect2(200,210,126,18),Rect2(330,210,88,18)][i-IMPORT]

func decode(path):
	var file = FileAccess.open(path,FileAccess.READ)
	if not file or file.get_length()>64*1024*1024 or file.get_length()<16:
		return null
	var bytes = file.get_buffer(file.get_length())
	var stream
	match path.get_extension().to_lower():
		"mp3":
			stream = AudioStreamMP3.new()
			stream.data = bytes
		"ogg":
			stream = AudioStreamOggVorbis.load_from_buffer(bytes)
	if stream==null or stream.get_length()<=0:
		return null
	stream.loop = true
	return stream

func song_path(extension):
	var prefix = "user://smoke_" if "--smoke" in OS.get_cmdline_user_args() else "user://"
	return prefix+section+"."+extension.to_lower()

func load_profile(game):
	var save = game.save
	var key = "player_%d" % save.active
	if key==section:
		return
	section = key
	note = ""
	bpm = clampi(save.cfg.get_value(key,"bpm",128),60,220)
	filename = save.cfg.get_value(key,"song","")
	custom = null
	if filename!="":
		custom = decode(song_path(filename.get_extension()))
		if custom==null:
			note = "FILE UNAVAILABLE / PLEASE IMPORT AGAIN"
	selected = save.cfg.get_value(key,"music",0)
	if selected==9: # Custom track in profiles saved before wave 15.
		selected = CUSTOM
	if not selectable(selected):
		selected = 0
	apply(game.audio)

func selectable(i):
	return BPM.has(i) or (i==CUSTOM and custom!=null)

func apply(audio):
	var stream = custom if selected==CUSTOM else TRACKS[selected]
	stream.loop = true
	audio.run_bpm = bpm if selected==CUSTOM else BPM[selected]
	if audio.run_music.stream!=stream:
		audio.run_music.stream = stream

func select(i,game):
	if not selectable(i):
		return
	selected = i
	apply(game.audio)
	var save = game.save
	save.cfg.set_value(section,"music",i)
	save.cfg.set_value(section,"song",filename)
	save.cfg.set_value(section,"bpm",bpm)
	note = "WAVE SOUNDTRACK SAVED" if save.flush() else "COULD NOT SAVE MUSIC SETTINGS"

func import_track(path,game):
	var stream = decode(path)
	if stream==null:
		note = "USE A VALID MP3 OR OGG VORBIS FILE UP TO 64 MB"
		return
	var target = song_path(path.get_extension())
	var temp = target+".tmp"
	if DirAccess.copy_absolute(path,temp)!=OK or DirAccess.rename_absolute(temp,target)!=OK:
		note = "COULD NOT COPY FILE"
		return
	stop(game.audio)
	custom = stream
	filename = path.get_file()
	select(CUSTOM,game)
	game.ui.index = CUSTOM
	note = "IMPORTED / SET BPM FOR THE DANCE FLOOR"

func open_file(game):
	if not dialog:
		dialog = FileDialog.new()
		dialog.file_mode = FileDialog.FILE_MODE_OPEN_FILE
		dialog.access = FileDialog.ACCESS_FILESYSTEM
		dialog.filters = PackedStringArray(["*.mp3,*.ogg,*.MP3,*.OGG ; MP3 / Ogg Vorbis"])
		dialog.title = "Choose Music for Waves"
		dialog.current_dir = OS.get_system_dir(OS.SYSTEM_DIR_MUSIC)
		game.add_child(dialog)
		dialog.file_selected.connect(import_track.bind(game))
	dialog.popup_centered_ratio(0.82)

func stop(audio):
	audio.preview.stop()
	audio.preview.stream = null
	preview = -1
	audio.apply_mix()

func activate(game,action):
	var i = game.ui.index
	var audio = game.audio
	note = ""
	if i==BACK:
		game.back()
	elif i==IMPORT or (i==CUSTOM and custom==null):
		open_file(game)
	elif i==TEMPO:
		bpm = clampi(bpm+(-1 if action<0 else 1),60,220)
		select(selected,game)
	elif action>0 and selectable(i):
		select(i,game)
	else:
		var playing = preview==i and audio.preview.playing
		stop(audio)
		if not playing:
			preview = i
			audio.preview.stream = custom if i==CUSTOM else TRACKS[i]
			audio.preview.play()
			audio.apply_mix()

func draw(ui):
	var audio = ui.game.audio
	ui.box(50,11,380,247,ui.GLASS)
	ui.box(50,11,380,2,ui.ROSE)
	ui.center(19,"NOVA RADIO",ui.ICE,2)
	ui.center(39,"A LISTEN   /   RIGHT SET FOR WAVES" if ui.game.pad.active else "ENTER / CLICK TO LISTEN    RIGHT / WAVES TO SELECT",ui.DIM)
	for i in BACK+1:
		var r = bounds(i)
		var y = r.position.y
		var focus = ui.index==i
		var c = ui.INK if focus else ui.PAPER
		ui.draw_rect(r,ui.ICE if focus else Color("25193e"))
		if i>=IMPORT:
			var label = ["IMPORT MP3 / OGG","-  %d BPM  +" % bpm,"BACK"][i-IMPORT]
			ui.text(r.get_center().x-label.length()*3,y+5,label,c)
			continue
		var playing = preview==i and audio.preview.playing
		ui.text(69,y+2,"II" if playing else ">",c)
		if i==CUSTOM:
			if custom:
				ui.profile.draw_name(ui,88,y+10,170,filename,c)
			else:
				ui.text(88,y+2,"IMPORT YOUR TRACK",c)
		else:
			ui.text(88,y+2,NAMES[i],c)
		ui.text(261,y+2,"CUSTOM" if i==CUSTOM else ROLES[i],ui.INK if focus else ui.DIM)
		if selectable(i):
			ui.box(335,y,83,11,ui.SUN if selected==i else Color("452858"))
			ui.text(350,y+2,"ON WAVES" if selected==i else "SET WAVES",ui.INK if selected==i else ui.PAPER)
		if playing:
			ui.box(62,y+10,356*audio.preview.get_playback_position()/audio.preview.stream.get_length(),1,ui.ROSE)
	ui.center(239,note if note!="" else "CUSTOM BPM   /   LEFT - RIGHT TO CHANGE",ui.SUN)
