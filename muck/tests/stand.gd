extends SceneTree
## A soldier a long way from the post he was sent out from, his order finished, and one enemy walks up. Does he hit it?
func _init() -> void:
	for kind in ["raider", "wolf"]:
		for away: float in [5.0, 25.0]:
			seed(4); var s := Sim.new(); s.new_game(3, 11, true, true); s.era = 0; s.time = 720.0; for i in 6: s.step(0.1)
			s.raid_t = 1e9; s.war = {"next": 1e9, "n": 0, "told": false, "on": false, "took": 0, "gold": 0, "fell": 0}; s.caller = {}
			var hold := s._free_near(s.start + Vector2(0, 3)); var p := Vector2(-1, -1)
			for i in 4000: var q := s.start + Vector2.from_angle(randf() * TAU) * away; if s.open(Vector2i(q)) and s._reach(q, s.start): p = q; break
			var u := s._folk(false, p); u.pos = p; u.age = 24.0; u.job = "soldier"; u.hp = u.top(); u.food = 95; u.water = 95; u.hold = hold; s._reveal(p, 9)
			var b := s._spawn(kind, s._free_near(p + Vector2(1, 0))); b.task = {"k": "guard"} if kind == "raider" else {}; if kind == "raider": s._spawn("camp", p + Vector2(3, 0))
			var hits := 0; var t := 0; var p0 := u.pos
			while t < 600 and u.alive and b.alive: s.step(0.1); t += 1; hits += s.events.filter(func(e): return e.e == "strike" and e.id == u.id).size(); s.events.clear()
			print("%s, %.0f tiles from his post: he struck %d times in %.0f s; soldier %s, %s %s" % [kind, p0.distance_to(hold), hits, t / 10.0, "%d of 150" % u.hp if u.alive else "DEAD", kind, "%d hp" % b.hp if b.alive else "dead"])
	quit()
