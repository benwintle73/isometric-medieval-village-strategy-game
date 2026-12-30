class_name Abroad
extends Node3D
## What there is to see in Havoc Mode that there is not anywhere else: walls, gates, flags, the things everybody wants, the bandits, and arrows.
var v: View
var tags := {}                   # home: {pole, cloth, col}
var spots := {}                  # id: {node, cloth, own}
var camp: MeshInstance3D
var cut := {}                    # ground worn down already, by building
var slow := 0.0
var bells := {}

func begin() -> void:
	for c in get_children(): c.queue_free()
	tags.clear(); spots.clear(); camp = null; cut.clear(); bells.clear(); Puppet.side = v.sim.slot if v.sim.homes.size() else -1
static func dyed(c: Color) -> StandardMaterial3D:
	var m := StandardMaterial3D.new(); m.albedo_color = c.darkened(0.38).lerp(Color(0.25, 0.22, 0.18), 0.18); m.roughness = 1.0; m.metallic_specular = 0.1; m.cull_mode = BaseMaterial3D.CULL_DISABLED; return m
func _flag(p: Vector3, big: float, c: Color) -> Array:
	var n := MeshInstance3D.new(); n.mesh = Models.get_("flagpole"); n.position = p; n.scale = Vector3.ONE * big; add_child(n)
	var f := MeshInstance3D.new(); f.mesh = _cloth(); f.material_override = dyed(c); f.position = Vector3(0.02, 1.98, 0); n.add_child(f); return [n, f]
static var rag: ArrayMesh
static func _cloth() -> ArrayMesh:      # a swallow-tailed one, hanging the way the wind has gone
	if rag == null:
		var st := SurfaceTool.new(); st.begin(Mesh.PRIMITIVE_TRIANGLES); var at := func(i: int, j: int) -> Vector3: var x := i / 6.0; return Vector3(x * 0.95, -j * 0.52 + (0.26 - j * 0.52) * maxf(0.0, x - 0.66) * -0.0 - x * x * 0.10, sin(x * 7.0) * 0.07 * x)
		for i in 6: for t in [[0, 0], [1, 0], [0, 1], [1, 0], [1, 1], [0, 1]]: st.add_vertex(at.call(i + t[0], t[1]))
		st.generate_normals(); rag = st.commit()
	return rag

## The ground round every new building, theirs as well, without going over the rest of it again
func wear() -> void:
	var any := false; var n: int = D.S
	for s in v.sim.sites + v.sim.abroad:
		if not s.done or cut.has(s.id) or s.type in ["watch"]: continue
		cut[s.id] = true; any = true; var c: Vector2 = s.mid(); var hx: float = s.w * 0.5; var hy: float = s.h * 0.5; var soft: bool = s.type in D.FLAT or s.type in D.WALLS
		for y in range(maxi(0, int(c.y - hy - 3)), mini(n, int(c.y + hy + 4))): for x in range(maxi(0, int(c.x - hx - 3)), mini(n, int(c.x + hx + 4))):
			var d := Vector2(maxf(0, absf(x + 0.5 - c.x) - hx), maxf(0, absf(y + 0.5 - c.y - 0.4) - hy)).length(); var a := (1.0 if not soft else 0.55) * (1.0 - smoothstep(0.0, 1.5 if soft else 2.4, d))
			var q := v.splat_img.get_pixel(x, y); if q.a < a: q.a = a; v.splat_img.set_pixel(x, y, q)
	if any: v.splat_tex.update(v.splat_img)

# ------------------------------------------------------------------ walls

func _other(t: Vector2i) -> bool:
	var b := v.sim.at(t); if b == null: b = v.sim.neighbour(t)
	return b != null and b.type in D.WALLS
func _joins(s: Site) -> int:
	var m := 0; var d := [Vector2i(1, 0), Vector2i(0, 1), Vector2i(-1, 0), Vector2i(0, -1)]
	for i in 4: if _other(s.tile + d[i]): m |= 1 << i
	for i in 4: if not m & (1 << i) and not m & (1 << (i + 1) % 4) and _other(s.tile + d[i] + d[(i + 1) % 4]): m |= 16 << i      # cornerwise, where there is no other way round
	return m
