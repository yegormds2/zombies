extends Node3D

# Three sets share the same eye position, so the choice can cut directly
# to the desk or the avenue without losing the player's original club pose.
const SEAT = Vector2(11.5,20.5)
const PHONE = Vector2(11.5,1.0)
const SCREEN = Vector3(11.5,1.55,19.25)
const MUG = Vector3(12.46,1.04,19.76)
const TAXIS = [Vector2i(4,7),Vector2i(17,15)]
const BLUE = Color("42bfff")
const RED = Color("ff355c")
const GREEN = Color("52ffb1")
const GOLD = Color("ffc153")
const STEEL = Color("3f536a")
const DARK = Color("101426")
const PILL_COLORS = [BLUE,RED]
var chamber = Node3D.new()
var office = Node3D.new()
var avenue = Node3D.new()
var street
var host
var projection
var pills = []
var bugs = []
var cup
var phone_light
var wave_ring
var drop
var rocket
var marker
var c

func sprite(parent,texture,at,size,frames=1):
	var s = Sprite3D.new()
	s.texture = texture
	s.hframes = frames
	s.pixel_size = size
	s.position = at
	s.shaded = false
	s.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
	s.alpha_cut = SpriteBase3D.ALPHA_CUT_DISCARD
	s.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(s)
	return s

func pixel_sign(parent,word,at,color,size):
	var font = preload("res://art/type.png").get_image()
	var strip = Image.create_empty(6*word.length(),8,false,font.get_format())
	for i in word.length():
		var n = word.unicode_at(i)-32
		strip.blit_rect(font,Rect2i(n%16*6,floori(n/16.0)*8,6,8),Vector2i(i*6,0))
	var label = sprite(parent,ImageTexture.create_from_image(strip),at,size)
	label.modulate = color
	return label

func part(parent,mesh,at,color):
	var m = StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.albedo_color = color
	mesh.material = m
	var node = MeshInstance3D.new()
	node.mesh = mesh
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	node.position = at
	parent.add_child(node)
	return node

func pipe(parent,at,radius,height,color):
	var tube = CylinderMesh.new()
	tube.top_radius = radius
	tube.bottom_radius = radius
	tube.height = height
	tube.radial_segments = 12
	tube.rings = 1
	return part(parent,tube,at,color)

func ring(parent,at,radius,width,color):
	var torus = TorusMesh.new()
	torus.outer_radius = radius
	torus.inner_radius = radius-width
	torus.rings = 48
	torus.ring_segments = 6
	return part(parent,torus,at,color)

func build(club):
	c = club
	build_chamber()
	build_office()
	build_avenue()

func room_shell(trim):
	c.begin()
	for x in 10:
		for z in 10:
			c.flat(Vector3(7+x,0,14+z),1,1,2,Color("43506d") if (x+z)%2 else STEEL)
	c.flat(Vector3(11.5,5,18.5),10,10,4,STEEL)
	for side in [-1,1]:
		c.panel(Vector3(11.5,2.5,18.5+5*side),Vector3.RIGHT,10,5,0,DARK)
		c.panel(Vector3(11.5+5*side,2.5,18.5),Vector3.BACK,10,5,0,DARK)
		for h in [0.15,4.55]:
			c.block(Vector3(11.5+4.94*side,h,18.5),0.08,0.08,10,trim)
			c.block(Vector3(11.5,h,18.5+4.94*side),10,0.08,0.08,trim)

func build_chamber():
	room_shell(GREEN)
	for i in range(-9,10):
		var col = BLUE if i<0 else RED
		c.block(Vector3(11.5+i*0.49,2.5,13.63),0.025,4.8,0.04,col.darkened(0.47))
		c.block(Vector3(11.5+i*0.49,0.01,18.5),0.022,0.015,9.72,col.darkened(0.48))
	for i in 2:
		var side = i*2-1
		var tint = PILL_COLORS[i]
		var x = 11.5+side*0.85
		pipe(chamber,Vector3(x,0.52,18.25),0.24,1.04,STEEL)
		pipe(chamber,Vector3(x,1.04,18.25),0.26,0.045,tint)
		var pill = Node3D.new()
		chamber.add_child(pill)
		pill.position = Vector3(x,1.34,18.25)
		pill.rotation.z = -1.06*side
		var capsule = CapsuleMesh.new()
		capsule.radius = 0.085
		capsule.height = 0.38
		part(pill,capsule,Vector3.ZERO,tint)
		pipe(pill,Vector3.ZERO,0.088,0.026,Color.WHITE)
		pipe(pill,Vector3(0,0.07,0),0.088,0.085,tint.lightened(0.45))
		pills.append(pill)
		pixel_sign(chamber,"BLUE" if i==0 else "RED",Vector3(x,0.88,18.52),tint,0.014)
	for i in 4:
		ring(chamber,Vector3(11.5,1.8,15.7),1.55+i*0.24,0.033,GREEN.darkened(0.18*i)).rotation.x = PI/2
	host = sprite(chamber,preload("res://art/switchman.png"),Vector3(11.5,1.23,17.1),0.026,4)
	projection = sprite(chamber,preload("res://art/park.png"),Vector3.ZERO,0.014,6)
	c.finish().reparent(chamber)

