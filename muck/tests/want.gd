extends "res://tests/era.gd"
## The witch at the hens, the callers at the door and choosing what the village wants to be, by real clicks and taps
func _ready() -> void:
	get_window().size = Vector2i(390, 700) if finger else Vector2i(1280, 720); get_viewport().scaling_3d_scale = 1.0 if OS.has_environment("OUT") else 0.25; RenderingServer.render_loop_enabled = OS.has_environment("OUT")      # nobody is looking
	m = load("res://main.tscn").instantiate(); add_child(m); await rest(); m.ui("forever_new"); await rest(); await press("Begin"); m.speed = 0; await rest()
	for c in m.hud.root.get_children(): if c is Hud.Invent: c.t = 9.0
	await rest(4); var s: Sim = m.sim; s.era = 0; s.time = Long.age(0).from / D.AGE + 6.0; s.time = ceilf(s.time / D.DAY) * D.DAY + 4.0; s.gold = 3000; s.wood = 900; s.stone = 900
	for y in range(-14, 15): for x in range(-14, 15): var t := Vector2i(s.start) + Vector2i(x, y); s.fog[t.y * D.S + t.x] = 1; if s.res_at(t) != "": s.terrain[t.y * D.S + t.x] = Sim.GRASS; s._a.set_point_solid(t, false)
	for b in s.sites: b.style = 0
	var put := func(k: String) -> Site:
		for i in 1600: var t := Vector2i(s.start + Vector2.from_angle(i * 2.4) * 0.5 * sqrt(i)); if s.can_place(k, t) == "": var b := s._put(k, t, true); b.style = s.era; return b
		return null
	for k in ["bakery", "hut", "hut", "pasture", "barber"]: put.call(k)
	for i in 10: s._folk(i % 2 == 0, s._free_near(s.start)).age = 24.0
	for u in s.folk(): u.food = 95; u.water = 95; u.inside = -1
	# the witch
	s.call_t = 1e9; s.hag = {"t": s.time, "n": 0, "yes": 0}; for i in 900: s.step(0.1); if Hag.waiting(s): break
	s.events.clear(); var her := Hag.her(s); ok("she is here", her != null and Hag.waiting(s)); m.go(her.pos); m.view.want_zoom = 16.0; m.hud.over.says.clear(); await still(); await shot("w1_witch")
	await tap(at(her.pos, 0.5)); if not her.id in m.picked: m.pick([her.id]); await rest()
	ok("her card opens", her.id in m.picked); await shot("w2_offer"); await press("Go on, then"); ok("a deal is a deal: %s" % s.hex, not s.hex.is_empty()); s.hex = {}
	# at the door
	var u: U = s.grown()[0]; m.pick([u.id]); await rest(4); await shot("w3_person"); ok("their nature is on the card", Bent.of(u) != "" and (m.hud.sheet.find_children("*", "Label", true, false) + m.hud.sheet.find_children("*", "Button", true, false)).any(func(l): return l.text == Bent.ALL[Bent.of(u).split(",")[0]][0])); m.ui("close")
	s.caller = {"k": "plumb"}; m.hud.caller(); await rest(5); await shot("w4_plumb"); var opts: Array = Dream.words(s).opts; await press(opts[0][0]); ok("something for nothing: %s" % s.gift, s.gift != "" and s.caller.is_empty())
	if m.hud.modal: m.ui("resume")
	m.speed = 0; await rest(4)
	if m.placing == "": m.ui("tab", "build"); await rest(4); await shot("w5_cards"); m.ui("place", s.gift); await rest()
	var kind: String = s.gift; var g := s.gold; var w := s.wood; m.go(s.start); var where: Vector2 = m._spot_for(kind); m.ghost_float = where; await rest(3); if finger: await press("Build it, free")
	else: m.go(where); await still(); await tap(at(where)); await rest(6)
	ok("built free %s %s %s" % [s.plans, s.gold - g, m.placing], s.gold == g and s.wood == w and s.of(kind, false).size() == 1); m.ui("close")
	for k in ["horse", "stone", "bath", "finder"]: s.dream = {"k": "dairy", "n": 0, "t": 0.0}; s.caller = {"k": k}; m.hud.caller(); await rest(5); await shot("w6_" + k); await press(Dream.words(s).opts[-1][0]); ok("%s answered" % k, s.caller.is_empty()); if m.hud.modal: m.ui("resume")
	# what it wants to be
	s.dream = {}; s.jobs_done = 3; m.speed = 0; m.hud.sig = "-"; await rest(20); await tap(m.hud.goals.get_child(0).get_global_rect().get_center()); await rest(5); await shot("w7_jobs"); await press("Choose an ambition"); await rest(3); await shot("w7_choose"); await press("Choose this"); ok("chosen: %s" % s.dream, s.dream.get("k", "") == "dairy"); await rest(20); await shot("w8_goals")
	for e in range(-2, 4):
		s.era = e; m.ui("close"); var wide: Array = []
		for sh in Hud.SHELF: m.hud.open_build(sh[0]); await rest(3); wide += m.hud.live.cards.filter(func(c): return c[2].get_child(1).get_minimum_size().x > 110).map(func(c): return c[1])
		ok("names fit their cards %s %s" % [e, wide], wide.is_empty()); if e == 1: await shot("w5_cards")
	s.era = 0; m.ui("close"); m.hud.open_build("Food"); await rest(4); ok("its own building is for sale", m.hud.live.cards.any(func(c): return c[1] == "dairy")); m.ui("close")
	for k in ["dairy", "market", "cot", "cot"]: put.call(k)
	s.dreamt = ["dairy", "market", "refuge"]; s.dream = {}; m.view.slow = 0.0; s.step(0.5); await rest(8); m.speed = 0; m.go(s.start); m.view.want_zoom = 30.0; m.hud.over.says.clear(); await still(); await shot("w9_town")
	for k in ["dairy", "market", "cot"]: var b: Site = s.of(k)[0]; m.go(b.mid()); m.view.want_zoom = 13.0; await still(); await shot("wa_" + k)
	Town.stranger(s, "guest", s.start + Vector2(0, 3)); s.step(0.1); m.hud.dreamt("refuge"); await rest(5); await shot("wb_done"); await press("Look at it"); ok("and on it goes", m.hud.modal == null)
	print("FAILED %d" % bad if bad else "all good"); get_tree().quit(bad)
