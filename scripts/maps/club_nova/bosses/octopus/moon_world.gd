extends Node3D

const Grid = preload("res://scripts/maps/club_nova/bosses/octopus/moon_grid.gd")
const Enemy = preload("res://scripts/maps/club_nova/enemies/enemy.gd")
const STEEL = "625d95"
const INK = "201c45"
const WHITE = "e8ecff"
const ICE = "4fffff"
const ROSE = "ff236e"
const GOLD = "ffbf50"
const MINT = "7aff91"
const NAMES = {"S":"SHOTGUN","R":"RIFLE","T":"SMG","M":"AMMO","H":"ARMOR","U":"UPGRADE","X":"BLAST","perks":"PERKS","defense":"DEFENSE"}
var materials = {}
var terrain
var base
var wall
var cage
var dj
var legs = []
var craft
var exhaust
var flag
var payload
var chart
var charge
var saucer
var beam
var rescue
var voyage
var ship
var earth
var luna
var debris
var flame
var blast
var high_five
var sky
var traders = []

func group(parent,at=Vector3.ZERO):
	var node = Node3D.new()
	parent.add_child(node)
	node.position = at
	return node

func shape(parent,mesh,at,color,style):
	var key = color+str(style)
	if not materials.has(key):
		var mat = ShaderMaterial.new()
		mat.shader = preload("res://scripts/maps/club_nova/bosses/octopus/lunar_surface.gdshader")
		mat.set_shader_parameter("tint",Color(color))
		mat.set_shader_parameter("style",style)
		materials[key] = mat
	mesh.material = materials[key]
	var node = MeshInstance3D.new()
	node.mesh = mesh
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(node)
	node.position = at
	return node

func box(parent,at,size,color,style=0):
	var mesh = BoxMesh.new()
	mesh.size = size
	return shape(parent,mesh,at,color,style)

func drum(parent,at,r,h,color,top=-1.0,style=2):
	var mesh = CylinderMesh.new()
	mesh.radial_segments = 16
	mesh.rings = 1
	mesh.bottom_radius = r
	mesh.top_radius = r if top<0 else top
	mesh.height = h
	return shape(parent,mesh,at,color,style)

func ball(parent,at,r,color,style=0):
	var mesh = SphereMesh.new()
	mesh.radius = r
	mesh.height = r*2
	mesh.radial_segments = 32
	mesh.rings = 16
	return shape(parent,mesh,at,color,style)

func sign_at(parent,at,title,tint,size=0.009,billboard=true):
	var node = Label3D.new()
	node.text = title
	node.font_size = 44
	node.outline_size = 10
	node.outline_modulate = Color(INK)
	node.modulate = Color(tint)
	node.pixel_size = size
	node.billboard = BaseMaterial3D.BILLBOARD_FIXED_Y if billboard else BaseMaterial3D.BILLBOARD_DISABLED
	parent.add_child(node)
	node.position = at
	return node

func actor(parent,at,art,frames,size):
	var node = Sprite3D.new()
	node.hframes = frames
	node.texture = art
	node.pixel_size = size
	node.billboard = BaseMaterial3D.BILLBOARD_FIXED_Y
	node.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
	node.alpha_cut = SpriteBase3D.ALPHA_CUT_DISCARD
	parent.add_child(node)
	node.position = at
	return node

func rocket(parent):
	var root = group(parent)
	drum(root,Vector3(0,2.6,0),0.98,3.6,WHITE)
	drum(root,Vector3(0,5.3,0),0.99,1.85,ROSE,0.04)
	drum(root,Vector3(0,4.3,0),1,0.19,INK)
	drum(root,Vector3(0,1.3,0),1,0.36,ROSE)
	drum(root,Vector3(0,0.52,0),0.88,0.62,INK,0.57)
	for i in 4:
		var side = group(root)
		side.rotation.y = i*PI/2
		box(side,Vector3(1.14,0.96,0),Vector3(0.44,1.92,0.17),ROSE,2).rotation.z = 0.34
		ball(side,Vector3(0,3.33,0.94),0.44,INK).scale.z = 0.32
		ball(side,Vector3(0,3.33,1.01),0.33,ICE).scale.z = 0.3
	return root

