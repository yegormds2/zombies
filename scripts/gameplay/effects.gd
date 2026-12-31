extends RefCounted

# Short-lived trails stay separate from hitscan damage. Each pellet keeps
# its own world-space endpoint even if the camera turns during a shot.
const FLIGHT = [0.115,0.135,0.084,0.096]
const LENGTH = [0.31,0.22,0.39,0.56]
const GRENADE_FUSE = 0.85
const BLAST_RADIUS = 3.6
const BLAST_TIME = 0.28
const CORPSE_BLAST_RADIUS = 2.4

class Trace:
	var start = Vector2.ZERO
	var end = Vector3.ZERO
	var slot = 0
	var color = Color.WHITE
	var age = -1.0

class Orb:
	var root = Node3D.new()
	var spin = Node3D.new()
	var dragon = false
	var electric = false
	var tail
	var source = Vector2.ZERO
	var velocity = Vector3.ZERO
	var life = 0.0

class Blast:
	var ring: MeshInstance3D
	var blast = 0.0

class Grenade extends Blast:
	var body: MeshInstance3D
	var velocity = Vector3.ZERO
	var fuse = 0.0

var arc = SphereMesh.new()
var fire_shell = cube(0.28,Color("ff411a"))
var plasma = cube(0.28,Color("ff1968"))
var hot = cube(0.25,Color("fffadb"))
var flames = MultiMesh.new()
var embers = 0
var patches = []
var burn_delay = 0.0
var slide_blast = Blast.new()
var trails = []
var cursor = 0
var orbs = []
var grenades: Array[Grenade] = []
var corpse_blasts: Array[Blast] = []
var corpse_blast_cursor = 0

func cube(size,color):
	var mesh = BoxMesh.new()
	mesh.size = Vector3.ONE*size
	var mat = StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.albedo_color = color
	mesh.material = mat
	return mesh

func piece(parent,mesh):
	var part = MeshInstance3D.new()
	part.mesh = mesh
	part.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(part)
	return part

func _init(world):
	var spark = cube(1.0,Color.WHITE)
	spark.material.vertex_color_use_as_albedo = true
	flames.transform_format = MultiMesh.TRANSFORM_3D
	flames.use_colors = true
	flames.mesh = spark
	flames.instance_count = 768
	flames.visible_instance_count = 0
	var batch = MultiMeshInstance3D.new()
	batch.multimesh = flames
	batch.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	world.add_child(batch)
	for i in 16:
		trails.append(Trace.new())
	arc.radius = 0.195
	arc.height = 0.39
	arc.radial_segments = 8
	arc.rings = 4
	arc.material = cube(1.0,Color("20dfff")).material
	var core = cube(0.25,Color("ffed80"))
	var plume = cube(0.14,Color("ff9a19"))
	for i in 20:
		var orb = Orb.new()
		orb.root.visible = false
		world.add_child(orb.root)
		orb.root.add_child(orb.spin)
		piece(orb.spin,fire_shell)
		piece(orb.spin,core).rotation = Vector3(0.72,0.65,0.51)
		orb.tail = piece(orb.root,plume)
		orbs.append(orb)
	var shell = cube(0.19,Color("4ffaff"))
	var ring_mesh = TorusMesh.new()
	ring_mesh.inner_radius = 0.92
	ring_mesh.outer_radius = 1.0
	ring_mesh.rings = 24
	ring_mesh.ring_segments = 6
	ring_mesh.material = shell.material
	for i in 8:
		var grenade = Grenade.new()
		grenade.body = piece(world,shell)
		grenade.ring = piece(world,ring_mesh)
		grenade.body.hide()
		grenade.ring.hide()
		grenades.append(grenade)
	var corpse_ring = ring_mesh.duplicate()
	corpse_ring.material = fire_shell.material
	slide_blast.ring = piece(world,corpse_ring)
	slide_blast.ring.hide()
	for i in 8:
		var burst = Blast.new()
		burst.ring = piece(world,corpse_ring)
		burst.ring.hide()
		corpse_blasts.append(burst)

