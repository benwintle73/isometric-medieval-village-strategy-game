extends SceneTree
## A new player who does what the hint button says, eight seconds after it says it, and nothing else. Prints what happened when, in real seconds at normal speed
func spot(s: Sim, k: String) -> Vector2i:
	for i in 900: var t := Vector2i((s.start + Vector2.from_angle(i * 2.4) * 0.45 * sqrt(i) - Vector2(D.B[k].w, D.B[k].h) * 0.5).round()); if s.can_place(k, t) == "": return t
	return Vector2i(-1, -1)
func _init() -> void:
	var pace: float = load("res://main.gd").PACE[3]; var s := Sim.new(); s.new_game(0); var hint := ""; var since := 0.0; var quiet := 0.0; var gaps := []; var last := ""; var done := {}
	var say := func(x: String): print("%5.0fs  %s" % [s.time / pace, x])
	while s.result == "" and s.time / pace < 900:
		var a := Hud.advice(s, false); var h: String = a[0]
		if h != hint:
			if hint == "" and quiet > 15: gaps.append(int(quiet)); say.call("   (nothing suggested for %d s)" % quiet)
			hint = h; since = 0.0; quiet = 0.0
			if h != "": say.call("HINT %s" % h)
		if s.star.get("state", "") == "in" and s.star.answer == "" and OS.has_environment("ANS"): Maureen.answer(s, OS.get_environment("ANS"))
		since += 0.1 / pace; if h == "": quiet += 0.1 / pace
		if h != "" and since > 8.0 and since < 90.0:
			var d: String = a[1]; since = 100.0
			if d.begins_with("place:"): var e := s.place(d.substr(6), spot(s, d.substr(6))); say.call("  did it %s" % e)
			elif d.begins_with("gather:"): s.mark_near(s.start, d.substr(7), 5); say.call("  marked 5")
			elif d in ["maureen", "first"]:
				if s.star.tries == 0: var w: U = s.grown().filter(func(q): return not q.order)[0]; s.order([w.id], Maureen.cow(s).pos, s.star.id); say.call("  sent %s for Maureen" % w.name)
				else: say.call("  tried %s (about %d meals, have %d): %s" % [OS.get_environment("HOW"), Maureen.price(s), s.meals(), Maureen.attempt(s, OS.get_environment("HOW"))])
				since = 0.0
			elif d == "grow": for q in s.growth(): say.call("  %s %s" % [q[0], q[1]])
			elif d == "herd":
				var c := s.cows().filter(func(q): return q.home < 0 and q.lure < 0 and s.seen(Vector2i(q.pos))); var u: U = s.grown().filter(func(q): return not q.order)[0]
				s.order([u.id], c[0].pos, c[0].id); say.call("  sent %s for %s" % [u.name, c[0].name]); since = 0.0
		s.step(0.1)
		for e in s.events: if e.e == "note": say.call("NOTE %s" % e.text)
		s.events.clear()
		var g := "people %d/7, cows %d/4" % [s.folk().size(), s.tame()]
		if g != last: last = g; say.call(">>> " + g)
	if hint == "" and quiet > 15: gaps.append(int(quiet))
	say.call("%s. Quiet stretches: %s" % [s.result, gaps]); quit()
