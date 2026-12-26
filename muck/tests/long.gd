extends SceneTree
## The endless village, played by the bot. R which game, YEARS how long, V=1 for the news
func _init() -> void:
	seed(int(OS.get_environment("R")) if OS.has_environment("R") else 1)
	Long.hurry = 5.2; var s := Sim.new(); s.new_game(3, 100 + randi() % 1000, false, true); var end := float(OS.get_environment("YEARS") if OS.has_environment("YEARS") else "150") / D.AGE
	var t := 0; var clock := Time.get_ticks_msec(); var worst := 0; var kinds := {}; var lost := 0; var dry := 0.0; var kept: Array = []
	while s.time < end and Time.get_ticks_msec() - clock < 52000:
		if t % 20 == 0 and OS.get_environment("IDLE") == "": s.price = 1; Bot.act(s)
		var a := Time.get_ticks_usec(); s.step(0.1); worst = maxi(worst, Time.get_ticks_usec() - a); t += 1
		if s.jobs.is_empty(): dry += 0.1
		for e in s.events:
			if e.e == "note" and ": done." in e.text: var k: String = e.text.split(":")[0]; kinds[k] = kinds.get(k, 0) + 1
			if e.e == "note" and "too late" in e.text: lost += 1
			if e.e == "note" and OS.has_environment("V"): print("  %4d %s" % [s.year(), e.text])
		s.events.clear()
		if t == 9000: var c := Sim.new(); var ok := c.restore(bytes_to_var(var_to_bytes(s.save()))); print("saved and back: ", ok and c.long and c.jobs == s.jobs and c.era == s.era and c.folk().size() == s.folk().size())
		if OS.has_environment("DUMP") and t % 100 == 0 and s.year() in [36, 80, 130, 149] and (s.year() / 45) not in kept: kept.append(s.year() / 45); var f := FileAccess.open("%s/age%d.sav" % [OS.get_environment("DUMP"), s.year() / 45], FileAccess.WRITE); f.store_var(s.save()); f.close()
		if t % 3000 == 0: print("R%s year %d %s era %d ppl %d (%d) couples %d cows %d gold %d meals %d mood %d sites %d styles %s jobs %d ms/step %.1f worst %.0f" % [OS.get_environment("R"), s.year(), s.rank, s.era, s.folk().size(), s.grown().size(), s.grown().filter(func(u): return u.mate >= 0).size() / 2, s.tame(), s.gold, s.meals(), Long.mood(s), s.sites.size(), range(4).map(func(q): return s.sites.filter(func(b): return b.style == q).size()), s.jobs_done, (Time.get_ticks_msec() - clock) / float(t), worst / 1000.0]); worst = 0
	print("R%s end year %d, died %d, jobs %s, missed %d, no job for %ds, open %s %s" % [OS.get_environment("R"), s.year(), s.died, kinds, lost, dry, s.jobs.map(func(j): return "%s %d/%d" % [Long.label(j), Long.count(s, j), j.n]), s.result])
	quit()
