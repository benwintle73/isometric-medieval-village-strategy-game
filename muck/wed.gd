class_name Wed
## Proposals, and weddings at the church. The wedding being held is in sim.wed, and who is engaged is in U.vow, so both are saved.
## Without a church they simply move in together once she has said yes.
const PLAIN := [[0.4, "v", 0], [5.2, "a", "vow"], [9.4, "b", "vow"], [13.6, "v", 1], [15.6, "", "kiss"], [18.6, "g", "guest"], [23.0, "", "end"]]
const OBJECT := [[0.4, "v", 2], [4.8, "", "moo"], [6.4, "v", 0], [11.0, "a", "vow"], [15.2, "b", "vow"], [19.4, "v", 1], [21.4, "", "kiss"], [24.4, "g", "guest"], [28.6, "", "end"]]
const BUSY := ["eat", "drink", "sleep", "rest", "fight", "hide", "train", "herd", "propose", "wooed", "wedding", "ward", "court", "outing", "show"]

static func ready(s: Sim, u: U) -> bool: return u.alive and not u.order and u.inside < 0 and u.food > 24 and u.water > 24 and u.ill == "" and not u.task.get("k", "") in BUSY and s._near_beast(u.pos, 7.0) == null
static func meant(u: U) -> bool: return Sim.spoken_for(u)
static func vicar(s: Sim, c: int) -> U:
	for u in s.units: if u.kind == "vicar" and u.alive and u.home == c: return u
	return null

static func tick(s: Sim, dt: float) -> void:
	_service(s, dt)
	s.woo_t -= dt
	if s.woo_t > 0: return
	s.woo_t = 1.0
	var huts := 0
	for h in s.of("hut"): huts += maxi(0, Home.hold(h) - s.couples_in(h.id))
	var all := s.grown()
	for a in all:
		if a.vow < 0: continue
		var b := s.unit(a.vow)
		if b == null or not b.alive or b.vow != a.id or a.mate >= 0: a.vow = -1; continue
		if a.girl: continue
		if s._settle(a, b) == null: huts -= 1; continue
		if a.task.get("k", "") == "propose": continue
		var c := s.of("church")
		if c.is_empty(): s._pair(a, b); continue
		if s.time > a.asked + D.DAY * 2.6 and s.wed.is_empty():      # could not get the church. They have waited long enough
			if s._pair(a, b, false, true): s.note("%s and %s got married in a hurry, round the back." % [a.name, b.name], "good", a.pos)
			continue
		if s.wed.is_empty() and not s.night() and s.frac() < 0.36 and ready(s, a) and ready(s, b):
			c.sort_custom(func(x, y): return x.mid().distance_to(a.pos) < y.mid().distance_to(a.pos))
			if vicar(s, c[0].id): start(s, a, b, c[0])
	if huts <= 0 or s.night(): return
	for a in all:
		if a.girl or a.mate >= 0 or a.vow >= 0 or s.time < a.asked or not ready(s, a): continue
		var who: U = null
		for b in all: if (who == null or absf(b.age - a.age) < absf(who.age - a.age)) and Sim.suited(a, b) and b.vow < 0 and ready(s, b) and a.pos.distance_to(b.pos) < 40.0: who = b
		if who: ask(s, a, who); return

## He goes and finds her
static func ask(s: Sim, a: U, b: U) -> void:
	var man := b if a.girl else a; var lady := a if a.girl else b
	s._task(man, {"k": "propose", "u": lady.id, "n": 0.0, "t": -1.0, "i": 0, "yes": false}, true)

static func work(s: Sim, u: U, dt: float) -> void:
	match u.task.k:
		"propose": _propose(s, u, dt)
		"wooed":
			var m := s.unit(u.task.u); u.doing = "Listening"
			if m == null or m.task.get("k", "") != "propose" or m.task.u != u.id: s._task(u, {}); return
			if u.task.has("at") and not to(s, u, u.task.at, dt, 1.0): return
			u.task["here"] = true; u.face = (m.pos - u.pos).normalized() if m.pos.distance_to(u.pos) > 0.05 else u.face
			u.anim = "idle" if m.task.i < 2 else ("cheer" if m.task.yes else "nope")
		"wedding": _attend(s, u, dt)

