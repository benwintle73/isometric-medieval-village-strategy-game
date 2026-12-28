class_name Ward
## People fall ill. The doctor asks what is wrong, tells them, and puts it right. What each of them has is in U.ill
const NAME := {"flu": "the flu", "rash": "a nasty rash", "leg": "a broken leg", "belly": "appendicitis", "itch": "an itch nobody will discuss"}
const NEWS := {"flu": "%s has the flu and is sharing it.", "rash": "%s has come out in a rash. It has edges.", "leg": "%s has broken a leg. It bends in a new place.", "belly": "%s has appendicitis and is very loud about it.", "itch": "%s has an itch and will not say where."}
const LAST := 110.0      # how long it takes to go by itself

static func fall(s: Sim, u: U, k: String, quiet := false) -> void:
	if u.ill != "" or not u.alive or k == "itch" and not may_itch(u): return
	u.ill = k; u.ill_t = 0.0
	if not quiet: s.note(NEWS[k] % u.name + (" A hospital would help." if s.of("hospital").is_empty() else ""), "bad", u.pos)
static func may_itch(u: U) -> bool: return u.grown() and not u.name in D.KIN and not Sim.spoken_for(u)
static func ill(s: Sim) -> Array: return s.units.filter(func(u): return u.kind == "folk" and u.alive and u.ill != "")

## About once a second
static func tick(s: Sim, dt: float) -> void:
	s.pox -= dt
	for u in ill(s):
		u.ill_t += dt
		if u.ill_t > LAST * (1.0 if s.of("hospital").is_empty() else 2.0) and u.task.get("k", "") != "ward": cure(s, u); continue
		if u.ill == "flu" and s.dice.randf() < 0.004:
			for v in s.folk(): if v != u and v.ill == "" and s.time > v.well and not Bent.has(v, "iron") and v.pos.distance_to(u.pos) < 1.5: fall(s, v, "flu", true); break
	if s.pox > 0: return
	var all := s.folk(); var open := s.of("hospital").size() > 0
	s.pox = clampf(1500.0 / maxf(1, all.size()), 28.0, 100.0) * (1.0 if open else 1.6) * s.dice.randf_range(0.7, 1.3)
	if not open and not s.long or all.size() < (5 if open else 11) or ill(s).size() >= 1 + all.size() / 10: return
	var u: U = all[s.dice.randi() % all.size()]
	if s.time < u.well or Bent.has(u, "iron") or u.order or u.job == "soldier" and not open or Wed.BUSY.has(u.task.get("k", "")): s.pox = 5.0; return
	var k: String = ["flu", "rash", "leg", "belly", "itch", "flu", "rash"][s.dice.randi() % 7]
	if u.task.get("k", "") in ["chop", "build"] and s.dice.randf() < 0.6: k = "leg"
	if k == "itch" and not may_itch(u): k = "rash"
	fall(s, u, k)
	if k == "itch" and u.mate >= 0: var m := s.unit(u.mate); if m: fall(s, m, "itch", true)      # that will take some explaining
static func cure(s: Sim, u: U) -> void: u.ill = ""; u.ill_t = 0.0; u.well = s.time + 260.0
static func poorly(u: U) -> bool: return u.ill != "" or u.hp < u.top() * 0.5
static func doctor(s: Sim, h: int) -> U:
	for u in s.units: if u.kind == "doctor" and u.alive and u.home == h: return u
	return null
static func queue(s: Sim, h: int) -> Array: return s.units.filter(func(u): return u.kind == "folk" and u.alive and u.task.get("k", "") == "ward" and u.task.b == h)
static func where(s: Sim, h: Site, i: int) -> Vector2:
	var d := h.front(0, -0.05)
	if i == 0: return d + Site.spun(Vector2(0.30, 0.10), h.turn)
	for q in [Vector2(1.4, 0.1), Vector2(2.2, 0.1), Vector2(1.6, 0.9), Vector2(2.4, 0.9), Vector2(-1.6, 0.9), Vector2(0.4, 1.4)].slice(i - 1): var p := d + Site.spun(q, h.turn); if s.open(Vector2i(p.floor())): return p
	return d + Site.spun(Vector2(0.3, 0.6), h.turn)