func reset():
	clear_fire()
	for trail in trails:
		trail.age = -1
	for orb in orbs:
		orb.life = 0
		orb.root.visible = false
	for grenade in grenades:
		grenade.fuse = 0.0
		grenade.blast = 0.0
		grenade.body.hide()
		grenade.ring.hide()
	for burst in corpse_blasts:
		burst.blast = 0.0
		burst.ring.hide()
	corpse_blast_cursor = 0

func shot(muzzle,impact,slot,color):
	var trail = trails[cursor]
	cursor = (cursor+1)%trails.size()
	trail.start = muzzle
	trail.end = impact
	trail.slot = slot
	trail.color = color
	trail.age = 0

func draw(ui,cam):
	var pixel_scale = Vector2(480,270)/Vector2(cam.get_viewport().size)
	for trail in trails:
		if trail.age < 0 or cam.is_position_behind(trail.end):
			continue
		var slot = trail.slot
		var end = cam.unproject_position(trail.end)*pixel_scale
		var t = trail.age/FLIGHT[slot]
		var a = trail.start.lerp(end,clampf(t-LENGTH[slot],0,1))
		var b = trail.start.lerp(end,minf(1.0,t+0.06))
		var color = trail.color
		if t < 1.0+LENGTH[slot]:
			ui.draw_line(a,b,color,1.0 if slot==1 else 2.0)
			ui.draw_line(a.lerp(b,0.6),b,Color.WHITE,1)
			ui.box(b.x-1,b.y-1,2,2,Color.WHITE)
		if t>=1.0:
			var r = 1.0+(t-1.0)*7.0
			for axis in [Vector2.LEFT,Vector2.RIGHT,Vector2.UP,Vector2.DOWN]:
				var point = end+axis*r
				ui.box(point.x,point.y,1.4,1.4,color)

func cast(origin,goal,dragon=false,electric=false):
	for orb in orbs:
		if orb.life > 0:
			continue
		orb.dragon = dragon
		orb.electric = electric
		var shell = arc.material if electric else (plasma.material if dragon else null)
		orb.spin.get_child(0).mesh = arc if electric else fire_shell
		orb.spin.get_child(0).material_override = shell
		orb.spin.get_child(1).material_override = hot.material if dragon or electric else null
		orb.tail.material_override = shell
		orb.spin.scale = Vector3.ONE*(1.22 if dragon else 1.0)
		orb.life = 3.0
		orb.source = Vector2(origin.x,origin.z)
		orb.root.position = origin
		orb.root.visible = true
		orb.velocity = origin.direction_to(goal)*(10.5 if electric else (9.1 if dragon else 7.6))
		orb.tail.position = -orb.velocity*0.035
		orb.tail.look_at(origin,Vector3.UP)
		orb.tail.scale = Vector3(1,1,4.6 if dragon else 2.2)
		return true
	return false

func launch_grenade(origin: Vector3,velocity: Vector3) -> bool:
	for grenade in grenades:
		if grenade.fuse>0 or grenade.blast>0:
			continue
		grenade.body.position = origin
		grenade.body.rotation = Vector3.ZERO
		grenade.body.show()
		grenade.velocity = velocity
		grenade.fuse = GRENADE_FUSE
		return true
	return false

func move_grenade(grenade: Grenade,dt: float,grid) -> void:
	if dt<=0 or grenade.velocity == Vector3.ZERO:
		return
	grenade.velocity.y -= 15.0*dt
	var step = grenade.velocity*dt
	var horizontal = Vector2(step.x,step.z)
	var distance = horizontal.length()
	var origin = grenade.body.position
	var hit = grid.wall(Vector2(origin.x,origin.z),horizontal/distance,distance,origin.y,step.y/distance)
	if hit < distance:
		grenade.body.position += step*maxf(0.0,(hit-0.035)/distance)
		grenade.velocity = Vector3.ZERO
	else:
		grenade.body.position += step
		grenade.body.rotation += Vector3(7,3,5)*dt

