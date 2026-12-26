class_name Inn
## Beds for strangers. They turn up in the afternoon, complain, sleep, and pay in the morning. Mostly
static func beds(b: Site) -> int: return 2 + Long.k(b.style)
static func fee(b: Site) -> int: return 9 + 5 * Long.k(b.style)
static func who(s: Sim, b: Site) -> Array: return s.units.filter(func(u): return u.alive and u.kind == "guest" and u.task.get("inn", -1) == b.id)
static func tick(s: Sim) -> void:
	if s.frac() < 0.42 or s.frac() > 0.62: return
	for b in s.of("inn"):
		if absi(hash([b.id, int(s.time * 2.0)])) % 8 != 0: continue      # one at a time, not in a queue
		var busy: bool = Fair.eve(s); var want: int = beds(b) if busy else clampi(1 + absi(hash([b.id, s.day()])) % (beds(b) + 1), 0, beds(b))
		if who(s, b).size() >= want or Town.here(s).size() >= 9: continue
		var p := Town.road(s, 15.0)
		if p.x >= 0: var u := Town.stranger(s, "guest", p); u.task = {"b": b.id, "inn": b.id}
static func stay(s: Sim, u: U, b: Site, dt: float) -> void:
	u.wait += dt
	if not u.task.has("in"):
		u.doing = "Looking for a bed"
		if s._beside(u, b, dt): u.task["in"] = true; u.inside = b.id; u.wait = 0.0; u.task["up"] = 0.03 + s.dice.randf() * 0.14; s.say(u, "lodger", 0.5 if s.era >= 0 else 0.0)
		elif u.wait > 60: _go(u)
		return
	u.inside = b.id; u.doing = "Asleep at the %s" % Long.title("inn", b.style).to_lower()
	if s.frac() < 0.4 and not u.task.has("night"): u.task["night"] = true      # it is tomorrow
	if not u.task.has("night") or s.frac() < u.task.up: return
	u.inside = -1; var r := s.dice.randf(); var name_: String = u.name
	if r < 0.10:
		s.note("%s left by the window and did not pay. The window is still open." % name_, "bad", b.mid())
	else:
		var n := fee(b) + s.dice.randi() % 5; s._pay(n, u.pos); b.raw += n; s.count("lodgers", 1); s.say(u, "lodger", 0.6 if s.era >= 0 else 0.0)
		if r > 0.88 and s.empty_hut() and not s.crowded():
			var f := s._folk(u.girl, u.pos); f.pos = u.pos; f.age = s.dice.randf_range(19, 32); f.mum = -200 - f.id; u.alive = false
			s.note("%s came for one night and has asked about the empty house." % f.name, "good", f.pos); s.ev("hearts", {"at": f.pos}); return
	if Fair.today(s): u.task = {"fair": true, "n": 0.0}; u.wait = 0.0; u.goal = Vector2i(-1, -1)
	else: _go(u)
static func _go(u: U) -> void: u.task = {}; u.wait = 0.0; u.inside = -1; u.goal = Vector2i(-1, -1)
static func about(s: Sim, b: Site) -> String:
	var l := who(s, b); var in_ := l.filter(func(u): return u.task.has("in")).map(func(u): return u.name)
	return "%d of %d beds taken%s. %d gold a night each. Taken %d gold so far." % [in_.size(), beds(b), " by " + " and ".join(in_) if in_.size() in [1, 2] else "", fee(b), int(b.raw)]
