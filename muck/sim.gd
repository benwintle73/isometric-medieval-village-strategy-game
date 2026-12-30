class_name Sim
extends RefCounted
## All the rules. No drawing in here.

enum {GRASS, WATER, ROCK, TREE, SAND, PATH, BRIDGE, DITCH}
var digs := {}      # tile: dig, fill or bridge
var saps := {}      # tile: when that tree was planted, until it is full grown
var beds := {}      # dug and still dry: how full the rain has got it
var flow_t := 0.0
var dig_t := -1.0
var turns := {}      # which way each bridge runs
var cut_t := -999.0
var dug := {}       # tile: what it was before it was a river
const TICK := 0.1

var mission := 0
var free := false
var long := false                # the village that never ends
var land := 0                    # what its trees and stones were drawn from
var era := 0
var jobs: Array = []
var jobs_done := 0
var job_t := 4.0
var fix_t := 0.0
var lately: Array = []           # sorts of job not to ask for again just yet
var tally := {}                  # wood, stone, bread, weds
var rank := ""
var time := 0.0
var gold := 0
var wood := 40
var stone := 12
var doom := {}                   # what nature is up to. See Doom
var fly := {}                    # who the twister has got
var wave := -1.0                 # when a new age set out from the middle, until it has got everywhere
var marks := {}                  # tiles to be cleared by whoever is free
var plans: Array = []            # {type, tile}: goes up as soon as the ground is clear
var price := 1
var tax := 0
var units: Array = []
var sites: Array = []
var items: Array = []            # {id, t, pos, seen}
var graves: Array = []
var spared := {}
var famine := 0.0                 # nobody else starves before this
var got := {}                    # item type -> true
var kills := {}
var next := 1
var terrain := PackedByteArray()
var fog := PackedByteArray()
var result := ""
var why := ""
var events: Array = []
var raid_t := 0.0
var raid_n := 0
var bless := 0.0
var war := {}                    # them up the road. See War
var dead_n := -1                 # the last night looked at. See Dead
var feast := {}                  # what is being celebrated, and where. See Feast
var start := Vector2(16, 38)
var far := Vector2(42, 14)
var den := Vector2(50, 50)
var most := 0
var owed := 0
var named: Array = []            # which of the DAUGHTERS have been born
var earned := 0
var born := 0
var died := 0
var fog_dirty := true
var land_dirty := true
var rng := RandomNumberGenerator.new()
var _a: Ways
var bodies := Bodies.new()
var _byid := {}
var _sid := {}
var _slow := 0.0

## Havoc Mode: one of these for each village, on the same land. See Realm
var realm: Realm = null          # only where the rules are kept, never on anybody's screen
var homes: Array = []            # where every village on the map began
var slot := -1                   # and which of them this is
var zone := PackedByteArray()    # the land that is ours to build on and work
var others: Array = []           # everybody else's people that can be seen from here
var abroad: Array = []           # and their buildings
var _over := {}
var clime := {"crop": 1.0, "egg": 1.0, "thirst": 1.0}
var hard := 1                    # which of Quest.GRADES
var quest := {}                  # how the mission is going, if it is one of the sixty
func shared() -> bool: return homes.size() > 0
func soft() -> bool: return long or homes.size() > 0
const REACH := 29.0
func ours(t: Vector2i) -> bool: return zone.is_empty() or in_map(t) and zone[t.y * D.S + t.x] == 1
func settle_in(at_: Array, me: int) -> void:
	homes = at_; slot = me; zone.resize(D.S * D.S)
	for y in D.S: for x in D.S:
		var p := Vector2(x + 0.5, y + 0.5); var d := p.distance_to(homes[me]); var mine := d < REACH
		if mine: for i in homes.size(): if i != me and p.distance_to(homes[i]) < d + 2.0: mine = false; break
		zone[y * D.S + x] = int(mine)
func all_units() -> Array: return units if others.is_empty() else units + others
func neighbour(t: Vector2i) -> Site: return _over.get(t)      # whose building that is, if it is nobody here's
## The ground has changed, and everybody else had better know
func turf(t: Vector2i, g: int) -> void:
	terrain[t.y * D.S + t.x] = g
	if realm: realm.turf(self, t, g)
func m() -> Dictionary: return Realm.LAND if homes.size() else (Long.LAND if long else Quest.of(mission, hard))
func ev(e: String, d := {}) -> void:
	d["e"] = e
	events.append(d)
	if events.size() > 200: events.pop_front()
const SIP := ["beer", " gin", "brandy", "the one drink", "down our necks", "drunk", "kissed everybody"]      # not for the children, nor the daughters
const REST := 420000              # a line is left alone for seven minutes after anybody has said it
static var spoken := {}          # every line there is a recording of, once those have arrived
var _said := {}                  # line: when it was last heard, by the clock on the wall
## The lines of one age are shared out, one in three to each person, the same way the voices are recorded
static func knows(u: U, i: int) -> bool: return i % 3 == (u.id / 2) % 3
func _share(u: U, k: String) -> Array:
	var all: Array = Era.TALK.get(k, [])
	return all if k.ends_with("_kid") else range(all.size()).filter(func(i): return knows(u, i)).map(func(i): return all[i])
func _fresh(l: String) -> bool: return not _said.has(l) or Time.get_ticks_msec() - _said[l] > REST
func say(u: U, key: String, chance := 1.0, must := false) -> void:
	if rng.randf() >= chance: return
	var kid: bool = u.kind == "folk" and not u.grown()
	if kid and key in D.GROWN: key = "kid"
	var prim: bool = u.name in D.KIN
	if u.kind == "folk" and not kid:
		if u.merry > 0 and key in ["idle", "select", "order", "cold", "dear"] and rng.randf() < 0.7: key = "tipsy"
		elif feast.size() and key in ["idle", "select", "cold", "dear"] and rng.randf() < 0.5: var fk := Feast.key(self); if fk != "" and not (prim and fk == "valentine"): key = fk
	if prim and key in ["pub", "tipsy", "valentine"]: return
	if prim and key in ["love", "baby", "nookie", "pardon", "flirt", "coy", "sick_itch"]: return
	if prim and key == "pester": key = "select"
	var then: Array = _share(u, key if key in Era.THIRDS and not Era.TALK.has(Era.LETTER.get(era, "t") + "_" + key) else Era.LETTER.get(era, "t") + "_" + key)
	if spoken.size() and not key in Era.THIRDS: then = then.filter(func(l): return spoken.has(l))      # not until somebody has recorded it
	var all: Array = D.TALK.get(key, []) + ([] if prim and D.TALK.has(key) else D.TALK.get(key + ("_f" if u.girl else "_m"), []))
	if era < 0 and then.size(): all = []      # nobody in a cave says m'lord
	if kid or prim:
		var dry := func(l: String) -> bool: return not SIP.any(func(w): return w in l)
		then = then.filter(dry); all = all.filter(dry)
	if all.is_empty() and then.is_empty(): return
	var a := then.filter(_fresh); var b := all.filter(_fresh); var from := a if a.size() and (b.is_empty() or rng.randf() < 0.75) else b
	if from.is_empty():
		if not must and not key in ["select", "order", "pester"]: return      # better quiet than the same joke again
		from = then + all; from.sort_custom(func(x, y): return _said.get(x, 0) < _said.get(y, 0)); from = from.slice(0, 1)
	var tx: String = from[rng.randi() % from.size()]
	ev("say", {"id": u.id, "text": tx, "girl": u.girl, "kid": kid, "key": key, "must": must})
## One particular line
func tell(u: U, tx: String, key: String) -> void: ev("say", {"id": u.id, "text": tx, "girl": u.girl, "kid": false, "key": key, "must": true})
## told by whoever plays the lines, so only what was heard counts as used up
func heard(tx: String) -> void:
	_said[tx] = Time.get_ticks_msec()
func note(t: String, kind := "", at := Vector2(-1, -1)) -> void: ev("note", {"text": t, "kind": kind, "at": at})

# ------------------------------------------------------------------ the calendar

func day() -> int: return int(time / D.DAY)
func frac() -> float: return fposmod(time / D.DAY, 1.0)
func year() -> int: return int(time * D.AGE)
func count(k: String, n: int) -> void: tally[k] = tally.get(k, 0) + n
func season() -> int: return 3 if m().get("ever", false) else (day() / D.DAYS) % 4
func days_left() -> int: return m().get("from", 0) + m().by - day() if m().has("by") and not free else -1
func night() -> bool: return frac() > D.NIGHT
func year_part() -> float: return fposmod(time / D.YEAR, 1.0) if not m().get("ever", false) else 0.875

# ------------------------------------------------------------------ looking things up

func unit(id: int) -> U: return _byid.get(id)
func site(id: int) -> Site: return _sid.get(id)
func folk() -> Array: return units.filter(func(u): return u.kind == "folk" and u.alive)
func grown() -> Array: return units.filter(func(u): return u.kind == "folk" and u.alive and u.age >= D.ADULT)
func beasts() -> Array: return units.filter(func(u): return u.alive and u.kind in D.BEASTS)
func cows() -> Array: return _sort_of("cow").filter(func(u): return u.alive)
## Everybody of one kind, dead or alive, in order. What kind somebody is never changes, so it only has to be looked up again when units come or go
var _kin := {}
var _kin_n := Vector2i(-1, -1)
func _sort_of(k: String) -> Array:
	var n := Vector2i(units.size(), next)
	if n != _kin_n:
		_kin_n = n; _kin = {"beast": []}
		for u in units:
			if not _kin.has(u.kind): _kin[u.kind] = []
			_kin[u.kind].append(u)
			if u.kind in D.BEASTS: _kin.beast.append(u)
	return _kin.get(k, [])
func tame() -> int: return cows().filter(func(c): return c.home >= 0).size()
func of(t: String, done := true) -> Array: return sites.filter(func(s): return s.type == t and (s.done or not done))
func in_map(t: Vector2i) -> bool: return t.x >= 0 and t.y >= 0 and t.x < D.S and t.y < D.S
func ground(t: Vector2i) -> int: return terrain[t.y * D.S + t.x] if in_map(t) else ROCK
func seen(t: Vector2i) -> bool: return in_map(t) and fog[t.y * D.S + t.x] == 1
func at(t: Vector2i) -> Site:
	var n := Vector2i(sites.size(), next)
	if n != _where_n:
		if n.x != _where_n.x or sites.is_empty() or sites[-1] != _where_l:
			_where = {}
			for s in sites: for y in s.h: for x in s.w: _where[s.tile + Vector2i(x, y)] = s
		_where_n = n; _where_l = sites[-1] if sites.size() else null
	return _where.get(t)
var _where := {}                 # which building is on each tile, looked up again when one comes or goes
var _where_n := Vector2i(-1, -1)
var _where_l: Site = null
## In the endless village a hen house has to feed more people the more there are, or there would be nothing else in the place
var plenty := 1.0
var ate := 0                     # today
var made := 0
var larder: Array = []           # yesterday: [made, eaten]
func _plenty() -> void: plenty = clampf(folk().size() / 42.0, 1.0, [1.8, 2.2, 2.7, 3.2, 3.8][Long.k(era)]) if long else 1.0
func fed(n: int) -> int: var x := n * plenty; var i := int(x) + int(dice.randf() < x - int(x)); made += i; return i
## What everybody eats in a day, near enough
func need() -> int: return ceili(folk().size() * 0.9)
## Food only keeps so long. What is over a week's worth goes off a quarter at a time, or a big village has four thousand pies and no reason to do anything
func keeps() -> int: return (jobs.filter(func(j): return j.k == "meals").reduce(func(o, j): return maxi(o, int(j.n * 1.1)), maxi(60, need() * 7)) if long else int(m().get("rot", 1e6))) + Stores.holds(self)
func _stale() -> void:
	var never := Stores.smoked(self); var over := meals() - never - keeps()
	if not long and not m().has("rot") or over < (12 if long else 4): return
	var off := 0
	for s in sites: if s.stock > 3 and s.type != "smoke": var n := mini(s.stock - 3, int(ceil(float(over) * 0.25 * s.stock / maxi(1, meals() - never)))); s.stock -= n; off += n
	if off > 0 and time > rot: rot = time + D.DAY * 8.0; note("%d meals have gone off. There is more than anybody can eat. The pigs are delighted." % off, "coin")
var rot := 0.0                   # when to mention it again
## What it costs each season to keep the place standing and the soldiers in boots. Nothing while it is small, and never more than a quarter of what there is
func upkeep() -> int:
	if not long: return 0
	var n := maxi(0, sites.filter(func(s): return s.done).size() - 12)
	return mini(int((4.0 * pow(n, 1.5) + folk().filter(func(u): return u.job != "").size() * 8) * (1.0 + 0.15 * Long.k(era))), gold / 4)
func meals() -> int:
	var n := 0
	for s in sites: n += s.stock
	return n
func army() -> Array: return grown().filter(func(u): return u.job in ["soldier", "wizard", "priest"])
## What there is to go and fight, that anybody has seen: [the nearest of them, how many, how far from home], nearest first
func threats() -> Array:
	var o: Array = []
	var all := units.filter(func(b): return b.alive and b.kind in D.BEASTS and seen(Vector2i(b.pos)))
	all.sort_custom(func(a, b): return a.pos.distance_to(start) < b.pos.distance_to(start))
	for b in all:
		var near := o.filter(func(q): return q[0].kind == b.kind and q[0].pos.distance_to(b.pos) < 9.0)
		if near.size(): near[0][1] += 1
		else: o.append([b, 1, b.pos.distance_to(start)])
	return o
## The nearest edge of what anybody has seen that can be walked to
func unknown() -> Vector2:
	var all: Array = []
	for y in range(2, D.S - 2): for x in range(2, D.S - 2):
		var t := Vector2i(x, y)
		if seen(t) and open(t) and (not seen(t + Vector2i(1, 0)) or not seen(t + Vector2i(-1, 0)) or not seen(t + Vector2i(0, 1)) or not seen(t + Vector2i(0, -1))): all.append(t)
	var from: Vector2 = army()[0].pos if army().size() else start
	all.sort_custom(func(a, b): return from.distance_squared_to(Vector2(a)) < from.distance_squared_to(Vector2(b)))
	for t in all.slice(0, 40): if _reach(from, Vector2(t)): return Vector2(t) + Vector2(0.5, 0.5)
	return Vector2(-1, -1)
func pasture_room() -> Site:
	for s in of("pasture"): if herd(s).size() < 5: return s
	return null
func herd(s: Site) -> Array: var i := s.id; return _sort_of("cow").filter(func(u): return u.home == i and u.alive)

# ------------------------------------------------------------------ a new mission

func new_game(n: int, sd := -1, is_free := false, forever := false) -> void:
	mission = n
	free = is_free; long = forever; era = Long.FIRST if long else 0; D.S = Long.S if long else 56
	var d := m()
	rng.seed = d.seed if sd < 0 else sd
	land = rng.seed if long else int(d.seed)
	gold = d.gold; time = d.get("from", 0) * D.DAY
	if d.has("land"): Quest.draw(self, d)
	else: _make_land(d)
	if not d.get("land", {}).get("bare", false): _outcrops()
	var homes: Array = []
	var ring := [Vector2i(-1, -5), Vector2i(-6, -1), Vector2i(3, -4), Vector2i(-5, 4), Vector2i(4, 1), Vector2i(0, 5)]
	var k := 0
	for t in d.have:
		var s: Site = null
		while s == null and k < 80:
			var o: Vector2i = ring[k] if k < ring.size() else Vector2i(rng.randi_range(-8, 8), rng.randi_range(-8, 8))
			k += 1
			s = _put(t, Vector2i(start) + o if t != "fishing" else Vector2i(by_water(start + Vector2(o)) - Vector2.ONE), true)
		if s and t == "hut": homes.append(s)
	for i in maxi(d.men, d.women):
		var a := _folk(false, start + Vector2(rng.randf_range(-3, 3), rng.randf_range(-1, 3))) if i < d.men else null
		var b := _folk(true, start + Vector2(rng.randf_range(-3, 3), rng.randf_range(-1, 3))) if i < d.women else null
		if i < D.COUPLES.size():
			if a: a.name = D.COUPLES[i][0]
			if b: b.name = D.COUPLES[i][1]
		if a: a.age = rng.randf_range(18, 27); a.mum = -10 - i * 2
		if b: b.age = rng.randf_range(18, 27); b.mum = -11 - i * 2
		if a and b and i < homes.size():
			a.mate = b.id; b.mate = a.id
			a.home = homes[i].id; b.home = homes[i].id
	for i in d.cows + d.tame:
		var c := _spawn("cow", _free_near(start + Vector2.from_angle(rng.randf() * TAU) * rng.randf_range(6, 11)))
		c.look = rng.randi() % 3
	if d.has("find"): _item(d.find, far)
	var gn := 0
	for g in d.get("guard", []):
		var u := _spawn(g, _free_near(far + [Vector2(1.5, 2.0), Vector2(-2.8, 1.0), Vector2(0.5, -2.8)][gn % 3]))
		u.hold = u.pos; u.wait = -150.0 * gn if g == "giant" else 0.0; gn += 1      # brothers do not come to dinner on the same night
	for i in 5 if not d.has("chests") else 0:
		var p := _free_near(Vector2(rng.randf_range(5, D.S - 5), rng.randf_range(5, D.S - 5)))
		if p.distance_to(start) > 12: _item("chest", p)
	if d.get("maureen", false) and not long: Maureen.arrive(self)
	raid_t = (d.raid[1] * 1.15 if not long else 280.0) if d.has("raid") else 1e9
	_explore()
	_pets()
	most = folk().size()
	if d.has("land"): Quest.begin(self)

## There is always something to chop and something to dig close to home.
func _outcrops() -> void:
	var r := RandomNumberGenerator.new(); r.seed = int(start.x * 1000.0) + mission
	for k in [ROCK, TREE]:
		for i in 400:
			var t := Vector2i(start + Vector2.from_angle(r.randf() * TAU) * r.randf_range(9.0, 12.0)); var fine := true
			for y in range(-1, 3): for x in range(-1, 4): if ground(t + Vector2i(x, y)) != GRASS: fine = false
			if not fine: continue
			for q in [Vector2i(0, 0), Vector2i(1, 0), Vector2i(2, 0), Vector2i(0, 1), Vector2i(1, 1)]: terrain[(t.y + q.y) * D.S + t.x + q.x] = k
			break
	_grid()

func _noise(sd: int, f: float) -> FastNoiseLite:
	var n := FastNoiseLite.new()
	n.seed = sd; n.frequency = f; n.fractal_octaves = 3
	return n

