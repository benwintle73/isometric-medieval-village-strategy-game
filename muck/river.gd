class_name River
## Water where there was none. You draw it, they dig it, and there is a bridge only where you ask for one.
const TIME := {"dig": 3.0, "fill": 2.2, "bridge": 3.2, "down": 2.0, "path": 1.3, "unpath": 1.1, "plant": 1.6}      # down: a bridge taken away again
const PLANK := 4      # wood in a bridge you ask for
const FAR := 26       # further round than this is as good as cut off
static func wet(g: int) -> bool: return g == Sim.WATER or g == Sim.BRIDGE
const ROUND := [Vector2i(0, -1), Vector2i(1, 0), Vector2i(0, 1), Vector2i(-1, 0), Vector2i(1, -1), Vector2i(1, 1), Vector2i(-1, 1), Vector2i(-1, -1)]
## Is there water standing in that tile, under a bridge or not? A bed that has been dug but not filled is in s.beds, with how full the rain has got it
static func full(s: Sim, t: Vector2i) -> bool: return wet(s.ground(t)) and not s.beds.has(t)
static func fed(s: Sim, t: Vector2i) -> bool: return ROUND.any(func(d): return full(s, t + d))
## One shower in every three days, never in winter. How hard it is coming down, 0 to 1
static func rain(s: Sim) -> float: return maxf(shower(s), Doom.wet(s))
static func shower(s: Sim) -> float:
	if s.season() == 3 or Fair.on(s) or s.day() % 3 != absi(hash([s.land, s.day() / 3])) % 3 or s.day() == 0: return 0.0
	var x := s.frac() * D.DAY - 9.0; return smoothstep(0.0, 2.5, x) * (1.0 - smoothstep(17.0, 20.0, x))
## Water finds its way along a bed one tile at a time. What nothing runs into has to wait for the sky
static func flow(s: Sim, dt: float) -> void:
	if s.digs.size(): give_up(s)
	if s.beds.is_empty(): return
	s.flow_t -= dt; if s.flow_t > 0: return
	s.flow_t = 0.3; var r := rain(s) * 0.3 / 13.0; var now: Array = []
	for t in s.beds: s.beds[t] += r; if s.beds[t] >= 1.0 or fed(s, t): now.append(t)
	for t in now:
		s.beds.erase(t); if s.ground(t) == Sim.DITCH: s.terrain[t.y * D.S + t.x] = Sim.WATER
		s.ev("dug", {"t": t, "at": Vector2(t) + Vector2(0.5, 0.5), "g": s.ground(t), "run": true, "first": t == now[0]})
	if now.size() and s.beds.is_empty(): s.note("The river is full." if s.dug.size() > 3 else "There is water in it.", "good", Vector2(now[0]))
	s._nice_t = -99.0 if now.size() else s._nice_t
## Which of the tiles drawn or dug will have water run into them, without waiting for rain
static func joined(s: Sim) -> Dictionary:
	var o := {}; var q: Array = []; var bed := func(t: Vector2i) -> bool: return s.digs.get(t, "") == "dig" or s.beds.has(t)
	for t in s.digs.keys() + s.beds.keys(): if bed.call(t) and not o.has(t) and fed(s, t): o[t] = true; q.append(t)
	while q.size():
		var t: Vector2i = q.pop_back()
		for d in ROUND: if not o.has(t + d) and bed.call(t + d): o[t + d] = true; q.append(t + d)
	return o
## Why this cannot be done to that tile. "" when it can
static func why(s: Sim, t: Vector2i, k: String) -> String:
	if t.x < 2 or t.y < 2 or t.x > D.S - 3 or t.y > D.S - 3: return "That is the edge of the world"
	if not s.seen(t): return "Nobody has been there yet"
	var g := s.ground(t)
	if k == "unpath": return "" if s.laid.has(t) and g == Sim.PATH else "Nobody laid a path there"
	if k == "path":
		if g == Sim.PATH and s.laid.has(t): return "There is a path there"
		if not g in [Sim.GRASS, Sim.SAND, Sim.PATH] and s.res_at(t) == "": return "A path would not stay there"
		var o_ := s.at(t); return "The %s is in the way" % Long.title(o_.type, o_.style).to_lower() if o_ else ""
	if k == "plant":
		if s.res_at(t) == "wood": return "There is a tree there"
		if g == Sim.PATH: return "That is a path"
		if not g in [Sim.GRASS, Sim.SAND]: return "Nothing would grow there"
	if k == "down": return "" if g == Sim.BRIDGE else "There is no bridge there"
	if k == "bridge" and g == Sim.BRIDGE: return "There is a bridge there"
	if k == "bridge": return "" if g in [Sim.WATER, Sim.DITCH] else "A bridge needs a river under it"
	if k == "fill": return "" if wet(g) or g == Sim.DITCH else "There is nothing to fill in"
	if g == Sim.WATER: return "That is wet already"
	if g == Sim.DITCH: return "That is dug already"
	if g == Sim.BRIDGE: return "There is a bridge there"
	if Span.lands(s, t): return "The bridge comes down there. Move it first"
	for b in s.sites: if b.type != "field" and b.door() == t: return "That is the way in to the %s" % Long.title(b.type, b.style).to_lower()
	var o := s.at(t)
	if o: return "The %s is in the way" % Long.title(o.type, o.style).to_lower()
	if s.plans.any(func(p): return Rect2i(p.tile, Site.span(p.type, p.get("turn", 0))).has_point(t)): return "Something is to be built there"
	if s.items.any(func(i): return Vector2i(i.pos) == t): return "Something is lying there"
	if s.units.any(func(u): return u.kind in ["nest", "crypt", "camp"] and u.alive and u.pos.distance_to(Vector2(t) + Vector2(0.5, 0.5)) < 1.8): return "Something is living there"
	return ""
