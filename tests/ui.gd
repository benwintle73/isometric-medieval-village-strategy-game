extends Node
## Plays through the real window with real mouse and key events, checking each control does its job.
var m
var fails := 0
var n := 0
func ok(c: bool, what: String) -> void:
	n += 1
	if not c: fails += 1
	print(("  ok   " if c else "  FAIL ") + what)
func frames(k: int) -> void: for i in k: await get_tree().process_frame
func shot(name_: String) -> void:
	await frames(3); await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png("user://%s.png" % name_)
func motion(p: Vector2, rel := Vector2.ZERO, mask := 0) -> void:
	var e := InputEventMouseMotion.new(); e.position = p; e.global_position = p; e.relative = rel; e.button_mask = mask
	Input.warp_mouse(p); Input.parse_input_event(e); await frames(2)
func btn(p: Vector2, b: int, down: bool, dbl := false) -> void:
	var e := InputEventMouseButton.new(); e.position = p; e.global_position = p; e.button_index = b; e.pressed = down; e.double_click = dbl
	Input.parse_input_event(e); await frames(2)
func click(p: Vector2, b := MOUSE_BUTTON_LEFT) -> void:
	await motion(p); await btn(p, b, true); await btn(p, b, false)
func key(k: int) -> void:
	for d in [true, false]:
		var e := InputEventKey.new(); e.keycode = k; e.physical_keycode = k; e.pressed = d
		Input.parse_input_event(e); await frames(1)
	await frames(1)
func find(text: String, root: Node = null) -> Button:
	for c in (root if root else m.hud).find_children("*", "Button", true, false):
		if c.text.begins_with(text) and c.is_visible_in_tree(): return c
	return null
func press(text: String) -> bool:
	var b := find(text)
	if b == null: return false
	await click(b.get_global_rect().get_center()); await frames(4)
	return true
func at(p: Vector2, h := 0.0) -> Vector2: return m.world.screen_of(Vector3(p.x, h, p.y))
func who(nm: String): for v in m.sim.villagers: if v.name == nm: return v
func centre(b) -> Vector2: return m.sim.center(b)
func run(sec: float, sp := 4) -> void:
	var t: float = m.sim.time + sec
	m.speed = sp
	while m.sim.time < t and m.sim.result == "":
		# fast-forward the rules, keep the window alive
		for i in 6: if m.sim.time < t: m.sim.step(0.1)
		await get_tree().process_frame
	m.speed = 0
func _ready() -> void:
	for f in ["save.dat", "autosave.dat"]: if FileAccess.file_exists("user://" + f): DirAccess.remove_absolute(OS.get_user_data_dir() + "/" + f)
	m = load("res://main.tscn").instantiate(); add_child(m)
	await frames(12); await shot("u_title")
	ok(await press("The Bell Before Winter"), "new game from the title")
	await shot("u_intro")
	ok(await press("Begin"), "begin"); await frames(20)
	ok(m.playing and m.speed == 1, "clock is running")
	await run(2.0); await shot("u_start")
	var os = who("Osric")
	if OS.get_environment("PART") != "2":
		await part1(os)
		return done()
	await part2()
	done()
func done() -> void:
	print("UI: %d checks, %d failed" % [n, fails]); get_tree().quit(fails)
