class_name Rival
## Whoever runs a village when nobody is. They play by exactly the rules everybody else does: everything they do goes through Realm.command.
## pal: how much they like company. mean: how much they like yours. sly: how they go about it
const KINDS := {
	"farmer": {"pal": 0.85, "mean": 0.12, "sly": 0.1, "army": 0.12, "names": ["Old Mother Turnip", "Farmer Bulge", "Goodwife Dollop"], "say": "Wants a quiet life and a bigger marrow."},
	"trader": {"pal": 0.7, "mean": 0.22, "sly": 0.4, "army": 0.14, "names": ["Honest Osbert", "Dame Pennyfeather", "Silas Markup"], "say": "Will sell you your own hat."},
	"sneak": {"pal": 0.45, "mean": 0.6, "sly": 0.9, "army": 0.16, "names": ["Slippery Wat", "Cousin Nobody", "Lady Lightfinger"], "say": "Was never here, and you cannot prove it."},
	"warlord": {"pal": 0.2, "mean": 0.9, "sly": 0.2, "army": 0.3, "names": ["Baron Crump", "Hilda the Loud", "Lord Basher"], "say": "Has one idea, and it is on fire."}}
const ORDER := ["farmer", "sneak", "trader", "warlord"]
static func recruit(i: int, sd: int, skill := 1) -> Dictionary:
	var k: String = ORDER[(i + sd) % 4]; return {"name": KINDS[k].names[(sd / 4 + i / 4) % 3], "ai": k, "skill": skill}
static func sulk(r: Realm, who: int, at: int, n: float) -> void:
	if who < 0 or at < 0 or who == at: return
	var g: Dictionary = r.who[who].grudge; g[at] = clampf(g.get(at, 0.0) + n, -40.0, 100.0)

static func think(r: Realm, i: int, dt: float) -> void:
	var w: Dictionary = r.who[i]; var s: Sim = r.sims[i]; w.think -= dt; w.plot -= dt
	for a in w.grudge: w.grudge[a] = move_toward(w.grudge[a], 0.0, dt * 0.05)
	if w.think <= 0:
		w.think = [4.0, 2.5, 1.8][w.get("skill", 1)] if w.ai != "" else 4.0; _keep_house(r, i, s)
		_answers(r, i, s); _alarm(r, i, s)
	if w.ai == "" or w.plot > 0: return      # a steward minds the shop. They do not start wars with it
	w.plot = r.dice.randf_range(22, 40) * [1.7, 1.0, 0.7][w.get("skill", 1)]; _plot(r, i, s)
static func _keep_house(r: Realm, i: int, s: Sim) -> void:
	var w: Dictionary = r.who[i]; Bot.act(s); var k: Dictionary = KINDS.get(w.ai, KINDS.farmer); var ppl := s.folk().size()
	if w.ai == "" and s.gold < 120: return
	var want := ""; var n := func(t: String) -> int: return s.of(t, false).size()
	if s.of("field", false).size() * 12 < ppl: want = "field"
	elif ppl > 9 and n.call("bakery") == 0: want = "bakery"
	elif ppl > 8 and n.call("tower") == 0: want = "tower"
	elif r.time > Realm.GRACE * 0.7 and n.call("watch") < clampi(ppl / 11, 1, 4) and s.gold > 90: want = "watch"
	elif r.time > Realm.GRACE and n.call("post") < 1 and s.army().size() > 1: want = "post"
	elif s.gold > 260 and ppl > 14: want = ["sty", "fold", "market", "granary", "pub", "flowers", "smoke", "dairy", "watch"][r.dice.randi() % 9]; if n.call(want) >= 2: want = ""
	if want != "" and s.gold >= s.price_of(want) and s.wood >= s.wood_of(want) and s.stone >= s.stone_of(want):
		for t in 50:
			var at := Vector2i(s.start + Vector2.from_angle(r.dice.randf() * TAU) * (r.dice.randf_range(5, 13) if want != "watch" else r.dice.randf_range(8, 15))); var turn := r.dice.randi() % 4
			if s.can_place(want, at, false, turn) == "": r.command(i, {"c": "place", "k": want, "t": at, "turn": turn}); break
	if s.marks.size() < 3: if s.wood < 90: s.mark_near(s.start, "wood", 4)
	elif s.stone < 40: s.mark_near(s.start, "stone", 3)
	var aim := maxi(1, int(ppl * k.army * (1.0 if r.time > Realm.GRACE * 0.6 else 0.5) * (1.0 + clampf((s.gold - 300) / 900.0, 0.0, 0.9)))); var by := s.of("tower")
	if by.size() and s.army().size() < aim and s.gold > 90 and ppl > 8: s.train(by[0].id)
	if w.ai == "trader" or s.gold < 40 or s.meals() < ppl:
		if s.meals() < ppl and s.gold > 40: r.command(i, {"c": "deal", "r": "meals", "n": mini(6, s.gold / 8)})
		elif s.wood > 200: r.command(i, {"c": "deal", "r": "wood", "n": -30})
		elif s.stone > 120: r.command(i, {"c": "deal", "r": "stone", "n": -20})
