class_name Quest
## The campaign. Every mission is a page in campaign/*.json: the land, who is there, what the King wants and what goes wrong.
## Nothing in here knows about any one mission, so a new one is a new page and nothing else.
## Missions are numbered from 101. The sixteen old letters, 0 to 15, are still in defs.gd
const FIRST := 101
const EACH := 10
const ALL := 60
const CHAPTERS := ["Humble Beginnings", "Growing Pains", "Trouble Brewing", "Rival Kingdoms", "The Dark Ages", "Rise of the Crown"]
const ROMAN := ["I", "II", "III", "IV", "V", "VI"]
## gold, goods: what there is to begin with. time: how long is allowed. raid, gap: how far apart trouble comes. more: how much more of it turns up.
## mood, work, haul, hunger: what the people are like. wits: whether whatever comes has had a look first. meddle: how much an unlucky day costs
const GRADES := [
	{"name": "Easy", "say": "More to start with, more time, and trouble that knocks first.", "gold": 1.4, "goods": 1.4, "time": 1.4, "raid": 1.35, "gap": 1.5, "more": 0, "mood": 6.0, "work": 1.15, "haul": 1.35, "hunger": 0.9, "wits": 0, "bad": 0.7},
	{"name": "Normal", "say": "As the King intended, on a day when he was paying attention.", "gold": 1.0, "goods": 1.0, "time": 1.0, "raid": 1.0, "gap": 1.0, "more": 0, "mood": 0.0, "work": 1.0, "haul": 1.0, "hunger": 1.0, "wits": 0, "bad": 1.0},
	{"name": "Hard", "say": "Less of everything, sooner. Raiders come in by whichever side nobody is watching.", "gold": 0.8, "goods": 0.8, "time": 0.88, "raid": 0.8, "gap": 0.78, "more": 1, "mood": -5.0, "work": 0.94, "haul": 0.85, "hunger": 1.08, "wits": 1, "bad": 1.25},
	{"name": "Brutal", "say": "The King has forgotten you exist. The wolves have not.", "gold": 0.65, "goods": 0.6, "time": 0.78, "raid": 0.64, "gap": 0.6, "more": 2, "mood": -10.0, "work": 0.88, "haul": 0.7, "hunger": 1.16, "wits": 2, "bad": 1.5}]
const MADE := {"bread": "Loaves baked", "planted": "Trees planted", "paths": "Path laid", "weds": "Weddings", "wood": "Trees felled", "stone": "Rocks broken", "bacon": "Bacon hung", "wool": "Fleeces", "coats": "Coats worn", "flour": "Sacks of flour", "milk": "Milk sold", "dug": "River dug", "chests": "Chests opened", "guests": "Strangers served", "lodgers": "Lodgers", "sold": "Cottages sold", "nicked": "Thieves caught", "healed": "Patients mended"}
const GOODS := ["gold", "wood", "stone", "meals"]

static var pages := {}            # number: the page, as it was written
static var fates := {}            # everything that can happen, by name
static var _done := {}            # and the pages again with the difficulty worked in

static func is_(n: int) -> bool: return n >= FIRST
static func load_() -> void:
	if pages.size(): return
	for c in range(1, 7):
		var f := "res://campaign/ch%d.json" % c; if not FileAccess.file_exists(f): continue
		var all = JSON.parse_string(FileAccess.get_file_as_string(f)); if not all is Array: push_error("cannot read " + f); continue
		for i in all.size(): pages[FIRST + (c - 1) * EACH + i] = all[i]
	fates = JSON.parse_string(FileAccess.get_file_as_string("res://campaign/events.json"))
static func has(n: int) -> bool: load_(); return pages.has(n)
static func chapter(n: int) -> int: return (n - FIRST) / EACH
static func number(n: int) -> int: return n - FIRST + 1
static func grade(s: Sim) -> Dictionary: return GRADES[s.hard]
## A mission as the rest of the game knows them, old or new
static func of(n: int, hard := 1) -> Dictionary:
	if not is_(n): return D.M[clampi(n, 0, D.M.size() - 1)]
	var k := n * 10 + hard
	if not _done.has(k): _done[k] = _work_out(n, hard)
	return _done[k]
