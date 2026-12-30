class_name Dream
## The endless village: what it is trying to be. Chosen by whoever is playing. Three steps each, and callers of its own
const ALL := {
	"dairy": ["A Royal Dairy", "dairy", "Cows, cows and cows. Milk nobody drinks is sold to the King every dawn. He bathes in it.", "Needs pasture, so there is less room for everything else.",
		[[["cows", 6], ["dairy", 1]], [["cows", 14], ["milk", 60]], [["cows", 24], ["milk", 240]]]],
	"market": ["A Market Town", "market", "Strangers walk in all day and spend money in your shops. Some of what they sell you is what they say it is.", "Needs shops, and a road that is safe to walk on.",
		[[["market", 1], ["shops", 2]], [["guests", 25], ["shops", 4]], [["guests", 100], ["shops", 8]]]],
	"refuge": ["A Refuge for Witches", "cot", "Witches move in. Hens lay more and wheat grows faster near them, and the hedge witch calls twice as often.", "Anybody wary of magic will sulk, and somebody is bound to come asking questions.",
		[[["cot", 1], ["spells", 1]], [["cot", 3], ["spells", 3]], [["cot", 6], ["spells", 7]]]]}
const SAY := {"cows": "Cows fenced", "milk": "Milk sold", "dairy": "Dairy built", "market": "Market built", "shops": "Shops open", "guests": "Customers served", "cot": "Witches housed", "spells": "Deals struck with a witch"}
const DONE := {"dairy": "By royal appointment. The King has sent a plaque and it is mostly about him.", "market": "People now say they are from near here. They are from forty miles away.", "refuge": "Eleven toads have applied for a hut. Nobody likes to ask who they were."}
const NEED := {"dairy": "dairy", "market": "market", "cot": "refuge"}      # these are only for a village that wants to be one
static func is_(s: Sim, k: String) -> bool: return s.dream.get("k", "") == k or k in s.dreamt
static func step(s: Sim) -> int: return s.dream.get("n", 0)
static func goals(s: Sim) -> Array:
	if s.dream.is_empty(): return []
	return ALL[s.dream.k][4][step(s)].map(func(g): return [g[0], mini(g[1], have(s, g[0])), g[1]])
static func have(s: Sim, k: String) -> int:
	match k:
		"cows": return s.tame()
		"shops": return s.sites.filter(func(b): return b.done and b.type in ["bakery", "fishing", "gym", "beauty", "barber", "pub"]).size()
		"dairy", "market", "cot": return s.of(k).size()
	return s.tally.get(k, 0)
static func choose(s: Sim, k: String) -> void:
	s.dream = {"k": k, "n": 0, "t": s.time}; s.call_t = 150.0; s.note("%s. That is the plan, then." % ALL[k][0], "good"); s.ev("rank", {"n": ALL[k][0]})
static func ready_(s: Sim) -> bool: return s.long and s.dream.is_empty() and s.dreamt.size() < 3 and s.folk().size() >= 9 and s.jobs_done >= 2
static func tick(s: Sim) -> void:
	if not s.long: return
	s.call_t -= 0.5
	if s.plumb == 0 and s.folk().size() >= 12 and s.of("gym", false).is_empty() and s.of("beauty", false).is_empty() and s.caller.is_empty(): s.plumb = 1; s.caller = {"k": "plumb"}
	if s.caller.is_empty() and s.call_t <= 0 and not s.night(): s.call_t = D.DAY * s.dice.randf_range(6, 9); _somebody(s)
	if s.caller.size() and not s.sites.any(func(b): return b.fuse > 0): s.ev("caller")
	if s.dream.is_empty(): return
	if goals(s).all(func(g): return g[1] >= g[2]):
		var n: int = [120, 250, 600][step(s)]; s.gold += n; s.earned += n; s.dream.n += 1; s.ev("jobdone")
		if s.dream.n > 2: s.note("%s! %s" % [ALL[s.dream.k][0], DONE[s.dream.k]], "good"); s.dreamt.append(s.dream.k); s.ev("dreamt", {"k": s.dream.k}); s.dream = {}
		else: s.note("%s, step %d done. Paid %d." % [ALL[s.dream.k][0], s.dream.n, n], "coin")
## Every dawn: the King's cart comes for the milk
static func dawn(s: Sim) -> void:
	for b in s.of("cot"):
		for f in s.sites: if f.type == "field" and f.mid().distance_to(b.mid()) < 11: for i in f.crop.size(): if f.crop[i] >= 0: f.crop[i] = minf(1.0, f.crop[i] + 0.06)
	if s.of("dairy").is_empty(): return
	var spare := s.meals() - s.folk().size(); var n := 0      # the village eats first
	for b in s.of("pasture"): var k := clampi(mini(b.stock, spare), 0, 60); b.stock -= k; spare -= k; n += k
	if n: var g := n * (2 + (1 if step(s) > 1 or "dairy" in s.dreamt else 0)); s.count("milk", n); s._pay(g, s.of("dairy")[0].mid() + Vector2(0, 1.5)); s.note("The King's cart has been. %d milk, %d gold." % [n, g], "coin", s.of("dairy")[0].mid())
static func lay(s: Sim, b: Site) -> float: return (2.0 if Hag.on(s, "eggs") else 1.0) * (1.4 if s.of("cot").any(func(c): return c.mid().distance_to(b.mid()) < 10) else 1.0)

