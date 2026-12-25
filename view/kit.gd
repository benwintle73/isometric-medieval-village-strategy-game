class_name Kit
extends RefCounted
## A tiny wobbly-geometry kit. Everything in the world is drawn with this: no imported models.

const PAINT := preload("res://view/shaders/paint.gdshader")
const INK := preload("res://view/shaders/ink.gdshader")

var v := PackedVector3Array()
var n := PackedVector3Array()
var c := PackedColorArray()
var tags := PackedFloat32Array()
var xf := Transform3D.IDENTITY
var wobble := 0.022
var seed_ := 1.0
var tint_var := 0.05
static var _mat: ShaderMaterial

static func material(fresh := false, ink_w := 0.022) -> ShaderMaterial:
	if not fresh and _mat:
		return _mat
	var m := ShaderMaterial.new()
	m.shader = PAINT
	var i := ShaderMaterial.new()
	i.shader = INK
	i.set_shader_parameter("width", ink_w)
	m.next_pass = i
	if not fresh:
		_mat = m
	return m

func _h(p: Vector3) -> Vector3:
	var a := sin(p.x * 127.1 + p.y * 311.7 + p.z * 74.7 + seed_) * 43758.5
	var b := sin(p.x * 269.5 + p.y * 183.3 + p.z * 246.1 + seed_) * 43758.5
	var d := sin(p.x * 113.5 + p.y * 271.9 + p.z * 124.6 + seed_) * 43758.5
	return Vector3(a - floorf(a) - 0.5, b - floorf(b) - 0.5, d - floorf(d) - 0.5) * 2.0

func tri(a: Vector3, b: Vector3, d: Vector3, col: Color, tag := 0.0) -> void:
	a = xf * a; b = xf * b; d = xf * d
	a += _h(a.snapped(Vector3.ONE * 0.01)) * wobble
	b += _h(b.snapped(Vector3.ONE * 0.01)) * wobble
	d += _h(d.snapped(Vector3.ONE * 0.01)) * wobble
	var nn := (d - a).cross(b - a)
	if nn.length_squared() < 1e-10:
		return
	nn = nn.normalized()
	for p in [a, b, d]:
		v.append(p); n.append(nn); c.append(col); tags.append(tag)

func quad(a: Vector3, b: Vector3, d: Vector3, e: Vector3, col: Color, tag := 0.0) -> void:
	var k := _h(a + b + d).x * tint_var
	col = Color(col.r * (1.0 + k), col.g * (1.0 + k), col.b * (1.0 + k))
	tri(a, b, d, col, tag)
	tri(a, d, e, col, tag)

## Box centred on x/z, standing on `at.y`. `top` scales the upper face.
func box(at: Vector3, s: Vector3, col: Color, top := Vector2.ONE, tag := 0.0) -> void:
	var x := s.x * 0.5
	var z := s.z * 0.5
	var b := [at + Vector3(-x, 0, -z), at + Vector3(x, 0, -z), at + Vector3(x, 0, z), at + Vector3(-x, 0, z)]
	var u := [at + Vector3(-x * top.x, s.y, -z * top.y), at + Vector3(x * top.x, s.y, -z * top.y), at + Vector3(x * top.x, s.y, z * top.y), at + Vector3(-x * top.x, s.y, z * top.y)]
	for i in 4:
		var j := (i + 1) % 4
		quad(b[i], b[j], u[j], u[i], col, tag)
	quad(u[0], u[1], u[2], u[3], col, tag)
	quad(b[3], b[2], b[1], b[0], col, tag)

## Beam between two points.
func beam(a: Vector3, b: Vector3, w: float, col: Color, tag := 0.0) -> void:
	var keep := xf
	var y := (b - a)
	var l := y.length()
	y /= l
	var side := Vector3.RIGHT if absf(y.dot(Vector3.RIGHT)) < 0.9 else Vector3.FORWARD
	var z := side.cross(y).normalized()
	var x := y.cross(z).normalized()
	xf = xf * Transform3D(Basis(x, y, z), a)
	box(Vector3.ZERO, Vector3(w, l, w), col, Vector2.ONE, tag)
	xf = keep

func cyl(at: Vector3, r0: float, r1: float, h: float, col: Color, sides := 8, tag := 0.0) -> void:
	for i in sides:
		var a0 := TAU * i / sides
		var a1 := TAU * (i + 1) / sides
		var p0 := Vector3(cos(a0), 0, sin(a0))
		var p1 := Vector3(cos(a1), 0, sin(a1))
		quad(at + p0 * r0, at + p1 * r0, at + p1 * r1 + Vector3.UP * h, at + p0 * r1 + Vector3.UP * h, col, tag)
		if r1 > 0.005:
			tri(at + Vector3.UP * h, at + p0 * r1 + Vector3.UP * h, at + p1 * r1 + Vector3.UP * h, col, tag)
		tri(at, at + p1 * r0, at + p0 * r0, col, tag)

