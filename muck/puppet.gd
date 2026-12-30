class_name Puppet
extends Node3D
## People, cows and beasts: chooses a body and clothes for a unit, then moves it by hand-written motion.
const SKIN := [Color(0.80, 0.58, 0.45), Color(0.74, 0.52, 0.39), Color(0.66, 0.45, 0.33), Color(0.84, 0.63, 0.51), Color(0.52, 0.34, 0.24)]
const HAIR := [Color(0.17, 0.11, 0.075), Color(0.28, 0.18, 0.11), Color(0.46, 0.32, 0.18), Color(0.38, 0.17, 0.08), Color(0.11, 0.085, 0.075)]
const CLOTH := [Color(0.44, 0.25, 0.17), Color(0.47, 0.18, 0.14), Color(0.26, 0.33, 0.38), Color(0.55, 0.43, 0.20), Color(0.32, 0.36, 0.20), Color(0.50, 0.43, 0.33), Color(0.33, 0.25, 0.21), Color(0.41, 0.40, 0.37)]
const HOSE := [Color(0.33, 0.28, 0.22), Color(0.26, 0.25, 0.25), Color(0.42, 0.36, 0.27), Color(0.28, 0.20, 0.15)]
const HIDE := [[Color(0.20, 0.15, 0.13), Color(0.80, 0.76, 0.70)], [Color(0.44, 0.24, 0.13), Color(0.84, 0.79, 0.70)], [Color(0.50, 0.33, 0.20), Color(0.57, 0.39, 0.25)]]
## coat, then mane or stripes, then a cat's bib. The first dog is a proper fawn boxer
const COAT := {
	"horse": [[Color(0.40, 0.20, 0.10), Color(0.07, 0.055, 0.05)], [Color(0.50, 0.24, 0.10), Color(0.56, 0.32, 0.15)], [Color(0.60, 0.59, 0.57), Color(0.34, 0.33, 0.33)], [Color(0.10, 0.085, 0.08), Color(0.05, 0.045, 0.045)], [Color(0.66, 0.45, 0.21), Color(0.80, 0.73, 0.58)]],
	"dog": [[Color(0.62, 0.37, 0.18), Color(0.57, 0.33, 0.155)], [Color(0.42, 0.24, 0.12), Color(0.14, 0.085, 0.055)], [Color(0.46, 0.21, 0.09), Color(0.42, 0.19, 0.08)], [Color(0.66, 0.46, 0.27), Color(0.61, 0.41, 0.23)]],
	"cat": [[Color(0.44, 0.37, 0.28), Color(0.17, 0.14, 0.11), Color(0.80, 0.76, 0.68)], [Color(0.72, 0.40, 0.16), Color(0.55, 0.26, 0.09), Color(0.88, 0.80, 0.68)], [Color(0.06, 0.055, 0.055), Color(0.05, 0.047, 0.047), Color(0.06, 0.055, 0.055)], [Color(0.07, 0.065, 0.065), Color(0.06, 0.055, 0.055), Color(0.86, 0.84, 0.80)], [Color(0.38, 0.39, 0.41), Color(0.26, 0.27, 0.29), Color(0.62, 0.62, 0.62)]]}
## what each breed is built from: model, size, how far it sits back, how far down sitting and lying, length of stride
const DOGS := [["dog", 1.32, 0.62, 0.055, 0.172, 0.26], ["dog", 1.32, 0.62, 0.055, 0.172, 0.26], ["dog", 1.32, 0.62, 0.055, 0.172, 0.26], ["dog", 1.32, 0.62, 0.055, 0.172, 0.26],
	["collie", 1.28, 0.58, 0.050, 0.165, 0.25], ["labrador", 1.32, 0.58, 0.050, 0.170, 0.26], ["terrier", 1.40, 0.60, 0.032, 0.105, 0.15], ["dachshund", 1.40, 0.26, 0.018, 0.055, 0.09], ["greyhound", 1.30, 0.66, 0.065, 0.225, 0.32], ["labrador", 1.32, 0.58, 0.050, 0.170, 0.26], ["labrador", 1.32, 0.58, 0.050, 0.170, 0.26]]
const LAB := {5: Color(0.70, 0.52, 0.30), 9: Color(0.24, 0.125, 0.07), 10: Color(0.07, 0.062, 0.058)}
const COLLAR := [Color(0.62, 0.08, 0.07), Color(0.10, 0.22, 0.45), Color(0.12, 0.34, 0.18), Color(0.60, 0.42, 0.10)]
var kind := ""
var sig := ""
var t := randf() * 9.0
var rig: Node3D
var body: Body
var yaw := 0.0
var strike := 0.0
var pop := 0.0
var step := randf() * TAU
var due := 0.0
var was := Vector3.INF
var was_ := Vector3.ZERO
var speed := 0.0
var tool: MeshInstance3D
var held := "?"
var base := 1.0
var ride: Array = []         # on a swing or some such: see Playground.seat
func hip() -> float: return body.joint(0).y * rig.scale.y * 0.90      # how high they sit above their own feet
var phase := randf() * 7.0
var way := Vector2(0, 1)      # which way it is going, as it sees it itself. Not always forwards: people step aside
var mix := 1.0                # 0 as it starts or stops walking, 1 when it is well into it
var going := false
var pace := 0.0               # how far one round of the legs takes it
var drop := 0.0

static func signature(u: U) -> String:
	if D.CREW.has(u.kind): return "%s%d%d" % [u.kind, u.look, era + ago]
	if u.fine: return "fine%d%d%d" % [u.look, int(u.girl), era + ago]
	if u.coat: return "wool" + _sig(u)
	return _sig(u)
static var side := -1      # in Havoc Mode, which colour is ours
static func _sig(u: U) -> String:
	if u.team >= 0 and u.kind in ["folk", "raider"]: return "%s%s%d%d%s%d" % [u.kind, u.job if u.kind == "folk" else str(u.task.get("job", "")), u.team, u.look, u.girl, int(u.age >= D.ADULT)]
	if u.kind == "sheep": return "sheep%d%d" % [int(u.ready > 0.45 or u.calf > 0), u.look % 3]
	if u.kind != "folk": return u.kind + str((u.look % 3 if u.look < 100 else 9) if u.kind == "cow" else (u.look if u.kind in D.PETS else 0))
	return "%s%d%s%d%d%s" % [u.job, u.look, u.girl, int(u.age >= D.ADULT), int(u.age >= 58), str(era + ago)]

var horse: Puppet
var cart: MeshInstance3D
var prop: MeshInstance3D      # a barbell or a rod
var dead: MeshInstance3D      # on the undertaker's cart
static var ago := 0      # before all that: -2 furs, -1 linen
static var era := 0      # what people are wearing
func build(u: U) -> void:
	sig = signature(u); kind = u.kind
	for c in get_children(): c.queue_free()
	prop = null; rig = Node3D.new(); add_child(rig); body = Body.new(); rig.add_child(body); tool = null; held = "?"
	if kind == "robot": _tin(u)
	elif kind in ["folk", "zombie", "giant", "raider"] or D.CREW.has(kind): _person(u)
	elif kind in ["pig", "sheep"]:
		body.build("farm", "pig" if kind == "pig" else ("sheep" if u.ready > 0.45 or u.calf > 0 else "shorn")); var h: Array = [[[Color(0.80, 0.52, 0.45), Color(0.70, 0.42, 0.36)], [Color(0.78, 0.55, 0.48), Color(0.16, 0.13, 0.13)], [Color(0.42, 0.24, 0.15), Color(0.30, 0.17, 0.11)]], [[Color(0.80, 0.76, 0.67), Color(0.10, 0.09, 0.09)], [Color(0.74, 0.69, 0.60), Color(0.62, 0.54, 0.46)], [Color(0.33, 0.27, 0.23), Color(0.12, 0.10, 0.09)]]][int(kind == "sheep")][u.look % 3]
		body.dye([h[0], h[1], h[1], h[1], h[1], h[1], Color.WHITE, Color.WHITE, h[1]])
	else:
		body.build("creatures", kind if kind != "dog" else DOGS[u.look % DOGS.size()][0])
		if kind == "cow": var h: Array = HIDE[u.look % 3]; body.dye([h[0], h[1], h[1], h[1], h[1], h[1], Color.WHITE, Color.WHITE, h[1]])
		elif kind in D.PETS: var h: Array = COAT[kind][u.look % COAT[kind].size()] if kind != "dog" or not LAB.has(u.look) else [LAB[u.look], LAB[u.look]]; body.dye([h[0], h[1], h[1], h[1], COLLAR[u.id % 4], h[1], Color.WHITE, Color.WHITE, h[-1]])
		else: body.dye([Color.WHITE, Color.WHITE, Color.WHITE, Color.WHITE, Color.WHITE, Color.WHITE, Color.WHITE, Color.WHITE, Color.WHITE])
		if kind == "cow" and u.look >= 100: _crown()
		if kind == "wolf": body.mat.set_shader_parameter("glow", 0.5)

## A black band with two holes in it, and a sack
func _mask() -> void:
	var top := BoneAttachment3D.new(); top.bone_name = "head"; body.skel.add_child(top); var m := MeshInstance3D.new(); var c := CylinderMesh.new(); var hc: Array = body.info.hc; var hr: Array = body.info.hr; var j: Vector3 = body.joint(body.skel.find_bone("head"))
	c.top_radius = 1.0; c.bottom_radius = 1.0; c.height = 0.030; c.radial_segments = 18; c.cap_top = false; c.cap_bottom = false; var ma := StandardMaterial3D.new(); ma.albedo_color = Color(0.02, 0.02, 0.02); ma.roughness = 1.0; ma.cull_mode = BaseMaterial3D.CULL_DISABLED; c.material = ma; m.mesh = c; top.add_child(m)
	m.transform = Transform3D(body.skel.get_bone_global_rest(body.skel.find_bone("head")).basis.inverse()) * Transform3D(Basis().scaled(Vector3(hr[0] * 1.0, 1.0, hr[0] * 1.12)), Vector3(hc[0], hc[1] + 0.012, hc[2]) - j)
	swag = MeshInstance3D.new(); swag.mesh = Models.get_("swag"); swag.position = Vector3(0.05, 0.60, -0.17); swag.rotation = Vector3(-0.35, 0.3, 0.2); rig.add_child(swag); swag.hide()
