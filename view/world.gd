class_name World
extends Node3D
## Draws a Sim. Owns no rules: delete this file and the hamlet still starves correctly.

const D = preload("res://sim/defs.gd")
var sim: Sim
var cam: Camera3D
var rig: Node3D
var sun: DirectionalLight3D
var env: Environment
var page_mat: ShaderMaterial
var ground: MeshInstance3D
var water: MeshInstance3D
var land_tex: ImageTexture
var use_tex: ImageTexture
var use_img: Image
var actors := {}
var beasts := {}
var sites := {}       # building id -> node bundle
var mm := {}          # name -> MultiMeshInstance3D
var graves_drawn := 0
var fx_nodes: Array = []
var focus := Vector3(16, 0, 24)
var focus_goal := Vector3(16, 0, 24)
var zoom := 17.0
var zoom_goal := 17.0
var zoom_max := 34.0
var off_goal := Vector2.ZERO    # where on the screen the focus should sit, as a share of it
var off := Vector2.ZERO
var clock := 0.0
var snow := 0.0
var bare := 0.0
var _rev := -1
var _erev := -1
var _node_sig := -1
var _use_t := 0.0
var _crop_t := 0.0
var decor: Array = []
var rain_v := 0.0
var snow_v := 0.0
var mist_v := 0.0
var shake := 0.0
var selected: Array = []
var rings: Array = []
var ghost_node: Node3D
var ghost_type := ""
var bell_node: MeshInstance3D
var bell_ring := 0.0
var alpha := 1.0

func _ready() -> void:
	rig = Node3D.new()
	add_child(rig)
	cam = Camera3D.new()
	cam.projection = Camera3D.PROJECTION_ORTHOGONAL
	cam.near = 1.0
	cam.far = 160.0
	rig.add_child(cam)
	cam.rotation_degrees = Vector3(-37, 45, 0)
	cam.position = cam.basis.z * 70.0
	sun = DirectionalLight3D.new()
	sun.shadow_enabled = true
	sun.directional_shadow_mode = DirectionalLight3D.SHADOW_ORTHOGONAL
	sun.directional_shadow_max_distance = 130.0
	sun.shadow_bias = 0.12
	sun.shadow_normal_bias = 2.6
	sun.shadow_blur = 1.4
	add_child(sun)
	env = Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color(0.93, 0.87, 0.74)
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color(0.75, 0.74, 0.80)
	env.ambient_light_energy = 0.55
	env.tonemap_mode = Environment.TONE_MAPPER_LINEAR
	var we := WorldEnvironment.new()
	we.environment = env
	add_child(we)

func bind(s: Sim) -> void:
	sim = s
	for a in actors.values() + beasts.values(): a.queue_free()
	for b in sites.values(): b.root.queue_free()
	for m in mm.values(): m.queue_free()
	for f in fx_nodes: f.node.queue_free()
	for n in get_tree().get_nodes_in_group("graves"): n.queue_free()
	actors.clear(); beasts.clear(); sites.clear(); mm.clear(); fx_nodes.clear()
	bell_node = null
	graves_drawn = 0
	_rev = -1; _erev = -1; _node_sig = -1
	snow = 1.0 if sim.season() == 3 else 0.0
	bare = snow
	_make_ground()
	_make_decor()
	clock = 0.0
	sync(0.0, 1.0)

func _make_ground() -> void:
	if ground: ground.queue_free()
	if water: water.queue_free()
	const R := 6
	var img := Image.create(D.W * R, D.H * R, false, Image.FORMAT_RGBA8)
	for y in D.H * R:
		var fy := (y + 0.5) / R
		var rx := Sim.river_x(fy)
		for x in D.W * R:
			var fx := (x + 0.5) / R
			var d := absf(fx - rx)
			var ml := 40.0 + 1.4 * sin((fx - 0.5) * 0.7) + 1.0 * sin((fx - 0.5) * 0.31 + 2.0) + (6.0 * (1.0 - smoothstep(10.0, 14.0, fx)))
			var river := 1.0 - smoothstep(0.9, 2.5, d)
			var marsh := smoothstep(-1.2, 1.2, fy - 0.5 - ml) * (1.0 - river)
			var rich := (1.0 - smoothstep(5.2, 8.0, d)) * smoothstep(21.0, 24.0, fy) * (1.0 - marsh)
			img.set_pixel(x, y, Color(river, marsh, rich, 1))
	land_tex = ImageTexture.create_from_image(img)
	use_img = Image.create(D.W, D.H, false, Image.FORMAT_RGBA8)
	_paint_use()
	use_tex = ImageTexture.create_from_image(use_img)
	ground = _plane(-26, 74, 0.0, 200, "res://view/shaders/ground.gdshader")
	water = _plane(0, 48, -0.20, 48, "res://view/shaders/water.gdshader")

