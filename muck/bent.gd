class_name Bent
## What each of them is like. One thing, sometimes two, for life. It shows in what they do, and it is written on their card
const ALL := {
	"herder": ["Good with animals", "Milks, clips and feeds twice as fast, and Maureen wants fewer eggs."],
	"quick": ["Quick hands", "Builds and chops half as fast again."],
	"green": ["Green fingers", "Sows and harvests in half the time."],
	"lazy": ["Bone idle", "Stops for a sit down. Give them an order and they get up."],
	"brave": ["Afraid of nothing", "Goes for wolves with bare hands. The wolves do not expect it."],
	"wary": ["Wary of magic", "Will not train as a wizard, and sulks while there is a spell about."],
	"gossip": ["Never stops talking", "Cheers up everybody in earshot. It is a small village."],
	"iron": ["Iron stomach", "Never ill. Eats for two."]}
static func of(u: U) -> String:
	if u.kind != "folk": return ""
	if u.bent == "":
		var k := ALL.keys(); var h: int = absi(hash("%s/%d" % [u.name, u.id])); u.bent = k[h % k.size()]; var b: String = k[(h / 11) % k.size()]
		if (h / 131) % 100 < 35 and b != u.bent: u.bent += "," + b
	return u.bent
static func has(u: U, k: String) -> bool: return u.kind == "folk" and k in of(u)
static func names(u: U) -> Array: return Array(of(u).split(",")).map(func(k): return ALL[k][0])
static func words(u: U) -> String:
	var a := Array(of(u).split(",")).map(func(k): return "%s. %s" % ALL[k]); return "\n".join(a)
const AT := {"milk": "herder", "shear": "herder", "bacon": "herder", "feed": "herder", "eggs": "herder", "build": "quick", "chop": "quick", "sow": "green", "reap": "green"}
## How fast they get on with it. The gym helps with anything heavy
static func pace(u: U, job: String) -> float:
	var x := 1.0; var k: String = AT.get(job, "")
	if k != "" and has(u, k): x = 1.5 if k == "quick" else 2.0
	if job in ["chop", "dig", "build"]: x *= 1.0 + u.fit * 0.005
	return x
## Things they do because of who they are. True if that is all they are doing
static func be(s: Sim, u: U, dt: float) -> bool:
	if u.task.get("k", "") == "sit":
		if u.order or s._near_beast(u.pos, 4.0): s._task(u, {}); return false
		u.task.n -= dt; u.anim = "idle"; u.doing = "Having a sit down. An order would shift them"
		if u.task.n <= 0: s._task(u, {})
		return true
	if has(u, "lazy") and u.grown() and u.job == "" and not u.order and not s.night() and u.inside < 0 and u.task.get("k", "") in AT and s.dice.randf() < dt / 45.0: s._task(u, {"k": "sit", "n": 9.0}); s.ev("float", {"at": u.pos, "text": "Phew"}); return true
	if has(u, "gossip") and u.inside < 0 and u.age >= 7 and s.dice.randf() < dt / 9.0:
		for v in s.units: if v.kind == "folk" and v != u and v.pos.distance_squared_to(u.pos) < 9.0: v.mood = minf(100, v.mood + 4)
	return false
## Magic about, or a witch over the road
static func sulk(s: Sim, u: U) -> float:
	if not has(u, "wary"): return 0.0
	return (-14.0 if s.hex.size() else 0.0) + (-10.0 if u.home >= 0 and s.site(u.home) and s.sites.any(func(c): return c.type == "cot" and c.done and c.mid().distance_to(s.site(u.home).mid()) < 9) else 0.0)