# ------------------------------------------------------------------ somebody at the door with a question
static func _somebody(s: Sim) -> void:
	var a := ["horse"]
	if is_(s, "dairy") and s.of("dairy").size(): a = ["bath", "bath", "horse"]
	if is_(s, "market"): a = ["horse", "stone", "stone"]
	if is_(s, "refuge") and s.of("cot").size(): a = ["finder", "finder", "horse"]
	a = a.filter(func(k): return k != s.last_call or a.count(k) == a.size())
	if a.is_empty(): return
	s.caller = {"k": a[s.dice.randi() % a.size()]}; s.last_call = s.caller.k
## Who it is, what they say, and what can be said back: [words, id, whether it can be done]
static func words(s: Sim) -> Dictionary:
	var g := s.gold
	match s.caller.get("k", ""):
		"cheese": return Fair.words(s)
		"quest": return Quest.words_of(s)
		"plumb": return {"who": "Mr Plumb, Builder", "title": "One free building", "text": "I have a cart of stone, and it is hurting the horse. I will put you up a %s or a %s, for nothing. Not both. If you want the other one after that, it is double for ten days. I have to live." % [Long.title("gym", s.era), Long.title("beauty", s.era)],
			"pics": ["gym", "beauty"], "opts": [[Long.title("gym", s.era), "gym", true, "They get strong. Everybody who goes chops, digs and builds up to half as fast again."], [Long.title("beauty", s.era), "beauty", true, "Strangers come in and spend money all day. Now and then one of them stays for good."]]}
		"horse": return {"who": "A man with a very good horse", "title": "A very good horse", "text": "Sixty gold and he is yours. Strong. Quiet. Do not look at the middle bit. He is shy about the middle bit.",
			"opts": [["Buy it  -60", "yes", g >= 60, "It may well be a horse."], ["No", "no", true, "He will try next door."]]}
		"stone": return {"who": "Mrs Haggle, General Goods", "title": "Off the back of a cart", "text": "Forty stone and forty wood, a hundred gold. Do not ask where it was yesterday. If anybody does ask, it was with my sister.",
			"opts": [["Buy the lot  -100", "yes", g >= 100, "40 wood and 40 stone, right now."], ["No", "no", true, "The market keeps its good name."]]}
		"bath": return {"who": "The Royal Bath Master", "title": "The King is dirty", "text": "He has been hunting. He fell in something and then the something fell on him. We need 25 milk, today, and he pays four times over.",
			"opts": [["Send it  +200", "yes", _milk(s) >= 25, "25 milk goes. That is 25 dinners." if _milk(s) >= 25 else "You have only %d milk." % _milk(s)], ["Not today", "no", true, "Everybody eats, and is told what you said to the King."]]}
		"finder": return {"who": "Mr Prod, Witchfinder", "title": "Any witches?", "text": "I am told there are witches here. I have a list, a rope and a very small duck. Are there any witches?",
			"opts": [["\"What witches?\"", "lie", true, "Free. He may look behind the door. If he does it is 120 gold."], ["Slip him 50", "pay", g >= 50, "He has never seen a cleaner village."], ["Let them deal with him", "frog", true, "He will not be back. It wakes the dead, though. It always does."]]}
	return {}
static func _milk(s: Sim) -> int: return s.of("pasture").reduce(func(a, b): return a + b.stock, 0)
static func answer(s: Sim, a: String) -> void:
	var k: String = s.caller.get("k", ""); var e: Dictionary = Quest.fates.get(s.caller.get("e", ""), {}); s.caller = {}
	if k == "quest": Quest.answer(s, a, e); return
	if k == "cheese": Fair.answer(s, a); return
	match k + a:
		"plumbgym", "plumbbeauty": s.plumb = 2; s.gift = a; s.dear = {"type": "beauty" if a == "gym" else "gym", "until": s.day() + 10}
		"horseyes":
			s.gold -= 60
			if s.dice.randf() < 0.55: var h := s._pet("horse", s.start + Vector2(0, 3)); s.note("It is a horse. A very good one. %s. The man seemed surprised too." % h.name, "good", h.pos)
			else:
				for i in 2: var u := s._folk(false, s.start + Vector2(i, 3)); u.age = 21.0 + i; u.mum = -200 - u.id
				s.note("It was two men in a horse. They have nowhere to go, so they are staying.", "good", s.start + Vector2(0, 3)); s.ev("hearts", {"at": s.start + Vector2(0, 3)})
		"stoneyes": s.gold -= 100; s.wood += 40; s.stone += 40; s.note("Forty of each. Some of it has somebody else's name on.", "coin")
		"bathyes":
			var n := 25
			for b in s.of("pasture"): var q := mini(b.stock, n); b.stock -= q; n -= q
			s.gold += 200; s.earned += 200; s.count("milk", 25); s.note("The King is clean. The bath is being shown to the public.", "coin")
		"bathno":
			for u in s.folk(): u.mood = minf(100, u.mood + 10)
			s.note("You told the King to use water. They are still laughing at the bakery.", "good")
		"finderlie":
			if s.dice.randf() < 0.4: var f := mini(s.gold, 120); s.gold -= f; s.note("He looked behind the door. The fine was %d gold, and the duck was right." % f, "bad")
			else: s.note("He has gone. He bought a love potion on the way out.", "good")
		"finderpay": s.gold -= 50; s.note("Mr Prod has written \"none\" on his list and underlined it.", "coin")
		"finderfrog":
			s.count("spells", 1); s.ev("spell", {"s": "bless", "from": s.start, "at": s.start}); s.hex = {"k": "crop", "until": (s.day() + 1.2) * D.DAY, "up": false}
			s.note("Mr Prod has left. A frog in a very small hat has arrived.", "good", s.start)
