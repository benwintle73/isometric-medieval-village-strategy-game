extends SceneTree
## A year in an endless village with a pub: every day worth having comes round, people go to it, get merry, sober up and go back to work. E=age, SEED
func _init() -> void:
	seed(4); var e := int(OS.get_environment("E")); var s := Sim.new(); s.new_game(3, 7 + int(OS.get_environment("SEED")), true, true); s.gold = 99999; s.era = e; s.time = maxf(ceilf(Long.age(e).from / D.AGE / D.YEAR), 0.0) * D.YEAR
	for i in 6: s.step(0.1)
	for k in ["hut", "hut", "well", "coop", "coop", "bakery", "pub"]:
		s.wood = 999; s.stone = 999
		for i in 1600: var t := Vector2i(s.start + Vector2.from_angle(i * 2.4) * 0.5 * sqrt(i)); if s.can_place(k, t) == "": s._put(k, t, true).style = e; break
	for i in 12: s._folk(i % 2 == 0, s._free_near(s.start)).age = 24.0
	for i in 3: s._folk(i % 2 == 0, s._free_near(s.start)).age = 9.0
	var saw := {}; var says := {}; var went := {}; var bad: Array = []; var most := 0; var merry := 0; var rockets := 0; var dates := {}; var spot := {}
	for t in 4800:
		for u in s.folk(): u.food = maxf(u.food, 55); u.water = maxf(u.water, 55)
		s.step(0.1)
		for v in s.events:
			if v.e == "party": saw[v.k] = 1; dates[v.k] = Almanac.short(s.time)
			if v.e == "rocket": rockets += 1
			if v.e == "say":
				says[v.key] = says.get(v.key, 0) + 1; var w := s.unit(v.id)
				if v.key in ["pub", "tipsy"] and (v.kid or w.name in D.DAUGHTERS): bad.append("too young for " + v.key)
		s.events.clear(); var m := 0
		if s.feast.size() and s.feast.at.x < 0: spot[s.feast.k] = "nowhere to put it"
		for u in s.folk():
			if u.merry > 0: m += 1; if not Pub.may(u): bad.append("%s is drunk" % u.name)
			if u.task.get("k", "") == "feast" and u.task.has("in"): if not went.has(s.feast.k): went[s.feast.k] = {}
			if u.task.get("k", "") == "feast" and u.task.has("in"): went[s.feast.k][u.id] = 1
			if u.task.get("k", "") in ["feast", "merry"] and s._a.is_point_solid(Vector2i(u.pos)) and u.inside < 0: bad.append("standing in something: " + u.task.k)
		most = maxi(most, m); merry += m
	for u in s.folk(): if u.merry > 61: bad.append("never sober")
	var ok: bool = saw.size() == 8 and went.size() >= 7 and rockets > 15 and most > 0 and bad.is_empty()
	print("%s age %d: %s\n   came %s, no room %s, rockets %d, merry at once %d, all told %d s, people %d, pay %d\n   said %s\n   bad %s" % ["ok  " if ok else "FAIL", e, dates, went.keys().map(func(k): return "%s %d" % [k, went[k].size()]), spot, rockets, most, merry / 10, s.folk().size(), s.gold - 99999, says, bad.slice(0, 5)]); quit()
