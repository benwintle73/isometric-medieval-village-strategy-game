extends "res://tests/era.gd"
## Pictures of a busy moment, to see how much of the village is left to look at. OUT=folder WIDE=1 for a phone on its side
func _ready() -> void:
	var wide := OS.has_environment("WIDE"); get_window().size = Vector2i(844, 390) if wide else Vector2i(393, 795)
	m = load("res://main.tscn").instantiate(); add_child(m); await rest(); if not wide: m.hud.inset = 24.0
	if OS.has_environment("GOALS"): await goals("w" if wide else "t"); return
	m.ui("forever_new"); await rest(); await press("Begin"); await rest(3); for c in m.hud.root.get_children(): if c is Hud.Invent: c.t = 9.0
	await rest(5); var s: Sim = m.sim; s.jobs_done = 3; s.gold = 900
	for i in 4: s._folk(i % 2 == 0, s._free_near(s.start)).age = 24.0
	for i in 400: s.step(0.1)
	for i in s.fog.size(): s.fog[i] = 1
	s.fog_dirty = true; m.speed = 0; s.time = floorf(s.time / D.DAY) * D.DAY + 4.0; m.view.want_zoom = 30.0; m.go(m.middle()); await still()
	m.hud.say("Aunt Hemlock is at the hen house with an offer. Go and see what it is.", "coin"); m.hud.over.say(s.grown()[0].id, "I ate a worm. Then I ate his friend.", 60); m.hud.over.say(s.grown()[3].id, "Mind the cow.", 60); await rest(20); var tag := "w" if wide else "t"; await shot("1" + tag)
	m.ui("jobs"); await rest(8); await shot("2" + tag); m.ui("resume")
	var best := Vector2i(-1, -1)
	for i in 9000:
		var q := Vector2i(s.start + Vector2.from_angle(i * 2.4) * 0.5 * sqrt(i)); if s.ground(q) != Sim.WATER: continue
		if range(1, 6).all(func(k): return River.why(s, q + Vector2i(k, 0), "dig") == "" and s.res_at(q + Vector2i(k, 0)) == ""): best = q; break
	if best.x > 0:
		m.ui("river"); for k in range(1, 6): River.mark(s, best + Vector2i(k, 0), "dig")
		for k in range(2, 5): River.mark(s, best + Vector2i(k, 3), "dig")
		m.go(Vector2(best) + Vector2(3, 1)); m.view.want_zoom = 20.0; await still(); await rest(20); await shot("3" + tag); m.ui("close")
	get_tree().quit()
func goals(tag: String) -> void:
	m.ui("mission", 1); await rest(20); await press("Begin"); m.speed = 0; await rest(30); await shot("4" + tag); await tap(m.hud.goals.get_child(0).get_global_rect().get_center()); await rest(10); await shot("5" + tag); get_tree().quit()
