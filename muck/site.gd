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
var paid := -1               # what it did cost, for the money back
var sort := 0                # which flowers
var brood := 0.0             # until the next piglet or lamb
var size := 0                # a hut: 1 with a room on the side, 2 with another floor. See Home
var purse := 0.0             # what they have put by for the next
var tiers: Array = []        # the Folly: which age each storey was built in
var top := ""                # and who is on it
var begun := true            # false while it is only pegs and string: nobody has come to build it yet, or somebody is standing on it
var turn := 0                # which way the door faces, in quarter turns: 0 down the map, 1 right, 2 up, 3 left
var fell := 0                # 1 to be pulled down, 2 and somebody has got hold of some gunpowder. See Wreck
var down := 0.0              # how much of it is down
var fuse := 0.0
var fire := 0.0             # how hard it is burning, 0 to 1. See Doom
var lit := -1                # who lit it
var shoo := 0.0              # how long they have been shooing
var ajar := 0.0              # somebody has left the gate open, until then
var team := -1               # whose it is, in Havoc Mode, when it is not yours
var style := 0               # which age it is built in; see Long

static var mine: Array = []      # what there is to save, looked up once
func pack() -> Dictionary:
	if mine.is_empty(): for p in get_property_list(): if p.usage & PROPERTY_USAGE_SCRIPT_VARIABLE and p.name != "mine": mine.append(p.name)
	var d := {}
	for k in mine:
		var x = get(k); d[k] = x.duplicate(true) if x is Dictionary or x is Array else x
	return d
func mid() -> Vector2: return Vector2(tile) + Vector2(w, h) * 0.5
const FIXED := ["wall", "gate", "watch", "field", "green", "folly", "well", "flowers"]      # the same from every side, or as good as
## From how it was drawn to how it stands
static func spun(v: Vector2, t: int) -> Vector2: return [v, Vector2(v.y, -v.x), -v, Vector2(-v.y, v.x)][posmod(t, 4)]
static func span(k: String, t: int) -> Vector2i: var d: Dictionary = D.B[k]; return Vector2i(d.h, d.w) if t % 2 else Vector2i(d.w, d.h)
static func door_of(k: String, at: Vector2i, t: int) -> Vector2i:
	var d: Dictionary = D.B[k]; return Vector2i((Vector2(at) + Vector2(span(k, t)) * 0.5 + spun(Vector2(d.w / 2 + 0.5 - d.w * 0.5, d.h * 0.5 + 0.5), t)).floor())
func out() -> Vector2i: return Vector2i(spun(Vector2(0, 1), turn))
func door() -> Vector2i: return tile + Vector2i(w / 2, h) if turn == 0 else door_of(type, tile, turn)
## So far out from the door, and so far along the wall
func front(along: float, away: float) -> Vector2: return Vector2(door()) + Vector2(0.5, 0.5) + spun(Vector2(along, away), turn)
func size0() -> Vector2i: return Vector2i(h, w) if turn % 2 else Vector2i(w, h)
