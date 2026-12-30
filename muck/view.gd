class_name View
extends Node3D
## Everything you can see in the world. Reads the Sim, never changes it.
const DARK := Color(0.105, 0.125, 0.130)
var sim: Sim
var cam := Camera3D.new()
var sun := DirectionalLight3D.new()
var env := Environment.new()
var focus := Vector2(17, 37)
var want_focus := Vector2(17, 37)
var zoom := 34.0
var want_zoom := 34.0
var shift := Vector2.ZERO        # screen offset, so panels do not hide what matters
var puppets := {}
var builds := {}                 # site id -> {node, state}
var things := {}                 # item id -> node
var graves_n := {}               # who: [what is drawn, how it looks now]
var graves := Node3D.new()
var world := Node3D.new()
var ground_mat := ShaderMaterial.new()
var water_mat := ShaderMaterial.new()
var fog_now := PackedFloat32Array()
var fog_img: Image
var fog_tex: ImageTexture
var splat_tex: ImageTexture
var wheat := MultiMeshInstance3D.new()
var shoots := MultiMeshInstance3D.new()
var stands := {}                 # tile -> which tree or rock is drawn there
var falling: Array = []
var ghost := MeshInstance3D.new()
var ghost_mat: ShaderMaterial
var rings: Array = []
var picked: Array = []
var shots: Array = []
var fogging := true
var slow := 0.0
var leaf := Color(0.25, 0.32, 0.12)
var grass := Color(0.30, 0.35, 0.15)
var worn := ""
var dry := 0.0
const BLOCK := 14
var blocks := {}                 # scenery not seen yet, by block
var hidden := true
var weeds := {}                  # tile: the grass growing on it
var paved := 0.0                 # mud, brick dust, cobbles, tarmac
var fog_t := 0.0
var splat_img: Image
var snow := 0.0
var clock := 0.0
var shake := 0.0
var hens: Array = []
var turn_ := 0

func _init() -> void:
	Scan.ready_()
	add_child(world); add_child(cam); add_child(sun); add_child(graves); add_child(wheat); add_child(ghost)
	cam.fov = 24; cam.near = 4; cam.far = 140
	sun.shadow_enabled = true
	sun.directional_shadow_mode = DirectionalLight3D.SHADOW_ORTHOGONAL
	sun.shadow_opacity = 0.75; sun.shadow_blur = 1.6; sun.shadow_bias = 0.06; sun.shadow_normal_bias = 1.2
	env.background_mode = Environment.BG_COLOR; env.background_color = DARK
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.tonemap_mode = Environment.TONE_MAPPER_LINEAR
	env.glow_enabled = true; env.glow_intensity = 0.55; env.glow_bloom = 0.03; env.glow_hdr_threshold = 1.15
	env.adjustment_enabled = true; env.adjustment_saturation = 0.96; env.adjustment_contrast = 1.06
	var we := WorldEnvironment.new(); we.environment = env; add_child(we)
	var n := FastNoiseLite.new(); n.frequency = 0.05; n.fractal_octaves = 2
	var nt := ImageTexture.create_from_image(_mips(n.get_seamless_image(256, 256)))
	ground_mat.shader = preload("res://shaders/ground.gdshader"); water_mat.shader = preload("res://shaders/water.gdshader")
	for m in [ground_mat, water_mat]: m.set_shader_parameter("noise_tex", nt); Scan.everything.append(weakref(m)); m.set_shader_parameter("scans", Scan.arrays[0]); m.set_shader_parameter("bumps", Scan.arrays[1])
	ghost_mat = Scan.make(preload("res://shaders/scan.gdshader")); ghost_mat.set_shader_parameter("lit", 1.0); ghost_mat.set_shader_parameter("ghost", 1.0)
	ghost.visible = false; ghost.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	for i in 24:
		var r := MeshInstance3D.new(); var t := TorusMesh.new(); t.inner_radius = 0.33; t.outer_radius = 0.365; t.rings = 28; t.ring_segments = 6
		var mt := StandardMaterial3D.new(); mt.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED; mt.albedo_color = Color(0.92, 0.80, 0.42); r.mesh = t; r.material_override = mt
		r.visible = false; r.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; rings.append(r); add_child(r)
	var mm := MultiMesh.new(); mm.transform_format = MultiMesh.TRANSFORM_3D; mm.use_colors = true; mm.use_custom_data = true; mm.mesh = Models.get_("wheat"); wheat.multimesh = mm
	mm = MultiMesh.new(); mm.transform_format = MultiMesh.TRANSFORM_3D; mm.use_colors = true; mm.use_custom_data = true; mm.mesh = Models.get_("shoots"); shoots.multimesh = mm; add_child(shoots)

func _mips(i: Image) -> Image: i.generate_mipmaps(); return i

var sky: Weather
func show_sim(s: Sim) -> void:
	sim = s
	if sky == null: sky = Weather.new(); sky.v = self; add_child(sky)
	sky.clear()
	for c in world.get_children(): c.queue_free()
	for c in graves.get_children(): c.queue_free()
	graves_n = {}
	for d in [puppets, builds, things]:
		for k in d: (d[k] if d[k] is Node else d[k].node).queue_free()
		d.clear()
	for h in hens: h.node.queue_free()
	for id in street: street[id].queue_free()
	street.clear(); hens.clear(); picked = []; ghost.visible = false
	focus = s.start; want_focus = s.start
	fog_now.resize(D.S * D.S)
	fog_now.fill(0.0); fog_b.resize(D.S * D.S); fog_b.fill(0); lifting.clear(); fog_look = true
	fog_img = Image.create(D.S, D.S, false, Image.FORMAT_L8)
	fog_tex = ImageTexture.create_from_image(fog_img)
	Scan.tell("fog_tex", fog_tex); Scan.tell("map_size", float(D.S)); worn = ""; paved = float(Long.k(s.era))
	fogging = true
	_land()
	_season(1.0)
	_sync_sites(); _sync_items()

func h_at(p: Vector2) -> float:
	var w := 0.0; var bed := 0.0
	for o in [Vector2(-0.35, -0.35), Vector2(0.35, -0.35), Vector2(-0.35, 0.35), Vector2(0.35, 0.35)]:
		var t := Vector2i((p + o).floor()); if not sim.in_map(t): continue
		if River.full(sim, t): w += 0.25
		elif sim.beds.has(t): bed += 0.25
	return minf(-0.72 * smoothstep(0.1, 1.0, w), -0.15 * smoothstep(0.1, 0.8, w + bed))

func _land() -> void:
	var img := Image.create(D.S, D.S, false, Image.FORMAT_RGBA8)
	for y in D.S: for x in D.S: img.set_pixel(x, y, _paint(sim.ground(Vector2i(x, y)), sim.beds.has(Vector2i(x, y))))
	for t in sim.laid: if sim.ground(t) == Sim.PATH: img.set_pixel(t.x, t.y, Color(1, 0, 0, 0))
	splat_img = img; splat_tex = ImageTexture.create_from_image(img)
	for m in [ground_mat, water_mat]: m.set_shader_parameter("splat", splat_tex)
	var n := D.S * 2; hs.resize((n + 1) * (n + 1)); lands.clear(); spans.clear(); lake = null; stale.clear()
	hs.fill(0.0); var done_ := {}      # flat, but for where it is wet
	for i in sim.terrain.size():
		var t := Vector2i(i % D.S, i / D.S); if sim.terrain[i] == Sim.GRASS or not River.full(sim, t) and not sim.beds.has(t): continue
		for y in range(maxi(0, t.y * 2 - 1), mini(n, t.y * 2 + 3) + 1): for x in range(maxi(0, t.x * 2 - 1), mini(n, t.x * 2 + 3) + 1):
			var k := y * (n + 1) + x; if not done_.has(k): done_[k] = true; hs[k] = h_at(Vector2(x, y) * 0.5)
	for y in range(0, D.S, PART): for x in range(0, D.S, PART): _part(Vector2i(x, y) / PART)
	for i in sim.terrain.size(): if sim.terrain[i] == Sim.BRIDGE: _span(Vector2i(i % D.S, i / D.S))
	var out := MeshInstance3D.new(); var pm := PlaneMesh.new(); pm.size = Vector2(300, 300); out.mesh = pm; out.position = Vector3(D.S * 0.5, -0.9, D.S * 0.5); out.material_override = _flat(DARK); world.add_child(out)
	if sim.terrain.has(Sim.WATER) or sim.terrain.has(Sim.BRIDGE): _lake()
	_scenery(); if s_abroad == null: s_abroad = Abroad.new(); s_abroad.v = self; add_child(s_abroad)
	s_abroad.begin()
var s_abroad: Abroad                # everybody else, in Havoc Mode
const PART := 14
var hs := PackedFloat32Array()  # the height of the ground, every half a tile
var lands := {}                 # the ground, in parts
var stale := {}                 # parts that have been dug since they were made
var spans := {}                 # bridges
var lake: MeshInstance3D
func _paint(g: int, bed := false) -> Color:
	if bed: return Color(0.0, 0.0, 0.0, 1.0)      # bare mud
	return Color(0.9 if g == Sim.PATH else (0.30 if g == Sim.ROCK else 0.0), 1.0 if g == Sim.SAND or River.wet(g) else 0.0, 1.0 if River.wet(g) else 0.0, 0.0)
func _part(q: Vector2i) -> void:
	var n := D.S * 2; var a := q * PART * 2; var b := Vector2i(mini(n, a.x + PART * 2), mini(n, a.y + PART * 2)); var w := b.x - a.x + 1
	var ps := PackedVector3Array(); var ns := PackedVector3Array(); var ix := PackedInt32Array()
	for y in range(a.y, b.y + 1): for x in range(a.x, b.x + 1):
		var l := hs[y * (n + 1) + maxi(x - 1, 0)]; var r := hs[y * (n + 1) + mini(x + 1, n)]; var u := hs[maxi(y - 1, 0) * (n + 1) + x]; var d := hs[mini(y + 1, n) * (n + 1) + x]
		ns.append(Vector3(l - r, 1.0, u - d).normalized()); ps.append(Vector3(x * 0.5, hs[y * (n + 1) + x], y * 0.5))
	for y in b.y - a.y: for x in b.x - a.x: var i := y * w + x; ix.append_array([i, i + 1, i + w, i + 1, i + w + 1, i + w])
	var ar := []; ar.resize(Mesh.ARRAY_MAX); ar[Mesh.ARRAY_VERTEX] = ps; ar[Mesh.ARRAY_NORMAL] = ns; ar[Mesh.ARRAY_INDEX] = ix
	var m := ArrayMesh.new(); m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, ar)
	if not lands.has(q): var g := MeshInstance3D.new(); g.material_override = ground_mat; g.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; world.add_child(g); lands[q] = g
	lands[q].mesh = m
