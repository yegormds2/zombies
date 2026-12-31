extends Node

const ClubNova = preload("res://scripts/maps/club_nova/map.gd")
const Dust = preload("res://scripts/maps/de_dust_2x2/map.gd")
var selected_map = ClubNova
var district

const Difficulty = preload("res://scripts/core/difficulty.gd")
const Player = preload("res://scripts/gameplay/player.gd")
const Weapons = preload("res://scripts/gameplay/weapons.gd")
const Economy = preload("res://scripts/gameplay/economy.gd")
const Interaction = preload("res://scripts/gameplay/interaction.gd")
const Audio = preload("res://scripts/core/audio.gd")
const Settings = preload("res://scripts/core/settings.gd")
const Save = preload("res://scripts/core/save.gd")
const UI = preload("res://scripts/ui/ui.gd")
const Benchmark = preload("res://scripts/core/benchmark.gd")
const Smoke = preload("res://tests/smoke.gd")

var grid = ClubNova.Grid.new()
var club = ClubNova.Club.new()
var stage = ClubNova.Stage.new()
var moon = ClubNova.Moon.new()
var matrix = ClubNova.Matrix.new()
var pool
var effects
var defense = preload("res://scripts/gameplay/defense.gd").new()
var pickups
var bonuses
var player
var weapon
var waves = ClubNova.Waves.new()
var money
var perks
var interaction
var audio = Audio.new()
var settings = Settings.new()
var save = Save.new()
var ui = UI.new()
var view = SubViewport.new()
var screen = TextureRect.new()
var cam = Camera3D.new()
var confirmation = ""
var previous_menu = ""
var previous_index = 0
var mode = "main"
var back_to = "main"
var runtime = 0.0
var message = ""
var timer = 0.0
var bench
var auto_bench = false
var pad = preload("res://scripts/core/gamepad.gd").new()
var mouse_aim = false
var exiting = false
var trigger = false
var grenade_trigger = false
var held = false
var last_fps = -1
var sparks = []
var spark_cursor = 0

func _ready():
	get_tree().auto_accept_quit = false
	Input.joy_connection_changed.connect(_pad_connection)
	get_window().min_size = Vector2i(640,360)
	add_child(view)
	view.own_world_3d = true
	view.add_child(club)
	waves.setup_cache(view)
	club.build(grid)
	view.add_child(stage)
	stage.build(club)
	pool = ClubNova.Pool.new(view)
	effects = preload("res://scripts/gameplay/effects.gd").new(view)
	pickups = preload("res://scripts/gameplay/pickups.gd").new(view)
	bonuses = preload("res://scripts/gameplay/bonuses.gd").new(view)
	view.add_child(matrix)
	view.add_child(moon)
	view.audio_listener_enable_3d = true
	view.add_child(cam)
	cam.fov = Weapons.BASE_FOV
	cam.near = 0.045
	cam.far = 44
	cam.current = true
	screen.texture = view.get_texture()
	screen.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	screen.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	screen.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(screen)
	add_child(audio)
	audio.setup()
	add_child(ui)
	ui.game = self
	ui.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	get_viewport().size_changed.connect(resize)
	settings.read(save)
	settings.apply(self)
	make_sparks()
	menu("main")
	var args = OS.get_cmdline_user_args()
	if "--smoke" in args:
		var suite = Smoke.new()
		await suite.run(self)
	elif "--benchmark" in args:
		auto_bench = true
		start(true)

func resize():
	var window = get_viewport().get_visible_rect().size
	var factor = minf(window.x/480.0,window.y/270.0)
	screen.size = (Vector2(480,270)*factor).round()
	screen.position = ((window-screen.size)*0.5).round()
	ui.position = screen.position
	ui.scale = Vector2.ONE*factor
	var index = settings.values[1]
	view.size = settings.SIZES[index] if index < 3 else Vector2i(screen.size)
	ui.queue_redraw()

func make_sparks():
	var mesh = BoxMesh.new()
	mesh.size = Vector3.ONE*0.062
	var mat = StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.albedo_color = Color("ff3569")
	mesh.material = mat
	for i in 48:
		var node = MeshInstance3D.new()
		node.mesh = mesh
		node.visible = false
		view.add_child(node)
		sparks.append([node,Vector3.ZERO,0.0])

