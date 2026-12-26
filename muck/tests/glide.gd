extends "res://tests/more.gd"
## People walk at an even speed on the screen, however fast the game is going
func _ready() -> void:
	get_window().size = Vector2i(390, 844); m = load("res://main.tscn").instantiate(); add_child(m); await rest(10); await press("Endless"); await rest(5)
	while m.hud.modal: m.hud.modal.queue_free(); m.hud.modal = null
	for sp in [1, 3, 4]:
		m.speed = sp; await rest(120); var was := {}; var got := {}
		for i in 400:
			await rest(1)
			for u in m.sim.folk():
				if not m.view.puppets.has(u.id): continue
				var p: Vector3 = m.view.puppets[u.id].position
				if u.anim == "walk" and u.path.size() > 1 and was.has(u.id): if not got.has(u.id): got[u.id] = []
				if u.anim == "walk" and u.path.size() > 1 and was.has(u.id): got[u.id].append(p.distance_to(was[u.id]))
				was[u.id] = p
		var c := 0.0; var n := 0
		for k in got:
			if got[k].size() < 60: continue
			var mean: float = got[k].reduce(func(a, b): return a + b) / got[k].size(); var d: float = sqrt(got[k].reduce(func(a, b): return a + (b - mean) * (b - mean), 0.0) / got[k].size()); c += d / maxf(mean, 0.0001); n += 1
		print("speed %d: unevenness %.2f over %d people" % [sp, c / maxi(n, 1), n])
	get_tree().quit()