func _plane(a: float, b: float, y: float, seg: int, sh: String) -> MeshInstance3D:
	var v := PackedVector3Array(); var n := PackedVector3Array(); var ix := PackedInt32Array()
	for j in seg + 1:
		for i in seg + 1:
			v.append(Vector3(lerpf(a, b, float(i) / seg), y, lerpf(a, b, float(j) / seg)))
			n.append(Vector3.UP)
	for j in seg:
		for i in seg:
			var o := j * (seg + 1) + i
			ix.append_array([o, o + 1, o + seg + 2, o, o + seg + 2, o + seg + 1])
	var arr := []
	arr.resize(Mesh.ARRAY_MAX)
	arr[Mesh.ARRAY_VERTEX] = v; arr[Mesh.ARRAY_NORMAL] = n; arr[Mesh.ARRAY_INDEX] = ix
	var m := ArrayMesh.new()
	m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr)
	var mi := MeshInstance3D.new()
	mi.mesh = m
	var mat := ShaderMaterial.new()
	mat.shader = load(sh)
	mat.set_shader_parameter("land", land_tex)
	mat.set_shader_parameter("use_", use_tex)
	mi.material_override = mat
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(mi)
	return mi

func _paint_use() -> void:
	for y in D.H:
		for x in D.W:
			var i := y * D.W + x
			use_img.set_pixel(x, y, Color(sim.wear[i], float(sim.explored[i]), 0, 1))

func _make_decor() -> void:
	decor.clear()
	var r := RandomNumberGenerator.new()
	r.seed = 4
	for i in 620:
		var p := Vector2(r.randf_range(0.5, 47.5), r.randf_range(0.5, 47.5))
		var t := sim.terrain[int(p.y) * D.W + int(p.x)]
		var d := absf(p.x - Sim.river_x(p.y))
		var k := ""
		if t == Sim.MARSH: k = "reeds" if r.randf() < 0.75 else ""
		elif t == Sim.RIVER: k = ""
		elif d < 2.6 and r.randf() < 0.5: k = "reeds"
		elif r.randf() < 0.42: k = "flower%d" % (r.randi() % 4)
		elif r.randf() < 0.10: k = "rock"
		if t == Sim.RIVER and d > 1.25: k = "reeds"
		if k != "": decor.append({"k": k, "p": p, "r": r.randf() * TAU, "s": r.randf_range(0.75, 1.25)})

func _multi(name_: String, mesh: Mesh, xfs: Array, cols: Array = [], ink := 0.022) -> void:
	var node: MultiMeshInstance3D = mm.get(name_)
	if node == null:
		node = MultiMeshInstance3D.new()
		node.multimesh = MultiMesh.new()
		node.multimesh.transform_format = MultiMesh.TRANSFORM_3D
		node.multimesh.use_colors = not cols.is_empty()
		node.multimesh.mesh = mesh
		node.material_override = Kit.material() if ink == 0.022 else Kit.material(true, ink)
		mm[name_] = node
		add_child(node)
	var m := node.multimesh
	if m.use_colors != (not cols.is_empty()) and not cols.is_empty():
		m.instance_count = 0
		m.use_colors = true
	m.instance_count = xfs.size()
	for i in xfs.size():
		m.set_instance_transform(i, xfs[i])
		if not cols.is_empty(): m.set_instance_color(i, cols[i])

