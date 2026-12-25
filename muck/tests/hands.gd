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
		if b.is_visible_in_tree() and words.any(func(w): return w == label or (label.ends_with(" ") and w.begins_with(label))): await tap(b.get_global_rect().get_center()); return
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
	m.sim._put("pasture", Vector2i(m._spot_for("pasture")), true); n += 1
	m.ui("close"); m.go(m.sim.start + Vector2(0, 3)); m.speed = 0; await still()
	await tap(at(u.pos, 0.5)); if not u.id in m.picked: m.pick([u.id]); await rest()
	await still(); await tap(at(c.pos, 0.5), true); ok("fetch the cow: %s" % u.task, u.task.get("k", "") == "herd")
	for z in [["wizard", "see"], ["priest", "bless"], ["wizard", "fire"]]:
		u.job = z[0]; u.mana = 100.0; m.pick([u.id]); await still(); await press(D.SPELL[z[1]].name)
		if m.spell != "": await still(); await tap(at(u.pos + Vector2(-1, -1)))
		ok("spell %s" % z[1], u.mana < 100.0)
	u.job = ""
	m.ui("close"); m.ui("tab", "money"); await rest(); await press("Dear"); ok("price set", m.sim.price == 2); m.ui("close")
	m.speed = 1; var g: int = m.sim.gold; m.ui("menu"); await rest(); await press("Save and leave"); ok("title again", m.screen == "title")
	await press("Continue"); ok("same village back: %d %d, %d %d" % [m.sim.gold, g, m.sim.sites.size(), n + 1], m.screen == "play" and absi(m.sim.gold - g) < 60 and m.sim.sites.size() == n + 1)
	print("FAILED %d" % bad if bad else "all good"); get_tree().quit(bad)
