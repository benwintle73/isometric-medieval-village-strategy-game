extends SceneTree
## Turning buildings round, laying paths, filling in rivers, and pulling the lot down again
var s: Sim
var bad := 0
func ok(what: String, fine: bool) -> void:
	if not fine: bad += 1
	print(("ok    " if fine else "FAIL  ") + what)
func run(t: float, f: Callable) -> bool:
	for i in int(t / 0.1):
		s.step(0.1); s.events.clear(); if f.call(): return true
		s.gold = maxi(s.gold, 50000); s.wood = 9000
		for u in s.folk(): u.food = maxf(u.food, 60.0); u.water = maxf(u.water, 60.0)
	return false
func spot(k: String, turn := 0) -> Vector2i:
	for i in 5200: var q := Vector2i(s.start + Vector2.from_angle(i * 2.4) * 0.45 * sqrt(i)); if s.can_place(k, q, false, false, turn) == "": return q
	return Vector2i(-1, -1)
func fresh(n := 0) -> void:
	seed(6); s = Sim.new(); s.new_game(3, 31 + n, true, true); s.gold = 90000; s.wood = 9000; s.stone = 9000; for i in 6: s.step(0.1)
	for i in s.fog.size(): s.fog[i] = 1
	for i in 12: s._folk(i % 2 == 0, s._free_near(s.start)).age = 24.0
