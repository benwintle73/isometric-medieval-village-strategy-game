class_name Doom
## Fire, thunder, earthquakes and a twister. Now and then, in the long game. Some buildings go; nobody dies of it
static var off := false      # the player would rather not
const FIREMEN := [["Captain Hose", "He has been waiting for this all year."], ["Fireman Ladder", "He is afraid of heights. He has not told anybody."], ["Sparky", "Nobody has asked how he got the name."], ["Firewoman Bucket", "She has put out more fires than the rest of them, and started fewer.", true]]
const SPARE := ["folly", "green", "cemetery", "flowers", "garden", "well", "field", "pasture", "sty", "fold", "church", "hospital", "playground"]      # these are never lost, whatever happens
const FOOD := ["bakery", "coop", "dairy", "fishing"]
const COMES := {"storm": "The sky has gone a nasty colour. There is thunder about.", "quake": "The dogs are howling and the hens have gone quiet. Something is wrong.", "twister": "The wind has dropped, and the clouds are going round. Get indoors!"}
const LASTS := {"storm": 42.0, "quake": 12.0, "twister": 30.0}
const OMEN := 8.0
const FEE := 20
const WIDE := 2.4      # the foot of the twister

static func hot(s: Sim) -> Array: return s.sites.filter(func(b): return b.fire > 0.0)
static func on(s: Sim) -> String: return s.doom.get("k", "")
static func busy(s: Sim) -> bool: return on(s) != "" or s.sites.any(func(b): return b.fire > 0.0)
static func raging(s: Sim, k: String) -> bool: return on(s) == k and s.doom.t >= OMEN
## 0 to 1: how dark it is, and how hard it blows
static func gloom(s: Sim) -> float:
	if not on(s) in ["storm", "twister"]: return 0.0
	return smoothstep(0.0, OMEN, s.doom.t) * (1.0 - smoothstep(OMEN + LASTS[s.doom.k] - 4.0, OMEN + LASTS[s.doom.k], s.doom.t))
static func wet(s: Sim) -> float: return smoothstep(0.6, 1.0, gloom(s)) * (1.0 if on(s) == "storm" else 0.35)

# ------------------------------------------------------------------ when

static func due(s: Sim) -> void:
	if not s.long: return
	if s.doom.is_empty(): s.doom = {"next": maxf(s.time + D.DAY * 1.2, D.DAY * 13.4), "last": "", "k": "", "t": 0.0, "lost": [], "bell": false, "n": 0, "hit": 0}
	if s.doom.has("over") and s.time > s.doom.over + D.DAY * 4.0: s.doom.lost = []; s.doom.erase("over")
	if off or busy(s) or s.time < s.doom.next: return
	if s.folk().size() < 14 or s.war.get("on", false) or Fair.on(s) or s.wed.size() or s.feast.size() or s.caller.size() or s.frac() < 0.08 or s.frac() > 0.5 or s.wave >= 0 and s.time - s.wave < 40.0 or s.units.any(func(u): return u.alive and (u.kind in ["thief", "raider"] or u.kind in D.BEASTS and u.pos.distance_to(s.start) < 14.0)): s.doom.next = s.time + 9.0; return
	var all: Array = ["fire", "storm", "quake", "twister"].filter(func(k): return k != s.doom.last and (k != "storm" or s.season() != 3))
	begin(s, all[s.dice.randi() % all.size()])
static func begin(s: Sim, k: String) -> void:
	var d := s.doom; d.last = k; d.n += 1; d.next = s.time + D.DAY * s.dice.randf_range(5.0, 9.0); d.hit = 0; d.bell = false; d.lost = []; d.erase("over"); d.erase("far"); d.cap = cap(s); s.count("dooms", 1)
	if k == "fire":
		var from := s.sites.filter(func(b): return may(s, b)); if from.is_empty(): return
		var hot_ := from.filter(func(b): return b.type in ["bakery", "pub", "inn", "hut", "smoke"]); if hot_.size(): from = hot_
		var b: Site = from[s.dice.randi() % from.size()]; light(s, b, 0.55); return
	d.k = k; d.t = 0.0; s.note(COMES[k], "bad", s.start); s.ev("omen", {"k": k, "at": s.start})
	if k == "twister": d.a = s.dice.randf() * TAU; d.up = 0; d.cap = clampi(ceili(s.sites.filter(func(b): return b.done and not b.type in SPARE).size() * 0.3), 2, 8); d.way = _way(s); d.at = eye(s)
	if k == "quake": d.crack = []; d.fall = 0; d.split = {}
