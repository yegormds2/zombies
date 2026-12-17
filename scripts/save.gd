extends RefCounted

const Difficulty = preload("res://scripts/difficulty.gd")
# Existing records belong to Easy.
const SECTIONS = ["record","record_normal","record_hard"]
var path = "user://club.cfg"
var cfg = ConfigFile.new()
var difficulty = 0

func _init():
	if "--smoke" in OS.get_cmdline_user_args():
		path = "user://smoke.cfg"
	if cfg.load(path) == OK:
		difficulty = clampi(cfg.get_value("settings","difficulty",0),0,Difficulty.NAMES.size()-1)

func choose(level):
	difficulty = level
	cfg.set_value("settings","difficulty",level)
	flush()

func stat(level,key):
	return cfg.get_value(SECTIONS[level],key,0)

func record(bank,round_no):
	var section = SECTIONS[difficulty]
	cfg.set_value(section,"score",maxi(stat(difficulty,"score"),bank.score))
	cfg.set_value(section,"wave",maxi(stat(difficulty,"wave"),round_no))
	cfg.set_value(section,"kills",stat(difficulty,"kills")+bank.kills)
	cfg.set_value(section,"runs",stat(difficulty,"runs")+1)
	flush()

func flush():
	if cfg.save(path) != OK:
		push_warning("Could not save settings or records")
