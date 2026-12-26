class_name Playground
## Where the children go when nobody has found them a job. Two swings, a seesaw and a slide.
## In the sim a child at play stands by the gate; where they are DRAWN is worked out here, from the same numbers tools/art/play.py is built with
const BEAM := 1.34
const BACK := -0.86                       # how far back the swings hang
const SWING := [-0.98, -0.26]
const ROPE := 0.98
const PIVOT := Vector3(-0.62, 0.30, 0.86)
const ARM := 0.62                         # from the middle of the seesaw to where you sit
const TOP := Vector3(1.0, 0.80, -0.82)
const FOOT := Vector3(1.0, 0.10, 0.84)
const ROUND := [Vector3(1.0, 0.0, 1.12), Vector3(0.36, 0.0, 0.95), Vector3(0.36, 0.0, -1.38), Vector3(1.0, 0.0, -1.38)]      # the way back to the ladder
const PLACES := 5                         # swing, swing, seesaw, seesaw, slide
const LAP := 7.5                          # once up the ladder, down, and round again
const STAY := 18.0

static func may(s: Sim, u: U) -> bool: return not u.grown() and u.job == "" and u.ill == "" and s.time > u.out and not s.night() and not s.lean() and not raining(s)
static func raining(s: Sim) -> bool: return River.rain(s) > 0.12
## It has started to rain: every child runs for home, laughing, and stops there until it is over
static func shelter(s: Sim, u: U) -> bool:
	if u.grown() or not raining(s): return false
	var h := s.site(u.home) if u.home >= 0 else null
	if h == null or not h.done: h = s.site(s._any_roof(u))
	if h == null: return false
	if u.task.get("k", "") == "play": s.ev("giggle", {"id": u.id, "at": u.pos, "girl": u.girl})
	s._task(u, {"k": "shelter", "b": h.id, "n": 0.0}); return true
static func indoors(s: Sim, u: U, h: Site, dt: float) -> void:
	var t := u.task; t["n"] = t.get("n", 0.0) + dt; u.doing = "Indoors until it stops raining" if u.inside >= 0 else "Running in out of the rain"
	if h == null or not raining(s) or s.night() or u.inside < 0 and t.n > 25.0: s._task(u, {}); return
	if u.inside < 0 and s._beside_run(u, h, dt): u.inside = h.id
## Is there anywhere to play, and has it got room?
static func go(s: Sim, u: U) -> bool:
	if not may(s, u): return false
	var near := s.sites.filter(func(b): return b.type == "playground" and b.done and b.mid().distance_to(u.pos) < 26.0 and s._claims("play", "b", b.id, u) < PLACES and s.shut.get(b.tile, 0.0) < s.time)
	if near.is_empty(): return false
	near.sort_custom(func(a, b): return a.mid().distance_squared_to(u.pos) < b.mid().distance_squared_to(u.pos))
	s._task(u, {"k": "play", "b": near[0].id, "n": 0.0}); return true
static func at(s: Sim, b: Site) -> Array: return s.folk().filter(func(v): return v.task.get("k", "") == "play" and v.task.get("b", -1) == b.id)
static func work(s: Sim, u: U, b: Site, dt: float) -> void:
	var t := u.task; t["n"] = t.get("n", 0.0) + dt; u.doing = "Off to play"
	if b == null or s.night() or t.n > 70.0 or u.grown(): s._task(u, {}); return
	if not t.has("on"):
		if t.n > 40.0: s.shut[b.tile] = s.time + 40.0; s._task(u, {}); return
		if not s._walk(u, b.door() if s.open(b.door()) else Vector2i(s._free_near(b.mid())), dt, 1.35): return
		var took: Array = at(s, b).filter(func(v): return v.task.has("on")).map(func(v): return v.task.slot)
		var free_ := range(PLACES).filter(func(i): return not i in took)
		if free_.is_empty(): s._task(u, {}); u.out = s.time + 8.0; return
		var lone: Array = free_.filter(func(i): return i in [2, 3] and (5 - i) in took)      # somebody is sitting on the low end, waiting
		t["slot"] = lone[0] if lone.size() else free_[s.dice.randi() % free_.size()]; t["on"] = s.time; t["off"] = s.time + STAY + s.dice.randf_range(0.0, 8.0); t["said"] = s.time + s.dice.randf_range(1.5, 5.0); t["ha"] = s.time + s.dice.randf_range(0.8, 3.0)
	u.anim = "ride"; u.path = []
	var mate: bool = t.slot in [2, 3] and at(s, b).any(func(v): return v.task.get("slot", -1) == 5 - t.slot)
	u.doing = ["On the swings", "On the swings", "On the seesaw" if mate else "On the seesaw. It needs two", "On the seesaw" if mate else "On the seesaw. It needs two", "On the slide"][t.slot]
	u.mood = minf(100.0, u.mood + dt * 1.3)
	if s.time > t.said: t.said = s.time + s.dice.randf_range(7.0, 12.0); s.say(u, "play" if s.dice.randf() < 0.45 or t.slot in [2, 3] and not mate else ["swing", "swing", "seesaw", "seesaw", "slide"][t.slot])
	if s.time > t.ha: t.ha = s.time + s.dice.randf_range(3.0, 7.0); s.ev("giggle", {"id": u.id, "at": b.mid(), "girl": u.girl})
	if s.time >= t.off:
		u.out = s.time + s.dice.randf_range(35.0, 60.0); s.count("played", 1)
		for p in [s.unit(u.mum), s.unit(u.dad)]: if p and p.alive: p.mood = minf(100.0, p.mood + 7.0)      # ten minutes' peace
		s._task(u, {})
