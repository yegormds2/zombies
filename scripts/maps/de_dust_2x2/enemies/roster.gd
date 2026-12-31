extends RefCounted

# IDs belong to this map. Role selects shared movement, sound and rewards.
const Role = preload("res://scripts/maps/club_nova/enemies/roster.gd")
const MUMIYA = 0
const TERRORIST = 1
const STEROIDOS = 2
const SCORPION = 3
const DESERT_MAGE = 4
const WARDEN = 6
const DRONE = 7

const TYPES = {
	MUMIYA: {
		"name":"MUMIYA", "debut":1, "role":Role.CLUBGOER,
		"hp":66, "cooldown":1.18, "damage":18, "height":1.9, "radius":0.36, "speed":1.62,
		"textures":[preload("res://art/enemies/de_dust_2x2/mumiya.png")]
	},
	TERRORIST: {
		"name":"TERRORIST", "debut":2, "role":Role.RUNNER,
		"hp":47, "cooldown":0.83, "damage":13, "height":1.78, "radius":0.32, "speed":3.38,
		"textures":[preload("res://art/enemies/de_dust_2x2/terrorist.png")]
	},
	STEROIDOS: {
		"name":"STEROIDOS", "debut":3, "role":Role.BOUNCER,
		"hp":197, "cooldown":1.52, "damage":33, "height":2.22, "radius":0.51, "speed":1.1,
		"textures":[preload("res://art/enemies/de_dust_2x2/steroidos.png")]
	},
	SCORPION: {
		"name":"SCORPION", "debut":5, "role":Role.SPIDER,
		"hp":32, "cooldown":1.32, "damage":9, "height":0.77, "radius":0.55, "speed":3.15,
		"width_scale":1.3, "textures":[preload("res://art/enemies/de_dust_2x2/scorpion.png")]
	},
	DESERT_MAGE: {
		"name":"DESERT MAGE", "debut":8, "role":Role.MAGE,
		"hp":92, "cooldown":1.30, "damage":14, "height":2.08, "radius":0.39, "speed":1.56,
		"textures":[preload("res://art/enemies/de_dust_2x2/desert_mage.png")]
	},
	WARDEN: {
		"name":"WARDEN", "debut":5, "role":Role.BOUNCER,
		"hp":700, "cooldown":1.52, "damage":33, "height":3.1, "radius":0.78, "speed":1.75,
		"textures":[preload("res://art/enemies/bouncer.png")]
	},
	DRONE: {
		"name":"DRONE", "debut":11, "role":Role.DRAGON,
		"hp":66, "cooldown":2.35, "damage":0, "height":1.04, "radius":0.54, "speed":2.34,
		"flight_ai":preload("res://scripts/maps/de_dust_2x2/enemies/drone.gd"),
		"textures":[preload("res://art/enemies/de_dust_2x2/drone.png")]
	}
}

# Keep the opening slot for the Warden every fifth wave. Each debut
# replaces one slot in the rotation, so earlier species stay in play.
static func pick(wave,index):
	if index==0 and wave%5==0: return WARDEN
	if wave>=TYPES[DESERT_MAGE].debut and index%10==0: return DESERT_MAGE
	if wave>=TYPES[DRONE].debut and index%10==3: return DRONE
	if wave>=TYPES[SCORPION].debut and index%5==1: return SCORPION
	if wave>=TYPES[STEROIDOS].debut and index%5==2: return STEROIDOS
	if wave>=TYPES[TERRORIST].debut and index%3==0: return TERRORIST
	return MUMIYA
