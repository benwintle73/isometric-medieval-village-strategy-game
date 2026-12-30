class_name Party
## Whoever has been sent out of their own village, and what they get up to when they arrive.
## A party is {id, by, to, kind, men, st, t, ...}. st is "go", "do" or "back". The people in it stay on their own village's books, marked away.
const KINDS := {"raid": ["Raid", "Helps itself to whatever is in the shed, and runs.", 2, 8], "rustle": ["Rustle", "Leads their animals out by the gate and home to yours. One each.", 1, 5], "sabotage": ["Sabotage", "Sets fire to something they would rather you had not.", 1, 3],
	"spy": ["Spy", "One villager in a borrowed hat. Finds out what they have, and can be told to do worse.", 1, 1], "attack": ["Attack", "Fights its way to the green and stands on it. Hold it and the village answers to you.", 3, 30],
	"guard": ["Guard", "Goes and stands about in a friend's village, looking hard.", 1, 12], "hold": ["Hold", "Takes something everybody wants, and stays there so that it is yours.", 1, 10], "scout": ["Scout", "Goes and has a look, and comes straight back.", 1, 2], "camp": ["Clear them out", "Flattens the bandits' camp and brings back what they stole.", 3, 30]}
const LOAD := {"gold": 9, "wood": 8, "stone": 7, "meals": 4}      # what one of them can carry
const TOWNS := ["raid", "rustle", "sabotage", "spy", "attack", "guard"]
const LINES := {
	"raid": ["Everybody take something. No, not that, that is a baby.", "Quietly. Quieter than that. Leave the bucket, Kevin.", "In, out, and nobody stops for a pie this time."],
	"rustle": ["Come on, girl. The grass is better at ours.", "Act natural. You are a man with a cow.", "Shh. Nobody moo."],
	"spy": ["I am one of you. Look at my hat.", "Lovely weather we always have here, in this village, where I live.", "Hello, neighbour whose name I know."],
	"attack": ["Charge! Which way is it?", "For the village! And for lunch!", "Mind the flower beds!"], "sabotage": ["Has anybody got a light?", "Oops, in advance."],
	"home": ["Did anybody count us?", "I have got a stitch.", "That went well. Do not ask Colin."]}

# ------------------------------------------------------------------ setting off

static func free_(s: Sim, u: U) -> bool: return u.grown() and not u.away and u.hp > u.top() * 0.4 and u.ill == "" and not u.task.get("k", "") in ["train", "wedding", "propose", "wooed"]
## Soldiers first for anything with fighting in it, farmhands first for anything else. The daughters and their friends do not steal
static func pick(s: Sim, kind: String, n: int, want: Array = []) -> Array:
	var bad: bool = kind in ["raid", "rustle", "sabotage", "spy"]; var war: bool = kind in ["attack", "guard", "camp"]
	var l := s.grown().filter(func(u): return free_(s, u) and not (bad and u.name in D.KIN) and (want.is_empty() or u.id in want) and (not war or u.job != "") and (not kind in ["spy", "scout", "trade"] or u.job == "" or want.size() > 0) and u.job != "priest" or war and free_(s, u) and u.job == "priest")
	var home := s.grown().filter(func(u): return not u.away and u.job == "").size()      # somebody has to stay and mind the hens
	var fit_ := func(u: U) -> float: return (0.0 if u.job == "" else 1.0) * (-40.0 if kind in ["raid", "attack", "hold", "guard", "camp", "sabotage"] else 25.0) + u.pos.distance_to(s.start) * 0.3 + (8.0 if u.girl and u.mate >= 0 else 0.0) - u.hp * 0.05
	l.sort_custom(func(a, b): return fit_.call(a) < fit_.call(b)); var o: Array = []
	for u in l:
		if o.size() >= n: break
		if u.job == "": if home <= 3: continue
		if u.job == "": home -= 1
		o.append(u)
	return o
static func send(r: Realm, i: int, d: Dictionary) -> String:
	var k := str(d.get("k", "")); if not KINDS.has(k): return "What?"
	var s: Sim = r.sims[i]; var to := r._i(d, "to"); var sp := {}
	if k in TOWNS: var e := r.may(i, to, k); if e != "": return e
	if k == "hold":
		for q in r.spots: if q.id == r._i(d, "spot"): sp = q
		if sp.is_empty(): return "There is nothing there"
	if k == "camp" and (r.camp.is_empty() or r.camp.hp <= 0 or not s.seen(Vector2i(r.camp.pos))): return "Nobody knows where they are"
	var p := r._v(d, "p"); if k == "scout": p = p.clamp(Vector2(3, 3), Vector2(r.size - 3, r.size - 3)); if r._v(d, "p").x < 0: return "Where to?"
	if r.parties.filter(func(q): return q.by == i and q.kind != "trade").size() >= 5: return "Five parties are out already. Somebody has to be in"
	var men := pick(s, k, clampi(r._i(d, "n", KINDS[k][2]), 1, KINDS[k][3]), r._ids(d)); var least: int = KINDS[k][2]
	if men.size() < least: return ("You need %d fighters. Train some at a guard tower" % least) if k in ["attack", "camp"] else ("There is nobody to spare" if least == 1 or men.is_empty() else "You need at least %d of them" % least)
	var what := str(d.get("what", "any")); if not what in Realm.RES: what = "any"
	var q := _new(r, i, to if k in TOWNS else -1, k, men); q["what"] = what; q["spot"] = sp.get("id", -1); q["p"] = sp.get("pos", r.camp.pos if k == "camp" else (p if k == "scout" else Vector2(-1, -1)))
	if k in Realm.HOSTILE and r.who[i].shield > r.time: r.who[i].shield = r.time      # you cannot hide behind the sofa and throw things
	s.say(men[0], "order"); s.ev("horn" if k == "attack" else "placed", {"at": men[0].pos, "id": -1}); return ""