var swag: MeshInstance3D = null
## The King's second best
func _crown() -> void:
	var top := BoneAttachment3D.new(); top.bone_name = "head"; body.skel.add_child(top); var hat := Node3D.new(); top.add_child(hat); hat.position = Vector3(0, 0.20, 0.02); hat.rotation.x = -0.12
	var gold := StandardMaterial3D.new(); gold.albedo_color = Color(0.95, 0.70, 0.22); gold.metallic = 0.55; gold.roughness = 0.35; gold.emission_enabled = true; gold.emission = Color(0.30, 0.19, 0.03)
	var band := MeshInstance3D.new(); var c := CylinderMesh.new(); c.top_radius = 0.125; c.bottom_radius = 0.11; c.height = 0.07; c.radial_segments = 14; c.material = gold; band.mesh = c; hat.add_child(band)
	for i in 7:
		var p := MeshInstance3D.new(); var s := CylinderMesh.new(); s.top_radius = 0.0; s.bottom_radius = 0.035; s.height = 0.10; s.radial_segments = 6; s.material = gold; p.mesh = s; p.position = Vector3(cos(i * TAU / 7) * 0.108, 0.075, sin(i * TAU / 7) * 0.108); hat.add_child(p)
func _collar(c: Color, thick: float) -> void:
	var top := BoneAttachment3D.new(); top.bone_name = "neck"; body.skel.add_child(top); var co := MeshInstance3D.new(); var ring := TorusMesh.new(); var r: float = body.info.hr[0] / 0.098; ring.inner_radius = 0.048 * r; ring.outer_radius = 0.108 * r; ring.rings = 14; ring.ring_segments = 8
	var ma := StandardMaterial3D.new(); ma.albedo_color = c; ma.roughness = 1.0; ring.material = ma; co.mesh = ring; co.scale = Vector3(1.0, thick, 1.0); co.position.y = 0.012 * r; top.add_child(co)
