extends "res://tests/fair.gd"
## Thieves, the constable and the jail. SEED= HOW=jail|none|save|cave|down|long
func rob(s: Sim, near := 9.0) -> U:
	var p := Town.road(s, near); if p.x < 0: ok("no way in", false); return null
	var u := Town.stranger(s, "thief", p); var l := s.sites.filter(func(b): return b.done and b.type in Law.ROB); u.task = {"st": 0, "b": l[s.dice.randi() % l.size()].id}; return u
func _init() -> void:
	var how := OS.get_environment("HOW"); var sd := 3 + int(OS.get_environment("SEED"))
	match how:
		"none": loose(sd)
		"cave": run(sd, -2); run(sd + 1, 3)
		"down": down(sd)
		"long": natural(sd)
		_: run(sd, 0)
	print("FAILED %d" % bad if bad else "all good"); quit()
func run(sd: int, e: int) -> void:
	var s := town(sd, ["jail", "bakery", "pub", "hut", "well", "coop"]); s.era = e; calm(s); s.time = 965.0
	for i in 20: go(s)
	var c := s.units.filter(func(u): return u.kind == "police"); ok("one constable: " + (c[0].name if c.size() else "?"), c.size() == 1)
	var g := s.gold; var u := rob(s); var st := {}; var says := {}; var lost := 0; var far := 0.0; var was := u.pos; var jump := 0; var rose := 0; var out := 0; var twin := false; var tries := 1
	for i in 4000:
		var pre: int = u.task.get("st", 0); go(s); if s.era != e: s.era = e
		st[u.task.get("st", 0)] = true; var d := was.distance_to(u.pos); was = u.pos
		if u.task.get("st", 0) in [1, 2, 3] and pre != 4 and d > 0.8: jump += 1
		if u.task.get("st", 0) == 4 and u.anim == "stocks" and u.inside < 0: out += 1; far = maxf(far, u.pos.distance_to(s.site(u.task.cell).mid()))
		for v in s.events:
			if v.e == "say" and v.key in ["police", "thief"]: says[v.key] = says.get(v.key, 0) + 1
			if v.e == "note" and i % 1 == 0 and (u.name in v.text or c[0].name in v.text): print("      ", v.text)
		s.events.clear()
		if u.task.get("st", 0) == 4 and not twin:      # save and load with him in there
			twin = true; var q := Sim.new(); ok("saves with a prisoner", q.restore(s.save())); var w: U = q.unit(u.id); ok("still locked up", w != null and w.task.st == 4 and Law.inside(q, q.site(w.task.cell)).size() == 1); for k in 50: q.step(0.1)
		if not u.alive and s.law.caught == 0 and tries < 4: tries += 1; u = rob(s); was = u.pos; continue      # now and then one is too quick
		if not u.alive or s.law.caught and u.task.st == 2: break
	ok("went all the way round %s" % [st.keys()], st.has(1) and st.has(2) and st.has(3) and st.has(4)); ok("caught", s.law.caught == 1); ok("in the pillory %.0f s, %.1f tiles from the middle" % [out / 10.0, far], out > 30 and far < 1.4); ok("no jumping", jump == 0)
	ok("let out", not u.alive or u.task.st == 2); ok("talk: %s" % [says], says.is_empty() if e < 0 else says.get("police", 0) > 0); ok("about: " + Law.about(s, s.of("jail")[0]), true)
func calm(s: Sim) -> void: s.law = {"next": 1e9, "n": 0, "caught": 0, "away": 0}
func loose(sd: int) -> void:
	var s := town(sd, ["bakery", "pub", "hut", "well"]); calm(s); s.time = 965.0; go(s); s.gold = 500; var u := rob(s); var n := []
	for i in 1500:
		go(s)
		for v in s.events: if v.e == "note" and u.name in v.text: n.append(v.text)
		s.events.clear(); if not u.alive: break
	ok("got away: %s" % [n], not u.alive and s.law.away + n.filter(func(t): return "trousers" in t or "left a tip" in t).size() >= 1)
func down(sd: int) -> void:
	var s := town(sd, ["jail", "bakery", "pub", "hut", "well"]); calm(s); s.time = 965.0
	for i in 20: go(s)
	var u := rob(s); var b: Site = s.of("jail")[0]
	for i in 1200:
		go(s)
		if u.task.get("st", 0) == 4: break
		if i % 200 == 199: print("      ", u.doing, " ", u.pos, " ", s.units.filter(func(v): return v.kind == "police").map(func(v): return [v.doing, v.pos]))
	ok("locked up first", u.task.get("st", 0) == 4); for v in s.grown(): v.pos = s._free_near(b.front(0, 2.0))
	Wreck.order(s, b); var t := 0
	while t < 1500 and s.site(b.id): go(s); t += 1
	for i in 30: go(s)
	ok("jail gone in %d s" % (t / 10), s.site(b.id) == null); ok("prisoner legged it", not u.alive or u.task.st == 2 and u.inside < 0); ok("no constable without one", s.units.filter(func(v): return v.alive and v.kind == "police").is_empty())
	for i in 700: go(s); if not u.alive: break
	ok("gone", not u.alive)
## leave it running: thieves turn up on their own
func natural(sd: int) -> void:
	var s := town(sd, ["jail", "bakery", "pub", "hut", "hut", "well", "coop", "market"]); s.time = 700.0
	for i in 8: var v := s._folk(i % 2 == 0, s.start + Vector2(i % 5 - 2, 3)); v.age = 22.0
	for i in 9600: go(s); s.events.clear()
	ok("ten more days: %d came, %d caught, %d away" % [s.law.n, s.law.caught, s.law.away], s.law.n >= 3 and s.law.n <= 9 and s.law.caught >= s.law.away)
	ok("nobody left standing about", s.units.filter(func(u): return u.kind in ["thief", "police"] and not u.alive).size() < 4)
