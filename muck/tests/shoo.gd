extends SceneTree
## Building on top of somebody: nothing goes up until a villager has come and everybody is off it, and nobody jumps
var bad := 0
func ok(t: String, b: bool) -> void: print(("ok   " if b else "FAIL ") + t); bad += int(not b)
func _init() -> void:
	for k in ["hut", "pasture", "well", "church"]:
		for sd in 3:
			var s := Sim.new(); s.new_game(3, 21 + sd, true, true); s.gold = 9999; s.wood = 999; s.stone = 999; for i in 6: s.step(0.1)
			var t := Vector2i(-1, -1)
			for i in 2600: var q := Vector2i(s.start + Vector2.from_angle(i * 2.4) * 0.5 * sqrt(i)); if s.can_place(k, q) == "": t = q; break
			var c := Vector2(t) + Vector2(D.B[k].w, D.B[k].h) * 0.5; var who: Array = [s.grown()[0], s.pets("dog")[0], s.cows()[0], s.pets("horse")[0]]
			for i in who.size(): who[i].pos = c + Vector2.from_angle(i * 1.6) * 0.3; who[i].inside = -1; who[i].task = {}; who[i].path = []; who[i].goal = Vector2i(-1, -1); who[i].hold = Vector2(-1, -1)
			for u in s.folk(): if u != who[0]: u.pos = s._free_near(s.start + Vector2(9, 0)); u.task = {}; u.path = []
			ok("%s put down on four of them %s" % [k, [s.place(k, t), s.squatters(s.sites[-1]).map(func(u): return u.kind), who.map(func(u): return [u.kind, u.alive, u.pos - c])]], s.squatters(s.sites[-1]).size() >= 4); var b: Site = s.sites[-1]; var was := {}; var jump := 0.0; var early := false; var there := -1.0; var began := -1.0; var n := 0
			for u in s.units: was[u.id] = u.pos
			var half := false; var sat := true
			while not b.done and n < 1500:
				s.raid_t = 1e9; s.step(0.1); s.events.clear(); n += 1
				for u in s.units:
					if was.has(u.id) and u.inside < 0 and u in who: jump = maxf(jump, u.pos.distance_to(was[u.id]))
					was[u.id] = u.pos
				var near: bool = s.folk().any(func(u): return u.task.get("k", "") == "build" and u.task.b == b.id and u.anim in ["wave", "hammer"])
				if near and there < 0: there = n / 10.0
				if there < 0 and not s.night(): sat = sat and who.slice(1).all(func(u): return u.pos.distance_to(c) < 0.5)
				if b.work > 0 and began < 0: began = n / 10.0; early = there < 0 or s.squatters(b).size() > 0
				if there > 0 and not half: half = true; var r := Sim.new(); var fine := r.restore(bytes_to_var(var_to_bytes(s.save()))); for i in 900: r.step(0.1); r.events.clear(); if r.site(b.id) == null or r.site(b.id).done: break
				if there > 0 and n % 1500 == 1499: print("stuck ", b.shoo, s.squatters(b).map(func(u): return u.kind))
			ok("%s %d: somebody came at %.1f, building began at %.1f, done at %.1f, furthest anybody moved in one go %.2f" % [k, sd, there, began, n / 10.0, jump], b.done and not early and jump < 0.6); ok("and the animals sat there till then", sat or k == "pasture")
	print("FAILED %d" % bad if bad else "all good"); quit()
