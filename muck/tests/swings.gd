extends Node3D
## The playground in six ages, with children on everything. OUT=file.png T=seconds in, ONE=which age, close up
func _ready() -> void:
	RenderingServer.render_loop_enabled = false; Scan.ready_(); Scan.mat.set_shader_parameter("lit", 1.0)
	var c := Camera3D.new(); c.projection = Camera3D.PROJECTION_ORTHOGONAL; add_child(c); c.current = true
	var e := Environment.new(); e.background_mode = Environment.BG_COLOR; e.background_color = Color(0.30, 0.34, 0.20); e.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR; e.ambient_light_color = Color(0.6, 0.65, 0.75); e.ambient_light_energy = 0.6
	var w := WorldEnvironment.new(); w.environment = e; add_child(w); var l := DirectionalLight3D.new(); l.rotation = Vector3(-0.85, 0.2, 0); l.light_energy = 1.1; add_child(l)
	var T := float(OS.get_environment("T")) if OS.has_environment("T") else 9.0; var one := int(OS.get_environment("ONE")) if OS.has_environment("ONE") else -9; var n := 0
	for st in ([one] if one > -9 else [-2, -1, 0, 1, 2, 3]):
		var b := Site.new(); b.type = "playground"; b.style = st; b.done = true; b.w = 3; b.h = 3
		var node := Node3D.new(); node.position = Vector3(((n % 3) - 1) * 4.3, 0, (n / 3) * 4.6 - 2.3) if one == -9 else Vector3.ZERO; n += 1; add_child(node)
		var m := MeshInstance3D.new(); m.mesh = Models.get_(Home.model(b)); node.add_child(m); var g := Playground.fit(b, node); var on := {}; var kids: Array = []
		for i in 5:
			var u := U.new(); u.kind = "folk"; u.age = 5.0 + i * 1.7; u.girl = i % 2 == 0; u.look = 31 + i * 7 + st * 3; u.anim = "ride"; u.task = {"k": "play", "slot": i, "on": 0.0, "off": 999.0}; on[i] = u.task
			Puppet.era = maxi(0, st); Puppet.ago = mini(0, st); var p := Puppet.new(); node.add_child(p); p.build(u); p.body.mat.set_shader_parameter("lit", 1.0); kids.append([p, u])
		var now := 0.0
		while now < T:
			now += 0.033; Playground.sway(g, on, now, 0.033)
			for q in kids: var a := Playground.seat(g, q[1].task, now); q[0].ride = a; q[0].position = a[0] - (Vector3(0, q[0].hip(), 0) if a[3] in ["swing", "seesaw", "whee"] else Vector3.ZERO); q[0].animate(q[1], 0.033, 1.0)
	c.size = 9.6 if one == -9 else 3.6; var d := Vector3(1, 1.05, 1).normalized() * 40 if OS.has_environment("ISO") else Vector3(0.35, 0.8, 1).normalized() * 40; c.look_at_from_position(Vector3(0, 0.4, 0) + d, Vector3(0, 0.4, 0))
	RenderingServer.render_loop_enabled = true
	for i in 4: await get_tree().process_frame
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png(OS.get_environment("OUT")); get_tree().quit()