func build_office():
	room_shell(GOLD)
	for side in [-1,1]:
		for i in 5:
			c.panel(Vector3(11.5+4.95*side,2.56,14.6+1.92*i),Vector3.BACK,1.76,2.77,9,Color("83c9ff"))
		for z in [15.3,18.1,21.0]:
			c.block(Vector3(11.5+side*2.5,4.76,z),2.65,0.07,0.45,Color("fff5d0"))
			c.block(Vector3(11.5+side*3.25,0.68,z),1.95,0.12,1.12,Color("99684f"))
			c.block(Vector3(11.5+side*3.25,1.23,z-0.34),1.17,0.84,0.14,DARK)
			c.panel(Vector3(11.5+side*3.25,1.22,z-0.26),Vector3.RIGHT,1,0.68,12,BLUE)
			c.block(Vector3(11.5+side*3.25,0.61,z+0.66),0.59,1.22,0.52,STEEL)
	for x in [10.0,11.5,13.0]:
		c.block(Vector3(x,1.1,23.1),1.43,2.21,0.55,STEEL)
		for i in 6:
			c.block(Vector3(x,i*0.36+0.22,22.8),1.34,0.30,0.08,Color("657382"))
			c.block(Vector3(x,i*0.36+0.22,22.74),0.42,0.05,0.06,GOLD)
	c.block(Vector3(11.5,0.84,19.49),3.2,0.12,1.46,Color("ad7351"))
	c.block(Vector3(11.5,1.52,19.16),2.13,1.24,0.16,STEEL)
	c.block(Vector3(11.5,0.93,19.93),0.82,0.04,0.33,DARK)
	for j in 4:
		for k in 12:
			c.block(Vector3(11.15+k*0.063,0.96,19.81+j*0.071),0.052,0.02,0.059,STEEL)
	sprite(office,preload("res://art/terminal.png"),SCREEN,0.0084)
	pixel_sign(office,"NOVA SOFTWARE   /   NIGHT SHIFT",Vector3(11.5,2.95,13.6),GOLD,0.026)
	for y in 4:
		for x in 6:
			var at = SCREEN+Vector3((x-2.5)*0.295,(1.5-y)*0.208,0.015)
			bugs.append(sprite(office,preload("res://art/bug.png"),at,0.009,2))
	cup = Node3D.new()
	office.add_child(cup)
	cup.position = MUG
	pipe(cup,Vector3.ZERO,0.115,0.26,Color("fff7cf"))
	pipe(cup,Vector3.UP*0.131,0.10,0.012,Color("481e17"))
	pipe(cup,Vector3.ZERO,0.117,0.06,RED)
	ring(cup,Vector3.RIGHT*0.116,0.077,0.029,Color("fff7cf")).rotation.x = PI/2
	c.finish().reparent(office)

