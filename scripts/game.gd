extends Node

const Difficulty = preload("res://scripts/difficulty.gd")
const Grid = preload("res://scripts/grid.gd")
const Player = preload("res://scripts/player.gd")
const Weapons = preload("res://scripts/weapons.gd")
const Club = preload("res://scripts/club.gd")
const Pool = preload("res://scripts/pool.gd")
const Waves = preload("res://scripts/waves.gd")
const Economy = preload("res://scripts/economy.gd")
const Interaction = preload("res://scripts/interaction.gd")
const Audio = preload("res://scripts/audio.gd")
const Settings = preload("res://scripts/settings.gd")
const Save = preload("res://scripts/save.gd")
const UI = preload("res://scripts/ui.gd")
const Benchmark = preload("res://scripts/benchmark.gd")
const Smoke = preload("res://tests/smoke.gd")

var grid = Grid.new()
var club = Club.new()
var stage = preload("res://scripts/stage.gd").new()
var pool
var effects
var pickups
var bonuses
var player
var weapon
var waves = Waves.new()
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
var mode = "main"
var back_to = "main"
var runtime = 0.0
var message = ""
var timer = 0.0
var bench
var auto_bench = false
var pad = preload("res://scripts/gamepad.gd").new()
var mouse_aim = false
var exiting = false
var trigger = false
var grenade_trigger = false
var held = false
var last_fps = -1
var sparks = []
var spark_cursor = 0

func _ready():
	Input.joy_connection_changed.connect(_pad_connection)
	get_window().min_size = Vector2i(640,360)
	add_child(view)
	view.own_world_3d = true
	view.add_child(club)
	waves.setup_cache(view)
	club.build(grid)
	view.add_child(stage)
	stage.build(club)
	pool = Pool.new(view)
	effects = preload("res://scripts/effects.gd").new(view)
	pickups = preload("res://scripts/pickups.gd").new(view)
	bonuses = preload("res://scripts/bonuses.gd").new(view)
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

func damage(amount,origin,kind):
	if not player.hurt(roundi(amount*Difficulty.DAMAGE[save.difficulty]/100.0)):
		return
	player.source = origin
	var side = (origin-player.pos).rotated(-player.yaw).x
	player.lean = -1.0 if side>0 else 1.0
	if kind==4:
		player.venom = 1.85
		audio.play("bite")
	audio.play("pain",0.82)

func hit_enemy(e,amount,head=false) -> bool:
	if e.kind==e.BOSS:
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
	money.reward_kill(e.kind,head)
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
	audio.soundtrack(mode,back_to,intermission,waves!=null and waves.wave==10)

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
	mode = next
	update_music()
	ui.index = save.difficulty if mode=="difficulty" else 0
	if weapon!=null:
		release_controls()
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED if mode=="play" else Input.MOUSE_MODE_VISIBLE
	view.render_target_update_mode = SubViewport.UPDATE_ALWAYS if mode in ["play","benchmark"] else SubViewport.UPDATE_DISABLED
	ui.queue_redraw()

func start(test=false):
	grid = Grid.new()
	club.reset()
	stage.reset(self)
	bonuses.reset()
	pool.reset()
	pool.health_percent = 100 if test else Difficulty.HEALTH[save.difficulty]
	effects.reset()
	pickups.reset()
	for spark in sparks:
		spark[0].visible = false
		spark[2] = 0
	player = Player.new()
	player.pos = grid.start
	player.camera(cam)
	weapon = Weapons.new()
	var cache = waves.cache
	waves = Waves.new()
	waves.cache = cache
	waves.cache.hide()
	audio.cue.stop()
	audio.banner_music.stop()
	audio.reset_calls()
	money = Economy.new()
	perks = preload("res://scripts/perks.gd").new()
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

func _notification(what):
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
		"play": menu("pause")
		"pause","perks": menu("play")
		"settings","stats","guide","difficulty": menu(back_to)
		"benchmark","results","over","cleared":
			auto_bench = false
			menu("main")

