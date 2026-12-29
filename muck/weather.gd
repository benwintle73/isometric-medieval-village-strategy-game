class_name Weather
extends Node3D
## What Doom looks like: flames, lightning, and the thing in the middle of the village going round
var v: View
var flash := 0.0
var funnel: Node3D
var skins: Array = []
var dirt: CPUParticles3D
var bits: Array = []
var up: Array = []      # buildings on their way
var t := 0.0
var rift: MeshInstance3D
var torn := ""
func step(dt: float, gs: float) -> void:
	var s := v.sim; var g := dt * maxf(gs, 0.0); t += g; flash = maxf(0.0, flash - dt * 3.2)
	for id in v.builds:
		var b: Dictionary = v.builds[id]; var o: Site = s.site(id); var n: float = o.fire if o else 0.0
		if n > 0.0 and not b.has("blaze"): b["blaze"] = _blaze(o, b.mesh.mesh if is_instance_valid(b.get("mesh")) else null, b.node.rotation.y); add_child(b.blaze); b["glow"] = 0.0
		if not b.has("blaze"): continue
		var f: Node3D = b.blaze; b.glow = move_toward(b.glow, n, dt * 0.8); f.visible = b.glow > 0.02
		if f.visible:
			var k: float = b.glow; for p in f.get_children():
				if p is CPUParticles3D: var sm: bool = p.has_meta("smoke"); p.speed_scale = maxf(gs, 0.0) * 1.0 if gs <= 1.0 else 1.0; p.scale_amount_min = (1.3 + 2.0 * k) * (0.6 if sm else 1.0); p.scale_amount_max = p.scale_amount_min * 1.7; p.initial_velocity_max = (0.7 + 1.7 * k) * (1.2 if sm else 1.0); p.emitting = n > 0.0
				elif p is OmniLight3D: p.light_energy = k * (2.6 + 0.7 * sin(t * 17.0 + id) + 0.5 * sin(t * 29.0))
		if n <= 0.0 and b.glow <= 0.02: f.queue_free(); b.erase("blaze")
	_spin(s, dt, g); _rift(s)
	for q in up.duplicate():
		q.t += g; var c: Vector2 = s.doom.get("at", q.at); var a: float = q.a + q.t * 3.4; var k: float = clampf(q.t / 5.5, 0.0, 1.0); var r := lerpf(0.4, 3.4, k); var to := Vector3(c.x + cos(a) * r, k * k * 13.0 + minf(q.t, 1.0) * 0.8, c.y + sin(a) * r)
		q.n.position = q.n.position.lerp(to, minf(1.0, dt * 4.0)); q.n.rotation = Vector3(sin(q.t * 1.7) * 0.7 * k, q.y + q.t * 2.6, cos(q.t * 1.3) * 0.7 * k); q.n.scale = Vector3.ONE * (1.0 - smoothstep(0.75, 1.0, k))
		if k >= 1.0: q.n.queue_free(); up.erase(q)
func clear() -> void:
	for c in get_children(): c.queue_free()
	funnel = null; skins.clear(); bits.clear(); up.clear(); flash = 0.0; rift = null; torn = ""
