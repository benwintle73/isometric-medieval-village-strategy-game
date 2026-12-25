extends SceneTree
## Plays the whole mission through the same commands the interface uses.
## STRAT = none | bell | guard | hoard ; SEED = n ; V = 1 for the log.
var s: Sim
var verbose := false
func _init() -> void:
	var bot = load("res://tests/bot.gd").new()
	s = Sim.new()
	bot.s = s
	s.new_game(int(OS.get_environment("SEED")) if OS.get_environment("SEED") else 7)
	verbose = OS.get_environment("V") == "1"
	var st := OS.get_environment("STRAT")
	var last := -1
	var idle := 0.0; var tot := 0.0
	while s.result == "" and s.day() < 17:
		bot.think(st)
		s.step(0.1)
		if s.frac() < 0.6:
			for v in s.living():
				if s.can_work(v): tot += 1; idle += 1 if v.status == "Nothing to do" else 0
		if verbose:
			for e in s.events: if e.e == "log": print("   d%d %.2f [%s] %s" % [s.day(), s.frac(), e.k, e.text])
		s.events.clear()
		if s.day() != last:
			last = s.day()
			var pl := {}
			for f in bot.fields(): for p in f.plots: pl[p.s] = pl.get(p.s, 0) + 1
			if verbose: print("== d%d %s meals %d(%d) timber %d coin %d hh %s %s | %s" % [last, Defs.SEASONS[s.season()], s.total_meals(), s.market_meals(), s.stored("timber"), s.coin, str(s.households.map(func(h): return h.coin)), str(pl), " ".join(s.living().map(func(v): return "%s f%d h%d r%d" % [v.name.left(3), v.food, v.health, v.rest]))])
	print("%s seed %s: %s (%s) meals %d barn %d alive %d idle %.0f%% %s wd %d\n   %s" % [st, OS.get_environment("SEED"), s.result.to_upper(), s.result_why, s.total_meals(), s.first("barn", false).hp, s.starters_alive(), 100 * idle / maxf(tot, 1), s.stats, s.watchdog_hits, bot.did])
	quit()