static func about(s: Sim, b: Site) -> String:
	var on := at(s, b).filter(func(v): return v.task.has("on")).map(func(v): return v.name)
	if on.is_empty(): return "Nobody on it. " + ("They are all in bed." if s.night() else "They have all run in out of the rain." if raining(s) else "There are no children yet. You know what to do." if not s.folk().any(func(u): return not u.grown()) else "Give it a minute.")
	return "%s %s playing. Their parents are having a sit down." % [on[0] if on.size() == 1 else ", ".join(on.slice(0, -1)) + " and " + on[-1], "is" if on.size() == 1 else "are"]

# ------------------------------------------------------------------ what it looks like

## What moves, hung on the building
static func fit(b: Site, node: Node3D) -> Dictionary:
	var m := Long.model(b.type, b.style); var out := {"swing": [], "amp": [0.0, 0.0], "tip": 0.24, "t": 0.0}
	for i in 2: var g := MeshInstance3D.new(); g.mesh = Models.get_("h" + m); g.position = Vector3(SWING[i], BEAM, BACK); node.add_child(g); out.swing.append(g)
	var p := MeshInstance3D.new(); p.mesh = Models.get_("p" + m); p.position = PIVOT; node.add_child(p); out["plank"] = p; return out
static func _angle(g: Dictionary, i: int) -> float: return sin(g.t * 3.1 + i * 1.9) * g.amp[i]
static func sway(g: Dictionary, on: Dictionary, now: float, dt: float) -> void:
	g.t += dt
	for i in 2:
		g.amp[i] = move_toward(g.amp[i], 0.62 if on.has(i) and now > on[i].on + 0.5 and now < on[i].off - 2.2 else 0.025, dt * (0.17 if on.has(i) and now < on[i].off - 2.2 else 0.28)); g.swing[i].rotation.x = _angle(g, i)
	var two: bool = on.has(2) and on.has(3); var to: float = sin(g.t * 2.7) * 0.25 if two else (0.25 if on.has(2) else (-0.25 if on.has(3) else signf(g.tip) * 0.25))
	g.tip = lerpf(g.tip, to, 1.0 - exp(-dt * (9.0 if two else 3.0))); g.plank.rotation.z = g.tip
## Where a child is, from the middle of the playground: [where the seat is, which way they face, how far they lean, what they are doing]
static func seat(g: Dictionary, t: Dictionary, now: float) -> Array:
	match int(t.slot):
		0, 1: var a := _angle(g, t.slot); return [Vector3(SWING[t.slot], BEAM - ROPE * cos(a), BACK - ROPE * sin(a)), 0.0, a, "swing", clampf(cos(g.t * 3.1 + t.slot * 1.9) * g.amp[t.slot] * 1.6, -1.0, 1.0)]
		2, 3: var o := -1.0 if t.slot == 2 else 1.0; return [PIVOT + Vector3(o * ARM * cos(g.tip), 0.04 + o * ARM * sin(g.tip), 0), -o * PI / 2, -o * g.tip * 0.0, "seesaw", clampf(o * g.tip * 4.0, -1.0, 1.0)]
	var k := fposmod(now - t.on - 0.5, LAP) / LAP      # the slide: up the ladder, sit, down, and round
	if k < 0.22: var q := k / 0.22; return [Vector3(TOP.x, TOP.y * q, lerpf(-1.32, -1.0, q)), 0.0, 0.0, "climb", q]
	if k < 0.34: return [TOP + Vector3(0, 0.02, lerpf(-0.16, 0.12, (k - 0.22) / 0.12)), 0.0, 0.0, "seesaw", 0.0]
	if k < 0.50:
		var q := pow((k - 0.34) / 0.16, 1.5); var z := lerpf(TOP.z + 0.18, FOOT.z, q); return [Vector3(TOP.x, FOOT.y + (TOP.y - FOOT.y) * pow(1.0 - q, 1.35) + 0.02, z), 0.0, 0.42 * sin(PI * minf(1.0, q * 1.1)) * -1.0, "whee", 0.0]
	if k < 0.56: return [ROUND[0], 0.0, 0.0, "cheer", 0.0]
	var far := (k - 0.56) / 0.44; var legs: Array = []; var all := 0.0
	for i in 3: var l: float = ROUND[i].distance_to(ROUND[i + 1]); legs.append(l); all += l
	var d := far * all
	for i in 3:
		if d <= legs[i] or i == 2: var v: Vector3 = ROUND[i + 1] - ROUND[i]; return [ROUND[i] + v * minf(1.0, d / legs[i]), atan2(v.x, v.z), 0.0, "walk", 0.0]
		d -= legs[i]
	return [ROUND[3], 0.0, 0.0, "walk", 0.0]