func _make_land(d: Dictionary) -> void:
	terrain.resize(D.S * D.S)
	fog.resize(D.S * D.S)
	fog.fill(0); _looked.clear()
	start = Vector2(rng.randf_range(15, 19), rng.randf_range(34, 40))
	far = Vector2(rng.randf_range(40, 45), rng.randf_range(11, 16))
	if long: start = Vector2(D.S * 0.5 + rng.randf_range(-2, 2), D.S * 0.5 + rng.randf_range(-2, 2)); far = start + Vector2.from_angle(rng.randf() * TAU) * 38.0
	var room := 6.0 if long else 0.0      # a big village wants more level ground to begin with
	var a := _noise(rng.randi() % 9999, 0.045)
	var b := _noise(rng.randi() % 9999, 0.08)
	var trail: Array = []
	var bend := Vector2(rng.randf_range(-9, 9), rng.randf_range(-7, 7))
	for i in 81:
		var f := i / 80.0
		trail.append(start.lerp(far, f) + bend * sin(f * PI) + Vector2(sin(f * 19.0), cos(f * 15.0)) * 1.2 * sin(f * PI))
	var valley: bool = d.has("traps")
	for y in D.S:
		for x in D.S:
			var p := Vector2(x + 0.5, y + 0.5)
			var edge := minf(minf(p.x, p.y), minf(D.S - p.x, D.S - p.y))
			var n := a.get_noise_2d(x, y)
			var q := b.get_noise_2d(x, y)
			var ds := p.distance_to(start)
			var df := p.distance_to(far)
			var t := GRASS
			if n < -0.24 - room * 0.012 and ds > 9.5 + room: t = WATER
			elif n < -0.18 - room * 0.012 and ds > 9.0 + room: t = SAND
			elif q > 0.30 + room * 0.01 and ds > 13 + room * 0.5: t = ROCK
			elif q < -0.10 and ds > 7.5 and rng.randf() < 0.62: t = TREE
			elif ds > 6 and rng.randf() < 0.035: t = TREE
			if edge < 2.6 + n * 2.0: t = TREE if rng.randf() < 0.75 else ROCK
			var on := 99.0
			var far_on := 0.0
			for i in trail.size():
				var e: float = trail[i].distance_to(p)
				if e < on: on = e; far_on = i / 80.0
			if valley and far_on > 0.52 and on < 5.2 and on > 1.9 and df > 4.0: t = ROCK
			if on < (2.0 if not (valley and far_on > 0.52) else 1.9) or df < 4.2: t = PATH if on < 0.75 and ds > 3 else GRASS
			if edge < 1.2: t = ROCK
			terrain[y * D.S + x] = t
	_grid()
	if valley:
		var laid: Array = []
		for i in d.traps:
			for tries in 12:
				var p: Vector2 = trail[int(lerpf(0.56, 0.94, float(i) / d.traps) * 80)] + Vector2(rng.randf_range(-1.1, 1.1), rng.randf_range(-1.1, 1.1))
				var q := Vector2i(p)
				if laid.has(q) or _a.is_point_solid(q): continue
				_a.set_point_solid(q)      # once seen they are walked round, so there must always be a way round them all
				if not _reach(start, far): _a.set_point_solid(q, false); continue
				laid.append(q); _item("trap", Vector2(q) + Vector2(0.5, 0.5)); break
		for q in laid: _a.set_point_solid(q, false)
	for i in 200:
		den = Vector2(rng.randf_range(4, D.S - 4), rng.randf_range(4, D.S - 4))
		if den.distance_to(start) > 24 and den.distance_to(far) > 10 and ground(Vector2i(den)) == GRASS and _reach(den, start): break

func _grid() -> void:
	var far_off := zone.size() == terrain.size()
	_a = Ways.new()
	_a.region = Rect2i(0, 0, D.S, D.S)
	_a.diagonal_mode = AStarGrid2D.DIAGONAL_MODE_ONLY_IF_NO_OBSTACLES
	_a.default_compute_heuristic = AStarGrid2D.HEURISTIC_OCTILE
	_a.default_estimate_heuristic = AStarGrid2D.HEURISTIC_OCTILE
	_a.update(); _a.setup(D.S)
	for y in D.S: for x in D.S:
		var t := ground(Vector2i(x, y))
		if t in [WATER, ROCK, TREE, DITCH] or far_off and zone[y * D.S + x] == 0: _a.set_point_solid(Vector2i(x, y))
		elif t == PATH: easy(Vector2i(x, y))
	for s in sites: _block(s, true)
	for i in items: if i.t == "trap" and i.seen: _a.set_point_solid(Vector2i(i.pos))

## A path that somebody laid is quicker to walk on, so people will go a little out of their way for it
func easy(t: Vector2i) -> void: _a.set_point_weight_scale(t, 0.62 if ground(t) == PATH and laid.has(t) else 1.0)
var laid := {}      # tile -> what was there before
func _block(s: Site, on: bool) -> void:
	if realm: realm.block(self, s, on)
	if s.type in D.PENS:
		_a.fence(s, on)
		for u in units: if _crosses(u, s): u.path = []; u.goal = Vector2i(-1, -1)      # they may have been about to walk through where it now is
	if not on: shut.clear()
	for y in s.h: for x in s.w:
		var t := s.tile + Vector2i(x, y)
		if s.type in D.FLAT and on: _a.set_point_weight_scale(t, 5.0)
		elif s.type in D.FLAT: easy(t)
		else: _a.set_point_solid(t, on)

func _reach(p: Vector2, q: Vector2) -> bool:
	return not _a.get_id_path(Vector2i(p), Vector2i(q)).is_empty()
## The nearest open patch, w by h, with nothing tall between it and whoever is watching. -1, -1 if there is none
func stage(p: Vector2, w: int, h: int, r := 12) -> Vector2i:
	var o := Vector2i(p) - Vector2i(r, r); var n := r * 2 + w + 4; var sum := PackedInt32Array(); sum.resize((n + 1) * (n + 1)); var full := {}
	for s in sites: if s.type != "field": for y in range(s.tile.y, s.tile.y + s.h): for x in range(s.tile.x, s.tile.x + s.w): full[Vector2i(x, y)] = true
	for y in n: for x in n: var t := o + Vector2i(x, y); sum[(y + 1) * (n + 1) + x + 1] = sum[y * (n + 1) + x + 1] + sum[(y + 1) * (n + 1) + x] - sum[y * (n + 1) + x] + (1 if full.has(t) or not open(t) else 0)
	var count_ := func(x: int, y: int, a: int, b: int) -> int: return sum[(y + b) * (n + 1) + x + a] - sum[y * (n + 1) + x + a] - sum[(y + b) * (n + 1) + x] + sum[y * (n + 1) + x]
	for room in [2, 0]:
		var all: Array = []
		for y in r * 2: for x in r * 2: if count_.call(x, y, w + room, h + room) == 0: all.append(o + Vector2i(x, y))
		var c := p - Vector2(w, h) * 0.5; all.sort_custom(func(a, b): return c.distance_squared_to(Vector2(a)) < c.distance_squared_to(Vector2(b)))
		for t in all.slice(0, 4): if _reach(p if open(Vector2i(p)) else start, Vector2(t)): return t
	return Vector2i(-1, -1)
func open(t: Vector2i) -> bool: return in_map(t) and not _a.is_point_solid(t)
## Where trouble starts. If there is water all round the village it starts on the far side of it
func _out(p: Vector2) -> Vector2:
	var q := _free_near(p); if q.distance_to(p) < 14.0: return q
	for i in 200: q = p + Vector2.from_angle(i * 2.4) * 0.5 * sqrt(i); if open(Vector2i(q)) and at(Vector2i(q)) == null: return q
	return p
## Open ground by there, whether or not anybody could walk to it
func _near_open(p: Vector2) -> Vector2:
	for r in 60: var q := p + Vector2.from_angle(dice.randf() * TAU) * r * 0.12; if open(Vector2i(q)) and at(Vector2i(q)) == null: return q
	return p
func _free_near(p: Vector2) -> Vector2:
	var no := 0; var isle := {}      # after a few that cannot be reached it is worth finding out what can: water may be all round
	for r in 14:
		for i in 8 + r * 4:
			var q := p + Vector2.from_angle(rng.randf() * TAU) * r * 0.9
			if not open(Vector2i(q)) or at(Vector2i(q)) != null: continue
			if isle.size():
				if isle.has(Vector2i(q)): return q
				continue
			if _reach(q, start + Vector2(0, 1)): return q
			no += 1; if no == 4: isle = _isle(Vector2i(start + Vector2(0, 1)))
	return start
## Everywhere that can be walked to from there. It cuts no corners, the same as they do not
func _isle(from: Vector2i) -> Dictionary:
	var o := {from: true}; var q: Array = [from]; var i := 0
	if not open(from): return o
	while i < q.size():
		var t: Vector2i = q[i]; i += 1
		for d in [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]: if not o.has(t + d) and open(t + d): o[t + d] = true; q.append(t + d)
	return o

func _spawn(kind: String, p: Vector2) -> U:
	var u := U.new()
	u.id = next; next += 1
	u.kind = kind
	u.pos = p
	u.hp = u.top()
	u.think = rng.randf() * 0.5
	if kind == "cow": u.name = _cow_name()
	units.append(u)
	_byid[u.id] = u
	return u

func _folk(girl: bool, p: Vector2) -> U:
	var u := _spawn("folk", _free_near(p))
	u.girl = girl
	var used := folk().map(func(v): return v.name)
	var pool: Array = (D.GIRLS if girl else D.BOYS).filter(func(n): return not n in used)
	u.name = pool[rng.randi() % pool.size()] if pool.size() else (D.GIRLS if girl else D.BOYS)[rng.randi() % 20]
	var ours: Array = (D.LASSES if girl else D.LADS).filter(func(n): return not n in used)
	if ours.size() and dice.randf() < 0.3: u.name = ours[dice.randi() % ours.size()]
	u.look = rng.randi() % 1000
	u.food = rng.randf_range(65, 95); u.water = rng.randf_range(65, 95)
	return u

func _item(t: String, p: Vector2) -> void:
	items.append({"id": next, "t": t, "pos": p, "seen": t != "trap"})
	next += 1

func _put(type: String, t: Vector2i, done := false, turn := 0) -> Site:
	if can_place(type, t, done, false, turn) != "": return null
	var s := Site.new()
	var d: Dictionary = D.B[type]
	s.id = next; next += 1
	s.type = type; s.tile = t; s.turn = turn; var wide := Site.span(type, turn); s.w = wide.x; s.h = wide.y; s.hp = d.hp
	s.done = done or d.work == 0; s.style = era; s.begun = s.done
	if type == "field":
		for i in 16: s.crop.append(-1.0)
		s.sow = season() < 2
	if type == "coop" and done: s.stock = 7
	if type in D.PRETTY: s.sort = s.id % 7
	sites.append(s)
	_sid[s.id] = s
	_block(s, true)
	_keep_centre()
	return s

## Every path is measured from the middle of the village, so it has to stay walkable when somebody builds on it.
func _keep_centre() -> void:
	var free_ := func(t: Vector2i) -> bool: return open(t) and open(t + Vector2i(0, 1)) and at(t) == null and at(t + Vector2i(0, 1)) == null
	if open(Vector2i(start)) and open(Vector2i(start) + Vector2i(0, 1)): return
	var o: Array = []
	for y in range(-9, 10): for x in range(-9, 10): if free_.call(Vector2i(start) + Vector2i(x, y)): o.append(Vector2i(start) + Vector2i(x, y))
	o.sort_custom(func(a, b): return start.distance_squared_to(Vector2(a)) < start.distance_squared_to(Vector2(b)))
	var ppl := folk().filter(func(u): return open(Vector2i(u.pos)))
	for t in o: if ppl.is_empty() or _reach(ppl[0].pos, Vector2(t)): start = Vector2(t) + Vector2(0.5, 0.5); return

# ------------------------------------------------------------------ wood and stone

func res_at(t: Vector2i) -> String:
	if t.x < 2 or t.y < 2 or t.x >= D.S - 2 or t.y >= D.S - 2 or not ours(t): return ""
	match ground(t):
		TREE: return "wood"
		ROCK: return "" if m().has("traps") and Vector2(t).distance_to(far) < 24.0 else "stone"
	return ""
func mark(t: Vector2i, on := true) -> void:
	if on and res_at(t) != "" and seen(t): marks[t] = true
	elif not on:
		marks.erase(t)
		plans = plans.filter(func(p): return not Rect2i(p.tile, Site.span(p.type, p.get("turn", 0))).has_point(t))
## Marks the n nearest, and says how many it found
func mark_near(p: Vector2, kind: String, n: int) -> int:
	var all: Array = []
	for y in range(2, D.S - 2): for x in range(2, D.S - 2):
		var t := Vector2i(x, y)
		if res_at(t) == kind and seen(t) and not marks.has(t) and not saps.has(t): all.append(t)
	all.sort_custom(func(a, b): return p.distance_squared_to(Vector2(a)) < p.distance_squared_to(Vector2(b)))
	var got_ := 0
	for t in all.slice(0, 60):
		if got_ >= n: break
		if _stand(start, t).x >= 0: marks[t] = true; got_ += 1
	return got_
## Where to stand to get at it, or -1, -1
var shut := {}                   # trees nobody could get to, and when to try again: a hopeless search walks the whole map
func _stand(from: Vector2, t: Vector2i) -> Vector2i:
	if shut.get(t, 0.0) > time: return Vector2i(-1, -1)
	var o: Array = []
	for y in range(-1, 2): for x in range(-1, 2): if open(t + Vector2i(x, y)): o.append(t + Vector2i(x, y))
	o.sort_custom(func(a, b): return from.distance_squared_to(Vector2(a)) < from.distance_squared_to(Vector2(b)))
	for q in o.slice(0, 2): if Vector2i(from) == q or _reach(from, Vector2(q)): return q
	shut[t] = time + 12.0
	return Vector2i(-1, -1)
func _chopped_by_other(t: Vector2i, me: U) -> bool:
	return units.any(func(v): return v != me and v.kind == "folk" and v.alive and v.task.get("k", "") == "chop" and v.task.t == t)
func _next_res(u: U, p: Vector2, kind: String, r := 4) -> Vector2i:
	var o: Array = []; var c := Vector2i(p)
	for y in range(-r, r + 1): for x in range(-r, r + 1):
		var t := c + Vector2i(x, y)
		if res_at(t) == kind and seen(t) and not _chopped_by_other(t, u): o.append(t)
	o.sort_custom(func(a, b): return p.distance_squared_to(Vector2(a) + Vector2(0.5, 0.5)) < p.distance_squared_to(Vector2(b) + Vector2(0.5, 0.5)))
	for t in o.slice(0, 5): if _stand(u.pos, t).x >= 0: return t
	return Vector2i(-1, -1)
func _cleared(u: U, t: Vector2i, kind: String) -> void:
	turf(t, GRASS); _a.set_point_solid(t, false); marks.erase(t); shut.clear(); if not River.stuck(self): dig_t = time
	var got_: int = maxi(1, int(D.HAUL[kind] * clime.get("haul", 1.0) * River.size(self, t))); saps.erase(t); if Farm.hauls(self, Vector2(t)): got_ += got_ / 2
	set(kind, get(kind) + got_); count(kind, got_)
	var c := Vector2(t) + Vector2(0.5, 0.5)
	ev("felled", {"t": t, "at": c, "kind": kind, "dir": (c - u.pos).normalized()}); ev("float", {"at": c, "text": "+%d %s" % [got_, kind]})
	_try_plans()
func short(type: String) -> String:
	var d: Dictionary = D.B[type]
	if gold < price_of(type): return "That costs %d gold" % price_of(type)
	if wood < d.wood: return "That needs %d wood. Chop some trees" % d.wood
	if stone < d.stone: return "That needs %d stone. Break some rocks" % d.stone
	return ""
## Trees or rocks standing where this would go, if they are all that is wrong with the spot
func in_way(type: String, t: Vector2i, turn := 0) -> Array:
	var o: Array = []; var n := Site.span(type, turn)
	for y in n.y: for x in n.x: if res_at(t + Vector2i(x, y)) != "": o.append(t + Vector2i(x, y))
	var gate := Site.door_of(type, t, turn)
	if type in D.PENS and res_at(gate) != "": o.append(gate)      # in front of the gate
	return o if o.size() and can_place(type, t, false, true, turn) == "" else []
func plan(type: String, t: Vector2i, turn := 0) -> void:
	for q in in_way(type, t, turn): marks[q] = true
	plans.append({"type": type, "tile": t, "turn": turn})
	note("The %s goes up once that is cleared." % Long.title(type, era).to_lower(), "")
## Nobody can get at it yet, or could get in once it was up: the shortest way through the trees to the door is marked too. How many more that is, or -1 if there is water all round
func _cut_in(p: Dictionary) -> int:
	var d := Site.span(p.type, p.get("turn", 0)); var me := Rect2i(p.tile, d); var door := Site.door_of(p.type, p.tile, p.get("turn", 0))
	var from := {door: door}; var q: Array = [door]; var i := 0; var mine_: Array = []      # not by walking over where it is going to be
	for y in d.y: for x in d.x: var e: Vector2i = me.position + Vector2i(x, y); if open(e): mine_.append(e); _a.set_point_solid(e)
	var home_ := _isle(Vector2i(_free_near(start)))
	for e in mine_: _a.set_point_solid(e, false)
	while i < q.size() and i < 1500:
		var t: Vector2i = q[i]; i += 1
		if home_.has(t):
			var n := 0
			while true:
				if res_at(t) != "": marks[t] = true; n += 1      # one marked already is still in the way
				if t == door: return n
				t = from[t]
		for e in [Vector2i(0, 1), Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, -1)]:
			var o: Vector2i = t + e
			if not from.has(o) and not me.has_point(o) and (open(o) or res_at(o) != "") and (at(o) == null or at(o).type == "field"): from[o] = t; q.append(o)
	return -1
func _try_plans() -> void:
	for p in plans.duplicate():
		var left := in_way(p.type, p.tile, p.get("turn", 0)); var why_ := ""
		if left.size():
			if left.any(func(q): return _stand(start, q).x >= 0) or marks.keys().any(func(q): return _stand(start, q).x >= 0): continue
			if _cut_in(p) >= 0: continue
			why_ = "Nobody can get to it"
		else:
			why_ = can_place(p.type, p.tile, false, true, p.get("turn", 0))
			if why_ == "":
				if short(p.type) != "": continue
				why_ = place(p.type, p.tile, p.get("turn", 0))
				if why_.begins_with("Nobody could get") and _cut_in(p) > 0: continue
		plans.erase(p); for q in left: marks.erase(q)
		if why_ != "": note("The %s that was planned will not go up. %s." % [Long.title(p.type, era).to_lower(), why_], "bad", Vector2(p.tile))

# ------------------------------------------------------------------ what the player can do