func _sync_scatter() -> void:
	var by := {"t0": [], "t1": [], "t2": [], "t3": [], "n0": [], "n2": [], "n3": [], "stump": [], "bush": [], "berry": [], "reeds": [], "rock": [], "flower0": [], "flower1": [], "flower2": [], "flower3": []}
	for n in sim.nodes:
		if not sim.is_explored(n.tile): continue
		var j := Vector3(sin(n.id * 7.1) * 0.22, 0, cos(n.id * 3.7) * 0.22)
		var b := Basis(Vector3.UP, n.id * 1.7).scaled(Vector3.ONE * (0.95 + 0.35 * absf(sin(n.id * 2.3))))
		var x := Transform3D(b, Vector3(n.tile.x + 0.5, 0, n.tile.y + 0.5) + j)
		if n.k == "berry": by["berry" if n.amt > 0 else "bush"].append(x)
		elif n.amt > 0: by[("n%d" if sim.season() == 3 and n.v != 1 else "t%d") % n.v].append(x)
		else: by.stump.append(x)
	for d in decor:
		var t := Vector2i(d.p)
		if not sim.is_explored(t): continue
		if d.k.begins_with("flower") and sim.season() >= 2: continue
		if sim._near_building(t, 0): continue
		by[d.k].append(Transform3D(Basis(Vector3.UP, d.r).scaled(Vector3.ONE * d.s), Vector3(d.p.x, -0.1 if d.k == "reeds" else 0.0, d.p.y)))
	for i in 4:
		_multi("t%d" % i, Actor.cached("tree%d" % i, func(): return Models.tree(i)), by["t%d" % i])
		_multi("flower%d" % i, Actor.cached("fl%d" % i, func(): return Models.flower(i)), by["flower%d" % i])
	for i in [0, 2, 3]: _multi("n%d" % i, Actor.cached("bare%d" % i, func(): return Models.tree_bare(i)), by["n%d" % i])
	_multi("stump", Actor.cached("stump", Models.stump), by.stump)
	_multi("bush", Actor.cached("bush0", func(): return Models.bush(false)), by.bush)
	_multi("berry", Actor.cached("bush1", func(): return Models.bush(true)), by.berry)
	_multi("reeds", Actor.cached("reeds", Models.reeds), by.reeds)
	_multi("rock", Actor.cached("rock", func(): return Models.rock(1)), by.rock)

func _sync_crops() -> void:
	var soil := []; var stalks := []; var cols := []; var sheaves := []; var stubs := []; var scols := []
	for b in sim.buildings:
		if b.type != "field": continue
		for i in b.plots.size():
			var p: Dictionary = b.plots[i]
			var t: Vector2i = sim.plot_tile(b, i)
			var c := Vector3(t.x + 0.5, 0, t.y + 0.5)
			soil.append(Transform3D(Basis.IDENTITY, c))
			if p.s == "sheaf":
				sheaves.append(Transform3D(Basis(Vector3.UP, i * 1.3), c + Vector3(0.1, 0.06, 0)))
			var h := 0.0
			var col := Color.WHITE
			match p.s:
				"sown":
					h = clampf(p.g * 1.25, 0.10, 1.05)
					col = Color(0.42, 0.66, 0.24).lerp(Color(0.62, 0.72, 0.28), clampf(p.g * 1.4 - 0.4, 0, 1)).lerp(Color(0.95, 0.76, 0.28), clampf((p.g - 0.82) / 0.18, 0, 1) * 0.6)
					if p.tend: h *= 1.08
				"ripe": h = 1.12; col = Color(1.0, 0.74, 0.20)
				"cut", "sheaf": h = 1.0; col = Color(0.90, 0.74, 0.42)
				"dead": h = 0.62; col = Color(0.56, 0.52, 0.50)
				"eaten": h = 0.55; col = Color(0.44, 0.34, 0.22)
			if h <= 0.0: continue
			for j in 13:
				var a := fmod(sin(i * 12.9 + j * 78.2) * 43758.5, 1.0)
				var d := fmod(sin(i * 39.3 + j * 11.1) * 24634.6, 1.0)
				var pos := c + Vector3(-0.38 + 0.25 * (j % 4) + a * 0.10, 0.05, -0.36 + 0.24 * (j / 4) + d * 0.08)
				var tilt := Basis(Vector3.UP, a * 6.0) * Basis(Vector3.RIGHT, 0.9 * absf(d) if p.s == "dead" or p.s == "eaten" else 0.0)
				if p.s in ["cut", "sheaf", "eaten"]:
					stubs.append(Transform3D(Basis(Vector3.UP, a * 6.0).scaled(Vector3(1.0, h, 1.0)), pos))
					scols.append(col.darkened(0.2 * absf(a)))
					continue
				stalks.append(Transform3D(tilt.scaled(Vector3(1.0, h, 1.0) * (1.0 + 0.2 * d)), pos))
				cols.append(col.darkened(0.12 * absf(a)))
	_multi("soil", Actor.cached("soil", Models.soil), soil)
	_multi("sheaf", Actor.cached("sheaf", Models.sheaf), sheaves)
	if not stalks.is_empty() or mm.has("stalk"):
		if cols.is_empty(): cols = [Color.WHITE]; stalks = [Transform3D(Basis.IDENTITY.scaled(Vector3.ONE * 0.001), Vector3(-90, 0, 0))]
		_multi("stalk", Actor.cached("stalk", Models.stalk), stalks, cols, 0.007)
	if scols.is_empty(): scols = [Color.WHITE]; stubs = [Transform3D(Basis.IDENTITY.scaled(Vector3.ONE * 0.001), Vector3(-90, 0, 0))]
	_multi("stub", Actor.cached("stub", Models.stub), stubs, scols, 0.003)