static func _goals(a: Array) -> Array: return a.map(func(g): return g.map(func(x): return int(x) if x is float else x))
static func _work_out(n: int, hard: int) -> Dictionary:
	load_(); var p: Dictionary = pages[n]; var h: Dictionary = GRADES[hard]; var d := p.duplicate(true)
	d["seed"] = 1000 + n
	for k in ["men", "women", "cows", "tame", "wild", "meals", "traps"]: if p.has(k): d[k] = int(p[k])
	for k in ["cows", "tame", "wild"]: if not d.has(k): d[k] = 0
	d.gold = int(p.gold * h.gold); d["wood"] = int(p.get("wood", 40) * h.goods); d["stone"] = int(p.get("stone", 12) * h.goods)
	for k in ["goal", "bonus", "star", "lose"]: d[k] = _goals(p.get(k, []))
	for k in ["bonus", "star"]: for g in d[k]: if g[0] == "before": g[1] = ceili(g[1] * h.time)
	if p.has("by"): d.by = maxi(int(p.get("floor", 2)), ceili(p.by * h.time))
	if p.has("from"): d.from = int(p.from)
	if p.has("raid"): d.raid = [p.raid[0], p.raid[1] * h.raid, int(p.raid[2]) + h.more]
	if p.has("levy"): d.levy = [int(p.levy[0] * (0.8 if hard == 0 else 1.0 + 0.12 * (hard - 1))), int(p.levy[1])]
	return d

# ------------------------------------------------------------------ the land