func _init() -> void:
	fresh(int(OS.get_environment("SEED")) if OS.has_environment("SEED") else 0)
	for k in D.B: for t in 4:      # the door is outside, against the wall, and the right size
		var n := Site.span(k, t); var r := Rect2i(Vector2i(10, 10), n); var d := Site.door_of(k, Vector2i(10, 10), t)
		if r.has_point(d) or not r.grow(1).has_point(d) or t == 0 and d != Vector2i(10 + D.B[k].w / 2, 10 + D.B[k].h): ok("door of %s turned %d is at %s" % [k, t, d], false)
	for k in ["bakery", "pub", "sty", "hut", "gym", "hospital", "playground", "cemetery"]:
		for t in [1, 2, 3]:
			var q := spot(k, t); if q.x < 0: ok("room for %s %d" % [k, t], false); continue
			var e := s.place(k, q, t); for i in 6: if e != "": q = spot(k, t); e = s.place(k, q, t)      # it looks from wherever somebody happens to be
			if e != "": ok("%s: %s" % [k, e], false); continue
			var b: Site = s.sites[-1]
			var up := await_built(b); if not up or not s._reach(s.start, Vector2(b.door())): print("     ", k, " done ", b.done, " begun ", b.begun, " work ", b.work, " door ", b.door(), " open ", s.open(b.door()), " start ", s.start, s.open(Vector2i(s.start)), " door on ", s.ground(b.door()), " feast ", s.feast.get("tile"), " folk ", s.folk().size(), " tasks ", s.folk().slice(0, 6).map(func(u): return u.task.get("k", "")), s.night())
			ok("%s facing %d is built from its own side" % [k, t], up and s.at(b.door()) != b and (s._reach(s.start, Vector2(b.door())) or not s.open(b.door())))
			if k == "sty": print("     ", b.tile, b.w, b.h, Farm.beasts(s, b).map(func(u): return [u.pos, u.hold, u.home, u.wait, s.at(Vector2i(u.pos)) != null]), " shut ", range(b.w * b.h).map(func(i): return b.tile + Vector2i(i % b.w, i / b.w)).filter(func(q2): return not s.open(q2)), s.items.filter(func(i): return b.tile.distance_to(Vector2i(i.pos)) < 5.0))
			if k == "hospital": print("     ", s.units.filter(func(u): return u.kind == "doctor").map(func(u): return [u.home, b.id, u.pos, b.door(), u.inside, u.doing]))
			if k == "hospital": var doc := Ward.doctor(s, b.id); ok("its doctor stands by its door", run(90, func(): doc = Ward.doctor(s, b.id); return doc != null and doc.inside < 0 and doc.pos.distance_to(Vector2(b.door()) + Vector2(0.5, 0.5)) < 4.0))
			if k in ["sty"]: ok("its pigs are in it: %s" % [Farm.beasts(s, b).map(func(u): return s.at(Vector2i(u.pos)) == b)], Farm.beasts(s, b).all(func(u): return s.at(Vector2i(u.pos)) == b))
			if k == "playground" and t == 1: s.price = 0
			var was := b.turn; var gold := s.gold; var w := s.turn_site(b)
			ok("%s turns round again: %s" % [k, w if w != "" else "%d to %d" % [was, b.turn]], w != "" or b.turn != was and s.gold == gold and s.sites.has(b) and s.at(b.tile) == b)
			if k == "sty" and w == "": ok("and the pigs with it", Farm.beasts(s, b).all(func(u): return s.at(Vector2i(u.pos)) == b)); ok("and the gate", s._a.gates.get(b.door()) == b.door() - b.out())
			if k in ["bakery", "hospital", "pub"]: s.sell(b.id)
	var d2: Dictionary = s.save(); var z := Sim.new(); z.long = s.long; ok("saved and loaded", z.restore(d2) and z.sites.map(func(b): return [b.turn, b.w, b.h, b.door()]) == s.sites.map(func(b): return [b.turn, b.w, b.h, b.door()]))
	# paths
	var c := Vector2i(s._free_near(s.start + Vector2(0, 5))); var way: Array = []; var before := {}
	for i in 30: var q := c + Vector2i(i % 10, i / 10); before[q] = s.ground(q); if River.mark(s, q, "path") == "": way.append(q)
	ok("a path is marked: %d" % way.size(), way.size() > 5); run(400, func(): return s.digs.is_empty())
	ok("and laid: %d of %d" % [s.laid.size(), way.size()], s.digs.is_empty() and way.all(func(q): return s.ground(q) == Sim.PATH and s.laid.has(q)))
	ok("it is quicker", s._a.get_point_weight_scale(way[0]) < 1.0)
	for q in way: River.mark(s, q, "unpath")
	run(400, func(): return s.digs.is_empty()); ok("and taken up", s.laid.is_empty() and way.all(func(q): return s.ground(q) == (before[q] if before[q] != Sim.TREE and before[q] != Sim.ROCK else Sim.GRASS) and s._a.get_point_weight_scale(q) == 1.0))
	# a river nobody dug
	var pool: Array = []; for y in D.S: for x in D.S: var q := Vector2i(x, y); if s.ground(q) == Sim.WATER: s.fog[y * D.S + x] = 1; pool.append(q)
	pool.sort_custom(func(a, b): return Vector2(a).distance_to(s.start) < Vector2(b).distance_to(s.start)); pool = pool.slice(0, 40)
	var e2: Array = pool.map(func(q): return River.mark(s, q, "fill")).filter(func(w): return w != ""); ok("water that was always there can be filled: %d, %s" % [pool.size(), e2.slice(0, 2)], pool.size() > 0 and e2.is_empty())
	run(900, func(): return s.digs.is_empty()); for q in pool: if s.ground(q) != Sim.GRASS or not s.open(q): print("      ", q, s.ground(q), s.open(q), s.at(q), s.items.filter(func(i): return Vector2i(i.pos) == q))
	ok("and they fill it in, %d left" % s.digs.size(), s.digs.is_empty() and pool.all(func(q): return s.ground(q) == Sim.GRASS and s.open(q)))
	# down it all comes
	for how in [1, 2]:
		for k in ["hut", "pub", "sty"] if how == 1 else ["bakery", "hut", "market", "gym"]:
			var q := spot(k, 1); if q.x < 0: continue
			s.place(k, q, 1); var b: Site = s.sites[-1]; await_built(b); var id := b.id; var g := s.gold
			Wreck.order(s, b); b.fell = how; var near := [0]; var lit := [false]; var inside := [0]
			var gone := run(260, func(): return watch(b, near, lit, inside))
			ok("%s %s: %d on it, %+d gold, %d too close" % [k, "pulled down" if how == 1 else "blown up", near[0], s.gold - g, inside[0]], gone and near[0] > 0 and s.gold >= g + Wreck.pay(b) - 200 and (how == 1 or lit[0] and inside[0] <= 3))
			ok("nobody was hurt and nobody is lost in it", s.units.all(func(u): return u.inside != id)); run(14, func(): return false)
			ok("back to work", not s.units.any(func(u): return u.task.get("k", "") == "cover"))
	print("FAILED %d" % bad if bad else "all good"); quit(bad)
func watch(b: Site, near: Array, lit: Array, inside: Array) -> bool:
	if b.fuse > 0: lit[0] = true; inside[0] = s.units.filter(func(u): return u.alive and (u.inside == b.id or b.fuse < 0.3 and u.kind == "folk" and u.inside < 0 and u.pos.distance_to(b.mid()) < 3.0)).size()
	if b.fuse > 0 and b.fuse < 0.15: for u in s.folk(): if u.pos.distance_to(b.mid()) < 3.0: print("      still here ", u.pos, b.mid(), u.task, u.inside, u.path.size(), " ", u.doing)
	near[0] = maxi(near[0], s.units.filter(func(u): return u.task.get("k", "") in ["fell", "cover"]).size()); return s.site(b.id) == null
func await_built(b: Site) -> bool: return b.type == "field" or run(260, func(): return b.done)