## Planks across the way it runs, and a rail wherever there is water beside it
func _span(t: Vector2i) -> void:
	if spans.has(t): spans[t].queue_free(); spans.erase(t)
	if sim.ground(t) != Sim.BRIDGE: return
	var n := Node3D.new(); n.position = Vector3(t.x + 0.5, 0, t.y + 0.5); world.add_child(n); spans[t] = n
	var m := MeshInstance3D.new(); m.mesh = Models.get_("plank"); m.rotation.y = PI / 2 if sim.turns.get(t, 0) == 0 else 0.0; n.add_child(m)
	for a in River.ROUND.slice(0, 4):
		if Span.ends(sim, t, a): var l := MeshInstance3D.new(); l.mesh = Models.get_("landing"); l.rotation.y = PI / 2 - Vector2(a).angle(); n.add_child(l)
	for a in River.ROUND.slice(0, 4): if Span.rail(sim, t, a): var r := MeshInstance3D.new(); r.mesh = Models.get_("rail"); r.rotation.y = -Vector2(a).angle(); n.add_child(r)
func _dug(e: Dictionary) -> void:
	var t: Vector2i = e.t; var n := D.S * 2; var was := splat_img.get_pixel(t.x, t.y); var bed := sim.beds.has(t); var c := _paint(e.g, bed); if not bed: c.a = was.a if not River.wet(e.g) else 0.0
	if e.g == Sim.PATH: c.r = 1.0
	splat_img.set_pixel(t.x, t.y, c); splat_tex.update(splat_img); if lake == null and (River.wet(e.g) or bed): _lake()
	for y in range(t.y * 2 - 1, t.y * 2 + 4): for x in range(t.x * 2 - 1, t.x * 2 + 4): if x >= 0 and y >= 0 and x <= n and y <= n: hs[y * (n + 1) + x] = h_at(Vector2(x, y) * 0.5)
	for y in [-2, 2]: for x in [-2, 2]: var q: Vector2i = (t + Vector2i(x, y)).clampi(0, D.S - 1) / PART; stale[q] = true
	if weeds.has(t): for q in weeds[t]: q[0].set_instance_transform(q[1], Transform3D(Basis().scaled(Vector3.ONE * 0.0001), Vector3(t.x, -9, t.y)))
	weeds.erase(t)
	for d in [Vector2i.ZERO, Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]: _span(t + d)
	burst(Vector3(t.x + 0.5, 0.1, t.y + 0.5), Color(0.45, 0.60, 0.66) if River.full(sim, t) else Color(0.42, 0.32, 0.22), 18, 2.0, 1.0, "dust")
## Trees somebody planted, each on its own so that it can grow
var young := {}
func _sprouts() -> void:
	for t in sim.saps:
		if not stands.has(t):
			var rg := RandomNumberGenerator.new(); rg.seed = hash([sim.land, t.x, t.y]); var put := {}; _add(put, "a", Vector3(t.x + 0.5 + rg.randf_range(-0.2, 0.2), 0, t.y + 0.5 + rg.randf_range(-0.2, 0.2)), rg.randf_range(0.85, 1.15), rg)
			var mm := MultiMesh.new(); mm.transform_format = MultiMesh.TRANSFORM_3D; mm.use_colors = true; mm.use_custom_data = true; mm.mesh = Models.get_("tree", [0, 1, 2, 0, 3, 4][rg.randi() % 6]); mm.instance_count = 1
			mm.set_instance_transform(0, put.a[0]); mm.set_instance_color(0, Color.WHITE); mm.set_instance_custom_data(0, Color.WHITE); var mi := MultiMeshInstance3D.new(); mi.multimesh = mm; world.add_child(mi); stands[t] = [mm, 0]
			mm.custom_aabb = AABB(put.a[0].origin - Vector3(3, 1, 3), Vector3(6, 9, 6))
		if not young.has(t): young[t] = stands[t][0].get_instance_transform(stands[t][1])
	for t in young.keys():
		if not stands.has(t): young.erase(t); continue
		var k := River.size(sim, t); var at: Transform3D = young[t]; stands[t][0].set_instance_transform(stands[t][1], Transform3D(at.basis * (0.22 + 0.78 * k), at.origin))
		if k >= 1.0: young.erase(t); sim.saps.erase(t)
func _scenery() -> void:
	young.clear(); stands.clear(); blocks.clear(); weeds.clear(); hidden = true
	for y in ceili(D.S / float(BLOCK)): for x in ceili(D.S / float(BLOCK)): blocks[Vector2i(x, y)] = true
func _lake() -> void:
		var w := MeshInstance3D.new(); var wm := PlaneMesh.new(); wm.size = Vector2(D.S, D.S); w.mesh = wm; w.position = Vector3(D.S * 0.5, -0.17, D.S * 0.5); w.material_override = water_mat; w.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; world.add_child(w)
## Trees, rocks and small green things, for one block of land. None of it is made until somebody sets eyes on it
func _grow(bq: Vector2i) -> void:
	var put := {}; var who := {}; var rg := RandomNumberGenerator.new(); rg.seed = sim.land
	var kind := FastNoiseLite.new(); kind.frequency = 0.07; kind.seed = sim.land
	for y in range(bq.y * BLOCK, mini(D.S, (bq.y + 1) * BLOCK)): for x in range(bq.x * BLOCK, mini(D.S, (bq.x + 1) * BLOCK)):
		var t := sim.ground(Vector2i(x, y)); var c := Vector3(x + 0.5, 0, y + 0.5); var bk := "%d,%d," % [x / BLOCK, y / BLOCK]; rg.seed = hash([sim.land, x, y])      # so a felled tree does not shuffle the rest
		if t == Sim.TREE:
			var k := kind.get_noise_2d(x, y); var i: int = 3 + rg.randi() % 2 if k > 0.12 else [0, 1, 2, 0][rg.randi() % 4]
			_add(put, bk + "tree%d" % i, c + Vector3(rg.randf_range(-0.22, 0.22), 0, rg.randf_range(-0.22, 0.22)), rg.randf_range(0.80, 1.22), rg); who[Vector2i(x, y)] = [bk + "tree%d" % i, put[bk + "tree%d" % i].size() - 1]
		elif t == Sim.ROCK: var j := rg.randi() % 3; _add(put, bk + "rock%d" % j, c, rg.randf_range(0.95, 1.35), rg); who[Vector2i(x, y)] = [bk + "rock%d" % j, put[bk + "rock%d" % j].size() - 1]
		elif t == Sim.GRASS:
			for q in 2: if rg.randf() < 0.75: _add(put, bk + "tuft%d" % (rg.randi() % 3), c + Vector3(rg.randf_range(-0.5, 0.5), 0, rg.randf_range(-0.5, 0.5)), rg.randf_range(0.7, 1.3), rg)
			if rg.randf() < 0.07 + 0.2 * maxf(0, kind.get_noise_2d(y * 3, x * 3)): _add(put, bk + "flower%d" % (rg.randi() % 4), c + Vector3(rg.randf_range(-0.4, 0.4), 0, rg.randf_range(-0.4, 0.4)), rg.randf_range(0.8, 1.2), rg)
	var mms := {}
	for key in put:      # in blocks, so that what is off the screen or never seen is not drawn
		var bits: PackedStringArray = key.split(","); var k := bits[2]; var small := k.begins_with("tuft") or k.begins_with("flower")
		var mm := MultiMesh.new(); mm.transform_format = MultiMesh.TRANSFORM_3D; mm.use_colors = true; mm.use_custom_data = true
		mm.mesh = Models.get_(k.substr(0, k.length() - 1), int(k[-1])); mm.instance_count = put[key].size(); mms[key] = mm
		for i in put[key].size():
			if small: var g_: Vector3 = put[key][i].origin; var gt := Vector2i(int(g_.x), int(g_.z)); if weeds.has(gt): weeds[gt].append([mm, i])
			if small: var g_: Vector3 = put[key][i].origin; var gt := Vector2i(int(g_.x), int(g_.z)); if not weeds.has(gt): weeds[gt] = [[mm, i]]
			mm.set_instance_transform(i, put[key][i]); var b := rg.randf_range(0.88, 1.1); mm.set_instance_color(i, Color.WHITE); mm.set_instance_custom_data(i, Color(b * rg.randf_range(0.94, 1.08), b, b * 0.95))
		var mi := MultiMeshInstance3D.new(); mi.multimesh = mm; world.add_child(mi)
		if small: mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF

	for w in who: stands[w] = [mms[who[w][0]], who[w][1]]

## Where everybody was before the last step. They glide from there to where they are, instead of being pulled along in jerks
var olds := {}
var olds_t := -99.0
var between := 1.0
func mark() -> void:
	olds.clear(); olds_t = sim.time
	for u in sim.all_units(): olds[u.id] = sim.bodies.at(u)
## And who has to make way for whom, for the ones that can be seen
func settle() -> void:
	var b := sim.bodies; b.s = sim; b.near_ = focus; b.reach = zoom * 0.95 + 4.0; b.ease(Sim.TICK)

## Scenery nobody has set eyes on stays put away
func _unwrap() -> void:
	hidden = false
	for q in blocks.keys():
		var on := false
		for y in range(maxi(0, q.y * BLOCK - 2), mini(D.S, (q.y + 1) * BLOCK + 2)):
			for x in range(maxi(0, q.x * BLOCK - 2), mini(D.S, (q.x + 1) * BLOCK + 2)): if sim.fog[y * D.S + x] == 1: on = true; break
			if on: break
		if on: _grow(q); blocks.erase(q)
		else: hidden = true

