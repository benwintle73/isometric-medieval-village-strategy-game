extends SceneTree
func _init() -> void:
	var s := Sim.new(); seed(4); s.restore(FileAccess.open(OS.get_environment("SAVE"), FileAccess.READ).get_var()); var c := {}
	for b in s.sites: c[b.type] = c.get(b.type, 0) + 1
	while s.folk().size() < 150 : var u := s._folk(s.folk().size() % 2 == 0, s._free_near(s.start)); u.age = 25; u.food = 60.0
	print(c, " price ", s.price, " era ", s.era); var t := 0; var k := Time.get_ticks_msec(); var made := {}
	while t < 6000 and Time.get_ticks_msec() - k < 48000:
		var was := {}; for b in s.sites: was[b.id] = b.stock
		s.step(0.1); t += 1; s.events.clear()
		for b in s.sites: if b.stock > was.get(b.id, 0): made[b.type] = made.get(b.type, 0) + b.stock - was.get(b.id, 0)
		if t % 600 == 0: print("%ds ppl %d meals %d avg food %d hungry %d larder %s made %s" % [t / 10, s.folk().size(), s.meals(), s.folk().reduce(func(a, u): return a + u.food, 0.0) / s.folk().size(), s.folk().filter(func(u): return u.food < 20).size(), s.larder, made])
	quit()
