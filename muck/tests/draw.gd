extends "res://tests/more.gd"
func shot(n: String) -> void:
	if not OS.has_environment("OUT"): return
	RenderingServer.render_loop_enabled = true; await rest(5); await RenderingServer.frame_post_draw; get_viewport().get_texture().get_image().save_png("%s/%s%s.png" % [OS.get_environment("OUT"), n, "_f" if finger else ""]); RenderingServer.render_loop_enabled = false
## Rivers and bridges, drawn with a real mouse or a real finger
func drag(a: Vector2, b: Vector2) -> void:
	var f := get_viewport().get_final_transform(); a = f * a; b = f * b
	for i in 14:
		var p := a.lerp(b, clampf((i - 1) / 11.0, 0, 1)); var last := i == 13
		if finger:
			if i == 0 or last: var e := InputEventScreenTouch.new(); e.index = 0; e.position = p; e.pressed = not last; Input.parse_input_event(e)
			else: var e := InputEventScreenDrag.new(); e.index = 0; e.position = p; Input.parse_input_event(e)
		elif i == 0 or last:
			var h := InputEventMouseMotion.new(); h.position = p; h.global_position = p; Input.parse_input_event(h)
			var e := InputEventMouseButton.new(); e.button_index = MOUSE_BUTTON_LEFT; e.position = p; e.global_position = p; e.pressed = not last; Input.parse_input_event(e)
		else: var h := InputEventMouseMotion.new(); h.position = p; h.global_position = p; h.relative = (b - a) / 11.0 if i > 1 else Vector2.ZERO; h.button_mask = MOUSE_BUTTON_MASK_LEFT; Input.parse_input_event(h)
		await rest(2)
	await rest()
func hush() -> void:
	for n in m.hud.news.get_children(): n.free()
	await rest(2)
