class_name Bodies
## Nobody walks through anybody. Everyone out of doors is a sausage: how fat, how far it goes in front of the middle, how far behind.
## Walkers slide round whatever is in the way, always keeping to the side they first chose; those standing too close shuffle apart.
const SHAPE := {"folk": [0.17, 0.0, 0.0], "guest": [0.17, 0.0, 0.0], "doctor": [0.17, 0.0, 0.0], "vicar": [0.17, 0.0, 0.0], "witch": [0.17, 0.0, 0.0], "zombie": [0.18, 0.0, 0.0],
	"horse": [0.25, 0.58, 0.45], "cow": [0.28, 0.46, 0.36], "pig": [0.19, 0.20, 0.18], "sheep": [0.20, 0.20, 0.18], "dog": [0.11, 0.20, 0.16], "cat": [0.07, 0.12, 0.10], "wolf": [0.15, 0.30, 0.25],
	"giant": [0.55, 0.0, 0.0], "nest": [0.85, 0.0, 0.0], "crypt": [1.15, 0.0, 0.0], "undertaker": [0.36, 1.75, 0.55]}      # wasps fly over
const WEIGHT := {"folk": 1.0, "cat": 0.4, "dog": 0.6, "pig": 1.5, "sheep": 1.5, "wolf": 1.5, "cow": 4.0, "horse": 4.0, "giant": 50.0, "nest": 1e6, "crypt": 1e6, "undertaker": 30.0}
const OFF := true               # people were getting caught on corners and dying of thirst. Off until that is cured
var s: Sim
var cells := {}                  # tile: everybody any part of whom is in it
var side := {}                   # who: [round whom, which way, until when]
var jam := {}                    # who: seconds without getting anywhere
var ghosts := 0                  # how often somebody had to be let through after all

static func shape(u: U) -> Array:
	var q: Array = SHAPE[u.kind]; var k := 1.0
	if u.kind == "folk": k = 1.0 if u.age >= D.ADULT else 0.7
	elif u.calf > 0 and not u.kind in D.BEASTS: k = 0.6
	return q if k == 1.0 else [q[0] * k, q[1] * k, q[2] * k]
static func solid(u: U) -> bool: return u.alive and u.inside < 0 and SHAPE.has(u.kind)
## The point of its middle line that is nearest to p
static func near(o: U, q: Array, p: Vector2) -> Vector2:
	if q[1] == 0.0: return o.pos
	return o.pos + o.face * clampf((p - o.pos).dot(o.face), -q[2], q[1])
static func gap(o: U, p: Vector2, r: float) -> float: var q := shape(o); return p.distance_to(near(o, q, p)) - q[0] - r

func fill() -> void:
	cells.clear()
	for u in s.units:
		if not solid(u): continue
		var q := shape(u); var r: float = q[0] + 0.32; var a: Vector2 = u.pos + u.face * q[1]; var b: Vector2 = u.pos - u.face * q[2]
		for y in range(floori(minf(a.y, b.y) - r), floori(maxf(a.y, b.y) + r) + 1):
			for x in range(floori(minf(a.x, b.x) - r), floori(maxf(a.x, b.x) + r) + 1):
				var t := Vector2i(x, y)
				if cells.has(t): cells[t].append(u)
				else: cells[t] = [u]
func fits(from: Vector2, p: Vector2) -> bool:
	var a := Vector2i(from); var b := Vector2i(p)
	return a == b or s.open(b) and not (s._a.fenced and s._a.through(a, b)) and (a.x == b.x or a.y == b.y or s.open(Vector2i(a.x, b.y)) and s.open(Vector2i(b.x, a.y)))
## Nobody is shoved through a gate, and what lives behind a fence does not squeeze out past the others
func gate(u: U, from: Vector2, p: Vector2, shoved: bool) -> bool:
	var a := Vector2i(from); var b := Vector2i(p); if a == b or not s._a.fenced: return false
	var w: int = s._a.region.size.x; var i: int = s._a.pen[a.y * w + a.x]; var j: int = s._a.pen[b.y * w + b.x]
	if shoved and (i != j or s._a.gates.has(a) or s._a.gates.has(b) or a in s._a.gates.values()): return true
	return i != j and i > 0 and i == u.home and u.lure < 0 and u.kind != "folk"
## Whoever that step would bump into, the worst first
func hit(u: U, from: Vector2, p: Vector2, r: float) -> U:
	var worst: U = null; var deep := -0.004
	var haste: bool = u.kind == "folk" and u.task.get("k", "") in ["fight", "flee", "hide"] or u.kind == "folk" and minf(u.food, u.water) < 12.0      # no queueing when there is a wolf, or for the starving
	for o in cells.get(Vector2i(p), []):
		if o == u or not o.alive or o.inside >= 0: continue
		if haste and not o.kind in D.BEASTS: continue
		if u.kind == "undertaker" and WEIGHT.get(o.kind, 1.0) < 1e5 or u.kind == "giant" and WEIGHT.get(o.kind, 1.0) < 3.0: continue      # these get out of its way
		var g := gap(o, p, r)
		if g < deep and g < gap(o, from, r) - 0.0005: deep = g; worst = o
	return worst
