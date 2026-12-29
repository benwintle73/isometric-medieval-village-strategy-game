extends "res://tests/fair.gd"
## 2050: an old village moves on by itself and loses nothing, and the robots build, mend and fetch the tea. SAVE= an old village to try as well
func _init() -> void:
	seed(4); Doom.off = true
	ok("it starts in 2050 exactly: " + Almanac.when(840.0 / D.AGE), "2050" in Almanac.when(840.0 / D.AGE) and Long.age(4).from == 840)
	for k in Long.NAMES: ok("%s has a name and a word for every age" % k, Long.NAMES[k].size() == Long.NAMES.hut.size() and (not Long.SAYS.has(k) or Long.SAYS[k].size() == Long.SAYS.hut.size())) if Long.NAMES[k].size() != Long.NAMES.hut.size() or Long.SAYS.has(k) and Long.SAYS[k].size() != Long.SAYS.hut.size() else null
	var s: Sim = town(33, ["field", "bakery", "hut", "hut", "hut", "well", "coop", "tower", "church", "gym"]); s.free = true; s.era = 3; for b in s.sites: b.style = 3; b.done = true; b.begun = true; b.hp = D.B[b.type].hp
	for i in 30: var v := s._folk(i % 2 == 0, s.start + Vector2(i % 6 - 3, 4)); v.age = 20.0 + i; v.home = s.of("hut")[i % 3].id
	for i in s.fog.size(): s.fog[i] = 1
	s.time = 838.0 / D.AGE; for i in 50: s.step(0.1)
	ok("no robots in 2049", Robo.all(s).is_empty() and s.era == 3)
	var n := s.sites.size(); var f := s.folk().size(); s.time = 840.5 / D.AGE
	for i in 6000:
		s.step(0.1); for u in s.folk(): u.food = maxf(u.food, 60); u.water = maxf(u.water, 60)
		if s.sites.all(func(b): return b.style == 4 or b.type == "field" or b.type in D.SAME): break
	ok("everything has been rebuilt (%d s), nothing gone: %d of %d, people %d of %d" % [s.time - 840.5 / D.AGE, s.sites.size(), n, s.folk().size(), f], s.era == 4 and s.sites.size() == n and s.folk().size() >= f and s.sites.all(func(b): return b.style == 4 or b.type == "field" or b.type in D.SAME))
	for i in 300: s.step(0.1)
	ok("robots: %d for %d people" % [Robo.all(s).size(), s.folk().size()], Robo.all(s).size() == Robo.want(s) and Robo.want(s) > 1)
	# they work even when nobody else does
	var hut: Site = s.of("hut")[0]; hut.hp = 20.0; for u in s.folk(): u.order = true; u.task = {}; u.think = 1e9
	var idle := func(t: int, until: Callable) -> bool:
		for i in t:
			for u in s.folk(): u.food = maxf(u.food, 60); u.water = maxf(u.water, 60); if u.task.get("k", "") == "build": u.task = {}
			s.step(0.1); if until.call(): return true
		return false
	ok("a hole in the wall gets mended", idle.call(3000, func(): return hut.hp >= D.B.hut.hp - 1))
	var why := "x"; var at := Vector2i.ZERO
	for i in 1600: at = Vector2i(s.start + Vector2.from_angle(i * 2.4) * 0.5 * sqrt(i)); why = s.can_place("hut", at); if why == "": break
	s._put("hut", at, false); var h2: Site = s.of("hut", false).back(); h2.begun = true; ok("they put a house up by themselves", idle.call(4000, func(): return h2.done) and h2.style == 4)
	var tea := false; var bread := false
	for i in 6000:
		var who: U = s.grown()[0]; who.inside = -1
		for u in s.folk(): if u != who: u.food = 90; u.water = 90
		if i % 600 == 0: who.water = 20.0 if i % 1200 == 0 else 90.0; who.food = 20.0 if i % 1200 != 0 else 90.0; for b in s.of("bakery"): b.stock = 30
		s.step(0.1)
		for r in Robo.all(s): tea = tea or r.task.get("what", "") == "water"; bread = bread or r.task.get("what", "") == "food"
	ok("tea for the thirsty %s, a bite for the hungry %s, %d delivered" % [tea, bread, s.tally.get("tea", 0)], tea and bread and s.tally.get("tea", 0) > 0)
	var b := Sim.new(); ok("saved and back", b.restore(bytes_to_var(var_to_bytes(s.save()))) and b.era == 4 and Robo.all(b).size() == Robo.all(s).size() and b.sites.size() == s.sites.size()); for i in 600: b.step(0.1)
	ok("and on it goes", Robo.all(b).size() == Robo.want(b) or Robo.all(b).size() == Robo.all(s).size())
	var her := OS.get_environment("SAVE")
	if her != "":
		var o := Sim.new(); var d: Dictionary = FileAccess.open(her, FileAccess.READ).get_var(); d.time = ceilf(932.0 / D.AGE / D.DAY) * D.DAY + 10.0; o.restore(d); var had := [o.sites.size(), o.folk().size(), o.gold, o.wood, o.stone, o.of("cow").size()]
		o.step(0.1); o.step(0.1); for i in 20: o.step(0.1)
		ok("a village already on 2096: age %d, had %s, has %s" % [o.era, had, [o.sites.size(), o.folk().size(), o.gold, o.wood, o.stone, o.of("cow").size()]], o.era == 4 and o.sites.size() == had[0] and o.folk().size() >= had[1] and o.gold >= had[2] and o.wood >= had[3] and o.stone >= had[4])
	print("DONE bad %d" % bad); quit(bad)
