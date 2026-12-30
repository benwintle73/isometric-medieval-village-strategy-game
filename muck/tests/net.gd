extends SceneTree
## Friends, a code, strangers, and a line that drops. -- hub | house  (needs tools/mock_hub.mjs, or server.gd, running)
var bad := 0; var how := "hub"
func ok(b: bool, t: String) -> void:
	if not b: bad += 1; print("FAILED: ", t)
	else: print("ok ", t)
var woes: Array = []
func sit(n: String) -> Net:
	var x := Net.new(); root.add_child(x); x.key = "%s-0123456789abcdef-%d" % [n, randi()]; x.name_ = n; x.last = {}
	x.trouble.connect(func(t, _f): woes.append(n + ": " + t)); return x
func until(f: Callable, secs := 8.0) -> bool:
	var t0 := Time.get_ticks_msec()
	while Time.get_ticks_msec() - t0 < secs * 1000:
		if f.call(): return true
		await process_frame
	return false
func rest(s: float) -> void: await create_timer(s).timeout
func _initialize() -> void: go()
func go() -> void:
	Engine.max_fps = 60; how = OS.get_cmdline_user_args()[0]; await process_frame
	var a := sit("Ann"); var b := sit("Bert"); var c := sit("Cyd"); await process_frame
	a.make({"seats": 4, "mode": "sandbox", "seed": 21}); ok(await until(func(): return a.lobby.size() > 0), "Ann makes a game"); await rest(0.5); var code: String = a.code
	b.join(code.to_lower()); ok(await until(func(): return b.lobby.size() > 0), "Bert comes in with the code"); ok(await until(func(): return a.lobby.folk.size() == 2), "and Ann can see")
	c.join("ZZZZZ"); ok(await until(func(): return woes.any(func(t): return t.begins_with("Cyd")), 16), "a wrong code says so"); c.leave()
	var began := [0]; for x in [a, b]: x.began.connect(func(): began[0] += 1)
	a.start(); ok(await until(func(): return began[0] == 2), "both are in"); await rest(1.5); ok(a.mirror.units.size() > 8 and b.mirror.units.size() > 8, "with a village each")
	ok(b.mirror.slot == 1 and a.mirror.slot == 0, "in the right chairs"); var g: int = b.mirror.gold; var said := [""]
	for k in 200: var t := Vector2i(b.mirror.start) + Vector2i(randi_range(-10, 10), randi_range(-10, 10)); if b.mirror.can_place("hut", t) == "": b.mirror.place("hut", t); break
	ok(await until(func(): return b.mirror.gold < g), "Bert builds something"); b.question({"c": "send", "k": "raid", "to": 0}, func(d): said[0] = d.get("err", "")); ok(await until(func(): return said[0] != ""), "and is told no when it is no: " + said[0])
	c.join(code); ok(await until(func(): return c.mirror != null and c.mirror.units.size() > 5), "Cyd comes late and gets a computer's")
	b.sock.close(); b.up = false; b.sock = WebSocketPeer.new(); var n0: float = b.mirror.time; await rest(1); ok(await until(func(): return b.mirror.time > n0 + 4 and b.quiet < 1.0, 14), "Bert's line drops and comes back by itself")
	var bk := b.key; b.leave(); await rest(0.5); var b2 := sit("Bert"); await process_frame; b2.key = bk; b2.join(code); ok(await until(func(): return b2.mirror and b2.mirror.units.size() > 5 and b2.mirror.slot == 1, 14), "Bert shuts the game, opens it again, and it is all still there")
	if how == "hub":      # the one being the server goes away, and comes back
		var l := a.last.duplicate(); var ak := a.key; var gold: int = a.room.realm.sims[0].gold; a.leave(); await rest(1.0); var a2 := sit("Ann"); await process_frame; a2.key = ak; a2.last = l; a2.resume(); ok(await until(func(): return a2.mirror and a2.mirror.units.size() > 5), "Ann opens it up again"); ok(absi(a2.mirror.gold - gold) < 30, "where it was"); a = a2
		ok(await until(func(): return b2.quiet < 1.0 and b2.lobby.size() > 0 and a2.room.live() >= 2, 25), "and the others find their way back")
	var d := sit("Dot"); await process_frame; d.look(); ok(await until(func(): return d.lobby.size() > 0, 12), "Dot looks for a game, and has to start one"); var e := sit("Eve"); await process_frame; await rest(1); e.look(); ok(await until(func(): return e.lobby.size() > 0, 12), "Eve looks too"); ok(e.lobby.get("code", "e") == d.lobby.get("code", "d"), "and they find each other")
	for x in root.get_children(): if x is Net: x.leave()
	print("woes: ", woes); print("net %s: %s" % [how, "all good" if bad == 0 else "%d BAD" % bad]); quit(bad)
