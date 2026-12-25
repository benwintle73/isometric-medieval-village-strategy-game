class_name Sim
extends RefCounted
## The whole hamlet, with no rendering in it. Fixed ticks, seeded, saveable.
## The interface and the test player both drive it only through the cmd_* functions.

const D = preload("res://sim/defs.gd")
const SAVE_VERSION := 4
const TICK := 0.1

enum { GRASS, RIVER, MARSH, RICH }

var rng := RandomNumberGenerator.new()
var time := 0.0
var coin := 40
var price := D.PRICE_START
var villagers: Array = []
var households: Array = []
var buildings: Array = []
var creatures: Array = []
var nodes: Array = []
var graves: Array = []
var log_: Array = []
var next_id := 1
var flags := {}
var shelter := false
var bell_calls := true
var raid := {}
var raid_known := -1
var weather := "clear"
var result := ""
var result_why := ""
var free_play := false
var stats := {"sown": 0, "reaped": 0, "lost_frost": 0, "eaten": 0, "stolen": 0, "slain": 0, "fled": 0, "born": 0, "wed": 0, "meals": 0, "caught": 0, "gathered": 0}
var wear := PackedFloat32Array()
var explored := PackedByteArray()
var terrain := PackedByteArray()

var events: Array = []          # drained by the view; never saved
var grid := AStarGrid2D.new()   # dry-shod villagers
var wade := AStarGrid2D.new()   # villagers willing to get wet
var mire := AStarGrid2D.new()   # creatures
var map_rev := 0
var explore_rev := 0
var watchdog_hits := 0
var slow_t := 0.0

# ------------------------------------------------------------------ setup

static func river_x(y: float) -> float:
	return 28.0 + 2.2 * sin(y * 0.17 + 0.6) + (y - 24.0) * 0.05

func _gen_terrain() -> void:
	terrain.resize(D.W * D.H)
	for y in D.H:
		for x in D.W:
			var d := absf(x + 0.5 - river_x(y + 0.5))
			var t := GRASS
			var marsh_line := 40.0 + 1.4 * sin(x * 0.7) + 1.0 * sin(x * 0.31 + 2.0) + (6.0 if x < 12 else 0.0)
			if d < 1.7:
				t = RIVER
			elif y > marsh_line:
				t = MARSH
			elif d < 7.0 and y > 22:
				t = RICH
			terrain[y * D.W + x] = t

func new_game(seed_ := 7) -> void:
	rng.seed = seed_
	_gen_terrain()
	wear.resize(D.W * D.H)
	explored.resize(D.W * D.H)
	for y in D.H:
		for x in D.W:
			if x + 0.5 < river_x(y + 0.5) + 2.6 and y < 38:
				explored[y * D.W + x] = 1
	var barn := _add_building("barn", Vector2i(15, 17), true)
	barn.store = {"grain": 12, "forage": 6, "fish": 4, "timber": 9}
	var mk := _add_building("market", Vector2i(18, 23), true)
	mk.store = {"grain": 5, "forage": 3}
	mk.water = 8.0
	_add_building("well", Vector2i(14, 24), true)
	var h1 := _add_building("cottage", Vector2i(9, 20), true)
	var h2 := _add_building("cottage", Vector2i(22, 18), true)
	_add_building("field", Vector2i(11, 28), true)
	var br := _add_building("bridge", Vector2i(int(river_x(20.0)) - 3, 19), false)
	br.approved = false
	var bell := _add_building("bell", Vector2i(39, 12), false)
	bell.approved = false
	bell.known = false
	_gen_nodes()
	var a := _add_household("Pottle", 16, h1.id)
	var b := _add_household("Thrupp", 9, h2.id)
	var c := _add_household("Bracken", 8, -1)
	var os := _add_villager("Osric", a, false, 38, "farmer", "osric", 0, Vector2(12.5, 24))
	var he := _add_villager("Hesper", a, true, 36, "farmer", "hesper", 1, Vector2(11.5, 25))
	os.partner = he.id
	he.partner = os.id
	var wr := _add_villager("Wren", a, true, 13, "", "wren", 2, Vector2(13.0, 23))
	wr.parents = [os.id, he.id]
	_add_villager("Maud", b, true, 60, "hauler", "maud", 3, Vector2(19.5, 22))
	_add_villager("Col", b, false, 24, "forager", "col", 4, Vector2(22.5, 22))
	_add_villager("Tamsin", c, true, 27, "builder", "tamsin", 5, Vector2(17.0, 21.5))
	for v in villagers:
		v.starter = true
	rebuild_grids()
	say_log("Spring, and the ground is soft. Little Dampling has one growing season before winter.", "season")

func _gen_nodes() -> void:
	var r := RandomNumberGenerator.new()
	r.seed = 99
	for y in range(1, D.H - 1):
		for x in range(1, D.W - 1):
			var t := terrain[y * D.W + x]
			if t == RIVER or t == MARSH or absf(x + 0.5 - river_x(y + 0.5)) < 2.9 or _near_building(Vector2i(x, y), 2):
				continue
			var far := x > river_x(y) + 2.0
			var wood := 0.0
			if x < 8:
				wood = 0.42
			elif y < 12 and not far:
				wood = 0.34
			elif far:
				wood = 0.20 if (x > 42 or y < 8 or (y > 26 and x > 36)) else 0.05
			elif y < 15 or x < 10 or (y > 34 and x < 14):
				wood = 0.10
			if x >= 9 and x <= 26 and y >= 15 and y <= 34 and not far:
				wood = 0.012
			if r.randf() < wood:
				nodes.append({"id": _id(), "k": "tree", "tile": Vector2i(x, y), "amt": 3, "max": 3, "v": r.randi() % 4})
	for p in [[8, 31], [7, 33], [21, 12], [24, 31], [20, 33], [34, 18], [35, 21], [34, 24], [36, 16]]:
		var tl := Vector2i(p[0], p[1])
		nodes = nodes.filter(func(n): return n.tile != tl)
		nodes.append({"id": _id(), "k": "berry", "tile": tl, "amt": 5, "max": 5, "v": r.randi() % 4})

func _id() -> int:
	next_id += 1
	return next_id

func _add_household(sn: String, c: int, home: int) -> Ent.Household:
	var h := Ent.Household.new()
	h.id = _id()
	h.surname = sn
	h.coin = c
	h.home = home
	households.append(h)
	return h

func _add_villager(n: String, h: Ent.Household, f: bool, age: int, occ: String, tr: String, look: int, p: Vector2) -> Ent.Villager:
	var v := Ent.Villager.new()
	v.id = _id()
	v.name = n
	v.surname = h.surname
	v.household = h.id
	v.female = f
	v.age = age
	v.occ = occ
	v.trait_ = tr
	v.look = look
	v.pos = p
	v.last_pos = p
	v.bed_lag = rng.randf() * 0.04
	v.food = rng.randf_range(62, 85)
	v.water = rng.randf_range(62, 85)
	villagers.append(v)
	return v

func _add_building(type: String, tile: Vector2i, done: bool) -> Ent.Building:
	var d: Dictionary = D.BUILDINGS[type]
	var b := Ent.Building.new()
	b.id = _id()
	b.type = type
	b.tile = tile
	b.w = d.w
	b.h = d.h
	b.done = done
	b.hp = d.hp if done else d.hp * 0.3
	if type == "field":
		b.done = true
		for y in b.h:
			for x in b.w:
				var tl := tile + Vector2i(x, y)
				b.plots.append({"s": "bare", "g": 0.0, "v": rng.randf_range(0.93, 1.09), "tend": false,
					"rich": terrain[tl.y * D.W + tl.x] == RICH, "amt": 0})
	buildings.append(b)
	return b

func rebuild_grids() -> void:
	for g: AStarGrid2D in [grid, wade, mire]:
		g.region = Rect2i(0, 0, D.W, D.H)
		g.diagonal_mode = AStarGrid2D.DIAGONAL_MODE_ONLY_IF_NO_OBSTACLES
		g.default_compute_heuristic = AStarGrid2D.HEURISTIC_OCTILE
		g.update()
		g.fill_solid_region(g.region, false)
		g.fill_weight_scale_region(g.region, 1.0)
	for y in D.H:
		for x in D.W:
			var p := Vector2i(x, y)
			var t := terrain[y * D.W + x]
			if t == RIVER:
				grid.set_point_solid(p)
				wade.set_point_solid(p)
				mire.set_point_weight_scale(p, 1.3)
			elif t == MARSH:
				grid.set_point_weight_scale(p, 2.0)
				wade.set_point_weight_scale(p, 2.0)
	for n in nodes:
		if n.k == "tree" and n.amt > 0:
			grid.set_point_weight_scale(n.tile, 4.0)
			wade.set_point_weight_scale(n.tile, 4.0)
	for b in buildings:
		if b.type == "field":
			continue
		for y in range(b.tile.y, b.tile.y + b.h):
			for x in range(b.tile.x, b.tile.x + b.w):
				var p := Vector2i(x, y)
				if b.type == "bridge":
					if b.done:
						grid.set_point_solid(p, false)
						wade.set_point_solid(p, false)
						wade.set_point_weight_scale(p, 1.0)
					elif terrain[y * D.W + x] == RIVER:
						wade.set_point_solid(p, false)
						wade.set_point_weight_scale(p, 5.0)
				else:
					grid.set_point_solid(p)
					wade.set_point_solid(p)
					mire.set_point_solid(p)
	map_rev += 1

# ------------------------------------------------------------------ calendar

func day() -> int: return int(time / D.DAY_LEN + 0.00001)
func yday() -> int: return day() % D.DAYS_PER_YEAR
func year() -> int: return day() / D.DAYS_PER_YEAR
func frac() -> float: return time / D.DAY_LEN - day()
func season() -> int: return yday() / D.DAYS_PER_SEASON
func season_day() -> int: return yday() % D.DAYS_PER_SEASON
func is_night() -> bool: return frac() >= D.T_BED
func days_to_frost() -> float:
	return maxf(0.0, 12.0 - (yday() + frac()))

# ------------------------------------------------------------------ lookups

func villager(id: int) -> Ent.Villager:
	for v in villagers:
		if v.id == id:
			return v
	return null

func building(id: int) -> Ent.Building:
	for b in buildings:
		if b.id == id:
			return b
	return null

func creature(id: int) -> Ent.Creature:
	for c in creatures:
		if c.id == id:
			return c
	return null

func household(id: int) -> Ent.Household:
	for h in households:
		if h.id == id:
			return h
	return null

func node(id: int) -> Dictionary:
	for n in nodes:
		if n.id == id:
			return n
	return {}

func first(type: String, done_only := true) -> Ent.Building:
	for b in buildings:
		if b.type == type and (b.done or not done_only):
			return b
	return null

func living() -> Array: return villagers.filter(func(v): return v.alive)
func starters_alive() -> int:
	return villagers.filter(func(v): return v.alive and v.starter).size()
func members(hid: int) -> Array:
	return villagers.filter(func(v): return v.alive and v.household == hid)
func can_work(v) -> bool: return v.alive and v.age >= D.WORK_AGE and v.age < D.RETIRE_AGE
func is_retired(v) -> bool: return v.age >= D.RETIRE_AGE
func bell_ok() -> bool:
	var b := first("bell")
	return b != null

func meals_in(b: Ent.Building) -> int:
	var n := 0
	for k in D.FOODS:
		n += int(b.store.get(k, 0))
	return n

func stored_meals() -> int:
	var n := 0
	for b in buildings:
		if b.done and D.BUILDINGS[b.type].get("store", false):
			n += meals_in(b)
	return n

func market_meals() -> int:
	var m := first("market")
	return meals_in(m) if m else 0

func total_meals() -> int:
	var n := stored_meals() + market_meals()
	for v in villagers:
		if v.alive and v.carry.get("kind", "") in D.FOODS:
			n += int(v.carry.amt)
	return n

func stored(kind: String) -> int:
	var n := 0
	for b in buildings:
		if b.done and D.BUILDINGS[b.type].get("store", false):
			n += int(b.store.get(kind, 0))
	return n

func food_days() -> float:
	var need := 0.0
	for v in living():
		need += D.FOOD_DRAIN / D.MEAL * (0.5 if v.age < D.INFANT_AGE else 0.92)
	return total_meals() / maxf(need, 0.1)

func center(b: Ent.Building) -> Vector2:
	return Vector2(b.tile) + Vector2(b.w, b.h) * 0.5

func door(b: Ent.Building) -> Vector2i:
	if b.type == "bridge":
		return Vector2i(b.tile.x - 1, b.tile.y + 1)
	if b.type == "field":
		return b.tile + Vector2i(1, 1)
	return b.tile + Vector2i(b.w / 2, b.h)

func plot_tile(b: Ent.Building, i: int) -> Vector2i:
	return b.tile + Vector2i(i % b.w, i / b.w)

func far_bank(p: Vector2) -> bool:
	return p.x > river_x(p.y)

func reachable_side(p: Vector2, v: Ent.Villager) -> bool:
	return first("bridge") != null or far_bank(p) == far_bank(v.pos)

