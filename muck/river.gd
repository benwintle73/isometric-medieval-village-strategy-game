class_name River
## Water where there was none. You draw it, they dig it, and a bridge goes in wherever it would have cut the place in two.
const TIME := {"dig": 3.0, "fill": 2.2, "bridge": 3.2}
const PLANK := 4      # wood in a bridge you ask for
const FAR := 26       # further round than this is as good as cut off
static func wet(g: int) -> bool: return g == Sim.WATER or g == Sim.BRIDGE
## Why this cannot be done to that tile. "" when it can
static func why(s: Sim, t: Vector2i, k: String) -> String:
	if t.x < 2 or t.y < 2 or t.x > D.S - 3 or t.y > D.S - 3: return "That is the edge of the world"
	if not s.seen(t): return "Nobody has been there yet"
	var g := s.ground(t)
	if k == "bridge": return "" if g == Sim.WATER else "A bridge needs water under it"
	if k == "fill": return "" if s.dug.has(t) and wet(g) else ("That water was here first" if wet(g) else "There is nothing to fill in")
	if g == Sim.WATER: return "That is wet already"
	var o := s.at(t)
	if o: return "The %s is in the way" % Long.title(o.type, o.style).to_lower()
	if s.plans.any(func(p): return Rect2i(p.tile, Vector2i(D.B[p.type].w, D.B[p.type].h)).has_point(t)): return "Something is to be built there"
	if s.items.any(func(i): return Vector2i(i.pos) == t): return "Something is lying there"
	if s.units.any(func(u): return u.kind in ["nest", "crypt"] and u.alive and u.pos.distance_to(Vector2(t) + Vector2(0.5, 0.5)) < 1.8): return "Something is living there"
	return ""
static func mark(s: Sim, t: Vector2i, k: String, on := true) -> String:
	if not on: s.digs.erase(t); s.mark(t, false); return ""
	var e := why(s, t, k)
	if e != "": return e
	s.digs[t] = k
	if k == "dig" and s.res_at(t) != "": s.mark(t)      # that comes out first
	return ""
static func clear_under(s: Sim, r: Rect2i) -> void: for t in s.digs.keys(): if r.has_point(t): s.digs.erase(t)

static func job(s: Sim, u: U) -> Dictionary:
	var best := Vector2i(-1, -1); var taken := {}; var near: Array = []
	for v in s.units: if v != u and v.alive and v.task.get("k", "") == "dig": taken[v.task.t] = true
	for t in s.digs:
		if taken.has(t) or s.res_at(t) != "" or s.digs[t] == "bridge" and s.wood < PLANK: continue
		near.append(t)
	near.sort_custom(func(a, b): return u.pos.distance_squared_to(Vector2(a) + Vector2(0.5, 0.5)) < u.pos.distance_squared_to(Vector2(b) + Vector2(0.5, 0.5)))
	for t in near.slice(0, 4): if side(s, u.pos, t).x >= 0: best = t; break
	return {"k": "dig", "t": best} if best.x >= 0 else {}
## Dry ground to work from, not the hole itself
static func side(s: Sim, from: Vector2, t: Vector2i) -> Vector2i:
	if s.shut.get(t, 0.0) > s.time: return Vector2i(-1, -1)
	var o: Array = []
	for y in range(-1, 2): for x in range(-1, 2): var q := t + Vector2i(x, y); if q != t and s.open(q) and not s._a.through(q, t): o.append(q)
	o.sort_custom(func(a, b): return from.distance_squared_to(Vector2(a) + Vector2(0.5, 0.5)) < from.distance_squared_to(Vector2(b) + Vector2(0.5, 0.5)))
	for q in o.slice(0, 3): if Vector2i(from) == q or s._reach(from, Vector2(q)): return q
	s.shut[t] = s.time + 12.0; return Vector2i(-1, -1)
