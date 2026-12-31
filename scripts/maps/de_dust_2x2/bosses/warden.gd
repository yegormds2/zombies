extends RefCounted

var body
var enraged = false

func enter(enemy,wave,health_percent):
	body = enemy
	body.elite = true
	enraged = false
	body.max_hp = roundi((body.stats.hp+wave*125)*health_percent/100.0)
	body.hp = body.max_hp
	body.speed = body.stats.speed
	body.sprite.modulate = Color("ff8b37")

func tick(game):
	if body==null:
		return
	if body.hp<=0:
		body = null
		game.money.points += 950
		game.notice("WARDEN DOWN  /  +$950")
	elif not enraged and body.hp*2<=body.max_hp:
		enraged = true
		body.speed = 3.9
		body.sprite.modulate = Color("ff365e")
		game.audio.play("hex")
		game.notice("WARDEN ENRAGED  /  KEEP YOUR DISTANCE")
