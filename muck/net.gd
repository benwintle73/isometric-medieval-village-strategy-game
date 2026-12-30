class_name Net
extends Node
## Gets Havoc Mode from one player to another. There are three ways, and nothing else in the game can tell which it is:
##   here   the server is in this very program, and everybody else is a computer
##   relay  the server is on the telephone of whoever made the game. Messages go by way of Supabase Realtime, which only passes them on
##   house  a server of its own, somewhere that never goes to sleep: server.gd. Used whenever there is an address for one
signal lobby_changed
signal began
signal trouble(text: String, fatal: bool)
const MINE := "user://havoc.cfg"
const SAVE := "user://havoc.save"
const HOUSE := ""                # wss://... of a server.gd, if there ever is one
const HUB := "wss://ngeoopvrasxognyckrux.supabase.co/realtime/v1/websocket?vsn=1.0.0&apikey="
const PIPE := "realtime:vh1-"
var name_ := ""
var place_ := ""
var key := ""
var last := {}                   # the game this device was in: {code, how}
var how := ""
var code := ""
var room: Room                   # only on the device that is being the server
var mirror: Mirror
var lobby := {}
var sock: WebSocketPeer
var up := false                  # through to the relay, or the house
var topics := {}                 # which of the relay's pipes are open: topic: true once it says so
var pens := {}                   # on the host. topic: key of whoever is on the other end
var ref := 0
var beat := 0.0
var ping := 0.0
var quiet := 0.0                 # since the last word from the server
var knock := 0.0
var knocks := 0
var hearing := {}                # key: seconds since they last said anything
var waiting := {}                # question number: who wants to know
var asked := 0
var found: Array = []            # games that somebody has left the door open to
var want := {}                   # what to do as soon as we are through
var url := ""
var house := HOUSE

func _ready() -> void:
	var c := ConfigFile.new()
	if c.load(MINE) == OK: name_ = c.get_value("me", "name", ""); place_ = c.get_value("me", "place", ""); key = c.get_value("me", "key", ""); last = c.get_value("me", "last", {})
	if key.length() < 20: key = Crypto.new().generate_random_bytes(18).hex_encode(); keep()
	url = OS.get_environment("HAVOC_HUB") if OS.has_environment("HAVOC_HUB") else HUB + Cloud.KEY
	if OS.has_environment("HAVOC_HOUSE"): house = OS.get_environment("HAVOC_HOUSE")
	if OS.has_feature("web"):
		var u = JavaScriptBridge.eval("window.havocHub || ''", true); if u: url = str(u)
		u = JavaScriptBridge.eval("window.havocHouse || ''", true); if u: house = str(u)
func keep() -> void: var c := ConfigFile.new(); c.set_value("me", "name", name_); c.set_value("me", "place", place_); c.set_value("me", "key", key); c.set_value("me", "last", last); c.save(MINE)
func me() -> Dictionary: return {"v": Wire.V, "name": name_, "place": place_, "key": key}
func hosting() -> bool: return room != null
func pen_of(k: String) -> String: return k.sha256_text().left(16)      # which pipe is theirs. Says nothing about the key

# ------------------------------------------------------------------ in and out

func leave(for_good := false) -> void:
	if room == null and up and code != "": _say({"c": "leave"} if for_good else {"c": "bye"})
	if room: _keep_room(room.save()); room.close(); room = null
	if for_good: last = {}; keep()
	if sock: sock.poll(); sock.close(); sock = null
	if mirror: mirror.bodies.s = null; mirror.send = Callable()
	how = ""; code = ""; mirror = null; lobby = {}; up = false; topics.clear(); pens.clear(); hearing.clear(); waiting.clear(); want = {}; quiet = 0.0; knocks = 0
func _fresh_mirror() -> void: mirror = Mirror.new(); mirror.send = question
## Against the computers, on this device alone
func solo(d: Dictionary) -> void:
	leave(); how = "here"; room = Room.new(d); room.rate = 0.2; _host(); room.start(); last = {"code": room.code, "how": "here"}; keep()
func make(d: Dictionary) -> void:
	leave()
	if house != "": how = "house"; want = {"c": "make", "opts": d}; _dial(house); return
	how = "relay"; room = Room.new(d); room.rate = 0.4; _host(); last = {"code": room.code, "how": "relay", "host": true}; keep(); _dial(url)
func _host() -> void: code = room.code; room.spare = _keep_room; _fresh_mirror(); room.join(me(), _heard)
func join(c: String) -> void:
	leave(); code = c.strip_edges().to_upper(); how = "house" if house != "" else "relay"; want = {"c": "join", "code": code}; _fresh_mirror(); _dial(house if house != "" else url)
## Somebody else's open game, or else one of our own with the door open
func look() -> void:
	leave(); how = "house" if house != "" else "relay"; found = []; want = {"c": "look"}; knock = 0.0; _dial(house if house != "" else url)