func at(tile: Vector2i) -> Ent.Building:
	for b in buildings:
		if Rect2i(b.tile, Vector2i(b.w, b.h)).has_point(tile):
			return b
	return null

func _near_building(t: Vector2i, m: int) -> bool:
	for b in buildings:
		if Rect2i(b.tile - Vector2i(m, m), Vector2i(b.w + 2 * m, b.h + 2 * m)).has_point(t):
			return true
	return false

func is_explored(t: Vector2i) -> bool:
	if t.x < 0 or t.y < 0 or t.x >= D.W or t.y >= D.H:
		return false
	return explored[t.y * D.W + t.x] == 1

func reserved(key: String, except := -1) -> bool:
	for v in villagers:
		if v.alive and v.id != except:
			for s in v.steps:
				if s.get("res", "") == key:
					return true
	return false

func count_steps(fx: String, bid: int, except := -1) -> int:
	var n := 0
	for v in villagers:
		if v.alive and v.id != except:
			for s in v.steps:
				if s.get("fx", "") == fx and s.get("bid", -1) == bid:
					n += int(s.get("n", 1))
	return n

func threat_near(p: Vector2, r: float) -> Ent.Creature:
	var best: Ent.Creature = null
	var bd := r
	for c in creatures:
		if c.state == "gone":
			continue
		var d: float = c.pos.distance_to(p)
		if d < bd:
			bd = d
			best = c
	return best

# ------------------------------------------------------------------ events

func ev(kind: String, data := {}) -> void:
	data["e"] = kind
	events.append(data)
	if events.size() > 400:
		events.pop_front()

func say_log(text: String, kind := "info", pos := Vector2(-1, -1)) -> void:
	log_.append({"day": day(), "text": text, "k": kind, "pos": pos})
	if log_.size() > 60:
		log_.pop_front()
	ev("log", {"text": text, "k": kind, "pos": pos})

func bark(v: Ent.Villager, key: String, chance := 1.0) -> void:
	if rng.randf() < chance:
		var s := Lines.pick(key, v.trait_, rng)
		if s != "":
			ev("bark", {"id": v.id, "text": s, "key": key})

# ------------------------------------------------------------------ main step

func step(dt: float) -> void:
	if result != "" and not free_play:
		return
	var d0 := day()
	var f0 := frac()
	time += dt
	if day() != d0:
		_dawn()
		if result != "" and not free_play:
			return
	_clockwork(f0 if day() == d0 else -1.0, frac())
	_grow(dt)
	for v in villagers:
		if v.alive:
			_tick_villager(v, dt)
	for c in creatures:
		_tick_creature(c, dt)
	_elbow_room(dt)
	creatures = creatures.filter(func(c): return c.state != "gone")
	slow_t -= dt
	if slow_t <= 0.0:
		slow_t = 0.5
		_tick_slow()

## Slubs do not stack, so a fight can be counted at a glance.
func _elbow_room(dt: float) -> void:
	for i in creatures.size():
		for j in range(i + 1, creatures.size()):
			var a: Ent.Creature = creatures[i]
			var b: Ent.Creature = creatures[j]
			var want := 1.25 if a.type == "grubbock" or b.type == "grubbock" else 0.95
			var d := b.pos - a.pos
			var l := d.length()
			if l >= want: continue
			var n := d / l if l > 0.02 else Vector2.RIGHT.rotated(a.id * 1.7)
			var push := n * minf((want - l) * 0.5, 0.9 * dt)
			for q in [[a, -push], [b, push]]:
				var t := Vector2i(q[0].pos + q[1])
				if mire.is_in_boundsv(t) and not mire.is_point_solid(t): q[0].pos += q[1]

func _crossed(a: float, b: float, t: float) -> bool:
	return a < t and b >= t

func _clockwork(a: float, b: float) -> void:
	if raid.is_empty() or (raid.get("day", -1) != day() and creatures.is_empty()):
		raid = {}
		for r in D.RAIDS:
			if r[0] == yday():
				raid = {"day": day(), "n": r[1] + year(), "big": r[2] + (1 if year() > 0 and r[1] >= 3 else 0), "warned": false, "out": false, "seen": false, "over": false}
	if _crossed(a, b, D.T_WARN) and not raid.is_empty() and bell_ok():
		raid.warned = true
		ev("bell")
		say_log("The bell is ringing! %s will leave the marsh at dusk and come north." % raid_text(), "threat", Vector2(23, 41))
		for v in living():
			if v.inside < 0:
				bark(v, "bell", 0.25)
	if _crossed(a, b, D.T_CALL_IN) and not raid.is_empty() and bell_ok() and bell_calls and not shelter:
		cmd_shelter(true)
		ev("bell")
	if _crossed(a, b, D.T_DUSK):
		_light_braziers()
		if not raid.is_empty() and not raid.out:
			_spawn_raid()
	if _crossed(a, b, D.T_PAYDAY):
		_payday()
	if _crossed(a, b, D.T_BED) and season() == 3:
		_hearths()

func raid_text() -> String:
	if raid.is_empty():
		return "Nothing"
	var s := "One slub" if raid.n == 1 else "%d slubs" % raid.n
	if raid.big > 0:
		s += " and a grubbock" if raid.big == 1 else " and %d grubbocks" % raid.big
	return s

func next_raid_day() -> int:
	for i in range(0, 17):
		var d := day() + i
		for r in D.RAIDS:
			if r[0] == d % D.DAYS_PER_YEAR and not (i == 0 and frac() > D.T_DUSK):
				return d
	return -1

func _spawn_raid() -> void:
	raid.out = true
	for i in int(raid.n + raid.big):
		var c := Ent.Creature.new()
		c.id = _id()
		c.type = "slub" if i < raid.n else "grubbock"
		var cd: Dictionary = D.CREATURES[c.type]
		c.hp = cd.hp
		c.nerve = cd.nerve
		c.exit = Vector2i(19 + rng.randi() % 7, 44)
		c.pos = Vector2(c.exit) + Vector2(0.5, 0.5 + rng.randf())
		creatures.append(c)
	ev("raid_out")

func _light_braziers() -> void:
	for b in buildings:
		if b.type == "brazier" and b.done:
			b.lit = _spend("timber", 1)
			if not b.lit:
				say_log("A brazier stays dark. There is no timber to burn.", "warn", center(b))

## Winter nights: every roof with people under it burns one timber, or goes cold.
func _hearths() -> void:
	var cold := []
	var barn := first("barn")
	for b in buildings:
		b.cold = false
		var who := living().filter(func(v): return home_of(v) == b and v.occ != "guard")
		if who.is_empty() or not b.done: continue
		if not _spend("timber", 1):
			b.cold = true
			cold.append(who[0].surname if b != barn else "barn")
	if not cold.is_empty():
		say_log("No firewood: the %s hearth%s cold tonight. Fell timber, or people will sicken." % [" and ".join(cold), " is" if cold.size() == 1 else "s are"], "warn")

func hearths_needed() -> int:
	var h := {}
	for v in living():
		if v.occ != "guard": h[home_of(v).id] = 1
	return h.size()

func _spend(kind: String, n: int) -> bool:
	if stored(kind) < n:
		return false
	for b in buildings:
		if b.done and D.BUILDINGS[b.type].get("store", false):
			var t := mini(n, int(b.store.get(kind, 0)))
			if t > 0:
				b.store[kind] -= t
				n -= t
	return true

func _payday() -> void:
	var short := 0
	for v in villagers:
		if can_work(v) and (v.worked or v.occ == "guard"):
			var w: int = D.GUARD_WAGE if v.occ == "guard" else D.WAGE
			if coin >= w:
				coin -= w
				household(v.household).coin += w
			else:
				short += 1
		elif v.alive and is_retired(v) and coin >= 2 and not members(v.household).any(func(m): return can_work(m)):
			coin -= 2   # nobody left at home to earn: the village sees them right
			household(v.household).coin += 2
		v.worked = false
	ev("pay")
	if short > 0:
		say_log("The village purse is empty: %d %s unpaid. Dearer meals refill it; so does patience." % [short, "worker goes" if short == 1 else "workers go"], "warn")

func _dawn() -> void:
	for b in buildings:
		b.lit = false
		b.cold = false
	shelter = false
	if yday() == 0 and not free_play:
		_judge_final()
		if result != "":
			return
	if season_day() == 0:
		_new_season()
	var r := rng.randf()
	match season():
		0: weather = "rain" if r < 0.35 else "clear"
		1: weather = "rain" if r < 0.15 else "clear"
		2: weather = "rain" if r < 0.3 else ("mist" if r < 0.5 else "clear")
		3: weather = "snow" if r < 0.7 else "clear"
	for n in nodes:
		if n.k == "berry":
			n.amt = 0 if season() == 3 else mini(n.max, n.amt + 1)
	_orphans()
	_weddings()
	_births()
	ev("dawn", {"day": day()})

func _new_season() -> void:
	ev("season", {"s": season()})
	match season():
		0:
			say_log("Spring again. The fields are bare and waiting.", "season")
			for n in nodes:
				if n.k == "tree" and n.amt == 0:
					n.amt = n.max
			for b in buildings:
				for p in b.plots:
					if p.s != "sheaf":
						p.s = "bare"
						p.g = 0.0
						p.tend = false
						p.v = rng.randf_range(0.93, 1.09)
			rebuild_grids()
		1: say_log("Summer. The barley can look after itself, but it does better with company.", "season")
		2: say_log("Autumn. The barley is turning. Frost comes in four days, and frost does not negotiate.", "season")
		3: _frost()
	coin += 8
	say_log("The pedlar bought our baskets: 8 coin into the village purse.", "info")
	for v in living():
		v.age += 1
		if v.age == D.WORK_AGE:
			v.occ = "hauler"
			v.prev_occ = "hauler"
			say_log("%s is fourteen and may now work. %s has been told this is good news." % [v.name, v.name], "good", v.pos)
			ev("grown", {"id": v.id})
		elif v.age == D.RETIRE_AGE:
			if v.occ != "":
				say_log("%s has retired. Light errands only, and only if asked nicely by the day." % v.name, "warn", v.pos)
			v.prev_occ = "hauler"
			v.occ = ""
			v.order = {}
			ev("retired", {"id": v.id})
		elif v.age >= D.OLD_AGE and rng.randf() < 0.12 + 0.05 * (v.age - D.OLD_AGE):
			_die(v, "died in bed, of having been alive a long time")

func _frost() -> void:
	var lost := 0
	for b in buildings:
		for p in b.plots:
			if p.s == "ripe" or p.s == "sown":
				lost += _yield(p)
				p.s = "dead"
	stats.lost_frost += lost
	if lost > 0:
		say_log("First frost. %d meals of standing barley are gone. The stores, the fishing stage and the price of a meal are what is left." % lost, "threat")
		for v in living():
			if v.occ == "farmer":
				bark(v, "frost")
	else:
		say_log("First frost, and not an ear left standing. Well reaped.", "good")
	ev("frost", {"lost": lost})

func _weddings() -> void:
	var singles := living().filter(func(v): return v.partner < 0 and v.age >= 18 and v.age < 50)
	for a in singles:
		for b in singles:
			if a.id >= b.id or a.female == b.female or a.household == b.household or absi(a.age - b.age) > 14:
				continue
			var home := -1
			for bd in buildings:
				if bd.type == "cottage" and bd.done:
					var who := living().filter(func(v): return household(v.household).home == bd.id)
					if who.all(func(v): return v == a or v == b):
						home = bd.id
						break
			if home < 0:
				continue
			var purse := 0
			for v in [a, b]:
				var h := household(v.household)
				var share := int(h.coin / float(members(h.id).size()))
				h.coin -= share
				purse += share
			var nh := _add_household(a.surname, purse, home)
			a.household = nh.id
			b.household = nh.id
			b.surname = a.surname
			a.partner = b.id
			b.partner = a.id
			_tidy_households()
			stats.wed += 1
			say_log("%s and %s are wed, and have a door of their own to shut." % [a.name, b.name], "good", center(building(home)))
			bark(a, "wed")
			ev("wed", {"id": a.id, "id2": b.id})
			return
	# A household with no roof takes any empty cottage.
	for h in households:
		if h.home < 0 and members(h.id).size() > 0:
			for bd in buildings:
				if bd.type == "cottage" and bd.done and not households.any(func(o): return o.home == bd.id):
					h.home = bd.id
					say_log("The %s household has moved into the empty cottage." % h.surname, "good", center(bd))
					break

## Children left on their own are taken in next door.
func _orphans() -> void:
	for h in households:
		var m := members(h.id)
		if m.is_empty() or m.any(func(v): return v.age >= D.WORK_AGE): continue
		var kin := households.filter(func(o): return o != h and members(o.id).any(func(v): return can_work(v)))
		if kin.is_empty(): continue
		kin.sort_custom(func(a, b): return members(a.id).size() < members(b.id).size())
		for v in m: v.household = kin[0].id
		kin[0].coin += h.coin
		h.coin = 0
		say_log("The %s household has taken in %s. Nothing was said about it. The table was just longer." % [kin[0].surname, " and ".join(m.map(func(v): return v.name))], "good")
	_tidy_households()

