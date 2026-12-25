class_name Flora
## Grows the flowers: every petal is real, so a rose is a rose and not a coloured blob.
const NAMES := ["Roses", "Lavender", "Tulips", "Daisies", "Sunflowers", "Poppies", "Foxgloves"]
const SAYS := ["Smells lovely. Has opinions.", "Full of bees. Leave them to it.", "Three weeks of glory, then sticks.", "She loves me. She loves me not. She has been here all day.", "They follow the sun. The cow follows them.", "Mostly red. Entirely unreliable.", "Tall, pink and poisonous. Like the Duchess."]
const FULL := 4
static var cache := {}
static var mat: ShaderMaterial
static var _v: PackedVector3Array; static var _n: PackedVector3Array; static var _c: PackedColorArray; static var _u: PackedVector2Array

## How open they are, 0 bare to 4 in full flower
static func level(grown: float, season: int) -> int: return clampi(roundi(4.0 * grown * [0.8, 1.0, 0.6, 0.0][season]), 0 if season == 3 else 1, FULL)
static func mesh(type: String, sort: int, lv: int) -> ArrayMesh:
	var id := "%s%d_%d" % [type, sort, lv]
	if cache.has(id): return cache[id]
	Scan.ready_()
	if mat == null:
		mat = ShaderMaterial.new(); mat.shader = preload("res://shaders/petal.gdshader"); Scan.everything.append(weakref(mat))
		for k in Scan.known: mat.set_shader_parameter(k, Scan.known[k])
	_v = PackedVector3Array(); _n = PackedVector3Array(); _c = PackedColorArray(); _u = PackedVector2Array()
	var rg := RandomNumberGenerator.new(); rg.seed = 11 + sort * 7
	if type == "flowers": _bed(rg, Vector2.ZERO, 0.36, sort, lv)
	else: for i in 4: _bed(rg, Vector2((i % 2 * 2 - 1) * 0.76, (i / 2 * 2 - 1) * 0.76), 0.38, (sort + [0, 1, 3, 2][i]) % NAMES.size(), lv)
	var m := ArrayMesh.new(); var a := []; a.resize(Mesh.ARRAY_MAX); a[Mesh.ARRAY_VERTEX] = _v; a[Mesh.ARRAY_NORMAL] = _n; a[Mesh.ARRAY_COLOR] = _c; a[Mesh.ARRAY_TEX_UV] = _u
	m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a); m.surface_set_material(0, mat); cache[id] = m; return m

static func _tri(a: Vector3, b: Vector3, c: Vector3, n: Vector3, x: Color, y: Color, z: Color) -> void:
	for q in [[a, x], [b, y], [c, z]]: _v.append(q[0]); _n.append(n); _c.append(q[1]); _u.append(Vector2(q[0].y, 0))
## A pointed leaf, stem or petal, from p along d
static func _blade(p: Vector3, d: Vector3, w: float, n: Vector3, x: Color, y: Color) -> void:
	var s := d.cross(n).normalized() * w; var m := p + d * 0.55; var up := (n + Vector3.UP * 0.8).normalized(); _tri(p, m + s, p + d, up, x, y, y); _tri(p, p + d, m - s, up, x, y, y)
static func _bloom(p: Vector3, f: Vector3, r: float, k: int, wide: float, cup: float, x: Color, y: Color) -> void:
	var s := f.cross(Vector3.RIGHT if absf(f.x) < 0.9 else Vector3.UP).normalized(); var t := f.cross(s)
	for i in k: var a := i * TAU / k; var o := s * cos(a) + t * sin(a); _blade(p, (o + f * cup).normalized() * r, r * wide, (f - o * cup * 0.6).normalized(), x, y)
