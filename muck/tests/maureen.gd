extends "res://tests/hands.gd"
## Maureen, with a real mouse or a real finger: sent for, bolts, tempted or chased, saved half way, and the King's letter
func run(n: int, until: Callable) -> void:
	for i in n:
		m.sim.step(0.1)
		for e in m.sim.events: m._event(e)
		m.sim.events.clear()
		if until.call(): break
	await rest()
func begin() -> void:
	await press("Play"); m.ui("old_letters"); await rest(5); await tap(m.hud.root.find_children("*", "Button", true, false).filter(func(b): return b.size.x == 74 and not b.disabled)[0].get_global_rect().get_center()); await press("Begin")
	m.view.zoom = m.view.want_zoom; m.speed = 0
	for k in ["coop", "pasture"]:
		for i in 900: var t := Vector2i(m.sim.start + Vector2.from_angle(i * 2.4) * 0.45 * sqrt(i)); if m.sim.can_place(k, t) == "": m.sim._put(k, t, true); break
	m.sim.of("coop")[0].stock = 12
func _ready() -> void:
	get_window().size = Vector2i(390, 700) if finger else Vector2i(1280, 720); get_viewport().scaling_3d_scale = 0.25
	for how in ["eggs", "dog"]:
		for k in ["user://muck.save", "user://muck.save.old"]: if FileAccess.file_exists(k): DirAccess.remove_absolute(k)
		m = load("res://main.tscn").instantiate(); add_child(m); await rest(); await begin(); var s: Sim = m.sim; var her: U = Maureen.cow(s)
		ok("%s: she is here, crowned, not a goal met" % how, her != null and her.look == 100 and s.goal_text(["maureen", 1])[1] == 0)
		await tap(m.hud.goals.get_child(0).get_global_rect().get_center()); await rest(5); await tap(m.hud.goals.get_child(1).get_global_rect().get_center()); await rest(20); ok("tap People and it says why: %s" % [s.growth()], m.hud.tab == "grow" and "Dawn in" in m.hud.live.dawn.text); m.ui("close"); await rest()
		var u: U = s.grown()[0]; u.pos = s.start + Vector2(1, 3); u.inside = -1; her.pos = s.start + Vector2(-3, 4); her.wait = 30.0; m.go(s.start + Vector2(-1, 3)); await still()
		await tap(at(u.pos, 0.5)); if not u.id in m.picked: m.pick([u.id]); await rest()
		await tap(at(her.pos, 0.5)); ok("sent for her: %s" % u.task, u.task.get("k", "") == "herd" and u.task.u == her.id)
		await run(200, func(): return s.star.tries > 0); await rest(20); ok("she bolts and the two ways open", s.star.tries == 1 and m.picked == [her.id] and m.hud.live.has("eggs")); print("     ", m.hud.live.eggs_say.text, " / ", m.hud.live.dog_say.text)
		var milk: Site = s.of("pasture")[0]
		await press("Lay a trail of eggs" if how == "eggs" else "Send Summer"); ok("trying it", s.star.state == how)
		await run(25, func(): return false); m.save(); var kept: Dictionary = bytes_to_var(var_to_bytes(s.save())); var b := Sim.new(); ok("saved half way and back", b.restore(kept) and b.star == s.star and Maureen.cow(b).pos == her.pos)
		for i in 1200: b.step(0.1); if b.star.state == "in": break
		ok("the saved one still gets there", b.star.state == "in")
		await run(1200, func(): return s.star.state == "in"); ok("she is in", her.home == milk.id and s.tame() == 1); ok("it cost what it said: ate %d, eggs left %d, sulk %d" % [s.star.ate, s.of("coop")[0].stock, s.star.sulk], (s.star.ate > 0 and s.star.sulk == 0) if how == "eggs" else s.star.sulk > 0)
		for i in 40: await get_tree().create_timer(0.2).timeout; if m.hud.modal: break
		ok("the King writes", m.hud.modal != null); var g: int = s.gold
		await press("Keep Maureen" if how == "eggs" else "Send her back "); ok("answered: %s" % s.star.answer, m.hud.modal == null and s.goal_text(["maureen", 1])[1] == 1 and s.tame() == (1 if how == "eggs" else 0) and s.gold == g + (0 if how == "eggs" else 90))
		m.queue_free(); await rest()
	# a village from before she came
	var o := Sim.new(); o.new_game(0); var d := o.save(); d.erase("star"); d.units = d.units.filter(func(q): return q.name != "Maureen"); var p := Sim.new(); ok("an old village loads without her", p.restore(d) and p.star.is_empty() and p.goal_text(["maureen", 1])[1] == 1)
	for i in 300: p.step(0.1)
	var late := Sim.new(); late.new_game(0); late.star.state = "in"; late.star.how = "eggs"; var mc := Maureen.cow(late); mc.home = 9999
	var back := Sim.new(); back.restore(bytes_to_var(var_to_bytes(late.save()))); var post := false
	for i in 120: Maureen.live(back, Maureen.cow(back), 0.1)
	for e in back.events: post = post or e.e == "maureen"
	ok("shut the game before the letter and it still comes", post)
	Maureen.cow(back).alive = false; ok("no Maureen, no matter", back.goal_text(["maureen", 1])[1] == 1)
	var none := Sim.new(); none.new_game(0); for w in none.sites: w.stock = 0
	Maureen.cow(none).home = -1; ok("no pasture, no eggs: says so. %s / %s" % [Maureen.cannot(none, "eggs"), Maureen.attempt(none, "dog")], none.star.state == "loose")
	print("FAILED %d" % bad if bad else "all good"); get_tree().quit(bad)