## A post, and a row of logs towards whatever is next to it
func fence(s: Site) -> void:
	var m := _joins(s); var state := "%s%d%s" % [s.type, m, "done" if s.done else "site" if s.begun else "pegs"]
	if not v.builds.has(s.id): var n := Node3D.new(); n.position = Vector3(s.mid().x, 0, s.mid().y); v.add_child(n); v.builds[s.id] = {"node": n, "state": "", "type": s.type, "open": 0.0}
	var b: Dictionary = v.builds[s.id]; b["site"] = s
	if b.state != state:
		b.state = state; for c in b.node.get_children(): c.queue_free()
		b.erase("doors"); var up := Node3D.new(); b.node.add_child(up); b["mesh"] = up
		if not s.begun: up.visible = false; b.node.add_child(v._pegs(s))
		if s.type == "wall":
			_bit(up, "wallknot", 0.0)
			for i in 4: if m & (1 << i): _bit(up, "wallarm", -i * PI / 2)
			for i in 4: if m & (16 << i): _bit(up, "walldiag", -i * PI / 2 - PI / 4)
		else:
			var a := 0.0 if m & 5 or not m & 10 else PI / 2; up.rotation.y = a; _bit(up, "gateframe", 0.0)
			b["doors"] = [_bit(up, "gateleaf", 0.0, Vector3(-0.36, 0, 0)), _bit(up, "gateleaf", PI, Vector3(0.36, 0, 0))]
	b.mesh.scale.y = maxf(0.03, s.work / maxf(0.1, D.B[s.type].work)) if not s.done else maxf(0.05, 1.0 - s.down * 0.92) if s.fell and s.down > 0 else (1.0 + 0.12 * b.pop if b.get("pop", 0.0) > 0 else 1.0)
	b.mesh.rotation.x = 0.10 * sin(s.id * 5.0) if s.done and s.hp < D.B[s.type].hp * 0.5 else 0.0      # it has been hit rather a lot
func _bit(on: Node3D, k: String, a: float, at := Vector3.ZERO) -> MeshInstance3D: var m := MeshInstance3D.new(); m.mesh = Models.get_(k); m.rotation.y = a; m.position = at; on.add_child(m); return m
func _swing(dt: float) -> void:
	for id in v.builds:
		var b: Dictionary = v.builds[id]; if not b.has("doors"): continue
		var s: Site = b.site; if s.mid().distance_to(v.focus) > v.zoom: continue
		var on: bool = s.done and (s.ajar > 0.0 or v.sim.all_units().any(func(u): return u.alive and u.inside < 0 and u.pos.distance_squared_to(s.mid()) < 1.7 and u.kind != "raider"))
		b.open = move_toward(b.open, 1.0 if on else 0.0, dt * 3.0); var k := smoothstep(0.0, 1.0, b.open) * 1.45; b.doors[0].rotation.y = k; b.doors[1].rotation.y = PI - k

# ------------------------------------------------------------------ flags, and what they are for

const MODEL := {"gold": "goldseam", "rock": "quarry", "salt": "saltspring", "oak": "tree0"}
func step(dt: float) -> void:
	if v.sim.homes.is_empty(): return
	_swing(dt)
	for q in tags.values() + spots.values(): if q.cloth: q.cloth.rotation.y = 0.35 + 0.16 * sin(v.clock * 1.7 + q.cloth.get_instance_id() % 7); q.cloth.scale.z = 1.0 + 0.7 * sin(v.clock * 3.1)
	slow -= dt; if slow > 0: return
	slow = 0.5; var st: Dictionary = v.sim.state if v.sim is Mirror else {}; var s := v.sim
	for i in s.homes.size():
		var h: Vector2 = s.homes[i]; if not s.seen(Vector2i(h)): continue
		var lord: int = st.who[i].lord if st.has("who") and i < st.who.size() else -1; var c: int = lord if lord >= 0 else i
		if not tags.has(i): var f := _flag(Vector3(h.x + 0.4, 0, h.y - 0.4), 1.4, Realm.COLS[c]); tags[i] = {"node": f[0], "cloth": f[1], "own": c}
		if tags[i].own != c: tags[i].own = c; tags[i].cloth.material_override = dyed(Realm.COLS[c]); v.burst(tags[i].node.position + Vector3(0, 2.5, 0), Realm.COLS[c], 30, 3.0, 1.4)
	for q in st.get("spots", []):
		if not s.seen(Vector2i(q.pos)): continue
		if not spots.has(q.id):
			var n := MeshInstance3D.new(); n.mesh = Models.get_(MODEL[q.k]); n.position = Vector3(q.pos.x, 0, q.pos.y); n.rotation.y = q.id * 1.3 if q.k != "gold" else 0.0; n.scale = Vector3.ONE * (1.25 if q.k != "oak" else 1.9); add_child(n); spots[q.id] = {"node": n, "cloth": null, "own": -1, "pole": null}
		var p: Dictionary = spots[q.id]
		if p.own != q.own:
			p.own = q.own; if p.pole: p.pole.queue_free(); p.pole = null; p.cloth = null
			if q.own >= 0: var f := _flag(Vector3(q.pos.x + 1.5, 0, q.pos.y + 0.9), 1.15, Realm.COLS[q.own]); p.pole = f[0]; p.cloth = f[1]; v.burst(p.pole.position + Vector3(0, 1.6, 0), Realm.COLS[q.own], 24, 2.4, 1.2)
	var c: Dictionary = st.get("camp", {})
	if c.size() and camp == null: camp = MeshInstance3D.new(); camp.mesh = Models.get_("camp"); camp.position = Vector3(c.pos.x, 0, c.pos.y); camp.rotation.y = 0.35; add_child(camp)
	elif c.is_empty() and camp and st.size(): v.burst(camp.position + Vector3(0, 0.6, 0), Color(0.5, 0.42, 0.32), 30, 3.0, 2.2, "dust"); camp.queue_free(); camp = null

