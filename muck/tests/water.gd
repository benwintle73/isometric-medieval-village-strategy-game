extends "res://tests/scene.gd"
func _ready() -> void:
	await begin()
	for k in ["hut", "hut", "hut", "well", "coop"]: put(k)
	for i in 8: s._folk(i % 2 == 0, s._free_near(s.start)).age = 24.0
	v.show_sim(s); var c := Vector2i(s.start) + Vector2i(0, 5)
	for row in 2: for x in range(-10, 11): River.mark(s, c + Vector2i(x, row + int(roundf(sin(x * 0.45) * 2.0))), "dig")
	await run(150, func(): return false); await snap("1_dig", Vector2(c), 14)
	await run(1500, func(): return s.digs.is_empty()); await snap("2_river", Vector2(c), 18)
	var b: Array = v.spans.keys(); if b.size(): await snap("3_bridge", Vector2(b[0]), 7)
	s.time += 0.0; v._season(1.0); await snap("4_far", Vector2(c), 32); get_tree().quit()
