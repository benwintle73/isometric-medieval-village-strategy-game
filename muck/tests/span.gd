extends SceneTree
## Bridges: they go bank to bank, nobody ever steps through a rail, and they can be turned, moved, widened and taken away. SEED=n
var bad := []; var s: Sim
func want(what: String, ok: bool) -> void: if not ok: bad.append(what)
func build() -> void:
	for t in 4000:
		if s.digs.is_empty(): return
		s.step(0.1); s.events.clear()
		for u in s.folk(): u.food = maxf(u.food, 70); u.water = maxf(u.water, 70)
	want("left undone %s" % s.digs, false)
func _init() -> void:
	seed(9); s = Sim.new(); s.new_game(3, 71 + int(OS.get_environment("SEED")), true, true); s.gold = 9999; s.wood = 900
	for i in s.fog.size(): s.fog[i] = 1
	for i in 14: s._folk(i % 2 == 0, s._free_near(s.start)).age = 24.0
	# a river two wide and as straight as a ruler, then one on the slant, off to one side of the houses
	var c := Vector2i(s.start) + Vector2i(0, 7); var wet := []
	for x in range(-9, 10): for y in 2: wet.append(c + Vector2i(x, y + (maxi(0, x - 3) / 1 if x > 3 else 0)))
	for t in wet:
		for y in range(-3, 5): var q: Vector2i = t + Vector2i(0, y); if s.res_at(q) != "": s.terrain[q.y * D.S + q.x] = Sim.GRASS; s._a.set_point_solid(q, false)
		var o := s.at(t); if o: s.sites.erase(o); s._block(o, false)
	for t in wet: if s.ground(t) != Sim.WATER: River.done(s, t, "dig")
	for t in s.beds.keys(): s.beds[t] = 1.0
	for i in 60: River.flow(s, 0.4)
	# across
	var at := c + Vector2i(-4, 0); var o := Span.best(s, at); want("no way across: %s" % o.get("e", ""), not o.has("e"))
	if not o.has("e"):
		want("wrong way %d" % o.d, o.d == 1 and o.t.size() == 2); Span.put(s, o); build(); var w := Span.whole(s, at); want("not whole %s" % [w], w.size() == 2)
		want("turned along a river", Span.plan(s, at, 0, 1, w).has("e"))
		o = Span.plan(s, at, 1, 2, w); want("no wider", o.get("w", 0) == 2); Span.put(s, o, w); build(); w = Span.whole(s, at); want("wide %s" % [w], w.size() == 4 and Span.width(w, 1) == 2)
		want("a rail down the middle", w.all(func(t): return w.all(func(q): return (t - q).length_squared() != 1 or not Span.rail(s, t, q - t))))
		want("rails %d" % rails(w), rails(w) == 4)
		o = Span.plan(s, at, 1, 1, w); Span.put(s, o, w); build(); w = Span.whole(s, at); want("no narrower %s" % [w], w.size() == 2 and s.terrain.count(Sim.BRIDGE) == 2)
		var wood := s.wood; var to := c + Vector2i(1, 1); o = Span.best(s, to, 1, w, 1); want("cannot move", not o.has("e")); Span.put(s, o, w); build()
		want("did not move", Span.whole(s, to).size() == 2 and s.terrain.count(Sim.BRIDGE) == 2 and not Span.here(s, at)); w = Span.whole(s, to)
		want("dug where it lands", River.why(s, to + Vector2i(0, 1), "dig") != ""); want("built where it lands", s.can_place("hut", to + Vector2i(0, 1)) != "")
	# on the slant, either way will do
	var sl := c + Vector2i(6, 3); var turned := false; var a := Span.plan(s, sl, 0); var b := Span.plan(s, sl, 1)
	if not a.has("e") and not b.has("e"): Span.put(s, a); build(); Span.put(s, b, Span.whole(s, sl)); build(); turned = s.turns.get(sl, -1) == 1 and Span.whole(s, sl).size() == b.t.size(); want("would not turn", turned)
	# a mess left by an old save: four side by side, and nobody knows which way they go
	var old := range(-8, -4).map(func(x): return c + Vector2i(x, 0)) + range(-8, -4).map(func(x): return c + Vector2i(x, 1))
	for t in old: s.terrain[t.y * D.S + t.x] = Sim.BRIDGE; s._a.set_point_solid(t, false); s.turns.erase(t)
	var half := c + Vector2i(-1, 1); s.terrain[half.y * D.S + half.x] = Sim.BRIDGE
	var d := s.save(); d.erase("turns"); s = Sim.new(); want("would not open", s.restore(d)); want("old ones face %s" % [old.map(func(t): return s.turns.get(t, -1))], old.all(func(t): return s.turns.get(t, -1) == 1)); want("half a bridge left %s" % [Span.whole(s, half)], Span.whole(s, half).size() == 2 and s.open(half - Vector2i(0, 1))); want("old not one", Span.whole(s, old[0]).size() == 8)
	# everybody walks about, and over
	var last := {}; var over := 0; var thru := 0
	for i in 6000:
		if i % 60 == 0: for u in s.folk(): if u.inside < 0: var g := s._free_near(Vector2(c) + Vector2(s.dice.randf_range(-9, 9), 6.0 if (i / 60 + u.id) % 2 else -4.0)); s.order([u.id], g)
		s.step(0.05); s.events.clear()
		for u in s.units:
			var t := Vector2i(u.pos); var f: Vector2i = last.get(u.id, t); last[u.id] = t
			if u.inside >= 0 or not u.alive or f == t or (t - f).length_squared() > 2: continue
			if s.ground(t) == Sim.BRIDGE: over += 1
			for q in [[f, t], [t, f]]: if s.ground(q[0]) == Sim.BRIDGE: for ax in [Vector2i(q[1].x - q[0].x, 0), Vector2i(0, q[1].y - q[0].y)]: if ax != Vector2i.ZERO and Span.rail(s, q[0], ax): thru += 1
	want("through a rail %d times" % thru, thru == 0); want("nobody crossed", over > 20)
	Span.put(s, {}, Span.whole(s, old[0])); build(); want("not taken away", not Span.here(s, old[0]))
	print("%s crossed %d, turned %s, %s" % ["ok  " if bad.is_empty() else "FAIL", over, turned, bad]); quit()
func rails(w: Array) -> int: return w.reduce(func(n, t): return n + River.ROUND.slice(0, 4).filter(func(a): return Span.rail(s, t, a)).size(), 0)
