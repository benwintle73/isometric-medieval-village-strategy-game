class_name Mirror
extends Sim
## Your village as it looks from your chair. The real one is on the server: this one never decides anything, it only asks.
## It is a Sim, so that the picture, the buttons and the lettering do not need to know the difference.
var send: Callable               # takes a Dictionary and an optional Callable for the answer
var state := {}                  # who everybody is, and what they are up to. See Wire.public
var clock_g := 0.0
var last_n := 0
var gap := 0.25                  # how long between one word from the server and the next, evened out
var since := 0.0
var from_ := {}
var to_ := {}
var after_ := {}                 # what they will be doing once they have finished walking there
var lost := false                # missed something, so ask for the lot
var land_n := 0

func begin(d: Dictionary) -> void:
	D.S = d.size; land = d.land; terrain = d.ground; fog = d.fog; start = d.start; den = start; far = start; units = []; sites = []; others = []; abroad = []; _byid.clear(); _sid.clear(); _over.clear(); from_.clear(); to_.clear(); after_.clear(); next = 1
	settle_in(d.homes, d.slot); Realm.common(self, d.holes); _where_n = Vector2i(-1, -1); _looked.clear(); _grid(); fog_dirty = true; land_n += 1
func take(d: Dictionary) -> bool:
	if d.has("hi"): begin(d.hi); last_n = 0
	if d.get("n", 0) != last_n + 1: lost = true; return false
	last_n = d.n; lost = false; gap = clampf(lerpf(gap, since, 0.15), 0.1, 0.6) if since > 0.03 else gap; since = 0.0
	for id in to_.keys():      # everybody carries on from where they are seen to be. Whoever has arrived is left alone, or they would take their last step again and again
		var u: U = _byid.get(id)
		if u == null or u.pos == to_[id]: to_.erase(id); from_.erase(id)
		else: from_[id] = u.pos
	time = d.t if absf(time - d.t) > 0.8 else lerpf(time, d.t, 0.3); clock_g = d.g
	for q in d.get("tf", []): terrain[q[0].y * D.S + q[0].x] = q[1]; if ours(q[0]): _a.set_point_solid(q[0], q[1] in [WATER, ROCK, TREE, DITCH] or at(q[0]) != null and not at(q[0]).type in D.FLAT)
	_take(d, "u", "ud", Wire.UF, units, _byid, U); _take(d, "o", "od", Wire.UO, others, _byid, U)
	_take(d, "s", "sd", Wire.SF, sites, _sid, Site); _take(d, "a", "ad", Wire.SO, abroad, _sid, Site)
	for k in d.get("m", {}): set(k, d.m[k])
	for k in d.get("l", {}): set(k, d.l[k])
	for k in d.get("p", {}): state[k] = d.p[k]
	for e in d.get("e", []): events.append(e)
	for q in d.get("tf", []): ev("turf", {"t": q[0], "g": q[1]})
	return true
func _take(d: Dictionary, k: String, kd: String, keys: Array, l: Array, by: Dictionary, kind) -> void:
	var folk_: bool = kind == U; var mine: bool = k in ["u", "s"]; var moved := false
	for id in d.get(kd, []):
		var o = by.get(id); if o == null: continue
		if folk_: o.alive = false; from_.erase(id); to_.erase(id); after_.erase(id)
		elif mine: _block(o, false); moved = true
		else: for y in o.h: for x in o.w: if _over.get(o.tile + Vector2i(x, y)) == o: _over.erase(o.tile + Vector2i(x, y))
		l.erase(o); by.erase(id)
	for row in d.get(k, []):
		var o = by.get(row[0]); var fresh := false
		if o == null: o = kind.new(); o.id = row[0]; by[o.id] = o; l.append(o); fresh = true
		elif not mine and o in (units if folk_ else sites) or mine and o in (others if folk_ else abroad): (units if folk_ else sites).erase(o); (others if folk_ else abroad).erase(o); l.append(o)
		var n := 2; var was_tile: Vector2i = Vector2i(-1, -1) if folk_ else o.tile
		for i in keys.size():
			if not row[1] & (1 << i): continue
			var v = row[n]; n += 1
			match keys[i]:
				"pos":
					if fresh or o.pos.distance_to(v) > 4.0: o.pos = v; from_[o.id] = v
					else: from_[o.id] = o.pos
					to_[o.id] = v
				"anim":
					after_.erase(o.id)
					if v != "walk" and o.anim == "walk" and to_.has(o.id) and o.pos.distance_to(to_[o.id]) > 0.06: after_[o.id] = v      # nobody slides the last bit standing up
					else: o.anim = v
				"face": o.face = Vector2.from_angle(v / 10.0)
				"hit": o.hit = 0.25 if v else 0.0
				_: o.set(keys[i], v)
		if not folk_ and (fresh or was_tile != o.tile or row[1] & 1):
			if mine: if not fresh: _where_n = Vector2i(-1, -1)
			if mine: _block(o, true); moved = true
			else: for y in o.h: for x in o.w: _over[o.tile + Vector2i(x, y)] = o
	if moved: _where_n = Vector2i(-1, -1); next += 1; _tally = {"b": {}, "u": {}}
	if folk_ and mine: _kin_n = Vector2i(-1, -1)
