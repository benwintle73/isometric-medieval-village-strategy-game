class_name Actor
extends Node3D
## One small jointed person (or thing from the marsh), animated by hand-written motion.

const SKIN := [Color(0.95, 0.77, 0.62), Color(0.86, 0.65, 0.48), Color(0.72, 0.50, 0.35), Color(0.97, 0.82, 0.70)]
# tunic, trim, hair, hat kind, skirt, build
const LOOKS := {
	0: {"tunic": Color(0.80, 0.52, 0.22), "trim": Color(0.45, 0.30, 0.20), "hair": Color(0.45, 0.28, 0.16), "hat": "straw", "beard": true, "wide": 1.1, "skin": 0},
	1: {"tunic": Color(0.22, 0.50, 0.52), "trim": Color(0.94, 0.88, 0.74), "hair": Color(0.35, 0.20, 0.14), "hat": "scarf", "skirt": true, "hatc": Color(0.80, 0.24, 0.20), "skin": 3},
	2: {"tunic": Color(0.50, 0.66, 0.26), "trim": Color(0.92, 0.80, 0.40), "hair": Color(0.60, 0.36, 0.18), "hat": "point", "hatc": Color(0.86, 0.56, 0.16), "skin": 0},
	3: {"tunic": Color(0.48, 0.30, 0.52), "trim": Color(0.80, 0.72, 0.84), "hair": Color(0.86, 0.85, 0.83), "hat": "bonnet", "hatc": Color(0.97, 0.94, 0.88), "skirt": true, "wide": 1.28, "skin": 3, "stick": true},
	4: {"tunic": Color(0.24, 0.38, 0.62), "trim": Color(0.75, 0.62, 0.40), "hair": Color(0.86, 0.68, 0.34), "hat": "feather", "hatc": Color(0.30, 0.46, 0.30), "wide": 0.88, "tall": 1.1, "skin": 0},
	5: {"tunic": Color(0.62, 0.26, 0.22), "trim": Color(0.70, 0.48, 0.28), "hair": Color(0.88, 0.40, 0.14), "hat": "braids", "apron": true, "skin": 3},
	10: {"tunic": Color(0.66, 0.44, 0.60), "trim": Color(0.9, 0.85, 0.7), "hair": Color(0.3, 0.2, 0.14), "hat": "scarf", "hatc": Color(0.92, 0.76, 0.36), "skirt": true, "skin": 1},
	11: {"tunic": Color(0.40, 0.55, 0.60), "trim": Color(0.5, 0.35, 0.22), "hair": Color(0.2, 0.14, 0.12), "hat": "straw", "skin": 2},
	12: {"tunic": Color(0.76, 0.66, 0.34), "trim": Color(0.4, 0.3, 0.3), "hair": Color(0.55, 0.3, 0.16), "hat": "point", "hatc": Color(0.5, 0.25, 0.3), "skin": 1},
	13: {"tunic": Color(0.35, 0.45, 0.28), "trim": Color(0.85, 0.75, 0.5), "hair": Color(0.82, 0.60, 0.30), "hat": "feather", "hatc": Color(0.55, 0.35, 0.22), "skin": 0},
	14: {"tunic": Color(0.82, 0.48, 0.42), "trim": Color(0.95, 0.9, 0.8), "hair": Color(0.25, 0.18, 0.2), "hat": "braids", "skirt": true, "skin": 2},
	15: {"tunic": Color(0.52, 0.42, 0.66), "trim": Color(0.8, 0.7, 0.45), "hair": Color(0.7, 0.4, 0.2), "hat": "bonnet", "hatc": Color(0.9, 0.85, 0.72), "skirt": true, "skin": 0},
}
static var _cache := {}

var body: Node3D
var head: Node3D
var arm_l: Node3D
var arm_r: Node3D
var leg_l: Node3D
var leg_r: Node3D
var hand: MeshInstance3D
var load_: MeshInstance3D
var parts: Array = []
var mat: ShaderMaterial
var t := randf() * 10.0
var kind := "villager"
var sc := 1.0
var tool_now := "?"
var load_now := "?"
var key := ""
var skirted := false
var target := Vector3.ZERO
var yaw := 0.0
var blend := 0.0

static func cached(k: String, f: Callable) -> ArrayMesh:
	if not _cache.has(k): _cache[k] = f.call()
	return _cache[k]

