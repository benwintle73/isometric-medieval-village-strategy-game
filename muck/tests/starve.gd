extends SceneTree
## Who starves with food in store, and what they were doing. SAVE= MIN=
func _init() -> void:
	var s := Sim.new(); seed(4); s.restore(FileAccess.open(OS.get_environment("SAVE"), FileAccess.READ).get_var()); var said := 0; var t := 0; var clock := Time.get_ticks_msec()
	while t < float(OS.get_environment("MIN")) * 600 and Time.get_ticks_msec() - clock < 70000 and said < 14:
		s.step(0.1); t += 1; s.events.clear()
		if t % 10 == 0:
			for u in s.folk():
				if (u.food <= 0 or u.water <= 0) and u.hp < 12 and u.hp > 11.5:
					said += 1; print("t%d %s age %d food %d water %d hp %d job '%s' task %s order %s doing '%s' path %d at %s home %s | meals %d gold %d price %d ppl %d | %s" % [t / 10, u.name, u.age, u.food, u.water, u.hp, u.job, u.task, u.order, u.doing, u.path.size(), u.pos, u.home, s.meals(), s.gold, s.price, s.folk().size(), s.sites.filter(func(b): return b.stock > 0).map(func(b): return "%s %d%s" % [b.type, b.stock, "" if s._reach(u.pos, b.mid()) else " CUT OFF"])])
	quit()
