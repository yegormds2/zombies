extends SceneTree
# Run with godot --headless --script tools/moon_art.gd
const DARK = "120d2c"
const ICE = "80fff8"
const GOLD = "ffce65"
const PINK = "ff327c"
const WHITE = "fffde2"
var img
var frame
var ox
var step

func oval(x,y,w,h,c):
	for dy in range(-h,h+1):
		var radius = roundi(w*sqrt(maxf(0,1.0-pow(float(dy)/(h+0.35),2))))
		img.fill_rect(Rect2i(ox+x-radius,y+dy,2*radius+1,1),Color(c))

func stroke(x,y,x2,y2,r,c):
	var n = maxi(1,maxi(abs(x2-x),abs(y2-y)))
	for i in n+1:
		var pt = Vector2(x,y).lerp(Vector2(x2,y2),float(i)/n).round()
		oval(pt.x,pt.y,r,r,c)

func alien(kind):
	var blade = kind==1
	var shop = kind==4
	var suit = ["3068a3","ab2158","","","008687"][kind]
	var skin = "6ff294" if shop else ("fa7545" if blade else "b089f5")
	var led = GOLD if shop else (PINK if blade else ICE)
	var bob = 1 if frame==1 else 0
	for d in [-1,1]:
		var end = 57+d*step
		var x = 32+7*d
		stroke(x,38,x+d*2,end,5,DARK)
		stroke(x,38,x+d*2,end-4,3,suit)
		oval(x+d,49,4,3,skin)
		oval(x+d*2,end,4,1,led)
		stroke(x,28,x+7*d,41,5,DARK)
		stroke(x,28,x+7*d,41,3,skin)
		oval(x+d*4,29,6,5,DARK)
		oval(x+d*4,28,5,3,suit)
		stroke(x+d*2,27,x+d*6,27,1,led)
	oval(32,34,11,13,DARK)
	oval(32,32,9,11,suit)
	stroke(25,32,32,37,2,DARK)
	stroke(39,32,32,37,2,DARK)
	oval(32,35,3,3,led)
	oval(32,34,1,1,WHITE)
	oval(32,14+bob,13,13,DARK)
	oval(32,14+bob,11,11,skin)
	oval(29,7+bob,5,2,WHITE)
	for d in [-1,1]:
		var x = 32+5*d
		stroke(x+3*d,13+bob,x-2*d,17+bob,3,DARK)
		oval(x,15+bob,1,2,led)
		if blade:
			stroke(x+4*d,10,x+9*d,1,1,GOLD)
	if shop:
		stroke(28,20,32,22,1,DARK)
		stroke(36,20,32,22,1,DARK)
		oval(32,43,9,6,GOLD)
		stroke(27,43,37,43,1,DARK)
	elif blade:
		var end = 25 if frame==2 else 57
		stroke(46,41,end,10,4,DARK)
		stroke(46,41,end,10,2,PINK)
		stroke(46,41,end,10,1,WHITE)
		stroke(41,36,52,39,1,GOLD)
	else:
		var x = 37 if frame==2 else 46
		stroke(x,41,x,32,6,DARK)
		oval(x,34,5,5,suit)
		oval(x,34,4,4,ICE)
		oval(x,34,2,2,WHITE if frame==2 else DARK)
		if frame==2:
			stroke(x,25,x,43,1,WHITE)
			stroke(x-9,34,x+9,34,1,WHITE)

func hound():
	for d in [-1,1]:
		stroke(32+10*d,28,32+25*d,11,5,DARK)
		stroke(32+10*d,28,32+25*d,11,2,"bcff55")
		for i in 2:
			var x = 32+(10+12*i)*d
			var end = 56+step*d*(1 if i else -1)
			stroke(32+d*8,32,x,end,5,DARK)
			stroke(32+d*8,32,x,end-3,3,"5e3ea2")
			oval(x,end,5,2,"ceff52")
	oval(32,34,20,17,DARK)
	oval(32,28,17,11,"673ac0")
	for d in [-1,1]:
		stroke(32+13*d,26,32+5*d,31,3,DARK)
		stroke(32+12*d,26,32+5*d,30,1,"aeff27")
	oval(32,37,9,4,"8754ed")
	oval(32,36,5,3,DARK)
	oval(32,45,10,7 if frame==2 else 3,PINK)
	for i in 5:
		stroke(24+i*4,41,24+i*4,44+i%2,1,WHITE)

func octopus():
	for i in 8:
		var phase = i*1.6+frame*2
		var start = Vector2(48,33)
		for r in [5,3,1]:
			var prev = start
			for j in range(1,17):
				var t = j/16.0
				var pt = start+Vector2((i-3.5)*11*t+sin(phase+t*8)*4, t*20+sin(phase+t*5)*4)
				stroke(prev.x,prev.y,pt.x,pt.y,r,[DARK,"b62b9e","ff7468"][(5-r)/2])
				prev = pt
	oval(48,21,24,21,DARK)
	oval(48,20,22,18,"a32b98")
	oval(48,15,19,13,"ef4873")
	oval(42,8,9,3,"ffb078")
	oval(48,23,18,11,DARK)
	for i in [-1,0,1]:
		oval(48+i*11,22,5,6,GOLD)
		oval(48+i*11,22,2,5,DARK)
		oval(49+i*11,21,1,2,WHITE)
	stroke(44,32,48,40,2,GOLD)
	stroke(52,32,48,40,2,GOLD)

func _initialize():
	var names = ["blaster","saber","hound","octopus","trader"]
	for k in names.size():
		var w = 96 if k==3 else 64
		img = Image.create_empty(w*4,64,false,Image.FORMAT_RGBA8)
		for i in 4:
			ox = w*i
			frame = i
			step = [1,-1,0,0][i]
			match k:
				2: hound()
				3: octopus()
				_: alien(k)
			if i==3:
				for y in 64:
					for x in range(ox,ox+w):
						var c = img.get_pixel(x,y)
						if c.a>0:
							img.set_pixel(x,y,c.lerp(Color("ffdddd"),0.65))
		img.save_png("res://art/enemies/"+names[k]+".png")
	quit()
