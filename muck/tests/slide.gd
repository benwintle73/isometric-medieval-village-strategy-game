extends "res://tests/hands.gd"
## Does anybody slide about without moving their legs? SAVE= T=seconds. How far each kind is drawn moving with its feet still, and how much the foot on the ground slips while it walks
func _ready() -> void:
	RenderingServer.render_loop_enabled = false
	var f := FileAccess.open("user://endless.save", FileAccess.WRITE); f.store_buffer(FileAccess.get_file_as_bytes(OS.get_environment("SAVE"))); f.close(); get_window().size = Vector2i(1280, 720)
	m = load("res://main.tscn").instantiate(); add_child(m); await rest(); await press("Endless"); await rest(20)
	while m.hud.modal: m.hud.modal.queue_free(); m.hud.modal = null
	m.speed = 1; m.sim.caller = {}; m.view.want_zoom = 26.0; var was := {}; var slid := {}; var went := {}; var feet := {}; var slip := {}; var worst := {}
	var t := 0.0
	while t < float(OS.get_environment("T") if OS.has_environment("T") else "40"):
		await get_tree().process_frame; t += 1.0 / 60.0; m.sim.caller = {}
		if m.hud.modal: m.hud.modal.queue_free(); m.hud.modal = null
		for id in m.view.puppets:
			var p = m.view.puppets[id]; var u: U = m.sim.unit(id)
			if u == null or not p is Puppet or not p.visible or p.body == null: was.erase(id); continue
			var scr: Vector2 = m.view.on_screen(p.position); if not get_viewport().get_visible_rect().has_point(scr): was.erase(id); continue
			var k: String = u.kind; var low := {}
			for b in p.body.bone:
				if b.begins_with("foot") or b in ["fl2", "fr2", "bl2", "br2"]: low[b] = p.body.skel.global_transform * (p.body.skel.get_bone_global_pose(p.body.bone[b]) * Vector3(0, -p.body.joint(p.body.bone[b]).y, 0))
			if p.due == 0.0 or not was.has(id):
				if was.has(id):
					var w: Array = was[id]; var d: float = p.position.distance_to(w[0]); 
					if d > 0.0005 and d < 1.0:
						went[k] = went.get(k, 0.0) + d
						if absf(p.step - w[1]) < 0.0001: slid[k + " " + u.anim] = slid.get(k + " " + u.anim, 0.0) + d
						elif low.size() > 1:
							var s := 0.0; var y := 1e9      # the lowest foot is the one taking the weight
							for b in low: if low[b].y < y: y = low[b].y; s = Vector2(low[b].x - w[2][b].x, low[b].z - w[2][b].z).length()
							feet[k] = feet.get(k, 0.0) + s; slip[k] = slip.get(k, 0.0) + d
				was[id] = [p.position, p.step, low]
	for k in went: print("%-10s moved %6.1f  with still legs %5.1f%%  foot slips %3d%%" % [k, went[k], 100.0 * slid.keys().filter(func(q): return q.begins_with(k + " ")).reduce(func(a, q): return a + slid[q], 0.0) / went[k], int(100.0 * feet.get(k, 0.0) / maxf(slip.get(k, 0.0), 0.01))])
	print(slid); get_tree().quit()
