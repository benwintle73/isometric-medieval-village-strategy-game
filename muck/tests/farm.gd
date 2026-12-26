extends SceneTree
## Pigs, sheep, stables and kennels, left alone for a while. SEED=n
func _init() -> void:
	seed(6); var s := Sim.new(); s.new_game(3, 21 + int(OS.get_environment("SEED")), true, true); s.gold = 99999; for i in 6: s.step(0.1)
	var put := func(k: String) -> Site:
		s.wood = 999; s.stone = 999
		for i in 2600: var t := Vector2i(s.start + Vector2.from_angle(i * 2.4) * 0.5 * sqrt(i)); if s.can_place(k, t) == "": var b := s._put(k, t, true); return b
		print("FAIL no room for ", k); return null
	var pens := {}
	for k in ["sty", "fold", "stable", "kennel", "hut", "hut", "hut", "well", "coop", "coop"]: pens[k] = put.call(k)
	var h0 := s.pets("horse").size(); var d0 := s.pets("dog").size()
	for k in ["sty", "fold", "stable", "kennel"]: if pens[k]: Farm.open_(s, pens[k])
	for i in 8: s._folk(i % 2 == 0, s._free_near(s.start)).age = 24.0
	var bad := []; var out := 0; var bedded := {}; var says := {}; var most := 0; var ms := Time.get_ticks_msec(); var cross := 0
	for t in 5400:
		for u in s.folk(): u.water = maxf(u.water, 60)
		var was := {}; for u in s.units: was[u.id] = Vector2i(u.pos)
		s.step(0.1)
		for e in s.events: if e.e == "say": says[e.key] = says.get(e.key, 0) + 1
		s.events.clear()
		for u in s.units:
			if not u.alive: continue
			if u.kind in ["pig", "sheep"]: var b := s.site(u.home); if b == null or not Rect2i(b.tile, Vector2i(b.w, b.h)).has_point(Vector2i(u.pos)): out += 1
			if u.kind in ["horse", "dog"] and u.inside >= 0: bedded[u.kind] = true; if not s.night() and s.frac() > 0.05 and s.frac() < 0.6: bad.append("%s slept in" % u.name)
			var a: Vector2i = was.get(u.id, Vector2i(u.pos)); if a != Vector2i(u.pos) and (a - Vector2i(u.pos)).length_squared() <= 2 and u.inside < 0 and s._a.through(a, Vector2i(u.pos)) and s._by_foot(a): cross += 1
		most = maxi(most, maxi(Farm.beasts(s, pens.sty).size(), Farm.beasts(s, pens.fold).size()))
	var coats := s.folk().filter(func(u): return u.coat).size(); var b := Sim.new(); var back: bool = b.restore(bytes_to_var(var_to_bytes(s.save()))); for i in 300: b.step(0.1)
	var fine: bool = s.tally.get("bacon", 0) >= 14 and s.tally.get("wool", 0) >= 3 and coats >= 3 and out == 0 and cross == 0 and bad.is_empty() and bedded.size() == 2 and most <= 5 and s.pets("horse").size() > h0 and s.pets("dog").size() > d0 and says.has("pig") and says.has("sheep") and says.has("coat") and back and b.folk().size() > 5
	print("%s bacon %d, wool %d, coats worn %d, most in a pen %d, got out %d, over fences %d, beds %s, horses %d->%d, dogs %d->%d, %s, %.2f ms/step\n     %s / %s / %s / %s" % ["ok  " if fine else "FAIL", s.tally.get("bacon", 0), s.tally.get("wool", 0), coats, most, out, cross, bedded.keys(), h0, s.pets("horse").size(), d0, s.pets("dog").size(), bad.slice(0, 3), (Time.get_ticks_msec() - ms) / 5400.0, Farm.about(s, pens.sty), Farm.about(s, pens.fold), Farm.about(s, pens.stable), Farm.about(s, pens.kennel)]); quit()
