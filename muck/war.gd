class_name War
## The village up the road, who want your cheese. They send word the day before, come in daylight, help themselves and go home.
## Beat them enough and they set up camp, and then it is your turn to go and see them.
const NAMES := ["Upper Muckle", "Much Grumbling", "Little Snodding", "Nether Puddle", "Great Snoring-on-the-Hill", "Bottom Wallop", "Lower Standards", "Pratt's End"]
const SENT := ["%s are coming tomorrow. They have written to say so. Two words were spelt right.", "%s have been seen sharpening things. They will be here tomorrow.", "%s say you have their goose. You have not got a goose. They are coming tomorrow anyway.", "Somebody has thrown a turnip over the fence. It says \"tomorrow\" on it, and it is signed %s."]
const HERE := ["%s are here! Hide the cheese!", "%s have come for a fight, and for lunch.", "To arms! It is %s, and they have brought sacks!"]
static func name_(s: Sim) -> String: return NAMES[absi(int(s.start.x * 7 + s.start.y * 13 + s.den.x)) % NAMES.size()]
static func men(s: Sim) -> Array: return s.units.filter(func(u): return u.alive and u.kind == "raider")
static func camp(s: Sim) -> U:
	for u in s.units: if u.alive and u.kind == "camp": return u
	return null
static func step(s: Sim, _dt: float) -> void:
	if not s.long: return
	if s.war.is_empty(): s.war = {"next": s.time + D.DAY * 2.5 if s.time > D.DAY * 8 else D.DAY * 8.2, "n": 0, "told": false, "on": false, "took": 0, "gold": 0, "fell": 0}
	var w := s.war
	if w.on:
		if men(s).filter(func(u): return u.task.get("k", "") != "guard").is_empty(): _over(s)
		return
	if s.time < w.next - D.DAY: return
	if s.folk().size() < 10: w.next = s.time + D.DAY * 2.0; return
	if not w.told:
		if s.frac() > 0.6: return
		w.told = true; w.next = (s.day() + 1.05) * D.DAY; s.note(SENT[w.n % SENT.size()] % name_(s) + ("" if s.army().size() else " A guard tower and a soldier or two would help."), "bad", s.den); return
	if s.time < w.next or s.frac() < 0.04 or s.frac() > 0.40: return
	var sol := s.army().size(); var n := mini(9 if sol else 3, clampi(1 + s.folk().size() / 14, 1, 4) + sol / 2)
	w.on = true; w.took = 0; w.gold = 0; w.fell = 0; w.n += 1
	for i in n: var u := s._spawn("raider", s._out(s.den + Vector2(s.dice.randf_range(-2, 2), s.dice.randf_range(-2, 2)))); u.look = s.dice.randi() % 1000; u.wait = s.time + 75.0; u.task = {"k": "raid"}
	s.ev("horn", {"at": s.den}); s.note(HERE[w.n % HERE.size()] % name_(s), "bad", s.den)
	for u in s.folk(): if s.dice.randf() < 0.3: s.say(u, "raid")
static func _over(s: Sim) -> void:
	var w := s.war; w.on = false; w.told = false; w.next = s.time + D.DAY * s.dice.randf_range(6.0, 7.5); var who := name_(s)
	var got := ""; if w.took: got = "%d meals" % w.took
	if w.gold: got += (" and " if got != "" else "") + "%d gold" % w.gold
	if got == "": var pay := int((10 + 8 * w.fell) * Long.DEAR[Long.k(s.era)]); s.gold += pay; s.note("%s have gone home with nothing%s. The King is pleased. +%d gold." % [who, ", and left %d of them behind" % w.fell if w.fell else "", pay], "good"); s.ev("rice", {"at": s.start}); for u in s.folk(): u.mood = minf(100, u.mood + 6)
	else: s.note("%s got away with %s%s." % [who, got, ". %d of them did not" % w.fell if w.fell else ""], "bad")
	if w.n >= 2 and w.n % 2 == 0 and camp(s) == null:
		var p := Long._wild(s, 20, 40, 11)
		if p.x >= 0:
			var c := s._spawn("camp", Vector2(p)); c.pos = Vector2(p) + Vector2(0.5, 0.5); s._reveal(c.pos, 4); w["camp"] = 1
			for y in range(-4, 9): for x in range(-4, 9):      # they needed the firewood
				var q := Vector2i(p) + Vector2i(x, y)
				if (Vector2(x, y).distance_to(Vector2(0.7, 0.7)) < 4.6 or Vector2(x, y).distance_to(Vector2(4.0, 4.0)) < 4.2) and s.res_at(q) != "": s.terrain[q.y * D.S + q.x] = Sim.GRASS; s._a.set_point_solid(q, false); s.marks.erase(q); s.ev("felled", {"t": q, "at": Vector2(q) + Vector2(0.5, 0.5), "kind": "wood", "dir": Vector2(x, y).normalized()})
			s.shut.clear()
			s.note("%s have put up a camp out there. Send soldiers and knock it down." % who, "bad", c.pos)
