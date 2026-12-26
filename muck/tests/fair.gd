extends SceneTree
## The green, the Cheese Fair and the inn. HOW=fair|inn|none (no green, no cheese, saved half way)
var bad := 0
func ok(t: String, b: bool) -> void: print(("ok   " if b else "FAIL ") + t); bad += int(not b)
func put(s: Sim, k: String) -> Site:
	for i in 4200:
		var q := Vector2i(s.start + Vector2.from_angle(i * 2.4) * 0.45 * sqrt(i))
		if s.can_place(k, q) == "": return s._put(k, q, true)
	ok("no room for " + k, false); return null
func town(seed_: int, l: Array) -> Sim:
	var s := Sim.new(); s.new_game(3, seed_, true, true); s.gold = 9999; s.wood = 999; s.stone = 999; s.raid_t = 1e9
	for i in 6: s.step(0.1)
	for k in l: put(s, k)
	for i in 10: var v := s._folk(i % 2 == 0, s.start + Vector2(i % 5 - 2, 4)); v.age = 20.0 + i * 3 if i < 8 else 7.0; v.home = s.of("hut")[0].id
	return s
func go(s: Sim) -> void:
	s.raid_t = 1e9; s.call_t = 1e9
	for u in s.folk(): u.food = maxf(u.food, 60); u.water = maxf(u.water, 60); if u.grown(): u.age = minf(u.age, 44)
	s.step(0.1)
func _init() -> void:
	match OS.get_environment("HOW"):
		"inn": inn()
		"none": none()
		"build": build()
		"cave": cave(-2); cave(3)
		_: fair()
	print("FAILED %d" % bad if bad else "all good"); quit()
func fair() -> void:
	var s := town(21 + int(OS.get_environment("SEED")), ["green", "fold", "fold", "coop", "coop", "hut", "hut", "well", "inn"]); var g := Fair.green(s)
	s.time = 1090.0; for b in s.of("fold"): b.stock = 14
	print("     ", Fair.about(s)); ok("in July: %.0f" % Feast.when(Feast.of("cheese")), absf(Feast.when(Feast.of("cheese")) - 182.8) < 1.0)
	var notes: Array = []; var says := {}; var most := 0; var ran := 0; var sell := 0; var off := 0; var stuck := 0; var trips := 0; var asked := false; var gold := 0; var cut := 0; var past := {}; var mid := 0; var hit := 0; var laps := 0.0
	for i in 1000:
		if s.time < 1136: gold = s.gold
		go(s)
		for e in s.events:
			if e.e == "note": notes.append(e.text)
			if e.e == "say" and e.key in ["cheese", "race", "lodger"]: says[e.key] = says.get(e.key, 0) + 1
			if e.e == "trip": trips += 1
		s.events.clear(); var f := s.feast
		if s.caller.size() and s.caller.k != "cheese": s.caller = {}
		if s.caller.get("k", "") == "cheese" and not asked: asked = true; var w := Dream.words(s); print("     ", w.text, w.opts.map(func(o): return [o[0], o[3]])); Dream.answer(s, w.opts[1][1])
		if f.get("k", "") == "summer" and f.on: 
			if mid == 0: ok("midsummer is on the green", f.tile == Vector2i(g.mid()))
			mid += 1
		if f.get("k", "") != "cheese": continue
		most = maxi(most, Town.here(s).filter(func(u): return u.task.has("in") and u.task.has("fair")).size()); sell = maxi(sell, s.folk().filter(func(u): return u.task.get("k", "") == "stall" and u.task.has("in")).size())
		if f.roll and f.won < 0:
			ran = maxi(ran, s.folk().filter(func(u): return u.task.get("k", "") == "race" and u.task.has("in")).size()); laps = f.cheese / TAU
			for r in f.run:
				var u := s.unit(r.id); if past.has(r.id) and u.pos.distance_to(past[r.id]) > 0.6: stuck += 1
				past[r.id] = u.pos
			for u in s.units: if u.alive and u.inside < 0 and not u.kind in ["cat", "dog"] and u.task.get("k", "") != "race" and f.t > Fair.SHOP + 2 and absf(u.pos.distance_to(f.at) - Fair.RING) < 0.3: hit += 1
		if f.won > 0 and laps < 99: laps = 100 + f.t; print("     won by %s at %.1f s" % [s.unit(f.won).name, f.t])
	for n in notes: print("      - ", n)
	ok("said the day before", notes.any(func(n): return "tomorrow" in n and "cheeses are ready" in n)); ok("up to %d strangers, %d behind the counters" % [most, sell], most >= 4 and sell >= 3); ok("asked who I fancy", asked)
	ok("%d ran, %d falls, nobody jumped about (%d)" % [ran, trips, stuck], ran == 4 and stuck == 0); ok("finished in good time (%.0f)" % (laps - 100), laps > 100 + Fair.SHOP + 8 and laps - 100 <= Fair.OVER + 0.2); ok("a champion: %s" % s.champ, s.champ.size() == 2); ok("the track was clear (%d)" % hit, hit < 25)
	ok("gold %d -> %d" % [gold, s.gold], s.gold > gold + 40); ok("some cheese kept: %d" % Fair.stock(s), Fair.stock(s) >= 6); ok("talk: %s" % says, says.get("cheese", 0) > 2 and says.get("race", 0) > 0)
	ok("all cleared away", s.feast.is_empty() and Fair.CORNER.all(func(q): return s.open(Vector2i(g.mid()) + q)) and s.open(Vector2i(g.mid()))); ok("nobody left in a wall", s.folk().all(func(u): return u.inside >= 0 or s.open(Vector2i(u.pos))))
	print("     ", Fair.about(s)); ok("and they have all gone home", s.units.all(func(u): return not u.task.has("fair")))
