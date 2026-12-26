extends SceneTree
## Cows being led in while everybody else comes and goes: how long people are stuck. E=age SEED
func _init() -> void:
	var tot := 0.0; var worst := 0.0; var walk := 0.0; var pen := 0; var out := ""; var where := {}
	for sd in 4:
		seed(4); var s := Sim.new(); s.new_game(3, 7 + sd + int(OS.get_environment("SEED")), true, true); s.gold = 3000; s.era = int(OS.get_environment("E"))
		for i in 6: s.step(0.1)
		for k in ["pasture", "pasture", "field", "bakery"]:
			s.wood = 999; s.stone = 999
			for i in 1600: var t := Vector2i(s.start + Vector2.from_angle(i * 2.4) * 0.5 * sqrt(i)); if s.can_place(k, t) == "": s._put(k, t, true).style = s.era; break
		for i in 6: s._folk(i % 2 == 0, s._free_near(s.start)).age = 24.0
		for i in 5: var c := s._spawn("cow", s._free_near(s.start + Vector2(5, 2))); c.home = -1; c.wait = 0
		var was := {}; var stuck := {}; var t0 := 0.0
		for t in 2400:
			for u in s.folk(): u.food = maxf(u.food, 50); u.water = maxf(u.water, 50)
			s.step(0.1); s.events.clear()
			for u in s.units:
				if not u.alive or u.inside >= 0 or u.kind == "wolf": continue
				var trying: bool = u.anim == "walk"
				if u.anim == "walk": walk += 0.1
				if trying and was.has(u.id) and u.pos.distance_to(was[u.id]) < 0.05: stuck[u.id] = stuck.get(u.id, 0.0) + 0.1; tot += 0.1; worst = maxf(worst, stuck[u.id]); var k := "%s/%s" % [u.kind, u.task.get("k", "-")]; where[k] = where.get(k, 0.0) + 0.1
				else: stuck[u.id] = 0.0
				was[u.id] = u.pos
			if t0 == 0.0 and s.cows().all(func(c): return c.home >= 0): t0 = t * 0.1
		pen += s.cows().filter(func(c): return c.home >= 0).size(); out += " %.0f" % t0
	for k in where: where[k] = snappedf(where[k], 0.1)
	print("%s stuck %.0f s of %.0f walked, longest %.1f s, cows in %d, all in by%s s  %s" % ["ok  " if worst < 2.5 and tot < walk * 0.03 else "FAIL", tot, walk, worst, pen, out, where]); quit()