func damage(amount,origin,kind,electric=false):
	if not player.hurt(roundi(amount*Difficulty.DAMAGE[save.difficulty]/100.0)):
		return
	if electric:
		player.shock = 0.75
		player.cancel_slide()
		audio.play("warp",0.6)
	player.source = origin
	var side = (origin-player.pos).rotated(-player.yaw).x
	player.lean = -1.0 if side>0 else 1.0
	if kind==4:
		player.venom = 1.85
		audio.play("bite")
	audio.play("pain",0.82)

func hit_enemy(e,amount,head=false) -> bool:
	if matrix.state==matrix.GIANT:
		return false
	if e.role==e.BOSS and not matrix.active():
		stage.hit(self,amount)
	else:
		e.hurt(amount)
	if e.hp<=0:
		eliminate(e,head)
		return true
	return false

func eliminate(e,head,allow_bonus=true):
	pickups.on_kill(e)
	if allow_bonus:
		bonuses.on_kill(e,self)
	pool.retire(e)
	money.reward_kill(1 if matrix.state==matrix.COPIES else e.role,head)
	audio.play("kill",0.7)
	for i in [1,4,8,14][settings.values[3]]:
		var spark = sparks[spark_cursor]
		spark_cursor = (spark_cursor+1)%sparks.size()
		spark[0].visible = true
		spark[0].position = Vector3(e.pos.x,e.ground+e.height*0.67,e.pos.y)
		spark[1] = Vector3(randf_range(-2,2),randf_range(0,3),randf_range(-2,2))
		spark[2] = randf_range(0.15,0.38)

func update_music():
	var intermission = waves!=null and waves.wave>0 and waves.rest>0
	var wave = waves.wave if waves!=null else 0
	var boss_music = wave>0 and wave%5==0 if on_dust() else wave in [10,20]
	audio.soundtrack(mode,back_to,intermission,boss_music,not on_dust() and wave==15)

func wave_transition():
	update_music()
	if waves.rest>0 and waves.ANNOUNCEMENTS.has(waves.wave+1):
		audio.cue.stop()
	else:
		audio.wave_cue(waves.rest<=0)
	club.dj.sync(audio)

func release_controls():
	pad.cancel()
	mouse_aim = false
	trigger = false
	grenade_trigger = false
	held = false
	weapon.cancel_aim()
	cam.fov = Weapons.BASE_FOV

func menu(next):
	if mode=="music":
		ui.music.stop(audio)
	if next in ["main","music","play","benchmark"]:
		ui.music.load_profile(self)
	if next=="enemies":
		ui.gallery.opened = -1
	mode = next
	if mode=="profile":
		ui.profile.select(save,save.active)
	elif ui.profile.name_field.visible:
		ui.profile.finish_edit(false)
	if matrix.active():
		if mode in ["main","over"]:
			matrix.reset()
		else:
			matrix.mix(self)
	stage.ride.engine.stream_paused = mode!="play"
	update_music()
	ui.index = save.difficulty if mode=="difficulty" else 0
	if weapon!=null:
		release_controls()
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED if mode=="play" else Input.MOUSE_MODE_VISIBLE
	view.render_target_update_mode = SubViewport.UPDATE_ALWAYS if mode in ["play","benchmark"] else SubViewport.UPDATE_DISABLED
	ui.get_node("Night").visible = mode not in ["play","pause","confirm","perks","defense","over","encore","cleared","benchmark"]
	ui.queue_redraw()

func on_dust():
	return district!=null and district.visible

