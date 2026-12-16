extends Sprite3D

const REST = 8
var meter = Sprite3D.new()

func _init():
	texture = preload("res://art/dj.png")
	hframes = 8
	vframes = 3
	pixel_size = 0.0205
	position = Vector3(16,1.78,9.91)
	texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
	alpha_cut = SpriteBase3D.ALPHA_CUT_DISCARD
	shaded = false
	cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	meter.texture = preload("res://art/dj_meter.png")
	meter.hframes = 9
	meter.pixel_size = pixel_size
	meter.position = Vector3(0,-1.31,0.16)
	meter.texture_filter = texture_filter
	meter.shaded = false
	meter.cast_shadow = cast_shadow
	add_child(meter)

func sync(audio):
	var next = REST
	if audio.run_music.playing and not audio.run_music.stream_paused:
		next = int(audio.beats()*4.0)%8
	if meter.frame!=next:
		meter.frame = next
	if frame!=next:
		frame = next