## Nothing happens here but the clock and the walking about
func step(dt: float) -> void:
	time += dt * Realm.PACE; since += dt; var k := clampf(since / maxf(gap * 1.1, 0.05), 0.0, 1.0)
	for id in to_:
		var u: U = _byid.get(id); if u == null: continue
		var a: Vector2 = from_[id]; var b: Vector2 = to_[id]; u.pos = a.lerp(b, k) if k < 1.0 else b
		if k >= 1.0 and after_.has(id): u.anim = after_[id]; after_.erase(id)
	for l in [units, others]: for u in l: if u.hit > 0.0: u.hit = maxf(0.0, u.hit - dt)
	_slow += dt; if _slow > 0.5: _slow = 0.0; _explore()
func ask(d: Dictionary, then := Callable()) -> void: if send.is_valid(): send.call(d, then)
func _ask(d: Dictionary) -> void: ask(d, func(a: Dictionary): if a.has("err"): ev("nope", {"text": a.err}))
func who(i: int) -> Dictionary: return state.who[i] if state.has("who") and i >= 0 and i < state.who.size() else {}
func place_name(i: int) -> String: return who(i).get("place", "the bandits")

# ------------------------------------------------------------------ all the things a player can do, turned into questions

func place(type: String, t: Vector2i, turn := 0) -> String:
	var e := can_place(type, t, false, false, turn); if e == "": _ask({"c": "place", "k": type, "t": t, "turn": turn}); ev("placed", {"id": -1, "at": Vector2(t)})
	return e
func plan(type: String, t: Vector2i, turn := 0) -> void: _ask({"c": "plan", "k": type, "t": t, "turn": turn})
func mark(t: Vector2i, on := true) -> void: super(t, on); _ask({"c": "mark", "t": t, "on": on})
func mark_near(_p: Vector2, kind: String, n: int) -> int: _ask({"c": "near", "k": kind, "n": n}); return 1
func turn_site(s: Site) -> String: _ask({"c": "turn", "s": s.id}); return ""
func sell(id: int) -> void: _ask({"c": "sell", "s": id})
func set_sow(id: int) -> void: _ask({"c": "sow", "s": id})
func train(id: int, uid := -1) -> String: _ask({"c": "train", "s": id, "u": uid}); return ""
func dismiss(id: int) -> void: _ask({"c": "dismiss", "u": id})
func cast(id: int, spell: String, p: Vector2) -> String: _ask({"c": "cast", "u": id, "k": spell, "p": p}); return ""
func rally(id: int) -> int: _ask({"c": "rally", "u": id}); return 1 if army().any(func(u): return not u.away) else 0
## What they will do is worked out here as well, so that whoever was told can say so at once
func order(ids: Array, p: Vector2, target := -1, sid := -1, item := -1) -> Dictionary:
	var o := unit(target); if o and o.team >= 0 and o.kind != "raider": return {"err": "They are not yours to bother"}
	_ask({"c": "order", "ids": ids, "p": p, "u": target, "s": sid, "i": item}); var m := meaning(unit(ids[0]), p, target, sid, item) if ids.size() and unit(ids[0]) else {}
	return m
func save() -> Dictionary: return {}