func _person(u: U) -> void:
	var l := u.look; var old := u.age >= 58; var kid := u.age < D.ADULT; var girl := u.girl
	var skin: Color = SKIN[l % 5]; var hair: Color = HAIR[(l / 5) % 5]; var main: Color = CLOTH[(l / 25) % 8]; var hose: Color = HOSE[(l / 3) % 4]; var trim := Color(0.62, 0.57, 0.47); var hide := Color(0.27, 0.18, 0.12)
	if era > 0: main = [CLOTH, [Color(0.16, 0.22, 0.38), Color(0.44, 0.12, 0.12), Color(0.18, 0.32, 0.22), Color(0.58, 0.46, 0.26), Color(0.62, 0.58, 0.50), Color(0.32, 0.16, 0.30), Color(0.22, 0.34, 0.40), Color(0.50, 0.26, 0.12)],
		[Color(0.13, 0.13, 0.15), Color(0.26, 0.24, 0.24), Color(0.30, 0.12, 0.14), Color(0.16, 0.20, 0.30), Color(0.36, 0.30, 0.22), Color(0.18, 0.24, 0.18), Color(0.40, 0.38, 0.36), Color(0.24, 0.16, 0.24)],
		[Color(0.72, 0.16, 0.14), Color(0.12, 0.34, 0.66), Color(0.86, 0.84, 0.80), Color(0.90, 0.66, 0.16), Color(0.14, 0.46, 0.36), Color(0.20, 0.21, 0.24), Color(0.80, 0.40, 0.52), Color(0.42, 0.62, 0.78)],
		[Color(0.86, 0.88, 0.90), Color(0.20, 0.50, 0.56), Color(0.90, 0.46, 0.20), Color(0.34, 0.30, 0.52), Color(0.72, 0.76, 0.80), Color(0.16, 0.19, 0.25), Color(0.76, 0.32, 0.46), Color(0.60, 0.70, 0.40)]][era][(l / 25) % 8]
	if era == 3: hose = [Color(0.13, 0.20, 0.36), Color(0.12, 0.12, 0.14), Color(0.20, 0.28, 0.46), Color(0.34, 0.31, 0.26)][(l / 3) % 4]
	if era == 4: hose = [Color(0.15, 0.17, 0.22), Color(0.30, 0.34, 0.40), Color(0.70, 0.73, 0.77), Color(0.12, 0.26, 0.32)][(l / 3) % 4]; trim = [Color(0.17, 0.19, 0.24), Color(0.80, 0.83, 0.87), Color(0.24, 0.28, 0.34)][(l / 5) % 3]
	if old: hair = Color(0.56, 0.54, 0.51)
	elif era == 4 and kind in ["folk", "guest"] and l % 7 < 2: hair = [Color(0.30, 0.62, 0.72), Color(0.80, 0.36, 0.58), Color(0.62, 0.70, 0.34)][l % 3]
	var who := ""; var on: Array = []; var beard: String = ["beard_short", "", "beard_full", "beard_short", ""][(l / 7) % 5]
	if kind == "zombie": who = "zombie"; skin = Color(0.46, 0.50, 0.40); hair = Color(0.20, 0.18, 0.15); main = Color(0.27, 0.25, 0.22); on = [["hair_bald", "hair_long", ""][l % 3]]
	elif kind == "giant": who = "giant"; skin = Color(0.72, 0.50, 0.38); hair = Color(0.34, 0.16, 0.08); on = ["hair_long", "beard_full"]
	elif kind == "undertaker": who = "man"; main = Color(0.055, 0.055, 0.065); hose = Color(0.085, 0.085, 0.095); trim = Color(0.30, 0.29, 0.30); hair = Color(0.34, 0.33, 0.32); skin = Color(0.80, 0.70, 0.62); on = ["hair_long", ["", "beard_full", "beard_long", "beard_short"][l % 4]]
	elif kind == "vicar": who = "robe"; main = Color(0.075, 0.07, 0.08); hose = Color(0.06, 0.06, 0.07); trim = Color(0.86, 0.84, 0.78); hair = Color(0.62, 0.60, 0.57); on = ["tonsure", ["", "beard_short", "", "beard_full"][l % 4]]
	elif kind == "doctor": main = [Color(0.66, 0.62, 0.53), Color(0.74, 0.72, 0.66), Color(0.80, 0.79, 0.75), Color(0.84, 0.86, 0.86), Color(0.90, 0.94, 0.95)][era]; hose = Color(0.16, 0.15, 0.16) if era < 3 else Color(0.20, 0.36, 0.42); trim = Color(0.42, 0.10, 0.09); who = ("matron" if u.girl else "stout"); on = ["fem_bun"] if u.girl else ["hair_bald", "beard_full"]
	elif kind == "police": who = "stout" if not girl else "woman"; main = [Color(0.10, 0.16, 0.34), Color(0.08, 0.13, 0.32), Color(0.055, 0.075, 0.16), Color(0.10, 0.14, 0.26), Color(0.14, 0.24, 0.52)][era]; hose = Color(0.07, 0.08, 0.12); trim = Color(0.86, 0.70, 0.30); hide = Color(0.10, 0.08, 0.07); on = ["helmet", "" if girl else "beard_short"]
	elif kind == "fireman": who = "stout" if not girl else "woman"; main = [Color(0.50, 0.10, 0.07), Color(0.55, 0.08, 0.06), Color(0.10, 0.10, 0.13), Color(0.62, 0.42, 0.10), Color(0.78, 0.26, 0.08)][era]; hose = Color(0.09, 0.09, 0.11); trim = Color(0.92, 0.72, 0.28); hide = Color(0.10, 0.08, 0.07); on = ["helmet", "" if girl else "beard_full"]
	elif kind == "thief": who = "man" if not girl else "woman"; main = [Color(0.15, 0.14, 0.14), Color(0.13, 0.12, 0.15), Color(0.17, 0.15, 0.13), Color(0.11, 0.11, 0.12), Color(0.10, 0.10, 0.13)][era]; hose = Color(0.12, 0.11, 0.11); trim = Color(0.55, 0.52, 0.46); on = ["hood", "" if girl else "beard_short"]
	elif kind == "witch": who = "robe"; main = [Color(0.12, 0.15, 0.10), Color(0.17, 0.10, 0.17), Color(0.10, 0.12, 0.16), Color(0.19, 0.13, 0.08)][l % 4]; hose = main.darkened(0.3); trim = Color(0.34, 0.42, 0.16); hair = [Color(0.60, 0.59, 0.55), Color(0.30, 0.29, 0.28)][l % 2]; on = ["hat_wizard", "fem_long"]
	elif u.fine:
		who = "woman" if girl else "man"; main = Color(0.90, 0.87, 0.80) if girl else [Color(0.16, 0.15, 0.22), Color(0.12, 0.13, 0.20), Color(0.07, 0.07, 0.08), Color(0.10, 0.11, 0.15), Color(0.12, 0.13, 0.20)][era]; hose = Color(0.84, 0.81, 0.75) if girl else Color(0.10, 0.10, 0.11); trim = Color(0.95, 0.90, 0.78); on = ["fem_bun"] if girl else ["hair_short", beard]
	elif u.job == "soldier": who = "soldier"; main = [Color(0.42, 0.12, 0.10), Color(0.66, 0.10, 0.08), Color(0.10, 0.13, 0.26), Color(0.09, 0.12, 0.20), Color(0.56, 0.16, 0.14)][era]; on = ["helmet", "" if girl else beard]
	elif u.job == "wizard": who = "robe"; main = Color(0.21, 0.20, 0.33) if era < 3 else (Color(0.80, 0.82, 0.84) if era == 3 else Color(0.20, 0.45, 0.75)); hose = Color(0.17, 0.16, 0.26); trim = Color(0.45, 0.35, 0.18); hair = Color(0.66, 0.65, 0.62); on = ["hat_wizard", "hair_long", "" if girl else "beard_long"]
	elif u.job == "priest": who = "robe"; main = Color(0.30, 0.22, 0.16); hose = Color(0.25, 0.18, 0.13); trim = Color(0.70, 0.64, 0.50); on = ["veil" if girl else "tonsure"]
	elif kid: who = "girl" if girl else "boy"; on = [["fem_braid", "fem_long", "coif"][l % 3] if girl else ["hair_short", "hair_long", "hair_short"][l % 3]]
	elif girl: who = "oldwoman" if old else ["woman", "matron", "woman"][l % 3]; on = [["fem_bun", "coif", "fem_braid", "veil", "fem_long"][(l / 11) % 5]]
	else:
		who = "oldman" if old else ["man", "stout", "man"][l % 3]; var h := (l / 11) % 6
		on = ["hair_bald" if old or l % 9 == 4 else ["hair_short", "hair_long"][(l / 2) % 2], ["", "cap_felt", "hat_straw", "hood", "", "cap_felt"][h], beard]
		if on[1] == "hood": on[0] = ""
	if kind == "raider" and u.team >= 0: main = Realm.COLS[u.team % 8].darkened(0.12); trim = Realm.COLS[u.team % 8].lightened(0.35)      # one of theirs, come to help himself
	elif kind == "folk" and Puppet.side >= 0 and not u.fine:
		var t_ := u.team if u.team >= 0 and u.team < 8 else Puppet.side
		if u.job != "": main = Realm.COLS[t_].darkened(0.15)
		elif t_ != Puppet.side: main = main.lerp(Realm.COLS[t_].darkened(0.15), 0.52)
	elif kind == "raider": main = [Color(0.42, 0.10, 0.38), Color(0.50, 0.14, 0.30), Color(0.34, 0.10, 0.44)][l % 3]; trim = Color(0.86, 0.72, 0.30)
	if era > 1 and kind == "folk" and u.job == "": on = on.map(func(a): return {"hood": "", "coif": "fem_bun", "veil": "fem_long", "hat_straw": "cap_felt" if era == 2 else "", "cap_felt": "cap_felt" if era == 2 else ""}.get(a, a))
	if era > 1 and "" in on and not on.any(func(a): return a.begins_with("hair") or a.begins_with("fem") or a.begins_with("cap")): on.append("hair_short" if not girl else "fem_bun")
	var ruff := Color(0, 0, 0, 0)
	if ago < 0 and kind in ["folk", "raider", "undertaker", "vicar", "doctor", "guest", "police", "thief"]:
		var c := ago == -2; var FUR := [Color(0.42, 0.27, 0.15), Color(0.55, 0.38, 0.21), Color(0.30, 0.21, 0.14), Color(0.62, 0.48, 0.31), Color(0.48, 0.29, 0.15)]; var LINEN := [Color(0.88, 0.85, 0.77), Color(0.80, 0.74, 0.62), Color(0.90, 0.88, 0.84), Color(0.74, 0.62, 0.44), Color(0.84, 0.80, 0.70)]
		var pale := main; main = (FUR if c else LINEN)[(l / 25 + l) % 5]; hose = (FUR[(l / 3) % 5].darkened(0.35) if c else skin.lerp(LINEN[l % 5], 0.25)); trim = Color(0.52, 0.40, 0.26) if c else Color(0.83, 0.62, 0.20); hide = Color(0.24, 0.16, 0.10) if c else Color(0.55, 0.38, 0.20)
		if u.fine: main = Color(0.86, 0.82, 0.74) if girl else (Color(0.24, 0.17, 0.12) if c else pale.lerp(Color(0.10, 0.22, 0.45), 0.8))
		elif kind == "undertaker" or kind == "vicar": main = Color(0.10, 0.085, 0.075) if c else Color(0.12, 0.13, 0.17)
		elif kind == "police": main = Color(0.20, 0.22, 0.34) if c else Color(0.14, 0.26, 0.55)
		elif kind == "thief": main = Color(0.16, 0.13, 0.11) if c else Color(0.20, 0.18, 0.17)
		elif u.job == "soldier": who = "man" if not girl else "woman"; main = Color(0.33, 0.12, 0.08) if c else Color(0.62, 0.30, 0.12)
		elif u.job == "wizard": main = Color(0.36, 0.31, 0.27) if c else Color(0.13, 0.24, 0.46)
		if not c and u.age < 58 and kind == "folk": hair = Color(0.06, 0.05, 0.05)
		on = on.map(func(a): return {"hood": "", "cap_felt": "", "hat_straw": "", "coif": "fem_long", "veil": "fem_long", "hat_wizard": "", "helmet": "", "fem_bun": "fem_long", "hair_short": "hair_long" if c else "hair_short", "beard_short": "beard_full" if c else "", "beard_full": "beard_full" if c else "", "beard_long": "beard_long"}.get(a, a))
		if kind in ["folk", "doctor", "guest", "police", "thief"] and not on.any(func(a): return a.begins_with("hair") or a.begins_with("fem") or a == "tonsure"): on.append("fem_long" if girl else "hair_long")
		if not kid and who in ["man", "woman", "stout", "matron", "oldman", "oldwoman"]: ruff = main.darkened(0.30) if c else [Color(0.80, 0.58, 0.18), Color(0.12, 0.38, 0.55), Color(0.70, 0.26, 0.14)][l % 3]
	if kind in ["folk", "guest", "doctor", "undertaker", "raider", "police", "thief"] or kind == "witch" and false: who = _dress(u, who, on, girl, kid, old, l)
	body.build("wardrobe" if "_" in who else "people", who); body.arms_down()
	for a in on: if a != "": body.wear(a, a.begins_with("fem") or a in ["coif", "veil", "bonnet"])
	var wool: bool = kind == "folk" and u.coat and not u.fine and u.job == ""
	if wool: main = [Color(0.72, 0.66, 0.54), Color(0.50, 0.44, 0.37), Color(0.60, 0.42, 0.24), Color(0.36, 0.30, 0.27)][l % 4]
	if hose.is_equal_approx(main): hose = hose.darkened(0.3)
	body.dye([skin, hair, main, hose, hide, Color(0.62, 0.64, 0.68), Color.WHITE, Color.WHITE, trim])
	if kind == "zombie": body.mat.set_shader_parameter("glow", 0.8)
	body.mat.set_shader_parameter("holo", 1.0 if era == 4 and u.job == "wizard" and kind == "folk" else 0.0)
	if wool: _collar(main.lightened(0.16), 0.85)      # a great big one
	elif ruff.a > 0: _collar(ruff, 0.75 if ago == -2 else 0.30)
	base = 1.0 + ((l * 7) % 9 - 4) * 0.012
	var hand := BoneAttachment3D.new(); hand.bone_name = "hand.R"; body.skel.add_child(hand); tool = MeshInstance3D.new(); hand.add_child(tool); _grip()
	if u.fine and girl:
		var top := BoneAttachment3D.new(); top.bone_name = "head"; body.skel.add_child(top); var ve := MeshInstance3D.new(); ve.mesh = Models.get_("veil"); top.add_child(ve)
		var hc: Array = body.info.hc; var hr: Array = body.info.hr; var j: Vector3 = body.joint(body.skel.find_bone("head"))
		ve.transform = Transform3D(body.skel.get_bone_global_rest(body.skel.find_bone("head")).basis.inverse()) * Transform3D(Basis().scaled(Vector3.ONE * hr[0] / 0.098), Vector3(hc[0], hc[1] + hr[1] * 0.62, hc[2] - 0.012) - j)
	if kind == "thief": _mask()
	if kind == "fireman":
		var c := MeshInstance3D.new(); c.mesh = Models.get_("a%dengine" % clampi(era, 1, 4)); add_child(c); cart = c; horse = null
		if era < 2: var h2 := U.new(); h2.kind = "horse"; h2.look = 1; h2.anim = "walk"; horse = Puppet.new(); add_child(horse); horse.build(h2); horse.position.z = 1.42; horse.set_meta("u", h2)
	if kind == "undertaker":
		var top := BoneAttachment3D.new(); top.bone_name = "head"; body.skel.add_child(top); var h := MeshInstance3D.new(); h.mesh = Models.get_("tallhat"); top.add_child(h)
		var hc: Array = body.info.hc; var hr: Array = body.info.hr; var j: Vector3 = body.joint(body.skel.find_bone("head"))
		h.transform = Transform3D(body.skel.get_bone_global_rest(body.skel.find_bone("head")).basis.inverse()) * Transform3D(Basis(Vector3.RIGHT, -0.10).scaled(Vector3.ONE * hr[0] / 0.098), Vector3(hc[0], hc[1] + hr[1] * 0.50, hc[2] - 0.012) - j)
		var c := MeshInstance3D.new(); c.mesh = Models.get_(Long.model("hearse", era)); add_child(c); cart = c; horse = null
		dead = MeshInstance3D.new(); dead.mesh = Models.get_("coffin%d" % era if era else "shroud"); dead.position = [Vector3(0, 0.36, -0.28), Vector3(0, 0.46, -0.28), Vector3(0, 0.42, -0.45), Vector3(0, 0.39, -0.50), Vector3(0, 0.41, -0.50)][era]; dead.rotation.y = PI / 2 if era == 0 else 0.0; dead.scale = Vector3.ONE * 0.95; add_child(dead); dead.hide()
		if era < 2:
			var h2 := U.new(); h2.kind = "horse"; h2.look = 3 if era else 0; h2.anim = "walk"; horse = Puppet.new(); add_child(horse); horse.build(h2); horse.position.z = 1.42; horse.set_meta("u", h2)
	if u.job == "soldier" and era == 0:
		var arm := BoneAttachment3D.new(); arm.bone_name = "farm.L"; body.skel.add_child(arm); var s := MeshInstance3D.new(); s.mesh = Scan.lib.tshield; arm.add_child(s)
		s.transform = Transform3D((body.hang["farm.L"] as Basis).inverse()) * Transform3D(Basis(Vector3.UP, 0.7) * Basis(Vector3.RIGHT, 0.0), Vector3(0.05, -0.12, 0.045))
	_tool({"soldier": "sword", "wizard": "staff", "priest": "crook"}.get(u.job, "club" if kind in ["giant", "raider", "police"] else ""))