func center3(b) -> Vector3:
	return Vector3(b.tile.x + b.w * 0.5, 0, b.tile.y + b.h * 0.5)

func _sync_buildings() -> void:
	var seen := {}
	for b in sim.buildings:
		if b.type == "field": continue
		seen[b.id] = true
		var s: Dictionary = sites.get(b.id, {})
		var state := "done" if b.done else "site"
		if s.is_empty() or s.state != state:
			if not s.is_empty(): s.root.queue_free()
			s = _make_building(b, state)
			sites[b.id] = s
		s.root.visible = b.known
		if not b.done:
			if b.timber != s.timber:
				s.timber = b.timber
				s.pile.mesh = Models.timber_pile(b.timber) if b.timber > 0 else null
			var pr: float = b.work / maxf(D.BUILDINGS[b.type].work, 1.0)
			if s.mat: 
				var clip: float = lerpf(0.05, s.top, pr) if pr > 0 else 0.02
				s.mat.set_shader_parameter("clip_y", clip)
				s.mat.next_pass.set_shader_parameter("clip_y", clip)
			s.scaf.visible = b.approved
	for id in sites.keys():
		if not seen.has(id):
			sites[id].root.queue_free()
			sites.erase(id)

func _make_building(b, state: String) -> Dictionary:
	var root := Node3D.new()
	root.position = center3(b)
	add_child(root)
	var s := {"root": root, "state": state, "timber": -1, "mat": null, "body": null, "smoke": 0.0, "jolt": 0.0}
	var variant: int = 0
	if b.type == "cottage": variant = b.id
	var mname: String = b.type
	if b.type == "bell": mname = "bell_frame"
	var mesh: ArrayMesh = Actor.cached("b_%s_%d" % [mname, variant % 3], func(): return Models.building(mname, variant))
	if state == "done":
		var m := MeshInstance3D.new()
		m.mesh = mesh
		var mt := Kit.material(true, 0.026)
		m.material_override = mt
		s.mat = mt
		s.body = m
		root.add_child(m)
		if b.type == "bell":
			bell_node = MeshInstance3D.new()
			bell_node.mesh = Actor.cached("bell", Models.bell)
			bell_node.material_override = Kit.material()
			bell_node.position = Vector3(0, 1.95, 0)
			root.add_child(bell_node)
		if b.type in ["cottage", "barn", "bakery", "brazier", "watchpost"]:
			var l := OmniLight3D.new()
			l.light_color = Color(1.0, 0.62, 0.28)
			l.omni_range = 6.5 if b.type == "brazier" else 3.6
			l.omni_attenuation = 1.2
			l.position = Vector3(0, 1.1, 0) if b.type == "brazier" else (Vector3(0, 2.2, 0) if b.type == "watchpost" else Vector3(0.4, 0.7, b.h * 0.5 + 0.35))
			l.light_energy = 0.0
			root.add_child(l)
			s["light"] = l
		if b.type == "brazier":
			var f := MeshInstance3D.new()
			var k := Kit.new()
			k.cyl(Vector3.ZERO, 0.17, 0.0, 0.55, Color(1.0, 0.55, 0.12), 6, 4.0)
			k.cyl(Vector3(0.05, 0, 0.05), 0.10, 0.0, 0.36, Color(1.0, 0.86, 0.35), 5, 4.0)
			f.mesh = k.mesh()
			f.material_override = Kit.material()
			f.position.y = 0.72
			root.add_child(f)
			s["flame"] = f
	else:
		var over: String = {"bridge": "bridge_broken", "bell": "bell_ruin"}.get(b.type, "")
		if over != "":
			var o := MeshInstance3D.new()
			o.mesh = Actor.cached("b_" + over, func(): return Models.building(over))
			o.material_override = Kit.material()
			root.add_child(o)
		var m := MeshInstance3D.new()
		m.mesh = mesh
		var mt := Kit.material(true, 0.026)
		m.material_override = mt
		root.add_child(m)
		s.mat = mt
		s.body = m
		s["top"] = mesh.get_aabb().end.y + 0.05
		var sc := MeshInstance3D.new()
		sc.mesh = Models.scaffold(b.w, b.h, clampf(s.top, 0.6, 1.9)) if b.type != "bridge" else null
		sc.material_override = Kit.material()
		root.add_child(sc)
		s["scaf"] = sc
		var p := MeshInstance3D.new()
		p.material_override = Kit.material()
		p.position = Vector3(b.w * 0.5 - 0.3, 0, b.h * 0.5 + 0.25) if b.type != "bridge" else Vector3(-4.0, 0, 0.6)
		root.add_child(p)
		s["pile"] = p
	return s

