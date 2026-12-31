extends RefCounted

const Difficulty = preload("res://scripts/core/difficulty.gd")
const SECTIONS = ["record","record_normal","record_hard"]
const DEFAULT_NAME = "Player 1"
const NAME_LIMIT = 16
const JACKETS = [Color("755694"),Color("dc3767"),Color("178890"),Color("3665cb"),Color("e88726"),Color("b8bfd6")]
const LIGHTS = [Color("35fbff"),Color("ff4b99"),Color("ffe168"),Color("94ff49"),Color("b693ff"),Color("fffafa")]
var path = "user://club.cfg"
var cfg = ConfigFile.new()
var difficulty = 0
var active = 0
var jacket = 0
var light = 0

func _init():
	if "--smoke" in OS.get_cmdline_user_args():
		path = "user://smoke.cfg"
	if cfg.load(path)==OK:
		load_profile(clampi(cfg.get_value("profiles","active",0),0,profile_count()-1))

func profile_count():
	return maxi(1,cfg.get_value("profiles","count",1))

func profile_name(id):
	return cfg.get_value("player_%d" % id,"name",DEFAULT_NAME)

func colors(id):
	var section = "player_%d" % id
	return Vector2i(clampi(cfg.get_value(section,"jacket",0),0,JACKETS.size()-1),
		clampi(cfg.get_value(section,"light",0),0,LIGHTS.size()-1))

# Profile zero owns the original sections so older club.cfg files work in place.
func record_section(id,level):
	return SECTIONS[level] if id==0 else "player_%d_%s" % [id,SECTIONS[level]]

func difficulty_section(id):
	return "settings" if id==0 else "player_%d" % id

func profile_difficulty(id):
	return clampi(cfg.get_value(difficulty_section(id),"difficulty",0),0,Difficulty.NAMES.size()-1)

func load_profile(id):
	active = id
	var skin = colors(id)
	jacket = skin.x
	light = skin.y
	difficulty = profile_difficulty(id)

func save_profile(id,player_name,skin):
	var clean = player_name.strip_edges()
	if clean.is_empty() or clean.length()>NAME_LIMIT:
		return "ENTER A NAME / 1-16 CHARACTERS"
	for i in profile_count():
		if i!=id and profile_name(i).nocasecmp_to(clean)==0:
			return "NAME ALREADY TAKEN"
	if id<0 or id>profile_count():
		return "INVALID PROFILE"
	var previous = cfg.encode_to_text()
	var section = "player_%d" % id
	cfg.set_value(section,"name",clean)
	cfg.set_value(section,"jacket",skin.x)
	cfg.set_value(section,"light",skin.y)
	cfg.set_value("profiles","count",maxi(id+1,profile_count()))
	cfg.set_value("profiles","active",id)
	if not flush():
		cfg.clear()
		cfg.parse(previous)
		return "COULD NOT SAVE PROFILE"
	load_profile(id)
	return ""

func choose(level):
	difficulty = level
	cfg.set_value(difficulty_section(active),"difficulty",level)
	flush()

func stat(level,key,id=-1):
	return cfg.get_value(record_section(active if id<0 else id,level),key,0)

func record(bank,round_no):
	var section = record_section(active,difficulty)
	cfg.set_value(section,"score",maxi(stat(difficulty,"score"),bank.score))
	cfg.set_value(section,"wave",maxi(stat(difficulty,"wave"),round_no))
	cfg.set_value(section,"kills",stat(difficulty,"kills")+bank.kills)
	cfg.set_value(section,"runs",stat(difficulty,"runs")+1)
	flush()

func flush():
	var temporary = path+".tmp"
	if cfg.save(temporary)!=OK or DirAccess.rename_absolute(temporary,path)!=OK:
		push_warning("Could not save settings or records")
		return false
	return true
