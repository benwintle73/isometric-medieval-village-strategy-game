extends SceneTree
## A server for Havoc Mode with no picture and no sound. Nobody's telephone has to stay awake for it, and nobody can cheat it.
##   godot --headless --path . -s server.gd -- [port] [folder for the games]
## Put something that does https in front of it, and its address in Net.HOUSE. See server/Dockerfile.
const MOST := 40                 # games at once
const SLOW := 0.05
var tcp := TCPServer.new()
var peers: Array = []            # {ws, key, room, t}
var rooms := {}
var folder := "user://rooms"
var last := 0
var stats := 0.0

func _init() -> void:
	var a := OS.get_cmdline_user_args(); var port := int(a[0]) if a.size() else int(OS.get_environment("PORT")) if OS.has_environment("PORT") else 8910
	if a.size() > 1: folder = a[1]
	DirAccess.make_dir_recursive_absolute(folder); Engine.max_fps = 30
	for f in DirAccess.get_files_at(folder):
		if not f.ends_with(".room"): continue
		var p := folder + "/" + f; if Time.get_unix_time_from_system() - FileAccess.get_modified_time(p) > 14 * 86400: DirAccess.remove_absolute(p); continue      # nobody has been back for a fortnight
		var r := Room.load_(FileAccess.get_file_as_bytes(p)); if r: _keep(r)
	if tcp.listen(port) != OK: print("Something else is using port %d" % port); quit(1); return
	print("Havoc on port %d, %d games kept" % [port, rooms.size()]); last = Time.get_ticks_usec()
func _keep(r: Room) -> void:
	rooms[r.code] = r; r.rate = 0.25; var p := folder + "/" + r.code + ".room"
	r.spare = func(b: PackedByteArray) -> void:
		var f := FileAccess.open(p + ".new", FileAccess.WRITE); if f == null: return
		f.store_buffer(b); f.close(); DirAccess.rename_absolute(p + ".new", p)
func _process(_d: float) -> bool:
	var now := Time.get_ticks_usec(); var dt := minf((now - last) / 1e6, 0.25); last = now
	while tcp.is_connection_available():
		var c := tcp.take_connection(); if peers.size() > 400: c.disconnect_from_host(); continue
		var ws := WebSocketPeer.new(); ws.inbound_buffer_size = 1 << 16; ws.outbound_buffer_size = 1 << 20; ws.accept_stream(c); peers.append({"ws": ws, "key": "", "room": null, "t": 0.0, "n": 0, "s": 0.0})
	for p in peers.duplicate():
		p.ws.poll(); p.t += dt; p.s += dt; if p.s > 1.0: p.s = 0.0; p.n = 0
		while p.ws.get_ready_state() == WebSocketPeer.STATE_OPEN and p.ws.get_available_packet_count():
			var b: PackedByteArray = p.ws.get_packet(); p.n += 1; if p.n > 80 or b.size() > 20000: continue
			p.t = 0.0; _hear(p, Wire.unseal(b, 60000))
		if p.t > 25.0: p.ws.close()
		if p.ws.get_ready_state() == WebSocketPeer.STATE_CLOSED or p.t > 30.0:
			peers.erase(p); if p.room and not peers.any(func(q): return q.key == p.key and q.room == p.room): p.room.drop(p.key)
	for r in rooms.values():
		r.tick(dt)
		if r.live() == 0 and r.idle > (120.0 if r.realm == null else 1800.0): if r.realm and r.spare.is_valid(): r.spare.call(r.save())
		if r.live() == 0 and r.idle > (120.0 if r.realm == null else 1800.0): rooms.erase(r.code); r.close()
	return false
func _out(p: Dictionary, d: Dictionary) -> void: if p.ws.get_ready_state() == WebSocketPeer.STATE_OPEN: p.ws.send(Wire.seal(d), WebSocketPeer.WRITE_MODE_BINARY)
func _no(p: Dictionary, tx: String) -> void: _out(p, {"c": "no", "text": tx, "fatal": true})
func _hear(p: Dictionary, d: Dictionary) -> void:
	if not d.get("c") is String: return
	if d.c in ["make", "join", "look"]:
		if p.room: return
		if d.get("v", 0) != Wire.V: _no(p, "That is a different version of the game. Refresh the page"); return
		var r: Room = null
		match d.c:
			"make": r = _make(d.get("opts", {}) if d.get("opts") is Dictionary else {})
			"join":
				var c := Room.clean(d.get("code", ""), 8, "").to_upper(); r = rooms.get(c)
				if r == null and c.length() == 5 and c.is_valid_identifier() and FileAccess.file_exists(folder + "/" + c + ".room"): r = Room.load_(FileAccess.get_file_as_bytes(folder + "/" + c + ".room")); if r: _keep(r)
				if r == null: _no(p, "There is no game called %s." % c); return
			"look":
				var l := rooms.values().filter(func(q): return q.open and q.info().free > 0 and q.live() > 0); l.sort_custom(func(a, b): return a.live() > b.live()); r = l[0] if l.size() else _make({"open": true})
		if r == null: _no(p, "The server is full. Try again in a bit"); return
		var e := r.join(d, func(x): _out(p, x)); if e != "": _no(p, e); return
		p.room = r; p.key = Room.clean(d.key, 64, ""); return
	if p.room == null: return
	if d.c == "bye": p.room.drop(p.key); p.room = null; return
	p.room.hear(p.key, d); if d.c == "leave": p.room = null
func _make(o: Dictionary) -> Room:
	if rooms.size() >= MOST: return null
	var r := Room.new(o); while rooms.has(r.code): r.code = Room.make_code()
	_keep(r); return r
