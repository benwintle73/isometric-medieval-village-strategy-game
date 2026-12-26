extends SceneTree
## Directed cases. CASE=freeze|famine|order|claim|reset
const Acct := preload("res://tests/who_died.gd")
func quiet(s: Sim) -> void: s.raid_t = 1e9; s.pox = 1e9; s.war = {"next": 1e9, "n": 0, "told": false, "on": false, "took": 0, "gold": 0, "fell": 0}; s.hag = {"t": 1e9, "n": 0, "yes": 0}
func _init() -> void:
	match OS.get_environment("CASE"):
		"freeze":
			for far_ in [0, 16]:
				for kind in ["wolf", "camp"]:
					var s: Sim = Acct.make(0, 20, 5); quiet(s); for i in 20: s.step(0.1)
					var u: U = s.folk().filter(func(v): return v.job == "soldier")[0]
					s._task(u, {}); u.pos = s._free_near(s.start); u.hold = u.pos + Vector2(far_, 0); u.food = 60; u.water = 60; u.hp = 150
					var b := s._spawn(kind, s._free_near(u.pos + Vector2(4, 0))); var p0 := u.pos; var moved := 0.0; var idle := 0.0
					var bh := b.hp
					for t in 1500:
						s.raid_t = 1e9; var q := u.pos; s.step(0.1); s.events.clear(); moved += u.pos.distance_to(q); if u.pos == q and u.task.is_empty(): idle += 0.1
						if not u.alive or not b.alive: break
					print("freeze: post %d tiles away, %s 4 tiles off: frozen %.0fs of 150, walked %.1f, soldier alive %s hp%d food %d water %d, beast alive %s hp %d/%d" % [far_, kind, idle, moved, u.alive, u.hp, u.food, u.water, b.alive, b.hp, bh])
		"famine":
			for start_food in [15, 30]:
				var s: Sim = Acct.make(0, 20, 5); quiet(s); for i in 20: s.step(0.1)
				for b in s.sites:
					b.stock = 0
					if b.type == "coop": b.raw = 13.0
					if b.type == "bakery": b.raw = 20.0
				for u in s.folk(): u.food = start_food; u.water = 95; u.job = ""
				s.time = s.day() * D.DAY + 2.0; s.gold = 0; s.ate = 0; s.made = 0; var log := []; var flips := 0; var lk := {}
				for t in 500:
					s.step(0.1); s.events.clear()
					for u in s.folk():
						if lk.has(u.id) and not is_same(lk[u.id], u.task): flips += 1
						lk[u.id] = u.task
					if t % 100 == 99: log.append("%ds meals %d eaten %d made %d eggs-left %d wheat-left %d" % [(t + 1) / 10, s.meals(), s.ate, s.made, s.of("coop").reduce(func(a, b): return a + int(b.raw), 0), s.of("bakery").reduce(func(a, b): return a + int(b.raw), 0)])
				var k := {}; for u in s.folk(): k[u.task.get("k", "-")] = k.get(u.task.get("k", "-"), 0) + 1
				print("famine: %d people, food %d, empty larder: task changes %.1f per person per 10s | %s | now %s" % [s.folk().size(), start_food, flips / 5.0 / s.folk().size(), log, k])
		"order":
			for dist in [15, 30, 45]:
				for k in ["move", "fight"]:
					var s: Sim = Acct.make(0, 20, 5); quiet(s); for i in 20: s.step(0.1)
					var u: U = s.grown().filter(func(v): return v.job == "")[0]; if k == "fight": u.job = "soldier"; u.hp = 150
					var at := Vector2(-1, -1)
					for i in 4000:
						var q: Vector2 = s.start + Vector2.from_angle(randf() * TAU) * dist
						if s.in_map(Vector2i(q)) and s.open(Vector2i(q)) and s._reach(s.start, q): at = q; break
					if at.x < 0: print("none"); continue
					s._reveal(at, 5); u.pos = at; u.food = 90; u.water = 50; u.age = 25
					if k == "move": u.job = "soldier"; u.hold = at; s._task(u, {"k": "move", "at": at + Vector2(1, 0)}, true)
					else: var g := s._spawn("giant", at + Vector2(2, 0)); g.hold = g.pos; g.hp = 99999; u.hp = 9999; s._task(u, {"k": "fight", "u": g.id}, true)
					var low := 0.0; var zero := 0.0
					for t in 1500:
						s.step(0.1); s.events.clear(); s.raid_t = 1e9
						if u.water < 10: low += 0.1
						if u.water <= 0: zero += 0.1
						if not u.alive: break
					print("order %s at %d tiles: alive %s, under 10 for %.0fs, at nothing for %.0fs, task now %s" % [k, dist, u.alive, low, zero, u.task.get("k", "-")])
		"hide":
			for sd in [5, 6]:
				var s: Sim = Acct.make(1, 60, sd); quiet(s); for i in 20: s.step(0.1)
				for u in s.folk(): if u.job != "": u.job = ""; u.hp = 60
				var hs := s.of("hut"); var dead := 0; var n := 0; var far_ := 0.0; var secs := 0.0
				for i in 40:
					var u := s._folk(true, s._free_near(s.start + Vector2.from_angle(randf() * TAU) * randf_range(2, 14))); u.age = 11.0; u.hp = u.top(); u.home = hs[randi() % hs.size()].id; u.food = 90; u.water = 90
					var b := s._spawn("wolf", s._free_near(u.pos + Vector2.from_angle(randf() * TAU) * 6.0)); b.foe = u.id; n += 1; far_ += s.site(u.home).mid().distance_to(u.pos)
					for t in 160:
						s.raid_t = 1e9; s.time = 200.0; s.step(0.1); s.events.clear()
						if not u.alive or not b.alive: break
						for v in s.folk(): v.food = 80; v.water = 80
					if not u.alive: dead += 1
					u.alive = false; b.alive = false
				print("hide: seed %d, child of 11 with a wolf 6 tiles off, home %.0f tiles away on average: %d of %d killed" % [sd, far_ / n, dead, n])
		"last":      # nearly dead, with food N tiles off, and somebody else has just starved
			for d in [2, 6, 12]:
				var s: Sim = Acct.make(0, 20, 5); quiet(s); for i in 20: s.step(0.1)
				var c: Site = s.of("coop")[0]; c.stock = 20; var u: U = s.grown().filter(func(v): return v.job == "")[0]
				
				for i in 4000:      # d steps away on foot, not as the crow flies
					var p: Vector2 = s._free_near(s.start + Vector2.from_angle(randf() * TAU) * randf_range(0, 14)); if s._a.get_id_path(Vector2i(p), c.door()).size() == d + 1: u.pos = p; break
				print("   path is %d steps" % (s._a.get_id_path(Vector2i(u.pos), c.door()).size() - 1))
				u.food = 0; u.water = 90; u.hp = 2.9; u.age = 30; s._task(u, {}); s.famine = s.time + 39; var q := u.pos; var still := 0
				for t in 600:
					var o := u.pos; s.step(0.1); s.events.clear(); s.raid_t = 1e9
					if u.pos == o and u.food <= 0 and u.alive: still += 1
					if not u.alive: break
				print("last legs: %.0f steps from a hen house with 20 meals: alive after 60s %s, food %d, stood still while starving %.0fs, walked %.1f" % [d, u.alive, u.food, still / 10.0, q.distance_to(u.pos)])
		"priest":
			for job in ["priest", "wizard", "soldier"]:
				var dead := 0; var stood := 0.0; var s: Sim = Acct.make(1, 40, 5); quiet(s); for i in 20: s.step(0.1)
				for u in s.folk(): u.job = ""
				for u in s.units: if u.kind == "dog": u.alive = false
				for i in 20:
					var u := s._folk(false, s.start); u.pos = s._free_near(s.start + Vector2.from_angle(randf() * TAU) * 8.0); u.age = 30.0; u.job = job; u.hp = u.top(); u.food = 90; u.water = 90; u.hold = u.pos
					var b := s._spawn("raider", s._free_near(u.pos + Vector2(4, 0))); b.wait = s.time + 75; b.task = {"k": "raid"}
					for t in 300:
						s.raid_t = 1e9; s.time = 200.0; var q := u.pos; s.step(0.1); s.events.clear()
						for v in s.folk(): v.food = 80; v.water = 80
						if u.pos == q and u.inside < 0 and b.pos.distance_to(u.pos) < 1.5 and u.task.get("k", "") != "fight": stood += 0.1
						if not u.alive or not b.alive: break
					if not u.alive: dead += 1
					u.alive = false; b.alive = false
				print("priest: one %s and one raider, 20 times: %d killed, stood there being hit without lifting a finger %.0fs" % [job, dead, stood])
		"bury":
			var s: Sim = Acct.make(0, 60, 5); quiet(s); Acct.build(s, "cemetery"); for i in 20: s.step(0.1)
			var n := 0; var t0 := s.time
			for u in s.folk().slice(0, 12): s._die(u, "fell over"); n += 1
			var kept := s.graves.size(); var log := []
			for t in 3000:
				s.step(0.1); s.events.clear(); s.raid_t = 1e9
				if t % 500 == 499: log.append("%ds: %d buried, %d not" % [(t + 1) / 10, s.graves.filter(func(g): return g.get("s", -1) >= 0).size(), s.graves.filter(func(g): return g.get("s", -1) < 0).size()])
			print("bury: %d died at once, %d have a grave at all | %s" % [n, kept, log])
		"disaster":
			for kind in ["people", "food", "wells", "all"]:
				for bot in [false, true]:
					var s: Sim = Acct.make(0, 40, 5); quiet(s); for i in 20: s.step(0.1)
					s.gold = 100; s.wood = 30; s.stone = 10
					if kind in ["people", "all"]: for u in s.folk().slice(5): s._die(u, "fell over")
					if kind in ["food", "all"]: for b in s.sites.duplicate(): if b.type in ["coop", "bakery", "field"]: s._ruin(b)
					if kind in ["wells", "all"]: for b in s.sites.duplicate(): if b.type == "well": s._ruin(b)
					var d0 := s.died; var b0 := s.born; var n0 := s.folk().size(); var log := []; var clock := Time.get_ticks_msec(); var t := 0; var why := {}
					while t < 9000 and Time.get_ticks_msec() - clock < 10500:
						if bot and t % 20 == 0: Bot.act(s)
						s.step(0.1); t += 1
						for v in s.events: if v.e == "note": for q in ["starved", "thirst", "strangers", "empty beds", "wandered in", "turnips. He", "pie man", "old age"]: if q in v.text: why[q] = why.get(q, 0) + 1
						s.events.clear()
						if t % 1500 == 0: log.append(s.folk().size())
					print("disaster %s, player %s: people %d, every 150s %s, born %d died %d meals %d gold %d %s" % [kind, "plays" if bot else "idle", n0, log, s.born - b0, s.died - d0, s.meals(), s.gold, why])
		"leave":
			for pt in [[1, 1], [2, 1], [3, 1], [2, 2], [3, 3]]:
				var s: Sim = Acct.make(0, 40, 5); quiet(s); s.price = pt[0]; s.tax = pt[1]; var n0 := s.folk().size(); var log := []; var left := 0; var back := 0
				for t in 4000:
					s.step(0.1); s.raid_t = 1e9
					for v in s.events: if v.e == "note": if "left to find" in v.text: left += 1
					s.events.clear()
					if t == 2000: s.price = 1; s.tax = 1
					if t % 1000 == 999: log.append("%d people mood %d" % [s.folk().size(), Long.mood(s)])
				print("leave: %s, %s tax for 200s, then fair: %d people, %d left, every 100s %s" % [D.PRICES[pt[0]], D.TAXES[pt[1]], n0, left, log])
		"far":      # a child at the far end of the village from home, a hut close by
			for sd in [5, 6]:
				var s: Sim = Acct.make(1, 60, sd); quiet(s); for i in 20: s.step(0.1)
				for u in s.folk(): if u.job != "": u.job = ""; u.hp = 60
				for u in s.units: if u.kind == "dog": u.alive = false
				var hs := s.of("hut"); var dead := 0; var n := 0; var far_ := 0.0; var near_ := 0.0
				for i in 25:
					var p: Vector2 = s._free_near(s.start + Vector2.from_angle(randf() * TAU) * randf_range(6, 14)); hs.sort_custom(func(a, b): return a.mid().distance_to(p) > b.mid().distance_to(p))
					var u := s._folk(true, p); u.pos = p; u.age = 11.0; u.hp = u.top(); u.home = hs[0].id; u.food = 90; u.water = 90
					var b := s._spawn("wolf", s._free_near(u.pos + Vector2.from_angle(randf() * TAU) * 6.0)); b.foe = u.id; n += 1; far_ += hs[0].mid().distance_to(p); near_ += hs[-1].mid().distance_to(p)
					for t in 160:
						s.raid_t = 1e9; s.time = 200.0; s.step(0.1); s.events.clear()
						if not u.alive or not b.alive: break
						for v in s.folk(): v.food = 80; v.water = 80
					if not u.alive: dead += 1
					u.alive = false; b.alive = false
				print("far: seed %d, child of 11 with a wolf 6 tiles off, home %.0f away, nearest hut %.0f: %d of %d killed" % [sd, far_ / n, near_ / n, dead, n])
	quit()
