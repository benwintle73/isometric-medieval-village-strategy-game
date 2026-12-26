class_name Larder
## What one more of each would put on the table in a day, near enough. Measured in long games, not worked out
static func each(s: Sim) -> Dictionary:
	var k := Long.k(s.era); var p := s.plenty
	return {"field": roundi(8.0 * Long.LOAVES[k] / 2.0 * p * (2 if p > 1.3 else 1)), "pasture": roundi(8.0 * (1.0 + k / 3.0) * p), "fishing": roundi(11.0 * (1.0 + k * 0.5) * p), "coop": roundi(4.6 * (1.0 + 0.55 * k) * p)}
