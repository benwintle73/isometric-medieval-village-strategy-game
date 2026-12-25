extends Node
## Real mouse or finger events against the real game: choose, order, build, save, carry on. MUCK_PHONE=1 for fingers
var m: Node
var bad := 0
var finger := OS.has_environment("MUCK_PHONE")
func ok(what: String, b: bool) -> void:
	print(("ok   " if b else "FAIL ") + what)
	if not b: bad += 1
func rest(n := 6) -> void:
	for i in n: await get_tree().process_frame
func tap(p: Vector2, right := false) -> void:
	p = get_viewport().get_final_transform() * p
	for down in [true, false]:
		if finger: var e := InputEventScreenTouch.new(); e.index = 0; e.position = p; e.pressed = down; Input.parse_input_event(e)
		else:
			var h := InputEventMouseMotion.new(); h.position = p; h.global_position = p; Input.parse_input_event(h)
			var e := InputEventMouseButton.new(); e.button_index = MOUSE_BUTTON_RIGHT if right else MOUSE_BUTTON_LEFT; e.position = p; e.global_position = p; e.pressed = down; Input.parse_input_event(e)
		await rest(2)
	await rest()
func still() -> void:
	await rest(); m.view.focus = m.view.want_focus; m.view.zoom = m.view.want_zoom; await get_tree().create_timer(1.2).timeout; m.view.focus = m.view.want_focus; await rest()
func at(p: Vector2, h := 0.0) -> Vector2: return m.view.on_screen(Vector3(p.x, h, p.y))
func press(label: String) -> void:
	for b in m.hud.root.find_children("*", "Button", true, false):
		var words: Array = [b.text] + b.find_children("*", "Label", true, false).map(func(l): return l.text)
		if b.is_visible_in_tree() and words.any(func(w): return w == label or (label.ends_with(" ") and w.begins_with(label))):
			var up: Node = b
			while up and not up is ScrollContainer: up = up.get_parent()
			if up: up.ensure_control_visible(b); await rest()      # as a swipe would
			await tap(b.get_global_rect().get_center()); return
	ok("button " + label, false)
