class_name Realm
extends RefCounted
## Havoc Mode. Up to eight villages on one map, each of them an ordinary Sim, and everything that goes on between them.
## This is the only place where any of it is decided: it runs on the server (or on whoever is being the server) and the players are only ever told.
const LAND := {"id": "havoc", "name": "Havoc", "seed": 1, "gold": 220, "men": 4, "women": 4, "cows": 3, "tame": 0, "goal": [], "have": ["hut", "hut", "well", "coop"],
	"build": ["hut", "well", "coop", "pasture", "field", "bakery", "tower", "church", "wizard", "wall", "gate", "watch", "post"]}
const CROWD := 40                # to a village
const PACE := 0.8                # nobody can change the speed, because nobody would agree
const IDS := 1000000             # each village numbers its people and buildings from its own million
const GRACE := 300.0             # nobody may lay a finger on anybody
const SHIELD := 150.0            # and after being robbed, a while to find the bucket
const CAP := 0.30                # the most that can go missing from one place, of anything, in TEN
const TEN := 600.0
const REVENGE := 300.0
const HOLD := 45.0               # how long the green has to be held
const RICH := 7500               # and what it takes to own everybody without hitting them
const RICH_FOR := 180.0
const RES := ["gold", "wood", "stone", "meals"]
const COLS := [Color(0.80, 0.16, 0.13), Color(0.16, 0.36, 0.78), Color(0.95, 0.72, 0.12), Color(0.20, 0.58, 0.26), Color(0.56, 0.24, 0.68), Color(0.95, 0.48, 0.12), Color(0.12, 0.62, 0.66), Color(0.92, 0.46, 0.64)]
const COLN := ["Red", "Blue", "Yellow", "Green", "Purple", "Orange", "Teal", "Pink"]
const PLACES := ["Upper Muckle", "Much Grumbling", "Little Snodding", "Nether Puddle", "Great Snoring", "Bottom Wallop", "Lower Standards", "Pratt's End", "Damp Hollow", "Mucklebury", "Soggy Bottom", "Nobbly Green"]
const SPOTS := {"gold": ["Gold Seam", "gold", 4], "rock": ["Old Quarry", "stone", 3], "oak": ["Ancient Oakwood", "wood", 4], "salt": ["Salt Spring", "meals", 2]}

var size := 144
var sims: Array = []             # one to a village
var who: Array = []              # {name, ai, on, gone, place, shield, terror, trade, ...}
var time := 0.0
var land := 0
var mode := "conquest"           # or wealth, or sandbox
var ground := PackedByteArray()
var roads := AStarGrid2D.new()   # for those who are not welcome: gates are shut
var lanes := AStarGrid2D.new()   # and for those who are
var homes: Array = []
var spots: Array = []            # {id, k, pos, own, cap, by}
var camp := {}                   # the bandits: {pos, hp, next, back}
var wild := {}                   # everybody who belongs to nobody
var parties: Array = []
var stand := {}                  # who: {p, v}, a raider in the other village's eyes for each of them that is there
var rel := {}                    # "a,b": {k, t}
var offers: Array = []
var bounties: Array = []         # {on, by, gold}
var feuds := {}                  # "thief,victim": until
var taken := {}                  # "victim,res": [[when, how much]]
var intel := {}                  # "a,b": what a spy told a about b, and when
var market := {"wood": 3.0, "stone": 4.0, "meals": 3.0}
var sky := {"k": "", "t": 0.0}
var over := {}
var rich := {}                   # who: how long
var next := 1
var next_ev := 240.0
var next_mkt := 20.0
var dice := RandomNumberGenerator.new()
var acc := 0.0
var phase := 0
var slow := 0.0
var turfs: Array = []            # every change to the ground since the start, for those who come late
var said: Array = []             # what everybody was told lately
var shut := false

# ------------------------------------------------------------------ the beginning

static func span(n: int) -> int: return 112 if n <= 4 else (128 if n <= 6 else 144)
## Where they each begin, evenly round a square
static func places(n: int, s: int) -> Array:
	var o: Array = []; var a := 27.0; var l := s - 54.0
	for i in n:
		var d := fposmod((i + 0.0) * 4.0 * l / n, 4.0 * l); var side := int(d / l); var e := d - side * l
		o.append([Vector2(a + e, a), Vector2(a + l, a + e), Vector2(a + l - e, a + l), Vector2(a, a + l - e)][side])
	return o
func begin(list: Array, m := "conquest", sd := -1) -> void:
	mode = m; land = sd if sd >= 0 else randi() % 100000; dice.seed = land; size = span(list.size()); D.S = size
	homes = places(list.size(), size)
	for i in homes.size(): homes[i] = (homes[i] + Vector2(dice.randf_range(-2, 2), dice.randf_range(-2, 2))).floor() + Vector2(0.5, 0.5)
	_spots(); _lay(); _grids()
	for i in list.size():
		var w: Dictionary = list[i]; var place: String = w.get("place", ""); if place == "": place = PLACES[(land + i * 5) % PLACES.size()]
		who.append({"name": w.name, "ai": w.get("ai", ""), "on": w.get("ai", "") == "", "gone": 0.0, "place": place, "shield": GRACE, "terror": 0.0, "trade": 0.0, "lord": -1, "lord_t": 0.0, "think": 1.0 + i * 0.4, "plot": GRACE + 20.0 * i, "stole": 0, "lost": 0, "won": 0, "snake": -1.0, "worth": 0, "grudge": {}, "deal_t": 0.0})
	for i in list.size(): sims.append(_found(i))
	for i in list.size(): var z: PackedByteArray = sims[i].zone; for j in z.size(): if z[j] == 1: ground[j] = sims[i].terrain[j]
	for s in sims: s.terrain = ground.duplicate(); s._grid(); s._where_n = Vector2i(-1, -1)
	_grids(); _pitch()
func _spots() -> void:
	var c := Vector2(size, size) * 0.5; var kinds := ["rock", "oak", "salt", "gold"]; var n := homes.size()
	spots.append({"id": 1, "k": "gold", "pos": c.floor() + Vector2(0.5, 0.5), "own": -1, "cap": 0.0, "by": -1})
	for i in (n if n > 2 else 1):
		var a: Vector2 = homes[i]; var b: Vector2 = homes[(i + 1) % n]; var p := (a + b) * 0.5; p = p.lerp(c, 0.42)
		if n == 2: p = c + (b - a).orthogonal().normalized() * 26.0
		spots.append({"id": spots.size() + 1, "k": kinds[i % 4], "pos": p.floor() + Vector2(0.5, 0.5), "own": -1, "cap": 0.0, "by": -1})
	if n == 2: spots.append({"id": spots.size() + 1, "k": "oak", "pos": (c - (homes[1] - homes[0]).orthogonal().normalized() * 26.0).floor() + Vector2(0.5, 0.5), "own": -1, "cap": 0.0, "by": -1})
