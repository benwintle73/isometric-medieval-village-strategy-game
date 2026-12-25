class_name Models
## Every drawn thing. Origin is the centre of the footprint, at ground level.

const PLASTER := Color(0.93, 0.86, 0.70)
const BEAM := Color(0.42, 0.27, 0.17)
const WOOD := Color(0.63, 0.44, 0.27)
const PALE := Color(0.78, 0.62, 0.42)
const THATCH := Color(0.86, 0.68, 0.34)
const STONE := Color(0.66, 0.63, 0.58)
const DARK := Color(0.25, 0.18, 0.15)
const GLASS := Color(0.55, 0.62, 0.62)
const IRON := Color(0.36, 0.37, 0.42)
const BRASS := Color(0.84, 0.62, 0.22)
const MOSS := Color(0.47, 0.55, 0.28)

static func _house(k: Kit, w: float, d: float, hh: float, rh: float, thatch := THATCH, wall := PLASTER) -> void:
	k.box(Vector3(0, 0, 0), Vector3(w + 0.08, 0.2, d + 0.08), STONE)
	k.box(Vector3(0, 0.18, 0), Vector3(w, hh - 0.18, d), wall)
	for x in [-1, 1]:
		for z in [-1, 1]:
			k.beam(Vector3(x * w * 0.5, 0.1, z * d * 0.5), Vector3(x * w * 0.5, hh, z * d * 0.5), 0.12, BEAM)
	for z in [-1, 1]:
		k.beam(Vector3(-w * 0.5, hh - 0.03, z * d * 0.5), Vector3(w * 0.5, hh - 0.03, z * d * 0.5), 0.10, BEAM)
	for x in [-1, 1]:
		k.beam(Vector3(x * w * 0.5, hh - 0.03, -d * 0.5), Vector3(x * w * 0.5, hh - 0.03, d * 0.5), 0.10, BEAM)
	k.roof(Vector3(0, hh - 0.04, 0), w + 0.42, d + 0.46, rh, thatch, wall)

static func _window(k: Kit, p: Vector3, nx: bool, s := 0.3) -> void:
	var a := Vector3(0.05, s, s) if nx else Vector3(s, s, 0.05)
	k.box(p, a, GLASS, Vector2.ONE, 2.0)
	var o := Vector3(0.04, 0, 0) if nx else Vector3(0, 0, 0.04)
	var u := Vector3(0, 0, s * 0.5) if nx else Vector3(s * 0.5, 0, 0)
	k.beam(p + o - u, p + o - u + Vector3.UP * s, 0.05, BEAM)
	k.beam(p + o + u, p + o + u + Vector3.UP * s, 0.05, BEAM)
	k.beam(p + o - u * 1.2, p + o + u * 1.2, 0.06, BEAM)
	k.beam(p + o - u * 1.2 + Vector3.UP * s, p + o + u * 1.2 + Vector3.UP * s, 0.05, BEAM)
	k.beam(p + o + Vector3.UP * s * 0.5 - u, p + o + Vector3.UP * s * 0.5 + u, 0.03, BEAM)

static func _door(k: Kit, p: Vector3, w := 0.42, h := 0.68, col := WOOD) -> void:
	k.box(p, Vector3(w, h, 0.06), col)
	k.beam(p + Vector3(-w * 0.55, 0, 0.02), p + Vector3(-w * 0.55, h, 0.02), 0.08, BEAM)
	k.beam(p + Vector3(w * 0.55, 0, 0.02), p + Vector3(w * 0.55, h, 0.02), 0.08, BEAM)
	k.beam(p + Vector3(-w * 0.65, h, 0.02), p + Vector3(w * 0.65, h, 0.02), 0.09, BEAM)
	k.ball(p + Vector3(w * 0.28, h * 0.5, 0.05), Vector3.ONE * 0.035, BRASS, 3, 5)

static func _sack(k: Kit, p: Vector3, s := 1.0, col := Color(0.83, 0.70, 0.48)) -> void:
	k.ball(p + Vector3(0, 0.15 * s, 0), Vector3(0.15, 0.17, 0.13) * s, col, 4, 7)
	k.cyl(p + Vector3(0, 0.29 * s, 0), 0.05 * s, 0.09 * s, 0.07 * s, col.darkened(0.12), 6)

static func _barrel(k: Kit, p: Vector3, s := 1.0) -> void:
	k.cyl(p, 0.15 * s, 0.19 * s, 0.19 * s, WOOD, 9)
	k.cyl(p + Vector3(0, 0.19 * s, 0), 0.19 * s, 0.15 * s, 0.19 * s, WOOD.lightened(0.06), 9)
	k.cyl(p + Vector3(0, 0.10 * s, 0), 0.187 * s, 0.187 * s, 0.03 * s, IRON, 9)
	k.cyl(p + Vector3(0, 0.27 * s, 0), 0.187 * s, 0.187 * s, 0.03 * s, IRON, 9)

