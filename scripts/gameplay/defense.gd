extends RefCounted

const TurretModel = preload("res://scripts/gameplay/turret_model.gd")

enum { TURRET, WIRE }
const NAMES = ["TURRET","BARBED WIRE"]
const PRICES = [[1000,1500,2500],[300,450,750]]
const DURABILITY = [20,35,55]
const SHOT_INTERVAL = [0.55,0.42,0.32]
const COLORS = [Color("4ffaff"),Color("ffbe55"),Color("ff3185")]
const STEEL = Color("514378")

class Unit extends Node3D:
	var kind: int
	var pos: Vector2
	var tier = 0
	var charges = 0
	var delay = 0.0
	var head = Node3D.new()
	var turret_body: Node3D
	var turret_top: Node3D
	var beam: MeshInstance3D
	var light: MeshInstance3D

var stock = [0,0]
var club_units: Array[Unit] = []
var arena_units: Array[Unit] = []
var selected: Unit

func clear_arena():
	for unit in arena_units:
		unit.queue_free()
	arena_units.clear()
	selected = null

func reset():
	clear_arena()
	for unit in club_units:
		unit.queue_free()
	club_units.clear()
	stock.fill(0)

func units(game):
	return arena_units if game.grid.arena else club_units

func shop_prompt(pad):
	return ("[R3]" if pad else "[E]")+"   DEFENSE   /   TURRET AND WIRE"

func buy(game,kind):
	var price = PRICES[kind][0]
	if not game.money.pay(price,game):
		return
	stock[kind] += 1
	game.notice("%s  -$%d" % [NAMES[kind],price])
	game.audio.play("buy")

func box(parent,at,size,color):
	var mesh = BoxMesh.new()
	mesh.size = size
	var material = StandardMaterial3D.new()
	material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	material.albedo_color = color
	mesh.material = material
	var part = MeshInstance3D.new()
	part.mesh = mesh
	part.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(part)
	part.position = at
	return part

func build(unit):
	unit.add_child(unit.head)
	if unit.kind==TURRET:
		unit.head.position.y = 0.92
		build_turret_model(unit)
		unit.beam = box(unit,Vector3.ZERO,Vector3(0.022,0.022,1),Color("fff599"))
		unit.beam.hide()
	else:
		for side in [-1,1]:
			box(unit,Vector3(side*0.65,0.38,0),Vector3(0.08,0.82,0.08),STEEL)
		unit.light = box(unit,Vector3(0,0.11,0),Vector3(1.36,0.06,0.06),COLORS[0])
		for y in [0.32,0.63]:
			box(unit.head,Vector3(0,y,0),Vector3(1.3,0.025,0.025),Color("ded8ff"))
			for i in 6:
				for angle in [-0.75,0.75]:
					var barb = box(unit.head,Vector3(i*0.22-0.55,y,0),Vector3(0.024,0.17,0.025),Color("ffbc67"))
					barb.rotation.z = angle

func build_turret_model(unit: Unit) -> void:
	if unit.turret_body != null:
		unit.turret_body.free()
		unit.turret_top.free()
	unit.turret_body = Node3D.new()
	unit.turret_top = Node3D.new()
	unit.add_child(unit.turret_body)
	unit.head.add_child(unit.turret_top)
	TurretModel.build(unit.turret_body, unit.turret_top, unit.tier + 1, COLORS[unit.tier])
	# Keep the approved model height and the original aiming pivot.
	unit.turret_top.position.y -= unit.head.position.y

func place(game,kind):
	if stock[kind]==0:
		game.notice("BUY AT DEFENSE  /  T BASE OR A" if game.on_dust() else "BUY AT DEFENSE  /  LUNAR BASE" if game.grid.lunar else "BUY AT DEFENSE  /  3F POOL")
		return
	var p = game.player
	var grid = game.grid
	var pos = p.pos+p.forward()*1.45
	var half_width = 0.7 if kind==WIRE else 0.29
	var side = p.forward().orthogonal()*half_width
	if absf(grid.standing_floor(pos,p.ground)-p.ground)>1.0 or grid.wall(p.pos,p.forward(),1.45)<1.45 or not grid.clear_at(pos,0.29):
		game.notice("NEED CLEAR GROUND")
		return
	for direction in [side,-side]:
		if grid.wall(pos,direction.normalized(),half_width)<half_width or not grid.clear_at(pos+direction,0.05):
			game.notice("NEED CLEAR GROUND")
			return
	for other in units(game):
		if other.pos.distance_to(pos)<half_width+(0.7 if other.kind==WIRE else 0.29):
			game.notice("TOO CLOSE TO DEFENSE")
			return
	var unit = Unit.new()
	unit.kind = kind
	unit.pos = pos
	unit.position = grid.at(pos)
	unit.position.y = grid.standing_floor(pos,p.ground)
	unit.rotation.y = -p.yaw
	unit.charges = DURABILITY[0]
	build(unit)
	var world = game.moon if grid.lunar else (game.stage if grid.arena else game.club)
	if game.on_dust(): world = game.district
	world.add_child(unit)
	units(game).append(unit)
	stock[kind] -= 1
	game.interaction.scan(game)
	game.audio.play("load")