## Strokes on a map: [what, ...], in tiles, one over another
static func draw(s: Sim, d: Dictionary) -> void:
	var l: Dictionary = d.land; var n: int = int(l.get("size", 56)); D.S = n
	s.terrain.resize(n * n); s.terrain.fill(Sim.GRASS); s.fog.resize(n * n); s.fog.fill(0); s._looked.clear()
	s.start = Vector2(l.start[0], l.start[1]); s.far = Vector2(l.far[0], l.far[1]); s.den = Vector2(l.den[0], l.den[1])
	var a := s._noise(d.seed % 9999, 0.07); var b := s._noise(d.seed * 7 % 9999, 0.11); var r := RandomNumberGenerator.new(); r.seed = d.seed
	var woods: float = l.get("wood", 0.35); var rocks: float = l.get("rock", 0.15)
	var put := func(t: Vector2i, k: int) -> void: if t.x >= 0 and t.y >= 0 and t.x < n and t.y < n: s.terrain[t.y * n + t.x] = k
	for y in n: for x in n:
		var ds := Vector2(x + 0.5, y + 0.5).distance_to(s.start); var q := b.get_noise_2d(x, y)
		if q < -0.32 + woods * 0.75 and ds > 7.0 and r.randf() < 0.62: put.call(Vector2i(x, y), Sim.TREE)
		elif ds > 6.0 and r.randf() < 0.02 + woods * 0.05: put.call(Vector2i(x, y), Sim.TREE)
		elif a.get_noise_2d(x, y) > 0.44 - rocks * 0.6 and ds > 9.0: put.call(Vector2i(x, y), Sim.ROCK)
	for q in l.get("do", []):
		var k: String = q[0]
		if k in ["river", "ridge", "road", "hedge"]:      # [what, how wide, [x, y], [x, y], ...]
			var w: float = q[1]; var pts: Array = q.slice(2).map(func(p): return Vector2(p[0], p[1])); var i := 0.0
			var line: Array = []
			for j in pts.size() - 1:
				var steps := int(pts[j].distance_to(pts[j + 1]) * 3.0) + 1
				for f in steps: line.append(pts[j].cubic_interpolate(pts[j + 1], pts[maxi(j - 1, 0)], pts[mini(j + 2, pts.size() - 1)], float(f) / steps))
			line.append(pts[-1])
			for p in line:
				i += 0.33; var at: Vector2 = p + (Vector2(sin(i * 0.55), cos(i * 0.43)) * 0.5 if k != "road" else Vector2.ZERO)
				var bank := w + 1.3 if k == "river" else w
				for y in range(int(at.y - bank), int(at.y + bank) + 2): for x in range(int(at.x - bank), int(at.x + bank) + 2):
					var e := Vector2(x + 0.5, y + 0.5).distance_to(at); var t := Vector2i(x, y); if x < 0 or y < 0 or x >= n or y >= n: continue
					match k:
						"river":
							if e < w: put.call(t, Sim.WATER)
							elif e < bank and s.terrain[y * n + x] != Sim.WATER: put.call(t, Sim.SAND if r.randf() < 0.55 else Sim.GRASS)
						"ridge": if e < w * (0.8 + 0.3 * a.get_noise_2d(x * 3, y * 3)): put.call(t, Sim.ROCK)
						"hedge": if e < w: put.call(t, Sim.TREE)
						"road": if e < maxf(w, 1.5): put.call(t, Sim.PATH if e < 0.75 else Sim.GRASS)
			continue
		var c := Vector2(q[1], q[2]); var rad: float = q[3]      # [what, x, y, how far across, how thick]
		for y in range(maxi(0, int(c.y - rad - 2)), mini(n, int(c.y + rad + 3))): for x in range(maxi(0, int(c.x - rad - 2)), mini(n, int(c.x + rad + 3))):
			var e := Vector2(x + 0.5, y + 0.5).distance_to(c) / (1.0 + 0.32 * a.get_noise_2d(x * 1.7, y * 1.7)); var t := Vector2i(x, y); var in_ := e < rad
			match k:
				"lake": if in_: put.call(t, Sim.WATER)
				"sand": if in_: put.call(t, Sim.SAND)
				"stones": if in_ and r.randf() < (q[4] if q.size() > 4 else 0.7): put.call(t, Sim.ROCK)
				"forest": if in_ and r.randf() < (q[4] if q.size() > 4 else 0.75): put.call(t, Sim.TREE)
				"clear": if in_: put.call(t, Sim.GRASS)
				"marsh": if in_: put.call(t, Sim.WATER if b.get_noise_2d(x * 2.5, y * 2.5) > 0.08 else (Sim.SAND if r.randf() < 0.25 else Sim.GRASS))
			if k == "lake" and not in_ and e < rad + 1.2 and s.terrain[y * n + x] != Sim.WATER: put.call(t, Sim.SAND)
	for y in n: for x in n:
		var p := Vector2(x + 0.5, y + 0.5); var edge := minf(minf(p.x, p.y), minf(n - p.x, n - p.y)); var now: int = s.terrain[y * n + x]
		if edge < 1.2: put.call(Vector2i(x, y), Sim.ROCK if now != Sim.WATER else Sim.WATER)
		elif edge < 2.6 and now != Sim.WATER and now != Sim.PATH: put.call(Vector2i(x, y), Sim.TREE if r.randf() < 0.75 else Sim.ROCK)
		if p.distance_to(s.start) < 6.2 and now in [Sim.WATER, Sim.TREE, Sim.ROCK, Sim.SAND]: put.call(Vector2i(x, y), Sim.GRASS)
		if (p.distance_to(s.far) < 3.4 or p.distance_to(s.den) < 1.8) and now != Sim.PATH: put.call(Vector2i(x, y), Sim.GRASS)
	for q in l.get("bridge", []): put.call(Vector2i(int(q[0]), int(q[1])), Sim.BRIDGE)
	for p in [s.den, s.far]: _track(s, n, p)
	s._grid()
## A gap through trees and rock from there to the village, if there is dry land all the way. Water is left alone: that is what bridges are for
static func _track(s: Sim, n: int, from: Vector2) -> void:
	var g := AStarGrid2D.new(); g.region = Rect2i(0, 0, n, n); g.diagonal_mode = AStarGrid2D.DIAGONAL_MODE_NEVER; g.update()
	for i in n * n:
		var k: int = s.terrain[i]
		if k == Sim.WATER: g.set_point_solid(Vector2i(i % n, i / n))
		elif k in [Sim.TREE, Sim.ROCK]: g.set_point_weight_scale(Vector2i(i % n, i / n), 6.0)
	for t in g.get_id_path(Vector2i(from), Vector2i(s.start)): if s.terrain[t.y * n + t.x] in [Sim.TREE, Sim.ROCK]: s.terrain[t.y * n + t.x] = Sim.GRASS