static func building(type: String, variant := 0) -> ArrayMesh:
	var k := Kit.new()
	k.seed_ = variant * 3.7 + 1.0
	match type:
		"barn":
			_house(k, 3.5, 2.4, 1.35, 1.35, Color(0.74, 0.50, 0.30), Color(0.72, 0.52, 0.34))
			for i in 9:
				k.beam(Vector3(-1.6 + i * 0.4, 0.2, 1.22), Vector3(-1.6 + i * 0.4, 1.3, 1.22), 0.035, BEAM)
			for i in 6:
				k.beam(Vector3(1.77, 0.2, -1.0 + i * 0.4), Vector3(1.77, 1.3, -1.0 + i * 0.4), 0.035, BEAM)
			for s in [-1, 1]:
				k.box(Vector3(s * 0.36, 0.03, 1.27), Vector3(0.68, 1.12, 0.07), WOOD.lightened(0.08))
				k.beam(Vector3(s * 0.08, 0.1, 1.33), Vector3(s * 0.64, 1.05, 1.33), 0.07, PLASTER)
				k.beam(Vector3(s * 0.64, 0.1, 1.33), Vector3(s * 0.08, 1.05, 1.33), 0.07, PLASTER)
			k.box(Vector3(1.80, 1.35, 0), Vector3(0.06, 0.45, 0.45), DARK)
			k.beam(Vector3(1.7, 2.1, 0), Vector3(2.25, 2.1, 0), 0.08, BEAM)
			k.beam(Vector3(2.18, 2.1, 0), Vector3(2.18, 1.7, 0), 0.025, PALE)
			_sack(k, Vector3(1.35, 0, 1.5)); _sack(k, Vector3(1.62, 0, 1.36), 0.9); _barrel(k, Vector3(-1.45, 0, 1.45), 1.1)
			_window(k, Vector3(1.76, 0.55, 0.55), true, 0.26)
		"cottage":
			var th: Color = [THATCH, Color(0.80, 0.60, 0.33), Color(0.72, 0.58, 0.40)][variant % 3]
			var wl: Color = [PLASTER, Color(0.92, 0.80, 0.66), Color(0.86, 0.86, 0.72)][variant % 3]
			_house(k, 1.6, 1.45, 0.92, 1.0, th, wl)
			_door(k, Vector3(-0.28, 0.02, 0.74), 0.38, 0.66, [Color(0.36, 0.50, 0.52), Color(0.62, 0.30, 0.22), Color(0.45, 0.48, 0.28)][variant % 3])
			_window(k, Vector3(0.40, 0.40, 0.73), false, 0.28)
			_window(k, Vector3(0.81, 0.40, 0.05), true, 0.30)
			k.beam(Vector3(0.81, 0.18, -0.7), Vector3(0.81, 0.9, -0.2), 0.07, BEAM)
			k.box(Vector3(-0.52, 1.25, -0.22), Vector3(0.30, 0.95, 0.30), STONE, Vector2(0.82, 0.82))
			k.box(Vector3(-0.52, 2.18, -0.22), Vector3(0.32, 0.07, 0.32), STONE.darkened(0.2))
			k.box(Vector3(0.40, 0.31, 0.80), Vector3(0.36, 0.08, 0.12), WOOD)
			for i in 3: k.ball(Vector3(0.28 + i * 0.12, 0.42, 0.81), Vector3.ONE * 0.05, [Color(0.85, 0.35, 0.28), Color(0.95, 0.78, 0.35), Color(0.75, 0.45, 0.62)][i], 3, 5)
		"market":
			for x in [-0.85, 0.85]:
				k.beam(Vector3(x, 0, 0.36), Vector3(x, 1.05, 0.36), 0.08, BEAM)
				k.beam(Vector3(x, 0, -0.34), Vector3(x, 1.4, -0.34), 0.08, BEAM)
			for i in 6:
				var c := Color(0.79, 0.29, 0.22) if i % 2 == 0 else Color(0.95, 0.89, 0.76)
				var x0 := -0.99 + i * 0.33
				k.quad(Vector3(x0, 0.98, 0.56), Vector3(x0 + 0.33, 0.98, 0.56), Vector3(x0 + 0.33, 1.46, -0.44), Vector3(x0, 1.46, -0.44), c)
				k.quad(Vector3(x0, 0.80 - 0.05 * (i % 2), 0.57), Vector3(x0 + 0.33, 0.80 - 0.05 * (i % 2), 0.57), Vector3(x0 + 0.33, 0.98, 0.56), Vector3(x0, 0.98, 0.56), c)
				k.quad(Vector3(x0 + 0.33, 0.96, 0.55), Vector3(x0, 0.96, 0.55), Vector3(x0, 1.44, -0.44), Vector3(x0 + 0.33, 1.44, -0.44), c.darkened(0.3))
			k.box(Vector3(0, 0, 0.12), Vector3(1.72, 0.46, 0.5), WOOD)
			k.box(Vector3(0, 0.46, 0.12), Vector3(1.86, 0.06, 0.62), PALE)
			_barrel(k, Vector3(-1.12, 0, 0.1), 1.25)
		"well":
			k.cyl(Vector3.ZERO, 0.40, 0.36, 0.40, STONE, 10)
			k.cyl(Vector3(0, 0.40, 0), 0.27, 0.27, 0.015, Color(0.20, 0.35, 0.42), 10)
			for x in [-0.34, 0.34]: k.beam(Vector3(x, 0.3, 0), Vector3(x, 1.05, 0), 0.08, BEAM)
			k.beam(Vector3(-0.42, 0.82, 0), Vector3(0.42, 0.82, 0), 0.09, WOOD)
			k.beam(Vector3(0.05, 0.82, 0), Vector3(0.05, 0.55, 0), 0.02, PALE)
			k.cyl(Vector3(0.05, 0.44, 0), 0.07, 0.09, 0.14, WOOD.darkened(0.1), 7)
			k.roof(Vector3(0, 1.0, 0), 1.05, 0.8, 0.36, THATCH, WOOD, 2, 0.03)
		"granary":
			for x in [-0.5, 0.5]:
				for z in [-0.45, 0.45]:
					k.cyl(Vector3(x, 0, z), 0.09, 0.07, 0.30, STONE, 6)
					k.cyl(Vector3(x, 0.28, z), 0.16, 0.14, 0.07, STONE, 7)
			k.box(Vector3(0, 0.35, 0), Vector3(1.4, 0.75, 1.25), WOOD)
			for i in 5: k.beam(Vector3(-0.56 + i * 0.28, 0.35, 0.64), Vector3(-0.56 + i * 0.28, 1.08, 0.64), 0.04, BEAM)
			k.roof(Vector3(0, 1.06, 0), 1.75, 1.7, 0.85, Color(0.80, 0.60, 0.33), WOOD)
			_door(k, Vector3(0, 0.38, 0.65), 0.36, 0.55)
			k.box(Vector3(0, 0, 0.86), Vector3(0.45, 0.17, 0.25), PALE)
		"bakery":
			_house(k, 2.4, 1.5, 0.95, 0.95, Color(0.72, 0.42, 0.28), Color(0.95, 0.84, 0.64))
			_door(k, Vector3(-0.72, 0.02, 0.77), 0.38, 0.68, Color(0.62, 0.30, 0.22))
			_window(k, Vector3(0.05, 0.42, 0.76), false, 0.28)
			k.ball(Vector3(0.86, 0.34, 0.72), Vector3(0.40, 0.46, 0.34), Color(0.82, 0.60, 0.46), 6, 9)
			k.ball(Vector3(0.86, 0.26, 1.0), Vector3(0.15, 0.14, 0.08), Color(1.0, 0.55, 0.2), 4, 7, 4.0)
			k.box(Vector3(0.86, 0.75, 0.42), Vector3(0.28, 1.55, 0.28), STONE, Vector2(0.8, 0.8))
			k.beam(Vector3(-0.1, 0.95, 0.86), Vector3(-0.1, 0.95, 1.12), 0.05, IRON)
			k.ball(Vector3(-0.1, 0.80, 1.08), Vector3(0.16, 0.09, 0.05), Color(0.85, 0.60, 0.28), 4, 8)
		"fishery":
			for x in [-0.7, 0, 0.7]:
				for z in [-0.6, 0.6]: k.beam(Vector3(x, -0.5, z), Vector3(x, 0.32, z), 0.10, BEAM)
			for i in 8: k.box(Vector3(-0.78 + i * 0.22, 0.12, 0), Vector3(0.20, 0.06, 1.55), PALE.darkened(0.04 * (i % 3)))
			k.beam(Vector3(-0.7, 0.1, -0.6), Vector3(-0.7, 1.05, -0.6), 0.07, BEAM)
			k.beam(Vector3(0.6, 0.1, -0.6), Vector3(0.6, 1.05, -0.6), 0.07, BEAM)
			k.beam(Vector3(-0.85, 1.0, -0.6), Vector3(0.75, 1.0, -0.6), 0.05, WOOD)
			for i in 5:
				k.ball(Vector3(-0.5 + i * 0.25, 0.80, -0.6), Vector3(0.045, 0.15, 0.03), Color(0.60, 0.70, 0.74), 4, 6)
				k.ball(Vector3(-0.5 + i * 0.25, 0.63, -0.6), Vector3(0.05, 0.05, 0.015), Color(0.50, 0.60, 0.66), 3, 5)
			_barrel(k, Vector3(0.62, 0.18, 0.45), 0.9)
		"watchpost":
			k.box(Vector3.ZERO, Vector3(1.5, 0.22, 1.5), STONE)
			for x in [-0.6, 0.6]:
				for z in [-0.6, 0.6]: k.beam(Vector3(x, 0.1, z), Vector3(x * 0.78, 2.05, z * 0.78), 0.13, BEAM)
			for i in 3:
				k.beam(Vector3(-0.58, 0.3 + i * 0.55, 0.56), Vector3(0.55, 0.8 + i * 0.45, 0.52), 0.06, WOOD)
				k.beam(Vector3(0.57, 0.3 + i * 0.55, 0.56), Vector3(0.52, 0.8 + i * 0.45, -0.52), 0.06, WOOD)
			k.box(Vector3(0, 1.55, 0), Vector3(1.4, 0.10, 1.4), PALE)
			for s in [-1, 1]:
				k.box(Vector3(s * 0.66, 1.65, 0), Vector3(0.07, 0.34, 1.4), WOOD)
				k.box(Vector3(0, 1.65, s * 0.66), Vector3(1.4, 0.34, 0.07), WOOD)
			for x in [-0.58, 0.58]:
				for z in [-0.58, 0.58]: k.beam(Vector3(x, 1.6, z), Vector3(x, 2.5, z), 0.08, BEAM)
			k.cyl(Vector3(0, 2.45, 0), 1.08, 0.03, 0.85, Color(0.62, 0.30, 0.24), 4)
			k.beam(Vector3(0, 3.2, 0), Vector3(0, 3.75, 0), 0.04, BEAM)
			k.quad(Vector3(0, 3.42, 0), Vector3(0.5, 3.52, 0), Vector3(0.5, 3.62, 0), Vector3(0, 3.72, 0), Color(0.88, 0.70, 0.28))
			for i in 6: k.beam(Vector3(-0.2, 0.2 + i * 0.24, 0.74 - i * 0.012), Vector3(0.2, 0.2 + i * 0.24, 0.74 - i * 0.012), 0.045, PALE)
			for x in [-0.2, 0.2]: k.beam(Vector3(x, 0.05, 0.78), Vector3(x, 1.65, 0.68), 0.05, PALE)
		"brazier":
			for i in 3:
				var a := TAU * i / 3.0 + 0.5
				k.beam(Vector3(cos(a) * 0.30, 0, sin(a) * 0.30), Vector3(cos(a) * 0.12, 0.62, sin(a) * 0.12), 0.06, IRON)
			k.cyl(Vector3(0, 0.52, 0), 0.14, 0.27, 0.22, IRON, 8)
			for i in 4: k.beam(Vector3(-0.15 + i * 0.09, 0.72, -0.1), Vector3(-0.1 + i * 0.07, 0.85, 0.12), 0.06, WOOD)
		"bridge":
			for z in [-0.82, 0.82]:
				for x in [-2.8, -1.0, 1.0, 2.8]: k.beam(Vector3(x, -0.7, z), Vector3(x, 0.55, z), 0.14, BEAM)
				k.beam(Vector3(-3.4, 0.44, z), Vector3(3.4, 0.44, z), 0.07, WOOD)
			for i in 23: k.box(Vector3(-3.3 + i * 0.3, 0.06 + 0.10 * sin(PI * i / 22.0), 0), Vector3(0.27, 0.07, 1.75), PALE.darkened(0.05 * (i % 3)))
		"bridge_broken":
			for z in [-0.82, 0.82]:
				for x in [-2.8, 2.8]: k.beam(Vector3(x, -0.7, z), Vector3(x + 0.05, 0.5, z), 0.14, BEAM)
				k.beam(Vector3(-0.8, -0.9, z), Vector3(-0.5, 0.1, z * 1.1), 0.14, BEAM)
				k.beam(Vector3(1.1, -0.9, z), Vector3(1.4, -0.05, z * 0.8), 0.14, BEAM)
			for i in [0, 1, 2, 3, 4, 19, 20, 21, 22]: k.box(Vector3(-3.3 + i * 0.3, 0.05, 0), Vector3(0.27, 0.07, 1.75), PALE.darkened(0.05 * (i % 3) + 0.1))
			k.beam(Vector3(-1.9, 0.02, 0.6), Vector3(-1.0, -0.35, 0.9), 0.12, PALE.darkened(0.2))
			k.beam(Vector3(0.2, -0.15, -0.3), Vector3(1.6, -0.02, 0.3), 0.12, PALE.darkened(0.2))
		"bell_frame":
			k.box(Vector3.ZERO, Vector3(1.7, 0.30, 1.7), STONE)
			k.box(Vector3(0, 0.28, 0), Vector3(1.4, 0.22, 1.4), STONE.lightened(0.05))
			for x in [-0.55, 0.55]:
				for z in [-0.5, 0.5]: k.beam(Vector3(x, 0.4, z), Vector3(x * 0.9, 2.3, z * 0.9), 0.14, BEAM)
			k.beam(Vector3(-0.6, 1.95, 0), Vector3(0.6, 1.95, 0), 0.13, WOOD)
			k.beam(Vector3(-0.52, 2.0, 0.46), Vector3(-0.52, 2.0, -0.46), 0.1, BEAM)
			k.beam(Vector3(0.52, 2.0, 0.46), Vector3(0.52, 2.0, -0.46), 0.1, BEAM)
			k.roof(Vector3(0, 2.25, 0), 1.6, 1.5, 0.8, Color(0.50, 0.52, 0.58), WOOD, 3, 0.03)
		"bell_ruin":
			k.box(Vector3.ZERO, Vector3(1.7, 0.30, 1.7), STONE)
			k.beam(Vector3(-0.55, 0.3, -0.5), Vector3(-0.6, 1.5, -0.5), 0.14, BEAM)
			k.beam(Vector3(0.55, 0.3, -0.5), Vector3(0.75, 0.9, -0.55), 0.14, BEAM)
			k.beam(Vector3(-0.7, 0.35, 0.6), Vector3(0.7, 0.42, 0.9), 0.13, BEAM)
			k.xf = Transform3D(Basis(Vector3(0, 0, 1), 1.25), Vector3(0.25, 0.55, 0.15))
			_bell(k)
			k.xf = Transform3D.IDENTITY
			k.ball(Vector3(-0.4, 0.33, 0.5), Vector3(0.22, 0.10, 0.2), MOSS, 4, 7, 1.0)
	return k.mesh()

