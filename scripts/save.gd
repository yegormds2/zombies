extends RefCounted

const FILE = "user://club.cfg"
var cfg = ConfigFile.new()
var best = 0
var wave = 0
var kills = 0
var runs = 0

func _init():
	if cfg.load(FILE) == OK:
		best = cfg.get_value("record","score",0)
		wave = cfg.get_value("record","wave",0)
		kills = cfg.get_value("record","kills",0)
		runs = cfg.get_value("record","runs",0)

func record(bank,round_no):
	runs += 1
	best = maxi(best,bank.score)
	wave = maxi(wave,round_no)
	kills += bank.kills
	cfg.set_value("record","score",best)
	cfg.set_value("record","wave",wave)
	cfg.set_value("record","kills",kills)
	cfg.set_value("record","runs",runs)
	flush()

func flush():
	if cfg.save(FILE) != OK:
		push_warning("Could not save settings or records")
