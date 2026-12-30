extends SceneTree
func _init() -> void:
	seed(int(OS.get_environment("R")) if OS.has_environment("R") else 1)
	var ms := OS.get_environment("M").split(" ", false)
	for k in ms:
		var s := Sim.new(); s.hard = int(OS.get_environment("HARD")) if OS.has_environment("HARD") else 1; s.new_game(int(k), int(OS.get_environment("SEED")) if OS.has_environment("SEED") else -1)
		var t := 0
		var log_ := ""
		while s.result == "" and s.time < 2400 and Time.get_ticks_msec() < 54000:
			if t % 20 == 0 and OS.get_environment("IDLE") == "": Bot.act(s)
			s.step(0.1); t += 1
			for e in s.events: if e.e == "note" and OS.has_environment("V"): print("  %4d %s" % [s.time, e.text])
			s.events.clear()
			if t % 1200 == 0: log_ += " | %ds ppl %d (%d) cows %d gold %d meals %d mood %d job %d" % [s.time, s.folk().size(), s.grown().size(), s.tame(), s.gold, s.meals(), (s.folk().reduce(func(a, u): return a + u.mood, 0.0) / maxf(1, s.folk().size())), s.folk().filter(func(u): return u.job != "").size()]
		print("M%s %s %ds born %d died %d kills %s%s" % [k, (s.result + (" stars %d day %d mood %d" % [Quest.stars(s), s.day() + 1, Long.mood(s)] if s.quest.size() else "")) if s.result else ("TIMEOUT" if s.time >= 2400 else "not finished in a minute,"), s.time, s.born, s.died, s.kills, (" wants %s" % [s.m().goal.map(func(g): return s.goal_text(g))] if s.result != "win" else "") + log_])
	quit()
