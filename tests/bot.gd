extends RefCounted
## A plain, competent player. Uses only the commands the interface uses.
var s: Sim
var did := {}
func once(k: String, ok: bool) -> bool:
	if did.has(k) or not ok: return false
	did[k] = s.day() + s.frac()
	return true
func who(n: String): 
	for v in s.villagers: if v.name == n: return v
func fields() -> Array: return s.buildings.filter(func(b): return b.type == "field")
func place_near(type: String, c: Vector2i, r := 9) -> String:
	var best := Vector2i(-1, -1)
	var bd := 1e9
	for y in range(c.y - r, c.y + r + 1):
		for x in range(c.x - r, c.x + r + 1):
			var t := Vector2i(x, y)
			if Vector2(t - c).length() < bd and s.can_place(type, t) == "":
				bd = Vector2(t - c).length(); best = t
	return s.cmd_place(type, best) if best.x >= 0 else "no room"
func think(st: String) -> void:
	if st == "none": return
	if once("field2", s.time > 5): place_near("field", Vector2i(16, 28))
	if once("fishery", s.day() >= 1 and s.stored("timber") >= 4): place_near("fishery", Vector2i(25, 25), 5)
	if once("bake", s.season() == 1 and s.stored("timber") >= 8 and s.coin >= 25 and st == "hoard"): place_near("bakery", Vector2i(20, 26))
	# price: raise while people can stand it, ease off when a house cannot pay
	if fmod(s.time, 20.0) < 0.11:
		var poor := s.hardship().any(func(h): return h.why == "poor")
		var want := 2
		if poor: want = 1 if s.price > 1 else 0
		elif s.coin < 25 and s.households.all(func(h): return h.coin > 6): want = 3
		s.cmd_price(want)
	if st == "bell":
		if once("scout", s.day() >= 0 and s.frac() > 0.1): s.cmd_order([who("Tamsin").id], {"kind": "scout", "tile": Vector2i(37, 15)})
		if once("mend", did.has("scout") and s.first("bell", false).known and s.stored("timber") >= 5):
			s.cmd_approve(s.first("bridge", false).id); s.cmd_order([who("Tamsin").id], {"kind": "build", "bid": s.first("bridge", false).id})
		if once("bell", s.first("bridge") != null and s.coin >= 5 and s.stored("timber") >= 3):
			s.cmd_approve(s.first("bell", false).id); s.cmd_order([who("Tamsin").id], {"kind": "build", "bid": s.first("bell", false).id})
	if st == "guard":
		if once("post", s.day() >= 1 and s.stored("timber") >= 7): place_near("watchpost", Vector2i(17, 25), 7)
		if once("g1", s.first("watchpost") != null and s.coin >= 12): s.cmd_train(who("Tamsin").id, "guard")
		if once("g2", did.has("g1") and s.season() >= 1 and s.coin >= 12 and s.day() >= 9): s.cmd_train(who("Col").id, "guard")
		if once("bz", did.has("g1") and s.stored("timber") >= 5): place_near("brazier", Vector2i(14, 32))
		if once("bz2", did.has("bz") and s.season() == 2 and s.stored("timber") >= 4): place_near("brazier", Vector2i(18, 21))
	# harvest late into dusk when the frost is close
	if st != "none" and s.season() == 2 and s.season_day() >= 2 and s.frac() > 0.55 and s.frac() < 0.6:
		for f in fields():
			if f.plots.any(func(p): return p.s == "ripe") and once("late%d_%d" % [f.id, s.day()], true):
				s.cmd_order([who("Osric").id, who("Hesper").id], {"kind": "harvest", "bid": f.id}); break
