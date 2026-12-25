extends Node
## Walks through every screen of the real game and photographs each. OUT folder, STEPS list
var m: Node
func shot(n: String) -> void:
	for i in (14 if n == "who" else 3): await get_tree().process_frame
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png("%s/%s.png" % [OS.get_environment("OUT"), n])
func _ready() -> void:
	m = load("res://main.tscn").instantiate(); add_child(m); await get_tree().process_frame; await get_tree().process_frame
	for s in OS.get_environment("STEPS").split(","):
		match s:
			"title": await shot(s)
			"campaign": m.ui("campaign"); await shot(s)
			"campaign2": m.unlocked = 9; m.hud.campaign(9); await shot(s)
			"campaign1": m.hud.campaign(9, 0); await shot(s)
			"letter6", "letter15": m.ui("mission", int(s)); await shot(s)
			"new6", "new7", "new9", "new11":
				m.ui("begin", int(s)); m.ui("begin_now"); if s == "new11": m.sim.owed = 1
				if s == "new9": m.sim._reveal(m.sim.far, 9); m.go(m.sim.far); m.view.focus = m.sim.far; m.view.zoom = 15; m.view.want_zoom = 15
				for i in 40: await get_tree().process_frame
				await shot(s)
			"letter": m.ui("mission", 0); await shot(s)
			"play":
				m.ui("begin", 0); m.ui("begin_now")
				for i in 600:
					if i % 20 == 0: Bot.act(m.sim)
					m.sim.step(0.1)
				for i in 8: await get_tree().process_frame
				m.view.zoom = m.view.want_zoom; await shot(s)
			"build": m.ui("tab", "build"); await shot(s)
			"wheat":
				m.sim.season(); m.ui("begin", 1); m.ui("begin_now"); m.speed = 0; var c0 := Vector2i(m.sim.start)
				for q in 4: var fs: Site = null; for i in 300: fs = m.sim._put("field", c0 + Vector2i(Vector2.from_angle(i * 2.4) * 0.4 * sqrt(i)), true) if fs == null else fs; if fs: for j in 16: fs.crop[j] = [1.0, 0.75, 0.4, 0.1][q]
				m.sim._reveal(m.sim.start, 14); var f1: Site = m.sim.of("field")[0]; m.go(f1.mid()); m.view.focus = f1.mid(); m.view.zoom = 17; m.view.want_zoom = 17; for i in 12: await get_tree().process_frame
				await shot(s)
			"gather": m.ui("gather"); m.sim.mark_near(m.sim.start, "wood", 6); m.sim.mark_near(m.sim.start, "stone", 3); var tk: Vector2i = m.sim.marks.keys()[0]; m.go(Vector2(tk)); m.view.focus = Vector2(tk); await shot(s)
			"chop", "mine", "fell":
				var rk: String = "stone" if s == "mine" else "wood"; var w: U = m.sim.grown()[2 if s == "mine" else 0]; m.ui("close"); m.sim.marks.clear()
				var tr: Vector2i = m.sim._next_res(w, m.sim.start, rk, 14); var by: Vector2i = m.sim._stand(m.sim.start, tr); w.pos = Vector2(by) + Vector2(0.5, 0.5); w.inside = -1; w.food = 90; w.water = 90; m.speed = 1
				m.sim._task(w, {"k": "chop", "t": tr, "r": rk}, true); m.go(Vector2(tr)); m.view.focus = Vector2(tr); m.view.zoom = 13; m.view.want_zoom = 13
				if s == "fell": m.speed = 0; m.sim._cleared(w, tr, rk); m.view.event(m.sim.events.filter(func(e): return e.e == "felled")[-1]); m.view._falls(0.75)
				else: for i in 9: m.sim._do_folk(w, 0.1); await get_tree().process_frame
				await shot(s)
			"place": m.sim.gold += 300; m.ui("place", "hut"); await shot(s)
			"money": m.ui("tab", "money"); await shot(s)
			"map": m.ui("tab", "map"); await shot(s)
			"who": var u: U = m.sim.grown()[0]; m.go(u.pos); m.view.focus = u.pos; m.pick([u.id]); m.sim.say(u, "select"); await shot(s)
			"site": m.pick_site(m.sim.of("hut")[0]); await shot(s)
			"menu": m.ui("close"); m.ui("menu"); await shot(s)
			"help": m.hud.help(); await shot(s)
			"win": m.hud.shut(); m.sim.result = "win"; m.sim.why = "Every goal met."; await shot(s)
			"lose": m.hud.shut(); m.sim.result = "lose"; m.sim.why = "Nobody is left."; m.hud.ending(); await shot(s)
	get_tree().quit()