func to3(p: Vector2) -> Vector3:
	var y := 0.0
	var t := Vector2i(p)
	if t.x >= 0 and t.y >= 0 and t.x < D.W and t.y < D.H:
		if sim.in_water(p): y = -0.42
		elif sim.terrain[t.y * D.W + t.x] == Sim.RIVER: y = 0.13
	return Vector3(p.x, y, p.y)

func sync(dt: float, game_speed: float) -> void:
	clock += dt
	if _rev != sim.map_rev or _erev != sim.explore_rev:
		_rev = sim.map_rev
		_erev = sim.explore_rev
		_node_sig = -1
		_use_t = 0.0
	var sig := sim.season()
	for n in sim.nodes: sig = sig * 31 + (1 if n.amt > 0 else 0)
	if sig != _node_sig:
		_node_sig = sig
		_sync_scatter()
	_use_t -= dt
	if _use_t <= 0.0:
		_use_t = 1.0
		_paint_use()
		use_tex.update(use_img)
	_crop_t -= dt
	if _crop_t <= 0.0:
		_crop_t = 0.25
		_sync_crops()
	_sync_buildings()
	_sync_people(dt, game_speed)
	_sync_beasts(dt, game_speed)
	_sync_effects(dt, game_speed)
	_sync_sky(dt)
	_sync_camera(dt)
	while graves_drawn < sim.graves.size():
		var g: Dictionary = sim.graves[graves_drawn]
		var m := MeshInstance3D.new()
		m.mesh = Actor.cached("grave", Models.grave)
		m.material_override = Kit.material()
		m.position = Vector3(g.pos.x, 0, g.pos.y)
		m.add_to_group("graves")
		add_child(m)
		graves_drawn += 1

func _sync_people(dt: float, gs: float) -> void:
	var seen := {}
	for v in sim.villagers:
		if not v.alive or v.age < D.INFANT_AGE: continue
		seen[v.id] = true
		var a: Actor = actors.get(v.id)
		var guard: bool = v.occ == "guard"
		var child: bool = v.age < D.WORK_AGE
		var ret := sim.is_retired(v)
		var key := "%d%s%s%s" % [v.look, guard, child, ret]
		if a == null:
			a = Actor.new()
			add_child(a)
			actors[v.id] = a
			a.position = to3(v.pos)
		if a.key != key: a.build_villager(v.look, guard, child, ret)
		var goal := to3(v.pos)
		if a.position.distance_to(goal) > 2.5: a.position = goal
		var k := clampf(dt * 14.0 * maxf(gs, 1.0), 0.0, 1.0)
		var moved := Vector2(goal.x - a.position.x, goal.z - a.position.z).length()
		a.position = a.position.lerp(goal, k)
		var want := atan2(v.face.x, v.face.y)
		a.yaw = lerp_angle(a.yaw, want, clampf(dt * 10.0 * maxf(gs, 1.0), 0, 1))
		a.rotation.y = a.yaw
		a.visible = v.inside < 0
		if not a.visible: continue
		var anim: String = v.anim
		if anim == "walk" and moved < 0.004 and gs > 0.0 and v.path.is_empty(): anim = "idle"
		var tl := ""
		match v.anim:
			"cut": tl = "scythe"
			"tend": tl = "hoe"
			"chop": tl = "axe"
			"build": tl = "hammer"
			"fish": tl = "rod"
			"bake": tl = "peel"
			"fight", "guard": tl = "spear" if guard else "fork"
			_:
				if guard: tl = "spear"
				elif v.carry.is_empty():
					if v.order.get("kind", "") in ["guard", "attack"]: tl = "fork"
					elif ret and v.look == 3: tl = "stick"
					elif v.anim == "walk" and not v.steps.is_empty():
						for st in v.steps:
							if st.has("anim"):
								tl = {"cut": "scythe", "tend": "hoe", "chop": "axe", "build": "hammer", "fish": "rod"}.get(st.anim, "")
								break
		a.set_tool(tl)
		a.set_load(v.carry.get("kind", ""))
		a.animate(dt * clampf(gs, 0.0, 2.5), anim, 1.0, v.hit_t, not v.carry.is_empty(), ret)
	for id in actors.keys():
		if not seen.has(id):
			actors[id].queue_free()
			actors.erase(id)