## The cut of the clothes, not only the colour: furs, linen, coats, waistcoats, jeans. Robes and wedding clothes have never changed
func _dress(u: U, who: String, on: Array, girl: bool, kid: bool, old: bool, l: int) -> String:
	if who in ["robe", "zombie", "giant"] or era == 0 and ago == 0: return who
	if who == "soldier": who = "man"
	if ago < 0 and who in ["stout", "matron"]: who = "woman" if girl else "man"
	var bare := func(x: String) -> bool: return x.begins_with("beard") or x == ""
	var top := func(hat: String): for i in range(on.size() - 1, -1, -1): if not bare.call(on[i]) and not on[i].begins_with("fem") and (hat != "" or on[i] in ["hood", "cap_felt", "hat_straw", "helmet"]): on.remove_at(i)
	if ago < 0:
		if ago == -1:
			if girl: on.assign(["fem_bob"] if not old else ["veil"])
			elif kid: on.assign(["hair_short"])
			else: on.assign(on.filter(func(x): return x in ["beard_long"]) + [["headcloth", "hair_bald", "hair_short"][l % 3]])
		return who + ("_c" if ago == -2 else "_e")
	var hats: Array = [["tricorn", "tricorn", "hair_long", "topper"], ["flatcap", "bowler", "hair_short", "topper", "flatcap"], ["hair_short", "ballcap", "hair_short", "beanie", "hair_long", "hair_short"], ["hair_short", "visor", "hair_fin", "hair_short", "hair_bald", "visor", "hair_long"]][era - 1]
	var hair: Array = [["coif", "fem_bun", "bonnet"], ["fem_bun", "bonnet", "fem_bun"], ["fem_tail", "fem_long", "fem_bun", "fem_tail"], ["fem_orb", "fem_bob", "fem_tail", "fem_long", "fem_orb"]][era - 1]
	if kind != "undertaker":
		if girl: on.assign([hair[(l / 11) % hair.size()] if not kid else ["fem_braid", "fem_long", "fem_tail"][l % 3]])
		elif kid: on.assign(["flatcap" if era == 2 and l % 2 else ("ballcap" if era == 3 and l % 2 else "hair_short")])
		else:
			var h: String = {"soldier": ["tricorn", "bowler", "ballcap", "visor"][era - 1]}.get(u.job if kind != "police" else "soldier", ["tricorn", "flatcap", "beanie", "beanie"][era - 1] if kind == "thief" else "hair_bald" if old and l % 2 else hats[(l / 11) % hats.size()]); var b: Array = on.filter(func(x): return x.begins_with("beard"))
			on.assign([h] + b); if not h.begins_with("hair"): on.append("hair_short")
	if u.fine: return who + "_" + str(mini(era, 2))
	if era == 4: return who + ("_7" if kind in ["folk", "guest"] and who in ["man", "woman", "stout", "matron"] and l % 4 == 1 or kind == "undertaker" else "_6")
	if era == 3 and kind == "folk" and u.job == "": if who in ["man", "woman", "boy", "girl"] and l % 5 < 2: return who + "_4"
	if era == 3 and who in ["woman", "matron"] and l % 5 == 3: return who + "_5"
	return who + "_" + str(era)
func _prop(n: String, at: Vector3, tilt := 0.0) -> void:
	if prop == null: prop = MeshInstance3D.new(); rig.add_child(prop)
	if prop.mesh != Models.get_(n): prop.mesh = Models.get_(n)
	prop.position = at; prop.rotation.x = tilt; prop.show()
func _grip(flat := true) -> void:
	## tools with a handle stand across the palm; pails hang straight down
	var h: Basis = body.hang["hand.R"]; tool.transform = Transform3D(h.inverse()) * Transform3D(Basis(Vector3.RIGHT, PI / 2 if flat else 0.0), Vector3(0.0, -0.045, 0.012))
	if kind == "police": tool.scale = Vector3.ONE * 0.5      # a truncheon, not an oar

func _tool(n: String) -> void:
	if tool == null or held == n: return
	held = n; tool.mesh = Scan.lib["t" + n] if n != "" else null; _grip(not n in ["bucket", "basket", "food", "mug"])

# ------------------------------------------------------------------ motion