static func _new(r: Realm, by: int, to: int, k: String, men: Array) -> Dictionary:
	var q := {"id": r.next, "by": by, "to": to, "kind": k, "men": men, "st": "go", "t": 0.0, "n": men.size(), "got": {}, "b": -1, "hold": 0.0, "seen": false, "rows": 0}; r.next += 1; r.parties.append(q)
	for u in men:
		if by >= 0: r.sims[by]._task(u, {"k": "away", "p": q.id}, true)
		u.away = true; u.path = []; u.goal = Vector2i(-1, -1); u.hold = Vector2(-1, -1); u.food = maxf(u.food, 70.0); u.water = maxf(u.water, 70.0); u.fine = false
	return q
static func bandits(r: Realm, v: int, n: int) -> void:
	var men: Array = []
	for j in n: var u := U.new(); u.id = 90000000 + r.next; r.next += 1; u.kind = "raider"; u.look = r.dice.randi() % 1000; u.hp = u.top(); u.pos = r.camp.pos + Vector2.from_angle(j * 2.4) * 1.6; u.name = "Bandit"; u.might = 1.1; r.wild[u.id] = u; men.append(u)
	var q := _new(r, -1, v, "raid", men); q["what"] = "any"; q["spot"] = -1; q["p"] = Vector2(-1, -1)
static func cart(r: Realm, o: Dictionary) -> String:
	var s: Sim = r.sims[o.by]; if r.has(o.by, o.give) < o.gn: return "they have not got it any more"
	var men := pick(s, "trade", 1); if men.is_empty(): return "there is nobody to take it"
	r.take(o.by, o.give, o.gn); var q := _new(r, o.by, o.to, "trade", men); q["deal"] = o; q.got[o.give] = o.gn; q["what"] = ""; q["spot"] = -1; q["p"] = Vector2(-1, -1); return ""

# ------------------------------------------------------------------ on the road

static func home(r: Realm, p: Dictionary) -> void:
	if p.st == "back": return
	p.st = "back"; p.t = 0.0
	for u in p.men: u.path = []; u.goal = Vector2i(-1, -1); u.foe = -1; u.wait = 0
static func calm(r: Realm, a: int, b: int) -> void:      # those who were off to hit each other think again
	for p in r.parties: if p.by == a and p.to == b or p.by == b and p.to == a: if p.kind in Realm.HOSTILE + ["guard"]: home(r, p)
static func _speed(u: U) -> float: return float(D.UNIT[u.type()].speed) * (0.75 if u.task.get("beast", -1) >= 0 else 1.0)
## One step towards there. True once there is nowhere nearer to go
static func walk(r: Realm, u: U, to: Vector2i, dt: float, open_: bool, k := 1.0) -> bool:
	var g: AStarGrid2D = r.lanes if open_ else r.roads; var from := Vector2i(u.pos)
	if from == to: u.anim = "idle"; return true
	if u.goal != to or u.path.size() and g.is_point_solid(Vector2i(u.path[0])):
		u.goal = to; u.path = []; if g.is_point_solid(from): var q := _clear(g, r.size, from); if q.x < 0: return true
		else: from = q; u.path.append(Vector2(q) + Vector2(0.5, 0.5))
		for t in g.get_id_path(from, to, true).slice(1): u.path.append(Vector2(t) + Vector2(0.5, 0.5))
	if u.path.is_empty(): u.anim = "idle"; return true
	var far := _speed(u) * k * dt
	while far > 0 and u.path.size():
		var q: Vector2 = u.path[0]; var d := u.pos.distance_to(q)
		if d <= far: u.pos = q; far -= d; u.path.pop_front()
		else: u.face = (q - u.pos) / d; u.pos += u.face * far; far = 0
	u.anim = "walk"; return false
static func _clear(g: AStarGrid2D, size: int, t: Vector2i) -> Vector2i:
	for q in range(1, 7): for y in range(-q, q + 1): for x in range(-q, q + 1):
		if maxi(absi(x), absi(y)) != q: continue
		var o := t + Vector2i(x, y); if o.x > 0 and o.y > 0 and o.x < size - 1 and o.y < size - 1 and not g.is_point_solid(o): return o
	return Vector2i(-1, -1)
static func at_(p: Vector2, u: U) -> Vector2: return p + Vector2.from_angle(u.id * 2.4) * (0.5 + 0.25 * (u.id % 5))
static func hostile(p: Dictionary) -> bool: return p.kind in Realm.HOSTILE

static func tick(r: Realm, dt: float) -> void:
	for p in r.parties.duplicate():
		p.t += dt; p.men = p.men.filter(func(u): return u.alive)
		if p.men.is_empty(): _lost(r, p); continue
		_shadows(r, p)
		var V: Sim = r.sim(p.to)
		for u in p.men:
			u.cool = maxf(0, u.cool - dt); u.hit = maxf(0, u.hit - dt); u.think -= dt; if u.hp < u.top() and p.st != "do": u.hp += dt * 0.3
			if u.task.has("run"): _back(r, p, u, dt); continue
			if u.think <= 0: u.think = 0.5; u.foe = _foe(r, p, u)
			var f := _man(r, p, u.foe)
			if f and f.alive and f.inside < 0: _strike(r, p, u, f, dt); continue
			u.foe = -1
			match p.st:
				"go": _go(r, p, u, dt)
				"do": _do(r, p, u, V, dt)
				"back": _back(r, p, u, dt)
		_beasts(r, p, dt); _whole(r, p, V, dt)