func detonate(grenade: Grenade,game) -> void:
	var origin = grenade.body.position
	grenade.body.hide()
	show_blast(grenade,origin)
	game.audio.play("flare")
	var targets = blast_targets(origin,game,BLAST_RADIUS)
	for enemy in targets:
		if enemy.elite or enemy.role in [enemy.BOSS,enemy.OCTOPUS]:
			var damage = mini(enemy.hp-1,roundi(lerpf(125,40,targets[enemy]/BLAST_RADIUS)))
			if damage>0:
				game.hit_enemy(enemy,damage)
		else:
			enemy.hurt(enemy.hp)
			game.eliminate(enemy,false)

func corpse_blast(origin: Vector3,game) -> void:
	var burst = corpse_blasts[corpse_blast_cursor]
	corpse_blast_cursor = (corpse_blast_cursor+1)%corpse_blasts.size()
	show_blast(burst,origin)
	game.audio.play("flare",0.7)
	var targets = blast_targets(origin,game,CORPSE_BLAST_RADIUS)
	for enemy in targets:
		game.hit_enemy(enemy,roundi(lerpf(55,18,targets[enemy]/CORPSE_BLAST_RADIUS)))

func show_blast(burst: Blast,origin: Vector3) -> void:
	burst.ring.position = origin
	burst.ring.scale = Vector3.ONE*0.35
	burst.ring.show()
	burst.blast = BLAST_TIME

func blast_targets(origin: Vector3,game,radius: float) -> Dictionary:
	var targets = {}
	var pos = Vector2(origin.x,origin.z)
	for enemy in game.pool.live:
		var offset = enemy.pos-pos
		var height = enemy.ground+enemy.height*0.5-origin.y
		var distance = Vector3(offset.x,height,offset.y).length()
		if distance > radius:
			continue
		var horizontal = offset.length()
		if horizontal>0 and game.grid.wall(pos,offset/horizontal,horizontal,origin.y,height/horizontal)<horizontal:
			continue
		targets[enemy] = distance
	return targets

func update_blast(burst: Blast,dt: float,radius: float) -> void:
	if burst.blast<=0:
		return
	burst.blast = maxf(0.0,burst.blast-dt)
	var size = lerpf(0.35,radius,1.0-burst.blast/BLAST_TIME)
	burst.ring.scale = Vector3(size,0.45,size)
	burst.ring.visible = burst.blast>0

func update_grenades(dt: float,game) -> void:
	for grenade in grenades:
		if grenade.fuse>0:
			move_grenade(grenade,minf(dt,grenade.fuse),game.grid)
			grenade.fuse -= dt
			if grenade.fuse<=0:
				detonate(grenade,game)
		else:
			update_blast(grenade,dt,BLAST_RADIUS)

func clear_fire():
	patches.clear()
	embers = 0
	flames.visible_instance_count = 0
	burn_delay = 0
	slide_blast.blast = 0
	slide_blast.ring.hide()

func ember(at,size,color):
	if embers>=flames.instance_count:
		return
	flames.set_instance_transform(embers,Transform3D(Basis.from_scale(size),at))
	flames.set_instance_color(embers,color)
	embers += 1

func breathe(origin,dir,grid,phase):
	var axis = Vector2(dir.x,dir.z)
	var flat = maxf(axis.length(),0.001)
	var reach = grid.wall(Vector2(origin.x,origin.z),axis/flat,3.15*flat,origin.y,dir.y/flat)/flat
	for i in 26:
		var t = fposmod(i/26.0+phase*0.47,1.0)
		var radius = 0.09+0.31*t
		var drift = Vector3(sin(i*17+phase),cos(i*7+phase),sin(i*9))*radius
		var at = origin+dir*t*reach+drift
		ember(at,Vector3.ONE*radius,Color("fff688").lerp(Color("ff390d"),t))
	return reach