func animate(u: U, dt: float, gs: float) -> void:
	t += dt * gs
	strike = maxf(0, strike - dt * 2.6 * maxf(gs, 1.0)); pop = maxf(0, pop - dt * 5)
	yaw = lerp_angle(yaw, atan2(u.face.x, u.face.y), 1.0 - exp(-dt * 9.0 * maxf(gs, 0.3))); rotation.y = yaw
	if ride.size(): yaw = lerp_angle(yaw, ride[1], 1.0 - exp(-dt * 12.0 * maxf(gs, 0.3))); rotation.y = yaw
	body.mat.set_shader_parameter("hurt", pop)
	if swag and is_instance_valid(swag): swag.visible = Law.loot(u); swag.scale = Vector3.ONE * 0.8
	var gone := 0.0 if was == Vector3.INF else Vector2(position.x - was.x, position.z - was.z).length(); was = position
	if dt > 0: speed = lerpf(speed, minf(gone / dt, 8.0), 1.0 - exp(-dt * 10.0))
	var walk: bool = u.anim == "walk" or ride.size() > 0 and ride[3] == "walk"
	if not walk and u.anim in ["idle", "graze", "flirt", "talk"]: walk = speed > 0.22 * maxf(gs, 0.2)      # nudged aside. They take a step, they do not slide
	if gone > 0.0005 and gone < 1.0 and kind != "undertaker":
		var d := Vector2(position.x - was_.x, position.z - was_.z).normalized().rotated(yaw)
		way = way.lerp(d, 1.0 - exp(-dt * 14.0)); way = way.normalized() if way.length() > 0.05 else d
	was_ = position
	if walk != going: going = walk; mix = 0.0
	mix = minf(1.0, mix + dt * 4.5 * maxf(gs, 1.0)); body.firm = lerpf(0.25, 1.0, mix)
	match kind:
		"cow": _cow(u, walk, gone, gs); _jet(u, walk, dt * gs); return
		"robot": _whirr(u, walk, gone, gs); return
		"pig", "sheep": _cow(u, walk, gone, gs); return
		"wolf": _wolf(walk, gone, gs); return
		"horse": _horse(u, walk, gone, gs); return
		"dog", "cat": _small(u, walk, gone, gs); return
		"wasp":
			body.lift = Vector3(0, 0.80 + sin(t * 4.0) * 0.07, 0); body.rot("body", Vector3(0.15 - strike * 0.8, 0, sin(t * 2.3) * 0.12)); body.rot("tail", Vector3(0.25 + strike * 1.0 + sin(t * 5.0) * 0.08, 0, 0)); body.rot("head", Vector3(sin(t * 3.0) * 0.1, 0, 0))
			var w := sin(t * 90.0) * 0.55; body.rot("wl", Vector3(0, 0, w + 0.2)); body.rot("wr", Vector3(0, 0, -w - 0.2)); body.pose(); rig.scale = Vector3.ONE * 1.15; return
	if prop: prop.hide()
	var child := kind == "folk" and u.age < D.ADULT
	var sz := base if not child else lerpf(0.52, 1.18, u.age / D.ADULT)
	if kind == "giant": sz = 3.1
	rig.scale = Vector3(1.0 + u.fit * 0.0016, 1.0, 1.0 + u.fit * 0.0012) * sz      # the gym shows
	var b := body; var gait := clampf(speed / (gs if gs > 0 else 1.0) / sz, 0.0, 3.0); var amp := clampf(0.24 + 0.16 * gait, 0.28, 0.56)
	if walk: _stride(gone / rig.scale.z, gs, 0.26)
	var s := sin(step); var c := cos(step); var old := kind == "folk" and u.age >= 58; var stoop := 0.20 if old else 0.0
	b.lift = Vector3.ZERO; rig.rotation = Vector3.ZERO; rig.position = Vector3.ZERO
	var tl := {"soldier": "sword", "wizard": "staff", "priest": "crook"}.get(u.job, "club" if kind in ["giant", "raider", "police"] else "") as String
	if walk:
		for q in [["L", s, c], ["R", -s, -c]]:
			b.rot("uarm." + q[0], Vector3(amp * 0.95 * q[1], 0, 0.10 if q[0] == "L" else -0.10)); b.rot("farm." + q[0], Vector3(-0.30 - 0.30 * maxf(0, -q[1]) - (0.8 if gait > 1.9 else 0.0), 0, 0))
		b.lift.y = -drop + 0.012 * absf(c); b.rot("hips", Vector3(0.04 + 0.03 * gait, 0, 0.02 * c)); b.rot("spine", Vector3(stoop + 0.03, 0.10 * s, -0.03 * c)); b.rot("chest", Vector3(stoop * 0.6, 0.16 * s, 0)); b.rot("neck", Vector3(-stoop, 0, 0)); b.rot("head", Vector3(-stoop * 0.6 - 0.06, -0.12 * s, 0))
		_foot("thigh.L", "shin.L", "foot.L", -0.25); _foot("thigh.R", "shin.R", "foot.R", 0.25)
	else:
		var w := sin(t * 0.45 + phase); var br := sin(t * 1.9 + phase); b.lift.x = 0.012 * w
		b.rot("hips", Vector3(0, 0.05 * w, 0.03 * w)); b.rot("spine", Vector3(stoop + 0.012 * br, 0, -0.03 * w)); b.rot("chest", Vector3(stoop * 0.6 - 0.02 * br, 0, 0)); b.rot("neck", Vector3(-stoop, 0, 0)); b.rot("head", Vector3(-stoop * 0.6 + sin(t * 0.7 + phase) * 0.06, sin(t * 0.37 + phase * 2.0) * 0.45, 0))
		for q in [["L", 1.0], ["R", -1.0]]:
			var k: float = 0.5 + 0.5 * w * q[1]; b.rot("thigh." + q[0], Vector3(-0.10 * k, 0.12 * q[1], 0.05 * q[1] - 0.03 * w)); b.rot("shin." + q[0], Vector3(0.16 * k, 0, 0)); b.rot("foot." + q[0], Vector3(-0.06 * k, 0, 0)); b.rot("uarm." + q[0], Vector3(0.05 + 0.02 * br, 0, 0.13 * q[1])); b.rot("farm." + q[0], Vector3(-0.32, 0, 0))
	if tl == "" and kind == "folk" and u.task.get("k", "") == "fight": tl = "axe"
	if u.task.get("k", "") == "douse" and not u.task.get("dry", false): tl = "bucket"
	if tl in ["staff", "crook"]: b.rot("uarm.R", Vector3(-0.35 + (0.15 * s if walk else 0.0), 0, -0.22)); b.rot("farm.R", Vector3(-1.22, 0, 0))
	if tl == "sword" and not walk: b.rot("uarm.R", Vector3(-0.1, 0, -0.18)); b.rot("farm.R", Vector3(-0.75, 0, 0)); b.rot("uarm.L", Vector3(-0.25, 0, 0.20)); b.rot("farm.L", Vector3(-1.0, 0, 0))
	match u.anim:
		"hammer":
			var k := pow(maxf(0, sin(t * 6.5)), 0.7); _bend(0.22); b.rot("uarm.R", Vector3(-0.7 - 1.5 * k, 0, -0.15)); b.rot("farm.R", Vector3(-0.7 - 0.9 * k, 0, 0)); b.rot("uarm.L", Vector3(-0.75, 0, 0.0)); b.rot("farm.L", Vector3(-0.7, 0, 0)); tl = "hammer"
		"chop":
			var k := pow(0.5 + 0.5 * sin(t * 7.4), 1.6); _bend(0.12 + 0.16 * (1.0 - k)); b.rot("chest", Vector3(0.05, 0.75 * k - 0.35, 0)); b.rot("uarm.R", Vector3(-0.95 - 0.55 * k, 0.5 * k, -0.35)); b.rot("farm.R", Vector3(-0.35 - 0.8 * k, 0, 0)); b.rot("uarm.L", Vector3(-1.10 - 0.4 * k, 0.5 * k, 0.05)); b.rot("farm.L", Vector3(-0.5 - 0.5 * k, 0, 0)); tl = "axe"
		"mine":
			var k := pow(0.5 + 0.5 * sin(t * 7.4), 1.6); _bend(0.34 - 0.26 * k); b.rot("uarm.R", Vector3(-0.75 - 1.7 * k, 0, -0.12)); b.rot("farm.R", Vector3(-0.35 - 0.9 * k, 0, 0)); b.rot("uarm.L", Vector3(-0.85 - 1.5 * k, 0, 0.12)); b.rot("farm.L", Vector3(-0.45 - 0.8 * k, 0, 0)); tl = "pick"
		"reap":
			var k := sin(t * 3.4); _bend(0.42); b.rot("chest", Vector3(0.18, k * 0.75, 0)); b.rot("uarm.R", Vector3(-0.85, 0.3 * k, -0.25)); b.rot("farm.R", Vector3(-0.45, 0, 0)); b.rot("uarm.L", Vector3(-1.05, 0.3 * k, 0.05)); b.rot("farm.L", Vector3(-0.5, 0, 0)); tl = "scythe"
		"sow":
			var k := sin(t * 4.2); _bend(0.10); b.rot("chest", Vector3(0.05, -0.35 * k, 0)); b.rot("uarm.R", Vector3(-0.75 + 0.2 * k, 0, -0.35 - 0.55 * k)); b.rot("farm.R", Vector3(-0.55 + 0.35 * k, 0, 0)); b.rot("uarm.L", Vector3(-0.35, 0, 0.12)); b.rot("farm.L", Vector3(-1.25, 0, 0)); tl = ""
		"pick":
			var k := sin(t * 5.0); _bend(0.62, true); b.rot("uarm.R", Vector3(-1.15 + 0.18 * k, 0, -0.05)); b.rot("farm.R", Vector3(-0.5 - 0.3 * k, 0, 0)); b.rot("uarm.L", Vector3(-1.15 - 0.18 * k, 0, 0.05)); b.rot("farm.L", Vector3(-0.5 + 0.3 * k, 0, 0)); tl = "bucket" if u.doing == "Milking" else "basket"
		"pet": _bend(0.42); b.rot("uarm.R", Vector3(-1.05 + 0.10 * sin(t * 5.0), 0, -0.05)); b.rot("farm.R", Vector3(-0.30 - 0.22 * sin(t * 5.0), 0, 0))
		"lift":
			var k := smoothstep(0.15, 0.55, 0.5 + 0.5 * sin(t * 2.4)); var wob := sin(t * 19.0) * 0.03 * k
			for q in ["L", "R"]: var o := 1.0 if q == "L" else -1.0; b.rot("uarm." + q, Vector3(lerpf(-0.75, -2.85, k), 0, o * 0.16 + wob)); b.rot("farm." + q, Vector3(lerpf(-2.0, -0.12, k), 0, 0)); b.rot("thigh." + q, Vector3(-0.30 * (1.0 - k), 0, 0.16 * o)); b.rot("shin." + q, Vector3(0.60 * (1.0 - k), 0, 0)); b.rot("foot." + q, Vector3(-0.30 * (1.0 - k), 0, 0))
			b.lift.y = -0.035 * (1.0 - k); b.rot("head", Vector3(-0.15 * k, 0, 0)); b.rot("chest", Vector3(-0.10, 0, wob)); _prop("weight%d" % era, Vector3(0, lerpf(0.71, 1.10, k), lerpf(0.17, 0.05, k)))
		"flex":
			var k := 0.5 + 0.5 * sin(t * 4.2)
			for q in ["L", "R"]: var o := 1.0 if q == "L" else -1.0; b.rot("uarm." + q, Vector3(0, 0, o * (1.45 + 0.10 * k))); b.rot("farm." + q, Vector3(0, 0, o * (1.55 + 0.45 * k)))
			b.rot("chest", Vector3(-0.14 - 0.06 * k, 0.14 * sin(t * 2.1), 0)); b.rot("head", Vector3(-0.08, 0.7 * sin(t * 2.1), 0))
		"preen":
			var k := sin(t * 3.0); b.rot("hips", Vector3(0, 0, 0.14 * k)); b.rot("uarm.R", Vector3(-0.5, 0, -1.75)); b.rot("farm.R", Vector3(-0.5, 0, -1.95 - 0.12 * k)); b.rot("uarm.L", Vector3(0.25, 0, 0.75)); b.rot("farm.L", Vector3(-0.3, 0, -1.35)); b.rot("head", Vector3(-0.10, 0.35 * k, 0.12 * k))
		"flirt":
			var k := sin(t * 3.4); b.rot("hips", Vector3(0, 0, 0.12 * k)); b.rot("head", Vector3(-0.05, 0, 0.20 + 0.06 * k))
			if u.girl: b.rot("uarm.R", Vector3(-0.4, 0, -1.70)); b.rot("farm.R", Vector3(-0.5, 0, -2.0 - 0.15 * k)); b.rot("uarm.L", Vector3(0.25, 0, 0.75)); b.rot("farm.L", Vector3(-0.3, 0, -1.35))
			else: b.rot("uarm.R", Vector3(-1.0 - 0.15 * k, 0, -0.15)); b.rot("farm.R", Vector3(-0.8, 0, 0.2)); b.rot("chest", Vector3(-0.10, 0, 0)); b.rot("uarm.L", Vector3(0.25, 0, 0.75)); b.rot("farm.L", Vector3(-0.3, 0, -1.35))
		"fish":
			var k := sin(t * 0.8); b.rot("uarm.R", Vector3(-0.50 + 0.03 * k, 0, -0.05)); b.rot("farm.R", Vector3(-0.95, 0, 0.2)); b.rot("uarm.L", Vector3(-0.60 + 0.03 * k, 0, 0)); b.rot("farm.L", Vector3(-0.85, 0, -0.3)); _prop("rod", Vector3(0.02, 0.66 + 0.012 * k, 0.24), 0.05 * k)
		"kneel":      # one knee down, the other foot forward, flowers held out
			var k := 0.5 + 0.5 * sin(t * 2.2); b.lift = Vector3(0, -0.245, 0); b.rot("hips", Vector3(0.02, 0, 0)); b.rot("spine", Vector3(0.05, 0, 0)); b.rot("chest", Vector3(-0.04, 0, 0)); b.rot("neck", Vector3(-0.12, 0, 0)); b.rot("head", Vector3(-0.28 - 0.05 * k, 0, 0.08 * sin(t * 1.4)))
			b.rot("thigh.L", Vector3(-1.52, 0.05, 0.05)); b.rot("shin.L", Vector3(1.50, 0, 0)); b.rot("foot.L", Vector3(0.0, 0, 0)); b.rot("thigh.R", Vector3(-0.02, 0, -0.04)); b.rot("shin.R", Vector3(1.55, 0, 0)); b.rot("foot.R", Vector3(0.75, 0, 0))
			b.rot("uarm.R", Vector3(-1.25 - 0.08 * k, 0, 0.12)); b.rot("farm.R", Vector3(-0.35, 0, 0)); b.rot("uarm.L", Vector3(-0.55, 0, -0.25)); b.rot("farm.L", Vector3(-1.75, 0, -0.5)); _prop("posy", Vector3(-0.07, 0.56, 0.46), 0.5)
		"ride": if ride.size(): _ride(sz)
		"cheer":
			var k := absf(sin(t * 6.0)); b.lift.y = 0.10 * k
			for q in ["L", "R"]: var o := 1.0 if q == "L" else -1.0; b.rot("uarm." + q, Vector3(-2.75 + 0.25 * sin(t * 9.0 + o), 0, o * 0.35)); b.rot("farm." + q, Vector3(-0.25 - 0.2 * k, 0, 0)); b.rot("shin." + q, Vector3(0.35 * (1.0 - k), 0, 0)); b.rot("thigh." + q, Vector3(-0.18 * (1.0 - k), 0, 0.06 * o))
			b.rot("head", Vector3(-0.22, 0.2 * sin(t * 3.0), 0))
		"jig":
			var k := sin(t * 7.5); var j := absf(sin(t * 7.5)); b.lift.y = 0.07 * j; b.rot("hips", Vector3(0, 0.25 * k, 0.05 * k)); b.rot("head", Vector3(-0.08, 0.15 * k, 0.10 * k))
			for q in ["L", "R"]: var o := 1.0 if q == "L" else -1.0; var up := maxf(0, k * o); b.rot("thigh." + q, Vector3(-1.05 * up, 0, 0.05 * o)); b.rot("shin." + q, Vector3(1.25 * up, 0, 0)); b.rot("uarm." + q, Vector3(0.25, 0, o * 0.75)); b.rot("farm." + q, Vector3(-0.3, 0, o * -1.35))
		"fly":
			for q in ["L", "R"]: var o := 1.0 if q == "L" else -1.0; b.rot("uarm." + q, Vector3(-2.3 + 0.5 * sin(t * 11.0 + o * 1.3), 0, o * 0.8)); b.rot("farm." + q, Vector3(-0.3, 0, 0)); b.rot("thigh." + q, Vector3(-0.5 + 0.7 * sin(t * 8.0 + o * 1.6), 0, 0.25 * o)); b.rot("shin." + q, Vector3(0.6, 0, 0))
		"pump":
			if era < 2: var k := sin(t * 5.0); _bend(0.25 + 0.15 * k); for q in ["L", "R"]: b.rot("uarm." + q, Vector3(-1.15 + 0.35 * k, 0, 0)); b.rot("farm." + q, Vector3(-0.25, 0, 0))
			else: b.rot("uarm.R", Vector3(-1.05, 0, 0.1)); b.rot("farm.R", Vector3(-0.45 + 0.04 * sin(t * 15.0), 0, 0)); b.rot("uarm.L", Vector3(-1.15, 0, -0.25)); b.rot("farm.L", Vector3(-0.35, 0, -0.3))
		"boo":
			var k := sin(t * 2.6); b.lift.y = 0.04 * absf(k)
			for q in ["L", "R"]: var o := 1.0 if q == "L" else -1.0; b.rot("uarm." + q, Vector3(-2.1 + 0.2 * k, 0, o * 0.55)); b.rot("farm." + q, Vector3(-0.7 + 0.15 * sin(t * 9.0 + o), 0, 0))
			b.rot("head", Vector3(0.05, 0.3 * k, 0.12 * k)); b.rot("spine", Vector3(0.12, 0, 0.06 * k))
		"hunt": var k := sin(t * 3.0); _bend(0.70, true); b.rot("uarm.R", Vector3(-1.0, 0, 0.35 * k)); b.rot("farm.R", Vector3(-0.35, 0, 0)); b.rot("uarm.L", Vector3(-0.4, 0, 0.1)); b.rot("head", Vector3(-0.2, 0.5 * k, 0))
		"drink":
			var k := smoothstep(0.35, 0.75, sin(t * 0.9 + phase)); b.rot("uarm.R", Vector3(lerpf(-0.55, -1.25, k), 0, -0.10)); b.rot("farm.R", Vector3(lerpf(-1.05, -1.85, k), 0, 0.30)); b.rot("head", Vector3(-0.30 * k, 0, 0.05 * sin(t * 1.3))); b.rot("hips", Vector3(0, 0, 0.05 * sin(t * 1.1))); tl = "mug"
		"sing": var k := sin(t * 2.2); b.rot("uarm.R", Vector3(-1.6 + 0.2 * k, 0, -0.45)); b.rot("farm.R", Vector3(-0.5, 0, 0)); b.rot("uarm.L", Vector3(-1.3 - 0.2 * k, 0, 0.75)); b.rot("farm.L", Vector3(-0.3, 0, 0)); b.rot("head", Vector3(-0.35, 0.15 * k, 0.10 * k)); tl = "mug"
		"droop": b.rot("spine", Vector3(0.22 + stoop, 0, 0)); b.rot("chest", Vector3(0.22, 0, 0)); b.rot("neck", Vector3(0.25, 0, 0)); b.rot("head", Vector3(0.38, 0.12 * sin(t * 1.1), 0)); b.rot("uarm.L", Vector3(-0.05, 0, 0.03)); b.rot("uarm.R", Vector3(-0.05, 0, -0.03)); b.rot("farm.L", Vector3(-0.05, 0, 0)); b.rot("farm.R", Vector3(-0.05, 0, 0))
		"nope": var k := sin(t * 6.5); b.rot("head", Vector3(0, 0.42 * k, 0)); b.rot("chest", Vector3(-0.05, 0.10 * k, 0)); b.rot("uarm.R", Vector3(-0.85, 0, -0.15)); b.rot("farm.R", Vector3(-1.45, 0, -0.35 * k)); b.rot("uarm.L", Vector3(0.25, 0, 0.75)); b.rot("farm.L", Vector3(-0.3, 0, -1.35))
		"hold": for q in ["L", "R"]: var o := 1.0 if q == "L" else -1.0; b.rot("uarm." + q, Vector3(-0.75, 0, -0.10 * o)); b.rot("farm." + q, Vector3(-0.55 + 0.04 * sin(t * 1.7), 0, 0))
		"kiss":
			for q in ["L", "R"]: var o := 1.0 if q == "L" else -1.0; b.rot("uarm." + q, Vector3(-1.05, 0, 0.10 * o)); b.rot("farm." + q, Vector3(-0.75, 0, -0.45 * o))
			b.rot("hips", Vector3(0.10, 0, 0)); b.rot("spine", Vector3(0.10, 0, 0)); b.rot("head", Vector3(0.02, 0, 0.30 if u.girl else -0.10)); b.lift.z = 0.09
		"read": var k := sin(t * 0.9); b.rot("uarm.L", Vector3(-0.65, 0, -0.15)); b.rot("farm.L", Vector3(-1.25, 0, -0.35)); b.rot("uarm.R", Vector3(-0.65 - 0.10 * maxf(0, k), 0, 0.15)); b.rot("farm.R", Vector3(-1.25, 0, 0.35)); b.rot("head", Vector3(0.24 - 0.30 * maxf(0, k), 0.15 * k, 0))
		"bless": for q in ["L", "R"]: var o := 1.0 if q == "L" else -1.0; b.rot("uarm." + q, Vector3(-1.75, 0, 0.55 * o)); b.rot("farm." + q, Vector3(-0.45 + 0.05 * sin(t * 2.0), 0, 0))
		"examine": var k := sin(t * 2.6); _bend(0.16); b.rot("uarm.R", Vector3(-1.10 + 0.12 * k, 0, -0.02)); b.rot("farm.R", Vector3(-0.50 - 0.2 * k, 0, 0)); b.rot("uarm.L", Vector3(-0.35, 0, 0.05)); b.rot("farm.L", Vector3(-1.55, 0, -0.4)); b.rot("head", Vector3(0.12, 0.10 * k, 0.16 * k))
		"tut": var k := sin(t * 5.0); b.rot("uarm.R", Vector3(-1.0, 0, -0.1)); b.rot("farm.R", Vector3(-1.2 + 0.25 * k, 0, 0)); b.rot("uarm.L", Vector3(0.25, 0, 0.75)); b.rot("farm.L", Vector3(-0.3, 0, -1.35)); b.rot("head", Vector3(0.05, 0.12 * k, 0))
		"eat": b.rot("uarm.R", Vector3(-0.75, 0, -0.10)); b.rot("farm.R", Vector3(-1.75 - 0.25 * sin(t * 5.0), 0, 0.35)); b.rot("head", Vector3(0.12, 0, 0)); tl = "food"
		"stocks": _bend(0.10); b.rot("neck", Vector3(0.10, 0.18 * sin(t * 0.8), 0.10 * sin(t * 1.3))); b.rot("uarm.L", Vector3(-0.70, 0, 0.10)); b.rot("uarm.R", Vector3(-0.70, 0, -0.10)); b.rot("farm.L", Vector3(-1.05, 0, 0)); b.rot("farm.R", Vector3(-1.05, 0, 0))
		"wave": b.rot("uarm.R", Vector3(0, 0, -2.6)); b.rot("farm.R", Vector3(0, 0, 0.45 + sin(t * 9.0) * 0.4))
		"cast": b.rot("uarm.R", Vector3(-2.3, 0, -0.3)); b.rot("farm.R", Vector3(-0.35, 0, 0)); b.rot("uarm.L", Vector3(-2.3, 0, 0.3)); b.rot("farm.L", Vector3(-0.35, 0, 0)); b.rot("spine", Vector3(-0.15, 0, 0)); b.rot("head", Vector3(-0.35, 0, 0))
		"sleep": rig.rotation.x = -PI / 2; rig.position.y = 0.10 * sz; b.rot("head", Vector3.ZERO); b.rot("neck", Vector3.ZERO)
	if kind == "folk" and u.merry > 0 and u.anim != "sleep": rig.rotation.z = 0.13 * sin(t * 1.9 + phase); rig.rotation.x = 0.05 * sin(t * 1.3); rig.position.x = 0.10 * sin(t * 1.4 + phase); b.rot("head", Vector3(0.06 + 0.10 * sin(t * 1.1), 0.25 * sin(t * 0.8), 0.22 * sin(t * 1.7)))
	if kind == "folk" and u.ill != "" and u.anim in ["idle", "walk"]: _poorly(u.ill, walk, s)
	if kind == "zombie":
		b.rot("uarm.R", Vector3(-1.15 + sin(t * 1.7) * 0.14, 0, -0.12)); b.rot("farm.R", Vector3(-0.35, 0, 0)); b.rot("uarm.L", Vector3(-0.85 - sin(t * 2.1) * 0.16, 0, 0.18)); b.rot("farm.L", Vector3(-0.55, 0, 0)); b.rot("head", Vector3(0.22, 0.1, 0.42 + sin(t * 1.3) * 0.1)); b.rot("spine", Vector3(0.28, 0, 0.10 * s))
	if strike > 0:
		var k := smoothstep(1.0, 0.72, strike) ; var h := smoothstep(0.75, 0.45, strike); var back := smoothstep(0.0, 0.35, strike)     # wind up, cut, recover
		b.rot("uarm.R", Vector3(lerpf(-2.7 * k, -0.75, h) * back - 0.2, 0, -0.25 + 0.4 * h)); b.rot("farm.R", Vector3(lerpf(-1.5 * k, -0.15, h) - 0.25, 0, 0)); b.rot("spine", Vector3((-0.18 * k * (1.0 - h) + 0.34 * h) * back + stoop, 0, 0)); b.rot("chest", Vector3(0.1 * h, lerpf(-0.45 * k, 0.45, h) * back, 0))
	if kind in ["undertaker", "fireman"]:
		if dead and kind == "undertaker": dead.visible = u.task.get("got", false) and u.anim != "mine"
		if horse: var h: U = horse.get_meta("u"); h.anim = "walk" if walk else "graze"; horse.t = t; horse.speed = speed; horse.body.firm = 1.0; horse._horse(h, walk, gone, gs)
		var bust := get_parent() is SubViewport; rig.visible = bust or era < 3 or not walk; cart.visible = not bust; if horse: horse.visible = not bust
		if bust: pass
		elif walk:      # up on the seat with the reins, or at the wheel
			rig.position = [Vector3(0, 0.12, 0.50), Vector3(0, 0.14, 0.54), Vector3(-0.12, -0.02, 0.14), Vector3.ZERO, Vector3.ZERO][era]
			b.lift = Vector3.ZERO; b.rot("hips", Vector3.ZERO); b.rot("spine", Vector3(0.10, 0, 0)); b.rot("chest", Vector3(0.05, 0, 0))
			for q in ["L", "R"]: var o := 1.0 if q == "L" else -1.0; b.rot("thigh." + q, Vector3(-1.45, 0.10 * o, 0)); b.rot("shin." + q, Vector3(1.25, 0, 0)); b.rot("foot." + q, Vector3(0.1, 0, 0)); b.rot("uarm." + q, Vector3(-0.55, 0, 0.10 * o)); b.rot("farm." + q, Vector3(-0.80, 0, 0))
		else: rig.position = Vector3(-0.74, 0, -0.1)
	elif u.task.get("got", 0) is int and u.task.get("k", "") == "store" and u.task.got > 0: tl = "basket"
	elif u.carry > 0: tl = "sack" if u.task.get("flour", false) else "wheat"; b.rot("uarm.R", Vector3(-0.55, 0, -0.05)); b.rot("farm.R", Vector3(-1.05, 0, 0.45)); b.rot("uarm.L", Vector3(-0.55, 0, 0.05)); b.rot("farm.L", Vector3(-1.05, 0, -0.45))
	b.pose(1.0 - exp(-dt * 16.0 * maxf(gs, 1.0)) if dt > 0 else 1.0)
	_tool(tl)

