extends Node
## Plays a mission with the bot for a while and takes pictures. M mission, T seconds list, Z zoom, OUT folder
func _ready() -> void:
	var s := Sim.new(); var e := func(k, d): return OS.get_environment(k) if OS.has_environment(k) else d
	seed(1); s.new_game(int(e.call("M", "1")))
	var v := View.new(); add_child(v); v.show_sim(s); v.zoom = float(e.call("Z", "34")); v.want_zoom = v.zoom
	v.cam.current = true
	if OS.has_environment("ALL"): s.fog.fill(1)
	for ts in e.call("T", "10").split(","):
		var n := 0
		while s.time < float(ts):
			if n % 20 == 0: Bot.act(s)
			s.step(0.1); s.events.clear(); n += 1
		if OS.has_environment("AT"): var a: PackedStringArray = OS.get_environment("AT").split(","); v.focus = Vector2(float(a[0]), float(a[1])); v.want_focus = v.focus
		if e.call("AT2", "") == "far": v.focus = s.far; v.want_focus = s.far
		for i in 40: v.refresh(0.2, 1.0)
		v._season(1.0)
		for i in 4: v.refresh(0.01, 1.0); await get_tree().process_frame
		await RenderingServer.frame_post_draw
		get_viewport().get_texture().get_image().save_png("%s/m%d_%s.png" % [e.call("OUT", "/tmp"), s.mission, ts])
	get_tree().quit()
