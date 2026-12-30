extends SceneTree
# nobody jigs back and forth on one spot. M=mission (0 is the endless village), R=seed
func _init() -> void:
	var sd := int(OS.get_environment("R")); seed(sd); var n := int(OS.get_environment("M")); var s := Sim.new(); s.hard = 1; if n == 0: s.new_game(3, sd, true, true)
	else: s.new_game(n, sd)
	var hist := {}; var tally := {}; var shown := {}; var t0 := Time.get_ticks_msec(); var st := 0
	while Time.get_ticks_msec() - t0 < 50000 and s.result == "" and s.time < 3600:
		if st % 20 == 0: Bot.act(s)
		s.step(0.1); st += 1; s.events.clear()
		for u in s.units:
			if not u.alive or u.inside >= 0: hist.erase(u.id); continue
			var h: Dictionary = hist.get(u.id, {"p": u.pos, "d": Vector2.ZERO, "rev": [], "t": []}); hist[u.id] = h
			var d: Vector2 = u.pos - h.p; h.p = u.pos
			if d.length() > 0.004 and d.length() < 1.0:
				if h.d.dot(d) < 0 and h.d.normalized().dot(d.normalized()) < -0.5: h.rev.append([s.time, u.pos])
				h.d = d
			var f: Vector2 = u.face
			if h.has("f") and h.f.dot(f) < -0.4 and d.length() <= 0.004: h.t.append([s.time, u.pos])
			h.f = f
			for k in ["rev", "t"]:
				var a: Array = h[k]
				while a.size() and a[0][0] < s.time - 6.0: a.pop_front()
				if a.size() >= 5 and a[0][1].distance_to(a[-1][1]) < 1.2:
					var key := "%s %s | job %s | task %s | %s | anim %s" % [k, u.kind, u.job, u.task.get("k", "-"), u.doing, u.anim]
					tally[key] = tally.get(key, 0) + 1; a.clear()
					if shown.get(key, 0) < 1: shown[key] = 1; print("  %d %s %s pos %s goal %s path %d task %s foe %d" % [s.time, key, u.name, u.pos, u.goal, u.path.size(), str(u.task).left(140), u.foe])
	print("== M%d r%d %ds folk %d units %d" % [n, sd, s.time, s.folk().size(), s.units.size()])
	var ks := tally.keys(); ks.sort_custom(func(a, b): return tally[a] > tally[b])
	var most: int = tally[ks[0]] if ks.size() else 0; print("%s nobody jigs on the spot, %d at most of one sort" % ["ok  " if most < 12 else "FAIL", most])
	for k in ks.slice(0, 14): print("%5d  %s" % [tally[k], k])
	quit()
