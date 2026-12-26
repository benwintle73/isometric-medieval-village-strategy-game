extends SceneTree
## A year in a village of N people in age E, with as many of everything as the game itself asks for (Long.ask). Does it feed itself?
func put(s: Sim, k: String, n: int) -> void:
	while s.of(k).size() < n:
		s.wood = 999; s.stone = 999; s.gold = 99999; var ok := false
		for i in 5000: var t := Vector2i(s.start + Vector2.from_angle(i * 2.4) * 0.45 * sqrt(i)); if s.can_place(k, t) == "": s._put(k, t, true).style = s.era; ok = true; break
		if not ok: print("no room ", k); return
func _init() -> void:
	var E := int(OS.get_environment("E")); var N := int(OS.get_environment("N")); Long.hurry = 0.0
	var s := Sim.new(); seed(4); s.new_game(3, 103, false, true); s.era = E; s._reveal(s.start, 30)
	for y in range(-22, 23): for x in range(-22, 23): var t := Vector2i(s.start) + Vector2i(x, y); if s.in_map(t) and s.ground(t) in [Sim.TREE, Sim.ROCK]: s.terrain[t.y * D.S + t.x] = Sim.GRASS; s._a.set_point_solid(t, false)
	for b in s.sites: b.style = E
	put(s, "well", ceili(N / 12.0)); put(s, "coop", ceili(N / 6.0)); put(s, "pasture", ceili(N / 14.0)); put(s, "field", ceili(N / 14.0)); put(s, "bakery", ceili(N / 26.0)); put(s, "hut", ceili(N / 3.0 / Long.hold(E)))
	for p in s.of("pasture"): while s.herd(p).size() < 4: s._spawn("cow", p.mid()).home = p.id
	while s.folk().size() < N: s._folk(s.folk().size() % 2 == 0, s._free_near(s.start))
	var hs := s.of("hut"); var i := 0
	for u in s.folk(): u.age = 19.0 + i % 20; if u.home < 0: u.home = hs[i % hs.size()].id
	for u in s.folk(): i += 1; u.age = 12.0 if i % 5 == 0 else 19.0 + i % 20
	var c: Site = s.of("coop")[0]; c.stock = N; s.gold = 1000; s.war = {"next": 1e9, "n": 0, "told": false, "on": false, "took": 0, "gold": 0, "fell": 0}; var e0 := s.earned; var out: Array = []; var dead := {}; var hungry := 0.0; var got := {}; var use := {}; var clk := Time.get_ticks_msec(); var t := 0; var bare := 0.0
	while t < 4800 and Time.get_ticks_msec() - clk < 75000:
		s.raid_t = 1e9; s.guest_t = 1e9; s.call_t = 1e9; s.pox = 1e9; s.job_t = 1e9; s.woo_t = 1e9
		for u in s.folk(): u.baby = 99.0
		var was := {}; for b in s.sites: was[b.id] = b.stock
		s.step(0.1); t += 1
		for b in s.sites: if b.stock > was.get(b.id, 0): got[b.type] = got.get(b.type, 0) + b.stock - was.get(b.id, 0)
		for v in s.events: if v.e == "note": 
			if v.kind == "bad": var w: String = v.text; for q in ["starved", "thirst", "old age", "has left", "turnips"]: if q in w: dead[q] = dead.get(q, 0) + 1
			elif "pie man" in v.text: dead["pies"] = dead.get("pies", 0) + 1
		s.events.clear()
		if s.meals() == 0: bare += 0.1
		for u in s.folk(): if u.food < 15: hungry += 0.1
		if t % 5 == 0: for u in s.grown(): var k: String = u.task.get("k", "-"); use[k] = use.get(k, 0) + 1
		if t % 600 == 0: out.append("%d/%d=%d" % [s.larder[0], s.larder[1], s.meals()])
	var tot: float = use.values().reduce(func(a, b): return a + b, 0.0); var ks := use.keys(); ks.sort_custom(func(a, b): return use[a] > use[b])
	print("E%d N%d->%d days%d plenty %.1f made/ate=left by day %s | hungry person-s %d, larder bare %d s | %s | from %s | gold/day/head %.1f | time %s" % [E, N, s.folk().size(), t / 600, s.plenty, " ".join(out), hungry, bare, dead, got, (s.earned - e0) / (t / 600.0) / N, " ".join(ks.slice(0, 7).map(func(k): return "%s %d%%" % [k, 100 * use[k] / tot]))])
	quit()
