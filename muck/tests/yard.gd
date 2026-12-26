extends "res://tests/scene.gd"
func _ready() -> void:
	await begin(); var b := {}
	for k in ["fold", "sty", "stable", "kennel", "hut", "hut", "coop"]: b[k] = put(k); if k != "hut" and k != "coop": Farm.open_(s, b[k])
	for i in 6: s._folk(i % 2 == 0, s._free_near(s.start)).age = 24.0
	for i in 2: Farm.add(s, b.fold); Farm.add(s, b.sty, i == 0)
	for i in s.grown().size(): s.grown()[i].coat = i % 2 == 0
	Farm.beasts(s, b.fold)[0].ready = 0.1; Farm.beasts(s, b.fold)[1].ready = 1.0
	v.show_sim(s); await run(60, func(): return false); await snap("1_fold", b.fold.mid(), 13); await snap("2_sty", b.sty.mid(), 13); await snap("3_stable", b.stable.mid(), 13); await snap("4_kennel", b.kennel.mid(), 13)
	var w: U = s.grown()[0]; await run(400, func(): return s.folk().any(func(u): return u.task.get("k", "") == "shear" and u.wait > 0.5)); var q := s.folk().filter(func(u): return u.task.get("k", "") == "shear"); if q.size(): w = q[0]
	await snap("5_shear", w.pos, 7); w = s.folk().filter(func(u): return u.coat and u.inside < 0)[0]; await snap("6_coat", w.pos, 6); get_tree().quit()
