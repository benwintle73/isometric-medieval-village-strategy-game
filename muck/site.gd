class_name Site
extends RefCounted
## A building, a field or a fence full of cows.
var id := 0
var type := ""
var tile := Vector2i.ZERO
var w := 1
var h := 1
var done := false
var work := 0.0
var hp := 1.0
var stock := 0               # eggs, milk or loaves, ready to eat
var raw := 0.0               # eggs in the straw, or wheat waiting for the oven
var crop: Array = []         # one growth figure per square: -1 bare, 0 sown, 1 ripe, -2 reaped
var sow := false             # the player has said so
var wheat := 0
var burn := 0.0
var gift := false            # cost nothing
var sort := 0                # which flowers
var brood := 0.0             # until the next piglet or lamb
var style := 0               # which age it is built in; see Long

func pack() -> Dictionary:
	var d := {}
	for p in get_property_list():
		if p.usage & PROPERTY_USAGE_SCRIPT_VARIABLE:
			var x = get(p.name)
			d[p.name] = x.duplicate(true) if x is Dictionary or x is Array else x
	return d
func mid() -> Vector2: return Vector2(tile) + Vector2(w, h) * 0.5
func door() -> Vector2i: return tile + Vector2i(w / 2, h)
