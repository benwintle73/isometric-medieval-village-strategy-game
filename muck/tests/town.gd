extends Node3D
## Every model in town.glb. OUT=file.png, SET=names
func _ready() -> void:
	Scan.ready_(); Scan.mat.set_shader_parameter("lit", 1.0)
	var c := Camera3D.new(); c.projection = Camera3D.PROJECTION_ORTHOGONAL; add_child(c); c.current = true
	var e := Environment.new(); e.background_mode = Environment.BG_COLOR; e.background_color = Color(0.42, 0.44, 0.33); e.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR; e.ambient_light_color = Color(0.6, 0.65, 0.75); e.ambient_light_energy = 0.7
	var w := WorldEnvironment.new(); w.environment = e; add_child(w); var s := DirectionalLight3D.new(); s.rotation = Vector3(-0.85, 0.6, 0); s.light_energy = 1.1; add_child(s)
	var rows: Array = [["gym", "a1gym", "a2gym", "a3gym"], ["beauty", "a1beauty", "a2beauty", "a3beauty"], ["barber", "a1barber", "a2barber", "a3barber"], ["fishing", "a1fishing", "a2fishing", "a3fishing"], ["hearse", "a1hearse", "a2hearse", "a3hearse"]]
	if OS.has_environment("POSES"):
		rows = []; var all: Array = []
		for q in [["flex", false], ["lift", false], ["lift", true], ["preen", true], ["preen", false], ["flirt", true], ["flirt", false], ["fish", false]]:
			var u := U.new(); u.girl = q[1]; u.look = 31 + all.size() * 7; u.age = 28; u.anim = q[0]; u.fit = 100.0 if q[0] == "flex" else 0.0; u.face = Vector2(0.25, 1); all.append([u, Vector3((all.size() - 3.5) * 1.05, 0, -1.2), 0])
		for i in 4: for w2 in 2: var u := U.new(); u.kind = "undertaker"; u.look = i; u.age = 50; u.anim = ["walk", "idle"][w2]; u.task = {"g": 1, "got": w2 == 0}; u.face = Vector2(1, 0.35); all.append([u, Vector3((i - 1.5) * 2.7 - 0.6, 0, 1.0 + w2 * 1.9), i])
		for q in all:
			Puppet.era = q[2]; var p := Puppet.new(); add_child(p); p.build(q[0]); p.body.mat.set_shader_parameter("lit", 1.0)
			if p.horse: p.horse.body.mat.set_shader_parameter("lit", 1.0)
			p.position = q[1]; p.t = 0.62
			for k in 30: p.position += Vector3(0.004, 0, 0) if q[0].anim == "walk" else Vector3.ZERO; p.animate(q[0], 0.02, 1.0)
	for j in rows.size(): for i in 4: var x := MeshInstance3D.new(); x.mesh = Models.get_(rows[j][i]); x.position = Vector3((i - 1.5) * 3.2, 0, (j - 2) * 3.0); x.rotation.y = 0.45 if j < 4 else 1.1; add_child(x)
	c.size = 13.6 if rows.size() else 7.6; var d := Vector3(0, 0.75, 1).normalized() * 40; c.look_at_from_position(Vector3(0, 0.4, 0) + d, Vector3(0, 0.4, 0))
	for i in 4: await get_tree().process_frame
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png(OS.get_environment("OUT")); get_tree().quit()
