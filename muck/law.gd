class_name Law
## Thieves off the road, a constable with bad knees, and somewhere to put one when he catches the other. Only in the endless village
const COPS := [["Constable Stout", "He runs like a wardrobe. He always gets there."], ["Constable Birch", "She has a whistle and she is not afraid to blow it.", true], ["Constable Plod", "He has never lost a prisoner. He has only ever had one."], ["Constable Nettle", "She once arrested a goose. It confessed.", true]]
const THIEVES := [["Fingers Malone", "He is only looking."], ["Light-Fingered Lil", "Count your spoons.", true], ["Slippery Sid", "He was never here."], ["Nick Knack", "It fell off a cart. He pushed the cart."], ["Mags the Magpie", "If it shines, she has it.", true], ["The Shadow", "Everybody can see him."], ["Swag Barry", "He brought his own sack."], ["Creeping Jenny", "Very quiet, apart from the bells.", true]]
const ROB := ["hut", "bakery", "market", "pub", "inn", "coop", "dairy", "fishing", "barber", "beauty", "granary", "smoke"]
const TERM := 1.3       # days
const STOCKS := 26.0    # seconds with your head through a board, first
const HOLE := Vector2(1.03, 0.44)      # where you stand for that, from the middle of the jail
static func rogues(s: Sim) -> Array: return s.units.filter(func(u): return u.alive and u.kind == "thief")
static func inside(s: Sim, b: Site) -> Array: return rogues(s).filter(func(u): return u.task.get("st", 0) == 4 and u.task.cell == b.id)
static func loot(u: U) -> bool: return u.carry > 0 or int(u.task.get("gold", 0)) > 0
static func tick(s: Sim) -> void:
	if not s.long: return
	if s.law.is_empty(): s.law = {"next": maxf(s.time + D.DAY * 1.5, D.DAY * 9.4), "n": 0, "caught": 0, "away": 0, "told": false}
	if s.time < s.law.next or s.folk().size() < 14 or rogues(s).any(func(u): return u.task.get("st", 0) < 4): return
	if s.war.get("on", false) or Fair.on(s) or s.frac() > 0.92: return
	var all := s.sites.filter(func(b): return b.done and b.fell == 0 and b.type in ROB and (b.stock > 2 or not b.type in ["coop", "bakery", "dairy", "fishing", "granary", "smoke"]))
	var p := Town.road(s, 16.0); if all.is_empty() or p.x < 0: return
	var u := Town.stranger(s, "thief", p); u.task = {"st": 0, "b": all[s.dice.randi() % all.size()].id}; u.wait = 0.0; s.law.n += 1
	s.law.next = s.time + D.DAY * s.dice.randf_range(1.9, 3.4)
static func _run(u: U) -> void: u.task.st = 2; u.wait = 0.0; u.goal = Vector2i(-1, -1)
static func thief(s: Sim, u: U, dt: float) -> void:
	var t := u.task; var b := s.site(t.get("b", -1)); u.wait += dt
	match int(t.get("st", 0)):
		0:      # just passing
			u.doing = "Just passing"
			if s._near_beast(u.pos, 5.0) or b == null or u.wait > 70: _run(u); return
			if s._beside(u, b, dt, 0.9): t.st = 1; u.wait = 0.0; s.say(u, "thief", 0.7 if s.era >= 0 else 0.0)
		1:
			if b == null: _run(u); return
			u.doing = "Looking after something for a friend"; u.anim = "pick"; u.face = (b.mid() - u.pos).normalized()
			if u.wait > 3.4: _take(s, u, b)
		2:
			u.doing = "Leaving in a hurry" if loot(u) else "Going home"
			if t.get("bit", 0.0) > s.time: u.anim = "wave"; u.doing = "Being held by the trousers"; return
			if loot(u) and not t.has("bit"):
				for d in s.pets("dog"):
					if d.calf <= 0 and d.pos.distance_to(u.pos) < 2.6 and s.dice.randf() < 0.6: t["bit"] = s.time + 3.5; s.ev("bark", {"at": d.pos}); s.note("%s has got hold of %s by the trousers." % [d.name, u.name], "good", u.pos); d.pos = d.pos.move_toward(u.pos, 1.2); return
				if not t.has("bit") and u.wait > 9.0: t["bit"] = 0.0
			if s._walk(u, Vector2i(u.hold), dt, 1.2 if loot(u) else 1.0) or u.wait > 60:
				u.alive = false
				if loot(u): s.law.away += 1; s.note("%s got clean away with %s.%s" % [u.name, _what(u), "" if s.of("jail").size() else " A jail would bring a constable."], "bad", u.pos)
		3:
			u.doing = "Coming quietly"; var c := s.unit(t.get("by", -1))
			if c == null or not c.alive or c.task.get("lead", -1) != u.id: _run(u)
			elif u.pos.distance_to(c.pos) > 0.95: s._walk(u, Vector2i(c.pos), dt, 1.05)
			else: u.anim = "idle"; u.path = []; u.goal = Vector2i(-1, -1)
		4: _cell(s, u, dt)
