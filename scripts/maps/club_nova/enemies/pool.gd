extends RefCounted

const Enemy = preload("res://scripts/maps/club_nova/enemies/enemy.gd")
const MAX_ACTIVE = 90
const Infected = preload("res://scripts/maps/club_nova/enemies/infected.tscn")
const HEALTH_BAR_STEPS = 32
const HEALTH_BAR_FRAME_HEIGHT = 5
var types = Enemy.TYPES
var free_list = []
var live = []
var fading = []
var health_percent = 100
var dragons = 0
var serial = 0
var group = 0
var shadows = MultiMesh.new()
const STRIKE = [0.94,0.61,1.26,1.08,1.05]

func _init(world):
	# One draw for the entire crowd's contact shadows.
	var disk = CylinderMesh.new()
	disk.top_radius = 0.36
	disk.bottom_radius = 0.36
	disk.height = 0.004
	disk.radial_segments = 8
	disk.rings = 0
	var material = StandardMaterial3D.new()
	material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	material.albedo_color = Color("100922")
	disk.material = material
	shadows.transform_format = MultiMesh.TRANSFORM_3D
	shadows.mesh = disk
	shadows.instance_count = MAX_ACTIVE
	shadows.visible_instance_count = 0
	var batch = MultiMeshInstance3D.new()
	batch.multimesh = shadows
	world.add_child(batch)
	var bar_texture = make_health_bar_texture()
	for i in MAX_ACTIVE:
		var e = Enemy.new()
		var s = Infected.instantiate()
		s.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
		s.billboard = BaseMaterial3D.BILLBOARD_FIXED_Y
		s.alpha_cut = SpriteBase3D.ALPHA_CUT_DISCARD
		world.add_child(s)
		e.sprite = s
		var bar = Sprite3D.new()
		bar.texture = bar_texture
		bar.vframes = HEALTH_BAR_STEPS+1
		bar.pixel_size = 0.024
		bar.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
		bar.billboard = BaseMaterial3D.BILLBOARD_ENABLED
		bar.alpha_cut = SpriteBase3D.ALPHA_CUT_DISCARD
		bar.visible = false
		world.add_child(bar)
		e.health_bar = bar
		free_list.append(e)

func make_health_bar_texture() -> ImageTexture:
	var image = Image.create_empty(HEALTH_BAR_STEPS+2,(HEALTH_BAR_STEPS+1)*HEALTH_BAR_FRAME_HEIGHT,false,Image.FORMAT_RGBA8)
	image.fill(Color("130b20"))
	for fill in HEALTH_BAR_STEPS+1:
		var y = fill*HEALTH_BAR_FRAME_HEIGHT+1
		image.fill_rect(Rect2i(1,y,HEALTH_BAR_STEPS,HEALTH_BAR_FRAME_HEIGHT-2),Color("54304c"))
		if fill > 0:
			image.fill_rect(Rect2i(1,y,fill,HEALTH_BAR_FRAME_HEIGHT-2),Color("ff3569"))
	return ImageTexture.create_from_image(image)

func spawn(at,kind,wave,ground=0.0):
	if live.size()>=MAX_ACTIVE:
		return false
	if free_list.is_empty():
		recycle(fading.pop_front())
	var e = free_list.pop_back()
	serial += 1
	e.wake(at,kind,wave,serial,health_percent,types)
	e.ground = ground+e.flight
	if e.role==Enemy.DRAGON and e.stats.textures.size()>1:
		e.variant = dragons%e.stats.textures.size()
		dragons += 1
	live.append(e)
	e.sprite.texture = e.stats.textures[e.variant]
	e.sprite.pixel_size = e.height/(94.0 if e.role==Enemy.BOSS else 62.0)
	e.sprite.modulate = Color.WHITE
	e.sprite.visible = true
	draw_enemy(e)
	return true

func retire(e):
	live.erase(e)
	fading.append(e)
	e.dead = 0.32
	e.health_bar.hide()
	if e.web:
		e.web.hide()

func recycle(e):
	e.sprite.visible = false
	e.health_bar.hide()
	if e.web:
		e.web.hide()
	free_list.append(e)

func reset():
	for e in live:
		recycle(e)
	for e in fading:
		recycle(e)
	live.clear()
	shadows.visible_instance_count = 0
	fading.clear()
	serial = 0
	dragons = 0
	group = 0

