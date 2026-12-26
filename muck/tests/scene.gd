extends Node
## Pictures of a proposal, a wedding and the hospital. OUT=folder, E=age
var v := View.new(); var s: Sim
func snap(n: String, p: Vector2, z := 13.0) -> void:
	v.focus = p; v.want_focus = p; v.zoom = z; v.want_zoom = z; RenderingServer.render_loop_enabled = true
	for i in 4: v.refresh(0.016, 0.01); await get_tree().process_frame
	await RenderingServer.frame_post_draw; get_viewport().get_texture().get_image().save_png("%s/%s.png" % [OS.get_environment("OUT"), n]); RenderingServer.render_loop_enabled = false; print(n)
func run(n: int, f: Callable) -> bool:
	for i in n:
		for u in s.folk(): u.food = maxf(u.food, 70); u.water = maxf(u.water, 70)
		s.step(0.1); v.refresh(0.1, 1.0)
		for e in s.events: v.event(e)
		s.events.clear()
		if f.call(): return true
		if i % 20 == 0: await get_tree().process_frame
	print("gave up"); return false
func put(k: String) -> Site:
	s.wood = 999; s.stone = 999
	for i in 1600: var t := Vector2i(s.start + Vector2.from_angle(i * 2.4) * 0.5 * sqrt(i)); if s.can_place(k, t) == "": var b := s._put(k, t, true); b.style = s.era; return b
	return null
func begin() -> void:
	RenderingServer.render_loop_enabled = false; seed(3); add_child(v); s = Sim.new(); s.new_game(3, 12, true, true); s.gold = 9999; s.era = int(OS.get_environment("E")); s.time = Long.AGES[s.era].from / D.AGE + 4.0; for i in 6: s.step(0.1)
func _ready() -> void:
	await begin()
	for k in ["church", "hospital", "hut", "hut", "hut", "well", "coop"]: put(k)
	for i in 10: s._folk(i % 2 == 0, s._free_near(s.start)).age = 24.0
	for u in s.grown(): u.mate = -1
	v.show_sim(s); var man := func(k: String) -> U: var a := s.folk().filter(func(u): return u.task.get("k", "") == k); return a[0] if a.size() else null
	await run(600, func(): var m: U = man.call("propose"); return m != null and m.task.t > 2.0); var m: U = man.call("propose"); await snap("1_kneel", m.pos, 7.5)
	await run(200, func(): return m.task.get("i", 9) == 3 and m.task.t > 9.6); await snap("2_answer", m.pos, 7.5)
	await run(1500, func(): return s.wed.get("st", 0) == 1 and s.wed.t > 3.0); var c: Vector2 = s.wed.at + Vector2(0, 1.8); await snap("3_vows", c, 13)
	await run(300, func(): return s.wed.has("kiss") and s.time > s.wed.kiss + 1.2); await snap("4_kiss", c, 9)
	await run(60, func(): return s.wed.has("kiss") and s.time > s.wed.kiss + 3.4); await snap("5_cheer", c, 13)
	var a := s.grown(); for i in 5: Ward.fall(s, a[i], ["belly", "rash", "leg", "flu", "itch"][i])
	for i in 5: a[i].ill = ["belly", "rash", "leg", "flu", "itch"][i]
	var h: Site = s.of("hospital")[0]; await run(900, func(): return Ward.queue(s, h.id).any(func(u): return u.task.get("p", 0) == 1 and u.wait > 2.0) and Ward.queue(s, h.id).size() > 2); await snap("6_doctor", h.mid() + Vector2(0, 1.6), 10)
	get_tree().quit()
