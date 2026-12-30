extends SceneTree
## The campaign, without playing it: every page can be read, every land walked, everything that can happen made to happen, and the book of stars kept
var bad := 0
func ok(what: String, fine: bool) -> void:
	if fine: print("ok   ", what)
	else: bad += 1; print("FAIL ", what)
const FX := ["note", "gold", "wood", "stone", "meals", "mood", "for", "flag", "soon", "men", "women", "cow", "wolf", "zombie", "wasp", "raider", "thief", "doom", "ill", "leave", "cowgone", "spoil", "calm", "chest", "trees", "rocks", "tally", "win"]
const FOR := ["crop", "egg", "thirst", "hunger", "work", "haul", "mood", "might"]
func _fx(k: String, l: Array) -> String:
	for f in l:
		if not f[0] in FX: return "%s: no such thing as %s" % [k, f[0]]
		if f[0] == "for" and not f[1] in FOR: return "%s: for %s" % [k, f[1]]
		if f[0] == "soon" and not Quest.fates.has(f[1]): return "%s: soon %s" % [k, f[1]]
	return ""
func _init() -> void:
	seed(3); Quest.load_(); var part: String = OS.get_environment("PART")
	if part != "land":
		var why := ""
		for k in Quest.fates:
			var e: Dictionary = Quest.fates[k]; var r := _fx(k, e.get("fx", [])); if r != "": why = r
			if not e.has("opts") and not e.has("note"): why = k + ": says nothing"
			for o in e.get("opts", []):
				r = _fx(k, o.get("fx", [])); if r != "": why = r
				var all := 0.0
				for q in o.get("odds", []): all += q[0]; r = _fx(k, q[1]); if r != "": why = r
				if o.has("odds") and absf(all - 1.0) > 0.001: why = k + ": odds"
			if e.has("opts") and not e.opts.any(func(o): return not o.has("need")): why = k + ": no way out for the poor"
		ok("%d events, all well written %s" % [Quest.fates.size(), why], why == "")
		var s := Sim.new(); s.new_game(105); var n := 0
		for k in Quest.fates:
			for i in Quest.fates[k].get("opts", [0]).size():
				s = Sim.new(); s.hard = n % 4; s.new_game(110); s.gold = 500; s.wood = 200; s.stone = 200; s.of("coop")[0].stock = 90; n += 1
				Quest.go(s, k); if s.caller.size(): var w := Dream.words(s); if w.opts.size() != Quest.fates[k].opts.size() or not w.opts[i][2]: why = "%s %d cannot be said" % [k, i]
				if s.caller.size(): Dream.answer(s, str(i))
				for j in 100: s.step(0.1); s.events.clear()
				if s.gold < 0 or s.wood < 0 or s.meals() < 0: why = k + " leaves less than nothing"
		ok("%d answers given %s" % [n, why], why == "")
		_book()
	if part != "book": _lands()
	print("FAILED %d" % bad if bad else "all good"); quit(bad)
