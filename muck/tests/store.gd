extends "res://tests/hands.gd"
## Wide pictures of a grown village for a shop page, from saves. SAVE=file N=name OUT=folder
func snap(n: String, p: Vector2, z: float, hud := false) -> void:
	m.hud.visible = hud; m.view.want_focus = p; m.view.focus = p; m.view.want_zoom = z; m.view.zoom = z; await rest(25); RenderingServer.render_loop_enabled = true; await rest(5); await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png("%s/%s_%s.png" % [OS.get_environment("OUT"), OS.get_environment("N"), n]); RenderingServer.render_loop_enabled = false; print(n)
func _ready() -> void:
	RenderingServer.render_loop_enabled = false; get_window().size = Vector2i(1600, 900); seed(5)
	m = load("res://main.tscn").instantiate(); add_child(m); await rest()
	var s := Sim.new(); s.restore(FileAccess.open(OS.get_environment("SAVE"), FileAccess.READ).get_var()); m.start(s.mission, s, true); await rest(5); if m.hud.modal: m.ui("resume")
	s.time = (floorf(s.time / D.DAY / 8.0) * 8.0 + 2.0) * D.DAY + 14.0; s.beds.clear()
	m.speed = 3; for i in 200: s.step(0.1); s.events.clear()
	m.speed = 0; m.view.snow = 0.0; m.view.leaf = Color(0.24, 0.36, 0.11); await rest(30); m.view.snow = 0.0; var c: Vector2 = m.middle(); var best := c; var bn := 0
	for i in 200: var p := c + Vector2.from_angle(i * 2.4) * 0.7 * sqrt(i); var k: int = s.folk().filter(func(u): return u.inside < 0 and u.pos.distance_to(p) < 6.0).size(); if k > bn: bn = k; best = p
	await snap("near", best, 21.0); await snap("hud", c, 30.0, true); get_tree().quit()