func _lay() -> void:
	ground.resize(size * size); var r := dice
	var n1 := FastNoiseLite.new(); n1.seed = r.randi() % 9999; n1.frequency = 0.045; n1.fractal_octaves = 3
	var n2 := FastNoiseLite.new(); n2.seed = r.randi() % 9999; n2.frequency = 0.08; n2.fractal_octaves = 3
	for y in size: for x in size:
		var p := Vector2(x + 0.5, y + 0.5); var edge := minf(minf(p.x, p.y), minf(size - p.x, size - p.y)); var n := n1.get_noise_2d(x, y); var q := n2.get_noise_2d(x, y); var ds := 1e9
		for h in homes: ds = minf(ds, p.distance_to(h))
		var t := Sim.GRASS
		if n < -0.27 and ds > 13.0: t = Sim.WATER
		elif n < -0.21 and ds > 12.5: t = Sim.SAND
		elif q > 0.32 and ds > 15.0: t = Sim.ROCK
		elif q < -0.11 and ds > 9.0 and r.randf() < 0.6: t = Sim.TREE
		elif ds > 8.0 and r.randf() < 0.035: t = Sim.TREE
		if edge < 2.6 + n * 2.0: t = Sim.TREE if r.randf() < 0.75 else Sim.ROCK
		if edge < 1.2: t = Sim.ROCK
		ground[y * size + x] = t
	var c: Vector2 = spots[0].pos
	for h in homes: _trail(h, c)
	for sp in spots.slice(1):
		var near := homes.duplicate(); near.sort_custom(func(a, b): return a.distance_to(sp.pos) < b.distance_to(sp.pos)); for h in near.slice(0, 2): _trail(h, sp.pos)
	for sp in spots: _dab(sp.pos, 4.4, Sim.GRASS)
	for sp in spots:      # and what it is that everybody wants
		if sp.k in ["rock", "oak"]: for i in 9: var a := i * TAU / 9.0 + 0.3; var t := Vector2i(sp.pos + Vector2.from_angle(a) * 3.6); ground[t.y * size + t.x] = Sim.ROCK if sp.k == "rock" else Sim.TREE
func _dab(p: Vector2, r: float, g: int, soft := false) -> void:
	for y in range(int(p.y - r), int(p.y + r) + 1): for x in range(int(p.x - r), int(p.x + r) + 1):
		if x < 2 or y < 2 or x >= size - 2 or y >= size - 2 or Vector2(x + 0.5, y + 0.5).distance_to(p) > r: continue
		if not soft or not ground[y * size + x] in [Sim.PATH]: ground[y * size + x] = g
func _trail(a: Vector2, b: Vector2) -> void:
	var bend := (b - a).orthogonal() * dice.randf_range(-0.13, 0.13); var n := int(a.distance_to(b) * 2.0); var pts: Array = []
	for i in n + 1: var f := float(i) / n; pts.append(a.lerp(b, f) + bend * sin(f * PI) + Vector2(sin(f * 19.0), cos(f * 15.0)) * 1.1 * sin(f * PI))
	for p in pts: _dab(p, 2.1, Sim.GRASS, true)
	for p in pts: if p.distance_to(a) > 5.0 and p.distance_to(b) > 4.0: _dab(p, 0.72, Sim.PATH)
func _grids() -> void:
	for g in [roads, lanes]:
		g.region = Rect2i(0, 0, size, size); g.diagonal_mode = AStarGrid2D.DIAGONAL_MODE_ONLY_IF_NO_OBSTACLES; g.default_compute_heuristic = AStarGrid2D.HEURISTIC_OCTILE; g.default_estimate_heuristic = AStarGrid2D.HEURISTIC_OCTILE; g.update()
		for y in size: for x in size:
			var t := ground[y * size + x]; g.set_point_solid(Vector2i(x, y), t in [Sim.WATER, Sim.ROCK, Sim.TREE, Sim.DITCH])
			if t == Sim.PATH: g.set_point_weight_scale(Vector2i(x, y), 0.75)
	for s in sims: for b in s.sites: block(s, b, true)
func holes() -> Array: return spots.map(func(s): return s.pos)
## Ground round the things everybody wants belongs to nobody
static func common(s: Sim, at: Array) -> void:
	for p in at: for y in range(-5, 6): for x in range(-5, 6):
		var t := Vector2i(p) + Vector2i(x, y); if s.in_map(t) and Vector2(x, y).length() < 5.0: s.zone[t.y * D.S + t.x] = 0
func _new_sim(i: int) -> Sim: var s := Sim.new(); s.realm = self; s.settle_in(homes, i); common(s, holes()); return s
func _found(i: int) -> Sim:
	var s := _new_sim(i); s.next = i * IDS + 1; s.rng.seed = land * 31 + i; s.dice.seed = land * 17 + i; s.land = land
	s.gold = LAND.gold; s.wood = 60; s.stone = 24; s.terrain = ground.duplicate(); s.fog.resize(size * size); s.fog.fill(0); s.start = homes[i]; s.den = homes[i]; s.far = homes[i]; s.realm = null
	s._outcrops(); var h: Array = []; var k := 0; var ring := [Vector2i(-1, -5), Vector2i(-6, -1), Vector2i(3, -4), Vector2i(-5, 4), Vector2i(4, 1), Vector2i(0, 5)]
	for t in LAND.have:
		var b: Site = null
		while b == null and k < 120: var o: Vector2i = ring[k] if k < 6 else Vector2i(s.rng.randi_range(-8, 8), s.rng.randi_range(-8, 8)); k += 1; b = s._put(t, Vector2i(s.start) + o, true)
		if b and t == "hut": h.append(b)
	for j in 4:
		var a := s._folk(false, s.start + Vector2(s.rng.randf_range(-3, 3), 2)); var b := s._folk(true, s.start + Vector2(s.rng.randf_range(-3, 3), 2))
		if j < D.COUPLES.size(): a.name = D.COUPLES[j][0]; b.name = D.COUPLES[j][1]
		a.age = s.rng.randf_range(18, 26); b.age = s.rng.randf_range(18, 26); a.mum = -10 - j * 2; b.mum = -11 - j * 2; a.look = s.rng.randi() % 1000
		if j < h.size(): a.mate = b.id; b.mate = a.id; a.home = h[j].id; b.home = h[j].id
	for j in LAND.cows: var c := s._spawn("cow", s._free_near(s.start + Vector2.from_angle(s.rng.randf() * TAU) * s.rng.randf_range(6, 10))); c.look = s.rng.randi() % 3
	s._reveal(s.start, 15); s._explore(); s._pets(); s.most = s.folk().size(); s.realm = self; return s
