class_name Folly
## The great big thing that nobody needs. One to a village. Each storey is paid for and then built by hand, in the style of whatever year it is,
## so it ends up as a pile of history. Site.tiers is the pile, Site.sow says somebody is building the top one, Site.top is who stands on it
const COST := [300, 800, 1800, 3500, 6000, 9000]
const MESH := {-2: "follyc", -1: "follye", 0: "follyt", 1: "follyb", 2: "follys", 3: "follyg", 4: "follyz"}
const TOPS := {"cow": "Maureen", "king": "The King", "hen": "A Hen"}
const TOPPED := {"cow": "Maureen is on top of the Folly, in gold. She has seen it. She would like it to be bigger.", "king": "The King is on top of the Folly, in gold, with his arms out. He says that is how he stands.", "hen": "There is an enormous golden hen on top of the Folly. Nobody asked for it. Everybody loves it."}
const UP := ["The first storey of the Folly is up. People keep asking what it is for. You keep changing the subject.",
	"A second storey. It does not match the first one. That is called style.",
	"Three storeys. It leans a little. So does the builder.",
	"Four storeys. You can see the next village from the top. It is not worth it.",
	"Five storeys. A pigeon has moved in and is charging the other pigeons.",
	"The Folly is as high as anybody dares. It wants something on the top."]
const PILE := ["some rocks", "a bit of a temple", "half an inn", "somebody's town house", "a railway station", "an office", "a space station"]

static func cost(s: Site) -> int: return COST[mini(s.tiers.size(), COST.size() - 1)]
static func wood(s: Site) -> int: return 10 + 5 * s.tiers.size()
static func stone(s: Site) -> int: return 15 + 10 * s.tiers.size()
static func full(s: Site) -> bool: return s.tiers.size() >= COST.size()
static func scale(i: int) -> float: return 1.0 - 0.085 * i
static func high(n: int) -> float: return range(n).reduce(func(y, i): return y + 1.2 * scale(i), 0.46)
## It leans one way and then the other, and it gets worse
static func lean(id: int, i: int) -> Vector3: return Vector3(sin(id * 1.7 + i * 2.1), 0, cos(id * 2.3 + i * 2.6)) * 0.012 * i
static func twist(id: int, i: int) -> float: return 0.0 if i == 0 else sin(id * 3.1 + i * 1.9) * 0.14

static func short(s: Sim, b: Site) -> String:
	if b.sow: return "They are still building the last one"
	if full(b): return "It cannot go any higher"
	if s.gold < cost(b): return "That costs %d gold" % cost(b)
	if s.wood < wood(b): return "That needs %d wood" % wood(b)
	if s.stone < stone(b): return "That needs %d stone" % stone(b)
	return ""
static func add(s: Sim, b: Site) -> String:
	var no := short(s, b)
	if no != "": return no
	s.gold -= cost(b); s.wood -= wood(b); s.stone -= stone(b)
	b.tiers.append(s.era); b.sow = true; b.hp = 20.0; s.ev("coin"); return ""
## A storey takes longer the higher it is
static func pace(b: Site) -> float: return 9.0 / (1.0 + 0.25 * b.tiers.size())
static func built(s: Sim, b: Site) -> void:
	b.sow = false; var n: int = b.tiers.size()
	s.note(UP[clampi(n - 1, 0, 5)], "good", b.mid()); s.ev("rebuilt", {"id": b.id, "at": b.mid()}); s.ev("bells", {"at": b.mid()})
	for u in s.folk(): u.mood = minf(100, u.mood + 8)
static func crown(s: Sim, b: Site, k: String) -> void:
	if not full(b) or b.sow or not TOPS.has(k): return
	var first := b.top == ""; b.top = k; s.note(TOPPED[k], "good", b.mid()); s.ev("rebuilt", {"id": b.id, "at": b.mid()})
	if not first: return
	b.burn = 0.0; b.raw = 20.0      # fireworks, for this long
	for u in s.folk(): u.mood = 100.0
static func tick(s: Sim, dt: float) -> void:
	for b in s.of("folly"):
		if b.raw <= 0: continue
		b.raw -= dt
		if s.dice.randf() < dt * 1.6: s.ev("rocket", {"at": b.mid() + Vector2.from_angle(s.dice.randf() * TAU) * s.dice.randf_range(1.5, 5.0), "from": b.mid() + Vector2(0, 2.2), "c": s.dice.randi() % 7})
## Everybody is a bit proud of it
static func pride(s: Sim) -> float: return s.of("folly").reduce(func(n, b): return n + b.tiers.size() - int(b.sow) + (4 if b.top != "" else 0), 0.0)
static func about(b: Site) -> String:
	if b.sow: return "Storey %d is going up. %d%% done." % [b.tiers.size(), int(100.0 * b.hp / D.B.folly.hp)]
	if b.top != "": return "Six storeys, and %s on the top. People come out just to shake their heads at it." % {"cow": "Maureen", "king": "the King", "hen": "a hen"}[b.top]
	if full(b): return "Six storeys. Now, who goes on the top?"
	if b.tiers.is_empty(): return "A very good base. It wants something on it. Each storey is built in the style of the day."
	var what: Array = []; for e in b.tiers: if what.is_empty() or what.back() != PILE[e + 2]: what.append(PILE[e + 2])
	return ("So far: " + ", then ".join(what) + ". The next one needs %d wood and %d stone.") % [wood(b), stone(b)]