## Where the ground came apart: black in the middle, torn earth either side, until it is filled in or it rains
func _rift(s: Sim) -> void:
	var on: Array = s.doom.get("split", {}).keys().filter(func(q): return s.beds.has(q) and not River.full(s, q)); var now := str(on)
	if now == torn: return
	torn = now
	if rift: rift.queue_free(); rift = null
	if on.is_empty(): return
	var r := RandomNumberGenerator.new(); r.seed = 7; var runs: Array = [[]]
	for q in on:
		if runs[-1].size() and absi(runs[-1][-1].x - q.x) + absi(runs[-1][-1].y - q.y) > 2: runs.append([])
		runs[-1].append(q)
	var st := SurfaceTool.new(); st.begin(Mesh.PRIMITIVE_TRIANGLES); st.set_normal(Vector3.UP)
	for run in runs:
		var p := PackedVector2Array(); var c: Array = run.map(func(q): return Vector2(q) + Vector2(0.5, 0.5)); var d: Vector2 = (c[-1] - c[0]).normalized() if c.size() > 1 else Vector2(0.7, 0.7)
		c.push_front(c[0] - d * 0.7); c.push_back(c[-1] + d * 0.7)
		for i in c.size() - 1: for k in 4: p.append((c[i] as Vector2).lerp(c[i + 1], k / 4.0) + Vector2(r.randf_range(-0.13, 0.13), r.randf_range(-0.13, 0.13)))
		p.append(c[-1]); var n := p.size(); var rows: Array = []
		for i in n:
			var side: Vector2 = (p[mini(i + 1, n - 1)] - p[maxi(i - 1, 0)]).normalized().orthogonal(); var w: float = minf(1.0, minf(i, n - 1 - i) / 3.5); var a: float = w * r.randf_range(0.10, 0.26); var b: float = w * r.randf_range(0.10, 0.26); var row: Array = []
			for e in [[-a - w * r.randf_range(0.18, 0.36), 0.01, Color(0.34, 0.25, 0.16, 0.0)], [-a - 0.05 * w, 0.10 * w, Color(0.40, 0.30, 0.20)], [-a, 0.03, Color(0.12, 0.08, 0.05)], [-a * 0.55, 0.0, Color(0.015, 0.01, 0.01)], [b * 0.55, 0.0, Color(0.015, 0.01, 0.01)], [b, 0.03, Color(0.12, 0.08, 0.05)], [b + 0.05 * w, 0.10 * w, Color(0.40, 0.30, 0.20)], [b + w * r.randf_range(0.18, 0.36), 0.01, Color(0.34, 0.25, 0.16, 0.0)]]:
				var o: Vector2 = p[i] + side * e[0]; row.append([Vector3(o.x, v.h_at(o) + 0.035 + e[1], o.y), e[2]])
			rows.append(row)
		for i in n - 1: for j in 7: for q in [[i, j], [i, j + 1], [i + 1, j], [i, j + 1], [i + 1, j + 1], [i + 1, j]]: st.set_color(rows[q[0]][q[1]][1]); st.add_vertex(rows[q[0]][q[1]][0])
	var m := StandardMaterial3D.new(); m.vertex_color_use_as_albedo = true; m.vertex_color_is_srgb = true; m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA; m.cull_mode = BaseMaterial3D.CULL_DISABLED; m.roughness = 1.0; m.metallic_specular = 0.0
	rift = MeshInstance3D.new(); rift.mesh = st.commit(); rift.material_override = m; rift.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; add_child(rift)
## Out of the walls and the roof, wherever those happen to be: the points come off the building itself
func _blaze(o: Site, mesh: Mesh, yaw: float) -> Node3D:
	var n := Node3D.new(); n.position = Vector3(o.mid().x, 0.0, o.mid().y); n.rotation.y = yaw; var pts := PackedVector3Array(); var top := 1.0; var all := PackedVector3Array()
	if mesh: for i in mesh.get_surface_count(): all.append_array(mesh.surface_get_arrays(i)[Mesh.ARRAY_VERTEX])
	for p in all: top = maxf(top, p.y)
	for i in mini(all.size(), 5000): var p := all[randi() % all.size()]; if p.y > top * 0.22 and pts.size() < 160: pts.append(p + Vector3(p.x, 0.15, p.z) * 0.09)
	if pts.is_empty(): pts = [Vector3(0, 1, 0)]
	for i in 3:
		var p := v._bits(View.puff(i < 2), [64, 30, 22][i], [0.75, 0.5, 3.2][i]); p.emission_shape = CPUParticles3D.EMISSION_SHAPE_POINTS; p.emission_points = pts; p.direction = Vector3.UP; p.spread = 14; p.gravity = Vector3(0.3, 1.5 if i < 2 else 0.4, 0.1); p.initial_velocity_min = 0.4; n.add_child(p)
		v._fade(p, [Color(1.0, 0.36, 0.06, 1.0), Color(1.0, 0.78, 0.28, 1.0), Color(0.09, 0.08, 0.08, 0.70)][i], i == 2)
		if i == 2: p.set_meta("smoke", true)
	var l := OmniLight3D.new(); l.light_color = Color(1.0, 0.52, 0.18); l.omni_range = 8.0; l.position = Vector3(0, top + 0.4, 0); l.light_energy = 0.0; n.add_child(l); return n
