class_name Scan
## The shared materials and the models made in tools/art
static var mat: ShaderMaterial
static var leaf: ShaderMaterial
static var body: ShaderMaterial
static var arrays: Array = []
static var lib := {}

static func ready_() -> void:
	if mat: return
	for f in ["albedo", "normal"]:
		var im: Image = load("res://assets/tex/%s.webp" % f); var l: Array[Image] = []
		for i in 16: var p := im.get_region(Rect2i(i % 4 * 512, i / 4 * 512, 512, 512)); p.convert(Image.FORMAT_RGB8); p.generate_mipmaps(); l.append(p)
		im = load("res://assets/tex/%s2.webp" % f)      # brick, steam and concrete
		for i in 8: var p := im.get_region(Rect2i(i % 4 * 512, i / 4 * 512, 512, 512)); p.convert(Image.FORMAT_RGB8); p.generate_mipmaps(); l.append(p)
		var a := Texture2DArray.new(); a.create_from_images(l); arrays.append(a)
	mat = make(preload("res://shaders/scan.gdshader")); leaf = make(preload("res://shaders/leaf.gdshader"))
	leaf.set_shader_parameter("leaves", load("res://assets/tex/leaves.webp") if ResourceLoader.exists("res://assets/tex/leaves.webp") else null)
	for f in ["buildings", "ages", "trees", "tools", "garden", "town", "more", "homes", "party", "dream", "folly", "play", "inn", "jail", "engine", "stores", "future", "havoc"]:
		if not ResourceLoader.exists("res://assets/mesh/%s.glb" % f): continue
		var s: Node = load("res://assets/mesh/%s.glb" % f).instantiate()
		for c in s.find_children("*", "MeshInstance3D", true, false):
			var nm: String = c.name; var card := nm.ends_with("_leaf"); if card: nm = nm.trim_suffix("_leaf")
			if not lib.has(nm): lib[nm] = ArrayMesh.new()
			lib[nm].add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, c.mesh.surface_get_arrays(0)); lib[nm].surface_set_material(lib[nm].get_surface_count() - 1, leaf if card else mat)
		s.free()
static func make(sh: Shader) -> ShaderMaterial:
	var m := ShaderMaterial.new(); m.shader = sh; m.set_shader_parameter("scans", arrays[0]); m.set_shader_parameter("bumps", arrays[1]); return m

static var everything: Array = []       # every material that has to know about fog, snow, wind and dark
static func tell(k: String, v: Variant) -> void:
	for m in [mat, leaf]: m.set_shader_parameter(k, v)
	for i in range(everything.size() - 1, -1, -1):
		var m: ShaderMaterial = everything[i].get_ref()
		if m: m.set_shader_parameter(k, v)
		else: everything.remove_at(i)
	known[k] = v
static var known := {}
static func hen(i: int) -> Mesh:
	var m: ArrayMesh = Body.mesh("creatures", "hen").duplicate(); var s := make(preload("res://shaders/body.gdshader")); everything.append(weakref(s)); hens.append(s)
	for k in known: s.set_shader_parameter(k, known[k])
	var c: Color = [Color(0.42, 0.22, 0.11), Color(0.80, 0.76, 0.68), Color(0.20, 0.17, 0.15)][i % 3]; var v := PackedVector3Array(); for j in 9: v.append(Vector3.ONE)
	v[0] = Vector3(c.r, c.g, c.b); s.set_shader_parameter("dye", v); m.surface_set_material(0, s); return m
static var hens: Array = []
