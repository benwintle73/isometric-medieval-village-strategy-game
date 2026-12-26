extends SceneTree
## Shops, fishing, flirting and the undertaker, left to a long game for a few minutes. E=age 0-3, SEED=n
func _init() -> void:
	seed(4); var e := int(OS.get_environment("E")); var s := Sim.new(); s.new_game(3, 7 + int(OS.get_environment("SEED")), true, true); s.gold = 99999; s.era = e; s.time = Long.AGES[e].from / D.AGE
	for i in 6: s.step(0.1)
	var put := func(k: String) -> bool:
		s.wood = 999; s.stone = 999
		if k == "fishing": s._reveal(s.start, 26); var w := Vector2i(s.by_water(s.start) - Vector2.ONE); if s.can_place(k, w) == "": s._put(k, w, true).style = e; return true
		for i in 1600: var t := Vector2i(s.start + Vector2.from_angle(i * 2.4) * 0.5 * sqrt(i)); if s.can_place(k, t) == "": var b := s._put(k, t, true); b.style = e; return true
		return false
	for k in ["hut", "hut", "hut", "well", "coop", "gym", "beauty", "barber", "cemetery", "fishing"]: if not put.call(k): print("no room for ", k)
	for i in 10: s._folk(i % 2 == 0, s._free_near(s.start)).age = 24.0
	var n := {}; var says := {}; var strong := 0.0; var bad := 0; var buried := 0; var t0 := Time.get_ticks_msec()
	for t in 6000:
		if t in [600, 2500]: var o: U = s._folk(false, s._free_near(s.start + Vector2(6, 5))); o.age = 72.0; s._die(o, "died in a test")
		for u in s.folk(): u.food = maxf(u.food, 30); u.water = maxf(u.water, 60)
		s.step(0.1)
		for v in s.events:
			n[v.e] = n.get(v.e, 0) + 1
			if v.e == "say": says[v.key] = says.get(v.key, 0) + 1
			if v.e == "float" and "fish" in v.text: n["fish"] = n.get("fish", 0) + 1
		s.events.clear()
		for u in s.folk():
			strong = maxf(strong, u.fit)
			if time_bad(s, u): bad += 1
	buried = s.graves.filter(func(g): return g.get("s", -1) >= 0).size()
	var fine: bool = n.get("flirt", 0) > 2 and n.get("glam", 0) > 3 and n.get("fish", 0) > 2 and strong > 30 and buried >= 1 and buried == s.graves.size() and bad == 0 and ["gym", "flex", "salon", "glow", "barber", "trim", "flirt", "coy"].all(func(k): return says.get(k, 0) > 0)
	print("%s age %d: flirts %d, hair done %d, fish %d, fittest %d, buried %d of %d, daughters flirting %d, couples %d, people %d, %.2f ms/step\n     said %s" % ["ok  " if fine else "FAIL", e, n.get("flirt", 0), n.get("glam", 0), n.get("fish", 0), strong, buried, s.graves.size(), bad, s.folk().filter(func(u): return u.mate >= 0).size() / 2, s.folk().size(), (Time.get_ticks_msec() - t0) / 6000.0, says]); quit(0 if fine else 1)
func time_bad(s: Sim, u: U) -> bool: return s.time < u.chat and (u.name in D.DAUGHTERS or not u.grown())