static func _what(u: U) -> String: return "%d meals" % u.carry if u.carry > 0 else "%d gold" % int(u.task.get("gold", 0))
static func _take(s: Sim, u: U, b: Site) -> void:
	if b.stock > 2: u.carry = mini(4, b.stock); b.stock -= u.carry
	else: u.task["gold"] = mini(maxi(0, s.gold), int(s.dice.randi_range(6, 12) * Long.DEAR[Long.k(s.era)])); s.gold -= u.task.gold
	_run(u)
	if not loot(u): s.note("%s broke into the %s, found nothing and left a tip." % [u.name, Long.title(b.type, b.style).to_lower()], "", b.mid()); return
	s.ev("float", {"at": b.mid(), "text": "-" + _what(u)}); s.ev("theft", {"at": b.mid(), "cop": s.units.any(func(v): return v.alive and v.kind == "police")})
	s.note("Stop, thief! %s has robbed the %s." % [u.name, Long.title(b.type, b.style).to_lower()], "bad", b.mid())
	for v in s.folk(): if v.inside < 0 and v.pos.distance_to(u.pos) < 6.0: s.ev("float", {"at": v.pos, "text": "Stop, thief!"}); break
static func let_go(s: Sim, u: U) -> void: u.inside = -1; u.pos = s._free_near(u.pos); u.path = []; _run(u)
static func _cell(s: Sim, u: U, dt: float) -> void:
	var t := u.task; var b := s.site(t.cell)
	if b == null: s.note("There is no jail any more, so %s has gone home." % u.name, "bad", u.pos); let_go(s, u); return
	if s.time > t.until:
		u.inside = -1; u.pos = s._free_near(b.front(0, 0.5)); u.path = []
		if s.dice.randf() < 0.3 and s.empty_hut() and not s.crowded():
			var f := s._folk(u.girl, u.pos); f.pos = u.pos; f.age = s.dice.randf_range(20, 34); f.mum = -200 - f.id; u.alive = false
			s.note("%s has done the time, gone straight and changed name to %s. They want a hut." % [u.name, f.name], "good", f.pos); s.ev("hearts", {"at": f.pos}); return
		var n := int(12 * Long.DEAR[Long.k(s.era)]); s.gold += n; s.ev("float", {"at": u.pos, "text": "+%d" % n}); s.note("%s is out, has paid a fine of %d gold and is very sorry. Again." % [u.name, n], "coin", u.pos); _run(u); return
	var out: bool = u.wait < STOCKS and not s.night() and River.rain(s) <= 0.0 and not inside(s, b).any(func(v): return v.id < u.id and v.inside < 0)
	if not out: u.inside = b.id; u.wait -= dt if u.wait < STOCKS else 0.0; u.doing = "Behind bars"; return      # not at night, nor in the rain. We are not animals
	u.inside = -1; u.pos = b.mid() + Site.spun(HOLE, b.turn); u.face = Vector2(b.out()); u.anim = "stocks"; u.path = []; u.doing = "Regretting it"
	if int(u.wait / 3.5) != int((u.wait - dt) / 3.5): s.ev("splat", {"at": u.pos, "n": int(u.wait / 3.5)}); if int(u.wait / 3.5) == 2: s.say(u, "thief", 0.8 if s.era >= 0 else 0.0)