func slide_fire(dt,game,immortal):
	var p = game.player
	if p.fire_slide and (p.sliding>0 or p.slide_end):
		var at = Vector3(p.pos.x,p.ground+0.08,p.pos.y)
		if patches.is_empty() or patches.back().at.distance_to(at)>0.32:
			patches.append({"at":at,"time":2.6})
		if p.slide_end:
			show_blast(slide_blast,at)
			game.audio.play("flare",0.72)
			if not immortal:
				for e in blast_targets(at+Vector3.UP*0.74,game,1.05):
					if not e.elite and e.role not in [e.BOSS,e.OCTOPUS]:
						game.hit_enemy(e,e.hp)
	update_blast(slide_blast,dt,1.05)
	if slide_blast.blast>0:
		var t = 1.0-slide_blast.blast/BLAST_TIME
		for i in 36:
			var axis = Vector3.FORWARD.rotated(Vector3.UP,i*TAU/36)
			var at = slide_blast.ring.position+axis*(0.3+t*0.85)
			at.y += sin(t*PI)*(0.23+0.15*(i%4))
			ember(at,Vector3(0.1,0.23,0.1)*(1.0-t),Color("fff992") if i%2 else Color("ff6126"))
	burn_delay -= dt
	var burn = burn_delay<=0 and not immortal
	if burn:
		burn_delay = 0.22
	var victims = {}
	for patch in patches:
		patch.time = maxf(0,patch.time-dt)
		for i in 4:
			var t = fposmod(patch.time*3+i*0.27,1)
			var pos = patch.at+Vector3(sin(i*12.3+t*4)*0.17,t*0.56,cos(i*2+t)*0.17)
			ember(pos,Vector3(0.16,0.27,0.16)*minf(1,patch.time*4)*(1.2-t),Color("ffdf44").lerp(Color("ff3412"),t))
		if burn:
			var center = Vector2(patch.at.x,patch.at.z)
			for e in game.pool.live:
				if e.role==e.BOSS or victims.has(e) or absf(e.ground-patch.at.y)>0.55:
					continue
				var diff = e.pos-center
				if diff.length_squared()<0.64 and game.grid.wall(center,diff.normalized(),diff.length())>=diff.length():
					victims[e] = true
	while not patches.is_empty() and patches.front().time<=0:
		patches.pop_front()
	for e in victims:
		game.hit_enemy(e,18)

func update(dt,game,immortal=false):
	embers = 0
	slide_fire(dt,game,immortal)
	update_grenades(dt,game)
	for burst in corpse_blasts:
		update_blast(burst,dt,CORPSE_BLAST_RADIUS)
	for trail in trails:
		if trail.age >= 0:
			trail.age += dt
			if trail.age > FLIGHT[trail.slot]+0.054:
				trail.age = -1
	var p = game.player
	for orb in orbs:
		if orb.life<=0:
			continue
		orb.life -= dt
		var old = orb.root.position
		var step = orb.velocity*dt
		var dir = Vector2(step.x,step.z)
		var distance = dir.length()
		var pos = Vector2(old.x,old.z)
		if game.grid.wall(pos,dir.normalized(),distance+0.002,old.y,step.y/maxf(0.0001,distance)) < distance+0.002:
			orb.life = 0
		else:
			orb.root.position += step
			if orb.electric:
				for i in 6:
					var t = i*2.4+orb.life*42
					var jitter = Vector3(sin(t),cos(t),sin(t*2))*0.13
					ember(old-step.normalized()*0.12*i+jitter,Vector3.ONE*0.085,Color.CYAN if i%2 else Color.WHITE)
			elif orb.dragon:
				for i in 9:
					var offset = Vector3(sin(i*2+orb.life*17),cos(i+orb.life*25),0)*0.12
					ember(old-step.normalized()*0.12*i+offset,Vector3.ONE*(0.16-i*0.014),Color("ff3872") if i%2 else Color("ffdc51"))
			orb.spin.rotation += Vector3(6,8,3)*dt
			var height = orb.root.position.y-p.ground-p.lift
			if (pos+dir).distance_squared_to(p.pos)<0.41*0.41 and height>=-0.12 and height<=p.eye+0.28:
				orb.life = 0
				if not immortal:
					if orb.electric:
						game.damage(15,orb.source,7,true)
					else:
						game.damage(17 if orb.dragon else 22,orb.source,7 if orb.dragon else 3)
		if orb.life<=0:
			orb.root.visible = false