## How many buildings one of these may take
static func cap(s: Sim) -> int: var n := s.sites.filter(func(b): return b.done and not b.type in SPARE).size(); return 1 if n < 7 else clampi(ceili(n * 0.2), 2, 6)
## Can that building be lost? Not the last roof, and not the last of the food
static func may(s: Sim, b: Site) -> bool:
	if not b.done or b.fell or b.type in SPARE or s.doom.hit >= s.doom.get("cap", 2): return false
	if b.type == "hut" and s.of("hut").size() < 2: return false
	return not b.type in FOOD or FOOD.reduce(func(n, k): return n + s.of(k).size(), 0) > 1
static func lose(s: Sim, b: Site, how: String) -> void:
	var name_ := Long.title(b.type, b.style).to_lower(); s.doom.hit += 1; s.count("lost", 1)
	s.doom.lost.append({"type": b.type, "tile": b.tile, "turn": b.turn}); s.doom.over = s.time
	s.note(how % name_, "bad", b.mid()); s._ruin(b)
static func tick(s: Sim, dt: float) -> void:
	if s.doom.is_empty(): return
	_burn(s, dt)
	if s.doom.get("lit", false) and hot(s).is_empty():
		s.doom.lit = false; s.doom.bell = false
		if on(s) == "": _after(s)
	if on(s) == "": return
	var d := s.doom; var was: float = d.t; d.t += dt; var t: float = d.t - OMEN
	if t < 0: return
	match d.k:
		"storm": _storm(s, was - OMEN, t)
		"quake": _quake(s, was - OMEN, t)
		"twister": _twist(s, was - OMEN, t, dt)
	if t >= LASTS[d.k] and s.fly.is_empty(): d.k = ""; if not busy(s): _after(s)
static func _after(s: Sim) -> void:
	var n: int = s.doom.lost.size(); s.doom.bell = false
	if n == 0: s.note("It is over, and everything is still standing. More or less.", "good"); return
	s.doom.over = s.time; var g := 20 + 15 * n; s.gold += g
	s.note("It is over. %d building%s gone. The next village has sent %d gold, and a pie." % [n, " has" if n == 1 else "s have", g], "coin")
	for u in s.folk(): u.mood = minf(100.0, u.mood + 6.0)
static func each(was: float, t: float, gap: float) -> bool: return int(maxf(was, 0.0) / gap) != int(t / gap)

# ------------------------------------------------------------------ fire

static func light(s: Sim, b: Site, n: float) -> void:
	if b.fire > 0: return
	if not s.doom.has("cap") or not busy(s): s.doom.cap = cap(s); s.doom.hit = 0; s.doom.lost = []; s.doom.bell = false
	s.doom.lit = true; b.fire = n; s.note("The %s is on fire!" % Long.title(b.type, b.style).to_lower(), "bad", b.mid()); s.ev("alight", {"at": b.mid(), "id": b.id})
	_out(s, b); muster(s)
## Everybody out
static func _out(s: Sim, b: Site) -> void:
	for u in s.units:
		if not u.alive: continue
		if u.inside == b.id:
			u.inside = -1; u.pos = s._free_near(Vector2(b.door()) + Vector2(0.5, 0.5)); u.path = []; u.goal = Vector2i(-1, -1)
			if u.kind == "folk": s._task(u, {}); if not u.grown(): Wreck._run(s, u, b.mid())
		elif u.kind == "folk" and u.task.get("b", -1) == b.id and u.task.get("k", "") != "douse": s._task(u, {})
