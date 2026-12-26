extends "res://tests/hands.gd"
## Weddings, the hospital and Upgrade now, with a real mouse or a real finger
func run(n: int, until: Callable) -> bool:
	for i in n:
		for u in m.sim.folk(): u.food = maxf(u.food, 60); u.water = maxf(u.water, 60)
		m.sim.step(0.1)
		for e in m.sim.events: m._event(e)
		m.sim.events.clear()
		if until.call(): await rest(); return true
		if i % 30 == 0: await get_tree().process_frame
	await rest(); return false
func put(k: String) -> Site:
	for i in 1600: var t := Vector2i(m.sim.start + Vector2.from_angle(i * 2.4) * 0.45 * sqrt(i)); if m.sim.can_place(k, t) == "": return m.sim._put(k, t, true)
	return null
func words() -> String: return " ".join(m.hud.root.find_children("*", "Label", true, false).filter(func(l): return l.is_visible_in_tree()).map(func(l): return l.text))
func _ready() -> void:
	get_window().size = Vector2i(390, 700) if finger else Vector2i(1280, 720); get_viewport().scaling_3d_scale = 0.25
	if FileAccess.file_exists("user://endless.save"): DirAccess.remove_absolute("user://endless.save")
	m = load("res://main.tscn").instantiate(); add_child(m); await rest(); await press("Endless"); await rest(20)
	if m.hud.modal: await press("Begin")
	var s: Sim = m.sim; ok("endless opens", m.screen == "play" and s.long); m.speed = 0; s.gold = 5000; s.wood = 300; s.stone = 300; m.view.zoom = m.view.want_zoom
	var h := put("hospital"); for k in ["church", "hut", "hut", "hut"]: put(k)
	for u in s.grown(): u.mate = -1; u.vow = -1; u.asked = 1e9
	await run(12, func(): return false); ok("the doctor and the vicar are in", Ward.doctor(s, h.id) != null and s.units.any(func(u): return u.kind == "vicar"))
	# tell him to propose
	var man := s._folk(false, s.start); man.name = "Ben"; var lady := s._folk(true, s.start); lady.name = "Sonia"; man.mum = -900; lady.mum = -901; man.age = 24.0; lady.age = 22.0; man.asked = 1e9
	var spot := Vector2(s.stage(s.start, 5, 3)); man.pos = spot + Vector2(0.5, 1.5); lady.pos = spot + Vector2(4.0, 1.5); for u in s.units: if u != man and u != lady: u.pos = s.start + Vector2(-9, -9)
	m.go(spot + Vector2(2.2, 1.5)); await run(1, func(): return false); await still(); print("     ", spot, s.start, man.pos, lady.pos, " puppet ", m.view.puppets[lady.id].position, m.view.puppets[lady.id].visible, " under ", m.under(at(lady.pos, 0.5)), " m ", s.meaning(man, lady.pos, lady.id, -1, -1)); await tap(at(man.pos, 0.5)); if m.picked != [man.id]: m.pick([man.id]); await rest()
	if not finger: await get_tree().process_frame; var mv := InputEventMouseMotion.new(); mv.position = get_viewport().get_final_transform() * at(lady.pos, 0.5); mv.global_position = mv.position; Input.parse_input_event(mv); await get_tree().create_timer(0.3).timeout; ok("the pointer offers it: %s" % m.hud.over.tip, "Propose" in m.hud.over.tip)
	await tap(at(lady.pos, 0.5)); ok("off he goes: %s" % man.task, man.task.get("k", "") == "propose")
	ok("on one knee", await run(300, func(): return man.anim == "kneel" and man.task.i == 1)); m._hud() if m.has_method("_hud") else null
	ok("she always says yes to him", await run(120, func(): return man.vow == lady.id)); ok("they have a hut to look forward to", man.home >= 0 and man.home == lady.home)
	ok("the wedding is on", await run(900, func(): return s.wed.size() > 0)); await rest(30); m.pick([]); m.ui("close"); await rest(40); ok("it says where: %s" % [Hud.advice(s, finger)], Hud.advice(s, finger)[1] == "wedding")
	await press("See the wedding"); ok("and takes you there", m.view.want_focus.distance_to(s.wed.at + Vector2(0, 2)) < 1.0)
	ok("people came: %d" % Wed.folk(s).size(), await run(400, func(): return s.wed.get("st", 0) == 1) and Wed.folk(s).size() > 4)
	ok("married", await run(400, func(): return man.mate == lady.id) and s.wed.is_empty() and man.vow < 0)
	# the hospital
	var ill: U = s.grown().filter(func(u): return u != man and u != lady and Ward.may_itch(u))[0]; Ward.fall(s, ill, "itch"); ok("ill", ill.ill == "itch"); s._task(ill, {}); ill.pos = Vector2(h.door()) + Vector2(1.5, 2.5)
	m.ui("close"); m.pick([]); m.go(h.mid()); await still(); await tap(at(h.mid(), 0.4)); await rest(20); ok("the hospital says who is in: %s" % m.hud.live.about.text if m.hud.live.has("about") else "no panel", m.site_id == h.id and "is in." in words())
	ok("seen and cured", await run(500, func(): return ill.ill == "")); ok("Ben cannot have the itch", (func(): Ward.fall(s, man, "itch"); return man.ill == "").call())
	# better building, now
	h.style = 0; s.era = 1; m.ui("close"); m.go(h.mid()); await still(); await tap(at(h.mid(), 0.4)); await rest(20); var g: int = s.gold; var cost: int = s.upgrade_price(h); await press("Upgrade now "); ok("upgraded for %d" % cost, h.style == 1 and s.gold == g - cost); await rest(20)
	ok("nothing more to upgrade", not m.hud.live.has("up")); s.gold = 0; s.era = 2; ok("no money, no upgrade: %s" % s.upgrade(h.id), h.style == 1)
	# build one from the menu
	s.gold = 5000; m.ui("close"); await rest(); await press("Build"); await rest(20); ok("it is in the build menu", m.hud.tab == "build" and D.BUILD.has("hospital")); await get_tree().create_timer(0.3).timeout; print("     ", m.hud.live.get("cards", []).size(), " cards")
	# old saves
	var o := Sim.new(); o.new_game(3); var d := o.save(); for k in ["wed", "pox"]: d.erase(k)
	for q in d.units: for k in ["vow", "asked", "noes", "fine", "ill", "ill_t", "well"]: q.erase(k)
	var p := Sim.new(); ok("a village from before all this loads", p.restore(bytes_to_var(var_to_bytes(d)))); for i in 900: p.step(0.1)
	ok("and carries on", p.folk().size() > 3)
	print("FAILED %d" % bad if bad else "all good"); get_tree().quit(bad)
