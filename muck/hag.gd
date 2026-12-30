class_name Hag
## The hedge witch. She walks in, stands by the hens and makes an offer. It always works. That is the trouble with it
## s.hag: when she is next due, and who she is while she is here. s.hex: what is going on because somebody said yes
const NAMES := [["Nanny Mildew", "She is not from round here. Nor is her cat.", true], ["Old Bridie", "She says she is thirty. She has said so for years.", true], ["Mother Nettle", "Do not shake her hand.", true], ["Aunt Hemlock", "Her soup won a prize. The judge is a newt.", true]]
const DEALS := {
	"eggs": ["Twice the eggs", "Every hen lays double until sundown tomorrow, and goes for any wolf it sees.", "The hens get hungry. They break into the larders and help themselves, unless somebody stands in the door or there is nothing in there but eggs."],
	"crop": ["Ripe by teatime", "Every field that has been sown is ready to cut, now.", "It wakes things up under the ground. The dead will call round tonight. A priest, a few soldiers or an early night would do it."]}
static func her(s: Sim) -> U: return s.unit(s.hag.get("id", -1))
static func on(s: Sim, k: String) -> bool: return s.hex.get("k", "") == k and s.time < s.hex.get("until", 0.0)
static func waiting(s: Sim) -> bool: return s.hag.get("st", "") == "wait"
static func tick(s: Sim) -> void:
	if s.hex.size(): _hexed(s)
	if s.quest.size() and not s.free: return      # she has a page of her own
	if not s.long and (s.mission < 2 or s.free == false and s.m().get("ever", false)): return
	if not s.hag.has("t"): s.hag = {"t": s.time + D.DAY * (2.2 if s.long else 1.6), "n": 0, "yes": 0}
	var w := her(s)
	if w == null:
		if s.hag.has("id"): s.hag.erase("id"); s.hag["st"] = ""
		if s.time < s.hag.t or s.hex.size() or s.frac() > 0.45 or s.of("coop").is_empty(): return
		var p := Town.road(s, 15.0); if p.x < 0: s.hag.t = s.time + 20.0; return
		w = Town.stranger(s, "witch", p); s.hag["id"] = w.id; s.hag["st"] = "come"; s.hag["ask"] = "crop" if s.hag.n % 2 == 1 and s.season() < 3 and _sown(s) > 7 else "eggs"; s.hag.n += 1
	elif waiting(s):
		if s.time > s.hag.until: leave(s, "%s has given up waiting. She has taken a hen." % w.name); var c := s.of("coop"); if c.size(): c[0].stock = maxi(0, c[0].stock - 2)
static func _sown(s: Sim) -> int:
	var n := 0
	for f in s.of("field"): for c in f.crop: if c >= 0 and c < 1.0: n += 1
	return n
static func walk(s: Sim, u: U, dt: float) -> void:
	if u.home >= 0: Town.potter(s, u, dt, "Stirring something"); return      # one that lives here
	if s.hag.get("id", -1) != u.id: u.alive = false; return
	match s.hag.st:
		"come":
			var c := s.of("coop"); if c.is_empty(): leave(s); return
			u.doing = "On her way to look at your hens"; u.wait += dt
			if s._beside(u, c[0], dt, 0.8) or u.wait > 60: s.hag.st = "wait"; s.hag["until"] = s.time + D.DAY * 0.9; u.wait = 0; s.ev("hag", {"at": u.pos}); s.note("%s is at the hen house with an offer. Go and see what it is." % u.name, "coin", u.pos)
		"wait":
			u.doing = "Waiting by the hens. She has an offer"; u.anim = "wave" if fposmod(s.time, 6.0) < 1.6 else "idle"; u.face = Vector2(0.3, 1).normalized()
		_:
			u.doing = "Leaving"; u.wait += dt
			if s._walk(u, Vector2i(u.hold), dt, 1.0) or u.wait > 40: u.alive = false
static func leave(s: Sim, why := "") -> void:
	var u := her(s); if u == null: return
	s.hag.st = "go"; s.hag.t = s.time + D.DAY * ((4.0 if Dream.is_(s, "refuge") else 7.0) + s.dice.randf_range(0, 2)); u.wait = 0; u.goal = Vector2i(-1, -1); var p := Town.road(s, 15.0); u.hold = p if p.x >= 0 else u.pos
	if why != "": s.note(why, "", u.pos)
