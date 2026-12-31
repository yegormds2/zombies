extends "res://scripts/maps/club_nova/world/grid.gd"

# The bridge has two independent graph nodes per square. Only the lower
# passage uses the extra column range. World positions stay in 64 x 96.
const LOWER = Vector2i(64,0)
const BRIDGE = Rect2i(25,19,6,5)
const DECK = 4.5
const ROADS = [
	# South base, alley, yard and cross street
	Rect2i(5,84,24,9), Rect2i(8,62,5,23), Rect2i(18,77,10,9),
	Rect2i(19,66,18,13), Rect2i(5,55,13,10), Rect2i(16,60,9,7),
	# Mid, switchback, stairs, deck and upper plaza
	Rect2i(7,30,6,26), Rect2i(14,35,5,22), Rect2i(12,35,19,6),
	Rect2i(25,10,6,30), Rect2i(25,10,23,7), Rect2i(40,3,16,7),
	# Lower court and tunnel
	Rect2i(13,15,11,12), Rect2i(23,19,25,5), Rect2i(9,26,9,6),
	# Double doors, market, long, pit
	Rect2i(30,51,7,17), Rect2i(36,45,20,11), Rect2i(48,9,8,39),
	Rect2i(55,22,5,9), Rect2i(42,55,5,10), Rect2i(48,55,8,16),
	Rect2i(57,50,4,15), Rect2i(55,50,3,6)
]
const CRATES = [
	Rect2i(6,85,2,2),Rect2i(25,90,3,3),Rect2i(23,91,2,2),
	Rect2i(19,69,3,3),Rect2i(33,75,4,3),Rect2i(34,73,3,2),
	Rect2i(5,56,3,3),Rect2i(16,58,2,2),Rect2i(21,60,2,2),
	Rect2i(7,33,2,2),Rect2i(10,39,3,3),Rect2i(17,35,2,2),Rect2i(29,38,2,2),
	Rect2i(14,23,2,2),Rect2i(21,15,3,3),Rect2i(32,19,2,2),Rect2i(41,22,2,2),
	Rect2i(28,10,3,2),Rect2i(37,10,3,3),Rect2i(44,14,3,3),Rect2i(40,4,2,3),
	Rect2i(57,23,3,3),Rect2i(58,26,2,2),Rect2i(53,68,3,3),
	Rect2i(30,51,2,3),Rect2i(35,60,2,3),Rect2i(42,63,2,2),Rect2i(59,51,2,3),
	Rect2i(38,46,3,5)
]
const STALLS = {
	Vector2i(14,83):"H",Vector2i(16,83):"M",Vector2i(29,87):"T",
	Vector2i(4,89):"perks",Vector2i(28,81):"defense",Vector2i(18,74):"S",
	Vector2i(6,52):"Q",Vector2i(20,34):"U",Vector2i(47,37):"M",
	Vector2i(44,44):"R",Vector2i(56,48):"H",Vector2i(36,9):"X",
	Vector2i(42,17):"M",Vector2i(40,17):"defense",Vector2i(12,20):"perks"
}
var covers = {}
var gates = []

func _init():
	super(["@"])
	arena = false
	cells.clear()
	links.clear()
	for rect in ROADS:
		for x in range(rect.position.x,rect.end.x):
			for y in range(rect.position.y,rect.end.y):
				cells[Vector2i(x,y)] = true
	# Mid and the short route are separated by a low tiled parapet.
	for y in range(41,55):
		covers[Vector2i(13,y)] = 1.05
	for rect in CRATES:
		for x in range(rect.position.x,rect.end.x):
			for y in range(rect.position.y,rect.end.y):
				var tile = Vector2i(x,y)
				cells.erase(tile)
				covers[tile] = 2.8 if rect.size.x>=3 else 2.1
	# Partition the high landing from the ramp until their heights match.
	for y in range(10,17):
		cells.erase(Vector2i(47,y))
	shops = STALLS.duplicate()
	for tile in shops:
		cells.erase(tile)
	# Occupied strips behind the four angled gate leaves.
	for y in [63,64]:
		for x in [30,36]:
			var tile = Vector2i(x,y)
			cells.erase(tile)
			covers[tile] = 3.6
			gates.append(tile)
	for y in [51,55]:
		for x in [35,36]:
			var tile = Vector2i(x,y)
			cells.erase(tile)
			covers[tile] = 3.6
			gates.append(tile)
	start = Vector2(17.5,91.5)
	for tile in cells:
		link_floor(tile,false)
		if BRIDGE.has_point(tile):
			link_floor(tile,true)
		elif tile.y<84 and (tile.x*7+tile.y*13)%37==0:
			spawns.append(center(tile))
	rebuild(start)