static func _bed(rg: RandomNumberGenerator, at: Vector2, half: float, sort: int, lv: int) -> void:
	var tall: float = [0.34, 0.36, 0.34, 0.22, 0.80, 0.38, 0.66][sort]; var gap: float = [0.21, 0.17, 0.125, 0.135, 0.24, 0.14, 0.19][sort]; var n := int(half * 2.0 / gap)
	var grow := [0.25, 0.45, 0.70, 0.90, 1.0][lv] as float; var g := Color(0.105, 0.20, 0.055) if sort != 1 else Color(0.20, 0.27, 0.17)
	if lv == 0: g = Color(0.20, 0.14, 0.09)
	for iy in n + 1: for ix in n + 1:
		var p := Vector3(at.x + (ix / float(n) * 2.0 - 1.0) * half * 0.94 + rg.randf_range(-0.03, 0.03), 0.06, at.y + (iy / float(n) * 2.0 - 1.0) * half * 0.94 + rg.randf_range(-0.03, 0.03))
		var h := tall * grow * rg.randf_range(0.82, 1.15); var lean := Vector3(rg.randf_range(-0.12, 0.12), 1, rg.randf_range(-0.06, 0.16)).normalized(); var open: bool = rg.randf() < [0.0, 0.0, 0.45, 0.8, 1.0][lv]; var q := rg.randf(); var cut := g * rg.randf_range(0.8, 1.25)
		var leaves: int = [13, 9, 3, 7, 5, 7, 7][sort]
		for i in leaves:      # greenery
			var a := i * 2.4 + q * 6.0; var o := Vector3(cos(a), 0, sin(a)); var y: float = h * [0.75, 0.55, 0.05, 0.05, 0.75, 0.45, 0.30][sort] * (i / float(leaves)); var l: float = [0.10, 0.17, 0.24, 0.10, 0.20, 0.13, 0.17][sort] * (0.6 + 0.4 * grow)
			_blade(p + lean * y + o * (0.03 if sort == 0 else 0.0), (o * float([1.0, 0.45, 0.35, 1.0, 1.0, 0.8, 0.9][sort]) + Vector3.UP * float([0.5, 1.0, 1.0, 0.35, 0.15, 0.7, 0.45][sort])).normalized() * l, l * float([0.38, 0.05, 0.12, 0.22, 0.36, 0.14, 0.24][sort]), (Vector3.UP - o * 0.3).normalized(), cut * 0.6, cut * 1.35)
		var top := p + lean * h; _blade(p, top - p, 0.010 if sort != 4 else 0.018, Vector3(0.3, 0, 1).normalized(), cut * 0.6, cut)
		if not open: continue
		var face := (lean + Vector3(rg.randf_range(-0.3, 0.3), 0, rg.randf_range(0.0, 0.5))).normalized()
		match sort:
			0:
				var c: Color = [Color(0.62, 0.03, 0.05), Color(0.80, 0.28, 0.36), Color(0.88, 0.80, 0.70), Color(0.80, 0.42, 0.16)][int(at.x + at.y + q * 4.0) % 4 if at == Vector2.ZERO else int(q * 3.0)]
				for i in 3: var b := top + Vector3(rg.randf_range(-0.09, 0.09), rg.randf_range(-0.09, 0.03), rg.randf_range(-0.05, 0.11)); _bloom(b, face, 0.058, 6, 0.55, 0.45, c * 0.75, c); _bloom(b + face * 0.012, face, 0.034, 5, 0.6, 1.3, c * 0.5, c * 0.9)
			1:
				for i in 5: var b := p + Vector3(rg.randf_range(-0.06, 0.06), 0, rg.randf_range(-0.06, 0.06)); var e := b + Vector3((b.x - p.x) * 1.2, h * rg.randf_range(0.9, 1.15), (b.z - p.z) * 1.2); _blade(b, e - b, 0.005, Vector3.BACK, cut, cut); var c := Color(0.27, 0.16, 0.50) * rg.randf_range(0.8, 1.35); for j in 3: _blade(e + Vector3(0, -0.10, 0), Vector3(cos(j * 2.1) * 0.012, 0.15, sin(j * 2.1) * 0.012), 0.017, Vector3(cos(j * 2.1), 0, sin(j * 2.1)), c * 0.7, c)
			2:
				var c: Color = [Color(0.72, 0.05, 0.05), Color(0.90, 0.62, 0.06), Color(0.78, 0.25, 0.42), Color(0.90, 0.86, 0.78)][(ix + (0 if at == Vector2.ZERO else 1)) % 4]; _bloom(top - lean * 0.02, lean, 0.085, 6, 0.42, 2.4, c * 0.6, c)
			3:
				for i in 2: var b := top + Vector3(rg.randf_range(-0.05, 0.05), rg.randf_range(-0.05, 0.02), rg.randf_range(-0.05, 0.05)); _bloom(b, face, 0.050, 9, 0.20, 0.10, Color(0.80, 0.79, 0.74), Color(0.90, 0.89, 0.86)); _bloom(b + face * 0.006, face, 0.018, 6, 0.6, 0.2, Color(0.80, 0.52, 0.04), Color(0.88, 0.62, 0.06))
			4:
				face = Vector3(rg.randf_range(-0.2, 0.5), 0.55, 1).normalized(); _bloom(top, face, 0.135, 14, 0.17, 0.12, Color(0.72, 0.36, 0.02), Color(0.92, 0.62, 0.03)); _bloom(top + face * 0.012, face, 0.058, 10, 0.5, 0.05, Color(0.10, 0.05, 0.02), Color(0.20, 0.11, 0.04))
			5:
				var c := Color(0.75, 0.05, 0.025) if q < 0.8 else Color(0.85, 0.36, 0.10); _bloom(top, face, 0.070, 5, 0.62, 0.35, c * 0.7, c); _bloom(top + face * 0.008, face, 0.018, 6, 0.6, 0.3, Color(0.03, 0.025, 0.03), Color(0.06, 0.05, 0.05))
			6:
				var c: Color = [Color(0.62, 0.20, 0.42), Color(0.40, 0.26, 0.62), Color(0.82, 0.74, 0.74)][int(q * 3.0)]
				for i in 14: var a := i * 2.4; var o := Vector3(cos(a), -0.45, sin(a)).normalized(); var f := i / 14.0; _blade(p.lerp(top, 0.38 + 0.62 * f), o * lerpf(0.085, 0.030, f), lerpf(0.030, 0.012, f), Vector3(o.x, 0.6, o.z).normalized(), c * 0.75, c)