func build_flight():
	voyage = group(self)
	ship = rocket(voyage)
	flame = drum(ship,Vector3(0,-1.35,0),0.04,3.3,GOLD,0.74,0)
	drum(ship,Vector3(0,-0.51,0),0.27,1.7,WHITE,0.62,0)
	earth = ball(voyage,Vector3.ZERO,1,"1b74ec",3)
	luna = ball(voyage,Vector3.ZERO,1,"d0c9fa",4)
	voyage.hide()

func build_landscape(grid):
	terrain = group(self)
	box(terrain,Vector3(40,-0.16,24),Vector3(150,0.3,130),"827ca8",1)
	var rng = RandomNumberGenerator.new()
	rng.seed = 2703
	for i in 92:
		var x = rng.randf_range(-10,90)
		var z = rng.randf_range(-8,55)
		if x>-1 and x<81 and z>-1 and z<48:
			continue
		var rock = drum(terrain,Vector3(x,0,z),rng.randf_range(4,10),rng.randf_range(7,22),"68608b",0.7,1)
		rock.rotation.z = rng.randf_range(-0.45,0.45)
	for row in [[0.5,23.5,1,47],[23.5,0.5,45,1],[23.5,46.5,45,1],[46.5,10,1,20],[46.5,37,1,18],
			[63,7.5,32,1],[63,39.5,32,1],[79.5,23.5,1,33]]:
		var at = Vector3(row[0],0.47,row[1])
		box(terrain,at,Vector3(row[2],1,row[3]),INK,2)
		box(terrain,at+Vector3.UP*0.5,Vector3(row[2],0.07,row[3]),ICE)
	wall = group(terrain,Vector3(46.5,0,24))
	box(wall,Vector3(0,4,0),Vector3(1,8,8),INK,2)
	for i in 9:
		box(wall,Vector3(-0.51,i*0.94,0),Vector3(0.06,0.08,8),ROSE)
	sign_at(wall,Vector3(-0.6,2,0),"SECTOR 02   /   LOCKED",WHITE)
	for tile in Grid.OUTPOSTS:
		station(terrain,grid,tile,Grid.OUTPOSTS[tile])
	for tile in [Vector2i(71,31),Vector2i(54,14)]:
		station(terrain,grid,tile,"M")
	for p in grid.spawns:
		if grid.outside(Vector2i(p)):
			drum(terrain,grid.at(p),0.84,0.05,ROSE,-1,0)
			drum(terrain,grid.at(p,0.03),0.75,0.03,INK)
	craft = rocket(terrain)
	craft.position = Vector3(29,0,41)
	exhaust = drum(craft,Vector3(0,-1.6,0),0.1,3.6,GOLD,0.72,0)
	flag = group(terrain,Vector3(20.6,0,36))
	box(flag,Vector3(0,1.7,0),Vector3(0.06,3.4,0.06),WHITE)
	box(flag,Vector3(1.35,2.75,0),Vector3(2.7,1.05,0.07),ROSE)
	sign_at(flag,Vector3(1.35,2.75,0.05),"VSEM POPA",WHITE,0.009,false)
	flag.hide()

func station(parent,grid,tile,code):
	var root = group(parent,grid.at(grid.center(tile)))
	var trader = code=="perks"
	var color = MINT if trader else (GOLD if code=="M" else ICE)
	if trader:
		traders.append(actor(root,Vector3(0,1.15,0),preload("res://art/enemies/trader.png"),4,0.036))
		drum(root,Vector3.ZERO,0.56,0.15,MINT,-1,0)
	else:
		box(root,Vector3(0,1.1,0),Vector3(0.96,2.2,0.96),INK,2)
		for h in [0.22,1.45,2.13]:
			box(root,Vector3(0,h,0),Vector3(1,0.09,1),color)
		for i in 4:
			var face = group(root)
			face.rotation.y = i*PI/2
			sign_at(face,Vector3(0,1.78,0.49),code.to_upper().left(1),WHITE,0.011,false)
	sign_at(root,Vector3(0,2.56,0),NAMES[code],color,0.008)

