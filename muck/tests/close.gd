extends "res://tests/draw.gd"
## Bridges seen from close by: some left over from an old save, one across a wide river, one on the slant. OUT=folder
func _ready() -> void:
	RenderingServer.render_loop_enabled = false
	var s: Sim = await open_game(); get_window().size = Vector2i(800, 560); pass
	for i in s.fog.size(): s.fog[i] = 1
	s.fog_dirty = true
	var c := Vector2i(s.start) + Vector2i(0, 6); var wet := []
	for y in range(-4, 8): for x in range(-9, 10):
		var t := c + Vector2i(x, y); if s.ground(t) in [Sim.TREE, Sim.ROCK]: s.terrain[t.y * D.S + t.x] = Sim.GRASS; s._a.set_point_solid(t, false)
	for x in range(-9, 10): wet.append(c + Vector2i(x, 0 if x < 0 else x / 2)); wet.append(c + Vector2i(x, 1 + (0 if x < 0 else x / 2)))
	for t in wet: var o := s.at(t); if o: s.sites.erase(o); s._block(o, false)
	for t in wet: s.terrain[t.y * D.S + t.x] = Sim.WATER; s.dug[t] = Sim.GRASS
	for x in [-6, -5, -4]: for y in 2: if x != -4 or y == 0: s.terrain[(c.y + y) * D.S + c.x + x] = Sim.BRIDGE
	var d := s.save(); d.erase("turns"); s = Sim.new(); s.restore(d)
	for t in [c + Vector2i(0, 0), c + Vector2i(5, 2)]:
		var o := Span.best(s, t)
		if o.has("e"): print(o.e); continue
		for q in o.t: s.turns[q] = o.d; River.done(s, q, "bridge")
	m.start(s.mission, s, true); m.speed = 0; await rest(5); if m.hud.modal: m.ui("resume")
	m.speed = 0
	s.time = floorf(s.time / D.DAY) * D.DAY + 12.0
	for i in s.folk().size(): s.folk()[i].pos = Vector2(c) + [Vector2(-5.5, 0.6), Vector2(-4.4, 1.4), Vector2(0.5, 0.9), Vector2(0.5, -0.6), Vector2(5.5, 2.4), Vector2(-3.5, 2.6)][i % 6]
	for a in [["1", -4.0], ["2", 3.5]]: m.go(Vector2(c) + Vector2(a[1], 1.5)); m.view.want_zoom = 11.0; m.view.zoom = 11.0; m.view.focus = m.view.want_focus; await rest(10); await hush(); await shot("c" + a[0])
	get_tree().quit()
