extends "res://tests/more.gd"
## Where the news goes on a phone, and a crowd that keeps out of each other. OUT=folder SIZE=390x844
func _ready() -> void:
	RenderingServer.render_loop_enabled = false
	var s: Sim = await open_game(); var z := OS.get_environment("SIZE").split("x"); get_window().size = Vector2i(int(z[0]), int(z[1])); await rest(20); m.hud.place_all(); m.speed = 3
	for i in 5: s._spawn("cow", s.start + Vector2(i * 0.3, 1)); s._pet("horse", s.start)
	await rest(400); m.go(s.start); for i in m.hud.news.get_children(): i.free()
	m.hud.queue.clear(); m.hud.say("New job from Chief Ug: The Chief has taken to baths of milk. Have 3 cows behind fences.", "good"); await rest(30); m.speed = 0
	if m.hud.modal: await press("Carry on"); m.speed = 0; m.hud.say("New job from Chief Ug: Have 3 cows behind fences."); await rest(10)
	var n: Rect2 = m.hud.news.get_child(0).get_global_rect()
	for c in [m.hud.top, m.hud.stores, m.hud.right, m.hud.goals, m.hud.mid, m.hud.dock, m.hud.hint, m.hud.when]: if c.visible and c.get_child_count(): ok("clear of %s %s %s" % [c.get_index(), n, c.get_global_rect()], not n.intersects(c.get_global_rect().grow(-1)))
	RenderingServer.render_loop_enabled = true; await rest(6); await RenderingServer.frame_post_draw; get_viewport().get_texture().get_image().save_png("%s/w%s.png" % [OS.get_environment("OUT"), OS.get_environment("SIZE")]); m.sim.larder = [31, 90]; m.sim.items = m.sim.items; for i in 90: m.sim._folk(i % 2 == 0, m.sim._free_near(m.sim.start))
	m.sim._plenty(); m.ui("larder"); await rest(30); await RenderingServer.frame_post_draw; get_viewport().get_texture().get_image().save_png("%s/l%s.png" % [OS.get_environment("OUT"), OS.get_environment("SIZE")]); ok("dates", Almanac.when(0) == "10,000 BC" and Almanac.when(30.0 / D.AGE + 0.05) == "2600 BC" and Almanac.year(66 / D.AGE) > 1066 and range(0, 9000).all(func(t): return Almanac.year(t) != 0 and Almanac.year(t + 1) >= Almanac.year(t)) and Almanac.short(D.YEAR * 299.5 / 365.0) == "25 Dec")
	print("FAILED %d" % bad if bad else "all good"); get_tree().quit(bad)
