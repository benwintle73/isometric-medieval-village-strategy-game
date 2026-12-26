extends "res://tests/more.gd"
## The Folly: put down, paid for a storey at a time, built by hand, topped, saved and got back
func _ready() -> void:
	var s: Sim = await open_game(); s.caller = {}; s.call_t = 1e9; s.raid_t = 1e9; s.gold = 60000; s.wood = 900; s.stone = 900
	var t := Vector2i(-1, -1)
	for i in 4000: var q := Vector2i(s.start + Vector2.from_angle(i * 2.4) * 0.5 * sqrt(i)); if s.can_place("folly", q) == "": t = q; break
	m.ui("place", "folly"); m.go(Vector2(t) + Vector2(1.5, 1.5)); await still(); await tap(at(Vector2(t) + Vector2(1.5, 1.5))); if finger: await press("Build here") if words().contains("Build here") else m.ui("confirm")
	ok("it goes down", s.of("folly", false).size() == 1); if s.of("folly", false).is_empty(): get_tree().quit(); return
	var b: Site = s.of("folly", false)[0]; b.work = 99; s._finish(b); await rest(5); ok("only one of them", s.can_place("folly", t + Vector2i(6, 6)) != "")
	for i in Folly.COST.size():
		s.era = [-2, -1, 0, 1, 2, 3][i]; var g := s.gold; m.ui("close"); m.hud.open_site(b); await rest(8); await press("Next storey  %d" % Folly.COST[i]); await rest(3)
		ok("storey %d paid for: %d" % [i + 1, g - s.gold], g - s.gold == Folly.COST[i] and b.sow and b.tiers.size() == i + 1); ok("and no paying twice", Folly.add(s, b) != "" and b.tiers.size() == i + 1)
		var n := 0
		while b.sow and n < 9000: s.step(0.1); s.events.clear(); s.raid_t = 1e9; s.caller = {}; n += 1; for u in s.folk(): u.food = 90; u.water = 90
		s.gold = maxi(s.gold, 30000); s.wood = 900; s.stone = 900; ok("built by hand in %d seconds" % (n / 10), not b.sow and b.hp == D.B.folly.hp)
	ok("a pile of history: %s" % [b.tiers], b.tiers == [-2, -1, 0, 1, 2, 3]); ok("no higher", Folly.add(s, b) != ""); m.ui("close"); m.hud.open_site(b); await rest(8)
	var glad := Folly.pride(s); await press("The King"); await rest(5); ok("the King is on it: %s" % b.top, b.top == "king" and Folly.pride(s) > glad)
	var n2 := 0; for i in 250: s.step(0.1); n2 += s.events.filter(func(e): return e.e == "rocket").size(); s.events.clear()
	ok("%d fireworks, and then they stop" % n2, n2 > 8 and b.raw <= 0)
	var r := Sim.new(); ok("it is saved", r.restore(bytes_to_var(var_to_bytes(s.save()))) and r.of("folly")[0].tiers == b.tiers and r.of("folly")[0].top == "king")
	m.view.slow = 0.0; await rest(20); ok("and drawn: %d parts" % m.view.builds[b.id].node.get_child_count(), m.view.builds[b.id].node.get_child_count() >= 8)
	print("FAILED %d" % bad if bad else "all good"); get_tree().quit(bad)