func _sync_beasts(dt: float, gs: float) -> void:
	var seen := {}
	for c in sim.creatures:
		seen[c.id] = true
		var a: Actor = beasts.get(c.id)
		if a == null:
			a = Actor.new()
			a.build_creature(c.type)
			add_child(a)
			a.position = to3(c.pos)
			beasts[c.id] = a
		a.position = a.position.lerp(to3(c.pos), clampf(dt * 12.0 * maxf(gs, 1.0), 0, 1))
		a.yaw = lerp_angle(a.yaw, atan2(c.face.x, c.face.y), clampf(dt * 8.0 * maxf(gs, 1.0), 0, 1))
		a.rotation.y = a.yaw
		a.visible = sim.is_explored(Vector2i(c.pos))
		a.animate(dt * clampf(gs, 0.0, 2.5), c.anim, D.CREATURES[c.type].speed * (1.5 if c.state == "flee" else 1.0), c.hit_t, false)
	for id in beasts.keys():
		if not seen.has(id):
			beasts[id].queue_free()
			beasts.erase(id)

func puff(p: Vector3, col: Color, n := 5, sp := 0.7, size := 0.12, life := 0.9) -> void:
	if fx_nodes.size() > 90: return
	for i in n:
		var m := MeshInstance3D.new()
		m.mesh = Actor.cached("puff", func():
			var k := Kit.new()
			k.ball(Vector3.ZERO, Vector3.ONE, Color.WHITE, 4, 6)
			return k.mesh())
		var mt := StandardMaterial3D.new()
		mt.albedo_color = col
		mt.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		m.material_override = mt
		m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		m.position = p + Vector3(randf_range(-0.15, 0.15), 0, randf_range(-0.15, 0.15))
		m.scale = Vector3.ONE * size
		add_child(m)
		fx_nodes.append({"node": m, "v": Vector3(randf_range(-1, 1) * sp, randf_range(0.6, 1.3) * sp, randf_range(-1, 1) * sp), "t": 0.0, "life": life * randf_range(0.8, 1.2), "s": size})

func _sync_effects(dt: float, gs: float) -> void:
	var gd := dt * minf(gs, 2.0)
	for f in fx_nodes:
		f.t += maxf(gd, dt * 0.3)
		f.node.position += f.v * gd
		f.v.y -= 0.2 * gd
		f.node.scale = Vector3.ONE * f.s * (1.0 + f.t * 0.9) * clampf((f.life - f.t) / f.life * 1.6, 0.01, 1.0)
	fx_nodes = fx_nodes.filter(func(f):
		if f.t >= f.life: f.node.queue_free(); return false
		return true)
	var night := _night()
	for b in sim.buildings:
		if not sites.has(b.id): continue
		var s: Dictionary = sites[b.id]
		if not b.done: continue
		s.jolt = maxf(0.0, s.jolt - dt * 3.0)
		s.body.rotation.z = sin(clock * 40.0) * 0.02 * s.jolt
		var home := false
		for v in sim.villagers:
			if v.alive and v.inside == b.id: home = true; break
		var lit := 0.12
		if b.type == "cottage" or b.type == "barn": lit = 1.0 if home and not b.cold else 0.08
		elif b.type in ["watchpost", "bakery"]: lit = 0.7
		s.mat.set_shader_parameter("lit", lit)
		if s.has("light"):
			var e := 0.0
			if b.type == "brazier": e = (2.6 + 0.4 * sin(clock * 11.0) + 0.3 * sin(clock * 17.0)) * (1.0 - 0.55 * snow) if b.lit else 0.0
			else: e = night * lit * 1.1
			s.light.light_energy = e
			s.light.visible = e > 0.02
		if s.has("flame"):
			s.flame.visible = b.lit
			s.flame.scale = Vector3(1, 0.85 + 0.25 * sin(clock * 13.0), 1)
		if b.type == "cottage" or b.type == "bakery":
			s.smoke -= gd
			var on: bool = (home and not b.cold and (sim.season() == 3 or night > 0.3)) or (b.type == "bakery" and sim.villagers.any(func(v): return v.alive and v.anim == "bake"))
			if s.smoke <= 0.0 and on:
				s.smoke = 0.55
				var off := Vector3(-0.52, 2.3, -0.22) if b.type == "cottage" else Vector3(0.86, 2.35, 0.42)
				puff(s.root.position + off, Color(0.86, 0.84, 0.84).lerp(Color(0.40, 0.42, 0.52), night), 1, 0.28, 0.13, 2.4)
	if bell_node:
		bell_ring = maxf(0.0, bell_ring - dt)
		bell_node.rotation.x = sin(clock * 5.2) * 0.75 * clampf(bell_ring * 0.4, 0, 1)

