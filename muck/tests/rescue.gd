extends SceneTree
func _init() -> void:
	var s := Sim.new(); seed(4); s.restore(FileAccess.open(OS.get_environment("SAVE"), FileAccess.READ).get_var()); var i := 0; var dead := 0
	for u in s.folk(): i += 1; if i % 2: u.water = 0.0; u.food = 0.0; u.hp = 8.0
	for t in 1200:
		s.step(0.1)
		for v in s.events: if v.e == "note" and ("thirst" in v.text or "starved" in v.text): dead += 1
		s.events.clear()
	print("half of %d at death's door; two days later %d dead, still parched %d" % [i, dead, s.folk().filter(func(u): return minf(u.water, u.food) < 10).size()]); quit()