func none() -> void:
	var s := town(5, ["fold", "hut", "well"]); s.time = 130.0; var notes: Array = []
	for i in 700: go(s); notes += s.events.filter(func(e): return e.e == "note").map(func(e): return e.text); s.events.clear()
	ok("no green, no fair, one hint", notes.filter(func(n): return "if there was a village green" in n).size() == 1 and not notes.any(func(n): return "fair is over" in n))
	s = town(6, ["green", "hut", "well"]); s.time = 130.0; notes.clear()
	for i in 520: go(s)
	ok("caught it half way: %s" % s.feast.get("k", ""), s.feast.get("k", "") == "cheese"); for i in 230: go(s)
	var r := Sim.new(); ok("saved in the middle of the race", r.restore(bytes_to_var(var_to_bytes(s.save()))) and r.feast.roll)
	for i in 300: go(r); notes += r.events.filter(func(e): return e.e == "note").map(func(e): return e.text); r.events.clear()
	print("     ", notes.slice(-3)); ok("and it still finished", r.feast.is_empty() and r.champ.size() == 2 and notes.any(func(n): return "turnips" in n))
	var g := Fair.green(r); ok("one is enough, and it can be sold", g != null); r.sell(g.id); for i in 60: go(r)
	ok("gone", Fair.green(r) == null)
func inn() -> void:
	var s := town(9, ["inn", "hut", "hut", "well", "coop"]); s.free = true; s.time = 964.0; var b: Site = s.of("inn")[0]; var most := 0; var paid := 0; var notes: Array = []; var by_day := 0; var says := 0
	for i in 4300:
		go(s); most = maxi(most, Inn.who(s, b).filter(func(u): return u.task.has("in")).size())
		for e in s.events:
			if e.e == "note" and ("window" in e.text or "one night" in e.text): notes.append(e.text)
			if e.e == "say" and e.key == "lodger": says += 1
		s.events.clear()
		if s.frac() > 0.25 and s.frac() < 0.40: by_day += Inn.who(s, b).size()
		if i == 2000: print("     ", Inn.about(s, b))
	ok("up to %d of %d beds" % [most, Inn.beds(b)], most == Inn.beds(b)); ok("%d stayed and paid, %d gold" % [s.tally.get("lodgers", 0), int(b.raw)], s.tally.get("lodgers", 0) >= 4 and b.raw > 40); ok("up and out by mid-morning", by_day == 0); ok("they complain (%d)" % says, says > 1); print("     ", notes)
func build() -> void:
	var s := town(12, ["hut", "hut", "well", "coop"]); s.time = 965.0
	for k in ["green", "inn"]:
		var had := s.gold; var best := Vector2i(-1, -1); var few := 99
		for i in 1500:
			var q := Vector2i(s.start + Vector2.from_angle(i * 2.4) * 0.45 * sqrt(i)); var n := 0 if s.can_place(k, q) == "" else (s.in_way(k, q).size() if s.in_way(k, q).size() else 99)
			if n < few: few = n; best = q
		if few == 0: s.place(k, best)
		else: s.plan(k, best)
		ok("%s: %d trees to fell first" % [k, few], few < 99 and (few > 0 or s.gold < had))
	var t := 0
	while t < 3000 and (s.of("inn").is_empty() or s.of("green").is_empty()): go(s); t += 1
	ok("both built in %d s" % (t / 10), s.of("inn").size() == 1 and s.of("green").size() == 1)
func cave(e: int) -> void:
	var s := town(31, ["green", "inn", "fold", "hut", "hut", "well"]); s.time = 1125.0 if e < 0 else 1090.0; s.era = e; for b in s.sites: b.style = e
	var notes: Array = []; var says := {}; var won := false
	for i in 1150:
		go(s); if s.era != e: s.era = e
		s.caller = {}
		for v in s.events: if v.e == "note": notes.append(v.text)
		for v in s.events: if v.e == "say": says[v.key] = says.get(v.key, 0) + 1
		s.events.clear(); won = won or s.feast.get("won", -1) > 0
	print("     ", notes.filter(func(n): return "heese" in n or "ilk" in n or "fair" in n), says); ok("a fair in age %d" % e, won and s.feast.get("k", "") != "cheese" and notes.any(func(n): return "fair is over" in n))
	if e < 0: ok("nobody in a cave uses long words", not says.has("cheese") and not says.has("race") and not says.has("lodger"))
