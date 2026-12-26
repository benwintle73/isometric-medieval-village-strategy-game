extends SceneTree
## At death's door with nothing in either: 3 cases, 12 people beside plenty, or with no supply at all
func _init() -> void:
	for what in [["food"], ["water"], ["food", "water"], ["none"]]:
		for far in [0, 1]:
			var s := Sim.new(); seed(4); s.new_game(3, 103, false, true); for i in 10: s.step(0.1)
			var c: Site = s.of("coop")[0]; c.stock = 0 if what[0] == "none" else 90; var ids: Array = []
			for i in 6:
				var u: U = s.folk()[i]
				if not far: u.pos = Vector2(c.door()) + Vector2(0.5, 0.5)
				s._task(u, {})
				for q in (["food"] if what[0] == "none" else what): u.set(q, 0.0)
				u.hp = 2.5; ids.append(u.id)
			s.famine = s.time + 1.0; var out: Array = []; var spare := 0.0
			for t in 3000:
				if what[0] == "none": for k in s.sites: if k.type != "well": k.stock = 0
				s.step(0.1)
				for v in s.events: if v.e == "note" and ("starved" in v.text or "thirst" in v.text): var w: U = null; out.append("%.0fs %s" % [t / 10.0, v.text.left(40)])
				s.events.clear()
				for i in ids: var u := s.unit(i); if u: spare = maxf(spare, u.task.get("brink", 0.0))
			print(what, " far " if far else " beside ", " alive of 6 after 300 s: ", ids.filter(func(i): return s.unit(i) != null).size(), " longest brink %.0f" % spare, " ", out)
	quit()
