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
			"letter": m.ui("mission", 0); await shot(s)
			"play":
				m.ui("begin", 0); m.ui("begin_now")
				for i in 600:
					if i % 20 == 0: Bot.act(m.sim)
					m.sim.step(0.1)
				for i in 8: await get_tree().process_frame
				m.view.zoom = m.view.want_zoom; await shot(s)
			"build": m.ui("tab", "build"); await shot(s)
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