static func _bell(k: Kit) -> void:
	k.cyl(Vector3(0, -0.62, 0), 0.38, 0.27, 0.14, BRASS, 10)
	k.cyl(Vector3(0, -0.48, 0), 0.27, 0.20, 0.32, BRASS.lightened(0.05), 10)
	k.cyl(Vector3(0, -0.16, 0), 0.20, 0.06, 0.12, BRASS, 10)
	k.ball(Vector3(0, -0.66, 0), Vector3.ONE * 0.08, IRON, 4, 6)

static func bell() -> ArrayMesh:
	var k := Kit.new()
	_bell(k)
	return k.mesh()

static func scaffold(w: float, d: float, h := 1.5) -> ArrayMesh:
	var k := Kit.new()
	var x := w * 0.5 - 0.05
	var z := d * 0.5 - 0.05
	for sx in [-1, 1]:
		for sz in [-1, 1]: k.beam(Vector3(sx * x, 0, sz * z), Vector3(sx * x, h, sz * z), 0.05, PALE)
	for y in [0.55, 1.15]:
		if y < h:
			k.beam(Vector3(-x, y, z), Vector3(x, y, z), 0.045, PALE)
			k.beam(Vector3(x, y, -z), Vector3(x, y, z), 0.045, PALE)
	k.beam(Vector3(-x, 0.1, z), Vector3(x, minf(h, 1.4), z), 0.04, PALE)
	return k.mesh()

