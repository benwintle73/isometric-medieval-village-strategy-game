class_name Span
## A bridge is one thing, however many tiles long: it goes straight across from bank to bank, has rails only where there is water
## beside it, and can be turned, moved, made wider or taken away. s.turns has which way each tile of one runs: 0 along x, 1 along y
const LONG := 12
const WIDE := 4
static func ax(d: int) -> Vector2i: return Vector2i(1, 0) if d == 0 else Vector2i(0, 1)
static func here(s: Sim, t: Vector2i) -> bool: return s.ground(t) == Sim.BRIDGE or s.digs.get(t, "") == "bridge"
static func river(s: Sim, t: Vector2i) -> bool: return s.ground(t) in [Sim.WATER, Sim.DITCH, Sim.BRIDGE]
## All of the bridge that tile is part of
static func whole(s: Sim, t: Vector2i) -> Array:
	if not here(s, t): return []
	var o: Array = [t]; var i := 0; var d: int = s.turns.get(t, 0); var going: bool = s.digs.get(t, "") == "down"
	while i < o.size():
		for q in River.ROUND.slice(0, 4): var n: Vector2i = o[i] + q; if not o.has(n) and here(s, n) and s.turns.get(n, 0) == d and (s.digs.get(n, "") == "down") == going: o.append(n)
		i += 1
	return o
static func width(o: Array, d: int) -> int:
	var c := {}; for t in o: c[t.y if d == 0 else t.x] = true
	return c.size()
## Straight across through that tile: {"t": tiles, "clear": what has to be cut down where it lands} or {"e": why not}. mine is the bridge being changed, which is no obstacle to itself
static func across(s: Sim, t: Vector2i, d: int, mine: Array) -> Dictionary:
	if not river(s, t) or not s.seen(t): return {"e": "A bridge needs a river under it"}
	var o: Array = [t]; var cut: Array = []
	if here(s, t) and not mine.has(t): return {"e": "There is a bridge there"}
	for a in [ax(d), -ax(d)]:
		var q: Vector2i = t + a
		while river(s, q):
			if here(s, q) and not mine.has(q): return {"e": "There is another bridge in the way"}
			o.append(q); q += a
			if o.size() > LONG: return {"e": "It is too far across there"}
		if s.digs.get(q, "") == "dig": return {"e": "Let them finish digging there first"}
		if s.res_at(q) != "": cut.append(q)
		elif not s.open(q) or s._a.through(q, q - a): return {"e": "There is nowhere for it to land there"}
	return {"t": o, "clear": cut}
static func plan(s: Sim, t: Vector2i, d: int, w := 1, mine: Array = []) -> Dictionary:
	var o := across(s, t, d, mine); if o.has("e"): return o
	var p := ax(1 - d); var have := {}; for q in mine: have[(q - t).x * p.x + (q - t).y * p.y] = true
	var hi := 1; var lo := -1; var n := 1
	while n < w:      # keeps to the side it was on
		var got := {}
		for k in ([hi, lo] if have.has(hi) or not have.has(lo) else [lo, hi]):
			for j in [0, 1, -1, 2, -2]:
				var x := across(s, t + p * k + ax(d) * j, d, mine)
				if not x.has("e") and not o.t.has(x.t[0]): got = x; break
			if got.size():
				if k == hi: hi += 1
				else: lo -= 1
				break
		if got.is_empty(): break
		o.t += got.t; o.clear += got.clear; n += 1
	o["d"] = d; o["w"] = n; return o
## The way that makes sense: how it was if that still works, else the shorter
static func best(s: Sim, t: Vector2i, w := 1, mine: Array = [], keep := -1) -> Dictionary:
	var a := plan(s, t, 0, w, mine); var b := plan(s, t, 1, w, mine)
	if a.has("e") and b.has("e"): return a if a.e != "It is too far across there" else b
	if a.has("e") or b.has("e"): return b if a.has("e") else a
	if keep >= 0: return [a, b][keep]
	return a if a.t.size() * b.w <= b.t.size() * a.w else b
## Puts it on the list of things to do. What both have in common stays where it is
static func put(s: Sim, now: Dictionary, was: Array = []) -> void:
	for t in was:
		if now.has("t") and now.t.has(t): continue
		if s.ground(t) == Sim.BRIDGE: s.digs[t] = "down"
		else: s.digs.erase(t); s.turns.erase(t)
	for t in now.get("t", []):
		s.turns[t] = now.d
		if s.ground(t) == Sim.BRIDGE: s.digs.erase(t)
		else: s.digs[t] = "bridge"
	for t in now.get("clear", []): s.mark(t)
	s.dig_t = s.time; s.ev("span", {"ts": was + now.get("t", [])})
## Does a bridge come down on that tile?
static func lands(s: Sim, t: Vector2i) -> bool:
	for d in 2: for a in [ax(d), -ax(d)]: if here(s, t + a) and s.digs.get(t + a, "") != "down" and s.turns.get(t + a, d) == d and not river(s, t): return true
	return false
static func rail(s: Sim, t: Vector2i, a: Vector2i) -> bool: return ax(s.turns.get(t, 0)) != a.abs() and s.ground(t + a) in [Sim.WATER, Sim.DITCH]
static func ends(s: Sim, t: Vector2i, a: Vector2i) -> bool: return ax(s.turns.get(t, 0)) == a.abs() and not river(s, t + a)
## One put there a tile at a time, or before anybody wrote down which way they went: the way there is land at the most ends, and the shorter
static func face(s: Sim, t: Vector2i) -> int:
	var sc := [0, 0]
	for d in 2:
		for a in [ax(d), -ax(d)]:
			var q: Vector2i = t + a; var n := 0
			while here(s, q) and n < LONG: q += a; n += 1
			sc[d] += (0 if river(s, q) else 100) - n
	return 0 if sc[0] > sc[1] else 1
static func settle(s: Sim) -> void:
	for i in s.terrain.size(): if s.terrain[i] == Sim.BRIDGE: var t := Vector2i(i % D.S, i / D.S); if not s.turns.has(t): s.turns[t] = face(s, t)
	for t in s.digs: if s.digs[t] == "bridge" and not s.turns.has(t): s.turns[t] = face(s, t)
	# any that stop half way over are finished
	var seen := {}
	for t in s.turns.keys():
		if seen.has(t) or s.ground(t) != Sim.BRIDGE: continue
		var w := whole(s, t); for q in w: seen[q] = true
		if w.any(func(q): return s.digs.has(q)): continue
		for q in w:
			if [ax(s.turns[q]), -ax(s.turns[q])].all(func(a): return w.has(q + a) or not river(s, q + a)): continue
			var o := plan(s, q, s.turns[q], 1, w); if o.has("e"): o = best(s, q, 1, w)
			if o.has("e") or o.t.size() > 4: continue      # not all the way along it
			for p in o.t: s.turns[p] = o.d; seen[p] = true; s.terrain[p.y * D.S + p.x] = Sim.BRIDGE; s._a.set_point_solid(p, false)
			for p in o.clear: s.mark(p)
