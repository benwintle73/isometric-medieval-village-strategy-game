class_name Audio
extends Node
var pool: Array = []
var loops := {}
var last := {}
var music := 0.5
var sound := 0.8

func _ready() -> void:
	for i in 14: var p := AudioStreamPlayer.new(); add_child(p); pool.append(p)
	for n in ["amb_day", "amb_night", "amb_winter"]:
		var p := AudioStreamPlayer.new(); var s: AudioStreamOggVorbis = load("res://assets/audio/%s.ogg" % n)
		s.loop = true; p.stream = s; p.volume_db = -60; add_child(p); p.play(); loops[n] = p

func play(n: String, v := 1.0, pitch := 0.06, gap := 0.05, high := 1.0) -> void:
	var now := Time.get_ticks_msec() / 1000.0
	if sound <= 0 or now - last.get(n, -9.0) < gap: return
	last[n] = now
	for p in pool:
		if not p.playing:
			p.stream = load("res://assets/audio/%s.ogg" % n); p.volume_db = linear_to_db(maxf(v * sound, 0.0001)); p.pitch_scale = high * (1.0 + randf_range(-pitch, pitch)); p.play()
			return

## Real words, one speaker at a time so you can follow them. Whoever you chose may cut in on the rest.
## Each person keeps one voice, a shade higher or lower than the next person's. Returns how long it lasts, 0 if it kept quiet.
var words := {}                  # who -> line -> [starts at, bytes, seconds]
var tape: PackedByteArray
var lead: PackedByteArray
var slot := AudioStreamOggVorbis.new()
var mouth := AudioStreamPlayer.new()
var hush := 0.0
## The full recordings, unless this is a phone, which gets the same lines in a smaller file. On the web they arrive while you read.
func fetch(small: bool) -> void:
	add_child(mouth)
	var f := "voices_%s.bin" % ("small" if small else "full")
	if not OS.has_feature("web"):
		for n in [f, "voices_full.bin"]: if words.is_empty() and FileAccess.file_exists("res://voices/" + n): _hear(FileAccess.get_file_as_bytes("res://voices/" + n))
		return
	# the browser fetches it, not HTTPRequest: that one unpacks a file the browser has already unpacked, and fails
	JavaScriptBridge.eval("""window.muckVoices=null;(async()=>{for(let i=1;i<5;i++){try{const r=await fetch('%s?v=%d');if(r.ok){window.muckVoices=await r.arrayBuffer();return}}catch(e){}await new Promise(f=>setTimeout(f,3000*i))}console.error('The voices did not arrive')})()""" % [f, VOICES], true)
	while words.is_empty():
		await get_tree().create_timer(0.5).timeout
		if JavaScriptBridge.eval("!!window.muckVoices", true):
			var got := JavaScriptBridge.js_buffer_to_packed_byte_array(JavaScriptBridge.get_interface("window").muckVoices); JavaScriptBridge.eval("window.muckVoices=null", true); _hear(got); return
var cast := 6            # how many men, and as many women
var reel := 0            # where in the tape the sound starts
const VOICES := 16       # add one when the recordings change, so nobody keeps the old ones
func _hear(b: PackedByteArray) -> void:
	if b.size() < 8: return
	var n := b.decode_u32(0); var head: Dictionary = JSON.parse_string(b.slice(4, 4 + n).get_string_from_utf8())
	tape = b; reel = 4 + n; lead = b.slice(reel, reel + int(head.lead))      # not a copy of it: that is another 40 MB on a phone
	words = head.say; for w in words: for l in words[w]: Sim.spoken[l] = true
	cast = words.keys().filter(func(k): return k.begins_with("man")).size()
func who(id: int, girl: bool, kid: bool) -> String: return ("kid%d" % int(girl)) if kid else (("girl%d" if girl else "man%d") % ((id / 2) % cast))
func voice(id: int, girl: bool, kid: bool, tx: String, v := 1.0, first := false) -> float:
	var me := who(id, girl, kid)
	if sound <= 0 or v < 0.06 or not words.has(me) or not words[me].has(tx): return 0.0
	if mouth.playing and not first: return 0.0
	var q: Array = words[me][tx]; mouth.stop(); mouth.stream = null
	# browsers never let go of a sound once handed over, so every line goes into the same slot
	slot.packet_sequence = AudioStreamOggVorbis.load_from_buffer(lead + tape.slice(reel + int(q[0]), reel + int(q[0]) + int(q[1]))).packet_sequence
	if OS.has_feature("web"): AudioServer.register_stream_as_sample(slot)
	mouth.stream = slot
	mouth.volume_db = linear_to_db(v * sound * 1.15); mouth.pitch_scale = 1.0 + float((id * 37) % 9 - 4) * 0.011; mouth.play()
	return q[2] / mouth.pitch_scale

const TUNES := {-2: "music_cave", -1: "music_nile", 1: "music_wigs", 2: "music_soot", 3: "music_glass", 4: "music_future"}      # thatch keeps the lute
func _tune(n: String) -> void:
	if loops.has(n): return
	var p := AudioStreamPlayer.new(); var s: AudioStreamOggVorbis = load("res://assets/audio/%s.ogg" % n); s.loop = true; p.stream = s; p.volume_db = -60; add_child(p); p.play(); loops[n] = p
func rain(dt: float, k: float) -> void:
	if k > 0.0: _tune("amb_rain")
	if loops.has("amb_rain"): _to("amb_rain", k, dt, 0.42 * sound)
## A water wheel, if you are standing next to one
func wheel(dt: float, k: float) -> void:
	if k > 0.0: _tune("amb_mill")
	if loops.has("amb_mill"): _to("amb_mill", k, dt, 0.55 * sound)
## The wind of a twister, and a building on fire
func weather(dt: float, wind: float, fire: float) -> void:
	for q in [["amb_wind", wind, 0.85], ["amb_fire", fire, 0.8]]:
		if q[1] > 0.0: _tune(q[0])
		if loops.has(q[0]): _to(q[0], q[1], dt, q[2] * sound)
func mood(dt: float, night: float, winter: bool, era := 0) -> void:
	hush = move_toward(hush, 1.0 if mouth.playing else 0.0, dt * 3.0); var music := music * (1.0 - 0.55 * hush)
	_to("amb_day", 0.0 if winter else 1.0 - night, dt, 0.5 * sound); _to("amb_night", 0.0 if winter else night, dt, 0.5 * sound); _to("amb_winter", 1.0 if winter else 0.0, dt, 0.5 * sound)
	var now: String = TUNES.get(era, "music_winter" if winter else "music_day"); _tune(now)
	for n in loops: if n.begins_with("music"): _to(n, 1.0 if n == now else 0.0, dt, 0.55 * music)
func _to(n: String, on: float, dt: float, v: float) -> void:
	var p: AudioStreamPlayer = loops[n]
	p.volume_db = linear_to_db(maxf(0.0005, move_toward(db_to_linear(p.volume_db), on * v, dt * 0.5)))
