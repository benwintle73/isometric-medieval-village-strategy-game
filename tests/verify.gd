extends SceneTree
## Rules that the mission depends on. CASE = miss | poor | guard | orders | save | years ; prints one line per check.
var s: Sim
var bot
var bad := 0
var silent := {}
func ok(c: bool, t: String) -> void:
	print("  %s %s" % ["ok  " if c else "FAIL", t])
	if not c: bad += 1
func start(sd := 3) -> void:
	s = Sim.new(); s.new_game(sd); bot = load("res://tests/bot.gd").new(); bot.s = s
var strat := ""
func run(secs: float, until: Callable = Callable()) -> bool:
	var t := s.time + secs
	while s.time < t and s.result == "":
		if strat != "": bot.think(strat)
		s.step(0.1)
		for v in s.living():
			if v.status in ["Nothing to do", "Waiting for timber"] and v.stall == "": silent[v.status] = 1
		s.events.clear()
		if until.is_valid() and until.call(): return true
	return false
func ids(names: Array) -> Array: return names.map(func(n): return bot.who(n).id)
func _init() -> void:
	call(OS.get_environment("CASE"))
	ok(s.watchdog_hits == 0 and silent.is_empty(), "nobody stopped without a reason (%d, %s)" % [s.watchdog_hits, silent])
	print("%s: %d failed" % [OS.get_environment("CASE"), bad])
	quit()

func miss() -> void:
	start(int(OS.get_environment("SEED")) if OS.get_environment("SEED") else 1); strat = "guard"
	run(1e4, func(): return s.day() == 8)
	strat = ""
	var all := s.living().filter(func(v): return v.age >= 14).map(func(v): return v.id)
	while s.day() < 12:   # everyone sent to stand by the barn all autumn
		for i in all:
			if s.villager(i).order.is_empty(): s.cmd_order([i], {"kind": "guard", "pos": Vector2(20.5, 21.5)})
		run(1)
	ok(s.stats.reaped == 0 and s.stats.lost_frost > 0, "harvest missed: reaped %d, lost to frost %d" % [s.stats.reaped, s.stats.lost_frost])
	var before := s.food_days()
	print("     winter starts with %.1f days of food, %s" % [before, s.result])
	s.cmd_clear(all)
	s.cmd_price(0)
	for n in ["Osric", "Hesper"]: s.cmd_train(bot.who(n).id, "forager")
	bot.place_near("fishery", Vector2i(25, 25), 8)
	var low := 99.0
	while s.result == "": run(20); low = minf(low, s.total_meals())
	print("     ", s.result_why, " ", s.villagers.filter(func(v): return not v.alive).map(func(v): return [v.name, v.cause]))
	ok(s.result == "win", "recovered by fishing and a free table: %s, %d of six alive, lowest store %d meals" % [s.result, s.starters_alive(), low])

func poor() -> void:
	start(); strat = ""
	s.cmd_price(5)
	ok(run(700, func(): return s.hardship().any(func(h): return h.why == "poor")), "dear meals leave a house unable to pay on day %d" % (s.day() + 1))
	print("     ", s.hardship())
	s.cmd_price(0); run(60)
	ok(not s.hardship().any(func(h): return h.why == "poor"), "lowering the price feeds them again")
	start()
	var all := s.living().map(func(v): return v.id)
	for b in s.buildings: if b.type == "market": for k in b.store: b.store[k] = 0
	for i in all: s.cmd_order([i], {"kind": "guard", "pos": Vector2(8.5, 25.5)})
	ok(run(300, func(): return s.hardship().any(func(h): return h.why == "undelivered")), "bare shelf with full barn is reported as nobody carrying")
	print("     ", s.hardship())
	s.cmd_clear(all); run(60)
	ok(s.hardship().is_empty(), "releasing them restocks the market")
	start()
	for b in s.buildings: for k in b.store: if k != "timber": b.store[k] = 0
	for n in s.nodes: if n.k == "berry": n.amt = 0
	ok(run(300, func(): return s.hardship().any(func(h): return h.why == "none")), "empty stores are reported as no food at all")
	print("     ", s.hardship(), " idle says: ", s.living().map(func(v): return v.stall))

