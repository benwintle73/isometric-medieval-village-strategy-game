class_name Room
extends RefCounted
## One game of Havoc Mode, from the first person through the door to the last. It is the server: it holds the only real Realm there is.
## It does not know or care how messages get here. They come in through hear(), and go out through the Callable each player came with.
const LIMIT := 60                # messages from any one player in a second, before the rest are dropped
const ABC := "ABCDEFGHJKLMNPQRSTUVWXYZ23456789"
var code := ""
var open := false                # anybody may walk in
var mode := "conquest"
var seats := 4                   # villages, counting the computers'
var fill := true                 # computers take whatever seats are left
var skill := 1
var seed_ := -1
var folk: Array = []             # {name, place, key, slot, out: Callable, wire: Wire, n, heard, ready}
var realm: Realm
var rate := 0.25                 # how often everybody is told
var t := 0.0
var idle := 0.0
var second := 0.0
var spare := Callable()          # somewhere to keep it: takes PackedByteArray
var keep_t := 30.0

static func make_code(n := 5) -> String:
	var c := Crypto.new().generate_random_bytes(n); var o := ""; for b in c: o += ABC[b % ABC.length()]
	return o
static func clean(s, n: int, no: String) -> String:
	if not s is String: return no
	var o := ""; for c in (s as String).strip_edges().left(n): if c.unicode_at(0) >= 32 and not c in "[]<>{}\\": o += c
	o = o.strip_edges(); return o if o != "" else no
func _init(d := {}) -> void: code = make_code(); opts(d)
func opts(d: Dictionary) -> void:
	if realm: return
	open = bool(d.get("open", open)); fill = bool(d.get("fill", fill))
	if d.get("mode") in ["conquest", "wealth", "sandbox"]: mode = d.mode
	if d.get("seats") is int: seats = clampi(d.seats, maxi(2, folk.size()), 8)
	if d.get("skill") is int: skill = clampi(d.skill, 0, 2)
	if d.get("seed") is int: seed_ = d.seed
func by(key: String) -> Dictionary:
	for p in folk: if p.key == key: return p
	return {}
func live() -> int: return folk.filter(func(p): return p.out.is_valid()).size()
func info() -> Dictionary: return {"code": code, "mode": mode, "seats": seats, "n": folk.size(), "on": realm != null, "free": (seats - folk.size()) if realm == null else _vacant().size(), "host": folk[0].name if folk.size() else "", "v": Wire.V}
func lobby() -> Dictionary: return {"c": "lobby", "code": code, "open": open, "mode": mode, "seats": seats, "fill": fill, "skill": skill, "on": realm != null, "folk": folk.map(func(p): return {"name": p.name, "place": p.place, "here": p.out.is_valid()})}
func _tell(p: Dictionary, d: Dictionary) -> void: if p.out.is_valid(): p.out.call(d)
func _all() -> void: var l := lobby(); for i in folk.size(): l["me"] = i; _tell(folk[i], l.duplicate(true))
func _vacant() -> Array: return range(realm.who.size()).filter(func(i): return realm.who[i].ai != "") if realm else []

## Somebody at the door. The key is theirs alone: whoever has it is them, so they can always come back
func join(d: Dictionary, out: Callable) -> String:
	if d.get("v", 0) != Wire.V: return "That is a different version of the game. Refresh the page, both of you"
	var key := clean(d.get("key", ""), 64, ""); if key.length() < 12: return "What?"
	var p := by(key)
	if p.size():
		p.out = out; p.wire.start_again()
		if realm: realm.who[p.slot].on = true; realm.who[p.slot].gone = 0.0; realm.tell(p.slot, "Welcome back. We hardly touched anything.")
		_all(); return ""
	var slot := -1
	if realm:
		var v := _vacant(); if v.is_empty(): return "That game is full"
		slot = v[0]
	elif folk.size() >= seats: return "That game is full"
	p = {"name": clean(d.get("name"), 16, "Somebody"), "place": clean(d.get("place"), 18, ""), "key": key, "slot": slot, "out": out, "wire": Wire.new(), "n": 0}; folk.append(p)
	if realm: var w: Dictionary = realm.who[slot]; w.name = p.name; w.ai = ""; w.on = true; w.gone = 0.0; w.grudge = {}; realm.shout("%s has turned up, and is in charge of %s now." % [p.name, w.place])
	_all(); return ""
