extends SceneTree
## A river through the middle of a living village: everybody can still get everywhere, and it all fills back in. SEED=n
func reach(s: Sim) -> Dictionary:      # everywhere you can walk from the start
	var o := {Vector2i(s._free_near(s.start)): true}; var q := o.keys()
	while q.size():
		var t: Vector2i = q.pop_back()
		for d in [Vector2i(0, 1), Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, -1)]: if not o.has(t + d) and s.open(t + d) and not s._a.through(t, t + d): o[t + d] = true; q.append(t + d)
	return o
func _init() -> void:
	seed(6); var s := Sim.new(); s.new_game(3, 31 + int(OS.get_environment("SEED")), true, true); s.gold = 99999; for i in 6: s.step(0.1)
	for i in s.fog.size(): s.fog[i] = 1
	for k in ["hut", "hut", "hut", "well", "coop", "pasture", "field", "church", "cemetery", "hut", "sty"]:
		s.wood = 999; s.stone = 999
		for i in 2600: var t := Vector2i(s.start + Vector2.from_angle(i * 2.4) * 0.5 * sqrt(i)); if s.can_place(k, t) == "": s._put(k, t, true); break
	for i in 10: s._folk(i % 2 == 0, s._free_near(s.start)).age = 24.0
	var first := s.terrain.slice(0); var was := reach(s); var no := {}; var asked := 0
	for row in 2: for x in range(-14, 15):      # two wide, right across, wherever it will go
		var t := Vector2i(s.start) + Vector2i(x, 2 + row + int(roundf(sin(x * 0.45) * 2.0))); var e := River.mark(s, t, "dig"); if e == "": asked += 1
		else: no[e] = no.get(e, 0) + 1
	var took := 0; var bad := []; var ms := Time.get_ticks_msec()
	for t in 4000:
		took += 1
		for u in s.folk(): u.food = maxf(u.food, 60); u.water = maxf(u.water, 60)
		s.step(0.1); s.events.clear()
		for u in s.units: if u.alive and u.inside < 0 and s.ground(Vector2i(u.pos)) == Sim.WATER: bad.append("%s in the water" % u.kind)
		if s.digs.is_empty(): break
	var undone := s.digs.keys(); if undone.size(): print("     undone ", undone.slice(0, 8).map(func(t): return [t, s.ground(t), s.res_at(t), River.side(s, s.start, t)]))
	# nothing runs into it unless it meets water: the rest waits for the sky
	var beds := s.beds.size(); var early := s.dug.size() - beds; var joined := River.joined(s).size(); var t0 := s.time; var rained := false
	for t in s.beds: if s.open(t) and s.ground(t) != Sim.BRIDGE: bad.append("walking in the bed")
	var c := Sim.new(); if not c.restore(bytes_to_var(var_to_bytes(s.save()))) or c.beds != s.beds: bad.append("save of the bed")
	for t in 6000:
		if s.beds.is_empty(): break
		took += 1; for u in s.folk(): u.food = maxf(u.food, 60); u.water = maxf(u.water, 60)
		s.step(0.1); s.events.clear(); rained = rained or River.rain(s) > 0.0
	if beds and (s.beds.size() or not rained and joined == 0): bad.append("rain did not fill it")
	print("     %d filled by themselves, %d dry, full after %.0f s, rained %s" % [early, beds, s.time - t0, rained])
	# and one that starts from the lake fills straight away
	var lake := Vector2i(-1, -1); var shore: Array = []
	for i in 9000:
		var q := Vector2i(s.start + Vector2.from_angle(i * 2.4) * 0.5 * sqrt(i)); if s.ground(q) != Sim.WATER or s.dug.has(q): continue
		for d in [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]: if shore.is_empty() and range(1, 5).all(func(k): return River.why(s, q + d * k, "dig") == "" and s.res_at(q + d * k) == ""): shore = range(1, 5).map(func(k): return q + d * k)
		if shore.size(): break
	if shore.size():
		shore.reverse()      # from the dry end, so that it is a bed first
		for t in shore: River.mark(s, t, "dig")
		if River.joined(s).size() != 4: bad.append("not shown as joined")
		s.digs.clear(); for t in shore: River.done(s, t, "dig")
		if s.beds.is_empty(): bad.append("full before it met the lake")
		var was_t := s.time; for t in 60: if s.beds.size(): River.flow(s, 0.1); s.time += 0.0
		if s.beds.size(): bad.append("the lake did not run in")
		s.events.clear()
	else: bad.append("no lake")
	var now := reach(s); var wet := s.terrain.count(Sim.WATER) - first.count(Sim.WATER); var over := s.terrain.count(Sim.BRIDGE)
	for t in was: if not now.has(t) and s.ground(t) != Sim.WATER: bad.append("cut off %s" % t)
	for b in s.sites: if not now.has(b.door()) and not (b.type == "field" and range(b.w * b.h).any(func(i): return now.has(b.tile + Vector2i(i % b.w, i / b.w)))) and was.has(b.door()): bad.append("no way to the %s" % b.type)
	var b := Sim.new(); if not b.restore(bytes_to_var(var_to_bytes(s.save()))) or b.terrain != s.terrain or b.dug != s.dug: bad.append("save")
	var here := Vector2(s.start); var nice := 0.0; for h in s.of("hut"): nice = maxf(nice, s.nice(h.id))
	var left := s.digs.size(); s.digs.clear(); for t in s.dug.keys(): River.mark(s, t, "fill")
	var back := 0; for t in 4000:
		back += 1; for u in s.folk(): u.food = maxf(u.food, 60); u.water = maxf(u.water, 60)
		s.step(0.1); s.events.clear()
		if s.digs.is_empty(): break
	for i in first.size(): if s.terrain[i] != first[i] and not first[i] in [Sim.TREE, Sim.ROCK]: bad.append("not filled in: %d" % s.terrain[i])
	print("%s asked for %d, dug %d wet and %d bridge in %.0f s, %d left, refused %s, huts like it by %.1f, filled in %.0f s, %s, %.2f ms/step" % ["ok  " if bad.is_empty() and left == 0 and wet > 20 and over in range(1, 19) and nice > 0 and s.dug.is_empty() else "FAIL", asked, wet, over, took / 10.0, left, no, nice, back / 10.0, bad.slice(0, 4), (Time.get_ticks_msec() - ms) / float(took + back)]); quit()
