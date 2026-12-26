extends SceneTree
## Rules that must never break, watched every tick over long games: fences hold, and people keep to their own
func _init() -> void:
	var bad := 0
	var forever := OS.has_environment("LONG")
	for n in [1, 2, 5] if not forever else [3]:
		seed(n); var s := Sim.new(); s.new_game(n, 100 + n + int(OS.get_environment("SEED"))); s.free = true
		if forever: s = Sim.new(); s.new_game(3, 7 + int(OS.get_environment("SEED")), true, true)
		var broke := 0; var out := 0; var wrong := {}; var couples := {}; var young := 0; var seen_ := {}
		for t in (12000 if not forever else 9000):
			if t % 20 == 0: Bot.act(s)
			var was := {}; for u in s.units: was[u.id] = Vector2i(u.pos)
			var pens := s.of("pasture", false).size()
			s.step(0.1); s.events.clear()
			for u in s.units:
				if not u.alive: continue
				var a: Vector2i = was.get(u.id, Vector2i(u.pos)); var b := Vector2i(u.pos)
				if a != b and pens == s.of("pasture", false).size() and (b - a).length_squared() <= 2 and u.inside < 0 and s._a.through(a, b) and s._by_foot(a) and not s.sites.any(func(q): return not q.begun and Rect2i(q.tile, Vector2i(q.w, q.h)).grow(1).has_point(a)):      # pegs and string are not a fence.      # the fence has only just shut them in or out? Then they may climb it
					broke += 1
					if broke < 5: print("     %s %s->%s goal %s task %s pos %s path %s home %d" % [u.kind, a, b, u.goal, u.task, u.pos, u.path.slice(0, 2), u.home], s.of("pasture").map(func(q): return [q.id, q.tile]))
				if u.kind == "cow" and u.home >= 0 and u.lure < 0 and u.hold.x >= 0 and s.site(u.home) and Rect2i(s.site(u.home).tile, Vector2i(5, 4)).has_point(a) and not Rect2i(s.site(u.home).tile, Vector2i(5, 4)).has_point(b): out += 1
				if u.kind == "folk": seen_[u.name] = true
				if u.kind == "folk" and u.mate >= 0 and s.unit(u.mate):
					var v := s.unit(u.mate); couples[u.name + " + " + v.name] = true
					if u.age < 18.0 or v.age < 18.0: young += 1
					for c in D.COUPLES: for me in 2: if u.name == c[me] and v.name != c[1 - me]: wrong[u.name + " + " + v.name] = true
		var pairs_ := couples.keys().filter(func(k): return k.begins_with("Ben") or k.begins_with("Nathan") or k.begins_with("Sonia") or k.begins_with("Hayley"))
		var fine: bool = broke == 0 and out == 0 and wrong.is_empty() and young == 0 and "Ben + Sonia" in pairs_
		if not fine: bad += 1
		print("%s mission %d: through fences %d, cows out %d, wrong pairs %s, too young %d, %s, %d couples, daughters %s, people %d" % ["ok  " if fine else "FAIL", n, broke, out, wrong.keys(), young, pairs_, couples.size() / 2, D.DAUGHTERS.filter(func(d): return seen_.has(d)), s.folk().size()])
	quit(bad)
