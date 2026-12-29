class_name Town
## Strangers on the road: customers for the beauty studio and the market. And what the barber has heard
const NAMES := [["Mr Tack", "Here for the shops. Has brought a bag."], ["Mrs Frill", "Has come eleven miles for her hair.", true], ["A Man With a Goose", "The goose is not for sale. He has been asked."], ["Lady Bunt", "She is not a lady. It is her name.", true], ["Mr Crumb", "Only looking, thank you."], ["Miss Pinch", "Will want something off the price.", true], ["Young Barge", "He is lost. Do not tell him."], ["Mrs Ample", "She has heard good things, and some others.", true]]
## Somewhere r away that can be walked to
static func road(s: Sim, r: float) -> Vector2:
	for i in 40:
		var p := s.start + Vector2.from_angle(s.dice.randf() * TAU) * (r + s.dice.randf_range(-2, 3)); var t := Vector2i(p)
		if s.in_map(t) and s.open(t) and s.seen(t) and s.at(t) == null and s._by_foot(t): return Vector2(t) + Vector2(0.5, 0.5)
	return Vector2(-1, -1)
static func stranger(s: Sim, kind: String, p: Vector2) -> U:
	var u := U.new(); u.id = s.next; s.next += 1; u.kind = kind; var all: Array = D.CREW[kind][1]; u.look = s.dice.randi() % all.size()
	for i in all.size(): if s.units.any(func(v): return v.alive and v.kind == kind and v.look == u.look): u.look = (u.look + 1) % all.size()
	u.name = all[u.look][0]; u.girl = kind == "witch" or all[u.look].size() > 2; u.age = 66.0 if kind == "witch" else 34.0; u.hp = u.top(); u.pos = p; u.hold = p; s.units.append(u); s._byid[u.id] = u; return u
static func here(s: Sim) -> Array: return s.units.filter(func(u): return u.kind == "guest" and u.alive)
static func shops(s: Sim) -> Array: return s.sites.filter(func(b): return b.done and (b.type == "beauty" or b.type == "market" or Dream.is_(s, "market") and b.type in ["barber", "bakery", "fishing"]))
static func tick(s: Sim) -> void:
	Inn.tick(s); Fair.word(s); s.guest_t -= 0.5
	if s.guest_t > 0: return
	var all := shops(s); var m := s.of("market").size(); s.guest_t = 40.0 / (1.0 + 0.35 * all.size() + m)
	if all.is_empty() or s.night() or s.frac() > 0.66 or here(s).size() >= mini(9, 1 + all.size() + 2 * m): return
	var p := road(s, 16.0); if p.x < 0: return
	var b: Site = all[s.dice.randi() % all.size()]
	if m and s.dice.randf() < 0.5: b = s.of("market")[0]
	var u := stranger(s, "guest", p); u.task = {"b": b.id}; if b.type in ["beauty", "barber"]: u.girl = b.type == "beauty"
static func walk(s: Sim, u: U, dt: float) -> void:
	if u.task.has("fair") or u.task.has("inn"):
		if s._near_beast(u.pos, 5.0) and u.inside < 0: Inn._go(u)
		elif u.task.has("fair"): Fair.guest(s, u, dt)
		elif s.site(u.task.inn) == null or not s.site(u.task.inn).done: Inn._go(u)
		else: Inn.stay(s, u, s.site(u.task.inn), dt)
		return
	var b := s.site(u.task.get("b", -1)); u.wait += dt
	if s._near_beast(u.pos, 5.0): b = null
	if b == null or s.night() and not u.task.has("in"):
		u.inside = -1; u.doing = "Going home"
		if u.task.has("b"): u.task = {}; u.wait = 0; u.goal = Vector2i(-1, -1)
		if s._walk(u, Vector2i(u.hold), dt) or u.wait > 45: u.alive = false
		return
	var what := Long.title(b.type, b.style).to_lower(); u.doing = "Off to the %s" % what
	if not u.task.has("in"):
		if s._beside(u, b, dt): u.task["in"] = true; u.wait = 0
		elif u.wait > 60: u.task = {}; u.wait = 0
		return
	u.anim = "idle"; u.doing = "Spending money"
	if b.type == "market": u.face = Vector2(0, -1); u.anim = "pick" if fposmod(s.time + u.id, 3.0) < 1.2 else "idle"
	else: u.inside = b.id
	if u.wait < 7.0: return
	var n := (8 if b.type == "beauty" else 5) + 4 * Long.k(b.style) + s.dice.randi() % 4 + (2 * Dream.step(s) if Dream.is_(s, "market") else 0)
	u.inside = -1; s._pay(n, u.pos); s.count("guests", 1); if b.type in ["beauty", "barber"]: s.ev("glam", {"at": u.pos})
	if b.type == "beauty" and s.dice.randf() < 0.14 and s.empty_hut() and not s.crowded():      # likes it here
		var f := s._folk(u.girl, u.pos); f.pos = u.pos; f.age = s.dice.randf_range(19, 30); f.mum = -200 - f.id; u.alive = false
		s.note("%s came for the hair and is staying for the village. They will need a hut." % f.name, "good", f.pos); s.ev("hearts", {"at": f.pos}); return
	u.task = {}; u.wait = 0; u.goal = Vector2i(-1, -1)
