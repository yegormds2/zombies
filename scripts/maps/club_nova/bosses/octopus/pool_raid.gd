extends RefCounted

const Enemy = preload("res://scripts/maps/club_nova/enemies/enemy.gd")
const LANDINGS = [Vector2(17.5,63.5),Vector2(22.5,63.5),Vector2(13.5,65.5),Vector2(23.5,65.5)]
const APPROACH = 2.4
const DESCENT = 2.0
const DEPARTURE = 1.6
const HOVER = Vector3(0,13,0)
const FLIGHT = Vector3(0,10,-28)

var enabled = false
var root: Node3D
var ships = []
var elapsed = 0.0
var deployed = false

func count_for(wave: int) -> int:
	if not enabled or wave<22 or (wave-22)%3!=0:
		return 0
	if wave==22:
		return 1
	if wave<=37:
		return 2
	return 3 if wave<=52 else 4

func begin(game,count: int):
	var moon = game.moon
	root = moon.group(moon)
	moon.show()
	elapsed = 0
	deployed = false
	for code in ["V","L"]:
		game.grid.unlock(code)
		game.club.open(code)
	game.grid.rebuild(game.player.pos)
	for i in count:
		var landing = LANDINGS[i]
		var ship = moon.build_saucer(root)
		ship.scale = Vector3.ONE*0.34
		var beam = moon.build_beam(root)
		var material = StandardMaterial3D.new()
		material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		material.albedo_color = Color(0.27,1.0,0.96,0.22)
		var cylinder = CylinderMesh.new()
		cylinder.top_radius = 0.45
		cylinder.bottom_radius = 1.20
		cylinder.height = 1.0
		cylinder.material = material
		var glow = MeshInstance3D.new()
		glow.mesh = cylinder
		glow.position.y = 0.5
		glow.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		beam.add_child(glow)
		var actor = moon.actor(root,Vector3.ZERO,Enemy.TYPES[Enemy.OCTOPUS].textures[0],4,
			Enemy.TYPES[Enemy.OCTOPUS].height*Enemy.OCTOPUS_OUTSIDE/62.0)
		actor.hide()
		beam.hide()
		ship.position = game.grid.at(landing)+HOVER+FLIGHT
		ships.append([ship,beam,actor])
	game.audio.play("flare")
	game.notice("UFO INBOUND   /   ROOFTOP POOL")

func update(dt,game,wave: int):
	if not is_instance_valid(root):
		return
	elapsed += dt
	var lowering = elapsed>=APPROACH and elapsed<APPROACH+DESCENT
	var leaving = smoothstep(APPROACH+DESCENT,APPROACH+DESCENT+DEPARTURE,elapsed)
	for i in ships.size():
		var ship = ships[i][0]
		var beam = ships[i][1]
		var actor = ships[i][2]
		var floor_pos = game.grid.at(LANDINGS[i])
		var approach = 1.0-smoothstep(0,APPROACH,elapsed)
		ship.position = floor_pos+HOVER+FLIGHT*approach+Vector3(14,16,24)*leaving
		ship.rotation.y = elapsed*2.2+i
		beam.visible = lowering
		actor.visible = lowering
		if lowering:
			beam.position = floor_pos
			beam.scale = Vector3(1.4,12.4,1.4)
			beam.rotation.y = elapsed*2.2
			var progress = smoothstep(APPROACH,APPROACH+DESCENT,elapsed)
			var height = Enemy.TYPES[Enemy.OCTOPUS].height*Enemy.OCTOPUS_OUTSIDE
			actor.position = floor_pos+Vector3.UP*lerpf(10.0,height*0.5,progress)
			actor.frame = int(elapsed*7)%2
	if not deployed and elapsed>=APPROACH+DESCENT:
		for i in ships.size():
			var landing = LANDINGS[i]
			if game.pool.spawn(landing,Enemy.OCTOPUS,wave,game.grid.floor_at(landing)):
				var enemy = game.pool.live.back()
				enemy.pool_octopus = true
				enemy.resize_octopus(game.grid)
				game.pool.draw_enemy(enemy)
		deployed = true
		game.audio.play("bass_blast")
		game.notice("OCTOPUS LANDED   /   ROOFTOP POOL" if ships.size()==1 else
			"OCTOPUSES LANDED   /   ROOFTOP POOL")
	if leaving>=1.0:
		root.hide()
		root.queue_free()
		root = null
		ships.clear()
		game.moon.hide()