func draw_enemy(e):
	var s = e.sprite
	if e.pool_octopus:
		s.pixel_size = e.height/62.0
	var scale_y = 1.0
	if e.dead > 0:
		scale_y = e.dead/0.32
	var width = 2.55 if e.role==Enemy.SPIDER else (1.55 if e.role==Enemy.HOUND else 1.0)
	s.scale = Vector3(e.stats.get("width_scale",width),maxf(0.01,scale_y),1)
	s.position = Vector3(e.pos.x,e.ground+e.height*scale_y*0.5,e.pos.y)
	var frame = int(e.phase)%2
	if (e.role>=Enemy.BLASTER and e.attack>0.65) or e.windup>0 or e.breath>0 or (e.role<Enemy.FAN and e.role!=Enemy.MAGE and e.attack > STRIKE[e.role]):
		frame = 2
	if e.flash > 0 or e.dead > 0:
		frame = 3
	s.frame = frame
	var bar: Sprite3D = e.health_bar
	bar.visible = e.dead<=0 and e.health_bar_time>0
	if bar.visible:
		bar.position = Vector3(e.pos.x,e.ground+e.height+0.16,e.pos.y)
		bar.frame = clampi(roundi(float(e.hp)/e.max_hp*HEALTH_BAR_STEPS),1,HEALTH_BAR_STEPS-1)

func draw_web(e,cam):
	# Allocate only for affected enemies, then reuse the overlay on later waves.
	if not e.web:
		var web = Sprite3D.new()
		web.texture = preload("res://art/web.png")
		web.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
		web.billboard = BaseMaterial3D.BILLBOARD_FIXED_Y
		web.alpha_cut = SpriteBase3D.ALPHA_CUT_DISCARD
		web.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		e.sprite.get_parent().add_child(web)
		web.hide()
		e.web = web
	if not e.web.visible:
		e.web.scale = Vector3(2.45 if e.role==Enemy.SPIDER else 0.90,1.0,1)
		e.web.show()
	e.web.pixel_size = e.height/62.0
	# Place strands just in front of the billboard, keeping wall depth tests.
	var front = cam.basis.z
	front.y = 0
	e.web.position = e.sprite.position+front.normalized()*0.04

func update(dt,game,immortal):
	group = (group+1)%4
	shadows.visible_instance_count = live.size()
	for i in live.size():
		var e = live[i]
		if i%4 == group:
			var force = Vector2.ZERO
			for other in live:
				var diff = e.pos-other.pos
				var sq = diff.length_squared()
				if sq < 0.46 and sq > 0.00001 and absf(e.ground-other.ground)<3:
					force += diff.normalized()*(0.68-sqrt(sq))*3.5
			e.push = force.limit_length(e.speed*0.72)
		var winding = e.windup>0
		var dmg = e.move(dt,game)
		if not immortal:
			e.call_delay -= dt
			if e.call_delay<=0 or dmg>0 or (not winding and e.windup>0):
				var distance = e.pos.distance_to(game.player.pos)
				e.call_delay = 0.52+0.04*(i%5)
				if distance<14 or e.role==Enemy.BOSS:
					if e.stats.has("flight_ai"):
						e.call_delay = 4.5
					elif game.audio.enemy_call(e.role,distance,game.runtime):
						e.call_delay = 4.5+0.3*(i%7)
			if dmg:
				game.damage(dmg,e.pos,e.role)
		shadows.set_instance_transform(i,Transform3D(Basis.IDENTITY,Vector3(e.pos.x,e.ground-e.flight+0.017,e.pos.y)))
		draw_enemy(e)
		if e.web_time>0:
			draw_web(e,game.cam)
		elif e.web and e.web.visible:
			e.web.hide()
	game.effects.flames.visible_instance_count = game.effects.embers
	for i in range(fading.size()-1,-1,-1):
		var e = fading[i]
		e.dead -= dt
		if e.dead <= 0:
			fading.remove_at(i)
			recycle(e)
		else:
			if e.knockback!=Vector2.ZERO:
				e.pos = game.grid.slide(e.pos,e.knockback*dt,0.20,e.ground)
				e.ground = game.grid.standing_floor(e.pos,e.ground)
				e.knockback = e.knockback.move_toward(Vector2.ZERO,38*dt)
			draw_enemy(e)