## At the playground. Sitting down, hands on the ropes, legs out in front on the way up and tucked under on the way back
func _ride(sz: float) -> void:
	var b := body; var k: float = ride[4]
	match ride[3]:
		"swing", "seesaw", "whee":
			var sw: bool = ride[3] == "swing"; var wh: bool = ride[3] == "whee"; var out: float = (0.5 + 0.5 * k) if sw else (0.75 if wh else 0.25 + 0.2 * maxf(0, k))
			var sit := Basis.from_euler(Vector3(ride[2], 0, 0)); rig.rotation = Vector3(ride[2], 0, 0); rig.position = Vector3(0, hip(), 0) - sit * Vector3(0, hip(), 0)      # it leans about the seat, not the feet
			b.lift = Vector3.ZERO; b.rot("hips", Vector3.ZERO); b.rot("spine", Vector3(-0.20 * out + 0.12, 0, 0)); b.rot("chest", Vector3(0.05 - 0.10 * out, 0, 0)); b.rot("head", Vector3(-0.10 - 0.15 * out, 0.15 * sin(t * 2.0 + phase), 0))
			for q in ["L", "R"]:
				var o := 1.0 if q == "L" else -1.0; b.rot("thigh." + q, Vector3(-1.45, 0.08 * o if not ride[3] == "seesaw" else 0.30 * o, 0)); b.rot("shin." + q, Vector3(lerpf(1.55, 0.25, out), 0, 0)); b.rot("foot." + q, Vector3(0.25, 0, 0))
				if sw: b.rot("uarm." + q, Vector3(-1.20, 0, 0.10 * o)); b.rot("farm." + q, Vector3(-1.25, 0, 0.10 * o))
				elif wh: b.rot("uarm." + q, Vector3(-2.75 + 0.2 * sin(t * 11.0 + o), 0, 0.40 * o)); b.rot("farm." + q, Vector3(-0.2, 0, 0))
				else: b.rot("uarm." + q, Vector3(-0.85, 0, -0.12 * o)); b.rot("farm." + q, Vector3(-0.45, 0, 0))
		"climb":
			for q in ["L", "R"]: var o := 1.0 if q == "L" else -1.0; var c := 0.5 + 0.5 * sin(k * 14.0) * o; b.rot("thigh." + q, Vector3(-1.1 * c, 0, 0)); b.rot("shin." + q, Vector3(1.3 * c, 0, 0)); b.rot("uarm." + q, Vector3(-1.5 - 0.7 * (1.0 - c), 0, 0)); b.rot("farm." + q, Vector3(-0.6, 0, 0))
		"cheer":
			var j := absf(sin(t * 7.0)); b.lift.y = 0.10 * j
			for q in ["L", "R"]: var o := 1.0 if q == "L" else -1.0; b.rot("uarm." + q, Vector3(-2.75, 0, o * 0.35)); b.rot("farm." + q, Vector3(-0.25, 0, 0))

