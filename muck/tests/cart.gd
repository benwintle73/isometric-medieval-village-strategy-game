extends SceneTree
## No larder at all: the pie man feeds them off the cart
func _init() -> void:
	for g in [500, 0]:
		var s := Sim.new(); seed(3); s.new_game(3, 103, false, true)
		for b in s.sites.duplicate(): if b.type in ["bakery", "market", "dairy", "coop", "pasture", "fishing"]: s._ruin(b)
		s.gold = g; for u in s.folk(): u.food = 5.0
		s._pies(); print(g, " -> ", s.gold, " food ", s.folk().map(func(u): return int(u.food)), " ", s.events.filter(func(e): return e.e == "note").map(func(e): return e.text).slice(-1))
	quit()