static func _alarm(r: Realm, i: int, s: Sim) -> void:
	for p in r.parties: if p.to == i and p.seen: for u in p.men: if r.stand.has(u.id): s.rally(r.stand[u.id].p.id); return
	for p in r.parties:      # a good look at the strangers, now and then
		if p.kind == "spy" and p.to == i and p.st == "do" and r.dice.randf() < 0.012: Party.caught(r, p); return
static func fond(r: Realm, i: int, j: int) -> float:
	var w: Dictionary = r.who[i]; var k: Dictionary = KINDS.get(w.ai, KINDS.farmer); return k.pal * 30.0 - w.grudge.get(j, 0.0) - r.who[j].terror * 0.25 + r.who[j].trade * 0.2 - (25.0 if r.who[j].snake > r.time else 0.0)
static func _room(r: Realm, i: int) -> bool: return range(r.sims.size()).filter(func(j): return r.terms(i, j) == "ally").size() < (0 if r.sims.size() < 3 else maxi(1, r.sims.size() / 3))
static func _answers(r: Realm, i: int, _s: Sim) -> void:
	for o in r.offers.duplicate():
		if o.to != i or r.time < o.t + 3.0: continue
		var like := fond(r, i, o.by); var yes := false
		match o.k:
			"ally": yes = like > 12.0 and _room(r, i)
			"truce": yes = like > -40.0 or r.sims[i].army().size() < r.sims[o.by].army().size()
			"trade":
				var worth := {"gold": 1.0, "wood": r.market.wood * 0.75, "stone": r.market.stone * 0.75, "meals": r.market.meals * 0.75}; var keep := {"gold": 40, "wood": 30, "stone": 12, "meals": r.sims[i].folk().size()}
				yes = like > -15.0 and worth[o.give] * o.gn >= worth[o.want] * o.wn * (1.0 - like * 0.004) and r.has(i, o.want) - o.wn >= keep[o.want]
		if r.who[i].ai == "": yes = o.k == "truce"
		r.answer(i, o.id, yes)
