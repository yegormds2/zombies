extends RefCounted

const DROP_CHANCE = 0.20
const LIFETIME = 25.0
const RADIUS = 1.15
const TEXTURE = preload("res://art/supply.png")

class Supply:
	var sprite = Sprite3D.new()
	var pos = Vector2.ZERO
	var ground = 0.0
	var age = 0.0

var rng = RandomNumberGenerator.new()
var cases = []
var message = ""
var timer = 0.0

func _init(world):
	for i in 16:
		var item = Supply.new()
		var s = item.sprite
		s.texture = TEXTURE
		s.pixel_size = 0.022
		s.billboard = BaseMaterial3D.BILLBOARD_ENABLED
		s.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
		s.alpha_cut = SpriteBase3D.ALPHA_CUT_DISCARD
		s.shaded = false
		s.visible = false
		s.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		world.add_child(s)
		cases.append(item)

func reset():
	for item in cases:
		item.sprite.visible = false
	timer = 0.0
	message = ""

func on_kill(enemy):
	if enemy.role!=enemy.SPIDER and rng.randf()<DROP_CHANCE:
		drop(enemy.pos,enemy.ground-enemy.flight)

func drop(pos,ground):
	# Reuse an idle sprite or replace the oldest box at the pool limit.
	var item = cases[0]
	for candidate in cases:
		if not candidate.sprite.visible:
			item = candidate
			break
		if candidate.age>item.age:
			item = candidate
	item.age = 0.0
	item.pos = pos
	item.ground = ground
	item.sprite.position = Vector3(pos.x,ground+0.92,pos.y)
	item.sprite.visible = true

func update(dt,game):
	timer = maxf(0,timer-dt)
	var p = game.player
	var w = game.weapon
	for item in cases:
		var s = item.sprite
		if not s.visible:
			continue
		item.age += dt
		if item.age>=LIFETIME:
			s.visible = false
			continue
		var t = minf(1.0,item.age/0.38)
		s.position.y = item.ground+0.4+0.52*(1.0-t*t)+0.05*sin(item.age*5)
		var delta = item.pos-p.pos
		if absf(item.ground-p.ground)>3 or delta.length_squared()>RADIUS*RADIUS or p.hp<=0:
			continue
		var slot = w.ammo_target()
		if slot<0:
			continue
		var dist = delta.length()
		if game.grid.wall(p.pos,delta.normalized(),dist)<dist:
			continue
		var amount = w.collect_ammo(slot)
		s.visible = false
		message = "+%d  %s" % [amount,w.NAMES[slot].get_slice(" / ",1)]
		timer = 1.4
		game.audio.play("supply",0.7)
