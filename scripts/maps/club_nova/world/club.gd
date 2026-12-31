extends Node3D

const ATLAS = preload("res://art/club.png")
const SIGNS = {"T":14,"Q":15,"M":15,"H":16,"S":17,"R":18,"U":19,"E":20,"F":21,"A":22,"D":22,"B":23,"G":24,"X":32,"V":29,"L":31}
const PINK = Color("ff187e")
const BLUE = Color("32faff")
const GOLD = Color("ff954e")
const VIOLET = Color("ad4dff")
var dj = preload("res://scripts/maps/club_nova/world/dj.gd").new()
var bartender = Sprite3D.new()
var gates = {}
var st
var mat = StandardMaterial3D.new()
var speaker_mat = StandardMaterial3D.new()
var speaker_faces: SurfaceTool
var lights = ShaderMaterial.new()
var lit_faces: SurfaceTool
var city = ShaderMaterial.new()
var city_faces: SurfaceTool
var night = Environment.new()
var speaker_frame = -1

func _init():
	build_sky()
	city.shader = preload("res://scripts/maps/club_nova/world/city.gdshader")
	lights.shader = preload("res://scripts/maps/club_nova/world/club_lights.gdshader")
	lights.set_shader_parameter("atlas",ATLAS)
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.vertex_color_use_as_albedo = true
	mat.albedo_texture = ATLAS
	mat.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
	mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	speaker_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	speaker_mat.albedo_texture = preload("res://art/speakers.png")
	speaker_mat.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
	speaker_mat.cull_mode = BaseMaterial3D.CULL_DISABLED

func build_sky():
	var noise = FastNoiseLite.new()
	noise.seed = 86
	noise.frequency = 0.029
	noise.fractal_octaves = 4
	var wisps = NoiseTexture2D.new()
	wisps.width = 256
	wisps.height = 256
	wisps.seamless = true
	wisps.noise = noise
	var sky_mat = ShaderMaterial.new()
	sky_mat.shader = preload("res://scripts/maps/club_nova/world/club_sky.gdshader")
	sky_mat.set_shader_parameter("wisps",wisps)
	night.background_mode = Environment.BG_SKY
	night.sky = Sky.new()
	night.sky.radiance_size = Sky.RADIANCE_SIZE_32
	night.sky.sky_material = sky_mat
	night.ambient_light_source = Environment.AMBIENT_SOURCE_DISABLED
	night.reflected_light_source = Environment.REFLECTION_SOURCE_DISABLED

func pulse(beat,intermission):
	# Fast attack, spring back, small rebound. One UV change for every stack.
	var phase = fposmod(beat,1.0)
	var kick = 1.0-smoothstep(0.045,0.54,phase)
	kick += 0.2*(1.0-smoothstep(0.0,0.16,absf(phase-0.64)))
	lights.set_shader_parameter("beat",beat)
	lights.set_shader_parameter("pulse",kick*(0.46 if intermission else 1.0))
	var frame = roundi(kick*(3 if intermission else 7))
	if frame!=speaker_frame:
		speaker_frame = frame
		speaker_mat.uv1_offset = Vector3((frame%4)*0.25,floori(frame/4.0)*0.5,0)

func begin():
	st = SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	st.set_material(mat)

func finish():
	var instance = MeshInstance3D.new()
	var mesh = st.commit()
	if speaker_faces!=null:
		speaker_faces.commit(mesh)
		speaker_faces = null
	if lit_faces!=null:
		lit_faces.commit(mesh)
		lit_faces = null
	if city_faces!=null:
		city_faces.commit(mesh)
		city_faces = null
	instance.mesh = mesh
	instance.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(instance)
	st = null
	return instance

