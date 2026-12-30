class_name Stores
## The watermill, the granary and the smokehouse: more out of the wheat, less in the bin, and something to eat in February
const ALL := ["mill", "granary", "smoke"]
const SACKS := 24
const HOOKS := 24
const ROUND := [Vector2i(0, 1), Vector2i(1, 0), Vector2i(0, -1), Vector2i(-1, 0)]

# ------------------------------------------------------------------ the mill
## The tiles along one wall
static func along(t: Vector2i, d: Vector2i, way: Vector2i) -> Array:
	var o: Array = []
	if way.x: for y in d.y: o.append(t + Vector2i(d.x if way.x > 0 else -1, y))
	else: for x in d.x: o.append(t + Vector2i(x, d.y if way.y > 0 else -1))
	return o
## Which wall the wheel goes on, and how much of it is in the water: [way, tiles that are wet, tiles that would be if it rained]
static func wall(s: Sim, t: Vector2i, d: Vector2i) -> Array:
	var best := [Vector2i.ZERO, 0, 0]
	for way in ROUND:
		var l := along(t, d, way); var wet: int = l.filter(func(q): return s.in_map(q) and River.full(s, q)).size(); var bed: int = l.filter(func(q): return s.in_map(q) and (River.wet(s.ground(q)) or s.beds.has(q))).size()
		if wet > best[1] or wet == best[1] and bed > best[2]: best = [way, wet, bed]
	return best
static func fits(s: Sim, t: Vector2i, d: Vector2i) -> bool: return wall(s, t, d)[2] > 0
static func turns(s: Sim, b: Site) -> bool: return b.done and b.fire <= 0 and b.fell == 0 and wall(s, b.tile, Vector2i(b.w, b.h))[1] > 0
## Nearest place to there where a wheel would get its feet wet
static func by_water(s: Sim, c: Vector2, facing: int, r := 30) -> Vector2:
	var d := Site.span("mill", facing); var all: Array = []; var m := Vector2i(c)
	for y in range(m.y - r, m.y + r): for x in range(m.x - r, m.x + r):
		var t := Vector2i(x, y); if s.in_map(t) and s.ground(t) in [Sim.GRASS, Sim.SAND, Sim.PATH] and s.seen(t) and s.at(t) == null and fits(s, t, d): all.append([wall(s, t, d)[1] == 0, (Vector2(t) + Vector2(d) * 0.5).distance_to(c), t])
	all.sort_custom(func(a, b): return a[1] < b[1] if a[0] == b[0] else b[0])
	for q in all.slice(0, 160):
		var e := s.can_place("mill", q[2], false, false, facing)
		if e == "" or e.begins_with("That "): return Vector2(q[2]) + Vector2(d) * 0.5
	return Vector2(-1, -1)
static func grind(s: Sim, b: Site, dt: float) -> void:
	if b.raw < 1 or b.wheat >= 40 or not turns(s, b): return
	b.brood += dt * (1.0 + 0.5 * Long.k(b.style))
	if b.brood < 1.3: return
	b.brood = 0.0; b.raw -= 1; b.wheat += 1; s.count("flour", 1)
## Where a load of wheat ought to go: by way of the mill, if it is going round
static func miller(s: Sim, u: U) -> Site: return s._best_site(u, func(x): return x.type == "mill" and x.raw < SACKS and x.wheat < 30 and turns(s, x))
## What is in there to be carried off: flour, or the wheat back out again if the river has dried up
static func load_(s: Sim, b: Site) -> String: return "" if b.type != "mill" else "flour" if b.wheat > 0 else "wheat" if b.raw >= 1 and not turns(s, b) else ""
## A sack of flour goes half as far again as a sheaf that has been hit with a stone
static func loaves(b: Site, flour: bool) -> int: var n: int = Long.LOAVES[Long.k(b.style)]; return n + ceili(n * 0.5) if flour else n

# ------------------------------------------------------------------ the granary
static func room(s: Sim, b: Site) -> int: return int((90 + 60 * Long.k(b.style)) * s.plenty)
static func holds(s: Sim) -> int: return s.of("granary").reduce(func(n, b): return n + room(s, b), 0)
## What never goes off
static func smoked(s: Sim) -> int: return s.of("smoke").reduce(func(n, b): return n + b.stock, 0)
static func cats(s: Sim) -> Array: return s.units.filter(func(u): return u.alive and u.kind == "cat")
## The larder with the most in it, to be emptied into the granary
static func fullest(s: Sim, least: int, only: Array = []) -> Site:
	var best: Site = null
	for b in s.sites: if b.done and not b.type in ALL and b.fire <= 0 and b.fell == 0 and b.stock > least and (only.is_empty() or b.type in only) and (best == null or b.stock > best.stock): best = b
	return best