func _part(parent: Node3D, mesh: Mesh) -> MeshInstance3D:
	var m := MeshInstance3D.new()
	m.mesh = mesh
	m.material_override = mat
	parent.add_child(m)
	parts.append(m)
	return m

func _pivot(parent: Node3D, p: Vector3) -> Node3D:
	var n := Node3D.new()
	n.position = p
	parent.add_child(n)
	return n

func build_villager(look: int, guard: bool, child: bool, retired: bool) -> void:
	for c in get_children(): c.queue_free()
	parts.clear()
	key = "%d%s%s%s" % [look, guard, child, retired]
	tool_now = "?"; load_now = "?"
	mat = Kit.material(true, 0.020)
	var L: Dictionary = LOOKS.get(look, LOOKS[11])
	var skin: Color = SKIN[L.get("skin", 0)]
	var wide: float = L.get("wide", 1.0)
	skirted = L.get("skirt", false)
	sc = (0.74 if child else 1.0) * 1.12
	body = _pivot(self, Vector3(0, 0.36, 0))
	leg_l = _pivot(self, Vector3(-0.085 * wide, 0.36, 0))
	leg_r = _pivot(self, Vector3(0.085 * wide, 0.36, 0))
	var tunic: Color = L.tunic
	if guard: tunic = Color(0.72, 0.20, 0.18)
	_part(body, cached("torso" + key, func():
		var k := Kit.new(); k.wobble = 0.008
		if skirted:
			k.cyl(Vector3(0, -0.24, 0), 0.25 * wide, 0.15 * wide, 0.32, tunic, 9)
			k.cyl(Vector3(0, 0.06, 0), 0.155 * wide, 0.165 * wide, 0.28, tunic.lightened(0.04), 9)
			k.quad(Vector3(-0.10, -0.20, 0.235 * wide), Vector3(0.10, -0.20, 0.235 * wide), Vector3(0.08, 0.10, 0.165 * wide), Vector3(-0.08, 0.10, 0.165 * wide), L.trim)
		else:
			k.cyl(Vector3(0, -0.14, 0), 0.20 * wide, 0.165 * wide, 0.20, tunic, 9)
			k.cyl(Vector3(0, 0.06, 0), 0.165 * wide, 0.18 * wide, 0.28, tunic.lightened(0.04), 9)
			if L.get("apron", false): k.quad(Vector3(-0.12, -0.12, 0.205), Vector3(0.12, -0.12, 0.205), Vector3(0.10, 0.28, 0.185), Vector3(-0.10, 0.28, 0.185), L.trim)
		k.cyl(Vector3(0, 0.04, 0), 0.172 * wide, 0.172 * wide, 0.045, L.trim if not guard else Color(0.35, 0.25, 0.18), 9)
		if guard:
			k.quad(Vector3(-0.09, 0.10, 0.185 * wide), Vector3(0.09, 0.10, 0.185 * wide), Vector3(0.09, 0.32, 0.185 * wide), Vector3(-0.09, 0.32, 0.185 * wide), Color(0.94, 0.80, 0.36))
			k.cyl(Vector3(0, 0.31, 0), 0.20 * wide, 0.12, 0.07, Color(0.60, 0.63, 0.68), 9)
		if retired: k.cyl(Vector3(0, 0.18, 0), 0.215 * wide, 0.10, 0.20, L.trim, 9)
		return k.mesh()))
	head = _pivot(body, Vector3(0, 0.38, 0))
	_part(head, cached("head" + key, func():
		var k := Kit.new(); k.wobble = 0.006
		var hc: Color = L.get("hatc", Color(0.9, 0.75, 0.4))
		k.ball(Vector3(0, 0.17, 0), Vector3(0.175, 0.185, 0.17), skin, 6, 9)
		k.ball(Vector3(0, 0.155, 0.175), Vector3(0.035, 0.03, 0.045), skin.darkened(0.12), 3, 5)
		for s in [-1, 1]:
			k.ball(Vector3(s * 0.066, 0.20, 0.152), Vector3(0.020, 0.028, 0.016), Color(0.12, 0.08, 0.08), 3, 5)
			k.ball(Vector3(s * 0.10, 0.135, 0.135), Vector3(0.032, 0.022, 0.012), Color(0.93, 0.55, 0.45), 3, 5)
		k.ball(Vector3(0, 0.205, -0.035), Vector3(0.188, 0.18, 0.165), L.hair, 5, 9)
		if L.get("beard", false): k.ball(Vector3(0, 0.055, 0.10), Vector3(0.13, 0.12, 0.09), L.hair, 4, 7)
		var hat: String = "helm" if guard else L.hat
		match hat:
			"straw":
				k.cyl(Vector3(0, 0.27, 0), 0.34, 0.32, 0.03, Color(0.93, 0.78, 0.42), 11)
				k.cyl(Vector3(0, 0.29, 0), 0.18, 0.14, 0.13, Color(0.93, 0.78, 0.42), 9)
				k.cyl(Vector3(0, 0.295, 0), 0.185, 0.18, 0.035, Color(0.60, 0.25, 0.18), 9)
			"scarf":
				k.ball(Vector3(0, 0.225, -0.025), Vector3(0.200, 0.180, 0.185), hc, 5, 9)
				k.ball(Vector3(0, 0.10, -0.17), Vector3(0.07, 0.09, 0.05), hc.darkened(0.1), 3, 6)
			"point":
				k.cyl(Vector3(0, 0.25, -0.01), 0.205, 0.10, 0.20, hc, 9)
				k.cyl(Vector3(0, 0.44, -0.03), 0.10, 0.0, 0.20, hc, 7)
				k.cyl(Vector3(0, 0.235, -0.01), 0.215, 0.205, 0.045, L.trim, 9)
			"bonnet":
				k.ball(Vector3(0, 0.25, -0.05), Vector3(0.215, 0.185, 0.19), hc, 5, 9)
				k.cyl(Vector3(0, 0.20, -0.02), 0.225, 0.215, 0.05, hc.darkened(0.06), 10)
			"feather":
				k.cyl(Vector3(0, 0.28, 0.0), 0.225, 0.165, 0.10, hc, 9)
				k.ball(Vector3(-0.03, 0.375, 0.0), Vector3(0.165, 0.05, 0.165), hc.lightened(0.05), 3, 8)
				k.beam(Vector3(0.15, 0.32, -0.02), Vector3(0.24, 0.64, -0.12), 0.035, Color(0.95, 0.92, 0.85))
			"braids":
				k.ball(Vector3(0, 0.235, -0.03), Vector3(0.198, 0.175, 0.182), L.hair, 5, 9)
				for s in [-1, 1]:
					for i in 3: k.ball(Vector3(s * 0.185, 0.10 - i * 0.085, 0.02), Vector3(0.05, 0.055, 0.05), L.hair.darkened(0.05 * i), 3, 6)
				k.cyl(Vector3(0, 0.27, -0.01), 0.192, 0.188, 0.035, L.trim, 9)
			"helm":
				k.ball(Vector3(0, 0.25, -0.01), Vector3(0.205, 0.18, 0.20), Color(0.62, 0.65, 0.70), 5, 9)
				k.cyl(Vector3(0, 0.235, 0), 0.265, 0.215, 0.05, Color(0.55, 0.58, 0.64), 11)
				k.beam(Vector3(0, 0.43, -0.18), Vector3(0, 0.45, 0.16), 0.045, Color(0.80, 0.25, 0.20))
		return k.mesh()))
	for s in [-1, 1]:
		var a := _pivot(body, Vector3(s * 0.19 * wide, 0.31, 0))
		_part(a, cached("arm" + key, func():
			var k := Kit.new(); k.wobble = 0.005
			k.cyl(Vector3(0, -0.24, 0), 0.052, 0.065, 0.26, tunic.darkened(0.08), 7)
			k.ball(Vector3(0, -0.27, 0), Vector3.ONE * 0.058, skin, 4, 6)
			return k.mesh()))
		if s < 0: arm_l = a
		else: arm_r = a
	for s in [leg_l, leg_r]:
		_part(s, cached("leg" + key, func():
			var k := Kit.new(); k.wobble = 0.005
			k.cyl(Vector3(0, -0.33, 0), 0.055, 0.07, 0.34, Color(0.42, 0.34, 0.28), 7)
			k.box(Vector3(0, -0.36, 0.03), Vector3(0.11, 0.08, 0.19), Color(0.30, 0.20, 0.15))
			return k.mesh()))
	hand = _part(arm_r, null)
	hand.position = Vector3(0, -0.27, 0.02)
	load_ = _part(body, null)
	if guard:
		var sh := _part(arm_l, cached("shield", func():
			var k := Kit.new(); k.wobble = 0.004
			k.cyl(Vector3.ZERO, 0.20, 0.19, 0.04, Models.WOOD, 10)
			k.cyl(Vector3(0, 0.035, 0), 0.13, 0.12, 0.02, Color(0.94, 0.80, 0.36), 10)
			k.ball(Vector3(0, 0.05, 0), Vector3(0.05, 0.035, 0.05), Models.IRON, 3, 7)
			return k.mesh()))
		sh.transform = Transform3D(Basis(Vector3(1, 0, 0), PI * 0.5), Vector3(-0.03, -0.20, 0.08))
	scale = Vector3.ONE * sc

