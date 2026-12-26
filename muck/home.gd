class_name Home
## A couple puts a bit by every day. First they build a room on the side, and then they go up a floor. Some get there sooner: some always do
static func hold(h: Site) -> int: return Long.hold(h.style) + h.size
static func model(b: Site) -> String: return ("y" if b.type == "playground" and b.done else "") + Long.model(b.type, b.style) + (["", "r", "s"][b.size] if b.type == "hut" else "")
static func cost(h: Site) -> int: return int([45, 100, 0][h.size] * Long.DEAR[Long.k(h.style)])
static func chip(h: Site) -> int: return mini(int(20 * Long.DEAR[Long.k(h.style)]), maxi(0, cost(h) - int(h.purse)))
static func pair(s: Sim, h: Site) -> Array:
	for u in s.grown(): if u.home == h.id and u.mate >= 0 and s.unit(u.mate): return [u, s.unit(u.mate)]
	return []
static func luck(h: Site) -> float: return 0.5 + (absi(hash(h.id * 7919 + h.tile.x)) % 100) * 0.013
static func dawn(s: Sim) -> void:
	if not s.long: return
	var n := 0; var all := s.of("hut"); all.sort_custom(func(a, b): return a.purse - cost(a) > b.purse - cost(b))
	for h in all:
		if h.size >= 2: continue
		var two := pair(s, h); if two.is_empty(): continue
		h.purse += 5.5 * Long.DEAR[Long.k(h.style)] * luck(h)
		if h.purse >= cost(h) and n < 2 and h.style == s.era: n += 1; grow(s, h, two)
static func grow(s: Sim, h: Site, two: Array) -> void:
	h.purse = maxf(0, h.purse - cost(h)); h.size += 1; h.hp = D.B.hut.hp; var fee := int(8 * Long.DEAR[Long.k(h.style)]); s.gold += fee; s.count("grown", 1)
	var who := "%s and %s" % [two[0].name, two[1].name] if two.size() else "They"
	s.note((["%s have built a room on the side. It is for her mother. +%d gold.", "%s have knocked a wall through and kept going. One more room. +%d gold."] if h.size == 1 else ["%s have gone up a floor. The neighbours are furious. +%d gold.", "%s have built another floor on top. They wave at people from it. +%d gold."])[h.id % 2] % [who, fee], "coin", h.mid())
	s.ev("rebuilt", {"id": h.id, "at": h.mid()})
static func give(s: Sim, h: Site) -> void:
	var n := chip(h)
	if n <= 0 or s.gold < n: return
	s.gold -= n; h.purse += n; s.ev("coin")
	if h.purse >= cost(h) and h.style == s.era: grow(s, h, pair(s, h))
static func about(s: Sim, h: Site) -> String:
	if not s.long or pair(s, h).is_empty(): return ""
	if h.size >= 2: return " As big as it gets."
	return " Saving for %s: %d of %d gold." % [["a room on the side", "another floor"][h.size], int(h.purse), cost(h)]