## Once a day somebody small has a look
static func dawn(s: Sim) -> void:
	if not s.long and not s.m().has("rot"): return
	for b in s.of("granary"):
		if b.stock < 30: continue
		var c := cats(s); var r := s.dice.randf()
		if r > 0.30: continue
		if c.size() and s.dice.randf() < minf(0.9, 0.35 + 0.15 * c.size()):
			var cat: U = c[s.dice.randi() % c.size()]; s.count("rats", 1); s.ev("rats", {"at": b.mid(), "n": 1}); s.note(["%s has caught a rat in the %s. It is on your pillow.", "%s spent the night in the %s. The rats spent it somewhere else.", "%s met a rat in the %s. They have come to an arrangement."][s.dice.randi() % 3] % [cat.name, Long.title("granary", b.style).to_lower()], "good", b.mid()); continue
		var n := maxi(4, int(b.stock * s.dice.randf_range(0.08, 0.18))); b.stock -= n; s.ev("rats", {"at": b.mid(), "n": 6})
		s.note("Rats in the %s. %d meals gone.%s" % [Long.title("granary", b.style).to_lower(), n, " A cat would help." if c.is_empty() else " %s slept through it." % c[s.dice.randi() % c.size()].name], "bad", b.mid())
		var near: Array = s.folk().filter(func(u): return u.inside < 0 and u.grown()); near.sort_custom(func(x, y): return x.pos.distance_to(b.mid()) < y.pos.distance_to(b.mid()))
		for u in near.slice(0, 2): s.say(u, "rats", 0.8)

# ------------------------------------------------------------------ the smokehouse
static func puff(s: Sim, b: Site, dt: float) -> void:
	if b.raw < 1 or b.stock >= int(40 * s.plenty) or b.fire > 0 or b.fell: return
	b.brood += dt * (1.0 + 0.4 * Long.k(b.style))
	if b.brood < 2.4: return
	b.brood = 0.0; b.raw -= 1; b.stock += 1; b.sort += 1
	if b.sort % 2 == 0: b.stock += 1; s.made += 1      # nobody leaves the tail, once it has been smoked

# ------------------------------------------------------------------ who does it
static func jobs(s: Sim, u: U, b: Site, add: Callable) -> void:
	if not u.grown(): return
	match b.type:
		"mill": if load_(s, b) != "" and s.of("bakery").size() and s._claims("haul", "b", b.id, u) < 2: add.call(-2.5, b, {"k": "haul", "b": b.id})
		"granary": if b.stock < room(s, b) - 6 and s._claims("store", "b", b.id, u) < 2 and fullest(s, 12) != null: add.call(2.0, b, {"k": "store", "b": b.id})
		"smoke": if b.raw < HOOKS - 6 and b.stock < int(40 * s.plenty) and s.wood > 0 and s._claims("store", "b", b.id, u) < 1 and fullest(s, 5, ["fishing", "sty"]) != null: add.call(0.0, b, {"k": "store", "b": b.id})
## Told to, by hand
static func means(s: Sim, u: U, b: Site) -> Dictionary:
	if not u.grown(): return {"err": "%s is only a child" % u.name}
	match b.type:
		"mill":
			if load_(s, b) != "" and s.of("bakery").size(): return {"k": "haul", "b": b.id, "say": "Carry the %s" % load_(s, b)}
			var f: Array = s.of("field").filter(func(x): return x.wheat > 0)
			return {"k": "haul", "b": f[0].id, "say": "Fetch some wheat"} if f.size() else {"err": "There is no wheat to grind"}
		"granary": return {"k": "store", "b": b.id, "say": "Fill it up"} if fullest(s, 4) != null else {"err": "There is nothing to put in it"}
		"smoke":
			if fullest(s, 2, ["fishing", "sty"]) == null: return {"err": "It wants fish or bacon"}
			return {"k": "store", "b": b.id, "say": "Hang something up"} if s.wood > 0 else {"err": "No wood for the fire"}
	return {}
## Nothing leaves the shelf until it arrives, so nothing can be lost on the way
static func work(s: Sim, u: U, b: Site, dt: float) -> void:
	var t := u.task; var hung: bool = b.type == "smoke"; var only: Array = ["fishing", "sty"] if hung else []
	u.doing = "Hanging up the fish" if hung else "Filling the %s" % Long.title("granary", b.style).to_lower()
	var from := s.site(t.get("from", -1))
	if from == null or from.stock <= 2:
		from = fullest(s, 2 if u.order else 5 if hung else 12, only); t["from"] = from.id if from else -1; t["got"] = 0
		if from == null: s._task(u, {}); return
	if t.get("got", 0) == 0:
		if s._beside(u, from, dt):
			u.anim = "pick"; u.wait += dt
			if u.wait > 0.8: u.wait = 0.0; t["got"] = mini(8 if hung else 12, from.stock - 2)
		return
	if not s._beside(u, b, dt): return
	u.anim = "pick"; u.wait += dt
	if u.wait < 0.8: return
	var n := mini(t.got, from.stock); n = mini(n, HOOKS - int(b.raw) if hung else room(s, b) - b.stock)
	if n <= 0 or hung and s.wood < 1: s._task(u, {}); return
	from.stock -= n
	if hung: b.raw += n; s.wood -= 1; s.say(u, "smoke", 0.45)
	else: b.stock += n; s.ev("float", {"at": b.mid(), "text": "+%d stored" % n})
	s._task(u, {})
static func about(s: Sim, b: Site) -> String:
	match b.type:
		"mill": return ("%d wheat to grind, %d sacks of flour. " % [int(b.raw), b.wheat]) + ("The wheel is going round." if turns(s, b) else "The wheel has stopped. The river is dry.")
		"granary": var c := cats(s).size(); return "%d of %d meals, and none of it going off. %s" % [b.stock, room(s, b), "No cats. The rats are delighted." if c == 0 else "%d cat%s on duty, in theory." % [c, "" if c == 1 else "s"]]
		"smoke": return ("%d hanging up, %d ready to eat. " % [int(b.raw), b.stock]) + ("Smoked food never goes off." if b.raw >= 1 or b.stock > 0 else "It wants fish or bacon, and a bit of wood.")
	return ""
