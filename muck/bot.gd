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
	if s.of("coop", false).size() * (5 if not aim.has("meals") else 2) < ppl + 1: plan.append("coop")
	if s.empty_hut() == null and s.of("hut", false).size() == s.of("hut").size(): plan.append("hut")
	if s.of("pasture", false).size() * 5 < maxi(1, aim.get("cows", 1)) and (s.of("pasture", false).is_empty() or s.pasture_room() == null): plan.insert(maxi(0, plan.size() - 1), "pasture")
	if want.call("tower") and s.of("tower", false).is_empty(): plan.append("tower")
	if want.call("church") and s.of("church", false).is_empty(): plan.append("church")
	if want.call("wizard") and s.of("wizard", false).is_empty(): plan.append("wizard")
	if s.of("well", false).size() * 10 < ppl: plan.append("well")
	if s.long:
		for j in s.jobs: if j.k == "build" and s.of(j.x, false).size() < j.base + j.n: plan.push_front(j.x)
		if s.cows().any(func(c): return c.home < 0) and s.pasture_room() == null and s.of("pasture", false).size() * 14 < ppl: plan.append("pasture")
	if Hag.waiting(s): Hag.answer(s, true)
	if s.caller.size(): var o: Array = Dream.words(s).opts.filter(func(q): return q[2]); Dream.answer(s, o[randi() % o.size()][1])
	if s.gift != "": plan.push_front(s.gift)
	if Dream.ready_(s): Dream.choose(s, Dream.ALL.keys().filter(func(k): return not k in s.dreamt).pick_random())
	for g in Dream.goals(s):
		if g[1] < g[2] and Dream.NEED.has(g[0]) and s.of(g[0], false).size() < g[2]: plan.push_front(g[0])
		if g[1] < g[2] and g[0] == "shops" and s.sites.all(func(b): return b.done): plan.push_front(["bakery", "beauty", "barber", "gym", "pub"].pick_random())
		if g[1] < g[2] and g[0] == "cows" and s.pasture_room() == null and s.of("pasture", false).size() == s.of("pasture").size(): plan.push_front("pasture")
	for t in plan:
		if Dream.NEED.has(t) and not Dream.is_(s, Dream.NEED[t]): continue
		if not t in allow and not t in D.ALWAYS and not t in D.EXTRA: continue
		if s.gold < s.price_of(t): break
		if s.wood < s.wood_of(t) or s.stone < s.stone_of(t):
			if s.marks.is_empty(): s.mark_near(s.start, "wood" if s.wood < s.wood_of(t) else "stone", 4)
			break
		var had := s.sites.size()
		if t == "fishing": var w := Vector2i(s.by_water(s.start) - Vector2.ONE); if s.can_place(t, w) == "": s.place(t, w); break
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
	if ppl < 7: s.price = 1
	else: s.price = 1
	s.tax = 1
	var n := func(j: String) -> int: return s.folk().filter(func(u): return u.job == j or (u.task.get("k", "") == "train" and D.TRAIN[s.site(u.task.b).type][0] == j)).size()
	if s.long: _long(s, adults, n)
	var goal_fight: bool = d.has("guard")
	var army := (2 if not s.long else maxi(2, ppl / 6)) if not goal_fight else (8 if d.guard[0] == "giant" else 6)
	if goal_fight and d.guard.size() > 1: army += 4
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
