extends Node3D

const Atlas = preload("res://scripts/maps/de_dust_2x2/world/atlas.gd")
const FONT = preload("res://art/type.png")
const UP = Vector3.UP
const X = Vector3.RIGHT
const Z = Vector3.BACK
const INK = Color("36203c")
const CYAN = Color("54fff0")
const CORAL = Color("ff365e")
const SAND = Color("ffc37c")
const SIGNS = {"M":"AMMO","Q":"AMMO","T":"SMG","R":"RIFLE","H":"ARMOR","S":"SHOTGUN","U":"UPGRADE","X":"BLAST","perks":"PERKS","defense":"DEFENSE"}
var sky = Environment.new()
var stone = SurfaceTool.new()
var letters = SurfaceTool.new()
var grid

func build(layout):
	grid = layout
	sky.background_mode = Environment.BG_SKY
	sky.sky = Sky.new()
	var shader = ShaderMaterial.new()
	shader.shader = preload("res://scripts/maps/de_dust_2x2/world/sunset.gdshader")
	sky.sky.sky_material = shader
	sky.sky.radiance_size = Sky.RADIANCE_SIZE_32
	sky.fog_enabled = true
	sky.fog_light_color = Color("fa9683")
	sky.fog_density = 0.006
	sky.fog_sky_affect = 0.0
	stone.begin(Mesh.PRIMITIVE_TRIANGLES)
	letters.begin(Mesh.PRIMITIVE_TRIANGLES)
	for p in grid.cells:
		road(p)
		for dir in grid.DIRS:
			var q = p+dir
			if grid.cells.has(q) or grid.covers.has(q): continue
			facade(p,dir)
	# Draw the backing walls behind obstacles, including the gates.
	for p in grid.covers:
		if p in grid.gates:
			road(p)
		for dir in grid.DIRS:
			var q = p+dir
			if not grid.cells.has(q) and not grid.covers.has(q):
				facade(p,dir)
	for rect in grid.CRATES:
		crate(rect)
	landmarks()
	finish(stone,Atlas.new().make(),false)
	finish(letters,FONT,true)
	grid = null

func finish(surface,texture,cutout):
	var mat = StandardMaterial3D.new()
	mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.vertex_color_use_as_albedo = true
	mat.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
	mat.albedo_texture = texture
	if cutout: mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA_SCISSOR
	var node = MeshInstance3D.new()
	node.mesh = surface.commit()
	node.material_override = mat
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(node)
	surface.clear()

# a,b,c,d wind from bottom left to top left. Inset UVs avoid atlas bleed.
func quad(a,b,c,d,tint,tile=Atlas.SOLID):
	var points = [a,b,c,d]
	var target = stone if tile>=0 else letters
	var uv = Rect2((tile+0.008)/Atlas.COUNT,0.008,0.984/Atlas.COUNT,0.984)
	if tile<0:
		var n = -tile-1
		target = letters
		uv = Rect2((n%16)/16.0,floorf(n/16.0)/6.0,1.0/16,1.0/6)
	var coords = [Vector2(0,1),Vector2.ONE,Vector2.RIGHT,Vector2.ZERO]
	for i in [0,1,2,0,2,3]:
		target.set_uv(uv.position+coords[i]*uv.size)
		target.set_color(tint)
		target.add_vertex(points[i])

func panel(at,r,w,h,tint,tile=Atlas.SOLID):
	var u = r*w*0.5
	var v = UP*h*0.5
	quad(at-u-v,at+u-v,at+u+v,at-u+v,tint,tile)

func label(at,r,msg,h,tint):
	for i in msg.length():
		var ch = msg.unicode_at(i)
		if ch>32:
			var glyph = 62 if ch==60 else ch
			panel(at+r*(i-0.5*(msg.length()-1))*h*0.75,-r if ch==60 else r,h*0.75,h,tint,31-glyph)

func block(base,w,h,depth,tint,tile=Atlas.SOLID):
	var a = X*w/2
	var b = Z*depth/2
	var top = base+UP*h
	quad(top-a+b,top+a+b,top+a-b,top-a-b,tint,tile)
	for n in [X,-X,Z,-Z]:
		var side = absf(n.x)>0
		var color = tint*(0.76 if side else 0.98)
		panel(base+n*(w if side else depth)/2+UP*h/2,UP.cross(n),depth if side else w,h,color,tile)