func quad(a,b,c,d,tile,tint=Color.WHITE):
	var surface = st
	var uv = Vector2(tile%8,floori(tile/8.0))*32.0
	var size = Vector2(256,160)
	if tile==10 or (tile==3 and a.z<20):
		if lit_faces==null:
			lit_faces = SurfaceTool.new()
			lit_faces.begin(Mesh.PRIMITIVE_TRIANGLES)
			lit_faces.set_material(lights)
		surface = lit_faces
	elif tile==6:
		if speaker_faces==null:
			speaker_faces = SurfaceTool.new()
			speaker_faces.begin(Mesh.PRIMITIVE_TRIANGLES)
			speaker_faces.set_material(speaker_mat)
		surface = speaker_faces
		uv = Vector2.ZERO
		size = Vector2(128,64)
	var points = [a,b,c,d]
	var coords = [Vector2(0.5,0.5),Vector2(31.5,0.5),Vector2(31.5,31.5),Vector2(0.5,31.5)]
	surface.set_color(tint)
	for i in [0,1,2,0,2,3]:
		surface.set_uv((uv+coords[i])/size)
		surface.add_vertex(points[i])

func panel(center,right,w,h,tile,tint=Color.WHITE):
	var x = right*w*0.5
	var y = Vector3.UP*h*0.5
	quad(center-x+y,center+x+y,center+x-y,center-x-y,tile,tint)

func tower(origin,right):
	if city_faces==null:
		city_faces = SurfaceTool.new()
		city_faces.begin(Mesh.PRIMITIVE_TRIANGLES)
		city_faces.set_material(city)
	var id = posmod(roundi(2*origin.x+106*origin.z),991)
	var height = 1.68+posmod(id*37+id*id,17)*0.14
	# Start at the wall cap so neighbouring panels never leave a gap below them.
	var base = origin+Vector3.UP*3.0-right*0.5
	for corner in [Vector2(0,0),Vector2(1,0),Vector2(1,1),Vector2(0,0),Vector2(1,1),Vector2(0,1)]:
		city_faces.set_uv(Vector2(corner.x,corner.y*height))
		city_faces.set_uv2(Vector2(id,0))
		city_faces.add_vertex(base+right*corner.x+Vector3.UP*(1.0-corner.y)*height)

func flat(center,w,l,tile,tint):
	var x = Vector3.RIGHT*w*0.5
	var z = Vector3.BACK*l*0.5
	quad(center-x-z,center+x-z,center+x+z,center-x+z,tile,tint)

func block(center,w,h,l,tint,tile=0):
	flat(center+Vector3.UP*h/2,w,l,tile,tint)
	flat(center-Vector3.UP*h/2,w,l,tile,tint*Color(0.6,0.6,0.7))
	for side in [-1,1]:
		panel(center+Vector3.RIGHT*w*side/2,Vector3.BACK,l,h,tile,tint*Color(0.65,0.63,0.83))
		panel(center+Vector3.BACK*l*side/2,Vector3.RIGHT,w,h,tile,tint)

func palm(center):
	var top = center+Vector3(0,3.1,0)
	block(center+Vector3.UP*1.55,0.32,3.1,0.32,Color("772956"))
	for j in 7:
		var dir = Vector3.RIGHT.rotated(Vector3.UP,j*TAU/7)
		var cross_axis = dir.cross(Vector3.UP)*0.24
		var tip = top+dir*1.75-Vector3.UP*0.25
		var shoulder = top+dir*0.8+Vector3.UP*0.42
		quad(top,shoulder+cross_axis,tip,shoulder-cross_axis,0,Color("23bbac") if j%2 else Color("126581"))
		quad(top,shoulder+cross_axis,shoulder+Vector3.UP*0.08,top,0,BLUE)
	for i in 6:
		block(center+Vector3.UP*(0.18+i*0.47),0.35,0.055,0.35,PINK)

func face(center,d):
	var n = Vector3(d.x,0,d.y)
	return [center+n*0.5,Vector3(-n.z,0,n.x),n]