static func timber_pile(n: int) -> ArrayMesh:
	var k := Kit.new()
	k.wobble = 0.012
	for i in mini(n, 12):
		var row := 0 if i < 5 else (1 if i < 9 else 2)
		var col := i if i < 5 else (i - 5 if i < 9 else i - 9)
		k.xf = Transform3D(Basis(Vector3(0, 0, 1), PI * 0.5), Vector3(0.36, 0.07 + row * 0.12, -0.28 + col * 0.14 + row * 0.07))
		k.cyl(Vector3.ZERO, 0.068, 0.062, 0.72, WOOD.darkened(0.06 * (i % 3)), 6)
	k.xf = Transform3D.IDENTITY
	return k.mesh()

static func tree(i: int) -> ArrayMesh:
	var k := Kit.new()
	k.seed_ = i * 5.1 + 2.0
	k.wobble = 0.035
	var g := Color(0.5, 0.5, 0.5)
	match i % 4:
		0:
			k.cyl(Vector3.ZERO, 0.13, 0.08, 0.8, BEAM.lightened(0.1), 6)
			k.ball(Vector3(0, 1.25, 0), Vector3(0.62, 0.62, 0.60), g, 5, 8, 1.0)
			k.ball(Vector3(0.34, 0.98, 0.18), Vector3(0.38, 0.36, 0.38), g.lightened(0.15), 4, 7, 1.0)
			k.ball(Vector3(-0.30, 1.02, 0.22), Vector3(0.36, 0.34, 0.34), g.darkened(0.1), 4, 7, 1.0)
		1:
			k.cyl(Vector3.ZERO, 0.11, 0.07, 0.5, BEAM, 6)
			for j in 4: k.cyl(Vector3(0, 0.38 + j * 0.42, 0), 0.62 - j * 0.13, 0.10 - j * 0.02, 0.62, Color(0.30, 0.44, 0.33).lightened(0.05 * j), 8)
		2:
			k.cyl(Vector3.ZERO, 0.09, 0.05, 1.3, Color(0.86, 0.83, 0.76), 6)
			k.ball(Vector3(0, 1.5, 0), Vector3(0.38, 0.72, 0.38), g.lightened(0.22), 6, 7, 1.0)
			k.ball(Vector3(0.18, 1.15, 0.1), Vector3(0.28, 0.36, 0.28), g.lightened(0.1), 4, 6, 1.0)
		3:
			k.cyl(Vector3.ZERO, 0.17, 0.11, 0.7, BEAM.lightened(0.05), 7)
			k.beam(Vector3(0, 0.55, 0), Vector3(0.42, 1.0, 0.1), 0.08, BEAM)
			k.ball(Vector3(-0.12, 1.15, 0), Vector3(0.72, 0.50, 0.62), g.darkened(0.08), 5, 8, 1.0)
			k.ball(Vector3(0.46, 1.18, 0.12), Vector3(0.40, 0.34, 0.38), g.lightened(0.08), 4, 7, 1.0)
	return k.mesh()

