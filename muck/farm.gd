class_name Farm
## Pigs, sheep, stables and kennels. A pig is fed until it is bacon. A sheep is clipped, and the wool keeps somebody warm all winter.
const ROOM := 5
const KIND := {"pasture": "cow", "sty": "pig", "fold": "sheep"}
const BACON := 14
static func beasts(s: Sim, b: Site) -> Array: var i := b.id; return s._sort_of(KIND[b.type]).filter(func(u): return u.home == i and u.alive)
static func add(s: Sim, b: Site, young := false) -> U:
	var c := s._spawn(KIND[b.type], b.mid() + Vector2(s.dice.randf_range(-1, 1), s.dice.randf_range(-0.6, 0.6))); c.home = b.id; c.look = s.dice.randi() % 3; c.ready = 0.0 if young else s.dice.randf_range(0.3, 0.7); c.calf = 60.0 if young else 0.0
	var used := s.units.filter(func(u): return u.kind == c.kind and u != c).map(func(u): return u.name); var all: Array = D.CALLED[c.kind]; c.name = all[s.dice.randi() % all.size()]
	for i in all.size(): if c.name in used: c.name = all[(all.find(c.name) + 1) % all.size()]
	return c
## What comes with the building
static func open_(s: Sim, b: Site) -> void:
	match b.type:
		"sty", "fold": for i in 2: add(s, b)
		"stable": var h := s._pet("horse", b.front(0, 1)); s.note("%s has moved into the stable, and has views on the hay." % h.name, "good", h.pos)
		"kennel": var d := s._pet("dog", b.front(0, 1)); d.calf = 90.0; s.note("A puppy came with the kennel. It is called %s and it has eaten the door." % d.name, "good", d.pos)
static func grow(s: Sim, b: Site, dt: float) -> void:
	var h := beasts(s, b)
	if h.size() < 2: b.brood += dt      # the last one does not stay on its own for ever
	elif h.size() < ROOM and s.season() != 3: b.brood += dt * (1.6 if b.type == "sty" else 1.0)
	if b.brood > 60.0 and h.size() < ROOM:
		b.brood = 0.0; var c := add(s, b, h.size() > 1); s.ev("oink" if b.type == "sty" else "baa", {"at": c.pos})
		s.note(("A piglet. Do not give it a name. It is called %s." if b.type == "sty" else "A lamb. It is called %s and it bounces.") % c.name if h.size() > 1 else "%s has turned up at the gate and let itself in." % c.name, "good", c.pos)
static func live(s: Sim, c: U, dt: float) -> void:
	var b := s.site(c.home)
	if b == null: c.alive = false; return
	c.calf = maxf(0, c.calf - dt)
	if c.calf <= 0: c.ready = minf(1.0, c.ready + dt / (95.0 if c.kind == "pig" else 70.0))
	if c.hp < c.top(): c.hp += dt
	var pen := Rect2(Vector2(b.tile), Vector2(b.w, b.h)); if not pen.has_point(c.pos) and pen.grow(1.6).has_point(c.pos): c.pos = c.pos.move_toward(c.pos.clamp(pen.position + Vector2(0.3, 0.3), pen.end - Vector2(0.3, 0.3)), dt * 1.4); c.anim = "walk"; c.goal = Vector2i(-1, -1); return      # no going round by the road
	if c.wait > 0: c.wait -= dt; c.anim = "graze"; return
	if c.hold.x < 0: c.hold = Vector2(b.tile + Vector2i(s.dice.randi_range(0, b.w - 1), s.dice.randi_range(0, b.h - 1))); c.goal = Vector2i(-1, -1)
	if s._walk(c, Vector2i(c.hold), dt, 0.45): c.wait = s.dice.randf_range(3, 9); c.hold = Vector2(-1, -1)

static func jobs(s: Sim, u: U, b: Site, add_: Callable) -> void:
	if u.age < 9: return
	if b.type == "sty":
		if b.stock < (99 if Quest.after(s, "bacon") else 20) and fat(s, b) and u.grown() and s._claims("bacon", "b", b.id, u) < 1: add_.call(-3.0, b, {"k": "bacon", "b": b.id})
	else:
		if (b.stock < 18 or b.raw < 6) and woolly(s, b) and s._claims("shear", "b", b.id, u) < 1: add_.call(-3.0, b, {"k": "shear", "b": b.id})
		if b.raw >= 1 and not u.coat and s._claims("coat", "b", b.id, u) < int(b.raw): add_.call(-5.0 if s.season() >= 2 else 1.0, b, {"k": "coat", "b": b.id})
static func fat(s: Sim, b: Site) -> U:      # there are always two left to be going on with
	var h := beasts(s, b).filter(func(c): return c.calf <= 0)
	if h.size() < 3: return null
	h = h.filter(func(c): return c.ready >= 1); return h[0] if h.size() else null
static func woolly(s: Sim, b: Site) -> U:
	for c in beasts(s, b): if c.ready >= 1 and c.calf <= 0: return c
	return null