func road(p):
	var c = grid.center(p)
	var h = grid.floor_at(c)
	var tint = Color("fff0d4")
	for i in range(1,7):
		var q = p+Vector2i(-i,roundi(i*0.55))
		if (not grid.cells.has(q) and not grid.covers.has(q)) or (grid.covers.has(q) and i<4):
			tint = Color("a18ab5").lerp(Color("ba9db7"),i/6.0)
			break
	if p.x>=25 and p.x<31 and p.y>=26 and p.y<35:
		for j in 2:
			var edge = Vector3(p.x,h+0.125-j*0.25,p.y+j*0.5)
			quad(edge,edge+X,edge+X+Z*0.5,edge+Z*0.5,tint,Atlas.PAVING)
			panel(edge+X*0.5+Z*0.5-UP*0.125,X,1,0.25,Color("b57757"))
		return
	var slope = grid.floor_at(c+Vector2(0,0.49))-grid.floor_at(c-Vector2(0,0.49))
	slope = snappedf(slope,0.1)
	var a = Vector3(p.x,h-slope/2,p.y)
	var v = Z+UP*slope
	quad(a,a+X,a+X+v,a+v,tint,Atlas.PAVING)
	if grid.BRIDGE.has_point(p):
		var low = Vector3(p.x,0,p.y)
		quad(low,low+X,low+X+Z,low+Z,Color("9280a8"),Atlas.PAVING)
		low.y = 4
		quad(low,low+X,low+X+Z,low+Z,Color("59425a"),Atlas.WALL)
		if p.x in [25,30]:
			block(a+Vector3(0.07 if p.x==25 else 0.93,-0.5,0.5),0.14,1.36,1,SAND,Atlas.WALL)
		if p.y in [19,23]:
			panel(low+Vector3(0.5,-2,0 if p.y==19 else 1),X,1,4,Color("997799"),Atlas.WALL)

func facade(p,dir):
	var tile = p+dir
	var normal = Vector3(-dir.x,0,-dir.y)
	var r = UP.cross(normal)
	var center = grid.center(p)
	var base = Vector3(center.x,grid.floor_at(center),center.y)-normal*0.5
	var along = p.x if dir.x==0 else p.y
	var group = floori(along/5.0)
	var top = ceilf(base.y)+5+posmod(group*7+tile.x*dir.x+tile.y*dir.y,3)
	var height = top-base.y
	var light = Color("fff3d9") if dir.x==-1 or dir.y==1 else Color("d39186")
	if dir.x==1: light = Color("a78498")
	var foot = base-UP*0.32
	for j in ceili(height+0.32):
		var span = minf(1,height+0.32-j)
		panel(foot+UP*(j+span/2),r,1,span,light*(0.82 if j==0 else 1.0),Atlas.WALL)
	panel(base+normal*0.012+UP*(height-0.55),r,1,0.25,light,Atlas.TRIM)
	var cap = base+UP*(height-0.26)
	block(cap,1.02 if dir.x==0 else 0.28,0.29,1.02 if dir.y==0 else 0.28,SAND,Atlas.WALL)
	if grid.shops.has(tile) and grid.cells.has(p):
		var sign_at = base+UP*1.6+normal*0.045
		panel(sign_at,r,1,1.22,INK)
		panel(sign_at+normal*0.01,r,0.92,1.13,CYAN)
		panel(sign_at+normal*0.02,r,0.86,1.05,INK)
		label(sign_at+normal*0.03+UP*0.16,r,"+",0.44,CORAL)
		label(sign_at+normal*0.03-UP*0.2,r,SIGNS[grid.shops[tile]],0.16,CYAN)
	elif along%4==1:
		var window = base+UP*3.42+normal*0.032
		panel(window,r,0.88,1.42,Color("773b42"))
		panel(window+normal*0.01,r,0.75,1.31,Color.WHITE,Atlas.SHUTTER)
		panel(window-UP*0.72+normal*0.025,r,0.98,0.13,SAND)
		if group%3==0:
			for j in 6:
				var a = window-UP*0.58+r*(j-3)*0.22
				var out = normal*0.82-UP*0.3
				var fabric = Color("ffefd3") if j%2 else CORAL
				quad(a,a+r*0.22,a+r*0.22+out,a+out,fabric)
				panel(a+r*0.11+out-UP*0.1,r,0.22,0.2,fabric*0.84)
	if along%11==2:
		block(cap+UP*0.28,0.055,1.9,0.055,INK)
		panel(cap+UP*1.96,r,1.18,0.045,INK)

func crate(rect):
	var c = Vector2(rect.position)+Vector2(rect.size)*0.5
	var base = Vector3(c.x,grid.floor_at(c),c.y)
	var cargo = rect.size.y==5
	block(base,rect.size.x,grid.covers[rect.position],rect.size.y,Color.WHITE,Atlas.METAL if cargo else Atlas.CRATE)