func _flat(c: Color) -> StandardMaterial3D:
	var m := StandardMaterial3D.new(); m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED; m.albedo_color = c; return m
func _add(p: Dictionary, k: String, at: Vector3, s: float, rg: RandomNumberGenerator) -> void:
	if not p.has(k): p[k] = []
	p[k].append(Transform3D(Basis(Vector3.UP, rg.randf() * TAU).scaled(Vector3(s, s * rg.randf_range(0.92, 1.1), s)), at))

# ------------------------------------------------------------------ keeping up with the sim

## Feet and buildings kill the grass round them.
func _wear() -> void:
	if sim.homes.size(): s_abroad.wear(); return
	var k := str(clampi(sim.era, 0, 1)); for s in sim.sites: k += "%d%s" % [s.id, s.done]
	if k == worn: return
	worn = k; var a := PackedFloat32Array(); a.resize(D.S * D.S)
	for s in sim.sites:
		var c: Vector2 = s.mid(); var hx: float = s.w * 0.5; var hy: float = s.h * 0.5; var soft: bool = s.type in D.FLAT
		for y in range(maxi(0, int(c.y - hy - 3)), mini(D.S, int(c.y + hy + 4))): for x in range(maxi(0, int(c.x - hx - 3)), mini(D.S, int(c.x + hx + 4))):
			var d := Vector2(maxf(0, absf(x + 0.5 - c.x) - hx), maxf(0, absf(y + 0.5 - c.y - 0.4) - hy)).length()
			a[y * D.S + x] = maxf(a[y * D.S + x], (1.0 if not soft else 0.55) * (1.0 - smoothstep(0.0, 1.5 if soft else 2.4, d)))
	for i in D.S * D.S: var q := splat_img.get_pixel(i % D.S, i / D.S); q.a = a[i]; splat_img.set_pixel(i % D.S, i / D.S, q)
	splat_tex.update(splat_img)
	if sim.era > 0:      # nothing grows through a proper street
		for t in weeds.keys():
			if a[t.y * D.S + t.x] < 0.4 or sim.at(t) != null and sim.at(t).type in D.PENS: continue
			for q in weeds[t]: q[0].set_instance_transform(q[1], Transform3D(Basis().scaled(Vector3.ONE * 0.0001), Vector3(t.x, -9, t.y)))
			weeds.erase(t)

func _sync_sites() -> void:
	_street()
	_wear()
	if hidden: _unwrap()
	var live := {}
	for s in (sim.sites if sim.abroad.is_empty() else sim.sites + sim.abroad):
		live[s.id] = true
		if s.type in D.WALLS: s_abroad.fence(s); continue
		var state: String = "%d%s" % [s.turn, s.tile] + ("done" if s.done else "site" if s.begun else "pegs") + str(s.style) + "/" + str(s.size) + (str(s.tiers) + s.top if s.type == "folly" else str(Stores.wall(sim, s.tile, Vector2i(s.w, s.h))[0]) if s.type == "mill" else "")
		if not builds.has(s.id):
			var n := Node3D.new(); n.position = Vector3(s.mid().x, 0, s.mid().y); add_child(n)
			builds[s.id] = {"node": n, "state": "", "type": s.type}
		var b: Dictionary = builds[s.id]
		if b.state != state:
			b.state = state; b.node.position = Vector3(s.mid().x, 0, s.mid().y); b.node.rotation.y = s.turn * PI / 2; var n0: Vector2i = s.size0()
			for c in b.node.get_children(): c.queue_free()
			var m := MeshInstance3D.new(); m.mesh = Models.get_(Home.model(s) if s.type != "folly" else "follybase", s.id); b.node.add_child(m); b["mesh"] = m
			if s.type == "folly" and s.done: _pile(s, b)
			if s.type == "hut" or s.type == "bakery" or not s.done: pass
			if not s.begun: m.visible = false; b.node.add_child(_pegs(s))
			elif not s.done:
				var f := MeshInstance3D.new(); f.mesh = Models.get_("site"); f.scale = Vector3(n0.x * 0.5, 1.0 if s.type != "field" else 0.25, n0.y * 0.5); b.node.add_child(f)
			elif s.type in ["hut", "bakery"]:
				var fl: Vector3 = {"hut": [Vector3(-0.44, 2.30, -0.32), Vector3(-0.62, 2.55, 0), Vector3(-0.70, 3.05, 0), Vector3.ZERO, Vector3.ZERO], "bakery": [Vector3(0.78, 2.52, 0.52), Vector3(0.78, 2.70, -0.10), Vector3(1.06, 3.15, -0.10), Vector3(0.86, 1.5, -0.5), Vector3.ZERO]}[s.type][s.style] if s.style >= 0 else Vector3.ZERO
				if fl != Vector3.ZERO: b.node.add_child(_smoke(fl + Vector3(0, [0.0, 0.0, 0.85][s.size], 0)))
			elif s.type == "coop":
				if not hens.any(func(h): return h.s == s.id): for i in 3: _hen(s, i)
			b.erase("wheel"); if s.type == "mill" and s.done: _wheel(s, b)
			b.erase("reek"); if s.type == "smoke" and s.done: var rk := _smoke([Vector3(0, 1.3, 0), Vector3(-0.42, 0.95, 0.40), Vector3(-0.16, 2.2, -0.16), Vector3(-0.46, 2.5, -0.18), Vector3(0.24, 3.35, -0.44), Vector3(-0.5, 1.8, -0.5), Vector3(-0.14, 1.6, -0.18)][s.style + 2]); rk.amount = 22; rk.emitting = false; b.node.add_child(rk); b["reek"] = rk
			b.erase("fun"); if s.type == "playground" and s.done: b["fun"] = Playground.fit(s, b.node)
			if s.type in D.PRETTY and s.done: var fl := MeshInstance3D.new(); b.node.add_child(fl); b["flora"] = fl; b["lv"] = -1
			if s.type == "field": var sh := MeshInstance3D.new(); b.node.add_child(sh); sh.position = Vector3(1.6, 0.05, 1.55); b["sheaf"] = sh; b["sn"] = -1
		if not s.done: b.mesh.scale.y = maxf(0.03, s.work / maxf(0.1, D.B[s.type].work))
		elif s.fell and s.down > 0: b.mesh.scale = Vector3(1, maxf(0.05, 1.0 - s.down * 0.92), 1)
		elif b.has("pop") and b.pop > 0: pass
		else: b.mesh.scale = Vector3.ONE
		if b.has("last"): b.last.scale.y = b.wide * (1.0 if not s.sow else clampf(s.hp / D.B.folly.hp, 0.06, 1.0))
		if b.has("reek"): b.reek.emitting = s.raw >= 1 and s.fell == 0
		if b.has("wheel"): b["going"] = Stores.turns(sim, s)
		if b.has("flora"):
			var lv: int = Flora.level(s.raw, sim.season()) + 10 * s.sort
			if b.lv != lv: b.lv = lv; b.flora.mesh = Flora.mesh(s.type, s.sort, lv % 10)
		if b.has("sheaf") and b.sn != mini(6, ceili(s.wheat / 5.0)): b.sn = mini(6, ceili(s.wheat / 5.0)); b.sheaf.mesh = Models.get_("sheaf") if b.sn else null; b.sheaf.scale = Vector3.ONE * (0.6 + 0.12 * b.sn)
		if s.done and s.hp < D.B[s.type].hp * 0.5 and s.type != "field" and randf() < 0.3: burst(Vector3(s.mid().x, 1.2, s.mid().y), Color(0.16, 0.14, 0.13), 3, 0.7, 1.5, "dust", 0.0)
	for id in builds.keys():
		if not live.has(id):
			builds[id].node.queue_free(); builds.erase(id)
			for h in hens.duplicate(): if h.s == id: h.node.queue_free(); hens.erase(h)

## On whichever wall has the water, whatever way the door faces
func _wheel(s: Site, b: Dictionary) -> void:
	var l: Array = Stores.wall(sim, s.tile, Vector2i(s.w, s.h)); var way: Vector2i = l[0]
	if way == Vector2i.ZERO: way = Vector2i(1, 0)
	var row: Array = Stores.along(s.tile, Vector2i(s.w, s.h), way); var mid := Vector2(row[row.size() / 2]) * 0.5 + Vector2(row[(row.size() - 1) / 2]) * 0.5 + Vector2(0.5, 0.5)
	row.sort_custom(func(x, y): return (Vector2(x) + Vector2(0.5, 0.5)).distance_to(mid) < (Vector2(y) + Vector2(0.5, 0.5)).distance_to(mid))
	for q in row: if River.full(sim, q): mid = mid.lerp(Vector2(q) + Vector2(0.5, 0.5), 0.0 if River.full(sim, row[0]) else 1.0); break
	var at := mid - Vector2(way) * 0.38 - s.mid()      # just clear of the wall, with its feet in it
	var arm := Node3D.new(); arm.position = Vector3(at.x, 0.70, at.y).rotated(Vector3.UP, -s.turn * PI / 2); arm.rotation.y = atan2(-way.y, way.x) - s.turn * PI / 2; b.node.add_child(arm)
	var m := MeshInstance3D.new(); m.mesh = Models.get_("cmwheel" if s.style == -2 else ["mwheel", "mwheel", "a2mwheel", "a3mwheel", "a4mwheel"][maxi(0, s.style)]); arm.add_child(m); b["wheel"] = m
func _rats(at: Vector2, n: int) -> void:
	for i in n:
		var m := MeshInstance3D.new(); m.mesh = Models.get_("rat"); add_child(m); var way := Vector2.from_angle(TAU * i / n + randf()); var a := at + way * 0.9; m.position = Vector3(a.x, 0.02, a.y); m.rotation.y = atan2(way.x, way.y); m.scale = Vector3.ONE * 1.15
		var to := at + way * randf_range(4.0, 6.0) + way.orthogonal() * randf_range(-1.0, 1.0)
		if sim.ground(Vector2i(to)) == Sim.WATER: m.queue_free(); continue      # they are not that keen
		var tw := create_tween(); tw.tween_interval(randf() * 0.5); tw.tween_property(m, "position", Vector3(to.x, 0.02, to.y), randf_range(1.4, 2.2)); tw.tween_property(m, "scale", Vector3.ONE * 0.01, 0.3); tw.tween_callback(m.queue_free)