func _tidy_households() -> void:
	households = households.filter(func(h): return villagers.any(func(v): return v.alive and v.household == h.id))

func _births() -> void:
	if living().size() >= 14 or season() == 3 or stored_meals() < living().size() * 2:
		return
	for h in households:
		if h.home < 0:
			continue
		var m := members(h.id)
		if m.size() >= 4 or m.any(func(v): return v.age < 2):
			continue
		for v in m:
			var q := villager(v.partner) if v.partner >= 0 else null
			if v.female and v.age < 45 and q and q.alive and v.food > 35 and q.food > 35 and rng.randf() < 0.3:
				var f := rng.randf() < 0.5
				var pool: Array = Lines.GIRL if f else Lines.BOY
				var free := pool.filter(func(n): return not villagers.any(func(o): return o.name == n))
				if free.is_empty():
					return
				var n: String = free[rng.randi() % free.size()]
				var b := _add_villager(n, h, f, 0, "", "", 10 + rng.randi() % 6, center(building(h.home)))
				b.parents = [v.id, q.id]
				b.inside = h.home
				b.status = "Being a baby"
				stats.born += 1
				say_log("A baby at the %s house: %s. Everyone agrees it looks like a turnip." % [h.surname, n], "good", b.pos)
				ev("born", {"id": b.id})
				return

func _judge_final() -> void:
	var alive := starters_alive()
	if alive >= D.NEEDED_SURVIVORS:
		result = "win"
		result_why = "%d of the first six saw the spring, and the barn is still standing." % alive
		say_log("Spring. " + result_why, "good")
	else:
		_fail_people()
	ev("over")

func _fail_people() -> void:
	var gone := []
	for v in villagers:
		if v.starter and not v.alive:
			gone.append("%s %s" % [v.name, v.cause])
	result = "loss"
	result_why = "Too few of the first six are left. " + "; ".join(gone) + "."
	ev("over")

func check_loss() -> void:
	if result != "" or free_play:
		return
	if starters_alive() < D.NEEDED_SURVIVORS:
		_fail_people()

func _grow(dt: float) -> void:
	var s := season()
	var rate: float = [0.5, 1.0, 1.0, 0.0][s] * dt / D.DAY_LEN
	if rate <= 0.0:
		return
	for b in buildings:
		if b.type != "field":
			continue
		for p in b.plots:
			if p.s == "sown":
				p.g += rate * p.v / 7.2
				if p.g >= 1.0 and s >= 2:
					p.g = 1.0
					p.s = "ripe"

func _yield(p: Dictionary) -> int:
	return 1 + (1 if p.tend else 0) + (1 if p.rich else 0)

func _tick_slow() -> void:
	# who can see what
	for v in villagers:
		if v.alive and v.inside < 0:
			reveal(v.pos, 7.0 if v.order.get("kind", "") == "scout" else 5.0)
	# first sight of a raid
	if not raid.is_empty() and raid.out and not raid.seen:
		for c in creatures:
			var spotted := false
			for b in buildings:
				if b.known and center(b).distance_to(c.pos) < 9.0:
					spotted = true
			for v in villagers:
				if v.alive and v.inside < 0 and v.pos.distance_to(c.pos) < 10.0:
					spotted = true
			if spotted:
				raid.seen = true
				say_log("%s out of the marsh!" % (raid_text() if raid.warned else "Something is coming"), "threat", c.pos)
				ev("sighted", {"pos": c.pos})
				break
	if not raid.is_empty() and raid.out and not raid.over and creatures.is_empty():
		raid.over = true
		shelter = false
		say_log("They have gone back to the marsh.", "good")
		ev("raid_over")
	for h in households:
		if h.home >= 0:
			var b: Ent.Building = building(h.home)
			if b == null or not b.done:
				h.home = -1

func reveal(p: Vector2, r: float) -> void:
	var changed := false
	for y in range(maxi(0, int(p.y - r)), mini(D.H, int(p.y + r) + 1)):
		for x in range(maxi(0, int(p.x - r)), mini(D.W, int(p.x + r) + 1)):
			if explored[y * D.W + x] == 0 and Vector2(x + 0.5, y + 0.5).distance_to(p) <= r:
				explored[y * D.W + x] = 1
				changed = true
	if changed:
		explore_rev += 1
		for b in buildings:
			if not b.known and is_explored(b.tile + Vector2i(0, 1)):
				b.known = true
				say_log("There is a bell up there, on its side, with a wren living in it. It could be hung again.", "good", center(b))
				ev("found_bell")

# ------------------------------------------------------------------ villagers

func _tick_villager(v: Ent.Villager, dt: float) -> void:
	var ps := dt / D.DAY_LEN
	var infant: bool = v.age < D.INFANT_AGE
	var asleep: bool = v.anim == "sleep"
	v.food = maxf(0.0, v.food - D.FOOD_DRAIN * ps * (0.5 if infant or asleep else 1.0))
	v.water = maxf(0.0, v.water - D.WATER_DRAIN * ps * (0.0 if infant else (0.4 if asleep else 1.0)))
	v.rest = clampf(v.rest + (300.0 if v.inside >= 0 and asleep else (120.0 if asleep else -D.REST_DRAIN)) * ps, 0.0, 100.0)
	v.hit_t = maxf(0.0, v.hit_t - dt)
	v.atk_t = maxf(0.0, v.atk_t - dt)
	v.fled_t = maxf(0.0, v.fled_t - dt)
	v.no_food_t = maxf(0.0, v.no_food_t - dt)
	var heal := 22.0 if v.food > 15 and v.water > 5 else 0.0
	if v.inside >= 0:
		heal *= 2.5
	if v.food <= 0.0:
		heal -= 48.0
	if v.water <= 0.0:
		heal -= 60.0
	if season() == 3 and v.inside < 0 and frac() > D.T_BED:
		heal -= 55.0
		if rng.randf() < 0.02 * dt:
			bark(v, "cold")
	if v.inside >= 0 and season() == 3 and building(v.inside) and building(v.inside).cold:
		heal -= 150.0
	v.health = clampf(v.health + heal * ps, 0.0, 100.0)
	if v.health <= 0.0:
		_die(v, "starved" if v.food <= 0.0 else ("died of thirst" if v.water <= 0.0 else "was lost to the cold"))
		return
	if infant:
		var h := household(v.household)
		v.inside = h.home if h.home >= 0 else first("barn").id
		v.pos = center(building(v.inside))
		v.anim = "sleep"
		return
	if v.food > 35:
		v.hunger_why = ""
	if v.wait > 0.0:
		v.wait -= dt
		if v.anim != "sleep":
			v.anim = "idle"
	if _reflex(v, dt):
		return
	if v.steps.is_empty() and v.wait <= 0.0:
		_decide(v)
	elif not v.steps.is_empty() and v.order.is_empty():
		_interrupts(v)
	if not v.steps.is_empty():
		_run_step(v, dt)
	# If somebody has legs, a plan and no progress, think again.
	if not v.steps.is_empty() and v.steps[0].op == "go":
		if v.pos.distance_to(v.last_pos) > 0.4:
			v.last_pos = v.pos
			v.stuck = 0.0
		else:
			v.stuck += dt
			if v.stuck > 6.0:
				watchdog_hits += 1
				v.stuck = 0.0
				v.steps = []
	else:
		v.stuck = 0.0
		v.last_pos = v.pos

func fighter(v: Ent.Villager) -> bool:
	return v.occ == "guard" or v.order.get("kind", "") in ["guard", "attack"]

## Fighting and fleeing, which do not wait their turn.
func _reflex(v: Ent.Villager, dt: float) -> bool:
	if creatures.is_empty():
		v.foe = -1
		return false
	var ordered: String = v.order.get("kind", "")
	if fighter(v) and ordered != "retreat" and v.fled_t <= 0.0:
		if v.health < 28.0:
			v.fled_t = 30.0
			v.steps = []
			say_log("%s is badly hurt and falling back." % v.name, "warn", v.pos)
			bark(v, "hurt")
		else:
			var foe := _pick_foe(v)
			if foe:
				_fight(v, foe, dt)
				return true
			if v.foe >= 0:
				v.foe = -1
				v.steps = []
	if v.inside >= 0:
		return false
	var c := threat_near(v.pos, 4.2)
	if c == null or c.state == "flee":
		return false
	if v.fled_t > 0.0 and not v.steps.is_empty() and v.steps[0].get("flee", false):
		return false
	if fighter(v) and v.fled_t <= 0.0 and ordered != "retreat":
		return false
	if ordered != "" and ordered != "retreat" and v.health >= 45.0:
		if not v.order.get("brave", false):
			v.order["brave"] = true
			bark(v, "brave")
		return false
	if ordered != "" and ordered != "retreat":
		say_log("%s ran for it. The order lapsed; the legs did not." % v.name, "warn", v.pos)
		v.order = {}
	v.fled_t = maxf(v.fled_t, 7.0)
	v.steps = _shelter_steps(v, "Running for cover", true)
	bark(v, "flee", 0.7)
	return false

func _pick_foe(v: Ent.Villager) -> Ent.Creature:
	var o := v.order
	var anchor := v.pos
	var r := 5.0
	match o.get("kind", ""):
		"attack":
			var c := creature(o.cid)
			return c if c and c.state != "gone" else null
		"guard":
			if o.has("vid"):
				var w := villager(o.vid)
				anchor = w.pos if w else v.pos
				r = 6.0
			elif o.has("bid"):
				var b: Ent.Building = building(o.bid)
				anchor = center(b) if b else v.pos
				r = 7.0
			else:
				anchor = o.pos
				r = 5.0
		_:
			if v.occ == "guard":
				var post := first("watchpost")
				anchor = center(post) if post else v.pos
				r = 11.0
				# A guard on watch answers trouble at the barn too.
				var barn := first("barn")
				if barn and threat_near(center(barn), 6.0):
					anchor = center(barn)
	var best: Ent.Creature = null
	var bd := 999.0
	for c in creatures:
		if c.state == "gone" or (c.state == "flee" and c.loot == 0):
			continue
		if c.pos.distance_to(anchor) <= r or (c.id == v.foe and c.pos.distance_to(anchor) <= r + 3.0):
			var d: float = c.pos.distance_to(v.pos)
			if d < bd:
				bd = d
				best = c
	return best

func _fight(v: Ent.Villager, c: Ent.Creature, dt: float) -> void:
	if v.foe != c.id:
		v.foe = c.id
		v.steps = []
		v.path = []
	v.inside = -1
	var nm: String = D.CREATURES[c.type].name.to_lower()
	v.status = "Fighting a %s" % nm
	v.stall = ""
	if v.pos.distance_to(c.pos) > 1.1:
		v.status = "Closing on a %s" % nm
		if v.path.is_empty() or fmod(time, 0.6) < dt:
			v.path = _path(v, Vector2i(c.pos))
		v.anim = "walk"
		_move(v, dt, 1.15)
	else:
		v.path = []
		v.face = (c.pos - v.pos).normalized()
		v.anim = "fight"
		if v.atk_t <= 0.0:
			var guard: bool = v.occ == "guard"
			v.atk_t = 1.0
			c.hp -= 12.0 if guard else 6.0
			c.hit_t = 0.3
			ev("hit", {"pos": c.pos})
			if c.hp <= 0.0:
				_kill_creature(c, v)

func _kill_creature(c: Ent.Creature, v: Ent.Villager) -> void:
	c.state = "gone"
	stats.slain += 1
	ev("slain", {"pos": c.pos, "type": c.type})
	say_log("%s saw off a %s for good." % [v.name, D.CREATURES[c.type].name.to_lower()], "good", c.pos)
	bark(v, "kill", 0.8)
	if c.loot > 0:
		first("barn").store["grain"] = first("barn").store.get("grain", 0) + c.loot
		stats.stolen -= c.loot

func _hurt(v: Ent.Villager, dmg: float, c: Ent.Creature) -> void:
	if v.occ == "guard":
		dmg *= 0.75
	v.health -= dmg
	v.hit_t = 0.3
	ev("hurt", {"id": v.id, "pos": v.pos})
	bark(v, "hurt", 0.4)
	if v.health <= 0.0:
		v.health = 0.0
		_die(v, "was taken by a %s" % D.CREATURES[c.type].name.to_lower())

func _die(v: Ent.Villager, cause: String) -> void:
	v.alive = false
	v.cause = cause
	v.steps = []
	v.order = {}
	v.anim = "dead"
	v.inside = -1
	graves.append({"name": v.name + " " + v.surname, "age": v.age, "cause": cause, "pos": Vector2(11.5 + (graves.size() % 4) * 1.3, 14.5 - int(graves.size() / 4.0) * 1.4)})
	say_log("%s %s, %d, %s." % [v.name, v.surname, v.age, cause], "death", v.pos)
	for o in living():
		if o.partner == v.id:
			o.partner = -1
		if o.household == v.household:
			bark(o, "mourn")
	# The last of a household leaves its coin to the village.
	if members(v.household).is_empty():
		coin += household(v.household).coin
		household(v.household).coin = 0
		household(v.household).home = -1
	ev("death", {"id": v.id, "pos": v.pos})
	check_loss()

