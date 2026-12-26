class_name Dead
## Some nights they get up. Not for long and not very fast, and mostly to see how you have been getting on without them.
const NIGHT := 4      # one night in so many, and always on Halloween
static func risen(u: U) -> bool: return u.kind == "zombie" and u.task.get("k", "") == "risen"
static func step(s: Sim) -> void:
	if not s.long or s.folk().size() < 12: return
	if Feast.on(s) and s.feast.k == "spook":
		if s.feast.t > 8.0 and not s.feast.has("dead"): s.feast["dead"] = true; up(s)
	elif s.night() and s.dead_n != s.day():
		s.dead_n = s.day()
		if s.day() % 8 == 1: up(s)
static func up(s: Sim) -> void:
	var n := clampi(2 + s.folk().size() / 16, 2, 8); if s.of("church").size(): n = ceili(n * 0.5)
	var who := s.graves.filter(func(g): return g.has("name") and g.get("by", -1) < 0 and not g.name in D.DAUGHTERS and not D.COUPLES.any(func(c): return g.name in c)); who.shuffle(); var names: Array = []
	for i in n:
		var g: Dictionary = who[i] if i < who.size() else {}
		var p: Vector2 = s._free_near(g.pos + Vector2(0, 0.8)) if g.size() else s._free_near(s.start + Vector2.from_angle(s.dice.randf() * TAU) * 11.0)
		var u := s._spawn("zombie", p); u.look = s.dice.randi() % 1000; u.task = {"k": "risen", "end": (s.day() + 1) * D.DAY + s.dice.randf_range(0, 3)}
		if g.size(): u.name = g.name; names.append(g.name)
		s.ev("poof", {"at": p})
	s.ev("groan"); var at: Vector2 = s.units[-1].pos
	if names.is_empty(): s.note("The dead are up. Nobody here knows them. They must be somebody else's.", "bad", at)
	elif names.size() == 1: s.note("%s is up again%s. We only just buried %s." % [names[0], ", and has brought %d more" % (n - 1) if n > 1 else "", names[0]], "bad", at)
	else: s.note("The dead are up: %s%s. They look better than they did." % [" and ".join(names.slice(0, 2)), " and %d more" % (n - 2) if n > 2 else ""], "bad", at)
## True while it is one of these and has been seen to
static func work(s: Sim, b: U, dt: float) -> bool:
	if not risen(b): return false
	if s.time >= b.task.end:
		b.alive = false; s.ev("poof", {"at": b.pos})
		if not s.units.any(func(u): return u.alive and risen(u)): s.note(["The dead have gone back to bed. One of them has taken a hat.", "The dead have gone back to bed. They left the gate open.", "That is the dead put away until next time. They said to say hello."][s.day() % 3], "good")
		return true
	if s.of("church").any(func(c): return c.mid().distance_to(b.pos) < 6): s._hurt(b, dt * 4.0, null)
	if not b.alive: return true
	if b.think <= 0:
		b.think = 0.6; var reach := 8.0; b.foe = -1
		for u in s.units:
			if not u.alive or u.kind != "folk" or u.inside >= 0 or u.job == "" and u.hp < u.top() * 0.35: continue      # they are not monsters
			var d: float = u.pos.distance_to(b.pos); if d < reach: reach = d; b.foe = u.id
	var t := s.unit(b.foe)
	if t and t.alive and t.inside < 0: s._attack(b, t, dt); return true
	var h: Site = s.site(b.task.get("b", -1))
	if h == null: h = s._nearest_hut(b); if h: b.task["b"] = h.id
	if h == null or not s._beside(b, h, dt): return true
	b.anim = "hit" if fmod(s.time + b.id, 4.0) < 1.2 else "idle"; b.face = (h.mid() - b.pos).normalized(); b.wait += dt
	if b.wait > 5.0:      # knock, knock
		b.wait = -12.0
		for u in s.grown():
			if u.inside == h.id and u.job == "" and not u.name in D.DAUGHTERS and u.hp > 35:
				u.inside = -1; u.pos = s._free_near(Vector2(h.door()) + Vector2(0.5, 0.5)); s._task(u, {"k": "fight", "u": b.id}, true); s.say(u, "risen", 1.0, true); break
	return true