## Pegs and string: where something is going to be
var string_: StandardMaterial3D
func _pegs(s: Site) -> Node3D:
	if string_ == null: string_ = StandardMaterial3D.new(); string_.albedo_color = Color(0.95, 0.88, 0.70); string_.emission_enabled = true; string_.emission = Color(0.30, 0.26, 0.18)
	var n := Node3D.new(); var x := s.size0().x * 0.5 - 0.12; var z := s.size0().y * 0.5 - 0.12
	for q in [Vector2(-x, -z), Vector2(x, -z), Vector2(x, z), Vector2(-x, z)]:
		var p := MeshInstance3D.new(); var c := CylinderMesh.new(); c.top_radius = 0.045; c.bottom_radius = 0.03; c.height = 0.55; c.radial_segments = 7; p.mesh = c; p.position = Vector3(q.x, 0.27, q.y); var w := StandardMaterial3D.new(); w.albedo_color = Color(0.42, 0.28, 0.16); p.material_override = w; n.add_child(p)
	for q in [[Vector3(0, 0.42, -z), Vector3(x * 2, 0.03, 0.03)], [Vector3(0, 0.42, z), Vector3(x * 2, 0.03, 0.03)], [Vector3(-x, 0.42, 0), Vector3(0.03, 0.03, z * 2)], [Vector3(x, 0.42, 0), Vector3(0.03, 0.03, z * 2)]]:
		var p := MeshInstance3D.new(); var c := BoxMesh.new(); c.size = q[1]; p.mesh = c; p.position = q[0]; p.material_override = string_; n.add_child(p)
	return n
## The Folly, one storey on another
func _pile(s: Site, b: Dictionary) -> void:
	var at := Vector3(0, 0, 0)
	for i in s.tiers.size():
		var m := MeshInstance3D.new(); m.mesh = Models.get_(Folly.MESH[int(s.tiers[i])]); b.wide = Folly.scale(i); m.scale = Vector3.ONE * b.wide; at += Folly.lean(s.id, i)
		m.position = at + Vector3(0, Folly.high(i), 0); m.rotation.y = Folly.twist(s.id, i); b.node.add_child(m); b["last"] = m
	if s.top == "": return
	var g := MeshInstance3D.new(); g.mesh = Models.statue(s.top); g.position = at + Vector3(0, Folly.high(s.tiers.size()), 0); g.rotation.y = 0.5
	g.scale = Vector3.ONE * {"cow": 1.15, "king": 1.35, "hen": 4.2}[s.top]; b.node.add_child(g)
## A building goes up in the new style, in a cloud of dust
## A new age: a wall of light going out over the land
var wall: MeshInstance3D
func _wave(r: float) -> void:
	var on := r < 90.0 and sim.wave >= 0
	if wall == null and on:
		wall = MeshInstance3D.new(); var c := CylinderMesh.new(); c.top_radius = 1; c.bottom_radius = 1; c.height = 1; c.cap_top = false; c.cap_bottom = false; c.radial_segments = 96; c.rings = 1; wall.mesh = c
		var m := ShaderMaterial.new(); m.shader = preload("res://shaders/wave.gdshader"); wall.material_override = m; wall.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; wall.extra_cull_margin = 60; add_child(wall)
	if wall == null: return
	wall.visible = on
	if on: wall.position = Vector3(sim.start.x, 2.0, sim.start.y); wall.scale = Vector3(maxf(r, 0.1), 4.0, maxf(r, 0.1)); wall.material_override.set_shader_parameter("tint", Long.INVENT[sim.era][3]); wall.material_override.set_shader_parameter("fade", clampf((70.0 - r) / 30.0, 0, 1)); wall.material_override.set_shader_parameter("size", r)
func remake(e: Dictionary) -> void:
	_sync_sites()
	if builds.has(e.id): builds[e.id]["pop"] = 1.0
	for i in 3: burst(Vector3(e.at.x + randf_range(-0.8, 0.8), 0.4 + i * 0.5, e.at.y + randf_range(-0.5, 0.8)), Color(0.60, 0.55, 0.48), 12, 2.2, 1.7, "dust")

func _hen(s: Site, i: int) -> void:
	var m := MeshInstance3D.new(); m.mesh = Models.get_("hen", (s.id + i) % 3); add_child(m)
	var at := s.mid() + Vector2(randf_range(-1.3, 1.3), 1.5)
	hens.append({"node": m, "s": s.id, "home": s.mid(), "to": at, "wait": randf() * 3, "yaw": randf() * TAU})
	m.position = Vector3(at.x, 0, at.y)

## A mark by the door of more and more huts, the further the village has got with what it wants to be
var street := {}
func _street() -> void:
	var want := {}; var on: Array = sim.dreamt.map(func(k): return [k, 3]); if sim.dream.size(): on.append([sim.dream.k, sim.dream.n + 1])
	if on.size():
		for s in sim.sites:
			if not s.done or s.type in D.FLAT or s.type in D.PRETTY: continue
			var q: Array = on[s.id % on.size()]; var t: Vector2i = s.tile + Vector2i(s.w, s.h)
			if (s.id * 7) % 4 > q[1] or not sim.in_map(t) or not sim.open(t) or sim.at(t) != null: continue
			want[s.id] = q[0] + "mark"
	for id in street.keys(): if want.get(id, "") != street[id].get_meta("k"): street[id].queue_free(); street.erase(id)
	for id in want:
		if street.has(id): continue
		var s := sim.site(id); var m := MeshInstance3D.new(); m.mesh = Models.get_(want[id]); m.set_meta("k", want[id]); add_child(m); street[id] = m; m.position = Vector3(s.tile.x + s.w + 0.22, 0, s.tile.y + s.h + 0.12); m.rotation.y = 0.35 * sin(id * 2.3); m.scale = Vector3.ONE * (0.92 if want[id] == "marketmark" else 1.0)
func _sync_items() -> void:
	var live := {}
	for i in sim.items:
		if not i.seen or not sim.seen(Vector2i(i.pos)): continue
		live[i.id] = true
		if not things.has(i.id):
			var m := MeshInstance3D.new(); m.mesh = Models.get_(i.t); m.position = Vector3(i.pos.x, 0, i.pos.y); m.rotation.y = 0.5; add_child(m); things[i.id] = m; m.set_meta("t", i.t)
	for id in things.keys(): if not live.has(id): things[id].queue_free(); things.erase(id)
	var here := {}
	for g in sim.graves:
		var k: int = g.get("id", 0); 
		if g.get("by", -1) >= 0: continue      # on the cart, which draws it
		here[k] = true
		var look: String = "shroud" if sim.lying(g) else ("tomb%d" % (k % 4) if g.get("s", -1) >= 0 else "grave")
		if graves_n.has(k) and graves_n[k][1] == look and Vector2(graves_n[k][0].position.x, graves_n[k][0].position.z).distance_to(g.pos) < 0.05: continue
		if graves_n.has(k): graves_n[k][0].queue_free()
		var m := MeshInstance3D.new(); m.mesh = Models.get_(look); m.position = Vector3(g.pos.x, 0, g.pos.y); m.rotation.y = 0.12 * sin(g.pos.x * 7.0) if look != "shroud" else k * 1.7; graves.add_child(m); graves_n[k] = [m, look]
	for k in graves_n.keys(): if not here.has(k): graves_n[k][0].queue_free(); graves_n.erase(k)
func _sync_wheat() -> void:
	var t: Array = [[], []]; var c: Array = [[], []]      # green shoots, then corn in the ear
	for s in (sim.sites if sim.abroad.is_empty() else sim.sites + sim.abroad.filter(func(b): return b.type == "field" and b.mid().distance_to(focus) < zoom)):
		if s.type != "field" or s.crop.size() < 16: continue
		for i in 16:
			var g: float = s.crop[i]
			if g < 0: continue
			var ear := 1 if g > 0.5 else 0
			for j in 5:
				var q: Vector2 = Vector2(s.tile) + Vector2(i % 4, i / 4) + [Vector2(0.18, 0.22), Vector2(0.68, 0.12), Vector2(0.88, 0.60), Vector2(0.36, 0.86), Vector2(0.50, 0.50)][j]
				var n := fposmod(sin(q.x * 91.0 + q.y * 47.0) * 91.0, 1.0); var k := (lerpf(0.35, 1.15, g * 2.0) if ear == 0 else lerpf(0.90, 1.05, g)) * (0.9 + 0.2 * n)
				t[ear].append(Transform3D(Basis(Vector3.UP, n * TAU).scaled(Vector3(0.95, k, 0.95)), Vector3(q.x, 0.03, q.y)))
				c[ear].append(Color(1, 1, 1) if ear == 0 else Color(0.52, 0.86, 0.50).lerp(Color(1, 1, 1), smoothstep(0.6, 1.0, g)))
	for e in 2:
		var mm := [shoots, wheat][e].multimesh as MultiMesh
		if mm.instance_count != t[e].size(): mm.instance_count = t[e].size()
		for i in t[e].size(): mm.set_instance_transform(i, t[e][i]); mm.set_instance_color(i, Color.WHITE); mm.set_instance_custom_data(i, c[e][i])

# ------------------------------------------------------------------ light and weather

func _season(k: float) -> void:
	var s := sim.season(); var part := fposmod(sim.time / (D.DAY * D.DAYS), 1.0)
	var L := [Color(0.33, 0.42, 0.16), Color(0.25, 0.34, 0.13), Color(0.52, 0.29, 0.11), Color(0.32, 0.27, 0.20)]
	var G := [Color(0.35, 0.38, 0.19), Color(0.39, 0.38, 0.20), Color(0.42, 0.36, 0.18), Color(0.38, 0.35, 0.25)]
	var nx := (s + 1) % 4; var f := smoothstep(0.75, 1.0, part) * 0.6
	leaf = leaf.lerp(L[s].lerp(L[nx], f), k); grass = grass.lerp(G[s].lerp(G[nx], f), k); snow = lerpf(snow, 0.92 if s == 3 else 0.0, k)
	dry = move_toward(dry, 0.55 if sim.era == -1 else 0.0, k * 0.2)      # the pyramid years were hot
	Scan.tell("snow", snow); Scan.tell("leaf_col", leaf.lerp(Color(0.40, 0.40, 0.17), dry * 0.6)); Scan.tell("grass_col", grass.lerp(Color(0.62, 0.52, 0.30), dry))
	Scan.leaf.set_shader_parameter("bare", 0.72 if s == 3 else (0.25 if s == 2 and part > 0.7 else 0.0))

