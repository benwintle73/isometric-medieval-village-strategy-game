extends "res://tests/fair.gd"
## Fire, storm, quake and twister. HOW=fire|storm|quake|twister|save|long SEED= ERA=
const TOWN := ["pasture", "church", "folly", "hut", "hut", "hut", "hut", "hut", "well", "bakery", "coop", "coop", "market", "pub", "barber", "tower", "jail"]
var notes: Array = []; var seen_ := {}
func make(sd: int) -> Sim:
	var s := town(sd, TOWN); s.time = 60.0 * 17 + 8.0; s.era = int(OS.get_environment("ERA")); for i in 10: var v := s._folk(i % 2 == 0, s.start + Vector2(i % 5 - 2, 5)); v.age = 20.0 + i * 2; v.home = s.of("hut")[i % 4].id
	for i in 3:
		var c := U.new(); c.id = s.next; s.next += 1; c.kind = "cow"; c.name = s._cow_name(); c.hp = c.top(); c.pos = s.of("pasture")[0].mid() + Vector2(i - 1, 0); c.home = s.of("pasture")[0].id; s.units.append(c); s._byid[c.id] = c
	s.step(0.1); s.doom.next = 1e9; s.law = {"next": 1e9, "n": 0, "caught": 0, "away": 0, "told": true}; s.events.clear(); return s
func on(s: Sim) -> void:
	go(s); if s.era != int(OS.get_environment("ERA")): s.era = int(OS.get_environment("ERA"))
	s.gold = maxi(s.gold, 500); s.caller = {}; s.wed = {}
	for e in s.events:
		if e.e == "note": notes.append(e.text)
		else: seen_[e.e] = seen_.get(e.e, 0) + 1
	s.events.clear()
func check(s: Sim, n0: int, sites0: int, k: String) -> void:
	ok("%s: nobody died of it: %d then %d" % [k, n0, s.folk().size()], s.folk().size() >= n0 and s.died == 0)
	var lost: int = sites0 - s.sites.size(); ok("%s: lost %d of %d, at most %d" % [k, lost, sites0, s.doom.cap], lost <= s.doom.cap and lost == s.doom.lost.size())
	ok("%s: a roof, a well and something to eat are left" % k, s.of("hut").size() > 0 and s.of("well").size() > 0 and s.of("folly").size() == 1 and s.of("bakery").size() + s.of("coop").size() > 0)
	ok("%s: finished, and nobody left in the air" % k, not Doom.busy(s) and s.fly.is_empty()); var cut := s.folk().filter(func(u): return u.inside < 0 and not s._reach(s.start, u.pos)); ok("%s: nobody cut off" % k, cut.is_empty())
	for b in s.sites: if b.done and not b.type in ["field", "folly"] and s.open(b.door()) and not s._reach(s.start, Vector2(b.door())): ok("%s: way in to the %s" % [k, b.type], false)
	if lost:
		s.gold = 5000; s.wood = 900; s.stone = 900; var want: int = s.doom.lost.size(); var n := Doom.rebuild(s); ok("%s: %d of %d going back up" % [k, n, want], n > 0 or want < 2)
		for i in 900: on(s)
		ok("%s: rebuilt: %d of %d" % [k, s.sites.filter(func(b): return b.done).size(), sites0], s.sites.all(func(b): return b.done))
