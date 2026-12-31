extends RefCounted

const BAR = {Vector2i(42,35):"perks",Vector2i(43,35):"perks"}
const DEFENSE = {Vector2i(20,71):"defense"}

# x = east, y = south. Only the floor plan controls collision and routing.
const ROWS = [
	"###################################################",
	"#s......#s.............s#s.....U...X..#############",
	"#..CC...#....#....#.....#..CC.........#############",
	"#..CC...#....#....#.....#..CC.....CC..#############",
	"#.......B....#....#.....G.........CC..#############",
	"#..CC...#....#....#.....#...CC........#############",
	"#.......#....#....#.....#.............#############",
	"###..######AA######DD######..######################",
	"#s......#s.............s#......s......#############",
	"#.......#......####.....#.........P...#..s........#",
	"#..####.#...............#..P......................#",
	"#.......#..##.......##..#.....R..............PP...#",
	"#S......#..##.......##..#.........................#",
	"#..####.#...............#....P..P.....#...CC......#",
	"#.......E...............F.............#...CC......#",
	"#.......E...............F.............#...........#",
	"####..###...............#..P......P...............#",
	"#s......#..##.......##..#............s.........s..#",
	"#..###..#..##.......##..#.........................#",
	"#.......#...............####..#####################",
	"#..###..#......@........#.............#############",
	"#.......#...............#..###.....CC.#############",
	"#..M....#s....HH..T....s#......s...CC.#############",
	"#......s#......#.......Q#...M.........#############",
	"#########...............###########################",
	"#########...............###########################",
	"#########...............###########################",
	"##########VVV#######VVV############################",
	"##########...#######...############################",
	"##########...#######...############################",
	"##########...#######...############################",
	"##########...#######...############################",
	"##########...#######...############################",
	"##########...#######...############################",
	"##########...#######...############################",
	"###s............................s##################",
	"###..............................###..............#",
	"###....##................##.......................#",
	"###....##................##...................s...#",
	"###....##....##.....##...##.......................#",
	"###..........##.....##...........###.....##.......#",
	"##M..........##.....##...........H##.....##.......#",
	"###..........##.....##...........###..............#",
	"###....##................##.......................#",
	"###....##................##...................CC..#",
	"###....##................##.......................#",
	"###..............................###..s...........#",
	"###s............................s##################",
	"#####LLL####################LLL####################",
	"#####...####################...####################",
	"#####...####################...####################",
	"#####...####################...####################",
	"#####...####################...####################",
	"#####...####################...####################",
	"#####...####################...####################",
	"#####...####################...####################",
	"###s............................s##################",
	"###..............................###..............#",
	"###........................................s......#",
	"###...........##....##............................#",
	"###......PP...##....##...PP.................PP....#",
	"###..............................###..............#",
	"###..............................###....PP........#",
	"###..............................###....PP........#",
	"###..............................###..............#",
	"###..............................###..........PP..#",
	"###......PP...##....##...PP.......................#",
	"###...........##....##..................s.........#",
	"###...............................................#",
	"###..............................###..............#",
	"###s............................s###.............M#",
	"#################MH################################",
]
const DIRS = [Vector2i.RIGHT, Vector2i.DOWN, Vector2i.LEFT, Vector2i.UP]
const GATES = "ABGDEFVL"
const STATIONS = "SMHUTRQX"
var cells = {}
var spawns = []
var shops = {}
var doors = {}
var start = Vector2.ZERO
var costs = {}
var links = {}
var goal = Vector2i(-1,-1)

var arena = false
var lunar = false

func _init(rows=ROWS):
	arena = rows!=ROWS
	for y in rows.size():
		for x in rows[y].length():
			var c = rows[y][x]
			var p = Vector2i(x,y)
			if GATES.contains(c):
				doors[p] = c
			elif STATIONS.contains(c):
				shops[p] = c
			elif not "#PC".contains(c):
				cells[p] = true
			if c == "s":
				spawns.append(center(p))
			if c == "@":
				start = center(p)
	for p in cells:
		connect_tile(p)
	rebuild(start)

