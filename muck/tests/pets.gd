extends Node3D
## Every horse, boxer and cat in every pose. OUT=file.png
func _ready() -> void:
	Scan.ready_()
	var c := Camera3D.new(); c.projection = Camera3D.PROJECTION_ORTHOGONAL; add_child(c); c.current = true
	var e := Environment.new(); e.background_mode = Environment.BG_COLOR; e.background_color = Color(0.36, 0.38, 0.28); e.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR; e.ambient_light_color = Color(0.6, 0.65, 0.75); e.ambient_light_energy = 0.6
	var w := WorldEnvironment.new(); w.environment = e; add_child(w); var s := DirectionalLight3D.new(); s.rotation = Vector3(-0.85, 1.5, 0); s.shadow_enabled = true; s.light_energy = 1.1; add_child(s)
	var g := MeshInstance3D.new(); g.mesh = PlaneMesh.new(); g.mesh.size = Vector2(60, 60); var m := StandardMaterial3D.new(); m.albedo_color = Color(0.40, 0.42, 0.28); g.material_override = m; add_child(g)
	var all: Array = []
	if OS.has_environment("PLANTS"):
		Flora.mesh("flowers", 0, 4); Flora.mat.set_shader_parameter("lit", 1.0); Scan.mat.set_shader_parameter("lit", 1.0); Scan.leaf.set_shader_parameter("lit", 1.0); Scan.leaf.set_shader_parameter("leaf_col", Color(0.25, 0.32, 0.12))
		for q in [["garden", -1.35, 0.2, 0, 4], ["garden", 1.75, 0.2, 3, 4]] + range(7).map(func(i): return ["flowers", (i - 3) * 1.02, 2.4, i, 4]) + range(5).map(func(i): return ["flowers", (i - 2) * 1.02, 3.5, 2, i]):
			for me in [Models.get_(q[0]), Flora.mesh(q[0], q[3], q[4])]: var x := MeshInstance3D.new(); x.mesh = me; x.position = Vector3(q[1], 0, q[2] - 1.3); add_child(x)
	elif OS.has_environment("DEAD"):
		Scan.mat.set_shader_parameter("lit", 1.0)
		var put := func(n: String, p: Vector3) -> void: var x := MeshInstance3D.new(); x.mesh = Models.get_(n); x.position = p; add_child(x)
		put.call("cemetery", Vector3.ZERO); for i in 9: put.call("tomb%d" % (i % 4), Vector3(-2 + 0.52 + 0.74 * (i % 5), 0, -1.5 + 0.5 + 0.76 * (i / 5)))
		put.call("shroud", Vector3(-1.0, 0, 2.2))
		for i in 2: var u := U.new(); u.kind = "undertaker"; u.look = i; u.age = 50; u.task = {"g": 1, "got": i == 0}; u.face = [Vector2(-1, 0.35), Vector2(0.4, 1)][i]; var p := Puppet.new(); add_child(p); p.build(u); p.body.mat.set_shader_parameter("lit", 1.0); p.position = [Vector3(1.6, 0, 2.3), Vector3(2.7, 0, 0.6)][i]; all.append([p, u])
	elif OS.has_environment("BREEDS"):
		for j in 4: for i in 5: _put(all, "dog", i + 4, ["walk", "idle", "sit", "lie"][j], Vector2(1.0, 0.25) if i != 9 else Vector2(0.3, 1), Vector3((i - 2) * 1.25, 0, (j - 1.9) * 0.95), i)
	else: for row in [["dog", ["walk", "idle", "sit", "lie", "sit"], 0.0], ["cat", ["walk", "idle", "sit", "lie", "sit"], 0.9], ["horse", ["walk", "idle", "graze", "idle", "walk"], -1.7]]:
		for i in 5:
			var gap := 1.25 if row[0] != "horse" else 1.45; _put(all, row[0], i, row[1][i], Vector2(1.0, 0.25) if i != 4 else Vector2(0.3, 1.0), Vector3((i - 2) * gap, 0, row[2]), i)
	for n in 40:
		for q in all: if q[1].anim == "walk": q[0].position += Vector3(q[1].face.x, 0, q[1].face.y).normalized() * 0.004
		for q in all: q[0].animate(q[1], 0.03, 1.0)
	c.size = 4.6; c.look_at_from_position(Vector3(0, 0.35, -0.35) + Vector3(0.0, 0.42, 1).normalized() * 30, Vector3(0, 0.35, -0.35))
	for i in 4: await get_tree().process_frame
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png(OS.get_environment("OUT")); get_tree().quit()
func _put(all: Array, kind: String, look: int, anim: String, face: Vector2, at: Vector3, id: int) -> void:
	var u := U.new(); u.kind = kind; u.look = look; u.id = id; u.anim = anim; u.face = face; var p := Puppet.new(); add_child(p); p.build(u); p.body.mat.set_shader_parameter("lit", 1.0); p.t = 5.0; p.phase = 1.0 if kind == "horse" else 0.0; p.position = at; all.append([p, u])
