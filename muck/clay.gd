class_name Clay
extends RefCounted
## Soft, rounded shapes. Every model in the game is made of these.
const SH := preload("res://shaders/clay.gdshader")
static var mat: ShaderMaterial
var v := PackedVector3Array()
var n := PackedVector3Array()
var c := PackedColorArray()
var u := PackedVector2Array()
var xf := Transform3D.IDENTITY
var tag := 0.0

static func material() -> ShaderMaterial:
	if mat == null: mat = ShaderMaterial.new(); mat.shader = SH
	return mat
func p(a: Vector3, na: Vector3, col: Color) -> void:
	v.append(xf * a); n.append((xf.basis * na).normalized()); c.append(col); u.append(Vector2(0, tag))
func tri(a: Vector3, b: Vector3, d: Vector3, na: Vector3, nb: Vector3, nd: Vector3, col: Color) -> void:
	var f := (d - a).cross(b - a)
	if f.length_squared() < 1e-12: return
	if f.dot(na + nb + nd) < 0: p(a, na, col); p(d, nd, col); p(b, nb, col)
	else: p(a, na, col); p(b, nb, col); p(d, nd, col)
func quad(a: Vector3, b: Vector3, d: Vector3, e: Vector3, na: Vector3, nb: Vector3, nd: Vector3, ne: Vector3, col: Color) -> void:
	tri(a, b, d, na, nb, nd, col); tri(a, d, e, na, nd, ne, col)
func face(a: Vector3, b: Vector3, d: Vector3, e: Vector3, col: Color, up := Vector3.ZERO) -> void:
	var f := (d - a).cross(b - a).normalized()
	if up != Vector3.ZERO and f.dot(up) < 0: f = -f
	quad(a, b, d, e, f, f, f, f, col)

func ball(at: Vector3, r: Vector3, col: Color, ri := 7, sg := 12) -> void:
	for i in ri:
		var a0 := PI * i / ri; var a1 := PI * (i + 1) / ri
		for j in sg:
			var b0 := TAU * j / sg; var b1 := TAU * (j + 1) / sg
			var q := [Vector3(sin(a0) * cos(b0), cos(a0), sin(a0) * sin(b0)), Vector3(sin(a0) * cos(b1), cos(a0), sin(a0) * sin(b1)), Vector3(sin(a1) * cos(b1), cos(a1), sin(a1) * sin(b1)), Vector3(sin(a1) * cos(b0), cos(a1), sin(a1) * sin(b0))]
			quad(at + q[0] * r, at + q[1] * r, at + q[2] * r, at + q[3] * r, q[0] / r, q[1] / r, q[2] / r, q[3] / r, col)

## Upright cone, cylinder or anything between.
func cyl(at: Vector3, r0: float, r1: float, h: float, col: Color, sg := 12) -> void:
	var sl := (r0 - r1) / maxf(h, 0.001)
	for j in sg:
		var b0 := TAU * j / sg; var b1 := TAU * (j + 1) / sg
		var d0 := Vector3(cos(b0), 0, sin(b0)); var d1 := Vector3(cos(b1), 0, sin(b1))
		var n0 := (d0 + Vector3.UP * sl).normalized(); var n1 := (d1 + Vector3.UP * sl).normalized()
		var t := at + Vector3.UP * h
		quad(at + d0 * r0, at + d1 * r0, t + d1 * r1, t + d0 * r1, n0, n1, n1, n0, col)
		if r1 > 0.01: tri(t, t + d0 * r1, t + d1 * r1, Vector3.UP, Vector3.UP, Vector3.UP, col.lightened(0.04))
		if at.y > 0.05: tri(at, at + d0 * r0, at + d1 * r0, Vector3.DOWN, Vector3.DOWN, Vector3.DOWN, col)

## A limb: round tube with round ends.
func tube(a: Vector3, b: Vector3, r0: float, r1: float, col: Color, sg := 8, ends := true) -> void:
	var keep := xf
	var y := b - a; var l := y.length(); y /= l
	var s := Vector3.RIGHT if absf(y.x) < 0.9 else Vector3.FORWARD
	var z := s.cross(y).normalized(); var x := y.cross(z)
	xf = xf * Transform3D(Basis(x, y, z), a)
	cyl(Vector3.ZERO, r0, r1, l, col, sg)
	if ends: ball(Vector3.ZERO, Vector3.ONE * r0, col, 4, sg); ball(Vector3(0, l, 0), Vector3.ONE * r1, col, 4, sg)
	xf = keep