## The patient: wait your turn, say what is wrong, be told, go in, come out better
static func visit(s: Sim, u: U, dt: float) -> void:
	var t := u.task; var h := s.site(t.b); var doc := doctor(s, t.b) if h else null; t["n"] = t.get("n", 0.0) + dt
	if doc == null or (not poorly(u) and t.get("p", 0) == 0) or t.n > 150: s._task(u, {}); u.inside = -1; return
	match int(t.get("p", 0)):
		0:
			var q := queue(s, h.id); q.sort_custom(func(a, b): return a.task.get("n", 0.0) > b.task.get("n", 0.0) if a.task.get("p", 0) == b.task.get("p", 0) else a.task.get("p", 0) > b.task.get("p", 0))
			var i := q.filter(func(v): return v.task.get("p", 0) < 2).find(u); u.doing = "Off to the doctor" if i == 0 else "Waiting for the doctor"
			if Wed.to(s, u, where(s, h, i), dt): u.face = Vector2(-0.6, 0.8); u.anim = "idle"; if i == 0 and doc.pos.distance_to(u.pos) < 1.4: t["p"] = 1; u.wait = 0; t["i"] = 0
		1:
			u.doing = "Telling the doctor all about it"; u.wait += dt; u.anim = "idle"; u.face = (doc.pos - u.pos).normalized() if doc.pos.distance_to(u.pos) > 0.05 else u.face
			var hurt := u.ill == ""
			if t.i == 0 and u.wait > 0.5:
				t.i = 1
				if hurt: u.wait = 4.4
			elif t.i == 1 and u.wait > 0.6:
				t.i = 2
				if not hurt: s.say(u, "sick_" + u.ill, 1.0, true)
			elif t.i == 2 and u.wait > 5.0: t.i = 3; s.say(doc, "doc_" + (u.ill if not hurt else "hurt"), 1.0, true)
			elif t.i == 3 and u.wait > 9.6: t["p"] = 2; u.wait = 0; t["said"] = false; u.inside = h.id
		2:
			u.doing = "In a hospital bed"; u.inside = h.id; u.anim = "sleep"; u.wait += dt
			if not t.said and u.wait > 2.5: t.said = true; s.say(u, "ward", 0.7)
			if u.wait > 9.0:
				u.inside = -1; if s.open(h.door()): u.pos = Vector2(h.door()) + Vector2(0.5, 0.5)
				var was: String = u.ill; cure(s, u); u.hp = u.top(); u.mood = minf(100, u.mood + 15); s._pay(3 + s.price + maxi(0, h.style), u.pos); s.ev("glam", {"at": u.pos})
				s.ev("float", {"at": u.pos, "text": "Better"}); s.count("healed", 1); s._task(u, {})
				if was == "leg": s.note("%s is up and about again, on two legs." % u.name, "good", h.mid())

## The doctor sees whoever is first, and in between looks for somebody to be worried about
static func rounds(s: Sim, d: U, dt: float) -> void:
	var h := s.site(d.home)
	if h == null: return
	var q := queue(s, h.id).filter(func(u): return u.task.get("p", 0) < 2)
	if q.size():
		d.hold = Vector2(-1, -1); d.wait = 0; d.doing = "Seeing patients"
		if Wed.to(s, d, h.front(-0.42, -0.05), dt):
			var p := q.filter(func(u): return u.task.get("p", 0) == 1); d.face = (p[0].pos - d.pos).normalized() if p.size() and p[0].pos.distance_to(d.pos) > 0.05 else Site.spun(Vector2(0.4, 0.9), h.turn)
			d.anim = "idle" if p.is_empty() else ("examine" if p[0].wait < 4.8 else "tut")
		return
	d.doing = "Sharpening something"; d.wait -= dt
	if d.wait > 0: d.anim = "read"; return
	if d.hold.x < 0: var t := s._spot(h.front(0, 0.5), 2.5); d.hold = t if t.x >= 0 else Vector2(h.door())
	if s._walk(d, Vector2i(d.hold), dt, 0.6): d.hold = Vector2(-1, -1); d.goal = Vector2i(-1, -1); d.wait = s.dice.randf_range(6, 14); d.face = Vector2(0, 1)