## In the other village's eyes each of them is a raider, and the soldiers there deal with them as with any other
static func _shadows(r: Realm, p: Dictionary) -> void:
	if not hostile(p): return
	var V: Sim = r.sims[p.to]
	for u in p.men:
		if u.task.has("run"): continue
		var in_: bool = V.ours(Vector2i(u.pos)) or u.pos.distance_to(r.homes[p.to]) < 16.0
		if in_ and not r.stand.has(u.id):
			var q := U.new(); q.id = V.next; V.next += 1; q.kind = "raider"; q.team = p.by; q.name = u.name; q.look = u.look; q.girl = u.girl; q.pos = u.pos; q.hp = u.hp; q.task = {"k": "stand", "m": u.id, "job": u.job}; V.units.append(q); V._byid[q.id] = q; r.stand[u.id] = {"p": q, "v": p.to}
		if in_ and not p.seen:
			if not _spotted(V, u.pos): continue
			p.seen = true; V.ev("horn", {"at": u.pos}); var tx: String = {"raid": "%s are here, and they have brought sacks.", "rustle": "%s have come to look at the animals. They have brought rope.", "sabotage": "Somebody from %s is here, and they smell of lamp oil.", "attack": "%s have come for the green! To arms!"}[p.kind]
			V.note(tx % r.town(p.by) if p.by >= 0 else "The bandits are here, and they have brought sacks.", "bad", u.pos)
		elif not in_ and r.stand.has(u.id): _unshadow(r, u.id)
## They are not noticed until somebody who is paid to look is looking, or they are in the middle of the washing
static func _spotted(V: Sim, at: Vector2) -> bool:
	if at.distance_to(V.start) < 9.0: return true
	for b in V.sites: if b.done and b.type in ["watch", "post", "tower"] and b.mid().distance_to(at) < (15.0 if b.type == "watch" else 9.0): return true
	for u in V.units: if u.alive and not u.away and u.inside < 0 and (u.job != "" or u.kind == "dog") and u.pos.distance_to(at) < 7.0: return true
	return false
static func _unshadow(r: Realm, id: int) -> void:
	var q: Dictionary = r.stand[id]; q.p.alive = false; r.stand.erase(id)
## Who to hit: anybody who is putting up a fight near enough to matter, or a party that is not friendly
static func _foe(r: Realm, p: Dictionary, u: U) -> int:
	if p.kind in ["spy", "scout", "trade"]: return -1
	var best := -1; var reach := 7.0 if p.kind in ["attack", "camp"] else 4.5
	if p.st == "back": reach = 1.7
	if u.job == "priest": reach = 1.5
	if hostile(p):
		var V: Sim = r.sims[p.to]
		if r.stand.has(u.id):
			for v in V.units:
				if not v.alive or v.away or v.kind != "folk" or v.inside >= 0 or v.hp < 9.0 and p.by >= 0 and p.kind != "attack" or v.job == "" and v.task.get("k", "") != "fight": continue
				var d: float = v.pos.distance_to(u.pos) - (1.0 if v.id == u.foe else 0.0); if d < reach: reach = d; best = v.id
	for q in r.parties:
		if q == p or not against(r, p, q): continue
		for v in q.men:
			var d: float = v.pos.distance_to(u.pos) - (1.0 if v.id == u.foe else 0.0); if v.alive and not v.task.has("run") and d < reach: reach = d; best = v.id
	return best
static func against(r: Realm, p: Dictionary, q: Dictionary) -> bool:
	if p.by == q.by or q.kind == "spy": return false
	if p.by < 0 or q.by < 0: return true
	if r.friends(p.by, q.by): return false
	if r.warring(p.by, q.by): return true
	if p.kind == "hold" and q.kind == "hold": return p.spot == q.spot and q.st == "do"      # it is only big enough for one lot
	if hostile(q) and (q.to == p.by or p.kind == "guard" and p.to == q.to): return true
	return hostile(p) and (p.to == q.by or q.kind == "guard" and q.to == p.to)
static func _man(r: Realm, _p: Dictionary, id: int) -> U: return r.man(id) if id >= 0 else null
static func _strike(r: Realm, p: Dictionary, u: U, f: U, dt: float) -> void:
	var far: float = {"wizard": 5.0}.get(u.job, 1.0)
	if u.pos.distance_to(f.pos) > far + 0.15: if walk(r, u, Vector2i(f.pos), dt, false, 1.1): u.foe = -1
	if u.pos.distance_to(f.pos) > far + 0.15: return
	u.path = []; u.goal = Vector2i(-1, -1); u.face = (f.pos - u.pos).normalized(); u.anim = "zap" if far > 2 else "hit"
	if u.cool > 0: return
	u.cool = D.UNIT[u.type()].rate; var n: float = D.UNIT[u.type()].dmg * r.dice.randf_range(0.8, 1.2) * (1.0 + u.fit * 0.004) * u.might; var o := r.owner_of(f.id)
	var d := {"id": u.id, "to": f.id, "zap": far > 2}; r._echo(u, "strike", d)
	if o >= 0 and p.by >= 0 and p.kind != "attack": n = minf(n, f.hp - 7.0)      # a raid is a brawl, not a battle
	if n <= 0: u.foe = -1; return
	if o >= 0 and not f.away:
		var me: U = r.stand[u.id].p if r.stand.has(u.id) else u; r.sims[o].ev("strike", {"id": me.id, "to": f.id, "zap": far > 2}); r.sims[o]._hurt(f, n, me, "was killed by somebody from %s" % r.town(p.by))
	else:
		f.hp -= n; f.hit = 0.25; r._echo(f, "strike", d); r._echo(f, "hurt", {"id": f.id, "at": f.pos, "n": n}); if f.foe < 0: f.foe = u.id
		if r.stand.has(f.id): r.stand[f.id].p.hp = f.hp
		if f.hp <= 0: fell(r, f, p.by)