func _interrupts(v: Ent.Villager) -> void:
	var s: Dictionary = v.steps[0]
	if s.get("need", false):
		return
	if shelter and v.occ != "guard":
		v.steps = []
	elif v.occ == "guard":
		return
	elif frac() >= D.T_BED + v.bed_lag and not s.get("late", false):
		v.steps = []
	elif s.op == "go" and v.carry.is_empty() and ((v.food < 22 and _can_eat(v)) or v.water < 18):
		v.steps = []

func _abort(v: Ent.Villager, why := "") -> void:
	v.steps = []
	v.path = []
	v.wait = 0.4
	if why != "":
		v.stall = why

func _run_step(v: Ent.Villager, dt: float) -> void:
	var s: Dictionary = v.steps[0]
	if s.has("st"):
		v.status = s.st
	match s.op:
		"go":
			v.inside = -1
			if s.has("heel"):   # walking after somebody who is also walking
				var w := villager(s.heel)
				var spot: Vector2i = Vector2i(w.pos - w.face * 1.2) if w else s.to
				if Vector2(spot).distance_to(Vector2(s.to)) > 1.5:
					s.to = spot
					s["on"] = false
			if not s.get("on", false):
				s["on"] = true
				v.path = _path(v, s.to)
				if v.path.is_empty() and v.pos.distance_to(Vector2(s.to) + Vector2(0.5, 0.5)) > 1.6:
					_abort(v, "Cannot find a way there. Is the crossing down?")
					if not v.order.is_empty():
						_order_end(v, "%s cannot get there from here." % v.name)
					return
			v.anim = "walk"
			if _move(v, dt, 1.25 if s.get("flee", false) else 1.0):
				v.steps.pop_front()
		"work":
			v.anim = s.anim
			if s.has("at"):
				var f: Vector2 = s.at - v.pos
				if f.length() > 0.05:
					v.face = f.normalized()
			s.t -= dt * work_rate(v)
			if s.t <= 0.0:
				v.steps.pop_front()
				v.worked = v.worked or not s.get("need", false)
				if s.has("fx") and not _fx(v, s):
					_abort(v)
		"in":  # stay inside a building, sleeping or sheltering
			var b: Ent.Building = building(s.bid)
			if b == null or not b.done:
				_abort(v)
				return
			v.inside = s.bid
			v.anim = "sleep"
			if s.why == "sleep":
				v.status = "Asleep"
				if (frac() < 0.5 and frac() > v.bed_lag * 0.5 and v.rest > 55) or (v.rest >= 98 and frac() < 0.6) or (shelter and v.occ == "guard"):
					v.steps.pop_front()
			elif s.why == "nap":
				v.status = "Sleeping after the night watch"
				if v.rest > 90 or frac() > 0.5:
					v.steps.pop_front()
			else:
				v.status = "Sheltering indoors"
				if not shelter and v.fled_t <= 0.0 and threat_near(v.pos, 7.0) == null:
					v.steps.pop_front()
					if v.order.get("kind", "") == "retreat":
						_order_end(v)
			if v.steps.is_empty():
				v.inside = -1
				v.pos = Vector2(door(b)) + Vector2(0.5, 0.5)
				v.anim = "idle"

func work_rate(v: Ent.Villager) -> float:
	var r := 1.0
	if v.rest < 15: r *= 0.6
	if v.food < 8: r *= 0.6
	if v.health < 40: r *= 0.75
	if weather == "rain" or weather == "snow": r *= 0.88
	if is_retired(v): r *= 0.7
	return r

func _path(v, to: Vector2i) -> Array:
	var from := Vector2i(v.pos).clamp(Vector2i.ZERO, Vector2i(D.W - 1, D.H - 1))
	to = to.clamp(Vector2i.ZERO, Vector2i(D.W - 1, D.H - 1))
	var ids := _ids(grid, from, to)
	if ids.is_empty() and (from != to):
		ids = _ids(wade, from, to)
	var out: Array = []
	for i in range(1, ids.size()):
		out.append(Vector2(ids[i]) + Vector2(0.5, 0.5))
	var off := Vector2(((v.id * 7) % 5 - 2) * 0.12, ((v.id * 3) % 5 - 2) * 0.12)
	if out.is_empty():
		out.append(Vector2(to) + Vector2(0.5, 0.5))
	out[-1] += off
	return out if not ids.is_empty() or from == to else []

func _ids(g: AStarGrid2D, from: Vector2i, to: Vector2i) -> Array[Vector2i]:
	if g.is_point_solid(from):
		from = _free_near(g, from)
	if g.is_point_solid(to):
		to = _free_near(g, to)
	return g.get_id_path(from, to)

func _free_near(g: AStarGrid2D, p: Vector2i) -> Vector2i:
	for r in range(1, 6):
		for dy in range(r, -r - 1, -1):
			for dx in range(-r, r + 1):
				var q := p + Vector2i(dx, dy)
				if maxi(absi(dx), absi(dy)) == r and g.is_in_boundsv(q) and not g.is_point_solid(q):
					return q
	return p

func in_water(p: Vector2) -> bool:
	var t := Vector2i(p)
	if t.x < 0 or t.y < 0 or t.x >= D.W or t.y >= D.H or terrain[t.y * D.W + t.x] != RIVER:
		return false
	var b := first("bridge")
	return b == null or not Rect2i(b.tile, Vector2i(b.w, b.h)).has_point(t)

func _move(v: Ent.Villager, dt: float, mul := 1.0) -> bool:
	if v.path.is_empty():
		return true
	var sp := D.WALK * mul
	if not v.carry.is_empty(): sp *= 0.86
	if v.rest < 15: sp *= 0.75
	if v.health < 40: sp *= 0.85
	if v.age < D.WORK_AGE: sp *= 0.95
	if is_retired(v): sp *= 0.8
	var ti := Vector2i(v.pos)
	var wi := ti.y * D.W + ti.x
	sp *= 1.0 + 0.2 * wear[wi]
	if in_water(v.pos):
		sp *= 0.4
		v.health = maxf(5.0, v.health - 1.2 * dt)
		if rng.randf() < 0.12 * dt:
			bark(v, "wade")
	elif terrain[wi] != RIVER:
		wear[wi] = minf(1.0, wear[wi] + 0.012 * dt * 2.0)
	var left := sp * dt
	while left > 0.0 and not v.path.is_empty():
		var d: Vector2 = v.path[0] - v.pos
		var l := d.length()
		if l > 0.01:
			v.face = d / l
		if l <= left:
			v.pos = v.path.pop_front()
			left -= l
		else:
			v.pos += d / l * left
			left = 0.0
	return v.path.is_empty()

# ------------------------------------------------------------------ step helpers

func _go(to: Vector2i, st: String, extra := {}) -> Dictionary:
	var d := {"op": "go", "to": to, "st": st}
	d.merge(extra)
	return d

func _work(t: float, anim: String, fx: String, st: String, extra := {}) -> Dictionary:
	var d := {"op": "work", "t": t, "anim": anim, "fx": fx, "st": st}
	d.merge(extra)
	return d

func _name(b: Ent.Building) -> String:
	var n: String = D.BUILDINGS[b.type].name
	return n if n.begins_with("The") else "the " + n.to_lower() if b.type != "barn" else "the Long Barn"

func home_of(v: Ent.Villager) -> Ent.Building:
	var h := household(v.household)
	if h and h.home >= 0:
		var b: Ent.Building = building(h.home)
		if b and b.done:
			return b
	return first("barn")

func _shelter_steps(v: Ent.Villager, st: String, flee := false) -> Array:
	var best := home_of(v)
	if flee:
		var bd := 1e9
		for b in buildings:
			if b.done and b.type in ["cottage", "barn", "granary", "bakery", "watchpost"]:
				var d: float = center(b).distance_to(v.pos)
				var c := threat_near(center(b), 3.0)
				if c:
					d += 12.0
				if d < bd and reachable_side(center(b), v):
					bd = d
					best = b
	var x := {"need": true, "flee": flee}
	return [_go(door(best), st, x), {"op": "in", "bid": best.id, "why": "shelter", "need": true}]

func _nearest_store(p: Vector2, kind := "", need := 1) -> Ent.Building:
	var best: Ent.Building = null
	var bd := 1e9
	for b in buildings:
		if b.done and D.BUILDINGS[b.type].get("store", false):
			var have: int = 999 if kind == "" else (meals_in(b) if kind == "food" else int(b.store.get(kind, 0)))
			var d: float = center(b).distance_to(p)
			if have >= need and d < bd:
				bd = d
				best = b
	return best

func _best_food(b: Ent.Building) -> String:
	for k in D.FOODS:
		if b.store.get(k, 0) > 0:
			return k
	return ""

# ------------------------------------------------------------------ effects

func _fx(v: Ent.Villager, s: Dictionary) -> bool:
	match s.fx:
		"none":
			return true
		"take":
			var b: Ent.Building = building(s.bid)
			if b == null: return false
			var k: String = _best_food(b) if s.kind == "food" else s.kind
			var n := mini(int(s.n), int(b.store.get(k, 0)))
			if k == "" or n <= 0: return false
			b.store[k] -= n
			v.carry = {"kind": k, "amt": n}
			return true
		"put":
			var b: Ent.Building = building(s.bid)
			if b == null or v.carry.is_empty(): return false
			if v.carry.kind == "water":
				b.water += v.carry.amt
			else:
				b.store[v.carry.kind] = b.store.get(v.carry.kind, 0) + v.carry.amt
			ev("put", {"pos": v.pos, "kind": v.carry.kind, "amt": v.carry.amt})
			v.carry = {}
			return true
		"eat":
			var m = building(s.bid)
			var h := household(v.household)
			if m == null or meals_in(m) <= 0 or h.coin < price: return false
			var k := _best_food(m)
			m.store[k] -= 1
			h.coin -= price
			coin += price
			v.food = minf(100.0, v.food + D.MEAL)
			v.hunger_why = ""
			stats.meals += 1
			ev("coin", {"pos": v.pos, "n": price})
			bark(v, "dear" if price >= 4 else ("cheap" if price <= 1 else "eat"), 0.22)
			for o in members(h.id):
				if o.age < D.INFANT_AGE and o.food < 60 and meals_in(m) > 0 and h.coin >= price:
					m.store[_best_food(m)] -= 1
					h.coin -= price
					coin += price
					o.food = minf(100.0, o.food + D.MEAL)
					stats.meals += 1
			return true
		"drink":
			var b: Ent.Building = building(s.bid)
			if b == null: return false
			if b.type == "market":
				if b.water < 1.0: return false
				b.water -= 1.0
			v.water = 100.0
			return true
		"draw":
			v.carry = {"kind": "water", "amt": 8}
			return true
		"sow":
			var p := _plot(s)
			if p.is_empty() or p.s != "bare" or season() != 0: return false
			p.s = "sown"
			p.g = 0.0
			stats.sown += 1
			bark(v, "sow", 0.1)
			return true
		"tend":
			var p := _plot(s)
			if p.is_empty() or p.s != "sown": return false
			p.tend = true
			bark(v, "tend", 0.1)
			return true
		"cut":
			var p := _plot(s)
			if p.is_empty() or p.s != "ripe": return false
			p.amt = _yield(p)
			p.s = "sheaf"
			bark(v, "cut", 0.08)
			return true
		"pick":
			var p := _plot(s)
			if p.is_empty() or p.s != "sheaf": return false
			if not v.carry.is_empty() and v.carry.kind != "grain": return false
			v.carry = {"kind": "grain", "amt": int(v.carry.get("amt", 0)) + int(p.amt)}
			stats.reaped += int(p.amt)
			p.amt = 0
			p.s = "cut"
			bark(v, "haul", 0.06)
			return true
		"chop":
			var n := node(s.nid)
			if n.is_empty() or n.amt <= 0: return false
			v.carry = {"kind": "timber", "amt": int(n.amt)}
			n.amt = 0
			grid.set_point_weight_scale(n.tile, 1.0)
			wade.set_point_weight_scale(n.tile, 1.0)
			ev("fell", {"id": n.id})
			bark(v, "chop", 0.12)
			return true
		"gather":
			var n := node(s.nid)
			if n.is_empty() or n.amt <= 0: return false
			n.amt -= 1
			v.carry = {"kind": "forage", "amt": int(v.carry.get("amt", 0)) + 1}
			stats.gathered += 1
			bark(v, "forage", 0.05)
			return true
		"fish":
			v.carry = {"kind": "fish", "amt": int(v.carry.get("amt", 0)) + 1}
			stats.caught += 1
			bark(v, "fish", 0.05)
			return true
		"deliver":
			var b: Ent.Building = building(s.bid)
			if b == null or b.done or v.carry.get("kind", "") != "timber": return false
			var need: int = D.BUILDINGS[b.type].timber - b.timber
			var n := mini(need, int(v.carry.amt))
			b.timber += n
			v.carry.amt -= n
			if v.carry.amt <= 0: v.carry = {}
			return true
		"build":
			var b: Ent.Building = building(s.bid)
			if b == null or b.done: return false
			b.work += 2.0
			var d: Dictionary = D.BUILDINGS[b.type]
			b.hp = d.hp * clampf(0.3 + 0.7 * b.work / maxf(d.work, 1.0), 0.0, 1.0)
			if b.work >= d.work:
				_finish_building(b, v)
			return true
		"repair":
			var b: Ent.Building = building(s.bid)
			if b == null: return false
			b.hp = minf(D.BUILDINGS[b.type].hp, b.hp + 7.0)
			return true
		"bake":
			var b: Ent.Building = building(s.bid)
			if b == null: return false
			var g := int(b.store.get("grain", 0))
			if g < 2: return false
			g = mini(g, 6)
			g -= g % 2
			b.store["grain"] -= g
			v.carry = {"kind": "bread", "amt": g * 3 / 2}
			bark(v, "bake", 0.15)
			return true
		"trained":
			var o: String = s.occ
			if v.occ != "guard":
				v.prev_occ = v.occ if v.occ != "" else "hauler"
			v.occ = o
			v.order = {}
			say_log("%s is now a %s%s." % [v.name, D.OCCUPATIONS[o].name.to_lower(), ". There is one fewer pair of hands for the harvest" if o == "guard" else ""], "good", v.pos)
			ev("trained", {"id": v.id})
			return true
	push_error("unknown fx " + str(s.fx))
	return false