func bolt(at: Vector2, y: float) -> void:
	flash = 1.0; var im := ImmediateMesh.new(); var m := StandardMaterial3D.new(); m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED; m.albedo_color = Color(0.86, 0.92, 1.0) * 2.2; m.cull_mode = BaseMaterial3D.CULL_DISABLED; m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA; m.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	var side: Vector3 = v.cam.global_basis.x if v.cam.is_inside_tree() else Vector3.RIGHT; var end := Vector3(at.x, y, at.y); var forks: Array = [[end + Vector3(randf_range(-3, 3), 15.0, randf_range(-3, 3)), end, 0.09, 13]]
	im.surface_begin(Mesh.PRIMITIVE_TRIANGLES, m)
	while forks.size():
		var f: Array = forks.pop_back(); var last: Vector3 = f[0]
		for i in range(1, f[3] + 1):
			var k: float = float(i) / f[3]; var p: Vector3 = (f[0] as Vector3).lerp(f[1], k); if i < f[3]: p += Vector3(randf_range(-0.5, 0.5), randf_range(-0.2, 0.2), randf_range(-0.5, 0.5))
			var w: Vector3 = side * f[2] * (1.0 - 0.5 * k)
			for q in [last - w, last + w, p + w, last - w, p + w, p - w]: im.surface_add_vertex(q)
			if f[3] > 8 and randf() < 0.28: forks.append([p, p + Vector3(randf_range(-2.6, 2.6), -randf_range(1.5, 3.5), randf_range(-2.0, 2.0)), f[2] * 0.45, 5])
			last = p
	im.surface_end(); var n := MeshInstance3D.new(); n.mesh = im; n.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; add_child(n)
	var tw := create_tween(); tw.tween_property(m, "albedo_color:a", 0.35, 0.09); tw.tween_property(m, "albedo_color:a", 1.0, 0.04); tw.tween_property(m, "albedo_color:a", 0.0, 0.30); tw.tween_callback(n.queue_free)
	v.burst(end + Vector3(0, 0.2, 0), Color(0.85, 0.92, 1.0), 34, 5.0, 1.8); v.burst(end, Color(0.20, 0.18, 0.17), 18, 2.2, 1.8, "dust")
func lift(e: Dictionary) -> void:
	if not v.builds.has(e.id): return
	var b: Dictionary = v.builds[e.id]; if not is_instance_valid(b.get("mesh")): return
	var n := MeshInstance3D.new(); n.mesh = b.mesh.mesh; n.position = b.node.position; n.rotation.y = b.node.rotation.y; add_child(n); b.node.hide(); up.append({"n": n, "t": 0.0, "a": randf() * TAU, "y": b.node.rotation.y, "at": e.at}); v.shake = 0.9