## Halloween gets dark early
func night_k() -> float: return maxf(_night_k(), gloom)
var gloom := 0.0
## Whatever has been put up in the middle for the day
var party := Node3D.new()
var party_k := ""
var wheel: MeshInstance3D      # the cheese
var rolled := 0.0
var spin := 0.0
var bare_ := 0.0
var seen_ := Vector3.ZERO
func _feast(dt: float) -> void:
	var f := sim.feast; var up: bool = f.size() > 0 and f.at.x >= 0; gloom = move_toward(gloom, {"spook": 0.72, "newyear": 0.95}.get(f.k, 0.0) if f.size() and f.t > -4.0 else 0.0, dt * 0.25)
	if party.get_parent() == null: add_child(party); var m := MeshInstance3D.new(); party.add_child(m); var l := OmniLight3D.new(); l.omni_range = 5.0; l.position = Vector3(0, 1.0, 0.6); l.light_color = Color(1.0, 0.72, 0.38); party.add_child(l)
	var k := "%s/%s" % [f.k, f.at] if up else ""
	if k != party_k:
		if party_k != "" or up: burst(party.position if not up else Vector3(f.at.x, 0.4, f.at.y), Color(0.9, 0.8, 0.6), 18, 2.0, 1.0, "dust")
		party_k = k; party.visible = up
		if up: party.position = Vector3(f.at.x, 0, f.at.y); party.rotation.y = 0.0 if f.k == "cheese" else PI / 4; party.get_child(0).mesh = Models.get_(Feast.of(f.k).mesh); party.scale = Vector3.ONE * 0.05
	bare_ = move_toward(bare_, 1.0 if up else 0.0, dt * 0.8)
	if up: seen_ = Vector3(f.at.x, f.at.y, 3.1 if f.k == "cheese" else 2.2)
	for q in [Scan.leaf, Scan.mat]: q.set_shader_parameter("show", Vector4(seen_.x, seen_.y, seen_.z, bare_))
	if up and f.k == "cheese" and f.get("roll", false):      # and there it goes
		if wheel == null: wheel = MeshInstance3D.new(); wheel.mesh = Models.get_("cheesewheel"); add_child(wheel); rolled = f.cheese
		var was := rolled; rolled = lerpf(rolled, f.cheese, 1.0 - exp(-dt * 9.0)); var p := Fair.at(f, rolled, Fair.RING - 0.02); wheel.position = Vector3(p.x, 0.24 + (0.10 * absf(sin(rolled * 5.0)) if f.won < 0 else 0.0), p.y); spin += (rolled - was) * Fair.RING / 0.215
		var down := clampf(1.0 - (f.end + 0.5 - f.cheese) * 2.0, 0.0, 1.0) if f.won >= 0 else 0.0; wheel.basis = Basis(Vector3.UP, rolled + PI / 2) * Basis(Vector3.BACK, down * 1.35) * Basis(Vector3.RIGHT, spin); wheel.position.y -= down * 0.13
	elif wheel: wheel.queue_free(); wheel = null; spin = 0.0
	if up: party.scale = party.scale.lerp(Vector3.ONE, 1.0 - exp(-dt * 6.0)); var n := night_k(); party.get_child(1).light_energy = n * (1.6 + 0.3 * sin(clock * 9.0)) if f.k in ["xmas", "spook", "newyear"] else 0.0
const SPARK := [Color(1.0, 0.35, 0.25), Color(1.0, 0.82, 0.35), Color(0.40, 1.0, 0.50), Color(0.45, 0.70, 1.0), Color(1.0, 0.50, 0.90), Color(1.0, 1.0, 0.92), Color(0.70, 0.45, 1.0)]
func _rocket(e: Dictionary) -> void:
	var a := Vector3(e.from.x, 0.3, e.from.y); var b := Vector3(e.at.x, randf_range(2.8, 5.2), e.at.y); var c: Color = SPARK[e.c]
	shoot(a, b, Color(1.0, 0.85, 0.5) * 2.0, 0.6, 0.55, 0.0, func(): _sparks(b, c); if e.c % 2: _sparks(b, SPARK[(e.c + 3) % 7], 0.55))
## A building going up: fire, then smoke, then planks coming down all over the place
func _boom(at: Vector3, big: float) -> void:
	burst(at, Color(1.0, 0.93, 0.70), 40, 4.0, 4.6); burst(at, Color(1.0, 0.55, 0.14), 70, 7.0, 3.6); burst(at + Vector3(0, 0.8, 0), Color(1.0, 0.72, 0.25), 50, 9.5, 1.5)
	for q in 9:
		var a := q * TAU / 9.0; burst(at + Vector3(cos(a), 0.25 * (q % 4), sin(a)) * big * 0.8, [Color(0.34, 0.30, 0.27), Color(0.50, 0.42, 0.33), Color(0.24, 0.22, 0.21)][q % 3], 14, 3.6, 2.6, "dust")
	var l := OmniLight3D.new(); l.light_color = Color(1.0, 0.70, 0.35); l.omni_range = 16.0; l.light_energy = 7.0; l.position = at + Vector3(0, 2.0, 0); add_child(l); var tw := create_tween(); tw.tween_property(l, "light_energy", 0.0, 0.8); tw.tween_callback(l.queue_free)
	var wood := StandardMaterial3D.new(); wood.albedo_color = Color(0.30, 0.20, 0.12); wood.roughness = 1.0
	for q in 22:
		var m := MeshInstance3D.new(); var bm := BoxMesh.new(); bm.size = Vector3(0.07, 0.05, randf_range(0.35, 1.0)); m.mesh = bm; m.material_override = wood; add_child(m)
		var a := randf() * TAU; var far_ := randf_range(1.2, 5.0); var high := randf_range(1.6, 5.0); var d := 0.55 + high * 0.17; var spin := Vector3(randf_range(-9, 9), randf_range(-9, 9), randf_range(-9, 9)); var to := at + Vector3(cos(a) * far_, 0, sin(a) * far_)
		var fly := func(k: float) -> void: m.position = Vector3(lerpf(at.x, to.x, k), at.y * (1.0 - k) + 0.04 + high * 4.0 * k * (1.0 - k), lerpf(at.z, to.z, k)); m.rotation = spin * k * d if k < 0.98 else Vector3(0, spin.y, 0)
		fly.call(0.0); var t := create_tween(); t.tween_method(fly, 0.0, 1.0, d); t.tween_interval(randf_range(3.0, 6.0)); t.tween_property(m, "scale", Vector3.ONE * 0.01, 0.4); t.tween_callback(m.queue_free)
func _sparks(at: Vector3, c: Color, k := 1.0) -> void:
	var p := _bits(puff(true), 54, 1.7); p.one_shot = true; p.explosiveness = 0.98; p.position = at; _fade(p, Color(c, 1.0), false)
	p.direction = Vector3.UP; p.spread = 180; p.initial_velocity_min = 2.6 * k; p.initial_velocity_max = 3.3 * k; p.damping_min = 1.6; p.damping_max = 2.2; p.gravity = Vector3(0, -1.1, 0); p.scale_amount_min = 1.6; p.scale_amount_max = 3.0
	add_child(p); p.emitting = true; p.finished.connect(p.queue_free)
	var l := OmniLight3D.new(); l.light_color = c; l.omni_range = 11.0; l.light_energy = 0.8 * k; l.position = at - Vector3(0, 2.5, 0); add_child(l); var tw := create_tween(); tw.tween_property(l, "light_energy", 0.0, 0.9); tw.tween_callback(l.queue_free)
func _night_k() -> float:
	var f := sim.frac()
	return clampf(smoothstep(0.64, 0.74, f) - smoothstep(0.95, 1.0, f) * 0.85 + (1.0 - smoothstep(0.0, 0.05, f)) * 0.15, 0, 1)

func _light() -> void:
	var f := sim.frac(); var n := maxf(night_k(), Doom.gloom(sim) * 0.60)
	var a := lerpf(-0.55, 0.75, clampf(f / 0.70, 0, 1))
	var low := smoothstep(0.42, 0.66, f) * (1.0 - n) + (1.0 - smoothstep(0.0, 0.10, f)) * 0.5
	sun.rotation = Vector3(lerpf(-0.98, -0.70, low), 0.95 + a, 0)
	var day := Color(1.0, 0.95, 0.84).lerp(Color(1.0, 0.68, 0.40), low); if sim.season() == 3: day = day.lerp(Color(0.88, 0.94, 1.0), 0.5)
	sun.light_color = day.lerp(Color(0.62, 0.70, 0.90), n); var white := 0.80 if sim.season() == 3 else 1.0; sun.light_energy = lerpf(0.86, 0.46 * white, n) * white
	env.ambient_light_color = Color(0.62, 0.74, 0.90).lerp(Color(0.95, 0.70, 0.62), low * 0.6).lerp(Color(0.42, 0.48, 0.64), n); env.ambient_light_energy = lerpf(0.42, 0.46 * white, n) * white
	if sky and sky.flash > 0.0: var fl: float = sky.flash * (0.6 + 0.4 * sin(sky.flash * 40.0)); sun.light_energy += 2.6 * fl; env.ambient_light_energy += 0.9 * fl; sun.light_color = sun.light_color.lerp(Color(0.82, 0.90, 1.0), fl)
	Scan.tell("dark", n)
	env.glow_intensity = lerpf(0.45, 0.9, n)

# ------------------------------------------------------------------ every frame

func pos_of(id: int) -> Vector3:
	var p = puppets.get(id); return p.position if p else Vector3.ZERO