## The constable: walks about looking at things, until there is something to run after
static func beat(s: Sim, u: U, dt: float) -> void:
	var home := s.site(u.home); if home == null: return
	u.inside = -1; var t := u.task
	if t.has("lead"):
		var v := s.unit(t.lead)
		if v == null or not v.alive or v.task.get("st", 0) != 3: u.task = {}; return
		u.wait += dt; u.doing = "Taking %s to the %s" % [v.name, Long.title("jail", home.style).to_lower()]
		if v.pos.distance_to(u.pos) > 2.6 and u.wait < 60: u.anim = "wave"; u.face = (v.pos - u.pos).normalized(); return
		if s._beside(u, home, dt, 0.85) or u.wait > 90:
			v.task = {"st": 4, "cell": home.id, "until": s.time + D.DAY * TERM}; v.wait = 0.0; v.path = []; v.goal = Vector2i(-1, -1); u.task = {}; u.wait = 0.0; u.hold = Vector2(-1, -1); s.ev("clang", {"at": home.mid()})
			s.note("%s is in the %s. Bring your own turnips." % [v.name, Long.title("jail", home.style).to_lower()], "good", home.mid())
		return
	var best: U = null; var near := 34.0
	for v in rogues(s):
		if not loot(v) or v.task.st != 2 and v.task.st != 1 or s.units.any(func(c): return c != u and c.kind == "police" and c.task.get("after", -1) == v.id and c.pos.distance_to(v.pos) < u.pos.distance_to(v.pos)): continue
		if v.pos.distance_to(u.pos) < near: near = v.pos.distance_to(u.pos); best = v
	if best:
		if t.get("after", -1) != best.id: u.task = {"after": best.id}; u.goal = Vector2i(-1, -1); s.say(u, "police", 1.0 if s.era >= 0 else 0.0, true); s.ev("whistle", {"at": u.pos})
		u.doing = "Chasing %s" % best.name
		if near > 0.95:
			if u.goal.x >= 0 and Vector2(u.goal).distance_to(best.pos) < 1.6 and not u.path.is_empty(): s._walk(u, u.goal, dt, 1.75)
			else: s._walk(u, Vector2i(best.pos), dt, 1.75)
			return
		_nab(s, u, best); return
	if t.has("after"): u.task = {}; u.hold = Vector2(-1, -1)
	u.wait -= dt; u.doing = "On the beat"
	if u.wait > 0: u.anim = "idle" if fposmod(s.time + u.id, 9.0) > 2.0 else "wave"; return
	if u.hold.x < 0:
		var o := s.sites.filter(func(b): return b.done and b.type in ROB); var c: Vector2 = o[s.dice.randi() % o.size()].front(0, 0.6) if o.size() else home.front(0, 1.0); u.hold = s._free_near(c); u.goal = Vector2i(-1, -1)
	if s._walk(u, Vector2i(u.hold), dt, 0.62): u.hold = Vector2(-1, -1); u.goal = Vector2i(-1, -1); u.wait = s.dice.randf_range(2.5, 7.0)
static func _nab(s: Sim, u: U, v: U) -> void:
	var b := s.site(v.task.get("b", -1)); var what := _what(v)
	if v.carry > 0:
		if b: b.stock += v.carry
	else: s.gold += int(v.task.gold)
	v.carry = 0; v.path = []; v.goal = Vector2i(-1, -1); v.task = {"st": 3, "by": u.id}; u.task = {"lead": v.id}; u.wait = 0.0; u.goal = Vector2i(-1, -1); u.path = []; s.law.caught += 1; s.count("nicked", 1)
	s.ev("nab", {"at": v.pos}); s.note("%s has caught %s, and the %s." % [u.name, v.name, what], "good", v.pos); s.say(u, "police", 0.6 if s.era >= 0 else 0.0)
	for w in s.folk(): if w.pos.distance_to(v.pos) < 7.0: w.mood = minf(100.0, w.mood + 4.0)
static func about(s: Sim, b: Site) -> String:
	var l := inside(s, b); var a := "Nobody in it. " if l.is_empty() else ("%s, out in %d day%s. " % [l[0].name, ceili((l[0].task.until - s.time) / D.DAY), "" if l[0].task.until - s.time <= D.DAY else "s"] if l.size() == 1 else "%d in one cell, and only one bucket. " % l.size())
	return a + "%d caught so far, %d got away." % [int(s.law.get("caught", 0)), int(s.law.get("away", 0))]