## The bandits need somewhere to live, well away from everybody
func _pitch() -> void:
	var best := Vector2(-1, -1); var bd := 0.0
	for i in 260:
		var p := Vector2(dice.randf_range(8, size - 8), dice.randf_range(8, size - 8)).floor() + Vector2(0.5, 0.5); var d := 1e9; var t := Vector2i(p)
		if roads.is_point_solid(t) or roads.is_point_solid(t + Vector2i(0, 1)): continue
		for h in homes: d = minf(d, p.distance_to(h))
		for s in spots: d = minf(d, p.distance_to(s.pos) * 1.7)
		if camp.has("pos"): d = minf(d, p.distance_to(camp.pos) * 1.4)
		if d > bd and roads.get_id_path(t, Vector2i(spots[0].pos)).size(): bd = d; best = p
	if best.x < 0: camp = {}; return
	camp = {"pos": best, "hp": 800.0, "next": GRACE + 120.0 if time < GRACE else time + 200.0, "back": 0.0, "n": camp.get("n", 0) + 1}
	for y in range(-2, 4): for x in range(-2, 4): var t := Vector2i(best) + Vector2i(x, y); if ground[t.y * size + t.x] in [Sim.TREE, Sim.ROCK]: turf(null, t, Sim.GRASS)

# ------------------------------------------------------------------ what one village does that the others should know about

func turf(from: Sim, t: Vector2i, g: int) -> void:
	ground[t.y * size + t.x] = g; turfs.append([t, g]); var no := g in [Sim.WATER, Sim.ROCK, Sim.TREE, Sim.DITCH]
	for a in [roads, lanes]: a.set_point_solid(t, no)
	for s in sims: if s != from: s.terrain[t.y * size + t.x] = g; if s.ours(t): s._a.set_point_solid(t, no)
func block(_s: Sim, b: Site, on: bool) -> void:
	for y in b.h: for x in b.w:
		var t := b.tile + Vector2i(x, y); if not Rect2i(0, 0, size, size).has_point(t): continue
		if b.type in ["field", "green"]: continue
		roads.set_point_solid(t, on and b.ajar <= 0.0); if b.type != "gate": lanes.set_point_solid(t, on)

func sim(i: int) -> Sim: return sims[i] if i >= 0 and i < sims.size() else null
func owner_of(id: int) -> int: return id / IDS if id / IDS < sims.size() else -1
func man(id: int) -> U: return wild.get(id) if wild.has(id) else (sims[owner_of(id)].unit(id) if owner_of(id) >= 0 else null)
func tell(i: int, tx: String, kind := "", at := Vector2(-1, -1)) -> void: if i >= 0 and i < sims.size(): sims[i].note(tx, kind, at)
func shout(tx: String, kind := "") -> void:
	for i in sims.size(): tell(i, tx, kind)
	said.append(tx); if said.size() > 20: said.pop_front()
func town(i: int) -> String: return who[i].place if i >= 0 else "the bandits"

# ------------------------------------------------------------------ who is on what terms with whom

static func key(a: int, b: int) -> String: return "%d,%d" % [mini(a, b), maxi(a, b)]
func terms(a: int, b: int) -> String: return rel.get(key(a, b), {}).get("k", "") if a >= 0 and b >= 0 else "war"
func warring(a: int, b: int) -> bool: return a != b and (a < 0 or b < 0 or terms(a, b) == "war" and time >= rel[key(a, b)].t)
func friends(a: int, b: int) -> bool: return a == b or a >= 0 and b >= 0 and (terms(a, b) == "ally" or who[a].lord == b or who[b].lord == a)
func set_terms(a: int, b: int, k: String, t := 0.0) -> void:
	if k == "": rel.erase(key(a, b))
	else: rel[key(a, b)] = {"k": k, "t": t}
func revenge(a: int, b: int) -> bool: return feuds.get("%d,%d" % [b, a], -1.0) > time      # may a get their own back on b?
func title(i: int) -> String:
	var w: Dictionary = who[i]
	if w.snake > time: return "Backstabber"
	if w.terror >= 60: return "Ruthless Warlord"
	if w.terror >= 28 and w.terror > w.trade: return "Known Thief"
	if w.trade >= 55: return "Wealthy Merchant"
	if w.trade >= 18: return "Peaceful Trader"
	return "Bit of a Nuisance" if w.terror >= 10 else "Nobody Much"
func worth(i: int) -> int:
	var s: Sim = sims[i]; var n := s.gold + s.wood + s.stone * 1.5 + s.meals() * 2.0 + s.folk().size() * 20.0 + s.army().size() * 30.0
	for b in s.sites: if b.done: n += D.B[b.type].cost + D.B[b.type].wood + D.B[b.type].stone
	for u in s.units: if u.alive and u.kind in D.STOCK: n += 18.0
	for p in spots: if p.own == i: n += 150.0
	return int(n)
const HOSTILE := ["raid", "rustle", "sabotage", "attack"]
## Why not, or "" if you may
func may(a: int, b: int, k: String) -> String:
	if a == b: return "That is your own village"
	if b < 0 or b >= sims.size(): return "There is nobody there"
	if k in HOSTILE or k == "spy":
		if time < GRACE: return "It is too early for that. Everybody is still unpacking: %d seconds" % int((GRACE - time) / PACE)
		if terms(a, b) == "ally": return "You are friends. You would have to betray them first"
		if who[b].lord == a: return "They already pay you. Leave them something to pay with"
		if who[a].lord == b: return "You answer to them. Rebel first"
		if terms(a, b) == "truce" and k != "spy": return "There is a truce"
		if who[b].shield > time and k != "spy" and not (k == "attack" and warring(a, b)): return "They have only just been robbed. Give them %d seconds" % int((who[b].shield - time) / PACE)
		if k == "attack" and not warring(a, b): return "Declare war first" if terms(a, b) != "war" else "The war has not started yet. Manners"
	if k == "guard" and not friends(a, b): return "They would want to be friends first"
	return ""