# ---- from 2050 the traffic is upstairs
var cars: Array = []
func _traffic(dt: float) -> void:
	var n := 0 if sim.era < 4 else clampi(sim.of("hut").size() / 3, 1, 3)
	while cars.size() > n: cars.pop_back().node.queue_free()
	while cars.size() < n:
		var m := MeshInstance3D.new(); m.mesh = Models.get_("hovercar%d" % (cars.size() % 3)); add_child(m); m.hide(); cars.append({"node": m, "a": Vector3.ZERO, "b": Vector3.ZERO, "t": -1.0 - 5.0 * cars.size(), "d": 1.0, "h": 3.0})
	for c in cars:
		var m: MeshInstance3D = c.node; c.t += dt
		if c.t < 0: continue
		if c.t >= c.d or not m.visible:
			var o := sim.sites.filter(func(q): return q.done and not q.type in D.FLAT and sim.seen(Vector2i(q.mid())))
			if o.size() < 3 or m.visible:      # parked. It folds up and goes in somebody's pocket
				m.hide(); c.t = -randf_range(4.0, 16.0); continue
			var to: Site = o[randi() % o.size()]; var from: Vector2 = o[randi() % o.size()].front(0.9, 0.5) if c.b == Vector3.ZERO else Vector2(c.b.x, c.b.z); var end := to.front(0.9, 0.5)
			if from.distance_to(end) < 5.0: c.t = -1.0; continue
			c.a = Vector3(from.x, 0.0, from.y); c.b = Vector3(end.x, 0.0, end.y); c.t = 0.0; c.d = 4.5 + from.distance_to(end) / 3.4; c.h = 4.3 + randf(); m.show()
		var k := smoothstep(0.0, 1.0, clampf((c.t - 1.6) / maxf(0.1, c.d - 3.2), 0.0, 1.0)); var up: float = smoothstep(0.0, 2.2, c.t) * smoothstep(0.0, 2.2, c.d - c.t)
		var size_ := smoothstep(0.0, 0.5, c.t) * smoothstep(0.0, 0.5, c.d - c.t); m.scale = Vector3.ONE * maxf(size_, 0.01) * 0.95
		var way: Vector3 = c.b - c.a; m.position = c.a.lerp(c.b, k) + Vector3(0, c.h * up + 0.05 * sin(clock * 3.0), 0); m.rotation = Vector3(-0.35 * (smoothstep(0.0, 1.4, c.t) - smoothstep(0.8, 2.4, c.t)) + 0.35 * (smoothstep(0.0, 1.4, c.d - c.t) - smoothstep(0.8, 2.4, c.d - c.t)), atan2(way.x, way.z), 0.10 * sin(clock * 1.3))
func refresh(dt: float, gs: float) -> void:
	for q in stale.keys(): stale.erase(q); _part(q); break      # one a frame is plenty
	_falls(dt * maxf(gs, 0.0))
	if sim == null: return
	_feast(dt * maxf(gs, 0.0)); sky.step(dt, gs)
	for id in builds: if builds[id].has("wheel") and builds[id].get("going", false) and is_instance_valid(builds[id].wheel): builds[id].wheel.rotation.x += dt * maxf(gs, 0.0) * 0.95
	clock += dt * (0.4 + 0.6 * minf(gs, 2.0)) if gs > 0 else dt * 0.4
	Scan.tell("wind", clock)
	var reach := (sim.time - sim.wave) * Long.SWEEP if sim.wave >= 0 else 1e9; _wave(reach)
	if paved != Long.k(sim.era): paved = move_toward(paved, Long.k(sim.era), dt * maxf(gs, 0.2) * 0.05)
	ground_mat.set_shader_parameter("paved", paved)
	turn_ += 1; var on_ := is_inside_tree(); var screen_ := get_viewport().get_visible_rect().grow(90) if on_ else Rect2()
	slow -= dt
	if slow <= 0: slow = 0.25; _sprouts(); _sync_sites(); _sync_items(); _sync_wheat(); _season(0.06)
	_light(); _fog(dt); _traffic(dt * maxf(gs, 0.0)); s_abroad.step(dt)
	var riding := {}      # who is on what in the playgrounds
	for u in sim.units: if u.anim == "ride" and u.alive and u.task.has("on"): riding.get_or_add(u.task.b, {})[int(u.task.slot)] = u.task
	for id in builds: if builds[id].has("fun"): Playground.sway(builds[id].fun, riding.get(id, {}), sim.time, dt * maxf(gs, 0.0))
	var live := {}; var smooth: bool = sim.time - olds_t < Sim.TICK * 1.5 and sim.time >= olds_t
	for u in sim.all_units():
		if not u.alive: continue
		if u.kind in ["nest", "crypt", "camp"]:
			if not puppets.has(u.id):
				var m := MeshInstance3D.new(); m.mesh = Models.get_(u.kind); m.position = Vector3(u.pos.x, 0, u.pos.y); m.rotation.y = 0.35; add_child(m); puppets[u.id] = m
			live[u.id] = true; puppets[u.id].visible = sim.seen(Vector2i(u.pos))
			puppets[u.id].scale = Vector3.ONE * (1.0 + u.hit * 0.3)
			continue
		live[u.id] = true; var e: int = sim.era if u.pos.distance_to(sim.start) < reach else maxi(Long.FIRST, sim.era - 1); Puppet.era = Long.k(e); Puppet.ago = mini(0, e)
		var p: Puppet = puppets.get(u.id)
		if p == null:
			p = Puppet.new(); add_child(p); puppets[u.id] = p; p.build(u); p.position = Vector3(u.pos.x, 0, u.pos.y)
		elif p.sig != Puppet.signature(u): p.build(u)
		var to := Vector3(u.pos.x, 0, u.pos.y)
		var now: Vector2 = sim.bodies.at(u); to = Vector3(now.x, 0, now.y)
		if smooth and olds.has(u.id) and olds[u.id].distance_squared_to(now) < 1.5: var g := olds[u.id].lerp(now, between) as Vector2; to = Vector3(g.x, 0, g.y)
		p.ride = []
		if u.anim == "ride" and u.task.has("on") and builds.has(u.task.b) and builds[u.task.b].has("fun"):
			var b: Dictionary = builds[u.task.b]; var q := Playground.seat(b.fun, u.task, sim.time); p.ride = q.duplicate(); p.ride[1] += b.node.rotation.y; var k := smoothstep(0.0, 1.0, clampf(minf(sim.time - u.task.on, u.task.off - sim.time) / 0.5, 0.0, 1.0))
			to = Vector3(u.pos.x, 0, u.pos.y).lerp(b.node.position + q[0].rotated(Vector3.UP, b.node.rotation.y) - Vector3(0, p.hip(), 0) * (1.0 if q[3] in ["swing", "seesaw", "whee"] else 0.0), k) + Vector3(0, 0.35 * sin(PI * k), 0)
		p.position = to if p.position.distance_to(to) > 3 else p.position.lerp(to, 1.0 - exp(-dt * 45.0))
		p.visible = u.inside < 0 and (u.kind == "folk" and u.team < 0 or sim.seen(Vector2i(u.pos)))
		p.due += dt
		if p.visible and (screen_.has_point(cam.unproject_position(p.position)) if on_ else true) and (p.due > 0.03 or (turn_ + u.id) % 2 == 0):      # arms and legs thirty times a second will do, and only where they can be seen
			if p.due > 0.3: p.strike = 0.0; p.pop = 0.0      # that blow is long over
			if p.due > 0.1: p.due = 0.1; p.was = Vector3.INF
			p.animate(u, p.due, gs); p.due = 0.0
		var fly_ := Doom.height(sim, u) if sim.fly.size() else 0.0
		if fly_ > 0.0: p.position.y = lerpf(p.position.y, fly_, 1.0 - exp(-dt * 12.0)); p.rotation.x = sin(clock * 2.3 + u.id) * 0.8; p.rotation.z = cos(clock * 1.9 + u.id) * 0.7
		elif p.rotation.x != 0.0 or p.rotation.z != 0.0: p.rotation.x = 0.0; p.rotation.z = 0.0
	for id in puppets.keys():
		if not live.has(id): puppets[id].queue_free(); puppets.erase(id)
	Puppet.era = Long.k(sim.era); Puppet.ago = mini(0, sim.era)
	for i in rings.size():
		var on: bool = i < picked.size() and puppets.has(picked[i]) and puppets[picked[i]].visible
		rings[i].visible = on
		if on: rings[i].position = puppets[picked[i]].position + Vector3(0, 0.05, 0); rings[i].scale = Vector3.ONE * (0.85 + 0.05 * sin(clock * 5.0)); rings[i].scale.y = 0.4
	for id in things: if things[id].get_meta("t") in ["teapot", "shovel", "crown", "cheese"]: things[id].rotation.y += dt; things[id].position.y = 0.12 + 0.08 * sin(clock * 2.0)
	for h in hens:
		if gs <= 0: break
		h.wait -= dt * gs
		var p2 := Vector2(h.node.position.x, h.node.position.z)
		var prey: Site = sim.site(sim.hex.get("at", -1)) if sim.hex.get("k", "") == "eggs" else null
		if prey and h.get("on", -1) != prey.id: h["on"] = prey.id; h.wait = 0
		elif prey == null and h.get("on", -1) >= 0: h["on"] = -1; h.wait = 0
		if prey and h.wait <= 0: h.to = Vector2(prey.door()) + Vector2(randf_range(-0.9, 1.9), randf_range(0.1, 1.1)); h.wait = randf_range(1.0, 2.5)
		if h.wait <= 0: h.to = h.home + Vector2(randf_range(-1.8, 1.8), randf_range(1.1, 2.1)); h.wait = randf_range(1.5, 5)
		if p2.distance_to(h.to) > 0.06:
			var d2: Vector2 = (h.to - p2).normalized(); p2 += d2 * minf(dt * gs * (0.9 if h.get("on", -1) < 0 and p2.distance_to(h.home) < 4.0 else 3.4), p2.distance_to(h.to)); h.yaw = lerp_angle(h.yaw, atan2(d2.x, d2.y), 0.2); h.node.rotation = Vector3(0.10 * sin(clock * 32.0), h.yaw, 0.17 * sin(clock * 16.0)); h.node.position = Vector3(p2.x, absf(sin(clock * 16.0)) * 0.04, p2.y)
		else: h.node.rotation.x = maxf(0, sin(clock * 6.0 + h.home.x + h.yaw)) * 0.7
	for b in builds.values():
		if b.get("rock", 0.0) > 0:      # if this hut is rocking
			var r0: float = b.rock; b.rock -= dt; b.mesh.rotation.z = sin(b.rock * 23.0) * 0.022 if b.rock > 0 else 0.0; b.mesh.position.y = absf(sin(b.rock * 23.0)) * 0.03 if b.rock > 0 else 0.0
			if int(r0 * 2.0) != int(b.rock * 2.0): burst(b.node.position + Vector3(-0.44, 2.4, -0.32), Color(0.85, 0.30, 0.25), 3, 0.7, 1.2, "dot", 0.0)
		if b.get("pop", 0.0) > 0: b.pop -= dt * 2.2; var k: float = 1.0 - b.pop; var e := 1.0 + sin(k * PI * 2.5) * (1.0 - k) * 0.22; b.mesh.scale = Vector3(2.0 - e, e, 2.0 - e)
	for s in shots.duplicate():
		s.t += dt * 1.0 / s.d
		s.node.position = s.a.lerp(s.b, minf(s.t, 1.0)) + Vector3(0, sin(minf(s.t, 1.0) * PI) * s.arc, 0)
		if s.t >= 1: s.node.queue_free(); shots.erase(s); s.end.call()
	_camera(dt)

