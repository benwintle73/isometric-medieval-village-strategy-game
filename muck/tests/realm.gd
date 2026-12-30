extends SceneTree
## The rules of Havoc Mode, one at a time
var bad := 0
func ok(b: bool, t: String) -> void:
	if not b: bad += 1; print("FAILED: ", t)
var r: Realm
func run(secs: float, until := Callable()) -> bool:
	for k in int(secs * 10): 
		r.advance(0.1)
		for s in r.sims: for e in s.events: if e.e == "note": heard.append(e.text)
		for s in r.sims: s.events.clear()
		if until.is_valid() and until.call(): return true
	return false
var heard: Array = []
func fresh(n := 2, mode := "conquest") -> void:
	if r: r.close()
	r = Realm.new(); var l: Array = []; for i in n: l.append({"name": "P%d" % i})
	r.begin(l, mode, 11); for w in r.who: w.on = true
	r.camp = {}; r.next_ev = 1e9; heard.clear()
func send(i: int, k: String, d := {}) -> String: d.merge({"c": "send", "k": k}); return r.command(i, d).get("err", "")
func army(i: int, n: int) -> void:
	for j in n: var u: U = r.sims[i]._folk(false, r.sims[i].start + Vector2(j % 4, 3)); u.age = 25; u.job = "soldier"; u.hp = u.top(); u.food = 100; u.water = 100