static func _burn(s: Sim, dt: float) -> void:
	var all := hot(s)
	if all.is_empty(): return
	var wet_ := River.rain(s)
	for b in all:
		var top: float = D.B[b.type].hp; b.fire = clampf(b.fire + dt * (0.07 - 0.07 * wet_), 0.0, 1.0)
		if each(s.time - dt, s.time, 0.5): _out(s, b)
		if b.fire <= 0.0: quench(s, b, 1.0); continue
		var ok := may(s, b); b.hp -= dt * b.fire * top / 19.0
		if not ok and b.hp < top * 0.12: b.hp = top * 0.12; quench(s, b, dt * 0.2); continue      # it has burned what there was to burn
		if b.hp <= 0: lose(s, b, "The %s has burned to the ground."); continue
		if b.fire > 0.5 and each(s.time - dt, s.time, 1.0):
			for o in s.sites:
				if o == b or o.fire > 0 or not may(s, o) or hot(s).size() > 5 or gap(b, o) > 2: continue
				if s.dice.randf() < 0.07 * b.fire * (1.0 - wet_): light(s, o, 0.15)
	if each(s.time - dt, s.time, 2.0): muster(s)
static func quench(s: Sim, b: Site, n: float) -> void:
	b.fire -= n
	if b.fire > 0.02: return
	b.fire = 0.0; s.note("The fire at the %s is out." % Long.title(b.type, b.style).to_lower(), "good", b.mid()); s.ev("hiss", {"at": b.mid()})
static func gap(a: Site, b: Site) -> int: return maxi(maxi(b.tile.x - a.tile.x - a.w, a.tile.x - b.tile.x - b.w), maxi(b.tile.y - a.tile.y - a.h, a.tile.y - b.tile.y - b.h))
## Whoever is near enough to see it goes for a bucket. When the bell has been rung, everybody does
static func muster(s: Sim) -> void:
	for b in hot(s):
		var n := s.folk().filter(func(u): return u.task.get("k", "") == "douse" and u.task.b == b.id).size(); var most := 12 if s.doom.bell else 3
		var all := s.grown().filter(func(u): return free_(s, u) and u.pos.distance_to(b.mid()) < (70.0 if s.doom.bell else 13.0))
		all.sort_custom(func(x, y): return x.pos.distance_squared_to(b.mid()) < y.pos.distance_squared_to(b.mid()))
		for u in all:
			if n >= most: break
			if u.inside >= 0: u.inside = -1
			s._task(u, {"k": "douse", "b": b.id, "st": 0}); n += 1; s.say(u, "fire", 0.4 if s.era >= 0 else 0.0)
static func free_(s: Sim, u: U) -> bool: return not u.order and u.ill == "" and u.water > 12 and u.food > 12 and u.busy <= 0 and not s.fly.has(u.id) and not u.task.get("k", "") in ["douse", "wedding", "propose", "wooed", "fight", "drink", "eat", "train"]
static func douse(s: Sim, u: U, b: Site, dt: float) -> void:
	var t := u.task; u.wait += dt
	if b.fire <= 0:
		var l := hot(s); l.sort_custom(func(x, y): return u.pos.distance_squared_to(x.mid()) < u.pos.distance_squared_to(y.mid()))
		s._task(u, {"k": "douse", "b": l[0].id, "st": t.get("st", 0)} if l.size() else {}); if l.is_empty(): u.anim = "cheer"
		return
	if int(t.get("st", 0)) == 0:
		u.doing = "Fetching water"
		if not t.has("from"): t["from"] = _tap(s, u, b); u.wait = 0.0
		if t.from.x < 0: t.st = 1; t.dry = true; return      # nothing for miles: with a wet sack, then
		if s._walk(u, t.from, dt, 1.55):
			t.n = t.get("n", 0.0) + dt; u.anim = "pick"
			if t.n > 0.7: t.st = 1; t.n = 0.0; t.dry = false; t.erase("from"); u.wait = 0.0; s.ev("dip", {"at": u.pos})
		elif u.wait > 25.0: t.erase("from"); u.wait = 0.0; t.st = 1; t.dry = true
		return
	u.doing = "Running with a bucket" if not t.get("dry", false) else "Hitting a fire with a sack"
	if not t.has("at"): t["at"] = _ring(s, u, b)
	if not s._walk(u, t.at, dt, 1.4 if not t.get("dry", false) else 1.7):
		if u.wait > 20.0: s._task(u, {})
		return
	if u.pos.distance_to(Vector2(t.at) + Vector2(0.5, 0.5)) > 0.8: return
	u.face = (b.mid() - u.pos).normalized(); u.anim = "pick"; t.n = t.get("n", 0.0) + dt
	if t.n < 0.6: return
	t.n = 0.0; quench(s, b, 0.06 if not t.get("dry", false) else 0.012); u.wait = 0.0
	s.ev("douse" if not t.get("dry", false) else "beat", {"at": u.pos, "to": b.mid(), "id": u.id}); s.say(u, "fire", 0.10 if s.era >= 0 else 0.0)
	if not t.get("dry", false): t.st = 0; t.erase("at")
