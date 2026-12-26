extends "res://tests/scene.gd"
## The caves and the pyramids. E=-2 or -1
func _ready() -> void:
	await begin(); for b in s.sites: b.style = s.era
	for k in ["church", "hospital", "hut", "tower", "wizard", "bakery", "stable", "beauty", "barber", "gym", "pasture", "well"]: put(k)
	for i in 10: s._folk(i % 2 == 0, s._free_near(s.start)).age = 24.0 if i < 8 else 64.0
	s.grown()[3].job = "soldier"; s.grown()[4].job = "wizard"; for i in 3: s._folk(i % 2 == 0, s._free_near(s.start)).age = 7.0
	v.show_sim(s); v.dry = 0.55 if s.era == -1 else 0.0; await run(60, func(): return false); await snap("1_all", s.start, 34); await snap("2_near", s.start + Vector2(0, 2), 17)
	var i := 0
	for u in s.folk(): if u.inside < 0 and i < 9: u.pos = s.start + Vector2(i % 5 - 2.0, 2.5 + i / 5 * 1.2 + (i % 5) * 0.05); u.face = Vector2(1, 1).normalized(); u.anim = "idle"; i += 1
	await snap("3_people", s.start + Vector2(0, 3), 6.5); await snap("4_far", s.start + Vector2(8, -6), 24); get_tree().quit()