func start(test=false):
	if test:
		selected_map = ClubNova
	moon.reset(self)
	grid = selected_map.Grid.new()
	club.reset()
	matrix.reset()
	stage.reset(self)
	club.visible = selected_map==ClubNova
	if not club.visible:
		if district==null:
			district = Dust.World.new()
			view.add_child(district)
			district.build(grid)
		cam.environment = district.sky
		cam.far = 115
	if district!=null:
		district.visible = not club.visible
	bonuses.reset()
	pool.reset()
	pool.types = selected_map.Roster.TYPES
	pool.health_percent = 100 if test else Difficulty.HEALTH[save.difficulty]
	effects.reset()
	pickups.reset()
	defense.reset()
	for spark in sparks:
		spark[0].visible = false
		spark[2] = 0
	player = Player.new()
	player.pos = grid.start
	if on_dust(): player.yaw = 0.18
	player.camera(cam)
	weapon = Weapons.new()
	var cache = waves.cache
	waves = selected_map.Waves.new()
	waves.cache = cache
	waves.cache.hide()
	audio.cue.stop()
	audio.banner_music.stop()
	audio.reset_calls()
	money = Economy.new()
	perks = preload("res://scripts/gameplay/perks.gd").new()
	interaction = Interaction.new()
	runtime = 0
	timer = 0
	if test:
		bench = Benchmark.new()
		bench.begin_stage(self)
		menu("benchmark")
	else:
		menu("play")
		club.dj.sync(audio)

func finish_run():
	if mode!="encore":
		return
	save.record(money,waves.wave)
	menu("cleared")

func notice(text):
	message = text
	timer = 1.45

func confirm(action):
	if mode=="confirm":
		return
	confirmation = action
	previous_menu = mode
	previous_index = ui.index
	menu("confirm")
	ui.index = 1

func answer(yes):
	if mode!="confirm":
		return
	if not yes:
		menu(previous_menu)
		ui.index = previous_index
	elif confirmation=="quit":
		shutdown()
	elif confirmation=="restart":
		start()
	else:
		menu("main")

func _notification(what):
	if what==NOTIFICATION_WM_CLOSE_REQUEST and not exiting:
		if mode in ["play","pause","perks","defense","encore","confirm"] or (mode in ["settings","guide"] and back_to=="pause"):
			confirm("quit")
		else:
			shutdown()
	if what == NOTIFICATION_APPLICATION_FOCUS_OUT and mode=="play":
		menu("pause")

func shutdown(code=0):
	if exiting:
		return
	exiting = true
	for voice in audio.get_children():
		voice.stop()
	# Let the audio mixer release Vorbis playbacks before tearing down the tree.
	Engine.max_fps = 60
	for frame in 8:
		await get_tree().process_frame
	get_tree().quit(code)

func _pad_connection(device,connected):
	if not connected:
		pad.disconnect_pad(device)

func back():
	match mode:
		"confirm": answer(false)
		"music": menu("main")
		"enemies":
			if ui.gallery.opened>=0:
				ui.gallery.opened = -1
			else:
				menu("main")
		"profile":
			if ui.profile.name_field.visible:
				ui.profile.finish_edit(false)
				ui.queue_redraw()
			else:
				menu("main")
		"play": menu("pause")
		"pause","perks","defense": menu("play")
		"maps": menu("main")
		"difficulty": menu("maps")
		"settings","stats","guide": menu(back_to)
		"benchmark","results","over","cleared":
			auto_bench = false
			menu("main")

func interact(secondary):
	if moon.active() and (moon.locked() or (not secondary and moon.interact(self))):
		return
	if matrix.active():
		if not secondary:
			matrix.interact(self)
		return
	if stage.ride.state!=stage.ride.OFF:
		if not secondary:
			stage.ride.interact(self)
		return
	interaction.scan(self)
	if interaction.code=="defense":
		if not secondary:
			menu("defense")
	elif interaction.code=="service":
		defense.service(self,secondary)
		interaction.scan(self)
	elif interaction.code=="perks":
		if not secondary:
			menu("perks")
	elif interaction.code!="":
		money.purchase(interaction.code,self,secondary)