func ball(at: Vector3, r: Vector3, col: Color, rings := 5, segs := 8, tag := 0.0) -> void:
	for i in rings:
		var t0 := PI * i / rings - PI * 0.5
		var t1 := PI * (i + 1) / rings - PI * 0.5
		for j in segs:
			var a0 := TAU * j / segs
			var a1 := TAU * (j + 1) / segs
			quad(at + r * Vector3(cos(t0) * cos(a0), sin(t0), cos(t0) * sin(a0)), at + r * Vector3(cos(t0) * cos(a1), sin(t0), cos(t0) * sin(a1)),
				at + r * Vector3(cos(t1) * cos(a1), sin(t1), cos(t1) * sin(a1)), at + r * Vector3(cos(t1) * cos(a0), sin(t1), cos(t1) * sin(a0)), col, tag)

## Gable roof, ridge along x, with a slightly sagging ridge and shaggy layers.
func roof(at: Vector3, w: float, d: float, h: float, col: Color, gable: Color, layers := 3, sag := 0.07) -> void:
	var segs := 4
	var x := w * 0.5
	var z := d * 0.5
	for side in [-1.0, 1.0]:
		for l in layers:
			var t0 := float(l) / layers
			var t1 := float(l + 1) / layers
			var lift := 0.055
			for i in segs:
				var xa := lerpf(-x, x, float(i) / segs)
				var xb := lerpf(-x, x, float(i + 1) / segs)
				var sa := -sag * sin(PI * i / segs)
				var sb := -sag * sin(PI * (i + 1) / segs)
				var a := at + Vector3(xa, h * t0 + sa * t0 + lift, side * z * (1.0 - t0) + side * lift)
				var b := at + Vector3(xb, h * t0 + sb * t0 + lift, side * z * (1.0 - t0) + side * lift)
				var e := at + Vector3(xb, h * t1 + sb * t1 + 0.01, side * z * (1.0 - t1))
				var f := at + Vector3(xa, h * t1 + sa * t1 + 0.01, side * z * (1.0 - t1))
				var k := col.darkened(0.05 * ((i + l) % 3)).lightened(0.05 * l)
				if side > 0: quad(a, b, e, f, k)
				else: quad(b, a, f, e, k)
				# the shaggy lip under each layer
				var a2 := a - Vector3(0, 0.08, side * 0.02)
				var b2 := b - Vector3(0, 0.08, side * 0.02)
				if side > 0: quad(a2, b2, b, a, col.darkened(0.3))
				else: quad(b2, a2, a, b, col.darkened(0.3))
	for s in [-1.0, 1.0]:
		var p := at + Vector3(s * (x - 0.10), 0, 0)
		if s > 0: tri(p + Vector3(0, 0, z), p + Vector3(0, 0, -z), p + Vector3(0, h, 0), gable)
		else: tri(p + Vector3(0, 0, -z), p + Vector3(0, 0, z), p + Vector3(0, h, 0), gable)
		var e0 := at + Vector3(s * x, 0, 0)
		beam(e0 + Vector3(0, 0.02, z), e0 + Vector3(0, h + 0.03, 0), 0.075, col.darkened(0.25))
		beam(e0 + Vector3(0, 0.02, -z), e0 + Vector3(0, h + 0.03, 0), 0.075, col.darkened(0.25))

func mesh() -> ArrayMesh:
	var acc := {}
	for i in v.size():
		var k := v[i].snapped(Vector3.ONE * 0.012)
		acc[k] = acc.get(k, Vector3.ZERO) + n[i]
	var uv := PackedVector2Array()
	var uv2 := PackedVector2Array()
	uv.resize(v.size())
	uv2.resize(v.size())
	for i in v.size():
		var s: Vector3 = acc[v[i].snapped(Vector3.ONE * 0.012)]
		s = s.normalized() if s.length() > 0.01 else n[i]
		uv[i] = Vector2(s.x, s.y)
		uv2[i] = Vector2(s.z, tags[i])
	var a := []
	a.resize(Mesh.ARRAY_MAX)
	a[Mesh.ARRAY_VERTEX] = v
	a[Mesh.ARRAY_NORMAL] = n
	a[Mesh.ARRAY_COLOR] = c
	a[Mesh.ARRAY_TEX_UV] = uv
	a[Mesh.ARRAY_TEX_UV2] = uv2
	var m := ArrayMesh.new()
	m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a)
	return m

func inst(mat: Material = null) -> MeshInstance3D:
	var i := MeshInstance3D.new()
	i.mesh = mesh()
	i.material_override = mat if mat else material()
	return i
