extends SceneTree
## A new endless village, played by the bot. Every two minutes: people, meals, gold, what died, sites unfinished for over 90 s
func _init() -> void:
	var s := Sim.new(); seed(int(OS.get_environment("SEED"))); s.new_game(3, 100 + int(OS.get_environment("SEED")), false, true)
	var c := Time.get_ticks_msec(); var t := 0; var bad := {}; var un := {}; var slow := {}; var src := {}; var g := 0
	while Time.get_ticks_msec() - c < 80000 and t < 24000:
		if t % 20 == 0: Bot.act(s)
		g = s.gold; var e := s.earned; s.step(0.1); t += 1; src["earned"] = src.get("earned", 0) + s.earned - e; src["other"] = src.get("other", 0) + (s.gold - g) - (s.earned - e)
		for v in s.events: if v.e == "note" and v.kind == "bad": for q in ["starved", "thirst", "old age", "killed", "eaten", "has left", "too late", "turnips", "not enough", "planned"]: if q in v.text: bad[q] = bad.get(q, 0) + 1
		s.events.clear()
		for b in s.sites:
			if b.done: continue
			un[b.id] = un.get(b.id, 0.0) + 0.1; if un[b.id] > 90: slow[b.type + str(b.id)] = int(un[b.id])
		if t % 2400 == 0: print("%ds era %d people %d meals %d gold %d wood %d stone %d sites %d mood %d %s slow builds %s gold from people %s else %s" % [t / 10, s.era, s.folk().size(), s.meals(), s.gold, s.wood, s.stone, s.sites.size(), Long.mood(s), bad, slow, src.earned, src.other])
	quit()
