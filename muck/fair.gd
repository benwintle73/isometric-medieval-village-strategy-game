class_name Fair
## The Lower Muckle Cheese Fair: one day every summer, on the green. Strangers come from miles off to buy cheese, and then four people chase one round and round until somebody catches it
const RING := 1.52               # how far out they run
const LAPS := 4.0
const CORNER := [Vector2i(-2, 2), Vector2i(2, 2), Vector2i(2, -2), Vector2i(-2, -2)]      # where the stalls go: tools/art/inn.py puts them there
const SHOP := 15.0               # seconds of buying before the race
const OVER := 33.0               # it has to be finished by then
const FORM := ["Has eaten four breakfasts to be ready.", "Has been training. Mostly on stairs.", "Chased a pig last week. The pig won.", "Never been known to run. Never been known to give up.", "Has very long legs and no idea what to do with them.", "Will bite.", "Once caught a hen. Talks about it.", "Is doing this for love. Of cheese."]
static func green(s: Sim) -> Site: var g := s.of("green"); return g[0] if g.size() else null
static func _into(s: Sim) -> float: return fposmod(s.time, D.YEAR) - Feast.when(Feast.of("cheese"))
## The night before, and the day itself
static func eve(s: Sim) -> bool: var i := _into(s); return s.long and green(s) != null and i > -50.0 and i < -4.0
static func today(s: Sim) -> bool: var i := _into(s); return s.long and green(s) != null and i >= -4.0 and i < SHOP - 2.0
static func on(s: Sim) -> bool: return s.feast.get("k", "") == "cheese"
static func at(f: Dictionary, a: float, r := RING) -> Vector2: return f.at + Vector2(sin(a), cos(a)) * r
static func stock(s: Sim) -> int: return s.of("fold").reduce(func(n, b): return n + b.stock, 0)
## Said the day before, once a year
static func word(s: Sim) -> void:
	var i := _into(s)
	if i < -52.0 or i > -44.0 or s.tally.get("fair_said", -1) == int(s.time / D.YEAR): return
	s.tally["fair_said"] = int(s.time / D.YEAR); var c := stock(s)
	if green(s) == null:
		if s.of("fold").size(): s.note("There would be a cheese fair tomorrow, if there was a village green to have it on.", "")
	elif c < 4: s.note("It is the Cheese Fair tomorrow and there is no cheese. Somebody is painting turnips.", "bad", green(s).mid())
	else: s.note("It is the Lower Muckle Cheese Fair tomorrow. %d cheeses are ready. Three of them are moving." % c, "good", green(s).mid())
## The stalls are in the way while they are up
static func block(s: Sim, yes: bool) -> void:
	for c in s.feast.get("stalls", []): if s.ground(c) in [Sim.GRASS, Sim.SAND, Sim.PATH]: s._a.set_point_solid(c, yes)
static func up(s: Sim) -> void:
	var c: Vector2i = s.feast.tile; s.feast.merge({"stalls": CORNER.map(func(q): return c + q), "run": [], "pick": -1, "won": -1, "sold": 0, "took": 0, "start": stock(s), "come": 0.0, "n": 0, "cheese": 0.0, "roll": false, "long_": Feast.of("cheese").long})
	for u in s.units: if u.alive and u.inside < 0 and Vector2i(u.pos) in s.feast.stalls: u.pos = s._free_near(Vector2(c) + Vector2(0.5, 0.5) + Vector2(s.dice.randf_range(-1, 1), 3.4)); u.path = []; u.goal = Vector2i(-1, -1)
	block(s, true); for u in s.units: if u.path.any(func(q): return Vector2i(q) in s.feast.stalls): u.path = []; u.goal = Vector2i(-1, -1)
static func down(s: Sim) -> void:
	var f := s.feast; block(s, false)
	for u in s.units: if u.task.get("k", "") in ["race", "stall"]: s._task(u, {})
	if s.caller.get("k", "") == "cheese": s.caller = {}
	if f.on: s.note("The fair is over. %s %d gold taken, and a smell that will be here until spring." % ["%d cheeses sold," % f.sold if f.sold > 0 and f.start > 3 else "%d painted turnips sold," % f.sold, f.took], "coin", f.at)