## A resident pottering about by their own front door
static func potter(s: Sim, u: U, dt: float, what: String) -> void:
	var b := s.site(u.home); if b == null: u.alive = false; return
	u.wait -= dt; u.doing = what
	if s.night(): u.inside = b.id if s._beside(u, b, dt) else -1; return
	u.inside = -1
	if u.hold.x < 0 or u.wait <= 0: u.wait = s.dice.randf_range(8, 16); u.hold = s._free_near(b.front(s.dice.randf_range(-2.5, 2.5), s.dice.randf_range(0, 1.5))); u.goal = Vector2i(-1, -1)
	if s._walk(u, Vector2i(u.hold), dt, 0.7): u.anim = "pick" if fposmod(s.time + u.id, 5.0) < 1.8 else "idle"

## Said over the scissors, and always true. Something that is coming, or something that is out there
static func rumour(s: Sim, at: Vector2) -> void:
	if s.time < s.told: return
	var a: Array = []
	if s.m().has("raid") and s.raid_n % 4 != 3 and s.raid_t < 300.0 and s.raid_t > 8.0: var h := int(ceil(s.raid_t / D.DAY)); a.append(["wolves", "Something with teeth %s. The barber had it from a man with one ear." % ("is due today" if h <= 1 else "is due inside %d days" % h), s.den])
	if s.hag.has("t") and Hag.her(s) == null and s.hag.t > s.time and s.hag.t - s.time < 240: a.append(["witch", "A hedge witch is on the road. She will be at the hen house in %d day%s, and it is about the %s." % [ceili((s.hag.t - s.time) / D.DAY), "" if s.hag.t - s.time <= D.DAY else "s", "wheat" if s.hag.n % 2 == 1 else "eggs"], Vector2(-1, -1)])
	for i in s.items: if not s.seen(Vector2i(i.pos)) and i.t != "trap": a.append(["item%d" % i.id, "Somebody has seen a %s out there. The barber has marked it on your map." % i.t, i.pos]); break
	for u in s.units: if u.alive and u.kind in ["nest", "crypt", "giant", "camp"] and not s.seen(Vector2i(u.pos)): a.append(["u%d" % u.id, "There is a %s out that way. The barber's cousin found it and will not talk about it." % {"nest": "wasp nest", "crypt": "crypt with a loose lid", "giant": "giant", "camp": "camp full of people from up the road"}[u.kind], u.pos]); break
	if s.long and s.era < Long.AGES.size() - 1 and Long.age(s.era + 1).from - s.year() < 25: a.append(["age%d" % s.era, "They are building differently in the next valley. It will reach you around %s." % Almanac.when(Long.age(s.era + 1).from / D.AGE), Vector2(-1, -1)])
	a = a.filter(func(q): return not q[0] in s.heard_)
	if a.is_empty(): return
	var q: Array = a[s.dice.randi() % a.size()]; s.told = s.time + 45.0; s.heard_.append(q[0]); s.word = q[1]
	if s.heard_.size() > 3: s.heard_.pop_front()
	if q[0].begins_with("item") or q[0].begins_with("u"): s._reveal(q[2], 4)
	s.note(q[1], "coin", q[2] if q[2].x >= 0 else at)