func build_base(grid):
	base = group(terrain)
	# Two decks, linked by a central ramp and two flanking staircases.
	for floor_no in 2:
		var y = floor_no*4
		var z = 29 if floor_no==0 else 13.5
		var depth = 8 if floor_no==0 else 7
		box(base,Vector3(23.5,y-0.1,z),Vector3(23,0.2,depth),STEEL,2)
		box(base,Vector3(23.5,y+4.2,z),Vector3(23,0.4,depth),INK,2)
		for x in [12.5,34.5]:
			box(base,Vector3(x,(y+4)*0.5,z),Vector3(1,y+4,depth),STEEL,2)
		for x in [15,21,26,32]:
			box(base,Vector3(x,y+3.98,z),Vector3(0.12,0.06,depth),ICE)
		for x in [18,29]:
			box(base,Vector3(x,y+0.012,z),Vector3(0.06,0.02,depth),GOLD)
	box(base,Vector3(23.5,4,10.5),Vector3(23,8,1),INK,2)
	box(base,Vector3(23.5,2,13.5),Vector3(21,4,7),INK,2)
	for i in 16:
		var z = 24.75-0.5*i
		var y = (i+1)*0.25
		box(base,Vector3(23.5,y*0.5,z),Vector3(23,y,0.5),STEEL,2)
		box(base,Vector3(23.5,y+4,z),Vector3(23,0.45,0.5),INK,2)
		box(base,Vector3(23.5,y, z+0.23),Vector3(5,0.035,0.055),ICE)
	for x in [14.5,20.5,26.5,32.5]:
		var w = 5 if x in [14.5,32.5] else 1
		box(base,Vector3(x,4,21),Vector3(w,8,8),INK,2)
		box(base,Vector3(x,4.04,21),Vector3(w+0.05,0.16,9),ROSE).rotation.x = atan(0.5)
	for x in [16.5,30.5]:
		box(base,Vector3(x,2,32.5),Vector3(9,4,1),STEEL,2)
		box(base,Vector3(x,2.5,33.03),Vector3(7,1.4,0.1),INK)
		for j in 7:
			box(base,Vector3(x-3+j,2.5,33.1),Vector3(0.73,0.88,0.1),ICE)
		drum(base,Vector3(x,4.68,29),1.45,1.2,INK,1)
		drum(base,Vector3(x,5.3,29),1,0.13,ROSE,-1,0)
		box(base,Vector3(x,5.59,29.9),Vector3(0.4,0.4,2.6),STEEL,2).rotation.x = -0.29
	for x in [20.85,26.15]:
		box(base,Vector3(x,2,33),Vector3(0.29,4,0.18),GOLD)
	box(base,Vector3(23.5,4.5,33),Vector3(6,1.12,0.35),INK)
	sign_at(base,Vector3(23.5,4.5,33.19),"NOVA   //   07",GOLD,0.018,false)
	sign_at(base,Vector3(23.5,3.4,24.9),"02   /   REACTOR",WHITE,0.01,false)
	for x in [14,33]:
		drum(base,Vector3(x,9,12),0.13,5,WHITE)
		ball(base,Vector3(x,11.5,12),0.23,ROSE)
	drum(base,Vector3(23.5,4.04,13.5),1.45,0.09,ROSE,-1,0)
	drum(base,Vector3(23.5,4.09,13.5),1.31,0.08,INK)
	sign_at(base,Vector3(23.5,6,11.5),"REACTOR",ROSE,0.013)
	for tile in Grid.STALLS:
		station(base,grid,tile,Grid.STALLS[tile])
	debris = group(terrain)
	var rng = RandomNumberGenerator.new()
	rng.seed = 72
	for i in 58:
		var at = Vector3(rng.randf_range(12,35),0,rng.randf_range(10,33))
		var chunk = box(debris,at,Vector3(1.65,rng.randf_range(0.22,0.84),0.94),INK if i%4 else ROSE,2)
		chunk.rotation = Vector3(0.26,i,0.17)
	debris.hide()
	blast = ball(terrain,grid.at(Grid.MAP),1,GOLD)
	blast.hide()
	payload = group(terrain)
	drum(payload,Vector3.ZERO,0.37,1.1,INK)
	for h in [-0.4,0,0.4]:
		drum(payload,Vector3.UP*h,0.39,0.09,ROSE,-1,0)
	sign_at(payload,Vector3.UP,"BOMB",GOLD)
	payload.hide()
	chart = group(terrain,grid.at(Grid.MAP,1.15))
	box(chart,Vector3.ZERO,Vector3(1.5,1,0.09),ICE)
	for i in range(-2,3):
		box(chart,Vector3(i*0.28,0,0.05),Vector3(0.02,1,0.02),STEEL)
	box(chart,Vector3(0.41,0.16,0.07),Vector3(0.2,0.2,0.05),ROSE).rotation.z = PI/4
	sign_at(chart,Vector3(0.39,0.42,0.09),"DJ",GOLD,0.007,false)
	chart.hide()

