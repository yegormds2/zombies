extends RefCounted

enum { NOTE, VINYL, PACKET }
const SIZE = [0.85,0.84,0.54]
const SPEED = [6.8,9.4,6.0]
const ART = preload("res://art/encore.png")

class Projectile:
	var sprite = Sprite3D.new()
	var kind = 0
	var origin = Vector2.ZERO
	var pos = Vector2.ZERO
	var velocity = Vector2.ZERO
	var age = 0.0

var pool = []

func _init(world):
	for i in 24:
		var shot = Projectile.new()
		var sprite = shot.sprite
		sprite.texture = ART
		sprite.hframes = 4
		sprite.vframes = 3
		sprite.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
		sprite.billboard = BaseMaterial3D.BILLBOARD_ENABLED
		sprite.alpha_cut = SpriteBase3D.ALPHA_CUT_DISCARD
		sprite.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		sprite.hide()
		world.add_child(sprite)
		pool.append(shot)

func clear():
	for shot in pool:
		shot.sprite.hide()

func launch(origin,target,kind,angle=0.0):
	for shot in pool:
		if shot.sprite.visible:
			continue
		shot.kind = kind
		shot.pos = origin
		shot.origin = origin
		shot.age = 0
		shot.velocity = (target-origin).normalized().rotated(angle)*SPEED[kind]
		shot.sprite.frame = 4*kind
		shot.sprite.pixel_size = SIZE[kind]/32
		shot.sprite.position = Vector3(origin.x,1.15,origin.y)
		shot.sprite.show()
		return

func tick(dt,game):
	var p = game.player
	for shot in pool:
		if not shot.sprite.visible:
			continue
		shot.age += dt
		var delta = shot.velocity*dt
		var dst = shot.pos+delta
		if shot.age>=4 or game.grid.wall(shot.pos,delta.normalized(),delta.length())<delta.length():
			shot.sprite.hide()
			continue
		var h = 0.62 if shot.kind==VINYL else 1.2+0.09*sin(shot.age*11)
		shot.sprite.position = Vector3(dst.x,h,dst.y)
		shot.sprite.frame = 4*shot.kind+int(shot.age*12)%4
		var t = clampf((p.pos-shot.pos).dot(delta)/maxf(delta.length_squared(),0.000001),0,1)
		var distance = p.pos.distance_to(shot.pos+delta*t)
		shot.pos = dst
		if distance>0.24+SIZE[shot.kind]*0.32 or h<p.lift-0.08 or h>p.lift+p.eye+0.19:
			continue
		shot.sprite.hide()
		match shot.kind:
			NOTE:
				if p.dance<=0:
					p.dance = 3.0
					p.velocity = Vector2.ZERO
					game.release_controls()
					game.audio.play("note")
			VINYL: game.damage(23,shot.origin,6)
			PACKET:
				game.audio.play("pop",0.8)
				game.damage(12,shot.origin,5)