func connect_tile(p):
	var nearby = []
	for d in DIRS:
		if cells.has(p+d):
			nearby.append(p+d)
	links[p] = nearby

# Two 8 m flights, each climbing four metres. Feet follow a smooth ramp
# inside each run of shallow visual steps.
func elevation(z):
	return 0.5*(clampf(z-27,0,8)+clampf(z-48,0,8))

func outside(tile):
	return arena or tile.y>=56 or (tile.x>=25 and tile.y>=8 and tile.y<=18)

func floor_at(pos):
	return elevation(pos.y)

func at(pos,offset=0.0):
	return Vector3(pos.x,floor_at(pos)+offset,pos.y)


func center(p):
	return Vector2(p) + Vector2(0.5,0.5)

func unlock(code):
	for p in doors.keys():
		if doors[p] == code:
			cells[p] = true
			doors.erase(p)
			connect_tile(p)
			for q in links[p]:
				connect_tile(q)
	goal = Vector2i(-1,-1)

func station_tables():
	return [shops] if lunar else [doors,shops,BAR,DEFENSE]

func standing_floor(pos,_ground):
	return floor_at(pos)

func node_at(pos,_ground):
	return Vector2i(pos)

func rebuild(pos,_ground=0.0):
	var tile = Vector2i(pos)
	if tile == goal:
		return
	goal = tile
	costs.clear()
	var queue = [tile]
	costs[tile] = 0
	var i = 0
	while i < queue.size():
		var p = queue[i]
		i += 1
		for q in links[p]:
			if not costs.has(q):
				costs[q] = costs[p] + 1
				queue.append(q)

func clear_at(pos, r):
	return cells.has(Vector2i(pos.x-r,pos.y-r)) and cells.has(Vector2i(pos.x+r,pos.y-r)) and cells.has(Vector2i(pos.x-r,pos.y+r)) and cells.has(Vector2i(pos.x+r,pos.y+r))

func slide(pos, delta, radius, _ground=0.0):
	if clear_at(pos + Vector2(delta.x,0), radius):
		pos.x += delta.x
	if clear_at(pos + Vector2(0,delta.y), radius):
		pos.y += delta.y
	return pos

# Exact grid traversal for hitscan and line of sight.
func wall(pos, dir, limit, altitude=INF, slope=0.0):
	var tile = Vector2i(pos)
	var step = Vector2i(signf(dir.x),signf(dir.y))
	var dx = 1.0/maxf(absf(dir.x),0.000001)
	var dy = 1.0/maxf(absf(dir.y),0.000001)
	var tx = (tile.x+1-pos.x if dir.x>0 else pos.x-tile.x)*dx if step.x else INF
	var ty = (tile.y+1-pos.y if dir.y>0 else pos.y-tile.y)*dy if step.y else INF
	var previous = 0.0
	while true:
		var t = minf(limit,minf(tx,ty))
		if altitude != INF:
			# On each tile the floor and ceiling are linear in ray distance.
			var h0 = altitude+slope*previous-floor_at(pos+dir*previous)
			var h1 = altitude+slope*t-floor_at(pos+dir*t)
			if h1<0:
				return previous+(t-previous)*clampf(h0/(h0-h1),0,1) if h0>0 else previous
			if not outside(tile):
				if h0>=4:
					return previous
				if h1>4:
					return previous+(t-previous)*(4-h0)/(h1-h0)
		if t>=limit:
			break
		previous = t
		if tx < ty:
			tx += dx
			tile.x += step.x
		else:
			ty += dy
			tile.y += step.y
		if not cells.has(tile):
			return t
	return limit

func waypoint(pos, target, _ground=0.0):
	var p = Vector2i(pos)
	if p == goal:
		return target
	var best = p
	for d in DIRS:
		if costs.get(p+d,9999) < costs.get(best,9999):
			best = p+d
	# Align before turning a corner to avoid snagging on the inside wall.
	var offset = pos-center(p)
	if (best.x != p.x and absf(offset.y)>0.22) or (best.y != p.y and absf(offset.x)>0.22):
		return center(p)
	return center(best)
