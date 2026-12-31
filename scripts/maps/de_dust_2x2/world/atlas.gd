extends RefCounted

# Small nearest-filtered tiles, generated once when opening this district.
enum { SOLID, PAVING, WALL, CRATE, TRIM, SHUTTER, PLANK, METAL, COUNT }
const SIZE = 64
var rng = RandomNumberGenerator.new()

func stone(x,y,wall):
	var row = 12 if wall else 16
	var h = (y+row*2)%row
	var w = 32 if wall else 24
	var col = (x+16*(y/row%2))%w
	var shade = 0.93+0.055*sin(3.0*floorf(float(y)/row)+floorf(float(x)/w)*7)
	if h==0 or col==0:
		shade = 0.66 if wall else 0.78
	elif h==1 or col==1:
		shade = 1.1
	elif h==row-1:
		shade = 0.8
	if rng.randf()<0.025: shade *= 0.76
	return Color("ffe0a6")*shade

func wood(x,y,crate):
	var c = Color("ab5528")*(0.95+0.15*sin(x*1.7)+0.07*sin(x*7+y*0.1))
	if x%10<2: c = Color("653024")
	if not crate:
		if y in [7,8,9,10,51,52,53,54]: c = Color("433039")
		if y in [8,52] and x%10==5: c = Color("e2a361")
		return c
	var edge = mini(mini(x,63-x),mini(y,63-y))
	var crossbar = mini(absi(x-y),absi(63-x-y))
	if crossbar<7: c = Color("502032")
	if crossbar<4: c = Color("dc8c43")
	if crossbar==3: c = Color("ffcf78")
	if edge<9: c = Color("57252b")
	if edge>=2 and edge<=6: c = Color("e9954d")
	if edge==2: c = Color("ffe09c")
	if x in [4,59] and y in [4,59]: c = Color("462638")
	return c

func pixel(tile,x,y):
	match tile:
		PAVING: return stone(x,y,false)
		WALL:
			var c = stone(x,y,true)
			var wear = sin(0.19*x)+sin(y*0.14)+sin(x*0.32+y*0.21)
			return Color("ffda9b")*(0.97+wear*0.018) if wear> -1.05 else c
		CRATE: return wood(x,y,true)
		PLANK: return wood(x,y,false)
		TRIM:
			var diamond = absi(x%16-8)+absi(y/4-8)
			if y<6 or y>=58: return Color("693136")
			if diamond in [5,6]: return Color("ffce84")
			if diamond<3: return Color("5ef5e4")
			return Color("223559")
		SHUTTER:
			if x<4 or x>59 or y<4 or y>59 or x in [31,32]: return Color("281b35")
			return Color("22858b") if y%5>1 else Color("114359")
		METAL:
			return Color("388289") if x%8>2 else Color("214055")
	return Color.WHITE

func make():
	rng.seed = 1986
	var atlas = Image.create_empty(SIZE*COUNT,SIZE,false,Image.FORMAT_RGB8)
	for tile in COUNT:
		for y in SIZE:
			for x in SIZE:
				var c = pixel(tile,x,y)
				if tile!=SOLID:
					c *= rng.randf_range(0.92,1.04)
				atlas.set_pixel(tile*SIZE+x,y,c)
	return ImageTexture.create_from_image(atlas)