static func step(s: Sim, dt: float) -> void:
	var f := s.feast; var t: float = f.t
	if t >= -4.0 and t < SHOP - 4.0:      # strangers on the road
		f.come -= dt
		if f.come <= 0 and f.n < mini(8, 4 + 2 * s.of("inn").size() + Long.k(s.era)):
			f.come = 0.9; f.n += 1; var p := Town.road(s, 13.0)
			if p.x >= 0: var g := Town.stranger(s, "guest", p); g.task = {"fair": true, "n": 0.0}
	if not f.on: return
	if f.run.is_empty() and t < SHOP: _pick(s)
	if f.run.size() and not f.has("asked") and s.caller.is_empty() and t < SHOP - 3.0: f["asked"] = true; s.caller = {"k": "cheese"}      # somebody else may be at the door already
	if t >= SHOP and not f.roll and f.run.size():
		f.roll = true; f.cheese = 0.9
		if s.caller.get("k", "") == "cheese": s.caller = {}
		s.ev("race", {"at": f.at})
	if f.roll and f.won < 0: _race(s, dt)
	if f.won >= 0: f.cheese = move_toward(f.cheese, f.end + 0.5, dt * 1.2)
static func _pick(s: Sim) -> void:
	var l := s.grown().filter(func(u): return u.job == "" and u.ill == "" and u.inside < 0 and not u.order and u.age < 58 and u.pos.distance_to(s.feast.at) < 26.0 and not u.task.get("k", "") in ["wedding", "propose", "wooed", "fight", "hide", "train", "stall", "eat", "drink"])
	if l.size() < 4 and s.feast.t < SHOP - 5.0: return      # they may yet turn up
	if l.size() < 2: return
	for i in l.size(): var j := s.dice.randi_range(i, l.size() - 1); var x: U = l[i]; l[i] = l[j]; l[j] = x
	for u in l.slice(0, 4):
		var i: int = s.feast.run.size(); s.feast.run.append({"id": u.id, "a": 0.0, "v": 0.0, "next": 0.0, "down": 0.0, "falls": 0, "lane": (i - 1.5) * 0.17 - 0.04})
		u.food = maxf(u.food, 60); u.water = maxf(u.water, 60); s._task(u, {"k": "race", "i": i}, true)
## Who do you fancy? No money changes hands, except towards you
static func words(s: Sim) -> Dictionary:
	if not on(s) or s.feast.run.is_empty(): return {}
	var o: Array = []
	for r in s.feast.run: var u := s.unit(r.id); if u: o.append([u.name, str(u.id), true, "Lifts rocks for fun. Smells of it." if u.fit > 40.0 else FORM[(s.day() / 8 * 3 + o.size()) % FORM.size()]])
	return {"who": "The Lower Muckle Cheese Fair", "title": "Who will catch the cheese?", "text": "Round the green four times, after a cheese. There are no other rules. Pick somebody to cheer for. If they catch it there is %d gold for the village." % prize(s), "opts": o}
static func prize(s: Sim) -> int: return 40 + s.folk().size()
static func answer(s: Sim, a: String) -> void: if on(s): s.feast.pick = int(a)
static func _race(s: Sim, dt: float) -> void:
	var f := s.feast; var best := {}; var n := 0
	for r in f.run:
		var u := s.unit(r.id)
		if u == null or not u.alive or u.task.get("k", "") != "race" or not u.task.has("in"): continue
		n += 1; r.next -= dt; r.down = maxf(0.0, r.down - dt)
		if r.next <= 0:
			r.next = s.dice.randf_range(0.8, 1.5); r.v = s.dice.randf_range(2.35, 3.35) + u.fit * 0.002 - maxf(0.0, u.age - 35.0) * 0.008 + (0.25 if f.pick == u.id else 0.0) * s.dice.randf()      # being cheered does help
			if r.a > 1.0 and r.falls < 3 and s.dice.randf() < 0.15: r.down = s.dice.randf_range(0.9, 1.5); r.falls += 1; s.ev("trip", {"at": u.pos, "id": u.id})
		if r.down <= 0: r.a += r.v * dt / RING
		if best.is_empty() or r.a > best.a: best = r
	if n == 0: f.won = 0; f["end"] = f.cheese; return      # everybody has gone home
	var last := LAPS * TAU; f.cheese = maxf(f.cheese, minf(best.a + 0.75, last))      # always just out of reach
	if best.a >= last - 0.12 or f.t > OVER: _won(s, best)
static func _won(s: Sim, r: Dictionary) -> void:
	var f := s.feast; var u := s.unit(r.id); f.won = u.id; f["end"] = r.a; u.mood = 100.0; s.champ = {"name": u.name, "year": Almanac.year(s.time)}; s.count("races", 1)
	var worst: Dictionary = f.run.reduce(func(a, b): return b if b.a < a.a else a); var w := s.unit(worst.id); var tail := ""
	if w and w != u: tail = " " + (["%s is still running.", "%s fell over %d times." % ["%s", worst.falls] if worst.falls > 1 else "%s stopped for a pie.", "%s ran the wrong way for a bit."][s.dice.randi() % 3] % w.name)
	if f.pick == u.id: s.gold += prize(s); s.earned += prize(s); s.note("%s has caught the cheese, and you picked them. +%d gold.%s" % [u.name, prize(s), tail], "coin", f.at); s.ev("jobdone")
	else: s.note("%s has caught the cheese and will not give it back.%s" % [u.name, tail], "good", f.at)
	s.ev("hearts", {"at": u.pos}); s.ev("champ", {"at": u.pos, "id": u.id})