func resumable() -> bool: return last.size() > 0 and (not last.get("how", "") in ["here"] and not last.get("host", false) or FileAccess.file_exists(SAVE))
func resume() -> void:
	var l := last.duplicate()
	if l.get("how", "") == "here" or l.get("host", false):
		leave(); room = Room.load_(FileAccess.get_file_as_bytes(SAVE))
		if room == null: last = {}; keep(); trouble.emit("That game has gone off.", true); return
		how = l.how; room.rate = 0.2 if how == "here" else 0.4; _host(); last = l
		if how == "relay": _dial(url)
	else: join(l.get("code", ""))
func rest() -> void: if room: _keep_room(room.save())
func _keep_room(b: PackedByteArray) -> void:
	if b.is_empty(): return
	var f := FileAccess.open(SAVE + ".new", FileAccess.WRITE); if f == null: return
	f.store_buffer(b); var fine := f.get_error() == OK; f.close(); if fine: DirAccess.rename_absolute(SAVE + ".new", SAVE)

# ------------------------------------------------------------------ talking to the server, wherever it is

func question(d: Dictionary, then := Callable()) -> void:
	asked += 1; if then.is_valid(): waiting[asked] = then
	_say({"c": "do", "d": d, "q": asked})
func opts(d: Dictionary) -> void: d["c"] = "opts"; _say(d)
func start() -> void: _say({"c": "start"})
func _say(d: Dictionary) -> void:
	if room: room.hear(key, d)
	elif how == "house": _raw(Wire.seal(d))
	elif how == "relay": _shout(PIPE + code + "-" + pen_of(key), d)
## A word from the server
func _heard(d: Dictionary) -> void:
	quiet = 0.0
	match d.get("c", ""):
		"lobby": lobby = d; code = d.code; lobby_changed.emit(); if room == null and last.get("code", "") != code: last = {"code": code, "how": how}; keep()
		"w":
			if mirror == null: return
			var first := mirror.last_n == 0
			if not mirror.take(d.w): _say({"c": "again"})
			elif first and mirror.units.size() + mirror.sites.size() > 0: began.emit()
		"a": if waiting.has(d.q): var f: Callable = waiting[d.q]; waiting.erase(d.q); if f.is_valid(): f.call(d)
		"no": trouble.emit(d.text, d.get("fatal", false))
		"rooms": found = d.l; lobby_changed.emit()

func _process(dt: float) -> void:
	dt = minf(dt, 0.25)
	if room:
		room.tick(dt)
		for k in hearing.keys(): hearing[k] += dt; if hearing[k] > 14.0: hearing.erase(k); room.drop(k)
	if sock == null: return
	sock.poll(); var st := sock.get_ready_state()
	if st == WebSocketPeer.STATE_OPEN:
		if not up: up = true; beat = 0.0; knock = 0.0; _through()
		while sock and sock.get_ready_state() == WebSocketPeer.STATE_OPEN and sock.get_available_packet_count():
			var b := sock.get_packet()
			if how == "house": _heard(Wire.unseal(b))
			else: _relay(b)
		if sock == null: return
		beat += dt; ping += dt; quiet += dt; knock -= dt
		if how == "relay" and beat > 20.0: beat = 0.0; _phx("phoenix", "heartbeat", {})
		if ping > 4.0: ping = 0.0; if room == null and want.get("c", "") != "look" and (lobby.size() or how == "house"): _say({"c": "ping"})
		if room == null and how == "relay": _seek()
		if room == null and code != "" and quiet > 9.0 and lobby.size() and how == "relay" and knock <= 0:
			knock = 5.0
			if topics.get(PIPE + code, false): _hello()
			else: _open(PIPE + code)
	elif st == WebSocketPeer.STATE_CLOSED:
		var was := up; up = false; topics.clear(); knock -= dt; quiet += dt
		if knock > 0: return
		knocks += 1; knock = minf(2.0 * knocks, 12.0)
		if knocks == 3 or knocks == 1 and not was and room == null: trouble.emit("Cannot get through. Is the internet on?", false)
		_dial(house if how == "house" else url)
func _dial(to: String) -> void: sock = WebSocketPeer.new(); sock.inbound_buffer_size = 1 << 21; sock.outbound_buffer_size = 1 << 21; sock.max_queued_packets = 4096; up = false; topics.clear(); if sock.connect_to_url(to) != OK: trouble.emit("Cannot get through. Is the internet on?", false)
func _raw(b: PackedByteArray) -> void: if sock and sock.get_ready_state() == WebSocketPeer.STATE_OPEN: sock.send(b, WebSocketPeer.WRITE_MODE_BINARY)
func _through() -> void:
	knocks = 0
	if how == "house":
		var d := want.duplicate(); if code != "": d = {"c": "join", "code": code}
		d.merge(me()); if mirror == null and d.c != "look": _fresh_mirror()
		_raw(Wire.seal(d)); return
	if room: _open(PIPE + code); for t in pens: _open(t)
	if room and room.open: _open(PIPE + "lobby")
	elif want.get("c", "") == "look": _open(PIPE + "lobby")
	elif code != "" and room == null: _open(PIPE + code); _open(PIPE + code + "-" + pen_of(key))

