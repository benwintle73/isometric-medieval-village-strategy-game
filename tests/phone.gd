extends "res://tests/ui.gd"
## The phone layout, driven by finger events. WW_PHONE=1, window shaped like a phone.
func finger(i: int, p: Vector2, down: bool) -> void:
	var e := InputEventScreenTouch.new(); e.index = i; e.position = get_viewport().get_screen_transform() * p; e.pressed = down
	Input.parse_input_event(e); await frames(2)
func slide(i: int, a: Vector2, b: Vector2) -> void:
	var x := get_viewport().get_screen_transform()
	var e := InputEventScreenDrag.new(); e.index = i; e.position = x * b; e.relative = x.basis_xform(b - a)
	Input.parse_input_event(e); await frames(2)
func tap(p: Vector2) -> void:
	await finger(0, p, true); await finger(0, p, false); await frames(3)
func press(text: String) -> bool:
	var b := find(text)
	if b == null: return false
	await tap(b.get_global_rect().get_center()); await frames(3)
	return true
func fits(what: String) -> void:
	var out := []
	var box := Rect2(Vector2(-10, -14), m.hud.size + Vector2(20, 28))
	for c in m.hud.find_children("*", "Control", true, false):
		if c.is_visible_in_tree() and (c is Button or c is Label) and c.text != "" and not (c.get_parent() is ScrollContainer) and not box.encloses(c.get_global_rect()):
			if m.hud.goals_scroll.is_ancestor_of(c): continue
			if m.hud.modal and m.hud.modal.is_ancestor_of(c) and c.get_global_rect().end.x <= box.end.x: continue   # long pages scroll
			out.append(c.text.left(20))
	ok(out.is_empty(), what + " fits the screen " + str(out))
func _ready() -> void:
	for f in ["save.dat", "autosave.dat"]: if FileAccess.file_exists("user://" + f): DirAccess.remove_absolute(OS.get_user_data_dir() + "/" + f)
	m = load("res://main.tscn").instantiate(); add_child(m)
	await frames(12); await shot("p_title"); fits("title")
	await press("Controls"); await shot("p_controls"); await press("Back")
	ok(await press("The Bell Before Winter"), "new game"); await shot("p_intro"); fits("intro")
	if find("Begin").get_global_rect().end.y > m.hud.size.y: find("Begin").pressed.emit()
	else: await press("Begin")
	ok(m.playing and m.speed == 1, "begins"); await frames(20)
	await run(2.0); await shot("p_start"); fits("village")
	var os = who("Osric")
	await tap(at(os.pos, 0.55)); ok(m.selection == [os.id], "tap selects Osric"); await frames(12); await shot("p_select"); fits("person")
	var spot := Vector2.ZERO; var bd := 0.0; var fl = m.sim.first("field")
	for x in fl.w: for y in fl.h:
		var q := Vector2(fl.tile) + Vector2(x + 0.5, y + 0.5); var d := 1e9
		for v in m.sim.living(): d = minf(d, v.pos.distance_to(q))
		if d > bd and m.hud.clear_view().has_point(at(q)): bd = d; spot = q
	await tap(at(spot)); ok(os.order.get("kind", "") == "harvest", "tap the field gives the order"); await frames(12)
	ok(await press("Clear") and os.order.is_empty(), "Clear")
	await press("More"); await frames(12); await shot("p_more"); fits("person, more"); await press("Less")
	await press("X"); ok(m.selection.is_empty(), "X lets go")
	var f0: Vector3 = m.world.focus_goal
	var c: Vector2 = m.hud.size * Vector2(0.5, 0.45)
	await finger(0, c, true)
	for i in 6: await slide(0, c + Vector2(i * 12, 0), c + Vector2(i * 12 + 12, 0))
	await finger(0, c + Vector2(72, 0), false); ok(m.world.focus_goal.distance_to(f0) > 1 and m.selection.is_empty(), "drag looks around")
	var z: float = m.world.zoom_goal
	await finger(0, c, true); await finger(1, c + Vector2(60, 0), true)
	for i in 5: await slide(1, c + Vector2(60 + i * 12, 0), c + Vector2(72 + i * 12, 0))
	await finger(1, c + Vector2(120, 0), false); await finger(0, c, false); ok(m.world.zoom_goal < z * 0.7, "pinch zooms %.1f to %.1f" % [z, m.world.zoom_goal])
	m.world.focus_goal = Vector3(16, 0, 27); m.world.zoom_goal = 26.0; await frames(30)
	ok(await press("Build"), "build menu"); await shot("p_build"); fits("build menu")
	await tap(m.hud.build_btns.field.b.get_global_rect().get_center()); ok(m.placing == "field", "field chosen")
	await tap(at(Vector2(12.9, 29.6))); await frames(12); ok(m.ghost_bad, "refuses: " + m.ghost_note)
	await tap(at(Vector2(18, 29.5))); await frames(12); ok(not m.ghost_bad, "allows: " + m.ghost_note); await shot("p_place"); fits("placing")
	await press("Build here"); ok(m.sim.buildings.filter(func(b): return b.type == "field").size() == 2 and m.placing == "", "field placed")
	await tap(m.hud.roster_cards[os.id].get_global_rect().get_center()); ok(m.selection == [os.id], "portrait selects"); await frames(30)
	await press("Scout"); await frames(12); await shot("p_aim"); await tap(at(os.pos + Vector2(2, 3))); ok(os.order.get("kind", "") == "scout", "scout by tapping")
	await press("X"); await press("Goals"); await frames(12); await shot("p_goals"); fits("goals"); await press("Goals")
	await press("+"); ok(m.sim.price == 3, "price")
	await tap(at(centre(m.sim.first("market")), 0.5)); await frames(12); ok(m.sel_building >= 0, "tap opens the market"); await shot("p_market"); fits("market"); await press("X")
	await press("Menu"); await shot("p_menu"); await press("Settings"); await shot("p_settings"); await press("Back"); await press("Carry on"); ok(not m.modal_open, "menu closes")
	m.sim.result = "win"; m.sim.result_why = "6 of the first six saw the spring, and the barn is still standing."; m.modal_open = true; m.hud.ending(m.sim); await frames(5); await shot("p_end"); fits("ending")
	done()