static func tree_bare(i: int) -> ArrayMesh:
	var k := Kit.new()
	k.seed_ = i * 5.1 + 2.0
	var c: Color = Color(0.86, 0.83, 0.76) if i == 2 else BEAM.lightened(0.10)
	var h := 0.75 if i != 2 else 1.1
	k.cyl(Vector3.ZERO, 0.14 if i != 2 else 0.09, 0.07, h, c, 6)
	for j in 6:
		var a := j * 1.05 + i
		var b := Vector3(0, h - 0.10 + 0.03 * j, 0)
		var e := b + Vector3(cos(a) * 0.42, 0.50 + 0.10 * (j % 3), sin(a) * 0.42)
		k.beam(b, e, 0.055, c)
		var m := b.lerp(e, 0.6)
		k.beam(m, m + Vector3(cos(a + 0.9) * 0.24, 0.26, sin(a + 0.9) * 0.24), 0.034, c)
		k.beam(m, m + Vector3(cos(a - 0.9) * 0.20, 0.32, sin(a - 0.9) * 0.20), 0.034, c)
	k.beam(Vector3(0, h - 0.05, 0), Vector3(0.06, h + 0.85, 0.03), 0.055, c)
	return k.mesh()

static func stub() -> ArrayMesh:
	var k := Kit.new()
	k.wobble = 0.004
	for j in 3:
		var a := j * 2.1
		k.beam(Vector3(cos(a) * 0.04, 0, sin(a) * 0.04), Vector3(cos(a) * 0.065, 0.11 + 0.02 * j, sin(a) * 0.065), 0.024, Color.WHITE)
	return k.mesh()

