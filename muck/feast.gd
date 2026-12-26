class_name Feast
## Days worth having. Something goes up in the middle of the village, whoever is free comes and dances round it, and then it is back to work
const DAYS := [      # what, which day it starts, seconds it lasts, seconds it is up beforehand, what stands there, how they move, its names now and before anybody had a calendar
	{"k": "paddy", "at": [17, 3], "long": 24.0, "up": 8.0, "mesh": "clover", "how": "jig", "name": ["St Patrick's Day", "The Green Day"], "say": ["It is St Patrick's Day. Everybody is Irish until Tuesday.", "Happy St Patrick's Day. They have started talking funny. Funnier.", "St Patrick's Day. There were no snakes to begin with, but well done him."]},
	{"k": "easter", "at": [20, 4], "long": 22.0, "up": 8.0, "mesh": "eggs", "how": "hunt", "name": ["Easter", "The Day of the Egg"], "say": ["Happy Easter. Somebody has painted the eggs. The hens want a word.", "It is Easter. The children have found every egg but one. You will find it in June.", "Easter. Everybody gets an extra egg."]},
	{"k": "summer", "at": [24, 6], "long": 24.0, "up": 8.0, "mesh": "maypole", "how": "jig", "name": ["Midsummer", "The Long Day"], "say": ["It is Midsummer. They are dancing round a pole. Best not to ask.", "Midsummer. The longest day, and they mean to use all of it.", "Midsummer's Day. The vicar has been wound into the ribbons."]},
	{"k": "cheese", "at": [18, 7], "long": 38.0, "up": 6.0, "mesh": "fair", "how": "fair", "name": ["The Cheese Fair", "The Day of the Smelly Rock"], "say": ["The Lower Muckle Cheese Fair is open. Hold your nose and form a queue.", "It is the Cheese Fair. The judges have been warned.", "The Cheese Fair is open. One of the cheeses has already left."]},
	{"k": "harvest", "at": [23, 9], "long": 24.0, "up": 8.0, "mesh": "sheaves", "how": "jig", "name": ["The Harvest Feast", "The Big Eat"], "say": ["It is the Harvest Feast. The bakers have made extra.", "Harvest Feast. There is a prize for the biggest turnip, and there has been cheating.", "The Harvest Feast. Eat something. Eat everything."]},
	{"k": "spook", "at": [31, 10], "long": 26.0, "up": 14.0, "mesh": "pumpkins", "how": "boo", "name": ["Halloween", "The Night of Turnips"], "say": ["It is Halloween, and it has gone dark early.", "Halloween. If somebody knocks, give them something to eat. If they groan, run.", "Halloween. That is only a sheet. Probably."]},
	{"k": "xmas", "at": [12, 12], "long": 25.0, "up": 14.0, "mesh": "xtree", "how": "cheer", "name": ["Christmas", "The Long Dark"], "say": ["Merry Christmas. The tree is up, and the cat is up the tree.", "It is Christmas. There are presents. They are all turnips.", "Merry Christmas. Every child gets something and nobody has to share it."]},
	{"k": "newyear", "at": [31, 12], "long": 20.0, "up": 0.0, "mesh": "bonfire", "how": "cheer", "name": ["New Year's Eve", "The Night the Year Fell Over"], "say": ["Happy New Year. Stand back. Further back than that.", "Happy New Year. They are letting off fireworks near the thatch.", "It is New Year's Eve. Everybody has promised to wash."]},
	{"k": "valentine", "at": [14, 2], "long": 18.0, "up": 6.0, "mesh": "hearts", "how": "flirt", "name": ["Valentine's Day", "The Day of Clubs and Flowers"], "say": ["It is Valentine's Day. Somebody has picked all your flowers.", "Valentine's Day. There will be babies.", "Valentine's Day. The blacksmith has had nine cards, all in his own writing."]}]
const EARLY := {"cheese": "Milk went hard. Somebody ate it. Now there is a day about it.", "paddy": "Everybody is wearing leaves today. Nobody will say whose idea it was.", "easter": "Somebody has painted an egg. This is the first art.", "summer": "The sun will not go down. They are dancing at it.", "harvest": "There is more food than people. This has not happened before.", "spook": "They have cut a face in a turnip, and now they are scared of it.", "xmas": "They have put a tree up in the middle. Nobody knows why yet.", "newyear": "They are throwing burning sticks at the sky. The sky started it.", "valentine": "He gave her a flower. She ate it. They are in love."}
## Seconds into the year
static func when(f: Dictionary) -> float:
	var d: int = f.at[0] - 1; for i in f.at[1] - 1: d += Almanac.MONTHS[i][1]
	return fposmod(d - 59, 365) / 365.0 * D.YEAR
