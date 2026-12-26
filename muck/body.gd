class_name Body
extends Node3D
## A skinned figure read from assets/mesh/*.bin, posed joint by joint in plain up-forward-right angles
static var packs := {}
static var meshes := {}
var skel := Skeleton3D.new()
var mat: ShaderMaterial
var bone := {}
var info: Dictionary
var parents: Array
var hang := {}                # turns an arm from the way it was modelled to straight down
var turn := {}                # bone -> Basis wanted, in the space of its parent once that is posed
var lift := Vector3.ZERO
var extra: Array = []

static func pack(f: String) -> Dictionary:
	if packs.has(f): return packs[f]
	var b := FileAccess.get_file_as_bytes("res://assets/mesh/%s.bin" % f)
	if b[0] == 0x1f and b[1] == 0x8b: b = b.decompress_dynamic(-1, FileAccess.COMPRESSION_GZIP)
	var n := b.decode_u32(0)
	var d: Dictionary = JSON.parse_string(b.slice(4, 4 + n).get_string_from_utf8()); d["raw"] = b.slice(4 + n); packs[f] = d; return d

static func mesh(f: String, nm: String) -> ArrayMesh:
	var key := f + nm
	if meshes.has(key): return meshes[key]
	var d := pack(f); var q: Dictionary = d.mesh[nm]; var r: PackedByteArray = d.raw; var at := int(q.at); var v := int(q.v); var a := []; a.resize(Mesh.ARRAY_MAX)
	var p := r.slice(at, at + v * 12).to_float32_array(); at += v * 12
	var nn := r.slice(at, at + v * 12).to_float32_array(); at += v * 12
	var pv := PackedVector3Array(); var nv := PackedVector3Array(); var cv := PackedColorArray(); var uv := PackedVector2Array(); var u2 := PackedVector2Array(); var bo := PackedInt32Array(); var we := PackedFloat32Array()
	pv.resize(v); nv.resize(v); cv.resize(v); uv.resize(v); u2.resize(v); bo.resize(v * 4); we.resize(v * 4)
	for i in v:
		pv[i] = Vector3(p[i * 3], p[i * 3 + 1], p[i * 3 + 2]); nv[i] = Vector3(nn[i * 3], nn[i * 3 + 1], nn[i * 3 + 2]); uv[i] = Vector2(pv[i].x, pv[i].y)
		var c := at + i * 4; cv[i] = Color(r[c] / 255.0, r[c + 1] / 255.0, r[c + 2] / 255.0); u2[i] = Vector2(r[c + 3], pv[i].z)
		var w := at + v * 4 + i * 4; var s := 0.0
		for j in 4: bo[i * 4 + j] = r[w + j]; we[i * 4 + j] = r[w + v * 4 + j] / 255.0; s += we[i * 4 + j]
		for j in 4: we[i * 4 + j] /= s
	at += v * 12
	a[Mesh.ARRAY_VERTEX] = pv; a[Mesh.ARRAY_NORMAL] = nv; a[Mesh.ARRAY_COLOR] = cv; a[Mesh.ARRAY_TEX_UV] = uv; a[Mesh.ARRAY_TEX_UV2] = u2; a[Mesh.ARRAY_BONES] = bo; a[Mesh.ARRAY_WEIGHTS] = we
	var ix := r.slice(at, at + int(q.i) * 4).to_int32_array(); for i in range(0, ix.size(), 3): var t := ix[i + 1]; ix[i + 1] = ix[i + 2]; ix[i + 2] = t
	a[Mesh.ARRAY_INDEX] = ix
	var m := ArrayMesh.new(); m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a); meshes[key] = m; return m