# ------------------------------------------------------------------ the clock

## One village at a time, so that no one moment has all the work in it
func advance(dt: float) -> void:
	if shut: return
	D.S = size; acc = minf(acc + dt * PACE, 0.5); var bit := Sim.TICK / (sims.size() + 1)
	while acc >= bit:
		acc -= bit
		if phase < sims.size(): _village(phase)
		else: _between(Sim.TICK)
		phase = (phase + 1) % (sims.size() + 1)
func _village(i: int) -> void:
	var s: Sim = sims[i]
	for id in stand:
		var q: Dictionary = stand[id]; if q.v != i: continue
		var u := man(id); if u and u.alive: q.p.hp = u.hp; q.p.pos = u.pos; q.p.face = u.face; q.p.anim = u.anim; q.p.carry = u.carry
	s.step(Sim.TICK)
	for id in stand.keys():
		var q: Dictionary = stand[id]; if q.v != i: continue
		var u := man(id); if u == null: continue
		if q.p.hp < u.hp: u.hp = q.p.hp; u.hit = 0.25
		if not q.p.alive or q.p.hp <= 0: Party.fell(self, u, i); stand.erase(id)
func _between(dt: float) -> void:
	time += dt; Party.tick(self, dt)
	slow -= dt
	if slow > 0: return
	slow = 0.5; _towers(); _spot_tick(0.5); _relations(); _bandits(); _happen(); _tribute(0.5); _rescue()
	for i in sims.size():
		var w: Dictionary = who[i]; if int(time * 2.0) % 4 == i % 4: w.worth = worth(i)
		if not w.on: w.gone += 0.5
		if w.ai != "" or not w.on and w.gone > 45.0: Rival.think(self, i, 0.5)
		w.terror = maxf(0.0, w.terror - 0.012); w.trade = maxf(0.0, w.trade - 0.006)
	_victory()

# ---- towers and guard posts
func _towers() -> void:
	for i in sims.size():
		var s: Sim = sims[i]
		for b in s.sites: if b.ajar > 0.0 and time > b.ajar: b.ajar = 0.0; block(s, b, true); s.note("Somebody has noticed that the gate was open, and shut it.", "", b.mid())
		var here := stand.keys().filter(func(q): return stand[q].v == i and stand[q].p.alive); if here.is_empty(): continue
		for b in s.sites:
			if not b.done or b.fell or not b.type in ["watch", "post"]: continue
			var id := -1; var bd := 8.5 if b.type == "watch" else 13.0; b.raw -= 0.5
			for q in here: if stand.has(q): var d: float = stand[q].p.pos.distance_to(b.mid()); if d < bd: bd = d; id = q
			if b.raw > 0 or id < 0: continue
			var u := man(id); if u == null or not u.alive: continue
			if b.type == "post":
				b.raw = 6.0; if s.rally(stand[id].p.id) > 0: s.ev("bell", {"at": b.mid()})
				continue
			b.raw = 1.5; u.hp -= dice.randf_range(9, 14); u.hit = 0.25; stand[id].p.hp = u.hp; s.ev("arrow", {"from": b.mid(), "at": u.pos}); _echo(u, "arrow", {"from": b.mid(), "at": u.pos})
			if u.hp <= 0: stand[id].p.alive = false; Party.fell(self, u, i); stand.erase(id)
func _echo(u: U, e: String, d: Dictionary) -> void: var o := owner_of(u.id); if o >= 0: sims[o].ev(e, d.duplicate())

# ---- what everybody wants
func _spot_tick(dt: float) -> void:
	for sp in spots:
		var there := {}
		for p in parties: if p.st == "do" and p.kind == "hold": for u in p.men: if u.alive and u.pos.distance_to(sp.pos) < 5.5: there[p.by] = there.get(p.by, 0) + 1
		var foes: bool = there.keys().any(func(a): return there.keys().any(func(b): return not friends(a, b)))
		if foes or there.is_empty(): continue
		var a: int = sp.own if there.has(sp.own) else there.keys()[0]
		if sp.own != a:
			sp.by = a; sp.cap += dt * mini(4, there[a]) / 26.0
			if sp.cap < 1.0: continue
			if sp.own >= 0: tell(sp.own, "%s have taken the %s off you." % [town(a), SPOTS[sp.k][0]], "bad", sp.pos)
			sp.own = a; sp.cap = 0.0; sp["t"] = 0.0; tell(a, "The %s is yours. Leave somebody there or it will not be." % SPOTS[sp.k][0], "good", sp.pos); sims[a].ev("built", {"id": -1, "at": sp.pos})
			for i in sims.size(): if i != a and sims[i].seen(Vector2i(sp.pos)): tell(i, "%s hold the %s." % [town(a), SPOTS[sp.k][0]])
		else:
			sp["t"] = sp.get("t", 0.0) + dt
			if sp.t >= 10.0: sp.t = 0.0; give(a, SPOTS[sp.k][1], SPOTS[sp.k][2] * mini(3, there[a])); sims[a].ev("float", {"at": sp.pos, "text": "+%d %s" % [SPOTS[sp.k][2] * mini(3, there[a]), SPOTS[sp.k][1]]})
	for sp in spots:      # nobody there, so it is nobody's again before long
		if sp.own >= 0 and not parties.any(func(p): return p.by == sp.own and p.kind == "hold" and p.st in ["go", "do"] and p.spot == sp.id):
			sp["idle"] = sp.get("idle", 0.0) + dt; if sp.idle > 40.0: tell(sp.own, "Nobody is minding the %s, so it is anybody's." % SPOTS[sp.k][0], "bad", sp.pos); sp.own = -1; sp.idle = 0.0
		else: sp["idle"] = 0.0
func give(i: int, res: String, n: int) -> void:
	var s: Sim = sims[i]
	if n <= 0: return
	if res != "meals": s.set(res, s.get(res) + n); return
	for k in ["granary", "bakery", "coop", "dairy", "smoke", "sty"]:
		var l := s.of(k); if l.size(): l.sort_custom(func(a, b): return a.stock < b.stock); l[0].stock += n; return
	s.gold += n * 2
