extends SceneTree
## A new village with wells and food: does anybody go thirsty? E SEED
func _init() -> void:
	var dead := 0; var low := {}; var out := ""; var ago := {}
	for sd in 3:
		seed(4); var s := Sim.new(); s.new_game(3, 7 + sd * 3 + int(OS.get_environment("SEED")), true, true); s.gold = 3000; s.era = int(OS.get_environment("E"))
		for i in 6: s.step(0.1)
		for k in ["pasture", "coop", "coop", "field", "bakery"]:
			s.wood = 999; s.stone = 999
			for i in 1600: var t := Vector2i(s.start + Vector2.from_angle(i * 2.4) * 0.5 * sqrt(i)); if s.can_place(k, t) == "": s._put(k, t, true).style = s.era; break
		for i in 12: s._folk(i % 2 == 0, s._free_near(s.start)).age = 24.0
		for t in 4800:
			for u in s.folk(): u.food = maxf(u.food, 50)
			s.step(0.1)
			for v in s.events:
				if v.e == "note" and "thirst" in v.text: dead += 1; out += " " + v.text
			s.events.clear()
			for u in s.folk(): if u.water < 8: var k: String = "%s w%d in%d j%.0f" % [u.task.get("k", "-"), int(u.water / 4) * 4, u.inside, s.bodies.jam.get(u.id, 0.0) if "bodies" in s else 0.0]; low[k] = low.get(k, 0.0) + 0.1
		out += " | wells %d people %d" % [s.of("well").size(), s.folk().size()]
	var l := low.keys(); l.sort_custom(func(a, b): return low[a] > low[b]); print("dead of thirst %d %s  very thirsty seconds: %s" % [dead, out, l.slice(0, 9).map(func(k): return "%s=%.0f" % [k, low[k]])]); quit()
