extends Node
## Two devices and one login, against tools/mock_cloud.py. A device is its files and what it remembers.
var m; var kept := {"A": {}, "B": {}}; var me := "A"; var bad := 0
const F := ["user://muck.save", "user://endless.save", "user://cloud.cfg"]
func ok(n: String, t: bool) -> void: print("%s %s" % ["ok  " if t else "FAIL", n]); bad += 0 if t else 1
func still() -> void:
	for i in 3: await get_tree().process_frame
	while m.cloud.busy: await get_tree().process_frame
	for i in 3: await get_tree().process_frame
	while m.cloud.busy: await get_tree().process_frame
func hold(d: String, net := true) -> void:      # put this device down, pick the other up
	m.save(); m.cloud.sync(); await still(); m.screen = "title"
	var k := {"un": m.unlocked}
	for f in F: k[f] = FileAccess.get_file_as_bytes(f) if FileAccess.file_exists(f) else null
	kept[me] = k; me = d; k = kept[d]; m.unlocked = k.get("un", 0)
	for f in F:
		if FileAccess.file_exists(f): DirAccess.remove_absolute(f)
		if k.get(f) != null: var o := FileAccess.open(f, FileAccess.WRITE); o.store_buffer(k[f]); o.close()
	var c = m.cloud; c.token = ""; c.revs = {}; c.seen = {}; c.name_ = ""; c._ready(); if not net: c.url = "http://127.0.0.1:1/"
	m.title(); await still()
func have(f: int) -> String: return FileAccess.get_md5(F[f]) if FileAccess.file_exists(F[f]) else ""
func play(secs: float) -> void:
	for i in secs * 10: m.sim.step(0.1)
	m.sim.events.clear(); m.save()
func _ready() -> void:
	m = load("res://main.tscn").instantiate(); add_child(m); for i in 5: await get_tree().process_frame
	var c = m.cloud; ok("nobody logged in, no fuss", not c.on() and m.hud.mark != null and m.hud.mark.text == "Log in")
	m.start(3, null, true); play(20); m.title(); var first := have(1)
	ok("short password", await c.enter("Tilly", "abc", true) == c.WRONG["pass"]); ok("new login", await c.enter("Tilly", "turnip99", true) == ""); await still(); ok("name shown", m.hud.mark.text == "Tilly"); ok("village sent", c.revs.get("endless", 0) == 1)
	await hold("B"); ok("other device is empty", have(1) == "" and not c.on()); ok("wrong password", await c.enter("Tilly", "nope99", false) == c.WRONG.wrong); ok("log in", await c.enter("tilly", "turnip99", false) == ""); await still()
	ok("village came over whole", have(1) == first)
	m.ui("forever"); await still(); ok("and plays on", m.screen == "play" and m.sim.long); play(30); m.ui("leave"); await still(); var second := have(1); ok("sent back", second != first and c.revs.endless == 2)
	await hold("A"); ok("first device catches up", have(1) == second and m.hud.modal == null)
	m.ui("forever"); play(30); m.ui("leave"); await still(); var third := have(1); var a_token: String = c.token
	var there: String = c.url; await hold("B", false); m.ui("forever"); await still(); play(45); m.ui("leave"); await still(); var fourth := have(1); ok("plays on with no internet", fourth != second and c.on() and c.revs.endless == 2)
	c.url = there; c.sync(); await still(); ok("asks which one", m.hud.modal != null and not c.clash.is_empty() and have(1) == fourth); print("     ", c.clash)
	m.hud.shut(); await c.choose(false); await still(); ok("takes the other", have(1) == third and FileAccess.get_md5(F[1] + ".old") == fourth)
	c.url = "http://127.0.0.1:1/"; m.ui("forever"); await still(); play(20); m.ui("leave"); await still(); var fifth := have(1)
	await hold("A"); c.url = there; m.ui("forever"); await still(); play(50); m.ui("leave"); await still()
	await hold("B"); ok("asks again", not c.clash.is_empty()); m.hud.shut(); await c.choose(true); await still(); ok("keeps this one", have(1) == fifth)
	await hold("A"); ok("and the first gets it", have(1) == fifth)
	# caught in the middle of playing
	m.ui("forever"); await still(); await hold("B"); m.ui("forever"); await still(); play(10); m.ui("leave"); await still(); var sixth := have(1)
	await hold("A"); m.screen = "play"; m.ui("forever"); await still()
	m.unlocked = 4; m.start(2); play(10); c.sync(); await still(); await hold("B"); ok("mission and medals come too", have(0) != "" and m.unlocked == 4)
	m.ui("continue"); await still(); ok("right mission", m.sim.mission == 2 and not m.sim.long); m.screen = "title"; DirAccess.remove_absolute(F[0]); m.unlocked = 5; c.sync(); await still()
	await hold("A"); ok("finished there, finished here", have(0) == "" and m.unlocked == 5)
	var t: String = c.token; c.token = "stolen"; c.sync(); await still(); ok("a dead login logs out and loses nothing", not c.on() and have(1) != "")
	c.token = t; c.leave(); await still(); ok("log out", not c.on() and m.hud.mark.text == "Log in"); c.token = t; ok("and the pass is dead", (await c.ask("muck_look", {"token": t})).get("error") == "out"); c.token = ""
	print("all good" if bad == 0 else "FAILED %d" % bad); get_tree().quit(bad)