func price_of(type: String) -> int: return 0 if type == gift else Long.price(type, era) * (2 if dear.get("type", "") == type and day() < dear.until else 1)
func wood_of(type: String) -> int: return 0 if type == gift else D.B[type].wood
func stone_of(type: String) -> int: return 0 if type == gift else D.B[type].stone
func can_place(type: String, t: Vector2i, early := false, clearing := false, turn := 0) -> String:
	var d := Site.span(type, turn); var way_in := Site.door_of(type, t, turn)
	if homes.size():
		for y in d.y: for x in d.x: if not ours(t + Vector2i(x, y)): return "That is not your land"
		if type in D.WALLS: return _wall(type, t, early or clearing, clearing)
	if type in ["folly", "green"] and of(type, false).size(): return "One %s is plenty" % Long.title(type, era)
	for y in range(-1, d.y + 1): for x in range(-1, d.x + 1):
		var q := t + Vector2i(x, y)
		var inner: bool = x >= 0 and y >= 0 and x < d.x and y < d.y
		if inner and not in_map(q): return "Off the edge of the world"
		if inner and not early and not seen(q): return "Nobody has been there yet"
		if inner and not ground(q) in [GRASS, SAND, PATH] and not (clearing and res_at(q) != ""): return {"wood": "Trees in the way", "stone": "Rocks in the way"}.get(res_at(q), "Nothing can be built there")
		if inner and not early and not type in D.FLAT and not type in D.PRETTY and Span.lands(self, q): return "A bridge comes down there"
		if type in D.PENS and not early and q == way_in and (not in_map(q) or not ground(q) in [GRASS, SAND, PATH]) and not (clearing and res_at(q) != ""): return "The gate would be blocked"
		var o := at(q)
		if o and (inner or not type in D.PRETTY and not o.type in D.PRETTY and not o.type in D.WALLS or q == way_in and not type in D.PRETTY): return "Too close to the %s" % Long.title(o.type, o.style).to_lower()
	if type in D.PRETTY and not early and not clearing:      # somebody has to come and water it, and not over a fence
		var ways: Array = [way_in]
		if not open(ways[0]): ways = [t + Vector2i(-1, 0), t + Vector2i(d.x, 0), t + Vector2i(0, -1), t + Vector2i(0, d.y)]      # the same ones as in _beside
		var mine_: Array = []      # not by walking over where it is going to be
		for y in d.y: for x in d.x: var q := t + Vector2i(x, y); if open(q): mine_.append(q); _a.set_point_solid(q)
		var fine: bool = ways.any(_by_foot)
		for q in mine_: _a.set_point_solid(q, false)
		if not fine: return "Nobody could get to it"
	if type in D.PRETTY and not early:      # right up against the walls, but people have to get in and out
		var me := Rect2i(t, d); var by: Array = sites.filter(func(o): return not o.type in D.PRETTY and Rect2i(o.tile, Vector2i(o.w, o.h)).grow(2).intersects(me))
		for o in by: if me.has_point(o.door()): return "That is the way into the %s" % Long.title(o.type, o.style).to_lower()
		if by.size() and not clearing:
			var shut_: Array = []
			for y in d.y: for x in d.x: var q := t + Vector2i(x, y); if open(q): shut_.append(q); _a.set_point_solid(q)
			var stuck: Array = by.filter(func(o): return open(o.door()) and not _by_foot(o.door()))
			for q in shut_: _a.set_point_solid(q, false)
			stuck = stuck.filter(func(o): return _by_foot(o.door()))      # unless it was no better before
			if stuck.size(): return "Nobody could get into the %s" % Long.title(stuck[0].type, stuck[0].style).to_lower()
	if not type in D.PRETTY and not early and not clearing:      # nobody should ever have to climb a fence
		var me := Site.new(); me.id = -7; me.type = type; me.tile = t; me.w = d.x; me.h = d.y; me.turn = turn; var gates: Array = sites.filter(func(o): return o.type != "field" and Rect2i(o.tile, Vector2i(o.w, o.h)).grow(4).intersects(Rect2i(t, d))).map(func(o): return o.door()).filter(func(g): return open(g) and not Rect2i(t, d).has_point(g))
		var shut_: Array = []
		var had: Dictionary = _a.gates.duplicate()
		if type in D.PENS: _a.fence(me, true); gates.append(me.door())
		else:
			for y in d.y: for x in d.x: var q := t + Vector2i(x, y); if open(q): shut_.append(q); _a.set_point_solid(q)
			if type != "field" and open(me.door()): gates.append(me.door())
		if quest.size() and not type in D.FLAT: for q in [Vector2i(den), Vector2i(far)]: if open(q): gates.append(q)      # and nobody walls the world out with a hen house
		var stuck: Array = gates.filter(func(g): return not _by_foot(g))
		if type in D.PENS: _a.fence(me, false); _a.gates = had; _a.fenced = had.size() > 0
		for q in shut_: _a.set_point_solid(q, false)
		if quest.size() and stuck.any(func(g): return g in [Vector2i(den), Vector2i(far)] and _by_foot(g)): return "That is the only way out of the village"
		if stuck.any(func(g): return g == me.door() or _by_foot(g)): return "Nobody could get to the %s" % ("gate" if type in D.PENS or stuck.any(func(g): return had.has(g)) else "door")
	if type == "mill" and not early and not Stores.fits(self, t, d): return "It has to stand right beside water"
	if type == "fishing" and not early and _shore(Vector2(t) + Vector2.ONE).is_empty(): return "Too far from the water"
	return "" if early or clearing or turning else short(type)

## A bit of wall goes anywhere, right up against anything, as long as it does not shut somebody out
func _wall(type: String, t: Vector2i, early: bool, clearing: bool) -> String:
	if not in_map(t) or not seen(t) and not early: return "Nobody has been there yet"
	if not ground(t) in [GRASS, SAND, PATH] and not (clearing and res_at(t) != ""): return {"wood": "Trees in the way", "stone": "Rocks in the way"}.get(res_at(t), "Nothing can be built there")
	var o := at(t)
	if o: return "Too close to the %s" % Long.title(o.type, o.style).to_lower()
	if Vector2(t).distance_to(start) < 2.5: return "People have to stand somewhere"
	if type != "gate":
		for s in sites: if not s.type in D.WALLS and s.type != "field" and s.door() == t: return "That is the way into the %s" % Long.title(s.type, s.style).to_lower()
		if not early and _seals(t): return "That would shut the village in. Leave a gap, and put a gate in it"
	return "" if early else short(type)
const RING := [Vector2i(-1, -1), Vector2i(0, -1), Vector2i(1, -1), Vector2i(1, 0), Vector2i(1, 1), Vector2i(0, 1), Vector2i(-1, 1), Vector2i(-1, 0)]
func _seals(t: Vector2i) -> bool:
	if not open(t): return false
	var turns_ := 0; for i in 8: if open(t + RING[i]) != open(t + RING[(i + 1) % 8]): turns_ += 1
	if turns_ <= 2: return false      # nothing on the far side of it to be shut out of
	var from := Vector2i(_free_near(start)); var was := _isle(from).size(); _a.set_point_solid(t, true)
	var now := _isle(from).size(); _a.set_point_solid(t, false); return was - now > 12
## Can you get there from the middle of the village without climbing anything?
func _by_foot(g: Vector2i) -> bool:
	if not in_map(g) or not open(g): return false
	var c := Vector2i(start); var to := c
	if open(c + Vector2i(0, 1)): to = Vector2i(_free_near(start))
	else: for u in units: if u.kind == "folk" and u.alive and open(Vector2i(u.pos)): to = Vector2i(u.pos); break      # something is going up right on the middle, which will move
	var p := _a.get_id_path(g, to)
	for i in range(1, p.size()): if _a.through(p[i - 1], p[i]): return false
	return p.size() > 0
## Dry places to stand and fish near there: [[where to stand, which way the water is], ...], nearest first
func _shore(c: Vector2, r := 7) -> Array:
	var o: Array = []; var m := Vector2i(c)
	for y in range(m.y - r, m.y + r + 1): for x in range(m.x - r, m.x + r + 1):
		var t := Vector2i(x, y)
		if not in_map(t) or not open(t) or not seen(t) or at(t) != null: continue
		for d in [Vector2i(0, 1), Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, -1)]: if in_map(t + d) and ground(t + d) == WATER and in_map(t + d * 2) and ground(t + d * 2) == WATER: o.append([t, Vector2(d), Vector2(t).distance_to(c)]); break
	o.sort_custom(func(a, b): return a[2] < b[2]); return o
## Room for a fishing hut by the nearest water that anybody has seen
func by_water(c: Vector2) -> Vector2:
	var all := _shore(c, 30); var tried := {}
	for i in range(0, mini(all.size(), 90), 3): for y in range(-4, 4): for x in range(-4, 4):
		var t: Vector2i = all[i][0] + Vector2i(x, y)
		if tried.has(t): continue
		tried[t] = true
		var e := can_place("fishing", t)
		if e == "" or e.begins_with("That "): return Vector2(t) + Vector2.ONE
	return c
func near_water() -> bool: return not _shore(start, 22).is_empty()

var turning := false      # it is only being turned round, so nobody pays
## Round to the next way that fits. "" when it did
func turn_site(s: Site) -> String:
	if s.type in Site.FIXED: return "It is the same all the way round"
	if s.fell: return "It is coming down"
	var was := [s.tile, s.w, s.h, s.turn]; var i := sites.find(s); var spot := Vector2i(-1, -1); var to := s.turn; var c := s.mid()
	sites.remove_at(i); _block(s, false); _where_n = Vector2i(-1, -1); turning = true
	for q in [1, 2, 3]:
		to = (int(was[3]) + q) % 4; var n := Site.span(s.type, to); var best := 9.0
		for y in [0, 1, -1]: for x in [0, 1, -1]:
			var t := Vector2i((c - Vector2(n) * 0.5).round()) + Vector2i(x, y); var far_ := (Vector2(t) + Vector2(n) * 0.5).distance_to(c)
			if far_ < best and can_place(s.type, t, false, false, to) == "" and (s.type in D.PENS or open(Site.door_of(s.type, t, to))): best = far_; spot = t
		if spot.x >= 0: break
	turning = false
	if spot.x >= 0: s.tile = spot; s.turn = to; var n := Site.span(s.type, to); s.w = n.x; s.h = n.y
	sites.insert(i, s); _where_n = Vector2i(-1, -1); _block(s, true)
	if spot.x < 0: return "There is no room to turn it"
	River.clear_under(self, Rect2i(s.tile, Vector2i(s.w, s.h)))
	for u in units:
		if not u.alive: continue
		if u.inside < 0 and not s.type in D.FLAT and Rect2(Vector2(s.tile), Vector2(s.w, s.h)).has_point(u.pos): u.pos = _free_near(u.pos); u.path = []; u.goal = Vector2i(-1, -1)
		elif s.type in D.PENS and u.home == s.id and at(Vector2i(u.pos)) != s: u.pos = s.mid() + Vector2(dice.randf_range(-0.8, 0.8), dice.randf_range(-0.6, 0.6)); u.path = []; u.goal = Vector2i(-1, -1); u.hold = Vector2(-1, -1)
		elif u.path.size() or u.task.get("b", -1) == s.id: u.path = []; u.goal = Vector2i(-1, -1); if u.kind in ["vicar", "doctor", "undertaker", "witch"]: u.hold = Vector2(-1, -1)
	if s.type == "cemetery": for g in graves: if g.get("s", -1) == s.id: g.pos = s.mid() + Site.spun(g.pos - (Vector2(was[0]) + Vector2(was[1], was[2]) * 0.5), s.turn - int(was[3]))
	_keep_centre(); shut.clear(); ev("rebuilt", {"id": s.id, "at": s.mid()}); return ""
func place(type: String, t: Vector2i, turn := 0) -> String:
	var e := can_place(type, t, false, false, turn)
	if e != "": return e
	var s := _put(type, t, false, turn); River.clear_under(self, Rect2i(s.tile, Vector2i(s.w, s.h)))
	s.paid = price_of(type); gold -= s.paid; wood -= wood_of(type); stone -= stone_of(type)
	if type == gift: gift = ""; s.gift = true
	for u in units:      # whoever is standing there stays there, until somebody comes and moves them on
		if Rect2i(s.tile, Vector2i(s.w, s.h)).has_point(Vector2i(u.pos)) and not type in D.FLAT: u.path = []; u.goal = Vector2i(-1, -1)
		elif _crosses(u, s): u.goal = Vector2i(-1, -1)
	ev("placed", {"id": s.id})
	return ""

## Who is standing where it is going to be
func squatters(s: Site) -> Array:
	var r := Rect2(Vector2(s.tile), Vector2(s.w, s.h)); var wide := r.grow(0.7); return units.filter(func(u): return u.alive and u.inside < 0 and u.kind != "wasp" and (r if not u.kind in ["cow", "horse"] else wide).has_point(u.pos) and not (u.task.get("k", "") == "build" and u.task.get("b", -1) == s.id) and not (s.type in D.FLAT and u.path.size() and not leaving.has(u.id)))      # the builders do not count, nor anybody crossing where a fence will be
## Off the plot by the shortest way, on their own feet. A place is solid from the moment it is pegged out, so there is no path to follow
var leaving := {}
func _get_off(u: U, s: Site) -> void:
	var best := Vector2(-1, -1); var least := 1e9; var big := u.kind in ["cow", "horse"]      # there is a good deal of a horse behind the horse
	for y in range(-2, s.h + 2): for x in range(-2, s.w + 2):
		if x >= 0 and y >= 0 and x < s.w and y < s.h: continue
		var t := s.tile + Vector2i(x, y); var d := u.pos.distance_squared_to(Vector2(t) + Vector2(0.5, 0.5))
		if big and x >= -1 and y >= -1 and x <= s.w and y <= s.h: d += 30.0
		if d < least and open(t) and at(t) == null: least = d; best = Vector2(t) + Vector2(0.5, 0.5)
	leaving[u.id] = best if best.x >= 0 else _free_near(u.pos); u.path = []; u.goal = Vector2i(-1, -1); u.hold = Vector2(-1, -1) if u.kind in ["cow", "horse", "dog", "cat"] else u.hold
func _going(u: U, dt: float) -> bool:
	if not leaving.has(u.id): return false
	var to: Vector2 = leaving[u.id]; var d := u.pos.distance_to(to); var far_: float = float(D.UNIT[u.type()].speed) * 0.9 * dt
	if u.inside >= 0 or d > 9.0 or d <= far_: if u.inside < 0 and d <= 9.0: u.pos = to
	if u.inside >= 0 or d > 9.0 or d <= far_: leaving.erase(u.id); u.anim = "idle"; return false
	u.face = (to - u.pos) / d; u.pos += u.face * far_; u.anim = "walk"; return true

## Only those about to walk through it have to think again. Everybody at once is 150 searches of the map in one tick
func _crosses(u: U, s: Site) -> bool:
	if u.path.is_empty(): return false
	var r := Rect2(s.tile, Vector2(s.w, s.h)).grow(1.0)
	return r.has_point(u.pos) or u.path.any(func(q): return r.has_point(q))
func sell(id: int) -> void:
	var s := site(id)
	if s == null: return
	var back := 0.5 if s.done else 1.0
	if s.gift and not s.done: gift = s.type; _ruin(s); return
	gold += int(D.B[s.type].cost * back) if s.done else (s.paid if s.paid >= 0 else Long.price(s.type, s.style)); wood += int(D.B[s.type].wood * back); stone += int(D.B[s.type].stone * back)
	_ruin(s)

func set_sow(id: int) -> void:
	var s := site(id)
	if s and season() < 2: s.sow = true
func needs_sowing(s: Site) -> bool: return s.type == "field" and not s.sow and season() < 2 and s.crop.all(func(c): return c == -1.0)

func train_error(u: U, s: Site) -> String:
	if not D.TRAIN.has(s.type) or not s.done: return "Nothing to learn there"
	if not u.grown(): return "%s is only a child" % u.name
	if u.job == D.TRAIN[s.type][0]: return "%s already is one" % u.name
	if s.type == "wizard" and Bent.has(u, "wary"): return "%s will not go near magic" % u.name
	if gold < D.TRAIN[s.type][1]: return "Training costs %d gold" % D.TRAIN[s.type][1]
	return ""

func train(sid: int, uid := -1) -> String:
	var s := site(sid)
	var best: U = unit(uid)
	if best == null:
		var bd := 1e9
		for u in grown():
			if u.job != "" or u.task.get("k", "") in ["train", "wedding", "propose", "wooed", "away"] or s.type == "wizard" and Bent.has(u, "wary"): continue
			var d: float = u.pos.distance_to(s.mid()) + (14 if u.girl else 0)   # somebody has to have the babies
			if d < bd: bd = d; best = u
	if best == null: return "Nobody spare"
	var e := train_error(best, s)
	if e != "": return e
	gold -= D.TRAIN[s.type][1]
	_task(best, {"k": "train", "b": s.id, "paid": D.TRAIN[s.type][1]}, true)
	return ""

func dismiss(id: int) -> void:
	var u := unit(id)
	if u: u.job = ""; u.hold = Vector2(-1, -1); u.hp = minf(u.hp, u.top()); _task(u, {})

## What would this person do if sent there?
func meaning(u: U, p: Vector2, target: int, sid: int, item: int) -> Dictionary:
	var v := unit(target)
	if v and v.alive and v != u:
		if v.kind in D.BEASTS: return {"k": "fight", "u": v.id, "say": "Attack"} if u.grown() else {}
		if v.kind == "cow" and v.home < 0: return {"k": "herd", "u": v.id, "say": "Fetch the cow"} if pasture_room() or Maureen.unmet(self, v) else {"err": "Build a pasture with room in it first"}
		if v.kind == "cow": return {"k": "milk", "u": v.id, "b": v.home, "say": "Milk her"}
		if Farm.KIND.values().has(v.kind) and site(v.home): return Farm.means(self, u, site(v.home))
		if v.kind in D.PETS: return {"k": "stroke", "u": v.id, "say": "Stroke %s" % v.name}
		if v.kind == "folk" and courts(u, v): return {"k": "court", "u": v.id, "say": "Propose"}
	for i in items: if i.id == item and i.seen and i.t != "trap": return {"k": "pick", "i": i.id, "say": "Pick it up"} if _reach(u.pos, i.pos) else {"err": "Nobody can get to that"}
	var s := site(sid)
	if s:
		if s.fire > 0: return {"k": "douse", "b": s.id, "st": 0, "say": "Put it out"} if u.grown() else {"err": "%s is only a child" % u.name}
		if not s.done: return {"k": "build", "b": s.id, "say": "Build"}
		if s.hp < D.B[s.type].hp - 1 and s.type != "field": return {"k": "build", "b": s.id, "say": "Mend"}
		if Hag.on(self, "eggs") and s.stock > 0 and u.grown() and not s.type in ["coop", "hut"]: return {"k": "shoo", "b": s.id, "say": "Keep the hens out"}
		match s.type:
			"tower", "church", "wizard":
				if u.job == D.TRAIN[s.type][0]: return {"k": "move", "at": Vector2(s.door()) + Vector2(0.5, 0.5), "say": "Go"}
				var e := train_error(u, s)
				return {"err": e} if e != "" else {"k": "train", "b": s.id, "paid": D.TRAIN[s.type][1], "say": "Train as a " + D.TRAIN[s.type][0]}
			"coop": return {"k": "eggs", "b": s.id, "say": "Collect the eggs"}
			"bakery": return {"k": "bake", "b": s.id, "say": "Bake"}
			"well": return {"k": "drink", "b": s.id, "say": "Drink"}
			"hut": return {"k": "rest", "b": s.id, "say": "Go indoors"}
			"hospital": return {"k": "ward", "b": s.id, "say": "See the doctor"} if Ward.poorly(u) else {"k": "move", "at": Vector2(s.door()) + Vector2(0.5, 0.5), "say": "Go"}
			"pasture": return {"k": "milk", "b": s.id, "say": "Milk the cows"}
			"sty", "fold": return Farm.means(self, u, s)
			"mill", "granary", "smoke": return Stores.means(self, u, s)
			"field":
				if s.crop.any(func(c): return c >= 1.0): return {"k": "reap", "b": s.id, "say": "Harvest"}
				if season() < 2 and s.crop.any(func(c): return c == -1.0): return {"k": "sow", "b": s.id, "say": "Sow"}
	var kind := res_at(Vector2i(p)) if in_map(Vector2i(p)) else ""
	if kind != "" and u.grown() and seen(Vector2i(p)):
		var t := _next_res(u, p, kind)
		return {"k": "chop", "t": t, "r": kind, "say": "Chop" if kind == "wood" else "Break"} if t.x >= 0 else {"err": "Nobody can get to that"}
	if not in_map(Vector2i(p)): return {}
	if not ours(Vector2i(p)): return {"err": "Too far to go alone. Send a party"}
	return {"k": "move", "at": p, "say": "Go"}

func order(ids: Array, p: Vector2, target := -1, sid := -1, item := -1) -> Dictionary:
	var out := {}
	var n := 0
	for id in ids:
		var u := unit(id)
		if u == null or not u.alive or u.kind != "folk" or u.away: continue
		var q := p
		if n > 0 and res_at(Vector2i(p)) == "": q = p + Vector2.from_angle(n * 2.4) * 0.55 * sqrt(n); if not in_map(Vector2i(q)) or not open(Vector2i(q)): q = p      # not up a tree
		var c := meaning(u, q, target, sid, item)
		n += 1
		if c.is_empty(): continue
		if c.has("err"):
			if out.is_empty(): out = c
			continue
		if c.k == "train":
			if train_error(u, site(c.b)) != "": continue
			gold -= c.paid
		if c.k == "sow": set_sow(c.b)
		if c.k == "court": Wed.ask(self, u, unit(c.u)); if out.is_empty() or out.has("err"): out = c
		if c.k == "court": continue
		if c.k in ["move", "fight"]: u.hold = q if c.k == "move" else u.pos
		_task(u, c, true)
		if out.is_empty() or out.has("err"): out = c; say(u, {"fight": "fight", "chop": "chop" if c.get("r", "") == "wood" else "mine"}.get(c.k, "order"))
	return out

