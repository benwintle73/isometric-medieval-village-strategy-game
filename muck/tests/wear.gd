extends "res://tests/scene.gd"
## What they wear, age by age, close up: the same ten people each time
func _ready() -> void:
	await begin(); s.units = s.units.filter(func(u): return u.kind != "folk"); s.dice.seed = 5
	for i in 12: var u := s._folk(i % 2 == 0, s.start); u.age = 26.0 if i < 8 else (66.0 if i < 10 else 8.0); u.look = 37 * i + 11 * (i % 5) + 3
	for y in range(-14, 15): for x in range(-14, 15): var t := Vector2i(s.start) + Vector2i(x, y); if s.res_at(t) != "": s.terrain[t.y * D.S + t.x] = Sim.GRASS
	s.sites.clear(); v.show_sim(s); v.refresh(0.1, 1.0)
	for e in range(int(OS.get_environment("E")) if OS.has_environment("E") else -2, 5):
		s.era = e; s.time = ceilf(Long.age(e).from / D.AGE / D.DAY) * D.DAY + 18.0; var i := 0
		for u in s.folk(): u.pos = s.start + Vector2(i % 6 * 0.95 - 2.4 + (i / 6) * 0.45, 2.6 + (i / 6) * 1.25 - i % 6 * 0.0); u.face = Vector2(0.75, 1).normalized(); u.anim = "idle"; u.inside = -1; i += 1
		for u in s.units: if u.kind != "folk": u.pos = Vector2(3, 3)
		for j in 3: v.refresh(0.016, 0.0)
		await snap("era%d" % (e + 2), s.start + Vector2(0.2, 2.9), 5.6)
		if OS.has_environment("NEAR"):
			var fs := s.folk(); if e == 1: for q in fs: if q.girl: q.look = 22; for j in 3: v.refresh(0.016, 0.0)
			await snap("near%d" % (e + 2), s.start + Vector2(0.6, 3.1), 3.6)
	get_tree().quit()
