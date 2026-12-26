extends Node
## One of each on a test strip, walking at its own speed: how much does the foot that takes the weight slide along the ground? WHO=kind to print the steps
func low(p: Puppet) -> Dictionary:
	var out := {}
	for b in p.body.bone:
		if b.begins_with("foot") or b in ["fl2", "fr2", "bl2", "br2"]: out[b] = p.body.skel.global_transform * (p.body.skel.get_bone_global_pose(p.body.bone[b]) * Vector3(0, -p.body.joint(p.body.bone[b]).y, 0))
	return out
func _ready() -> void:
	Scan.ready_()
	var bad := 0
	for q in [["folk", 30.0, 1.0, 0], ["folk", 30.0, 2.0, 0], ["folk", 4.0, 1.0, 0], ["folk", 65.0, 1.0, 0], ["vicar", 30.0, 1.0, 0], ["raider", 30.0, 1.0, 0], ["zombie", 30.0, 1.0, 0], ["giant", 30.0, 1.0, 0], ["cow", 9.0, 1.0, 0], ["cow", 9.0, 1.0, 50], ["pig", 9.0, 1.0, 0], ["sheep", 9.0, 1.0, 0], ["horse", 9.0, 1.0, 0], ["horse", 9.0, 2.2, 0], ["wolf", 9.0, 1.0, 0], ["dog", 9.0, 1.0, 0], ["dog", 9.0, 1.0, 1], ["dog", 9.0, 1.0, 5], ["cat", 9.0, 1.0, 0]]:
		if not D.UNIT.has(q[0]): print("no ", q[0]); continue
		var u := U.new(); u.kind = q[0]; u.age = q[1]; u.anim = "walk"; u.face = Vector2(0, 1); u.look = q[3] if q[0] == "dog" else 0; u.calf = q[3] if q[0] == "cow" else 0
		var p := Puppet.new(); add_child(p); p.build(u); p.yaw = 0.0; var v: float = float(D.UNIT[u.type()].speed) * q[2]; var was := {}; var slip := 0.0; var went := 0.0; var turns := 0.0
		for i in 240:
			p.position.z += v / 30.0; p.animate(u, 1.0 / 30.0, 1.0); var l := low(p)
			if i > 60:
				var fast: float = p.quick; var gait: Dictionary = {"foot.L": -0.25, "foot.R": 0.25}
				if q[0] in ["cow", "pig", "sheep"]: gait = Puppet.WALK if fast < 0.6 else Puppet.TROT
				elif q[0] in ["dog", "cat"]: gait = Puppet.TROT if fast < 0.9 else Puppet.RUN
				elif q[0] == "wolf": gait = Puppet.RUN if fast > 0.85 else Puppet.TROT
				elif q[0] == "horse": gait = Puppet.WALK if fast < 0.45 else (Puppet.TROT if clampf((p.speed - 1.9) / 1.2, 0, 1) < 0.7 else Puppet.RUN)
				for b in l:      # every foot that is meant to be standing still, was too a moment ago
					var ph := fposmod(p.step / TAU + gait[b if b.begins_with("foot") else b.left(2)], 1.0); var ago: float = ph - v / 30.0 / p.rig.scale.z / p.pace
					if ph < p.down and ago > 0.0: slip += Vector2(l[b].x - was[b].x, l[b].z - was[b].z).length(); went += v / 30.0
				if OS.get_environment("WHO") == q[0] and i < 90: print(l.keys().map(func(b): return "%s z%+.2f y%.2f" % [b, l[b].z - p.position.z, l[b].y]), " step %.2f" % p.step)
			was = l; if i == 60: turns = p.step
		var pc := int(100.0 * slip / maxf(went, 0.001)); if pc > 20 or went < 0.1: bad += 1
		print("%-7s age %2d look %d  speed %.2f  steps a second %.1f  slip %3d%%" % [q[0], q[1], q[3], v, (p.step - turns) / PI / 6.0, pc]); p.queue_free()
	if OS.has_environment("LEG"): for k in ["cow", "wolf", "horse", "dog", "cat"]: print(k, " ", Body.pack("creatures").who[k].j)
	if OS.has_environment("OUT"):
		get_window().size = Vector2i(1600, 900); Scan.mat.set_shader_parameter("lit", 1.0); var c := Camera3D.new(); c.projection = Camera3D.PROJECTION_ORTHOGONAL; c.size = 7.6; add_child(c); c.position = Vector3(20, 1.6, 0); c.rotation.y = PI / 2; c.current = true
		var sun := DirectionalLight3D.new(); add_child(sun); sun.rotation = Vector3(-0.8, 1.0, 0); var row := 0
		for q in [["folk", 1.0], ["cow", 1.0], ["horse", 1.0], ["dog", 1.0]]:
			for i in 8:
				var u := U.new(); u.kind = q[0]; u.age = 30.0; u.anim = "walk"; u.face = Vector2(0, 1); u.calf = 0; u.look = 1; var p := Puppet.new(); add_child(p); p.build(u); p.yaw = 0.0; p.step = 0.0; p.phase = 0.0
				for j in 60: p.position.z += float(D.UNIT[u.type()].speed) / 30.0; p.animate(u, 1.0 / 30.0, 1.0)
				p.step = 0.0; p.mix = 1.0; p.step = i / 8.0 * TAU - p.speed / 30.0 / p.rig.scale.z / p.pace * TAU; for j in 1: p.position.z += float(D.UNIT[u.type()].speed) / 30.0; p.animate(u, 1.0 / 30.0, 1.0)
				p.position = Vector3(0, 3.4 - row * 1.75, (-6.0 + i * 1.7) * 0.98); p.scale = Vector3.ONE * (1.0 if q[0] in ["cow", "horse"] else (1.3 if q[0] == "folk" else 2.0))
			row += 1
		for i in 6: await get_tree().process_frame
		get_viewport().get_texture().get_image().save_png(OS.get_environment("OUT"))
	print("all good" if bad == 0 else "FAIL %d of them slide" % bad); get_tree().quit()