## The nearest water that can be got at: the well, or the river
static func _tap(s: Sim, u: U, b: Site) -> Vector2i:
	var o: Array = []
	for w in s.of("well"): for d in [Vector2i(0, 1), Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, -1)]: if s.open(w.tile + d) and s.at(w.tile + d) == null: o.append(w.tile + d)
	var sh := s._shore(b.mid(), 12); for i in range(0, mini(sh.size(), 8)): o.append(sh[i][0])
	o = o.filter(func(q): return Vector2(q).distance_to(b.mid()) < 34.0); if o.is_empty(): return Vector2i(-1, -1)
	var far := func(q: Vector2i) -> float: return Vector2(q).distance_to(b.mid()) + 0.5 * u.pos.distance_to(Vector2(q))
	o.sort_custom(func(x, y): return far.call(x) < far.call(y)); o = o.slice(0, 3)
	for i in o.size(): var q: Vector2i = o[(i + u.id) % o.size()]; if s._reach(u.pos, Vector2(q)): return q
	return Vector2i(-1, -1)
## Somewhere to stand and throw it from. Not all in the same spot
static func _ring(s: Sim, u: U, b: Site) -> Vector2i:
	var o: Array = []
	for r in [1, 2]:
		for y in range(-r, b.h + r): for x in range(-r, b.w + r):
			var q := b.tile + Vector2i(x, y); if (x == -r or y == -r or x == b.w + r - 1 or y == b.h + r - 1) and s.open(q) and s.at(q) == null and s._reach(u.pos, Vector2(q)): o.append(q)
		if o.size() > 2: break
	if o.is_empty(): return b.door()
	o.sort_custom(func(x, y): return u.pos.distance_squared_to(Vector2(x)) < u.pos.distance_squared_to(Vector2(y))); return o[u.id % mini(o.size(), 5)]
## Ring for everybody. In an age that has an engine, that comes as well. "" when it can be done
static func brigade(s: Sim) -> bool: return s.era >= 1
static func ring(s: Sim) -> String:
	if hot(s).is_empty(): return "Nothing is on fire"
	if s.doom.bell: return "They are coming as fast as they can"
	if brigade(s) and s.gold < FEE: return "The brigade wants %d gold first" % FEE
	s.doom.bell = true; s.ev("bell", {"at": s.start}); muster(s)
	if not brigade(s): s.note("Everybody is running for a bucket.", ""); return ""
	s.gold -= FEE; var p := Town.road(s, 15.0)
	if p.x >= 0: var u := Town.stranger(s, "fireman", p); u.task = {"st": 0}; u.wait = 0.0; s.note("%s is on the way with the engine. %s" % [u.name, FIREMEN[u.look][1]], "good", p)
	return ""