func has(i: int, res: String) -> int: return sims[i].meals() if res == "meals" else sims[i].get(res)
func take(i: int, res: String, n: int) -> int:
	var s: Sim = sims[i]; n = mini(n, has(i, res)); if n <= 0: return 0
	if res != "meals": s.set(res, s.get(res) - n); return n
	var left := n
	while left > 0:
		var l := s.sites.filter(func(b): return b.stock > 0); if l.is_empty(): break
		l.sort_custom(func(a, b): return a.stock > b.stock); var k := mini(left, ceili(l[0].stock * 0.5)); l[0].stock -= k; left -= k
	return n - left
## How much of it may still be stolen from there. A place is never cleaned out, and there is always enough left for tea
func spare(i: int, res: String) -> int:
	var l: Array = taken.get("%d,%s" % [i, res], []).filter(func(q): return time - q[0] < TEN); var gone := 0; for q in l: gone += q[1]
	var now := has(i, res); var floor_ := {"gold": 25, "wood": 10, "stone": 5, "meals": sims[i].folk().size()}[res] as int
	return maxi(0, mini(int((now + gone) * CAP) - gone, now - floor_))
func rob(i: int, res: String, n: int) -> int:
	n = take(i, res, mini(n, spare(i, res))); if n > 0: taken.get_or_add("%d,%s" % [i, res], []).append([time, n]); who[i].lost += n
	return n

# ---- wars start, truces end, offers go off
func _relations() -> void:
	for k in rel.keys():
		var r: Dictionary = rel[k]
		if r.k == "truce" and time > r.t: rel.erase(k); var ab: PackedStringArray = k.split(","); tell(int(ab[0]), "The truce with %s is over. It was nice." % town(int(ab[1]))); tell(int(ab[1]), "The truce with %s is over. It was nice." % town(int(ab[0])))
		if r.k == "war" and not r.get("told", false) and time >= r.t: r["told"] = true; var ab: PackedStringArray = k.split(","); shout("%s and %s are at war. Bring a hat." % [town(int(ab[0])), town(int(ab[1]))], "bad")
	for o in offers.duplicate(): if time > o.t + 75.0: offers.erase(o); if o.k == "trade" and o.by >= 0: tell(o.by, "%s did not answer. The offer has gone off." % town(o.to))
	for k in feuds.keys(): if feuds[k] < time: feuds.erase(k)
	for p in stand.keys(): if man(p) == null: stand.erase(p)
func _tribute(dt: float) -> void:
	for i in sims.size():
		var w: Dictionary = who[i]; if w.lord < 0: continue
		w.lord_t += dt
		if int(w.lord_t / 60.0) != int((w.lord_t - dt) / 60.0): var n := take(i, "gold", int(sims[i].gold * 0.10)); if n > 0: give(w.lord, "gold", n); tell(i, "%s have been for their tenth. %d gold." % [town(w.lord), n], "coin"); tell(w.lord, "%s have paid you %d gold, in small coins, slowly." % [town(i), n], "coin")
## Nobody is ever out. A village with next to nobody in it gets some more, and a bit of help
func _rescue() -> void:
	for i in sims.size():
		var s: Sim = sims[i]; var n := s.folk().size(); var w: Dictionary = who[i]
		if n > 4 or time < w.get("saved", 0.0): continue
		w["saved"] = time + 75.0; w.shield = maxf(w.shield, time + SHIELD)
		for girl in [false, true]: var v := s._folk(girl, s.start + Vector2(1 if girl else 0, 3)); v.age = 19.0; v.mum = -100 - v.id
		if s.gold < 80: s.gold = 80
		if s.wood < 40: s.wood = 40
		if s.meals() < 6: give(i, "meals", 8)
		if s.of("well", false).is_empty(): s.gold += 35; s.stone += 8
		tell(i, "Word has got round that you could use a hand. Two people have come with a wheelbarrow, and the neighbours have sent wood, a pie and advice.", "good", s.start)
func conquer(a: int, b: int) -> void:
	var w: Dictionary = who[b]; var old: int = w.lord
	for i in sims.size(): if who[i].lord == b: who[i].lord = a; who[i].lord_t = 0.0; tell(i, "%s have fallen, so you answer to %s now. Same turnips, different flag." % [town(b), town(a)], "bad")
	if who[a].lord == b: who[a].lord = -1
	w.lord = a; w.lord_t = 0.0; w.shield = time + SHIELD * 2.0; who[a].won += 1; who[a].terror = minf(100.0, who[a].terror + 22.0); rel.erase(key(a, b)); _claim(a, b)
	for r in ["gold", "wood", "stone"]: give(a, r, rob(b, r, 999))
	shout("%s have fallen to %s. They keep their houses, their cows and their opinions, and pay a tenth." % [town(b), town(a)], "bad"); sims[a].ev("horn", {"at": homes[b]}); sims[b].ev("horn", {"at": homes[b]})
	if old >= 0 and old != a: tell(old, "%s do not pay you any more. They pay %s." % [town(b), town(a)], "bad")
func _claim(a: int, b: int) -> void:
	for q in bounties.duplicate(): if q.on == b and q.by != a: bounties.erase(q); give(a, "gold", q.gold); shout("%s have been paid %d gold for sorting out %s." % [town(a), q.gold, town(b)], "coin")