func build(f: String, who: String) -> void:
	var d := pack(f); info = d.who[who]; parents = info.get("parent", d.parent); var names: Array = info.get("bones", d.bones); mat = Scan.make(preload("res://shaders/body.gdshader")); add_child(skel)
	Scan.everything.append(weakref(mat))
	for k in Scan.known: mat.set_shader_parameter(k, Scan.known[k])
	for i in names.size():
		skel.add_bone(names[i]); bone[names[i]] = i; var at := joint(i)
		if parents[i] >= 0: skel.set_bone_parent(i, parents[i]); at -= joint(parents[i])
		skel.set_bone_rest(i, Transform3D(Basis(), at)); skel.set_bone_pose_position(i, at)
	put(f, who)
func joint(i: int) -> Vector3: return Vector3(info.j[i][0], info.j[i][1], info.j[i][2])
func put(f: String, nm: String, fit := Transform3D()) -> MeshInstance3D:
	var m := MeshInstance3D.new(); m.mesh = mesh(f, nm); m.material_override = mat; skel.add_child(m)
	var sk := Skin.new()
	for i in parents.size(): sk.add_bind(i, Transform3D(Basis(), -joint(i)) * fit)
	m.skin = sk; m.skeleton = m.get_path_to(skel); return m
func wear(nm: String, girl := false) -> void:
	## hats and hair were cut for one head; stretch them to this one
	var a: Dictionary = pack("people").who["woman" if girl else "man"]; var v := func(q: Array) -> Vector3: return Vector3(q[0], q[1], q[2])
	var k: Vector3 = v.call(info.hr) / v.call(a.hr); put("people" if pack("people").mesh.has("+" + nm) else "wardrobe", "+" + nm, Transform3D(Basis.from_scale(k), v.call(info.hc) - v.call(a.hc) * k))
func dye(c: Array) -> void:
	var v := PackedVector3Array(); for k in c: v.append(Vector3(k.r, k.g, k.b))
	mat.set_shader_parameter("dye", v)
func rot(b: String, v: Vector3) -> void: turn[b] = Basis.from_euler(v)
var names: PackedStringArray = []
var lefts: Array[Basis] = []      # what each bone's turn is wrapped in. It never changes once the body is made
var rights: Array[Basis] = []
func _wrap() -> void:
	names.clear(); lefts.clear(); rights.clear(); var fix: Array[Basis] = []
	for i in parents.size():
		var nm := skel.get_bone_name(i); var up: Basis = fix[parents[i]] if parents[i] >= 0 else Basis(); var h: Basis = hang.get(nm, up); fix.append(h)
		names.append(nm); lefts.append(up.inverse()); rights.append(h)
const LOWER := {"hips": true, "body": true, "thigh.L": true, "shin.L": true, "foot.L": true, "thigh.R": true, "shin.R": true, "foot.R": true, "fl1": true, "fl2": true, "fr1": true, "fr2": true, "bl1": true, "bl2": true, "br1": true, "br2": true}
var firm := 0.0      # how strictly the legs do as they are told. Smoothing them makes the feet slide
func pose(k := 1.0) -> void:
	## turn[] is relative to the parent; arms get their hanging-down correction folded in
	if names.size() != parents.size(): _wrap()
	for i in names.size():
		var q: Quaternion = (lefts[i] * (turn[names[i]] as Basis) * rights[i] if turn.has(names[i]) else lefts[i] * rights[i]).get_rotation_quaternion()
		var kk := maxf(k, firm) if LOWER.has(names[i]) else k
		skel.set_bone_pose_rotation(i, skel.get_bone_pose_rotation(i).slerp(q, kk) if kk < 1.0 else q)
	skel.set_bone_pose_position(0, joint(0) + lift)
func arms_down() -> void:
	for s in ["L", "R"]:
		var u: int = bone["uarm." + s]; var f: int = bone["farm." + s]; var h: int = bone["hand." + s]
		hang["uarm." + s] = Basis(Quaternion((joint(f) - joint(u)).normalized(), Vector3.DOWN)); hang["farm." + s] = Basis(Quaternion((joint(h) - joint(f)).normalized(), Vector3.DOWN)); hang["hand." + s] = hang["farm." + s]
