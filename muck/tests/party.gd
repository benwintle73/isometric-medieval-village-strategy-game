extends "res://tests/more.gd"
## A picture of one of the days worth having, in a village somebody has saved. SAVE=file DAY=xmas|pub OUT=folder SIZE=1280x720 INTO=seconds in
func _ready() -> void:
	RenderingServer.render_loop_enabled = false
	var f := FileAccess.open("user://endless.save", FileAccess.WRITE); f.store_buffer(FileAccess.get_file_as_bytes(OS.get_environment("SAVE"))); f.close()
	var z := OS.get_environment("SIZE").split("x"); get_window().size = Vector2i(int(z[0]), int(z[1]))
	m = load("res://main.tscn").instantiate(); add_child(m); await rest(); await press("Endless"); await rest(20)
	while m.hud.modal: m.hud.modal.queue_free(); m.hud.modal = null
	m.speed = 0; var s: Sim = m.sim; var k := OS.get_environment("DAY"); var into := float(OS.get_environment("INTO")) if OS.has_environment("INTO") else 12.0
	var c := s.start; s.caller = {}
	if k == "pub":
		s.time = ceilf(s.time / D.YEAR) * D.YEAR + 135.0
		for i in 2600: var t := Vector2i(s.start + Vector2.from_angle(i * 2.4) * 0.5 * sqrt(i)); s.wood = 999; s.stone = 999; if s.can_place("pub", t) == "": var b := s._put("pub", t, true); b.style = s.era; c = Vector2(b.door()); break
		var all := s.folk().filter(func(u): return Pub.may(u) and u.job == ""); all.sort_custom(func(a, b): return a.pos.distance_to(c) < b.pos.distance_to(c))
		for i in mini(9, all.size()): var u: U = all[i]; u.food = 95; u.water = 95; u.pos = s._free_near(c + Vector2(0, 2)); u.path = []; s._task(u, {"k": "outing", "b": s.at(Vector2i(c) + Vector2i(0, -1)).id if i < 5 else -1} if i < 5 else {"k": "merry", "n": 0.0}); u.merry = 50.0 if i >= 5 else 0.0
		into = 8.0
	elif k == "folly":
		s.time = ceilf(s.time / D.YEAR) * D.YEAR + 125.0; s.gold = 99999; s.wood = 999; s.stone = 999
		for i in 4000:
			var t := Vector2i(s.start + Vector2.from_angle(i * 2.4) * 0.5 * sqrt(i))
			if s.can_place("folly", t) != "": continue
			var b := s._put("folly", t, true); b.tiers = str_to_var(OS.get_environment("PILE")); b.sow = OS.has_environment("HALF"); b.top = OS.get_environment("TOP"); b.hp = 150.0 if b.sow else 400.0; c = b.mid() + Vector2(-2, -2); break
	elif k == "wed":
		s.time = ceilf(s.time / D.YEAR) * D.YEAR + 122.0; var ch: Site = s.of("church")[0]; c = Vector2(ch.door()); s.wed = {}
		var men := s.grown().filter(func(u): return not u.girl and u.mate < 0 and u.job == ""); var n := 0
		for a in men:
			for b in s.grown():
				if n < 3 and a.vow < 0 and b.girl and b.mate < 0 and b.vow < 0 and Sim.suited(a, b): a.vow = b.id; b.vow = a.id; n += 1
		for u in s.folk(): u.food = 95; u.water = 95; u.ill = ""; s._task(u, {}); if u.vow >= 0 or u.id % 6 == 0: u.pos = s._free_near(c + Vector2(0, 5))
		for a in men: if a.vow >= 0 and s.wed.is_empty(): Wed.start(s, a, s.unit(a.vow), ch)
		print("couples ", n, " extra ", s.wed.get("more")); c = s.wed.at + Vector2(0, 1)
	elif k in ["raid", "camp", "dead", "homes"]:
		s.time = ceilf(s.time / D.YEAR) * D.YEAR + (165.0 if k == "dead" else 128.0); into = float(OS.get_environment("INTO")) if OS.has_environment("INTO") else 6.0
		for i in 5: var u := s._folk(false, s._free_near(s.start)); u.age = 24.0; u.job = "soldier"; u.hp = u.top()
		if k == "homes":
			var n := 0; for h in s.of("hut"): h.size = n % 3; n += 1
			c = s.of("hut")[1].mid()
		if k == "raid":
			s.war = {"next": s.time, "n": 1, "told": true, "on": false}; War.step(s, 0.1); for r in War.men(s): r.pos = s._free_near(s.start + Vector2(3, 3))
		if k == "camp":
			s.war = {"next": s.time, "n": 2, "told": true, "on": true, "took": 0, "gold": 0, "fell": 0}; War._over(s); c = War.camp(s).pos; var w := War.camp(s); s.war.on = true
			for u in s.folk(): if u.job == "soldier" and OS.has_environment("SOL"): u.pos = s._free_near(c + Vector2(2, 2)); s._task(u, {"k": "fight", "u": w.id, "all": true}, true)
		if k == "dead":
			for i in 3: s.graves.append({"pos": s.start + Vector2(2 + i, 3), "name": ["Bartholomew", "Winifred", "Old Percy"][i], "age": 70, "id": 900 + i, "t": 0.0, "s": -1, "by": -1})
			Dead.up(s)
	if not k in ["pub", "folly", "wed", "raid", "camp", "dead", "homes"]: s.time = ceilf(s.time / D.YEAR) * D.YEAR + Feast.when(Feast.of(k)) - 1.0
	for i in 12: s.step(0.1)
	if s.feast.size() and not k in ["raid", "camp", "dead", "homes"]: c = s.feast.at if s.feast.size() and s.feast.at.x >= 0 else s.start; print(k, " at ", c)
	m.go(c); m.view.want_zoom = 24.0 if k == "newyear" else float(OS.get_environment("ZOOM")) if OS.has_environment("ZOOM") else 14.0; m.speed = 1; m.view.focus = c
	for i in int(into * 10): s.step(0.1); if i < into * 10 - 16 and k != "camp": s.events.clear()
	for u in s.units: if u.alive and u.kind == {"raid": "raider", "dead": "zombie"}.get(k, ""): m.go(u.pos); m.view.focus = u.pos; break
	print("felled waiting ", s.events.filter(func(e): return e.e == "felled").size(), " falling ", m.view.falling.size())
	print(s.units.filter(func(u): return u.alive and u.kind in ["raider", "zombie", "camp"]).map(func(u): return "%s %s %s %d" % [u.kind, u.name, u.pos, u.hp]))
	m.speed = 1; await rest(int(OS.get_environment("REST")) if OS.has_environment("REST") else 90); RenderingServer.render_loop_enabled = true; await rest(5); await RenderingServer.frame_post_draw; get_viewport().get_texture().get_image().save_png("%s/p_%s.png" % [OS.get_environment("OUT"), k]); get_tree().quit()