## What to do about the neighbours
static func _plot(r: Realm, i: int, s: Sim) -> void:
	var w: Dictionary = r.who[i]; var k: Dictionary = KINDS[w.ai]; var d := r.dice; var out := r.parties.filter(func(p): return p.by == i).size(); var ppl := s.folk().size(); var army := s.army().filter(func(u): return not u.away and u.hp > 40).size()
	if w.lord >= 0:
		if w.lord_t > 200.0 and army >= r.sims[w.lord].army().size() and d.randf() < k.mean: r.command(i, {"c": "rebel"})
		return
	var l := range(r.sims.size()).filter(func(j): return j != i); l.sort_custom(func(a, b): return fond(r, i, a) > fond(r, i, b)); var best: int = l[0]; var worst: int = l[-1]
	for j in l:      # mine are being hit, or I am losing
		if r.terms(i, j) == "war" and (army < 2 and d.randf() < 0.5): r.command(i, {"c": "offer", "to": j, "k": "truce"})
	if out >= 3 or ppl < 8: return
	var near := l.duplicate(); near.sort_custom(func(a, b): return r.homes[a].distance_to(r.homes[i]) < r.homes[b].distance_to(r.homes[i]))
	for j in l:
		if r.terms(i, j) == "ally" and r.parties.any(func(p): return p.to == j and p.kind == "attack") and army >= 2: r.command(i, {"c": "send", "k": "guard", "to": j, "n": army - 1}); return
	if d.randf() < k.pal * 0.5 and fond(r, i, best) > 14.0 and r.terms(i, best) == "" and _room(r, i): r.command(i, {"c": "offer", "to": best, "k": "ally"}); return
	var free_spots := r.spots.filter(func(q): return q.own < 0 and q.pos.distance_to(r.homes[i]) < r.size * 0.42)
	if free_spots.size() and army >= 1 and not r.parties.any(func(p): return p.by == i and p.kind == "hold") and d.randf() < 0.6: r.command(i, {"c": "send", "k": "hold", "spot": free_spots[d.randi() % free_spots.size()].id, "n": clampi(army - 1, 1, 3)}); return
	if d.randf() < 0.3 + (0.3 if w.ai == "trader" else 0.0):
		var want := "meals" if s.meals() < ppl * 1.5 else ("stone" if s.stone < 25 else "wood"); var give := "gold"; for q in Realm.RES: if q != want and r.has(i, q) > {"gold": 200, "wood": 120, "stone": 60, "meals": ppl * 3}[q]: give = q
		var to: int = near[d.randi() % mini(3, near.size())]; var n := d.randi_range(8, 20); var p := {"gold": 1.0, "wood": r.market.wood, "stone": r.market.stone, "meals": r.market.meals}
		if r.has(i, give) > 40 and not r.warring(i, to): r.command(i, {"c": "offer", "to": to, "k": "trade", "want": want, "wn": n, "give": give, "gn": clampi(ceili(n * p[want] * 0.8 / p[give]), 1, r.has(i, give) - 10)}); return
	if r.time < Realm.GRACE: return
	if r.terms(i, worst) == "ally" and fond(r, i, worst) < -20.0 or r.terms(i, best) == "ally" and k.sly > 0.8 and d.randf() < 0.03: r.command(i, {"c": "betray", "to": worst if r.terms(i, worst) == "ally" else best}); return
	if d.randf() > k.mean * [0.45, 0.8, 1.0][w.get("skill", 1)] and not l.any(func(j): return r.revenge(i, j)): return
	var foe := -1
	for j in l: if r.revenge(i, j) and r.may(i, j, "raid") == "": foe = j
	if foe < 0: for j in [near[0], near[mini(1, near.size() - 1)], worst]: if r.may(i, j, "raid") == "" and r.terms(i, j) != "ally" and fond(r, i, j) < 22.0 - 12.0 * k.mean + 14.0 * d.randf(): foe = j; break
	if foe < 0: return
	if r.terms(i, foe) == "war" and r.warring(i, foe):
		var theirs: int = r.intel.get("%d,%d" % [i, foe], {"army": r.sims[foe].folk().size() / 6}).army
		if army >= 3 and army > theirs * 1.1: r.command(i, {"c": "send", "k": "attack", "to": foe, "n": army}); return
	elif w.ai == "warlord" and army >= 4 and d.randf() < 0.5 or army >= 4 and fond(r, i, foe) < -25.0: r.command(i, {"c": "war", "to": foe}); return
	var how: String = "spy" if d.randf() < k.sly * 0.5 else ("rustle" if d.randf() < 0.45 else ("sabotage" if d.randf() < 0.2 and fond(r, i, foe) < 0 else "raid"))
	r.command(i, {"c": "send", "k": how, "to": foe, "n": clampi(ppl / 6, 2, 5), "what": "any"})
	for p in r.parties: if p.by == i and p.kind == "spy" and p.st == "do" and p.get("job", "") == "" and d.randf() < 0.6: r.command(i, {"c": "trick", "p": p.id, "k": ["steal", "steal", "burn", "gate"][d.randi() % 4]})