func feed() -> void: for s in r.sims: for u in s.units: u.food = 100.0; u.water = 100.0
func _init() -> void:
	for n in range(2, 9):      # every size of map can be walked across
		fresh(n); for i in n:
			ok(r.sims[i].folk().size() == 8 and r.sims[i].of("hut").size() == 2 and r.sims[i].of("well").size() == 1 and r.sims[i].of("coop").size() == 1, "%d players: village %d is all there" % [n, i])
			for sp in r.spots: ok(r.roads.get_id_path(Vector2i(r.homes[i]), Vector2i(sp.pos)).size() > 0, "%d players: %d can walk to spot %d" % [n, i, sp.id])
			for j in n: if j != i: ok(r.homes[i].distance_to(r.homes[j]) > 34, "%d players: %d and %d too near" % [n, i, j]); ok(r.roads.get_id_path(Vector2i(r.homes[i]), Vector2i(r.homes[j]), true).size() > 0, "%d players: %d to %d" % [n, i, j])
	fresh(); army(0, 6)
	ok(send(0, "raid", {"to": 1}).contains("too early"), "no raids at first"); ok(r.command(0, {"c": "war", "to": 1}).has("err"), "no war at first")
	r.time = 310; for w in r.who: w.shield = 0.0
	ok(send(0, "attack", {"to": 1}) == "Declare war first", "attack needs a war")
	r.sims[1].gold = 400; ok(send(0, "raid", {"to": 1, "n": 6, "what": "gold"}) == "", "a raid sets off")
	ok(r.parties.size() == 1 and r.parties[0].men.all(func(u): return u.away), "they are away")
	for u in r.parties[0].men: var j: String = u.job; ok(r.command(0, {"c": "dismiss", "u": u.id}) == {} and u.job == j, "cannot be dismissed while away")
	ok(run(200, func(): feed(); return r.parties.is_empty()), "they come back"); var got: int = r.who[1].lost
	ok(got > 20 and got <= 121, "gold stolen, but not too much: %d" % got); ok(r.who[1].shield > r.time, "victim is shielded"); ok(send(0, "raid", {"to": 1}).contains("only just been robbed"), "no second helping")
	ok(r.revenge(1, 0) and not r.revenge(0, 1), "revenge is allowed one way"); ok(r.sims[0].folk().all(func(u): return not u.away), "nobody still away")
	ok(r.who[0].terror > 5, "word gets about"); r.who[1].shield = 0; r.sims[1].gold = 1000; r.taken = {}; var lost := 0
	for k in 12: lost += r.rob(1, "gold", 100)
	ok(lost <= 300, "never more than the limit: %d" % lost); r.sims[1].gold = 20; ok(r.rob(1, "gold", 50) == 0, "the last of it is safe")
	# rustling, with a wall round the place and then without
	fresh(); r.time = 310; for w in r.who: w.shield = 0.0
	run(3); var V: Sim = r.sims[1]; var A: Sim = r.sims[0]; var c0 := A.cows().size(); var c1 := V.cows().size(); var theirs: Array = V.cows().map(func(c): return c.id); V.wood = 999; V.gold = 999; V.stone = 999
	var past: Site = null
	for y in range(-12, 12): for x in range(-12, 12): if past == null: past = V._put("pasture", Vector2i(V.start) + Vector2i(x, y), true)
	if past: for c in V.cows(): c.home = past.id; c.pos = past.mid()
	ok(past != null, "there is a pasture"); ok(send(0, "rustle", {"to": 1, "n": 2}) == "", "off to rustle"); ok(run(260, func(): feed(); return r.parties.is_empty()), "rustlers back")
	ok(A.cows().size() > c0 and theirs.filter(func(i): return V.unit(i) == null).size() == 1, "one cow changed hands: %d>%d %d>%d" % [c0, A.cows().size(), c1, V.cows().size()])
	ok(A.cows().all(func(c): return A.unit(c.id) == c and not c.away), "and it is a proper cow")
	# war
	fresh(); r.time = 310; army(0, 9); ok(r.command(0, {"c": "war", "to": 1}) == {}, "war declared"); ok(send(0, "attack", {"to": 1, "n": 9}).contains("not started"), "with notice"); run(40); ok(send(0, "attack", {"to": 1, "n": 9}) == "", "to arms")
	ok(run(300, func(): feed(); return r.who[1].lord == 0), "the green is taken"); run(2); ok(r.over.size() and r.over.who == 0, "and that is a win"); ok(r.sims[1].folk().size() >= 6, "but they are still there: %d" % r.sims[1].folk().size())
	run(5); ok(r.command(1, {"c": "rebel"}).get("err", "").contains("Too soon"), "no rebelling yet"); r.who[1].lord_t = 999; ok(r.command(1, {"c": "rebel"}) == {} and r.terms(0, 1) == "war", "then they rebel")
	# soldiers at home see them off
	fresh(); r.time = 310; army(0, 3); army(1, 9); r.command(0, {"c": "war", "to": 1}); run(40); send(0, "attack", {"to": 1, "n": 3}); run(200, func(): feed(); return r.parties.is_empty()); ok(r.who[1].lord == -1, "three do not beat nine"); ok(r.sims[0].army().size() < 3, "and it costs them")
	# walls: they have to break them, and nobody is shut in
	fresh(); V = r.sims[1]; V.wood = 9999; V.gold = 9999; V.stone = 999; var made := 0; var no := 0
	for y in range(-12, 13): for x in range(-12, 13): if maxi(absi(x), absi(y)) == 12: if r.command(1, {"c": "place", "k": "wall", "t": Vector2i(V.start) + Vector2i(x, y)}) == {}: made += 1
	else: no += 1
	ok(made > 40, "walls go up: %d" % made); for b in V.sites: if b.type == "wall": b.done = true; b.hp = 1
	ok(V._isle(V._free_near(V.start)).size() > 300, "somebody can still get out"); run(2)
	# offers
	fresh(3); ok(r.command(0, {"c": "offer", "to": 1, "k": "trade", "give": "wood", "gn": 20, "want": "gold", "wn": 30}) == {}, "an offer"); ok(r.command(2, {"c": "answer", "o": r.offers[0].id, "yes": true}).has("err"), "not for you")
	var w0: int = r.sims[0].wood; var g0: int = r.sims[0].gold; ok(r.command(1, {"c": "answer", "o": r.offers[0].id, "yes": true}) == {}, "accepted"); ok(r.sims[0].wood == w0 - 20, "it leaves the shed")
	ok(run(200, func(): feed(); return r.parties.is_empty()), "the cart comes back"); ok(r.sims[0].gold >= g0 + 30 and r.who[0].trade > 5, "paid"); 
	r.command(0, {"c": "offer", "to": 1, "k": "ally"}); r.command(1, {"c": "answer", "o": r.offers[0].id, "yes": true}); ok(r.friends(0, 1), "friends"); r.time = 310; for w in r.who: w.shield = 0
	ok(send(0, "raid", {"to": 1}).contains("betray"), "not to friends"); ok(r.command(0, {"c": "betray", "to": 1}) == {} and r.title(0) == "Backstabber" and r.revenge(1, 0), "betrayed")
	r.sims[2].gold = 500; ok(r.command(2, {"c": "bounty", "to": 0, "n": 100}) == {} and r.bounties[0].gold == 100 and r.sims[2].gold == 400, "a bounty"); var g1: int = r.sims[1].gold; r._claim(1, 0); ok(r.sims[1].gold == g1 + 100 and r.bounties.is_empty(), "collected"); r.command(2, {"c": "bounty", "to": 0, "n": 100}); r._claim(2, 0); ok(r.bounties.size() == 1, "not by whoever set it")
	# hats
	ok(send(2, "spy", {"to": 0}) == "", "a spy"); var p: Dictionary = r.parties[0]; r.dice.seed = 4; ok(run(200, func(): feed(); return p.st != "go"), "gets there"); ok(p.st == "do", "is in")
	run(3); ok(r.intel.has("2,0"), "reports back"); var real: U = r.sims[0].grown()[0]; ok(r.command(0, {"c": "accuse", "u": real.id}) == {} and real.mood < 80, "wrong one"); ok(r.command(0, {"c": "accuse", "u": p.men[0].id}).has("err"), "one at a time"); run(35)
	if p.st == "do": ok(r.command(0, {"c": "accuse", "u": p.men[0].id}) == {} and p.st == "back", "right one")
	# nonsense
	for d in [{}, {"c": 4}, {"c": "place"}, {"c": "place", "k": "crypt", "t": Vector2i(1, 1)}, {"c": "place", "k": "hut", "t": Vector2(NAN, INF)}, {"c": "order", "ids": "all"}, {"c": "order", "ids": [r.sims[1].units[0].id], "p": Vector2(9, 9)}, {"c": "send", "k": "raid", "to": 99}, {"c": "sell", "s": r.sims[1].sites[0].id}, {"c": "deal", "r": "gold", "n": 5}, {"c": "deal", "r": "wood", "n": -99999}, {"c": "offer", "to": -4}, {"c": "walls", "ts": ["x", null]}, {"c": "dig", "t": null}, {"c": "cast", "k": "fire"}, {"c": "train", "s": -1, "u": -1}, {"c": "price", "n": 99}, {"c": "quip", "n": 77}, {"c": "send", "k": "scout", "p": Vector2(-9e9, 9e9)}, {"c": "send", "k": "hold", "spot": 99}]: r.command(0, d)
	ok(r.sims[1].sites.size() >= 4 and not r.sims[1].units[0].order, "nobody can touch anybody else's"); ok(r.sims[0].price <= 3, "price kept sane")
	# keeping it
	send(1, "scout", {"p": r.homes[2]}); run(6); var d := r.save(); var raw := var_to_bytes(d); var r2 := Realm.new(); ok(r2.restore(bytes_to_var(raw)), "it comes back"); var one := var_to_str(r2.save()); ok(r2.sims.size() == 3 and r2.parties.size() == r.parties.size() and r2.parties[0].men.size() == 1 and r2.parties[0].men[0] == r2.man(r2.parties[0].men[0].id), "with everybody in it, the same ones")
	ok(one.length() > 1000, "size %d" % raw.size()); for k in 300: r2.advance(0.1)
	ok(r2.sims[0].folk().size() >= 6, "and goes on"); r2.close()
	# rescue
	for u in r.sims[2].folk(): if u.id != r.sims[2].folk()[0].id: u.alive = false
	run(5); ok(r.sims[2].folk().size() >= 3, "somebody turns up to help")
	r.close(); print("realm: %s" % ("all good" if bad == 0 else "%d BAD" % bad)); quit(bad)