static func stump() -> ArrayMesh:
	var k := Kit.new()
	k.cyl(Vector3.ZERO, 0.17, 0.13, 0.20, BEAM.lightened(0.12), 7)
	k.cyl(Vector3(0, 0.195, 0), 0.12, 0.12, 0.012, PALE, 7)
	return k.mesh()

static func bush(berries: bool) -> ArrayMesh:
	var k := Kit.new()
	var g := Color(0.42, 0.46, 0.40)
	k.ball(Vector3(0, 0.22, 0), Vector3(0.38, 0.30, 0.36), g, 4, 8, 1.0)
	k.ball(Vector3(0.24, 0.18, 0.14), Vector3(0.24, 0.22, 0.24), g.lightened(0.1), 4, 7, 1.0)
	if berries:
		for i in 11:
			var a := i * 2.4
			var y := 0.18 + 0.03 * i
			var r := sqrt(maxf(0.0, 1.0 - pow((y - 0.22) / 0.32, 2.0))) * 0.37
			k.ball(Vector3(cos(a) * r, y, sin(a) * r), Vector3.ONE * 0.050, Color(0.80, 0.16, 0.24), 3, 5)
	return k.mesh()

static func reeds() -> ArrayMesh:
	var k := Kit.new()
	for i in 7:
		var a := i * 2.1
		var p := Vector3(cos(a) * 0.05 * i, 0, sin(a) * 0.05 * i)
		var h := 0.55 + 0.09 * (i % 4)
		k.beam(p, p + Vector3(cos(a) * 0.08, h, sin(a) * 0.08), 0.022, Color(0.50, 0.54, 0.30), 3.0)
		if i % 2 == 0: k.ball(p + Vector3(cos(a) * 0.08, h, sin(a) * 0.08), Vector3(0.032, 0.10, 0.032), Color(0.46, 0.28, 0.16), 3, 5, 3.0)
	return k.mesh()