func pad_button(button):
	if button==JOY_BUTTON_START or (button==JOY_BUTTON_B and mode!="play"):
		back()
		return
	if mode!="play":
		match button:
			JOY_BUTTON_A: ui.keypress(KEY_ENTER)
			JOY_BUTTON_DPAD_UP: ui.keypress(KEY_UP)
			JOY_BUTTON_DPAD_DOWN: ui.keypress(KEY_DOWN)
			JOY_BUTTON_DPAD_LEFT: ui.keypress(KEY_LEFT)
			JOY_BUTTON_DPAD_RIGHT: ui.keypress(KEY_RIGHT)
		return
	if player.dance>0 or moon.locked():
		return
	if stage.ride.state!=stage.ride.OFF or matrix.seated() or matrix.state==matrix.PHONE_CALL or matrix.has_launcher():
		if button==JOY_BUTTON_RIGHT_STICK:
			interact(false)
		return
	if matrix.active() and button in [JOY_BUTTON_DPAD_LEFT,JOY_BUTTON_DPAD_RIGHT]:
		return
	match button:
		JOY_BUTTON_X:
			if not bonuses.speaker_active():
				weapon.refill(audio)
		JOY_BUTTON_Y: grenade_trigger = true
		JOY_BUTTON_RIGHT_STICK: interact(false)
		JOY_BUTTON_DPAD_DOWN: interact(true)
		JOY_BUTTON_DPAD_LEFT: defense.place(self,defense.TURRET)
		JOY_BUTTON_DPAD_RIGHT: defense.place(self,defense.WIRE)
		JOY_BUTTON_LEFT_SHOULDER, JOY_BUTTON_RIGHT_SHOULDER:
			if not bonuses.speaker_active():
				weapon.cycle(-1 if button==JOY_BUTTON_LEFT_SHOULDER else 1)

func _input(event):
	if exiting or (mode=="music" and ui.music.dialog and ui.music.dialog.visible):
		return
	if mode=="profile" and ui.profile.name_field.visible and event is InputEventKey:
		if event.pressed and event.keycode in [KEY_ENTER,KEY_KP_ENTER,KEY_ESCAPE]:
			ui.profile.finish_edit(event.keycode!=KEY_ESCAPE)
			ui.queue_redraw()
			get_viewport().set_input_as_handled()
		return
	if event is InputEventJoypadMotion or event is InputEventJoypadButton:
		pad.handle(event,self)
		return
	var watch_mouse = event is InputEventMouseMotion and moon.state==moon.WATCH
	if mode=="play" and (player.dance>0 or (moon.locked() and not watch_mouse)):
		if not (event is InputEventKey and event.physical_keycode in [KEY_ESCAPE,KEY_F11]):
			return
	if event is InputEventKey and event.pressed and not event.echo:
		pad.active = false
		var key = event.physical_keycode
		if key == KEY_F11:
			settings.change(8,1,save)
			settings.apply(self)
			return
		if key==KEY_ESCAPE:
			back()
			return
		if mode in ["over","cleared"] and key==KEY_R:
			confirm("restart")
		elif mode == "play":
			if matrix.active() and key in [KEY_T,KEY_B]:
				return
			if stage.ride.state!=stage.ride.OFF or matrix.seated() or matrix.state==matrix.PHONE_CALL or matrix.has_launcher():
				if key==KEY_E:
					interact(false)
				return
			if bonuses.speaker_active() and (key==KEY_R or (key>=KEY_1 and key<=KEY_5)):
				return
			if key >= KEY_1 and key <= KEY_5:
				weapon.select(key-KEY_1)
			elif key == KEY_R:
				weapon.refill(audio)
			elif key == KEY_G:
				grenade_trigger = true
			elif key in [KEY_T,KEY_B]:
				defense.place(self,defense.TURRET if key==KEY_T else defense.WIRE)
			elif key in [KEY_E,KEY_F]:
				interact(key==KEY_F)
		else:
			ui.keypress(key)
	elif event is InputEventMouseMotion:
		if event.screen_relative.length_squared()>0:
			pad.active = false
		if mode=="play":
			var ride = stage.ride
			if ride.state==ride.HAMMER:
				ride.reach = clampf(ride.reach+event.screen_relative.x*0.012,-4.1,4.1)
			elif ride.state in [ride.OFF,ride.PARKED]:
				player.look(event.screen_relative,(settings.values[11]+1)*0.00026/weapon.zoom())
		else:
			ui.pointer(event.position,false,1)
	elif event is InputEventMouseButton:
		pad.active = false
		if mode=="play" and (stage.ride.state!=stage.ride.OFF or matrix.seated() or matrix.has_launcher() or matrix.state==matrix.PHONE_CALL) and event.button_index!=MOUSE_BUTTON_LEFT:
			return
		if mode=="play" and event.button_index==MOUSE_BUTTON_RIGHT:
			mouse_aim = event.pressed
			weapon.aim_held = mouse_aim and not bonuses.speaker_active()
			return
		if not event.pressed:
			if event.button_index == MOUSE_BUTTON_LEFT:
				held = false
			return
		if mode=="play":
			match event.button_index:
				MOUSE_BUTTON_LEFT:
					trigger = true
					held = true
				MOUSE_BUTTON_WHEEL_UP, MOUSE_BUTTON_WHEEL_DOWN:
					if not bonuses.speaker_active():
						weapon.cycle(-1 if event.button_index==MOUSE_BUTTON_WHEEL_UP else 1)
		elif event.button_index in [MOUSE_BUTTON_LEFT,MOUSE_BUTTON_RIGHT]:
			ui.pointer(event.position,true,1 if event.button_index==MOUSE_BUTTON_LEFT else -1)

