class_name Bot
## Plays a mission by the obvious plan. Used by the tests, to prove each one can be won and roughly how long it takes.
static func act(s: Sim) -> void:
	var d := s.m()
	var allow: Array = d.build
	var ppl := s.folk().size()
	var adults := s.grown().size()
	var want := func(t: String) -> bool: return t in allow
	if Maureen.loose(s) and s.star.state == "loose" and s.pasture_room(): Maureen.attempt(s, "eggs" if s.meals() > Maureen.price(s) else "dog")
	if s.star.get("state", "") == "in" and s.star.answer == "": Maureen.answer(s, "keep")
	for f in s.of("field"): if s.needs_sowing(f): s.set_sow(f.id)
	var plan: Array = []
	var aim := {}
	for g in d.goal: aim[g[0]] = g[1]
	if s.of("coop", false).size() * (5 if not aim.has("meals") or s.quest.size() and s.meals() > ppl * 2 else (4 if s.quest.size() else 2)) < ppl + 1: plan.append("coop")
	if s.empty_hut() == null and s.of("hut", false).size() == s.of("hut").size(): plan.append("hut")
	if s.of("pasture", false).size() * 5 < maxi(1, aim.get("cows", 1)) and (s.of("pasture", false).is_empty() or s.pasture_room() == null): plan.insert(maxi(0, plan.size() - 1), "pasture")
	if want.call("tower") and s.of("tower", false).is_empty(): plan.append("tower")
	if want.call("church") and s.of("church", false).is_empty(): plan.append("church")
	if want.call("wizard") and s.of("wizard", false).is_empty(): plan.append("wizard")
	if s.of("well", false).size() * 10 < ppl: plan.append("well")
	if s.long:
		for j in s.jobs: if j.k == "build" and s.of(j.x, false).size() < j.base + j.n: plan.push_front(j.x)
		if s.cows().any(func(c): return c.home < 0) and s.pasture_room() == null and s.of("pasture", false).size() * 14 < ppl: plan.append("pasture")
	var extra: Array = _quest(s, d) if s.quest.size() else []
	for x in extra:
		if x == null or x in plan: continue
		if x in ["field", "bakery"] and s.of("coop").size() > 1: plan.push_front(x)
		else: plan.append(x)
	if Hag.waiting(s): Hag.answer(s, true)
	if s.caller.size(): var o: Array = Dream.words(s).opts.filter(func(q): return q[2]); Dream.answer(s, o[randi() % o.size()][1])
	if s.gift != "": plan.push_front(s.gift)
	if Dream.ready_(s): Dream.choose(s, Dream.ALL.keys().filter(func(k): return not k in s.dreamt).pick_random())
	for g in Dream.goals(s):
		if g[1] < g[2] and Dream.NEED.has(g[0]) and s.of(g[0], false).size() < g[2]: plan.push_front(g[0])
		if g[1] < g[2] and g[0] == "shops" and s.sites.all(func(b): return b.done): plan.push_front(["bakery", "beauty", "barber", "gym", "pub"].pick_random())
		if g[1] < g[2] and g[0] == "cows" and s.pasture_room() == null and s.of("pasture", false).size() == s.of("pasture").size(): plan.push_front("pasture")
	var save := 0      # what Mr Pinch will want tomorrow
	if d.has("levy") and s.quest.size():
		var left: float = d.levy[1] - fposmod(s.time / D.DAY - d.get("from", 0), d.levy[1])      # days until he is here
		if left < 1.3: save = d.levy[0]
		elif left < 2.0: save = d.levy[0] / 2
	for t in plan:
		if Dream.NEED.has(t) and not Dream.is_(s, Dream.NEED[t]) and not (s.quest.size() and t in allow): continue
		if t in d.get("ban", []): continue
		if not t in allow and not t in D.ALWAYS and not t in D.EXTRA: continue
		if s.gold - save < s.price_of(t): break
		if s.wood < s.wood_of(t) or s.stone < s.stone_of(t):
			if s.marks.is_empty(): s.mark_near(s.start, "wood" if s.wood < s.wood_of(t) else "stone", 4)
			break
		var had := s.sites.size()
		if t == "fishing": var w := Vector2i(s.by_water(s.start) - Vector2.ONE); if s.can_place(t, w) == "": s.place(t, w); break
		if t == "mill":
			for f in 4: var w := Vector2i(Stores.by_water(s, s.start, f) - Vector2(Site.span("mill", f)) * 0.5); if w.x >= 0 and s.can_place(t, w, false, false, f) == "": s.place(t, w, f); break
			continue
		for i in 60:
			var q := Vector2i(s.start + Vector2.from_angle(randf() * TAU) * randf_range(4, 11.0 if not s.long else 9.0 + 2.2 * sqrt(s.sites.size())))
			if s.can_place(t, q) == "": s.place(t, q); break
		if s.sites.size() == had and s.sites.size() > 8:      # no room in the middle
			for i in 60:
				var q := Vector2i(s.start + Vector2.from_angle(randf() * TAU) * randf_range(11, 22))
				if s.can_place(t, q) == "": s.place(t, q); break
			if s.sites.size() == had and s.plans.is_empty():      # then clear some, as anybody would
				for i in 200:
					var q := Vector2i(s.start + Vector2.from_angle(randf() * TAU) * randf_range(4, 16))
					if s.in_way(t, q).size() in range(1, 7): s.plan(t, q); break
	if s.quest.is_empty() or not d.goal.any(func(g): return g[0] in ["mood", "kin"]): s.price = 2 if s.hard > 1 and save > s.gold and Long.mood(s) > 45 else 1; s.tax = 1
	var n := func(j: String) -> int: return s.folk().filter(func(u): return u.job == j or (u.task.get("k", "") == "train" and D.TRAIN[s.site(u.task.b).type][0] == j)).size()
	if s.long: _long(s, adults, n)
	var goal_fight: bool = d.has("guard")
	var army := (2 if not s.long else maxi(2, ppl / 6)) if not goal_fight else (8 if d.guard[0] == "giant" else 6)
	if s.quest.size(): army = 6 if goal_fight else mini(army + ((1 + (s.hard + s.day() / 5 if Quest.chapter(s.mission) > 0 else 0)) if d.has("raid") else 0), adults / 2)
	elif goal_fight and d.guard.size() > 1: army += 4
	if d.goal.size() and d.goal[0][0] == "kill" and d.goal[0][1] == "wolf": army = 4
	for tr in [["wizard", 1], ["church", 1], ["tower", mini(army, adults - 5) if plan.is_empty() or not goal_fight else 1]]:
		for b in s.of(tr[0]):
			if n.call(D.TRAIN[tr[0]][0]) < tr[1] and s.gold > D.TRAIN[tr[0]][1] + 40: s.train(b.id)
	if goal_fight and n.call("soldier") >= army and not s.night():
		var foe := s.units.filter(func(u): return u.alive and u.kind in d.guard)
		var men := s.folk().filter(func(u): return u.job in ["soldier", "wizard"] and not u.order)
		var wiz := s.folk().filter(func(u): return u.job == "wizard")
		if d.has("traps"):
			for w in wiz:
				if w.mana >= 25:
					var hid := s.items.filter(func(i): return i.t == "trap" and not i.seen and i.pos.distance_to(w.pos) < 13)
					if hid.size(): s.cast(w.id, "see", hid[0].pos)
		if men.size() >= army and foe.size(): s.order(men.map(func(u): return u.id), foe[0].pos, foe[0].id)
	for w in s.folk().filter(func(u): return u.job == "wizard" and u.mana > 60):
		var b := s._near_beast(w.pos, 10)
		if b: s.cast(w.id, "fire", b.pos)
	if d.has("find") and s.units.filter(func(u): return u.alive and u.kind in ["nest", "wasp", "crypt"]).is_empty():
		var it := s.items.filter(func(i): return i.t == d.find)
		if it.size() and not s.folk().any(func(u): return u.task.get("k", "") == "pick"):
			var men := s.folk().filter(func(u): return u.job == "soldier")
			if men.size(): s.order([men[0].id], it[0].pos, -1, -1, it[0].id)