func build_saucer(parent):
	var model = group(parent)
	drum(model,Vector3.ZERO,5.45,1.18,STEEL,3.18)
	drum(model,Vector3(0,-0.83,0),4.93,0.5,ROSE,5.45,0)
	drum(model,Vector3(0,-1.28,0),2.13,0.55,INK,4.93)
	ball(model,Vector3(0,0.46,0),2.91,ICE).scale.y = 0.58
	for i in 16:
		var a = i*TAU/16
		ball(model,Vector3(sin(a)*4.35,0.07,cos(a)*4.35),0.27,GOLD)
	drum(model,Vector3(0,-1.63,0),1.58,0.24,ICE,-1,0)
	return model

func build_beam(parent):
	var model = group(parent)
	for i in 12:
		var a = i*TAU/12
		box(model,Vector3(sin(a),0.5,cos(a)),Vector3(0.055,1,0.055),ICE)
	return model

func build_rescue(grid):
	rescue = group(terrain)
	rescue.hide()
	cage = group(rescue,grid.at(Grid.DJ))
	for h in [0.07,2.9]:
		drum(cage,Vector3.UP*h,1.45,0.14,STEEL)
	for i in 12:
		var a = i*TAU/12
		drum(cage,Vector3(sin(a)*1.26,1.46,cos(a)*1.26),0.047,2.88,ROSE,-1,0)
	dj = actor(rescue,grid.at(Grid.DJ,1.2),preload("res://art/dj.png"),8,0.029)
	dj.vframes = 3
	sign_at(dj,Vector3.UP*1.35,"DJ",GOLD)
	saucer = build_saucer(rescue)
	saucer.hide()
	beam = build_beam(rescue)
	beam.hide()
	charge = group(rescue)
	box(charge,Vector3.ZERO,Vector3(0.39,0.39,0.85),GOLD)
	ball(charge,Vector3(0,0,-0.45),0.2,ROSE)
	sign_at(charge,Vector3.UP*0.6,"+1  BLAST",WHITE)
	charge.hide()

func free_dj():
	cage.hide()
	# Keep the club's head and jacket animation, leaving the decks behind.
	var jacket = AtlasTexture.new()
	jacket.atlas = dj.texture
	jacket.region = Rect2(0,0,768,62)
	dj.vframes = 1
	dj.texture = jacket
	dj.pixel_size = 0.022
	dj.offset.y = 18
	for side in [-1,1]:
		var leg = group(dj)
		box(leg,Vector3(0,-0.73,0),Vector3(0.26,0.75,0.26),INK)
		box(leg,Vector3(0,-1.06,0),Vector3(0.29,0.14,0.37),ROSE)
		box(leg,Vector3(0,-1.14,0),Vector3(0.3,0.05,0.38),ICE)
		legs.append(leg)

func walk_dj(game,dt,t):
	var p = game.player
	var pos = Vector2(dj.position.x,dj.position.z)
	var moving = pos.distance_to(p.pos)>1.5
	if moving:
		var to_player = pos.direction_to(game.grid.waypoint(pos,p.pos))
		pos = game.grid.slide(pos,to_player*dt*5.6,0.2)
	dj.position = game.grid.at(pos,1.2+(0.05*sin(t*16) if moving else 0.0))
	for i in 2:
		var side = 2*i-1
		var step = sin(t*8)*side if moving else 0.0
		legs[i].position = Vector3(side*0.18,0.13*maxf(0,step),step*0.18).rotated(Vector3.UP,-p.yaw)
		legs[i].rotation.y = -p.yaw

