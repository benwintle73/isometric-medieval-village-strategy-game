class_name Ent
## Plain data. Everything refers to everything else by id, so a save is just the fields.

static func pack(o: Object) -> Dictionary:
	var d := {}
	for p in o.get_property_list():
		if p.usage & PROPERTY_USAGE_SCRIPT_VARIABLE:
			var x = o.get(p.name)
			d[p.name] = x.duplicate(true) if (x is Dictionary or x is Array) else x
	return d

static func unpack(o: Object, d: Dictionary) -> Object:
	for k in d:
		var x = d[k]
		o.set(k, x.duplicate(true) if (x is Dictionary or x is Array) else x)
	return o

class Household:
	var id := 0
	var surname := ""
	var coin := 0
	var home := -1

class Villager:
	var id := 0
	var name := ""
	var surname := ""
	var female := false
	var household := 0
	var partner := -1
	var parents: Array = []
	var age := 20
	var occ := ""
	var prev_occ := "farmer"
	var starter := false
	var trait_ := ""
	var look := 0
	var alive := true
	var cause := ""
	var health := 100.0
	var food := 80.0
	var water := 80.0
	var rest := 90.0
	var pos := Vector2.ZERO
	var face := Vector2(0, 1)
	var path: Array = []
	var steps: Array = []
	var order: Dictionary = {}
	var carry: Dictionary = {}
	var status := "Looking about"
	var stall := ""
	var inside := -1
	var anim := "idle"
	var worked := false
	var wait := 0.0
	var stuck := 0.0
	var last_pos := Vector2.ZERO
	var hit_t := 0.0
	var atk_t := 0.0
	var foe := -1
	var hunger_why := ""
	var no_food_t := 0.0
	var fled_t := 0.0
	var done_note := ""
	var bed_lag := 0.0

class Building:
	var id := 0
	var type := ""
	var tile := Vector2i.ZERO
	var w := 1
	var h := 1
	var done := false
	var approved := true
	var known := true
	var timber := 0
	var work := 0.0
	var hp := 1.0
	var store: Dictionary = {}
	var water := 0.0
	var plots: Array = []
	var lit := false
	var cold := false

class Creature:
	var id := 0
	var type := "slub"
	var hp := 1.0
	var pos := Vector2.ZERO
	var face := Vector2(0, -1)
	var path: Array = []
	var state := "come"
	var nerve := 30.0
	var loot := 0
	var act := 0.0
	var think := 0.0
	var tgt: Dictionary = {}
	var hit_t := 0.0
	var atk_t := 0.0
	var anim := "walk"
	var seen := false
	var exit := Vector2i.ZERO