## Box with rounded edges, standing on at.y.
func box(at: Vector3, s: Vector3, col: Color, bev := 0.04, taper := 1.0) -> void:
	bev = minf(bev, minf(s.x, minf(s.y, s.z)) * 0.45)
	var m := at + Vector3(0, s.y * 0.5, 0)
	var i := s * 0.5 - Vector3.ONE * bev
	var pt := func(sg: Vector3, ax: int) -> Vector3:
		var q := i * sg; q[ax] += bev * sg[ax]
		var k: float = lerpf(1.0, taper, (q.y / s.y) + 0.5)
		return m + Vector3(q.x * k, q.y, q.z * k)
	var ax_ := [Vector3.RIGHT, Vector3.UP, Vector3.BACK]
	for a in 3:
		var b := (a + 1) % 3; var d := (a + 2) % 3
		for sa in [-1.0, 1.0]:
			var g := func(x: float, y: float) -> Vector3: var w := Vector3.ZERO; w[a] = sa; w[b] = x; w[d] = y; return w
			var f: Vector3 = ax_[a] * sa
			quad(pt.call(g.call(-1, -1), a), pt.call(g.call(1, -1), a), pt.call(g.call(1, 1), a), pt.call(g.call(-1, 1), a), f, f, f, f, col)
			for sb in [-1.0, 1.0]:      # the rounding between faces a and b
				var e: Vector3 = ax_[b] * sb
				quad(pt.call(g.call(sb, -1), a), pt.call(g.call(sb, 1), a), pt.call(g.call(sb, 1), b), pt.call(g.call(sb, -1), b), f, f, e, e, col)
	for x in [-1.0, 1.0]: for y in [-1.0, 1.0]: for z in [-1.0, 1.0]:
		var w := Vector3(x, y, z)
		tri(pt.call(w, 0), pt.call(w, 1), pt.call(w, 2), Vector3(x, 0, 0), Vector3(0, y, 0), Vector3(0, 0, z), col)

## A fat curved roof, ridge along x. `sag` pulls the slopes in, thatch style.
func roof(at: Vector3, w: float, d: float, h: float, col: Color, th := 0.16, rows := 5, sag := 0.10) -> void:
	var o: Array = []
	for i in rows + 1:
		var f := float(i) / rows
		o.append(Vector2(-d * 0.5 * (1.0 - f) , h * f - sin(f * PI) * sag * h))
	for side in [-1.0, 1.0]:
		for i in rows:
			var a: Vector2 = o[i]; var b: Vector2 = o[i + 1]
			var shade := col.lightened(0.07) if i % 2 else col.darkened(0.05)
			var t := (b - a).normalized(); var nn := Vector3(0, t.x, -t.y * 1.0) if side < 0 else Vector3(0, t.x, t.y)
			nn = Vector3(0, absf(t.x), side * absf(t.y)).normalized()
			var lip := nn * 0.035
			var L := w * 0.5 - 0.02 * i
			var y0 := at + Vector3(0, a.y + th, a.x * -side); var y1 := at + Vector3(0, b.y + th, b.x * -side)
			quad(y0 + lip + Vector3(-L, 0, 0), y0 + lip + Vector3(L, 0, 0), y1 + Vector3(L, 0, 0), y1 + Vector3(-L, 0, 0), nn, nn, (nn + Vector3.UP * 0.15).normalized(), (nn + Vector3.UP * 0.15).normalized(), shade)
			for sx in [-1.0, 1.0]:      # the cut ends
				var X := Vector3(sx * L, 0, 0); var fn := Vector3(sx, 0, 0)
				quad(y0 + lip + X, y1 + X, y1 + X - Vector3(0, th, 0), y0 + X - Vector3(0, th, 0), fn, fn, fn, fn, shade.darkened(0.18))
			face(y0 + lip + Vector3(-L, 0, 0), y0 + lip + Vector3(L, 0, 0), y0 + Vector3(L, -th, 0), y0 + Vector3(-L, -th, 0), shade.darkened(0.15), Vector3(0, 0, side))
			face(y0 + Vector3(-L, -th, 0), y0 + Vector3(L, -th, 0), y1 + Vector3(L, -th, 0), y1 + Vector3(-L, -th, 0), shade.darkened(0.5), -nn)
	tube(at + Vector3(-w * 0.5 - 0.02, h + th * 0.75, 0), at + Vector3(w * 0.5 + 0.02, h + th * 0.75, 0), 0.085, 0.085, col.darkened(0.12), 7)

func gable(at: Vector3, w: float, d: float, h: float, col: Color) -> void:
	for sx in [-1.0, 1.0]:
		var x := at + Vector3(sx * w * 0.5, 0, 0); var f := Vector3(sx, 0, 0)
		tri(x + Vector3(0, 0, -d * 0.5), x + Vector3(0, h, 0), x + Vector3(0, 0, d * 0.5), f, f, f, col)

func mesh() -> ArrayMesh:
	var a := []; a.resize(Mesh.ARRAY_MAX)
	a[Mesh.ARRAY_VERTEX] = v; a[Mesh.ARRAY_NORMAL] = n; a[Mesh.ARRAY_COLOR] = c; a[Mesh.ARRAY_TEX_UV2] = u
	var m := ArrayMesh.new()
	m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a)
	m.surface_set_material(0, material())
	return m
