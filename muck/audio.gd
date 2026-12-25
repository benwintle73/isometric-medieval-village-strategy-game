class_name Audio
extends Node
var pool: Array = []
var loops := {}
var last := {}
var music := 0.5
var sound := 0.8

func _ready() -> void:
	_load_words()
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

## Real words, one speaker at a time so you can follow them. Whoever you chose may cut in on the rest.
## Each person keeps one voice, a shade higher or lower than the next person's. Returns how long it lasts, 0 if it kept quiet.
var words := {}
var blob: PackedByteArray
var mouth := AudioStreamPlayer.new()
var rank := 0
var hush := 0.0
func _load_words() -> void:
	add_child(mouth)
	var b := FileAccess.get_file_as_bytes("res://assets/mesh/voices.bin")
	if b.size() < 8: return
	var n := b.decode_u32(0); words = JSON.parse_string(b.slice(4, 4 + n).get_string_from_utf8()); blob = b.slice(4 + n)
func voice(id: int, girl: bool, kid: bool, tx: String, v := 1.0, first := false) -> float:
	var who := ("kid%d" % (id % 2)) if kid else (("girl%d" if girl else "man%d") % ((id / 2) % 3))
	if sound <= 0 or v < 0.06 or not words.has(who) or not words[who].has(tx): return 0.0
	if mouth.playing and not (first and (rank == 0 or mouth.get_playback_position() > 0.35)): return 0.0
	var q: Array = words[who][tx]; mouth.stop()
	mouth.stream = AudioStreamOggVorbis.load_from_buffer(blob.slice(int(q[0]), int(q[0]) + int(q[1])))
	mouth.volume_db = linear_to_db(v * sound * 1.15); mouth.pitch_scale = 1.0 + float((id * 37) % 9 - 4) * 0.011; rank = 1 if first else 0; mouth.play()
	return mouth.stream.get_length() / mouth.pitch_scale

func mood(dt: float, night: float, winter: bool) -> void:
	hush = move_toward(hush, 1.0 if mouth.playing else 0.0, dt * 3.0); var music := music * (1.0 - 0.55 * hush)
	_to("amb_day", 0.0 if winter else 1.0 - night, dt, 0.5 * sound); _to("amb_night", 0.0 if winter else night, dt, 0.5 * sound); _to("amb_winter", 1.0 if winter else 0.0, dt, 0.5 * sound)
	_to("music_day", 0.0 if winter else 1.0, dt, 0.55 * music); _to("music_winter", 1.0 if winter else 0.0, dt, 0.55 * music)
func _to(n: String, on: float, dt: float, v: float) -> void:
	var p: AudioStreamPlayer = loops[n]
	p.volume_db = linear_to_db(maxf(0.0005, move_toward(db_to_linear(p.volume_db), on * v, dt * 0.5)))