func drop(key: String, for_good := false) -> void:
	var p := by(key); if p.is_empty(): return
	p.out = Callable()
	if realm == null: folk.erase(p)
	else:
		realm.who[p.slot].on = false; realm.who[p.slot].gone = 0.0 if not for_good else 999.0
		if for_good: realm.who[p.slot].ai = Rival.ORDER[p.slot % 4]; realm.shout("%s has gone home. Somebody else is looking after %s." % [p.name, realm.town(p.slot)]); folk.erase(p)
	_all()
func start() -> String:
	if realm: return "It has started"
	var n := seats if fill else folk.size(); if n < 2: return "There has to be somebody to annoy. Wait for a friend, or let the computers in"
	var l: Array = folk.map(func(p): return {"name": p.name, "place": p.place}); var sd := seed_ if seed_ >= 0 else randi() % 90000
	var used := folk.map(func(p): return p.place)
	for i in n - l.size():
		var q := Rival.recruit(i, sd, skill); var k := i; while Realm.PLACES[(sd + k * 5) % 12] in used: k += 1
		q["place"] = Realm.PLACES[(sd + k * 5) % 12]; used.append(q.place); l.append(q)
	for q in l:
		if q.place != "": continue
		var k := 0; while Realm.PLACES[(sd + k * 7) % 12] in used: k += 1
		q.place = Realm.PLACES[(sd + k * 7) % 12]; used.append(q.place)
	for i in folk.size(): folk[i].slot = i
	realm = Realm.new(); realm.begin(l, mode, sd); _all(); return ""
## One message from one player. Whatever it says, the worst it can do is be told no
func hear(key: String, d: Dictionary) -> void:
	var p := by(key); if p.is_empty() or not d.get("c") is String: return
	p.n += 1; if p.n > LIMIT: return
	idle = 0.0
	match d.c:
		"opts": if p == folk[0]: opts(d); _all()
		"start":
			var e := start() if p == folk[0] else "Only %s can start it" % folk[0].name
			if e != "": _tell(p, {"c": "no", "text": e})
		"again": p.wire.start_again()
		"leave": drop(key, true)
		"ping": _tell(p, {"c": "pong"})
		"do":
			if realm == null or not d.get("d") is Dictionary: return
			var a := realm.command(p.slot, d.d); if d.get("q") is int: a["c"] = "a"; a["q"] = d.q; _tell(p, a)
func tick(dt: float) -> void:
	second += dt; if second >= 1.0: second = 0.0; for p in folk: p.n = 0
	idle += dt
	if realm == null: return
	if live() > 0: realm.advance(dt)      # nobody there, so nothing happens. They will want to be in when it does
	t += dt; var due := t >= rate; if due: t = 0.0
	for p in folk: var s: Sim = realm.sims[p.slot]; if p.out.is_valid(): for e in s.events: if e.e != "say" or p.wire.news.size() < 30: p.wire.news.append(e)
	for s in realm.sims: s.events.clear()
	if due: for p in folk: if p.out.is_valid(): _tell(p, {"c": "w", "w": p.wire.next(realm, p.slot)})
	keep_t -= dt; if keep_t <= 0 and spare.is_valid(): keep_t = 30.0; spare.call(save())
func save() -> PackedByteArray: return Wire.seal({"v": Wire.V, "code": code, "open": open, "mode": mode, "seats": seats, "fill": fill, "skill": skill, "folk": folk.map(func(p): return {"name": p.name, "place": p.place, "key": p.key, "slot": p.slot}), "realm": realm.save()}) if realm else PackedByteArray()
static func load_(b: PackedByteArray) -> Room:
	var d := Wire.unseal(b, 30000000); if d.get("v", 0) != Wire.V: return null
	var r := Room.new(); for k in ["code", "open", "mode", "seats", "fill", "skill"]: r.set(k, d[k])
	r.realm = Realm.new(); if not r.realm.restore(d.realm): return null
	for p in d.folk: p["out"] = Callable(); p["wire"] = Wire.new(); p["n"] = 0; r.folk.append(p)
	return r
func close() -> void: if realm: realm.close(); realm = null
