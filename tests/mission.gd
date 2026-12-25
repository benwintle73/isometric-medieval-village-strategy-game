extends Node
## The whole mission in the real window, start to ending page, by one of the two routes. ROUTE=bell|guard
var m
var slow := 0.0
func shot(n: String) -> void:
	for i in 3: await get_tree().process_frame
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png("user://%s.png" % n)
func _ready() -> void:
	var route := OS.get_environment("ROUTE")
	m = load("res://main.tscn").instantiate(); add_child(m)
	for i in 3: await get_tree().process_frame
	m.start_new(); m.resume(); m.set_speed(0)
	var bot = load("res://tests/bot.gd").new(); bot.s = m.sim
	var s: Sim = m.sim
	var want := [[1.3, "a"], [6.5, "b"], [9.5, "c"], [10.52, "d"], [10.72, "e"], [12.6, "f"], [15.76, "g"]]
	while s.result == "":
		m.speed = 0
		for i in 400:
			if s.result != "": break
			bot.think(route)
			if want.size() and s.time >= want[0][0] * 100: break
			s.step(0.1)
		await get_tree().process_frame
		if want.size() and s.time >= want[0][0] * 100:
			var w: Array = want.pop_front()
			if w[1] == "b": m.select([s.villagers[3].id])
			elif w[1] == "f": m.selection = []; m.sel_building = s.first("market").id
			else: m.selection = []; m.sel_building = -1
			if not s.creatures.is_empty(): m.look_at_p(s.creatures[0].pos + Vector2(0, -2)); m.world.zoom_goal = 14
			else: m.look_at_p(Vector2(15, 25)); m.world.zoom_goal = 15
			m.speed = 1
			for i in 14:
				var t0 := Time.get_ticks_usec()
				m._process(0.016)
				slow = maxf(slow, (Time.get_ticks_usec() - t0) / 1000.0) if i > 3 else slow
				await get_tree().process_frame
			await shot(route + "_" + w[1])
	print(route, " ", s.result, " ", s.result_why, " ", s.stats)
	print("script time a frame %.1f ms, draw calls %d, triangles %d" % [slow, RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME), RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_PRIMITIVES_IN_FRAME)])
	await get_tree().create_timer(1.6).timeout
	await shot(route + "_end")
	if route == "bell":
		m.keep_playing(); m.speed = 4
		for i in 20: await get_tree().process_frame
		print("another year: day %d, year %d, result '%s', time moves %s, bare furrows %s" % [s.day() + 1, s.year() + 1, s.result, s.time > 1600.0, bot.fields()[0].plots.any(func(p): return p.s == "bare" or p.s == "sown")])
	else:
		m.start_new(); await get_tree().process_frame
		print("again: day %d, %d alive, %d meals, result '%s'" % [m.sim.day() + 1, m.sim.starters_alive(), m.sim.total_meals(), m.sim.result])
	get_tree().quit()
