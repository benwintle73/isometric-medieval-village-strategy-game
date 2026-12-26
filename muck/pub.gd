class_name Pub
## A drink, and what comes of it. U.merry is how many seconds of it are left
static func may(u: U) -> bool: return u.grown() and not u.name in D.DAUGHTERS
static func drink(s: Sim, u: U, dt: float) -> void:
	u.doing = "Having a drink"; u.anim = "drink"; u.face = Vector2(0, 1); u.water = minf(100, u.water + dt * 6.0)
static func out(s: Sim, u: U) -> void:
	u.merry = s.dice.randf_range(34, 60); u.water = 100.0; u.out = s.time + 260.0; s.ev("merry", {"at": u.pos}); s._task(u, {"k": "merry", "n": 0.0})
## Wandering about being nice to people, being nice to cows, and falling over. True if they are in no state for anything else
static func sway(s: Sim, u: U) -> bool:
	if u.merry <= 0 or u.job != "" or s.night(): return false
	s._task(u, {"k": "merry", "n": 0.0}); return true
static func work(s: Sim, u: U, dt: float) -> void:
	var t := u.task; t.n += dt
	if u.merry <= 0 or t.n > 26.0 or s._near_beast(u.pos, 5.0): s._task(u, {}); return
	u.doing = "Merry. Do not give them an axe"
	if not t.has("do"):
		t["do"] = ["cow", "sing", "flop", "stroll", "stroll", "sing"][s.dice.randi() % 6]; t["w"] = 0.0
		var pal: U = null
		if t.do == "cow": for c in s.cows(): if c.inside < 0 and c.pos.distance_to(u.pos) < 14 and s._reach(u.pos, c.pos) and (pal == null or c.pos.distance_to(u.pos) < pal.pos.distance_to(u.pos)): pal = c
		t["at"] = Vector2i(s._free_near(pal.pos + Vector2(0.9, 0.3))) if pal else Vector2i(s._free_near(u.pos + Vector2(s.dice.randf_range(-4, 4), s.dice.randf_range(-4, 4)))); if pal: t["pal"] = pal.id
	if t.w <= 0 and not s._walk(u, t.at, dt, 0.62): return
	if t.w == 0: u.path = []; s.say(u, "tipsy", 0.85); s.ev("hic", {"at": u.pos})
	t.w += dt; var c := s.unit(t.get("pal", -1))
	if c and c.alive: u.face = (c.pos - u.pos).normalized(); u.anim = "pet"; u.doing = "Telling %s everything" % c.name
	else: match t.do:
		"flop": u.anim = "sleep" if t.w < 4.0 else "idle"; u.doing = "Having a lie down in the road"
		"sing": u.anim = "sing"; u.doing = "Singing. That is what that is"
		_: u.anim = "sway"
	if t.w > 5.0: for k in ["do", "at", "pal"]: t.erase(k)