## One of the four
static func run(s: Sim, u: U, dt: float) -> void:
	var f := s.feast; var t := u.task
	if not on(s) or t.i >= f.run.size() or f.run[t.i].id != u.id: s._task(u, {}); return
	var r: Dictionary = f.run[t.i]; var p := at(f, r.a - 0.34 * t.i * maxf(0.0, 1.0 - r.a), RING + r.lane)
	if not t.has("in"):
		u.doing = "Limbering up"
		if not s._walk(u, Vector2i(p), dt, 1.4):
			if f.roll and f.t > SHOP + 6.0: s._task(u, {})
			return
		t["in"] = true; u.path = []
	if not f.roll: u.pos = u.pos.move_toward(p, dt * 1.5); u.face = Vector2(1, 0); u.anim = "lift" if fmod(s.time + u.id, 5.0) < 1.5 else "idle"; u.doing = "Limbering up"; return
	if f.won >= 0:
		u.doing = "Champion of the cheese" if f.won == u.id else "Getting their breath back"; u.face = (u.pos - f.at).normalized(); u.anim = "cheer" if f.won == u.id else ("droop" if f.t < f.long_ - 5.0 else "jig"); return
	u.doing = "Chasing a cheese"
	if r.down > 0: u.anim = "sleep"; u.pos = u.pos.move_toward(at(f, r.a, RING - 0.62), dt * 1.8); return      # rolls clear, or the others go through them
	u.anim = "walk"; var to := p - u.pos
	u.pos = u.pos.move_toward(p, dt * 5.0); u.face = Vector2(cos(r.a), -sin(r.a)) if to.length() < 0.5 else to.normalized()
## Behind a counter
static func sell(s: Sim, u: U, dt: float) -> void:
	var f := s.feast; var t := u.task
	if not on(s) or f.t > f.long_ - 2.0: leave(s, u); return
	u.doing = "Selling cheese" if f.start > 3 else "Selling a turnip"; var c := Vector2(f.stalls[t.i]) + Vector2(0.5, 0.5); var out: Vector2 = (c - f.at).normalized(); var p: Vector2 = c + out * 0.12
	if not t.has("in"):
		if not t.has("to"):
			var o: Array = [Vector2i(signi(int(out.x * 9)), 0), Vector2i(0, signi(int(out.y * 9))), Vector2i(-signi(int(out.x * 9)), 0), Vector2i(0, -signi(int(out.y * 9)))].map(func(q): return f.stalls[t.i] + q).filter(func(q): return s.open(q))
			if o.is_empty(): s._task(u, {}); return
			t["to"] = o[0]
		if not s._walk(u, t.to, dt, 1.3): return
		t["in"] = true; u.path = []
	if u.pos.distance_to(p) > 0.05: u.face = (p - u.pos).normalized(); u.pos = u.pos.move_toward(p, dt * 1.6); u.anim = "walk"; return
	u.face = -out; u.anim = "cheer" if f.roll and f.won < 0 else ("talk" if fmod(s.time + u.id * 1.7, 4.0) < 2.4 else "idle"); u.mood = minf(100, u.mood + dt)
	t["said"] = t.get("said", s.dice.randf_range(1, 5)) - dt
	if t.said <= 0: t.said = s.dice.randf_range(6, 10); s.say(u, "race" if f.roll and f.won < 0 and s.era >= 0 else Feast.key(s), 0.7)
static func leave(s: Sim, u: U) -> void:
	if u.task.has("to") and s.open(u.task.to): u.pos = u.pos if s.open(Vector2i(u.pos)) else Vector2(u.task.to) + Vector2(0.5, 0.5)
	elif not s.open(Vector2i(u.pos)): u.pos = s._free_near(u.pos)
	s._task(u, {})
