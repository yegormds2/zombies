extends RefCounted

var code = ""
var prompt = ""

func scan(game):
	var p = game.player
	var grid = game.grid
	var best = 2.45
	code = ""
	prompt = game.defense.scan(game)
	if prompt!="":
		code = "service"
		if p.pitch < -0.25:
			return
	if grid.arena and not grid.lunar:
		return
	var tables = [grid.shops] if grid.lunar else [grid.doors,grid.shops,grid.BAR,grid.DEFENSE]
	for table in tables:
		for tile in table:
			if table==grid.BAR and p.pos.y<tile.y+1:
				continue
			var offset = grid.center(tile)-p.pos
			var dist = offset.length()
			if dist > best or offset.normalized().dot(p.forward()) < 0.59:
				continue
			var dir = offset.normalized()
			var hit = grid.wall(p.pos,dir,dist)
			if Vector2i(p.pos+dir*(hit+0.01)) != tile:
				continue
			best = dist
			code = table[tile]
	if code=="service":
		return
	if code=="defense":
		prompt = game.defense.shop_prompt(game.pad.active)
	elif code=="perks":
		prompt = ("[R3]" if game.pad.active else "[E]")+"   "+("ALIEN TRADER" if grid.lunar else "BARTENDER")+"   /   BUY PERKS"
	elif code != "":
		var bank = game.money
		var issue = bank.blocked(code,game.weapon,p)
		var label = bank.label(code,game.weapon,p)
		if grid.GATES.contains(code):
			label = "OPEN  "+label
		if issue != "":
			prompt = label+"   /   "+issue
		else:
			prompt = "[E]   "+label+"    $"+str(bank.cost(code,game.weapon,p))
		if code=="H" and p.armor<p.armor_max():
			prompt += "    [F] REPAIR  $"+str(bank.cost(code,game.weapon,p,true))
		elif code in bank.AMMO_STATIONS:
			var grenade_issue = bank.blocked(bank.GRENADE,game.weapon,p)
			prompt += "    [F] GRENADE  $%d" % bank.GRENADE_PRICE if grenade_issue=="" else "    "+grenade_issue
