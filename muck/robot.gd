class_name Robo
## From 2050 there are robots about. They build, they mend and they bring people a cup of tea, one for every twenty people and never more than six.
## They take bread that is there, never bread that is not. Now and then one goes round and round until it feels better
const NAMES := [["Toastie", "It was built to make toast. It has been promoted, and it misses the toast."], ["Kevin 9", "Nobody talks about Kevin 8."], ["Dusty", "It was a vacuum cleaner. It has seen under all your beds."],
	["Clank", "It says it is fine. It makes that noise when it is fine."], ["Brenda 3000", "She was top of the range. She will tell you which range."], ["Beep", "It says one word, but it means a lot by it."]]
const SAYS := ["Beep.", "Recalculating.", "Have you tried turning it off?", "Tea?", "I am not a toaster.", "Low battery. Joking.", "Left. No. Left.", "Error. Biscuit not found.", "I dreamt of sheep.", "Please rate your cup of tea."]
const DONE := ["Tea. Two sugars. One bolt.", "Eat this. It is food.", "You were at 4%.", "Drink up, human."]
static func want(s: Sim) -> int: return clampi(ceili(s.folk().size() / 20.0), 1, 6) if s.era >= 4 else 0
static func all(s: Sim) -> Array: return s.units.filter(func(u): return u.kind == "robot" and u.alive)
## They turn up one at a time, by the road, already a little lost
static func tick(s: Sim) -> void:
	if s.era < 4 or s.time < s.robot_t: return
	s.robot_t = s.time + 6.0
	if all(s).size() >= want(s): return
	var p := Town.road(s, 9.0); if p.x < 0: p = s._free_near(s.start + Vector2(0, 3))
	var u := Town.stranger(s, "robot", p); u.wait = 1.0; u.task = {}
	s.note("%s has rolled in. %s" % [u.name, NAMES[u.look][1]], "good", p); s.ev("beep", {"at": p})
static func say(s: Sim, u: U, l: Array) -> void: s.ev("float", {"at": u.pos, "text": l[s.dice.randi() % l.size()]}); s.ev("beep", {"at": u.pos})
static func _on(s: Sim, me: U, k: String, id: int) -> int: return s.units.filter(func(v): return v != me and v.kind == "robot" and v.alive and v.task.get(k, -1) == id).size()
static func _shop(s: Sim, u: U) -> Site:
	var o := s.sites.filter(func(b): return b.done and b.stock > 3 and b.type in ["bakery", "granary", "coop"]); o.sort_custom(func(a, b): return a.mid().distance_to(u.pos) < b.mid().distance_to(u.pos)); return o[0] if o.size() else null
static func pick(s: Sim, u: U) -> void:
	u.wait = 1.5; u.goal = Vector2i(-1, -1)
	# somebody who is not going to make it to the well on their own
	var low: U = null; var least := 34.0
	for v in s.folk():
		if v.inside >= 0 or v.anim == "ride" or v.task.get("k", "") in ["eat", "drink", "wedding", "propose", "wooed"] or v.pos.distance_to(u.pos) > 30.0 or _on(s, u, "to", v.id): continue
		var n := minf(v.water, v.food if v.food < v.water and _shop(s, u) else 100.0)
		if n < least: least = n; low = v
	if low:
		if low.food < low.water: u.task = {"do": "fetch", "b": _shop(s, u).id, "to": low.id}
		else: u.task = {"do": "take", "to": low.id, "what": "water"}
		return
	var best: Site = null; var far := 1e9
	for b in s.sites:
		var hurt: bool = b.done and b.type != "field" and b.type != "folly" and b.hp < D.B[b.type].hp - 1
		if b.done and not hurt or not b.done and not b.begun or b.type in D.FLAT or _on(s, u, "b", b.id) >= 2: continue
		var d: float = b.mid().distance_to(u.pos) + (12.0 if hurt else 0.0)
		if d < far: far = d; best = b
	if best: u.task = {"do": "fix", "b": best.id}; return
	if s.dice.randf() < 0.22: u.task = {"do": "spin", "t": 0.0}; say(s, u, SAYS)
	else: u.hold = s._free_near(s.start + Vector2.from_angle(s.dice.randf() * TAU) * s.dice.randf_range(2.0, 9.0)); u.task = {"do": "roam", "t": 0.0}
static func live(s: Sim, u: U, dt: float) -> void:
	u.inside = -1; var t := u.task; u.anim = "idle"
	match t.get("do", ""):
		"": 
			u.doing = "Thinking. You can hear it"; u.wait -= dt
			if u.wait <= 0: pick(s, u)
		"spin":
			u.doing = "Going round and round"; t.t += dt; u.face = u.face.rotated(dt * 5.0)
			if t.t > 3.6: _stop(u)
		"roam":
			u.doing = "Looking for something to tidy"; t.t += dt
			if s._walk(u, Vector2i(u.hold), dt, 0.7) or t.t > 25.0: _stop(u); u.wait = s.dice.randf_range(1.0, 4.0)
		"fix":
			var b := s.site(t.b)
			if b == null or b.done and b.hp >= D.B[b.type].hp: _stop(u); return
			u.doing = "Mending" if b.done else "Building. It has read the manual"
			if _near(s, u, b, dt, t):
				u.face = (b.mid() - u.pos).normalized(); u.anim = "hammer"
				if b.done: b.hp = minf(D.B[b.type].hp, b.hp + dt * 7.0)
				else:
					b.work += dt * 0.9
					if b.work >= D.B[b.type].work: s._finish(b)
		"fetch":
			var b := s.site(t.b)
			if b == null or b.stock <= 0 or s.unit(t.to) == null: _stop(u); return
			u.doing = "Fetching a bite to eat"
			if _near(s, u, b, dt, t): b.stock -= 1; s.ate += 1; u.task = {"do": "take", "to": t.to, "what": "food", "n": 52.0 if b.type == "coop" else 62.0}; u.goal = Vector2i(-1, -1)
		"take":
			var v := s.unit(t.to); t["t"] = t.get("t", 0.0) + dt
			if v == null or not v.alive or v.inside >= 0 or t.t > 30.0: _stop(u); return
			u.doing = "Taking %s something" % v.name; u.anim = "serve"
			if v.pos.distance_to(u.pos) < 1.0:
				if t.what == "water": v.water = 100.0
				else: v.food = minf(100.0, v.food + t.n)
				v.mood = minf(100.0, v.mood + 4.0); say(s, u, DONE); s.count("tea", 1); _stop(u); u.wait = 2.0
			else: s._walk(u, Vector2i(v.pos), dt, 1.35, 0.8); u.anim = "serve"
		_: _stop(u)
static func _near(s: Sim, u: U, b: Site, dt: float, t: Dictionary) -> bool:
	if s._beside(u, b, dt): return true
	t["w"] = t.get("w", 0.0) + dt
	if t.w > 40.0: _stop(u)      # it cannot get there, and has stopped trying
	return false
static func _stop(u: U) -> void: u.task = {}; u.wait = 1.0; u.goal = Vector2i(-1, -1); u.path = []
