extends SceneTree
# First milestone: hands-off, does the village sow, reap, haul, eat and reach winter?
func _init() -> void:
	var s := Sim.new()
	s.new_game(int(OS.get_environment("SEED")) if OS.get_environment("SEED") else 7)
	var last := -1
	var t0 := Time.get_ticks_msec()
	while s.result == "" and s.day() < 17:
		s.step(0.1)
		for e in s.events:
			if e.e == "log": print("   d%d %.2f [%s] %s" % [s.day(), s.frac(), e.k, e.text])
		s.events.clear()
		if s.day() != last:
			last = s.day()
			print("day %d %s meals %d (mkt %d) timber %d coin %d | hh %s | %s" % [last, Defs.SEASONS[s.season()], s.total_meals(), s.market_meals(), s.stored("timber"), s.coin, str(s.households.map(func(h): return h.coin)), " ".join(s.living().map(func(v): return "%s f%d h%d" % [v.name.left(3), v.food, v.health]))])
	print("RESULT ", s.result, " ", s.result_why, " ", s.stats, " watchdog ", s.watchdog_hits, " ms ", Time.get_ticks_msec() - t0)
	quit()
