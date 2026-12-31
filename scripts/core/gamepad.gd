extends RefCounted

const DEADZONE = 0.20
const ASSIST_RANGE = 20.0
const ASSIST_CONE = PI/36

var device = -1
var move = Vector2.ZERO
var aim = Vector2.ZERO
var menu_direction = Vector2i.ZERO
var buttons = {}
var triggers = [false,false]
var armed = [false,false]
var active = false

func centered(stick):
	var magnitude = stick.length()
	if magnitude<=DEADZONE:
		return Vector2.ZERO
	return stick/magnitude*clampf((magnitude-DEADZONE)/(1.0-DEADZONE),0,1)

func cancel():
	# Require a new trigger press after a menu or an arena transition.
	armed.fill(false)
	buttons.clear()

func disconnect_pad(id):
	if id!=device:
		return
	device = -1
	move = Vector2.ZERO
	aim = Vector2.ZERO
	menu_direction = Vector2i.ZERO
	triggers.fill(false)
	cancel()
	active = false

func handle(event,game):
	if event is InputEventJoypadMotion:
		if event.device!=device and absf(event.axis_value)<=DEADZONE:
			return
	elif not event.pressed and event.device!=device:
		return
	if event.device!=device:
		disconnect_pad(device)
		device = event.device
	if event is InputEventJoypadButton:
		buttons[event.button_index] = event.pressed
		if event.pressed:
			active = true
			game.pad_button(event.button_index)
		return
	match event.axis:
		JOY_AXIS_LEFT_X: move.x = event.axis_value
		JOY_AXIS_LEFT_Y: move.y = event.axis_value
		JOY_AXIS_RIGHT_X: aim.x = event.axis_value
		JOY_AXIS_RIGHT_Y: aim.y = event.axis_value
		JOY_AXIS_TRIGGER_LEFT, JOY_AXIS_TRIGGER_RIGHT:
			var i = int(event.axis==JOY_AXIS_TRIGGER_RIGHT)
			var down = event.axis_value>(0.32 if triggers[i] else 0.50)
			if down and not triggers[i]:
				active = true
				armed[i] = game.mode=="play" and game.player.dance<=0
				if i==1 and armed[i]:
					game.trigger = true
			elif not down:
				armed[i] = false
			triggers[i] = down
	if event.axis in [JOY_AXIS_LEFT_X, JOY_AXIS_LEFT_Y, JOY_AXIS_RIGHT_X, JOY_AXIS_RIGHT_Y] and absf(event.axis_value)>DEADZONE:
		active = true
	var direction = Vector2i.ZERO
	if maxf(absf(move.x),absf(move.y))>=0.57:
		if absf(move.x)>absf(move.y):
			direction.x = int(signf(move.x))
		else:
			direction.y = int(signf(move.y))
	if direction!=menu_direction:
		menu_direction = direction
		if game.mode!="play":
			if direction.x!=0:
				game.ui.keypress(KEY_LEFT if direction.x<0 else KEY_RIGHT)
			elif direction.y!=0:
				game.ui.keypress(KEY_UP if direction.y<0 else KEY_DOWN)

func pressed(button):
	return buttons.get(button,false)

func look(dt,game):
	var stick = centered(aim)
	if stick.is_zero_approx() or not active:
		return
	var settings = game.settings
	var magnitude = stick.length()
	var speed = lerpf(0.65,4.2,settings.values[settings.PAD_SPEED]/19.0)
	var delta = stick/magnitude*pow(magnitude,1.5)*speed*dt/game.weapon.zoom()
	var assist = settings.values[settings.AIM_ASSIST]
	if assist>0 and game.weapon.slot!=4 and not game.bonuses.speaker_active():
		delta = assist_delta(game,delta,assist)
	game.player.look(delta,1.0)

func assist_delta(game,delta,strength):
	var p = game.player
	var origin = game.cam.position
	var forward = -game.cam.basis.z
	var best = ASSIST_CONE
	var error = Vector2.ZERO
	for enemy in game.pool.live:
		if enemy.hp<=0:
			continue
		var vertical = enemy.ground+enemy.height*0.65-origin.y
		var offset = enemy.pos-p.pos
		var length_sq = offset.length_squared()+vertical*vertical
		if length_sq>ASSIST_RANGE*ASSIST_RANGE or length_sq<0.001:
			continue
		var ray = Vector3(offset.x,vertical,offset.y)/sqrt(length_sq)
		var alignment = ray.dot(forward)
		if alignment<=cos(best):
			continue
		var dist = offset.length()
		if dist<=0.001 or game.grid.wall(p.pos,offset/dist,dist,origin.y,vertical/dist)<dist:
			continue
		best = acos(clampf(alignment,-1,1))
		error = Vector2(angle_difference(p.yaw,atan2(offset.x,-offset.y)),p.pitch+p.kick-atan2(vertical,dist))
	if best>=ASSIST_CONE:
		return delta
	var weight = (1.0-smoothstep(0,ASSIST_CONE,best))*strength*0.5
	# Let the stick pull away freely. Help only on turns toward the target.
	var toward = delta.dot(error)
	if toward<0.0 and error.length_squared()>0.00006:
		return delta
	var adjusted = delta*(1.0-0.42*weight)
	if game.weapon.aim>0.35 and toward>0.0:
		adjusted += error.limit_length(delta.length()*0.28)*weight
	return adjusted