static func answer(s: Sim, yes: bool) -> void:
	var u := her(s); if u == null or not waiting(s): return
	if not yes:
		for v in s.folk(): v.mood = minf(100, v.mood + (14 if Bent.has(v, "wary") else 3))
		leave(s, "\"Suit yourself,\" says %s. The hens look relieved." % u.name); return
	s.hag.yes += 1; s.ev("spell", {"s": "bless", "from": u.pos, "at": u.pos}); s.count("spells", 1); cast(s, s.hag.ask); leave(s)
## Also what the ones who live here do of a morning
static func cast(s: Sim, k: String) -> void:
	if k == "eggs":
		s.hex = {"k": "eggs", "until": (s.day() + 1 + D.NIGHT) * D.DAY, "bite": s.time + 7.0, "at": -1, "ate": 0, "laid": 0, "wolf": false}
		for c in s.of("coop"): c.raw += 6; s.ev("glam", {"at": Vector2(c.door()) + Vector2(0.5, 0.5)})
		s.note("Every hen in the village has just sat up straight.", "good", s.of("coop")[0].mid() if s.of("coop").size() else s.start)
	else:
		for f in s.of("field"):
			for i in f.crop.size(): if f.crop[i] >= 0: f.crop[i] = 1.0
			s.ev("glam", {"at": f.mid()})
		s.hex = {"k": "crop", "until": (s.day() + 1.2) * D.DAY, "up": false}; s.note("All the wheat is ripe. Under it, something has turned over.", "good", s.of("field")[0].mid() if s.of("field").size() else s.start)
static func _hexed(s: Sim) -> void:
	var h := s.hex
	if s.time >= h.until:
		if h.k == "eggs": s.note("The hens have come round. %s" % ("%d meals of yours went the other way." % h.ate if h.ate > 0 else "They never got into a single larder. That was well played."), "good" if h.ate == 0 else "")
		s.hex = {}; return
	if h.k == "crop":
		if s.night() and not h.up:
			h.up = true; var yard := s.of("cemetery"); var n := 1 if yard.size() else 2 + s.folk().size() / 18
			for i in n: s._spawn("zombie", s._free_near(yard[0].mid() + Vector2(0, 3) if yard.size() else s.start + Vector2.from_angle(s.dice.randf() * TAU) * 13.0))
			s.ev("groan"); s.note("Here they come. %s" % ("The cemetery wall held most of them." if yard.size() else "%d of them, and they would like the wheat back." % n), "bad")
		return
	var pens := s.of("coop"); if pens.is_empty(): s.hex = {}; return
	for b in s.units:
		if b.alive and b.kind in ["wolf", "zombie"] and pens.any(func(c): return c.mid().distance_to(b.pos) < 5.5):
			s._hurt(b, 7.0, null); s.ev("cluck", {"at": b.pos})
			if not h.wolf: h.wolf = true; s.note("The hens have gone for a %s. It did not see that coming." % ("wolf" if b.kind == "wolf" else "dead man"), "good", b.pos)
	if s.time < h.bite or s.night(): h.at = -1 if s.night() else h.at; return
	h.bite = s.time + maxf(4.0, 11.0 - pens.size()); h.at = -1; var shut := 0
	for b in larders(s):
		if kept(s, b): shut += 1; continue
		b.stock -= 1; h.ate += 1; h.at = b.id; s.ev("cluck", {"at": b.mid()}); s.ev("float", {"at": Vector2(b.door()) + Vector2(0.5, 0.5), "text": "-1 meal"})
		if h.ate == 1: s.note("The hens are in the %s. Send somebody to stand in the door." % Long.title(b.type, b.style).to_lower(), "bad", b.mid())
		return
static func larders(s: Sim) -> Array:
	var a := s.sites.filter(func(b): return b.done and b.stock > 0 and not b.type in ["coop", "hut"]); a.sort_custom(func(p, q): return p.stock > q.stock); return a
static func kept(s: Sim, b: Site) -> bool: return s.units.any(func(u): return u.alive and u.task.get("k", "") == "shoo" and u.task.b == b.id and u.task.has("in"))