static func mark(s: Sim, t: Vector2i, k: String, on := true) -> String:
	if not on:
		if s.digs.get(t, "") == "bridge": s.turns.erase(t)
		s.digs.erase(t); s.mark(t, false); return ""
	var e := why(s, t, k)
	if e != "": return e
	s.digs[t] = k; s.dig_t = s.time; if k == "bridge": s.turns[t] = Span.face(s, t)
	if k in ["dig", "path"] and s.res_at(t) != "": s.mark(t)      # that comes out first
	return ""
## Paths, trees or the river: which sheet it belongs on
static func sort(k: String) -> String: return "path" if k in ["path", "unpath"] else "plant" if k == "plant" else "river"
static func todo(s: Sim, on: String) -> int: return s.digs.values().filter(func(k): return sort(k) == on).size()
static func off(s: Sim, on: String) -> void: for t in s.digs.keys(): if sort(s.digs[t]) == on: mark(s, t, "", false)
static func clear_under(s: Sim, r: Rect2i) -> void: for t in s.digs.keys(): if r.has_point(t): s.digs.erase(t)

## Nothing dug or felled for a while, though there is some to do: what is left is where nobody can stand. They lean over with a long shovel
static func stuck(s: Sim) -> bool: return s.time - s.dig_t > 20.0
static func give_up(s: Sim) -> void:
	if s.dig_t < 0: s.dig_t = s.time      # just loaded
	if s.time - s.dig_t < 75.0 or not s.digs.values().has("dig") or s.units.any(func(u): return u.alive and u.task.get("k", "") in ["dig", "chop"]): return
	for t in s.digs: if s.digs[t] == "dig" and side(s, s.start, t).x >= 0: s.dig_t = s.time - 25.0; return      # they are only busy
	for t in s.digs.keys(): if s.digs[t] == "dig": s.digs.erase(t); s.mark(t, false)
	s.note("Nobody can get to the last of that river. They have left it.", "bad")
static func job(s: Sim, u: U) -> Dictionary:
	var best := Vector2i(-1, -1); var taken := {}; var near: Array = []
	for v in s.units: if v != u and v.alive and v.task.get("k", "") == "dig": taken[v.task.t] = true
	for t in s.digs:
		if taken.has(t) or (s.res_at(t) != "" and not stuck(s)) or s.digs[t] == "bridge" and s.wood < PLANK: continue
		near.append(t)
	var far := func(t: Vector2i) -> float: return u.pos.distance_squared_to(Vector2(t) + Vector2(0.5, 0.5)) + (9999.0 if s.digs[t] == "down" else 0.0)      # the new one goes up before the old one comes down
	near.sort_custom(func(a, b): return far.call(a) < far.call(b))
	for t in near.slice(0, 6): if side(s, u.pos, t).x >= 0: best = t; break
	return {"k": "dig", "t": best} if best.x >= 0 else {}
## Dry ground to work from, not the hole itself
static func side(s: Sim, from: Vector2, t: Vector2i) -> Vector2i:
	if s.shut.get(t, 0.0) > s.time: return Vector2i(-1, -1)
	var o: Array = []; var r := 4 if stuck(s) else 1
	for y in range(-r, r + 1): for x in range(-r, r + 1): var q := t + Vector2i(x, y); if q != t and s.open(q) and (r > 1 or not s._a.through(q, t)): o.append(q)
	o.sort_custom(func(a, b): return from.distance_squared_to(Vector2(a) + Vector2(0.5, 0.5)) < from.distance_squared_to(Vector2(b) + Vector2(0.5, 0.5)))
	for q in o.slice(0, 3 if r == 1 else 14): if Vector2i(from) == q or s._reach(from, Vector2(q)): return q
	s.shut[t] = s.time + 12.0; return Vector2i(-1, -1)
