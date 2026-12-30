class_name Wire
extends RefCounted
## What one player gets told, and no more than that. It remembers what it has said, and only ever sends what is different.
## Nothing about a village that cannot be seen from here ever leaves the server, so there is nothing to be gained by looking.
const V := 1                     # both ends have to agree about all this
const UF := ["kind", "pos", "face", "hp", "anim", "hit", "foe", "home", "lure", "ready", "calf", "fit", "glam", "merry", "vow", "fine", "coat", "bunk", "bent", "ill", "name", "girl", "job", "age", "food", "water", "mood", "mate", "mum", "dad", "mana", "task", "order", "carry", "inside", "look", "doing", "away", "team"]
const UO := ["kind", "pos", "face", "hp", "anim", "hit", "calf", "fine", "coat", "name", "girl", "job", "age", "task", "carry", "look", "team"]      # and all anybody needs to know about a stranger
const SF := ["type", "tile", "w", "h", "done", "work", "hp", "stock", "raw", "crop", "sow", "wheat", "burn", "paid", "gift", "sort", "size", "purse", "tiers", "top", "begun", "turn", "fell", "down", "fire", "ajar", "team", "style"]
const SO := ["type", "tile", "w", "h", "done", "work", "hp", "crop", "sort", "size", "begun", "turn", "fell", "down", "fire", "team", "style"]
const FINE := {"hp": 1.0, "ready": 0.05, "calf": 2.0, "fit": 1.0, "glam": 5.0, "merry": 2.0, "age": 0.05, "food": 1.0, "water": 1.0, "mood": 1.0, "mana": 1.0, "work": 0.1, "raw": 0.25, "burn": 0.25, "purse": 1.0, "down": 0.05, "fire": 0.05, "ajar": 1.0}
const NUMS := ["gold", "wood", "stone", "price", "tax", "bless", "most", "earned", "born", "died", "ate", "made", "plenty", "famine", "dig_t", "boom_t", "wave"]
const LOTS := ["marks", "plans", "items", "graves", "digs", "saps", "beds", "turns", "laid", "larder", "fly", "kills", "wed", "feast", "doom", "clime", "hex", "got", "tally"]
var units := {}
var others := {}
var sites := {}
var abroad := {}
var nums := {}
var lots := {}
var open := {}                   # the public part
var turfs := 0
var seq := 0
var news: Array = []             # what has happened since last time
var fresh := true
var tick := 0

static func _val(o: Object, k: String):
	var x = o.get(k)
	if FINE.has(k): return snappedf(x, FINE[k])
	match k:
		"pos": return (x as Vector2).snapped(Vector2(0.03, 0.03))
		"face": return int(round((x as Vector2).angle() * 10.0))
		"hit": return x > 0.0
		"crop": return x.map(func(c): return snappedf(c, 0.1))
		"task":
			var d := {}; for q in x: if not x[q] is float and not x[q] is Array and not x[q] is Dictionary: d[q] = x[q]
			return d
	return x
## The bits of these that are not what they were
static func _rows(l: Array, keys: Array, was: Dictionary, team: Callable) -> Array:
	var out: Array = []; var live := {}
	for o in l:
		live[o.id] = true; var old: Array = was.get(o.id, []); var now: Array = []; var mask := 0; var send: Array = [o.id, 0]; var t: int = team.call(o)
		for i in keys.size():
			var v = t if keys[i] == "team" else _val(o, keys[i]); now.append(v)
			if old.is_empty() or typeof(v) != typeof(old[i]) or v != old[i]: mask |= 1 << i; send.append(v.duplicate() if v is Array or v is Dictionary else v)
		if mask: send[1] = mask; out.append(send); was[o.id] = now
	var gone: Array = []
	for id in was.keys(): if not live.has(id): was.erase(id); gone.append(id)
	return [out, gone]

func start_again() -> void: units.clear(); others.clear(); sites.clear(); abroad.clear(); nums.clear(); lots.clear(); open.clear(); fresh = true

## Everything that has to be there before the first look
static func hello(r: Realm, i: int) -> Dictionary:
	var s: Sim = r.sims[i]
	return {"v": V, "slot": i, "size": r.size, "homes": r.homes, "land": r.land, "mode": r.mode, "ground": r.ground, "fog": s.fog, "holes": r.holes(), "start": s.start}
