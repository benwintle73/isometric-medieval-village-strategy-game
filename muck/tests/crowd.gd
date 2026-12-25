extends Node3D
## People close up. WHO="man:hair_short,beard_short woman:coif" OUT= SIZE= Y=
func _ready() -> void:
	Scan.ready_(); var c := Camera3D.new(); c.projection = Camera3D.PROJECTION_ORTHOGONAL; add_child(c); c.current = true
	var e := Environment.new(); e.background_mode = Environment.BG_COLOR; e.background_color = Color(0.36, 0.38, 0.28); e.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR; e.ambient_light_color = Color(0.72, 0.80, 0.92); e.ambient_light_energy = 0.5
	var w := WorldEnvironment.new(); w.environment = e; add_child(w); var s := DirectionalLight3D.new(); s.rotation = Vector3(-0.8, 0.9, 0); s.shadow_enabled = true; s.light_color = Color(1, 0.94, 0.82); s.light_energy = 1.0; s.directional_shadow_mode = DirectionalLight3D.SHADOW_ORTHOGONAL; s.directional_shadow_max_distance = 30; add_child(s)
	var g := MeshInstance3D.new(); g.mesh = PlaneMesh.new(); g.mesh.size = Vector2(60, 60); var m := StandardMaterial3D.new(); m.albedo_color = Color(0.40, 0.42, 0.28); g.material_override = m; add_child(g)
	var n := OS.get_environment("WHO").split(" "); var i := 0
	for q in n:
		var p := q.split(":"); var b := Body.new(); b.build("creatures" if p[0] in ["cow", "wolf", "wasp", "hen"] else "people", p[0]); add_child(b); b.position.x = (i - (n.size() - 1) * 0.5) * (float(OS.get_environment("GAP")) if OS.has_environment("GAP") else 0.62); i += 1; b.rotation.y = 0.35
		b.mat.set_shader_parameter("lit", 1.0); b.dye([Color(0.86, 0.62, 0.48), [Color(0.24, 0.15, 0.09), Color(0.42, 0.26, 0.14), Color(0.55, 0.53, 0.50)][i % 3], [Color(0.45, 0.30, 0.20), Color(0.30, 0.36, 0.40), Color(0.42, 0.42, 0.24)][i % 3], Color(0.42, 0.38, 0.32), Color(0.36, 0.23, 0.14), Color(0.8, 0.8, 0.8), Color.WHITE, Color.WHITE, Color(0.72, 0.68, 0.58)])
		if p.size() > 1: for a in p[1].split(",", false): b.wear(a, a.begins_with("fem") or a in ["coif", "veil"])
		if not b.bone.has("hips"): b.pose(); b.dye([Color(0.62, 0.40, 0.24), Color(0.86, 0.82, 0.74), Color.WHITE, Color.WHITE, Color.WHITE, Color.WHITE, Color.WHITE, Color.WHITE, Color.WHITE]); continue
		b.arms_down(); b.rot("uarm.L", Vector3(-0.15, 0, 0.16)); b.rot("uarm.R", Vector3(-0.15, 0, -0.16)); b.rot("farm.L", Vector3(-0.35, 0, 0)); b.rot("farm.R", Vector3(-0.35, 0, 0)); b.pose()
	c.size = float(OS.get_environment("SIZE")) if OS.has_environment("SIZE") else 1.25; var y := float(OS.get_environment("Y")) if OS.has_environment("Y") else 0.46; c.position = Vector3(0, y, 0) + Vector3(0, 0.35, 1).normalized() * 15; c.look_at(Vector3(0, y, 0))
	for k in 4: await get_tree().process_frame
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png(OS.get_environment("OUT")); get_tree().quit()
