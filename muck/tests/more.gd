extends "res://tests/wed.gd"
## Pigs, sheep, stables and kennels, with a real mouse or a real finger
func open_game() -> Sim:
	get_window().size = Vector2i(390, 700) if finger else Vector2i(1280, 720); get_viewport().scaling_3d_scale = 1.0 if OS.has_environment("OUT") else 0.25
	if FileAccess.file_exists("user://endless.save"): DirAccess.remove_absolute("user://endless.save")
	m = load("res://main.tscn").instantiate(); add_child(m); await rest(); await press("Endless"); await rest(20)
	if m.hud.modal: await press("Begin")
	m.speed = 0; m.sim.gold = 5000; m.sim.wood = 300; m.sim.stone = 300; m.view.zoom = m.view.want_zoom; return m.sim
func clear(p: Vector2, me: U = null) -> void: for q in m.sim.units: if q != me and not q.kind in ["pig", "sheep"] and q.pos.distance_to(p) < 5.0: q.pos = m.sim._free_near(m.sim.start + Vector2(-10, -8)); m.sim._task(q, {}); q.path = []
func look(b: Site) -> String:
	clear(b.mid()); for q in m.sim.units: if q.kind in ["pig", "sheep"] and q.home == b.id: q.pos = b.mid() + Vector2(1.5, 1.0); q.wait = 9.0
	await run(1, func(): return false); m.pick([]); m.ui("close"); m.go(b.mid()); await still(); await tap(at(b.mid() + Vector2(0, 0.3), 0.2)); await rest(20); await get_tree().create_timer(0.4).timeout; return m.hud.live.about.text if m.hud.live.has("about") and m.site_id == b.id else "(no panel)"
func send(u: U, p: Vector2) -> void:
	clear(p, u); m.pick([]); u.pos = m.sim._free_near(p + Vector2(1, 4)); m.go(p); await run(1, func(): return false); await still(); m.pick([u.id]); m.ui("close"); m.pick([u.id]); await rest(); for c in m.hud.news.get_children(): c.free()      # a notice up there would take the tap, as it should
	await tap(at(p, 0.3))
func _ready() -> void:
	var s: Sim = await open_game()
	for k in ["sty", "fold", "stable", "kennel"]:      # out of the menu, on to the ground, built by hand
		var t := Vector2i(-1, -1)
		for i in 2600: var q := Vector2i(s.start + Vector2.from_angle(i * 2.4) * 0.5 * sqrt(i)); if s.can_place(k, q) == "": t = q; break
		m.ui("place", k); m.go(Vector2(t) + Vector2(D.B[k].w, D.B[k].h) * 0.5); await still(); await tap(at(Vector2(t) + Vector2(D.B[k].w, D.B[k].h) * 0.5)); if finger: await press("Build here") if words().contains("Build here") else m.ui("confirm")
		ok("%s goes down" % k, s.of(k, false).size() == 1); if s.of(k, false).is_empty(): continue
		var b: Site = s.of(k, false)[0]; b.work = 99; s._finish(b); await rest(); var w: String = await look(b); ok("%s says: %s" % [k, w], w.length() > 20 and not w.begins_with("(no"))
	var u: U = s.grown()[0]; var c: U = Farm.beasts(s, s.of("fold")[0])[0]; c.ready = 1.0; c.pos = s.of("fold")[0].mid(); c.wait = 60.0
	await send(u, c.pos); ok("sent to clip: %s" % u.task, u.task.get("k", "") == "shear"); ok("clipped", await run(400, func(): return c.ready < 0.5)); ok("a coat on the peg", s.of("fold")[0].raw >= 1)
	u.coat = false; await send(u, c.pos); ok("sent for a coat: %s" % u.task, u.task.get("k", "") == "coat"); ok("and wears it", await run(300, func(): return u.coat)); await rest(10); ok("you can see it", m.view.puppets[u.id].sig.begins_with("wool"))
	var pig: U = Farm.beasts(s, s.of("sty")[0])[0]; pig.pos = s.of("sty")[0].mid(); pig.wait = 60.0; pig.ready = 0.2
	await send(u, pig.pos); ok("only two pigs, so feed them: %s" % u.task, u.task.get("k", "") == "feed"); await run(300, func(): return pig.ready > 0.45); ok("fed", pig.ready > 0.45)
	Farm.add(s, s.of("sty")[0]); for q in Farm.beasts(s, s.of("sty")[0]): q.ready = 1.0; q.calf = 0
	await send(u, pig.pos); ok("three, so bacon: %s" % u.task, u.task.get("k", "") == "bacon"); ok("bacon", await run(400, func(): return s.of("sty")[0].stock > 0) and Farm.beasts(s, s.of("sty")[0]).size() == 2)
	print("FAILED %d" % bad if bad else "all good"); get_tree().quit(bad)