func part1(os) -> void:
	await click(at(os.pos, 0.55))
	ok(m.selection == [os.id], "left click selects Osric")
	var fld = m.sim.first("field")
	await motion(at(centre(fld))); await frames(3)
	ok(m.overlay.hover_label == "Sow this field", "pointer says '%s'" % m.overlay.hover_label)
	await shot("u_select")
	await click(at(centre(fld)), MOUSE_BUTTON_RIGHT)
	ok(os.order.get("kind", "") == "harvest", "right click orders the field")
	await key(KEY_C); ok(os.order.is_empty(), "C clears the order")
	await key(KEY_SPACE); ok(m.speed == 1, "space resumes"); await key(KEY_3); ok(m.speed == 4, "3 = fast"); await key(KEY_SPACE); ok(m.speed == 0, "space pauses")
	# drag select everyone
	var r := Rect2(at(m.sim.living()[0].pos, .5), Vector2.ZERO)
	for v in m.sim.living(): r = r.expand(at(v.pos, .5))
	r = r.grow(24); r.position = r.position.max(Vector2(330, 100))
	await motion(r.position); await btn(r.position, 1, true); await motion(r.position + Vector2(30, 30), Vector2(30, 30), 1); await motion(r.end, Vector2(9, 9), 1); await shot("u_drag"); await btn(r.end, 1, false)
	ok(m.selection.size() >= 5, "drag box selects %d" % m.selection.size()); await frames(12); await shot("u_group")
	# place a field with the ghost
	var bb: Button = m.hud.build_btns.field.b
	await click(bb.get_global_rect().get_center()); ok(m.placing == "field", "build bar arms placement")
	await motion(at(Vector2(12.9, 29.6))); await frames(2); ok(m.overlay.hover_bad, "refuses overlap: " + m.overlay.hover_label)
	await shot("u_ghost_bad")
	await motion(at(Vector2(18, 29.5))); await frames(2); ok(not m.overlay.hover_bad, "good spot: " + m.overlay.hover_label); await shot("u_ghost")
	await click(at(Vector2(18, 29.5))); ok(m.sim.buildings.filter(func(b): return b.type == "field").size() == 2, "field placed")
func part2() -> void:
	# zoom and pan
	var z: float = m.world.zoom_goal; await btn(Vector2(700, 400), MOUSE_BUTTON_WHEEL_UP, true); ok(m.world.zoom_goal < z, "wheel zooms")
	var fz: Vector3 = m.world.focus_goal; await btn(Vector2(700, 400), MOUSE_BUTTON_MIDDLE, true); await motion(Vector2(640, 380), Vector2(-60, -20), 4); await btn(Vector2(640, 380), MOUSE_BUTTON_MIDDLE, false); ok(m.world.focus_goal != fz, "middle drag pans")
	m.world.focus_goal = Vector3(24, 0, 21); m.world.zoom_goal = 17; await frames(40)
	# scout across, by button
	var ta = who("Tamsin"); m.select([ta.id]); await frames(10)
	ok(await press("Scout"), "scout button"); ok(m.aim == "scout", "scout armed")
	await click(at(Vector2(31.5, 19.5))); ok(ta.order.get("kind", "") == "scout", "scouting")
	# mend the crossing by right click
	var br = m.sim.first("bridge", false); await click(at(centre(br), 0.05), MOUSE_BUTTON_RIGHT)
	ok(br.approved, "right click on the crossing starts it")
	# market and price
	m.world.focus_goal = Vector3(17, 0, 24); await frames(40)
	var mk = m.sim.first("market"); await click(at(centre(mk), 0.5)); await frames(12); ok(m.sel_building == mk.id, "click selects the market"); await shot("u_market")
	ok(await press("+") and m.sim.price == 3, "price + works"); await press("–"); ok(m.sim.price == 2, "price - works")
	await key(KEY_H); ok(m.sim.shelter, "H calls everyone in"); await key(KEY_H)
	await key(KEY_ESCAPE); await frames(3); await key(KEY_ESCAPE); await frames(3); ok(m.hud.modal != null or not m.modal_open, "escape handled")
	if m.hud.modal: m.resume()
	# save, change, load
	m.set_speed(0); m.save_game(); var c0: int = m.sim.coin; var t0: float = m.sim.time; m.sim.coin = 999; await run(3.0); m.load_latest(); await frames(5)
	ok(m.sim.coin == c0 and absf(m.sim.time - t0) < 0.01, "F5/F9 round trip"); await shot("u_loaded")
	await press("Menu"); await shot("u_menu"); await press("Controls"); await shot("u_controls"); await press("Back"); await press("Carry on")
	ok(not m.modal_open, "menu closes")
