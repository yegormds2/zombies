extends RefCounted

# Marshal uses the boss slot with phase-specific stats in matrix.gd.
const MARSHAL = preload("res://art/enemies/marshal.png")
const CLUBGOER = 0
const RUNNER = 1
const BOUNCER = 2
const MAGE = 3
const SPIDER = 4
const FAN = 5
const DEAD_AIR = 6
const DRAGON = 7
const BLASTER = 8
const SABER = 9
const HOUND = 10
const OCTOPUS = 11

const TYPES = {
	CLUBGOER: {
		"hp": 66, "cooldown": 1.18, "damage": 18, "height": 1.9, "radius": 0.36, "speed": 1.62,
		"textures": [preload("res://art/enemies/clubgoer.png")],
	},
	RUNNER: {
		"hp": 47, "cooldown": 0.83, "damage": 13, "height": 1.78, "radius": 0.32, "speed": 3.38,
		"textures": [preload("res://art/enemies/runner.png")],
	},
	BOUNCER: {
		"hp": 197, "cooldown": 1.52, "damage": 33, "height": 2.22, "radius": 0.51, "speed": 1.1,
		"textures": [preload("res://art/enemies/bouncer.png")],
	},
	MAGE: {
		"hp": 92, "cooldown": 1.3, "damage": 14, "height": 2.08, "radius": 0.39, "speed": 1.56,
		"textures": [preload("res://art/enemies/mage.png")],
	},
	SPIDER: {
		"hp": 32, "cooldown": 1.32, "damage": 9, "height": 0.67, "radius": 0.55, "speed": 3.15,
		"textures": [preload("res://art/enemies/spider.png")],
	},
	FAN: {
		"hp": 44, "cooldown": 0, "damage": 0, "height": 1.86, "radius": 0.4, "speed": 2.16,
		"textures": [preload("res://art/enemies/fan.png")],
	},
	DEAD_AIR: {
		"hp": 13500, "cooldown": 0, "damage": 0, "height": 3.65, "radius": 1.28, "speed": 0.0,
		"textures": [preload("res://art/enemies/dead_air.png")],
	},
	DRAGON: {
		"hp": 66, "cooldown": 0, "damage": 0, "height": 1.34, "radius": 0.52, "speed": 2.34,
		"textures": [preload("res://art/enemies/dragon0.png"),
			preload("res://art/enemies/dragon1.png"),
			preload("res://art/enemies/dragon2.png"),
			preload("res://art/enemies/dragon3.png"),
			preload("res://art/enemies/dragon4.png")],
	},
	BLASTER: {
		"hp": 54, "cooldown": 1.2, "damage": 14, "height": 1.96, "radius": 0.41, "speed": 1.53,
		"textures": [preload("res://art/enemies/blaster.png")],
	},
	SABER: {
		"hp": 74, "cooldown": 1.05, "damage": 31, "height": 2.15, "radius": 0.43, "speed": 2.10,
		"textures": [preload("res://art/enemies/saber.png")],
	},
	HOUND: {
		"hp": 34, "cooldown": 0.78, "damage": 15, "height": 1.02, "radius": 0.52, "speed": 3.54,
		"textures": [preload("res://art/enemies/hound.png")],
	},
	OCTOPUS: {
		"hp": 1800, "cooldown": 1.55, "damage": 42, "height": 4.25, "radius": 1.92, "speed": 1.42,
		"textures": [preload("res://art/enemies/octopus.png")],
	},
}