## One of them is down, and it was v's lot who did it
static func fell(r: Realm, u: U, v: int) -> void:
	if not u.alive: return
	if r.owner_of(u.id) >= 0 and v >= 0: for q in r.parties: if u in q.men and q.kind in ["raid", "rustle", "sabotage", "trade", "scout"]: _rout(r, q, u, v); return
	if r.stand.has(u.id): _unshadow(r, u.id)
	var o := r.owner_of(u.id); var p := {}
	for q in r.parties: if u in q.men: p = q
	var loot: Dictionary = u.task.get("loot", {}) if o >= 0 else {}
	if p.size():
		for k in loot: p.got[k] = maxi(0, p.got.get(k, 0) - loot[k]); if v >= 0: r.give(v, k, loot[k])      # it goes back in the shed
		if p.by < 0: for k in u.task.get("loot", {}): if v >= 0: r.give(v, k, u.task.loot[k])
		if p.kind == "trade" and p.men.size() == 1: for k in p.got: if v >= 0: r.give(v, k, p.got[k])
	var beast := r.man(u.task.get("beast", -1)); if beast: _drop(r, beast)
	if o >= 0:
		var s: Sim = r.sims[o]; u.away = false; s._die(u, "did not come back from %s" % (r.town(p.to) if p.size() and p.to >= 0 else "an outing"))
		if s.graves.size() and not s.ours(Vector2i(u.pos)): s.graves.pop_back()      # they do right by them, where they fell
	else: u.alive = false; r.wild.erase(u.id)
	if v >= 0: var q: Sim = r.sims[v]; q.ev("die", {"id": u.id, "kind": "raider", "at": u.pos}); if o < 0: q.gold += 6; q.ev("float", {"at": u.pos, "text": "+6"})
## Nobody dies over a pie. They drop it, and go home without their trousers
static func _rout(r: Realm, p: Dictionary, u: U, v: int) -> void:
	if r.stand.has(u.id): _unshadow(r, u.id)
	u.hp = maxf(u.hp, 9.0); var loot: Dictionary = u.task.get("loot", {}); if p.kind == "trade": loot = p.got.duplicate()
	for k in loot: p.got[k] = maxi(0, p.got.get(k, 0) - loot[k]); r.give(v, k, loot[k])
	u.task.erase("loot"); u.carry = 0; var a := r.man(u.task.get("beast", -1)); if a: _drop(r, a); p.rows -= 1
	u.task.erase("beast"); u.task["full"] = true; u.task["run"] = true; u.foe = -1; u.path = []; u.goal = Vector2i(-1, -1)
	r.sims[v].ev("rout", {"id": u.id, "at": u.pos}); r._echo(u, "rout", {"id": u.id, "at": u.pos}); r.tell(v, "One of them has been sent home without any trousers.", "good", u.pos)
static func _lost(r: Realm, p: Dictionary) -> void:
	r.parties.erase(p)
	if p.by >= 0: r.tell(p.by, "Nobody came back from the %s party." % KINDS.get(p.kind, ["trading"])[0].to_lower(), "bad"); Rival.sulk(r, p.by, p.to, 6.0)
	if p.to >= 0 and hostile(p): r.tell(p.to, "That is the last of the bandits, until there are some more." if p.by < 0 else "That is the last of them. %s will be needing some new people." % r.town(p.by), "good"); r.sims[p.to].ev("rice", {"at": r.sims[p.to].start})

# ------------------------------------------------------------------ what each of them does next

static func _go(r: Realm, p: Dictionary, u: U, dt: float) -> void:
	var to: Vector2 = p.p; var kindly: bool = p.kind in ["trade", "spy", "guard", "hold", "scout"]
	if p.to >= 0: to = r.sims[p.to].start
	if hostile(p) and p.kind != "attack":
		var b := _mark(r, p, u); if b == null and p.t > 3.0 and u.pos.distance_to(to) < 18.0 and not p.men.any(func(m): return m.task.has("b")): _done(r, p, "There was nothing worth having in %s." % r.town(p.to)); return
		if b: to = Vector2(b.door()) + Vector2(0.5, 0.5)
	var mine: bool = p.by >= 0 and u.pos.distance_to(r.homes[p.by]) < 32.0 and (p.to < 0 or u.pos.distance_to(r.homes[p.to]) > 24.0)      # their own gate opens for them
	var near: float = 2.2 if p.kind in ["raid", "rustle", "sabotage"] else (3.2 if p.kind != "scout" else 1.0)
	if u.pos.distance_to(to) < near: u.anim = "idle"; if p.st == "go": p.st = "do"; p.t = 0.0; _arrive(r, p)
	if u.pos.distance_to(to) < near: return
	if walk(r, u, Vector2i(at_(to, u)) if p.kind == "attack" and not r.roads.is_point_solid(Vector2i(at_(to, u))) else Vector2i(to), dt, kindly or mine):
		if hostile(p) and p.to >= 0 and _batter(r, p, u, dt): return
		u.wait += dt; u.goal = Vector2i(-1, -1) if u.wait > 1.0 else u.goal
		if p.kind in ["hold", "scout", "guard", "trade", "spy"] and u.pos.distance_to(to) < 7.0 and p.st == "go": p.st = "do"; p.t = 0.0; _arrive(r, p)
		if u.wait > 14.0: u.wait = 0.0; _done(r, p, "They could not find a way through.")