func _plot(s: Dictionary) -> Dictionary:
	var b: Ent.Building = building(s.bid)
	return b.plots[s.i] if b and s.i < b.plots.size() else {}

func _finish_building(b: Ent.Building, v: Ent.Villager) -> void:
	b.done = true
	b.hp = D.BUILDINGS[b.type].hp
	rebuild_grids()
	match b.type:
		"bridge": say_log("The crossing is mended. The far bank is now a place, not a view.", "good", center(b))
		"bell": say_log("The bell is hung. It hummed for a while afterwards, though nobody had touched it.", "good", center(b))
		"watchpost": say_log("The watch post is up. It needs somebody to stand in it: select a villager and train them.", "good", center(b))
		_: say_log("Finished: %s." % D.BUILDINGS[b.type].name.to_lower(), "good", center(b))
	ev("built", {"id": b.id, "type": b.type})
	bark(v, "build", 0.7)

# ------------------------------------------------------------------ deciding

func _decide(v: Ent.Villager) -> void:
	v.stall = ""
	v.anim = "idle"
	if v.inside >= 0:
		var ib: Ent.Building = building(v.inside)
		v.inside = -1
		if ib:
			v.pos = Vector2(door(ib)) + Vector2(0.5, 0.5)
	var ordered := not v.order.is_empty()
	var danger := not creatures.is_empty()
	# Running, hurt, or called in
	if v.fled_t > 0.0 and danger:
		v.steps = _shelter_steps(v, "Falling back to mend" if fighter(v) else "Hiding")
		return
	if shelter and not ordered and v.occ != "guard":
		v.steps = _shelter_steps(v, "Heading indoors")
		return
	# Needs. An order holds people back from supper until it matters.
	var crit := 12.0 if ordered or v.occ == "guard" and danger else 36.0
	var night := frac() >= D.T_BED + v.bed_lag
	if not (night and danger and not ordered):
		if v.water < crit and _plan_drink(v):
			return
		if v.food < (crit if not night or ordered else 10.0) and v.no_food_t <= 0.0 and _plan_eat(v):
			return
	if v.rest <= 1.0 and v.occ != "guard":
		v.steps = [_work(9.0, "sleep", "none", "Fell asleep on the spot", {"need": true})]
		v.rest += 6.0
		return
	if ordered:
		_plan_order(v)
		return
	if v.occ == "guard":
		_plan_guard(v)
		return
	if night or (v.rest < 16 and frac() < 0.55):
		if not v.carry.is_empty() and _plan_store(v):
			for s in v.steps: s["late"] = true
			return
		var h := home_of(v)
		v.steps = [_go(door(h), "Going to bed", {"need": true}), {"op": "in", "bid": h.id, "why": "sleep", "need": true}]
		bark(v, "sleep", 0.05)
		return
	if not v.carry.is_empty() and _plan_store(v):
		return
	if v.age < D.WORK_AGE:
		_plan_child(v)
		return
	var jobs: Array = LIGHT(v) if is_retired(v) else D.JOBS.get(v.occ, []) + D.COMMON_JOBS
	var own: Array = D.JOBS.get(v.occ, [])
	for i in jobs.size():
		if _job(v, jobs[i], i < own.size() or is_retired(v)):
			if not is_retired(v) and i >= own.size():
				v.stall = "No %s to do just now, so helping out." % {"farmer": "field work", "hauler": "carrying", "builder": "building", "woodcutter": "felling", "forager": "foraging", "baker": "baking"}.get(v.occ, "usual work")
			return
	_plan_idle(v)

func LIGHT(_v) -> Array: return D.LIGHT_JOBS

func _plan_idle(v: Ent.Villager) -> void:
	v.status = "Pottering about" if is_retired(v) else "Nothing to do"
	if is_retired(v):
		v.stall = "Retired. Still fetches water and stocks the market."
	else:
		v.stall = _idle_reason()
	bark(v, "idle", 0.06)
	var p = center(first("market")) + Vector2(rng.randf_range(-3, 3), rng.randf_range(1, 4))
	v.steps = [_go(_free_near(grid, Vector2i(p)) if grid.is_point_solid(Vector2i(p)) else Vector2i(p), v.status, {"idle": true}),
		_work(rng.randf_range(2.0, 4.0), "idle", "none", v.status, {"need": true})]

## Why a willing pair of hands has nothing in them, and what the player could do about it.
func _idle_reason() -> String:
	var waiting := buildings.filter(func(b): return not b.approved and b.known)
	var no_fish := first("fishery", false) == null
	var berries := nodes.any(func(n): return n.k == "berry" and n.amt > 0)
	if food_days() < 5.0 and no_fish and not berries:
		return "The bushes are picked clean and nobody has built a fishing stage. One by the river would feed people all year."
	if food_days() < 5.0 and not berries:
		return "The bushes are picked clean and there is no room left to fish. Another fishing stage would help."
	if season() == 0 and buildings.filter(func(b): return b.type == "field").size() < 2:
		return "Every furrow is sown. Another field would keep more people busy, and fed."
	if stored("timber") < 4:
		return "Not much timber in store. Right-click a tree to have some felled."
	if not waiting.is_empty() and season() < 3:
		return "Everything asked for is done. %s still wants mending, if you say so." % _name(waiting[0]).capitalize().replace(" The", " the")
	return "Every job is taken or finished. Place a building or give an order."

func _plan_child(v: Ent.Villager) -> void:
	var h = center(home_of(v))
	var p = h + Vector2(rng.randf_range(-5, 5), rng.randf_range(1.5, 6))
	var t := Vector2i(p)
	if grid.is_point_solid(t): t = _free_near(grid, t)
	v.steps = [_go(t, "Playing"), _work(rng.randf_range(2, 5), "play", "none", "Playing", {"need": true})]
	bark(v, "child", 0.05)

func _plan_guard(v: Ent.Villager) -> void:
	var post := first("watchpost")
	if post == null:
		v.status = "On guard"
		v.stall = "No watch post to stand at. Rebuild it, or stand this guard down."
		v.steps = [_work(3.0, "guard", "none", "On guard", {"need": true})]
		return
	if v.rest < 80 and frac() > 0.02 and frac() < 0.4 and creatures.is_empty():
		v.steps = [_go(door(post), "Coming off watch"), {"op": "in", "bid": post.id, "why": "nap", "need": true}]
		return
	var a := rng.randf() * TAU
	var t := Vector2i(center(post) + Vector2(cos(a), sin(a)) * rng.randf_range(2.0, 4.5))
	if not grid.is_in_boundsv(t) or grid.is_point_solid(t): t = door(post)
	v.steps = [_go(t, "Walking the watch"), _work(rng.randf_range(3, 6), "guard", "none", "Keeping watch", {})]
	bark(v, "guard", 0.04)

func _can_eat(v: Ent.Villager) -> bool:
	return market_meals() > 0 and household(v.household).coin >= price

func _plan_drink(v: Ent.Villager) -> bool:
	var best: Ent.Building = null
	var bd := 1e9
	for b in buildings:
		if b.done and (b.type == "well" or (b.type == "market" and b.water >= 1.0)):
			var d: float = center(b).distance_to(v.pos)
			if d < bd:
				bd = d
				best = b
	if best == null:
		return false
	v.steps = [_go(door(best), "Off for a drink", {"need": true}), _work(1.2, "drink", "drink", "Drinking", {"bid": best.id, "need": true, "at": center(best)})]
	return true

func _plan_eat(v: Ent.Villager) -> bool:
	var m := first("market")
	var h := household(v.household)
	if m == null:
		return false
	if h.coin < price:
		if v.hunger_why != "poor":
			bark(v, "poor", 0.8)
		v.hunger_why = "poor"
		v.no_food_t = 5.0
		return false
	if meals_in(m) <= 0:
		if stored_meals() > 0:
			v.hunger_why = "undelivered"
			if v.age >= 10 and v.carry.is_empty() and not reserved("stock", v.id) and _job(v, "market", true):
				v.stall = "The market shelf is bare, so fetching food from the stores first."
				return true
		else:
			v.hunger_why = "none"
			if can_work(v) and v.carry.is_empty() and _job(v, "forage", true):
				v.stall = "There is no food anywhere, so looking for some."
				return true
		bark(v, "bare", 0.3)
		v.no_food_t = 4.0
		return false
	v.steps = [_go(door(m), "Off to buy a meal", {"need": true}), _work(2.2, "eat", "eat", "Eating", {"bid": m.id, "need": true, "at": center(m)})]
	return true

func _plan_store(v: Ent.Villager) -> bool:
	var k: String = v.carry.kind
	var m := first("market")
	var dest: Ent.Building = null
	var label: String = {"grain": "barley", "forage": "wild food"}.get(k, k)
	if k == "water":
		dest = m
	else:
		dest = _nearest_store(v.pos)
		if k in D.FOODS and m and meals_in(m) < living().size():
			if dest == null or center(m).distance_to(v.pos) < center(dest).distance_to(v.pos) + 7.0:
				dest = m
		if k == "grain" and v.occ == "baker":
			var bk := first("bakery")
			if bk: dest = bk
	if dest == null:
		return false
	v.steps = [_go(door(dest), "Carrying %d %s to %s" % [v.carry.amt, label, _name(dest)]),
		_work(0.6, "put", "put", "Putting it down", {"bid": dest.id, "at": center(dest)})]
	return true