func event(e: Dictionary) -> void:
	match e.e:
		"arrow":
			var a := Vector3(e.from.x, 2.1, e.from.y); var b := Vector3(e.at.x, 0.7, e.at.y); if not v.sim.seen(Vector2i(e.at)): return
			_loose(a, b)
		"rout": v.burst(Vector3(e.at.x, 0.5, e.at.y), Color(0.80, 0.72, 0.55), 18, 2.4, 1.3, "dust"); _trousers(e.at)
		"bell": v.burst(Vector3(e.at.x, 1.4, e.at.y), Color(1.0, 0.82, 0.35), 10, 1.8, 0.8)
		"turf":
			var t: Vector2i = e.t
			if v.stands.has(t) and not e.g in [Sim.TREE, Sim.ROCK]: var q: Array = v.stands[t]; v.stands.erase(t); q[0].set_instance_transform(q[1], Transform3D(Basis().scaled(Vector3.ONE * 0.0001), Vector3(t.x, -9, t.y)))
			var was := v.splat_img.get_pixel(t.x, t.y); var c := v._paint(e.g); c.a = was.a; if was != c: v.splat_img.set_pixel(t.x, t.y, c); v.splat_tex.update(v.splat_img)
func _loose(a: Vector3, b: Vector3) -> void:
	var m := MeshInstance3D.new(); var c := CylinderMesh.new(); c.top_radius = 0.012; c.bottom_radius = 0.018; c.height = 0.55; c.radial_segments = 5; m.mesh = c; m.material_override = dyed(Color(0.62, 0.50, 0.34)); add_child(m); m.position = a
	m.basis = Basis(Quaternion(Vector3.UP, (b - a).normalized())); var t := create_tween(); t.tween_property(m, "position", b, a.distance_to(b) / 17.0); t.tween_interval(0.5); t.tween_callback(m.queue_free)
## The trousers stay behind
func _trousers(p: Vector2) -> void:
	var n := Node3D.new(); n.position = Vector3(p.x, 0.05, p.y); n.rotation.y = randf() * TAU; add_child(n); var mt := dyed([Color(0.42, 0.33, 0.22), Color(0.30, 0.32, 0.36), Color(0.50, 0.40, 0.26)].pick_random())
	for q in [[Vector3(0, 0, -0.10), Vector3(0.24, 0.05, 0.14), 0.0], [Vector3(-0.08, 0, 0.12), Vector3(0.10, 0.045, 0.36), 0.22], [Vector3(0.09, 0, 0.11), Vector3(0.10, 0.045, 0.36), -0.35]]:
		var m := MeshInstance3D.new(); var b := BoxMesh.new(); b.size = q[1]; m.mesh = b; m.position = q[0]; m.rotation.y = q[2]; m.material_override = mt; n.add_child(m)
	var t := create_tween(); t.tween_interval(14.0); t.tween_property(n, "scale", Vector3.ONE * 0.01, 0.5); t.tween_callback(n.queue_free)