# ------------------------------------------------------------------ the relay. It speaks Phoenix, and only repeats what it is told

func _phx(topic: String, ev: String, p: Dictionary) -> void:
	ref += 1; if sock and sock.get_ready_state() == WebSocketPeer.STATE_OPEN: sock.send_text(JSON.stringify({"topic": topic, "event": ev, "payload": p, "ref": str(ref), "join_ref": topic}))
func _open(t: String) -> void: if not topics.has(t): topics[t] = false; _phx(t, "phx_join", {"config": {"broadcast": {"ack": false, "self": false}, "presence": {"key": ""}, "private": false}})
func _shut(t: String) -> void: if topics.erase(t): _phx(t, "phx_leave", {})
func _shout(t: String, d: Dictionary) -> void: _phx(t, "broadcast", {"type": "broadcast", "event": "m", "payload": {"b": Marshalls.raw_to_base64(Wire.seal(d)), "h": room != null}})
func _relay(b: PackedByteArray) -> void:
	var m = JSON.parse_string(b.get_string_from_utf8()); if not m is Dictionary: return
	var t := str(m.get("topic", "")); var p = m.get("payload")
	match m.get("event", ""):
		"phx_reply": if topics.has(t) and p is Dictionary and p.get("status", "") == "ok" and not topics[t]: topics[t] = true; _opened(t)
		"phx_error", "phx_close": topics.erase(t); if room and (t == PIPE + code or pens.has(t)): _open(t)
		"broadcast":
			if not p is Dictionary or not p.get("payload") is Dictionary or not p.payload.get("b") is String: return
			var d := Wire.unseal(Marshalls.base64_to_raw(p.payload.b)); if d.is_empty() or not d.get("c") is String: return
			if room:
				if not p.payload.get("h", false): _from_player(t, d)
			elif t == PIPE + "lobby":
				if d.c == "room" and d.get("r") is Dictionary and d.r.get("v", 0) == Wire.V: found = found.filter(func(r): return r.code != d.r.code) + [d.r]
			elif p.payload.get("h", false): _heard(d)
func _opened(t: String) -> void:
	if room: return
	if want.get("c", "") == "look": _shout(PIPE + "lobby", {"c": "who"}); knock = 2.5
	elif topics.get(PIPE + code, false) and topics.get(PIPE + code + "-" + pen_of(key), false): _hello()
func _hello() -> void: _shout(PIPE + code, {"c": "knock", "pen": pen_of(key)}); knock = 3.0; if topics.get(PIPE + code + "-" + pen_of(key), false): var d := me(); d["c"] = "hello"; _shout(PIPE + code + "-" + pen_of(key), d)
## Looking for a game, or waiting on the step
func _seek() -> void:
	if knock > 0: return
	if want.get("c", "") == "look":
		if not topics.get(PIPE + "lobby", false): return
		var l := found.filter(func(r): return r.free > 0); l.sort_custom(func(a, b): return a.n * (1 if not a.on else 0) > b.n * (1 if not b.on else 0)); want = {}
		if l.size(): join(l[0].code)
		else: make({"open": true, "seats": 4, "mode": "conquest", "fill": true})
	elif lobby.is_empty() and code != "" and topics.get(PIPE + code, false):
		knocks += 1; if knocks > 4: knocks = 0; trouble.emit("Nobody answers at %s. Check the code, and that whoever made the game still has it open." % code, true); return
		_hello()
	elif lobby.size() and topics.has(PIPE + code) and quiet < 3.0: _shut(PIPE + code)      # in, so no need to stand on the step
func _from_player(t: String, d: Dictionary) -> void:
	if t == PIPE + "lobby": if d.c == "who" and room.open and room.info().free > 0: _shout(t, {"c": "room", "r": room.info()})
	if t == PIPE + code:
		if d.c == "knock" and d.get("pen") is String and d.pen.length() == 16 and d.pen.is_valid_hex_number() and pens.size() < 40: var q := PIPE + code + "-" + str(d.pen); if not pens.has(q): pens[q] = ""
		if d.c == "knock" and pens.has(PIPE + code + "-" + str(d.get("pen", ""))): _open(PIPE + code + "-" + str(d.pen))
		return
	if not pens.has(t): return
	if d.c == "hello":
		var k := Room.clean(d.get("key", ""), 64, ""); if pen_of(k) != t.get_slice("-", t.get_slice_count("-") - 1): return
		var out := func(x: Dictionary) -> void: _shout(t, x)
		var e := room.join(d, out); if e != "": out.call({"c": "no", "text": e, "fatal": true}); return
		pens[t] = k; hearing[k] = 0.0; return
	var k: String = pens[t]; if k == "": return
	if not hearing.has(k): return      # given up on. They will say hello again when they notice
	hearing[k] = 0.0
	if d.c == "bye": hearing.erase(k); room.drop(k); return
	room.hear(k, d); if d.c == "leave": hearing.erase(k)
func _notification(what: int) -> void: if what == NOTIFICATION_PREDELETE and room: room.close()