## You can see what is wrong with them
func _poorly(k: String, walk: bool, s: float) -> void:
	var b := body; var j := sin(t * 9.0)
	match k:
		"belly": b.rot("spine", Vector3(0.38, 0, 0)); b.rot("chest", Vector3(0.18, 0, 0)); b.rot("uarm.R", Vector3(-0.55, 0, 0.10)); b.rot("farm.R", Vector3(-1.25, 0, 0.75)); b.rot("uarm.L", Vector3(-0.55, 0, -0.10)); b.rot("farm.L", Vector3(-1.25, 0, -0.75))
		"rash": b.rot("uarm.L", Vector3(-0.85, 0, 0)); b.rot("farm.L", Vector3(-1.0, 0, -0.5)); b.rot("uarm.R", Vector3(-0.85 + 0.12 * j, 0, 0.05)); b.rot("farm.R", Vector3(-1.05, 0, 0.8))
		"itch": b.rot("uarm.R", Vector3(0.45 + 0.10 * j, 0, -0.10)); b.rot("farm.R", Vector3(-0.35, 0, 0.35)); b.rot("hips", Vector3(0.10, 0, 0.06 * j)); b.rot("thigh.L", Vector3(-0.10, 0, 0.14)); b.rot("thigh.R", Vector3(-0.10, 0, -0.14))
		"flu": b.rot("neck", Vector3(0.18, 0, 0)); b.rot("head", Vector3(0.22 + 0.5 * pow(maxf(0, sin(t * 1.3)), 24.0), 0, 0.10)); b.rot("uarm.R", Vector3(-0.75, 0, 0.1)); b.rot("farm.R", Vector3(-1.75, 0, 0.45))
		"leg":
			if walk: b.lift.y -= 0.035 * maxf(0, s); b.rot("spine", Vector3(0.10, 0, 0.16 * s))
			else: b.rot("thigh.R", Vector3(-0.55, 0, -0.10)); b.rot("shin.R", Vector3(0.95, 0, 0))

## lean from the hips with the knees giving, head still up
func _bend(k: float, deep := false) -> void:
	body.rot("hips", Vector3(k * 0.55, 0, 0)); body.rot("spine", Vector3(k * 0.55, 0, 0)); body.rot("chest", Vector3(k * 0.35, 0, 0)); body.rot("neck", Vector3(-k * 0.3, 0, 0)); body.rot("head", Vector3(-k * 0.2, 0, 0))
	for q in [["L", 1.0], ["R", -1.0]]:
		var f: float = k * (1.25 if deep else 0.9); body.rot("thigh." + q[0], Vector3(-k * 0.55 - f, 0.1 * q[1], 0.06 * q[1])); body.rot("shin." + q[0], Vector3(f * 1.7, 0, 0)); body.rot("foot." + q[0], Vector3(-f * 0.7, 0, 0))
	body.lift = Vector3(0, -0.42 * (1.0 - cos(k * (1.25 if deep else 0.9))), -0.05 * k)

## Walking. One round of the legs is TAU of step. A foot comes down in front, stays exactly where it is while the body goes over it,
## then lifts and swings through. So how far a round goes is worked out from the length of the leg, never the other way about
const WALK := {"bl": 0.0, "fl": 0.25, "br": 0.5, "fr": 0.75}
const TROT := {"bl": 0.0, "fr": 0.02, "br": 0.5, "fl": 0.52}
const RUN := {"bl": 0.0, "br": 0.14, "fl": 0.48, "fr": 0.62}
var reach := 0.0; var down := 0.6; var quick := 0.0
func _stride(far: float, gs: float, least := 0.28) -> void:
	var leg: float = body.joint(body.bone["thigh.L" if body.bone.has("thigh.L") else "fl1"]).y; if body.bone.has("foot.L"): leg -= body.joint(body.bone["foot.L"]).y
	quick = lerpf(quick, clampf(speed / (gs if gs > 0 else 1.0) / rig.scale.z / (leg * 4.6), 0.0, 1.2), 0.25)
	reach = leg * (least + 0.28 * quick); down = lerpf(0.62, 0.36, quick); pace = 2.0 * reach / down; drop = (leg - sqrt(leg * leg - reach * reach)) * 0.8
	if far < 1.0: step += far / pace * TAU
## Where the foot is, and what the hip and the knee have to do about it
func _foot(up: String, low: String, end: String, at: float) -> void:
	var h := body.joint(body.bone[up]); var k := body.joint(body.bone[low]); var f := body.joint(body.bone[end]) if end != "" else Vector3(k.x, 0.0, k.z)
	var p := fposmod(step / TAU + at, 1.0); var along: float; var high := 0.0; var toe := 0.0
	if p < down: along = lerpf(reach, -reach, p / down); toe = 0.5 * smoothstep(0.75, 1.0, p / down) * quick
	else: var q := (p - down) / (1.0 - down); along = lerpf(-reach, reach, q - sin(q * TAU) / TAU * 0.8); high = sin(q * PI) * h.y * (0.09 + 0.12 * quick); toe = 0.5 * quick * (1.0 - smoothstep(0.0, 0.5, q)) - 0.22 * smoothstep(0.6, 0.95, q)
	var lean: float = (body.turn.get("hips", body.turn.get("body", Basis())) as Basis).get_euler().x; var rest := f - h
	var o := Vector3(rest.x + way.x * along, rest.y - body.lift.y + high, rest.z + way.y * along)      # from the hip to the foot
	var l1 := Vector2(k.y - h.y, k.z - h.z).length(); var l2 := Vector2(f.y - k.y, f.z - k.z).length()
	var flat := Vector2(Vector2(o.y, o.x - rest.x).length(), o.z); var d := clampf(flat.length(), absf(l1 - l2) + 0.001, (l1 + l2) * 0.9995)
	var a := atan2(-flat.y, flat.x); var in1 := acos(clampf((l1 * l1 + d * d - l2 * l2) / (2.0 * l1 * d), -1, 1)); var in2 := acos(clampf((l2 * l2 + d * d - l1 * l1) / (2.0 * l2 * d), -1, 1))
	var t1 := a - in1 - atan2(-(k.z - h.z), -(k.y - h.y)); var t2 := a + in2 - atan2(-(f.z - k.z), -(f.y - k.y))
	body.rot(up, Vector3(t1 - lean, 0, atan2(o.x - rest.x, -o.y))); body.rot(low, Vector3(t2 - t1, 0, 0))
	if end != "": body.rot(end, Vector3(toe - t2, 0, 0))
func _legs(walk: bool, gait: Dictionary) -> void:
	for q in ["fl", "fr", "bl", "br"]:
		if walk: _foot(q + "1", q + "2", "", gait[q])
		else: body.rot(q + "1", Vector3.ZERO); body.rot(q + "2", Vector3.ZERO)

