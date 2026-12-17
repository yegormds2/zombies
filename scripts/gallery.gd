extends RefCounted

const Pool = preload("res://scripts/pool.gd")
const NAMES = ["CLUBGOER","RUNNER","BOUNCER","MAGE","SPIDER","FAN","DEAD AIR","DRAGON","MARSHAL"]
const MARSHAL = 8
const NOTES = [
	["FOLLOWS THE SOUND OF MUSIC.", "KEEP YOUR DISTANCE AND AIM FOR THE HEAD."],
	["CLOSES THE GAP FAST.", "TAKE OUT RUNNERS FIRST."],
	["SOAKS UP BULLETS AND HITS HARD.", "GIVE THIS ONE A WIDE BERTH."],
	["RAISES BOTH HANDS BEFORE CASTING A FIREBALL.", "SIDESTEP THE SHOT."],
	["ITS VENOMOUS BITE SLOWS YOU DOWN.", "JUMP OVER THE SPIDER TO AVOID THE BITE."],
	["GUARDS THE DJ.", "DODGE THE PACKETS IT THROWS."],
	["THE BOSS OF WAVE 10.", "DODGE THE RECORDS AND SMASH THE DJ DECK."],
	["BREATHES FIRE AT CLOSE RANGE INDOORS.", "OUTSIDE IT RAINS DOWN FIREBALLS. KEEP MOVING."],
	["WAVE 15 / ONE AGENT. TEN COPIES. ONE GIANT.", "JUMP THE SHOCKWAVES AND USE THE FALLING RPGS."]
]
var opened = -1

func bounds(i):
	if i==NAMES.size():
		return Rect2(174,234,132,18)
	return Rect2(32+i*84,39,80,71) if i<5 else Rect2(34+(i-5)*104,114,100,71)

func vertical(index,down):
	if index==NAMES.size():
		return 0 if down else 5
	if down and index<5:
		return mini(8,index+5)
	if not down and index>=5:
		return index-5
	return NAMES.size()

func draw(ui):
	var time = Time.get_ticks_msec()*0.001
	ui.box(24,9,432,251,ui.GLASS)
	ui.box(24,9,432,2,ui.ROSE)
	ui.center(17,"ENEMIES",ui.ICE,2)
	for i in NAMES.size():
		var rect = bounds(i)
		var tint = ui.SUN if opened==i else (ui.ICE if ui.index==i else ui.DIM)
		ui.draw_rect(rect,Color("251937") if ui.index!=i else Color("392a55"))
		ui.draw_rect(rect,tint,false,1)
		var dragon = i==Pool.Enemy.DRAGON
		var texture = preload("res://art/enemies/marshal.png") if i==MARSHAL else Pool.ENEMY_TEXTURES[i+(int(time/2)%5 if dragon else 0)]
		var cell = Vector2(texture.get_width()/4.0,texture.get_height())
		var size = cell*50.0/cell.y
		if i==Pool.Enemy.SPIDER:
			size = Vector2(73,38)
		var t = time*6+i*2
		var frame = 2 if int(t)%18>15 else int(t)%2
		var center = rect.get_center()
		var pos = center+Vector2(0,-6+sin(t)*(2 if dragon else 1))
		ui.draw_texture_rect_region(texture,Rect2((pos-size/2).round(),size),Rect2(Vector2(cell.x*frame,0),cell))
		ui.text(center.x-3*NAMES[i].length(),rect.position.y+59,NAMES[i],tint)
	if opened<0:
		ui.center(201,"SELECT AN ENEMY FOR DETAILS",ui.DIM)
	else:
		ui.center(191,NAMES[opened],ui.SUN)
		ui.center(204,NOTES[opened][0],ui.PAPER)
		ui.center(216,NOTES[opened][1],ui.PAPER)
	var back = ui.index==NAMES.size()
	ui.draw_rect(bounds(NAMES.size()),ui.ICE if back else Color("251937"))
	ui.center(239,"BACK",ui.INK if back else ui.ICE)