func next(r: Realm, i: int) -> Dictionary:
	var s: Sim = r.sims[i]; tick += 1; seq += 1; var d := {"n": seq, "t": snappedf(s.time, 0.001), "g": snappedf(r.time, 0.1)}
	if fresh: d["hi"] = hello(r, i); turfs = r.turfs.size(); fresh = false; seq = 1; d.n = 1
	if turfs < r.turfs.size(): d["tf"] = r.turfs.slice(turfs); turfs = r.turfs.size()
	var plain := func(_o) -> int: return -1
	var q := _rows(s.units.filter(func(u): return u.alive), UF, units, func(u): return u.team); if q[0].size(): d["u"] = q[0]
	if q[1].size(): d["ud"] = q[1]
	var see := _eyes(r, i); var them: Array = []; var whose := {}
	for j in r.sims.size():
		if j == i: continue
		for u in r.sims[j].units:
			if not u.alive or u.inside >= 0 or u.kind == "raider" or r.stand.has(u.id) and r.stand[u.id].v == i or not see.has(Vector2i(u.pos) / 4): continue
			them.append(u); whose[u.id] = j
	for u in r.wild.values(): if u.alive and see.has(Vector2i(u.pos) / 4) and not (r.stand.has(u.id) and r.stand[u.id].v == i): them.append(u); whose[u.id] = 99
	for p in r.parties: if p.kind == "spy" and p.to == i: for u in p.men: whose[u.id] = i      # looks like one of yours. Look at the hat
	q = _rows(them, UO, others, func(u): return whose[u.id]); if q[0].size(): d["o"] = q[0]
	if q[1].size(): d["od"] = q[1]
	if tick % 2 == 0 or d.has("hi"):
		q = _rows(s.sites, SF, sites, plain); if q[0].size(): d["s"] = q[0]
		if q[1].size(): d["sd"] = q[1]
		var a: Array = []; var kept := {}      # what was there when last looked at stays on the map until somebody looks again
		for j in r.sims.size():
			if j == i: continue
			for b in r.sims[j].sites: if see.has(Vector2i(b.mid()) / 4): a.append(b); whose[b.id] = j
		for b in a: kept[b.id] = true
		var ghosts := {}; for id in abroad.keys():
			if not kept.has(id) and not see.has(((abroad[id][1] as Vector2i) + Vector2i(abroad[id][2], abroad[id][3]) / 2) / 4): ghosts[id] = abroad[id]; abroad.erase(id)
		q = _rows(a, SO, abroad, func(b): return whose[b.id]); abroad.merge(ghosts)
		if q[0].size(): d["a"] = q[0]
		if q[1].size(): d["ad"] = q[1]
		var m := {}; for k in NUMS: var v = snappedf(s.get(k), 0.01) if s.get(k) is float else s.get(k); if not nums.has(k) or nums[k] != v: nums[k] = v; m[k] = v
		if m.size(): d["m"] = m
	if tick % 4 == 1 or d.has("hi"):
		var m := {}; for k in LOTS: var v = s.get(k); var h := hash(v); if lots.get(k, 0) != h: lots[k] = h; m[k] = v.duplicate(true)
		if m.size(): d["l"] = m
		var p := public(r, i); m = {}; for k in p: var h := hash(p[k]); if open.get(k, 0) != h: open[k] = h; m[k] = p[k].duplicate(true) if p[k] is Dictionary or p[k] is Array else p[k]
		if m.size(): d["p"] = m
	if news.size(): d["e"] = news; news = []
	return d
## The squares, four tiles across, that this village can see into at the moment
static func _eyes(r: Realm, i: int) -> Dictionary:
	var s: Sim = r.sims[i]; var o := {}; var at := {}
	for u in s.units: if u.alive and u.inside < 0 and (u.kind == "folk" or u.kind == "dog"): at[Vector2i(u.pos) / 4] = 2
	for b in s.sites: if b.done: var c := Vector2i(b.mid()) / 4; at[c] = maxi(at.get(c, 0), 4 if b.type == "watch" else 2)
	for sp in r.spots: if sp.own == i: at[Vector2i(sp.pos) / 4] = 2
	for c in at: var n: int = at[c]; for y in range(-n, n + 1): for x in range(-n, n + 1): if absi(x) + absi(y) < n * 2: o[c + Vector2i(x, y)] = true
	return o
static func public(r: Realm, i: int) -> Dictionary:
	var w: Array = []
	for j in r.who.size(): var q: Dictionary = r.who[j]; w.append({"name": q.name, "place": q.place, "ai": q.ai, "on": q.on, "lord": q.lord, "title": r.title(j), "safe": int(maxf(0.0, q.shield - r.time) / Realm.PACE / 5.0) * 5, "worth": q.worth if j == i or r.mode == "wealth" else -1, "terms": r.terms(i, j), "war": r.warring(i, j) if j != i else false, "revenge": r.revenge(i, j), "owed": r.revenge(j, i), "terror": int(q.terror) if j == i else 0, "trade": int(q.trade) if j == i else 0, "rich": int(r.rich.get(j, -1.0))})
	var mine: Array = []; for p in r.parties: if p.by == i: mine.append({"id": p.id, "kind": p.kind, "to": p.to, "st": p.st, "men": p.men.map(func(u): return u.id), "hold": int(p.hold), "job": p.get("job", ""), "spot": p.get("spot", -1), "t": int(p.t / 10.0)})
	var know := {}; for k in r.intel: if k.begins_with("%d," % i): know[int(k.get_slice(",", 1))] = r.intel[k]
	return {"who": w, "spots": r.spots.map(func(s): return {"id": s.id, "k": s.k, "pos": s.pos, "own": s.own, "by": s.by, "cap": snappedf(s.cap, 0.1)}), "parties": mine, "offers": r.offers.filter(func(o): return o.to == i or o.by == i), "bounties": r.bounties.map(func(b): return {"on": b.on, "gold": b.gold, "mine": b.by == i}), "know": know,
		"camp": {"pos": r.camp.pos, "hp": int(r.camp.hp)} if r.camp.size() and r.camp.hp > 0 and r.sims[i].seen(Vector2i(r.camp.pos)) else {}, "market": {"wood": snappedf(r.rate(i, "wood", true), 0.1), "stone": snappedf(r.rate(i, "stone", true), 0.1), "meals": snappedf(r.rate(i, "meals", true), 0.1)}, "sky": r.sky.k, "over": r.over}

## As bytes. Small, because somebody's telephone is paying for it
static func seal(d: Dictionary) -> PackedByteArray:
	var b := var_to_bytes(d); var o := PackedByteArray(); o.resize(4); o.encode_u32(0, b.size()); o.append_array(b.compress(FileAccess.COMPRESSION_DEFLATE)); return o
static func unseal(b: PackedByteArray, most := 400000) -> Dictionary:
	if b.size() < 6: return {}
	var n := b.decode_u32(0); if n < 4 or n > most: return {}
	var raw := b.slice(4).decompress(n, FileAccess.COMPRESSION_DEFLATE); if raw.size() != n: return {}
	var d = bytes_to_var(raw); return d if d is Dictionary else {}      # never with objects in it