func steps(center,accent):
	# Four treads per cell. The thin edge doubles as a route marker.
	for i in 4:
		var top = center+Vector3(0,(i-1.5)*0.125,(i-1.5)*0.25)
		flat(top,1,0.25,2,Color("8569b7"))
		var lip = top-Vector3.BACK*0.125
		panel(lip-Vector3.UP*0.0625,Vector3.RIGHT,1,0.125,0,Color("371a51"))
		panel(lip-Vector3.UP*0.022,Vector3.RIGHT,1,0.044,0,accent)
	var a = center+Vector3(-0.5,3.75,-0.5)
	quad(a,a+Vector3.RIGHT,a+Vector3(1,0.5,1),a+Vector3(0,0.5,1),4,Color("674074"))

func landing(x,z,h,vip_stairs,color):
	var middle = Vector3(x,h+3.46,z)
	panel(middle-Vector3.BACK*0.015,Vector3.LEFT,2.6,0.96,29 if vip_stairs else 31)
	panel(middle+Vector3.BACK*0.015,Vector3.RIGHT,2.6,0.96,30 if vip_stairs else 29)
	for side in [-1,1]:
		block(middle+Vector3.RIGHT*1.4*side,0.09,1.02,0.08,color)

func vip():
	for x in [6.5,17.5,28.5]:
		for z in [37,41,45]:
			block(Vector3(x,7.84,z),5,0.08,0.11,GOLD)
			for side in [-1,1]:
				block(Vector3(x+side*2.5,7.84,z),0.11,0.08,2.6,VIOLET)
	for x in [13.5,14.5,20.5,21.5]:
		for side in [-1,1]:
			panel(Vector3(x,5.5,41+side*2.015),Vector3.RIGHT*side,1,2.6,12)
	panel(Vector3(17.5,6,47.96),Vector3.LEFT,4.4,3.5,27)

func rooftop():
	var counter = Vector3(20.5,8,70.94)
	block(counter+Vector3.UP*1.35,1.5,1.95,0.1,Color("221638"))
	for y in [0.48,2.22]:
		block(counter+Vector3.UP*y,1.5,0.07,0.14,GOLD)
	for row in 2:
		var sign = Label3D.new()
		sign.text = ["DEFENSE","TURRET / WIRE"][row]
		sign.font_size = 48
		sign.pixel_size = [0.0055,0.003][row]
		sign.modulate = [GOLD,BLUE][row]
		sign.rotation.y = PI
		sign.position = counter+Vector3(0,1.6-row*0.42,-0.09)
		add_child(sign)
	# Illuminated glass pool deck.
	for x in [11.98,24.02]:
		block(Vector3(x,8.012,63.5),0.07,0.02,4.95,BLUE)
	for z in [61,66]:
		block(Vector3(18,8.012,z),12,0.02,0.07,BLUE)
	for x in [6,30]:
		panel(Vector3(x,9.6,70.96),Vector3.LEFT,3.5,2.2,28)

func perk_bar(front: Vector3):
	panel(front+Vector3(0,2,-0.98),Vector3.RIGHT,2,4,0,Color("211033"))
	flat(front+Vector3(0,4,-0.5),2,1,4,Color("675584"))
	for x in [-0.5,0.5]:
		panel(front+Vector3(x,1.55,-0.90),Vector3.RIGHT,1,1,8,Color("80578a"))
	block(front+Vector3(0,0.47,-0.45),2,0.94,1.0,Color("1b0d31"))
	block(front+Vector3(0,0.945,-0.02),2,0.046,0.20,GOLD)
	block(front+Vector3(0.975,1.74,-0.01),0.048,1.56,0.055,GOLD)
	var colors = preload("res://scripts/gameplay/perks.gd").COLOR
	for i in colors.size():
		var x = -0.64+i*0.32
		panel(front+Vector3(x,0.40,0.06),Vector3.RIGHT,0.19,0.42,0,colors[i])
		panel(front+Vector3(x,0.69,0.06),Vector3.RIGHT,0.09,0.17,0,colors[i])
		panel(front+Vector3(x,0.42,0.07),Vector3.RIGHT,0.19,0.13,0,Color("33194a"))
	bartender.texture = preload("res://art/bartender.png")
	bartender.hframes = 8
	bartender.pixel_size = 0.0205
	bartender.position = front+Vector3(0,2.43,-0.09)
	bartender.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
	bartender.alpha_cut = SpriteBase3D.ALPHA_CUT_DISCARD
	bartender.shaded = false
	bartender.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(bartender)