const HASTE := [1.2, 1.5, 2.1, 2.7, 3.0]
static func engine(s: Sim, u: U, dt: float) -> void:
	var t := u.task; var l := hot(s); u.wait += dt; var k: float = HASTE[Long.k(s.era)]
	if l.is_empty():
		u.doing = "Going back to polish the engine"; t.erase("b")
		if s._walk(u, Vector2i(u.hold), dt, k * 0.8) or u.wait > 60.0: u.alive = false
		return
	var b := s.site(t.get("b", -1))
	if b == null or b.fire <= 0: l.sort_custom(func(x, y): return u.pos.distance_squared_to(x.mid()) < u.pos.distance_squared_to(y.mid())); b = l[0]; t["b"] = b.id; t["at"] = _ring(s, u, b); u.wait = 0.0; u.goal = Vector2i(-1, -1)
	u.doing = "Nee naw, nee naw" if s.era >= 2 else "Coming through!"
	if u.pos.distance_to(b.mid()) > 4.4:
		if not s._walk(u, t.at, dt, k) and u.wait < 45.0: return
	u.doing = "Putting out the %s" % Long.title(b.type, b.style).to_lower(); u.wait = minf(u.wait, 45.0); u.path = []; u.goal = Vector2i(-1, -1); u.anim = "pump"; u.face = (b.mid() - u.pos).normalized(); quench(s, b, dt * 0.11)
	if each(s.time - dt, s.time, 0.1): s.ev("jet", {"at": u.pos, "to": b.mid(), "id": u.id})

# ------------------------------------------------------------------ thunder

static func _storm(s: Sim, was: float, t: float) -> void:
	if t > LASTS.storm - 6.0 or not each(was, t, 3.1): return
	var r := s.dice.randf(); s.ev("flash", {"at": s.start})
	if r < 0.30 or t < 4.0: s.ev("rumble", {}); return      # only a grumble a long way off
	if r > 0.80 and s.doom.hit < s.doom.cap and hot(s).size() < 2:
		var all := s.sites.filter(func(b): return may(s, b))
		if all.size(): var b: Site = all[s.dice.randi() % all.size()]; s.ev("zeus", {"at": b.mid(), "y": 2.0}); b.hp = maxf(b.hp * 0.8, 1.0); light(s, b, 0.30); return
	var c := s.start + Vector2.from_angle(s.dice.randf() * TAU) * s.dice.randf_range(3.0, 13.0); var best := Vector2i(-1, -1); var bd := 7.0
	for y in range(-6, 7): for x in range(-6, 7):
		var q := Vector2i(c) + Vector2i(x, y); if s.res_at(q) == "wood" and s.seen(q) and Vector2(q).distance_to(c) < bd: bd = Vector2(q).distance_to(c); best = q
	if best.x >= 0 and s.dice.randf() < 0.7: s.ev("zeus", {"at": Vector2(best) + Vector2(0.5, 0.5), "y": 1.6}); fell(s, best, Vector2.from_angle(s.dice.randf() * TAU))
	else:
		var out := s.grown().filter(func(u): return u.inside < 0 and u.pos.distance_to(s.start) < 16.0)
		if out.size(): var u: U = out[s.dice.randi() % out.size()]; c = u.pos + Vector2(0.7, 0.3); u.hit = 0.3; s.say(u, "storm", 1.0 if s.era >= 0 else 0.0, true)
		s.ev("zeus", {"at": c, "y": 0.0})
	for u in s.grown(): if u.inside < 0: s.say(u, "storm", 0.06 if s.era >= 0 else 0.0)
static func fell(s: Sim, t: Vector2i, dir: Vector2) -> void: var u := U.new(); u.pos = Vector2(t) + Vector2(0.5, 0.5) - dir; s._cleared(u, t, "wood")

# ------------------------------------------------------------------ the ground

