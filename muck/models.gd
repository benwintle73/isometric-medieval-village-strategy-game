class_name Models
const WALL := Color(0.96, 0.89, 0.74)
const BEAM := Color(0.55, 0.36, 0.23)
const WOOD := Color(0.70, 0.48, 0.28)
const PALE := Color(0.86, 0.68, 0.44)
const STRAW := Color(0.93, 0.78, 0.46)
const STONE := Color(0.70, 0.70, 0.70)
const IRON := Color(0.42, 0.45, 0.52)
const GOLD := Color(1.0, 0.76, 0.22)
static var cache := {}

static func get_(k: String, i := 0) -> ArrayMesh:
	if k[-1].is_valid_int() and k.length() > 1 and i == 0: i = int(k[-1]); k = k.substr(0, k.length() - 1)      # "tree2" is tree, 2
	var id := k + str(i)
	if not cache.has(id):
		Scan.ready_()
		if k == "hen": cache[id] = Scan.hen(i); return cache[id]
		for nm in [id, k + str(i % 3), k, "t" + k]: if Scan.lib.has(nm): cache[id] = Scan.lib[nm]; return cache[id]
	if not cache.has(id): cache[id] = _make(k, i)
	return cache[id]

## Somebody, in gold
static func statue(k: String) -> ArrayMesh:
	if cache.has("gold" + k): return cache["gold" + k]
	var g := StandardMaterial3D.new(); g.albedo_color = Color(1.0, 0.66, 0.18); g.metallic = 0.35; g.roughness = 0.36; g.emission_enabled = true; g.emission = Color(0.20, 0.11, 0.02)
	var out := ArrayMesh.new(); var parts: Array = [[Body.mesh("creatures", k), Transform3D()]] if k != "king" else [[Body.mesh("people", "robe"), Transform3D()]]
	if k == "king":
		var a: Dictionary = Body.pack("people").who.man; var me: Dictionary = Body.pack("people").who.robe
		var v := func(q: Array) -> Vector3: return Vector3(q[0], q[1], q[2])
		var big: Vector3 = v.call(me.hr) / v.call(a.hr)
		for q in ["+crown", "+beard_full", "+hair_long"]: parts.append([Body.mesh("people", q), Transform3D(Basis.from_scale(big), v.call(me.hc) - v.call(a.hc) * big)])
	for q in parts:
		var a: Array = q[0].surface_get_arrays(0); var b := []; b.resize(Mesh.ARRAY_MAX); var fit: Transform3D = q[1]
		b[Mesh.ARRAY_VERTEX] = fit * (a[Mesh.ARRAY_VERTEX] as PackedVector3Array); b[Mesh.ARRAY_NORMAL] = a[Mesh.ARRAY_NORMAL]; b[Mesh.ARRAY_INDEX] = a[Mesh.ARRAY_INDEX]
		out.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, b); out.surface_set_material(out.get_surface_count() - 1, g)
	cache["gold" + k] = out; return out
static func _house(k: Clay, w: float, d: float, h: float, r: float, roof := STRAW, wall := WALL) -> void:
	k.box(Vector3(0, 0, 0), Vector3(w + 0.12, 0.18, d + 0.12), STONE, 0.05)
	k.box(Vector3(0, 0.12, 0), Vector3(w, h - 0.1, d), wall, 0.07)
	k.gable(Vector3(0, h, 0), w * 0.97, d * 0.98, r * 0.95, wall.darkened(0.04))
	for x in [-1, 1]: for z in [-1, 1]: k.tube(Vector3(x * w * 0.49, 0.1, z * d * 0.49), Vector3(x * w * 0.49, h, z * d * 0.49), 0.065, 0.055, BEAM, 7)
	for z in [-1, 1]: k.tube(Vector3(-w * 0.5, h - 0.05, z * d * 0.5), Vector3(w * 0.5, h - 0.05, z * d * 0.5), 0.05, 0.05, BEAM, 6)
	for x in [-1, 1]:
		k.tube(Vector3(x * w * 0.5, h - 0.02, -d * 0.48), Vector3(x * w * 0.5, h - 0.02, d * 0.48), 0.05, 0.05, BEAM, 6)
		k.tube(Vector3(x * w * 0.5, h, 0), Vector3(x * w * 0.5, h + r * 0.85, 0), 0.045, 0.04, BEAM, 6)
	k.roof(Vector3(0, h - 0.10, 0), w + 0.46, d + 0.56, r + 0.12, roof)
static func _win(k: Clay, at: Vector3, side: bool, s := 0.26) -> void:
	var a := Vector3(0.06, s, s) if side else Vector3(s, s, 0.06)
	k.box(at - Vector3(0, 0.05, 0), a * 1.32 + Vector3.ONE * 0.012 - (Vector3(0.05, 0, 0) if side else Vector3(0, 0, 0.05)), BEAM, 0.03)
	k.tag = 2; k.box(at, a + (Vector3(0.012, 0, 0) if side else Vector3(0, 0, 0.012)), Color(0.55, 0.78, 0.88), 0.02); k.tag = 0
	var o := Vector3(0.045, 0, 0) if side else Vector3(0, 0, 0.045)
	k.tube(at + o, at + o + Vector3(0, s, 0), 0.016, 0.016, BEAM, 5, false)