func _spin(s: Sim, dt: float, g: float) -> void:
	var on: bool = Doom.on(s) == "twister"
	if not on and funnel == null: return
	if funnel == null: _funnel()
	var k: float = Doom.gloom(s) if on else 0.0; var at: Vector2 = Doom.eye(s) if on else Vector2(funnel.position.x, funnel.position.z)
	funnel.position = Vector3(at.x, 0, at.y); funnel.visible = k > 0.02; funnel.scale = Vector3(1, 1, 1) * (0.5 + 0.5 * k)
	for i in skins.size(): skins[i].set_shader_parameter("t", t); skins[i].set_shader_parameter("on", k * [0.85, 0.7, 0.55][i])
	dirt.emitting = k > 0.3 and g > 0.0
	for i in bits.size():
		var q: Dictionary = bits[i]; q.y += g * q.up; if q.y > 9.0: q.y = 0.1
		var r: float = 0.9 + q.y * 0.34 + q.r; var a: float = q.a + t * (5.2 - q.y * 0.28); q.n.position = Vector3(cos(a) * r, q.y, sin(a) * r); q.n.rotation += Vector3(2.0, 3.0, 1.0) * g * 2.0
	if not on: funnel.queue_free(); funnel = null; skins.clear(); bits.clear()
func _funnel() -> void:
	funnel = Node3D.new(); add_child(funnel); skins.clear(); bits.clear()
	for j in 3:
		var st := SurfaceTool.new(); st.begin(Mesh.PRIMITIVE_TRIANGLES); var rows := 22; var cols := 28
		for y in rows + 1:
			var k := float(y) / rows; var r: float = (0.42 + 3.9 * pow(k, 1.7) + 0.5 * exp(-k * 14.0)) * [1.0, 0.72, 1.28][j]; var c := Vector2(sin(k * 5.0 + j * 0.3), cos(k * 4.0) - 1.0) * 0.55 * k
			for x in cols + 1: var a := TAU * x / cols; st.set_uv(Vector2(float(x) / cols, k)); st.set_normal(Vector3(cos(a), 0.0, sin(a))); st.add_vertex(Vector3(c.x + cos(a) * r, k * 12.0, c.y + sin(a) * r))
		for y in rows: for x in cols: var i := y * (cols + 1) + x; for q in [i, i + 1, i + cols + 1, i + 1, i + cols + 2, i + cols + 1]: st.add_index(q)
		var m := ShaderMaterial.new(); m.shader = preload("res://shaders/twister.gdshader"); m.set_shader_parameter("spin", [1.0, 1.5, 0.7][j]); m.set_shader_parameter("col", [Color(0.30, 0.28, 0.27), Color(0.22, 0.20, 0.19), Color(0.42, 0.38, 0.33)][j]); m.render_priority = j
		var mi := MeshInstance3D.new(); mi.mesh = st.commit(); mi.material_override = m; mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; funnel.add_child(mi); skins.append(m)
	dirt = v._bits(View.puff(false), 60, 1.5); dirt.emission_shape = CPUParticles3D.EMISSION_SHAPE_RING; dirt.emission_ring_axis = Vector3.UP; dirt.emission_ring_radius = 2.2; dirt.emission_ring_inner_radius = 0.6; dirt.emission_ring_height = 0.3; dirt.direction = Vector3(0, 1, 0); dirt.spread = 70; dirt.initial_velocity_min = 1.0; dirt.initial_velocity_max = 3.4; dirt.gravity = Vector3(0, 0.6, 0); dirt.scale_amount_min = 1.6; dirt.scale_amount_max = 3.6; dirt.local_coords = false; v._fade(dirt, Color(0.42, 0.35, 0.27, 0.65), true); funnel.add_child(dirt)
	var wood := StandardMaterial3D.new(); wood.albedo_color = Color(0.34, 0.24, 0.15); var straw := StandardMaterial3D.new(); straw.albedo_color = Color(0.66, 0.54, 0.30)
	for i in 26: var n := MeshInstance3D.new(); var bm := BoxMesh.new(); bm.size = Vector3(0.10, 0.05, randf_range(0.3, 0.9)) if i % 3 else Vector3(0.35, 0.06, 0.35); n.mesh = bm; n.material_override = wood if i % 2 else straw; funnel.add_child(n); bits.append({"n": n, "y": randf() * 9.0, "a": randf() * TAU, "r": randf_range(-0.2, 0.9), "up": randf_range(0.8, 2.2)})
