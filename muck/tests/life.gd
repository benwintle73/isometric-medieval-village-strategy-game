extends SceneTree
## Proposals, weddings and the hospital, left to a village for a while. E=age, SEED=n
func _init() -> void:
	seed(4); var e := int(OS.get_environment("E")); var s := Sim.new(); s.new_game(3, 7 + int(OS.get_environment("SEED")), true, true); s.gold = 99999; s.era = e; s.time = Long.AGES[e].from / D.AGE
	for i in 6: s.step(0.1)
	var put := func(k: String) -> bool:
		s.wood = 999; s.stone = 999
		for i in 1600: var t := Vector2i(s.start + Vector2.from_angle(i * 2.4) * 0.5 * sqrt(i)); if s.can_place(k, t) == "": s._put(k, t, true).style = e; return true
		return false
	for k in ["church", "hospital", "hut", "hut", "hut", "hut", "hut", "well", "well", "coop", "coop", "coop"]: if not put.call(k): print("no room for ", k)
	for i in 10: s._folk(i % 2 == 0, s._free_near(s.start)).age = 24.0
	for n in [["Ben", false], ["Sonia", true]]: if not s.folk().any(func(u): return u.name == n[0]): var u := s._folk(n[1], s.start); u.name = n[0]; u.age = 22.0
	for u in s.grown(): u.mate = -1
	var says := {}; var n := {}; var bad := []; var once := false; var sort := {}; var worst := 0; var t0 := Time.get_ticks_msec()
	for t in 6000:
		for u in s.folk(): u.food = maxf(u.food, 40); u.water = maxf(u.water, 60)
		var k := Time.get_ticks_usec(); s.step(0.1); worst = maxi(worst, Time.get_ticks_usec() - k)
		for v in s.events:
			n[v.e] = n.get(v.e, 0) + 1
			if v.e == "say": says[v.key] = says.get(v.key, 0) + 1
			if v.e == "note" and OS.has_environment("V"): print("  %4d %s" % [t / 10, v.text])
		s.events.clear()
		for u in s.folk():
			if u.ill != "": sort[u.ill] = 1
			if u.ill == "itch" and (u.name in D.DAUGHTERS or Sim.spoken_for(u) or not u.grown()): bad.append("itch " + u.name)
			var m := s.unit(u.mate); if m and Sim.spoken_for(u) and not [u.name, m.name] in D.COUPLES and not [m.name, u.name] in D.COUPLES: bad.append("wrong pair")
			if u.name in ["Ben", "Nathan"] and u.noes > 0: bad.append("%s was turned down" % u.name)
		if s.wed.size() and s.wed.st == 1 and not once:      # half way through one: save, load, and it still goes off
			once = true; var b := Sim.new(); b.restore(bytes_to_var(var_to_bytes(s.save()))); var w0: int = b.tally.get("weds", 0)
			for i in 500: b.step(0.1)
			if b.tally.get("weds", 0) <= w0: bad.append("the wedding was lost in the save")
	var fine: bool = s.tally.get("weds", 0) >= 3 and s.tally.get("healed", 0) >= 2 and bad.is_empty() and ["propose", "yes", "vicar", "vow", "guest", "won"].all(func(k): return says.get(k, 0) > 0) and says.keys().any(func(k): return k.begins_with("doc_"))
	print("%s age %d: proposals %d (no %d), weddings %d, engaged %d, couples %d, healed %d, had %s, bad %s, %.2f ms/step worst %d\n     %s" % ["ok  " if fine else "FAIL", e, says.get("propose", 0), says.get("no", 0), s.tally.get("weds", 0), s.grown().filter(func(u): return u.vow >= 0).size() / 2, s.grown().filter(func(u): return u.mate >= 0).size() / 2, s.tally.get("healed", 0), sort.keys(), bad.slice(0, 5), (Time.get_ticks_msec() - t0) / 6000.0, worst, says])
	quit()
