extends RefCounted

# Bake each moving prop into one mesh using the club's unlit atlas.
const INK = Color("17112d")
const STEEL = Color("68638b")
const CHROME = Color("d1e2ff")
const PINK = Color("ff237d")
const ICE = Color("35fbff")
const GOLD = Color("ffb030")
var club

func _init(builder):
	club = builder

func finish(parent):
	var part = club.finish()
	part.reparent(parent,false)
	return part

func tube(a: Vector3,b: Vector3,radius: float,color: Color,sides=10):
	var axis = (b-a).normalized()
	var radial = axis.cross(Vector3.UP if absf(axis.y)<0.95 else Vector3.RIGHT).normalized()*radius
	for i in sides:
		var angle = TAU*i/sides
		var u = radial.rotated(axis,angle)
		var v = radial.rotated(axis,angle+TAU/sides)
		var shade = 0.62+0.38*cos(angle-0.6)
		club.quad(a+u,b+u,b+v,a+v,0,color*Color(shade,shade,shade))
		club.quad(b,b+u,b+v,b,0,color)
		club.quad(a,a+v,a+u,a,0,color)

func cruiser(parent):
	club.begin()
	for z in [-1.07,0.96]:
		var hub = Vector3(0,0.45,z)
		for layer in [[0.45,0.16,INK],[0.34,0.17,CHROME],[0.29,0.18,STEEL],[0.13,0.2,INK]]:
			var width = Vector3.RIGHT*layer[1]
			tube(hub-width,hub+width,layer[0],layer[2],20)
		for i in 10:
			var edge = Vector3.UP.rotated(Vector3.RIGHT,TAU*i/10)*0.29
			for side in [-0.18,0.18]:
				var at = hub+Vector3.RIGHT*side
				tube(at,at+edge,0.016,CHROME,5)
		for i in range(-4,5):
			var a = hub+Vector3.UP.rotated(Vector3.RIGHT,i*0.20)*0.49
			var b = hub+Vector3.UP.rotated(Vector3.RIGHT,(i+1)*0.20)*0.49
			club.quad(a-Vector3.RIGHT*0.21,b-Vector3.RIGHT*0.21,b+Vector3.RIGHT*0.21,a+Vector3.RIGHT*0.21,0,PINK)
	club.block(Vector3(0,0.5,0.08),0.47,0.4,1.32,INK)
	club.block(Vector3(0,0.88,0.47),0.54,0.15,0.78,INK)
	tube(Vector3(0,0.84,0.05),Vector3(0,1.01,-0.53),0.29,PINK)
	club.block(Vector3(0,1.18,-0.35),0.13,0.07,0.42,GOLD)
	# Twin fairing-mounted barrels flank the headlight.
	for side in [-1,1]:
		var muzzle = Vector3(side*0.34,1.08,-1.12)
		tube(muzzle+Vector3.BACK*0.58,muzzle,0.093,STEEL)
		tube(muzzle,muzzle+Vector3.FORWARD*0.06,0.105,ICE)
		tube(muzzle,muzzle+Vector3.FORWARD*0.08,0.07,INK)
	for side in [-1,1]:
		var x = side*0.21
		tube(Vector3(x,0.45,-1.07),Vector3(x,1.35,-0.48),0.055,CHROME)
		tube(Vector3(x,0.44,0.96),Vector3(x,0.38,-0.57),0.055,STEEL)
		for z in [-0.26,0.04]:
			for j in 5:
				club.block(Vector3(x,0.49+j*0.064,z),0.22,0.04,0.24,CHROME)
		var grip = Vector3(side*0.59,1.49,-0.35)
		tube(Vector3(0,1.25,-0.52),grip,0.04,CHROME)
		tube(grip,grip+Vector3.BACK*0.24,0.06,INK)
		tube(grip,grip+Vector3(0,0.12,-0.16),0.035,CHROME)
		club.block(grip+Vector3(0,0.14,-0.17),0.24,0.14,0.07,ICE)
		var pipe = Vector3(side*0.35,0.39,1.33)
		tube(Vector3(x,0.52,-0.35),pipe,0.105,CHROME)
		tube(pipe,pipe+Vector3.BACK*0.02,0.081,INK)
		club.block(Vector3(side*0.34,0.75,0.89),0.26,0.4,0.65,INK)
		club.block(Vector3(side*0.34,0.81,1.22),0.21,0.072,0.03,GOLD)
	tube(Vector3(0,1.16,-0.56),Vector3(0,1.16,-0.88),0.22,CHROME)
	tube(Vector3(0,1.16,-0.88),Vector3(0,1.16,-0.9),0.17,GOLD)
	club.block(Vector3(0,0.93,1.26),0.34,0.11,0.12,PINK)
	return finish(parent)

