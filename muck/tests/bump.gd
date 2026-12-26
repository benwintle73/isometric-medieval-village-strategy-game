extends SceneTree
## Who is standing in whom, and how long a tick takes. SAVE= a village, or a new one
func _init() -> void:
	var s := Sim.new(); seed(4)
	if OS.has_environment("SAVE"): s.restore(FileAccess.open(OS.get_environment("SAVE"), FileAccess.READ).get_var())
	else: s.new_game(3, 103, false, true)
	var pairs := {}; var looks := 0; var t := 0; var clock := Time.get_ticks_msec(); var ms := 0; var em := 0; var ppl := s.folk().size()
	while t < 6000 and Time.get_ticks_msec() - clock < 45000:
		if t % 20 == 0: Bot.act(s)
		var a := Time.get_ticks_usec(); s.step(0.1); ms += Time.get_ticks_usec() - a; var e0 := Time.get_ticks_usec(); s.bodies.s = s; if not OS.has_environment("RAW"): s.bodies.ease(0.1)
		em += Time.get_ticks_usec() - e0; t += 1; s.events.clear()
		if t % 5: continue
		looks += 1; var out := s.units.filter(func(u): return u.alive and u.inside < 0 and Bodies.SHAPE.has(u.kind))
		for i in out.size(): for j in range(i + 1, out.size()):
			var u: U = out[i]; var o: U = out[j]; if s.bodies.at(u).distance_squared_to(s.bodies.at(o)) > 6.0: continue
			var q := Bodies.shape(o); var p := Bodies.shape(u); var x := s.bodies.near(o, q, s.bodies.at(u)); var y := s.bodies.near(u, p, x); x = s.bodies.near(o, q, y)
			if q[0] + p[0] - x.distance_to(y) > 0.10: var k := "%s-%s" % ([u.kind, o.kind] if u.kind < o.kind else [o.kind, u.kind]); pairs[k] = pairs.get(k, 0) + 1
	print("%s ticks %d, %.2f ms each, people %d>%d, meals %d, easing %.2f ms, overlaps per 100 looks: %s" % [OS.get_environment("SAVE").get_file(), t, ms / 1000.0 / t, ppl, s.folk().size(), s.meals(), em / 1000.0 / t, pairs.keys().map(func(k): return "%s %.1f" % [k, 100.0 * pairs[k] / looks])]); quit()