func cast(uid: int, spell: String, p: Vector2) -> String:
	var u := unit(uid)
	var d: Dictionary = D.SPELL[spell]
	if u == null or u.job != d.by: return "Nobody to cast it"
	if u.mana < d.mana: return "Not enough magic yet"
	if spell in ["fire", "smite", "heal", "see"] and u.pos.distance_to(p) > 13: return "Too far away"
	u.mana -= d.mana
	u.face = (p - u.pos).normalized() if p != u.pos else u.face
	u.anim = "cast"; u.busy = 0.7
	ev("spell", {"s": spell, "from": u.pos, "at": p})
	match spell:
		"fire", "smite":
			for b in units:
				if not b.alive or b.pos.distance_to(p) > (2.6 if spell == "fire" else 3.2): continue
				if spell == "smite" and not b.kind in ["zombie", "crypt"]: continue
				if b.kind == "folk": continue
				if b.kind in D.STOCK: continue
				_hurt(b, 75.0 if spell == "fire" else 95.0, u)
		"see":
			for i in items:
				if i.pos.distance_to(p) < 9 and not i.seen:
					i.seen = true
					if i.t == "trap": _a.set_point_solid(Vector2i(i.pos))
			for v in units: v.goal = Vector2i(-1, -1)
			_reveal(p, 9)
		"cow":
			var c := _spawn("cow", _free_near(p)); c.look = rng.randi() % 3
			note("A cow has arrived. It looks as surprised as you are.", "good", p)
		"heal": for v in folk(): if v.pos.distance_to(p) < 4: v.hp = minf(v.top(), v.hp + 70)
		"bless":
			bless = 70.0
			note("Everyone feels oddly cheerful.", "good")
	return ""

# ------------------------------------------------------------------ the clock

func step(dt: float) -> void:
	if result != "" and not free: return
	var d0 := day(); var s0 := day() / D.DAYS; var n0 := night()
	time += dt
	bless = maxf(0, bless - dt)
	if day() / D.DAYS != s0: _new_season()
	if night() and not n0: _nightfall()
	if fposmod((time - dt) / D.DAY, 1.0) < 0.84 and frac() >= 0.84:
		for u in folk(): if _trying(u) and not u.name in D.KIN: ev("nookie", {"b": u.home, "at": site(u.home).mid(), "dad": u.mate, "mum": u.id})
	if day() != d0: _dawn()
	Feast.step(self, dt); War.step(self, dt); Dead.step(self)
	_count_up()
	for u in units:
		if not u.alive or u.away: continue
		u.merry = maxf(0, u.merry - dt); u.hit = maxf(0, u.hit - dt); u.cool = maxf(0, u.cool - dt)
		if fly.size() and Doom.flying(self, u, dt): continue
		if leaving.size() and _going(u, dt): continue
		match u.kind:
			"folk": _do_folk(u, dt)
			"cow": _do_cow(u, dt)
			"pig", "sheep": Farm.live(self, u, dt)
			"horse", "dog", "cat": _do_pet(u, dt)
			"undertaker": _do_undertaker(u, dt)
			"vicar": Wed.vicar_day(self, u, dt)
			"doctor": Ward.rounds(self, u, dt)
			"witch": Hag.walk(self, u, dt)
			"guest": Town.walk(self, u, dt)
			"police": Law.beat(self, u, dt)
			"thief": Law.thief(self, u, dt)
			"fireman": Doom.engine(self, u, dt)
			"robot": Robo.live(self, u, dt)
			_: _do_beast(u, dt)
	_grow(dt); _undertake(); _mingle(dt); Wed.tick(self, dt); River.flow(self, dt); Wreck.tick(self, dt); Doom.tick(self, dt)
	_raids(dt)
	_slow -= dt
	if _slow <= 0:
		_slow = 0.5
		_explore(); _plenty()
		_traps(); _try_plans(); _crew(); Ward.tick(self, 0.5); Hag.tick(self); Town.tick(self); Robo.tick(self); Dream.tick(self); Folly.tick(self, 0.5); Law.tick(self); Doom.due(self)
		if units.any(func(u): return not u.alive):
			units = units.filter(func(u): return u.alive)
			_byid = {}
			for u in units: _byid[u.id] = u
		_goals()

# ------------------------------------------------------------------ a bit of a flirt

var _mix := 0.0
var _reply: Array = []      # [when, who]
## A man and a woman who pass close by may stop for a word: the unattached, and couples with each other. Fresh hair or a good arm helps
func _mingle(dt: float) -> void:
	for r in _reply.duplicate(): if time > r[0]: _reply.erase(r); var w := unit(r[1]); if w and w.alive and time < w.chat: say(w, "coy")
	_mix -= dt
	if _mix > 0 or night(): return
	_mix = 0.6
	var all := units.filter(func(u): return u.kind == "folk" and u.alive and u.grown() and u.inside < 0 and u.job == "" and not u.order and minf(u.food, u.water) > 15 and time > u.flirty and time > u.chat and not u.name in D.KIN and u.task.get("k", "") in ["", "idle", "smell", "show", "outing", "haul", "eggs", "drink", "eat"] and not u.task.has("in") and not (u.task.get("k", "") == "show" and u.wait < 3.0))
	for a in all:
		if a.girl or time < a.chat: continue
		for b in all:
			if not b.girl or time < b.chat or a.pos.distance_to(b.pos) > 1.7 or a.pos.distance_to(b.pos) < 0.2 or not (a.mate == b.id or suited(a, b)): continue
			var keen: bool = time < a.glam or time < b.glam or a.fit > 25 or b.fit > 25
			if dice.randf() > (0.75 if keen else 0.18): a.flirty = time + 6; continue
			var one: U = b if time < b.glam and dice.randf() < 0.4 or dice.randf() < 0.4 else a; var two: U = a if one == b else b
			for u in [a, b]: u.chat = time + 5.5; u.flirty = time + 45; u.mood = minf(100, u.mood + 6)
			a.chum = b.id; b.chum = a.id; say(one, "flirt"); _reply.append([time + 3.0, two.id]); ev("flirt", {"at": (a.pos + b.pos) * 0.5, "keen": keen})
			if a.mate < 0 and a.vow < 0 and dice.randf() < 0.5: a.asked = 0.0      # that has given him ideas
			break
# ------------------------------------------------------------------ the dead

## Still lying where they fell. After a while they get a stone there, unless a cemetery has room
func lying(g: Dictionary) -> bool: return g.get("s", -1) < 0 and time - g.get("t", -99.0) < 60.0
func plots(s: Site) -> int: return D.PLOTS - graves.filter(func(g): return g.get("s", -1) == s.id).size()
func _undertake() -> void:
	for g in graves:
		if g.get("by", -1) >= 0:
			var u := unit(g.by)
			if u == null or not u.alive or u.task.get("g", 0) != g.id: g.by = -1; g.pos = Vector2(_free_near(g.pos))      # put down for now
			else: g.pos = u.pos
		if g.get("s", -1) >= 0 and site(g.s) == null: g.s = -1; g.t = -99.0
## An undertaker to each cemetery, a vicar to each church and a doctor to each hospital
func _crew() -> void:
	for k in D.CREW:
		var who: Array = D.CREW[k]; var here := units.filter(func(v): return v.kind == k and v.alive)
		for u in here: if u.home >= 0 and site(u.home) == null: u.alive = false
		for s in of(who[0]):
			if here.any(func(u): return u.home == s.id): continue
			var u := U.new(); u.id = next; next += 1; u.kind = k; u.look = here.size() % who[1].size(); var q: Array = who[1][u.look]; u.name = q[0]; u.girl = q.size() > 2; u.age = 50.0; u.home = s.id; u.hp = u.top(); here.append(u)
			u.pos = Vector2(s.door()) + Vector2(0.5, 0.5) if open(s.door()) else Vector2(_free_near(s.mid())); units.append(u); _byid[u.id] = u; note(("%s has arrived. %s" % [u.name, q[1]]) if k == "police" else "%s the %s has arrived. %s" % [u.name, k, q[1]], "good", u.pos)
const HASTE := [1.15, 1.35, 1.9, 2.4, 2.7]      # horse, better horse, motor, better motor, no wheels at all
## He fetches the dead on his cart, buries them, and otherwise waits. He is good at waiting
func _do_undertaker(u: U, dt: float) -> void:
	var s := site(u.home)
	if s == null: return
	var t := u.task; var found := graves.filter(func(q): return q.id == t.get("g", 0))
	if t.is_empty() or found.is_empty():
		u.task = {}; u.think -= dt; u.doing = "Waiting. He is good at waiting."
		if u.think <= 0:
			u.think = 1.0
			var best := 1e9
			for g in graves:
				if g.get("s", -1) >= 0 or g.get("by", -1) >= 0 or time < g.get("no", -1.0) or units.any(func(v): return v != u and v.kind == "undertaker" and v.task.get("g", 0) == g.id): continue
				if u.pos.distance_to(g.pos) < best: best = u.pos.distance_to(g.pos); u.task = {"g": g.id, "n": 0.0, "got": false}; u.wait = 0
		if u.task.is_empty() and _beside(u, s, dt, HASTE[Long.k(era)]): u.anim = "idle"; u.face = Vector2(1, 0)
		return
	var g: Dictionary = found[0]; t.n += dt
	if t.n > 120: g["no"] = time + 90; u.task = {}; return      # no way through. Try again later
	if not t.got:
		u.doing = "Coming for %s" % g.name; var to := _stand(u.pos, Vector2i(g.pos))
		if u.pos.distance_to(g.pos) < 1.3 or (to.x >= 0 and _walk(u, to, dt, HASTE[Long.k(era)])):
			u.anim = "pick"; u.wait += dt; u.path = []; u.goal = Vector2i(-1, -1)
			if u.wait > 2.0: t.got = true; g.by = u.id; u.wait = 0
	else:
		u.doing = "Taking %s to the cemetery" % g.name
		if _beside(u, s, dt, HASTE[Long.k(era)]):
			u.doing = "Burying %s" % g.name; u.face = Vector2(1, 0); u.anim = "mine"; u.wait += dt
			if u.wait > 3.5: _make_room(s); g.pos = _plot(s); g.s = s.id; g.by = -1; u.wait = 0; u.task = {}; note("%s has been laid to rest." % g.name, "", s.mid()); ev("buried", {"at": g.pos})
## One cemetery is always enough: when it is full the oldest stone makes way for the next
func _make_room(s: Site) -> void:
	while plots(s) <= 0:
		for g in graves: if g.get("s", -1) == s.id: graves.erase(g); break
func _plot(s: Site) -> Vector2:
	var full := graves.filter(func(g): return g.get("s", -1) == s.id).map(func(g): return g.pos)
	for row in 3: for col in 5:
		var p := s.mid() + Site.spun(Vector2(0.52 + 0.74 * col, 0.50 + 0.76 * row) - Vector2(s.size0()) * 0.5, s.turn)
		if (row == 0 and col == 2) or (row == 2 and col == 3): continue      # the cross, and the way in
		if not full.any(func(q): return q.distance_to(p) < 0.2): return p
	return s.mid()
func _new_season() -> void:
	_young()
	var s := season()
	ev("season", {"s": s})
	var n := grown().size() * int(D.TAX[tax])
	if n > 0: gold += n; earned += n; note("Taxes: %d gold. The grumbling is free." % n, "coin")
	var bill := upkeep()
	if bill > 0: gold -= bill; note("Repairs and wages: %d gold. Most of it is thatch, and one of them has lost his boots again." % bill if era <= 0 else "Repairs and wages: %d gold. Nobody can say what the plumber did." % bill, "coin")
	for f in of("field"):
		if s == 3:
			if f.crop.any(func(c): return c >= 0): note("Winter has killed the wheat still in the field.", "bad", f.mid())
			for i in 16: f.crop[i] = -1.0
			f.sow = false
	if s == 0 and of("field").size(): note("Spring. They are off to sow the fields." if long else "Spring. Tell them to sow the fields, or there will be no bread.", "", of("field")[0].mid())

func _nightfall() -> void:
	ev("night")

	if (mission >= 3 or free) and not long and (free or quest.is_empty() or m().get("dead", false)):      # an endless village has its own arrangements: see Dead
		if of("church").is_empty():
			var up := 0
			for g in graves.duplicate():
				if g.get("s", -1) >= 0 or g.get("by", -1) >= 0: continue      # walled in, or on somebody's arms
				if up < 3 and rng.randf() < 0.4:
					up += 1; graves.erase(g)
					_spawn("zombie", g.pos)
			if up: note("Somebody has climbed out of their grave. A church would stop that.", "bad"); ev("sting")

## A hut with nobody in it before one to be shared with the old folk
func empty_hut() -> Site:
	for h in of("hut"): if not grown().any(func(u): return u.home == h.id): return h
	for h in of("hut"):
		if couples_in(h.id) < Home.hold(h): return h
	return null

## Couples past having babies do not count: they budge up, or a village whose huts were all taken would grow old and die together
func couples_in(h: int) -> int: return grown().filter(func(u): return u.girl and u.home == h and u.age < 48 and (u.mate >= 0 or u.vow >= 0)).size()
## A hut of their own, if there is one. It is theirs from the day she says yes
func _settle(a: U, b: U) -> Site:
	if a.home >= 0 and a.home == b.home and a.vow == b.id and site(a.home): return site(a.home)
	var h := empty_hut()
	if h == null: return null
	if h.style < 2: for u in units: if u.kind == "folk" and u.home == h.id and u.mate < 0 and u.vow < 0 and u.age >= D.ADULT: u.home = -1
	if long: _buy(a, b, h)
	a.home = h.id; b.home = h.id; return h
## The young ones buy the place, or move in with whoever is already there
func _buy(a: U, b: U, h: Site) -> void:
	var old := grown().filter(func(u): return u.home == h.id and u != a and u != b and u.mate >= 0 and u.age >= 48)
	if couples_in(h.id) > 0: return      # a flat of their own upstairs. No fuss
	if old.size(): note("%s and %s have moved in with %s. The walls are thin." % [a.name, b.name, old[0].name], "", h.mid()); return
	var fee := int(20 * Long.DEAR[Long.k(era)]); gold += fee; earned += fee; count("sold", 1)
	note("Sold! %s and %s have bought a house together. +%d gold." % [a.name, b.name, fee], "coin", h.mid()); ev("float", {"at": h.mid(), "text": "SOLD"})

func courts(a: U, b: U) -> bool: return a != null and a.kind == "folk" and suited(a, b) and a.vow < 0
## Who may be with whom. Ben is for Sonia and Sonia is for Ben, and likewise Nathan and Hayley.
static func suited(a: U, b: U) -> bool:
	if a == b or a.girl == b.girl or a.mum == b.mum or a.mate >= 0 or b.mate >= 0 or not a.grown() or not b.grown() or a.vow >= 0 and a.vow != b.id or b.vow >= 0 and b.vow != a.id: return false
	if a.mum == b.id or b.mum == a.id or a.dad >= 0 and (a.dad == b.id or a.dad == b.dad) or b.dad >= 0 and b.dad == a.id: return false
	var man := b if a.girl else a; var lady := a if a.girl else b
	for c in D.COUPLES: if man.name == c[0] or lady.name == c[1]: return man.name == c[0] and lady.name == c[1]
	return absf(a.age - b.age) < 30.0
static func spoken_for(u: U) -> bool: return D.COUPLES.any(func(c): return u.name in c)
func _pair(a: U, b: U, church := false, quiet := false) -> bool:
	if not suited(a, b): return false
	var h := _settle(a, b)
	if h == null and not church: return false
	a.mate = b.id; b.mate = a.id; a.vow = -1; b.vow = -1; count("weds", 1)
	if church: return true
	ev("hearts", {"at": b.pos, "id": b.id})
	if not a.name in D.KIN and not b.name in D.KIN:
		say(b, "love"); ev("nookie", {"b": h.id, "at": h.mid(), "dad": a.id, "mum": b.id})
	if not quiet: note("%s and %s have set up home together." % [a.name, b.name], "good", h.mid())
	return true

## those without a home bed down in somebody's hut
func _any_roof(u: U) -> int:
	var h := of("hut"); if h.is_empty(): return -1
	h.sort_custom(func(a, b): return a.mid().distance_to(u.pos) < b.mid().distance_to(u.pos)); return h[0].id
## Not enough put by to feed another mouth, and children enough to take over from the old
func lean() -> bool: return soft() and meals() < folk().size() and folk().size() - grown().size() >= folk().size() / 5 + 1
func crowded() -> bool: return folk().size() >= (Long.CROWD if long else Realm.CROWD) if soft() else false
func kids_in(h: int) -> int: return folk().filter(func(u): return u.home == h and u.age < D.ADULT).size()

## What is holding up the next baby, in words: [couple, what about them, whether that is good news]
func growth() -> Array:
	var o := []
	for w in grown().filter(func(u): return u.girl and u.mate >= 0):
		var dad := unit(w.mate); var both: String = "%s and %s" % [w.name, dad.name] if dad else w.name; var h := site(w.home)
		if h == null or dad == null or dad.home != w.home: o.append([both, "have no hut of their own", false])
		elif w.age >= 48: o.append([both, "have done their bit", false])
		elif w.food < 15: o.append([w.name, "is too hungry", false])
		elif lean(): o.append([both, "are waiting until there is more food put by", false])
		elif w.mood <= 30: o.append([w.name, "is too fed up. Try cheaper food", false])
		elif kids_in(w.home) >= 4 * Home.hold(h): o.append([both, "have a hut full of children", false])
		elif w.baby > 0: o.append([w.name, "is still getting over the last one. Not until the dawn after next" if w.baby > to_dawn() else "will be ready again by dawn", w.baby <= to_dawn()])
		else: o.append([both, "may have a baby at dawn", true])
	var men := grown().filter(func(u): return not u.girl and u.mate < 0); var ladies := grown().filter(func(u): return u.girl and u.mate < 0)
	for a in men: for b in ladies:
		if suited(a, b): o.append(["%s and %s" % [a.name, b.name], ("are engaged. They need a hut" if a.vow >= 0 else "need a hut") if empty_hut() == null else ("are engaged" if a.vow >= 0 else ("are not speaking. He will ask again" if a.noes and time < a.asked else "are making eyes at each other")), empty_hut() != null]); ladies.erase(b); break
	return o
func to_dawn() -> float: return D.DAY - fposmod(time, D.DAY)
func _trying(u: U) -> bool:
	if not u.girl or u.mate < 0 or u.home < 0 or u.baby > 0 or u.age >= 48 or u.mood <= 30 or u.food < 15 or not u.grown(): return false
	var dad := unit(u.mate)
	return dad != null and not lean() and dad.home == u.home and site(u.home) != null and kids_in(u.home) < 4 * Home.hold(site(u.home)) and not crowded()
## Mr Pinch calls
func _levy() -> void:
	var l: Array = m().levy; var n: int = day() - m().get("from", 0)
	if free or n <= 0 or n % int(l[1]) != 0: return
	if gold >= l[0]: gold -= l[0]; quest = Quest.paid(quest); note("Mr Pinch has been. He took %d gold and a biscuit." % l[0], "coin"); return
	owed += 1
	if owed > 1: _end("loss", "Mr Pinch has taken the village, the cows and the bucket. He left a receipt.")
	else: note("You could not pay Mr Pinch. He is disappointed. Miss another and he takes the village.", "bad")