func station_tables():
	return [shops]

func link_floor(tile,lower):
	var neighbors = []
	for d in DIRS:
		var dest = tile+d
		if not cells.has(dest):
			continue
		if BRIDGE.has_point(tile) and lower!=(d.x!=0):
			continue
		neighbors.append(dest+LOWER if BRIDGE.has_point(dest) and d.x!=0 else dest)
	links[tile+LOWER if lower else tile] = neighbors

func outside(_tile):
	return true

func floor_at(p):
	if p.y<18 and p.x>=48:
		return clampf((18-p.y)*0.5,0,DECK)
	if p.x>=25 and p.x<31 and p.y<35:
		return clampf((35-p.y)*0.5,0,DECK)
	if p.x>=31 and p.x<48 and p.y<=17:
		return DECK
	if p.x>=48 and p.x<=56 and p.y>56:
		return -clampf((p.y-56)*0.4,0,2)
	return 0.0

func standing_floor(pos,ground):
	return 0.0 if BRIDGE.has_point(Vector2i(pos)) and ground<3 else floor_at(pos)

func node_at(pos,ground):
	var tile = Vector2i(pos)
	return tile+LOWER if BRIDGE.has_point(tile) and ground<3 else tile

func center(tile):
	return super(tile-LOWER if tile.x>=64 else tile)

func rebuild(pos,ground=DECK):
	super(Vector2(node_at(pos,ground)))

func waypoint(pos,target,ground=DECK):
	var tile = node_at(pos,ground)
	if tile==goal:
		return target
	var best = tile
	for q in links[tile]:
		if costs.get(q,9999)<costs.get(best,9999):
			best = q
	var off = pos-center(tile)
	var delta = center(best)-center(tile)
	if absf(off.cross(delta))>0.22:
		return center(tile)
	return center(best)

func slide(pos,delta,radius,ground=INF):
	if ground==INF: ground = floor_at(pos)
	for step in [Vector2(delta.x,0),Vector2(0,delta.y)]:
		var dest = pos+step
		if not clear_at(dest,radius):
			continue
		var valid = true
		for corner in [Vector2.ONE,Vector2(-1,1),Vector2(1,-1),-Vector2.ONE]:
			if absf(standing_floor(dest+corner*radius,ground)-ground)>1.0:
				valid = false
				break
		if valid:
			pos = dest
	return pos

func zone(pos,ground):
	if pos.y>=80: return "T BASE"
	if pos.y>=66: return "YARD" if pos.x>15 else "ALLEY"
	if pos.x<20: return "MID" if pos.y>30 else "OLD TOWN"
	if pos.y<26: return "A SITE" if ground>3 else "TUNNEL"
	if pos.x<32 and pos.y<42: return "SHORT"
	if pos.x>=48: return "PIT" if pos.y>56 else "LONG"
	return "MARKET" if pos.y<56 else "GATES"

# Use the same tile traversal as the club, testing the bottom and top of
# each interval against the road, crates or the underside of the bridge.
func wall(pos,dir,limit,altitude=INF,slope=0.0):
	var tile = Vector2i(pos)
	var step = Vector2i(signf(dir.x),signf(dir.y))
	var dx = 1.0/maxf(absf(dir.x),0.000001)
	var dy = 1.0/maxf(absf(dir.y),0.000001)
	var tx = (tile.x+1-pos.x if dir.x>0 else pos.x-tile.x)*dx if step.x else INF
	var ty = (tile.y+1-pos.y if dir.y>0 else pos.y-tile.y)*dy if step.y else INF
	var prev = 0.0
	while prev<limit:
		var t = minf(limit,minf(tx,ty))
		if not cells.has(tile) and (altitude==INF or not covers.has(tile)):
			return prev
		if altitude!=INF:
			var a = altitude+slope*prev
			var b = altitude+slope*t
			if BRIDGE.has_point(tile):
				if a>=4 and a<DECK:
					return prev
				if a<4 and b>=4:
					return prev+(4-a)/slope
				if a>=DECK and b<DECK:
					return prev+(DECK-a)/slope
				if a<0 or b<0:
					return prev if a<=0 else prev-a/slope
			else:
				var cover = covers.get(tile,0.0)
				var h0 = a-floor_at(pos+dir*minf(prev+0.0001,t))-cover
				var h1 = b-floor_at(pos+dir*maxf(t-0.0001,prev))-cover
				if h0<0: return prev
				if h1<0: return prev+(t-prev)*h0/(h0-h1)
		prev = t
		if tx<ty:
			tx += dx
			tile.x += step.x
		else:
			ty += dy
			tile.y += step.y
	return limit