func _process(dt):
	if mode=="benchmark" and bench.tick(self):
		menu("results")
		if auto_bench:
			shutdown(0 if bench.saved else 1)
	if mode in ["play","benchmark"]:
		if club.visible:
			club.pulse(audio.beats(),audio.target_break>0)
			club.dj.sync(audio)
			club.bartender.frame = int(runtime*8)%8
		runtime += dt
		timer -= dt
		player.camera(cam)
		stage.ride.camera(cam)
		bonuses.shake(cam)
		if moon.locked():
			moon.camera(self)
	var fps = Engine.get_frames_per_second()
	if mode in ["play","benchmark","music","enemies"] or (settings.values[7] and fps != last_fps):
		last_fps = fps
		ui.queue_redraw()

func _physics_process(dt):
	if mode=="benchmark":
		var before = Time.get_ticks_usec()
		bench.simulate(dt,self)
		if bench.elapsed>=1.5:
			bench.sim_usec += Time.get_ticks_usec()-before
			bench.steps += 1
		return
	if mode!="play":
		return
	if matrix.seated() or moon.locked():
		waves.update(dt,self,settings.CAPS[settings.values[2]])
		trigger = false
		return
	var ride = stage.ride
	if ride.state!=ride.OFF:
		if ride.state==ride.PARKED:
			player.update(dt,grid,audio,0.0,pad)
			if pad.active:
				pad.look(dt,self)
		waves.update(dt,self,settings.CAPS[settings.values[2]])
		trigger = false
		return
	if player.dance<=0:
		weapon.aim_held = (mouse_aim or pad.armed[0]) and not bonuses.speaker_active() and not matrix.has_launcher() and not moon.loaded
		weapon.tick(dt,audio)
	var fov = weapon.field_of_view()
	if not is_equal_approx(cam.fov,fov):
		cam.fov = fov
	player.update(dt,grid,audio,weapon.aim,pad)
	player.camera(cam)
	if player.dance<=0 and pad.active and not pad.centered(pad.aim).is_zero_approx():
		pad.look(dt,self)
		player.camera(cam)
	grid.rebuild(player.pos,player.ground)
	interaction.scan(self)
	effects.update(dt,self)
	bonuses.update(dt,self)
	if player.dance<=0 and (trigger or held or pad.armed[1]):
		if moon.loaded:
			if trigger:
				moon.fire(self)
		elif matrix.has_launcher():
			if trigger:
				matrix.fire_rocket(self)
		elif bonuses.speaker_active():
			bonuses.fire(self)
		elif matrix.state!=matrix.PHONE_CALL:
			weapon.fire(self)
	trigger = false
	if player.dance<=0 and grenade_trigger:
		weapon.throw_grenade(self)
	grenade_trigger = false
	waves.update(dt,self,settings.CAPS[settings.values[2]])
	perks.tick(dt,self)
	defense.update(dt,self)
	pool.update(dt,self,matrix.active())
	pickups.update(dt,self)
	for spark in sparks:
		if spark[2] > 0:
			spark[2] -= dt
			spark[1].y -= dt*10
			spark[0].position += spark[1]*dt
			spark[0].visible = spark[2] > 0
	if mode=="play" and player.hp<=0:
		save.record(money,waves.wave)
		menu("over")
