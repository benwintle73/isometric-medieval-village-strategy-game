extends Node
## Walks through every screen of the real game and photographs each. OUT folder, STEPS list
var m: Node
func shot(n: String) -> void:
	for i in (14 if n.begins_with("who") else 3): await get_tree().process_frame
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
			"expo0", "expo1", "expo2", "expo3":      # every building of one age, side by side
				m.ui("forever_new"); m.ui("begin_now"); var q: Sim = m.sim; q.era = int(s.right(1))
				for b in q.sites.duplicate(): q._ruin(b)
				q.units = q.units.slice(0, 3)
				q._reveal(q.start, 30)
				var o := Vector2i(q.start) - Vector2i(8, 6)
				for a in [["hut", 0, 0], ["hut", 3, 0], ["hut", 6, 0], ["church", 9, 0], ["tower", 13, 0], ["bakery", 0, 5], ["wizard", 4, 5], ["coop", 7, 5], ["well", 10, 5], ["pasture", 11, 5]]:
					for y in range(-1, D.B[a[0]].h + 1): for x in range(-1, D.B[a[0]].w + 1): var t: Vector2i = o + Vector2i(a[1] + x, a[2] + y); q.terrain[t.y * D.S + t.x] = Sim.GRASS; q._a.set_point_solid(t, false)
					q._put(a[0], o + Vector2i(a[1], a[2]), true)
				m.view.show_sim(q); m.view.want_zoom = float(OS.get_environment("Z") if OS.has_environment("Z") else "20"); m.view.zoom = m.view.want_zoom; m.view.focus = q.start; m.speed = 0
				for i in 30: await get_tree().process_frame
				await shot(s)
			"age0", "age1", "age2", "age3":      # a played village, from tests/long.gd with DUMP
				var f := FileAccess.open("%s/%s.sav" % [OS.get_environment("SAVES"), s], FileAccess.READ); var q := Sim.new(); q.restore(f.get_var()); m.start(q.mission, q); m.view.focus = q.start
				if OS.has_environment("Z"): m.view.want_zoom = float(OS.get_environment("Z")); m.view.zoom = m.view.want_zoom
				for i in 40: await get_tree().process_frame
				await shot(s)
			"pets", "garden", "petsfar":      # everybody's animals by a garden
				m.ui("begin", 4); m.ui("begin_now"); var q: Sim = m.sim; q._reveal(q.start, 22); m.speed = 0
				for k in ["garden", "flowers", "flowers", "flowers", "flowers", "flowers"]:
					for i in 400: var t := Vector2i(q.start + Vector2.from_angle(i * 2.4) * (1.5 + 0.25 * sqrt(i))); if q.can_place(k, t, true) == "": var b := q._put(k, t, true); b.raw = 1.0; break
				var g: Vector2 = q.of("garden")[0].mid(); var n := 0
				for u in q.units: if u.kind in D.PETS: var a := n * 2.4; n += 1; u.pos = q._free_near(g + Vector2(cos(a), sin(a) * 0.7 + 0.5) * (2.3 + 0.12 * n)); u.anim = ["sit", "lie", "walk", "idle"][n % 4] if u.kind != "horse" else "graze"; u.face = Vector2.from_angle(n * 1.3)
				m.view.show_sim(q); m.view.want_zoom = 14 if s != "petsfar" else 28; m.view.zoom = m.view.want_zoom; m.view.focus = g; m.view.want_focus = g
				for i in 24: await get_tree().process_frame
				await shot(s)
			"shops0", "shops1", "shops2", "shops3":      # the high street and the undertaker, in each age
				var e := int(s.right(1)); m.ui("begin", 4); m.ui("begin_now"); var q: Sim = m.sim; q._reveal(q.start, 22); m.speed = 0; q.era = e; Puppet.era = e
				var put: Array = []
				for k in ["gym", "beauty", "barber", "cemetery"]:
					for i in 900: var t := Vector2i(q.start + Vector2(0, 6) + Vector2.from_angle(i * 2.4) * 0.35 * sqrt(i)); if q.can_place(k, t, true) == "": var b := q._put(k, t, true); b.style = e; put.append(b); break
				for b in q.sites: if b.type != "field": b.style = e
				var g: Vector2 = (put[0].mid() + put[1].mid() + put[2].mid() + put[3].mid()) * 0.25 + Vector2(0, 0.8); var n := 0
				var who: Array = q.grown(); for i in 6: who.append(q._folk(i % 2 == 0, g)); who[-1].age = 25.0
				for u in who:
					n += 1; u.inside = -1; u.age = 25.0; if n > 9: break
					var at: Array = [[put[0], 0], [put[0], 1], [put[0], -1]][n - 1] if n < 4 else [put[1 + n % 2], n % 3 - 1]
					u.pos = Vector2(at[0].door()) + Vector2(0.5 + at[1], 0.5 if n < 4 else 1.0 + 0.5 * (n % 2)); u.face = Vector2(0, 1); u.anim = "lift" if n < 3 else ("flex" if not u.girl and n < 6 else ("preen" if u.girl and n % 3 else "flirt"))
				q.graves.append({"pos": g, "name": "Old Tom", "age": 80, "id": -9, "t": q.time, "s": -1, "by": -1}); q._undertake()
				for u in q.units: if u.kind == "undertaker": u.task = {"g": -9, "got": true, "n": 0.0}; q.graves[-1].by = u.id; u.anim = "walk"; u.face = Vector2(-1, 0.05); u.pos = Vector2(put[3].door()) + Vector2(1.0, 0.9)
				m.view.show_sim(q); m.view.want_zoom = 15; m.view.zoom = 15; m.view.focus = g; m.view.want_focus = g; m.hud.over.hide()
				for i in 24: await get_tree().process_frame
				await shot(s)
			"which": m.hud.which({"k": "endless", "here": "Year 34, 22 people", "there": "Year 41, 30 people", "ago": 9000}); await shot(s); m.hud.shut()
			"speed": m.hud.speeds(); await shot(s); m.ui("resume")
			"whodog": var dg: U = m.sim.pets("dog")[0]; m.picked = [dg.id]; m._reopen(); await shot(s)
			"bed": m.ui("close"); m.site_id = m.sim.of("flowers")[0].id; m._reopen(); await shot(s)
			"jobs": m.hud.jobs(); await shot(s)
			"newage": m.hud.age(2); await shot(s); m.ui("resume")
			"welcome": m.ui("forever_new"); await shot(s)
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
