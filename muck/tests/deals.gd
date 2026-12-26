extends SceneTree
## The hedge witch, strangers, rumours, callers and what the village wants to be
var bad := 0
func ok(t: String, b: bool) -> void:
	print(("ok   " if b else "FAIL ") + t); if not b: bad += 1
func put(s: Sim, k: String) -> Site:
	for i in 1600: var t := Vector2i(s.start + Vector2.from_angle(i * 2.4) * 0.5 * sqrt(i)); if s.can_place(k, t) == "": var b := s._put(k, t, true); b.style = s.era; return b
	return null
func village(n: int) -> Sim:
	seed(n); var s := Sim.new(); s.new_game(3, 20 + n, true, true); s.gold = 900; s.wood = 300; s.stone = 300; s.time = Long.age(0).from / D.AGE + 4.0; s.era = 0; s.plumb = 2; s.call_t = 1e9
	for y in range(-20, 21): for x in range(-20, 21): var t := Vector2i(s.start) + Vector2i(x, y); s.fog[t.y * D.S + t.x] = 1; if s.res_at(t) != "": s.terrain[t.y * D.S + t.x] = Sim.GRASS; s._a.set_point_solid(t, false)
	for k in ["coop", "coop", "bakery", "hut", "hut", "field", "well"]: put(s, k)
	for i in 8: s._folk(i % 2 == 0, s._free_near(s.start)).age = 24.0
	return s
func run(s: Sim, sec: float, f: Callable) -> bool:
	for i in int(sec * 10):
		for u in s.folk(): u.food = maxf(u.food, 80); u.water = maxf(u.water, 80)
		s.step(0.1); s.events.clear(); if f.call(): return true
	return false
func _init() -> void:
	var s := village(1); var kinds := {}; for u in s.folk(): for k in Bent.of(u).split(","): kinds[k] = kinds.get(k, 0) + 1
	print("     ", kinds); ok("everybody is like something, and stays that way", s.folk().all(func(u): var a := Bent.of(u); return a != "" and U.unpack(U.new(), u.pack()).bent == a))
	# eggs, with nobody at the door and then with somebody
	s.hag = {"t": s.time, "n": 0, "yes": 0}; ok("she walks in and stands by the hens", run(s, 90, func(): return Hag.waiting(s)))
	var her := Hag.her(s); print("     ", her.name, " ", s.hag); Hag.answer(s, true); ok("she goes", run(s, 60, func(): return Hag.her(s) == null)); var b: Site = s.of("bakery")[0]
	var kept := Sim.new(); ok("saved in the middle of it", kept.restore(bytes_to_var(var_to_bytes(s.save()))) and kept.hex == s.hex)
	s.time = floorf(s.time / D.DAY) * D.DAY + D.DAY; s.hex.until = s.time + 90; for f in s.sites: if not f.type in ["coop"]: f.stock = 0
	b.stock = 30; run(s, 25, func(): return false); var lost: int = s.hex.ate; ok("the hens helped themselves: %d" % lost, lost >= 2)
	var man: U = s.grown()[0]; var m := s.order([man.id], b.mid(), -1, b.id); ok("told to keep them out: %s" % m.get("say", ""), m.get("k", "") == "shoo"); run(s, 12, func(): return man.task.has("in")); var a0: int = s.hex.get("ate", 0); run(s, 12, func(): return false); ok("and they stay out", s.hex.get("ate", a0) == a0 and man.task.has("in"))
	s.hex.until = s.time + 30; var w := s._spawn("wolf", s._free_near(s.of("coop")[0].mid())); ok("hens see off a wolf", run(s, 20, func(): return not w.alive))
	ok("it wears off", run(s, 50, func(): return s.hex.is_empty())); ok("and they are let go", run(s, 3, func(): return man.task.get("k", "") != "shoo"))
	# crops
	var f: Site = s.of("field")[0]; for i in 16: f.crop[i] = 0.2
	s.hag = {"t": 1e9, "n": 0, "yes": 0}; Hag.cast(s, "crop"); ok("ripe at once", f.crop.all(func(c): return c == 1.0)); ok("and the dead call round", run(s, 70, func(): return s.units.any(func(u): return u.kind == "zombie")))
	# strangers and the barber
	s = village(2); put(s, "beauty"); put(s, "barber"); ok("strangers come for their hair", run(s, 200, func(): return s.tally.get("guests", 0) >= 2)); print("     here: ", Town.here(s).map(func(u): return u.name)); Town.rumour(s, s.start); ok("the barber has heard: %s" % s.word, s.word != "")
	ok("they all go home", run(s, 120, func(): return s.night() and Town.here(s).is_empty()))
	# everybody who can come to the door, and everything that can be said to them
	for k in ["plumb", "horse", "stone", "bath", "finder"]:
		for i in 3:
			s = village(3); s.dream = {"k": "dairy", "n": 0, "t": 0.0}; var p := put(s, "pasture"); p.stock = 40; s.caller = {"k": k}; var o: Array = Dream.words(s).opts
			if i >= o.size(): continue
			var g := s.gold; var ppl := s.folk().size(); Dream.answer(s, o[i][1]); ok("%s, %s: gold %+d, people %+d, wood %d%s" % [k, o[i][1], s.gold - g, s.folk().size() - ppl, s.wood, ", free " + s.gift if s.gift != "" else ""], o[i][2] and s.caller.is_empty())
			if k == "plumb":
				var other: String = s.dear.type; ok("one is free and the other is double: %d and %d" % [s.price_of(s.gift), s.price_of(other)], s.price_of(s.gift) == 0 and s.price_of(other) == 2 * Long.price(other, 0)); var w0 := s.wood; var free := s.gift
				for j in 1600: var t := Vector2i(s.start + Vector2.from_angle(j * 2.4) * 0.5 * sqrt(j)); if s.place(free, t) == "": break
				ok("built for nothing, once", s.gold == g and s.wood == w0 and s.gift == "" and s.price_of(free) > 0); s.sell(s.of(free, false)[0].id); ok("changed their mind: still free", s.gold == g and s.gift == free)
	# what the village wants to be
	for k in Dream.ALL:
		s = village(4); Dream.choose(s, k)
		for n in 3:
			for g in Dream.ALL[k][4][n]:
				if g[0] in ["dairy", "market", "cot"]: while s.of(g[0]).size() < g[1]: put(s, g[0])
				elif g[0] == "cows": while s.tame() < g[1]: var c := s._spawn("cow", s.start); c.name = "x"; var r := s.pasture_room(); c.home = (r if r else put(s, "pasture")).id
				elif g[0] == "shops": while Dream.have(s, "shops") < g[1]: put(s, ["bakery", "barber", "gym"].pick_random())
				else: s.tally[g[0]] = g[1]
			run(s, 1, func(): return false)
		ok("%s: all three steps" % k, s.dreamt == [k] and s.dream.is_empty())
	s = village(5); s.dreamt = ["dairy"]; put(s, "dairy"); var p := put(s, "pasture"); p.stock = 60; s.of("hut")[0].stock = 20; var g := s.gold; Dream.dawn(s); ok("the cart: %+d gold, %d milk left for %d people" % [s.gold - g, s.meals(), s.folk().size()], s.gold > g and s.meals() >= s.folk().size())
	var c := put(s, "cot"); run(s, 3, func(): return false); ok("a witch lives there", s.units.any(func(u): return u.kind == "witch" and u.home == c.id)); ok("and is still there tomorrow", not run(s, 70, func(): return not s.units.any(func(u): return u.kind == "witch" and u.home == c.id)))
	print("all good" if bad == 0 else "FAILED %d" % bad); quit()
