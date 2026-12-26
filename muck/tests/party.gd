extends "res://tests/more.gd"
## A picture of one of the days worth having, in a village somebody has saved. SAVE=file DAY=xmas|pub OUT=folder SIZE=1280x720 INTO=seconds in
func _ready() -> void:
	RenderingServer.render_loop_enabled = false
	var f := FileAccess.open("user://endless.save", FileAccess.WRITE); f.store_buffer(FileAccess.get_file_as_bytes(OS.get_environment("SAVE"))); f.close()
	var z := OS.get_environment("SIZE").split("x"); get_window().size = Vector2i(int(z[0]), int(z[1]))
	m = load("res://main.tscn").instantiate(); add_child(m); await rest(); await press("Endless"); await rest(20)
	while m.hud.modal: m.hud.modal.queue_free(); m.hud.modal = null
	m.speed = 0; var s: Sim = m.sim; var k := OS.get_environment("DAY"); var into := float(OS.get_environment("INTO")) if OS.has_environment("INTO") else 12.0
	var c := s.start; s.caller = {}
	if k == "pub":
		s.time = ceilf(s.time / D.YEAR) * D.YEAR + 135.0
		for i in 2600: var t := Vector2i(s.start + Vector2.from_angle(i * 2.4) * 0.5 * sqrt(i)); s.wood = 999; s.stone = 999; if s.can_place("pub", t) == "": var b := s._put("pub", t, true); b.style = s.era; c = Vector2(b.door()); break
		var all := s.folk().filter(func(u): return Pub.may(u) and u.job == ""); all.sort_custom(func(a, b): return a.pos.distance_to(c) < b.pos.distance_to(c))
		for i in mini(9, all.size()): var u: U = all[i]; u.food = 95; u.water = 95; u.pos = s._free_near(c + Vector2(0, 2)); u.path = []; s._task(u, {"k": "outing", "b": s.at(Vector2i(c) + Vector2i(0, -1)).id if i < 5 else -1} if i < 5 else {"k": "merry", "n": 0.0}); u.merry = 50.0 if i >= 5 else 0.0
		into = 8.0
	else: s.time = ceilf(s.time / D.YEAR) * D.YEAR + Feast.when(Feast.of(k)) - 1.0
	for i in 12: s.step(0.1)
	if k != "pub": c = s.feast.at if s.feast.size() and s.feast.at.x >= 0 else s.start; print(k, " at ", c)
	m.go(c); m.view.want_zoom = 24.0 if k == "newyear" else 14.0; m.speed = 1; m.view.focus = c
	for i in int(into * 10): s.step(0.1); if i < into * 10 - 16: s.events.clear()
	m.speed = 1; await rest(int(OS.get_environment("REST")) if OS.has_environment("REST") else 90); RenderingServer.render_loop_enabled = true; await rest(5); await RenderingServer.frame_post_draw; get_viewport().get_texture().get_image().save_png("%s/p_%s.png" % [OS.get_environment("OUT"), k]); get_tree().quit()
