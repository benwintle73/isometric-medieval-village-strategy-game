class_name Audio
extends Node
var pool: Array = []
var loops := {}
var last := {}
var music := 0.5
var sound := 0.8

func _ready() -> void:
	for i in 14: var p := AudioStreamPlayer.new(); add_child(p); pool.append(p)
	for n in ["amb_day", "amb_night", "amb_winter", "music_day", "music_winter"]:
		var p := AudioStreamPlayer.new(); var s: AudioStreamOggVorbis = load("res://assets/audio/%s.ogg" % n)
		s.loop = true; p.stream = s; p.volume_db = -60; add_child(p); p.play(); loops[n] = p

func play(n: String, v := 1.0, pitch := 0.06, gap := 0.05) -> void:
	var now := Time.get_ticks_msec() / 1000.0
	if sound <= 0 or now - last.get(n, -9.0) < gap: return
	last[n] = now
	for p in pool:
		if not p.playing:
			p.stream = load("res://assets/audio/%s.ogg" % n); p.volume_db = linear_to_db(maxf(v * sound, 0.0001)); p.pitch_scale = 1.0 + randf_range(-pitch, pitch); p.play()
			return

## Nobody says words. They say roughly the shape of words. Each person keeps the same voice.
func voice(id: int, girl: bool, kid: bool, v := 1.0) -> void:
	play(("kid%d" % (id % 3)) if kid else (("girl%d" if girl else "man%d") % (id % 6)), v, 0.09, 0.25)

func mood(dt: float, night: float, winter: bool) -> void:
	_to("amb_day", 0.0 if winter else 1.0 - night, dt, 0.5 * sound); _to("amb_night", 0.0 if winter else night, dt, 0.5 * sound); _to("amb_winter", 1.0 if winter else 0.0, dt, 0.5 * sound)
	_to("music_day", 0.0 if winter else 1.0, dt, 0.55 * music); _to("music_winter", 1.0 if winter else 0.0, dt, 0.55 * music)
func _to(n: String, on: float, dt: float, v: float) -> void:
	var p: AudioStreamPlayer = loops[n]
	p.volume_db = linear_to_db(maxf(0.0005, move_toward(db_to_linear(p.volume_db), on * v, dt * 0.5)))
