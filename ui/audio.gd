class_name Audio
extends Node
var pool: Array = []
var amb := {}
var tracks := {}
var last := {}
var vol := {"music": 0.55, "sound": 0.8}
var track_now := ""

func _ready() -> void:
	for i in 14:
		var p := AudioStreamPlayer.new()
		add_child(p)
		pool.append(p)
	for n in ["amb_day", "amb_night", "amb_winter", "amb_rain", "music_day", "music_winter"]:
		var p := AudioStreamPlayer.new()
		var s: AudioStreamOggVorbis = load("res://assets/audio/%s.ogg" % n)
		s.loop = true
		p.stream = s
		p.volume_db = -60
		add_child(p)
		p.play()
		(amb if n.begins_with("amb") else tracks)[n] = p

func play(n: String, v := 1.0, pitch := 0.06, gap := 0.05) -> void:
	var now := Time.get_ticks_msec() / 1000.0
	if now - last.get(n, -9.0) < gap: return
	last[n] = now
	for p in pool:
		if not p.playing:
			p.stream = load("res://assets/audio/%s.ogg" % n)
			p.volume_db = linear_to_db(maxf(v * vol.sound, 0.0001))
			p.pitch_scale = 1.0 + randf_range(-pitch, pitch)
			p.play()
			return

func mood(dt: float, night: float, winter: bool, rain: float, danger: bool) -> void:
	var want := {"amb_day": (1 - night) * (0.0 if winter else 1.0), "amb_night": night * (0.0 if winter else 1.0), "amb_winter": 1.0 if winter else 0.0, "amb_rain": rain}
	for k in amb: _to(amb[k], want[k] * vol.sound * 0.55, dt)
	_to(tracks.music_day, (0.0 if winter or danger else 0.6) * vol.music, dt * 0.4)
	_to(tracks.music_winter, (0.6 if winter and not danger else 0.0) * vol.music, dt * 0.4)

func _to(p: AudioStreamPlayer, v: float, dt: float) -> void:
	p.volume_db = linear_to_db(maxf(0.0005, move_toward(db_to_linear(p.volume_db), v, dt * 0.6)))