# ---- things that just happen
const SKIES := {"dry": ["It has not rained for days. The wheat is sulking and everybody is thirsty.", 110.0], "frost": ["A hard frost. The hens have stopped laying and started complaining.", 90.0], "fine": ["Perfect weather. The wheat is shooting up, and so are the weeds.", 110.0]}
func _happen() -> void:
	if sky.k != "" and time > sky.t: sky.k = ""; for s in sims: s.clime = {"crop": 1.0, "egg": 1.0, "thirst": 1.0}
	if time > next_mkt:
		next_mkt = time + 25.0
		for r in market: market[r] = clampf(market[r] + dice.randf_range(-0.35, 0.35) + ({"wood": 3.0, "stone": 4.0, "meals": 3.0}[r] - market[r]) * 0.12, 1.5, 9.0)
	if time < next_ev: return
	next_ev = time + dice.randf_range(110.0, 190.0)
	match ["dry", "frost", "fine", "wolves", "wolves", "short", "short", "crows", "bolt", "herd"][dice.randi() % 10]:
		"dry": _weather("dry", {"crop": 0.35, "egg": 0.9, "thirst": 1.35})
		"frost": _weather("frost", {"crop": 0.7, "egg": 0.35, "thirst": 1.0})
		"fine": _weather("fine", {"crop": 1.9, "egg": 1.25, "thirst": 1.0})
		"short": var r: String = ["wood", "stone", "meals"][dice.randi() % 3]; market[r] = minf(9.0, market[r] * 2.2); shout("There is no %s to be had anywhere. The pedlar is asking %d gold for it and looking pleased." % [{"wood": "timber", "stone": "stone", "meals": "food"}[r], ceili(market[r])], "bad")
		"crows":
			for s in sims:
				var hit := false
				for f in s.of("field"):
					for i in f.crop.size(): if f.crop[i] > 0 and dice.randf() < 0.3: f.crop[i] = -1.0; hit = true
				if hit: s.note("Crows. Hundreds of them. They have had a third of the wheat and none of the blame.", "bad", s.of("field")[0].mid())
		"wolves":
			if time < 150.0: return
			var i := dice.randi() % sims.size(); var s: Sim = sims[i]; var p := Vector2(-1, -1)
			for k in 60: var q: Vector2 = homes[i] + Vector2.from_angle(dice.randf() * TAU) * dice.randf_range(18, 26); if s.ours(Vector2i(q)) and s.open(Vector2i(q)) and s._reach(q, s.start): p = q; break
			if p.x < 0: return
			s.den = p; for k in clampi(s.folk().size() / 9, 1, 4): s._spawn("wolf", p)
			s.ev("howl"); s.note("Wolves. They have come for a cow, and they are not fussy about what else.", "bad", p)
		"bolt":
			var i := dice.randi() % sims.size(); var s: Sim = sims[i]; var l := s.sites.filter(func(b): return b.done and b.fire <= 0 and not b.type in Doom.SPARE and not b.type in D.WALLS); if l.size() < 6 or time < GRACE: return
			var b: Site = l[dice.randi() % l.size()]; s.ev("zeus", {"at": b.mid(), "y": 2.0}); Doom.light(s, b, 0.4)
		"herd":
			var s: Sim = sims[0]
			for o in sims: if o.cows().size() < s.cows().size(): s = o
			for k in 2: var c := s._spawn("cow", s._free_near(s.start + Vector2.from_angle(dice.randf() * TAU) * 9.0)); c.look = dice.randi() % 3
			s.note("Two cows have wandered in with no name on them. Finders keepers.", "good", s.start)
func _weather(k: String, c: Dictionary) -> void:
	sky = {"k": k, "t": time + SKIES[k][1]}; shout(SKIES[k][0], "good" if k == "fine" else "bad"); for s in sims: s.clime = c.duplicate()
func _bandits() -> void:
	if camp.is_empty(): return
	if camp.hp <= 0:
		if time > camp.back: _pitch(); if camp.size(): shout("The bandits have found somewhere new to live. Nobody has said where.", "bad")
		return
	if time < camp.next: return
	camp.next = time + dice.randf_range(170.0, 260.0)
	if parties.filter(func(p): return p.by < 0).size() >= 2: return
	var l := range(sims.size()).filter(func(i): return who[i].shield < time and sims[i].folk().size() > 7); if l.is_empty(): return
	l.sort_custom(func(a, b): return who[a].worth > who[b].worth); var v: int = l[0] if dice.randf() < 0.5 else l[dice.randi() % l.size()]
	Party.bandits(self, v, clampi(1 + int(time / 420.0) + sims[v].folk().size() / 12, 2, 7)); tell(v, "Bandits have been seen on the road, counting on their fingers. They are coming here.", "bad", camp.pos)

# ------------------------------------------------------------------ the end of it

func _victory() -> void:
	if over.size() or mode == "sandbox": return
	var n := sims.size()
	if mode == "conquest":
		for i in n:
			if who[i].lord >= 0: continue
			var under := range(n).filter(func(j): return who[j].lord == i).size(); var pals := range(n).filter(func(j): return j != i and who[j].lord < 0 and terms(i, j) == "ally").size()
			if under >= 1 and under + pals == n - 1 and pals <= under: _win(i, "%s have conquered the lot. Everybody pays %s now, even the ones who say they do not." % [town(i), who[i].name])
	else:
		for i in n:
			var ok: bool = who[i].worth >= RICH and who[i].lord < 0
			if not ok: rich.erase(i); continue
			if not rich.has(i): rich[i] = 0.0; shout("%s are worth %d gold. If nobody stops them in the next three minutes they own the place." % [town(i), who[i].worth], "bad")
			rich[i] += 0.5
			if rich[i] >= RICH_FOR: _win(i, "%s have bought everything worth buying, including the referee." % town(i)); return
func _win(i: int, tx: String) -> void: over = {"who": i, "why": tx, "t": time, "pals": range(sims.size()).filter(func(j): return terms(i, j) == "ally" and who[j].lord < 0)}; shout(tx, "good"); for s in sims: s.ev("won", {"who": i})
func close() -> void:
	shut = true
	for s in sims: s.realm = null; s.bodies.s = null
	stand.clear(); parties.clear(); wild.clear()

# ------------------------------------------------------------------ what a player asks for. Nothing here trusts them