static func of(k: String) -> Dictionary:
	for f in DAYS: if f.k == k: return f
	return {}
static func title(s: Sim, f: Dictionary) -> String: return f.name[1 if s.era < 0 else 0]
static func on(s: Sim) -> bool: return s.feast.size() > 0 and s.feast.on
## Whose day it is, for what people say. Nothing when it is nobody's
static func key(s: Sim) -> String: return "" if not on(s) else ("feast" if s.era < 0 else s.feast.k as String)
static func step(s: Sim, dt: float) -> void:
	if not s.long: return
	var t := fposmod(s.time, D.YEAR)
	if s.feast.size():
		var f := of(s.feast.k); var into := t - when(f); s.feast.t = into
		if into > f.long or into < -f.up - 1.0: _down(s); return
		if s.feast.at.x >= 0 and (s.at(s.feast.tile) != null and s.at(s.feast.tile).type != "green" or not s.ground(s.feast.tile) in [Sim.GRASS, Sim.SAND, Sim.PATH]): s.feast.at = Vector2(-1, -1)      # you have built on it
		if into >= 0 and not s.feast.on: _begin(s, f)
		if s.feast.k == "cheese": Fair.step(s, dt)
		if s.feast.on and s.feast.k == "newyear":
			s.feast.rocket -= dt
			if s.feast.rocket <= 0 and into < f.long - 2.0:
				s.feast.rocket = s.dice.randf_range(0.35, 1.3) if into < f.long - 6.0 else 0.22      # and then all the rest at once
				var c: Vector2 = s.feast.at if s.feast.at.x >= 0 else s.start
				s.ev("rocket", {"at": c + Vector2.from_angle(s.dice.randf() * TAU) * s.dice.randf_range(1.5, 6.0), "from": c, "c": s.dice.randi() % 7})
		return
	for f in DAYS:
		var into := t - when(f)
		if f.k == "cheese" and (into > 3.0 or Fair.green(s) == null): continue      # it needs somewhere to be, and all day
		if into >= -f.up and into < f.long - 6.0: _up(s, f, into); return
static func _up(s: Sim, f: Dictionary, into: float) -> void:
	var p := Vector2(-1, -1); var lawn := Fair.green(s)
	if lawn:
		p = lawn.mid(); var on_it := s.units.filter(func(u): return u.alive and u.inside < 0 and Vector2i(u.pos) == Vector2i(p))
		if on_it.size() and into < -1.0: return      # let them get out of the way
		for u in on_it: u.pos = s._free_near(p + Vector2(0, 3.4))
	for i in 0 if lawn else 60:
		var q := s._free_near(s.start + Vector2.from_angle(s.dice.randf() * TAU) * s.dice.randf_range(1.0, 3.0 + i * 0.22)); var c := Vector2i(q); var ok := q.distance_to(s.start) < 13.0
		for y in range(-1, 2): for x in range(-1, 2): var g := c + Vector2i(x, y); if ok and (not s.open(g) or s.at(g) != null or not s.ground(g) in [Sim.GRASS, Sim.SAND, Sim.PATH]): ok = false
		if ok and s.sites.any(func(b): return Vector2(b.door()).distance_to(Vector2(c)) < 3.2): ok = false
		if ok and s.units.any(func(u): return u.alive and u.inside < 0 and Vector2i(u.pos) == c): ok = false
		if ok: p = Vector2(c) + Vector2(0.5, 0.5); break
	s.feast = {"k": f.k, "on": false, "at": p, "tile": Vector2i(p), "t": into, "went": {}, "rocket": 0.0}
	if p.x >= 0:
		s._a.set_point_solid(s.feast.tile, true)
		for u in s.units: if u.path.any(func(q): return Vector2i(q) == s.feast.tile): u.path = []; u.goal = Vector2i(-1, -1)
	if f.k == "cheese": Fair.up(s)