## There is a wall. There will shortly be less of it
static func _batter(r: Realm, p: Dictionary, u: U, dt: float) -> bool:
	var V: Sim = r.sims[p.to]; var best: Site = null; var bd := 2.6
	for b in V.sites: if b.type in D.WALLS and b.ajar <= 0.0: var d: float = b.mid().distance_to(u.pos) - (0.5 if b.type == "gate" else 0.0); if d < bd: bd = d; best = b
	if best == null or not r.stand.has(u.id): return false
	var q: U = r.stand[u.id].p; q.cool = u.cool; V._smash(q, best); u.cool = maxf(u.cool, q.cool); u.anim = "hit"; u.face = (best.mid() - u.pos).normalized(); u.path = []; u.goal = Vector2i(-1, -1); u.wait = 0.0; return true
## What this one is after
static func _mark(r: Realm, p: Dictionary, u: U) -> Site:
	var V: Sim = r.sims[p.to]; var b := V.site(u.task.get("b", -1)); if b and b.done: return b
	var l: Array = []
	match p.kind:
		"rustle":
			var a := _animal(r, p, u); if a: b = V.site(a.home); u.task["beast_"] = a.id; u.task["b"] = b.id; return b
			return null
		"sabotage": l = V.sites.filter(func(x): return x.done and x.fire <= 0 and x.type in ["coop", "bakery", "mill", "granary", "smoke", "dairy", "tower", "watch", "gym", "pub", "market", "stable"])
		_: l = V.sites.filter(func(x): return x.done and (x.stock > 1 if p.what == "meals" else not x.type in D.FLAT and not x.type in D.WALLS and not x.type in D.PRETTY and not x.type in ["well", "watch", "post"]))
	if l.is_empty(): l = V.of("hut")
	if l.is_empty(): return null
	l.sort_custom(func(x, y): return x.mid().distance_to(u.pos) < y.mid().distance_to(u.pos)); b = l[(u.id + p.id) % mini(3, l.size())]; u.task["b"] = b.id; return b
static func _animal(r: Realm, p: Dictionary, u: U) -> U:
	var V: Sim = r.sims[p.to]; var id: int = u.task.get("beast_", -1); var was := V.unit(id); if was and was.alive and not was.away: return was
	var taken: Array = p.men.map(func(m): return m.task.get("beast_", -1)); var l := V.units.filter(func(a): return a.alive and not a.away and a.kind in D.STOCK and a.home >= 0 and a.calf <= 0 and not a.id in taken)
	var all := V.units.filter(func(a): return a.alive and a.kind in D.STOCK).size(); var gone: int = p.rows; var cap := maxi(0, int((all + gone) / 3.0 + 0.5) - gone)
	if l.is_empty() or all <= 2 or taken.filter(func(t): return t >= 0).size() >= cap: return null
	l.sort_custom(func(a, b): return a.pos.distance_to(u.pos) < b.pos.distance_to(u.pos)); return l[0]
static func _arrive(r: Realm, p: Dictionary) -> void:
	match p.kind:
		"spy": r.sims[p.by].tell(p.men[0], LINES.spy[r.dice.randi() % 3], "spy"); r.tell(p.by, "%s is in, and nobody has said anything about the hat. Give them something to do." % p.men[0].name, "good", p.men[0].pos)
		"attack": r.tell(p.by, "They are on the green. Hold it.", "good", r.homes[p.to])
		"guard": r.tell(p.to, "%s have sent %d people to stand about looking hard." % [r.town(p.by), p.men.size()], "good")
		"trade": pass
		_: if p.by >= 0 and LINES.has(p.kind): r.sims[p.by].tell(p.men[0], LINES[p.kind][r.dice.randi() % LINES[p.kind].size()], "raid")
static func _done(r: Realm, p: Dictionary, tx: String) -> void:
	if p.st == "back": return
	if p.by >= 0 and tx != "": r.tell(p.by, tx)
	home(r, p)
static func _do(r: Realm, p: Dictionary, u: U, V: Sim, dt: float) -> void:
	match p.kind:
		"raid", "sabotage", "rustle":
			if u.task.get("full", false): _back(r, p, u, dt); return
			var b := _mark(r, p, u); if b == null: u.task["full"] = true; return
			var to := Vector2(b.door()) + Vector2(0.5, 0.5)
			if u.pos.distance_to(to) > 1.6 and u.pos.distance_to(b.mid()) > maxf(b.w, b.h) * 0.5 + 1.3:
				if walk(r, u, Vector2i(to), dt, false): if not _batter(r, p, u, dt): u.wait += dt; if u.wait > 6.0: u.task["full"] = true
				return
			u.path = []; u.face = (b.mid() - u.pos).normalized(); u.anim = "pick"; u.wait += dt
			if u.wait < 3.0: return
			u.wait = 0.0
			match p.kind:
				"raid": _grab(r, p, u, V, b); u.task["full"] = true
				"sabotage": u.task["full"] = true; if b.fire <= 0 and not p.get("lit", false): p["lit"] = true; Doom.light(V, b, 0.5); r.tell(p.by, "The %s is alight. They left quite briskly." % Long.title(b.type, 0).to_lower(), "good", b.mid())
				"rustle":
					var a := _animal(r, p, u); u.task["full"] = true; if a: a.away = true; a.home = -1; a.lure = u.id; a.path = []; a.goal = Vector2i(-1, -1); u.task["beast"] = a.id; p.rows += 1; V.ev("moo" if a.kind == "cow" else "oink" if a.kind == "pig" else "baa", {"at": a.pos})
		"spy":
			u.wait -= dt
			if u.wait <= 0 or walk(r, u, u.goal, dt, true, 0.7): if u.wait <= 0: u.wait = r.dice.randf_range(5, 10); u.goal = Vector2i(V._free_near(V.start + Vector2.from_angle(r.dice.randf() * TAU) * r.dice.randf_range(2, 8))); var g := u.goal; u.goal = Vector2i(-1, -1); walk(r, u, g, dt, true, 0.7)
		"attack", "guard":
			var to: Vector2 = V.start; if u.pos.distance_to(to) > 4.5: walk(r, u, Vector2i(to), dt, p.kind == "guard")
			else: u.anim = "idle"
		"hold":
			if u.pos.distance_to(p.p) > 3.4: walk(r, u, Vector2i(p.p), dt, true)
			else: u.anim = "idle"
		"camp":
			if u.pos.distance_to(p.p) > 2.2: walk(r, u, Vector2i(p.p), dt, true); return
			u.face = (p.p - u.pos).normalized(); u.anim = "hit"
			if u.cool <= 0 and r.camp.size(): u.cool = D.UNIT[u.type()].rate; r.camp.hp -= D.UNIT[u.type()].dmg * u.might; r._echo(u, "thump", {"at": p.p})
		"scout", "trade": u.anim = "idle"
