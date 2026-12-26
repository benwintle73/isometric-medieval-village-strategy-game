extends "res://tests/hands.gd"
## Every change of age as it is played, bubbles that keep out of each other's way, and the way back to the middle. OUT=folder for pictures
func shot(n: String) -> void:
	if not OS.has_environment("OUT"): return
	await RenderingServer.frame_post_draw; get_viewport().get_texture().get_image().save_png("%s/%s%s.png" % [OS.get_environment("OUT"), n, "_f" if finger else ""])
func clash(a: Array) -> int:
	var n := 0
	for i in a.size(): for j in i: if a[i].grow(-1).intersects(a[j].grow(-1)): n += 1
	return n
func _ready() -> void:
	get_window().size = Vector2i(390, 700) if finger else Vector2i(1280, 720); get_viewport().scaling_3d_scale = 1.0 if OS.has_environment("OUT") else 0.25
	m = load("res://main.tscn").instantiate(); add_child(m); await rest()
	if finger: m.hud.inset = 24.0; m.hud.place_all()      # as on an iPhone home screen
	m.ui("forever_new"); await rest(); await shot("0_welcome"); await press("Begin"); await rest(3)
	var inv := func() -> Node: var a: Array = m.hud.root.get_children().filter(func(c): return c is Hud.Invent and not c.is_queued_for_deletion()); return a[0] if a.size() else null
	ok("it starts with fire", inv.call() != null and inv.call().n == -2 and m.audio.loops.has("music_cave"))
	if inv.call(): inv.call().t = 3.2; await rest(3); await shot("1_fire"); inv.call().t = 7.0; await rest(4); ok("and then gets out of the way", inv.call() == null and m.hud.modal == null and m.hud.over.modulate.a == 1.0)
	var s: Sim = m.sim; s.gold = 9999; s.wood = 999; s.stone = 999
	for k in ["church", "tower", "bakery", "hut", "hut", "hut", "coop", "wizard", "gym"]:
		for i in 1600: var t := Vector2i(s.start + Vector2.from_angle(i * 2.4) * 0.5 * sqrt(i)); if s.can_place(k, t) == "": s._put(k, t, true).style = s.era; break
	for i in 14: s._folk(i % 2 == 0, s._free_near(s.start)).age = 24.0 if i < 11 else 66.0
	for u in s.folk(): u.inside = -1; u.food = 90; u.water = 90
	# lots of them talking at once
	m.speed = 0; m.go(s.start + Vector2(0, 2)); m.view.want_zoom = 26.0; await still(); s.note("A long notice about the weather, which is bad, and about the wolves, who are worse than the weather.", "bad", s.start); s.note("Somebody is happy.", "good")
	var lines := ["Nice day for it.", "I had a wash. It was awful, and I shall not be doing it again before the winter, whatever she says.", "Who ate my turnip?", "Mind the cow.", "He said he was a wizard. He was a man with a hat.", "Lovely.", "My back is gone. It went that way.", "Shall we?"]
	var i := 0
	for u in s.folk(): m.hud.over.say(u.id, lines[i % lines.size()], 60); i += 1
	for j in 5: m.hud.over.rise(Vector3(s.start.x + j * 0.4, 1.0, s.start.y + 2), "+5 gold", Color.WHITE, 60.0)
	await rest(6); await shot("2_talk")
	var seen := 0
	for z in [18.0, 26.0, 40.0]:
		m.view.want_zoom = z; m.view.zoom = z
		for d in [Vector2.ZERO, Vector2(3, 3), Vector2(-4, 2)]: m.go(s.start + d); m.view.focus = s.start + d; await rest(3); seen += m.hud.over.laid.size(); var c := clash(m.hud.over.laid); if c: ok("%d clash at %s %s" % [c, z, d], false)
	ok("nothing covers anything (%d looked at, %d waiting)" % [seen, m.hud.over.wait.size()], seen > 15)
	m.pick([s.grown()[0].id]); await rest(5); await shot("3_sheet"); var c2 := clash(m.hud.over.laid); ok("nor with a card open", c2 == 0); m.ui("close"); m.hud.over.says.clear(); m.hud.over.floats.clear(); await rest()
	m.go(Vector2(5, 5)); await still(); await tap(m.hud.mid.get_global_rect().get_center()); await still(); ok("the button goes back to the middle", m.view.focus.distance_to(m.middle()) < 0.5)
	for n in range(-1, 4):
		var was: Dictionary = {}; for u in s.folk(): was[u.id] = m.view.puppets[u.id].sig if m.view.puppets.has(u.id) else ""
		s.time = Long.age(n).from / D.AGE + 1.0; if s.frac() > 0.5: s.time = ceilf(s.time / D.DAY) * D.DAY + 2.0
		for u in s.folk(): u.food = 90; u.water = 90; u.inside = -1; u.ill = ""
		s.step(0.5); await rest(2)
		for e in 40: if inv.call(): break; m.speed = 5; await rest(1)
		ok("%s: %s" % [n, Long.INVENT[n][0]], inv.call() != null and inv.call().n == n and s.era == n); if inv.call() == null: continue
		m.speed = 0; s.time = s.wave + 0.9; inv.call().t = 0.35; await rest(3); await shot("%d_a" % (n + 5)); inv.call().t = 3.4; await rest(3); await shot("%d_b" % (n + 5))
		if OS.has_environment("OUT"): inv.call().visible = false; inv.call().set_process(false); inv.call()._clear_stage(1.0); s.time = s.wave + 1.1; await rest(3); await shot("%d_c" % (n + 5)); inv.call().set_process(true)
		inv.call().t = 7.0; await rest(5); ok("  the letter comes after", m.hud.modal != null and inv.call() == null); m.ui("resume")
		for q in 60: s.step(0.5)
		var late := s.sites.filter(func(b): return b.done and b.style < n and b.type != "field" and not b.type in D.SAME).size(); m.speed = 0; await rest(3)
		var same := s.folk().filter(func(u): return m.view.puppets.has(u.id) and was.get(u.id, "") == m.view.puppets[u.id].sig).size(); ok("  %d old buildings and %d old coats left" % [late, same], late == 0 and same == 0 and s.wave < 0)
		m.audio.mood(9.0, 0.0, false, n); ok("  its own tune", n == 0 or m.audio.loops.has(Audio.TUNES[n]))
		var k := Sim.new(); ok("  saves", k.restore(s.save()) and k.era == n)
	print("FAILED %d" % bad if bad else "all good"); get_tree().quit(bad)