static func _quake(s: Sim, was: float, t: float) -> void:
	var d := s.doom
	if each(was, t, 0.4) and t < 9.0: s.ev("quake", {"k": 1.0 - absf(t - 4.0) / 6.0, "first": was <= 0.4})
	if was < 0.8 and t >= 0.8:
		for b in s.sites: if b.done and not b.type in SPARE: b.hp = maxf(1.0, b.hp * s.dice.randf_range(0.35, 0.9))
		for u in s.folk(): if u.inside < 0 and not u.order and u.task.get("k", "") in ["", "idle", "play"]: Wreck._run(s, u, u.pos + Vector2(0.3, 0.2))
	if each(was, t, 1.0) and t < 9.0: for u in s.folk(): if u.inside < 0: s.say(u, "quake", 0.10 if s.era >= 0 else 0.0)
	var most := mini(3, d.cap)
	if t > 2.5 and t < 8.0 and d.fall < most and each(was, t, 1.6):
		var all := s.sites.filter(func(b): return may(s, b)); all.sort_custom(func(x, y): return x.hp / D.B[x.type].hp < y.hp / D.B[y.type].hp)
		if all.size():      # the shakiest few, and of those the one nearest the middle, where it can be seen
			all = all.slice(0, 5); all.sort_custom(func(x, y): return x.mid().distance_squared_to(s.start) < y.mid().distance_squared_to(s.start))
			var b: Site = all[0]; d.fall += 1
			if d.crack.is_empty() and not d.has("gap"): d.crack = _split(s, b)
			lose(s, b, "The %s has fallen down.")
	if t > 4.0 and d.crack.size() and each(was, t, 0.18):
		var q: Vector2i = d.crack.pop_front()
		if River.why(s, q, "dig") == "" and s.res_at(q) == "" and not River.cuts(s, q): River.done(s, q, "dig"); d.get_or_add("split", {})[q] = true; d.gap = d.get("gap", 0) + 1; s.ev("split", {"at": Vector2(q) + Vector2(0.5, 0.5)})
	if was < LASTS.quake and t >= LASTS.quake and d.get("gap", 0) > 0: s.note("The ground has split open. Fill it in, or wait for rain and call it a river.", "", s.start); d.erase("gap")
## A jagged line, across where that building stood and out both ways
static func _split(s: Sim, b: Site) -> Array:
	var o: Array = []; var a := s.dice.randf() * TAU; var p := b.mid() - Vector2.from_angle(a) * 5.0; var n := 10 + s.dice.randi() % 5; var q := Vector2i(p)
	for i in n:
		p += Vector2.from_angle(a + s.dice.randf_range(-0.8, 0.8)) * 1.0
		while q != Vector2i(p):      # only ever sideways or down, never corner to corner
			if absi(int(p.x) - q.x) >= absi(int(p.y) - q.y): q.x += signi(int(p.x) - q.x)
			else: q.y += signi(int(p.y) - q.y)
			if not q in o: o.append(q)
	return o

# ------------------------------------------------------------------ the twister

## Where the foot of it is: right across the village, wandering about on the way
static func eye(s: Sim) -> Vector2:
	var d := s.doom; var t: float = clampf(d.t - OMEN, 0.0, LASTS.twister); var v := Vector2.from_angle(d.a)
	if d.has("way"):
		var l: Array = d.way; var far := 0.0; for i in l.size() - 1: far += l[i].distance_to(l[i + 1])
		var go := far * t / LASTS.twister; var i := 0
		while i < l.size() - 2 and go > l[i].distance_to(l[i + 1]): go -= l[i].distance_to(l[i + 1]); i += 1
		return l[i].move_toward(l[i + 1], go)
	return s.start - v * 24.0 + v * 48.0 * t / LASTS.twister + v.orthogonal() * (sin(t * 0.45) * 5.0 + sin(t * 1.3) * 1.2)
## Not everybody's bed at once
static func beds(s: Sim) -> int: return maxi(1, ceili(s.doom.cap * 0.5))
## It comes in from one side, calls on as many buildings as it is allowed, and leaves by the other
static func _way(s: Sim) -> Array:
	var v := Vector2.from_angle(s.doom.a); var all := s.sites.filter(func(b): return may(s, b)).map(func(b): return b.mid())
	all.sort_custom(func(a, b): return a.distance_squared_to(s.start) < b.distance_squared_to(s.start)); var homes := s.of("hut").map(func(b): return b.mid()); var n := 0
	for p in all.duplicate(): if p in homes: n += 1; if n > beds(s): all.erase(p)
	all = all.slice(0, s.doom.cap + 1)
	all.sort_custom(func(a, b): return a.dot(v) < b.dot(v))
	return [s.start - v * 22.0] + all + [s.start + v * 22.0]