## One of them, thinking
static func raid(s: Sim, b: U, dt: float) -> void:
	var t := b.task; b.think -= dt
	if b.think <= 0:
		b.think = 0.5; var cur := s.unit(b.foe); b.foe = -1; var reach := 5.0 if t.get("k", "") != "guard" else 8.0
		for u in s.units:
			if not u.alive or u.kind != "folk" or u.inside >= 0 or u.job == "" and not (u.task.get("k", "") == "fight" and s.unit(u.task.u) and s.unit(u.task.u).kind in ["raider", "camp"]): continue
			var d: float = u.pos.distance_to(b.pos) - (1.5 if u == cur else 0.0)
			if d < reach: reach = d; b.foe = u.id
	var foe := s.unit(b.foe)
	if foe and foe.alive: s._attack(b, foe, dt); return
	if t.get("k", "") == "guard":
		var c := camp(s)
		if c == null: b.alive = false; s.ev("poof", {"at": b.pos}); return
		if b.pos.distance_to(c.pos) > 3.5: s._walk(b, Vector2i(s._free_near(c.pos + Vector2(0, 2.2))) if b.path.is_empty() else b.goal, dt)
		else: b.anim = "idle"
		return
	if b.home != -2 and (s.time > b.wait or s.night()): b.home = -2
	if b.home == -2:
		if s._walk(b, Vector2i(s.den), dt, 0.95) or s.time > b.wait + 70.0: s.war.took += b.carry; s.war.gold += int(t.get("gold", 0)); b.alive = false
		return
	var g: Site = s.site(t.get("b", -1))
	if g == null:
		var all := s.sites.filter(func(x): return x.done and x.stock > 1); if all.is_empty(): all = s.of("hut")
		if all.is_empty(): b.home = -2; return
		all.sort_custom(func(x, y): return x.mid().distance_to(b.pos) < y.mid().distance_to(b.pos)); g = all[s.dice.randi() % mini(4, all.size())]; t["b"] = g.id; t["w"] = 0.0
	if t.w <= 0 and not s._beside(b, g, dt): return
	if b.pos.distance_to(g.mid()) > 4.5: b.home = -2; b.goal = Vector2i(-1, -1); return      # there is water in the way
	t.w += dt; b.path = []; b.face = (g.mid() - b.pos).normalized(); b.anim = "pick"
	if t.w > 3.0:
		if g.stock > 1: b.carry = mini(4, g.stock); g.stock -= b.carry; s.ev("float", {"at": g.mid(), "text": "-%d meals" % b.carry})
		else: var n := mini(s.gold, int(5 * Long.DEAR[Long.k(s.era)])); s.gold -= n; t["gold"] = n; s.ev("float", {"at": g.mid(), "text": "-%d gold" % n})
		b.home = -2; b.goal = Vector2i(-1, -1)
static func fell(s: Sim, u: U) -> void:
	if s.war.size(): s.war.fell += 1
	var n: int = u.carry * 2 + int(u.task.get("gold", 0)) + 4; s.gold += n; s.ev("float", {"at": u.pos, "text": "+%d" % n})
## Tents, and whoever is in them
static func tents(s: Sim, c: U, dt: float) -> void:
	c.wait -= dt
	if c.foe >= 0 and c.wait <= 0 and c.hp < c.top():
		c.wait = 14.0; c.foe = -1
		if men(s).size() < 7: for i in 3: var u := s._spawn("raider", s._free_near(c.pos + Vector2(0, 2))); u.look = s.dice.randi() % 1000; u.task = {"k": "guard"}
		s.ev("horn", {"at": c.pos})
static func won(s: Sim, c: U) -> void:
	var pay := int(110 * Long.DEAR[Long.k(s.era)]); s.gold += pay; s.war.next = s.time + D.DAY * 14.0; s.war.told = false
	s.note("The camp is flat. %s have gone home to think about it. +%d gold." % [name_(s), pay], "good", c.pos); s.ev("rice", {"at": s.start})
	for u in men(s): if u.task.get("k", "") == "guard": u.home = -2; u.wait = s.time; u.task = {"k": "raid"}
