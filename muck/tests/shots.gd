extends "res://tests/maureen.gd"
## Pictures of the business with Maureen. OUT=folder, HOW=eggs or dog
func snap(n: String) -> void:
	m.view.focus = m.view.want_focus; m.view.zoom = m.view.want_zoom; await rest(8); await RenderingServer.frame_post_draw; get_viewport().get_texture().get_image().save_png(OS.get_environment("OUT") + "/" + n + ".png"); print(n)
func _ready() -> void:
	get_window().size = Vector2i(390, 700) if finger else Vector2i(1100, 640)
	m = load("res://main.tscn").instantiate(); add_child(m); await rest(); await begin(); get_viewport().scaling_3d_scale = 1.0; var s: Sim = m.sim; var her := Maureen.cow(s); var how := OS.get_environment("HOW")
	s.time = 14.0; her.pos = s.start + Vector2(-2, 3); her.wait = 30; m.view.want_zoom = 22; m.go(her.pos); await run(3, func(): return false); await snap("1_" + how)
	s.order([s.grown()[0].id], her.pos, her.id); await run(300, func(): return s.star.tries > 0); await rest(20); await snap("2_" + how)
	await press("Lay a trail of eggs" if how == "eggs" else "Send Summer"); await run(22 if how == "eggs" else 14, func(): return false); m.view.want_zoom = 20; m.go(her.pos); await snap("3_" + how)
	await run(1200, func(): return s.star.state == "in"); await snap("4_" + how)
	for i in 60: await get_tree().create_timer(0.2).timeout; if m.hud.modal: break
	await rest(20); await snap("5_" + how); m.hud.shut(); m.ui("grow"); await rest(20); await snap("6_" + how); get_tree().quit()
