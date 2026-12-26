extends SceneTree
## Weeks in an endless village: raids come and go, the dead get up and lie down again, houses grow, and nobody is wiped out. E=age, SEED, SOL=soldiers, DAYS
func _init() -> void:
	seed(4); var e := int(OS.get_environment("E")); var sol := int(OS.get_environment("SOL")); var s := Sim.new(); s.new_game(3, 7 + int(OS.get_environment("SEED")), true, true); s.gold = 3000; s.era = e; s.time = maxf(ceilf(Long.age(e).from / D.AGE / D.YEAR), 0.0) * D.YEAR
	for i in 6: s.step(0.1)
	for k in ["hut", "hut", "hut", "hut", "well", "well", "coop", "coop", "coop", "bakery", "church" if OS.has_environment("CH") else "tower"]:
		s.wood = 999; s.stone = 999
		for i in 1600: var t := Vector2i(s.start + Vector2.from_angle(i * 2.4) * 0.5 * sqrt(i)); if s.can_place(k, t) == "": s._put(k, t, true).style = e; break
	for i in 16: s._folk(i % 2 == 0, s._free_near(s.start)).age = 20.0 + i
	for i in sol: var u := s._folk(false, s._free_near(s.start)); u.age = 22.0; u.job = "soldier"; u.hp = u.top()
	for i in 3: s.graves.append({"pos": s.start + Vector2(4 + i, 5), "name": "Old Tom %d" % i, "age": 70, "id": 900 + i, "t": 0.0, "s": -1, "by": -1})
	var n0 := s.folk().size(); var n := {}; var notes: Array = []; var bad: Array = []; var died := {}; var stuck := {}; var t0 := s.time; var ruins := 0
	for t in int(OS.get_environment("DAYS") if OS.has_environment("DAYS") else "20") * 600:
		for u in s.folk(): u.food = maxf(u.food, 45); u.water = maxf(u.water, 45)
		if s.gold < 200: s.gold = 200
		s.step(0.1)
		for v in s.events:
			if v.e in ["horn", "groan"]: n[v.e] = n.get(v.e, 0) + 1
			if v.e == "say" and v.key in ["raid", "risen"]: n[v.key] = n.get(v.key, 0) + 1
			if v.e == "note":
				var x: String = v.get("text", v.get("tx", ""))
				for w in ["killed", "flattened", "dead", "home with", "got away", "camp", "tomorrow", "built a room", "gone up", "One more", "another floor", "is up again"]: if w in x: notes.append("%.1f %s" % [(s.time - t0) / 60.0, x]); if w == "killed": died[x] = 1
				if "flattened" in x: ruins += 1
		s.events.clear()
		for u in s.units:
			if not u.alive: continue
			if u.kind == "zombie" and not s.night() and not (s.feast.size() and s.feast.k == "spook") and s.frac() > 0.12 and Dead.risen(u): bad.append("still up in the morning")
			if u.kind == "raider" and u.task.get("k", "") == "raid" and s.time > u.wait + 75: bad.append("raider will not go home")
	var sz := [0, 0, 0]; for h in s.of("hut"): sz[h.size] += 1
	if n.get("horn", 0) == 0 or n.get("groan", 0) == 0: bad.append("nothing happened")
	if s.folk().size() < n0 * 0.7: bad.append("too many dead")
	var q := JSON.parse_string(JSON.stringify([1])) != null
	print("%s age %d sol %d church %d: people %d to %d, killed %d, flattened %d, %s, huts %s, camp %s\n   %s\n   bad %s" % ["ok  " if bad.is_empty() else "FAIL", e, sol, s.of("church").size(), n0, s.folk().size(), died.size(), ruins, n, sz, War.camp(s) != null, "\n   ".join(notes.slice(0, 40 if OS.has_environment("V") else 0)), bad.slice(0, 3)]); quit()