func repair_price():
	return (DURABILITY[selected.tier]-selected.charges)*5

func scan(game):
	selected = null
	var best = 2.45
	var p = game.player
	for unit in units(game):
		var delta = unit.pos-p.pos
		var dist = delta.length()
		if absf(p.ground-unit.position.y)>3 or dist>=best or delta.normalized().dot(p.forward())<0.88:
			continue
		if game.grid.wall(p.pos,delta.normalized(),dist)<dist:
			continue
		selected = unit
		best = dist
	if selected==null:
		return ""
	var tier = selected.tier
	var prompt = "%s L%d" % [NAMES[selected.kind],tier+1]
	if selected.kind==WIRE:
		prompt += " %d/%d" % [selected.charges,DURABILITY[tier]]
	if tier<2:
		prompt += "  %s UPGRADE $%d" % ["[R3]" if game.pad.active else "[E]",PRICES[selected.kind][tier+1]]
	else:
		prompt += "  MAX"
	if selected.kind==WIRE and repair_price()>0:
		prompt += "  %s REPAIR $%d" % ["[DOWN]" if game.pad.active else "[F]",repair_price()]
	return prompt

func service(game,repair):
	var unit = selected
	if repair:
		if unit.kind!=WIRE or repair_price()==0 or not game.money.pay(repair_price(),game):
			return
	else:
		if unit.tier>=2 or not game.money.pay(PRICES[unit.kind][unit.tier+1],game):
			return
		unit.tier += 1
	unit.charges = DURABILITY[unit.tier]
	if unit.kind == TURRET:
		build_turret_model(unit)
	else:
		unit.head.show()
		unit.light.mesh.material.albedo_color = COLORS[unit.tier]
	game.audio.play("buy")
	game.notice(NAMES[unit.kind]+(" REPAIRED" if repair else " UPGRADED"))

func fire(unit,game):
	var nearest = [8.0,10.0,12.0][unit.tier]
	var target = null
	var origin = unit.head.global_position
	var aim = Vector3.ZERO
	for enemy in game.pool.live:
		var delta = enemy.pos-unit.pos
		var dist = delta.length()
		if dist>=nearest:
			continue
		var height = enemy.ground+enemy.height*0.5
		if dist>0 and game.grid.wall(unit.pos,delta/dist,dist,origin.y,(height-origin.y)/dist)<dist:
			continue
		target = enemy
		nearest = dist
		aim = Vector3(enemy.pos.x,height,enemy.pos.y)
	if target==null:
		return
	if nearest>0.001:
		unit.head.look_at(aim)
		unit.beam.global_position = (origin+aim)*0.5
		unit.beam.look_at(aim)
		unit.beam.scale.z = origin.distance_to(aim)
		unit.beam.show()
	unit.delay = SHOT_INTERVAL[unit.tier]
	game.hit_enemy(target,[26,44,70][unit.tier])

func snare(unit,game):
	if unit.charges<=0:
		return
	var axis = Vector2.RIGHT.rotated(-unit.rotation.y)
	for enemy in game.pool.live.duplicate():
		if enemy.flight>0 or absf(unit.position.y-enemy.ground)>3:
			continue
		var delta = enemy.pos-unit.pos
		if absf(delta.dot(axis))>0.86 or absf(delta.cross(axis))>0.44:
			continue
		if game.grid.wall(unit.pos,delta.normalized(),delta.length())<delta.length():
			continue
		enemy.wire_time = 0.55
		game.hit_enemy(enemy,[12,22,36][unit.tier])
		unit.charges -= 1
		if unit.charges==0:
			unit.head.hide()
			unit.light.mesh.material.albedo_color = Color("ff2222")
			break
	unit.delay = 0.45

func update(dt,game):
	for unit in units(game):
		unit.delay -= dt
		if unit.kind==TURRET and unit.beam.visible and unit.delay<SHOT_INTERVAL[unit.tier]-0.07:
			unit.beam.hide()
		if unit.delay>0:
			continue
		unit.delay = 0.1
		if unit.kind==TURRET:
			fire(unit,game)
		else:
			snare(unit,game)