static func work(s: Sim, u: U, dt: float, slow: float) -> void:
	var t := u.task; var k: String = s.digs.get(t.t, "")
	u.doing = {"dig": "Digging a river", "fill": "Filling in a river", "bridge": "Building a bridge", "down": "Taking a bridge down", "path": "Laying a path", "unpath": "Taking up a path", "plant": "Planting a tree"}.get(k, "")
	if k == "" or why(s, t.t, k) != "" or k == "bridge" and s.wood < PLANK:
		if k != "" and k != "bridge": s.digs.erase(t.t)
		s._task(u, {}); return
	if not t.has("from"):
		t["from"] = side(s, u.pos, t.t)
		if t.from.x < 0: s._task(u, {}); return
	if not s._walk(u, t.from, dt): return
	if Vector2i(u.pos) != t.from and (Vector2i(u.pos) == t.t or u.pos.distance_to(Vector2(t.t) + Vector2(0.5, 0.5)) > 1.7):
		t.erase("from"); u.wait += 1.0
		if u.wait > 5: s._task(u, {})
		return
	var c := Vector2(t.t) + Vector2(0.5, 0.5); u.face = (c - u.pos).normalized(); u.anim = "mine" if not k in ["bridge", "down"] else "hammer"
	var b := int(u.wait / 0.85); u.wait += dt * slow
	if int(u.wait / 0.85) != b: s.ev("spade", {"at": c, "k": k})
	if u.wait < TIME[k]: return
	var tree := s.res_at(t.t) if k in ["dig", "path"] else ""; if tree != "": s._cleared(u, t.t, tree)
	if not stuck(s): s.dig_t = s.time
	u.wait = 0; done(s, t.t, k); s.say(u, "mine", 0.05)
	var n := job(s, u); s._task(u, n if n.size() and Vector2(n.t).distance_to(u.pos) < 7.0 else {})
## Would people have to go miles round if this were water? They are told so, and what to do about it is up to you
static func cuts(s: Sim, t: Vector2i) -> bool:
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
	if k in ["path", "unpath"]:
		if k == "path": s.laid[t] = g; s.count("paths", 1); to = Sim.PATH
		else: to = s.laid[t]; s.laid.erase(t)
		s.terrain[t.y * D.S + t.x] = to; s.easy(t); s.ev("dug", {"t": t, "at": Vector2(t) + Vector2(0.5, 0.5), "g": to}); return
	if k == "plant":
		if cuts(s, t):
			if s.time - s.cut_t > D.DAY: s.cut_t = s.time; s.note("They left a gap in the trees, or nobody could get through.", "", Vector2(t))
			return
		s.terrain[t.y * D.S + t.x] = Sim.TREE; s._a.set_point_solid(t, true); s.saps[t] = s.time; s.count("planted", 1); s.easy(t); s.shut.clear(); s._nice_t = -99.0; s._keep_centre(); _aside(s, t)
		s.ev("dug", {"t": t, "at": Vector2(t) + Vector2(0.5, 0.5), "g": Sim.TREE}); return
	if g == Sim.BRIDGE and k == "fill": s.wood += PLANK
	if k == "bridge" and not s.turns.has(t): s.turns[t] = Span.face(s, t)
	if k != "bridge": s.turns.erase(t)
	if k == "fill": to = s.dug.get(t, Sim.GRASS); s.dug.erase(t); s.beds.erase(t)
	elif k == "bridge": to = Sim.BRIDGE; s.wood -= PLANK
	elif k == "down": s.wood += PLANK; to = Sim.DITCH if s.beds.has(t) else Sim.WATER
	else:
		if not s.dug.has(t) and not wet(g): s.dug[t] = g; s.count("dug", 1); s.beds[t] = 0.0; s.flow_t = maxf(s.flow_t, 0.3)
		if s.beds.has(t): to = Sim.DITCH
		if s.time - s.cut_t > D.DAY and cuts(s, t): s.cut_t = s.time; s.note("The river is in the way now. Put a bridge wherever you want one.", "bad", Vector2(t))
	s.terrain[t.y * D.S + t.x] = to; s._a.set_point_solid(t, to in [Sim.WATER, Sim.DITCH]); s.easy(t); s.shut.clear(); s._nice_t = -99.0
	if to in [Sim.WATER, Sim.DITCH]: s._keep_centre()
	if to in [Sim.WATER, Sim.DITCH]: _aside(s, t)
	s.ev("dug", {"t": t, "at": Vector2(t) + Vector2(0.5, 0.5), "g": to})
## Nobody can stand there or walk over it any more
static func _aside(s: Sim, t: Vector2i) -> void:
	for u in s.units:
		if not u.alive or u.inside >= 0: continue
		if Vector2i(u.pos) == t: u.pos = s._free_near(u.pos); u.path = []; u.goal = Vector2i(-1, -1)
		elif u.path.any(func(q): return Vector2i(q) == t): u.path = []; u.goal = Vector2i(-1, -1)
## How big a planted tree has got, 0 to 1. A wild one is always 1
const GROWN := 4.0      # days
static func size(s: Sim, t: Vector2i) -> float: return clampf((s.time - s.saps[t]) / (GROWN * D.DAY), 0.0, 1.0) if s.saps.has(t) else 1.0
## How much of the water near there was put there on purpose, 0 to 1
static func by(s: Sim, c: Vector2, r := 6.0, full := 10.0) -> float:
	var n := 0.0
	for t in s.dug: if not s.beds.has(t) and c.distance_squared_to(Vector2(t) + Vector2(0.5, 0.5)) < r * r: n += 1.0
	return minf(1.0, n / full)
