extends SceneTree
## What people die of when nobody is minding them. SAVE= a village, MIN= minutes, BOT=1 to have it minded, PRICE= food price
func _init() -> void:
	var s := Sim.new(); seed(4)
	if OS.has_environment("SAVE"): s.restore(FileAccess.open(OS.get_environment("SAVE"), FileAccess.READ).get_var())
	else: s.new_game(3, 103, false, true)
	if OS.has_environment("PRICE"): s.price = int(OS.get_environment("PRICE"))
	var how := {}; var t := 0; var clock := Time.get_ticks_msec(); var line := ""
	while t < float(OS.get_environment("MIN")) * 600 and Time.get_ticks_msec() - clock < 48000:
		if OS.get_environment("BOT") == "1" and t % 20 == 0: Bot.act(s)
		s.step(0.1); t += 1
		for e in s.events:
			if e.e == "note" and ", aged " in e.text: var w: String = e.text.split(", aged ")[0]; w = w.substr(w.find(" ") + 1); how[w] = how.get(w, 0) + 1
		s.events.clear()
		if t % 1200 == 0: line += " %d" % s.folk().size()
	var g := s.grown()
	print("%s ppl%s | born %d died %s | cemeteries %d graves %d, meals %d hungry %d thirsty %d, homes free %s, over 48: %d, kids %d, mood %d" % [OS.get_environment("SAVE").get_file(), line, s.born, how, s.of("cemetery").size(), s.graves.size(), s.meals(), g.filter(func(u): return u.food < 20).size(), g.filter(func(u): return u.water < 20).size(), s.empty_hut() != null, g.filter(func(u): return u.age >= 48).size(), s.folk().size() - g.size(), Long.mood(s)])
	quit()