func _v(d: Dictionary, k: String) -> Vector2: var x = d.get(k); return Vector2(x) if (x is Vector2 or x is Vector2i) and is_finite(x.x) and is_finite(x.y) else Vector2(-1, -1)
func _t(d: Dictionary, k: String) -> Vector2i: return Vector2i(_v(d, k).clamp(Vector2(-1, -1), Vector2(size, size)))
func _i(d: Dictionary, k: String, no := -1) -> int: var x = d.get(k); return int(x) if x is int or x is float and is_finite(x) else no
func _ids(d: Dictionary) -> Array: var x = d.get("ids"); return x.filter(func(q): return q is int).slice(0, CROWD) if x is Array else []
func command(i: int, d: Dictionary) -> Dictionary:
	if i < 0 or i >= sims.size() or not d.get("c") is String: return {"err": "What?"}
	D.S = size; var s: Sim = sims[i]; var e := ""; var out := {}
	match d.c:
		"place", "plan":
			var k = d.get("k"); var turn := posmod(_i(d, "turn", 0), 4)
			if not k is String or not D.B.has(k) or not allowed(k): e = "Nobody here knows how to build that"
			elif d.c == "place": e = s.place(k, _t(d, "t"), turn)
			elif s.plans.size() < 12 and s.in_way(k, _t(d, "t"), turn).size(): s.plan(k, _t(d, "t"), turn)
		"walls":
			var k: String = "gate" if d.get("k") is String and d.k == "gate" else "wall"; var n := 0
			if d.get("ts") is Array: for t in d.ts.slice(0, 60): if t is Vector2i:
				var o := s.at(t); if k == "gate" and o and o.type == "wall" and s.short(k) == "": s.sell(o.id)      # a hole is made in it first
				e = s.place(k, t); if e == "": n += 1
			if n: e = ""
		"order": out = s.order(_ids(d), _v(d, "p"), _i(d, "u"), _i(d, "s"), _i(d, "i"))
		"train":
			var b := s.site(_i(d, "s")); var u := s.unit(_i(d, "u"))
			if b == null or not b.done or not D.TRAIN.has(b.type) or u and (u.away or u.kind != "folk"): e = "Nobody can be trained there"
			else: e = s.train(b.id, u.id if u else -1)
		"dismiss": if s.unit(_i(d, "u")) and s.unit(_i(d, "u")).kind == "folk" and not s.unit(_i(d, "u")).away: s.dismiss(_i(d, "u"))
		"sell": var b := s.site(_i(d, "s")); if b and (b.type != "hut" or not b.done or s.of("hut").size() > 1): s.sell(b.id)
		"fell":
			var b := s.site(_i(d, "s"))
			if b and d.get("on", true) and (b.type != "hut" or s.of("hut").size() > 1): Wreck.order(s, b)
			elif b: Wreck.leave(s, b)
		"turn": var b := s.site(_i(d, "s")); if b: e = s.turn_site(b)
		"sort": var b := s.site(_i(d, "s")); if b and b.type in D.PRETTY: b.sort = (b.sort + 1) % Flora.NAMES.size()
		"sow": s.set_sow(_i(d, "s"))
		"mark": if s.marks.size() < 200 or not d.get("on", true): s.mark(_t(d, "t"), bool(d.get("on", true)))
		"near": if d.get("k") in ["wood", "stone"]: s.mark_near(s.start, d.k, clampi(_i(d, "n", 5), 1, 8))
		"dig":
			var k: String = str(d.get("k", "")); if k in ["path", "unpath", "plant"] or not d.get("on", true): e = River.mark(s, _t(d, "t"), k, bool(d.get("on", true)))
		"dig_off": River.off(s, str(d.get("k", "path")))
		"ring": e = Doom.ring(s)
		"rebuild": Doom.rebuild(s)
		"cast": if d.get("k") is String and D.SPELL.has(d.k): e = s.cast(_i(d, "u"), d.k, _v(d, "p"))
		"rally": out = {"n": s.rally(_i(d, "u"))}
		"price": s.price = clampi(_i(d, "n", 1), 0, 3)
		"tax": s.tax = clampi(_i(d, "n", 0), 0, 3)
		"send": e = Party.send(self, i, d)
		"recall": for p in parties: if p.id == _i(d, "p") and p.by == i: Party.home(self, p)
		"trick": e = Party.trick(self, i, _i(d, "p"), str(d.get("k", "")))
		"accuse": e = Party.accuse(self, i, _i(d, "u"))
		"offer": e = offer(i, _i(d, "to"), d)
		"answer": e = answer(i, _i(d, "o"), bool(d.get("yes", false)))
		"war": e = declare(i, _i(d, "to"))
		"betray": e = betray(i, _i(d, "to"))
		"rebel": e = rebel(i)
		"bounty": e = bounty(i, _i(d, "to"), _i(d, "n", 0))
		"deal": e = deal(i, str(d.get("r", "")), _i(d, "n", 0))
		"quip": var q := _i(d, "n", 0); if q >= 0 and q < QUIPS.size() and time > who[i].get("quip", -9.0) + 4.0: who[i]["quip"] = time; for j in sims.size(): sims[j].ev("quip", {"from": i, "n": q})
		_: e = "What?"
	if e != "": return {"err": e}
	return out
const QUIPS := ["Nice cow. Shame if something happened to it.", "We come in peace. Mostly.", "That was not us. It was somebody who looks like us.", "Your cheese smells. We can smell it from here.", "Help!", "Sorry about the hut.", "You will regret that, once we have had lunch.", "Good game. Give back the pig."]
static func allowed(k: String) -> bool: return k in LAND.build or k in D.EXTRA or k in D.ALWAYS or k in ["mill", "smoke"]
func offer(a: int, b: int, d: Dictionary) -> String:
	if b < 0 or b >= sims.size() or a == b: return "There is nobody there"
	var k := str(d.get("k", "")); if not k in ["trade", "ally", "truce"]: return "What?"
	if offers.any(func(o): return o.by == a and o.to == b and o.k == k): return "They are still thinking about the last one"
	if k == "ally" and (terms(a, b) == "ally" or warring(a, b)): return "You are friends already" if terms(a, b) == "ally" else "You are at war. Ask for a truce first"
	if k == "truce" and terms(a, b) != "war": return "Nobody is fighting"
	if k != "trade" and (who[a].lord >= 0 or who[b].lord >= 0): return "That is for whoever is in charge to say"
	var o := {"id": next, "by": a, "to": b, "k": k, "t": time}
	if k == "trade":
		var g := str(d.get("give", "")); var w := str(d.get("want", "")); var gn := _i(d, "gn", 0); var wn := _i(d, "wn", 0)
		if not g in RES or not w in RES or g == w or gn < 1 or wn < 1 or gn > 500 or wn > 500: return "That is not a trade"
		if has(a, g) < gn: return "You have not got %d %s" % [gn, g]
		if warring(a, b): return "You are at war with them"
		o.merge({"give": g, "gn": gn, "want": w, "wn": wn})
	next += 1; offers.append(o); sims[b].ev("offer", {"o": o.id}); tell(b, {"trade": "%s would like to trade.", "ally": "%s want to be friends.", "truce": "%s would like to stop now."}[k] % town(a), "coin" if k == "trade" else "good"); return ""