func _job(v: Ent.Villager, job: String, own: bool, only := -1) -> bool:
	match job:
		"market":
			var m := first("market")
			var pop := living().size()
			var have := meals_in(m)
			if have >= ceili(pop * 1.3) or reserved("stock", v.id):
				return false
			var src := _nearest_store(center(m), "food")
			if src == null: return false
			v.steps = [_go(door(src), "Fetching food for the market", {"res": "stock"}),
				_work(0.7, "put", "take", "Loading up", {"bid": src.id, "kind": "food", "n": D.CARRY_FOOD, "res": "stock"}),
				_go(door(m), "Stocking the market", {"res": "stock"}),
				_work(0.7, "put", "put", "Stocking the shelf", {"bid": m.id, "at": center(m), "res": "stock"})]
			return true
		"water":
			var m := first("market")
			if m.water >= 5.0 or reserved("water", v.id): return false
			var w: Ent.Building = null
			for b in buildings:
				if b.type == "well" and b.done and (w == null or center(b).distance_to(center(m)) < center(w).distance_to(center(m))):
					w = b
			if w == null: return false
			v.steps = [_go(door(w), "Fetching water", {"res": "water"}), _work(2.0, "put", "draw", "Drawing water", {"at": center(w)}),
				_go(door(m), "Carrying water to the market"), _work(0.6, "put", "put", "Filling the butt", {"bid": m.id, "at": center(m)})]
			return true
		"sheaves":
			var loose := _plots(v, "sheaf", only)
			if loose.is_empty(): return false
			var amt := 0
			for l in loose: amt += int(l.p.amt)
			if amt < 6 and v.occ != "hauler" and not _plots(v, "ripe", only).is_empty():
				return false
			v.steps = []
			var got := 0
			for l in loose:
				if got > 0 and (got + int(l.p.amt) > D.CARRY_FOOD or l.b != loose[0].b): continue
				got += int(l.p.amt)
				v.steps.append(_go(l.t, "Going for the cut barley", {"res": l.key}))
				v.steps.append(_work(0.7, "pick", "pick", "Gathering sheaves", {"bid": l.b.id, "i": l.i, "res": l.key}))
			return true
		"cut":
			var r := _plots(v, "ripe", only)
			if r.is_empty(): return false
			var l: Dictionary = r[0]
			v.steps = [_go(l.t, "Off to reap", {"res": l.key}), _work(9.0, "cut", "cut", "Reaping barley", {"bid": l.b.id, "i": l.i, "res": l.key})]
			return true
		"sow":
			if season() != 0: return false
			var r := _plots(v, "bare", only)
			if r.is_empty(): return false
			var l: Dictionary = r[0]
			v.steps = [_go(l.t, "Off to sow", {"res": l.key}), _work(6.0, "sow", "sow", "Sowing barley", {"bid": l.b.id, "i": l.i, "res": l.key})]
			return true
		"tend":
			if season() == 0 and season_day() < 2: return false
			var r := _plots(v, "sown", only).filter(func(l): return not l.p.tend)
			if r.is_empty(): return false
			var l: Dictionary = r[0]
			v.steps = [_go(l.t, "Off to weed", {"res": l.key}), _work(8.0, "tend", "tend", "Weeding the barley", {"bid": l.b.id, "i": l.i, "res": l.key})]
			return true
		"build", "supply":
			var best: Ent.Building = null
			var bd := 1e9
			for b in buildings:
				if b.done or not b.approved or (only >= 0 and b.id != only) or not reachable_side(Vector2(door(b)), v):
					continue
				var d: float = center(b).distance_to(v.pos) + b.id * 0.02
				if d < bd and (_site_needs(b, v.id) > 0 and stored("timber") > 0 or (job == "build" and b.timber >= D.BUILDINGS[b.type].timber)):
					bd = d
					best = b
			if best == null: return false
			var need := _site_needs(best, v.id)
			if need > 0 and stored("timber") > 0:
				var src := _nearest_store(v.pos, "timber")
				var n := mini(need, D.CARRY_TIMBER)
				v.steps = [_go(door(src), "Fetching timber for %s" % _name(best)),
					_work(0.7, "put", "take", "Loading timber", {"bid": src.id, "kind": "timber", "n": n}),
					_go(door(best), "Hauling timber to %s" % _name(best)),
					_work(0.7, "put", "deliver", "Unloading timber", {"bid": best.id, "n": n, "at": center(best)})]
				return true
			if job == "supply": return false
			v.steps = [_go(door(best), "Off to work on %s" % _name(best))]
			for i in 3:
				v.steps.append(_work(2.0, "build", "build", "Building %s" % _name(best), {"bid": best.id, "n": 0, "at": center(best)}))
			return true
		"repair":
			for b in buildings:
				if only >= 0 and b.id != only: continue
				if b.done and b.type != "field" and b.hp < D.BUILDINGS[b.type].hp - 1.0 and reachable_side(Vector2(door(b)), v) and threat_near(center(b), 8.0) == null:
					v.steps = [_go(door(b), "Off to mend %s" % _name(b))]
					for i in 2:
						v.steps.append(_work(2.0, "build", "repair", "Mending %s" % _name(b), {"bid": b.id, "at": center(b)}))
					return true
			return false
		"chop":
			if only < 0 and stored("timber") >= (D.TIMBER_TARGET if own else 16): return false
			var best := _nearest_node(v, "tree", only)
			if best.is_empty(): return false
			var key := "n%d" % best.id
			v.steps = [_go(best.tile, "Off to fell a tree", {"res": key}), _work(10.0, "chop", "chop", "Felling a tree", {"nid": best.id, "res": key, "at": Vector2(best.tile) + Vector2(0.5, 0.5)})]
			return true
		"forage":
			if not own and food_days() > 4.5: return false
			var fs: Ent.Building = null
			for b in buildings:
				if b.type == "fishery" and b.done and (only < 0 or only == b.id) and not reserved("f%d" % b.id, v.id):
					fs = b
					break
			var bush := _nearest_node(v, "berry", only)
			var use_bush: bool = not bush.is_empty() and bush.amt >= 2 and (fs == null or Vector2(bush.tile).distance_to(v.pos) < 12.0)
			if use_bush:
				var key := "n%d" % bush.id
				v.steps = [_go(bush.tile, "Off to forage", {"res": key})]
				for i in mini(4, bush.amt):
					v.steps.append(_work(5.0, "forage", "gather", "Picking berries and roots", {"nid": bush.id, "res": key, "at": Vector2(bush.tile) + Vector2(0.5, 0.5)}))
				return true
			if fs == null: return false
			var k := "f%d" % fs.id
			v.steps = [_go(door(fs), "Off to fish", {"res": k})]
			for i in 3:
				v.steps.append(_work(9.0 if season() == 3 else 6.5, "fish", "fish", "Fishing", {"bid": fs.id, "res": k, "at": Vector2(river_x(center(fs).y), center(fs).y)}))
			return true
		"bake":
			var b := first("bakery")
			if b == null or stored("grain") + int(b.store.get("grain", 0)) < 2 or reserved("oven", v.id): return false
			if stored("bread") > 24: return false
			if int(b.store.get("grain", 0)) >= 2:
				v.steps = [_go(door(b), "Off to the oven", {"res": "oven"}), _work(8.0, "bake", "bake", "Baking bread", {"bid": b.id, "at": center(b), "res": "oven"})]
				return true
			var src := _nearest_store(center(b), "grain", 2)
			if src == null: return false
			v.steps = [_go(door(src), "Fetching grain to bake", {"res": "oven"}), _work(0.7, "put", "take", "Loading grain", {"bid": src.id, "kind": "grain", "n": 6}),
				_go(door(b), "Carrying grain to the bakery", {"res": "oven"}), _work(0.6, "put", "put", "Unloading grain", {"bid": b.id, "at": center(b)}),
				_work(8.0, "bake", "bake", "Baking bread", {"bid": b.id, "at": center(b), "res": "oven"})]
			return true
	return false

func _site_needs(b: Ent.Building, except := -1) -> int:
	return D.BUILDINGS[b.type].timber - b.timber - count_steps("deliver", b.id, except)

func _plots(v: Ent.Villager, state: String, only: int) -> Array:
	var out := []
	for b in buildings:
		if b.type != "field" or (only >= 0 and b.id != only) or not reachable_side(center(b), v):
			continue
		for i in b.plots.size():
			var p: Dictionary = b.plots[i]
			if p.s == state:
				var key := "p%d:%d" % [b.id, i]
				if not reserved(key, v.id):
					var t := plot_tile(b, i)
					out.append({"b": b, "i": i, "p": p, "t": t, "key": key, "d": (Vector2(t) + Vector2(0.5, 0.5)).distance_squared_to(v.pos)})
	out.sort_custom(func(a, b): return a.d < b.d)
	return out

func _nearest_node(v: Ent.Villager, kind: String, only: int) -> Dictionary:
	var best := {}
	var bd := 1e9
	for n in nodes:
		if n.k != kind or n.amt <= 0 or (only >= 0 and n.id != only) or not is_explored(n.tile):
			continue
		var p := Vector2(n.tile) + Vector2(0.5, 0.5)
		var d := p.distance_to(v.pos) + (0.6 * p.distance_to(center(first("barn"))) if kind == "tree" else 0.0)
		if d < bd and reachable_side(p, v) and not reserved("n%d" % n.id, v.id):
			bd = d
			best = n
	return best

# ------------------------------------------------------------------ orders

func order_text(v: Ent.Villager) -> String:
	if v.order.is_empty():
		return ""
	var o := v.order
	match o.kind:
		"move": return "go where you pointed"
		"build": return "work on %s" % (_name(building(o.bid)) if building(o.bid) else "a site")
		"harvest": return "work the field until it is done"
		"haul": return "carry until there is nothing to carry"
		"chop": return "fell that tree"
		"forage": return "gather food"
		"scout": return "scout ahead"
		"attack": return "attack"
		"retreat": return "get indoors"
		"train": return "train as a %s" % D.OCCUPATIONS[o.occ].name.to_lower()
		"guard":
			if o.has("vid") and villager(o.vid): return "escort %s" % villager(o.vid).name
			if o.has("bid") and building(o.bid): return "protect %s" % _name(building(o.bid))
			return "hold this ground"
	return o.kind

func _order_end(v: Ent.Villager, note := "") -> void:
	v.order = {}
	v.steps = []
	if note != "":
		say_log(note, "warn", v.pos)
	ev("order_end", {"id": v.id})

func _plan_order(v: Ent.Villager) -> void:
	var o := v.order
	match o.kind:
		"move":
			if o.get("there", false):
				_order_end(v)
				return
			o["there"] = true
			v.steps = [_go(o.tile, "Going where you pointed"), _work(7.0, "idle", "none", "Waiting here a moment", {"need": true})]
		"scout":
			if o.get("there", false):
				_scout_report(v)
				_order_end(v)
				return
			o["there"] = true
			v.steps = [_go(o.tile, "Scouting"), _work(3.0, "look", "none", "Having a good look", {})]
		"retreat":
			v.steps = _shelter_steps(v, "Retreating indoors", true)
			v.fled_t = maxf(v.fled_t, 3.0)
		"build":
			var b: Ent.Building = building(o.bid)
			if b == null or (b.done and b.hp >= D.BUILDINGS[b.type].hp - 1.0):
				_order_end(v)
				return
			if not v.carry.is_empty():
				if v.carry.kind == "timber" and not b.done and _site_needs(b, v.id) > 0:
					v.steps = [_go(door(b), "Hauling timber to %s" % _name(b)), _work(0.7, "put", "deliver", "Unloading timber", {"bid": b.id, "at": center(b)})]
				else:
					_plan_store(v)
				return
			if b.done:
				if not _job(v, "repair", true, b.id): _order_end(v, "%s cannot mend that while something is chewing on it." % v.name)
				return
			if _job(v, "build", true, b.id): return
			if _site_needs(b, v.id) > 0 and _job(v, "chop", true):
				v.stall = "No timber in the stores, so felling some first."
				return
			v.stall = "Waiting for others to bring the timber."
			v.steps = [_go(door(b), "Waiting at the site"), _work(2.0, "idle", "none", "Waiting for timber", {})]
		"harvest":
			if not v.carry.is_empty() and v.carry.amt >= D.CARRY_FOOD - 1:
				_plan_store(v)
				return
			for j in ["sheaves", "cut", "sow", "tend"]:
				if not v.carry.is_empty() and v.carry.kind != "grain": break
				if _job(v, j, true, o.bid): return
			if not v.carry.is_empty():
				_plan_store(v)
				return
			var b: Ent.Building = building(o.bid)
			var note := ""
			if b and not o.get("did", false):
				if b.plots.any(func(p): return p.s == "sown"): note = "The barley is still green. %s has gone back to other work." % v.name
				elif season() != 0 and b.plots.any(func(p): return p.s == "bare" or p.s == "cut" or p.s == "dead" or p.s == "eaten"): note = "Nothing to be done in that field until spring."
			_order_end(v, note)
			return
		"haul":
			if not v.carry.is_empty():
				_plan_store(v)
				return
			for j in ["market", "sheaves", "supply", "water"]:
				if _job(v, j, true): return
			_order_end(v)
			return
		"chop":
			if not v.carry.is_empty():
				_plan_store(v)
				return
			if o.get("did", false) or not _job(v, "chop", true, o.nid):
				_order_end(v)
				return
			o["did"] = true
			return
		"forage":
			if not v.carry.is_empty():
				_plan_store(v)
				return
			if o.get("trips", 0) >= 3 or not _job(v, "forage", true, o.get("only", -1)):
				if o.get("trips", 0) == 0:
					_order_end(v, "There is nothing left to gather there.")
				else:
					_order_end(v)
				return
			o["trips"] = o.get("trips", 0) + 1
			return
		"attack":
			_order_end(v)
			return
		"train":
			var b: Ent.Building = building(o.bid)
			if b == null or not b.done:
				_order_end(v, "Training stopped: there is nowhere to do it.")
				return
			if v.occ == o.occ:
				_order_end(v)
				return
			v.steps = [_go(door(b), "Off to train"), _work(10.0 if o.occ == "guard" else 7.0, "guard" if o.occ == "guard" else "look", "trained", "Learning to be a %s" % D.OCCUPATIONS[o.occ].name.to_lower(), {"occ": o.occ, "at": center(b)})]
			if o.occ == "guard": bark(v, "train", 0.6)
		"guard":
			var t := Vector2i(v.pos)
			if o.has("vid"):
				var w := villager(o.vid)
				if w == null or not w.alive:
					_order_end(v, "%s has nobody left to escort." % v.name)
					return
				if w.pos.distance_to(v.pos) > 2.2:
					v.steps = [_go(Vector2i(w.pos - w.face * 1.2), "Escorting %s" % w.name, {"heel": w.id})]
					# stay on their heels: replan as they move
					v.steps.append(_work(0.3, "guard", "none", "Escorting %s" % w.name, {}))
				else:
					v.steps = [_work(0.3, "guard", "none", "Escorting %s" % w.name, {})]
				return
			elif o.has("bid"):
				var b: Ent.Building = building(o.bid)
				if b == null:
					_order_end(v)
					return
				var a := rng.randf() * PI
				t = Vector2i(center(b) + Vector2(cos(a) * (b.w * 0.5 + 1.2), sin(a) * (b.h * 0.5 + 1.2)))
				if not grid.is_in_boundsv(t) or grid.is_point_solid(t): t = door(b)
				v.steps = [_go(t, "Protecting %s" % _name(b)), _work(4.0, "guard", "none", "Protecting %s" % _name(b), {})]
				return
			else:
				t = Vector2i(o.pos)
				if v.pos.distance_to(o.pos) > 1.2:
					v.steps = [_go(t, "Taking up position")]
				v.steps.append(_work(2.0, "guard", "none", "Holding this ground", {}))
		_:
			_order_end(v)

