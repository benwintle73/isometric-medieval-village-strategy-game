extends "res://tests/maureen.gd"
## The first two minutes, by mouse or by finger, doing only what the arrow and the button say. OUT= for pictures
## The hint is looked at afresh now and then, by the clock, and a test runs faster than one
func hint(f: Callable) -> void:
	for i in 40: if not f.call(): await get_tree().create_timer(0.05).timeout
func snap(n: String) -> void:
	if not OS.has_environment("OUT"): return
	RenderingServer.render_loop_enabled = true; await rest(5); await RenderingServer.frame_post_draw; get_viewport().get_texture().get_image().save_png("%s/%s.png" % [OS.get_environment("OUT"), n]); RenderingServer.render_loop_enabled = false
func begin() -> void:
	await press("Play"); await tap(m.hud.root.find_child("N101", true, false).get_global_rect().get_center()); await rest(5); await press("Begin")
	m.view.zoom = m.view.want_zoom; m.speed = 0
func _ready() -> void:
	RenderingServer.render_loop_enabled = false
	get_window().size = Vector2i(390, 844) if finger else Vector2i(1280, 720); get_viewport().scaling_3d_scale = 1.0 if OS.has_environment("OUT") else 0.25
	for k in ["user://muck.save", "user://muck.save.old", "user://muck.cfg", "user://campaign.json", "user://campaign.json.old"]: if FileAccess.file_exists(k): DirAccess.remove_absolute(k)
	m = load("res://main.tscn").instantiate(); add_child(m); await rest(); await begin(); var s: Sim = m.sim; var her: U = Maureen.cow(s); await still(); await rest(20)
	ok("first of all: %s" % m.hud.hint.text, m.hud.aim != null and m.hud.aim.kind == "folk" and m.hud.aim.name in m.hud.hint.text); ok("goals: %s" % m.hud._near(s.m().goal, 0), "People 4/7" in m.hud._near(s.m().goal, 0) and "Cows 0/4" in m.hud._near(s.m().goal, 0)); await snap("1_first")
	var u: U = m.hud.aim; await tap(m.hud.hint.get_global_rect().get_center()); await still(); await tap(at(u.pos, 0.5)); await rest(20); await hint(func(): return m.hud.aim == her)
	ok("picked %s, then: %s" % [m.picked, m.hud.hint.text], m.hud.aim == her and "Maureen" in m.hud.hint.text); await snap("2_her")
	if m.hud.aim != her: m.pick([u.id]); await rest(20)
	m.go(her.pos); await still(); await tap(at(her.pos, 0.5)); await rest(20)
	for i in 200: if m.hud.aim != null: await rest(1)      # the hint is looked at afresh now and then, by the clock
	ok("sent, with no pasture: %s" % u.task, u.task.get("k", "") == "herd" and u.task.u == her.id and m.hud.aim == null)
	await run(400, func(): return s.star.tries > 0); await rest(12); ok("snubbed", s.star.tries == 1 and her.lure < 0); await snap("3_no"); m.ui("close"); await rest(25); await hint(func(): return "pasture" in m.hud.hint.text)
	ok("so then: %s" % m.hud.hint.text, "pasture" in m.hud.hint.text); await press(m.hud.hint.text); await still(); await rest(20); await snap("4_place")
	ok("it says what it costs: %s" % [m.hud.live.bill.map(func(q): return [q[2], q[3]])], m.hud.tab == "place" and m.hud.live.bill.size() == 2 + int(D.B.pasture.stone > 0))
	if not finger: m.ghost_float = m._spot_for("pasture"); var h := InputEventMouseMotion.new(); h.position = at(m.ghost_float); h.global_position = h.position; Input.parse_input_event(h); await rest(20)
	ok("and what to do: %s" % m.hud.live.err.text, "press Build" in m.hud.live.err.text if finger else "Click the ground" in m.hud.live.err.text)
	var g := m.view.on_screen(Vector3(m.ghost.x + D.B.pasture.w * 0.5, 0, m.ghost.y + D.B.pasture.h * 0.5)) as Vector2; ok("clear of the panel", g.y + 20 < m.hud.sheet.position.y)
	if finger: await press("Build here")
	else: await tap(at(m.ghost_float))
	ok("down it goes", s.of("pasture", false).size() == 1); await run(600, func(): return s.of("pasture").size() == 1); m.ui("close"); await rest(25); print("     ", m.hud.hint.text)
	for i in 900: var t := Vector2i(s.start + Vector2.from_angle(i * 2.4) * 0.45 * sqrt(i)); if s.can_place("coop", t) == "": s._put("coop", t, true); break
	var c: Site = s.of("coop")[0]; c.stock = 0; c.raw = 0.0; m.speed = 3; m.pick_site(c); await rest(30); await hint(func(): return "First egg" in m.hud.live.about.text); ok("when there will be an egg: %s" % m.hud.live.about.text, "First egg in about" in m.hud.live.about.text); m.speed = 0
	Maureen.fenced(s, her, s.of("pasture")[0]); s.star.how = "eggs"; s.events.clear(); m.ui("close"); m.hud.maureen_letter(); await rest(12); await snap("5_letter")
	await press("Keep Maureen" if finger else "Send her back "); await rest(5); ok("remembered: %s" % m.her, m.her == ("keep" if finger else "give")); m.unlocked = 1; m.start(1); await rest(10); var n: Sim = m.sim
	ok("and it follows you: gold %d, %s" % [n.gold, Maureen.cow(n)], (n.gold == 300 and Maureen.cow(n) != null) if finger else (n.gold == 360 and Maureen.cow(n) == null)); for i in 600: n.step(0.1); n.events.clear()
	var r := Sim.new(); ok("saved and back", r.restore(bytes_to_var(var_to_bytes(n.save()))) and r.star == n.star)
	print("FAILED %d" % bad if bad else "all good"); get_tree().quit(bad)
