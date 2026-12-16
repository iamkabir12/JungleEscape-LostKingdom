extends Node
var effects := {}
var player: AudioStreamPlayer
var music: AudioStreamPlayer
var ambient: AudioStreamPlayer
var sound_on := true
var music_on := true

func _ready():
	player = AudioStreamPlayer.new()
	add_child(player)
	for key in ["coin","jump","slide","hit","tap","step","power","growl"]:
		effects[key] = load("res://assets/audio/" + key + ".wav")
	music = AudioStreamPlayer.new()
	add_child(music)
	music.stream = loop_stream("music")
	music.volume_db = -16
	ambient = AudioStreamPlayer.new()
	add_child(ambient)
	ambient.stream = loop_stream("ambient")
	ambient.volume_db = -32 if sound_on else -80
	ambient.play()
	if music_on:
		music.play()

func loop_stream(key: String) -> AudioStreamWAV:
	var stream: AudioStreamWAV = load("res://assets/audio/" + key + ".wav").duplicate()
	stream.loop_mode = AudioStreamWAV.LOOP_FORWARD
	stream.loop_end = stream.data.size()/2
	return stream

func play_fx(key: String):
	if sound_on and effects.has(key):
		player.stream = effects[key]
		player.play()

func configure(s: bool, m: bool):
	sound_on = s
	music_on = m
	if music:
		if m and not music.playing:
			music.play()
		elif not m:
			music.stop()
	if ambient:
		ambient.volume_db = -32 if s else -80