func _scout_report(v: Ent.Villager) -> void:
	if v.pos.y > 33.0:
		var d := next_raid_day()
		if d >= 0:
			raid_known = d
			var r := d - day()
			say_log("%s read the tracks at the marsh: %s will come %s." % [v.name, _raid_size_on(d), "tonight" if r == 0 else ("tomorrow at dusk" if r == 1 else "in %d days" % r)], "threat", v.pos)
			ev("tracks")

func _raid_size_on(d: int) -> String:
	for r in D.RAIDS:
		if r[0] == d % D.DAYS_PER_YEAR:
			var n: int = r[1] + d / D.DAYS_PER_YEAR
			return ("one slub" if n == 1 else "%d slubs" % n) + (" and something much larger" if r[2] > 0 else "")
	return "nothing"

# ------------------------------------------------------------------ creatures

func _tick_creature(c: Ent.Creature, dt: float) -> void:
	if c.state == "gone":
		return
	var cd: Dictionary = D.CREATURES[c.type]
	c.hit_t = maxf(0.0, c.hit_t - dt)
	c.atk_t = maxf(0.0, c.atk_t - dt)
	var drain := 1.0
	if bell_ok():
		drain *= 1.9
	for b in buildings:
		if b.type == "brazier" and b.lit and center(b).distance_to(c.pos) < 5.0:
			drain += 1.6
			break
	c.nerve -= dt * drain
	c.think -= dt
	if c.state != "flee" and (c.nerve <= 0.0 or c.hp < cd.hp * 0.25 or c.loot >= cd.loot or frac() > 0.97 or frac() < 0.5):
		c.state = "flee"
		c.tgt = {}
		c.path = _mire_path(c.pos, c.exit)
	if c.state == "flee":
		c.anim = "walk"
		if _crawl(c, dt, cd.speed * 1.5) or c.pos.y > 43.5:
			c.state = "gone"
			stats.fled += 1
		return
	# anyone in reach?
	var prey: Ent.Villager = null
	var bd := 3.4
	for v in villagers:
		if v.alive and v.inside < 0 and v.age >= D.INFANT_AGE:
			var d: float = v.pos.distance_to(c.pos) - (1.0 if v.foe == c.id else 0.0)
			if d < bd:
				bd = d
				prey = v
	if prey and c.type == "grubbock" and prey.foe != c.id and bd > 1.3:
		prey = null
	if prey:
		if prey.pos.distance_to(c.pos) <= 1.15:
			c.path = []
			c.anim = "attack"
			c.face = (prey.pos - c.pos).normalized()
			if c.atk_t <= 0.0:
				c.atk_t = cd.rate
				_hurt(prey, cd.dmg, c)
		else:
			if c.think <= 0.0:
				c.think = 0.5
				c.path = _mire_path(c.pos, Vector2i(prey.pos))
			c.anim = "walk"
			_crawl(c, dt, cd.speed)
		c.tgt = {}
		return
	if c.tgt.is_empty() or not _target_ok(c):
		_pick_target(c)
	if c.pos.distance_to(c.tgt.pos) > 0.6 and not c.path.is_empty():
		c.anim = "walk"
		_crawl(c, dt, cd.speed)
		c.act = 0.0
		return
	c.act += dt
	c.anim = "attack"
	c.face = (Vector2(c.tgt.get("at", c.pos)) - c.pos + Vector2(0, -0.01)).normalized()
	match c.tgt.k:
		"plot":
			if c.act >= 2.6:
				var p: Dictionary = building(c.tgt.bid).plots[c.tgt.i]
				var n: int = int(p.amt) if p.s == "sheaf" else (_yield(p) if p.s == "ripe" else 0)
				c.loot += n
				stats.eaten += n
				p.s = "eaten"
				p.amt = 0
				c.act = 0.0
				c.tgt = {}
				ev("munch", {"pos": c.pos})
		"store":
			if c.act >= (2.0 if c.type == "grubbock" else 2.4):
				c.act = 0.0
				_gnaw(c, building(c.tgt.bid))
		_:
			if c.act >= 2.0:
				c.tgt = {}

func _gnaw(c: Ent.Creature, b: Ent.Building) -> void:
	b.hp -= 21.0 if c.type == "grubbock" else 4.0
	ev("thud", {"pos": center(b), "id": b.id, "big": c.type == "grubbock"})
	if c.type == "slub":
		var k := _best_food(b)
		if k != "":
			b.store[k] -= 1
			c.loot += 1
			stats.stolen += 1
	if b.type == "market":
		b.hp = maxf(b.hp, 8.0)   # a stall can be robbed, never lost
	if b.hp <= 0.0:
		b.hp = 0.0
		_ruin(b)

func _ruin(b: Ent.Building) -> void:
	for v in villagers:
		if v.inside == b.id:
			v.inside = -1
			v.steps = []
			v.pos = Vector2(door(b)) + Vector2(0.5, 0.5)
	say_log("%s has been pulled down." % D.BUILDINGS[b.type].name, "threat", center(b))
	ev("ruin", {"id": b.id, "pos": center(b)})
	if b.type == "barn":
		if not free_play:
			b.done = false
			result = "loss"
			result_why = "The Long Barn fell on day %d, and everything the hamlet had was inside it." % (day() + 1)
			ev("over")
			return
		b.hp = 20.0
		b.store = {"timber": 6}
		return
	b.done = false
	b.approved = true
	b.work = 0.0
	b.timber = int(D.BUILDINGS[b.type].timber / 2.0)
	b.store = {}
	rebuild_grids()

func _target_ok(c: Ent.Creature) -> bool:
	match c.tgt.k:
		"plot":
			var b: Ent.Building = building(c.tgt.bid)
			return b != null and b.plots[c.tgt.i].s in ["ripe", "sheaf", "sown"]
		"store":
			var b: Ent.Building = building(c.tgt.bid)
			return b != null and b.done
	return true

func _lit_near(p: Vector2) -> bool:
	for b in buildings:
		if b.type == "brazier" and b.lit and center(b).distance_to(p) < 4.5:
			return true
	return false

func _pick_target(c: Ent.Creature) -> void:
	var best := {}
	var bd := 1e9
	if c.type == "slub":
		for b in buildings:
			if b.type != "field": continue
			for i in b.plots.size():
				var p: Dictionary = b.plots[i]
				var base := 0.0
				if p.s == "ripe" or p.s == "sheaf": base = 0.0
				elif p.s == "sown" and p.g > 0.25: base = 9.0
				else: continue
				var t := Vector2(plot_tile(b, i)) + Vector2(0.5, 0.5)
				var d: float = base + c.pos.distance_to(t) + (14.0 if _lit_near(t) else 0.0)
				for o in creatures:
					if o != c and o.tgt.get("k", "") == "plot" and o.tgt.bid == b.id and o.tgt.i == i: d += 6.0
				if d < bd:
					bd = d
					best = {"k": "plot", "bid": b.id, "i": i, "pos": t, "at": t}
	for b in buildings:
		if not b.done or not (D.BUILDINGS[b.type].get("store", false) or b.type == "market"): continue
		if c.type == "slub" and meals_in(b) <= 0: continue
		if c.type == "grubbock" and b.type != "barn": continue
		var d: float = center(b).distance_to(c.pos) + 4.0 + (10.0 if _lit_near(center(b)) and c.type == "slub" else 0.0)
		if d < bd:
			bd = d
			var side := Vector2i(b.tile.x + (c.id * 5) % (b.w + 1), b.tile.y + b.h)
			best = {"k": "store", "bid": b.id, "pos": Vector2(side) + Vector2(0.5, 0.3), "at": center(b)}
	if best.is_empty():
		best = {"k": "prowl", "pos": center(first("market")) + Vector2(rng.randf_range(-5, 5), rng.randf_range(2, 6))}
	c.tgt = best
	c.act = 0.0
	c.path = _mire_path(c.pos, Vector2i(best.pos))

func _mire_path(a: Vector2, b: Vector2i) -> Array:
	var from := Vector2i(a).clamp(Vector2i.ZERO, Vector2i(D.W - 1, D.H - 1))
	var ids := _ids(mire, from, b.clamp(Vector2i.ZERO, Vector2i(D.W - 1, D.H - 1)))
	var out := []
	for i in range(1, ids.size()):
		out.append(Vector2(ids[i]) + Vector2(0.5, 0.5))
	return out

func _crawl(c: Ent.Creature, dt: float, sp: float) -> bool:
	if c.path.is_empty():
		return true
	var d: Vector2 = c.path[0] - c.pos
	var l := d.length()
	if l > 0.01: c.face = d / l
	if l <= sp * dt:
		c.pos = c.path.pop_front()
	else:
		c.pos += d / l * sp * dt
	return c.path.is_empty()

# ------------------------------------------------------------------ commands
# Each returns "" when accepted, or a plain-English refusal.

func cmd_order(ids: Array, o: Dictionary) -> String:
	var why := ""
	var n := 0
	for id in ids:
		var v := villager(id)
		if v == null or not v.alive or v.age < D.INFANT_AGE:
			continue
		if v.age < D.WORK_AGE and not o.kind in ["move", "retreat"]:
			why = "%s is %d. Children can be told to move or to get indoors, and may even do it." % [v.name, v.age]
			continue
		var c := o.duplicate(true)
		if c.kind == "guard" and c.get("vid", -1) == v.id:
			why = "%s cannot escort %s. It has been tried." % [v.name, v.name]
			continue
		if c.kind == "move" and ids.size() > 1:
			c.tile = _spread(c.tile, n)
		if c.kind == "guard" and c.has("pos") and ids.size() > 1:
			c.pos = Vector2(_spread(Vector2i(c.pos), n)) + Vector2(0.5, 0.5)
		_refund_training(v)
		v.order = c
		v.steps = []
		v.path = []
		v.wait = 0.0
		v.foe = -1
		if c.kind != "retreat": v.fled_t = 0.0
		if n == 0:
			bark(v, "order_night" if is_night() else "order", 0.6)
		n += 1
	return "" if n > 0 else (why if why != "" else "Select somebody first.")

func _spread(t: Vector2i, n: int) -> Vector2i:
	var off := [Vector2i(0, 0), Vector2i(1, 0), Vector2i(0, 1), Vector2i(-1, 0), Vector2i(0, -1), Vector2i(1, 1), Vector2i(-1, 1), Vector2i(1, -1), Vector2i(-1, -1)]
	var q: Vector2i = t + off[n % 9]
	return q if grid.is_in_boundsv(q) and not grid.is_point_solid(q) else t

func _refund_training(v: Ent.Villager) -> void:
	if v.order.get("kind", "") == "train" and v.order.occ == "guard":
		coin += D.TRAIN_COST

func cmd_clear(ids: Array) -> String:
	var n := 0
	for id in ids:
		var v := villager(id)
		if v and v.alive and not v.order.is_empty():
			_refund_training(v)
			_order_end(v)
			if n == 0: bark(v, "cleared", 0.7)
			n += 1
	return "" if n > 0 else "No order to clear."

func cmd_train(id: int, occ: String) -> String:
	var v := villager(id)
	if v == null or not v.alive: return "Nobody there."
	if v.age < D.WORK_AGE: return "%s is too young to work." % v.name
	if is_retired(v): return "%s has retired, and would like that respected." % v.name
	if v.occ == occ: return "%s already does that." % v.name
	if v.order.get("kind", "") == "train" and v.order.occ == occ: return "%s is already on the way to learn." % v.name
	var b: Ent.Building
	if occ == "guard":
		b = first("watchpost")
		if b == null: return "You need a finished watch post to train a guard."
		if coin < D.TRAIN_COST: return "Training a guard costs %d coin; the purse holds %d. A dearer meal price raises money." % [D.TRAIN_COST, coin]
	else:
		b = first("bakery") if occ == "baker" else first("barn")
		if b == null: return "You need a finished bakery first."
	var e := cmd_order([id], {"kind": "train", "occ": occ, "bid": b.id})
	if e == "" and occ == "guard": coin -= D.TRAIN_COST
	return e

func cmd_stand_down(id: int) -> String:
	var v := villager(id)
	if v == null or v.occ != "guard": return "Not a guard."
	v.occ = v.prev_occ
	v.order = {}
	v.steps = []
	v.foe = -1
	say_log("%s has stood down and is a %s again." % [v.name, D.OCCUPATIONS[v.occ].name.to_lower()], "info", v.pos)
	return ""