func guard() -> void:
	var tally := {}
	for who in ["", "Hesper"]:
		start(5); strat = "bell"
		s.coin = 200
		bot.place_near("watchpost", Vector2i(17, 25), 7)
		run(1e4, func(): return s.first("watchpost") != null)
		if who:
			var c := s.coin
			ok(s.cmd_train(bot.who(who).id, "guard") == "" and s.coin == c - 12, "training costs 12 coin")
			run(80, func(): return bot.who(who).occ == "guard")
			ok(bot.who(who).occ == "guard", "%s became a guard" % who)
		var field := 0; var farm := 0
		while s.day() < 12 and s.result == "":
			run(1)
			for v in s.living():
				if v.status.contains("arley") or v.status.contains("eap") or v.status.contains("heaves") or v.status.contains("Weeding"):
					farm += 1
					if v.name == who and v.order.is_empty(): field += 1
		if who: ok(field == 0, "%s did no field work in the whole growing season (others: %d s)" % [who, farm])
		tally[who] = [s.stats.reaped, farm]
		if who:
			ok(s.cmd_stand_down(bot.who(who).id) == "" and bot.who(who).occ == "farmer", "stood down, a farmer again")
			run(100)
			ok(bot.who(who).occ == "farmer", "and working: %s" % bot.who(who).status)
	print("     reaped with everyone / with one on guard: ", tally)

func orders() -> void:
	start(); strat = ""
	run(20)
	var o = bot.who("Osric")
	var routine := func(v): return v.order.is_empty()
	s.cmd_order([o.id], {"kind": "move", "tile": Vector2i(10, 30)})
	ok(run(60, func(): return o.pos.distance_to(Vector2(10.5, 30.5)) < 1.5), "move arrives")
	ok(run(30, func(): return routine.call(o) and o.status != "Waiting here a moment"), "then goes back to: " + o.status)
	s.cmd_order([o.id], {"kind": "scout", "tile": Vector2i(20, 32)})
	ok(run(80, routine.bind(o)), "scout ends by itself")
	var n = s._nearest_node(o, "tree", -1)
	s.cmd_order([o.id], {"kind": "chop", "nid": n.id})
	var t0 := s.stored("timber")
	ok(run(120, routine.bind(o)), "felling one tree ends by itself, timber %d to %d" % [t0, s.stored("timber")])
	s.cmd_order([o.id], {"kind": "haul"}); ok(run(200, routine.bind(o)), "hauling ends when all is carried")
	s.cmd_order([o.id], {"kind": "harvest", "bid": bot.fields()[0].id})
	ok(run(200, routine.bind(o)), "field order ends when the field needs nothing")
	s.cmd_order([o.id], {"kind": "guard", "pos": Vector2(12.5, 29.5)}); run(60)
	ok(o.pos.distance_to(Vector2(12.5, 29.5)) < 1.6 and not o.order.is_empty(), "hold stays put")
	var w = bot.who("Wren")
	s.cmd_order([o.id], {"kind": "guard", "vid": w.id})
	var near := 0; var on := 0; run(10)
	for i in 300:
		run(1)
		if w.inside < 0 and o.status.begins_with("Escort"):
			on += 1
			if o.pos.distance_to(w.pos) < 4.0: near += 1
	ok(on > 60 and near > on * 0.75, "escort at Wren's side %d of %d s on duty" % [near, on])
	s.cmd_order([o.id], {"kind": "guard", "bid": s.first("barn").id})
	ok(run(90, func(): return o.status.begins_with("Protecting") and o.pos.distance_to(s.center(s.first("barn"))) < 4), "protect stays by the barn")
	s.cmd_order([o.id], {"kind": "retreat"})
	ok(run(40, func(): return o.inside >= 0), "retreat goes indoors")
	s.cmd_clear([o.id]); run(15)
	ok(o.order.is_empty(), "cleared: " + o.status)
	s.coin = 99
	for k in s.first("barn").store: pass
	bot.place_near("bakery", Vector2i(20, 26)); bot.place_near("watchpost", Vector2i(17, 25))
	for b in s.buildings: if b.type in ["bakery", "watchpost"]: b.timber = 9; b.work = 99; b.done = true
	s.rebuild_grids()
	for q in ["baker", "builder", "woodcutter", "forager", "hauler", "farmer", "guard"]:
		var m = bot.who("Hesper")
		if m.occ != q: s.cmd_train(m.id, q); run(100, func(): return m.occ == q)
		ok(m.occ == q, "Hesper trains as a %s" % q)
	ok(s.cmd_order([o.id], {"kind": "guard", "vid": o.id}) != "", "cannot escort oneself")