static func _grab(r: Realm, p: Dictionary, u: U, V: Sim, _b: Site) -> void:
	var what: String = p.what
	if what == "any": var best := 0; for k in Realm.RES: var n: int = mini(LOAD[k], r.spare(p.to, k)) * {"gold": 3, "wood": 1, "stone": 1, "meals": 2}[k] as int; if n > best: best = n; what = k
	if what == "any": return
	var n := r.rob(p.to, what, LOAD[what] + (2 if u.job != "" else 0)); if p.by >= 0 and r.revenge(p.by, p.to): n += int(n * 0.5)      # and a bit for the trouble
	if n <= 0: return
	u.task["loot"] = {what: n}; u.carry = mini(n, 4); p.got[what] = p.got.get(what, 0) + n; V.ev("float", {"at": u.pos, "text": "-%d %s" % [n, what]})
static func _back(r: Realm, p: Dictionary, u: U, dt: float) -> void:
	var to: Vector2 = r.sims[p.by].start if p.by >= 0 else (r.camp.pos if r.camp.size() else Vector2(5, 5)); var hurry := 1.0 if u.task.get("beast", -1) >= 0 else (1.5 if u.task.has("run") else 1.2)
	if u.pos.distance_to(to) < 5.0: u.task["in"] = true; u.anim = "idle"; return
	var mine: bool = p.by >= 0 and u.pos.distance_to(r.homes[p.by]) < 32.0
	if walk(r, u, Vector2i(to), dt, mine or not hostile(p), hurry): if hostile(p) and p.to >= 0 and _batter(r, p, u, dt): return
	if u.path.is_empty() and u.anim == "idle": u.wait += dt; u.goal = Vector2i(-1, -1); if u.wait > 12.0: u.task["in"] = true; u.pos = to      # they will have found a way. They are not saying what it was
## The animals follow whoever has the rope
static func _beasts(r: Realm, p: Dictionary, dt: float) -> void:
	for u in p.men:
		var a := r.man(u.task.get("beast", -1)); if a == null or not a.alive: continue
		var V: Sim = r.sims[r.owner_of(a.id)] if not a.task.has("at") else r.sims[a.task.at]
		if not a.task.has("out"):      # through the gate, not over the fence
			var pen := V.at(Vector2i(a.pos)); if pen and pen.type in D.PENS: V._walk(a, pen.door(), dt, 1.3); continue
			a.task["out"] = true; a.goal = Vector2i(-1, -1); a.path = []
		if a.pos.distance_to(u.pos) > 1.2: a.task["sp"] = 1; walk(r, a, Vector2i(u.pos), dt, false, 1.5)
		else: a.anim = "idle"
static func _drop(r: Realm, a: U) -> void:
	a.away = false; a.lure = -1; a.task = {}; a.path = []; a.goal = Vector2i(-1, -1); a.hold = Vector2(-1, -1); var i := r.owner_of(a.id); var s: Sim = r.sims[i]
	if a.kind != "cow":      # a pig cannot be let wander about. It will have found its own way back
		for b in s.of("sty" if a.kind == "pig" else "fold"): a.home = b.id; a.pos = b.mid(); return
	if not s.ours(Vector2i(a.pos)): a.pos = s._free_near(s.start + Vector2(4, 4))
static func _deliver(r: Realm, p: Dictionary, u: U) -> void:
	var a := r.man(u.task.get("beast", -1)); if a == null or not a.alive: return
	var A: Sim = r.sims[p.by]; var V: Sim = r.sims[r.owner_of(a.id)]; V.units.erase(a); V._byid.erase(a.id); V._kin_n = Vector2i(-1, -1)
	var c := U.unpack(U.new(), a.pack()) as U; c.id = A.next; A.next += 1; c.away = false; c.lure = -1; c.task = {}; c.home = -1; c.path = []; c.goal = Vector2i(-1, -1); c.hold = Vector2(-1, -1); a.alive = false
	p.got["beasts"] = p.got.get("beasts", 0) + 1
	if c.kind != "cow":
		var pen: Array = A.of("sty" if c.kind == "pig" else "fold").filter(func(b): return Farm.beasts(A, b).size() < Farm.ROOM)
		if pen.is_empty(): r.give(p.by, "meals", 6); A.note("%s the %s has nowhere to sleep, so there are six pies." % [c.name, c.kind], "coin", u.pos); return
		c.home = pen[0].id; c.pos = pen[0].mid()
	A.units.append(c); A._byid[c.id] = c; A._kin_n = Vector2i(-1, -1)

# ------------------------------------------------------------------ and what they do between them