func _night() -> float:
	var f := sim.frac()
	return clampf(smoothstep(0.60, 0.76, f) - smoothstep(0.955, 1.0, f), 0, 1) if f > 0.4 else (1.0 - smoothstep(0.0, 0.05, f)) * 0.35

func _sync_sky(dt: float) -> void:
	var s := sim.season()
	var f := sim.frac()
	var day_in := (sim.yday() + f)
	var night := _night()
	# seasons bleed into each other
	var leaf := [Color(0.58, 0.70, 0.30), Color(0.40, 0.58, 0.26), Color(0.86, 0.50, 0.18), Color(0.55, 0.42, 0.34)]
	var ga := [Color(0.66, 0.75, 0.40), Color(0.70, 0.74, 0.36), Color(0.80, 0.70, 0.38), Color(0.70, 0.68, 0.52)]
	var gb := [Color(0.50, 0.65, 0.33), Color(0.52, 0.63, 0.28), Color(0.66, 0.58, 0.28), Color(0.58, 0.56, 0.42)]
	var into := fmod(day_in, 4.0)
	var k := smoothstep(0.0, 1.0, into) if day_in >= 1.0 or sim.year() > 0 else 1.0
	var p := (s + 3) % 4
	RenderingServer.global_shader_parameter_set("g_leaf", leaf[p].lerp(leaf[s], k))
	RenderingServer.global_shader_parameter_set("g_grass_a", ga[p].lerp(ga[s], k))
	RenderingServer.global_shader_parameter_set("g_grass_b", gb[p].lerp(gb[s], k))
	var snow_goal := 0.0
	if s == 3: snow_goal = clampf(0.55 + into * 0.35, 0, 1)
	elif s == 0 and (sim.year() > 0) : snow_goal = clampf(0.5 - into, 0, 1)
	snow = move_toward(snow, snow_goal, dt * 0.18)
	RenderingServer.global_shader_parameter_set("g_snow", snow)
	RenderingServer.global_shader_parameter_set("g_night", night)
	RenderingServer.global_shader_parameter_set("g_wind", clock * (1.6 if sim.weather == "rain" else 1.0))
	# the sun crosses, warms, and goes
	var ang := lerpf(-62.0, 62.0, clampf(f / 0.72, 0, 1))
	var high := 1.0 - absf(ang) / 62.0
	var low: float = [0.0, 6.0, -5.0, -13.0][s]
	sun.rotation_degrees = Vector3(-(30.0 + 26.0 * high + low), 72.0 + ang * 0.62, 0) if night < 0.75 else Vector3(-48, 100, 0)
	var noon := Color(1.0, 0.96, 0.87)
	var gold := Color(1.0, 0.74, 0.46)
	var col := noon.lerp(gold, smoothstep(0.45, 1.0, 1.0 - high) * 0.9)
	var over := 1.0 if sim.weather == "clear" else 0.72
	if s == 3: col = col.lerp(Color(0.86, 0.90, 1.0), 0.55)
	sun.light_color = col.lerp(Color(0.46, 0.56, 0.95), night)
	sun.light_energy = lerpf(0.80 * over, 0.34, night)
	var amb := Color(0.74, 0.74, 0.80).lerp(Color(0.84, 0.66, 0.60), smoothstep(0.5, 0.64, f) * (1.0 - night))
	env.ambient_light_color = amb.lerp(Color(0.30, 0.36, 0.66), night)
	env.ambient_light_energy = lerpf(0.42, 0.62, night)
	env.background_color = Color(0.93, 0.87, 0.74).lerp(Color(0.30, 0.32, 0.46), night * 0.85)
	rain_v = move_toward(rain_v, 1.0 if sim.weather == "rain" else 0.0, dt * 0.4)
	snow_v = move_toward(snow_v, 1.0 if sim.weather == "snow" else 0.0, dt * 0.4)
	var mist := 0.55 if sim.weather == "mist" else 0.0
	if not sim.creatures.is_empty(): mist = maxf(mist, 0.45)
	mist_v = move_toward(mist_v, mist, dt * 0.15)
	ground.material_override.set_shader_parameter("wet", rain_v)
	if page_mat:
		page_mat.set_shader_parameter("rain", rain_v)
		page_mat.set_shader_parameter("snow", snow_v)
		page_mat.set_shader_parameter("mist", mist_v)
		page_mat.set_shader_parameter("night", night)
		var c := cam.global_position
		page_mat.set_shader_parameter("pan", Vector2(c.x - c.z, -(c.x + c.z) * 0.6) / zoom)