func build_avenue():
	var rows = []
	c.begin()
	for z in 26:
		var row = ""
		for x in 23:
			var blocked = x in [0,22] or z in [0,25]
			for car in TAXIS:
				if Rect2i(car,Vector2i(2,4)).has_point(Vector2i(x,z)):
					blocked = true
			row += "#" if blocked else ("@" if Vector2i(x,z)==Vector2i(SEAT) else ".")
		rows.append(row)
	street = preload("res://scripts/maps/club_nova/world/grid.gd").new(rows)
	c.flat(Vector3(11.5,0,13),21,24,0,Color("192336"))
	for side in [-1,1]:
		c.flat(Vector3(11.5+8.9*side,0.014,13),3.2,24,2,STEEL)
		c.flat(Vector3(11.5+7.34*side,0.02,13),0.09,24,0,GOLD)
		for z in range(2,25,3):
			c.flat(Vector3(11.5+side*0.17,0.014,z),0.105,1.65,0,GOLD)
			var x = 11.5+side*10.5
			var h = 10+posmod(z*7+side,11)
			c.block(Vector3(x+side*1.6,h/2,z+0.5),3.2,h,3,Color("183346"))
			for floor_no in range(3,h,3):
				c.panel(Vector3(x-side*0.015,floor_no+0.6,z+0.5),Vector3.BACK,2.7,2.28,9,Color("6ceabb"))
				c.block(Vector3(x-side*0.19,floor_no-0.69,z+0.5),0.38,0.14,2.94,STEEL)
			c.block(Vector3(x-side*0.1,2.87,z+0.5),0.4,0.16,2.8,GREEN if z%2 else GOLD)
			c.block(Vector3(x-side*0.032,1.34,z+0.5),0.07,2.55,2.57,Color("195254"))
		for x in range(2,22,3):
			var h = 11+posmod(x*7,9)
			var z = 13+side*12
			# Recess the wall behind the receiver and keypad at street level.
			var base = 3.0 if side==-1 and x==11 else 0.0
			if base>0:
				c.panel(Vector3(11.5,1.5,0.1),Vector3.RIGHT,3,3,0,Color("163b47"))
				c.flat(Vector3(11.5,0,0.55),3,0.9,0,STEEL)
				for edge in [-1,1]:
					c.panel(Vector3(11.5+edge*1.5,1.5,0.55),Vector3.BACK,0.9,3,0,STEEL)
			c.panel(Vector3(x+0.5,(h+base)*0.5,z),Vector3.RIGHT,3,h-base,0,Color("163b47"))
			for floor_no in range(2+int(base),h,3):
				c.panel(Vector3(x+0.5,floor_no,z-side*0.02),Vector3.RIGHT,2.62,2.58,9,Color("95ebcf"))
		for x in range(5,19):
			c.flat(Vector3(x,0.026,13+9*side),0.50,1.78,0,Color("b5daca"))
	for car in TAXIS:
		var center = Vector3(car.x+1,0,car.y+2)
		c.block(center+Vector3.UP*0.52,1.94,0.72,3.98,GOLD)
		c.block(center+Vector3.UP*1.13,1.72,0.59,2.16,Color("243c57"))
		c.block(center+Vector3.UP*1.46,1.83,0.11,2.22,GOLD)
		c.block(center+Vector3.UP*1.65,0.69,0.28,0.30,Color("fff5bc"))
		pixel_sign(avenue,"TAXI",center+Vector3(0,1.65,0.16),DARK,0.02)
		for side in [-1,1]:
			c.block(center+Vector3(side*0.65,0.62,2.0),0.38,0.2,0.04,Color.WHITE)
			for end in [-1,1]:
				pipe(avenue,center+Vector3(side*0.94,0.32,end*1.30),0.32,0.15,DARK).rotation.z = PI/2
	c.block(Vector3(11.5,5.3,1.13),9.0,1.5,0.15,DARK)
	pixel_sign(avenue,"BROADWAY / W 42 ST",Vector3(11.5,5.3,1.23),GREEN,0.069)
	for side in [-1,1]:
		c.block(Vector3(11.5+side*0.69,1.37,0.68),0.13,2.75,0.93,RED)
	c.block(Vector3(11.5,1.46,0.35),1.38,2.92,0.25,DARK)
	c.block(Vector3(11.5,2.8,0.77),1.64,0.45,1.1,RED)
	pixel_sign(avenue,"PHONE",Vector3(11.5,2.8,1.34),Color.WHITE,0.042)
	c.block(Vector3(11.5,1.49,0.67),0.72,1.12,0.4,STEEL)
	c.block(Vector3(11.26,1.47,0.91),0.15,0.71,0.12,DARK)
	for i in 12:
		c.block(Vector3(11.47+(i%3)*0.116,1.61-floori(i/3.0)*0.12,0.91),0.078,0.066,0.055,GOLD)
	phone_light = pipe(avenue,Vector3(11.5,3.14,0.91),0.15,0.21,GREEN)
	wave_ring = ring(avenue,Vector3.ZERO,1,0.035,Color("ff7431"))
	marker = ring(avenue,Vector3.ZERO,0.78,0.09,GREEN)
	drop = Node3D.new()
	avenue.add_child(drop)
	pipe(drop,Vector3.ZERO,0.12,1.19,STEEL).rotation.z = PI/2
	for x in [-0.43,0.30]:
		pipe(drop,Vector3.RIGHT*x,0.154,0.20,GREEN).rotation.z = PI/2
	pipe(drop,Vector3.DOWN*0.2,0.068,0.35,GOLD)
	pixel_sign(drop,"RPG",Vector3.UP*0.37,GREEN,0.045)
	rocket = pipe(avenue,Vector3.ZERO,0.105,0.64,GOLD)
	c.finish().reparent(avenue)