static func _propose(s: Sim, u: U, dt: float) -> void:
	var t := u.task; var v := s.unit(t.u); t.n += dt; u.doing = "Plucking up the courage"
	if v == null or not v.alive or not Sim.suited(u, v) or t.n > 80 or s._near_beast(u.pos, 5.0): s._task(u, {}); return
	var d := u.pos.distance_to(v.pos)
	if t.t < 0:
		if v.task.get("k", "") == "wooed" and v.task.u == u.id and t.has("at"):      # a word, over here, where it is nice
			if to(s, u, t.at, dt, 1.1) and v.task.get("here", false): t.t = 0.0
		elif d < 5.0 and v.inside < 0 and not v.task.get("k", "") in BUSY:
			var spot := s.stage(v.pos, 2, 1, 8); var m := Vector2(spot) + Vector2(1.0, 0.5) if spot.x >= 0 else v.pos
			t["at"] = m - Vector2(0.44, 0); s._task(v, {"k": "wooed", "u": u.id, "at": m + Vector2(0.44, 0)}, true)
		else: s._walk(u, Vector2i(v.pos), dt, 1.1, 0.5)
		return
	t.t += dt; u.face = (v.pos - u.pos).normalized() if d > 0.05 else u.face
	u.anim = "kneel" if t.i < 3 else ("cheer" if t.yes else "droop"); u.doing = "On one knee" if t.i < 3 else ("Engaged!" if t.yes else "Being brave about it")
	if t.i == 0 and t.t > 0.7: t.i = 1; s.say(u, "propose", 1.0, true); s.ev("kneel", {"at": u.pos})
	elif t.i == 1 and t.t > 5.0:
		t.i = 2; var fine := s.time < u.glam or u.fit > 25
		t.yes = meant(u) or s.dice.randf() < [0.68, 0.85, 1.0][mini(u.noes, 2)] + (0.15 if fine else 0.0)
		s.say(v, "yes" if t.yes else "no", 1.0, true)
		if t.yes: u.asked = s.time; u.vow = v.id; v.vow = u.id; u.home = -1; v.home = -1; s._settle(u, v); u.noes = 0; s.ev("hearts", {"at": v.pos, "id": v.id})
	elif t.i == 2 and t.t > 8.6:
		t.i = 3; s.say(u, "won" if t.yes else "lost", 1.0, true)
		for w in [u, v]: w.mood = clampf(w.mood + (20 if t.yes else (-10 if w == u else 0)), 0, 100)
		if t.yes: s.note("%s got down on one knee. %s said yes!%s" % [u.name, v.name, " There will be a wedding." if s.of("church").size() else ""], "good", u.pos)
		else: u.noes += 1; u.asked = s.time + 20.0; s.note("%s got down on one knee. %s said no. He says he will ask again." % [u.name, v.name], "", u.pos)
	elif t.i == 3 and t.t > 13.0: s._task(u, {}); s._task(v, {})

# ------------------------------------------------------------------ the wedding

static func start(s: Sim, a: U, b: U, c: Site) -> void:
	var d := Vector2(c.door()) + Vector2(0.5, 0); var spot := s.stage(d + Vector2(0, 2.5), 5, 4)      # on the green by the church, if there is one
	if spot.x >= 0: d = Vector2(spot) + Vector2(2.5, 0)
	s.wed = {"a": a.id, "b": b.id, "c": c.id, "at": d, "st": 0, "t": 0.0, "i": 0, "obj": s.dice.randf() < 0.35}
	for u in [a, b]: u.fine = true; u.water = maxf(u.water, 75.0); u.food = maxf(u.food, 75.0)      # a good breakfast, or they are off to the well half way up the aisle
	s._task(a, {"k": "wedding", "b": c.id, "role": "a", "at": Vector2(-0.40, 1.35)}, true); s._task(b, {"k": "wedding", "b": c.id, "role": "b", "at": Vector2(0.40, 1.35)}, true)
	s.wed["more"] = []; s.wed["side"] = [-1.65, 1.65]; _more(s)
	var seats: Array = []
	for y in [2.35, 3.05, 3.75]: for x in [0.62, 1.32, 2.02]: for q in [-1.0, 1.0]: seats.append(Vector2(x * q, y))
	seats = seats.filter(func(p): return s.open(Vector2i((d + p).floor())) and s.at(Vector2i((d + p).floor())) == null)
	var guests := s.folk().filter(func(u): return u != a and u != b and u.age > 4 and u.job != "soldier" and ready(s, u) and u.pos.distance_to(d) < 32.0)
	guests.sort_custom(func(x, y): return x.pos.distance_to(d) < y.pos.distance_to(d))
	for i in mini(mini(12, seats.size()), guests.size()): s._task(guests[i], {"k": "wedding", "b": c.id, "role": "g", "at": seats[i]}, true)
	s.note("%s and %s are getting married. Everybody to the %s!" % [a.name, b.name, Long.title("church", c.style).to_lower()], "good", d + Vector2(0, 2)); s.ev("bells", {"at": c.mid()})
