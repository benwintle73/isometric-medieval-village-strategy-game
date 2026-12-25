extends Node3D
## Every model on a turntable sheet. NAMES="hut0 well" OUT=file.png SIZE=world height
func _ready() -> void:
	Scan.ready_(); Scan.mat.set_shader_parameter("lit", 1.0); Scan.leaf.set_shader_parameter("lit", 1.0)
	var c := Camera3D.new(); c.projection = Camera3D.PROJECTION_ORTHOGONAL; add_child(c); c.current = true
	var e := Environment.new(); e.background_mode = Environment.BG_COLOR; e.background_color = Color(0.36, 0.38, 0.28); e.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR; e.ambient_light_color = Color(0.72, 0.80, 0.92); e.ambient_light_energy = 0.45
	var w := WorldEnvironment.new(); w.environment = e; add_child(w)
	var s := DirectionalLight3D.new(); s.rotation = Vector3(-0.85, 1.5, 0); s.shadow_enabled = true; s.light_color = Color(1, 0.94, 0.82); s.light_energy = 1.1; s.directional_shadow_mode = DirectionalLight3D.SHADOW_ORTHOGONAL; s.directional_shadow_max_distance = 60; add_child(s)
	var g := MeshInstance3D.new(); g.mesh = PlaneMesh.new(); g.mesh.size = Vector2(60, 60); var m := StandardMaterial3D.new(); m.albedo_color = Color(0.40, 0.42, 0.28); g.material_override = m; add_child(g)
	var n := OS.get_environment("NAMES").split(" "); var gap := float(OS.get_environment("GAP")) if OS.has_environment("GAP") else 3.4; var row := int(OS.get_environment("ROW")) if OS.has_environment("ROW") else 4
	for i in n.size():
		var x := MeshInstance3D.new(); x.mesh = Scan.lib[n[i]]; add_child(x); var u := (i % row - (row - 1) * 0.5) * gap; var v := (i / row - (ceili(n.size() / float(row)) - 1) * 0.5) * gap * 1.6
		x.position = Vector3(u * 0.707 + v * 0.707, 0, -u * 0.707 + v * 0.707); prints(n[i], x.mesh.get_aabb().size, x.mesh.surface_get_array_len(0))
	c.size = float(OS.get_environment("SIZE")) if OS.has_environment("SIZE") else 9.0; c.position = Vector3(0, 0.6, 0) + Vector3(0.58, 0.62, 0.58).normalized() * 40; c.look_at(Vector3(0, 0.6, 0))
	for i in 4: await get_tree().process_frame
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png(OS.get_environment("OUT")); get_tree().quit()