static func _door(k: Clay, at: Vector3, col: Color, w := 0.40, h := 0.66) -> void:
	k.box(at, Vector3(w + 0.12, h + 0.08, 0.07), BEAM, 0.05)
	k.box(at + Vector3(0, 0, 0.025), Vector3(w, h, 0.07), col, 0.05)
	k.ball(at + Vector3(w * 0.3, h * 0.5, 0.075), Vector3.ONE * 0.032, GOLD, 4, 7)
	k.box(at + Vector3(0, -0.02, 0.12), Vector3(w + 0.16, 0.08, 0.24), STONE.lightened(0.1), 0.03)
static func _sack(k: Clay, p: Vector3, s := 1.0) -> void:
	k.ball(p + Vector3(0, 0.14 * s, 0), Vector3(0.16, 0.17, 0.14) * s, Color(0.88, 0.74, 0.50), 5, 9); k.cyl(p + Vector3(0, 0.27 * s, 0), 0.05 * s, 0.09 * s, 0.07 * s, Color(0.80, 0.64, 0.42), 8)
static func _barrel(k: Clay, p: Vector3, s := 1.0) -> void:
	k.cyl(p, 0.14 * s, 0.18 * s, 0.17 * s, WOOD, 10); k.cyl(p + Vector3(0, 0.17 * s, 0), 0.18 * s, 0.14 * s, 0.17 * s, WOOD, 10)
	for y in [0.06, 0.25]: k.cyl(p + Vector3(0, y * s, 0), 0.172 * s, 0.172 * s, 0.03 * s, IRON, 10)