## Anybody else who is waiting is done at the same time, one couple on each side
static func _more(s: Sim) -> void:
	var w := s.wed; var d: Vector2 = w.at
	for m in s.grown():
		if w.side.is_empty(): return
		if m.girl or m.vow < 0 or m.id == w.a or not ready(s, m) or m.pos.distance_to(d) > 45.0: continue
		var f := s.unit(m.vow); if f == null or f.vow != m.id or f.mate >= 0 or not ready(s, f) or f.pos.distance_to(d) > 45.0: continue
		var x: float = w.side.pop_front(); if not [Vector2(x - 0.36, 1.5), Vector2(x + 0.36, 1.5)].all(func(q): return s.open(Vector2i((d + q).floor())) and s.at(Vector2i((d + q).floor())) == null): continue
		if s._settle(m, f) == null: w.side.push_front(x); continue
		w.more.append([m.id, f.id]); for u in [m, f]: u.fine = true; u.water = maxf(u.water, 75.0); u.food = maxf(u.food, 75.0)
		s._task(m, {"k": "wedding", "b": w.c, "role": "p", "with": f.id, "at": Vector2(x - 0.36, 1.5)}, true); s._task(f, {"k": "wedding", "b": w.c, "role": "p", "with": m.id, "at": Vector2(x + 0.36, 1.5)}, true)
		s.note("%s and %s are being done at the same time. The vicar says it is cheaper." % [m.name, f.name], "good", d + Vector2(0, 2))
static func over(s: Sim) -> void:
	var c: int = s.wed.get("c", -1); s.wed = {}
	for u in s.units:
		if u.kind == "folk" and u.task.get("k", "") == "wedding": s._task(u, {})
		if u.kind == "vicar" and u.home == c: u.task = {}
static func folk(s: Sim) -> Array: return s.units.filter(func(u): return u.kind == "folk" and u.alive and u.task.get("k", "") == "wedding")

static func _service(s: Sim, dt: float) -> void:
	var w := s.wed
	if w.is_empty(): return
	var a := s.unit(w.a); var b := s.unit(w.b); var c := s.site(w.c); var v := vicar(s, w.c)
	if a == null or b == null or not a.alive or not b.alive or c == null or v == null or a.task.get("k", "") != "wedding" or b.task.get("k", "") != "wedding" or s._near_beast(c.mid(), 7.0) != null:
		for u in [a, b]: if u: u.fine = false
		over(s); return
	w.t += dt
	if w.st == 0:
		if w.t < 16.0 and w.get("side", []).size() and int(w.t) != int(w.t - dt): _more(s)
		var here: Array = folk(s).filter(func(u): return u.task.get("here", false))
		if a.task.get("here", false) and b.task.get("here", false) and (here.size() >= folk(s).size() * 0.8 or w.t > 18) or w.t > 34: w.st = 1; w.t = 0.0
		return
	var all: Array = OBJECT if w.obj else PLAIN
	if w.i >= all.size() or w.t < all[w.i][0]: return
	var q: Array = all[w.i]; w.i += 1
	match q[1]:
		"v": s.tell(v, D.TALK.vicar[q[2]], "vicar")
		"a": s.say(a, q[2], 1.0, true)
		"b": s.say(b, q[2], 1.0, true)
		"g": var g := folk(s).filter(func(u): return u.task.role == "g" and u.grown()); if g.size(): s.say(g[s.dice.randi() % g.size()], "guest", 1.0, true)
		_:
			match q[2]:
				"moo": s.ev("moo")
				"kiss":
					w["kiss"] = s.time; s.ev("hearts", {"at": (a.pos + b.pos) * 0.5, "id": b.id}); s.ev("bells", {"at": c.mid()}); s.ev("rice", {"at": (a.pos + b.pos) * 0.5})
					for u in folk(s): u.mood = minf(100, u.mood + 14)
				"end":
					for pair in w.get("more", []):
						var m := s.unit(pair[0]); var f := s.unit(pair[1])
						if m and f and m.alive and f.alive and m.mate < 0 and f.mate < 0 and m.task.get("k", "") == "wedding" and f.task.get("k", "") == "wedding" and s._pair(m, f, true): s.note("%s and %s are married as well. Nobody can remember whose cake it was." % [m.name, f.name], "good", c.mid())
					s._pair(a, b, true); s.note("%s and %s are married. Everybody cried, mostly the vicar." % [a.name, b.name], "good", c.mid()); over(s)
					for u in [a, b] + w.get("more", []).reduce(func(o, e): return o + e, []).map(s.unit).filter(func(v): return v != null and v.alive and v.mate >= 0): if u.home >= 0: s._task(u, {"k": "rest", "b": u.home}, true)