func _camera(dt: float) -> void:
	want_focus = want_focus.clamp(Vector2(3, 3), Vector2(D.S - 3, D.S - 3))
	focus = focus.lerp(want_focus, 1.0 - exp(-dt * 11.0)); zoom = lerpf(zoom, want_zoom, 1.0 - exp(-dt * 10.0)); shake = maxf(0, shake - dt * 1.6)
	var pitch := lerpf(0.60, 0.72, clampf((zoom - 18.0) / 34.0, 0, 1))
	var dir := Vector3(sin(PI / 4) * cos(pitch), sin(pitch), cos(PI / 4) * cos(pitch))
	cam.position = Vector3(focus.x, 0.4, focus.y) + dir * zoom
	cam.look_at(Vector3(focus.x, 0.4, focus.y))
	cam.near = maxf(1.0, zoom - 26.0); cam.far = zoom + 46.0
	var hh := tan(deg_to_rad(cam.fov * 0.5)) * zoom * 2.0
	cam.position += cam.basis.x * (shift.x * hh + randf_range(-1, 1) * shake * 0.15) - cam.basis.y * (shift.y * hh + randf_range(-1, 1) * shake * 0.15)
	sun.directional_shadow_max_distance = zoom + 20.0

func _fog(dt: float) -> void:
	if sim.fog_dirty: fogging = true; fog_look = true; sim.fog_dirty = false
	if not fogging: return
	if D.S > 60:      # a big map takes this in slower steps
		fog_t += dt; if fog_t < 0.08: return
		dt = fog_t; fog_t = 0.0
	if fog_look: fog_look = false; _lift()
	for i in lifting.keys():
		fog_now[i] = minf(1.0, fog_now[i] + dt * 2.2); fog_b[i] = int(fog_now[i] * 255)
		if fog_now[i] >= 1.0: lifting.erase(i)
	fog_img.set_data(D.S, D.S, false, Image.FORMAT_L8, fog_b); fog_tex.update(fog_img)
	fogging = lifting.size() > 0
var fog_b := PackedByteArray()
var fog_look := false
var lifting := {}                # which squares are still coming out of the mist
func _lift() -> void:
	var n: int = D.S; var f: PackedByteArray = sim.fog
	for y in range(1, n - 1):
		var a := y * n; if f.find(1, a) >= a + n: continue
		for i in range(a + 1, a + n - 1): if f[i] == 1 and fog_b[i] < 255 and not lifting.has(i): lifting[i] = true

func ground_at(screen: Vector2) -> Vector2:
	var o := cam.project_ray_origin(screen); var d := cam.project_ray_normal(screen)
	var k := -o.y / d.y
	return Vector2(o.x + d.x * k, o.z + d.z * k)
func on_screen(p: Vector3) -> Vector2: return cam.unproject_position(p)

func _fell(e: Dictionary) -> void:
	if not stands.has(e.t): return
	var s: Array = stands[e.t]; stands.erase(e.t); var at: Transform3D = s[0].get_instance_transform(s[1])
	s[0].set_instance_transform(s[1], Transform3D(Basis().scaled(Vector3.ONE * 0.0001), at.origin - Vector3(0, 9, 0)))
	var g := splat_img.get_pixel(e.t.x, e.t.y); splat_img.set_pixel(e.t.x, e.t.y, Color(0.0, g.g, g.b, g.a)); splat_tex.update(splat_img)
	if e.kind == "stone": burst(at.origin + Vector3(0, 0.4, 0), Color(0.5, 0.49, 0.47), 26, 2.6, 1.6, "dust"); return
	var m := MeshInstance3D.new(); m.mesh = s[0].mesh; m.transform = at; world.add_child(m)
	falling.append({"n": m, "at": at, "t": 0.0, "axis": Vector3(e.dir.y, 0, -e.dir.x).normalized(), "dir": Vector3(e.dir.x, 0, e.dir.y)})
func _falls(dt: float) -> void:
	for f in falling.duplicate():
		if not is_instance_valid(f.n): falling.erase(f); continue
		var was: float = f.t; f.t += dt
		f.n.transform = Transform3D(Basis(f.axis, minf(f.t * f.t * 1.7, 1.46)) * f.at.basis, f.at.origin - Vector3(0, maxf(0, f.t - 1.7) * 0.7, 0))
		if was < 0.93 and f.t >= 0.93: for i in 3: burst(f.at.origin + f.dir * (0.6 + i * 0.7) + Vector3(0, 0.2, 0), Color(0.42, 0.40, 0.24), 8, 1.8, 1.2, "dust")
		if f.t > 2.8: f.n.queue_free(); falling.erase(f)

func show_ghost(type: String, tile: Vector2i, ok: bool, turn := 0) -> void:
	ghost.visible = type != ""
	if type == "": return
	ghost.mesh = Models.get_(Long.model(type, sim.era)); ghost.material_override = ghost_mat
	var n := Site.span(type, turn); ghost.position = Vector3(tile.x + n.x * 0.5, 0.03, tile.y + n.y * 0.5); ghost.rotation.y = turn * PI / 2
	ghost_mat.set_shader_parameter("ghost_col", Color(0.45, 1.0, 0.45) if ok else Color(1.0, 0.25, 0.2))

# ------------------------------------------------------------------ sparkle

static var soft := {}
## a soft round sprite that always faces you; bright ones add light
static func puff(bright: bool) -> Mesh:
	if not soft.has(bright):
		var g := Gradient.new(); g.set_color(0, Color(1, 1, 1, 1.0 if bright else 0.55)); g.set_color(1, Color(1, 1, 1, 0)); g.add_point(0.45, Color(1, 1, 1, 0.5 if bright else 0.30))
		var tx := GradientTexture2D.new(); tx.gradient = g; tx.fill = GradientTexture2D.FILL_RADIAL; tx.fill_from = Vector2(0.5, 0.5); tx.fill_to = Vector2(1.0, 0.5); tx.width = 64; tx.height = 64
		var m := StandardMaterial3D.new(); m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED; m.albedo_texture = tx; m.vertex_color_use_as_albedo = true; m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA; m.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES; m.billboard_keep_scale = true; m.cull_mode = BaseMaterial3D.CULL_DISABLED
		if bright: m.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
		var q := QuadMesh.new(); q.size = Vector2(0.16, 0.16) if bright else Vector2(0.5, 0.5); q.material = m; soft[bright] = q
	return soft[bright]
func _bits(mesh: Mesh, n: int, life: float) -> CPUParticles3D:
	var p := CPUParticles3D.new(); p.mesh = mesh; p.amount = n; p.lifetime = life; p.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return p
func _fade(p: CPUParticles3D, c: Color, grow: bool) -> void:
	var g := Gradient.new(); g.set_color(0, Color(c, 0.0)); g.set_color(1, Color(c, 0.0)); g.add_point(0.12, c); g.add_point(0.45, Color(c, c.a * 0.7)); p.color_ramp = g
	var k := Curve.new(); k.max_value = 3.0; k.add_point(Vector2(0, 0.5)); k.add_point(Vector2(1, 2.4 if grow else 0.4)); p.scale_amount_curve = k
func _smoke(at: Vector3) -> CPUParticles3D:
	var p := _bits(puff(false), 14, 4.5); p.position = at; p.direction = Vector3(0.25, 1, 0); p.spread = 7; p.gravity = Vector3(0.10, 0.03, 0.04); p.initial_velocity_min = 0.30; p.initial_velocity_max = 0.42; p.scale_amount_min = 0.5; p.scale_amount_max = 0.8; p.preprocess = 4.0
	_fade(p, Color(0.52, 0.51, 0.50, 0.42), true); return p
func burst(at: Vector3, col: Color, n := 14, speed := 2.4, size := 1.0, kind := "dot", up := 1.0) -> void:
	var dust: bool = kind == "dust"
	var p := _bits(puff(not dust) if kind != "coin" else Models.get_("coin"), n, 0.9 if not dust else 1.3); p.one_shot = true; p.explosiveness = 0.92; p.position = at
	if kind == "coin": p.scale_amount_curve = null
	else: _fade(p, Color(col, 0.55 if dust else 0.9), dust)
	p.direction = Vector3.UP; p.spread = 70 if up == 1.0 else 25; p.initial_velocity_min = speed * 0.5; p.initial_velocity_max = speed; p.gravity = Vector3(0, (-4.0 if not dust else -0.6) if up == 1.0 else 0.6, 0); p.scale_amount_min = size * 0.6; p.scale_amount_max = size * 1.3
	if dust: p.damping_min = 2.0; p.damping_max = 3.0
	add_child(p); p.emitting = true; p.finished.connect(p.queue_free)