static func _whole(r: Realm, p: Dictionary, V: Sim, dt: float) -> void:
	if p.st == "go" and p.t > 200.0: _done(r, p, "They got lost, and are coming home to talk about it."); return
	if p.st == "back":
		if p.men.all(func(u): return u.task.get("in", false)): _home(r, p)
		return
	if p.st != "do": return
	match p.kind:
		"raid", "sabotage", "rustle": if p.men.all(func(u): return u.task.get("full", false)) or p.t > 70.0: _done(r, p, "")
		"scout": if p.t > 6.0: _done(r, p, "")
		"guard": if p.t > 420.0 or not r.friends(p.by, p.to): _done(r, p, "")
		"camp":
			if r.camp.is_empty(): _done(r, p, "There was nobody in.")
			elif r.camp.hp <= 0 and r.camp.back == 0.0:
				r.camp.back = r.time + 260.0; var pay := 110 + 25 * int(r.camp.n); p.got["gold"] = pay; r.sims[p.by].ev("rice", {"at": p.p}); r.shout("%s have flattened the bandits' camp. There was a good deal of other people's cheese in it." % r.town(p.by), "good"); r.who[p.by].trade = minf(100.0, r.who[p.by].trade + 8.0); _done(r, p, "")
		"spy": _spying(r, p, V, dt)
		"trade":
			if p.t < 2.0: return
			var o: Dictionary = p.deal
			if r.has(o.to, o.want) >= o.wn and not r.warring(o.by, o.to): r.take(o.to, o.want, o.wn); r.give(o.to, o.give, o.gn); p.got = {o.want: o.wn}; r.tell(o.to, "The cart from %s has been. %d %s, and it only rained on some of it." % [r.town(o.by), o.gn, o.give], "coin"); V.ev("coin"); for i in [o.by, o.to]: r.who[i].trade = minf(100.0, r.who[i].trade + 7.0); r.who[i].terror = maxf(0.0, r.who[i].terror - 2.0); Rival.sulk(r, o.to, o.by, -6.0); Rival.sulk(r, o.by, o.to, -6.0)
			_done(r, p, "" if p.got.has(o.want) else "%s had nothing to pay with. The cart is coming back." % r.town(o.to))
		"attack":
			var near := V.army().filter(func(u): return not u.away and u.inside < 0 and u.pos.distance_to(V.start) < 9.0); var pals := r.parties.any(func(q): return q != p and q.st == "do" and against(r, p, q) and q.men.any(func(u): return u.pos.distance_to(V.start) < 9.0))
			if near.is_empty() and not pals and p.men.filter(func(u): return u.pos.distance_to(V.start) < 7.0).size() >= mini(2, p.men.size()): p.hold += dt
			else: p.hold = maxf(0.0, p.hold - dt * 0.5)
			if int(p.hold / 15.0) != int((p.hold - dt) / 15.0) and p.hold > 1.0 and p.hold < Realm.HOLD - 1.0: r.tell(p.to, "%s are standing on the green. Get them off it: %d seconds." % [r.town(p.by), int((Realm.HOLD - p.hold) / Realm.PACE)], "bad", V.start); r.tell(p.by, "The green is yours. Hold it %d seconds more." % int((Realm.HOLD - p.hold) / Realm.PACE), "good", V.start)
			if p.hold >= Realm.HOLD: r.conquer(p.by, p.to); _done(r, p, "")
			elif p.t > 240.0 or not r.warring(p.by, p.to): _done(r, p, "They have run out of sandwiches and are coming home.")
static func _home(r: Realm, p: Dictionary) -> void:
	r.parties.erase(p)
	if p.by < 0: for u in p.men: r.wild.erase(u.id)
	for u in p.men: if r.stand.has(u.id): _unshadow(r, u.id)
	if p.by < 0:
		if p.got.size(): r.tell(p.to, "The bandits got away with %s." % _sum(p.got), "bad"); r.who[p.to].shield = maxf(r.who[p.to].shield, r.time + Realm.SHIELD * 0.6)
		return
	var s: Sim = r.sims[p.by]
	for u in p.men: _deliver(r, p, u)
	for k in p.got: if k in Realm.RES: r.give(p.by, k, p.got[k])
	for u in p.men: u.away = false; u.carry = 0; s._task(u, {}); u.think = 0.0; u.wait = 0.0; u.hold = Vector2(-1, -1); u.pos = s._free_near(u.pos) if not s.open(Vector2i(u.pos)) else u.pos
	if s.dice.randf() < 0.5: s.tell(p.men[0], LINES.home[s.dice.randi() % 3], "idle")
	var got := _sum(p.got)
	if p.kind in ["raid", "rustle"] or p.kind == "sabotage" and p.get("lit", false): _stolen(r, p, got)
	elif got != "": s.note("Home, with %s." % got, "coin", p.men[0].pos); s.ev("coin")
static func _sum(g: Dictionary) -> String:
	var o: Array = []; for k in g: if g[k] > 0: o.append("%d %s" % [g[k], k if k != "beasts" else ("animal" if g[k] == 1 else "animals")])
	return "" if o.is_empty() else (o[0] if o.size() == 1 else ", ".join(o.slice(0, -1)) + " and " + o[-1])
