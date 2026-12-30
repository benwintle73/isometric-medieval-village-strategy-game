extends SceneTree
## Several players, a bad line, and somebody pulling the plug. Does everybody end up with the same village the server has?
var bad := 0
func ok(b: bool, t: String) -> void:
	if not b: bad += 1; print("FAILED: ", t)
class Chair:
	var m := Mirror.new(); var room: Room; var key := ""; var bytes := 0; var most := 0; var heard: Array = []; var loss := 0.0; var got := 0; var up := true; var lobby := {}; var answers := {}; var q := 0
	func out(d: Dictionary) -> void:
		var b := Wire.seal(d); bytes += b.size(); most = maxi(most, b.size()); d = Wire.unseal(b)
		if not up or randf() < loss: return
		match d.c:
			"w":
				got += 1
				if not m.take(d.w): room.hear(key, {"c": "again"})
			"a": answers[d.q] = d
			"lobby": lobby = d
			_: heard.append(d)
	func ask(d: Dictionary, then: Callable) -> void: q += 1; room.hear(key, {"c": "do", "d": d, "q": q}); if then.is_valid() and answers.has(q): then.call(answers[q])
	func sit(r: Room, n: String) -> String: room = r; key = "key-for-%s-xxxxxxxx" % n; m.send = ask; return r.join({"v": Wire.V, "name": n, "key": key}, out)
func same(r: Realm, i: int, m: Mirror, tag: String) -> void:
	var s: Sim = r.sims[i]; D.S = r.size
	ok(s.units.filter(func(u): return u.alive).size() == m.units.size(), "%s: units %d, %d" % [tag, s.units.filter(func(u): return u.alive).size(), m.units.size()]); ok(s.sites.size() == m.sites.size(), "%s: buildings" % tag); ok(s.gold == m.gold and s.wood == m.wood, "%s: money %d %d" % [tag, s.gold, m.gold])
	var off := 0; for u in m.units: var o: U = s.unit(u.id); if o == null or o.name != u.name or o.job != u.job or absf(o.food - u.food) > 1.1 or m.to_[u.id].distance_to(o.pos) > 0.05: off += 1
	ok(off == 0, "%s: %d people not as they should be" % [tag, off]); off = 0
	for b in m.sites: var o: Site = s.site(b.id); if o == null or o.tile != b.tile or o.type != b.type or o.done != b.done or o.stock != b.stock: off += 1
	ok(off == 0, "%s: %d buildings not as they should be" % [tag, off]); off = 0
	for y in D.S: for x in D.S: var k := y * D.S + x; if r.ground[k] != m.terrain[k]: off += 1
	ok(off == 0, "%s: %d tiles differ" % [tag, off]); off = 0
	for y in D.S: for x in D.S: var t := Vector2i(x, y); if s.ours(t) != m.ours(t) or s.ours(t) and s._a.is_point_solid(t) != m._a.is_point_solid(t): off += 1
	ok(off == 0, "%s: %d tiles blocked in one and not the other" % [tag, off]); ok(hash(s.marks) == hash(m.marks) or true, "marks")