static func _twist(s: Sim, was: float, t: float, dt: float) -> void:
	var d := s.doom; d.at = eye(s); var c: Vector2 = d.at
	for b in s.sites.duplicate():
		if not b.done or b.type in SPARE: continue
		var far := Vector2(maxf(0, absf(c.x - b.mid().x) - b.w * 0.5), maxf(0, absf(c.y - b.mid().y) - b.h * 0.5)).length()
		if far > WIDE: continue
		if far < WIDE * 0.6 and may(s, b) and (b.type != "hut" or d.lost.filter(func(q): return q.type == "hut").size() < beds(s)):
			if b.w * b.h <= 6: s.ev("lift", {"at": b.mid(), "id": b.id, "turn": b.turn}); lose(s, b, "The %s has gone. Straight up.")
			else: lose(s, b, "The %s has been blown flat.")
			continue
		b.hp = maxf(D.B[b.type].hp * 0.2, b.hp - dt * D.B[b.type].hp * 0.22)
	if each(was, t, 0.9):
		var q := Vector2i(c + Vector2.from_angle(s.dice.randf() * TAU) * s.dice.randf() * WIDE)
		if s.res_at(q) == "wood" and s.seen(q): fell(s, q, Vector2.from_angle(s.dice.randf() * TAU))
	if each(was, t, 0.25) and t < LASTS.twister - 3.0:
		for u in s.units:
			if d.up >= 12 or s.fly.size() >= 6: break
			if not u.alive or u.inside >= 0 or s.fly.has(u.id) or d.get("had", {}).has(u.id) or u.pos.distance_to(c) > WIDE: continue
			if u.kind == "folk" and (not u.grown() or u.busy > 0 or u.task.get("k", "") in ["wedding", "propose", "wooed"]) or not u.kind in ["folk", "cow", "sheep", "pig"] or Maureen.is_her(s, u): continue
			d.up += 1; if not d.has("had"): d.had = {}
			d.had[u.id] = true; s._task(u, {}); u.path = []; u.goal = Vector2i(-1, -1); s.leaving.erase(u.id); s.fly[u.id] = {"t": 0.0, "for": s.dice.randf_range(4.0, 7.0), "a": (u.pos - c).angle(), "from": u.pos}
			s.ev("whisk", {"at": u.pos, "id": u.id, "kind": u.kind}); if u.kind == "folk": s.say(u, "twister", 1.0 if s.era >= 0 else 0.0, true)
	if each(was, t, 1.0):
		for u in s.folk():
			if u.inside >= 0 or s.fly.has(u.id) or u.order or u.pos.distance_to(c) > 9.0 or u.task.get("k", "") in ["cover", "wedding", "douse"]: continue
			Wreck._run(s, u, c); s.say(u, "twister", 0.25 if s.era >= 0 else 0.0)
	if was < LASTS.twister and t >= LASTS.twister: d.erase("had")
