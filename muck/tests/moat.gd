extends "res://tests/river.gd"
## Dug all the way round the village with no bridge: they carry on inside it, and the first bridge that is asked for lets everybody over. SEED=n
func _init() -> void:
	seed(6); var s := Sim.new(); s.new_game(3, 31 + int(OS.get_environment("SEED")), true, true); s.gold = 99999; s.wood = 999; s.stone = 999; for i in 6: s.step(0.1)
	for i in s.fog.size(): s.fog[i] = 1
	for k in ["hut", "hut", "well", "coop", "coop", "church", "hospital"]:
		s.wood = 999; for i in 2600: var t := Vector2i(s.start + Vector2.from_angle(i * 2.4) * 0.5 * sqrt(i)); if s.can_place(k, t) == "": s._put(k, t, true); break
	for i in 10: s._folk(i % 2 == 0, s._free_near(s.start)).age = 24.0
	var bad := []; var was := reach(s).size(); var ring: Array = []; var c := s.start; var notes := 0
	for y in range(-16, 17): for x in range(-16, 17):
		var t := Vector2i(c) + Vector2i(x, y); var d := Vector2(x, y).length()
		if d < 12.0 or d > 14.2: continue
		var o := s.at(t); if o: s._raze(o) if s.has_method("_raze") else bad.append("a %s in the way" % o.type)
		if s.ground(t) != Sim.WATER: River.done(s, t, "dig"); ring.append(t)
	for e in s.events: if e.e == "note" and "bridge" in str(e): notes += 1
	var over := s.terrain.count(Sim.BRIDGE); if over: bad.append("%d bridges nobody asked for" % over)
	var gone := reach(s); var inside := gone.size(); if inside > was / 2: bad.append("not cut in two")
	var ms := Time.get_ticks_usec(); var worst := 0; var slow := 0; var n0 := s.folk().size()
	for t in 6000:
		var a := Time.get_ticks_usec(); s.step(0.1); a = Time.get_ticks_usec() - a; worst = maxi(worst, a); slow += int(a > 50000); s.events.clear()
		if a > 50000 and OS.has_environment("DBG"): print("     slow %.0f at %d: " % [a / 1000.0, t], s.units.filter(func(u): return u.think > 0.4 and u.kind != "cow").map(func(u): return u.kind + ":" + str(u.task.get("k", ""))).slice(0, 6))
		for u in s.units: if u.alive and u.inside < 0 and not s.open(Vector2i(u.pos)) and s.ground(Vector2i(u.pos)) in [Sim.WATER, Sim.DITCH]: bad.append("%s in the water" % u.kind)
	var each := (Time.get_ticks_usec() - ms) / 6000.0; var n1 := s.folk().size()
	if s.terrain.count(Sim.BRIDGE): bad.append("a bridge went in later")
	# a bridge, asked for, built by whoever is there
	var row: Array = []
	for y in range(-8, 9):
		row = ring.filter(func(t): return t.y == Vector2i(c).y + y and t.x > c.x); row.sort()
		if row.size() and s.open(row[0] - Vector2i(1, 0)) and s.open(row[-1] + Vector2i(1, 0)) and gone.has(row[0] - Vector2i(1, 0)) and s.open(row[-1] + Vector2i(2, 0)): break
		row = []
	if row.is_empty(): bad.append("nowhere for a bridge")
	s.wood = 200
	for t in row: var e := River.mark(s, t, "bridge"); if e != "": bad.append(e)
	var took := 0
	for t in 3000:
		took += 1; for u in s.folk(): u.food = maxf(u.food, 60); u.water = maxf(u.water, 60)
		if s.digs.is_empty(): break
		s.step(0.1); s.events.clear()
	if OS.has_environment("DBG"): print("     row ", range(9, 19).map(func(x): var q := Vector2i(c) + Vector2i(x, 0); return [s.ground(q), s.open(q)]))
	var again := reach(s).size(); if row.is_empty() or s.digs.size() or again < inside * 2: bad.append("no way over: %d" % again)
	if row.size(): River.mark(s, row[0], "down")
	for t in 1500:
		if s.digs.is_empty(): break
		s.step(0.1)
	if row.size() and s.ground(row[0]) != Sim.WATER: bad.append("bridge would not come down")
	print("%s %d tiles round, %d can be walked, %d inside, %d with a bridge in %.0f s, people %d to %d, notes %d, %s, %.2f ms/step worst %.0f, slow %d" % ["ok  " if bad.is_empty() else "FAIL", ring.size(), was, inside, again, took / 10.0, n0, n1, notes, bad.slice(0, 5), each / 1000.0, worst / 1000.0, slow]); quit()