func build_creature(type: String) -> void:
	kind = type
	mat = Kit.material(true, 0.024)
	body = _pivot(self, Vector3.ZERO)
	if type == "slub":
		_part(body, cached("slub", func():
			var k := Kit.new(); k.wobble = 0.03
			var mud := Color(0.36, 0.33, 0.30)
			k.ball(Vector3(0, 0.30, 0), Vector3(0.40, 0.36, 0.36), mud, 6, 10)
			k.ball(Vector3(0, 0.16, 0.02), Vector3(0.46, 0.18, 0.42), mud.darkened(0.12), 4, 10)
			k.ball(Vector3(0, 0.50, -0.10), Vector3(0.32, 0.17, 0.28), Models.MOSS, 4, 9)
			k.ball(Vector3(0, 0.27, 0.30), Vector3(0.24, 0.085, 0.09), Color(0.22, 0.08, 0.10), 4, 8)
			for i in 5: k.cyl(Vector3(-0.17 + i * 0.085, 0.29, 0.355), 0.028, 0.0, 0.07 if i % 2 else 0.05, Color(0.95, 0.92, 0.75), 4)
			for s in [-1, 1]:
				k.beam(Vector3(s * 0.14, 0.50, 0.14), Vector3(s * 0.20, 0.74, 0.22), 0.06, mud)
				k.ball(Vector3(s * 0.20, 0.78, 0.23), Vector3.ONE * 0.105, Color(1.0, 0.86, 0.25), 5, 8, 4.0)
				k.ball(Vector3(s * 0.20, 0.78, 0.325), Vector3(0.035, 0.055, 0.02), Color(0.08, 0.06, 0.05), 3, 5)
			k.beam(Vector3(-0.1, 0.60, -0.18), Vector3(-0.18, 0.92, -0.26), 0.028, Color(0.5, 0.54, 0.3), 3.0)
			k.beam(Vector3(0.08, 0.60, -0.22), Vector3(0.10, 0.84, -0.32), 0.028, Color(0.5, 0.54, 0.3), 3.0)
			return k.mesh()))
		for s in [-1, 1]:
			var a := _pivot(body, Vector3(s * 0.36, 0.34, 0.08))
			_part(a, cached("slubarm", func():
				var k := Kit.new(); k.wobble = 0.015
				k.cyl(Vector3(0, -0.24, 0.05), 0.075, 0.09, 0.28, Color(0.34, 0.31, 0.28), 6)
				for i in 3: k.cyl(Vector3(-0.05 + i * 0.05, -0.32, 0.10), 0.025, 0.02, 0.09, Color(0.90, 0.86, 0.70), 4)
				return k.mesh()))
			if s < 0: arm_l = a
			else: arm_r = a
	else:
		_part(body, cached("grub", func():
			var k := Kit.new(); k.wobble = 0.05
			var mud := Color(0.32, 0.31, 0.33)
			k.ball(Vector3(0, 0.95, -0.10), Vector3(0.78, 0.72, 0.66), mud, 7, 11)
			k.ball(Vector3(0, 0.40, 0), Vector3(0.62, 0.42, 0.55), mud.darkened(0.12), 5, 10)
			k.ball(Vector3(0, 1.38, -0.25), Vector3(0.66, 0.34, 0.50), Models.MOSS, 5, 10)
			k.ball(Vector3(0, 1.02, 0.50), Vector3(0.40, 0.34, 0.30), mud.lightened(0.07), 5, 9)
			k.ball(Vector3(0, 0.88, 0.70), Vector3(0.30, 0.10, 0.12), Color(0.24, 0.08, 0.10), 4, 8)
			for s in [-1, 1]:
				k.beam(Vector3(s * 0.22, 0.86, 0.76), Vector3(s * 0.30, 1.14, 0.90), 0.08, Color(0.95, 0.90, 0.72))
				k.ball(Vector3(s * 0.17, 1.18, 0.73), Vector3.ONE * 0.085, Color(1.0, 0.62, 0.18), 4, 7, 4.0)
				k.beam(Vector3(s * 0.25, 1.35, 0.35), Vector3(s * 0.62, 1.85, 0.30), 0.10, Models.BEAM)
				k.beam(Vector3(s * 0.62, 1.85, 0.30), Vector3(s * 0.55, 2.30, 0.35), 0.07, Models.BEAM)
				k.beam(Vector3(s * 0.62, 1.85, 0.30), Vector3(s * 0.95, 2.10, 0.20), 0.07, Models.BEAM)
				k.beam(Vector3(s * 0.45, 1.62, 0.32), Vector3(s * 0.35, 2.0, 0.42), 0.06, Models.BEAM)
				k.beam(Vector3(s * 0.62, 1.85, 0.30), Vector3(s * 0.68, 1.45, 0.32), 0.025, Color(0.5, 0.54, 0.3), 3.0)
				k.ball(Vector3(s * 0.30, 0.10, 0.12), Vector3(0.26, 0.16, 0.34), mud.darkened(0.2), 4, 8)
			return k.mesh()))
		for s in [-1, 1]:
			var a := _pivot(body, Vector3(s * 0.70, 1.15, 0.10))
			_part(a, cached("grubarm", func():
				var k := Kit.new(); k.wobble = 0.03
				k.cyl(Vector3(0, -0.60, 0.05), 0.17, 0.20, 0.66, Color(0.31, 0.30, 0.31), 7)
				k.ball(Vector3(0, -0.72, 0.10), Vector3(0.25, 0.22, 0.25), Color(0.28, 0.26, 0.27), 5, 8)
				return k.mesh()))
			if s < 0: arm_l = a
			else: arm_r = a