## The odd jobs of the endless village
static func _long(s: Sim, adults: int, n: Callable) -> void:
	var by := s.of("tower"); 
	for j in s.jobs:
		match j.k:
			"wood", "stone": if s.marks.size() < 3: s.mark_near(s.start, j.k, 5)
			"soldiers": if by.size() and n.call("soldier") < j.n and s.gold > 80: s.train(by[0].id)
			"happy": s.price = 0; s.tax = 0
			"item":
				var it := s.items.filter(func(i): return i.t == j.x)
				if it.size() and not s.folk().any(func(u): return u.task.get("k", "") == "pick"):
					var men := s.folk().filter(func(u): return u.job == "soldier" and u.food > 50); if men.is_empty(): men = s.grown().filter(func(u): return u.food > 60)
					if men.size(): s.order([men[0].id], it[0].pos, -1, -1, it[0].id)
			"nest", "crypt", "giant":
				var foe := s.unit(j.u); var men := s.folk().filter(func(u): return u.job in ["soldier", "wizard"] and not u.order and u.food > 45)
				if foe and not s.night() and men.size() >= (9 if j.k == "giant" else 5): s.order(men.map(func(u): return u.id), foe.pos, foe.id)
	if s.mark_near(s.start, "wood", 0) == 0 and s.marks.is_empty() and s.wood < 60: s.mark_near(s.start, "wood", 4); s.mark_near(s.start, "stone", 2)