func _ready() -> void:
	get_window().size = Vector2i(390, 700) if finger else Vector2i(1280, 720)
	get_viewport().scaling_3d_scale = 0.25
	m = load("res://main.tscn").instantiate(); add_child(m); await rest()
	await press("Play"); ok("campaign opens", m.screen == "campaign")
	await tap(m.hud.root.find_children("*", "Button", true, false).filter(func(b): return b.size.x == 74 and not b.disabled)[0].get_global_rect().get_center()); ok("mission opens", m.screen == "play" and m.hud.modal != null)
	await press("Begin"); ok("letter shuts", m.hud.modal == null)
	m.view.zoom = m.view.want_zoom; m.speed = 0; await still()
	var u: U = m.sim.grown()[0]; var c: U = m.sim.cows()[0]
	u.pos = m.sim.start + Vector2(1, 3); c.pos = m.sim.start + Vector2(-2, 3); u.inside = -1; m.go(m.sim.start + Vector2(0, 3)); await still()
	await tap(at(u.pos, 0.5)); ok("person chosen", u.id in m.picked); ok("answers aloud: %.1fs" % (m.audio.mouth.stream.get_length() if m.audio.mouth.stream else 0.0), m.audio.mouth.stream != null and m.audio.mouth.stream.get_length() > 0.4)
	var mute := []
	for k in D.TALK:
		for l in D.TALK[k]:
			for w in (["kid0", "kid1"] if k == "kid" else ["man0", "man1", "man2", "girl0", "girl1", "girl2"]):
				if (k.ends_with("_m") and w.begins_with("girl")) or (k.ends_with("_f") and w.begins_with("man")): continue
				if not m.audio.words[w].has(l): mute.append([w, l])
	var tot: U = m.sim.grown()[1]; var was: float = tot.age; tot.age = 8.0; m.sim.events.clear()
	for k in D.GROWN: m.sim.say(tot, k)
	ok("child keeps it clean", m.sim.events.size() == D.GROWN.size() and m.sim.events.all(func(e): return e.text in D.TALK.kid)); m.sim.events.clear(); tot.age = was
	ok("every line is recorded %s" % [mute], mute.is_empty())
	await still(); var q := at(m.sim.start + Vector2(-1, 1))
	await tap(q, true); ok("walk order: %s" % u.task, u.task.get("k", "") == "move")
	m.ui("close"); await rest()
	var n: int = m.sim.sites.size(); await press("Build"); await press("Hen House"); var free: Vector2 = m._spot_for("coop"); await still()
	if not finger: var h := InputEventMouseMotion.new(); h.position = at(free); h.global_position = h.position; Input.parse_input_event(h); await rest()
	ok("spot is free", not m.hud.live.ok.disabled)
	if finger: await press("Build ")
	else: await tap(at(free))
	ok("hen house placed", m.sim.sites.size() == n + 1)
	ok("pasture", m.sim._put("pasture", Vector2i((m._spot_for("pasture") - Vector2(2.5, 2)).round()), true) != null); n += 1
	m.ui("close"); m.go(m.sim.start + Vector2(0, 3)); m.speed = 0; await still()
	await tap(at(u.pos, 0.5)); if not u.id in m.picked: m.pick([u.id]); await rest()
	await still(); await tap(at(c.pos, 0.5), true); ok("fetch the cow: %s" % u.task, u.task.get("k", "") == "herd")
	for z in [["wizard", "see"], ["priest", "bless"], ["wizard", "fire"]]:
		u.job = z[0]; u.mana = 100.0; m.pick([u.id]); await still(); await press(D.SPELL[z[1]].name)
		if m.spell != "": await still(); await tap(at(u.pos + Vector2(-1, -1)))
		ok("spell %s" % z[1], u.mana < 100.0)
	u.job = ""
	u.job = ""; m.sim._task(u, {}); u.age = 20.0; m.ui("close"); m.speed = 0
	var tree := Vector2i(-1, -1)      # the nearest one that can be reached
	tree = m.sim._next_res(u, m.sim.start, "wood", 12)
	m.go(Vector2(tree)); await still(); await tap(at(Vector2(tree) + Vector2(0.5, 0.5), 0.3)); ok("tree marked: %s" % [m.sim.marks.keys()], m.sim.marks.size() == 1 and m.gathering)
	await press("5 rocks"); ok("rocks marked: %d" % m.sim.marks.size(), m.sim.marks.size() > 3); m.sim.marks.clear()
	u.pos = Vector2(m.sim._stand(m.sim.start, tree)) + Vector2(0.5, 0.5); m.pick([u.id]); await still(); await tap(at(Vector2(tree) + Vector2(0.5, 0.5), 0.3), true); ok("told to chop: %s" % u.task, u.task.get("k", "") == "chop")
	if u.task.get("k", "") == "chop":
		var hewn: Vector2i = u.task.t; var had: int = m.sim.wood; for i in 60: u.food = 90; u.water = 90; m.sim._do_folk(u, 0.1); if m.sim.wood > had: break
		await rest(); ok("tree down, wood up", m.sim.wood == had + 6 and m.sim.ground(hewn) == Sim.GRASS and m.view.falling.size() == 1 and not m.view.stands.has(hewn))
	m.ui("close"); u.pos = m.sim.start; var w: U = m.sim._spawn("wolf", m.sim._free_near(m.sim.start + Vector2(0, 3))); m.go(w.pos); await still(); w.hold = w.pos
	await tap(at(w.pos, 0.5)); var gang: Array = m.sim.folk().filter(func(v): return v.task.get("k", "") == "fight"); ok("tap a wolf, %d go for it" % gang.size(), gang.size() >= 2)
	for i in 400: m.sim.step(0.1); if not w.alive: break
	ok("wolf dead, all of them alive", not w.alive and gang.all(func(v): return v.alive)); m.sim.marks.clear(); m.sim.events.clear()
	m.pick([]); m.ui("close"); m.sim._task(u, {})
	var spot := Vector2i(-1, -1)
	for y in range(3, 50): for x in range(3, 50): if spot.x < 0 and m.sim.in_way("hut", Vector2i(x, y)).size() > 0 and m.sim.in_way("hut", Vector2i(x, y)).all(func(t): return m.sim._stand(m.sim.start, t).x >= 0): spot = Vector2i(x, y)
	m.sim.gold += 100; m.sim.wood += 50; m.ui("place", "hut"); m.ghost_float = Vector2(spot) + Vector2.ONE; m.go(m.ghost_float); await still()
	if not finger: var h2 := InputEventMouseMotion.new(); h2.position = at(m.ghost_float); h2.global_position = h2.position; Input.parse_input_event(h2); await rest()
	if finger: await press("Build ")
	else: await tap(at(Vector2(spot) + Vector2.ONE))
	ok("hut planned over trees: %s %d" % [m.sim.plans, m.sim.marks.size()], m.sim.plans.size() == 1 and m.sim.marks.size() > 0)
	if m.sim.plans.size():
		var pl: Dictionary = m.sim.plans[0]; for t in m.sim.marks.keys(): m.sim._cleared(u, t, m.sim.res_at(t))
		ok("hut goes up by itself", m.sim.plans.is_empty() and m.sim.at(pl.tile) != null); m.sim.gold -= 50; n += 1
	m.ui("close"); m.ui("tab", "money"); await rest(); await press("Dear"); ok("price set", m.sim.price == 2); m.ui("close")
	m.speed = 1; var g: int = m.sim.gold; m.ui("menu"); await rest(); await press("Save and leave"); ok("title again", m.screen == "title")
	await press("Continue"); ok("same village back: %d %d, %d %d" % [m.sim.gold, g, m.sim.sites.size(), n + 1], m.screen == "play" and absi(m.sim.gold - g) < 60 and m.sim.sites.size() == n + 1)
	m.ui("leave"); await rest(); await press("Endless"); ok("endless begins", m.sim.long and m.hud.modal != null); await press("Begin"); await still(); m.speed = 0
	for i in 120: m.sim.step(0.1)
	await rest(12); ok("jobs come in: %d" % m.sim.jobs.size(), m.sim.jobs.size() > 0); var first: String = Long.label(m.sim.jobs[0])
	await press("Year "); ok("year opens the jobs", m.hud.modal != null); await press("No thanks"); ok("job turned down", m.sim.jobs.all(func(j): return Long.label(j) != first)); await press("Back to it"); ok("back", m.hud.modal == null)
	m.sim.era = 1; m.sim.time = 41 / D.AGE; for i in 200: m.sim.step(0.1)
	await rest(12); ok("rebuilt in brick", m.sim.sites.all(func(b): return b.style == 1) and m.view.builds.values().all(func(b): return b.state == "done1" or b.state == "site1"))
	m.ui("close"); m.ui("resume"); var kept: Array = [m.sim.sites.size(), m.sim.land, m.sim.year()]; m.ui("leave"); await rest(); ok("title, small map", m.screen == "title" and D.S == 56)
	await press("Endless"); ok("endless village back: %s" % [kept], m.sim.long and D.S == 96 and [m.sim.sites.size(), m.sim.land, m.sim.year()] == kept)
	m.ui("leave"); await rest(); await press("Continue"); ok("campaign still there", not m.sim.long and D.S == 56 and m.sim.sites.size() == n + 1)
	print("FAILED %d" % bad if bad else "all good"); get_tree().quit(bad)