func _dawn() -> void:
	ev("dawn"); Dream.dawn(self); Home.dawn(self); Stores.dawn(self); larder = [made, ate]; made = 0; ate = 0; _stale()
	if m().has("levy"): _levy()
	var few := 0; var big := folk().size() > Long.CROWD / 2      # in a big village only so many a day, or they are all the same age, and one week they all die of it
	for u in folk():
		if long and big and few >= Long.CROWD / 42: break
		if u.girl and u.mate >= 0 and u.home >= 0 and u.baby <= 0 and u.age < 48 and u.mood > 30 and not lean():
			var dad := unit(u.mate)
			if dad == null or dad.home != u.home or u.food < 15 or site(u.home) == null or kids_in(u.home) >= 4 * Home.hold(site(u.home)) or crowded(): continue
			if rng.randf() < (0.95 if bless > 0 else 0.76):
				var h := site(u.home); var kids: Array = []; u.baby = 80.0; few += 1
				for i in (2 if long and rng.randf() < 0.2 else 1):
					var b := _folk(rng.randf() < 0.5, Vector2(h.door()) + Vector2(0.5, 0.5)); kids.append(b)
					var here := folk().map(func(v): return v.name if v != b else ""); var left := func(l: Array) -> Array: return l.filter(func(n): return not n in named and not n in here)
					var one: Array = left.call(D.DAUGHTERS); var two_: Array = left.call(D.FRIENDS)
					var next_: Array = left.call(D.PALS) if not b.girl else (two_ if one.is_empty() or two_.size() and named.filter(func(n): return n in D.DAUGHTERS).size() > named.filter(func(n): return n in D.FRIENDS).size() else one)
					if next_.size(): b.name = next_[0]; named.append(b.name)
					b.age = 0.5; b.mum = u.id; b.dad = u.mate; b.home = u.home; b.hp = b.top(); born += 1
				var b: U = kids[0]
				if kids.size() > 1: note("%s has had twins! %s and %s. Nobody will sleep again." % [u.name, b.name, kids[1].name], "good", b.pos)
				else: note("%s has had a baby %s. They have named %s %s." % [u.name, "girl" if b.girl else "boy", "her" if b.girl else "him", b.name], "good", b.pos)
				ev("born", {"at": b.pos}); say(dad, "baby")
	if soft():
		for f in of("field"): if needs_sowing(f): f.sow = true      # they know what to do by now
		_pies()
	for w in grown(): if w.girl and w.mate >= 0 and w.home < 0 and unit(w.mate): _settle(w, unit(w.mate))      # wed, but still sleeping anywhere
	for k in folk(): if k.home < 0 and not k.grown(): for p in [unit(k.mum), unit(k.dad)]: if p and p.alive and p.home >= 0: k.home = p.home; break
	# a village that has lost half its people gets new ones, a couple at a time
	if long and day() > 2 and folk().size() < clampi(most / 2, 8, 40) and meals() >= 4:
		var two: Array = []
		for girl in [false, true]: var v := _folk(girl, start + Vector2(1 if girl else 0, 5)); v.age = 19.0; v.mum = -100 - v.id; two.append(v)
		note("%s and %s heard there were empty beds here. They have brought a pan." % [two[0].name, two[1].name], "good", two[0].pos)
	# nobody left who could have a baby: a stranger turns up
	var g := grown()
	if day() > 2 and not g.any(func(u): return u.girl and u.mate >= 0 and u.age < 48):
		var ones := g.filter(func(u): return u.mate < 0 and u.age < 48 and not spoken_for(u))
		var need: bool = true if ones.is_empty() else not ones[0].girl
		if not ones.any(func(u): return u.girl == need) and rng.randf() < 0.6:
			var n := _folk(need, start + Vector2(0, 5)); n.age = 19.0; n.mum = -100 - n.id
			note("%s has wandered in, following the smell of eggs." % n.name, "good", n.pos)
	most = maxi(most, folk().size())

## When there is next to nothing to eat somebody comes round with a cart. Dear, but nobody starves on a heap of gold
func _pies() -> void:
	var n := folk().size(); var to: Site = null
	for k in ["bakery", "market", "dairy", "coop", "pasture", "fishing", "granary"]: if to == null and of(k).size(): to = of(k)[0]
	if meals() >= n * 0.4: return
	if to == null:      # nowhere to put a pie, so they are eaten off the back of the cart
		var bite := mini(n, gold / 2); gold -= bite * 2
		for u in folk(): u.food = maxf(u.food, 60.0 if bite >= n else 35.0)
		note("There is no larder at all, so the pie man fed them off the cart. %d gold. Build a hen house." % (bite * 2) if bite else "There is no larder and no money. The King has sent turnip soup in a bath. Build a hen house.", "bad", start); return
	var got := mini(n, gold / 2)
	if got >= 4: gold -= got * 2; to.stock += got; note("The larder is empty, so the pie man has been. %d pies, %d gold. Do not ask what is in them." % [got, got * 2], "coin", to.mid())
	else: got = 2 + n / 3; to.stock += got; note("The larder is empty and so is the purse. The King has sent %d turnips. He wants the sack back." % got, "bad", to.mid())
func _raids(dt: float) -> void:
	var d := m()
	if not d.has("raid"): return
	raid_t -= dt
	if raid_t > 0: return
	var kind: String = d.raid[0]
	if kind == "raider" and (frac() < 0.04 or frac() > 0.45): return      # they come by daylight, or they would only turn round and go home
	if kind == "raider": raid_t = d.raid[1]; raid_n += 1; Quest.raid(self, d.raid[2] + raid_n / 3); note(War.HERE[raid_n % War.HERE.size()] % War.name_(self), "bad", den); return
	if kind == "mix": kind = ["wolf", "zombie"][raid_n % 2]
	if long:      # a night off now and then, and one trouble at a time
		if war.get("on", false): raid_t = 30.0; return
		if raid_n % 4 == 3: raid_n += 1; raid_t = d.raid[1]; return
		kind = "wolf"
	if kind == "zombie" and not night(): return
	raid_t = d.raid[1]
	var from := den
	if kind == "zombie" and d.get("guard", []).has("crypt"):
		var c := units.filter(func(u): return u.kind == "crypt" and u.alive)
		if c.is_empty(): return
		from = c[0].pos
	raid_n += 1
	if quest.size() and kind == "wolf": from = Quest.side(self)
	for i in mini(6, d.raid[2] + raid_n / 3) if not long else clampi(folk().size() / 14, 1, 7):
		_spawn(kind, _out(from + Vector2(rng.randf_range(-2, 2), rng.randf_range(-2, 2))))
	ev("howl" if kind == "wolf" else "groan")
	note("Wolves are about. They like cows, and children." if kind == "wolf" else "The dead are up. Get indoors.", "bad")

func _explore() -> void:
	for u in units: if u.kind == "folk" and u.inside < 0: _look(u.pos, 7)
	for s in sites: _look(s.mid(), 8)
## What has been seen from a tile once stays seen, so nobody looks again from the same one
var _looked := {}
func _look(p: Vector2, r: int) -> void:
	var k := Vector3i(int(p.x), int(p.y), r)
	if not _looked.has(k): _looked[k] = true; _reveal(p, r)
func _reveal(p: Vector2, r: int) -> void:
	var c := Vector2i(p)
	for y in range(-r, r + 1): for x in range(-r, r + 1):
		if x * x + y * y > r * r: continue
		var t := c + Vector2i(x, y)
		if in_map(t) and fog[t.y * D.S + t.x] == 0: fog[t.y * D.S + t.x] = 1; fog_dirty = true

func _traps() -> void:
	for i in items.duplicate():
		if i.t != "trap": continue
		for u in units:
			if u.kind == "folk" and u.alive and u.pos.distance_to(i.pos) < 0.75:
				items.erase(i)
				_a.set_point_solid(Vector2i(i.pos), false)
				ev("trap", {"at": i.pos})
				note("%s has found a trap. A wizard would have found it first." % u.name, "bad", i.pos)
				_hurt(u, 80, null)
				break

# ------------------------------------------------------------------ winning and losing

func goal_text(g: Array) -> Array:       # text, have, want
	match g[0]:
		"maureen": return ["Settle Maureen", 1 if Maureen.settled(self) else 0, 1]      # a village saved before she came has no such worry
		"people": return ["People", folk().size(), g[1]]
		"cows": return ["Cows fenced", tame(), g[1]]
		"gold": return ["Gold", gold, g[1]]
		"meals": return ["Meals put by", meals(), g[1]]
		"born": return ["Babies born", born, g[1]]
		"item": return ["Find the " + {"teapot": "Teapot", "shovel": "Shovel", "crown": "Crown", "cheese": "Cheese"}[g[1]], 1 if got.has(g[1]) else 0, 1]
		"kill": return [{"crypt": "Knock down the crypt", "giant": "Fell the giant" if g[2] == 1 else "Giants felled", "nest": "Burn out the nest", "wolf": "Wolves killed"}.get(g[1], str(g[1]).capitalize() + "s beaten"), kills.get(g[1], 0), g[2]]
	return Quest.goal(self, g)

func _goals() -> void:
	if realm: return
	if long: Long.tick(self); return
	if result != "": return
	var g := grown()
	if g.is_empty(): _end("loss", "There is nobody left. The cows have formed a committee."); return
	if not free and m().goal.all(func(x): var t := goal_text(x); return t[1] >= t[2]): _end("win", m().won); return
	if days_left() == 0: _end("loss", m().late); return
	if quest.size(): Quest.tick(self)

func _end(r: String, w: String) -> void:
	result = r; why = w
	ev("over")

# ------------------------------------------------------------------ crops, eggs, milk, calves

func _grow(dt: float) -> void:
	var s := season(); var odd: bool = Hag.on(self, "eggs") or sites.any(func(b): return b.type == "cot")
	for b in sites:
		if not b.done: continue
		match b.type:
			"coop": if b.raw + b.stock < (14 + 8 * Long.k(b.style)) * plenty: b.raw += dt * plenty * clime.egg * (0.05 if s == 3 else 0.105) * (1.0 + 0.55 * Long.k(b.style)) * (Dream.lay(self, b) if odd else 1.0)
			"flowers", "garden": if b.raw < 1.0 and s < 3: b.raw = minf(1.0, b.raw + dt / 150.0)
			"field":
				var damp := 1.0 + (0.35 * River.by(self, b.mid(), 5.0, 5.0) if dug.size() else 0.0)
				for i in 16:
					if b.crop[i] >= 0 and b.crop[i] < 1.0: b.crop[i] = minf(1.0, b.crop[i] + dt * damp * clime.crop / 170.0)
			"sty", "fold": Farm.grow(self, b, dt)
			"mill": Stores.grind(self, b, dt)
			"smoke": Stores.puff(self, b, dt)
			"pasture":
				var h := herd(b)
				var full: bool = h.size() >= 5      # no room, but if there is a pasture that has some, the calf is born by the gate and gets fetched
				if h.size() >= 2 and (not full or pasture_room() != null) and s != 3:
					b.raw += dt
					if b.raw > 65:
						b.raw = 0
						var c := _spawn("cow", b.mid() + Vector2(rng.randf_range(-1, 1), rng.randf_range(-1, 1)) if not full else _free_near(b.front(0, 1)))
						c.home = b.id if not full else -1; c.look = h[0].look % 3; c.calf = 60.0
						note("A calf. All legs and opinions.", "good", b.mid()); ev("moo")

# ------------------------------------------------------------------ walking

## One tick towards a tile. True once there.
func _walk(u: U, to: Vector2i, dt: float, k := 1.0, close := 0.2) -> bool:
	var end := Vector2(to) + Vector2(0.5, 0.5)
	if u.pos.distance_to(end) < close: u.anim = "idle"; return true
	if u.goal != to:
		u.goal = to
		var from := Vector2i(u.pos)
		if _a.is_point_solid(from):
			var plot := at(from)
			if plot and not plot.begun:
				u.goal = Vector2i(-1, -1); u.anim = "idle"
				if u.kind in D.PETS + ["cow", "pig", "sheep"] and not night() and u.foe < 0 and (u.kind != "cow" or u.lure < 0): return false      # comfortable where it is. Somebody will have to come and shift it
				_get_off(u, plot); u.anim = "walk"; return false      # it was pegged out round them
			u.pos = _free_near(u.pos); from = Vector2i(u.pos)
		var id := _a.get_id_path(from, to, true)
		if _a.fenced and u.kind in D.PETS:      # they stop at a fence, unless they were shut in by it
			for i in range(1, id.size()): if _a.through(id[i - 1], id[i]): if _by_foot(from): id = id.slice(0, i); break
		u.path = []
		# turning mid-step would cut a corner, so start square when there is a fence to clip
		if _a.fenced and id.size() > 1 and id[1].x != from.x and id[1].y != from.y and (_a.through(from, Vector2i(id[1].x, from.y)) or _a.through(from, Vector2i(from.x, id[1].y))): u.path.append(Vector2(from) + Vector2(0.5, 0.5))
		for t in id.slice(1): u.path.append(Vector2(t) + Vector2(0.5, 0.5))
	if u.path.is_empty(): u.anim = "idle"; return true
	var step_ := float(D.UNIT[u.type()].speed) * k * dt
	if u.kind == "folk" and u.age < D.ADULT: step_ *= 0.85
	if u.ill != "": step_ *= 0.5 if u.ill == "leg" else 0.8
	if laid.size() and laid.has(Vector2i(u.pos)) and ground(Vector2i(u.pos)) == PATH: step_ *= 1.35
	while step_ > 0 and not u.path.is_empty():
		var q: Vector2 = u.path[0]
		var d := u.pos.distance_to(q)
		if d <= step_: u.pos = q; step_ -= d; u.path.pop_front()
		else: u.face = (q - u.pos) / d; u.pos += u.face * step_; step_ = 0
	u.anim = "walk"
	return u.path.is_empty()

## Where to stand when going there. If the way in is blocked they settle on somewhere close by and stick to it: choosing again at every step had them jigging on the spot
func _way_in(u: U, s: Site, t: Vector2i) -> Vector2i:
	if open(t): return t
	if open(s.door()): return s.door()
	var had: Vector2i = u.task.get("by", Vector2i(-1, -1))
	if had.x < 0 or not open(had): had = Vector2i(_free_near(s.mid())); u.task["by"] = had
	return had
func _beside(u: U, s: Site, dt: float, k := 1.0) -> bool:
	if s.type in D.FLAT: return _walk(u, Vector2i(s.mid()), dt)
	var t := s.door()
	if not open(t):
		var o: Array = [s.tile + Vector2i(-1, 0), s.tile + Vector2i(s.w, 0), s.tile + Vector2i(0, -1), s.tile + Vector2i(0, s.h)].filter(func(q): return open(q))
		if u.goal in o: t = u.goal
		elif o.size(): t = o[0]; for q in o: if _by_foot(q): t = q; break
	return _walk(u, t, dt, k)

# ------------------------------------------------------------------ people

func _task(u: U, t: Dictionary, ordered := false) -> void:
	if u.task.get("k", "") == "train" and t.get("k", "") != "train" and u.task.has("paid"): gold += u.task.paid
	if u.kind == "folk": _tick_off(u.task, -1); _tick_off(t, 1)
	u.task = t
	u.order = ordered
	u.goal = Vector2i(-1, -1)
	u.wait = 0
	if u.inside >= 0: u.inside = -1
	u.foe = -1

func _do_folk(u: U, dt: float) -> void:
	u.age += D.AGE * dt * (D.ADULT / 14.0 if u.age < D.ADULT else (0.3 if soft() else 0.5))
	u.baby = maxf(0, u.baby - dt)
	var asleep: bool = u.task.get("k", "") in ["sleep", "rest"] and u.inside >= 0
	u.food = maxf(0, u.food - dt * (0.45 if asleep else 1.0) * (100.0 / 105.0) * clime.get("hunger", 1.0) * (1.4 if Bent.has(u, "iron") else 1.0))
	u.water = maxf(0, u.water - dt * clime.thirst * (0.45 if asleep else 1.0) * (100.0 / 95.0))
	if u.food <= 0 or u.water <= 0:
		if soft() and u.hp < 3.0:      # at death's door they still go and look, and nobody goes while they are on the way to it. A hungry village shrinks one at a time, with time to do something about it
			var way: bool = u.food <= 0 and u.task.get("k", "") == "eat" or u.water <= 0 and u.task.get("k", "") == "drink"
			if way: u.task["brink"] = u.task.get("brink", 0.0) + dt; if u.task.brink < 45.0: spared[u.id] = time + 1.5      # and a moment to turn round between the drink and the dinner
			if u.task.get("k", "") == "hide" or _near_beast(u.pos, 9.0): spared[u.id] = time + 6.0      # not while something is after them
			if time >= famine and spared.get(u.id, 0.0) < time: famine = time + 40.0; note("%s could not get to the food in time. There is some, but it is too far off." % u.name if u.food <= 0 and meals() > folk().size() / 2 else "There is %s. Build more, or make it cheaper." % ("not enough food" if u.food <= 0 else "not enough water in reach"), "bad", u.pos); _hurt(u, 3.0, null, "starved" if u.food <= 0 else "died of thirst")
		else: _hurt(u, dt * (0.4 if soft() else 1.1) if u.hp >= 3.0 else 3.0, null, "starved" if u.food <= 0 else "died of thirst")
		if not u.alive: return
	elif u.ill != "": if u.hp > u.top() * 0.45: u.hp -= dt * 0.5
	elif u.hp < u.top(): u.hp = minf(u.top(), u.hp + dt * (2.0 if asleep else 0.5))
	if u.age > 74 and rng.randf() < dt * (0.005 if soft() else 0.012): _die(u, "died of old age"); return
	if u.job in ["wizard", "priest"]: u.mana = minf(100, u.mana + dt * 1.6)
	var want: float = 62.0 + D.PRICE_MOOD[price] + D.TAX_MOOD[tax] + (10 if u.home >= 0 else -14) + (6 if u.food > 45 else (-26 if u.food < 15 else 0)) + (0 if u.water > 15 else -18) + (30 if bless > 0 else 0) + nice(u.home) + Folly.pride(self) + Bent.sulk(self, u) + (0 if not u.coat else (12 if season() == 3 else 4)) - (14 if u.ill != "" else 0) + clime.get("mood", 0.0)
	u.mood = lerpf(u.mood, clampf(want, 0, 100), dt * 0.03)
	if u.mood < 9 and not u.order and u.job == "" and u.grown() and rng.randf() < dt * 0.02:
		note("%s has left to find somewhere cheaper." % u.name, "bad", u.pos)
		_gone(u); return
	if u.home >= 0 and site(u.home) == null: u.home = -1
	if u.fine and not u.task.get("k", "") in ["wedding", "rest", "sleep"] or u.fine and u.inside >= 0: u.fine = false
	if u.busy > 0: u.busy -= dt; u.anim = "cast"; return
	u.fit = maxf(0, u.fit - dt * 0.05)
	if time < u.chat:      # a word with somebody on the way past
		var c := unit(u.chum)
		if c and c.alive and _near_beast(u.pos, 6.0) == null: u.anim = "flirt" if u.wait >= 0 and fposmod(time + u.id, 2.6) < 1.3 else "idle"; u.face = (c.pos - u.pos).normalized() if c.pos.distance_to(u.pos) > 0.05 else u.face; return
		u.chat = 0
	if Bent.be(self, u, dt): return
	u.think -= dt
	# trouble
	if u.think <= 0:
		u.think = rng.randf_range(0.35, 0.55)
		if _alarm(u): pass
		elif not u.order and u.task.get("k", "") in ["play", "idle"] and Playground.shelter(self, u): pass
		elif u.task.is_empty() or (not u.order and u.task.k in ["idle", "guard"]): _choose(u)
		elif u.order and _relief(u, 7.0 if u.task.k == "wedding" else clampf(7.0 + u.pos.distance_to(start) * 0.5, 7.0, 30.0)) and not u.task.k in ["eat", "drink", "train"] and (u.task.k != "fight" or _near_beast(u.pos, 4.5) == null): u.order = false; _choose(u)
		elif not u.order and not u.task.k in ["eat", "drink", "sleep"] and (u.water < 22 or u.food < 22) and _relief(u, 22.0): _choose(u)
	if not u.task.is_empty(): _work(u, dt)
	else: u.anim = "idle"