## The sixty missions: whatever the page asks for, and the extra star if there is anything to spare. What to build comes back, the rest is done here
static func _quest(s: Sim, d: Dictionary) -> Array:
	var plan: Array = []; var n := s.folk().size(); var calm := not s.night(); var keep := 45
	for g in d.goal + (d.bonus if s.time - d.get("from", 0) * D.DAY > D.DAY * 1.5 else []):
		if Quest.met(s, g): continue
		match g[0]:
			"build": if s.of(g[1], false).size() < g[2]: plan.append(g[1])
			"job":
				var at: String = D.TRAIN.keys().filter(func(k): return D.TRAIN[k][0] == g[1])[0]
				if s.of(at, false).is_empty(): plan.append(at)
			"made":
				if g[1] in ["bread", "flour"]:
					for q in [["field", clampi(g[2] / 14, 1, 4)], ["bakery", 1]]: if s.of(q[0], false).size() < q[1]: plan.append(q[0])
				if g[1] in ["planted", "paths"] and s.time > 40.0 and s.digs.size() < 5 and calm:
					for i in 60:
						var t := Vector2i(s.start + Vector2.from_angle(randf() * TAU) * randf_range(3.0, 14.0))
						if s.digs.size() >= 6: break
						if s.ground(t) == Sim.GRASS: River.mark(s, t, "plant" if g[1] == "planted" else "path")
				if g[1] == "chests" and calm: _fetch(s, "chest", n)
				if g[1] in ["bacon", "wool", "coats"]: var pen := "sty" if g[1] == "bacon" else "fold"; if s.of(pen, false).size() < clampi(g[2] / (32 if pen == "sty" else 7), 1, 3): plan.push_front(pen)
				if g[1] == "milk":
					if s.of("dairy", false).is_empty(): plan.append("dairy")
					elif s.pasture_room() == null and s.of("pasture", false).size() < 3: plan.append("pasture")
				if g[1] == "guests" and s.of("market", false).size() < 2: plan.push_front("market")
				if g[1] == "nicked" and s.of("jail", false).is_empty(): plan.push_front("jail")
				if g[1] == "healed" and s.of("hospital", false).is_empty(): plan.push_front("hospital")
				if g[1] == "lodgers" and s.of("inn", false).is_empty(): plan.push_front("inn")
				if g[1] == "flour" and s.of("mill", false).is_empty(): plan.append("mill")
			"herd": var pen2 := "sty" if g[1] == "pig" else "fold"; if s.of(pen2, false).size() * 5 < g[2]: plan.push_front(pen2)
			"earn": if "market" in d.build and s.of("market", false).size() < 2: plan.append("market")
			"send":
				var have: int = s.meals() if g[1] == "meals" else s.get(g[1]); var spare: int = have - (n * 2 if g[1] == "meals" else keep)
				if spare > 10: Quest.send(s, g[1], spare)
				if g[1] in ["wood", "stone"] and s.marks.size() < 6: s.mark_near(s.start, g[1], 6)
			"mood": s.price = 0; s.tax = 0; if s.of("flowers", false).size() < 4: plan.append("flowers")
			"kin", "born": if s.of("hut", false).size() < mini(5, s.grown().size() / 2 + 1): plan.append("hut")
			"item": pass
	if "coop" in d.get("ban", []) and s.meals() < n * 3:      # no hens, so something else
		if s.of("fishing", false).size() * 7 < n and s.near_water() and not "fishing" in d.ban: plan.push_front("fishing")
		elif s.of("sty", false).size() * 9 < n and not "sty" in d.ban: plan.push_front("sty")
	if Doom.hot(s).size() and not s.doom.bell: s.doom.bell = true; Doom.muster(s)
	if s.wood < 45 and s.marks.size() < 4: s.mark_near(s.start, "wood", 5)
	if s.stone < 25 and s.marks.size() < 6: s.mark_near(s.start, "stone", 3)
	for g in d.star: if g[0] in ["price", "tax"]: s.set(g[0], mini(s.get(g[0]), g[1]))
	if d.goal.any(func(g): return g[0] == "kin"): s.price = 0; s.tax = 0
	# cows that cannot be got at want a bridge
	if not s.sites.any(func(b): return b.type == "none") and s.digs.is_empty() and calm:
		var over := s.cows().filter(func(c): return c.home < 0 and not Maureen.is_her(s, c) and not s._reach(c.pos, s.start))
		if over.size():
			var line := s.start; var to: Vector2 = over[0].pos; var hit := Vector2i(-1, -1)
			for i in 200: line = line.move_toward(to, 0.4); if Span.river(s, Vector2i(line)): hit = Vector2i(line); break
			if hit.x >= 0:
				if not s.seen(hit):
					var u: Array = s.grown().filter(func(v): return not v.order and v.food > 40)
					if u.size(): s.order([u[0].id], s._free_near(Vector2(hit).move_toward(s.start, 4.0)))
				elif s.wood >= 30:
					var o := Span.best(s, hit, 1)
					if not o.has("e"): Span.put(s, o)
	if calm and s.pasture_room() and not s.folk().any(func(u): return u.task.get("k", "") == "herd"):
		var loose := s.cows().filter(func(c): return c.home < 0 and not Maureen.is_her(s, c) and s._reach(c.pos, s.start)); var hands := s.grown().filter(func(u): return u.job == "" and not u.order and u.food > 45 and u.water > 45)
		if loose.size() and hands.size(): s.order([hands[0].id], loose[0].pos, loose[0].id)
	if d.goal.any(func(g): return g[0] == "meals" and not Quest.met(s, g)) and s.gold > 120 and s.sites.all(func(b): return b.done): plan.append("coop")
	if s.units.any(func(u): return u.alive and u.kind in ["raider", "thief"]) and calm:
		for u in s.army(): if not u.order: var b := s.units.filter(func(x): return x.alive and x.kind == "raider"); if b.size(): s.order([u.id], b[0].pos, b[0].id)
	return plan
static func _fetch(s: Sim, k: String, n: int) -> void:
	if s.folk().any(func(u): return u.task.get("k", "") == "pick") or n < 6: return
	var it := s.items.filter(func(i): return i.t == k and s._reach(i.pos, s.start) and not s.units.any(func(u): return u.alive and u.kind in D.BEASTS and u.pos.distance_to(i.pos) < 15.0)); if it.is_empty(): return
	it.sort_custom(func(a, b): return a.pos.distance_to(s.start) < b.pos.distance_to(s.start))
	var men := s.grown().filter(func(u): return u.food > 60 and u.water > 60 and u.mate < 0); if men.is_empty(): men = s.grown().filter(func(u): return u.food > 60 and u.water > 60)
	if men.size(): s.order([men[0].id], it[0].pos, -1, -1, it[0].id)