static func work(s: Sim, u: U, dt: float, slow: float) -> void:
	var t := u.task; var k: String = s.digs.get(t.t, "")
	u.doing = {"dig": "Digging a river", "fill": "Filling in a river", "bridge": "Building a bridge"}.get(k, "")
	if k == "" or why(s, t.t, k) != "" or k == "bridge" and s.wood < PLANK:
		if k != "" and k != "bridge": s.digs.erase(t.t)
		s._task(u, {}); return
	if not t.has("from"):
		t["from"] = side(s, u.pos, t.t)
		if t.from.x < 0: s._task(u, {}); return
	if not s._walk(u, t.from, dt): return
	if Vector2i(u.pos) != t.from:
		t.erase("from"); u.wait += 1.0
		if u.wait > 5: s._task(u, {})
		return
	var c := Vector2(t.t) + Vector2(0.5, 0.5); u.face = (c - u.pos).normalized(); u.anim = "mine" if k != "bridge" else "hammer"
	var b := int(u.wait / 0.85); u.wait += dt * slow
	if int(u.wait / 0.85) != b: s.ev("spade", {"at": c, "k": k})
	if u.wait < TIME[k]: return
	u.wait = 0; done(s, t.t, k); s.say(u, "mine", 0.05)
	var n := job(s, u); s._task(u, n if n.size() and Vector2(n.t).distance_to(u.pos) < 7.0 else {})
## Would people have to go miles round if this were water?
static func cuts(s: Sim, t: Vector2i) -> bool:
	if s.sites.any(func(b): return b.door() == t and b.type != "field") or s._a.gates.has(t) or Vector2i(s.start) == t: return true
	var o: Array = []
	for d in [Vector2i(0, -1), Vector2i(1, 0), Vector2i(0, 1), Vector2i(-1, 0)]: if s.open(t + d) and not s._a.through(t, t + d): o.append(t + d)
	if o.size() < 2: return false
	var was: bool = s._a.is_point_solid(t); s._a.set_point_solid(t, true); var bad := false
	for i in range(1, o.size()):
		var p: Array = s._a.get_id_path(o[i - 1], o[i])
		if p.is_empty() or p.size() > FAR: bad = true
		else: for j in range(1, p.size()): if s._a.through(p[j - 1], p[j]): bad = true
		if bad: break
	s._a.set_point_solid(t, was); return bad
static func done(s: Sim, t: Vector2i, k: String) -> void:
	var g := s.ground(t); var to := Sim.WATER; s.digs.erase(t)
	if k == "fill": to = s.dug[t]; s.dug.erase(t)
	elif k == "bridge": to = Sim.BRIDGE; s.wood -= PLANK
	else:
		if not s.dug.has(t) and not wet(g): s.dug[t] = g; s.count("dug", 1)
		if cuts(s, t):
			to = Sim.BRIDGE
			if g == Sim.BRIDGE: s.note("They need that bridge. It is the only way across.", "", Vector2(t))
	s.terrain[t.y * D.S + t.x] = to; s._a.set_point_solid(t, to == Sim.WATER); s.shut.clear(); s._nice_t = -99.0
	if to == Sim.WATER:
		for u in s.units:
			if not u.alive or u.inside >= 0: continue
			if Vector2i(u.pos) == t: u.pos = s._free_near(u.pos); u.path = []; u.goal = Vector2i(-1, -1)
			elif u.path.any(func(q): return Vector2i(q) == t): u.path = []; u.goal = Vector2i(-1, -1)
	s.ev("dug", {"t": t, "at": Vector2(t) + Vector2(0.5, 0.5), "g": to})
## How much of the water near there was put there on purpose, 0 to 1
static func by(s: Sim, c: Vector2, r := 6.0, full := 10.0) -> float:
	var n := 0.0
	for t in s.dug: if c.distance_squared_to(Vector2(t) + Vector2(0.5, 0.5)) < r * r: n += 1.0
	return minf(1.0, n / full)