## When everybody has arrived
static func begin(s: Sim) -> void:
	var d := s.m(); var g := grade(s)
	s.wood = d.wood; s.stone = d.stone
	s.quest = {"fired": {}, "sent": {}, "fx": [], "got": {}, "top": {}, "soon": [], "last": 0.0, "pool": D.DAY * (1.0 + 0.6 * g.gap), "paid": 0, "low": 0.0, "cows": 0}
	s.doom = {"next": 1e12, "last": "", "k": "", "t": 0.0, "lost": [], "bell": false, "n": 0, "hit": 0}
	s.law = {"next": 1e12, "n": 0, "caught": 0, "away": 0, "told": false}
	s.war = {"next": 1e12, "n": 0, "told": false, "on": false, "took": 0, "gold": 0, "fell": 0}
	if d.get("meals", 0): _food(s, d.meals)
	if p_mood(d) > 0: for u in s.folk(): u.mood = p_mood(d)
	for p in d.get("put", []): for i in int(p[3]): var u := s._spawn(p[0], s._near_open(Vector2(p[1], p[2]))); u.look = s.dice.randi() % 3
	for p in d.get("chests", []): s._item("chest", s._near_open(Vector2(p[0], p[1])))
	weather(s)
static func p_mood(d: Dictionary) -> float: return float(d.get("glum", 0))
static func weather(s: Sim) -> void:
	var g := grade(s); var c := {"crop": 1.0, "egg": 1.0, "thirst": 1.0, "hunger": g.hunger, "work": g.work, "haul": g.haul, "mood": g.mood}
	for f in s.quest.fx:
		if f.k == "mood": c.mood += f.x
		else: c[f.k] = c.get(f.k, 1.0) * f.x
	for k in s.m().get("clime", {}): c[k] = c.get(k, 1.0) + s.m().clime[k] if k == "mood" else c.get(k, 1.0) * s.m().clime[k]      # what the place is like all the time
	s.clime = c
static func paid(q: Dictionary) -> Dictionary:
	if q.size(): q.paid += 1
	return q
static func _food(s: Sim, n: int) -> void:
	var to := s.sites.filter(func(b): return b.done and b.type in ["granary", "bakery", "coop", "dairy", "pasture", "smoke", "fishing", "sty", "fold"]); if to.is_empty(): return
	if n > 0: to[0].stock += n; return
	n = mini(-n, maxi(0, s.meals() - 2))      # there is always something left at the back
	for b in to: var k := mini(n, b.stock); b.stock -= k; n -= k

# ------------------------------------------------------------------ what is wanted: [text, how many, out of how many]

static func goal(s: Sim, g: Array) -> Array:
	var q := s.quest
	match g[0]:
		"build": return [D.B[g[1]].name, s.of(g[1]).size(), g[2]]
		"job": return [{"soldier": "Soldiers", "priest": "Priests", "wizard": "Wizards"}[g[1]], s.grown().filter(func(u): return u.job == g[1]).size(), g[2]]
		"mood": return ["Contentment", Long.mood(s), g[1]]
		"made": return [MADE[g[1]], s.tally.get(g[1], 0) - s.tally.get("was_" + str(g[1]), 0), g[2]]
		"send": return [{"wood": "Wood sent", "stone": "Stone sent", "gold": "Gold sent", "meals": "Meals sent"}[g[1]], q.sent.get(g[1], 0), g[2]]
		"last": return ["Days survived", s.day() - s.m().get("from", 0), g[1]]
		"paid": return ["Mr Pinch paid", q.paid, g[1]]
		"earn": return ["Gold earned", s.earned, g[1]]
		"herd": return [{"pig": "Pigs", "sheep": "Sheep"}[g[1]], s._sort_of(g[1]).size(), g[2]]
		"flag": return [g[2], 1 if q.got.has(g[1]) else 0, 1]
		"kin": return ["Couples", s.grown().filter(func(u): return u.girl and u.mate >= 0).size(), g[1]]
		# these are only ever true until they are not
		"died": return [words(g), int(s.died <= g[1]), 1]
		"before": return [words(g), int(s.day() - s.m().get("from", 0) < g[1]), 1]
		"lost": return [words(g), int(s.tally.get("lost", 0) <= g[1]), 1]
		"cowdead": return [words(g), int(q.cows <= g[1]), 1]
		"price": return [words(g), int(q.top.get("price", 0) <= g[1]), 1]
		"tax": return [words(g), int(q.top.get("tax", 0) <= g[1]), 1]
		"arms": return [words(g), int(q.top.get("arms", 0) <= g[1]), 1]
	return ["", 0, 1]
