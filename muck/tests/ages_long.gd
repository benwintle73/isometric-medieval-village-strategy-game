extends SceneTree
## Nothing but time: people fed, no raids. How many are born and die, and who is left. SAVE= DAYS= OUT=
func _init() -> void:
	seed(4); var s := Sim.new(); s.restore(FileAccess.open(OS.get_environment("SAVE"), FileAccess.READ).get_var()); var clock := Time.get_ticks_msec(); var d0 := s.day(); var last := -1; var b0 := s.born; var x0 := s.died
	while s.day() < d0 + int(OS.get_environment("DAYS")) and Time.get_ticks_msec() - clock < 85000:
		s.raid_t = 900; s.war = {"next": s.time + 9999, "n": 0, "told": false, "on": false, "took": 0, "gold": 0, "fell": 0}; s.caller = {}; s.dead_n = s.day()
		for u in s.folk(): u.food = maxf(u.food, 60); u.water = maxf(u.water, 60)
		for b in s.sites: if b.type == "coop": b.stock = maxi(b.stock, 60)
		s.step(1.0); s.events.clear()
		if s.day() != last and s.day() % 4 == 0: last = s.day(); var f := s.folk(); print("day %d people %d children %d over 48: %d couples who could %d | since: born %d died %d" % [s.day(), f.size(), f.filter(func(u): return u.age < 18).size(), f.filter(func(u): return u.age >= 48).size(), f.filter(func(u): return u.girl and u.mate >= 0 and u.age < 48 and u.age >= 18).size(), s.born - b0, s.died - x0]); b0 = s.born; x0 = s.died
	if OS.has_environment("OUT"): FileAccess.open(OS.get_environment("OUT"), FileAccess.WRITE).store_var(s.save())
	quit()