static func _down(s: Sim) -> void:
	var t: Vector2i = s.feast.tile
	if s.feast.k == "cheese": Fair.down(s)
	var b := s.at(t) if t.x >= 0 else null
	if t.x >= 0 and (b == null or b.type in D.FLAT) and s.ground(t) in [Sim.GRASS, Sim.SAND, Sim.PATH]: s._a.set_point_solid(t, false)
	for u in s.folk(): if u.task.get("k", "") == "feast": s._task(u, {})
	s.feast = {}
static func _begin(s: Sim, f: Dictionary) -> void:
	s.feast.on = true; var c: Vector2 = s.feast.at if s.feast.at.x >= 0 else s.start
	s.note(EARLY[f.k] if s.era < 0 else f.say[s.dice.randi() % f.say.size()], "good", c); s.ev("party", {"k": f.k, "at": c})
	match f.k:
		"easter": for b in s.of("coop"): b.stock += 3
		"harvest": for b in s.of("bakery"): b.stock += 6
		"xmas": for u in s.folk(): if not u.grown(): u.mood = 100.0
		"valentine": for u in s.folk(): u.flirty = 0.0; u.asked = 0.0
		"paddy": for u in s.folk(): u.out = 0.0
## Will they come? A third of the village at the most, and everybody goes the once. True if that is them sorted out
static func come(s: Sim, u: U) -> bool:
	if not on(s) or s.feast.at.x < 0 or u.age < 4 or u.ill != "" or s.feast.went.has(u.id) or u.pos.distance_to(s.feast.at) > 24.0 or of(s.feast.k).long - s.feast.t < 7.0: return false
	var n := 0; for v in s.units: if v.kind == "folk" and v.task.get("k", "") == "feast": n += 1
	if s.feast.k == "cheese" and s.feast.t < Fair.SHOP and u.grown() and s.feast.has("stalls"):      # somebody has to stand behind it
		for i in 4:
			if not s.folk().any(func(v): return v.task.get("k", "") == "stall" and v.task.i == i): s.feast.went[u.id] = true; s._task(u, {"k": "stall", "i": i}); return true
	if n >= clampi(ceili(s.folk().size() / (2.0 if s.feast.k == "cheese" else 3.0)), 3, 18) or s.dice.randf() > 0.7: return false
	s.feast.went[u.id] = true; s._task(u, {"k": "feast", "n": 0.0, "a": s.dice.randf() * TAU}); return true
static func work(s: Sim, u: U, dt: float) -> void:
	var t := u.task; t.n += dt
	if not on(s) or s.feast.at.x < 0 or t.n > (40.0 if s.feast.k == "cheese" else 24.0): s._task(u, {}); return
	var f := of(s.feast.k); var c: Vector2 = s.feast.at; u.doing = "Celebrating " + title(s, f)
	if not t.has("spot") and f.k == "cheese": var q := Fair.spot(s, u, t.a); if q.x >= 0: t["spot"] = q
	if not t.has("spot") and f.k != "cheese":
		for i in 16:
			var q := Vector2i(c + Vector2.from_angle(t.a + i * 0.8) * (1.6 + (i % 4) * 0.55))
			if s.open(q) and (s.at(q) == null or s.at(q).type == "green") and not s.units.any(func(v): return v != u and v.task.get("k", "") == "feast" and v.task.get("spot", Vector2i(-1, -1)) == q): t["spot"] = q; break
	if not t.has("spot"): s._task(u, {}); return
	if not t.has("in") and not s._walk(u, t.spot, dt): return
	if not t.has("in"): t["in"] = true; t["said"] = s.dice.randf_range(0.5, 4.0); u.path = []
	if f.k == "cheese": Fair.watch(s, u); u.food = minf(100, u.food + dt * 1.5)
	else: u.face = (c - u.pos).normalized(); u.anim = {"hunt": "hunt" if fmod(t.n, 6.0) < 3.5 else "cheer", "flirt": "flirt" if u.grown() and not u.name in D.KIN else "cheer"}.get(f.how, f.how)
	u.mood = minf(100, u.mood + dt * 1.6)
	t.said -= dt
	if t.said <= 0: t.said = s.dice.randf_range(5.0, 9.0); s.say(u, "race" if f.k == "cheese" and s.feast.roll and s.feast.won < 0 and s.era >= 0 else key(s), 0.6)