const LIMITS := ["died", "before", "lost", "cowdead", "price", "tax", "arms"]
## Whether the King is still short of something that is only made when it is wanted
static func after(s: Sim, k: String) -> bool: return s.quest.size() > 0 and s.m().goal.any(func(g): return g[0] == "made" and g[1] == k and not met(s, g))
static func met(s: Sim, g: Array) -> bool: var t := s.goal_text(g); return t[1] >= t[2]
## The same, as an order
static func words(g: Array) -> String:
	match g[0]:
		"people": return "Have %d people" % g[1]
		"cows": return "Fence in %d cows" % g[1]
		"gold": return "Hold %d gold" % g[1]
		"meals": return "Have %d meals put by" % g[1]
		"born": return "%d babies born" % g[1]
		"maureen": return "Settle the matter of Maureen"
		"item": return "Find the %s" % g[1]
		"kill": return {"wolf": "Kill %d wolves", "wasp": "Kill %d wasps", "zombie": "Put %d of the dead back", "raider": "Beat %d raiders", "giant": "Fell %d giants", "nest": "Burn out %d nests", "crypt": "Knock down %d crypts"}[g[1]] % g[2] if g[2] > 1 or not g[1] in ["nest", "crypt", "giant"] else {"nest": "Burn out the nest", "crypt": "Knock down the crypt", "giant": "Fell the giant"}[g[1]]
		"build": return "Build %s" % D.B[g[1]].name.to_lower() if g[2] == 1 else "Have %d: %s" % [g[2], D.B[g[1]].name.to_lower()]
		"job": return "Train %d %s%s" % [g[2], g[1], "" if g[2] == 1 else "s"]
		"mood": return "Get contentment to %d" % g[1]
		"made": return {"bread": "Bake %d loaves", "planted": "Plant %d trees", "paths": "Lay %d paces of path", "weds": "Hold %d weddings", "bacon": "Hang %d rashers of bacon", "wool": "Shear %d fleeces", "coats": "Make %d coats", "flour": "Grind %d sacks of flour", "milk": "Sell %d pails of milk", "dug": "Dig %d paces of river", "guests": "Serve %d strangers", "lodgers": "Put up %d lodgers", "nicked": "Catch %d thieves", "healed": "Mend %d patients", "chests": "Open %d chests"}[g[1]] % g[2]
		"send": return "Send the King %d %s" % [g[2], g[1]]
		"last": return "Last %d days" % g[1]
		"paid": return "Pay Mr Pinch %d times" % g[1]
		"earn": return "Earn %d gold, all told" % g[1]
		"herd": return "Keep %d %s" % [g[2], {"pig": "pigs", "sheep": "sheep"}[g[1]]]
		"flag": return g[2]
		"kin": return "%d couples with a hut each" % g[1]
		"died": return "Nobody dies" if g[1] == 0 else "Bury no more than %d" % g[1]
		"before": return "Finish within %d days" % g[1]
		"lost": return "Lose no buildings" if g[1] == 0 else "Lose no more than %d buildings" % g[1]
		"cowdead": return "Lose no cows" if g[1] == 0 else "Lose no more than %d cows" % g[1]
		"price": return "Never charge more than %s for food" % ["Cheap", "Fair", "Dear"][g[1]]
		"tax": return "Never tax anybody" if g[1] == 0 else "Never tax above %s" % ["None", "Low", "High"][g[1]]
		"arms": return "Never keep more than %d soldiers" % g[1]
	return ""
## The stars that would be had if it stopped now, winning aside
static func now(s: Sim) -> int:
	if s.quest.is_empty(): return 0
	var d := s.m(); return (2 if s.quest.got.has("bonus") or d.bonus.all(func(g): return met(s, g)) else 0) + (4 if d.star.all(func(g): return met(s, g)) else 0)
