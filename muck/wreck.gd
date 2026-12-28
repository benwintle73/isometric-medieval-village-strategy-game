class_name Wreck
## Pulling things down again. Mostly with hammers. Now and then somebody finds the gunpowder
const FUSE := 6.0
const FAR := 7.5
const SAFE := ["field", "pasture", "sty", "fold", "green", "flowers", "garden", "cemetery", "well"]      # nothing here worth the powder
const BANG := ["The %s has gone. So have %s's eyebrows.", "That was the %s. Bits of it are still landing. %s says it was an accident.", "The %s is now mostly in the next field. %s would like to do another.", "The %s has been pulled down, upwards. Nobody is hurt, and %s is very happy."]
static func time(b: Site) -> float: return clampf(D.B[b.type].work * 0.8, 3.0, 9.0)
static func pay(b: Site) -> int: return int(D.B[b.type].cost * 0.5)
static func order(s: Sim, b: Site) -> void:
	if not b.done: s.sell(b.id); return      # it was only pegs, or half a wall
	b.fell = 1; b.down = 0.0; b.fuse = 0.0
	if s.era >= 0 and not b.type in SAFE and not s.sites.any(func(o): return o != b and o.fell == 2) and s.dice.randf() < 0.3: b.fell = 2
static func leave(s: Sim, b: Site) -> void:
	if b.fuse > 0: return      # too late
	b.fell = 0; b.down = 0.0
	for u in s.units: if u.task.get("k", "") == "fell" and u.task.b == b.id: s._task(u, {})
static func hands(b: Site) -> int: return 1 if b.fell == 2 else 3
static func work(s: Sim, u: U, b: Site, dt: float, slow: float) -> void:
	var name_ := Long.title(b.type, b.style).to_lower()
	if b.fell == 0 or b.fuse > 0: s._task(u, {}); return
	u.doing = "Pulling down the %s" % name_ if b.fell == 1 else "Carrying a barrel, very carefully"
	if not s._beside(u, b, dt): return
	u.face = (b.mid() - u.pos).normalized() if u.pos.distance_to(b.mid()) > 0.1 else u.face
	if b.fell == 2:
		u.anim = "pick"; u.doing = "Lighting something"; u.wait += dt
		if u.wait > 2.4: light(s, u, b)
		return
	u.anim = "hammer"; var n := int(u.wait / 0.85); u.wait += dt * slow; b.down += dt * slow / time(b)
	if int(u.wait / 0.85) != n: s.ev("spade", {"at": u.pos + u.face * 0.7, "k": "down"}); s.say(u, "wreck", 0.07 if s.era >= 0 else 0.0)
	if b.down >= 1.0: s.note("The %s is down. +%d gold." % [name_, pay(b)], "coin", b.mid()); s.count("felled", 1); s.sell(b.id)
static func light(s: Sim, u: U, b: Site) -> void:
	b.fuse = FUSE; b.lit = u.id; s.note("%s has lit something under the %s. Run!" % [u.name, Long.title(b.type, b.style).to_lower()], "bad", b.mid()); s.ev("fuse", {"at": Vector2(b.door()) + Vector2(0.5, 0.5)})
	_clear(s, b); s.say(u, "boom", 1.0 if s.era >= 0 else 0.0, true)
## Out of it, and away from it, and that goes for whoever comes strolling up as well
static func _clear(s: Sim, b: Site) -> void:
	for v in s.units:
		if not v.alive: continue
		if v.inside == b.id: v.inside = -1; v.pos = s._free_near(Vector2(b.door()) + Vector2(0.5, 0.5)); v.path = []; v.goal = Vector2i(-1, -1)
		if v.kind == "folk" and v.inside < 0 and v.pos.distance_to(b.mid()) < FAR and not v.task.get("k", "") in ["wedding", "race", "cover"]: _run(s, v, b.mid())
		elif v.kind != "folk" and v.inside < 0 and not v.kind in D.BEASTS and v.pos.distance_to(b.mid()) < 4.0 and not s.leaving.has(v.id):
			var q := s._spot(b.mid() + (v.pos - b.mid()).normalized() * 6.0, 2.0); if q.x >= 0: s.leaving[v.id] = q + Vector2(0.5, 0.5); v.path = []; v.goal = Vector2i(-1, -1)
static func _run(s: Sim, u: U, c: Vector2) -> void:
	var a := (u.pos - c).angle() if u.pos.distance_to(c) > 0.1 else s.dice.randf() * TAU; var to := Vector2i(-1, -1)
	for i in 14:
		var q := Vector2i((c + Vector2.from_angle(a + (i + 1) / 2 * 0.42 * (1.0 if i % 2 else -1.0) + u.id % 5 * 0.06) * (8.0 + u.id % 3)).floor())
		if not s.open(q) or s.at(q) != null: continue
		var n: int = s._a.get_id_path(Vector2i(u.pos), q).size(); if n > 0 and n < 14: to = q; break      # not three times round the houses
	s._task(u, {"k": "cover", "to": to, "at": c, "n": 0.0})
## Off behind something, then back out to have a look
static func cover(s: Sim, u: U, dt: float) -> void:
	var t := u.task; t.n += dt; var bang := s.time - s.boom_t < 6.0
	if t.n > FUSE + 8.0 or bang and s.time - s.boom_t > 2.5 + u.id % 3: s._task(u, {}); return
	if bang:
		u.face = (t.at - u.pos).normalized(); u.anim = "cheer" if s.time - s.boom_t > 0.7 else "hit"; u.doing = "Having a look"; u.mood = minf(100.0, u.mood + dt * 3.0); u.path = []; return
	u.doing = "Running for cover"
	if t.to.x < 0 or s._walk(u, t.to, dt, 1.75): u.doing = "Behind something"; u.anim = "kneel"; u.face = (t.at - u.pos).normalized()
static func tick(s: Sim, dt: float) -> void:
	for b in s.sites:
		if b.fuse <= 0: continue
		if int(b.fuse / 0.16) != int((b.fuse - dt) / 0.16): s.ev("spark", {"at": Vector2(b.door()) + Vector2(0.5, 0.35)})
		if int(b.fuse / 0.5) != int((b.fuse - dt) / 0.5): _clear(s, b)
		b.fuse -= dt
		if b.fuse <= 0: _bang(s, b); return
static func _bang(s: Sim, b: Site) -> void:
	var c := b.mid(); var u := s.unit(b.lit); s.boom_t = s.time; s.count("booms", 1); s.count("felled", 1)
	var kind := Long.title(b.type, b.style).to_lower(); var n := pay(b)
	s.ev("boom", {"at": c, "big": maxf(b.w, b.h) * 0.5}); s.sell(b.id)
	s.note(BANG[s.dice.randi() % BANG.size()] % [kind, u.name if u else "Nobody"] + " +%d gold." % n, "coin", c)
	for v in s.folk(): if v.task.get("k", "") == "cover": s.say(v, "boom", 0.3)
	for v in s.units: if v.alive and v.kind in D.PETS + D.STOCK and v.pos.distance_to(c) < 9.0: v.hold = Vector2(-1, -1); v.goal = Vector2i(-1, -1)