static func flower(i: int) -> ArrayMesh:
	var k := Kit.new()
	k.wobble = 0.006
	var c: Color = [Color(0.95, 0.90, 0.55), Color(0.86, 0.50, 0.55), Color(0.96, 0.95, 0.92), Color(0.62, 0.58, 0.82)][i % 4]
	for j in 3:
		var a := j * 2.2 + i
		var p := Vector3(cos(a) * 0.12, 0, sin(a) * 0.12)
		k.beam(p, p + Vector3(0, 0.12 + 0.03 * j, 0), 0.012, Color(0.45, 0.55, 0.28))
		k.ball(p + Vector3(0, 0.14 + 0.03 * j, 0), Vector3(0.045, 0.03, 0.045), c, 3, 5)
	return k.mesh()

static func rock(i: int) -> ArrayMesh:
	var k := Kit.new()
	k.seed_ = i * 2.0
	k.wobble = 0.05
	k.ball(Vector3(0, 0.08, 0), Vector3(0.24, 0.17, 0.19), STONE, 4, 6)
	k.ball(Vector3(0.2, 0.04, 0.12), Vector3(0.12, 0.09, 0.11), STONE.darkened(0.06), 3, 6)
	return k.mesh()

static func soil() -> ArrayMesh:
	var k := Kit.new()
	k.wobble = 0.018
	var c := Color(0.50, 0.36, 0.24)
	k.box(Vector3(0, -0.04, 0), Vector3(0.99, 0.07, 0.99), c.darkened(0.12))
	for i in 4:
		var z := -0.375 + i * 0.25
		k.quad(Vector3(-0.49, 0.03, z + 0.115), Vector3(0.49, 0.03, z + 0.115), Vector3(0.49, 0.10, z), Vector3(-0.49, 0.10, z), c)
		k.quad(Vector3(0.49, 0.03, z - 0.115), Vector3(-0.49, 0.03, z - 0.115), Vector3(-0.49, 0.10, z), Vector3(0.49, 0.10, z), c.darkened(0.1))
	return k.mesh()

static func stalk() -> ArrayMesh:
	# white, so each plot can tint it
	var k := Kit.new()
	k.wobble = 0.006
	for j in 3:
		var a := j * 2.1
		var b := Vector3(cos(a) * 0.03, 0, sin(a) * 0.03)
		var t := Vector3(cos(a) * 0.09, 0.50 + 0.04 * j, sin(a) * 0.09)
		k.beam(b, t, 0.018, Color(0.82, 0.86, 0.72), 3.0)
		k.ball(t, Vector3(0.030, 0.10, 0.030), Color(1.0, 0.97, 0.90), 4, 5, 3.0)
	return k.mesh()

static func sheaf() -> ArrayMesh:
	var k := Kit.new()
	var g := Color(0.92, 0.72, 0.30)
	k.cyl(Vector3.ZERO, 0.17, 0.075, 0.24, g.darkened(0.1), 8)
	k.cyl(Vector3(0, 0.22, 0), 0.08, 0.08, 0.05, Color(0.62, 0.34, 0.20), 8)
	k.cyl(Vector3(0, 0.26, 0), 0.075, 0.23, 0.26, g, 8)
	for i in 7:
		var a := i * 0.9
		k.ball(Vector3(cos(a) * 0.17, 0.54, sin(a) * 0.17), Vector3(0.05, 0.08, 0.05), g.lightened(0.15), 3, 5)
	return k.mesh()

static func grave() -> ArrayMesh:
	var k := Kit.new()
	k.box(Vector3(0, 0, 0), Vector3(0.36, 0.46, 0.10), STONE.lightened(0.08), Vector2(0.8, 1.0))
	k.ball(Vector3(0, 0.44, 0), Vector3(0.16, 0.10, 0.05), STONE.lightened(0.08), 4, 8)
	k.ball(Vector3(0, 0.02, 0.34), Vector3(0.24, 0.09, 0.34), Color(0.50, 0.38, 0.26), 4, 8)
	k.ball(Vector3(0.08, 0.12, 0.25), Vector3.ONE * 0.045, Color(0.95, 0.90, 0.80), 3, 5)
	return k.mesh()