## lose, on a page, lists what must stay true.
## Which of the three stars have been earned: 1 for winning, 2 for the extra, 4 for doing it well
static func stars(s: Sim) -> int:
	var d := s.m(); if s.result != "win": return 0
	return 1 + (2 if d.bonus.all(func(g): return s.quest.got.has("bonus") or met(s, g)) else 0) + (4 if d.star.all(func(g): return met(s, g)) else 0)
static func send(s: Sim, k: String, n: int) -> int:
	var want := 0; for g in s.m().goal + s.m().bonus: if g[0] == "send" and g[1] == k: want = maxi(want, g[2])
	n = mini(n, want - int(s.quest.sent.get(k, 0)))
	n = mini(n, maxi(0, s.meals() - 2) if k == "meals" else s.get(k)); if n <= 0: return 0
	if k == "meals": _food(s, -n)
	else: s.set(k, s.get(k) - n)
	s.quest.sent[k] = int(s.quest.sent.get(k, 0)) + n; s.ev("float", {"at": s.start, "text": "-%d %s" % [n, k]}); return n

# ------------------------------------------------------------------ twice a second

static func tick(s: Sim) -> void:
	var q := s.quest; if q.is_empty(): return
	var d := s.m()
	q.top["price"] = maxi(q.top.get("price", 0), s.price) if s.time - d.get("from", 0) * D.DAY > 20.0 else 0; q.top["tax"] = maxi(q.top.get("tax", 0), s.tax)
	q.top["arms"] = maxi(q.top.get("arms", 0), s.grown().filter(func(u): return u.job == "soldier").size())
	var over: Array = q.fx.filter(func(f): return s.time >= f.to)
	if over.size(): q.fx = q.fx.filter(func(f): return s.time < f.to); weather(s)
	if s.war.on and War.men(s).is_empty(): s.war.n = 1; War._over(s); s.war.next = 1e12
	if s.free or s.result != "": return
	if not q.got.has("bonus") and d.bonus.size() and not d.bonus.any(func(g): return g[0] in LIMITS) and d.bonus.all(func(g): return met(s, g)):
		q.got["bonus"] = true; s.note("That has earned you another star.", "good"); s.ev("rice", {"at": s.start})
	for g in d.lose: if not met(s, g): s._end("loss", d.get("lost", "That was the one thing you were asked not to do.")); return
	if s.caller.get("k", "") == "quest": s.ev("caller"); return      # somebody is waiting for an answer
	_due(s, d, q)
static func _due(s: Sim, d: Dictionary, q: Dictionary) -> void:
	var now: float = s.time - d.get("from", 0) * D.DAY; var g := grade(s)
	for e in q.soon.duplicate(): if s.time >= e[1]: q.soon.erase(e); if go(s, e[0]): return
	var i := -1
	for e in d.get("events", []):      # written into the story
		i += 1; var key := str(i); var had: int = int(q.fired.get(key, 0))
		if had and not e.has("every"): continue
		var at: float = e.get("at", 0.0) * D.DAY + had * e.get("every", 0.0) * D.DAY * g.gap
		if now < at or had >= int(e.get("times", 99)): continue
		if e.has("if") and not met(s, _goals([e["if"]])[0]): continue
		if s.night() and not e.get("night", false): continue
		q.fired[key] = had + 1; q.last = s.time; go(s, e.k); return
	if d.has("pool") and now > q.pool:      # and what just happens
		q.pool = now + D.DAY * d.get("gap", 1.6) * g.gap * s.dice.randf_range(0.8, 1.3)
		if s.time - q.last < D.DAY * 0.35 or s.folk().size() < 5 or s.night() or s.units.any(func(u): return u.alive and u.kind in ["wolf", "zombie", "raider"]) or Doom.busy(s): q.pool = now + 15.0; return
		var all: Array = d.pool.filter(func(k): return k != q.get("was", "") and _can(s, k)); if all.is_empty(): return
		var k: String = all[s.dice.randi() % all.size()]; q["was"] = k; q.last = s.time; go(s, k); return
	q.low = q.low + 0.5 if Long.mood(s) < 26 else maxf(0.0, q.low - 1.0)      # run it badly enough and they stop doing it for you
	if q.low > 30.0 and now > q.get("strike", 0.0): q.low = 0.0; q["strike"] = now + D.DAY * 2.5; q.last = s.time; go(s, "strike")