func run(k: String, sd: int, ring := true) -> void:
	var s := make(sd); var n0 := s.folk().size(); var b0 := s.sites.size(); notes.clear(); seen_.clear(); Doom.begin(s, k); var most := 0; var rung := false; var t0 := s.time; var buckets := 0; var engine := 0; var up := 0; var hi := 0.0
	for i in 1900:
		on(s); most = maxi(most, Doom.hot(s).size()); up = maxi(up, s.fly.size()); buckets = maxi(buckets, s.folk().filter(func(u): return u.task.get("k", "") == "douse").size()); engine = maxi(engine, s.units.filter(func(u): return u.kind == "fireman").size())
		for u in s.units: if s.fly.has(u.id): hi = maxf(hi, Doom.height(s, u))
		if ring and OS.get_environment("QUIET") == "" and not rung and Doom.hot(s).size() and s.time > t0 + 5.0: rung = Doom.ring(s) == ""
		if not Doom.busy(s) and s.fly.is_empty() and i > 100: break
	print("     %s over in %.0f s. Burning at most %d, buckets %d, engines %d, in the air %d at %.1f. %s" % [k, s.time - t0, most, buckets, engine, up, hi, seen_])
	for n in notes: if OS.get_environment("SAY") != "" or ["fire", "down", "gone", "over", "split", "way"].any(func(w): return w in n): print("       ", n)
	if k == "fire": ok("people came with buckets", buckets > 2); ok("engine: %d" % engine, engine == int(s.era >= 1 and rung))
	if k == "quake": ok("split %d" % seen_.get("split", 0), seen_.get("split", 0) > 2)
	if k == "twister": ok("took %d up, all came down" % seen_.get("whisk", 0), seen_.get("whisk", 0) == seen_.get("bump", 0))
	if k == "twister": ok("it knocked down %d buildings" % s.doom.lost.size(), s.doom.lost.size() >= 2)
	if k == "storm": ok("lightning %d" % seen_.get("zeus", 0), seen_.get("zeus", 0) > 0)
	check(s, n0, b0, k)
	for i in 300: on(s)
	ok("%s: engine gone home" % k, not s.units.any(func(u): return u.kind == "fireman")); ok("%s: cows are home" % k, s.cows().all(func(c): return c.home < 0 or s.site(c.home) and Rect2(Vector2(s.site(c.home).tile), Vector2(s.site(c.home).w, s.site(c.home).h)).grow(0.6).has_point(c.pos)))
func _init() -> void:
	var sd := 3 + int(OS.get_environment("SEED")); var how := OS.get_environment("HOW")
	match how:
		"save":
			var s := make(sd); Doom.begin(s, "twister")
			for i in 1000:
				on(s); if s.fly.size() > 0: break
			var n := Sim.new(); n.restore(s.save()); ok("saved in mid air: %d" % n.fly.size(), n.fly.size() == s.fly.size() and Doom.on(n) == "twister")
			for i in 600: on(n)
			ok("and down again", n.fly.is_empty() and not Doom.busy(n))
			s = make(sd); Doom.begin(s, "fire"); for i in 30: on(s)
			n = Sim.new(); n.restore(s.save()); ok("still burning", Doom.hot(n).size() == Doom.hot(s).size())
			s.doom = {}; s = Sim.new(); s.restore(n.save()); ok("no crash without", true)
		"long":
			var s := make(sd); s.doom = {}; s.time = 60.0 * 12; s.doom = {}; var kinds: Array = []; var was := 0; var days: Array = []; Doom.off = false
			for i in 26000:
				on(s); if s.doom.get("n", 0) != was: was = s.doom.get("n", 0); kinds.append(s.doom.last); days.append(s.day())
				if Doom.hot(s).size() and not s.doom.get("bell", false): Doom.ring(s)
				if not Doom.busy(s) and s.doom.get("lost", []).size(): Doom.rebuild(s)
			ok("%s on days %s, buildings %d, folk %d, died %d" % [kinds, days, s.sites.size(), s.folk().size(), s.died], kinds.size() > 1 and kinds.size() < 10)
		"tune":
			for ring in [true, false]:
				var o: Array = []; var tot := 0
				for k in 6:
					var s := make(sd * 10 + k); Doom.begin(s, "fire"); var t0 := s.time; var rung := false; var most := 0
					for i in 900:
						on(s); most = maxi(most, Doom.hot(s).size())
						if ring and not rung and s.time > t0 + 6.0: rung = Doom.ring(s) == ""
						if not Doom.busy(s): break
					o.append("%.0fs %d/%d" % [s.time - t0, most, s.doom.hit]); tot += s.doom.hit
				print("era %d ring %s: " % [int(OS.get_environment("ERA")), ring], o, " lost ", tot)
		_: run(how, sd)
	print("DONE bad ", bad); quit(bad)