func _sync_camera(dt: float) -> void:
	focus_goal.x = clampf(focus_goal.x, 2, 46)
	focus_goal.z = clampf(focus_goal.z, 2, 46)
	zoom_goal = clampf(zoom_goal, 8.5, zoom_max)
	var k := 1.0 - exp(-dt * 11.0)
	focus = focus.lerp(focus_goal, k) if dt > 0 else focus_goal
	zoom = lerpf(zoom, zoom_goal, k) if dt > 0 else zoom_goal
	shake = maxf(0.0, shake - dt * 2.5)
	rig.position = focus + Vector3(sin(clock * 53.0), 0, cos(clock * 47.0)) * shake * 0.12
	cam.size = zoom
	off = off.lerp(off_goal, k) if dt > 0 else off_goal
	var sz := get_viewport().get_visible_rect().size
	cam.h_offset = -off.x * zoom * sz.x / sz.y
	cam.v_offset = off.y * zoom

# ------------------------------------------------------------------ picking

func ground_at(screen: Vector2) -> Vector2:
	var o := cam.project_ray_origin(screen)
	var d := cam.project_ray_normal(screen)
	var t := -o.y / d.y
	var p := o + d * t
	return Vector2(p.x, p.z)

func screen_of(p: Vector3) -> Vector2:
	return cam.unproject_position(p)

func pick_villager(screen: Vector2, reach := 1.0) -> int:
	var best := -1
	var bd := maxf(20.0, 560.0 / zoom) * reach
	for id in actors:
		var a: Actor = actors[id]
		if not a.visible: continue
		var d := screen_of(a.position + Vector3(0, 0.55, 0)).distance_to(screen)
		if d < bd: bd = d; best = id
	return best

func pick_beast(screen: Vector2) -> int:
	var best := -1
	var bd := maxf(24.0, 640.0 / zoom)
	for id in beasts:
		var a: Actor = beasts[id]
		if not a.visible: continue
		var d := screen_of(a.position + Vector3(0, 0.5, 0)).distance_to(screen)
		if d < bd: bd = d; best = id
	return best

func pick_building(screen: Vector2) -> int:
	var o := cam.project_ray_origin(screen)
	var d := cam.project_ray_normal(screen)
	var best := -1
	var bd := 1e9
	for b in sim.buildings:
		if not b.known or b.type in ["field", "bridge"]: continue
		var h: float = {"barn": 2.0, "cottage": 1.5, "bakery": 1.4, "watchpost": 2.6, "bell": 2.2 if b.done else 0.9, "market": 1.2, "granary": 1.5, "well": 1.0}.get(b.type, 0.6)
		var hit = AABB(Vector3(b.tile.x, 0, b.tile.y), Vector3(b.w, h, b.h)).intersects_ray(o, d)
		if hit != null and o.distance_to(hit) < bd:
			bd = o.distance_to(hit)
			best = b.id
	if best < 0:
		var g := sim.at(Vector2i(ground_at(screen).floor()))
		if g and g.known: best = g.id
	return best

# ------------------------------------------------------------------ placement preview

func show_ghost(type: String, tile: Vector2i, ok: bool) -> void:
	if type != ghost_type:
		hide_ghost()
		ghost_type = type
		ghost_node = Node3D.new()
		add_child(ghost_node)
		var d: Dictionary = D.BUILDINGS[type]
		var pad := MeshInstance3D.new()
		var pm := PlaneMesh.new()
		pm.size = Vector2(d.w, d.h)
		pad.mesh = pm
		var mt := StandardMaterial3D.new()
		mt.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		mt.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		mt.no_depth_test = false
		pad.material_override = mt
		pad.position.y = 0.05
		pad.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		ghost_node.add_child(pad)
		if type != "field":
			var m := MeshInstance3D.new()
			m.mesh = Actor.cached("b_%s_0" % type, func(): return Models.building(type, 0))
			var g := Kit.material(true, 0.026)
			g.set_shader_parameter("ghost", 1.0)
			m.material_override = g
			m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			ghost_node.add_child(m)
	var d2: Dictionary = D.BUILDINGS[type]
	ghost_node.position = Vector3(tile.x + d2.w * 0.5, 0, tile.y + d2.h * 0.5)
	var c := Color(0.35, 0.62, 0.30, 0.55) if ok else Color(0.80, 0.22, 0.16, 0.55)
	ghost_node.get_child(0).material_override.albedo_color = c
	if ghost_node.get_child_count() > 1:
		ghost_node.get_child(1).material_override.set_shader_parameter("flash", Color(c.r, c.g, c.b, 0.0 if ok else 0.45))

func hide_ghost() -> void:
	if ghost_node: ghost_node.queue_free()
	ghost_node = null
	ghost_type = ""