## Would that make any sense today?
static func _can(s: Sim, k: String) -> bool:
	var e: Dictionary = fates.get(k, {}); if e.is_empty(): return false
	if e.has("season") and not s.season() in e.season.map(func(x): return int(x)): return false
	return _goals(e.get("when", [])).all(func(g): return met(s, g))

# ------------------------------------------------------------------ things that happen

static func go(s: Sim, k: String) -> bool:
	var e: Dictionary = fates.get(k, {}); if e.is_empty(): push_error("nothing called " + k); return false
	if e.has("opts"): s.caller = {"k": "quest", "e": k}; return true
	if e.has("note"): s.note(e.note, e.get("kind", ""), s.start)
	do_all(s, e.get("fx", [])); return true
static func words_of(s: Sim) -> Dictionary:
	var e: Dictionary = fates.get(s.caller.get("e", ""), {}); if e.is_empty(): return {}
	var o: Array = []
	for i in e.opts.size():
		var p: Dictionary = e.opts[i]; var need: Dictionary = p.get("need", {}); var fine := true
		for n in need: if (s.meals() if n == "meals" else s.army().size() if n == "army" else s.get(n)) < need[n]: fine = false
		o.append([p.say, str(i), fine, p.tip])
	return {"who": e.who, "title": e.title, "text": e.text, "opts": o}
static func answer(s: Sim, a: String, e: Dictionary) -> void:
	var p: Dictionary = e.opts[clampi(int(a), 0, e.opts.size() - 1)]; do_all(s, p.get("fx", []))
	if p.has("odds"):      # [[how likely, [what happens]], ...]
		var r := s.dice.randf()
		for o in p.odds:
			r -= o[0]
			if r < 0.0: do_all(s, o[1]); break
static func do_all(s: Sim, fx: Array) -> void: for f in fx: do_(s, f)
static func do_(s: Sim, f: Array) -> void:
	var g := grade(s); var q := s.quest; var n: float = f[1] if f.size() > 1 and f[1] is float else 0.0; var i := int(n)
	match f[0]:
		"note": s.note(f[1], f[2] if f.size() > 2 else "", s.start)
		"gold": s.gold = maxi(0, s.gold + (i if i > 0 else int(i * g.bad)))
		"wood": s.wood = maxi(0, s.wood + i)
		"stone": s.stone = maxi(0, s.stone + i)
		"meals": _food(s, i)
		"mood": for u in s.folk(): u.mood = clampf(u.mood + (n if n > 0 else n * g.bad), 5, 100)
		"for": q.fx.append({"k": f[1], "x": f[2] if f[1] == "mood" or f[2] > 1.0 else maxf(0.1, 1.0 - (1.0 - f[2]) * g.bad), "to": s.time + f[3] * D.DAY}); weather(s)      # ["for", what, how much, days]
		"flag": q.got[f[1]] = true
		"soon": q.soon.append([f[1], s.time + f[2] * D.DAY])
		"men", "women":
			for j in i: var u := s._folk(f[0] == "women", s.start + Vector2(j * 0.8 - 1.0, 5)); u.age = 19.0 + s.dice.randi() % 6; u.mum = -300 - u.id; u.mood = 65
		"cow": for j in i: var c := s._spawn("cow", s._free_near(s.start + Vector2.from_angle(s.dice.randf() * TAU) * 8.0)); c.look = s.dice.randi() % 3
		"wolf", "zombie", "wasp": foes(s, f[0], i + g.more)
		"raider": raid(s, i + g.more)
		"thief": thieves(s, i + (1 if g.more > 1 else 0))
		"doom": Doom.begin(s, f[1]); s.doom.next = 1e12
		"ill":
			var all := s.folk().filter(func(u): return u.ill == "" and u.job == ""); all.shuffle()
			for u in all.slice(0, clampi(int(f[2] * g.bad), 1, maxi(1, all.size() / 3))): Ward.fall(s, u, f[1], true)
		"leave":
			var all := s.grown().filter(func(u): return u.job == "" and u.mate < 0 and not Sim.spoken_for(u))
			for u in all.slice(0, i): if s.grown().size() > 5: s.note("%s has gone. They took the good spoon." % u.name, "bad", u.pos); s._gone(u)
		"cowgone":
			var all := s.cows().filter(func(c): return not Maureen.is_her(s, c)); all.shuffle()
			for c in all.slice(0, mini(i, maxi(0, all.size() - 2))): s._gone(c)
		"spoil":
			for b in s.of("field"): for j in b.crop.size(): if b.crop[j] >= 0.0 and s.dice.randf() < n * minf(1.0, g.bad): b.crop[j] = 0.0
		"calm": s.raid_t = maxf(s.raid_t, 0.0) + n * D.DAY
		"chest": for j in i: var p := s._free_near(s.start + Vector2.from_angle(s.dice.randf() * TAU) * s.dice.randf_range(12, 18)); s._item("chest", p); s._reveal(p, 3)
		"trees", "rocks": _heap(s, Sim.TREE if f[0] == "trees" else Sim.ROCK, i)
		"tally": s.count(f[1], int(f[2]))
		"win": s._end("win", s.m().won)
