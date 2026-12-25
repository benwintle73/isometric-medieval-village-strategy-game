class_name Ways
extends AStarGrid2D
## Paths that respect fences. A pasture is not solid, but its edge is, apart from the gate.
var pen := PackedInt32Array()      # which pasture each tile is in, 0 for none
var gates := {}                    # outside tile -> the tile just inside
var fenced := false

func setup(n: int) -> void: pen.resize(n * n); pen.fill(0); gates.clear(); fenced = false
func fence(s: Site, on: bool) -> void:
	for y in s.h: for x in s.w: pen[(s.tile.y + y) * region.size.x + s.tile.x + x] = s.id if on else 0
	if on: gates[s.door()] = s.door() - Vector2i(0, 1); fenced = true
	else: gates.erase(s.door()); fenced = gates.size() > 0
func through(a: Vector2i, b: Vector2i) -> bool:      # would that step go through a fence?
	var w := region.size.x
	if pen[a.y * w + a.x] == pen[b.y * w + b.x]: return false
	return not (gates.get(a, a) == b or gates.get(b, b) == a)
func _compute_cost(a: Vector2i, b: Vector2i) -> float:
	var c := 1.0 if a.x == b.x or a.y == b.y else 1.41421356
	return c + 4000.0 if fenced and through(a, b) else c