func _lands() -> void:
	var from := int(OS.get_environment("FROM")) if OS.has_environment("FROM") else 1; var to := int(OS.get_environment("TO")) if OS.has_environment("TO") else 60; var names := {}
	for q in Quest.pages.values(): names[q.name] = true
	ok("no two called the same", names.size() == Quest.pages.size())
	for n in Quest.pages:
		if Quest.number(n) < from or Quest.number(n) > to: continue
		var p: Dictionary = Quest.pages[n]; var why: Array = []; var s := Sim.new(); s.new_game(n); var d := s.m()
		for k in ["name", "icon", "letter", "won", "goal", "bonus", "star", "land", "build", "have"]: if not p.has(k): why.append("no " + k)
		for e in p.get("events", []): if not Quest.fates.has(e.k): why.append("no event " + e.k)
		for k in p.get("pool", []): if not Quest.fates.has(k): why.append("no event " + k)
		for g in d.goal + d.bonus + d.star + d.lose:
			if Quest.words(g) == "": why.append("cannot say %s" % [g])
			if s.goal_text(g)[0] == "": why.append("cannot count %s" % [g])
			if g[0] == "build" and not (g[1] in d.build or g[1] in D.ALWAYS or g[1] in D.EXTRA) or g[0] == "build" and g[1] in d.get("ban", []): why.append("may not build " + g[1])
		if d.goal.all(func(g): return Quest.met(s, g)): why.append("won before it starts")
		if d.star.any(func(g): return g[0] in Quest.LIMITS and not Quest.met(s, g)): why.append("star lost before it starts")
		if s.sites.size() != d.have.size(): why.append("%d of %d buildings fit" % [s.sites.size(), d.have.size()])
		if s.folk().size() != d.men + d.women: why.append("people missing")
		for q in [["den", s.den], ["far", s.far]]:
			if not s.open(Vector2i(q[1])): why.append(q[0] + " is blocked")
			elif not s._reach(q[1], s.start) and not p.get("cut", false): why.append(q[0] + " cannot be got to")
		if s.den.distance_to(s.start) < 13.0: why.append("the den is too near")
		for u in s.units: if not s.in_map(Vector2i(u.pos)) or not s.open(Vector2i(u.pos)): why.append("%s is standing in something" % u.kind)
		for i in 4000: var t := Vector2i(i * 7919 % D.S, i * 104729 / 13 % D.S); if s.can_place("hut", t) == "" and s.sites.size() < 40: s._put("hut", t)
		if not p.get("cut", false) and not s._reach(s.den, s.start): why.append("can be walled in with huts")
		s = Sim.new(); s.new_game(n)
		if p.has("by") and str(p.get("late", "")).length() < 20: why.append("runs out of time and says nothing about it")
		var room := 0; for i in 700: var t := Vector2i(s.start + Vector2.from_angle(i * 2.4) * 0.55 * sqrt(i)); if s.can_place("hut", t, true) == "": room += 1
		if room < 60: why.append("only %d places for a hut" % room)
		var wood := s.terrain.count(Sim.TREE); if wood < 40: why.append("%d trees" % wood)
		for h in 4: var x := Quest.of(n, h); if x.gold < 40 or x.has("by") and x.by < 2: why.append("grade %d" % h)
		# half way through, put away and taken out again
		for i in 700: if i % 20 == 0: Bot.act(s)
		for i in 400: s.step(0.1); s.events.clear()
		var b := Sim.new(); if not b.restore(bytes_to_var(var_to_bytes(s.save()))) or b.quest != s.quest or b.mission != n or b.hard != s.hard or b.m().name != d.name: why.append("does not save")
		for i in 100: b.step(0.1); b.events.clear()
		ok("%d %s %s" % [Quest.number(n), p.name, ", ".join(why)], why.is_empty())
func _book() -> void:
	for f in [Ledger.FILE, Ledger.FILE + ".old"]: if FileAccess.file_exists(f): DirAccess.remove_absolute(f)
	Ledger.book = {}; Ledger.welcome(0); ok("a new book: only the first is open", Ledger.open(101) and not Ledger.open(102) and Ledger.total() == 0 and Ledger.next() == 101)
	var s := Sim.new(); s.hard = 2; s.new_game(101); s._end("win", ""); var p := Ledger.win(s); ok("won: %s" % p, Ledger.open(102) and not Ledger.open(103) and "first" in p.medals and "hard" in p.medals and p.stars & 1)
	Ledger.book = {}; ok("still there after a rest", Ledger.of(101).get("g", -1) == 2 and Ledger.next() == 102)
	var had := Ledger.stars(101); s = Sim.new(); s.hard = 0; s.new_game(101); s.time = 20 * D.DAY; s._end("win", ""); Ledger.win(s); ok("a worse go takes nothing away", Ledger.stars(101) == had and Ledger.of(101).g == 2 and Ledger.of(101).n == 2)
	ok("nothing for losing", (func(): s.result = "loss"; return Quest.stars(s) == 0).call())
	ok("two devices make one", Ledger.join({"v": 1, "m": {"101": {"s": 4, "g": 0, "d": 3, "n": 1, "w": 1}, "102": {"s": 1, "g": 1, "d": 7, "n": 1, "w": 2}}, "a": {"full": 1}, "old": 0}) and Ledger.of(101).s & 4 and Ledger.of(101).d <= 3 and Ledger.open(103) and not Ledger.join(Ledger.book.duplicate(true)))
	Ledger.keep(); var f := FileAccess.open(Ledger.FILE, FileAccess.WRITE); f.store_string("{\"v\": 1, \"m\": {\"10"); f.close(); Ledger.book = {}; ok("a torn book is mended from the one before", Ledger.won(102))
	Ledger.book = {}; for q in [Ledger.FILE, Ledger.FILE + ".old"]: DirAccess.remove_absolute(q)
	Ledger.welcome(4); ok("an old hand starts with five open", Ledger.open(105) and not Ledger.open(106))
	for q in [Ledger.FILE, Ledger.FILE + ".old"]: if FileAccess.file_exists(q): DirAccess.remove_absolute(q)
