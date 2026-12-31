extends "res://scripts/maps/club_nova/world/grid.gd"

const HULL = Rect2i(12,10,23,23)
const PAD = Vector2(23.5,39.5)
const BOMB = Vector2(7.5,29.5)
const CORE = Vector2(23.5,13.5)
const SAFE = Vector2(23.5,41.5)
const MAP = Vector2(23.5,22.5)
const DJ = Vector2(64.5,24.5)
const SHIP = Vector2(48.5,30.5)
const STALLS = {
	Vector2i(13,28):"S",Vector2i(13,26):"T",Vector2i(13,30):"R",
	Vector2i(33,30):"M",Vector2i(33,28):"H",Vector2i(33,26):"defense",
	Vector2i(16,11):"U",Vector2i(19,11):"X",Vector2i(28,11):"perks",
	Vector2i(31,11):"M",Vector2i(16,31):"perks",
}
const OUTPOSTS = {Vector2i(5,20):"M",Vector2i(39,33):"M",Vector2i(41,17):"H",
	Vector2i(6,16):"defense",Vector2i(39,36):"U",Vector2i(41,14):"X"}
var intact = true
var opened = false

func _init():
	super(["@"])
	lunar = true
	rebuild_base(true,false,PAD)

func rebuild_base(base_alive,gate_open,player):
	intact = base_alive
	opened = gate_open
	cells.clear()
	shops = OUTPOSTS.duplicate()
	links.clear()
	spawns.clear()
	if intact:
		shops.merge(STALLS)
	if opened:
		shops[Vector2i(71,31)] = "M"
		shops[Vector2i(54,14)] = "M"
	for z in range(1,46):
		for x in range(1,79 if opened else 46):
			var tile = Vector2i(x,z)
			if x>=46 and (z<8 or z>=39 or (x==46 and (z<20 or z>27))):
				continue
			if shops.has(tile):
				continue
			if intact and HULL.has_point(tile):
				if x in [12,34] or z==10 or (z==32 and (x<21 or x>25)):
					continue
				if z>=17 and z<25 and (x<17 or x>29 or x in [20,26]):
					continue
			cells[tile] = true
	for tile in cells:
		connect_tile(tile)
	for pt in [Vector2i(5,5),Vector2i(38,6),Vector2i(7,38),Vector2i(37,40),
			Vector2i(8,23),Vector2i(39,23),Vector2i(16,29),Vector2i(30,29),
			Vector2i(16,14),Vector2i(30,14),Vector2i(23,5),Vector2i(23,44)]:
		spawns.append(center(pt))
	start = player
	goal = Vector2i(-1,-1)
	rebuild(player)

func outside(tile):
	return not intact or not HULL.has_point(tile)

func floor_at(pos):
	if not intact or pos.x<12 or pos.x>=35 or pos.y<10 or pos.y>=33:
		return 0.0
	return clampf((25.0-pos.y)*0.5,0,4)

func safe(pos):
	return outside(Vector2i(pos)) and pos.distance_to(MAP)>=17

# Follow the player's distance field backwards to guide around walls.
func guide(pos,target):
	var dest = Vector2i(target)
	if not costs.has(dest) or costs[dest]<2:
		return target
	while costs[dest]>1:
		var previous = dest
		for d in DIRS:
			if costs.get(dest+d,99999)<costs[dest]:
				dest += d
				break
		if previous==dest:
			return target
		var offset = center(dest)-pos
		if offset.length()<6.5 and wall(pos,offset.normalized(),offset.length())>=offset.length():
			break
	return center(dest)
