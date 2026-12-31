extends RefCounted

const Save = preload("res://scripts/core/save.gd")
const Difficulty = preload("res://scripts/core/difficulty.gd")
enum { SELECT, CREATE, NAME, JACKET, LIGHT, APPLY, BACK }
var selected = 0
var draft_name = ""
var skin = Vector2i.ZERO
var error = ""
var name_field = LineEdit.new()

func setup(ui):
	name_field.position = Vector2(281,99)
	name_field.max_length = Save.NAME_LIMIT
	name_field.add_theme_font_size_override("font_size",11)
	name_field.add_theme_stylebox_override("normal",StyleBoxEmpty.new())
	name_field.add_theme_stylebox_override("focus",StyleBoxEmpty.new())
	name_field.add_theme_color_override("font_color",ui.PAPER)
	name_field.hide()
	ui.add_child(name_field)

func select(save,id):
	selected = id
	error = ""
	skin = save.colors(id)
	if id==save.profile_count():
		var number = id+1
		var taken = []
		for i in id:
			taken.append(save.profile_name(i).to_lower())
		while ("player %d" % number) in taken:
			number += 1
		draft_name = "Player %d" % number
	else:
		draft_name = save.profile_name(id)

func bounds(i):
	if i==APPLY:
		return Rect2(211,197,133,23)
	if i==BACK:
		return Rect2(350,197,86,23)
	return Rect2(211,48+i*26,225,22)

func edit():
	name_field.text = draft_name
	name_field.show()
	name_field.size = Vector2(151,20)
	name_field.grab_focus()
	name_field.select_all()

func finish_edit(accept):
	if accept:
		draft_name = name_field.text
		error = ""
	name_field.release_focus()
	name_field.hide()

func activate(ui,dir):
	var save = ui.game.save
	error = ""
	match ui.index:
		SELECT:
			select(save,posmod(selected+dir,save.profile_count()))
		CREATE:
			select(save,save.profile_count())
			ui.index = NAME
			if not ui.game.pad.active:
				edit()
		NAME:
			edit()
		JACKET:
			skin.x = posmod(skin.x+dir,Save.JACKETS.size())
		LIGHT:
			skin.y = posmod(skin.y+dir,Save.LIGHTS.size())
		APPLY:
			error = save.save_profile(selected,draft_name,skin)
			if error.is_empty():
				ui.game.menu("main")
		BACK:
			ui.game.back()
	ui.queue_redraw()

func draw_name(ui,x,y,width,value,color):
	ui.draw_string(ThemeDB.fallback_font,Vector2(x,y),value,HORIZONTAL_ALIGNMENT_LEFT,width,11,color)

func portrait(ui,coat,neon):
	# Helmet, visor and the same jacket stripes as the rider.
	var shadow = coat.darkened(0.48)
	var rim = coat.lightened(0.32)
	ui.box(44,48,154,126,Color("181334"))
	for y in range(55,170,9):
		ui.box(44,y,154,1,Color("261945"))
	ui.box(72,163,98,3,neon.darkened(0.45))
	ui.box(89,112,64,49,shadow)
	ui.box(97,106,48,55,coat)
	ui.box(110,102,22,59,ui.INK)
	ui.box(120,120,2,41,neon)
	for side in [-1,1]:
		var x = 121+side*37
		ui.box(x-10,117,20,36,coat)
		ui.box(x-10,120,20,5,rim)
		ui.box(x-10,137,20,5,neon)
		ui.box(x-8,149,16,12,ui.INK)
		ui.box(115+side*17,114,12,6,neon)
	ui.box(103,61,36,49,ui.INK)
	ui.box(98,68,46,34,ui.INK)
	ui.box(102,69,38,27,shadow)
	ui.box(107,65,28,5,rim)
	ui.box(99,77,44,10,neon)
	ui.box(105,87,32,4,neon)
	ui.box(108,78,12,3,ui.PAPER)
	ui.box(113,99,16,3,neon)

func draw(ui):
	var save = ui.game.save
	var creating = selected==save.profile_count()
	ui.box(28,12,424,246,ui.GLASS)
	ui.box(28,12,424,2,ui.ROSE)
	ui.center(22,"PLAYER PROFILE",ui.ICE,2)
	portrait(ui,Save.JACKETS[skin.x],Save.LIGHTS[skin.y])
	var level = save.profile_difficulty(selected)
	ui.text(45,183,Difficulty.NAMES[level]+"  /  PERSONAL BEST",ui.LEVEL_COLORS[level])
	var stats = ["score","wave","kills","runs"]
	for i in stats.size():
		var value = 0 if creating else save.stat(level,stats[i],selected)
		var x = 45+79*(i%2)
		var y = 198+23*floori(i/2.0)
		ui.text(x,y,stats[i].to_upper(),ui.DIM)
		ui.text(x,y+10,str(value),ui.PAPER)
	var labels = ["PROFILE","NEW PROFILE","NAME","JACKET","NEON","SAVE AND USE","BACK"]
	for i in labels.size():
		var rect = bounds(i)
		var pos = rect.position
		var focused = ui.index==i
		ui.draw_rect(rect,Color("392452") if focused else Color("201334"))
		if focused:
			ui.draw_rect(rect,ui.ICE,false,1)
		ui.text(pos.x+9,pos.y+7,labels[i],ui.ICE if focused else ui.PAPER)
		if i==SELECT:
			var page = "NEW" if creating else "%d / %d" % [selected+1,save.profile_count()]
			ui.text(322,pos.y+7,"<  "+page+"  >",ui.SUN)
		elif i==NAME and not name_field.visible:
			draw_name(ui,281,pos.y+15,150,draft_name,ui.PAPER)
		elif i==JACKET or i==LIGHT:
			var palette = Save.JACKETS if i==JACKET else Save.LIGHTS
			var current = skin.x if i==JACKET else skin.y
			for j in palette.size():
				var swatch = Rect2(290+j*23,pos.y+5,13,12)
				ui.draw_rect(swatch,palette[j])
				if j==current:
					ui.draw_rect(swatch.grow(2),ui.PAPER,false,1)
	var hint = "LEFT / RIGHT TO CHANGE"
	if name_field.visible:
		hint = "ENTER TO CONFIRM   ESC TO CANCEL"
	ui.text(211,232,hint if error=="" else error,ui.DIM if error=="" else ui.ROSE)
