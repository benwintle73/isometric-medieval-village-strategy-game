extends "res://tests/fair.gd"
## The watermill, the granary and the smokehouse. HOW=all|play
func _init() -> void:
	seed(4); var e := int(OS.get_environment("ERA")); var s := town(33, ["field", "bakery", "hut", "hut", "hut", "well", "coop", "tower"]); s.free = true; Doom.off = true; s.era = e; for b in s.sites: b.style = e
	for i in 8: var v := s._folk(i % 2 == 0, s.start + Vector2(i % 5 - 2, 4)); v.age = 20.0 + i * 2; v.home = s.of("hut")[i % 3].id
	s.time = 480.0 + 70.0; for i in s.fog.size(): s.fog[i] = 1
	var fp := Vector2i(s.by_water(s.start) - Vector2.ONE); ok("fishing hut " + s.place("fishing", fp), s.of("fishing", false).size() == 1); for b in s.sites: b.done = true; b.begun = true; b.hp = D.B[b.type].hp
	ok("no water, no mill: " + s.can_place("mill", Vector2i(s.start) + Vector2i(3, 3)), s.can_place("mill", Vector2i(s.start) + Vector2i(3, 3)) != "")
	var p := Stores.by_water(s, s.start, 0, 40); ok("found some water %s" % p, p.x > 0)
	var d := Site.span("mill", 0); var why := s.place("mill", Vector2i((p - Vector2(d) * 0.5).round()), 0); ok("placed %s" % why, why == "")
	if why != "": quit(1); return
	var m: Site = s.of("mill", false)[0]; m.done = true; m.begun = true; m.style = e; m.hp = D.B.mill.hp
	ok("it turns, on the %s side" % Stores.wall(s, m.tile, Vector2i(m.w, m.h))[0], Stores.turns(s, m))
	var g: Site = put(s, "granary"); var h: Site = put(s, "smoke"); g.style = e; h.style = e
	var f: Site = s.of("field")[0]; f.wheat = 40; var b: Site = s.of("bakery")[0]; b.raw = 0; b.stock = 0; s.tally.erase("bread"); s.wood = 60
	var fl := 0; for i in 1500: s.step(0.1); fl = maxi(fl, b.wheat); for u in s.folk(): u.food = 90.0; u.water = 90.0
	print("     field %d, mill %d and %d, bakery %d wheat %d flour %d loaves; flour %s bread %s" % [f.wheat, int(m.raw), m.wheat, int(b.raw), b.wheat, b.stock, s.tally.get("flour"), s.tally.get("bread")])
	ok("flour got to the bakery", fl > 0); ok("and became bread: %d from 40 wheat" % s.tally.get("bread", 0), s.tally.get("bread", 0) >= 100 or e > 1)
	s.of("coop")[0].stock = 40; b.stock = 70; for i in 900: s.step(0.1); for u in s.folk(): u.food = 90.0; u.water = 90.0
	ok("granary filled: %d of %d" % [g.stock, Stores.room(s, g)], g.stock > 20); ok(Stores.about(s, g), true)
	s.of("fishing")[0].stock = 14; var most := 0; for i in 900: s.step(0.1); most = maxi(most, int(h.raw)); for u in s.folk(): u.food = 90.0; u.water = 90.0
	ok("smoked: %d hung, %d ready" % [most, h.stock], h.stock > 6); ok(Stores.about(s, h), true)
	var had := h.stock; b.stock = 900; s._stale(); ok("smoked food does not go off, bread does: %d" % b.stock, h.stock == had and b.stock < 900)
	var caught := 0; var ate_ := 0
	for i in 60: g.stock = 60; var r: int = s.tally.get("rats", 0); Stores.dawn(s); ate_ += int(g.stock < 60); caught += s.tally.get("rats", 0) - r
	ok("rats in 60 days: %d helped themselves, %d met a cat (%d cats)" % [ate_, caught, Stores.cats(s).size()], ate_ > 0 and ate_ < 30)
	for t in Stores.along(m.tile, Vector2i(m.w, m.h), Stores.wall(s, m.tile, Vector2i(m.w, m.h))[0]): if River.wet(s.ground(t)): s.beds[t] = true
	if not Stores.turns(s, m): m.raw = 6; m.wheat = 0; ok("dry: " + Stores.about(s, m) + " " + Stores.load_(s, m), Stores.load_(s, m) == "wheat")
	var n := Sim.new(); n.restore(s.save()); ok("saved", n.of("mill")[0].wheat == m.wheat and n.of("smoke")[0].stock == h.stock)
	var u: U = s.grown()[0]; for k in ["mill", "granary", "smoke"]: ok("tap the %s: %s" % [k, Stores.means(s, u, s.of(k)[0])], true)
	print("DONE bad ", bad); quit(bad)