func answer(b: int, id: int, yes: bool) -> String:
	for o in offers.duplicate():
		if o.id != id or o.to != b: continue
		offers.erase(o)
		if not yes: tell(o.by, "%s said no." % town(b), "bad"); return ""
		match o.k:
			"ally": if warring(o.by, b): return "You are at war"
			"truce": if terms(o.by, b) != "war": return ""
		match o.k:
			"ally": set_terms(o.by, b, "ally"); shout("%s and %s are friends now. There was cake." % [town(o.by), town(b)], "good"); Party.calm(self, o.by, b)
			"truce": set_terms(o.by, b, "truce", time + 240.0); shout("%s and %s have made it up, for now." % [town(o.by), town(b)], "good"); Party.calm(self, o.by, b)
			"trade":
				if has(b, o.want) < o.wn: tell(o.by, "%s said yes, and then found they had none." % town(b), "bad"); return "You have not got %d %s" % [o.wn, o.want]
				var e := Party.cart(self, o); if e != "": tell(o.by, "%s said yes, but %s." % [town(b), e.to_lower()], "bad"); return "They have nobody to send"
				tell(o.by, "%s said yes. The cart is on its way." % town(b), "good")
		return ""
	return "Too late. The offer has gone"
func declare(a: int, b: int) -> String:
	if b < 0 or b >= sims.size() or a == b: return "There is nobody there"
	if time < GRACE: return "Let them unpack first"
	if terms(a, b) == "ally": return "You are friends. You would have to betray them first"
	if terms(a, b) == "truce": return "There is a truce"
	if terms(a, b) == "war": return "You already are"
	if who[a].lord >= 0: return "You answer to %s. Rebel first" % town(who[a].lord)
	if who[b].lord == a: return "They already pay you"
	if who[b].lord >= 0: b = who[b].lord; if terms(a, b) in ["ally", "truce"]: return "They belong to %s, who are your friends" % town(b)
	set_terms(a, b, "war", time + 30.0); who[a].terror = minf(100.0, who[a].terror + (3.0 if revenge(a, b) else 7.0)); shout("%s have declared war on %s. It starts in half a minute, so that everybody can find their boots." % [town(a), town(b)], "bad")
	for i in sims.size():      # their friends had better decide
		if i != a and i != b and terms(i, b) == "ally" and terms(i, a) == "": tell(i, "Your friends in %s are being attacked by %s. They are looking at you." % [town(b), town(a)], "bad")
	return ""
func betray(a: int, b: int) -> String:
	if terms(a, b) != "ally": return "You cannot betray somebody who was not expecting better"
	set_terms(a, b, ""); var w: Dictionary = who[a]; w.snake = time + 420.0; w.terror = minf(100.0, w.terror + 18.0); w.trade *= 0.5; feuds["%d,%d" % [a, b]] = time + REVENGE; Rival.sulk(self, b, a, 40.0)
	for i in sims.size(): if i != a and i != b: Rival.sulk(self, i, a, 10.0)
	Party.calm(self, a, b); shout("%s have betrayed %s. The cake was a lie." % [town(a), town(b)], "bad"); return ""
func rebel(i: int) -> String:
	var l: int = who[i].lord; if l < 0: return "Nobody is in charge of you"
	if who[i].lord_t < 150.0: return "Too soon. Give it %d seconds and find a pitchfork" % int((150.0 - who[i].lord_t) / PACE)
	who[i].lord = -1; set_terms(i, l, "war", time + 20.0); shout("%s have had enough of %s and thrown their flag in the pond." % [town(i), town(l)], "bad"); return ""
func bounty(a: int, b: int, n: int) -> String:
	if b < 0 or b >= sims.size() or a == b: return "There is nobody there"
	if n < 20: return "Nobody gets out of bed for less than 20 gold"
	if n > sims[a].gold: return "You have not got %d gold" % n
	sims[a].gold -= n; for q in bounties: if q.on == b and q.by == a: q.gold += n; shout("The price on %s has gone up to %d gold." % [town(b), q.gold], "coin"); return ""
	bounties.append({"on": b, "by": a, "gold": n}); shout("Somebody will pay %d gold to whoever robs or beats %s next." % [n, town(b)], "coin"); return ""
## The pedlar buys low and sells high, and has nine children to feed
func rate(i: int, res: String, buy: bool) -> float: var k: float = clampf(1.0 + (who[i].terror - who[i].trade) * 0.003, 0.8, 1.3); return market[res] * k if buy else market[res] * 0.5 / k
func deal(i: int, res: String, n: int) -> String:
	if not market.has(res) or n == 0 or absi(n) > 100: return "He has not got that"
	if n > 0:
		var c := ceili(rate(i, res, true) * n); if sims[i].gold < c: return "That costs %d gold" % c
		sims[i].gold -= c; give(i, res, n)
	else:
		if has(i, res) < -n: return "You have not got that much"
		take(i, res, -n); sims[i].gold += int(rate(i, res, false) * -n)
	market[res] = clampf(market[res] * (1.0 + n * 0.004), 1.5, 9.0); sims[i].ev("coin"); return ""

# ------------------------------------------------------------------ keeping it

const KEEP := ["size", "who", "time", "land", "mode", "ground", "homes", "spots", "camp", "rel", "offers", "bounties", "feuds", "taken", "intel", "market", "sky", "over", "rich", "next", "next_ev", "next_mkt", "turfs"]
func save() -> Dictionary:
	var d := {"v": 1, "sims": [], "wild": wild.values().map(func(u): return u.pack()), "parties": parties.map(func(p): var q: Dictionary = p.duplicate(true); q.men = p.men.map(func(u): return u.id); return q)}
	for k in KEEP: var x = get(k); d[k] = x.duplicate(true) if x is Dictionary or x is Array else x
	for s in sims: var q: Dictionary = s.save(); q.units = q.units.filter(func(u): return u.kind != "raider"); d.sims.append(q)
	return d
func restore(d: Dictionary) -> bool:
	if d.get("v", 0) != 1: return false
	for k in KEEP: set(k, d[k])
	D.S = size; dice.randomize()
	for i in d.sims.size():
		var s := _new_sim(i); s.realm = null; s.land = land; if not s.restore(d.sims[i]): return false
		s.realm = self; s.shut.clear(); sims.append(s)
	for x in d.wild: var u := U.unpack(U.new(), x) as U; wild[u.id] = u
	for p in d.parties: p.men = p.men.map(func(id): return man(id)).filter(func(u): return u != null); parties.append(p)
	for w in who: w.on = false; w.gone = 0.0
	_grids(); return true