## Whatever it is, a few of them. The clever ones have walked round to where nobody is looking
static func foes(s: Sim, k: String, n: int) -> void:
	var from := side(s); for j in clampi(n, 1, 9): s._spawn(k, s._out(from + Vector2(s.dice.randf_range(-2, 2), s.dice.randf_range(-2, 2))))
	s.ev("howl" if k == "wolf" else "groan" if k == "zombie" else "sting")
static func side(s: Sim) -> Vector2:
	if grade(s).wits == 0: return s.den
	var guard: Array = s.army().map(func(u): return u.pos) + s.of("tower").map(func(b): return b.mid()); var best := s.den; var bs := -1.0
	for j in 12:
		var p := s.start + Vector2.from_angle(j * TAU / 12) * 22.0; p = p.clamp(Vector2(4, 4), Vector2(D.S - 4, D.S - 4))
		if p.distance_to(s.start) < 13.0 or not s.open(Vector2i(p)) or not s._reach(p, s.start): continue
		var far: float = guard.reduce(func(m, v): return minf(m, v.distance_to(p)), 60.0) + s.dice.randf() * 4.0
		if far > bs: bs = far; best = p
	return best
static func raid(s: Sim, n: int) -> void:
	var w := s.war; w.on = true; w.took = 0; w.gold = 0; w.fell = 0; var from := side(s)
	for j in clampi(n, 1, 10): var u := s._spawn("raider", s._out(from + Vector2(s.dice.randf_range(-2, 2), s.dice.randf_range(-2, 2)))); u.look = s.dice.randi() % 1000; u.wait = s.time + 75.0; u.task = {"k": "raid"}
	s.ev("horn", {"at": from})
static func thieves(s: Sim, n: int) -> void:
	var all := s.sites.filter(func(b): return b.done and b.fell == 0 and b.type in Law.ROB); if all.is_empty(): return
	for j in n:
		var p := Town.road(s, 16.0); if p.x < 0: return
		var u := Town.stranger(s, "thief", p); u.task = {"st": 0, "b": all[s.dice.randi() % all.size()].id}; u.wait = 0.0; s.law.n += 1
static func _heap(s: Sim, k: int, n: int) -> void:
	for j in 300:
		var t := Vector2i(s.start + Vector2.from_angle(s.dice.randf() * TAU) * s.dice.randf_range(9.0, 14.0)); var fine := true
		for y in range(-1, 4): for x in range(-1, 4): if s.ground(t + Vector2i(x, y)) != Sim.GRASS or s.at(t + Vector2i(x, y)) or not s.open(t + Vector2i(x, y)): fine = false
		if not fine: continue
		for i in mini(n, 9): var p := t + Vector2i(i % 3, i / 3); s.turf(p, k); s._a.set_point_solid(p); s.ev("dug", {"t": p, "at": Vector2(p) + Vector2(0.5, 0.5), "g": k}); River._aside(s, p)
		return