static func _attend(s: Sim, u: U, dt: float) -> void:
	var w := s.wed; var c := s.site(u.task.b)
	if w.is_empty() or c == null or s._near_beast(u.pos, 4.0) != null: s._task(u, {}); return
	var me: String = u.task.role; u.doing = {"a": "Getting married", "b": "Getting married", "p": "Getting married", "g": "At the wedding"}[me]
	var d: Vector2 = w.at
	if not to(s, u, d + u.task.at, dt, 1.4 if me != "g" else 1.15): return
	u.task["here"] = true; u.pos = u.pos if u.pos.distance_to(d + u.task.at) > 0.5 else d + u.task.at
	var kissing: float = s.time - w.get("kiss", s.time + 9)
	if me == "g": u.face = (d + Vector2(0, 1.2) - u.pos).normalized(); u.anim = "cheer" if kissing > 0 and kissing < 5.5 and (kissing > 0.3 * (u.id % 4)) else "idle"
	else:
		var o := s.unit(u.task["with"] if me == "p" else (w.b if me == "a" else w.a)); if o == null: return
		u.face = (o.pos - u.pos).normalized() if o.pos.distance_to(u.pos) > 0.05 else u.face
		u.anim = "kiss" if kissing > 0 and kissing < 2.6 else ("cheer" if kissing > 2.6 and kissing < 6 else "hold")
		if w.st == 0: u.face = Vector2(0, -1)

## To an exact spot, not just the middle of a tile. True once there, or as near as there is any getting
static func to(s: Sim, u: U, p: Vector2, dt: float, k := 1.1) -> bool:
	var d := u.pos.distance_to(p)
	if d < 0.05: return true
	if d < 1.0 and s.open(Vector2i(p.floor())): u.face = (p - u.pos) / d; u.pos = u.pos.move_toward(p, dt * 1.6); u.anim = "walk"; return false
	return s._walk(u, Vector2i(p.floor()), dt, k) and d > 1.0

## He stands at the church door when he is wanted, and otherwise wanders round it looking for his trousers
static func vicar_day(s: Sim, u: U, dt: float) -> void:
	var c := s.site(u.home)
	if c == null: return
	if s.wed.get("c", -1) == c.id:
		u.doing = "Holding a wedding"; u.wait = 0
		if to(s, u, s.wed.at + Vector2(0, 0.4), dt): u.face = Vector2(0, 1); u.anim = "bless" if s.wed.has("kiss") else "read"
		return
	u.doing = "Practising his sermon on the pigeons"; u.wait -= dt
	if u.wait > 0: u.anim = "read" if int(u.wait / 6.0) % 2 == 0 else "idle"; return
	if u.hold.x < 0: var t := s._spot(Vector2(c.door()) + Vector2(0.5, 1.5), 3.0); u.hold = t if t.x >= 0 else Vector2(c.door())
	if s._walk(u, Vector2i(u.hold), dt, 0.6): u.hold = Vector2(-1, -1); u.goal = Vector2i(-1, -1); u.wait = s.dice.randf_range(6, 16); u.face = Vector2(0, 1)