func build(grid):
	begin()
	for y in grid.ROWS.size():
		if y in [27,35,48,56]:
			finish()
			begin()
		for x in grid.ROWS[y].length():
			var p = Vector2i(x,y)
			var ch = grid.ROWS[y][x]
			var center = grid.at(grid.center(p))
			var flight = (y>=27 and y<35) or (y>=48 and y<56)
			var yard = grid.outside(p)
			var dance = x>=12 and x<=20 and y>=12 and y<=18
			var accent = PINK if x<16 else BLUE
			if y<7 or (y>=27 and y<48):
				accent = GOLD if x<18 else VIOLET
			if y>=48:
				accent = BLUE if x<18 else PINK
			if ch == "P":
				palm(center)
				flat(center,1,1,2,Color.WHITE)
				continue
			if ch == "C":
				block(center+Vector3.UP,1,2,1,Color.WHITE,5)
				flat(center+Vector3.UP*4,1,1,4,Color("675584"))
				continue
			if not grid.cells.has(p) and not grid.doors.has(p):
				continue
			var tint = Color("9b80cb") if (x+y)%2 else Color("806da6")
			if y>=56 and x>=33:
				dance = y in [59,66] or x in [37,48]
				tint = Color("49d8e5") if dance else Color("507dba")
			elif y>=61 and y<66 and x>=12 and x<24:
				dance = true
				tint = Color("17e8ff") if (x+y)%3 else Color("4695ff")
			elif y>=35 and y<48:
				dance = x in [10,11,23,24,37,48] or y in [37,45]
				tint = accent if dance else Color("e67eb6")
			elif dance:
				tint = [BLUE,PINK,VIOLET,Color("513bca")][(x*7+y*3+x*y)%4]
			elif yard:
				tint = Color("4d9eae") if x>=38 and x%4==0 else Color("64c2c2")
			elif y<7:
				tint = Color("db835b")
			if flight:
				steps(center,accent)
			else:
				flat(center,1,1,3 if dance else 2,tint)
			if not yard and not flight:
				flat(center+Vector3.UP*4,1,1,4,Color("675584"))
			if ch=="s":
				flat(center+Vector3.UP*0.01,0.9,0.9,4,Color("ff5084"))
			for d in grid.DIRS:
				var adj = p+d
				var obj = grid.ROWS[adj.y][adj.x]
				if grid.cells.has(adj) or grid.doors.has(adj) or "CP".contains(obj):
					continue
				# Recess the DJ booth and perk counter into their solid tiles.
				if d==Vector2i.UP and ((y==10 and x in [15,16]) or grid.BAR.has(adj)):
					continue
				var axes = face(center,d)
				var origin = axes[0]
				var right = axes[1]
				var n = axes[2]
				if flight:
					for layer in 5:
						panel(origin+Vector3.UP*layer,right,1,1,1,Color("805a95"))
					for h in [0.96,3.72]:
						var a = origin+Vector3(0,h-0.25,-0.5)-n*0.012
						var b = a+Vector3(0,0.5,1)
						quad(a,b,b+Vector3.UP*0.055,a+Vector3.UP*0.055,0,accent)
					continue
				var station = grid.shops.has(adj)
				var speaker = adj.x in [11,12,20,21] and adj.y in [11,12,17,18]
				var bar = (adj.x in [3,4,5,6] and adj.y in [10,13]) or (adj.x in [7,8,25,26] and adj.y in [37,38,39,43,44,45])
				var height = 2.5 if yard else 4.0
				var color = Color("936baf") if d.x else Color("c490d9")
				for i in ceili(height):
					var texture = 6 if speaker else (8 if bar and i==1 else 1)
					if station:
						texture = 13
					panel(origin+Vector3.UP*(i+0.5),right,1,1,texture,Color.WHITE if texture!=1 else color)
				for h in [0.12,height-0.22]:
					panel(origin+Vector3.UP*h-n*0.012,right,1,0.068,0,accent)
				if station:
					panel(origin+Vector3.UP*1.52-n*0.025,right,0.98,0.98,SIGNS[obj])
					panel(origin+Vector3.UP*2.4-n*0.018,right,0.72,0.1,0,GOLD)
				elif bar:
					block(origin+Vector3.UP*0.89-n*0.03,1 if d.y else 0.15,0.12,1 if d.x else 0.15,PINK)
				elif (x+y)%4==0 and not speaker:
					panel(origin+Vector3.UP*2.1-n*0.016,right,0.07,2.95,0,accent)
				if yard:
					tower(origin,right)
	rooftop()
	finish()
	begin()
	vip()
	var bar_tile = grid.BAR.keys()[0]
	perk_bar(grid.at(Vector2(bar_tile)+Vector2.ONE))
	for x in [11.5,21.5]:
		landing(x,26.93,0,true,GOLD)
		landing(x,35.1,4,true,PINK)
	for x in [6.5,29.5]:
		landing(x,47.93,4,false,BLUE)
		landing(x,56.1,8,false,VIOLET)
	# The DJ faces the dance floor. Leave the space above the decks open.
	add_child(dj)
	panel(Vector3(16,2,9.02),Vector3.RIGHT,2,4,0,Color("1b0c38"))
	flat(Vector3(16,4,9.5),2,1,4,Color("675584"))
	panel(Vector3(16,2.42,9.06),Vector3.RIGHT,2.0,2.3,11)
	block(Vector3(16,3.26,9.94),2,1.48,0.16,Color("130923"))
	panel(Vector3(16,3.26,10.04),Vector3.RIGHT,1.86,1.42,10)
	block(Vector3(16,0.47,9.55),2,0.94,1.0,Color("140d29"))
	block(Vector3(16,0.945,9.98),2,0.046,0.20,BLUE)
	for x in [15.025,16.975]:
		block(Vector3(x,1.74,9.99),0.048,1.56,0.055,PINK)
	# Overhead tubes.
	for i in 4:
		var size = 8.0-i*1.45
		var h = 3.89-i*0.09
		for side in [-1,1]:
			block(Vector3(16,h,15+side*size/2),size,0.056,0.08,BLUE if i%2 else PINK)
			block(Vector3(16+side*size/2,h,15),0.08,0.056,size,BLUE if i%2 else PINK)
	for i in 5:
		block(Vector3(4.5,3.8,9+i*1.6),4.2,0.05,0.1,PINK if i%2 else VIOLET)
	finish()
	for code in grid.GATES:
		begin()
		for tile in grid.doors:
			if grid.doors[tile]!=code:
				continue
			var center = Vector3(tile.x+0.5,0,tile.y+0.5)
			for d in grid.DIRS:
				if not grid.cells.has(tile+d):
					continue
				var axes = face(center,d)
				var base = axes[0]
				base.y = grid.elevation(base.z)
				var right = -axes[1]
				var n = axes[2]
				for i in 4:
					panel(base+Vector3.UP*(i+0.5),right,1,1,7)
				panel(base+n*0.02+Vector3.UP*1.52,right,0.94,0.94,SIGNS[code])
				panel(base+n*0.02+Vector3.UP*2.45,right,1,0.1,0,PINK)
		gates[code] = finish()

func open(code):
	gates[code].visible = false

func reset():
	for door in gates.values():
		door.visible = true
