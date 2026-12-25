class_name Bot
## Plays a mission by the obvious plan. Used by the tests, to prove each one can be won and roughly how long it takes.
static func act(s: Sim) -> void:
	var d := s.m()
	var allow: Array = d.build
	var ppl := s.folk().size()
	var adults := s.grown().size()
	var want := func(t: String) -> bool: return t in allow
	for f in s.of("field"): if s.needs_sowing(f): s.set_sow(f.id)
	var plan: Array = []
	var aim := {}
	for g in d.goal: aim[g[0]] = g[1]
	if s.of("coop", false).size() * (5 if not aim.has("meals") else 2) < ppl + 1: plan.append("coop")
	if s.empty_hut() == null and s.of("hut", false).size() == s.of("hut").size(): plan.append("hut")
	if s.of("pasture", false).size() * 5 < maxi(1, aim.get("cows", 1)) and (s.of("pasture", false).is_empty() or s.pasture_room() == null): plan.append("pasture")
	if want.call("tower") and s.of("tower", false).is_empty(): plan.append("tower")
	if want.call("church") and s.of("church", false).is_empty(): plan.append("church")
	if want.call("wizard") and s.of("wizard", false).is_empty(): plan.append("wizard")
	if s.of("well", false).size() * 10 < ppl: plan.append("well")
	for t in plan:
		if not t in allow: continue
		if s.gold < D.B[t].cost: break
		if s.wood < D.B[t].wood or s.stone < D.B[t].stone:
			if s.marks.is_empty(): s.mark_near(s.start, "wood" if s.wood < D.B[t].wood else "stone", 4)
			break
		for i in 60:
			var q := Vector2i(s.start + Vector2.from_angle(randf() * TAU) * randf_range(4, 11))
			if s.can_place(t, q) == "": s.place(t, q); break
	if ppl < 7: s.price = 1
	else: s.price = 1
	s.tax = 1
	var n := func(j: String) -> int: return s.folk().filter(func(u): return u.job == j or (u.task.get("k", "") == "train" and D.TRAIN[s.site(u.task.b).type][0] == j)).size()
	var goal_fight: bool = d.has("guard")
	var army := 2 if not goal_fight else (8 if d.guard[0] == "giant" else 6)
	if goal_fight and d.guard.size() > 1: army += 4
	if d.goal[0][0] == "kill" and d.goal[0][1] == "wolf": army = 4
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
