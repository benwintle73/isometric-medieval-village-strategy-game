class_name Maureen
## The King's favourite cow. She left him. She wears his second-best crown, keeps to her own rounds and will not be led.
## Everything about her that must be saved is in sim.star. A village from before she came has an empty one and never meets her.
const BITE := 3.0       # seconds she will follow before she wants another meal
const SULK := 90.0
const HAUNT := {"well": "Drinking from the well, loudly", "hut": "Looking in at the window", "coop": "Judging the hens", "tree": "Scratching on her tree"}

static func arrive(s: Sim) -> void:
	var c := s._spawn("cow", s.start); c.pos = s._spot(s.start + Vector2(-5, 3), 3.0); if c.pos.x < 0: c.pos = s.start + Vector2(0, 3)
	c.pos += Vector2(0.5, 0.5); c.name = "Maureen"; c.look = 100
	s.star = {"id": c.id, "state": "loose", "tries": 0, "i": 0, "eat": 0.0, "sulk": 0.0, "how": "", "answer": "", "ate": 0}
static func cow(s: Sim) -> U: return s.unit(s.star.id) if s.star.has("id") else null
static func is_her(s: Sim, c: U) -> bool: return c != null and s.star.get("id", -1) == c.id
static func unmet(s: Sim, c: U) -> bool: return is_her(s, c) and s.star.tries == 0 and s.star.state == "loose" and c.home < 0
static func loose(s: Sim) -> bool: var c := cow(s); return c != null and c.alive and c.home < 0
static func settled(s: Sim) -> bool: var c := cow(s); return s.star.is_empty() or s.star.answer != "" or c == null or not c.alive
static func dog(s: Sim) -> U: var d := s.pets("dog"); return d[0] if d.size() else null
## Meals it would take to walk her in from where she is now
static func price(s: Sim) -> int:
	var c := cow(s); var p := s.pasture_room()
	if c == null or p == null: return 0
	var n := s._a.get_id_path(Vector2i(c.pos), Vector2i(p.mid())).size()
	return 1 + ceili(n / (D.UNIT.folk.speed * 0.62) / BITE)

static func rounds(s: Sim) -> Array:
	var o := []
	for k in ["well", "hut", "coop"]: for b in s.of(k).slice(0, 1): if s.open(b.door()): o.append([k, b.door()])
	var t := s._next_res(cow(s), s.start, "wood", 12)
	if t.x >= 0: o.append(["tree", s._stand(s.start, t)])
	return o
static func say(s: Sim, tx: String) -> void: s.ev("float", {"at": cow(s).pos, "text": tx})

## Her own business, when nobody has a hold of her
static func live(s: Sim, c: U, dt: float) -> bool:
	var st := s.star; var room := s.pasture_room()
	st.sulk = maxf(0, st.sulk - dt); if st.sulk > 0: c.ready = 0.0
	elif st.answer == "keep" and st.how == "eggs": c.ready = minf(1.0, c.ready + dt / 34.0)      # she liked that. Twice the milk
	if c.home >= 0:      # the post comes again if nobody answered it, or the game was shut first
		if st.state == "in" and st.answer == "":
			st["nag"] = st.get("nag", 8.0) - dt
			if st.nag <= 0: st.nag = 8.0; s.ev("maureen", {"again": true})
		return false
	if st.state in ["in", "done"]: st.state = "loose"      # somebody has sold the fence
	if st.state == "eggs":
		var l := s.unit(c.lure)
		if l == null and not s.folk().any(func(u): return u.task.get("k", "") == "herd" and u.task.u == c.id): st.state = "loose"; return true
		if l:
			st.eat -= dt
			if st.eat <= 0:
				if not _meal(s): bolt(s, "Out of eggs. She has remembered an appointment."); return true
				st.eat = BITE * (1.7 if Bent.has(l, "herder") else 1.0); st.ate += 1; say(s, "-1 meal"); c.wait = 0.0
			return false      # follows like anybody else's cow, while it lasts
		c.anim = "graze"; c.doing = "Smells eggs"; return true
	if st.state == "dog":
		var d := dog(s)
		if room == null or d == null: st.state = "loose"; return true
		c.wait = 0; c.doing = "Running from %s" % d.name
		if st.get("via", -1) >= 0:
			var b := s.site(st.via)
			if b == null or s._walk(c, b.door(), dt, 2.0, 0.9):
				if b: s.ev("smash", {"at": Vector2(b.door()) + Vector2(0.5, 0.5)}); s.note("Straight through the hen house. %s." % (("%d eggs, all of them on the floor" % b.stock if b.stock > 1 else "One egg, and it is on the floor") if b.stock > 0 else "The hens would like a word"), "bad", b.mid()); b.stock = 0; b.raw = 0.0
				st.via = -1
		elif s._walk(c, Vector2i(room.mid()), dt, 2.0): fenced(s, c, room)
		return true
	if c.wait > 0: c.wait -= dt; c.anim = "graze"; return true
	var all := rounds(s)
	if all.is_empty(): return false
	var q: Array = all[int(st.i) % all.size()]; c.doing = "Off on her rounds"
	if s._walk(c, q[1], dt, 2.4 if st.get("run", false) else 0.55): c.doing = HAUNT[q[0]]; c.wait = 9.0; st.i += 1; st["run"] = false; c.goal = Vector2i(-1, -1)
	return true
static func _meal(s: Sim) -> bool:
	for b in s.sites: if b.stock > 0: b.stock -= 1; return true
	return false