func set_tool(tl: String) -> void:
	if tl == tool_now: return
	tool_now = tl
	hand.mesh = null if tl == "" else cached("tool" + tl, func(): return Models.tool_(tl))

func set_load(k: String) -> void:
	if k == load_now: return
	load_now = k
	load_.mesh = null if k == "" else cached("load" + k, func(): return Models.goods(k))
	load_.position = Vector3(0, 0.12, 0.27)
	if k == "timber": load_.position = Vector3(0, 0.36, -0.10)

func ghost(on: bool) -> void:
	mat.set_shader_parameter("ghost", 1.0 if on else 0.0)

func animate(dt: float, anim: String, speed: float, hit: float, carrying: bool, retired := false) -> void:
	t += dt
	mat.set_shader_parameter("flash", Color(0.95, 0.25, 0.15, 0.75 if hit > 0.12 else 0.0))
	if kind != "villager":
		_animate_creature(dt, anim, speed)
		return
	var al := 0.0; var ar := 0.0; var lean := 0.0; var bob := 0.0; var ll := 0.0; var lr := 0.0
	var tw := 0.0; var hx := 0.0; var roll := 0.0; var drop := 0.0; var az := 0.12
	var hr := Vector3.ZERO
	match anim:
		"walk":
			var f := t * 9.0
			ll = sin(f) * 0.65; lr = -ll
			al = -ll * 0.9; ar = ll * 0.9
			bob = absf(cos(f)) * 0.045
			lean = 0.08; roll = sin(f) * 0.05
			hr = Vector3(0.5, 0, 0)
		"sow":
			var f := t * 3.2
			ar = -0.9 + sin(f) * 0.8; tw = sin(f) * 0.4; lean = 0.18; al = -0.5
		"tend":
			var f := t * 4.0
			ar = -1.1 + sin(f) * 0.55; al = -0.9 + sin(f) * 0.45; lean = 0.42 + sin(f) * 0.08
			hr = Vector3(1.9, 0, 0)
		"cut":
			var f := t * 3.6
			tw = sin(f) * 0.75; ar = -0.75; al = -0.65; lean = 0.36
			hr = Vector3(1.35, 0, 0.5)
		"pick", "forage":
			var f := t * 3.0
			lean = 0.75 + sin(f) * 0.15; ar = -1.0 + sin(f) * 0.4; al = -1.0 - sin(f) * 0.4; drop = 0.06
		"chop":
			var f := fmod(t * 1.3, 1.0)
			var s := -2.6 + 2.0 * (f / 0.6) if f < 0.0 else (lerpf(-0.5, -2.7, smoothstep(0.0, 0.65, f)) if f < 0.65 else lerpf(-2.7, -0.5, (f - 0.65) / 0.35))
			ar = s; al = s * 0.9; lean = 0.10 + (s + 2.7) * 0.10
			hr = Vector3(0.9, 0, 0)
		"build":
			var f := fmod(t * 1.9, 1.0)
			ar = lerpf(-0.6, -2.3, f / 0.6) if f < 0.6 else lerpf(-2.3, -0.6, (f - 0.6) / 0.4)
			al = -0.9; lean = 0.15
			hr = Vector3(0.9, 0, 0)
		"fish":
			ar = -0.95 + sin(t * 1.2) * 0.07; al = -0.7; bob = sin(t * 1.6) * 0.006
			hr = Vector3(1.15, 0, 0)
		"bake", "put", "drink":
			var f := t * 4.0
			ar = -1.2 + sin(f) * 0.25; al = -1.2 - sin(f) * 0.25; lean = 0.2
			hr = Vector3(1.4, 0, 0)
		"eat":
			ar = -1.9 + sin(t * 7.0) * 0.28; al = -0.9; hx = sin(t * 7.0) * 0.06
		"play":
			var f := t * 8.0
			bob = absf(sin(f)) * 0.17; al = -2.6 + sin(f) * 0.3; ar = -2.6 - sin(f) * 0.3; tw = sin(t * 2.0) * 0.8
		"guard":
			ar = -0.45; al = -0.55; hx = 0.0; tw = sin(t * 0.7) * 0.35; hr = Vector3(0.45, 0, 0); bob = sin(t * 2.0) * 0.006
		"fight":
			var f := fmod(t * 1.0, 1.0)
			var s := lerpf(-1.0, -0.4, f / 0.7) if f < 0.7 else lerpf(-0.4, -1.75, (f - 0.7) / 0.3)
			ar = s; al = -1.0; lean = 0.12 + (0.25 if f > 0.8 else 0.0); hr = Vector3(1.7, 0, 0); ll = 0.3; lr = -0.3
		"look":
			ar = -2.2; tw = sin(t * 1.4) * 0.6
		"sleep":
			roll = 1.45; drop = 0.24
		_:
			bob = sin(t * 2.2) * 0.008; hx = sin(t * 0.8) * 0.05; tw = sin(t * 0.5) * 0.12; hr = Vector3(0.3, 0, 0)
	if carrying and anim in ["walk", "idle"]:
		if load_now == "timber": al = -2.7; ar = -2.7
		else: al = -1.15; ar = -1.15
	if retired and anim == "walk": lean += 0.22; ar = -0.5 + ar * 0.4
	body.rotation = Vector3(lean, tw, roll)
	body.position.y = 0.36 + bob - drop
	arm_l.rotation = Vector3(al, 0, -az)
	arm_r.rotation = Vector3(ar, 0, az)
	if head: head.rotation = Vector3(-lean * 0.6 + hx, -tw * 0.5, -roll * 0.5)
	leg_l.rotation.x = ll
	leg_r.rotation.x = lr
	leg_l.visible = anim != "sleep"
	leg_r.visible = anim != "sleep"
	hand.rotation = hr

func _animate_creature(_dt: float, anim: String, speed: float) -> void:
	var big := kind == "grubbock"
	match anim:
		"attack":
			var f := fmod(t * (0.9 if big else 1.6), 1.0)
			var s := lerpf(0.0, -2.4, f / 0.6) if f < 0.6 else lerpf(-2.4, 0.2, (f - 0.6) / 0.4)
			arm_l.rotation.x = s
			arm_r.rotation.x = s
			body.rotation.x = 0.05 + (0.22 if f > 0.75 else 0.0)
			body.scale = Vector3(1, 1 + 0.06 * sin(f * TAU), 1)
			body.position.y = 0.0
		_:
			var f := t * (4.2 if big else 8.0) * maxf(speed, 0.4)
			var h := absf(sin(f))
			body.position.y = h * (0.07 if big else 0.15)
			body.scale = Vector3(1.0 + 0.10 * (1 - h), 0.90 + 0.16 * h, 1.0 + 0.10 * (1 - h)) if not big else Vector3.ONE
			body.rotation = Vector3(0.06, 0, sin(f) * (0.10 if big else 0.05))
			arm_l.rotation.x = sin(f) * 0.6
			arm_r.rotation.x = -sin(f) * 0.6