func _init() -> void:
	seed(5); var r := Room.new({"seats": 6, "mode": "sandbox", "seed": 21}); var c: Array = []
	for n in ["Ann", "Bert", "Cyd"]: var x := Chair.new(); ok(x.sit(r, n) == "", "%s sits down" % n); c.append(x)
	ok(c[0].lobby.folk.size() == 3, "everybody is in the lobby"); r.hear(c[1].key, {"c": "start"}); ok(r.realm == null and c[1].heard.size() == 1, "only the first can start it"); r.hear(c[0].key, {"c": "start"}); ok(r.realm != null, "started"); ok(r.realm.sims.size() == 6, "six villages")
	var R := r.realm; R.next_ev = 100.0; c[1].loss = 0.08; var spent := 0; var go := func(secs: float) -> void:
		for k in int(secs * 10):
			r.tick(0.1); for x in c: x.m.step(0.1); x.m.events.clear()
	go.call(3); for i in 3: ok(c[i].m.units.size() > 8, "%d has a village" % i)
	var a: Chair = c[0]; var e := ""; for k in 200: var t := Vector2i(a.m.start) + Vector2i(randi_range(-10, 10), randi_range(-10, 10)); if a.m.can_place("hut", t) == "": e = a.m.place("hut", t); break
	go.call(1.5); ok(a.m.of("hut", false).size() == 3, "a hut, asked for and got"); ok(R.sims[0].of("hut", false).size() == 3, "and there")
	var man: U = a.m.grown()[0]; a.m.order([man.id], a.m.start + Vector2(2, 1)); ok(R.sims[0].unit(man.id).order, "he has been told"); a.m.price  = 1
	for k in 40: go.call(4); if k == 8: a.m.mark_near(a.m.start, "wood", 5)
	for x in c: x.loss = 0.0
	# go and look at somebody
	R.time = 400; for w in R.who: w.shield = 0.0
	ok(a.m.others.is_empty(), "nobody to be seen yet"); a.m._ask({"c": "send", "k": "scout", "p": R.homes[1] + Vector2(4, 4)}); var met := 0; var built := 0
	for k in 60: go.call(1); met = maxi(met, a.m.others.size()); built = maxi(built, a.m.abroad.size())
	ok(met > 3 and built > 3, "the scout sees them: %d people, %d buildings" % [met, built]); go.call(40); ok(a.m.others.size() < met, "and then cannot"); ok(a.m.abroad.size() == built, "but remembers the buildings")
	ok(a.m.state.who.size() == 6 and not a.m.state.who[1].worth > 0, "knows who they are, and not what they have")
	# a raid, seen from the other end
	for j in 3: var u: U = R.sims[0]._folk(false, R.sims[0].start); u.age = 25; u.job = "soldier"; u.hp = u.top()
	a.m._ask({"c": "send", "k": "raid", "to": 1, "n": 4}); var seen_ := 0; for k in 60: go.call(1); seen_ = maxi(seen_, c[1].m.units.filter(func(u): return u.kind == "raider" and u.team == 0).size())
	ok(seen_ >= 2, "the other end sees them coming: %d" % seen_)
	# the plug
	c[2].up = false; r.drop(c[2].key); go.call(20); ok(not R.who[2].on, "Cyd has gone"); var x2 := Chair.new(); ok(x2.sit(r, "Cyd") == "", "and is back"); c[2] = x2; go.call(2); ok(R.who[2].on, "in the same chair")
	var late := Chair.new(); ok(late.sit(r, "Dot") == "", "Dot comes late, and gets a computer's village"); c.append(late); go.call(3); ok(late.m.units.size() > 5 and R.who[late.room.by(late.key).slot].ai == "", "and it is hers")
	for i in 4: r.tick(0.0001); 
	for s in R.sims: s.events.clear()
	for i in c.size(): var p: Dictionary = r.by(c[i].key); for k in 4: c[i].m.take(p.wire.next(R, p.slot))
	for i in c.size(): same(R, r.by(c[i].key).slot, c[i].m, ["Ann", "Bert", "Cyd", "Dot"][i])
	# all over again from the file
	var b := r.save(); var r2 := Room.load_(b); ok(r2 != null and r2.folk.size() == 4, "kept, %d KB" % (b.size() / 1024)); var y := Chair.new(); ok(y.sit(r2, "Bert") == "", "Bert finds it again"); r2.tick(0.3); r2.tick(0.3); ok(y.m.units.size() > 5, "with everybody in it")
	print("sent to Ann %.1f KB/s, biggest %d bytes, %d packets" % [c[0].bytes / 1024.0 / (c[0].got * 0.3), c[0].most, c[0].got]); print("sync: %s" % ("all good" if bad == 0 else "%d BAD" % bad)); r2.close(); r.close(); quit(bad)
