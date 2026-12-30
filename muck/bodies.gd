class_name Bodies
## Nobody walks through anybody, as far as anyone can see. Everyone out of doors is a sausage: how fat, how far it goes in front of the middle, how far behind.
## Where people ARE is the sim's business and is never touched here: they always get where they are going. This only works out how far to the side
## each of them is DRAWN, so that they step round one another. It used to be done for real, and people got caught on corners and died of thirst.
const SHAPE := {"folk": [0.17, 0.0, 0.0], "guest": [0.17, 0.0, 0.0], "police": [0.17, 0.0, 0.0], "fireman": [0.34, 1.6, 0.9], "doctor": [0.17, 0.0, 0.0], "vicar": [0.17, 0.0, 0.0], "witch": [0.17, 0.0, 0.0], "robot": [0.16, 0.0, 0.0], "zombie": [0.18, 0.0, 0.0],
	"horse": [0.25, 0.58, 0.45], "cow": [0.28, 0.46, 0.36], "pig": [0.19, 0.20, 0.18], "sheep": [0.20, 0.20, 0.18], "dog": [0.11, 0.20, 0.16], "cat": [0.07, 0.12, 0.10], "wolf": [0.15, 0.30, 0.25],
	"giant": [0.55, 0.0, 0.0], "nest": [0.85, 0.0, 0.0], "raider": [0.18, 0.0, 0.0], "camp": [1.1, 0.0, 0.0], "crypt": [1.15, 0.0, 0.0], "undertaker": [0.36, 1.75, 0.55]}      # wasps fly over
const WEIGHT := {"folk": 1.0, "cat": 0.4, "dog": 0.6, "pig": 1.5, "sheep": 1.5, "wolf": 1.5, "cow": 4.0, "horse": 4.0, "giant": 50.0, "nest": 1e6, "camp": 1e6, "crypt": 1e6, "undertaker": 30.0}
const ROOM := 0.10               # they start to make way this far off
const FAR := [0.55, 0.95]        # how far from the truth somebody may be drawn: walking, standing
var s: Sim
var off := {}                    # who: how far to the side
var near_ := Vector2.ZERO        # only what is on the screen is worth the trouble
var reach := 1e9

static func shape(u: U) -> Array:
	var q: Array = SHAPE[u.kind]; var k := 1.0
	if u.kind == "folk": k = 1.0 if u.age >= D.ADULT else 0.7
	elif u.calf > 0 and not u.kind in D.BEASTS: k = 0.6
	return q if k == 1.0 else [q[0] * k, q[1] * k, q[2] * k]
static func solid(u: U) -> bool: return u.alive and u.inside < 0 and not u.anim in ["ride", "fly"] and SHAPE.has(u.kind)
func at(u: U) -> Vector2: return u.pos + off.get(u.id, Vector2.ZERO)
## The point of its middle line that is nearest to p
func near(o: U, q: Array, p: Vector2) -> Vector2:
	var c := at(o); return c if q[1] == 0.0 else c + o.face * clampf((p - c).dot(o.face), -q[2], q[1])
## Not into a wall, a tree, the river or through a fence
func clear(u: U, p: Vector2) -> bool:
	var a := Vector2i(u.pos); var b := Vector2i(p)
	return a == b or s.open(b) and not (s._a.fenced and s._a.through(a, b)) and (a.x == b.x or a.y == b.y or s.open(Vector2i(a.x, b.y)) and s.open(Vector2i(b.x, a.y)))
## Once a step, after the sim has moved them
func ease(dt: float) -> void:
	var here: Array = []; var cells := {}; var r2 := reach * reach
	for u in s.all_units():
		if not solid(u) or u.pos.distance_squared_to(near_) > r2: off.erase(u.id); continue
		here.append(u); var q := shape(u); var r: float = q[0] + 0.28 + ROOM; var c := at(u); var a: Vector2 = c + u.face * q[1]; var b: Vector2 = c - u.face * q[2]
		for y in range(floori(minf(a.y, b.y) - r), floori(maxf(a.y, b.y) + r) + 1):
			for x in range(floori(minf(a.x, b.x) - r), floori(maxf(a.x, b.x) + r) + 1):
				var t := Vector2i(x, y)
				if cells.has(t): cells[t].append(u)
				else: cells[t] = [u]
	var want := {}
	for u in here:
		var w: float = WEIGHT.get(u.kind, 1.0); if w > 1e5: continue
		var mine := at(u); var push := Vector2.ZERO; var q := shape(u); var walk: bool = u.anim == "walk"; var pressed := false
		for o in cells.get(Vector2i(mine), []):
			if o == u: continue
			var p := shape(o); var a := near(o, p, mine); var b := near(u, q, a); a = near(o, p, b); var d := b - a; var l := d.length(); var gap: float = l - q[0] - p[0]
			var moving: bool = walk or o.anim == "walk"
			if gap > (ROOM if moving else 0.02): continue
			pressed = true; var share: float = WEIGHT.get(o.kind, 1.0); share = share / (share + w); var n := d / l if l > 0.001 else Vector2.from_angle((u.id * 2.4) if u.id > o.id else (o.id * 2.4 + PI))
			if walk:      # sideways only: a walker is not pushed back along the way, it goes round. When it is dead ahead, by the right
				var side: Vector2 = u.face.orthogonal(); var k := n.dot(side)
				if absf(k) < 0.25: k = -1.0 if u.face.dot(o.face) < 0.0 or o.anim != "walk" else (1.0 if u.id > o.id else -1.0)
				n = side * signf(k)
			push += n * ((ROOM if moving else 0.02) - gap) * share
		var old: Vector2 = off.get(u.id, Vector2.ZERO); var to := old
		if u.anim in ["sleep", "lie", "sit"]: push = Vector2.ZERO; pressed = true      # whoever is on their feet goes round
		if push != Vector2.ZERO: to = old + push.limit_length(dt * 1.6)
		elif not pressed: to = old.move_toward(Vector2.ZERO, dt * (0.55 if walk else 0.12))
		to = to.limit_length(FAR[0] if walk else FAR[1])
		if not clear(u, u.pos + to): to = old * 0.7 if clear(u, u.pos + old * 0.7) else Vector2.ZERO
		want[u.id] = to
	off = want