func interact(secondary):
	interaction.scan(self)
	if interaction.code=="perks":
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
	if player.dance>0:
		return
	match button:
		JOY_BUTTON_X:
			if not bonuses.speaker_active():
				weapon.refill(audio)
		JOY_BUTTON_Y: grenade_trigger = true
		JOY_BUTTON_RIGHT_STICK: interact(false)
		JOY_BUTTON_DPAD_DOWN: interact(true)
		JOY_BUTTON_LEFT_SHOULDER, JOY_BUTTON_RIGHT_SHOULDER:
			if not bonuses.speaker_active():
				weapon.cycle(-1 if button==JOY_BUTTON_LEFT_SHOULDER else 1)

func _input(event):
	if exiting:
		return
	if event is InputEventJoypadMotion or event is InputEventJoypadButton:
		pad.handle(event,self)
		return
	if mode=="play" and player.dance>0:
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
			start()
		elif mode == "play":
			if bonuses.speaker_active() and (key==KEY_R or (key>=KEY_1 and key<=KEY_5)):
				return
			if key >= KEY_1 and key <= KEY_5:
				weapon.select(key-KEY_1)
			elif key == KEY_R:
				weapon.refill(audio)
			elif key == KEY_G:
				grenade_trigger = true
			elif key in [KEY_E,KEY_F]:
				interact(key==KEY_F)
		else:
			ui.keypress(key)
	elif event is InputEventMouseMotion:
		if event.screen_relative.length_squared()>0:
			pad.active = false
		if mode=="play":
			player.look(event.screen_relative,(settings.values[11]+1)*0.00026/weapon.zoom())
		else:
			ui.pointer(false,1)
	elif event is InputEventMouseButton:
		pad.active = false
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
			ui.pointer(true,1 if event.button_index==MOUSE_BUTTON_LEFT else -1)

func _process(dt):
	if mode=="benchmark" and bench.tick(self):
		menu("results")
		if auto_bench:
			shutdown(0 if bench.saved else 1)
	if mode=="play":
		club.pulse(audio.beats(),audio.target_break>0)
		if club.visible:
			club.dj.sync(audio)
			club.bartender.frame = int(runtime*8)%8
		runtime += dt
		timer -= dt
		player.camera(cam)
		bonuses.shake(cam)
	var fps = Engine.get_frames_per_second()
	if mode in ["play","benchmark"] or (settings.values[7] and fps != last_fps):
		last_fps = fps
		ui.queue_redraw()

func _physics_process(dt):
	if mode=="benchmark":
		var before = Time.get_ticks_usec()
		grid.rebuild(player.pos)
		pool.update(dt,self,true)
		effects.update(dt,self,true)
		if bench.elapsed>=1.5:
			bench.sim_usec += Time.get_ticks_usec()-before
			bench.steps += 1
		return
	if mode!="play":
		return
	if player.dance<=0:
		weapon.aim_held = (mouse_aim or pad.armed[0]) and not bonuses.speaker_active()
		weapon.tick(dt,audio)
	var fov = weapon.field_of_view()
	if not is_equal_approx(cam.fov,fov):
		cam.fov = fov
	player.update(dt,grid,audio,weapon.aim,pad)
	player.camera(cam)
	if player.dance<=0 and pad.active and not pad.centered(pad.aim).is_zero_approx():
		pad.look(dt,self)
		player.camera(cam)
	grid.rebuild(player.pos)
	interaction.scan(self)
	effects.update(dt,self)
	bonuses.update(dt,self)
	if player.dance<=0 and (trigger or held or pad.armed[1]):
		if bonuses.speaker_active():
			bonuses.fire(self)
		else:
			weapon.fire(self)
	trigger = false
	if player.dance<=0 and grenade_trigger:
		weapon.throw_grenade(self)
	grenade_trigger = false
	waves.update(dt,self,settings.CAPS[settings.values[2]])
	perks.tick(dt,self)
	pool.update(dt,self,false)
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
