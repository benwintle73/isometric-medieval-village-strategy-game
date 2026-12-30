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
func poke(i: int, p: Vector2, down: bool) -> void: var e := InputEventScreenTouch.new(); e.index = i; e.position = get_viewport().get_final_transform() * p; e.pressed = down; Input.parse_input_event(e); await rest(2)
func swipe(i: int, p: Vector2) -> void: var e := InputEventScreenDrag.new(); e.index = i; e.position = get_viewport().get_final_transform() * p; Input.parse_input_event(e); await rest(2)
func still() -> void:
	await rest(); m.view.focus = m.view.want_focus; m.view.zoom = m.view.want_zoom; await get_tree().create_timer(1.2).timeout; m.view.focus = m.view.want_focus; await rest()
func at(p: Vector2, h := 0.0) -> Vector2: return m.view.on_screen(Vector3(p.x, h, p.y))
func press(label: String, again := false) -> void:
	for b in m.hud.root.find_children("*", "Button", true, false):
		var words: Array = [b.text] + b.find_children("*", "Label", true, false).map(func(l): return l.text)
		if b.is_visible_in_tree() and words.any(func(w): return w == label or (label.ends_with(" ") and w.begins_with(label))):
			var up: Node = b
			while up and not up is ScrollContainer: up = up.get_parent()
			if up: up.ensure_control_visible(b); await rest()      # as a swipe would
			await tap(b.get_global_rect().get_center()); return
	if m.hud.tab == "build" and not again:      # on another shelf
		for g in Hud.SHELF:
			await press(g[0], true)
			if m.hud.sheet.find_children("*", "Label", true, false).any(func(l): return l.text == label): await press(label, true); return
	ok("button " + label, false)
