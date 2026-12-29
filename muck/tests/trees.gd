extends "res://tests/fair.gd"
## Trees planted, grown and felled, over a save, and never across the way in or out
func _init() -> void:
	
	var s := town(5, ["hut", "well", "hut", "coop"])
	var c := Vector2i(s.start); var got := 0; var put: Array = []
	for r in range(3, 14): for y in range(-r, r + 1): for x in range(-r, r + 1):
		if put.size() < 14 and maxi(absi(x), absi(y)) == r and s.ground(c + Vector2i(x, y)) == Sim.GRASS and River.mark(s, c + Vector2i(x, y), "plant") == "": put.append(c + Vector2i(x, y))
	ok("marked %d" % put.size(), put.size() == 14)
	for i in 6000:
		go(s); if s.digs.is_empty(): break
	got = put.filter(func(t): return s.ground(t) == Sim.TREE).size(); ok("planted %d in %.0f s" % [got, s.time], got >= 10 and s.saps.size() == got)
	ok("everybody can still get about", s.folk().all(func(u): return u.inside >= 0 or s._reach(s.start, u.pos)))
	ok("5 trees leaves saplings be", s.mark_near(Vector2(put[0]), "wood", 5) >= 0 and not s.marks.keys().any(func(t): return s.saps.has(t)))
	var d := s.save(); var n := Sim.new(); n.restore(d); ok("saved", n.saps.size() == got and n.ground(s.saps.keys()[0]) == Sim.TREE)
	var t: Vector2i = s.saps.keys()[0]; ok("small", River.size(s, t) < 0.5); s.saps[t] = s.time - 1e4; ok("grown", River.size(s, t) == 1.0)
	s.saps[t] = s.time; var w := s.wood; s._cleared(s.folk()[0], t, "wood"); ok("a sapling gives %d wood" % (s.wood - w), s.wood - w == 1 and not s.saps.has(t))
	print("DONE bad ", bad); quit(bad)