static func _make(what: String, i: int) -> ArrayMesh:
	var k := Clay.new()
	match what:
		"plank":      # a bridge, one tile of it
			for x in [-0.36, 0.36]: k.box(Vector3(x, -0.12, 0), Vector3(0.11, 0.13, 1.10), BEAM, 0.02)
			for z in 7: k.box(Vector3(sin(z * 2.7) * 0.012, -0.015 + 0.006 * (z % 2), -0.48 + z * 0.16), Vector3(0.94 + 0.03 * sin(z * 1.9), 0.045, 0.145), WOOD.darkened(0.10 + 0.10 * absf(sin(z * 5.1))), 0.015)
		"landing":      # the end of it, out over the edge of the bank, where the water has eaten in under the grass
			for x in [-0.36, 0.36]: k.box(Vector3(x, -0.12, 0.78), Vector3(0.11, 0.13, 0.66), BEAM, 0.02)
			for z in 4: k.box(Vector3(sin(z * 3.1) * 0.012, -0.012 - 0.006 * z, 0.60 + z * 0.16), Vector3(0.94 + 0.03 * sin(z * 2.3), 0.045, 0.145), WOOD.darkened(0.10 + 0.10 * absf(sin(z * 4.3 + 1.0))), 0.015)
		"rail":      # and the side of it, where there is water to fall in
			for z in [-0.42, 0.42]: k.box(Vector3(0.45, -0.6, z), Vector3(0.075, 1.0, 0.075), BEAM, 0.02)
			for y in [0.36, 0.17]: k.box(Vector3(0.45, y, 0), Vector3(0.06, 0.055, 1.0), WOOD.darkened(0.15), 0.015)
		"hut":
			var ro: Color = [STRAW, Color(0.88, 0.68, 0.40), Color(0.83, 0.73, 0.52)][i % 3]
			var wa: Color = [WALL, Color(0.98, 0.82, 0.70), Color(0.86, 0.90, 0.78)][i % 3]
			_house(k, 1.55, 1.40, 0.86, 0.86, ro, wa)
			_door(k, Vector3(-0.30, 0.02, 0.71), [Color(0.25, 0.55, 0.68), Color(0.78, 0.28, 0.22), Color(0.36, 0.58, 0.30)][i % 3])
			_win(k, Vector3(0.38, 0.40, 0.71), false); _win(k, Vector3(0.79, 0.40, 0.0), true)
			k.box(Vector3(-0.42, 0.95, -0.36), Vector3(0.30, 1.05, 0.30), STONE, 0.05, 0.86); k.box(Vector3(-0.42, 1.98, -0.36), Vector3(0.34, 0.09, 0.34), STONE.darkened(0.2), 0.03)
			k.box(Vector3(0.38, 0.27, 0.79), Vector3(0.40, 0.10, 0.13), WOOD, 0.03)
			for j in 4: k.ball(Vector3(0.24 + j * 0.095, 0.41, 0.80), Vector3.ONE * 0.055, [Color(1, 0.35, 0.35), Color(1, 0.85, 0.3), Color(0.95, 0.5, 0.85), Color(1, 1, 1)][j], 4, 7)
		"well":
			k.cyl(Vector3.ZERO, 0.42, 0.38, 0.40, STONE, 14)
			for j in 9: k.ball(Vector3(cos(j * TAU / 9) * 0.38, 0.40, sin(j * TAU / 9) * 0.38), Vector3(0.12, 0.07, 0.12), STONE.lightened(0.1 * (j % 2)), 4, 7)
			k.cyl(Vector3(0, 0.36, 0), 0.29, 0.29, 0.05, Color(0.16, 0.46, 0.60), 12)
			for x in [-0.36, 0.36]: k.tube(Vector3(x, 0.2, 0), Vector3(x, 1.05, 0), 0.05, 0.045, BEAM)
			k.tube(Vector3(-0.44, 0.84, 0), Vector3(0.50, 0.84, 0), 0.055, 0.055, WOOD); k.tube(Vector3(0.04, 0.84, 0), Vector3(0.04, 0.58, 0), 0.014, 0.014, PALE, 5)
			k.cyl(Vector3(0.04, 0.46, 0), 0.075, 0.10, 0.15, WOOD, 9)
			k.roof(Vector3(0, 0.98, 0), 1.10, 0.86, 0.36, STRAW, 0.11, 3)
		"coop":
			for x in [-0.42, 0.42]: for z in [-0.42, 0.12]: k.tube(Vector3(x, 0, z), Vector3(x, 0.4, z), 0.05, 0.05, BEAM, 6)
			k.box(Vector3(0, 0.34, -0.15), Vector3(1.10, 0.56, 0.85), Color(0.86, 0.42, 0.30), 0.06)
			k.gable(Vector3(0, 0.88, -0.15), 1.06, 0.83, 0.38, Color(0.80, 0.38, 0.28)); k.roof(Vector3(0, 0.80, -0.15), 1.42, 1.22, 0.46, STRAW, 0.13, 4)
			k.box(Vector3(-0.1, 0.42, 0.28), Vector3(0.30, 0.34, 0.03), Color(0.22, 0.13, 0.10), 0.02)
			k.tube(Vector3(-0.1, 0.40, 0.32), Vector3(-0.1, 0.02, 0.86), 0.03, 0.03, PALE, 4)
			for j in 5: k.box(Vector3(-0.1, 0.36 - j * 0.075, 0.38 + j * 0.107), Vector3(0.26, 0.03, 0.05), PALE, 0.01)
			k.cyl(Vector3(0.62, 0, 0.55), 0.24, 0.20, 0.13, STRAW, 10); for j in 3: k.ball(Vector3(0.56 + 0.08 * j, 0.15, 0.55 + 0.05 * (j % 2)), Vector3(0.05, 0.065, 0.05), Color(1, 0.95, 0.86), 5, 7)
			_win(k, Vector3(0.32, 0.54, 0.27), false, 0.18)
		"pasture":
			for e in [[Vector3(-2.42, 0, -1.92), Vector3(2.42, 0, -1.92)], [Vector3(-2.42, 0, 1.92), Vector3(-0.55, 0, 1.92)], [Vector3(0.55, 0, 1.92), Vector3(2.42, 0, 1.92)], [Vector3(-2.42, 0, -1.92), Vector3(-2.42, 0, 1.92)], [Vector3(2.42, 0, -1.92), Vector3(2.42, 0, 1.92)]]:
				var m := int(round(e[0].distance_to(e[1])))
				for j in m + 1: var q: Vector3 = e[0].lerp(e[1], float(j) / m); k.tube(q, q + Vector3(0, 0.55, 0), 0.055, 0.05, BEAM, 6)
				for y in [0.22, 0.44]: k.tube(e[0] + Vector3(0, y, 0), e[1] + Vector3(0, y, 0), 0.035, 0.035, PALE, 5)
			k.box(Vector3(1.55, 0.0, -1.5), Vector3(1.0, 0.24, 0.36), WOOD, 0.04); k.box(Vector3(1.55, 0.16, -1.5), Vector3(0.86, 0.10, 0.24), Color(0.30, 0.62, 0.76), 0.02)
			for j in 3: k.cyl(Vector3(-2.0 + j * 0.27, 0, -1.55), 0.10, 0.075, 0.24, Color(0.80, 0.84, 0.88), 9); k.ball(Vector3(-2.0 + j * 0.27, 0.26, -1.55), Vector3(0.07, 0.05, 0.07), Color(0.80, 0.84, 0.88), 4, 8)
		"field":
			for z in 16: k.tube(Vector3(-1.93, -0.015, -1.88 + z * 0.25), Vector3(1.93, -0.015, -1.88 + z * 0.25), 0.095, 0.095, Color(0.46, 0.30, 0.19).darkened(0.06 * (z % 2)), 6)
			k.box(Vector3(0, -0.08, 0), Vector3(3.98, 0.10, 3.98), Color(0.40, 0.26, 0.16), 0.03)
		"bakery":
			_house(k, 2.45, 1.40, 0.95, 0.90, Color(0.82, 0.38, 0.26), Color(1.0, 0.90, 0.70))
			_door(k, Vector3(-0.78, 0.02, 0.71), Color(0.55, 0.30, 0.18)); _win(k, Vector3(-0.08, 0.42, 0.71), false, 0.30); _win(k, Vector3(1.24, 0.42, 0.0), true, 0.28)
			k.ball(Vector3(0.78, 0.26, 0.76), Vector3(0.44, 0.52, 0.40), Color(0.86, 0.50, 0.36), 7, 12)
			k.tag = 3; k.ball(Vector3(0.78, 0.26, 1.10), Vector3(0.17, 0.15, 0.09), Color(1.0, 0.45, 0.10), 5, 9); k.tag = 0
			k.box(Vector3(0.78, 0.6, 0.42), Vector3(0.34, 1.70, 0.34), Color(0.80, 0.46, 0.34), 0.05, 0.84)
			k.tube(Vector3(-0.35, 1.02, 0.74), Vector3(-0.35, 1.02, 1.05), 0.025, 0.025, IRON, 5); k.ball(Vector3(-0.35, 0.86, 1.02), Vector3(0.19, 0.10, 0.07), Color(0.90, 0.60, 0.26), 5, 10)
			_sack(k, Vector3(-1.22, 0, 0.86)); _sack(k, Vector3(-1.38, 0, 0.62), 0.9)
		"tower":
			k.cyl(Vector3.ZERO, 0.86, 0.80, 0.22, STONE.darkened(0.12), 16); k.cyl(Vector3(0, 0.2, 0), 0.76, 0.62, 1.75, STONE, 16)
			for j in 22: var a := j * 2.4; var y := 0.3 + j * 0.07; var r := lerpf(0.75, 0.62, (y - 0.2) / 1.75); k.ball(Vector3(cos(a) * r, y, sin(a) * r), Vector3(0.12, 0.07, 0.12), STONE.lightened(0.10 * (j % 3) - 0.08), 4, 7)
			k.cyl(Vector3(0, 1.92, 0), 0.66, 0.82, 0.16, STONE.darkened(0.08), 16); k.cyl(Vector3(0, 2.06, 0), 0.82, 0.82, 0.12, STONE, 16)
			for j in 8: var a := j * TAU / 8; k.box(Vector3(cos(a) * 0.70, 2.16, sin(a) * 0.70), Vector3(0.24, 0.24, 0.24), STONE.lightened(0.05), 0.05)
			k.box(Vector3(0, 0.05, 0.72), Vector3(0.46, 0.74, 0.12), BEAM, 0.06); k.box(Vector3(0, 0.05, 0.76), Vector3(0.36, 0.64, 0.10), WOOD, 0.05); k.box(Vector3(0, 1.20, 0.66), Vector3(0.10, 0.34, 0.06), Color(0.15, 0.12, 0.14), 0.02)
			k.tube(Vector3(0, 2.1, 0), Vector3(0, 3.25, 0), 0.035, 0.03, BEAM, 6)
			for j in 5: var a := j / 5.0; k.box(Vector3(0.09 + a * 0.55, 2.82 + sin(j * 1.2) * 0.03 + a * 0.05, 0), Vector3(0.13, 0.38 - a * 0.16, 0.03), Color(0.86, 0.20, 0.20), 0.01)
			k.tube(Vector3(0.92, 0, 0.55), Vector3(0.80, 1.05, 0.30), 0.022, 0.022, WOOD, 5); k.cyl(Vector3(0.79, 1.02, 0.28), 0.05, 0.0, 0.18, Color(0.85, 0.88, 0.92), 6)
			k.xf = Transform3D(Basis(Vector3.RIGHT, 1.35), Vector3(-0.72, 0.34, 0.62)); k.cyl(Vector3.ZERO, 0.27, 0.24, 0.05, Color(0.24, 0.42, 0.74), 14); k.ball(Vector3(0, 0.05, 0), Vector3(0.08, 0.05, 0.08), GOLD, 4, 8); k.xf = Transform3D.IDENTITY
		"church":
			var sl := Color(0.40, 0.46, 0.60)
			k.box(Vector3(0.35, 0, 0), Vector3(2.05, 1.15, 1.45), STONE.lightened(0.18), 0.07); k.gable(Vector3(0.35, 1.13, 0), 2.0, 1.42, 0.90, STONE.lightened(0.15)); k.roof(Vector3(0.35, 1.02, 0), 2.35, 1.90, 1.0, sl, 0.12, 6, 0.0)
			k.box(Vector3(-0.95, 0, 0), Vector3(0.92, 2.15, 0.92), STONE.lightened(0.12), 0.07, 0.95); k.box(Vector3(-0.95, 2.10, 0), Vector3(1.02, 0.12, 1.02), STONE, 0.03)
			k.cyl(Vector3(-0.95, 2.20, 0), 0.66, 0.0, 1.35, sl, 4); k.tube(Vector3(-0.95, 3.45, 0), Vector3(-0.95, 3.95, 0), 0.03, 0.03, GOLD, 6); k.tube(Vector3(-1.09, 3.77, 0), Vector3(-0.81, 3.77, 0), 0.03, 0.03, GOLD, 6)
			_door(k, Vector3(-0.95, 0.02, 0.45), Color(0.52, 0.26, 0.16), 0.44, 0.78)
			k.tag = 2
			for j in 3: k.box(Vector3(-0.12 + j * 0.52, 0.36, 0.72), Vector3(0.22, 0.52, 0.05), [Color(0.35, 0.65, 0.95), Color(0.95, 0.50, 0.40), Color(0.95, 0.82, 0.35)][j], 0.02); k.ball(Vector3(-0.12 + j * 0.52, 0.88, 0.725), Vector3(0.11, 0.11, 0.028), [Color(0.35, 0.65, 0.95), Color(0.95, 0.50, 0.40), Color(0.95, 0.82, 0.35)][j], 5, 9)
			k.ball(Vector3(-0.95, 1.55, 0.44), Vector3(0.19, 0.19, 0.03), Color(0.95, 0.6, 0.85), 6, 12); k.tag = 0
		"wizard":
			var pu := Color(0.44, 0.28, 0.68)
			k.cyl(Vector3.ZERO, 0.84, 0.78, 0.18, STONE.darkened(0.1), 14)
			k.xf = Transform3D(Basis(Vector3(0, 0, 1), 0.05), Vector3.ZERO); k.cyl(Vector3(0, 0.1, 0), 0.70, 0.52, 1.25, Color(0.92, 0.84, 0.92), 14)
			k.xf = Transform3D(Basis(Vector3(0, 0, 1), -0.09), Vector3(-0.06, 1.28, 0)); k.cyl(Vector3.ZERO, 0.52, 0.66, 0.20, BEAM, 14); k.cyl(Vector3(0, 0.18, 0), 0.62, 0.56, 0.62, Color(0.94, 0.86, 0.94), 14); k.cyl(Vector3(0, 0.74, 0), 0.88, 0.34, 0.72, pu, 14)
			k.xf = Transform3D(Basis(Vector3(0, 0, 1), -0.38), Vector3(0.06, 2.68, 0)); k.cyl(Vector3.ZERO, 0.35, 0.0, 0.85, pu.lightened(0.05), 12); k.tag = 3; k.ball(Vector3(0, 0.92, 0), Vector3.ONE * 0.11, Color(1, 0.88, 0.35), 5, 8); k.tag = 0
			k.xf = Transform3D.IDENTITY
			for j in 7: var a := j * 1.9; k.ball(Vector3(-0.02 + cos(a) * 0.70, 2.22 + 0.10 * (j % 3), sin(a) * 0.70), Vector3.ONE * 0.06, GOLD, 4, 6)
			_door(k, Vector3(-0.02, 0.05, 0.63), Color(0.26, 0.56, 0.50), 0.36, 0.62); k.tag = 2; k.ball(Vector3(0.02, 1.80, 0.56), Vector3(0.16, 0.19, 0.06), Color(0.60, 0.95, 0.80), 6, 11); k.tag = 0
			k.cyl(Vector3(0.80, 0, 0.62), 0.16, 0.20, 0.20, Color(0.22, 0.22, 0.26), 10); k.tag = 3; k.cyl(Vector3(0.80, 0.18, 0.62), 0.17, 0.17, 0.03, Color(0.45, 0.95, 0.35), 10); k.tag = 0
		"nest":
			var pa := Color(0.84, 0.66, 0.38)
			for j in 5: k.ball(Vector3(0, 0.30 + j * 0.30, 0), Vector3([0.72, 0.92, 0.95, 0.76, 0.45][j], 0.27, [0.72, 0.92, 0.95, 0.76, 0.45][j]), pa.darkened(0.12 * (j % 2)), 6, 14)
			for q in [Vector3(0.1, 0.75, 0.86), Vector3(0.62, 1.15, 0.55), Vector3(-0.6, 0.5, 0.62)]: k.ball(q, Vector3(0.17, 0.17, 0.10), Color(0.16, 0.09, 0.05), 5, 9)
			k.tag = 3; k.ball(Vector3(0.3, 0.02, 0.8), Vector3(0.45, 0.05, 0.3), Color(0.95, 0.65, 0.10), 4, 9); k.tag = 0
		"crypt":
			var g := Color(0.46, 0.50, 0.50)
			k.box(Vector3.ZERO, Vector3(2.5, 0.25, 2.3), g.darkened(0.15), 0.06); k.box(Vector3(0, 0.2, -0.1), Vector3(1.9, 1.15, 1.6), g, 0.08)
			for x in [-0.8, 0.8]: k.cyl(Vector3(x, 0.25, 0.85), 0.15, 0.12, 1.15, g.lightened(0.12), 10)
			k.gable(Vector3(0, 1.4, 0.0), 2.1, 2.0, 0.55, g); k.roof(Vector3(0, 1.32, 0.05), 2.35, 2.3, 0.55, g.darkened(0.25), 0.14, 3, 0.0)
			k.box(Vector3(0, 0.25, 0.70), Vector3(0.75, 0.95, 0.06), Color(0.06, 0.08, 0.08), 0.03); k.tag = 3; for x in [-0.12, 0.12]: k.ball(Vector3(x, 0.80, 0.75), Vector3(0.05, 0.035, 0.03), Color(0.45, 1.0, 0.35), 4, 6)
			k.tag = 0; k.ball(Vector3(0, 1.78, 1.14), Vector3(0.17, 0.19, 0.10), Color(0.92, 0.90, 0.82), 6, 10)
		"ruin":
			for j in 9: k.box(Vector3(cos(j * 2.4) * 0.12 * j, 0, sin(j * 2.4) * 0.11 * j), Vector3(0.36, 0.18 + 0.05 * (j % 3), 0.30), [STONE, BEAM, STONE.darkened(0.2)][j % 3], 0.05)
		"site":
			var w := i / 10 * 0.5; var d := i % 10 * 0.5
			for x in [-w + 0.1, w - 0.1]: for z in [-d + 0.1, d - 0.1]: k.tube(Vector3(x, 0, z), Vector3(x, 1.25, z), 0.05, 0.05, PALE, 6)
			for y in [0.55, 1.1]:
				for z in [-d + 0.1, d - 0.1]: k.tube(Vector3(-w, y, z), Vector3(w, y, z), 0.035, 0.035, PALE, 5)
				for x in [-w + 0.1, w - 0.1]: k.tube(Vector3(x, y, -d), Vector3(x, y, d), 0.035, 0.035, PALE, 5)
			k.box(Vector3(0, 0, 0), Vector3(0.7, 0.16, 0.4), WOOD, 0.03); k.box(Vector3(0.05, 0.15, 0.02), Vector3(0.6, 0.12, 0.3), PALE, 0.03)
		"tree":
			var g := Color(0.5, 0.5, 0.5)
			match i:
				0:
					k.tube(Vector3.ZERO, Vector3(0, 0.75, 0), 0.13, 0.09, BEAM); k.tag = 1
					k.ball(Vector3(0, 1.25, 0), Vector3(0.62, 0.58, 0.62), g); k.ball(Vector3(0.36, 1.0, 0.2), Vector3(0.40, 0.36, 0.40), g.lightened(0.14)); k.ball(Vector3(-0.34, 1.02, 0.16), Vector3(0.38, 0.35, 0.38), g.darkened(0.10)); k.ball(Vector3(0.05, 1.55, 0.05), Vector3(0.38, 0.32, 0.38), g.lightened(0.22))
				1:
					k.tube(Vector3.ZERO, Vector3(0, 0.5, 0), 0.11, 0.09, BEAM)
					for j in 4: k.cyl(Vector3(0, 0.36 + j * 0.42, 0), 0.68 - j * 0.14, 0.14 - j * 0.045, 0.66, Color(0.16, 0.42, 0.28).lightened(0.06 * j), 12)
				2:
					k.tube(Vector3.ZERO, Vector3(0.04, 1.2, 0), 0.075, 0.05, Color(0.94, 0.92, 0.88)); k.tag = 1
					k.ball(Vector3(0.04, 1.45, 0), Vector3(0.40, 0.68, 0.40), g.lightened(0.2), 8, 11); k.ball(Vector3(0.22, 1.12, 0.12), Vector3(0.26, 0.32, 0.26), g.lightened(0.3))
				3:
					k.tube(Vector3.ZERO, Vector3(0, 0.62, 0), 0.17, 0.12, BEAM); k.tag = 1
					k.ball(Vector3(0, 1.08, 0), Vector3(0.82, 0.50, 0.78), g.darkened(0.05)); k.ball(Vector3(-0.32, 1.35, -0.1), Vector3(0.48, 0.38, 0.48), g.lightened(0.10)); k.ball(Vector3(0.36, 1.30, 0.1), Vector3(0.44, 0.36, 0.44), g.lightened(0.16))
			k.tag = 0
		"rock":
			var g := Color(0.62, 0.61, 0.60)
			k.ball(Vector3(0, 0.22 + i * 0.10, 0), Vector3(0.62, 0.50 + i * 0.24, 0.55), g, 5, 7); k.ball(Vector3(0.42, 0.10, 0.28), Vector3(0.32, 0.28, 0.30), g.darkened(0.08), 4, 6); k.ball(Vector3(-0.38, 0.12, 0.30), Vector3(0.26, 0.22, 0.24), g.lightened(0.08), 4, 6)
			k.ball(Vector3(-0.1, 0.62 + i * 0.30, 0), Vector3(0.36, 0.10, 0.32), Color(0.44, 0.58, 0.28), 4, 8)
		"tuft":
			k.tag = 5
			for j in 5: var a := j * 1.3; k.cyl(Vector3(cos(a) * 0.07, 0, sin(a) * 0.07), 0.028, 0.0, 0.17 + 0.05 * (j % 3), Color(1, 1, 1), 3)
		"flower":
			for j in 4:
				var q := Vector3(cos(j * 1.9) * 0.16, 0, sin(j * 1.9) * 0.16); k.tube(q, q + Vector3(0, 0.14, 0), 0.012, 0.012, Color(0.3, 0.55, 0.2), 4, false)
				k.ball(q + Vector3(0, 0.16, 0), Vector3(0.055, 0.032, 0.055), [Color(1, 0.9, 0.3), Color(1, 0.45, 0.5), Color(1, 1, 1), Color(0.65, 0.55, 1)][(i + j / 3) % 4], 3, 6)
		"wheat":
			k.tag = 4
			for j in 3:
				var a := j * 2.1; var t := Vector3(cos(a) * 0.07, 0.42 + 0.05 * j, sin(a) * 0.07)
				k.tube(Vector3(cos(a) * 0.03, 0, sin(a) * 0.03), t, 0.012, 0.012, Color(0.85, 0.85, 0.75), 3, false); k.ball(t + Vector3(0, 0.05, 0), Vector3(0.035, 0.10, 0.035), Color(1, 1, 0.92), 4, 5)
		"sheaf":
			for j in mini(i, 6):
				var q := Vector3((j % 3) * 0.32 - 0.32, 0, (j / 3) * 0.34); k.cyl(q, 0.13, 0.06, 0.22, STRAW, 8); k.cyl(q + Vector3(0, 0.2, 0), 0.06, 0.17, 0.24, STRAW.lightened(0.12), 8); k.cyl(q + Vector3(0, 0.18, 0), 0.072, 0.072, 0.045, Color(0.75, 0.30, 0.2), 8)
		"grave":
			k.box(Vector3(0, 0, -0.1), Vector3(0.36, 0.42, 0.11), STONE.lightened(0.05), 0.05); k.ball(Vector3(0, 0.40, -0.1), Vector3(0.175, 0.13, 0.055), STONE.lightened(0.05), 5, 10); k.ball(Vector3(0, 0.0, 0.25), Vector3(0.24, 0.10, 0.36), Color(0.46, 0.32, 0.20), 4, 9)
		"chest":
			k.box(Vector3.ZERO, Vector3(0.52, 0.26, 0.36), WOOD, 0.04); k.xf = Transform3D(Basis(Vector3(0, 0, 1), PI / 2), Vector3(0.25, 0.26, 0)); k.cyl(Vector3.ZERO, 0.18, 0.18, 0.50, WOOD.lightened(0.08), 12); k.xf = Transform3D.IDENTITY
			for x in [-0.17, 0.17]: k.box(Vector3(x, 0, 0), Vector3(0.06, 0.28, 0.38), GOLD, 0.02)
			k.box(Vector3(0, 0.18, 0.18), Vector3(0.10, 0.12, 0.04), GOLD, 0.02)
		"teapot":
			k.tag = 3; var t := Color(0.95, 0.72, 0.22); k.ball(Vector3(0, 0.30, 0), Vector3(0.32, 0.27, 0.32), t, 8, 14); k.cyl(Vector3(0, 0.52, 0), 0.19, 0.10, 0.08, t.lightened(0.1), 12); k.ball(Vector3(0, 0.64, 0), Vector3.ONE * 0.055, t, 5, 8)
			k.tube(Vector3(0.26, 0.26, 0), Vector3(0.52, 0.52, 0), 0.08, 0.045, t); for j in 6: var a := j / 5.0 * PI; k.tube(Vector3(-0.28 - sin(a) * 0.2, 0.44 - cos(a) * -0.16, 0), Vector3(-0.28 - sin(a + 0.5) * 0.2, 0.44 - cos(a + 0.5) * -0.16, 0), 0.03, 0.03, t, 6)
		"shovel":
			k.tag = 3; k.tube(Vector3(0, 0.25, 0), Vector3(0.18, 1.05, 0), 0.04, 0.04, Color(0.8, 0.5, 0.25)); k.tube(Vector3(0.07, 1.08, 0), Vector3(0.30, 1.04, 0), 0.045, 0.045, Color(0.8, 0.5, 0.25)); k.ball(Vector3(-0.03, 0.14, 0), Vector3(0.17, 0.24, 0.05), Color(0.90, 0.95, 1.0), 6, 10)
		"trap":
			k.cyl(Vector3(0, 0, 0), 0.42, 0.40, 0.05, Color(0.30, 0.20, 0.14), 12); for j in 7: var a := j * TAU / 6; var r := 0.25 if j < 6 else 0.0; k.cyl(Vector3(cos(a) * r, 0.04, sin(a) * r), 0.06, 0.0, 0.34, Color(0.85, 0.88, 0.92), 6)
		"hen":
			k.ball(Vector3(0, 0.15, 0), Vector3(0.10, 0.10, 0.14), [Color(1, 0.98, 0.94), Color(0.80, 0.45, 0.22), Color(0.95, 0.80, 0.55)][i], 6, 9); k.ball(Vector3(0, 0.20, -0.13), Vector3(0.05, 0.10, 0.06), Color(0.9, 0.8, 0.7), 5, 7); k.ball(Vector3(0, 0.29, 0.11), Vector3(0.055, 0.065, 0.055), Color(1, 0.98, 0.94), 5, 8)
			k.ball(Vector3(0, 0.36, 0.11), Vector3(0.018, 0.04, 0.05), Color(0.92, 0.18, 0.15), 4, 6); k.cyl(Vector3(0, 0.275, 0.15), 0.022, 0.022, 0.02, Color(1, 0.65, 0.1), 5); k.ball(Vector3(0, 0.283, 0.18), Vector3(0.018, 0.014, 0.035), Color(1, 0.65, 0.1), 4, 6)
			for x in [-0.04, 0.04]: k.tube(Vector3(x, 0, 0), Vector3(x, 0.08, 0), 0.012, 0.012, Color(1, 0.65, 0.1), 4, false); k.ball(Vector3(x * 1.05, 0.30, 0.15), Vector3.ONE * 0.012, Color(0.1, 0.05, 0.05), 3, 5)
		"heart":
			k.tag = 3; var h := Color(1.0, 0.25, 0.40); for x in [-0.09, 0.09]: k.ball(Vector3(x, 0.06, 0), Vector3(0.12, 0.12, 0.07), h, 5, 8)
			k.xf = Transform3D(Basis(Vector3.RIGHT, PI).scaled(Vector3(1, 1, 0.42)), Vector3(0, 0.02, 0)); k.cyl(Vector3.ZERO, 0.185, 0.0, 0.24, h, 9)
		"coin":
			k.tag = 3; k.xf = Transform3D(Basis(Vector3.RIGHT, PI / 2), Vector3.ZERO); k.cyl(Vector3(0, -0.02, 0), 0.10, 0.10, 0.04, GOLD, 12)
		"king", "igiant":
			var big := what == "igiant"; var sk := Color(1.0, 0.78, 0.64); var bc := Color(0.98, 0.97, 0.95) if not big else Color(0.72, 0.32, 0.14)
			k.ball(Vector3(0, -0.52, 0), Vector3(0.56, 0.36, 0.34), Color(0.72, 0.16, 0.24) if not big else Color(0.60, 0.42, 0.24), 9, 16); if not big: k.ball(Vector3(0, -0.36, 0.05), Vector3(0.44, 0.13, 0.32), Color(1, 1, 1), 7, 14)
			k.ball(Vector3(0, 0, 0), Vector3(0.36, 0.36, 0.33), sk, 10, 16); k.ball(Vector3(0, -0.02, 0.34), Vector3(0.10, 0.09, 0.09), Color(0.96, 0.58, 0.48), 7, 10)
			for x in [-1, 1]: k.ball(Vector3(x * 0.13, 0.08, 0.29), Vector3(0.07, 0.08, 0.045), Color(1, 1, 1), 6, 10); k.ball(Vector3(x * 0.12, 0.07, 0.33), Vector3(0.032, 0.04, 0.02), Color(0.1, 0.07, 0.1), 5, 8); k.ball(Vector3(x * 0.14, 0.20, 0.29), Vector3(0.09, 0.03, 0.04), bc, 5, 8); k.ball(Vector3(x * 0.355, 0.0, 0), Vector3(0.05, 0.09, 0.06), sk.darkened(0.06), 5, 8); k.ball(Vector3(x * 0.13, -0.105, 0.33), Vector3(0.13, 0.05, 0.05), bc, 6, 9); k.ball(Vector3(x * 0.22, -0.06, 0.24), Vector3(0.07, 0.05, 0.04), Color(1.0, 0.55, 0.50), 5, 8)
			k.ball(Vector3(0, -0.25, 0.16), Vector3(0.28, 0.21, 0.20), bc, 8, 14); k.ball(Vector3(0, -0.16, 0.345), Vector3(0.07, 0.03, 0.03), Color(0.55, 0.15, 0.18), 5, 8)
			if big: k.ball(Vector3(0, 0.27, -0.03), Vector3(0.30, 0.13, 0.28), bc, 7, 12)
			else:
				k.cyl(Vector3(0, 0.24, 0), 0.30, 0.34, 0.15, GOLD, 18); for j in 8: var a := j * TAU / 8 + 0.2; k.cyl(Vector3(cos(a) * 0.30, 0.36, sin(a) * 0.30), 0.085, 0.0, 0.20, GOLD, 8); k.ball(Vector3(cos(a) * 0.31, 0.57, sin(a) * 0.31), Vector3.ONE * 0.04, Color(0.95, 0.25, 0.35), 5, 7)
		"puff": k.ball(Vector3.ZERO, Vector3.ONE * 0.13, Color(0.93, 0.92, 0.90), 5, 8)
		"icoin":
			k.xf = Transform3D(Basis(Vector3.RIGHT, PI / 2), Vector3.ZERO)
			for j in 3: k.cyl(Vector3(0.05 * j - 0.05, -0.1 + j * 0.07, 0.16 - j * 0.16), 0.36, 0.36, 0.09, GOLD.darkened(0.06 * (2 - j)), 24); k.cyl(Vector3(0.05 * j - 0.05, -0.01 + j * 0.07, 0.16 - j * 0.16), 0.27, 0.27, 0.02, GOLD.lightened(0.3), 24)
		"iegg": k.ball(Vector3(-0.12, 0, 0), Vector3(0.27, 0.35, 0.27), Color(1, 0.95, 0.86), 10, 16); k.ball(Vector3(0.22, -0.12, 0.12), Vector3(0.30, 0.16, 0.16), Color(0.90, 0.58, 0.25), 8, 14); for j in 3: k.ball(Vector3(0.08 + j * 0.13, 0.0, 0.17), Vector3(0.03, 0.04, 0.05), Color(1, 0.82, 0.5), 4, 7)
		"idrop": k.ball(Vector3(0, -0.1, 0), Vector3(0.28, 0.28, 0.28), Color(0.25, 0.65, 0.95), 10, 16); k.cyl(Vector3(0, 0.03, 0), 0.25, 0.0, 0.44, Color(0.25, 0.65, 0.95), 16)
		"iheart":
			for x in [-0.16, 0.16]: k.ball(Vector3(x, 0.1, 0), Vector3(0.22, 0.22, 0.14), Color(1.0, 0.30, 0.38), 8, 14)
			k.xf = Transform3D(Basis(Vector3.RIGHT, PI).scaled(Vector3(1, 1, 0.42)), Vector3(0, 0.04, 0)); k.cyl(Vector3.ZERO, 0.345, 0.0, 0.42, Color(1.0, 0.30, 0.38), 16)
		"ihammer": k.xf = Transform3D(Basis(Vector3(0, 0, 1), -0.6), Vector3(-0.05, -0.05, 0)); k.tube(Vector3(0, -0.38, 0), Vector3(0, 0.3, 0), 0.06, 0.06, WOOD, 10); k.box(Vector3(0, 0.16, 0), Vector3(0.52, 0.24, 0.24), IRON.lightened(0.2), 0.05)
		"isword": k.xf = Transform3D(Basis(Vector3(0, 0, 1), -0.7), Vector3(-0.08, -0.08, 0)); k.tube(Vector3(0, -0.36, 0), Vector3(0, -0.12, 0), 0.05, 0.05, BEAM, 9); k.box(Vector3(0, -0.12, 0), Vector3(0.36, 0.08, 0.1), GOLD, 0.03); k.box(Vector3(0, -0.05, 0), Vector3(0.13, 0.56, 0.05), Color(0.86, 0.90, 0.96), 0.02, 0.7)
		"iflame": k.tag = 3; k.ball(Vector3(0, -0.12, 0), Vector3(0.27, 0.26, 0.2), Color(1, 0.42, 0.08), 8, 14); k.cyl(Vector3(0, 0, 0), 0.24, 0.0, 0.46, Color(1, 0.42, 0.08), 14); k.ball(Vector3(0, -0.14, 0.12), Vector3(0.16, 0.18, 0.12), Color(1, 0.85, 0.25), 7, 12)
		"ieye": k.ball(Vector3.ZERO, Vector3(0.42, 0.26, 0.2), Color(1, 1, 1), 9, 16); k.ball(Vector3(0, 0, 0.13), Vector3(0.17, 0.17, 0.1), Color(0.35, 0.75, 0.5), 8, 14); k.ball(Vector3(0, 0, 0.21), Vector3(0.08, 0.09, 0.04), Color(0.08, 0.06, 0.1), 6, 10)
		"istar": k.tag = 3; for j in 5: k.xf = Transform3D(Basis(Vector3(0, 0, 1), j * TAU / 5), Vector3.ZERO); k.cyl(Vector3(0, 0.04, 0), 0.16, 0.0, 0.36, GOLD, 8)
		"crown": k.cyl(Vector3.ZERO, 0.17, 0.20, 0.10, GOLD, 14); for j in 7: var a := j * TAU / 7; k.cyl(Vector3(cos(a) * 0.17, 0.08, sin(a) * 0.17), 0.055, 0.0, 0.13, GOLD, 6); k.ball(Vector3(cos(a) * 0.185, 0.21, sin(a) * 0.185), Vector3.ONE * 0.028, Color(0.95, 0.2, 0.3), 4, 6)
		"dot": k.tag = 3; k.ball(Vector3.ZERO, Vector3.ONE * 0.1, Color(1, 1, 1), 5, 8)
	return k.mesh()