func _ready() -> void:
	get_window().size = Vector2i(390, 700) if finger else Vector2i(1280, 720)
	get_viewport().scaling_3d_scale = 0.25
	m = load("res://main.tscn").instantiate(); add_child(m); await rest()
	await press("Play"); ok("campaign opens", m.screen == "campaign"); m.ui("old_letters"); await rest(5)
	await tap(m.hud.root.find_children("*", "Button", true, false).filter(func(b): return b.size.x == 74 and not b.disabled)[0].get_global_rect().get_center()); ok("mission opens", m.screen == "play" and m.hud.modal != null)
	await press("Begin"); ok("letter shuts", m.hud.modal == null)
	m.view.zoom = m.view.want_zoom; m.speed = 0; await still()
	var u: U = m.sim.grown()[0]; var c: U = m.sim.cows()[0]
	u.pos = m.sim.start + Vector2(1, 3); c.pos = m.sim.start + Vector2(-2, 3); u.inside = -1; m.go(m.sim.start + Vector2(0, 3)); await still()
	await tap(at(u.pos, 0.5)); ok("person chosen", u.id in m.picked); ok("answers aloud: %.1fs" % (m.audio.mouth.stream.get_length() if m.audio.mouth.stream else 0.0), m.audio.mouth.stream != null and m.audio.mouth.stream.get_length() > 0.4)
	var mute := []
	for k in D.TALK:
		for l in D.TALK[k]:
			for w in (["kid0", "kid1"] if k in ["kid", "play", "swing", "seesaw", "slide"] else ["man0", "man1", "man2", "girl0", "girl1", "girl2"]):
				if (k.ends_with("_m") and w.begins_with("girl")) or (k.ends_with("_f") and w.begins_with("man")): continue
				if not m.audio.words[w].has(l): mute.append([w, l])
	for k in Era.TALK:
		for i in Era.TALK[k].size():
			for w in (["kid0", "kid1"] if k.ends_with("_kid") else ["man%d" % (i % 3), "girl%d" % (i % 3)]):
				if not m.audio.words[w].has(Era.TALK[k][i]): mute.append([w, Era.TALK[k][i]])
	var tot: U = m.sim.grown()[1]; var was: float = tot.age; tot.age = 8.0; m.sim.events.clear()
	for k in D.GROWN: m.sim.say(tot, k)
	ok("child keeps it clean", m.sim.events.size() == D.GROWN.size() and m.sim.events.all(func(e): return e.text in D.TALK.kid + Era.TALK.t_kid)); m.sim.events.clear(); tot.age = was
	ok("every line is recorded %s" % [mute], mute.is_empty())
	await still(); var q := at(m.sim.start + Vector2(-1, 1))
	await tap(q, true); ok("walk order: %s" % u.task, u.task.get("k", "") == "move")
	m.sim._task(u, {}); await still(); await tap(at(m.sim.start + Vector2(0, 2)))
	ok("one click sends them: %s" % u.task, u.task.get("k", "") == "move" and u.id in m.picked)
	if not finger: await get_tree().create_timer(0.3).timeout; ok("the pointer says what: %s" % m.hud.over.tip, m.hud.over.tip != "")
	await press("One more"); ok("one more", m.picked.size() == 2); await press("Chop"); ok("both told to chop", m.picked_units().all(func(v): return v.task.get("k", "") == "chop"))
	for v in m.picked_units(): m.sim._task(v, {})
	var f0: Vector2 = m.view.want_focus; m.ui("close"); await rest()
	if not finger:
		var pg := InputEventPanGesture.new(); pg.position = Vector2(640, 300); pg.delta = Vector2(6, 0); Input.parse_input_event(pg); await rest(); ok("two fingers look around", m.view.want_focus.distance_to(f0) > 0.5)
		var z0: float = m.view.want_zoom; m.pad("zoom", 1.2, 0); ok("a pinch zooms", m.view.want_zoom > z0); m.view.want_zoom = z0; m.view.want_focus = f0; m.ui("close"); await rest()
	m.ui("close"); await rest()
	await press("Build"); await press("Homes"); var seen := {}
	for g in Hud.SHELF:
		await press(g[0]); await rest(6); var box_: Rect2 = m.hud.sheet.get_global_rect(); var out := 0
		for kk in m.hud.live.kinds: seen[kk] = true; var tag: Node = m.hud.sheet.find_child(kk, true, false).find_child("Tag", true, false); if (tag.find_child("N", true, false).text if tag else "0") != str(m.sim.of(kk, false).size()): out += 100
		for bb in m.hud.sheet.find_children("*", "Button", true, false): for l in [bb] + bb.find_children("*", "Label", true, false): if not box_.encloses(l.get_global_rect()) or not bb.get_global_rect().grow(1).encloses(l.get_global_rect()): out += 1
		ok("shelf %s: all of it in view, and counted (%d)" % [g[0], out], out == 0 and get_viewport().get_visible_rect().encloses(box_))
	ok("everything is on a shelf: %d" % seen.size(), D.BUILD.all(func(k): return seen.has(k) == m.hud.can_build(k)) and D.BUILD.all(func(k): return Hud.SHELF.any(func(g): return k in g[1])))
	var n: int = m.sim.sites.size(); await press("Hen House"); var free: Vector2 = m._spot_for("coop"); await still()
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
	# animals, gardens and what goes on in the huts
	ok("Rebel is a horse", m.sim.pets("horse").any(func(u): return u.name == "Rebel"))
	ok("Remi is a sheepdog", m.sim.pets("dog").any(func(u): return u.name == "Remi" and u.look == 4))
	ok("Summer is a boxer", m.sim.pets("dog")[0].name == "Summer" and m.sim.pets("dog")[0].look < 4 and m.sim.pets("dog")[0].girl); var beasts: Array = m.sim.units.filter(func(v): return v.kind == "cow" or v.kind in D.PETS)
	ok("every animal has a name: %d" % beasts.size(), beasts.size() > 7 and beasts.all(func(v): return v.name != "")); ok("no two the same", beasts.all(func(v): return beasts.filter(func(x): return x.name == v.name).size() == 1))
	var dog: U = m.sim.pets("dog")[0]; m.sim._task(u, {}); u.food = 90; u.water = 90; u.mood = 40; u.pos = m.sim._free_near(m.sim.start + Vector2(0, 4)); dog.pos = m.sim._free_near(u.pos + Vector2(3, 1)); for v in m.sim.units: if v != u and v != dog and v.pos.distance_to(dog.pos) < 2.5: v.pos = m.sim._free_near(u.pos + Vector2(-5, 0))
	m.go(dog.pos); m.pick([u.id]); await still(); await tap(at(dog.pos, 0.3), true); ok("told to stroke the dog: %s" % u.task, u.task.get("k", "") == "stroke")
	for i in 200: m.sim.time = D.DAY * 0.3 + i * 0.1; m.sim._do_folk(u, 0.1); m.sim._do_pet(dog, 0.1); if u.task.get("k", "") != "stroke": break
	ok("cheered up by %s: %d" % [dog.name, u.mood], u.mood > 50); m.sim._hurt(dog, 999, null); ok("nothing hurts a pet", dog.alive and dog.hp == dog.top())
	m.sim.gold += 200; m.sim.wood += 20; m.sim.stone += 20; m.ui("close"); m.ui("tab", "build"); await rest(); await press("Garden"); var gs: Vector2 = m._spot_for("garden"); ok("garden fits", gs.x > 0); m.ui("close")
	var ga: Site = null
	for i in 500: if ga == null: ga = m.sim._put("garden", Vector2i(m.sim.start + Vector2.from_angle(i * 2.4) * 0.4 * sqrt(i)), true)
	n += 1; ga.raw = 1.0; m.pick_site(ga); await rest(); var sort: int = ga.sort; await press("Change the flowers"); ok("flowers changed", ga.sort == (sort + 1) % 7)
	var hs: Site = m.sim.of("hut")[0]; m.sim._nice_t = -99.0; ok("a garden cheers up the hut: %.1f" % m.sim.nice(hs.id), hs.mid().distance_to(ga.mid()) > 9.0 or m.sim.nice(hs.id) > 0)
	var him: Array = m.sim.grown().filter(func(v): return not v.girl); var her: Array = m.sim.grown().filter(func(v): return v.girl); m.used.clear(); m.sim.events.clear(); m.speed = 0
	m._play_out({"b": hs.id, "at": hs.mid(), "dad": him[0].id, "mum": her[0].id}, 4); 
	for i in 50: await get_tree().create_timer(0.5).timeout; if m.used.size() >= 3: break
	ok("a good night: %s" % [m.used], m.used.size() >= 3 and m.used[-1] in D.TALK.n4_m + D.TALK.n4_f + D.TALK.n3_m + D.TALK.n3_f)
	var cem: Site = null
	for i in 700: if cem == null: cem = m.sim._put("cemetery", Vector2i(m.sim.start + Vector2.from_angle(i * 2.4) * 0.4 * sqrt(i)), true)
	n += 1; var poor: U = m.sim._folk(false, m.sim._free_near(m.sim.start + Vector2(2, 3))); poor.age = 71.0; m.sim._die(poor, "tripped over a hen"); var lies: Dictionary = m.sim.graves[-1]; ok("left where he fell", m.sim.lying(lies))
	var arms := false
	for i in 1500: m.sim.time = D.DAY * 0.3 + fmod(i * 0.1, D.DAY * 0.3); m.sim._crew(); m.sim._undertake(); var um: U = m.sim.units.filter(func(v): return v.kind == "undertaker")[0]; m.sim._do_undertaker(um, 0.1); arms = arms or lies.by == um.id; if lies.s >= 0: break
	await get_tree().create_timer(1.5).timeout; ok("the undertaker fetched and buried him", arms and lies.s == cem.id and Rect2(cem.tile, Vector2(4, 3)).has_point(lies.pos) and m.view.graves_n[lies.id][1].begins_with("tomb"))
	m.pick_site(cem); await get_tree().create_timer(1.5).timeout; ok("the cemetery says who: %s" % m.hud.live.about.text, poor.name in m.hud.live.about.text)
	m.ui("close"); m.ui("speed"); await rest(); await press("Slow"); ok("slower: %.1f" % m.PACE[m.speed], m.pace == 2 and m.speed == 2 and m.hud.modal == null); m.ui("menu"); await rest(); await press("Speed: slow"); await press("Normal"); ok("normal again", m.speed == 3); m.speed = 0
	m.ui("close"); await rest()
	await press("Army"); ok("army opens empty", m.hud.tab == "army")
	var lads: Array = m.sim.grown().slice(0, 3); for v in lads: v.job = "soldier"; v.hp = v.top(); v.pos = m.sim._free_near(m.sim.start)
	var wolves := [m.sim._spawn("wolf", m.sim._free_near(m.sim.start + Vector2(7, 5))), m.sim._spawn("wolf", m.sim._free_near(m.sim.start + Vector2(8, 6)))]
	for v in wolves: v.hold = v.pos; m.sim._reveal(v.pos, 4)
	m.ui("tab", "army"); await rest(); await press("Attack"); ok("sent to war", lads.all(func(v): return v.task.get("k", "") == "fight" and v.task.get("all", false)))
	for i in 900: m.sim.step(0.1); if wolves.all(func(v): return not v.alive): break
	ok("both wolves dealt with", wolves.all(func(v): return not v.alive)); m.sim.events.clear()
	await press("Army"); await press("Explore"); ok("off exploring", lads.any(func(v): return v.task.get("k", "") == "move")); await press("Army"); await press("Send them somewhere"); ok("all chosen", m.picked.size() == 3); await press("Come home")
	for v in lads: v.job = ""; v.hold = Vector2(-1, -1); v.food = 90; v.water = 90; m.sim._task(v, {})
	var hq: Site = m.sim.of("hut")[0]; var near_ := 0; var door := 0
	for y in range(-1, hq.h + 1): for x in range(-1, hq.w + 1): var e2: String = m.sim.can_place("flowers", hq.tile + Vector2i(x, y)); near_ += int(e2 == "" or e2.begins_with("That needs") or e2.begins_with("That costs")); door += int(e2.begins_with("That is the way"))
	ok("flowers against the wall: %d, not on the step" % near_, near_ > 3 and door == 1)
	m.ui("close"); m.ui("tab", "money"); await rest(); await press("Dear"); ok("price set", m.sim.price == 2); m.ui("close")
	m.speed = 1; var g: int = m.sim.gold; m.ui("menu"); await rest(); await press("Save and leave"); ok("title again", m.screen == "title")
	await press("Continue"); ok("same village back: %d %d, %d %d" % [m.sim.gold, g, m.sim.sites.size(), n + 1], m.screen == "play" and absi(m.sim.gold - g) < 60 and m.sim.sites.size() == n + 1)
	m.ui("leave"); await rest(); await press("Endless"); ok("endless begins", m.sim.long and m.hud.modal != null); await press("Begin"); await still(); m.speed = 0
	for i in 120: m.sim.step(0.1)
	await rest(12); await get_tree().create_timer(0.5).timeout; ok("jobs come in: %d" % m.sim.jobs.size(), m.sim.jobs.size() > 0); var first: String = Long.label(m.sim.jobs[0])
	await press("Jobs "); ok("year opens the jobs", m.hud.modal != null); await press("No thanks"); ok("job turned down", m.sim.jobs.all(func(j): return Long.label(j) != first)); await press("Back to it"); ok("back", m.hud.modal == null)
	for b in m.sim.sites: b.style = 0
	m.sim.era = 1; m.sim.time = 201 / D.AGE; m.sim.fix_t = 1.0; for i in 400: m.sim.step(0.1)
	ok("not all at once", m.sim.sites.filter(func(b): return b.style == 1).size() in [1, 2]); Long.hurry = 5.0; m.sim.time = 41 / D.AGE; for i in 400: m.sim.step(0.1)
	await rest(12); ok("rebuilt in brick", m.sim.sites.all(func(b): return b.style == 1) and m.view.builds.values().all(func(b): return b.state.ends_with("done1/0") or b.state.ends_with("site1")))
	m.ui("close"); m.ui("resume"); var kept: Array = [m.sim.sites.size(), m.sim.land, m.sim.year()]; m.ui("leave"); await rest(); ok("title, small map", m.screen == "title" and D.S == 56)
	await press("Endless"); ok("endless village back: %s" % [kept], m.sim.long and D.S == 96 and [m.sim.sites.size(), m.sim.land, m.sim.year()] == kept)
	m.ui("leave"); await rest(); await press("Continue"); ok("campaign still there", not m.sim.long and D.S == 56 and m.sim.sites.size() == n + 1)
	if finger:      # a finger lifted over a letter must not leave the next one pinching
		await still(); m.speed = 0; var mid := Vector2(195, 330); await poke(0, mid, true); m.ui("menu"); await rest(); await poke(0, mid, false); ok("finger let go over a letter: %d" % m.fingers.size(), m.fingers.is_empty()); m.ui("resume"); await rest()
		if m.hud.modal: m.hud.close_modal() if m.hud.has_method("close_modal") else m.ui("close")
		await rest(); var z: float = m.view.want_zoom; var wf: Vector2 = m.view.want_focus
		await poke(1, mid, true); for i in 8: await swipe(1, mid + Vector2(-12 * i, 6 * i))
		await poke(1, mid + Vector2(-84, 42), false); ok("one finger looks around: moved %.1f, zoom %.1f to %.1f" % [wf.distance_to(m.view.want_focus), z, m.view.want_zoom], wf.distance_to(m.view.want_focus) > 1.0 and is_equal_approx(z, m.view.want_zoom))
		m.fingers = {7: Vector2(60, 60), 1: mid}; m._only(1); wf = m.view.want_focus; for i in 8: await swipe(1, mid + Vector2(-12 * i, 6 * i))
		ok("a lost finger is let go of", m.fingers.size() == 1 and is_equal_approx(z, m.view.want_zoom) and wf.distance_to(m.view.want_focus) > 1.0); await poke(1, mid, false)
		await poke(0, mid, true); await poke(1, mid + Vector2(60, 0), true); for i in 8: await swipe(1, mid + Vector2(60 + 12 * i, 0))
		await poke(1, mid, false); await poke(0, mid, false); ok("two still pinch: %.1f to %.1f" % [z, m.view.want_zoom], m.view.want_zoom < z - 1.0 and m.fingers.is_empty())
	print("FAILED %d" % bad if bad else "all good"); get_tree().quit(bad)