## Word gets about
static func _stolen(r: Realm, p: Dictionary, got: String) -> void:
	var a: int = p.by; var v: int = p.to; var w: Dictionary = r.who[a]
	if got == "" and p.kind != "sabotage": r.tell(a, "They came home with nothing but a cough.", "bad"); return
	var fair := r.revenge(a, v); if fair: r.feuds.erase("%d,%d" % [v, a])
	else: r.feuds["%d,%d" % [a, v]] = r.time + Realm.REVENGE; w.terror = minf(100.0, w.terror + {"raid": 9.0, "rustle": 7.0, "sabotage": 10.0}[p.kind]); w.trade = maxf(0.0, w.trade - 5.0); Rival.sulk(r, v, a, 16.0)
	r.who[v].shield = maxf(r.who[v].shield, r.time + Realm.SHIELD); w.stole += 1; r._claim(a, v)
	r.tell(a, ("Home, with %s." % got if got != "" else "Home, smelling of smoke.") + (" Fair is fair: nobody blames you." if fair else ""), "coin"); r.sims[a].ev("coin")
	r.tell(v, "%s got away with %s." % [r.town(a), got if got != "" else "it"] + ("" if fair else " You may have your own back for the next few minutes, and half as much again."), "bad")

# ------------------------------------------------------------------ hats

static func _spying(r: Realm, p: Dictionary, V: Sim, dt: float) -> void:
	var u: U = p.men[0]; var s: Sim = r.sims[p.by]
	if int(p.t) != int(p.t - dt): r.intel["%d,%d" % [p.by, p.to]] = {"t": r.time, "gold": V.gold, "wood": V.wood, "stone": V.stone, "meals": V.meals(), "folk": V.folk().size(), "army": V.army().filter(func(q): return not q.away).size(), "stock": V.units.filter(func(q): return q.alive and q.kind in D.STOCK).size(), "walls": V.of("wall").size()}; s._look(u.pos, 10)
	if int(p.t / 2.0) != int((p.t - dt) / 2.0):
		var risk := 0.004
		for q in V.units: if q.alive and not q.away and q.inside < 0 and q.pos.distance_to(u.pos) < 3.2: risk += {"soldier": 0.05, "wizard": 0.03}.get(q.job, 0.0) + {"dog": 0.05, "police": 0.09}.get(q.kind, 0.0)
		for b in V.sites: if b.done and b.type in ["watch", "post"] and b.mid().distance_to(u.pos) < 6.5: risk += 0.03
		if p.get("job", "") != "": risk *= 1.6
		if r.dice.randf() < risk: caught(r, p); return
	var j: String = p.get("job", "")
	if j != "":
		p["jt"] = p.get("jt", 0.0) + dt; u.anim = "pick" if p.jt > 1.0 else u.anim
		if p.jt > 5.0:
			p.job = ""; p.jt = 0.0
			match j:
				"burn": var l := V.sites.filter(func(b): return b.done and b.fire <= 0 and b.type in ["coop", "bakery", "mill", "smoke", "tower", "watch", "pub", "gym", "granary"]); if l.size(): l.sort_custom(func(x, y): return x.mid().distance_to(u.pos) < y.mid().distance_to(u.pos)); Doom.light(V, l[0], 0.45); p["lit"] = true; r.feuds["%d,%d" % [p.by, p.to]] = r.time + Realm.REVENGE
				"steal": var n := r.rob(p.to, "gold", 22); p.got["gold"] = p.got.get("gold", 0) + n; r.tell(p.by, "%s has %d gold down their trousers." % [u.name, n], "coin")
				"gate":
					var g := V.of("gate"); if g.is_empty(): r.tell(p.by, "There is no gate to leave open. There is hardly a wall."); return
					for b in g: b.ajar = r.time + 60.0; r.block(V, b, true)
					r.tell(p.by, "Every gate in %s is on the latch, for a minute or so." % r.town(p.to), "good")
	if p.t > 170.0: _done(r, p, "%s has run out of things to say about the weather, and is coming home." % u.name)
static func trick(r: Realm, i: int, id: int, k: String) -> String:
	for p in r.parties:
		if p.id != id or p.by != i or p.kind != "spy": continue
		if k == "home": _done(r, p, ""); return ""
		if p.st != "do": return "They are not there yet"
		if not k in ["burn", "steal", "gate"]: return "What?"
		if p.get("job", "") != "": return "They only have two hands"
		if r.who[p.to].shield > r.time and k != "gate": return "They have only just been robbed, and they are all watching each other"
		p["job"] = k; p["jt"] = 0.0; return ""
	return "They are not there any more"
static func caught(r: Realm, p: Dictionary) -> void:
	var u: U = p.men[0]; r.tell(p.to, "Caught! %s was from %s all along, and the hat was not theirs. They have been sent home without it. Or their trousers." % [u.name, r.town(p.by)], "good", u.pos); r.sims[p.to].ev("nab", {"at": u.pos})
	r.tell(p.by, "%s has been caught in %s, and is coming home without any trousers." % [u.name, r.town(p.to)], "bad"); u.hp = maxf(8.0, u.hp - 25.0); r.who[p.by].terror = minf(100.0, r.who[p.by].terror + 5.0); r.feuds["%d,%d" % [p.by, p.to]] = r.time + Realm.REVENGE; Rival.sulk(r, p.to, p.by, 10.0); var fine := mini(15, r.sims[p.by].gold); r.take(p.by, "gold", fine); r.give(p.to, "gold", fine); p.got = {}; home(r, p)
## "You are not from round here." Right, or awkward
static func accuse(r: Realm, i: int, id: int) -> String:
	if r.time < r.who[i].get("rude", 0.0): return "You have accused enough people for one morning"
	for p in r.parties: if p.kind == "spy" and p.to == i and p.st == "do" and p.men[0].id == id: caught(r, p); return ""
	var u: U = r.sims[i].unit(id); if u == null or u.kind != "folk": return "There is nobody there"
	r.who[i]["rude"] = r.time + 25.0; u.mood = maxf(0.0, u.mood - 25.0); r.tell(i, "%s has lived here for years, and is very hurt." % u.name, "bad", u.pos); return ""