func rider(parent,coat,neon):
	club.begin()
	club.block(Vector3(0,1.28,0.34),0.62,0.72,0.43,coat)
	club.block(Vector3(0,1.31,0.57),0.44,0.4,0.04,INK,6)
	club.block(Vector3(0,1.04,0.56),0.62,0.045,0.04,neon)
	tube(Vector3(0,1.63,0.22),Vector3(0,1.99,0.22),0.26,INK)
	tube(Vector3(0,1.79,0.22),Vector3(0,1.87,0.22),0.27,neon)
	for side in [-1,1]:
		tube(Vector3(side*0.23,1.52,0.35),Vector3(side*0.59,1.45,-0.18),0.115,coat)
		tube(Vector3(side*0.43,1.48,0.06),Vector3(side*0.47,1.47,0),0.12,neon)
		tube(Vector3(side*0.22,0.99,0.39),Vector3(side*0.38,0.75,-0.12),0.14,INK)
		tube(Vector3(side*0.38,0.75,-0.12),Vector3(side*0.38,0.43,-0.23),0.11,STEEL)
	return finish(parent)

func vinyl(parent):
	club.begin()
	for layer in [[1.55,0.06,ICE],[1.51,0.1,INK],[1.08,0.12,STEEL],[1.0,0.14,INK],[0.58,0.16,PINK]]:
		tube(Vector3.ZERO,Vector3.UP*layer[1],layer[0],layer[2],24)
	return finish(parent)

func gear(parent,kind):
	club.begin()
	match kind:
		0: # Microphone
			tube(Vector3(0,-0.73,0),Vector3(0,0.38,0),0.14,INK)
			tube(Vector3(0,-0.64,0),Vector3(0,-0.50,0),0.15,ICE)
			tube(Vector3(0,0.22,0),Vector3(0,0.79,0),0.33,CHROME)
			for y in [0.30,0.45,0.60]:
				tube(Vector3(0,y,0),Vector3(0,y+0.045,0),0.35,STEEL)
		1: # Twin decks
			club.block(Vector3.ZERO,1.95,1.03,0.32,PINK)
			club.block(Vector3(0,0,0.16),1.87,0.95,0.06,INK)
			for x in [-0.52,0.52]:
				tube(Vector3(x,0,0.18),Vector3(x,0,0.22),0.37,ICE)
				tube(Vector3(x,0,0.22),Vector3(x,0,0.24),0.28,STEEL)
			for y in [-0.23,0,0.23]:
				club.block(Vector3(0,y,0.24),0.21,0.08,0.05,GOLD)
		2: # Coiled cable with two jack plugs
			for i in 28:
				var a = TAU*i/14
				var b = TAU*(i+1)/14
				tube(Vector3(cos(a)*0.65,sin(a)*0.48,i*0.01),Vector3(cos(b)*0.65,sin(b)*0.48,(i+1)*0.01),0.078,GOLD)
			for side in [-1,1]:
				tube(Vector3(side*0.65,0,0),Vector3(side*0.93,0.61,0),0.085,GOLD)
				tube(Vector3(side*0.93,0.61,0),Vector3(side*1.06,0.89,0),0.125,CHROME)
	return finish(parent)

func hammer(parent):
	club.begin()
	tube(Vector3.ZERO,Vector3.UP*1.27,0.065,CHROME)
	for i in 7:
		tube(Vector3.UP*(0.08*i),Vector3.UP*(0.08*i+0.055),0.08,INK)
	club.block(Vector3(0,1.32,0),1.2,0.56,0.57,STEEL)
	for side in [-1,1]:
		club.block(Vector3(side*0.49,1.32,0),0.11,0.65,0.68,GOLD)
		club.block(Vector3(side*0.62,1.32,0),0.14,0.64,0.66,PINK)
	club.panel(Vector3(0,1.32,0.295),Vector3.RIGHT,0.55,0.55,6)
	return finish(parent)

func corridor(parent):
	club.begin()
	for i in 8:
		var z = -i-0.5
		var stripe = ICE if i<4 else PINK
		club.flat(Vector3(0,0,z),12,1,2,Color("534d98"))
		club.flat(Vector3(0,6,z),12,1,4,Color("573285"))
		for side in [-1,1]:
			club.panel(Vector3(6*side,3,z),Vector3.RIGHT.rotated(Vector3.UP,side*PI/2),1,6,1,Color("8556bf"))
			club.flat(Vector3(side*5.4,0.012,z),0.16,1,0,stripe)
			if i<4:
				club.flat(Vector3(side*1.8,0.01,z),0.08,1,0,CHROME)
			if i in [1,5]:
				for h in [0.95,2.65]:
					club.block(Vector3(side*5.85,h,z),0.55,1.7,1.7,Color.WHITE,6)
				club.block(Vector3(side*5.54,3,z),0.08,6,0.16,stripe)
				club.block(Vector3(side*3.9,5.88,z),3.3,0.1,0.13,stripe)
			if i==3:
				club.panel(Vector3(side*5.85,4.64,z),Vector3.BACK*side,3,1.65,10)
				club.flat(Vector3(side*4.6,0.015,z),1.2,1,3,Color("cb3281"))
	var segment = finish(parent)
	for i in range(1,7):
		var copy = MeshInstance3D.new()
		copy.mesh = segment.mesh
		copy.position.z = -8*i
		parent.add_child(copy)
