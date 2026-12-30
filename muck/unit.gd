class_name U
extends RefCounted
## Anyone or anything that can walk, plus the two things it can attack that cannot.
var id := 0
var kind := "folk"
var pos := Vector2.ZERO
var face := Vector2(0, 1)
var hp := 60.0
var path: Array = []
var goal := Vector2i(-1, -1)
var anim := "idle"
var alive := true
var hit := 0.0               # seconds since the last blow, counting down
var cool := 0.0
var foe := -1
var think := 0.0
var wait := 0.0
var home := -1               # hut, pasture, tower or lair
var lure := -1               # whoever is leading this cow
var ready := 0.0             # milk
var calf := 0.0
var fit := 0.0               # 0 to 100, from the gym. Wears off
var glam := -99.0            # fresh from the beauty studio or the barber until then
var merry := 0.0             # seconds until sober. See Pub
var out := 0.0               # no more outings until then
var chat := 0.0              # stopping to talk until then, and to whom
var chum := -1
var flirty := 0.0            # not again until then
var vow := -1                # engaged to; see Wed
var asked := 0.0             # will not propose again until then, and how often it was no
var noes := 0
var fine := false            # in their wedding clothes
var coat := false            # wool. See Farm
var bunk := -1               # the stable or kennel it sleeps in
var bent := ""               # what they are like. See Bent
var ill := ""                # see Ward
var ill_t := 0.0
var well := 0.0              # will not catch anything until then
# folk only
var name := ""
var girl := false
var job := ""
var age := 20.0
var food := 85.0
var water := 85.0
var mood := 70.0
var mate := -1
var baby := 0.0              # until they may have another
var mum := -1
var dad := -1
var mana := 60.0
var task := {}
var order := false           # the task came from the player
var carry := 0
var busy := 0.0
var inside := -1
var look := 0
var doing := ""
var hold := Vector2(-1, -1)
# Havoc Mode only
var away := false            # out with a party, or being led off by one. The Realm moves it, not its own village
var might := 1.0             # how hard it hits, for whoever stands in for somebody else's soldier
var team := -1               # whose it is, when it is not yours

static var mine: Array = []      # what there is to save, looked up once
func pack() -> Dictionary:
	if mine.is_empty(): for p in get_property_list(): if p.usage & PROPERTY_USAGE_SCRIPT_VARIABLE and p.name != "mine": mine.append(p.name)
	var d := {}
	for k in mine:
		var x = get(k); d[k] = x.duplicate(true) if x is Dictionary or x is Array else x
	return d

static func unpack(o: Object, d: Dictionary) -> Object:
	for k in d:
		var x = d[k]
		o.set(k, x.duplicate(true) if x is Dictionary or x is Array else x)
	return o
func grown() -> bool: return kind == "folk" and age >= D.ADULT
func type() -> String: return job if kind == "folk" and job != "" else kind
func top() -> float: return D.UNIT[type()].hp * (0.6 if kind == "folk" and age < D.ADULT else 1.0) * (1.0 + fit * 0.004)
