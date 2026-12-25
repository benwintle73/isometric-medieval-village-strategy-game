extends Node
# art check: run the sim to a few moments and photograph the bare world
func _ready() -> void:
	var w := World.new(); add_child(w)
	var cl := CanvasLayer.new(); add_child(cl)
	var r := ColorRect.new(); r.set_anchors_preset(Control.PRESET_FULL_RECT)
	var m := ShaderMaterial.new(); m.shader = load("res://view/shaders/page.gdshader"); r.material = m
	r.mouse_filter = Control.MOUSE_FILTER_IGNORE
	cl.add_child(r); w.page_mat = m
	var s := Sim.new(); s.new_game(1)
	s.cmd_place("field", Vector2i(16, 28)); s.cmd_place("watchpost", Vector2i(20, 25)); s.cmd_place("cottage", Vector2i(9, 24))
	s.coin += 60; s.first("barn").store.timber = 60; s.cmd_place("brazier", Vector2i(14, 32)); s.cmd_place("fishery", Vector2i(24, 23)); s.cmd_place("bakery", Vector2i(20, 14)); s.cmd_place("granary", Vector2i(12, 16))
	w.bind(s)
	var shots := [[0.35, 16.0, Vector3(17, 0, 24)], [8.9, 10.0, Vector3(14, 0, 27)], [10.25, 12.0, Vector3(16, 0, 27)], [10.68, 15.0, Vector3(17, 0, 28)], [13.5, 26.0, Vector3(20, 0, 24)]]
	var trained := false
	for q in shots:
		while s.time < q[0] * 100.0:
			s.step(0.1); s.events.clear()
			if not trained and s.first("watchpost"): trained = s.cmd_train(s.villagers[5].id, "guard") == ""
		w.zoom_goal = q[1]; w.focus_goal = q[2]
		for i in 5: w.sync(5.0 if i < 3 else 0.02, 1.0); await RenderingServer.frame_post_draw
		get_viewport().get_texture().get_image().save_png("user://shot_%02d.png" % int(q[0]))
	print("shots ok"); get_tree().quit()
