extends SceneTree
## Every death and departure, by cause. SAVE= or E= era, N= people to start, SEED=, T= game seconds, BOT=0/1
var last := {}; var spell := {}; var hist := {}
func env(k: String, d: String) -> String: return OS.get_environment(k) if OS.has_environment(k) else d
static func build(s: Sim, k: String, r := 26.0) -> Site:
	s.wood = 9999; s.stone = 9999; s.gold = 99999
	for i in 900:
		var q := Vector2i(s.start + Vector2.from_angle(s.rng.randf() * TAU) * s.rng.randf_range(3, 5 + r * i / 900.0))
		if s.can_place(k, q, false) == "": var b := s._put(k, q, true); if b: b.style = s.era; return b
	return null
static func make(e: int, n: int, sd: int) -> Sim:
	seed(sd); var s := Sim.new(); s.new_game(3, sd, true, true); s.era = e; s.time = Long.age(e).from * 11.0 if e > -2 else 0.0
	var hold: int = Long.hold(e)
	if n > 8:
		s._reveal(s.start, 26)
		for i in n: s._folk(i % 2 == 0, s._free_near(s.start)).age = s.rng.randf_range(4, 60)
		for i in ceili(n / 3.2 / hold): build(s, "hut")
		for i in ceili(n / 12.0): build(s, "well")
		for i in ceili(n / 9.0): build(s, "coop").stock = 8
		for i in ceili(n / 20.0): var f := build(s, "field"); if f: f.sow = s.season() < 2
		for i in ceili(n / 40.0): var b := build(s, "bakery"); if b: b.stock = 20
		for i in ceili(n / 50.0): build(s, "tower")
		s.gold = 400; s.wood = 60; s.stone = 40; s._plenty()
		for i in n / 14: var g := s.grown().filter(func(u): return u.job == ""); if g.size(): g[0].job = "soldier"; g[0].hp = 150
	return s
func _init() -> void:
	var s: Sim
	if OS.has_environment("SAVE"): seed(int(env("SEED", "1"))); s = Sim.new(); s.restore(FileAccess.open(OS.get_environment("SAVE"), FileAccess.READ).get_var()); s.dice.seed = int(env("SEED", "1"))
	else: s = make(int(env("E", "0")), int(env("N", "8")), int(env("SEED", "1")))
	var T := int(env("T", "1200")); var bot := env("BOT", "1") == "1"; var clock := Time.get_ticks_msec(); var n0 := s.folk().size(); var why := {}; var notes: Array = []; var t := 0; var born0 := s.born; var died0 := s.died; var kill_ := []; var hurt := {}; var cyc := []; var lo := n0; var minmeal := 9999
	while t < T * 10 and Time.get_ticks_msec() - clock < 75000:
		if bot and t % 20 == 0: Bot.act(s)
		s.step(0.1); t += 1
		for u in s.units:
			if u.kind != "folk": continue
			if u.alive: hurt[u.id] = [u.task.get("k", "-") + ("!" if u.order else ""), u.pos, u.job, u.hp]
			elif u.hp <= 0 and u.food > 0 and u.water > 0 and not cyc.has(u.id):
				cyc.append(u.id); var b: U = null
				for v in s.units: if v.alive and v.kind in D.BEASTS and (b == null or v.pos.distance_to(u.pos) < b.pos.distance_to(u.pos)): b = v
				var hm: Site = s.site(u.home); var nh := 99.0; for h in s.of("hut"): nh = minf(nh, h.mid().distance_to(u.pos))
				kill_.append("%s %d %s %s home%d hut%d start%d %s" % [b.kind if b else "?", u.age, u.job if u.job else "-", hurt.get(u.id, ["?"])[0], hm.mid().distance_to(u.pos) if hm else -1.0, nh, s.start.distance_to(u.pos), "night" if s.night() else ""])
		for v in s.events:
			if v.e != "note": continue
			var x: String = v.text
			for q in ["starved", "thirst", "old age", "killed by", "trap,", "left to find", "strangers", "empty beds", "wandered in", "turnips. He", "pie man"]: if q in x: var kk: String = q if q != "killed by" else x.substr(x.find("killed")).split(",")[0]; why[kk] = why.get(kk, 0) + 1; if q in ["starved", "thirst"]: notes.append("%d:%s" % [s.time, x])
		s.events.clear()
		minmeal = mini(minmeal, s.meals())
		for u in s.units:
			if u.kind != "folk": continue
			var w: float = minf(u.food, u.water); var what := "F" if u.food < u.water else "W"
			if w < 10 and u.alive:
				var r: Array = spell.get(u.id, [0.0, {}, u.name, int(u.age), s.time]); r[0] += 0.1; var k: String = "%s:%s%s" % [what, u.task.get("k", "-"), "!" if u.order else ""]; if s.meals() > 5 and what == "F": k += "+m"
				if what == "W" and s.of("well").size(): k += "+w"
				r[1][k] = r[1].get(k, 0.0) + 0.1; spell[u.id] = r
			elif spell.has(u.id):
				if spell[u.id][0] > 40: hist[hist.size()] = spell[u.id]
				spell.erase(u.id)
	for i in spell: if spell[i][0] > 40: hist[hist.size()] = spell[i]
	print("%s E%s N%s seed%s | %ds real%ds | people %d>%d low? born %d died %d | meals %d min %d eaten/day %s | %s" % [env("SAVE", "").get_file(), env("E", ""), env("N", ""), env("SEED", "1"), t / 10, (Time.get_ticks_msec() - clock) / 1000, n0, s.folk().size(), s.born - born0, s.died - died0, s.meals(), minmeal, s.larder, why])
	if kill_.size() and env("K", "") != "": print("    kills: ", kill_)
	if notes.size(): print("   ", notes.slice(0, 5))
	var h := hist.values(); h.sort_custom(func(a, b): return a[0] > b[0])
	if h.size():
		var tot := {}; for q in h: for k in q[1]: tot[k] = tot.get(k, 0.0) + q[1][k]
		var ks := tot.keys(); ks.sort_custom(func(a, b): return tot[a] > tot[b])
		print("    low>40s: %d spells, longest %.0f (%s %d @%d), by task: %s" % [h.size(), h[0][0], h[0][2], h[0][3], h[0][4], ks.slice(0, 10).map(func(k): return "%s=%.0f" % [k, tot[k]])])
	quit()