## Somewhere to stand that is off the track: the edge of the green first, then the row behind
static func spot(s: Sim, me: U, a: float) -> Vector2i:
	var c: Vector2i = s.feast.tile; var got := {}
	for v in s.units: if v != me and v.alive and v.task.has("spot"): got[v.task.spot] = true
	for ring in [[Vector2i(-1, -2), Vector2i(0, -2), Vector2i(1, -2), Vector2i(2, -1), Vector2i(2, 0), Vector2i(2, 1), Vector2i(1, 2), Vector2i(0, 2), Vector2i(-1, 2), Vector2i(-2, 1), Vector2i(-2, 0), Vector2i(-2, -1)], [Vector2i(-1, 3), Vector2i(0, 3), Vector2i(1, 3), Vector2i(3, -1), Vector2i(3, 0), Vector2i(3, 1), Vector2i(-3, 0), Vector2i(-3, 1), Vector2i(-3, -1), Vector2i(0, -3), Vector2i(1, -3), Vector2i(-1, -3)]]:
		var k := int(a / TAU * 12.0)
		for i in 12: var q: Vector2i = c + ring[(k + i * 5) % 12]; if not got.has(q) and s.open(q) and (s.at(q) == null or s.at(q).type == "green"): return q
	return Vector2i(-1, -1)
## What anybody who is only here to look does
static func watch(s: Sim, u: U) -> void:
	var f := s.feast; var c: Vector2 = f.at
	if f.roll and f.won < 0: u.face = (at(f, f.cheese) - u.pos).normalized(); u.anim = "cheer" if fmod(s.time * 0.7 + u.id * 0.37, 3.0) < 2.2 else "idle"
	elif f.won >= 0: u.face = (c - u.pos).normalized(); u.anim = "jig" if (u.id + int(f.t / 3.0)) % 3 else "cheer"
	else:
		var near: Vector2i = f.stalls.reduce(func(p, q): return q if Vector2(q).distance_squared_to(u.pos) < Vector2(p).distance_squared_to(u.pos) else p); u.face = (Vector2(near) + Vector2(0.5, 0.5) - u.pos).normalized(); u.anim = "pick" if fmod(s.time + u.id, 4.0) < 1.5 else ("talk" if u.kind == "folk" else "idle")
## A stranger with money
static func guest(s: Sim, u: U, dt: float) -> void:
	var t := u.task; t.n += dt; u.wait += dt; u.doing = "Off to the Cheese Fair"
	if not on(s) and not today(s) or s.feast.get("t", 0.0) > 36.0 or u.wait > 70.0: Inn._go(u); return
	if not on(s): return
	if not t.has("spot"):
		var q := spot(s, u, float(u.id % 12) / 12.0 * TAU); if q.x < 0: Inn._go(u); return
		t["spot"] = q
	if not t.has("in"):
		if not s._walk(u, t.spot, dt, 1.25): return
		t["in"] = true; t["buy"] = s.dice.randf_range(0.8, 2.0); t["left"] = s.dice.randi_range(2, 4); u.path = []
	u.doing = "At the Cheese Fair"; watch(s, u)
	if not s.feast.on: return
	t.buy -= dt
	if t.buy > 0 or t.left <= 0 or s.feast.roll and s.feast.won < 0: return
	t.buy = s.dice.randf_range(2.0, 4.0); t.left -= 1; var real: bool = s.feast.start > 3
	if real:
		if s.feast.sold >= maxi(4, s.feast.start * 2 / 3): return      # the village would like some as well
		for b in s.of("fold"): if b.stock > 0: b.stock -= 1; break
	var n := (6 if real else 2) + 2 * Long.k(s.era) + s.dice.randi() % 3; s.feast.sold += 1; s.feast.took += n; s._pay(n, u.pos); s.count("guests", 0)
	s.say(u, "cheese", 0.35 if s.era >= 0 else 0.0)
## What the green has to say for itself
static func about(s: Sim) -> String:
	var a := ""
	if s.feast.size(): a = "%s, right here." % Feast.title(s, Feast.of(s.feast.k)) if s.feast.on else "Getting ready for %s." % Feast.title(s, Feast.of(s.feast.k))
	else:
		var t := fposmod(s.time, D.YEAR); var best := {}; var far := 1e9
		for f in Feast.DAYS: var w := fposmod(Feast.when(f) - t, D.YEAR); if w < far: far = w; best = f
		var d := int(far / D.DAY); a = "Next: %s, %s." % [Feast.title(s, best), "today" if d == 0 else ("tomorrow" if d == 1 else "in %d days" % d)]
		if best.k != "cheese": a += " The Cheese Fair is in %d day%s." % [maxi(1, int(fposmod(-_into(s), D.YEAR) / D.DAY)), "" if fposmod(-_into(s), D.YEAR) < 2.0 * D.DAY else "s"]
	if s.champ.size(): a += " Cheese champion: %s, %s." % [s.champ.name, Almanac.said(s.champ.year)]
	return a