func landmarks():
	for y in range(41,55):
		var at = Vector3(13.5,0,y+0.5)
		block(at,1,1.05,1,Color.WHITE,Atlas.WALL)
		for side in [-1,1]:
			panel(at+X*side*0.51+UP*0.8,Z,1,0.2,Color.WHITE,Atlas.TRIM)
	for at in [Vector3(4,0,82),Vector3(29,0,81),Vector3(14,0,68),Vector3(45,0,41),Vector3(58,0,33),Vector3(33,4,8),Vector3(19,0,13)]:
		palm(at)
	for at in [Vector3(16,0,78),Vector3(44,0,32),Vector3(36,0,29),Vector3(40,0,59),Vector3(23,0,51),Vector3(38,0,5)]:
		tower(at)
	# Open gate leaves flank the two turns of the covered market.
	gate(Vector3(33.5,0,65),X)
	gate(Vector3(37,0,53.5),-Z)
	for i in 7:
		block(Vector3(33.5,4.1,57.5+i),7,0.22,0.32,Color("704037"),Atlas.PLANK)
	# Broad red stencil and a ring painted on the upper plaza.
	label(Vector3(43,6.75,3.04),X,"A",3.2,Color("b52d35"))
	for i in 32:
		var a = X.rotated(UP,TAU*i/32)
		var b = X.rotated(UP,TAU*(i+1)/32)
		var c = Vector3(42.5,4.516,13)
		quad(c+a*2.04,c+b*2.04,c+b*2.25,c+a*2.25,Color("bc3837"))
	for sign in [[Vector3(15.5,2.95,84.06),X,"< MID"],[Vector3(27.4,2.5,66.06),X,"A >"],
			[Vector3(48.06,2,41),-Z,"A >"],[Vector3(19,2,60.05),X,"< A"]]:
		var at = sign[0]
		var r = sign[1]
		var n = r.cross(UP)
		panel(at,r,3.2,1.0,INK)
		label(at+n*0.018,r,sign[2],0.67,SAND)
	# Festoon cables and alternating lamps above the base and courtyard.
	for run in [Vector3(5,4.7,88),Vector3(19,4.8,73),Vector3(36,5.1,49)]:
		var length = 24 if run.x==5 else (18 if run.x==19 else 20)
		for i in length:
			var start = run+X*i-UP*sin(PI*i/length)*1.1
			var end = run+X*(i+1)-UP*sin(PI*(i+1)/length)*1.1
			quad(start,end,end+UP*0.035,start+UP*0.035,INK)
			if i%2: block(start-UP*0.17,0.11,0.17,0.11,CYAN if i%4==1 else CORAL)

func gate(at,r):
	var n = r.cross(UP)
	var span = 3.5 if r==X else 2.5
	for side in [-1,1]:
		var hinge = at+r*side*span
		var edge = hinge-r*side*0.94-n*1.95
		quad(hinge,edge,edge+UP*3.6,hinge+UP*3.6,Color.WHITE,Atlas.PLANK)
		for y in [0.28,1.86,3.26]:
			var a = hinge+UP*y+n*0.035
			var b = edge+UP*y+n*0.035
			quad(a,b,b+UP*0.12,a+UP*0.12,INK)
	panel(at+UP*4.2,r,span*2,1.1,SAND,Atlas.WALL)
	panel(at+UP*3.74+n*0.025,r,span*2,0.18,Color.WHITE,Atlas.TRIM)

func tower(base):
	block(base,3,10,3,Color("efbb83"),Atlas.WALL)
	block(base+UP*9.6,3.6,0.65,3.6,Color.WHITE,Atlas.TRIM)
	block(base+UP*10,2.35,2.7,2.35,Color("eeb173"),Atlas.WALL)
	for n in [X,Z,-X,-Z]:
		panel(base+UP*11.5+n*1.18,UP.cross(n),0.75,1.48,INK,Atlas.SHUTTER)
	for i in 6:
		block(base+UP*(12.7+i*0.21),2.9-i*0.4,0.22,2.9-i*0.4,Color("268790"))
	block(base+UP*13.9,0.08,1.02,0.08,Color("ffca60"))

func palm(base):
	for i in 14:
		block(base+UP*i*0.56+X*i*0.045,0.41,0.6,0.41,Color("87452f") if i%2 else Color("b46538"))
	var tip = base+UP*7.85+X*0.63
	for i in 13:
		var axis = X.rotated(UP,i*2.4)
		var r = UP.cross(axis)
		var color = [Color("377068"),Color("263957"),Color("739349")][i%3]
		for j in 9:
			var a = tip+axis*j*0.39+UP*j*(0.55-j*0.078+i%3*0.1)
			var b = tip+axis*(j+1)*0.39+UP*(j+1)*(0.55-(j+1)*0.078+i%3*0.1)
			var span = 0.45-j*0.04
			quad(a-r*span,a+r*span,b+r*span*0.5,b-r*span*0.5,color)