## Carry on after a win: spring arrives properly and nobody is counting.
func cmd_keep_playing() -> void:
	free_play = true
	result = ""
	_new_season()

func cmd_price(p: int) -> void:
	p = clampi(p, 0, D.PRICE_MAX)
	if p == price: return
	price = p
	for v in villagers:
		v.no_food_t = 0.0
		if v.hunger_why == "poor": v.hunger_why = ""
	say_log("A meal now costs %s." % ("nothing at all" if p == 0 else "%d coin" % p), "info")
	ev("price")

func cmd_shelter(on: bool) -> void:
	if shelter == on: return
	shelter = on
	if on:
		say_log("Everyone indoors! Guards and anyone under your orders stay where they are.", "warn")
	ev("shelter", {"on": on})

func can_place(type: String, tile: Vector2i) -> String:
	var d: Dictionary = D.BUILDINGS[type]
	var r := Rect2i(tile, Vector2i(d.w, d.h))
	if not Rect2i(1, 1, D.W - 2, D.H - 2).encloses(r): return "Off the edge of the map."
	var m := 0 if type == "field" else 1
	for y in range(tile.y, tile.y + d.h):
		for x in range(tile.x, tile.x + d.w):
			var t := Vector2i(x, y)
			if not is_explored(t): return "Nobody has been there yet."
			if terrain[y * D.W + x] == RIVER: return "That is the river."
			if terrain[y * D.W + x] == MARSH: return "Too soft. It would sink, and be stolen."
			for n in nodes:
				if n.tile == t and n.amt > 0: return "There is a %s in the way." % ("tree" if n.k == "tree" else "berry bush")
	for b in buildings:
		var br := Rect2i(b.tile, Vector2i(b.w, b.h))
		if b.type != "field": br = br.grow(1)
		elif m > 0: br = br
		if br.intersects(r): return "Too close to %s." % _name(b)
	for g in graves:
		if r.has_point(Vector2i(g.pos)): return "Not on a grave."
	if type == "fishery":
		var ok := false
		var g := r.grow(1)
		for y in range(g.position.y, g.end.y):
			for x in range(g.position.x, g.end.x):
				if terrain[clampi(y, 0, D.H - 1) * D.W + clampi(x, 0, D.W - 1)] == RIVER: ok = true
		if not ok: return "A fishing stage must stand right beside the river."
	if far_bank(Vector2(tile)) and first("bridge") == null: return "Mend the crossing before building over there."
	return ""

func cmd_place(type: String, tile: Vector2i) -> String:
	var e := can_place(type, tile)
	if e != "": return e
	var d: Dictionary = D.BUILDINGS[type]
	if coin < d.coin: return "That costs %d coin and the purse holds %d." % [d.coin, coin]
	coin -= d.coin
	var b := _add_building(type, tile, false)
	rebuild_grids()
	for v in villagers:
		if v.alive and v.inside < 0 and grid.is_point_solid(Vector2i(v.pos)):
			v.pos = Vector2(_free_near(grid, Vector2i(v.pos))) + Vector2(0.5, 0.5)
			v.steps = []
		elif v.alive and not v.steps.is_empty() and v.steps[0].op == "go":
			v.steps[0]["on"] = false
	ev("placed", {"id": b.id, "type": type})
	if type == "field" and season() != 0:
		say_log("The field is marked out, but barley can only be sown in spring.", "warn", center(b))
	return ""

func cmd_approve(bid: int) -> String:
	var b: Ent.Building = building(bid)
	if b == null or b.done: return "Nothing to mend there."
	if b.approved: return "Work is already under way."
	if b.type == "bell" and first("bridge") == null: return "Timber has to reach the bell. Mend the crossing first."
	var c: int = D.BUILDINGS[b.type].coin
	if coin < c: return "That costs %d coin and the purse holds %d." % [c, coin]
	coin -= c
	b.approved = true
	ev("placed", {"id": b.id, "type": b.type})
	return ""

func cmd_demolish(bid: int) -> String:
	var b: Ent.Building = building(bid)
	if b == null: return ""
	if b.type in ["barn", "market", "bridge", "bell"]: return "The hamlet cannot do without that."
	if b.type == "well" and buildings.filter(func(x): return x.type == "well" and x.done).size() <= 1 and b.done: return "That is the only well."
	var barn := first("barn")
	barn.store["timber"] = barn.store.get("timber", 0) + (b.timber if not b.done else int(D.BUILDINGS[b.type].timber / 2.0))
	if not b.done and b.work <= 0.0: coin += D.BUILDINGS[b.type].coin
	for k in b.store:
		barn.store[k] = barn.store.get(k, 0) + b.store[k]
	for v in villagers:
		if v.inside == b.id:
			v.inside = -1
			v.pos = Vector2(door(b)) + Vector2(0.5, 0.5)
		if v.alive: v.steps = []
	for h in households:
		if h.home == b.id: h.home = -1
	buildings.erase(b)
	rebuild_grids()
	ev("demolished", {"id": bid})
	return ""

## The one contextual order for a right-click. Returns {order, label} or {err}.
func context(ids: Array, p: Vector2, over_v := -1, over_c := -1) -> Dictionary:
	var t := Vector2i(p.floor())
	if ids.is_empty(): return {}
	if over_c >= 0: return {"order": {"kind": "attack", "cid": over_c}, "label": "Attack"}
	if over_v >= 0 and not (over_v in ids): return {"order": {"kind": "guard", "vid": over_v}, "label": "Escort %s" % villager(over_v).name}
	if t.x < 0 or t.y < 0 or t.x >= D.W or t.y >= D.H: return {}
	var all_guard := ids.all(func(i): return villager(i) and villager(i).occ == "guard")
	var b := at(t)
	if b and b.known:
		if b.type == "field":
			if all_guard: return {"order": {"kind": "guard", "bid": b.id}, "label": "Protect this field"}
			return {"order": {"kind": "harvest", "bid": b.id}, "label": ["Sow this field", "Weed this field", "Harvest this field", "Clear this field"][season()]}
		if not b.done:
			if not b.approved:
				return {"order": {"kind": "build", "bid": b.id}, "approve": b.id, "label": "Mend the crossing" if b.type == "bridge" else "Hang the bell"}
			return {"order": {"kind": "build", "bid": b.id}, "label": "Build here"}
		if b.type != "bridge":
			if all_guard: return {"order": {"kind": "guard", "bid": b.id}, "label": "Protect %s" % _name(b)}
			if b.hp < D.BUILDINGS[b.type].hp - 1.0: return {"order": {"kind": "build", "bid": b.id}, "label": "Mend %s" % _name(b)}
			if b.type == "fishery": return {"order": {"kind": "forage", "only": b.id}, "label": "Fish here"}
			if b.type in ["barn", "market", "granary", "well", "bakery"]: return {"order": {"kind": "haul"}, "label": "Carry goods"}
			if b.type == "cottage": return {"order": {"kind": "retreat"}, "label": "Get indoors"}
			return {"order": {"kind": "guard", "bid": b.id}, "label": "Protect %s" % _name(b)}
	for n in nodes:
		if n.tile == t and n.amt > 0 and is_explored(t):
			if n.k == "tree": return {"order": {"kind": "chop", "nid": n.id}, "label": "Fell this tree"}
			return {"order": {"kind": "forage", "only": n.id}, "label": "Forage here"}
	if not is_explored(t) or terrain[t.y * D.W + t.x] == MARSH: return {"order": {"kind": "scout", "tile": t}, "label": "Scout here"}
	if all_guard: return {"order": {"kind": "guard", "pos": Vector2(t) + Vector2(0.5, 0.5)}, "label": "Hold this ground"}
	return {"order": {"kind": "move", "tile": t}, "label": "Move here"}

# ------------------------------------------------------------------ reading the village

func objectives() -> Array:
	var bridge := first("bridge") != null
	var bell := first("bell", false)
	var guards := living().filter(func(v): return v.occ == "guard").size()
	return [
		{"t": "Bring at least four of the first six through winter", "n": "%d alive" % starters_alive(), "ok": result == "win", "main": true, "bad": starters_alive() <= 4},
		{"t": "Keep the Long Barn standing through the final night", "n": "%d%%" % int(100.0 * (first("barn", false).hp / D.BUILDINGS.barn.hp)), "ok": result == "win", "main": true, "bad": first("barn", false).hp < 70},
		{"t": "Get the barley in before the first frost", "n": "%d reaped" % stats.reaped, "ok": (season() == 3 or result == "win") and stats.reaped > 0 and stats.lost_frost == 0, "main": false},
		{"head": "The bell across the river"},
		{"t": "Scout the far bank", "ok": bell.known},
		{"t": "Mend the crossing", "ok": bridge},
		{"t": "Hang the old bell", "ok": bell.done},
		{"head": "Or a watch of our own"},
		{"t": "Raise a watch post", "ok": first("watchpost") != null},
		{"t": "Train a guard or two", "n": str(guards) if guards else "", "ok": guards > 0},
	]

## The hunger report: which households are short, and exactly why.
func hardship() -> Array:
	var out := []
	for h in households:
		var m := members(h.id)
		if m.is_empty(): continue
		var why := ""
		for v in m:
			if v.food < 34 and v.hunger_why != "": why = v.hunger_why
		if why == "poor" and h.coin >= price: why = ""
		if h.coin < price and m.any(func(v): return v.food < 45): why = "poor"
		if why == "": continue
		out.append({"h": h.id, "why": why, "text": {
			"poor": "The %s house cannot afford to eat: a meal is %d coin, they have %d. Lower the price." % [h.surname, price, h.coin],
			"undelivered": "The %s house is hungry, and there is food in the stores. Nobody is free to carry it to market." % h.surname,
			"none": "The %s house is hungry because there is no food left at all. Fish or forage." % h.surname}[why]})
	return out

func site_status(b: Ent.Building) -> String:
	if b.done: return ""
	if not b.approved:
		return "Not started. Needs %d timber%s." % [D.BUILDINGS[b.type].timber, " and %d coin" % D.BUILDINGS[b.type].coin if D.BUILDINGS[b.type].coin else ""]
	var need: int = D.BUILDINGS[b.type].timber - b.timber
	if need > 0:
		if stored("timber") == 0 and count_steps("deliver", b.id) == 0: return "Stalled: %d timber short and none in the stores. Somebody must fell trees." % need
		return "Waiting for %d more timber to be carried here." % need
	var hands := 0
	for v in living():
		if v.steps.any(func(s): return s.get("fx", "") == "build" and s.bid == b.id): hands += 1
	return "%d%% built. %s" % [int(100.0 * b.work / D.BUILDINGS[b.type].work), "Nobody is working on it. Order someone, or train a builder." if hands == 0 else ("%d at work." % hands)]

# ------------------------------------------------------------------ save

func to_dict() -> Dictionary:
	var d := {"version": SAVE_VERSION}
	for k in ["time", "coin", "price", "nodes", "graves", "log_", "next_id", "flags", "shelter", "bell_calls", "raid", "raid_known", "weather", "result", "result_why", "free_play", "stats", "wear", "explored", "slow_t"]:
		var x = get(k)
		d[k] = x.duplicate(true) if x is Dictionary or x is Array else (x.duplicate() if x is PackedFloat32Array or x is PackedByteArray else x)
	d["rng_seed"] = rng.seed
	d["rng_state"] = rng.state
	for k in ["villagers", "households", "buildings", "creatures"]:
		d[k] = get(k).map(func(o): return Ent.pack(o))
	return d

static func from_dict(d: Dictionary) -> Sim:
	if d.get("version", 0) != SAVE_VERSION: return null
	var s := Sim.new()
	s._gen_terrain()
	for k in d:
		if k in ["version", "rng_seed", "rng_state", "villagers", "households", "buildings", "creatures"]: continue
		var x = d[k]
		s.set(k, x.duplicate(true) if x is Dictionary or x is Array else (x.duplicate() if x is PackedFloat32Array or x is PackedByteArray else x))
	s.rng.seed = d.rng_seed
	s.rng.state = d.rng_state
	s.villagers = d.villagers.map(func(o): return Ent.unpack(Ent.Villager.new(), o))
	s.households = d.households.map(func(o): return Ent.unpack(Ent.Household.new(), o))
	s.buildings = d.buildings.map(func(o): return Ent.unpack(Ent.Building.new(), o))
	s.creatures = d.creatures.map(func(o): return Ent.unpack(Ent.Creature.new(), o))
	s.rebuild_grids()
	return s

func save(path: String) -> bool:
	var tmp := path + ".tmp"
	var f := FileAccess.open(tmp, FileAccess.WRITE)
	if f == null: return false
	f.store_var(to_dict())
	f.close()
	return DirAccess.rename_absolute(ProjectSettings.globalize_path(tmp), ProjectSettings.globalize_path(path)) == OK

static func load_from(path: String) -> Sim:
	if not FileAccess.file_exists(path): return null
	var f := FileAccess.open(path, FileAccess.READ)
	if f == null: return null
	var d = f.get_var()
	return from_dict(d) if d is Dictionary else null