func save() -> void:
	for at in [2.31, 6.5, 10.35, 10.72, 13.5]:
		if s == null: start(); strat = "guard"
		run(1e5, func(): return s.time >= at * 100)
		s.save("user://v.dat")
		var b: Sim = Sim.load_from("user://v.dat")
		var same: bool = b != null and var_to_str(b.to_dict()) == var_to_str(s.to_dict()) and str(b.objectives()) == str(s.objectives())
		var c: Sim = Sim.from_dict(s.to_dict())
		for i in 1500: b.step(0.1); c.step(0.1)
		var after := var_to_str(b.to_dict()) == var_to_str(c.to_dict())
		var d := Sim.load_from("user://v.dat")
		var before = Sim.from_dict(s.to_dict())
		ok(same, "day %.2f: file gives back everyone, stores and goals (%d creatures about)" % [at, s.creatures.size()])
		# and the loaded game plays on exactly as the one that was never closed
		var live := s
		for i in 1500: d.step(0.1)
		var keep = before
		for i in 1500: live.step(0.1)
		var x := live.to_dict(); var y := d.to_dict()
		var diff := []
		for k in x: if var_to_str(x[k]) != var_to_str(y[k]): diff.append(k)
		ok(after and diff.is_empty(), "   and 150 s later still identical to the unsaved game %s" % str(diff))
		s = keep; bot.s = s
	DirAccess.remove_absolute(ProjectSettings.globalize_path("user://v.dat"))

func years() -> void:
	start(11); strat = "guard"
	run(1e5)
	ok(s.result == "win", "won the first year")
	s.cmd_keep_playing(); strat = ""
	for v in s.living(): if v.occ == "guard": s.cmd_stand_down(v.id)
	var causes := {}; var most := 0; var grown := 0; var retired := 0
	for d in 16 * 9:
		if s.living().is_empty(): break
		if d % 4 == 0:
			var beds: int = s.buildings.filter(func(b): return b.type == "cottage").size()
			if beds < 5 and s.stored("timber") > 10: bot.place_near("cottage", Vector2i(22, 24), 12)
			if s.first("fishery", false) == null: bot.place_near("fishery", Vector2i(25, 25), 8)
			if bot.fields().size() < 3: bot.place_near("field", Vector2i(16, 28))
			if s.first("watchpost") == null: bot.place_near("watchpost", Vector2i(17, 25), 7)
		s.cmd_price(maxi(0, s.price - 1) if s.hardship().any(func(h): return h.why == "poor") else 2)
		if OS.get_environment("V") and d % 4 == 3: print("     y%d %s meals %d coin %d price %d: %s" % [s.year() + 1, Defs.SEASONS[s.season()], s.total_meals(), s.coin, s.price, " ".join(s.living().map(func(v): return "%s%d%s:%d" % [v.name.left(3), v.age, v.occ.left(2), v.food]))])
		for k in 100:
			for i in 10: s.step(0.1)
			s.creatures.clear()   # this case is about lives, not raids
			for e in s.events:
				if e.e == "grown": grown += 1
				if e.e == "retired": retired += 1
			s.events.clear()
		most = maxi(most, s.living().size())
	for v in s.villagers: if not v.alive: causes[v.cause] = causes.get(v.cause, 0) + 1
	print("     year %d: %d alive (peak %d) %s deaths %s" % [s.year() + 1, s.living().size(), most, s.stats, causes])
	ok(s.stats.born > 0 and s.stats.wed > 0, "weddings %d, births %d" % [s.stats.wed, s.stats.born])
	ok(grown > 0 and retired > 0, "%d children came of age, %d retired" % [grown, retired])
	ok(causes.keys().any(func(c): return c.contains("bed")), "someone died of old age")
	ok(s.living().size() >= 4, "the hamlet still stands after nine years")