## The step from there to there, with somebody perhaps in the way. True if whoever it is stands where it was going
func step(u: U, from: Vector2, dt: float) -> bool:
	if OFF: return false
	if not solid(u): return false
	var want := u.pos - from; var n := want.length(); if n < 0.0001: return false
	if s.star.get("state", "") == "dog" and Maureen.is_her(s, u): return false      # nothing stops Maureen
	if not fits(from, u.pos):      # having stepped aside, it would clip a corner: back to the middle of the tile first, and from there as planned
		var mid := Vector2(Vector2i(from)) + Vector2(0.5, 0.5); var far := from.distance_to(mid)
		if far > 0.03: u.pos = from.move_toward(mid, maxf(n, 0.02)); return false
		if u.path.size() and (Vector2i(u.path[0]) - Vector2i(from)).length_squared() > 2: u.pos = from; u.goal = Vector2i(-1, -1); return false
	var me := shape(u); var r: float = me[0] + me[1] * 0.45 if u.kind != "undertaker" else me[0]; var j: float = jam.get(u.id, 0.0)
	if j > 5.0: jam[u.id] = j + dt if j < 6.2 else 0.0; return false
	var o := hit(u, from, u.pos, r)
	if o == null:
		if j > 0.0: jam[u.id] = maxf(0.0, j - dt * 0.5)
		return false
	var end: Vector2 = Vector2(u.goal) + Vector2(0.5, 0.5); var q := shape(o)
	if u.path.size() <= 1 and gap(o, end, r) < 0.1 and from.distance_to(end) < r + q[0] + maxf(q[1], q[2]) + 0.45: u.pos = from; return true
	var dir := want / n; var c := near(o, q, from); var out := (from - c).normalized() if from.distance_to(c) > 0.001 else dir.orthogonal(); var keep: Array = side.get(u.id, [])
	var left := out.orthogonal(); var way: float
	if keep.size() and keep[2] > s.time and (keep[0] == o.id or keep[1] != 0.0 and keep[2] - 1.2 > s.time): way = keep[1]
	else: way = signf(left.dot(dir)) if absf(left.dot(dir)) > 0.3 else 1.0
	for try in 2:
		var to := from + left * way * n; c = near(o, q, to); var d := to - c; to = c + d.normalized() * maxf(d.length(), q[0] + r + 0.003)
		if to.distance_to(from) > n * 1.6: to = from + (to - from).limit_length(n * 1.6)
		if fits(from, to) and not gate(u, from, to, false) and hit(u, from, to, r) == null:
			u.pos = to; u.face = (to - from).normalized() if to.distance_to(from) > 0.001 else u.face; side[u.id] = [o.id, way, s.time + 1.6]
			jam[u.id] = j + dt * 0.35; if j < 2.5 and j + dt * 0.35 >= 2.5: u.goal = Vector2i(-1, -1)      # think again from here
			return false
		way = -way
	u.pos = from; j += dt; jam[u.id] = j
	if j > 0.7 and u.path.size() <= 2 and from.distance_to(end) < 1.0 and fits(from, end): return true      # as near as anybody is going to get
	if j > 0.7 and j - dt <= 0.7 or j > 2.5 and j - dt <= 2.5: u.goal = Vector2i(-1, -1); side.erase(u.id)
	if j > 5.0: ghosts += 1
	return false
## Two that are standing in each other move off a little, the lighter one more
func part(dt: float) -> void:
	for u in s.units:
		if not solid(u) or u.anim == "walk" or WEIGHT.get(u.kind, 1.0) > 1e5 or u.task.has("here") or jam.get(u.id, 0.0) > 5.0: continue
		var all: Array = cells.get(Vector2i(u.pos), []); if all.size() < 2: continue
		var q := shape(u); var mine: float = WEIGHT.get(u.kind, 1.0); var push := Vector2.ZERO
		for o in all:
			if o == u or not solid(o): continue
			var a := near(o, shape(o), u.pos); var b := near(u, q, a); a = near(o, shape(o), b); var d := b - a; var l := d.length(); var deep: float = shape(o)[0] + q[0] - l
			if deep < 0.015: continue
			var his: float = WEIGHT.get(o.kind, 1.0)
			push += (d / l if l > 0.001 else Vector2.from_angle(u.id * 2.4)) * deep * his / (his + mine)
		if push == Vector2.ZERO: continue
		var to: Vector2 = u.pos + push.limit_length(dt * 1.6)
		if fits(u.pos, to) and not gate(u, u.pos, to, true): u.pos = to