func _ready() -> void:
	var s: Sim = await open_game(); var c := Vector2i(-1, -1)
	for i in 2600:      # a clear strip
		var q := Vector2i(s.start + Vector2.from_angle(i * 2.4) * 0.5 * sqrt(i)); var good := true
		for y in range(-1, 2): for x in range(-3, 4): var t := q + Vector2i(x, y); if River.why(s, t, "dig") != "" or s.res_at(t) != "" or s.ground(t) == Sim.WATER: good = false
		if good: c = q; break
	ok("room for a river", c.x > 0)
	for u in s.units: if u.pos.distance_to(Vector2(c)) < 6: u.pos = s._free_near(s.start + Vector2(-8, 6))
	m.ui("tab", "build"); m.hud.open_build("Land"); await rest(); var card = m.hud.root.find_child("River", true, false); ok("the River button is in the Build menu", card != null); await tap(card.get_global_rect().get_center()); await rest(); ok("it opens", m.river == "dig")
	m.go(Vector2(c) + Vector2(0.5, 0.5)); await still(); for n in m.hud.news.get_children(): n.free()
	var f0: Vector2 = m.view.want_focus; await drag(at(Vector2(c) + Vector2(-1.5, 0.5), 0.0), at(Vector2(c) + Vector2(2.5, 0.5), 0.0))
	ok("drawn %d tiles" % s.digs.size(), s.digs.size() >= 4 and s.digs.keys().all(func(t): return t.y == c.y)); ok("and the view stayed put", f0.distance_to(m.view.want_focus) < 0.05)
	await rest(20); await shot("r1_drawn"); var one: Vector2i = s.digs.keys()[0]; await tap(at(Vector2(one) + Vector2(0.5, 0.5), 0.0)); ok("a tap takes one off", not s.digs.has(one)); await tap(at(Vector2(one) + Vector2(0.5, 0.5), 0.0)); ok("and puts it back", s.digs.has(one))
	ok("they dig it", await run(1500, func(): return s.digs.is_empty())); ok("brown until it meets water", s.beds.size() == s.dug.size() or River.fed(s, one)); await rest(4); await shot("r2_bed")
	var day := s.day()
	for i in 24:
		s.time = (day + i) * D.DAY + 18.0
		if River.rain(s) > 0.9: break
	m.speed = 0; await rest(4); ok("it rains", River.rain(s) > 0.9 and m.hud.wetter.visible); await shot("r3_rain")
	for i in 200: River.flow(s, 0.3)
	await rest(12); ok("the rain fills it", s.beds.is_empty()); await shot("r4_full"); var wet: Array = s.dug.keys().filter(func(t): return s.ground(t) == Sim.WATER); ok("%d wet" % wet.size(), wet.size() >= 3)
	for u in s.units: if u.pos.distance_to(Vector2(c)) < 6: u.pos = s._free_near(s.start + Vector2(-8, 6))
	await press("Bridge"); ok("bridges", m.river == "bridge"); for n in m.hud.news.get_children(): n.free()
	wet.sort(); var mid := func(t: Vector2i) -> Vector2: return at(Vector2(t) + Vector2(0.5, 0.5), 0.0)
	var a: Vector2i = wet[1]; var b: Vector2i = wet[-1]; s.wood = 200
	m.go(Vector2(a) + Vector2(0.5, 0.5)); await still(); await tap(mid.call(a)); ok("one asked for, and picked", s.digs.get(a, "") == "bridge" and s.digs.size() == 1 and m.bridge == a); await shot("b1_asked")
	await run(900, func(): return s.digs.is_empty()); ok("built, bank to bank", Span.whole(s, a) == [a] and s.turns[a] == 1 and s.terrain.count(Sim.BRIDGE) == 1); await hush(); await rest(6); await shot("b2_built")
	await press("Turn"); ok("turned", s.turns[a] == 0 and Span.whole(s, a).size() == wet.size()); await press("Turn"); ok("and back", s.digs.is_empty() and s.turns[a] == 1 and Span.whole(s, a) == [a]); await hush()
	await press("Move"); ok("moving", m.moving); await tap(mid.call(b)); ok("told to move", s.digs.get(a, "") == "down" and s.digs.get(b, "") == "bridge" and m.bridge == b); await run(1200, func(): return s.digs.is_empty()); ok("moved", s.ground(a) == Sim.WATER and s.ground(b) == Sim.BRIDGE); await hush()
	var f1: Vector2 = m.view.want_focus; await drag(mid.call(b), mid.call(a)); ok("dragged back", s.digs.get(b, "") == "down" and s.digs.get(a, "") == "bridge" and f1.distance_to(m.view.want_focus) < 0.05); await rest(4); await shot("b3_dragged"); await run(1200, func(): return s.digs.is_empty()); ok("there again", Span.whole(s, a) == [a]); await hush()
	await press("Wider"); await run(900, func(): return s.digs.is_empty()); ok("wider", Span.whole(s, a).size() == 2); await rest(6); await shot("b4_wide"); await press("Narrower"); await run(900, func(): return s.digs.is_empty()); ok("narrower", Span.whole(s, a).size() == 1); await hush()
	m.ui("close"); await rest(); ok("put away", m.river == ""); m.speed = 0
	for u in s.units: if u.pos.distance_to(Vector2(a)) < 6: u.pos = s._free_near(s.start + Vector2(-8, 6))
	await rest(20); await tap(mid.call(a)); m.speed = 1; ok("a tap on it opens it", m.river == "bridge" and m.bridge == a)
	await press("Remove"); ok("told to go", s.digs.get(a, "") == "down"); await tap(mid.call(a)); await press("Keep it"); ok("kept", s.digs.is_empty() and s.ground(a) == Sim.BRIDGE); await press("Remove"); await run(900, func(): return s.digs.is_empty()); ok("gone", s.ground(a) == Sim.WATER and s.terrain.count(Sim.BRIDGE) == 0); await hush()
	var f2: Vector2 = m.view.want_focus; await drag(at(Vector2(c) + Vector2(-1.5, 2.5), 0.0), at(Vector2(c) + Vector2(1.5, 2.5), 0.0)); ok("dragging the ground moves the view", f2.distance_to(m.view.want_focus) > 0.5 and s.digs.is_empty())
	await press("Fill in"); ok("filling", m.river == "fill"); m.go(Vector2(c) + Vector2(0.5, 0.5)); await still(); for n in m.hud.news.get_children(): n.free()
	await drag(at(Vector2(c) + Vector2(-1.5, 0.5), 0.0), at(Vector2(c) + Vector2(2.5, 0.5), 0.0)); await run(1500, func(): return s.digs.is_empty()); ok("all dry again", s.dug.is_empty())
	print("FAILED %d" % bad if bad else "all good"); get_tree().quit(bad)
