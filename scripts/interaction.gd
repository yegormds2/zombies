extends RefCounted

var code = ""
var prompt = ""

func scan(game):
	var p = game.player
	var grid = game.grid
	var best = 2.45
	code = ""
	prompt = ""
	if grid.arena:
		return
	for table in [grid.doors,grid.shops,grid.BAR]:
		if table==grid.BAR and p.pos.y<10:
			continue
		for tile in table:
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
	if code=="perks":
		prompt = "[E]   BARTENDER   /   BUY PERKS"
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
			var grenade_issue = bank.grenade_issue(game.weapon,game.waves.wave)
			prompt += "    [F] GRENADE  $%d" % bank.GRENADE_PRICE if grenade_issue=="" else "    "+grenade_issue