## Somebody has walked up to her with a rope and a kind voice
static func bolt(s: Sim, why := "") -> void:
	var c := cow(s); var st := s.star; var by := s.unit(c.lure); c.lure = -1; c.wait = 0; c.goal = Vector2i(-1, -1); st.state = "loose"
	var all := rounds(s); var far := -1.0      # to whichever of her places is furthest off
	for i in all.size(): var d: float = Vector2(all[i][1]).distance_to(c.pos); if d > far: far = d; st.i = i
	st["run"] = true; st.tries += 1
	for u in s.folk(): if u.task.get("k", "") == "herd" and u.task.u == c.id: s._task(u, {}); by = u
	s.note(why if why != "" else ["Maureen has seen the rope. Maureen has gone.", "No. She did not like that any better the second time.", "%s is now holding a rope with no cow on it." % (by.name if by else "Somebody")][mini(st.tries - 1, 2)], "", c.pos)
	s.ev("moo"); s.ev("bolt", {"at": c.pos}); say(s, ["No.", "Still no.", "Did you not hear me?"][mini(st.tries - 1, 2)])

static func cannot(s: Sim, how: String) -> String:
	if not loose(s): return "She is in already"
	if s.star.state != "loose": return "Something is already being tried"
	if s.pasture_room() == null: return "There is no fence to put her behind. Build a pasture"
	if how == "eggs" and s.meals() < 1: return "No eggs to lay a trail with"
	if how == "dog" and dog(s) == null: return "No dog"
	if how == "dog" and s.night(): return "%s is asleep" % dog(s).name
	return ""
static func attempt(s: Sim, how: String) -> String:
	var e := cannot(s, how); if e != "": return e
	var c := cow(s); s.star.state = how; s.star.how = how; s.star.eat = 0.0; s.star.ate = 0; c.goal = Vector2i(-1, -1)
	if how == "dog":
		var h := s.of("coop"); s.star["via"] = h[0].id if h.size() and s.open(h[0].door()) else -1; s.ev("bark", {"at": dog(s).pos, "id": dog(s).id})
	else:
		var men := s.grown().filter(func(u): return u.job == "" and u.inside < 0); if men.is_empty(): men = s.grown()
		if men.is_empty(): s.star.state = "loose"; return "Nobody to carry the eggs"
		men.sort_custom(func(a, b): return a.pos.distance_to(c.pos) < b.pos.distance_to(c.pos)); s._task(men[0], {"k": "herd", "u": c.id}, true); c.wait = 60.0
	return ""

static func fenced(s: Sim, c: U, p: Site) -> void:
	var st := s.star; c.home = p.id; c.lure = -1; c.hold = Vector2(-1, -1); c.goal = Vector2i(-1, -1); c.path = []; st.state = "in"
	if st.how == "dog": st.sulk = SULK; c.ready = 0.0
	else: c.ready = 1.0
	for u in s.folk(): u.mood = minf(100, u.mood + 15)
	s.ev("moo"); s.ev("fenced", {"at": c.pos}); s.ev("hearts", {"at": c.pos, "id": c.id})
	s.note("Maureen is in. %s." % ("Full of eggs, and pleased with herself" if st.how == "eggs" else "She is not speaking to anybody"), "good", c.pos)
	if st.answer == "": s.ev("maureen")

const LETTERS := {
	"eggs": "To the thief of Lower Muckle,\n\nI understand you have Maureen. I am not upset.\n\nI hear she followed you for %d eggs. I gave that cow a bedroom.\n\nSend her back and I will give you 90 gold. Or keep her, and see if I care. I will care.\n\nOsbert",
	"dog": "To the thief of Lower Muckle,\n\nI understand you have Maureen. I am not upset.\n\nI hear she was chased through a hen house by a dog called %s. She once walked out of my wedding at half that speed.\n\nSend her back and I will give you 90 gold. Or keep her, and see if I care. I will care.\n\nOsbert"}
static func letter(s: Sim) -> String: return LETTERS[s.star.how] % (s.star.ate if s.star.how == "eggs" else dog(s).name)
static func answer(s: Sim, a: String) -> void:
	var c := cow(s); s.star.answer = a; s.star.state = "done"
	if a == "keep": s.note("Maureen stays. %s" % ("She gives twice the milk of anybody else." if s.star.how == "eggs" else "She will give milk when she has got over it."), "good", c.pos if c else null)
	elif c: s.gold += 90; s.earned += 90; s.ev("pay", {"at": c.pos, "n": 90}); s.note("Two knights came for Maureen. She sat on one of them.", "coin", c.pos); s.units.erase(c); s._byid.erase(c.id)
## What was decided in Lower Muckle goes with whoever decided it, to every village after
static func after(s: Sim, was: String) -> void:
	if s.long or s.mission == 0 or Quest.is_(s.mission) or s.star.size(): return
	if was == "give": s.gold += 60; s.note("A purse from the King. Sixty gold, for sending Maureen back. She has left him again.", "coin")
	elif was == "keep": arrive(s); s.star.answer = "keep"; s.star.tries = 1; s.note("Maureen has followed you here. She would like it known that it is a coincidence.", "good", cow(s).pos)
static func ending(s: Sim) -> String:
	return {"keep": "Maureen has kept the crown. The King says it was his second best.", "give": "Maureen is back at court. She has already left him twice."}.get(s.star.get("answer", ""), "")