func _near_beast(p: Vector2, r: float) -> U:
	var best: U = null
	for b in _sort_of("beast"):
		if b.alive:
			var d: float = b.pos.distance_to(p)
			if d < r and seen(Vector2i(b.pos)): r = d; best = b
	return best

func _alarm(u: U) -> bool:
	if u.order: return u.task.k == "fight"
	var fighter: bool = u.job != ""
	var b := _near_beast(u.pos, {"soldier": 9.0, "wizard": 7.0, "priest": 6.0}.get(u.job, 3.6))
	if b == null or (b.kind in ["nest", "crypt", "giant", "camp"] and u.pos.distance_to(b.pos) > 4.5) or b.kind == "camp" and u.job != "": return false      # nobody takes on a whole camp unasked
	if u.job == "priest" and b.kind != "zombie": fighter = false      # he only does the dead. From anything else he runs
	if fighter and _astray(u, b): return false
	if fighter:
		if u.task.get("k", "") != "fight": _task(u, {"k": "fight", "u": b.id}); say(u, "fight", 0.4)
		return true
	if u.task.get("k", "") == "hide": return true
	if b.kind == "wolf" and u.grown() and u.hp > 25 and Bent.has(u, "brave"): _task(u, {"k": "fight", "u": b.id}); say(u, "fight", 0.4); return true
	if u.inside < 0:
		say(u, "raid" if b.kind == "raider" else ("risen" if Dead.risen(b) and b.name != "" else "scared"), 0.7)
		var roof := _best_site(u, func(s): return s.type == "hut"); _task(u, {"k": "hide", "t": 7.0, "b": roof.id if roof else -1})
	return true

## Who is doing what, counted once a step and kept up as they change their minds. Asking everybody every time took most of the day in a big village
var _tally := {"b": {}, "u": {}}
func _count_up() -> void:
	_tally.b.clear(); _tally.u.clear()
	for u in units: if u.kind == "folk": _tick_off(u.task, 1)
func _tick_off(t: Dictionary, n: int) -> void:
	var k: String = t.get("k", "")
	if k == "": return
	for q in ["b", "u"]:
		if not t.has(q): continue
		var c: Dictionary = _tally[q]
		if not c.has(k): c[k] = {}
		c[k][t[q]] = maxi(0, c[k].get(t[q], 0) + n)
func _claims(k: String, key: String, id: int, me: U) -> int:
	var c: Dictionary = _tally[key].get(k, {}); var n: int = c.get(id, 0)
	return n - 1 if n > 0 and me.task.get("k", "") == k and me.task.get(key, -1) == id else n

func _choose(u: U) -> void:
	if u.water < 48:
		var w := _best_site(u, func(s): return s.type == "well")
		if w: _task(u, {"k": "drink", "b": w.id}); say(u, "thirsty", 0.15); return
	if u.food < 52:
		var f := _best_site(u, func(s): return s.stock > _claims("eat", "b", s.id, u))
		if f: _task(u, {"k": "eat", "b": f.id}); return
		if u.food < 25: say(u, "hungry", 0.12)
	if u.job == "" and Feast.come(self, u): return
	if Pub.sway(self, u): return
	if night() and not u.job in ["soldier"]:
		_task(u, {"k": "sleep", "b": u.home if u.home >= 0 else _any_roof(u)})
		if u.home < 0: say(u, "homeless", 0.3)
		return
	if Ward.poorly(u) and sites.any(func(s): return s.type == "hospital" and s.done):
		var h := _best_site(u, func(s): return s.type == "hospital" and _claims("ward", "b", s.id, u) < 6)
		if h: _task(u, {"k": "ward", "b": h.id}); return
	if u.job != "":
		var spot := u.hold
		if spot.x < 0:
			var s := _best_site(u, func(x): return D.TRAIN.has(x.type) and D.TRAIN[x.type][0] == u.job)
			spot = Vector2(s.door()) + Vector2(0.5, 0.5) if s else u.pos
		if u.job == "soldier" and u.hold.x < 0: spot = _free_near(spot + Vector2(rng.randf_range(-4, 4), rng.randf_range(-3, 4)))
		if u.task.is_empty() or u.wait <= 0: _task(u, {"k": "guard", "at": spot}); u.wait = rng.randf_range(4, 9)
		return
	if Playground.shelter(self, u): return
	if not u.grown() and dice.randf() < 0.7 and Playground.go(self, u): return
	if u.age >= 7:
		var all := _jobs(u); var best := {}; var bs := 1e9
		for c in all: c["d"] = u.pos.distance_to(c.at) + c.p
		all.sort_custom(func(a, b): return a.d < b.d)
		if all.size(): best = all[0]
		for c in all.slice(0, 6):      # by how far it is to walk, as with the wells
			if c.d >= bs: break
			var n := _steps(u, Vector2i(c.at), site(c.t.b) if c.t.has("b") and not c.t.has("u") else null)
			if n > 0 and n + c.p < bs: bs = n + c.p; best = c
		if not best.is_empty(): _task(u, best.t); return
	if (u.task.is_empty() or u.wait <= 0) and u.grown() and u.job == "" and time > u.out:      # an hour to themselves
		var go := sites.filter(func(s): return D.OUTING.has(s.type) and s.done and s.type != ("barber" if u.girl else "beauty") and s.mid().distance_to(u.pos) < 26 and _claims("outing", "b", s.id, u) < (5 if s.type == "pub" else 3) and (s.type != "pub" or Pub.may(u)))
		if go.size() and dice.randf() < 0.5: _task(u, {"k": "outing", "b": go[dice.randi() % go.size()].id}); return
	if u.task.is_empty() or u.wait <= 0:
		if season() < 3 and u.job == "" and sites.any(func(s): return s.type in D.PRETTY):      # somewhere worth a walk
			var g := sites.filter(func(s): return s.type in D.PRETTY and s.done and s.raw > 0.4 and s.mid().distance_to(u.pos) < 14)
			if g.size() and rng.randf() < 0.35: _task(u, {"k": "smell", "b": g[rng.randi() % g.size()].id}); return
		var c: Vector2 = site(u.home).mid() if u.home >= 0 else start
		_task(u, {"k": "idle", "at": _free_near(c + Vector2(rng.randf_range(-4.5, 4.5), rng.randf_range(-3, 5)))})
		u.wait = rng.randf_range(2, 6)
		say(u, "kid" if not u.grown() else ("dear" if price >= 2 and rng.randf() < 0.5 else ("cold" if season() == 3 and rng.randf() < 0.4 else "idle")), 0.13)

## What the gardens near a hut are worth to whoever lives there. Worked out every few seconds, not for each of them each time
var _nice := {}
var _nice_t := -99.0
func nice(home: int) -> float:
	if absf(time - _nice_t) > 5.0:
		_nice_t = time; _nice.clear(); var g := sites.filter(func(s): return s.type in D.PRETTY and s.done)
		if g.size() or dug.size():
			for h in of("hut"):
				var x := 0.0
				for s in g: if s.mid().distance_to(h.mid()) < 9.0: x += (9.0 if s.type == "garden" else 3.0) * Flora.level(s.raw, season()) / 4.0
				_nice[h.id] = minf(18.0, x + 6.0 * River.by(self, h.mid()))
	return _nice.get(home, 0.0)
func _best_site(u: U, f: Callable) -> Site:
	var all: Array = []
	for s in sites: if s.done and s.fire <= 0 and f.call(s): all.append([u.pos.distance_to(s.mid()), s])
	if all.is_empty(): return null
	all.sort_custom(func(a, b): return a[0] < b[0])
	var best: Site = all[0][1]; var bd := 1e9; var from := Vector2i(u.pos)
	for q in all.slice(0, 12):      # by how far it is to walk: the one just over the river may be a hundred steps away
		if q[0] >= bd: break
		if from == q[1].door(): return q[1]
		var n := _steps(u, from, q[1])
		if n > 0 and n < bd: bd = n; best = q[1]
	return best
## How many steps to there, or to the door of that. 0 if there is no telling
func _steps(u: U, t: Vector2i, s: Site = null) -> int:
	if s: t = Vector2i(s.mid()) if s.type in D.FLAT else s.door()
	return _a.get_id_path(Vector2i(u.pos), t).size()
## Is there anything to be had, if they stop what they are doing? If not they had better go on collecting the eggs
func _relief(u: U, low: float) -> bool: return u.water < low and sites.any(func(s): return s.type == "well" and s.done) or u.food < low and sites.any(func(s): return s.done and s.stock > _claims("eat", "b", s.id, u))
## Too far from the post to go looking for trouble, unless it is right here
func _astray(u: U, b: U) -> bool: return not u.order and u.hold.x >= 0 and u.pos.distance_to(u.hold) > 14 and u.pos.distance_to(b.pos) > 3.0

func _jobs(u: U) -> Array:
	var o: Array = []
	var kid := not u.grown()
	var add := func(p: float, s: Site, t: Dictionary): o.append({"at": s.mid(), "p": p, "t": t})
	var glut := 12.0 if long and meals() > keeps() * 0.8 and not jobs.any(func(j): return j.k == "bread") else 1e9      # plenty put by. Only the emptier larders get filled
	for s in sites:
		if s.fire > 0: continue      # that is not mending, that is Doom.douse
		if s.fell:
			if not kid and s.fuse <= 0 and _claims("fell", "b", s.id, u) < Wreck.hands(s): add.call(-7.0, s, {"k": "fell", "b": s.id})
			continue
		if not s.done or (s.hp < D.B[s.type].hp - 1 and s.type != "field"):
			if not kid and _claims("build", "b", s.id, u) < 3: add.call(-6.0 if not s.done or s.type == "folly" and s.sow else 6.0, s, {"k": "build", "b": s.id})
			if not s.done: continue
		match s.type:
			"flowers", "garden": if s.raw < 0.95 and season() < 3 and _claims("tend", "b", s.id, u) < 1: add.call(3.0, s, {"k": "tend", "b": s.id})
			"fishing": if s.stock < minf(glut, (14 + 6 * Long.k(s.style)) * plenty) and u.age >= 9 and _claims("fish", "b", s.id, u) < 2 and shut.get(s.tile, 0.0) < time: add.call(-7.0 if meals() < 8 else 2.0, s, {"k": "fish", "b": s.id})
			"coop": if s.raw >= 2 and s.stock < minf(glut, 12 + 8 * Long.k(s.style)) and _claims("eggs", "b", s.id, u) < 1: add.call(-8.0 if meals() < 8 else 0.0, s, {"k": "eggs", "b": s.id})
			"field":
				if kid: continue
				if s.crop.any(func(c): return c >= 1.0):
					if _claims("reap", "b", s.id, u) < 4: add.call(-12.0, s, {"k": "reap", "b": s.id})
				elif s.sow and season() < 2 and s.crop.any(func(c): return c == -1.0) and _claims("sow", "b", s.id, u) < 3: add.call(-7.0, s, {"k": "sow", "b": s.id})
				if s.wheat > 0 and of("bakery").size() and _claims("haul", "b", s.id, u) < 2: add.call(-2.0, s, {"k": "haul", "b": s.id})
			"bakery": if not kid and s.raw + s.wheat > 0 and s.stock < minf(glut, 60 * plenty) and _claims("bake", "b", s.id, u) < 1: add.call(-6.0, s, {"k": "bake", "b": s.id})
			"sty", "fold": Farm.jobs(self, u, s, add)
			"mill", "granary", "smoke": Stores.jobs(self, u, s, add)
			"pasture":
				if kid: continue
				if s.stock < minf(glut, (14 + 6 * Long.k(s.style)) * plenty):
					for c in herd(s):
						if c.ready >= 1 and c.calf <= 0 and _claims("milk", "u", c.id, u) < 1: add.call(-4.0, s, {"k": "milk", "b": s.id, "u": c.id}); break
				if herd(s).size() + _claims_herd(s) < 5:
					for c in cows():
						if c.home < 0 and c.lure < 0 and not Maureen.is_her(self, c) and c.pos.distance_to(s.mid()) < 13 and seen(Vector2i(c.pos)) and shut.get(c.id, 0.0) < time and _claims("herd", "u", c.id, u) < 1:
							o.append({"at": c.pos, "p": -1.0, "t": {"k": "herd", "u": c.id}}); break
	if not kid and digs.size():
		var dj := River.job(self, u)
		if dj.size(): o.append({"at": Vector2(dj.t), "p": 0.5, "t": dj})
	if not kid and marks.size():
		var taken := {}
		for v in units: if v != u and v.kind == "folk" and v.alive and v.task.get("k", "") == "chop": taken[v.task.t] = true
		var near := marks.keys().filter(func(t): return not taken.has(t) and shut.get(t, 0.0) <= time)      # or the four nearest that nobody can get at keep them from the rest
		near.sort_custom(func(a, b): return u.pos.distance_squared_to(Vector2(a)) < u.pos.distance_squared_to(Vector2(b)))
		for t in near.slice(0, 4):
			if _stand(u.pos, t).x >= 0: o.append({"at": Vector2(t), "p": 1.0, "t": {"k": "chop", "t": t, "r": res_at(t)}}); break
	return o
func _claims_herd(_s: Site) -> int:
	return cows().filter(func(c): return c.lure >= 0).size()

