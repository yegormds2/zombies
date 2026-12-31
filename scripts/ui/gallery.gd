extends RefCounted

const Roster = preload("res://scripts/maps/club_nova/enemies/roster.gd")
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
const Dust = preload("res://scripts/maps/de_dust_2x2/enemies/roster.gd")
const ORDER = [Dust.MUMIYA,Dust.TERRORIST,Dust.STEROIDOS,Dust.SCORPION,Dust.WARDEN,Dust.DESERT_MAGE,Dust.DRONE]
const DUST_NOTES = {
	Dust.MUMIYA:["CLOSES IN SLOWLY WITH AN AXE.","BACK AWAY BEFORE THE AXE SWINGS."],
	Dust.TERRORIST:["SPRINTS AT YOU WITH NUNCHAKU.","TAKE HIM OUT BEFORE HE REACHES YOU."],
	Dust.STEROIDOS:["HIGH HEALTH AND A CRUSHING PUNCH.","KEEP OUT OF REACH AND AIM FOR THE HEAD."],
	Dust.SCORPION:["ITS VENOM SLOWS YOU BY 18%.","JUMP AS THE SCORPION GETS CLOSE TO AVOID THE STING."],
	Dust.WARDEN:["HUNTS YOU THROUGH THE DISTRICT.","AT HALF HEALTH HE SPEEDS UP. LEAVE ROOM TO RETREAT."],
	Dust.DESERT_MAGE:["RAISES BOTH HANDS TO CAST A FIREBALL.","STEP SIDEWAYS AS THE FIREBALL LEAVES HIS HANDS."],
	Dust.DRONE:["FIRES BLUE ELECTRIC ORBS FROM ABOVE.","SHOCK CANCELS SLIDES AND CUTS SPEED BY 55% FOR 0.75S."]
}
var opened = -1
var dust = false

func size():
	return ORDER.size() if dust else NAMES.size()

func bounds(i):
	if i>=size():
		return Rect2(80+168*(i-size()),234,152,18)
	if i<5: return Rect2(32+i*84,39,80,71)
	return Rect2(240-(size()-5)*52+2+(i-5)*104,114,100,71)

func vertical(index,down):
	if index>=size():
		return index-size() if down else size()-1
	if down and index<5:
		return mini(size()-1,index+5)
	if not down and index>=5:
		return index-5
	return size()

func activate(ui):
	var i = ui.index
	if i==size():
		dust = not dust
		opened = -1
		ui.index = 0
		ui.game.audio.play("click")
	elif i==size()+1:
		ui.game.menu("main")
	else:
		opened = i
		var role = Dust.TYPES[ORDER[i]].role if dust else i
		if role==MARSHAL or (dust and role==Roster.DRAGON):
			ui.game.audio.play("warp",0.6)
		else:
			ui.game.audio.enemy_call(role,2,Time.get_ticks_msec()*0.001)

func title(i):
	return Dust.TYPES[ORDER[i]].name if dust else NAMES[i]

func draw(ui):
	var time = Time.get_ticks_msec()*0.001
	ui.box(24,9,432,251,ui.GLASS)
	ui.box(24,9,432,2,ui.ROSE)
	ui.center(17,"ENEMIES  /  DE_DUST_2X2" if dust else "ENEMIES  /  CLUB NOVA",ui.ICE,2)
	for i in size():
		var rect = bounds(i)
		var tint = ui.SUN if opened==i else (ui.ICE if ui.index==i else ui.DIM)
		ui.draw_rect(rect,Color("251937") if ui.index!=i else Color("392a55"))
		ui.draw_rect(rect,tint,false,1)
		var texture = Roster.MARSHAL
		var modulate = Color.WHITE
		if dust:
			texture = Dust.TYPES[ORDER[i]].textures[0]
			if ORDER[i]==Dust.WARDEN: modulate = Color("ff8b37")
		elif i!=MARSHAL:
			var variants = Roster.TYPES[i].textures
			texture = variants[int(time/2)%variants.size()]
		var cell = Vector2(texture.get_width()/4.0,texture.get_height())
		var dims = cell*50.0/cell.y
		if (not dust and i==Roster.SPIDER) or (dust and ORDER[i]==Dust.SCORPION):
			dims = Vector2(73,38)
		var t = time*6+i*2
		var frame = 2 if int(t)%18>15 else int(t)%2
		var center = rect.get_center()
		var flying = ORDER[i]==Dust.DRONE if dust else i==Roster.DRAGON
		var pos = center+Vector2(0,-6+sin(t)*(2 if flying else 1))
		ui.draw_texture_rect_region(texture,Rect2((pos-dims/2).round(),dims),Rect2(Vector2(cell.x*frame,0),cell),modulate)
		ui.text(center.x-3*title(i).length(),rect.position.y+59,title(i),tint)
	if opened<0:
		ui.center(201,"SELECT AN ENEMY FOR DETAILS",ui.DIM)
	else:
		var notes = DUST_NOTES[ORDER[opened]] if dust else NOTES[opened]
		ui.center(191,title(opened),ui.SUN)
		var description = notes[0]
		if dust:
			var id = ORDER[opened]
			var debut = "EVERY FIFTH WAVE" if id==Dust.WARDEN else "WAVE %02d" % Dust.TYPES[id].debut
			description = debut+"  /  "+description
		ui.center(204,description,ui.PAPER)
		ui.center(216,notes[1],ui.PAPER)
	for j in 2:
		var rect = bounds(size()+j)
		var active = ui.index==size()+j
		ui.draw_rect(rect,ui.ICE if active else Color("251937"))
		var caption = "BACK" if j==1 else ("CLUB NOVA" if dust else "DE_DUST_2X2")
		ui.text(rect.get_center().x-caption.length()*3,239,caption,ui.INK if active else ui.ICE)