## Water, or most of it, from here to there
func spray(a: Vector3, b: Vector3, n: int, wide: float, size: float, life := 0.55) -> void:
	var p := _bits(puff(true), n, life); p.one_shot = true; p.explosiveness = 0.75; p.position = a; _fade(p, Color(0.72, 0.83, 0.92, 0.55), true)
	var w := (b - a) / life + Vector3(0, 4.0 * life, 0); p.gravity = Vector3(0, -8.0, 0); p.direction = w.normalized(); p.spread = wide; p.initial_velocity_min = w.length() * 0.9; p.initial_velocity_max = w.length() * 1.06; p.scale_amount_min = size * 0.5; p.scale_amount_max = size
	add_child(p); p.emitting = true; p.finished.connect(p.queue_free)
	if n > 12: get_tree().create_timer(life).timeout.connect(func(): burst(b, Color(0.84, 0.86, 0.88), 12, 1.4, 1.8, "dust", 0.0))
func shoot(a: Vector3, b: Vector3, col: Color, size: float, d: float, arc: float, end: Callable) -> void:
	var m := MeshInstance3D.new(); m.mesh = Models.get_("dot"); m.scale = Vector3.ONE * size; m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var mt := StandardMaterial3D.new(); mt.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED; mt.albedo_color = col; mt.emission_enabled = true; mt.emission = col; m.material_override = mt
	add_child(m); m.position = a; shots.append({"node": m, "a": a, "b": b, "t": 0.0, "d": maxf(0.05, d), "arc": arc, "end": end})

func event(e: Dictionary) -> void:
	var v3 := func(p: Vector2, y := 0.6) -> Vector3: return Vector3(p.x, y, p.y)
	match e.e:
		"placed": pass
		"arrow", "turf", "rout", "bell": s_abroad.event(e)
		"chop":
			if sim.seen(e.t): burst(v3.call(e.at, 0.5), Color(0.72, 0.55, 0.32) if e.kind == "wood" else Color(0.55, 0.54, 0.52), 5, 1.6, 0.6, "dust")
		"span": for t in e.ts: _span(t)
		"felled": _fell(e)
		"dug": _dug(e)
		"spade": burst(v3.call(e.at, 0.15), Color(0.40, 0.29, 0.19) if not e.k in ["bridge", "down"] else Color(0.72, 0.55, 0.32), 5, 1.5, 0.6, "dust")
		"rock": if builds.has(e.b): builds[e.b]["rock"] = 7.0
		"built": burst(v3.call(e.at, 0.5), Color(0.95, 0.88, 0.7), 16, 2.0, 1.0, "dust"); if builds.has(e.id): builds[e.id]["pop"] = 1.0
		"flirt": burst(v3.call(e.at, 1.25), Color(0.90, 0.36, 0.42), 7 if e.keen else 3, 0.6, 1.0, "dot", 0.0)
		"poof": burst(v3.call(e.at, 0.4), Color(0.82, 0.70, 0.42), 26, 2.2, 0.9, "dust")
		"rice": for i in 4: burst(v3.call(e.at + Vector2(randf_range(-0.8, 0.8), randf_range(-0.4, 0.8)), 1.6), [Color(1, 0.97, 0.88), Color(0.96, 0.55, 0.62), Color(1, 0.90, 0.60), Color(1, 1, 1)][i], 26, 2.6, 0.8, "dot")
		"splat": burst(v3.call(e.at, 1.1), [Color(0.72, 0.08, 0.05), Color(0.85, 0.70, 0.25), Color(0.35, 0.55, 0.15)][e.n % 3], 12, 1.5, 0.9)
		"nab": burst(v3.call(e.at, 0.5), Color(0.55, 0.48, 0.38), 16, 2.2, 1.6, "dust")
		"spark": burst(v3.call(e.at, 0.25), Color(1.0, 0.78, 0.30), 7, 1.8, 0.5)
		"boom":
			shake = 1.6; _boom(v3.call(e.at, 0.6), e.big)
		"rocket": _rocket(e)
		"rats": _rats(e.at, e.n)
		"zeus": sky.bolt(e.at, e.y); shake = maxf(shake, 0.7)
		"flash": sky.flash = maxf(sky.flash, 0.55)
		"lift": sky.lift(e)
		"quake":
			shake = maxf(shake, 0.4 + 1.1 * e.k)
			for i in 3: var q: Vector2 = sim.start + Vector2(randf_range(-9, 9), randf_range(-9, 9)); burst(v3.call(q, 0.1), Color(0.46, 0.38, 0.29), 10, 1.4, 1.8, "dust")
		"split": burst(v3.call(e.at, 0.2), Color(0.36, 0.27, 0.18), 26, 3.0, 2.2, "dust"); shake = maxf(shake, 0.8)
		"alight": burst(v3.call(e.at, 1.2), Color(1.0, 0.5, 0.12), 30, 3.0, 2.0)
		"hiss": for i in 3: burst(v3.call(e.at + Vector2(randf_range(-0.6, 0.6), 0), 1.0), Color(0.80, 0.82, 0.84), 16, 1.6, 2.6, "dust", 0.0)
		"douse": spray(v3.call(e.at, 0.9), v3.call(e.to, 1.0), 26, 9.0, 0.9)
		"jet": spray(v3.call(e.at, 1.15), v3.call(e.to, 1.5), 12, 3.0, 0.75); if randf() < 0.12: burst(v3.call(e.to, 1.5), Color(0.84, 0.86, 0.88), 12, 1.4, 1.8, "dust", 0.0)
		"beat": burst(v3.call(e.at.lerp(e.to, 0.5), 0.5), Color(0.25, 0.22, 0.20), 7, 1.2, 1.2, "dust")
		"dip": burst(v3.call(e.at, 0.3), Color(0.55, 0.75, 0.90), 9, 1.6, 0.8)
		"whisk": burst(v3.call(e.at, 0.3), Color(0.50, 0.42, 0.32), 16, 2.4, 1.6, "dust")
		"bump": burst(v3.call(e.at, 0.2), Color(0.50, 0.42, 0.32), 22, 2.6, 1.8, "dust"); shake = maxf(shake, 0.25)
		"merry": burst(v3.call(e.at, 1.2), Color(1.0, 0.86, 0.55), 10, 1.0, 1.0, "dot", 0.0)
		"hearts": burst(v3.call(e.at, 1.0), Color(0.85, 0.30, 0.25), 9, 0.9, 1.0, "dot", 0.0)
		"born": burst(v3.call(e.at, 0.8), Color(1, 0.78, 0.5), 12, 1.2, 1.0, "dot", 0.0)
		"trip": burst(v3.call(e.at, 0.2), Color(0.55, 0.42, 0.28), 14, 1.4, 1.0, "dust")
		"champ": burst(v3.call(e.at, 1.0), Color(1.0, 0.78, 0.25), 40, 3.4)
		"trained", "fenced": burst(v3.call(e.at, 0.8), Color(1, 0.88, 0.35), 16, 2.6)
		"pay": burst(v3.call(e.at, 0.9), Color.WHITE, 1 + mini(3, e.n / 5), 1.6, 1.0, "coin")
		"strike":
			var a = puppets.get(e.id); var b = puppets.get(e.to)
			if a is Puppet: a.strike = 1.0
			if e.zap and a and b: shoot(a.position + Vector3(0, 1.0, 0), b.position + Vector3(0, 0.6, 0), Color(0.6, 0.9, 1.0) * 2.0, 1.1, 0.25, 0.2, func(): burst(b.position + Vector3(0, 0.6, 0) if is_instance_valid(b) else Vector3.ZERO, Color(0.6, 0.9, 1.0), 6))
		"hurt": var p = puppets.get(e.id); if p is Puppet: p.pop = 1.0; if sim.seen(Vector2i(e.at)): burst(v3.call(e.at), Color(0.42, 0.05, 0.04), 7, 1.6, 0.35, "dust")
		"die":
			if sim.seen(Vector2i(e.at)):
				burst(v3.call(e.at), Color(0.45, 0.38, 0.30), 14, 1.6, 0.9, "dust")
				if e.kind in ["giant", "nest", "crypt", "camp"]: shake = 1.0; burst(v3.call(e.at, 1.0), Color(0.5, 0.42, 0.33), 40, 4.0, 2.4, "dust")
		"trap": burst(v3.call(e.at, 0.2), Color(1, 0.4, 0.2), 24, 3.5, 1.2); shake = 0.4
		"thump": burst(v3.call(e.at, 0.6), Color(0.5, 0.42, 0.32), 10, 1.8, 1.2, "dust"); shake = maxf(shake, 0.25)
		"ruin": burst(v3.call(e.at, 0.5), Color(0.48, 0.43, 0.36), 34, 2.8, 2.0, "dust"); shake = 0.5
		"spell":
			var a: Vector3 = v3.call(e.from, 1.6); var b: Vector3 = v3.call(e.at, 0.4)
			match e.s:
				"fire": shoot(a, b, Color(1.0, 0.45, 0.1) * 2.0, 3.0, 0.35, 1.4, func(): burst(b, Color(1.0, 0.5, 0.12), 44, 5.5, 2.8); burst(b, Color(1.0, 0.85, 0.3), 20, 3.5, 2.0); shake = 0.55)
				"smite": shoot(b + Vector3(0, 9, 0), b, Color(1, 0.95, 0.6) * 2.0, 3.0, 0.18, 0, func(): burst(b, Color(1, 0.95, 0.55), 40, 5.0, 2.0); shake = 0.4)
				"see": for i in 10: var q := Vector2.from_angle(i * TAU / 10) * 4.0; burst(b + Vector3(q.x, 0.3, q.y), Color(0.5, 1.0, 0.75), 5, 2.0)
				"cow": burst(b, Color(0.8, 0.6, 1.0), 40, 3.6, 2.2)
				"heal": burst(b, Color(0.5, 1.0, 0.5), 26, 2.2, 1.3, "dot", 0.0)
				"bless": burst(a, Color(1, 0.9, 0.5), 40, 4.0, 1.4)