func build_world(grid,game):
	sky = game.club.night.duplicate()
	sky.sky = game.club.night.sky.duplicate()
	sky.sky.sky_material = game.club.night.sky.sky_material.duplicate()
	sky.sky.sky_material.set_shader_parameter("lunar",true)
	build_flight()
	build_landscape(grid)
	build_base(grid)
	build_rescue(grid)
	terrain.hide()

func fly(cam,t,back):
	var f = clampf(t/10.0,0,1)
	var dist = f*f
	var source = luna if back else earth
	var target = earth if back else luna
	source.position = Vector3(-10,-12,-18)
	source.scale = Vector3.ONE*lerpf(14,0.72,1.0-exp(-dist*6))
	target.position = Vector3(13,7,-24)
	target.scale = Vector3.ONE*(1.2+13.2*pow(f,4))
	earth.rotation.y = t*0.22
	luna.rotation.y = t*0.08
	ship.rotation.z = -0.55-0.47*f
	ship.rotation.y = t*1.2
	ship.position = Vector3(-6+dist*10,-5+dist*7,-2*dist)
	flame.scale.y = 0.86+0.12*sin(t*57)+dist
	flame.position.y = -1.5*flame.scale.y
	cam.position = Vector3(0,0,11+2*sin(f*PI))
	cam.rotation = Vector3.ZERO

func build_ending(game):
	high_five = group(self)
	var at = game.cam.position
	# The DJ faces the player before turning to the skyline.
	var face = group(high_five,at+Vector3(0,0,-2.45))
	box(face,Vector3(0,-0.85,0),Vector3(1.03,1.1,0.52),INK,2)
	box(face,Vector3(0,-0.74,0.28),Vector3(0.77,0.14,0.06),ROSE)
	box(face,Vector3.ZERO,Vector3(0.79,0.86,0.63),"da814e",1)
	box(face,Vector3(0,0.33,0),Vector3(0.89,0.33,0.77),INK)
	box(face,Vector3(0,0.08,0.34),Vector3(0.83,0.18,0.07),INK)
	for side in [-1,1]:
		box(face,Vector3(side*0.47,0.04,0),Vector3(0.18,0.47,0.76),ROSE)
		box(face,Vector3(side*0.47,0.04,0),Vector3(0.21,0.27,0.47),ICE)
		box(face,Vector3(side*0.2,0.08,0.39),Vector3(0.23,0.04,0.03),ICE)
		box(face,Vector3(side*0.12,-0.16,0.33),Vector3(0.09,0.08,0.03),WHITE)
	box(face,Vector3(0,-0.21,0.33),Vector3(0.22,0.08,0.03),WHITE)
	for i in 2:
		var hand = group(high_five)
		box(hand,Vector3.ZERO,Vector3(0.26,0.29,0.11),"ef965d")
		for j in 4:
			box(hand,Vector3((j-1.5)*0.065,0.21,0),Vector3(0.053,0.22-0.028*abs(j-1),0.09),"ffad77")
		box(hand,Vector3(-0.16,0.02,0),Vector3(0.09,0.15,0.1),"ffad77")
		box(hand,Vector3(0,-0.45,0),Vector3(0.22,0.67,0.14),INK)
		box(hand,Vector3(0,-0.21,0),Vector3(0.23,0.09,0.15),ICE if i else ROSE)

func ending_camera(game,t):
	var cam = game.cam
	var clap = smoothstep(0.56,1.25,t)-smoothstep(1.5,2.1,t)
	var turn = smoothstep(2.05,3.45,t)
	var at = game.grid.at(game.player.pos,1.55)
	cam.position = at
	cam.rotation = Vector3(0.51*turn,-1.3734*turn,0)
	var face = high_five.get_child(0)
	face.position = at+Vector3(0,-0.05+sin(t*5)*0.04,-2.45).lerp(Vector3(1.72,0,-1.61),turn)
	face.rotation.y = -1.77*turn
	high_five.get_child(1).position = at+Vector3(0.58,-0.97+clap*1.06,-2.2+clap*0.53)
	high_five.get_child(2).position = at+Vector3(0.58,-1.31+clap*1.4,-0.8-clap*0.75)
	game.club.night.sky.sky_material.set_shader_parameter("fracture",smoothstep(4.15,6.1,t))