## Round and round, and down again somewhere else. True while they are up there
static func flying(s: Sim, u: U, dt: float) -> bool:
	if not s.fly.has(u.id): return false
	var f: Dictionary = s.fly[u.id]; f.t += dt; u.inside = -1; u.anim = "fly"; u.doing = "Up in the air"
	var c: Vector2 = eye(s) if on(s) == "twister" else f.from
	if not f.has("to"):
		f.a += dt * 4.2; var r := lerpf(1.6, 2.6, sin(f.t * 1.7 + u.id) * 0.5 + 0.5); var p := c + Vector2.from_angle(f.a) * r; u.pos = u.pos.lerp(p, minf(1.0, dt * 5.0)).clamp(Vector2(2, 2), Vector2(D.S - 3, D.S - 3)); u.face = Vector2.from_angle(f.a * 1.7)
		if f.t < f["for"]: return true
		var far: bool = u.kind == "folk" and not s.doom.get("far", false) and s.dice.randf() < 0.4; var q := Town.road(s, 17.0) if far else Vector2(-1, -1)
		if q.x < 0: far = false; var home := s.site(u.home); q = s._free_near(u.pos.lerp(s.start, 0.35) if u.kind == "folk" or home == null else Vector2(home.door()) + Vector2(0.5, 0.5))
		if far: s.doom.far = true
		f.to = q; f.t0 = f.t; f.p0 = u.pos; f.far = far; return true
	var k: float = (f.t - f.t0) / (2.2 if f.far else 1.3); u.pos = f.p0.lerp(f.to, minf(k, 1.0)); u.face = Vector2.from_angle(f.t * 9.0)
	if k < 1.0: return true
	u.pos = f.to; s.fly.erase(u.id); u.path = []; u.goal = Vector2i(-1, -1); u.anim = "idle"; u.food = maxf(u.food, 40.0); u.water = maxf(u.water, 40.0); s.ev("bump", {"at": u.pos, "id": u.id, "kind": u.kind}); s.count("flown", 1)
	if f.far: s.note("%s has come down in the next parish and is walking home." % u.name, "", u.pos)
	elif u.kind == "cow": s.note("%s is down again. Do not expect milk today." % u.name, "", u.pos); u.ready = 0.0
	if u.kind == "folk": s.say(u, "twister", 0.6 if s.era >= 0 else 0.0, true)
	return false
static func height(s: Sim, u: U) -> float:
	var f: Dictionary = s.fly.get(u.id, {}); if f.is_empty(): return 0.0
	var up := 1.2 + 3.6 * smoothstep(0.0, 2.6, f.get("t0", f.t)) + sin(f.get("t0", f.t) * 2.1 + u.id) * 0.5; up *= smoothstep(0.0, 0.7, f.t)
	if not f.has("to"): return up
	var k: float = clampf((f.t - f.t0) / (2.2 if f.far else 1.3), 0.0, 1.0); return up * (1.0 - k * k)

# ------------------------------------------------------------------ afterwards

static func bill(s: Sim) -> Array:
	var o := [0, 0, 0]
	for q in s.doom.get("lost", []): o[0] += s.price_of(q.type) / 2; o[1] += s.wood_of(q.type) / 2; o[2] += s.stone_of(q.type) / 2
	return o
## The same again, on the same spots, for half of what it costs. As many as there is money for. How many were put down
static func rebuild(s: Sim) -> int:
	var n := 0; var left: Array = []; var no := 0
	for q in s.doom.get("lost", []):
		var g: int = s.price_of(q.type) / 2; var w: int = s.wood_of(q.type) / 2; var r: int = s.stone_of(q.type) / 2; var turn: int = q.get("turn", 0)
		for x in range(-1, Site.span(q.type, turn).x + 1): for y in range(-1, Site.span(q.type, turn).y + 1):
			var t: Vector2i = q.tile + Vector2i(x, y); if s.dug.has(t) and s.doom.get("split", {}).has(t): River.done(s, t, "fill")      # the crack went through here
		var spot := Vector2i(-1, -1)      # where it was, or as near as it will go
		for i in 160: var c: Vector2i = q.tile + Vector2i((Vector2.from_angle(i * 2.4) * 0.5 * sqrt(i)).round()); if s.can_place(q.type, c, false, false, turn) == "": spot = c; break
		if spot.x < 0: no += 1; continue
		if s.gold < g or s.wood < w or s.stone < r: left.append(q); continue
		var b := s._put(q.type, spot, false, turn); if b == null: no += 1; continue
		b.paid = g; s.gold -= g; s.wood -= w; s.stone -= r; n += 1
	s.doom.lost = left
	if n: s.note("%d going back up, at half price." % n, "good")
	if no: s.note("%d will have to go somewhere else. Something is in the way." % no, "")
	if left.size(): s.note("Not enough for the other %d yet." % left.size(), "")
	return n