static func goods(kind: String) -> ArrayMesh:
	var k := Kit.new()
	k.wobble = 0.010
	match kind:
		"grain":
			_sheaf_small(k, Vector3(-0.10, 0, 0)); _sheaf_small(k, Vector3(0.10, 0, 0.02))
		"timber":
			for i in 3: k.beam(Vector3(-0.46, 0.05 + 0.10 * (i / 2), -0.06 + 0.11 * (i % 2)), Vector3(0.46, 0.05 + 0.10 * (i / 2), -0.06 + 0.11 * (i % 2)), 0.09, WOOD.lightened(0.05 * i))
		"water":
			k.cyl(Vector3.ZERO, 0.10, 0.14, 0.20, WOOD, 8)
			k.cyl(Vector3(0, 0.185, 0), 0.115, 0.115, 0.02, Color(0.45, 0.68, 0.76), 8)
		"fish":
			for i in 3: k.ball(Vector3(-0.1 + i * 0.1, 0.10, 0), Vector3(0.045, 0.16, 0.035), Color(0.58, 0.70, 0.76), 4, 6)
		"bread":
			k.cyl(Vector3.ZERO, 0.15, 0.19, 0.11, PALE, 8)
			for i in 3: k.ball(Vector3(-0.08 + i * 0.08, 0.14, 0.03 * (i % 2)), Vector3(0.09, 0.06, 0.07), Color(0.85, 0.58, 0.28), 4, 7)
		_:
			k.cyl(Vector3.ZERO, 0.13, 0.17, 0.12, PALE, 8)
			for i in 5: k.ball(Vector3(cos(i * 1.3) * 0.08, 0.14, sin(i * 1.3) * 0.08), Vector3.ONE * 0.06, Color(0.78, 0.20, 0.26) if i % 2 else Color(0.62, 0.62, 0.30), 3, 5)
	return k.mesh()

static func _sheaf_small(k: Kit, p: Vector3) -> void:
	var g := Color(0.94, 0.74, 0.30)
	k.cyl(p, 0.10, 0.05, 0.17, g.darkened(0.1), 7)
	k.cyl(p + Vector3(0, 0.16, 0), 0.05, 0.14, 0.24, g, 7)

static func tool_(kind: String) -> ArrayMesh:
	# held at the origin, pointing up
	var k := Kit.new()
	k.wobble = 0.006
	match kind:
		"scythe":
			k.beam(Vector3(0, -0.35, 0), Vector3(0, 0.45, 0), 0.035, WOOD)
			k.quad(Vector3(0, 0.45, 0), Vector3(0, 0.40, 0.08), Vector3(0, 0.30, 0.40), Vector3(0, 0.47, 0.20), Color(0.82, 0.85, 0.88))
			k.quad(Vector3(0.01, 0.47, 0.20), Vector3(0.01, 0.30, 0.40), Vector3(0.01, 0.40, 0.08), Vector3(0.01, 0.45, 0), Color(0.82, 0.85, 0.88))
		"hoe":
			k.beam(Vector3(0, -0.35, 0), Vector3(0, 0.48, 0), 0.035, WOOD)
			k.box(Vector3(0, 0.42, 0.07), Vector3(0.16, 0.05, 0.14), IRON)
		"axe":
			k.beam(Vector3(0, -0.18, 0), Vector3(0, 0.38, 0), 0.04, WOOD)
			k.box(Vector3(0, 0.26, 0.08), Vector3(0.04, 0.15, 0.16), Color(0.72, 0.75, 0.78), Vector2(1, 1.3))
		"hammer":
			k.beam(Vector3(0, -0.12, 0), Vector3(0, 0.28, 0), 0.04, WOOD)
			k.box(Vector3(0, 0.24, 0), Vector3(0.10, 0.10, 0.22), IRON)
		"spear":
			k.beam(Vector3(0, -0.55, 0), Vector3(0, 0.72, 0), 0.035, WOOD)
			k.cyl(Vector3(0, 0.70, 0), 0.055, 0.0, 0.20, Color(0.80, 0.83, 0.86), 5)
			k.cyl(Vector3(0, 0.62, 0), 0.06, 0.045, 0.07, Color(0.75, 0.25, 0.20), 6)
		"rod":
			k.beam(Vector3(0, -0.15, 0), Vector3(0, 0.95, 0.12), 0.025, WOOD)
			k.beam(Vector3(0, 0.95, 0.12), Vector3(0, -0.35, 1.0), 0.008, Color(0.9, 0.9, 0.85))
		"fork":
			k.beam(Vector3(0, -0.4, 0), Vector3(0, 0.5, 0), 0.035, WOOD)
			for i in 3: k.beam(Vector3(-0.07 + i * 0.07, 0.48, 0), Vector3(-0.09 + i * 0.09, 0.72, 0), 0.022, IRON)
		"peel":
			k.beam(Vector3(0, -0.3, 0), Vector3(0, 0.55, 0), 0.03, WOOD)
			k.box(Vector3(0, 0.55, 0), Vector3(0.20, 0.24, 0.03), PALE)
		"stick":
			k.beam(Vector3(0, -0.50, 0), Vector3(0, 0.10, 0), 0.035, WOOD)
	return k.mesh()