func _work(u: U, dt: float) -> void:
	var t := u.task
	var s: Site = site(t.b) if t.has("b") else null
	if t.has("b") and s == null and not t.k in ["sleep", "hide"]: _task(u, {}); return
	var slow: float = (1.0 if u.mood > 25 else 0.6) * (0.55 if u.ill != "" else 1.0) * Bent.pace(u, t.k) * clime.get("work", 1.0)
	match t.k:
		"feast": Feast.work(self, u, dt)
		"play": Playground.work(self, u, s, dt)
		"race": Fair.run(self, u, dt)
		"stall": Fair.sell(self, u, dt)
		"shelter": Playground.indoors(self, u, s, dt)
		"merry": Pub.work(self, u, dt)
		"propose", "wooed", "wedding": Wed.work(self, u, dt)
		"ward": Ward.visit(self, u, dt)
		"bacon", "shear", "coat", "feed": Farm.work(self, u, s, dt)
		"dig": River.work(self, u, dt, slow)
		"fell": Wreck.work(self, u, s, dt, slow)
		"cover": Wreck.cover(self, u, dt)
		"douse": Doom.douse(self, u, s, dt)
		"idle", "guard":
			if _walk(u, Vector2i(t.at), dt, 0.6 if t.k == "idle" else 0.8): u.wait -= dt
			u.doing = "Keeping watch" if t.k == "guard" else ("Playing" if not u.grown() else "Taking the air")
		"move":
			u.doing = "Going where told"
			if _walk(u, Vector2i(t.at), dt):
				u.wait += dt
				if u.job != "" or u.wait > 9: _task(u, {"k": "guard", "at": t.at} if u.job != "" else {}); u.wait = 5
		"chop":
			var kind: String = t.r
			u.doing = "Chopping wood" if kind == "wood" else "Breaking rocks"
			if res_at(t.t) != kind:
				var nx := _next_res(u, Vector2(t.t) + Vector2(0.5, 0.5), kind) if u.order else Vector2i(-1, -1)
				_task(u, {"k": "chop", "t": nx, "r": kind} if nx.x >= 0 else {}, nx.x >= 0); return
			if not t.has("from"):
				t["from"] = _stand(u.pos, t.t)
				if t.from.x < 0: _task(u, {}); return
			if _walk(u, t.from, dt):
				if Vector2i(u.pos) != t.from:
					t.erase("from"); u.wait += 1.0
					if u.wait > 5: _task(u, {})
				else:
					u.face = (Vector2(t.t) + Vector2(0.5, 0.5) - u.pos).normalized(); u.anim = "chop" if kind == "wood" else "mine"
					var b := int(u.wait / 0.85); u.wait += dt * slow
					if int(u.wait / 0.85) != b: ev("chop", {"at": Vector2(t.t) + Vector2(0.5, 0.5), "t": t.t, "kind": kind})
					if u.wait > D.CHOP[kind]:
						u.wait = 0; _cleared(u, t.t, kind); say(u, "chop" if kind == "wood" else "mine", 0.12)
		"build":
			u.doing = "Building" if not s.done else "Mending"
			if _beside(u, s, dt):
				u.face = (s.mid() - u.pos).normalized(); u.anim = "hammer"
				if not s.begun:      # first everybody has to get off it
					var who := squatters(s); u.anim = "wave"; u.doing = "Moving everybody on" if who.size() else "Building"
					if s.shoo == 0.0 and who.size(): ev("float", {"at": u.pos, "text": "Shoo!"}); if who[0].kind == "cow": ev("moo")
					s.shoo += dt
					if s.shoo > 0.9: for v in who: if not leaving.has(v.id): _get_off(v, s)
					if s.shoo > 15.0 and not s.type in D.FLAT: for v in who: if Rect2(Vector2(s.tile), Vector2(s.w, s.h)).has_point(v.pos): v.pos = _free_near(v.pos)      # and there is always one
					if who.is_empty() or s.shoo > 15.0: s.begun = true; ev("begun", {"id": s.id, "at": s.mid()})
				elif not s.done:
					s.work += dt * slow
					if s.work >= D.B[s.type].work: _finish(s)
				else:
					s.hp += dt * (9.0 if not s.sow or s.type != "folly" else Folly.pace(s))
					if s.hp >= D.B[s.type].hp:
						s.hp = D.B[s.type].hp; _task(u, {})
						if s.type == "folly" and s.sow: Folly.built(self, s)
				if s.done and s.hp >= D.B[s.type].hp: _task(u, {})
		"eggs":
			u.doing = "Collecting eggs"
			if _beside(u, s, dt):
				u.anim = "pick"; u.wait += dt * slow
				if u.wait > 1.8:
					var n := mini(int(s.raw), 14 + 8 * Long.k(s.style) - s.stock)
					if n > 0: s.raw -= n; s.stock += n; made += n; ev("cluck", {"at": s.mid()}); ev("float", {"at": s.mid(), "text": "+%d eggs" % n})
					_task(u, {})
		"milk":
			u.doing = "Milking"
			var c := unit(t.get("u", -1))
			if c == null or c.home != s.id:
				var h := herd(s).filter(func(x): return x.ready >= 1 and x.calf <= 0)
				if h.is_empty(): _task(u, {}); return
				c = h[0]; _tick_off(t, -1); t["u"] = c.id; _tick_off(t, 1)
			if u.pos.distance_to(c.pos) < 0.95 or _walk(u, Vector2i(c.pos), dt, 1.0, 0.9):
				u.anim = "pick"; u.face = (c.pos - u.pos).normalized(); c.wait = 1.5; u.wait += dt * slow
				if u.wait > 2.6:
					if c.ready >= 1:
						c.ready = 0; s.stock += fed(3 + Long.k(s.style))
						ev("float", {"at": c.pos, "text": "+%d milk" % (3 + Long.k(s.style))}); say(u, "milk", 0.2)
					_task(u, {})
		"shoo":
			u.doing = "Keeping the hens out"
			if not Hag.on(self, "eggs"): _task(u, {}); return
			if _beside(u, s, dt): t["in"] = true; u.face = Vector2(0.2, 1).normalized(); u.anim = "wave" if fposmod(time, 3.0) < 1.4 else "idle"
		"herd":
			u.doing = "Fetching a cow"
			var c := unit(t.u)
			var p := pasture_room()
			var new_: bool = p == null and Maureen.unmet(self, c)      # nobody needs a fence to be snubbed
			if c == null or p == null and not new_ or c.home >= 0: if c: c.lure = -1
			if c == null or p == null and not new_ or c.home >= 0: _task(u, {}); return
			t["n"] = t.get("n", 0.0) + dt
			if t.n > 60.0 and not Maureen.is_her(self, c): c.lure = -1; shut[c.id] = time + 240.0; _task(u, {}); return      # she is across the water, or stuck
			if c.lure != u.id:
				if Maureen.is_her(self, c) and star.state != "eggs" and u.pos.distance_to(c.pos) < 2.4: Maureen.bolt(self)
				elif u.pos.distance_to(c.pos) < 1.3 or _walk(u, Vector2i(c.pos), dt, 1.0, 1.2) and u.pos.distance_to(c.pos) < 2.2:      # near enough, when it stands on the corner of its tile
					c.lure = u.id; say(u, "cow"); ev("moo"); u.goal = Vector2i(-1, -1)
			elif u.pos.distance_to(c.pos) > 3.2: u.anim = "wave"; u.face = (c.pos - u.pos).normalized()
			elif _walk(u, Vector2i(p.mid()), dt, 0.62) and c.pos.distance_to(p.mid()) < 2.4:
				if Maureen.is_her(self, c): _task(u, {}); Maureen.fenced(self, c, p); return
				c.home = p.id; c.lure = -1; c.hold = Vector2(-1, -1); c.goal = Vector2i(-1, -1); c.path = []
				ev("moo"); ev("fenced", {"at": c.pos})
				_task(u, {})
		"sow", "reap":
			u.doing = "Sowing" if t.k == "sow" else "Harvesting"
			var sowing: bool = t.k == "sow"
			if t.get("i", -1) < 0 or (s.crop[t.i] != -1.0 if sowing else s.crop[t.i] < 1.0):
				t["i"] = -1
				for i in 16:
					var j := (i * 5 + u.id * 3) % 16
					if (s.crop[j] == -1.0 if sowing else s.crop[j] >= 1.0) and not units.any(func(v): return v != u and v.task.get("b", -1) == s.id and v.task.get("i", -1) == j): t["i"] = j; break
				if t.i < 0 or (sowing and season() > 1): _task(u, {}); return
				u.wait = 0
			if _walk(u, s.tile + Vector2i(t.i % 4, t.i / 4), dt):
				u.anim = "sow" if sowing else "reap"; u.wait += dt * slow
				if u.wait > (0.9 if sowing else 1.1):
					u.wait = 0
					if sowing: s.crop[t.i] = 0.0
					else: s.crop[t.i] = -2.0; s.wheat += 2
		"haul":
			var ground_: bool = t.get("flour", false); u.doing = "Carrying flour" if ground_ else "Carrying wheat"
			if u.carry == 0:
				if _beside(u, s, dt) if s.type == "mill" else _walk(u, Vector2i(s.mid()), dt):
					var back: bool = s.type == "mill" and Stores.load_(self, s) == "wheat"; t["flour"] = s.type == "mill" and not back
					u.carry = mini(8, int(s.raw) if back else s.wheat)
					if back: s.raw -= u.carry
					else: s.wheat -= u.carry
					if u.carry == 0: _task(u, {})
					elif s.type == "mill": say(u, "mill", 0.3)
			else:
				var b := Stores.miller(self, u) if s.type == "field" else null
				if b == null: b = _best_site(u, func(x): return x.type == "bakery" and x.raw + x.wheat < 24)      # not another load for the one that has a heap already
				if b == null: b = _best_site(u, func(x): return x.type == "bakery")
				if b == null: s.wheat += u.carry; u.carry = 0; _task(u, {}); return
				if _beside(u, b, dt):
					if ground_: b.wheat += u.carry
					else: b.raw += u.carry
					u.carry = 0; _task(u, {})
		"bake":
			u.doing = "Baking"
			if s.raw < 1 and s.wheat < 1: _task(u, {}); return
			if _beside(u, s, dt):
				u.anim = "pick"; u.wait += dt * slow
				if u.wait > 1.5:
					u.wait = 0; var fine := s.wheat > 0; var lot := Stores.loaves(s, fine)
					if fine: s.wheat -= 1
					else: s.raw -= 1
					s.stock += fed(lot * (2 if plenty > 1.3 else 1)); count("bread", lot)
					if s.stock % 6 == 0: ev("float", {"at": s.mid(), "text": "+6 bread"})
					if s.stock >= 60 * plenty: _task(u, {})
		"eat":
			u.doing = "Off for something to eat"
			if _beside(u, s, dt):
				if s.stock <= 0: _task(u, {}); return
				u.anim = "eat"; u.wait += dt
				if u.wait > 1.3:
					s.stock -= 1; ate += 1; _pay(D.MEAL[price], u.pos)
					u.food = minf(100, u.food + (62 if s.type in ["bakery", "granary"] else 72 if s.type == "smoke" else 52))
					if s.type == "pasture": u.water = minf(100, u.water + 40)
					if price >= 2: say(u, "dear", 0.2)
					_task(u, {})
		"drink":
			u.doing = "Off for a drink"
			if _beside(u, s, dt):
				u.anim = "eat"; u.wait += dt
				if u.wait > 1.1: u.water = 100; _pay(1 + price, u.pos); _task(u, {})
		"store": Stores.work(self, u, s, dt)
		"sleep", "rest":
			u.doing = "Asleep"
			var up: bool = not night() if t.k == "sleep" else u.wait > 14
			if up or (t.k == "sleep" and u.water < 8): _task(u, {}); return
			if s == null: u.anim = "sleep"
			elif u.inside >= 0: u.wait += dt; u.anim = "sleep"
			elif _beside(u, s, dt): u.inside = s.id
			else: u.doing = "Going to bed"
		"hide":
			u.doing = "Running away"
			t.t -= dt
			if t.t <= 0 and _near_beast(u.pos, 6) == null: _task(u, {}); return
			if t.t < -12: _task(u, {}); return
			if s == null: _walk(u, Vector2i(start), dt, 1.35)
			elif u.inside < 0 and _beside_run(u, s, dt): u.inside = s.id
		"train":
			u.doing = "Learning to be a " + D.TRAIN[s.type][0]
			if _beside(u, s, dt):
				u.anim = "hammer" if s.type == "tower" else "cast"; u.wait += dt
				if u.wait > 5:
					t.erase("paid")
					u.job = D.TRAIN[s.type][0]; u.hp = u.top(); u.hold = Vector2(-1, -1); u.mana = 70
					note("%s is now a %s." % [u.name, u.job], "good", u.pos); ev("trained", {"at": u.pos}); say(u, u.job)
					_task(u, {})
		"court": var v := unit(t.u); _task(u, {}); if v: Wed.ask(self, u, v)      # from an old save
		"fish":
			u.doing = "Fishing"; t["n"] = t.get("n", 0.0) + dt
			if not t.has("at"):
				var spots := _shore(s.mid()).filter(func(q): return not units.any(func(v): return v != u and v.task.get("k", "") == "fish" and v.task.get("at", Vector2i(-1, -1)) == q[0]))
				for q in spots.slice(0, 5): if _reach(u.pos, Vector2(q[0])): t["at"] = q[0]; t["way"] = q[1]; break
				if not t.has("at"): shut[s.tile] = time + 40.0; _task(u, {}); return
			if _walk(u, t.at, dt):
				u.face = t.way; u.anim = "fish"; u.wait += dt * slow
				if u.wait > (7.0 if season() < 3 else 12.0):
					u.wait = 0; t["casts"] = t.get("casts", 0) + 1; ev("splash", {"at": u.pos + t.way * 1.1})
					if dice.randf() < 0.8: var n := fed(2 + Long.k(s.style)); s.stock += n; ev("float", {"at": u.pos, "text": "+%d fish" % n}); say(u, "fish", 0.25)
					else: say(u, "fish", 0.6)
					if t.casts >= 4 or s.stock >= (14 + 6 * Long.k(s.style)) * plenty: _task(u, {})
			elif t.n > 60: shut[s.tile] = time + 40.0; _task(u, {})
		"outing":
			t["n"] = t.get("n", 0.0) + dt; var slot := t.get("slot", -9) as int
			if slot == -9:
				var took := units.filter(func(v): return v != u and v.task.get("k", "") == "outing" and v.task.b == s.id).map(func(v): return v.task.get("slot", -9))
				for q in [0, 1, -1, 2, -2]: if not q in took and slot == -9: slot = q
				t["slot"] = slot
			var spot := s.door() + Vector2i(Site.spun(Vector2(slot if s.type in ["gym", "pub"] else 0, 0), s.turn))
			u.doing = "Off to the %s" % Long.title(s.type, s.style).to_lower()
			if t.n > 40 and not t.has("in"): u.out = time + 30; _task(u, {}); return
			if t.has("in") or _walk(u, _way_in(u, s, spot), dt):
				if not t.has("in"): t["in"] = true; t["said"] = 0.0
				u.wait += dt; t.said -= dt
				if s.type == "gym": u.doing = "Lifting things"; u.anim = "lift"; u.face = Vector2(s.out())
				elif s.type == "pub": Pub.drink(self, u, dt)
				else: u.doing = "Having their hair done" if s.type == "beauty" else "In the chair"; u.inside = s.id; u.anim = "idle"
				if t.said <= 0: t.said = 3.5; say(u, {"gym": "gym", "beauty": "salon", "barber": "barber", "pub": "pub"}[s.type], 0.55)
				if u.wait > D.OUTING[s.type]:
					_pay(2 + price + Long.k(s.style), u.pos); u.out = time + 80; u.mood = minf(100, u.mood + (8 if s.type == "gym" else 18)); u.inside = -1
					if s.type == "pub": Pub.out(self, u); u.flirty = 0; return
					if s.type == "gym": u.fit = minf(100, u.fit + 34)
					else: u.glam = time + 50; ev("glam", {"at": u.pos}); if s.type == "barber": Town.rumour(self, Vector2(s.door()) + Vector2(0.5, 0.5))
					_task(u, {"k": "show", "of": "flex" if s.type == "gym" else ("glow" if u.girl else "trim")}); u.flirty = 0
		"show":
			u.doing = "Showing off"
			if not t.has("at"): t["at"] = Vector2i(_free_near(u.pos + Vector2(0, 1.2)))
			if _walk(u, t.at, dt) or u.wait > 0:
				if u.wait == 0: say(u, t.of)
				u.wait += dt; u.anim = "flex" if t.of == "flex" else "preen"; u.face = Vector2.from_angle(PI / 2 + sin(u.wait * 1.6) * 0.9)
				if u.wait > 4.5: _task(u, {}); u.wait = 0
		"tend":
			u.doing = "Gardening"
			t["n"] = t.get("n", 0.0) + dt
			if s == null or s.raw >= 1.0 or t.n > 40: _task(u, {}); return
			if _beside(u, s, dt):
				u.face = (s.mid() - u.pos).normalized(); u.anim = "sow"; s.raw = minf(1.0, s.raw + dt * 0.03); u.wait += dt
				if u.wait > 9: _task(u, {})
		"smell":
			u.doing = "Smelling the flowers"
			t["n"] = t.get("n", 0.0) + dt
			if s == null or t.n > 30: _task(u, {}); return
			if _beside(u, s, dt):
				u.face = (s.mid() - u.pos).normalized(); u.anim = "idle"; u.wait += dt
				if u.wait > 6: u.mood = minf(100, u.mood + 8); ev("smelt", {"at": u.pos}); _task(u, {})
		"stroke":
			var v := unit(t.u)
			if v == null: _task(u, {}); return
			u.doing = "Stroking %s" % v.name; var near: bool = u.pos.distance_to(v.pos) < (1.15 if v.kind == "horse" else 0.95)
			if near or _walk(u, Vector2i(v.pos), dt, 1.15):
				if near: v.wait = 0.6; v.path = []; v.goal = Vector2i(-1, -1); v.hold = Vector2(-1, -1); v.anim = "idle" if v.kind == "horse" else "sit"
				u.face = (v.pos - u.pos).normalized() if v.pos != u.pos else u.face; u.anim = "wave" if v.kind == "horse" else "pet"; u.wait += dt
				if u.wait > 2.6:
					u.mood = minf(100, u.mood + 15); ev("hearts", {"at": v.pos}); ev("petted", {"at": v.pos, "k": v.kind}); _task(u, {})
		"pick":
			u.doing = "Fetching something shiny"
			var i := items.filter(func(x): return x.id == t.i)
			if i.is_empty(): _task(u, {}); return
			if u.pos.distance_to(i[0].pos) < 0.9 or (_walk(u, Vector2i(i[0].pos), dt) and u.pos.distance_to(i[0].pos) < 1.6):
				items.erase(i[0])
				if i[0].t == "chest":
					var n := rng.randi_range(5, 10) * 10
					count("chests", 1); gold += n; ev("float", {"at": i[0].pos, "text": "+%d gold" % n}); ev("coin")
					note("%s found %d gold. Finders keepers, and you are the finder." % [u.name, n], "coin", u.pos)
				else:
					got[i[0].t] = true
					note("%s has the %s!" % [u.name, i[0].t], "good", u.pos); ev("trained", {"at": u.pos})
				_task(u, {})
		"fight": _fight(u, dt)

func _beside_run(u: U, s: Site, dt: float) -> bool: return _walk(u, s.door() if open(s.door()) else Vector2i(s.mid()), dt, 1.3)

func _pay(n: int, p: Vector2) -> void:
	gold += n; earned += n
	ev("pay", {"at": p, "n": n})

func _finish(s: Site) -> void:
	if not s.begun and not s.type in D.FLAT: for v in squatters(s): if Rect2(Vector2(s.tile), Vector2(s.w, s.h)).has_point(v.pos): v.pos = _free_near(v.pos)
	s.done = true; s.begun = true
	note("%s finished." % Long.title(s.type, s.style), "good", s.mid())
	ev("built", {"id": s.id, "at": s.mid()}); Farm.open_(self, s)
	if s.type == "hut":
		for u in grown(): if u.home < 0 and u.mate >= 0 and s.id == empty_hut_id(s): u.home = s.id; unit(u.mate).home = s.id; break
func empty_hut_id(s: Site) -> int: return s.id if not grown().any(func(u): return u.home == s.id) or couples_in(s.id) < Home.hold(s) and s.style > 1 else -1

# ------------------------------------------------------------------ fighting

## Whoever is nearest drops what they are doing and goes for it. Farmhands will mob a wolf, not a giant. Returns how many went.
func rally(id: int) -> int:
	var b := unit(id)
	if b == null or not b.alive or not b.kind in D.BEASTS: return 0
	var small: bool = b.kind in D.SMALL
	var men := grown().filter(func(u): return u.pos.distance_to(b.pos) < 30.0 and not u.away and (u.job != "" or (small and u.hp > u.top() * 0.4)) and (u.job != "priest" or b.kind in ["zombie", "crypt"]))
	men.sort_custom(func(x, y): return x.pos.distance_to(b.pos) - (9.0 if x.job != "" else 0.0) < y.pos.distance_to(b.pos) - (9.0 if y.job != "" else 0.0))
	men = men.slice(0, 4 if small else 99)
	for u in men: _task(u, {"k": "fight", "u": b.id}, true); u.hold = u.pos if u.job != "" else u.hold
	if men.size(): say(men[0], "fight")
	return men.size()

func _fight(u: U, dt: float) -> void:
	u.doing = "Fighting"
	var b := unit(u.task.u)
	if b == null or not b.alive:
		var on: bool = u.task.get("all", false); var nx := _near_beast(u.pos, 14 if on else 8)
		if nx and (u.job != "" or (u.order and nx.kind in D.SMALL)): var o := u.order; u.task = {"k": "fight", "u": nx.id, "all": on}; u.order = o; u.goal = Vector2i(-1, -1)
		else: _task(u, {})
		return
	if _astray(u, b): _task(u, {}); return
	_attack(u, b, dt, {"wizard": 5.0, "priest": 4.0}.get(u.job, 1.0))

func _attack(u: U, b: U, dt: float, reach := 1.0) -> void:
	var r: float = reach + ({"giant": 0.9, "nest": 0.7, "crypt": 1.2, "camp": 1.2}.get(b.kind, 0.0))
	if u.pos.distance_to(b.pos) <= r + 0.15:
		u.face = (b.pos - u.pos).normalized()
		u.anim = "zap" if reach > 2 else "hit"
		if u.cool <= 0:
			u.cool = D.UNIT[u.type()].rate
			ev("strike", {"id": u.id, "to": b.id, "zap": reach > 2})
			var n: float = D.UNIT[u.type()].dmg * rng.randf_range(0.8, 1.2) * (1.0 + u.fit * 0.004) * (2.0 if Bent.has(u, "brave") else 1.0) * u.might * (clime.get("might", 1.0) if u.kind == "folk" else 1.0)
			if u.job == "priest" and b.kind == "zombie": n *= 4
			if Dead.risen(u): n *= 0.4
			_hurt(b, n, u)
	else:
		if u.goal != Vector2i(b.pos) and u.goal.x >= 0 and Vector2(u.goal).distance_to(b.pos) < 1.6 and not u.path.is_empty(): _walk(u, u.goal, dt, 1.1)
		else: _walk(u, Vector2i(b.pos), dt, 1.1)

func _hurt(u: U, n: float, by: U, how := "") -> void:
	if not u.alive or u.kind in D.PETS or D.CREW.has(u.kind): return
	u.hp -= n
	if by or n > 5:
		u.hit = 0.25; ev("hurt", {"id": u.id, "at": u.pos, "n": n})
		if u.kind in D.BEASTS and by and by.alive: u.foe = by.id
	if u.hp <= 0: _die(u, how if how != "" else ("was killed by a %s" % D.UNIT[by.kind].name.to_lower() if by and by.kind != "folk" else "walked into a trap"))

func _die(u: U, how: String) -> void:
	u.alive = false
	ev("die", {"id": u.id, "kind": u.kind, "at": u.pos})
	if u.kind == "folk":
		died += 1
		if u.mate >= 0 and unit(u.mate): unit(u.mate).mate = -1
		if u.task.has("paid"): gold += u.task.paid
		if u.carry: u.carry = 0
		for c in units: if c.lure == u.id: c.lure = -1
		graves.append({"pos": Vector2(Vector2i(u.pos)) + Vector2(0.5, 0.5), "name": u.name, "age": int(u.age), "id": died, "t": time, "s": -1, "by": -1})
		var loose := graves.filter(func(g): return g.get("s", -1) < 0 and g.get("by", -1) < 0)
		if loose.size() > (24 if not long or of("cemetery").size() else 8): graves.erase(loose[0])
		note("%s %s, aged %d." % [u.name, how, int(u.age)], "bad", u.pos)
	elif u.kind in D.STOCK:
		if u.kind == "cow" and quest.size(): quest.cows += 1
		note("%s the %s has been eaten." % [u.name, u.kind], "bad", u.pos)
	else:
		kills[u.kind] = kills.get(u.kind, 0) + 1
		if u.kind in ["nest", "crypt", "giant"]: note({"nest": "The wasp nest is finished.", "crypt": "The crypt is rubble.", "giant": "The giant is down! Mind the turnips."}[u.kind], "good", u.pos)
		elif u.kind == "raider" and realm == null: War.fell(self, u)
		elif u.kind == "camp": War.won(self, u)
		elif u.kind == "wolf": gold += 5; ev("float", {"at": u.pos, "text": "+5 pelt"})