## Tapped on one, or on its pen, with somebody chosen
static func means(s: Sim, u: U, b: Site) -> Dictionary:
	if u.age < 9: return {}
	if b.type == "sty": return {"k": "bacon", "b": b.id, "say": "Make bacon"} if fat(s, b) and u.grown() else {"k": "feed", "b": b.id, "say": "Feed the pigs"}
	if b.raw >= 1 and not u.coat: return {"k": "coat", "b": b.id, "say": "Get a warm coat"}
	return {"k": "shear", "b": b.id, "say": "Clip a sheep"} if woolly(s, b) else {"k": "feed", "b": b.id, "say": "Feed the sheep"}

static func work(s: Sim, u: U, b: Site, dt: float) -> void:
	var t := u.task; var pig: bool = b.type == "sty"
	u.doing = {"bacon": "Having a quiet word with a pig", "shear": "Clipping a sheep", "coat": "Trying on a coat", "feed": "Feeding the %s" % ("pigs" if pig else "sheep")}[t.k]
	if t.k in ["coat", "feed"]:
		if t.k == "coat" and (u.coat or b.raw < 1): s._task(u, {}); return
		if u.wait == 0.0 and (u.pos.distance_to(b.mid()) > 1.0 or not s.at(Vector2i(u.pos)) == b) and not s._walk(u, Vector2i(b.mid()), dt): return
		u.anim = "pick"; u.wait += dt * Bent.pace(u, t.k)
		if u.wait < 2.2: return
		if t.k == "coat": b.raw -= 1; u.coat = true; s._pay(2 + s.price, u.pos); s.count("coats", 1); s.ev("glam", {"at": u.pos}); s.say(u, "coat", 0.6)
		else:
			for c in beasts(s, b): c.ready = minf(1.0, c.ready + 0.30); c.wait = 3.0
			s.ev("oink" if pig else "baa", {"at": b.mid()}); s.say(u, "pig" if pig else "sheep", 0.7); s.ev("float", {"at": b.mid(), "text": "Fed"})
		s._task(u, {}); return
	var c := s.unit(t.get("u", -1))
	if c == null or not c.alive or c.home != b.id: c = fat(s, b) if t.k == "bacon" else woolly(s, b); t["u"] = c.id if c else -1; u.wait = 0
	if c == null: s._task(u, {}); return
	if u.pos.distance_to(c.pos) > 0.85 and not s._walk(u, Vector2i(c.pos), dt, 1.0, 0.8): return
	c.wait = 1.5; c.path = []; c.goal = Vector2i(-1, -1); u.anim = "pick"; u.face = (c.pos - u.pos).normalized() if c.pos != u.pos else u.face
	if u.wait == 0.0: s.say(u, "pig" if pig else "sheep", 0.6)
	var w := u.wait; u.wait += dt * Bent.pace(u, t.k)
	if not pig and int(w / 0.8) != int(u.wait / 0.8): s.ev("snip", {"at": c.pos})
	if u.wait < (2.6 if pig else 3.4): return
	if pig:
		c.alive = false; var n := s.fed(BACON); b.stock += n; s.count("bacon", BACON); s.ev("oink", {"at": c.pos}); s.ev("poof", {"at": c.pos}); s.ev("float", {"at": c.pos, "text": "+%d bacon" % n})
		if s.dice.randf() < 0.4: s.note("%s the pig has gone to live in the larder." % c.name, "", c.pos)
	else: c.ready = 0.0; b.raw = minf(12, b.raw + 1); var q := s.fed(4); b.stock += q; s.count("wool", 1); s.ev("baa", {"at": c.pos}); s.ev("float", {"at": c.pos, "text": "+1 coat, +%d cheese" % q})
	s._task(u, {})

## Horses pull. Trees and rocks near a stable come home in bigger loads
static func hauls(s: Sim, p: Vector2) -> bool: return s.of("stable").any(func(b): return b.mid().distance_to(p) < 16.0)
## Where a horse or a dog spends the night
static func bed(s: Sim, p: U) -> Site:
	var k := "stable" if p.kind == "horse" else "kennel"; var room := 3 if p.kind == "horse" else 2; var best: Site = null
	for b in s.of(k):
		if s.pets(p.kind).filter(func(q): return q != p and q.bunk == b.id).size() >= room: continue
		if best == null or b.id == p.bunk or b.mid().distance_to(p.pos) < best.mid().distance_to(p.pos) and best.id != p.bunk: best = b
	p.bunk = best.id if best else -1; return best
static func about(s: Sim, b: Site) -> String:
	var h: Array = beasts(s, b) if KIND.has(b.type) else []
	match b.type:
		"sty": return "%d of %d pigs, %d rashers of bacon.%s" % [h.size(), ROOM, b.stock, "" if h.size() > 2 else " Two are left alone, for piglets."]
		"fold": return "%d of %d sheep, %d coats on the peg, %d lumps of cheese." % [h.size(), ROOM, int(b.raw), b.stock]
		"stable", "kennel":
			var k := "horse" if b.type == "stable" else "dog"; var in_: Array = s.pets(k).filter(func(p): return p.bunk == b.id).map(func(p): return p.name)
			return ("Home to %s. " % " and ".join(in_) if in_.size() else "Nobody has slept here yet. ") + ("Wood and stone near here come in half as much again." if k == "horse" else "Dogs with a bed bark sooner and bite twice as hard.")
	return ""