func _cow(u: U, walk: bool, gone: float, gs: float) -> void:
	var sz := (1.0 if u.calf <= 0 else lerpf(1.0, 0.58, u.calf / 60.0)); rig.scale = Vector3.ONE * sz
	if walk: _stride(gone / sz, gs)
	var gr := u.anim == "graze" and sin(t * 0.35 + phase) > -0.3; var g := 1.0 if gr else 0.0
	body.lift.y = -drop + 0.008 * absf(cos(step)) if walk else 0.0; body.rot("body", Vector3(0.05 * g, 0.02 * sin(step), 0.012 * sin(t * 0.8 + phase))); _legs(walk, WALK if quick < 0.6 else TROT)
	body.rot("neck", Vector3(1.10 * g + 0.05 * sin(step * 2.0) * float(walk), 0.12 * sin(t * 0.5 + phase) * (1.0 - g), 0)); body.rot("head", Vector3(0.10 * g + (0.07 * sin(t * 4.5) if gr else 0.05 * sin(t * 2.6)), 0.10 * sin(t * 0.7 + phase), 0)); body.rot("tail", Vector3(0.06, 0, 0.35 * sin(t * 2.1 + phase) * maxf(0, sin(t * 0.6))))
	body.pose(0.12 if not walk else 0.3)

# ---- 2050
var tin: Array = []      # body, head, an arm, the other arm, the tray
var jet: Node3D
var up_ := 0.0
func _tin(_u: U) -> void:
	body.build("creatures", "cat"); body.hide(); body.dye([Color.WHITE, Color.WHITE, Color.WHITE, Color.WHITE, Color.WHITE, Color.WHITE, Color.WHITE, Color.WHITE, Color.WHITE]); tin = []
	for q in [["robot", Vector3.ZERO], ["robothead", Vector3(0, 0.90, 0)], ["robotarm", Vector3(0.185, 0.72, 0)], ["robotarm", Vector3(-0.185, 0.72, 0)], ["tray", Vector3(0, 0.56, 0.38)]]:
		var m := MeshInstance3D.new(); m.mesh = Models.get_(q[0]); m.position = q[1]; rig.add_child(m); tin.append(m)
func _whirr(u: U, walk: bool, gone: float, gs: float) -> void:
	rig.scale = Vector3.ONE * 0.80; var go := clampf(speed / maxf(gs, 1.0) / 2.6, 0.0, 1.0) if walk else 0.0; step += gone * 6.0
	rig.rotation = Vector3(0.16 * go, 0, 0.05 * sin(t * 2.2 + phase) + 0.05 * sin(step) * go); rig.position.y = 0.008 * sin(t * 9.0)
	var h: Node3D = tin[1]; h.rotation = Vector3(0.05 * sin(t * 1.3) - 0.14 * go, 0.7 * sin(t * 0.6 + phase) * (1.0 - go) if u.anim == "idle" else 0.0, 0.10 * sin(t * 0.9 + phase)); h.position.y = 0.90 + 0.015 * absf(sin(t * 3.1))
	var serve: bool = u.anim == "serve" or u.task.get("do", "") == "take"; var k := sin(t * 11.0)
	tin[2].rotation = Vector3(-1.35 if serve else -1.3 - 0.7 * k if u.anim == "hammer" else 0.5 * sin(step) * go - 0.1, 0, 0.0 if serve else 0.14); tin[3].rotation = Vector3(-1.35 if serve else -1.3 + 0.7 * k if u.anim == "hammer" else -0.5 * sin(step) * go - 0.1, 0, 0.0 if serve else -0.14); tin[4].visible = serve
## Every so often one of them has a go in the air. It comes down for anybody with a bucket
func _jet(u: U, walk: bool, dt: float) -> void:
	if era < 4 or u.calf > 0 or u.home < 0:
		if jet: jet.queue_free(); jet = null; up_ = 0.0; rig.position.y = 0.0
		return
	if jet == null:
		jet = Node3D.new(); rig.add_child(jet)
		for n in ["jetpack", "jetflame"]: var m := MeshInstance3D.new(); m.mesh = Models.get_(n); jet.add_child(m)
		jet.position = Vector3(0, 0.66, -0.02)
	var on := fmod(t + phase * 23.0, 74.0) < 15.0 and not walk and u.wait < 1.4 and u.lure < 0
	up_ = move_toward(up_, 1.0 if on else 0.0, dt * (0.35 if on else 0.6)); var k := smoothstep(0.0, 1.0, up_)
	jet.get_child(1).visible = up_ > 0.02; jet.get_child(1).scale = Vector3(1, 1, 0.8 + 0.35 * sin(t * 40.0)); rig.position = Vector3(0.35 * sin(t * 0.8) * k, (1.25 + 0.12 * sin(t * 1.7)) * k, 0.35 * cos(t * 0.8) * k); rig.rotation = Vector3(-0.20 * k + 0.08 * sin(t * 1.3) * k, 0, 0.14 * sin(t * 1.1) * k)

func _wolf(walk: bool, gone: float, gs: float) -> void:
	rig.scale = Vector3.ONE * 1.12; if walk: _stride(gone / 1.12, gs, 0.34)
	body.lift = Vector3(0, -drop + 0.02 * absf(sin(step)) if walk else 0.0, 0.12 * strike); body.rot("body", Vector3(-0.35 * strike + (0.05 * sin(step) if walk else 0.0), 0, 0)); _legs(walk, RUN if quick > 0.85 else TROT)
	body.rot("neck", Vector3(0.32 if walk else 0.1, 0, 0)); body.rot("head", Vector3(-0.15 + 0.5 * sin(strike * PI), 0.25 * sin(t * 0.8 + phase) * float(not walk), 0)); body.rot("tail", Vector3(0.35 if walk else 0.05, 0, 0.12 * sin(t * 2.0))); body.pose()

func _horse(u: U, walk: bool, gone: float, gs: float) -> void:
	var sz := 1.0 if u.calf <= 0 else lerpf(1.0, 0.55, u.calf / 90.0); rig.scale = Vector3.ONE * sz
	var run := clampf((speed / sz - 1.9) / 1.2, 0, 1); if walk: _stride(gone / sz, gs)
	var g := 1.0 if u.anim == "graze" and sin(t * 0.35 + phase) > -0.4 else 0.0
	body.lift = Vector3(0, -drop + 0.02 * absf(sin(step)) * run if walk else 0.0, 0); body.rot("body", Vector3(0.05 * sin(step) * run, 0.02 * sin(step), 0.01 * sin(t * 0.8 + phase))); _legs(walk, WALK if quick < 0.45 else (TROT if run < 0.7 else RUN))
	if not walk and g == 0: body.rot("bl1", Vector3(-0.16, 0, 0)); body.rot("bl2", Vector3(0.24, 0, 0))      # rests one hind foot
	body.rot("neck", Vector3(-0.10 + 1.72 * g + 0.30 * run + 0.06 * sin(step * 2.0) * float(walk), 0.16 * sin(t * 0.45 + phase) * (1.0 - g), 0)); body.rot("head", Vector3(-0.35 * g + 0.05 * sin(t * (4.5 if g > 0 else 1.6)), 0.12 * sin(t * 0.7 + phase), 0))
	body.rot("tail", Vector3(-0.10 + 0.75 * run, 0, 0.22 * sin(t * 1.9 + phase) * (1.0 - run))); body.pose(0.12 if not walk else 0.35)

## Dogs and cats: trot, sit up, or lie down
func _small(u: U, walk: bool, gone: float, gs: float) -> void:
	var dog := kind == "dog"; var q_: Array = DOGS[u.look % DOGS.size()] if dog else ["cat", 1.75, 0.72, 0.030, 0.073, 0.12]; var big: float = q_[1]; var sz := big * (1.0 if u.calf <= 0 else lerpf(1.0, 0.50, u.calf / 90.0)); rig.scale = Vector3.ONE * sz
	if walk: _stride(gone / sz, gs, 0.32)
	var glad := u.anim in ["sit", "walk", "idle"] and dog; var wag := sin(t * (13.0 if u.hit > 0 or u.lure >= 0 else 7.0)) * (0.55 if glad else 0.0)
	body.lift = Vector3(0, -drop + 0.01 * absf(sin(step)) if walk else 0.0, 0.05 * strike); body.rot("body", Vector3(0.03 * sin(step) if walk else 0.0, 0.10 * wag * float(dog) * (0.3 if walk else 1.0), 0)); _legs(walk, TROT if quick < 0.9 else RUN)
	body.rot("neck", Vector3(0.10 if walk else 0.0, 0, 0)); body.rot("head", Vector3(0.05 * sin(t * 1.3 + phase) - 0.5 * sin(strike * PI), 0.28 * sin(t * 0.6 + phase) * float(not walk), 0.22 * maxf(0, sin(t * 0.37 + phase) - 0.6) * 2.0 * float(dog and not walk)))
	body.rot("tail", Vector3(0, 0, wag) if dog else Vector3(-0.2 + 0.1 * sin(t * 1.1), 0, 0.30 * sin(t * 1.4 + phase)))
	match u.anim:
		"sit":
			var a: float = q_[2]; body.lift = Vector3(0, -q_[3], 0); body.rot("body", Vector3(-a, 0, 0)); body.rot("neck", Vector3(a * 0.45, 0, 0)); body.turn["head"] = Basis.from_euler(Vector3(a * 0.55, 0, 0)) * (body.turn["head"] as Basis)
			for q in ["l", "r"]:
				var o := 0.16 if q == "l" else -0.16
				body.rot("f%s1" % q, Vector3(a, 0, 0)); body.rot("f%s2" % q, Vector3.ZERO); body.rot("b%s1" % q, Vector3(a - 1.35 if a > 0.4 else -0.95, o, o * 0.6)); body.rot("b%s2" % q, Vector3(1.38 if a > 0.4 else 1.1, 0, 0))
			body.rot("tail", Vector3(a * 0.8, 0.8 * wag, 0) if dog else Vector3(-0.9, 0.5 * sin(t * 1.2 + phase), 0))
		"lie":
			body.lift = Vector3(0, -q_[4], 0); body.rot("body", Vector3(0, 0, 0.10)); body.rot("neck", Vector3(0.75, 0.35, 0)); body.rot("head", Vector3(-0.35 + 0.02 * sin(t * 1.7), 0, 0))
			for q in ["l", "r"]: body.rot("f%s1" % q, Vector3(-1.45, 0.1, 0)); body.rot("f%s2" % q, Vector3(0.0, 0, 0)); body.rot("b%s1" % q, Vector3(-1.25, 0.35 if q == "l" else -0.35, 0)); body.rot("b%s2" % q, Vector3(1.20, 0, 0))
			body.rot("tail", Vector3(0.9, 0.9, 0) if dog else Vector3(-1.2, 1.4, 0))
	body.pose(0.16 if not walk else 0.5)
