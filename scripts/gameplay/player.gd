extends RefCounted

var pos = Vector2.ZERO
var yaw = 0.0
var pitch = 0.0
var ground = 0.0
var dance = 0.0
var shock = 0.0
var venom = 0.0
var lean = 1.0
var lift = 0.0
var vy = 0.0
var eye = 1.55
var stride = 0.0
var motion = 0.0
var bob = 0.0
var kick = 0.0
const MAX_HP = 100
const REGEN_DELAY = 5.0
const REGEN_RATE = 20.0
const ARMOR_CAP = [0,50,100,150]
var max_hp = MAX_HP
var hp = MAX_HP
var speed_factor = 1.0
var regen_wait = 0.0
var regen_fraction = 0.0
var armor_level = 0
var armor = 0
var absorbed = 0
var source = Vector2.ZERO
var pain = 0.0
var velocity = Vector2.ZERO
var sliding = 0.0
var slide_end = false
var slide_delay = 0.0
var slide_dir = Vector2.ZERO
var crouched = false
var fire_slide = false

func cancel_slide():
	sliding = 0
	slide_end = false
	slide_delay = 0
	crouched = false

func travel(dt,grid,move,speed,crouch,sprint):
	slide_end = false
	slide_delay = maxf(0,slide_delay-dt)
	if crouch and not crouched and sprint and move.length()>0.45 and lift==0 and slide_delay<=0:
		sliding = 0.86 if fire_slide else 0.51
		slide_dir = move.normalized()
		slide_delay = sliding+0.85
	crouched = crouch
	if sliding<=0:
		velocity = velocity.move_toward(move*speed,dt*48)
		pos = grid.slide(pos,velocity*dt,0.23,ground)
		return
	slide_dir = slide_dir.lerp(move,dt*1.4).normalized()
	var fraction = sliding/(0.86 if fire_slide else 0.51)
	velocity = slide_dir*lerpf(4.2,14.8 if fire_slide else 11.2,fraction)
	var before = pos
	pos = grid.slide(pos,velocity*minf(dt,sliding),0.23,ground)
	sliding = maxf(0,sliding-dt)
	if pos.distance_squared_to(before)<0.00001:
		sliding = 0
	slide_end = sliding==0

func forward():
	return Vector2(sin(yaw),-cos(yaw))

func look(delta, sens):
	yaw += delta.x*sens
	pitch = clampf(pitch-delta.y*sens,-1.42,1.42)

func flinch():
	var t = 1.0-pain/0.48
	return sin(PI*minf(t*1.5,1.0))*(1.0-t)

func armor_max():
	return ARMOR_CAP[armor_level]

func regenerating():
	return hp>0 and hp<max_hp and regen_wait<=0.0

func recover(dt):
	var active_time = maxf(0.0,dt-regen_wait)
	regen_wait = maxf(0.0,regen_wait-dt)
	if not regenerating():
		return
	regen_fraction += active_time*REGEN_RATE
	var whole = floori(regen_fraction+0.000001)
	regen_fraction -= whole
	hp = mini(max_hp,hp+whole)

func hurt(amount):
	if pain>0.0 or hp<=0 or amount<=0:
		return false
	regen_wait = REGEN_DELAY
	regen_fraction = 0.0
	absorbed = mini(armor,roundi(amount*0.6))
	armor -= absorbed
	hp = maxi(0,hp-(amount-absorbed))
	pain = 0.48
	return true

func update(dt, grid, audio,aim=0.0,pad=null):
	recover(dt)
	pain = maxf(0,pain-dt)
	shock = maxf(0,shock-dt)
	venom = maxf(0,venom-dt)
	kick *= exp(-14*dt)
	if dance>0:
		cancel_slide()
		dance = maxf(0.0,dance-dt)
		if dance<0.00001:
			dance = 0
		velocity = Vector2.ZERO
		lift = 0
		vy = 0
		motion = 0
		bob = 0
		eye = 1.55
		return
	var crouch = Input.is_physical_key_pressed(KEY_ALT) or (pad!=null and pad.pressed(JOY_BUTTON_B))
	var sprint = shock<=0 and (Input.is_physical_key_pressed(KEY_SHIFT) or (pad!=null and pad.pressed(JOY_BUTTON_LEFT_STICK)))
	var speed = 2.35 if crouch else (6.55 if sprint else 4.35)
	speed = lerpf(speed,minf(speed,3.2),aim)*speed_factor
	if shock>0: speed *= 0.45
	speed *= 1.0-0.18*minf(1.0,venom/0.25)
	var x = int(Input.is_physical_key_pressed(KEY_D))-int(Input.is_physical_key_pressed(KEY_A))
	var y = int(Input.is_physical_key_pressed(KEY_S))-int(Input.is_physical_key_pressed(KEY_W))
	var movement = Vector2(x,y).normalized()
	if pad!=null:
		movement = (movement+pad.centered(pad.move)).limit_length()
	travel(dt,grid,movement.rotated(yaw),speed,crouch,sprint)
	ground = grid.standing_floor(pos,ground)
	var low_gravity = grid.lunar and grid.outside(Vector2i(pos))
	var jump = Input.is_physical_key_pressed(KEY_SPACE) or (pad!=null and pad.pressed(JOY_BUTTON_A))
	if lift == 0 and jump and not crouch and sliding<=0:
		vy = 5.2
	vy -= dt*(6.5 if low_gravity else 17.0)
	lift = maxf(0,lift+vy*dt)
	if grid.lunar and not low_gravity:
		lift = minf(lift,2.1)
	if lift == 0:
		vy = 0
	eye = move_toward(eye,0.72 if sliding>0 else (0.93 if crouch else 1.55),dt*7)
	motion = velocity.length()/6.55 if lift == 0 else 0.0
	bob = motion*lerpf(1.0,0.14,aim)
	var before = int(stride/PI)
	stride += motion*dt*12
	if sliding>0:
		bob *= 0.1
	elif int(stride/PI) != before:
		audio.play("step",0.36)

func camera(cam):
	cam.position = Vector3(pos.x,ground+eye+lift+sin(stride*2)*bob*0.035,pos.y)
	cam.rotation = Vector3(pitch+kick,-yaw,lean*flinch()*0.014)
	if dance>0:
		var beat = (3.0-dance)*TAU*preload("res://scripts/core/audio.gd").BOSS_BPM/60
		cam.position.y += 0.075*sin(beat)
		cam.rotation.z += sin(beat*0.5)*0.049*minf(1,dance*5)