func _gone(u: U) -> void:
	u.alive = false
	if u.mate >= 0 and unit(u.mate): unit(u.mate).mate = -1

func _ruin(s: Site) -> void:
	sites.erase(s); _sid.erase(s.id); _block(s, false)
	for u in units:
		if u.inside == s.id: u.inside = -1; u.pos = _free_near(s.mid())
		if u.home == s.id:
			u.home = -1
			if D.CREW.has(u.kind): u.alive = false      # whoever came with it goes with it
		if u.task.get("b", -1) == s.id: _task(u, {})
	ev("ruin", {"at": s.mid(), "id": s.id})

func _do_cow(c: U, dt: float) -> void:
	c.ready = minf(1.0, c.ready + dt / 34.0)
	c.calf = maxf(0, c.calf - dt)
	if c.hp < c.top(): c.hp += dt
	if Maureen.is_her(self, c) and Maureen.live(self, c, dt): return
	if c.lure >= 0:
		var l := unit(c.lure)
		if l == null or not l.alive or l.task.get("k", "") != "herd": c.lure = -1
		elif c.pos.distance_to(l.pos) > 1.25: _walk(c, Vector2i(l.pos), dt, 1.25)
		else: c.anim = "idle"
		return
	if c.wait > 0:
		c.wait -= dt; c.anim = "graze"
		return
	if c.home >= 0:
		var s := site(c.home)
		if s == null: c.home = -1; return
		if c.goal.x < 0: c.goal = s.tile + Vector2i(rng.randi_range(1, s.w - 2), rng.randi_range(1, s.h - 2)); var g := c.goal; c.goal = Vector2i(-1, -1); c.hold = Vector2(g)
	elif c.hold.x < 0: c.hold = Vector2(Vector2i(_free_near(c.pos + Vector2(rng.randf_range(-3, 3), rng.randf_range(-3, 3)))))
	if c.hold.x < 0 or _walk(c, Vector2i(c.hold), dt, 0.45):
		c.wait = rng.randf_range(3, 9); c.hold = Vector2(-1, -1); c.goal = Vector2i(-1, -1)

# ------------------------------------------------------------------ horses, boxers and cats

var dice := RandomNumberGenerator.new()      # their own, so that a wandering cat does not change the weather
var woof := -99.0
var mouse := 60.0
func pets(kind: String) -> Array: return units.filter(func(u): return u.kind == kind and u.alive)
func _cow_name() -> String:
	var used := cows().map(func(c): return c.name); var all: Array = D.CALLED.cow
	for i in all.size(): var n: String = all[(next * 7 + i) % all.size()]; if not n in used: return n
	return all[next % all.size()]
func _pets() -> void:
	dice.seed = land + int(time)
	for k in D.PETS: while pets(k).size() < (4 if k == "dog" else 2): _pet(k, start)
func _pet(kind: String, p: Vector2) -> U:
	var used := pets(kind).map(func(c): return c.name); var all: Array = D.CALLED[kind]; var i := 0
	if kind == "cat" or used.size(): i = dice.randi() % all.size() if kind != "dog" else 0      # dogs come in order: Summer first, then Remi, then one of most sorts. The first horse is always Rebel
	while all[i % all.size()][0] in used and used.size() < all.size(): i += 1
	var u := U.new(); u.id = next; next += 1; u.kind = kind; u.name = all[i % all.size()][0]; u.girl = all[i % all.size()][1]; u.hp = u.top(); u.look = i % all.size() if kind != "dog" else all[i % all.size()][2]
	u.pos = _spot(p, 5.0); u.pos = p + Vector2(0, 2) if u.pos.x < 0 else u.pos + Vector2(0.5, 0.5); units.append(u); _byid[u.id] = u; return u
## Somewhere open near there, off the fields and out of the pastures
func _spot(c: Vector2, r: float) -> Vector2:
	for i in 14:
		var t := Vector2i(c + Vector2.from_angle(dice.randf() * TAU) * r * sqrt(dice.randf()))
		if open(t) and at(t) == null: return Vector2(t)
	return Vector2(-1, -1)
func _young() -> void:
	for k in D.PETS:
		var all := pets(k); var mums := all.filter(func(u): return u.girl and u.calf <= 0)
		if mums.is_empty() or mums.size() == all.size() or all.size() >= (5 if k == "dog" else 3) + 2 * of({"dog": "kennel", "horse": "stable"}.get(k, "-")).size() + (0 if not long else mini(folk().size() / 14, 5)) or dice.randf() > 0.3: continue
		var b := _pet(k, mums[0].pos); b.calf = 90.0; b.look = mums[0].look; b.pos = mums[0].pos
		note({"dog": "%s has had a puppy. It is called %s and it has already eaten a shoe.", "cat": "%s has had a kitten. It is called %s. It owns the place.", "horse": "%s has had a foal. It is called %s and it is mostly legs."}[k] % [mums[0].name, b.name], "good", b.pos); ev("hearts", {"at": b.pos})
func _tag_along(p: U, to: Vector2, dt: float, k: float) -> void:      # only looks for a new path once the old one is well out
	if p.goal.x < 0 or p.path.is_empty() or Vector2(p.goal).distance_to(to) > 2.0: _walk(p, Vector2i(to), dt, k)
	elif _walk(p, p.goal, dt, k): p.path = []; p.goal = Vector2i(-1, -1)      # got there, so look again for where they are now
func _do_pet(p: U, dt: float) -> void:
	if star.get("state", "") == "dog" and p == Maureen.dog(self):      # told to see to her
		var her := Maureen.cow(self); p.wait = 0; p.hold = Vector2(-1, -1)
		if p.pos.distance_to(her.pos) > 1.3: _tag_along(p, her.pos, dt, 1.5)
		if time - woof > 1.6: woof = time; ev("bark", {"at": p.pos, "id": p.id})
		return
	p.calf = maxf(0, p.calf - dt); p.think -= dt
	if p.kind != "cat" and (p.inside >= 0 or night() and p.foe < 0) and (p.inside >= 0 or p.think <= 0 or p.bunk >= 0):      # off to its own bed
		var bed: Site = site(p.bunk) if p.inside >= 0 else Farm.bed(self, p); p.think = minf(p.think, 0.5)
		if bed and night():
			if p.inside >= 0:
				if p.kind == "dog" and _near_beast(p.pos, 14.0): p.inside = -1; p.think = 0.0
				else: return
			elif p.kind != "dog" or _near_beast(p.pos, 14.0) == null:
				if _walk(p, bed.door(), dt, 1.2, 0.5): p.inside = bed.id; p.wait = 0; p.hold = Vector2(-1, -1)
				return
		else: p.inside = -1
	if p.kind == "dog":
		if p.think <= 0:
			p.think = 0.5; var b := _near_beast(p.pos, 9.0 if p.bunk < 0 else 14.0) if p.calf <= 0 else null; p.foe = b.id if b and b.kind in D.SMALL and b.pos.distance_to(start) < 24 else -1
			if b and time - woof > 45: woof = time; ev("bark", {"at": p.pos, "id": p.id}); note("%s is barking. Something is out there." % p.name, "bad", b.pos)
			if unit(p.lure) == null:      # everybody needs somebody
				var g := folk(); if g.size(): p.lure = g[dice.randi() % g.size()].id
		var foe := unit(p.foe)
		if foe and foe.alive:
			p.wait = 0; p.hold = Vector2(-1, -1)
			if p.pos.distance_to(foe.pos) > 1.1: _tag_along(p, foe.pos, dt, 1.35)
			else:
				p.anim = "idle"; p.face = (foe.pos - p.pos).normalized() if foe.pos != p.pos else p.face
				if p.cool <= 0: p.cool = 1.0; ev("strike", {"id": p.id, "to": foe.id, "zap": false}); ev("bark", {"at": p.pos, "id": p.id}); _hurt(foe, D.UNIT.dog.dmg * (1.0 if p.bunk < 0 else 2.0) * (0.35 if foe.kind == "raider" else 1.0), null)
			return
		var o := unit(p.lure)
		var far_ := p.pos.distance_to(o.pos) if o else 0.0; var may_ := o != null and p.wait <= 0 and o.inside < 0 and not night() and o.pos.distance_to(start) < 26
		if not may_: p.task.erase("tag")
		elif far_ > 3.4: p.task["tag"] = true
		elif far_ < 1.7 and p.task.has("tag"): p.task.erase("tag"); p.wait = dice.randf_range(1.5, 4.0); p.anim = "sit" if dice.randf() < 0.6 else "idle"; p.path = []; p.goal = Vector2i(-1, -1); return      # caught up, so have a sit down
		if p.task.has("tag"): p.hold = Vector2(-1, -1); _tag_along(p, o.pos, dt, 1.0 if p.pos.distance_to(o.pos) < 8 else 1.4); return
		if o and night() and p.wait <= 0 and p.hold.x < 0:
			var h := site(o.home); if h and p.pos.distance_to(h.mid()) > 3.0: p.hold = Vector2(h.door()); p.busy = 1.0
	if p.wait > 0: p.wait -= dt; return
	if p.hold.x < 0:
		var c := p.pos; var r := 3.5
		if p.kind == "cat" and sites.size() and dice.randf() < 0.6: c = sites[dice.randi() % sites.size()].mid(); r = 3.0
		if p.kind == "horse": r = 7.0
		if c.distance_to(start) > (18.0 if not long else 26.0): c = c.lerp(start, 0.5)
		p.hold = _spot(c, r); p.goal = Vector2i(-1, -1); p.busy = 2.0 if p.kind == "horse" and dice.randf() < 0.2 and not night() else 1.0      # off for a gallop
	if p.hold.x < 0 or _walk(p, Vector2i(p.hold), dt, p.busy, 0.4):
		p.hold = Vector2(-1, -1); p.goal = Vector2i(-1, -1); var q := dice.randf()
		p.wait = dice.randf_range(5, 13) * (2.5 if night() and p.kind != "cat" else 1.0)
		p.anim = ("graze" if q < 0.7 else "idle") if p.kind == "horse" else ("lie" if q < (0.35 if not night() or p.kind == "cat" else 0.95) else ("sit" if q < 0.8 else "idle"))
		if p.kind == "cat" and time > mouse and seen(Vector2i(p.pos)): mouse = time + 260.0; note(["%s has brought you a mouse. It is not quite dead.", "%s has knocked something off a shelf, on purpose.", "%s is asleep in somebody's dinner."][dice.randi() % 3] % p.name, "", p.pos)

func _do_beast(b: U, dt: float) -> void:
	if b.kind == "raider" and realm: return      # the Realm does their thinking
	if b.kind == "raider": War.raid(self, b, dt); return
	b.think -= dt
	if Dead.work(self, b, dt): return
	match b.kind:
		"camp": War.tents(self, b, dt); return
		"nest":
			b.hp = minf(b.top(), b.hp + dt * 0.5)
			b.wait -= dt
			if b.wait <= 0:
				b.wait = 13.0
				if units.filter(func(u): return u.kind == "wasp" and u.alive and u.home == b.id).size() < 4:
					var w := _spawn("wasp", _free_near(b.pos + Vector2(rng.randf_range(-2, 2), rng.randf_range(-2, 2)))); w.home = b.id; w.hold = b.pos
			return
		"crypt":
			b.wait -= dt
			if b.foe >= 0 and b.wait <= 0 and b.hp < b.top():
				b.wait = 16.0; b.foe = -1
				for i in 2: _spawn("zombie", _free_near(b.pos + Vector2(0, 2)))
				ev("groan")
			return
		"zombie":
			if not night():
				if b.foe < 0 or rng.randf() < 0.5: _hurt(b, dt * 7.0, null)
				if not b.alive: return
			if of("church").any(func(s): return s.mid().distance_to(b.pos) < 6): _hurt(b, dt * 6.0, null)
			if not b.alive: return
		"giant":
			b.hp = minf(b.top(), b.hp + dt * 1.5)
			b.wait += dt
	if b.think <= 0:
		b.think = 0.6
		b.foe = _prey(b)
	var t := unit(b.foe)
	if b.kind == "wolf" and b.home == -2: t = null
	if t and t.alive and t.inside < 0:
		_attack(b, t, dt, 1.5 if b.kind == "giant" else 1.0)
		if not t.alive and b.kind == "wolf": b.home = -2; b.foe = -1
		return
	match b.kind:
		"wolf":
			if b.home == -2:
				if _walk(b, Vector2i(den), dt, 0.8): b.alive = false
			else:
				if _walk(b, Vector2i(start), dt, 0.7): b.home = -2
		"zombie":
			var s := _nearest_hut(b)
			if s and _beside(b, s, dt): _smash(b, s)
			elif s == null: _walk(b, Vector2i(start), dt)
		"wasp": if b.pos.distance_to(b.hold) > 3 or b.path.is_empty(): _walk(b, Vector2i(_free_near(b.hold + Vector2(rng.randf_range(-3, 3), rng.randf_range(-3, 3)))) if b.path.is_empty() else b.goal, dt, 0.5)
		"giant":
			if b.wait > 330:      # he gets peckish
				var s := _nearest_hut(b)
				if s and _beside(b, s, dt): _smash(b, s)
				if b.wait > 400: b.wait = 180
				elif b.wait - dt <= 330: note("The giant is coming for his dinner.", "bad", b.pos); ev("stomp")
			elif not _walk(b, Vector2i(b.hold), dt): pass
			else: b.anim = "sleep"

func _smash(b: U, s: Site) -> void:
	b.anim = "hit"; b.face = (s.mid() - b.pos).normalized()
	if b.cool > 0: return
	b.cool = D.UNIT[b.kind].rate
	s.hp -= D.UNIT[b.kind].dmg
	ev("thump", {"at": s.mid()})
	if s.hp <= 0: note("The %s has been flattened." % Long.title(s.type, s.style).to_lower(), "bad", s.mid()); _ruin(s)
func _nearest_hut(b: U) -> Site:
	var best: Site = null; var bd := 1e9
	for s in sites:
		if s.type in D.FLAT: continue
		var d: float = s.mid().distance_to(b.pos)
		if d < bd: bd = d; best = s
	return best

func _prey(b: U) -> int:
	var reach: float = {"wolf": 13.0, "wasp": 6.5, "zombie": 8.0, "giant": 6.0}[b.kind]
	var best := -1
	var cur := unit(b.foe)
	for u in units:
		if not u.alive or u.inside >= 0 or u.kind != "folk" and not u.kind in D.STOCK: continue
		if u.kind != "folk" and b.kind in ["wasp", "zombie"]: continue
		if b.kind == "wasp" and u.pos.distance_to(b.hold) > 8.5: continue
		var d: float = u.pos.distance_to(b.pos)
		if u == cur: d -= 1.5
		if b.kind == "wolf" and u.job == "soldier": d += 4 if d > 2 else 0
		if d < reach: reach = d; best = u.id
	return best

# ------------------------------------------------------------------ keeping it

## A better building there and then, for money, instead of waiting for the builders to get round to it
func upgrade_price(s: Site) -> int: return maxi(10, (Long.price(s.type, s.style + 1) - Long.price(s.type, s.style)) / 10 * 5 + 10) if can_upgrade(s) else 0
func can_upgrade(s: Site) -> bool: return long and s.done and s.style < era and s.type != "field" and not s.type in D.SAME
func upgrade(id: int) -> String:
	var s := site(id)
	if s == null or not can_upgrade(s): return "It is already the latest thing"
	var n := upgrade_price(s)
	if gold < n: return "That costs %d gold" % n
	gold -= n; s.style += 1; s.hp = D.B[s.type].hp; ev("rebuilt", {"id": s.id, "at": s.mid()}); return ""

var wed := {}       # the wedding being held. See wed.gd
var woo_t := 0.0
var pox := 90.0     # until somebody falls ill. See ward.gd
var star := {}      # Maureen. See maureen.gd
var hag := {}       # the hedge witch, and what she has done. See hag.gd
var hex := {}
var robot_t := 0.0
var guest_t := 60.0      # strangers and rumours. See town.gd
var told := 0.0
var heard_: Array = []
var word := ""
var dream := {}     # what the village is trying to be, and who is at the door. See dream.gd
var dreamt: Array = []
var law := {}      # thieves: see Law
var boom_t := -99.0      # when something last went up
var champ := {}      # who caught the cheese last
var call_t := 330.0
var caller := {}
var last_call := ""
var plumb := 0      # 1 once he has asked, 2 once he has been told
var gift := ""      # the next one of these is free
var dear := {}      # and this one is double, until
const KEEP := ["hard", "quest", "clime", "doom", "fly", "saps", "law", "rot", "laid", "boom_t", "champ", "feast", "famine", "plenty", "ate", "made", "shut", "mouse", "war", "dead_n", "larder", "wave", "hag", "hex", "guest_t", "robot_t", "told", "heard_", "word", "dream", "dreamt", "call_t", "caller", "last_call", "plumb", "gift", "dear", "digs", "dug", "beds", "turns", "wed", "pox", "star", "mission", "free", "time", "gold", "wood", "stone", "marks", "plans", "named", "owed", "long", "land", "era", "jobs", "jobs_done", "job_t", "lately", "tally", "rank", "price", "tax", "items", "graves", "got", "kills", "next", "terrain", "fog", "result", "why", "raid_t", "raid_n", "bless", "start", "far", "den", "most", "earned", "born", "died"]
func save() -> Dictionary:
	var d := {"v": 1, "rng": rng.state, "units": units.map(func(u): return u.pack()), "sites": sites.map(func(s): return s.pack())}
	for k in KEEP:
		var x = get(k)
		d[k] = x.duplicate(true) if x is Dictionary or x is Array else (x.slice(0) if x is PackedByteArray else x)
	return d
func restore(d: Dictionary) -> bool:
	if d.get("v", 0) != 1: return false
	if not d.has("wood"): d.wood = 60; d.stone = 30; d.marks = {}; d.plans = []      # saved before there was any
	if not d.has("named"): d.named = []
	if not d.has("owed"): d.owed = 0
	for k in KEEP: if d.has(k): set(k, d[k])
	_looked.clear(); _kin_n = Vector2i(-1, -1); _where_n = Vector2i(-1, -1); D.S = int(sqrt(terrain.size())); if not long and homes.is_empty(): land = int(m().seed)
	rng.state = d.rng
	units = d.units.map(func(x): return U.unpack(U.new(), x))
	sites = d.sites.map(func(x): return U.unpack(Site.new(), x))
	for u in units: _byid[u.id] = u; u.goal = Vector2i(-1, -1)
	for s in sites: _sid[s.id] = s
	_grid()
	if feast.size() and feast.at.x >= 0: _a.set_point_solid(feast.tile, true); Fair.block(self, true)
	for u in units: if u.kind == "cow" and u.name == "": u.name = _cow_name()
	for i in graves.size(): if not graves[i].has("id"): graves[i]["id"] = -1 - i; graves[i]["by"] = -1; graves[i]["s"] = -1
	Span.settle(self)
	if not pets("dog").any(func(u): return u.name == "Remi"):      # one of the sheepdogs is always Remi
		for u in pets("dog"): if u.look == 4: u.name = "Remi"; break
	var nags := pets("horse")
	if nags.size() and not nags.any(func(u): return u.name == "Rebel"):
		nags.sort_custom(func(p, q): return int(p.girl) * 1000000 + p.id < int(q.girl) * 1000000 + q.id); nags[0].name = "Rebel"
	_pets()      # a village saved before there were any gets some
	return true
