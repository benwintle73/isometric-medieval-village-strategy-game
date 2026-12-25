extends Node
## Input, time, saving, and the messenger between Sim, World and Hud.

const D = preload("res://sim/defs.gd")
const SAVE := "user://save.dat"
const AUTO := "user://autosave.dat"
var sim: Sim
var world: World
var hud: Hud
var overlay: Overlay
var audio: Audio
var speed := 0
var last_speed := 1
var playing := false
var modal_open := true
var acc := 0.0
var selection: Array = []
var sel_building := -1
var hover_villager := -1
var hover_building := -1
var placing := ""
var aim := ""            # an order button waiting for its target
var press_at := Vector2.ZERO
var pressing := false
var panning := false
var hint_id := ""
var hint_age := 0.0
var moved_cam := false
var opts := {"fullscreen": true, "edge": false, "slow": true, "hints": true}
var refresh_t := 0.0
var sfx_t := 0.0
# fingers
var touch := false
var phone := false
var fingers := {}
var press_t := 0
var ghost_p := Vector2.ZERO
var ghost_note := ""
var ghost_bad := true

func _ready() -> void:
	load_settings()
	world = World.new()
	add_child(world)
	var pl := CanvasLayer.new()
	pl.layer = 1
	add_child(pl)
	var page := ColorRect.new()
	page.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	page.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var pm := ShaderMaterial.new()
	pm.shader = load("res://view/shaders/page.gdshader")
	page.material = pm
	world.page_mat = pm
	page.resized.connect(func(): pm.set_shader_parameter("aspect", page.size.x / maxf(page.size.y, 1)))
	pl.add_child(page)
	var ul := CanvasLayer.new()
	ul.layer = 2
	add_child(ul)
	audio = Audio.new()
	audio.vol = opts.get("vol", audio.vol)
	add_child(audio)
	overlay = Overlay.new()
	overlay.main = self
	overlay.theme = Style.build()
	ul.add_child(overlay)
	hud = Hud.new()
	hud.main = self
	ul.add_child(hud)
	hud.cal.main = self
	if OS.has_environment("WW_FAST"):   # software-rendered test runs
		get_viewport().msaa_3d = Viewport.MSAA_DISABLED
		RenderingServer.directional_shadow_atlas_set_size(1024, true)
	get_window().size_changed.connect(_fit)
	_fit()
	apply_settings()
	get_tree().auto_accept_quit = false
	go_title()

func _notification(what: int) -> void:
	if what == NOTIFICATION_WM_CLOSE_REQUEST: quit()

func quit() -> void:
	if playing and sim and sim.result == "": save_game(true)
	get_tree().quit()

## Small screens get bigger paper and a different arrangement of it.
func _fit() -> void:
	var css := Vector2(get_window().size)
	if OS.has_feature("web"): css /= maxf(DisplayServer.screen_get_scale(), 1.0)
	var small: bool = OS.has_environment("WW_PHONE") or (OS.has_feature("web") or OS.has_feature("mobile")) and minf(css.x, css.y) < 600
	var land := css.x > css.y
	if small:
		touch = touch or DisplayServer.is_touchscreen_available() or OS.has_environment("WW_PHONE")
		get_window().content_scale_size = Vector2i(int(400.0 * css.x / css.y), 400) if land else Vector2i(400, int(400.0 * css.y / css.x))
	else: get_window().content_scale_size = Vector2i(1440, 810)
	if small and not phone:   # a phone's screen is far finer than the drawing needs
		get_viewport().scaling_3d_scale = 0.75
		RenderingServer.directional_shadow_atlas_set_size(2048, true)
	world.zoom_max = 46.0 if small and not land else 34.0
	if small != phone or (small and land != hud.land):
		phone = small
		hud.relayout.call_deferred(small, land)

func _start_zoom() -> float: return 26.0 if phone and not hud.land else 17.0

# ------------------------------------------------------------------ flow

func go_title() -> void:
	playing = false
	modal_open = true
	overlay.hover_label = ""
	if sim == null or sim.time > 60 or not hud.modal:
		sim = Sim.new()
		sim.new_game(3)
		sim.events.clear()
		world.bind(sim)
	world.focus_goal = Vector3(15, 0, 25)
	world.zoom_goal = 19.0 if not phone else 30.0
	speed = 1
	hud.show_game(false)
	hud.clear_toasts()
	hud.title(has_save())

func start_new() -> void:
	_reset_view()
	sim = Sim.new()
	sim.new_game(int(Time.get_unix_time_from_system()) % 100000)
	world.bind(sim)
	playing = true
	modal_open = true
	speed = 0
	last_speed = 1
	hud.show_game(true)
	hud.intro()
	audio.play("page")

func _reset_view() -> void:
	selection = []
	sel_building = -1
	placing = ""
	aim = ""
	hint_id = ""
	moved_cam = false
	overlay.bubbles.clear()
	hud.clear_toasts()
	hud.roster_sig = ""; hud.goals_sig = ""; hud.alert_sig = ""; hud.panel_sig = ""
	world.hide_ghost()
	world.focus_goal = Vector3(14.6, 0, 25.4)
	world.zoom_goal = _start_zoom()

func resume() -> void:
	modal_open = false
	hud.close_modal()
	set_speed(last_speed)

func open_menu() -> void:
	modal_open = true
	if speed > 0: last_speed = speed
	speed = 0
	hud.menu()

func keep_playing() -> void:
	sim.cmd_keep_playing()
	modal_open = false
	hud.close_modal()
	hud.goals_sig = ""
	set_speed(1)

func has_save() -> bool: return FileAccess.file_exists(SAVE) or FileAccess.file_exists(AUTO)

func save_game(auto := false) -> bool:
	if sim == null or not playing or (sim.result != "" and not sim.free_play): return false
	sim.flags["cam"] = [world.focus_goal, world.zoom_goal]
	var ok := sim.save(AUTO if auto else SAVE)
	if not auto: hud.toast("Saved." if ok else "Could not save: the disk refused.", "good" if ok else "threat", Vector2(-1, -1))
	return ok

func load_latest() -> void:
	var best := ""
	var bt := -1
	for p in [SAVE, AUTO]:
		if FileAccess.file_exists(p) and int(FileAccess.get_modified_time(p)) >= bt:
			bt = FileAccess.get_modified_time(p)
			best = p
	var s := Sim.load_from(best) if best != "" else null
	if s == null:
		hud.toast("That save could not be read.", "warn", Vector2(-1, -1))
		return
	_reset_view()
	sim = s
	world.bind(sim)
	if sim.flags.has("cam"):
		world.focus_goal = sim.flags.cam[0]; world.zoom_goal = sim.flags.cam[1]
		world.focus = world.focus_goal; world.zoom = world.zoom_goal
	playing = true
	modal_open = false
	hud.close_modal()
	hud.show_game(true)
	speed = 0
	last_speed = 1
	hud.toast("Resumed on day %d, paused. Space to carry on." % (sim.yday() + 1), "season", Vector2(-1, -1))

func load_settings() -> void:
	var c := ConfigFile.new()
	if c.load("user://settings.cfg") == OK:
		for k in opts: opts[k] = c.get_value("opts", k, opts[k])
		opts["vol"] = {"music": c.get_value("vol", "music", 0.55), "sound": c.get_value("vol", "sound", 0.8)}

func save_settings() -> void:
	var c := ConfigFile.new()
	for k in ["fullscreen", "edge", "slow", "hints"]: c.set_value("opts", k, opts[k])
	for k in audio.vol: c.set_value("vol", k, audio.vol[k])
	c.save("user://settings.cfg")

func apply_settings() -> void:
	if DisplayServer.get_name() == "headless" or "--windowed" in OS.get_cmdline_args() or OS.has_feature("web"): return
	var m := DisplayServer.WINDOW_MODE_FULLSCREEN if opts.fullscreen else DisplayServer.WINDOW_MODE_WINDOWED
	if DisplayServer.window_get_mode() != m: DisplayServer.window_set_mode(m)

func set_speed(s: int) -> void:
	if s == speed: return
	if speed > 0: last_speed = speed
	speed = s
	audio.play("click")

func set_price(d: int) -> void:
	sim.cmd_price(sim.price + d)
	audio.play("coin")

func toggle_shelter() -> void:
	sim.cmd_shelter(not sim.shelter)
	audio.play("bell_one", 0.6)

func job_name(v) -> String:
	if v.age < D.INFANT_AGE: return "Baby"
	if v.age < D.WORK_AGE: return "Child"
	if v.age >= D.RETIRE_AGE: return "Retired"
	return D.OCCUPATIONS[v.occ].name if v.occ != "" else "Unemployed"

func act(err: String) -> bool:
	if err != "":
		hud.toast(err, "warn", Vector2(-1, -1))
		audio.play("bad")
		return false
	audio.play("click")
	return true

# ------------------------------------------------------------------ selection

func select(ids: Array, focus := false, add := false) -> void:
	sel_building = -1
	aim = ""
	var out: Array = selection.duplicate() if add else []
	for i in ids:
		if i in out and add: out.erase(i)
		elif not i in out: out.append(i)
	selection = out
	audio.play("click", 0.7)
	if focus and not ids.is_empty():
		var v := sim.villager(ids[0])
		if v: look_at_p(v.pos)

func pick_site(id: int) -> void:
	selection = []
	sel_building = id
	var b := sim.building(id)
	if b: look_at_p(sim.center(b))

func look_at_p(p: Vector2) -> void:
	world.focus_goal = Vector3(p.x, 0, p.y)

func begin_place(type: String) -> void:
	aim = ""
	placing = "" if placing == type else type
	if placing == "": world.hide_ghost()
	elif touch: ghost_p = world.ground_at(overlay.size * Vector2(0.5, 0.42))

func cancel_aim() -> void:
	placing = ""
	aim = ""
	world.hide_ghost()

func confirm_place() -> void:
	if placing != "" and act(sim.cmd_place(placing, _ghost_tile())):
		audio.play("place")
		cancel_aim()

func press_order(kind: String) -> void:
	if selection.is_empty(): return
	placing = ""
	match kind:
		"clear": act(sim.cmd_clear(selection))
		"haul", "retreat": act(sim.cmd_order(selection, {"kind": kind}))
		_: aim = "" if aim == kind else kind

func _targeted(p: Vector2, screen: Vector2) -> Dictionary:
	# what the armed order button would do here
	var t := Vector2i(p.floor())
	var b := sim.building(world.pick_building(screen))
	match aim:
		"move": return {"order": {"kind": "move", "tile": t}, "label": "Move here"}
		"scout": return {"order": {"kind": "scout", "tile": t}, "label": "Scout here"}
		"harvest":
			if b and b.type == "field": return {"order": {"kind": "harvest", "bid": b.id}, "label": "Work this field"}
			return {"err": "Click a field"}
		"build":
			if b and b.known and not b.done:
				var r := {"order": {"kind": "build", "bid": b.id}, "label": "Build this"}
				if not b.approved: r["approve"] = b.id
				return r
			if b and b.hp < D.BUILDINGS[b.type].hp - 1 and b.type != "field": return {"order": {"kind": "build", "bid": b.id}, "label": "Mend this"}
			return {"err": "Click something unfinished or broken"}
		"guard":
			var v := world.pick_villager(screen)
			if v >= 0 and not (selection.size() == 1 and selection[0] == v): return {"order": {"kind": "guard", "vid": v}, "label": "Escort %s" % sim.villager(v).name}
			if b and b.known: return {"order": {"kind": "guard", "bid": b.id}, "label": "Protect this"}
			return {"order": {"kind": "guard", "pos": Vector2(t) + Vector2(0.5, 0.5)}, "label": "Hold here"}
	return {}

func _give(c: Dictionary) -> void:
	if c.has("err") or c.is_empty(): return
	if c.has("approve"):
		var e := sim.cmd_approve(c.approve)
		if e != "":
			act(e)
			return
	if act(sim.cmd_order(selection, c.order)):
		sim.flags["ordered"] = true
		var m := press_at if touch else overlay.get_global_mouse_position()
		overlay.float_text(world.ground_at(m), c.label, Style.INK)
	if not Input.is_key_pressed(KEY_SHIFT): aim = ""

# ------------------------------------------------------------------ input

## Two fingers move and zoom the page. One finger arrives below as an emulated mouse.
func _input(e: InputEvent) -> void:
	if e is InputEventScreenTouch:
		touch = true
		if e.pressed: fingers[e.index] = e.position
		else: fingers.erase(e.index)
		if fingers.size() > 1: pressing = false; panning = false
	elif e is InputEventScreenDrag and fingers.has(e.index):
		if fingers.size() == 2 and playing and not modal_open:
			var o: Vector2 = fingers.values()[0] if fingers.keys()[1] == e.index else fingers.values()[1]
			var was: Vector2 = fingers[e.index]
			_zoom(clampf(was.distance_to(o) / maxf(e.position.distance_to(o), 20.0), 0.8, 1.25), (e.position + o) * 0.5)
			_pan_pixels((was - e.position) * 0.5)
		fingers[e.index] = e.position

func _touch_input(e: InputEvent) -> void:
	if e is InputEventMouseMotion:
		if not pressing: return
		if panning or e.position.distance_to(press_at) > 12:
			_pan_pixels(-e.relative if panning else press_at - e.position)
			panning = true
	elif e is InputEventMouseButton and e.button_index == MOUSE_BUTTON_LEFT:
		if e.pressed:
			press_at = e.position
			press_t = Time.get_ticks_msec()
			pressing = fingers.size() < 2
			panning = false
			return
		if pressing and not panning: _tap(e.position)
		pressing = false
		panning = false

func _tap(at: Vector2) -> void:
	if placing != "":
		ghost_p = world.ground_at(at)
		return
	if aim != "":
		var c := _targeted(world.ground_at(at), at)
		if c.has("err"): act(c.err.replace("Click", "Tap") + ".")
		else: _give(c)
		return
	var v := world.pick_villager(at, 1.5 if selection.is_empty() else 1.0)
	if v >= 0 and not (selection.size() == 1 and selection[0] == v):   # tapping where they already stand means the ground
		select([v], false, Time.get_ticks_msec() - press_t > 420)
		return
	if not selection.is_empty():
		var c := _context(at)
		if not c.is_empty() and c.get("order", {}).get("kind", "move") != "move":
			_give(c)
			return
	selection = []
	sel_building = world.pick_building(at)
	if sel_building >= 0: audio.play("click", 0.7)

func _unhandled_input(e: InputEvent) -> void:
	if e is InputEventKey and e.pressed and not e.echo: _key(e)
	if modal_open or not playing: return
	if e is InputEventMouse and e.device == InputEvent.DEVICE_ID_EMULATION:
		_touch_input(e)
		return
	if e is InputEventMouseMotion and e.relative != Vector2.ZERO and not phone: touch = false   # a real mouse took over
	if e is InputEventMouseButton:
		match e.button_index:
			MOUSE_BUTTON_WHEEL_UP: if e.pressed: _zoom(0.88)
			MOUSE_BUTTON_WHEEL_DOWN: if e.pressed: _zoom(1.13)
			MOUSE_BUTTON_MIDDLE: panning = e.pressed
			MOUSE_BUTTON_LEFT:
				if e.pressed: _left_down(e)
				else: _left_up(e)
			MOUSE_BUTTON_RIGHT:
				if e.pressed:
					if placing != "": placing = ""; world.hide_ghost()
					elif aim != "": aim = ""
					elif not selection.is_empty():
						_give(_context(e.position))
	elif e is InputEventMouseMotion:
		if panning: _pan_pixels(-e.relative)
		if pressing and not overlay.dragging and e.position.distance_to(press_at) > 8 and placing == "" and aim == "":
			overlay.dragging = true
			overlay.drag_from = press_at
	elif e is InputEventMagnifyGesture: _zoom(1.0 / e.factor)
	elif e is InputEventPanGesture: _pan_pixels(e.delta * 12.0)

func _context(screen: Vector2) -> Dictionary:
	var ids := selection
	var beast := world.pick_beast(screen)
	var v := world.pick_villager(screen)
	var p := world.ground_at(screen)
	if beast < 0 and v < 0:
		var b := sim.building(world.pick_building(screen))
		if b and b.type != "field" and b.type != "bridge": p = Vector2(b.tile) + Vector2(0.5, 0.5)
	return sim.context(ids, p, v, beast)

func _left_down(e: InputEventMouseButton) -> void:
	press_at = e.position
	if placing != "":
		var err := sim.cmd_place(placing, _ghost_tile())
		if act(err):
			audio.play("place")
			if not e.shift_pressed:
				placing = ""
				world.hide_ghost()
		return
	if aim != "":
		var c := _targeted(world.ground_at(e.position), e.position)
		if c.has("err"): act(c.err + ".")
		else: _give(c)
		return
	pressing = true

func _left_up(e: InputEventMouseButton) -> void:
	if not pressing: return
	pressing = false
	if overlay.dragging:
		overlay.dragging = false
		var r := Rect2(press_at, e.position - press_at).abs()
		var ids := []
		for id in world.actors:
			var a: Actor = world.actors[id]
			if a.visible and r.has_point(world.screen_of(a.position + Vector3(0, 0.5, 0))): ids.append(id)
		select(ids, false, e.shift_pressed)
		return
	var v := world.pick_villager(e.position)
	if v >= 0:
		select([v], false, e.shift_pressed)
		var p := sim.villager(v)
		if p.order.is_empty(): sim.bark(p, "idle" if p.status == "Nothing to do" else "order", 0.15)
		return
	var b := world.pick_building(e.position)
	selection = []
	sel_building = b
	if b >= 0: audio.play("click", 0.7)

func _key(e: InputEventKey) -> void:
	if e.keycode == KEY_ESCAPE:
		if modal_open:
			if playing and hud.modal and sim.result == "" : resume()
		elif placing != "" or aim != "":
			placing = ""; aim = ""; world.hide_ghost()
		elif playing: open_menu()
		return
	if not playing or modal_open: return
	match e.keycode:
		KEY_SPACE: set_speed(0 if speed > 0 else last_speed); sim.flags["paused"] = true
		KEY_1: set_speed(1)
		KEY_2: set_speed(2)
		KEY_3: set_speed(4)
		KEY_M: press_order("move")
		KEY_V: press_order("harvest")
		KEY_B: press_order("build")
		KEY_L: press_order("haul")
		KEY_T: press_order("scout")
		KEY_G: press_order("guard")
		KEY_R: press_order("retreat")
		KEY_C: if not selection.is_empty(): press_order("clear")
		KEY_H: toggle_shelter()
		KEY_F: if not selection.is_empty(): look_at_p(sim.villager(selection[0]).pos)
		KEY_F5: save_game()
		KEY_F9: if has_save(): load_latest()
		KEY_TAB:
			var l := sim.living().filter(func(v): return v.age >= D.INFANT_AGE)
			var i := -1
			for k in l.size(): if selection.size() and l[k].id == selection[0]: i = k
			if l.size(): select([l[(i + 1) % l.size()].id], true)

func _zoom(k: float, at := Vector2(-1, -1)) -> void:
	var m := at if at.x >= 0 else overlay.get_global_mouse_position()
	var before := world.ground_at(m)
	var old := world.zoom_goal
	world.zoom_goal = clampf(world.zoom_goal * k, 8.5, world.zoom_max)
	var f := 1.0 - world.zoom_goal / old
	world.focus_goal += Vector3(before.x - world.focus_goal.x, 0, before.y - world.focus_goal.z) * f
	moved_cam = true

func _pan_pixels(d: Vector2) -> void:
	var a := world.ground_at(Vector2.ZERO)
	var b := world.ground_at(d)
	world.focus_goal += Vector3(b.x - a.x, 0, b.y - a.y)
	world.focus = world.focus_goal
	moved_cam = true

func _pan_keys(dt: float) -> void:
	var d := Vector2.ZERO
	if Input.is_key_pressed(KEY_W) or Input.is_key_pressed(KEY_UP): d.y -= 1
	if Input.is_key_pressed(KEY_S) or Input.is_key_pressed(KEY_DOWN): d.y += 1
	if Input.is_key_pressed(KEY_A) or Input.is_key_pressed(KEY_LEFT): d.x -= 1
	if Input.is_key_pressed(KEY_D) or Input.is_key_pressed(KEY_RIGHT): d.x += 1
	if opts.edge and get_window().has_focus():
		var m := overlay.get_global_mouse_position()
		var s := overlay.size
		if m.x < 4: d.x -= 1
		if m.x > s.x - 4: d.x += 1
		if m.y < 4: d.y -= 1
		if m.y > s.y - 4: d.y += 1
	if d != Vector2.ZERO:
		moved_cam = true
		d = d.normalized() * dt * world.zoom_goal * 0.85
		world.focus_goal += Vector3(d.x * 0.707 + d.y * 1.17, 0, -d.x * 0.707 + d.y * 1.17)

func _ghost_tile() -> Vector2i:
	var d: Dictionary = D.BUILDINGS[placing]
	var p := ghost_p if touch else world.ground_at(overlay.get_global_mouse_position())
	return Vector2i((p - Vector2(d.w, d.h) * 0.5).round())

func _hover() -> void:
	overlay.hover_label = ""
	overlay.hover_bad = false
	hover_villager = -1
	hover_building = -1
	if modal_open or not playing or overlay.dragging: return
	if touch:
		if placing != "":
			var t := _ghost_tile()
			var why := sim.can_place(placing, t)
			if why == "" and sim.coin < D.BUILDINGS[placing].coin: why = "Not enough coin"
			world.show_ghost(placing, t, why == "")
			ghost_bad = why != ""
			ghost_note = why if ghost_bad else _place_note(placing, t)
			if not phone: overlay.hover_label = ghost_note
		return
	var on_ui := get_viewport().gui_get_hovered_control() != null
	if on_ui and placing == "":
		return
	var m := overlay.get_global_mouse_position()
	if placing != "":
		if on_ui:
			world.hide_ghost()
			return
		var t := _ghost_tile()
		var why := sim.can_place(placing, t)
		if why == "" and sim.coin < D.BUILDINGS[placing].coin: why = "Not enough coin"
		world.show_ghost(placing, t, why == "")
		overlay.hover_bad = why != ""
		if why != "": overlay.hover_label = why
		else: overlay.hover_label = _place_note(placing, t)
		return
	hover_villager = world.pick_villager(m)
	if hover_villager < 0: hover_building = world.pick_building(m)
	if aim != "":
		var c := _targeted(world.ground_at(m), m)
		overlay.hover_label = c.get("label", c.get("err", ""))
		overlay.hover_bad = c.has("err")
	elif not selection.is_empty():
		var c := _context(m)
		overlay.hover_label = "" if c.is_empty() else c.label
		if c.get("order", {}).get("kind", "") == "move": overlay.hover_label = ""

func _place_note(type: String, t: Vector2i) -> String:
	var d: Dictionary = D.BUILDINGS[type]
	var c := Vector2(t) + Vector2(d.w, d.h) * 0.5
	var store := sim._nearest_store(c)
	var steps := int(c.distance_to(sim.center(store))) if store else 0
	match type:
		"field":
			var r := 0
			for y in d.h: for x in d.w: if sim.terrain[(t.y + y) * D.W + t.x + x] == Sim.RICH: r += 1
			return "%s, %d paces from the nearest store%s" % ["Rich soil" if r > 8 else ("Part rich soil" if r > 0 else "Ordinary soil"), steps, "" if sim.season() == 0 else ". Too late to sow until spring"]
		"watchpost": return "Watches 11 paces round. Barn is %d away" % int(c.distance_to(sim.center(sim.first("barn"))))
		"granary": return "%d paces from the nearest store" % steps
		"brazier": return "Unnerves anything within 5 paces"
	return "Timber must be carried %d paces" % steps if d.timber > 0 else "Place here"

# ------------------------------------------------------------------ the loop

func _process(dt: float) -> void:
	dt = minf(dt, 0.1)
	if sim == null: return
	if not modal_open: _pan_keys(dt)
	var free: Rect2 = hud.clear_view()
	world.off_goal = free.get_center() / hud.size - Vector2(0.5, 0.5) if hud.size.y > 0 else Vector2.ZERO
	if not playing: world.focus_goal = Vector3(15 + sin(world.clock * 0.05) * 3, 0, 25 + cos(world.clock * 0.04) * 2)
	if speed > 0 and (not modal_open or not playing):
		acc += dt * speed
		var n := 0
		while acc >= Sim.TICK and n < 8:
			acc -= Sim.TICK
			n += 1
			sim.step(Sim.TICK)
			if sim.result != "" and not sim.free_play: break
		if n >= 8: acc = 0.0
	_events()
	world.sync(dt, float(speed))
	audio.mood(dt, world._night(), sim.season() == 3, world.rain_v, not sim.creatures.is_empty() and playing)
	_work_sounds(dt)
	if not playing: return
	selection = selection.filter(func(i): var v := sim.villager(i); return v != null and v.alive)
	_hover()
	refresh_t -= dt
	if refresh_t <= 0:
		refresh_t = 0.12
		hud.refresh(sim)
		_hints(0.12)
		if phone: hud.tidy()

func _events() -> void:
	var evs := sim.events
	sim.events = []
	for e in evs:
		match e.e:
			"bark":
				if playing or randf() < 0.3: if playing: overlay.say(e.id, e.text, e.key)
			"log":
				if playing: hud.toast(e.text, e.k, e.pos)
			"bell":
				world.bell_ring = 6.0
				if playing: audio.play("bell", 1.0, 0.0, 3.0); _slow_down()
			"sighted":
				if playing:
					audio.play("sting")
					hud.big("Marsh folk!")
					_slow_down()
			"slain": world.puff(Vector3(e.pos.x, 0.4, e.pos.y), Color(0.34, 0.36, 0.24), 9, 1.2, 0.16)
			"hit":
				audio.play("hit", 0.7)
				world.puff(Vector3(e.pos.x, 0.6, e.pos.y), Color(0.42, 0.40, 0.28), 2, 0.8, 0.08, 0.5)
			"hurt": audio.play("hit", 0.9); world.puff(Vector3(e.pos.x, 0.7, e.pos.y), Color(0.75, 0.22, 0.15), 3, 0.7, 0.06, 0.5)
			"munch": audio.play("munch", 0.7)
			"thud":
				audio.play("thud", 1.0 if e.big else 0.35)
				if world.sites.has(e.id): world.sites[e.id].jolt = 1.0
				world.puff(Vector3(e.pos.x, 0.8, e.pos.y + 1.4), Color(0.80, 0.70, 0.55), 4 if e.big else 1, 0.9, 0.14)
				if e.big: world.shake = 1.0
			"ruin": audio.play("thud"); world.puff(Vector3(e.pos.x, 0.6, e.pos.y), Color(0.75, 0.66, 0.54), 16, 1.6, 0.28, 1.4)
			"death":
				audio.play("death")
				world.puff(Vector3(e.pos.x, 0.5, e.pos.y), Color(0.9, 0.9, 0.95), 6, 0.6, 0.14, 1.6)
				_slow_down()
			"built": if playing: audio.play("built")
			"born", "wed", "grown", "trained": if playing: audio.play("built", 0.7)
			"coin":
				if playing:
					audio.play("coin", 0.45)
					if e.n > 0: overlay.float_text(e.pos, "+%d" % e.n, Style.GOLD.darkened(0.2))
			"put":
				audio.play("put", 0.4)
				if playing: overlay.float_text(e.pos, "+%d %s" % [e.amt, {"grain": "barley", "forage": "wild food"}.get(e.kind, e.kind)], Style.INK)
			"season":
				if playing: hud.big(D.SEASONS[e.s]); audio.play("page")
			"dawn": if playing and e.day > 0: save_game(true)
			"over":
				if playing:
					modal_open = true
					speed = 0
					DirAccess.remove_absolute(ProjectSettings.globalize_path(SAVE)) if sim.result == "win" and FileAccess.file_exists(SAVE) else null
					audio.play("bell" if sim.result == "win" else "death")
					hud.refresh(sim)
					get_tree().create_timer(1.2).timeout.connect(func(): if sim.result != "": hud.ending(sim))

func _slow_down() -> void:
	if opts.slow and speed > 1: set_speed(1)

func _work_sounds(dt: float) -> void:
	if speed == 0: return
	sfx_t -= dt
	if sfx_t > 0: return
	sfx_t = 0.38
	var c := Vector2(world.focus.x, world.focus.z)
	for v in sim.villagers:
		if v.alive and v.inside < 0 and randf() < 0.5:
			var near := clampf(1.0 - v.pos.distance_to(c) / (world.zoom * 0.75), 0, 1)
			if near <= 0: continue
			var s: String = {"chop": "chop", "build": "hammer", "cut": "scythe", "sow": "dig", "tend": "dig", "forage": "pick", "pick": "pick"}.get(v.anim, "")
			if s != "": audio.play(s, near * 0.6, 0.12, 0.3)
	for b in sim.creatures:
		if randf() < 0.07: audio.play("grub" if b.type == "grubbock" else ("slub1" if randf() < 0.5 else "slub2"), 0.6, 0.15, 0.6)

# ------------------------------------------------------------------ hints, prompted by what is happening

func _hint_list() -> Array:
	var s := sim
	var sel = s.villager(selection[0]) if selection.size() else null
	var worker: bool = sel != null and s.can_work(sel)
	var ordered = null
	for v in s.living(): if not v.order.is_empty(): ordered = v; break
	var fields := s.buildings.filter(func(b): return b.type == "field").size()
	var guards := s.living().any(func(v): return v.occ == "guard")
	var post := s.first("watchpost") != null
	var ripe := s.buildings.any(func(b): return b.type == "field" and b.plots.any(func(p): return p.s == "ripe"))
	var bridge := s.first("bridge", false)
	var poor := s.hardship().filter(func(h): return h.why == "poor")
	# id, when to show, text, when it has been learned
	var list := [
		["raid", not s.raid.is_empty() and s.raid.warned and not s.raid.out, "The bell buys you time. Folk go in at dusk, but anyone under an order stays out and carries on. Select the people you can risk and right-click the field.", s.raid.is_empty() or s.raid.get("over", false)],
		["sight", s.creatures.any(func(c): return c.state != "flee") and s.raid.get("seen", false), "Press H to call everyone in, or right-click a creature to send people at it. Untrained folk fight badly. Indoors, they cannot be touched.", s.creatures.is_empty()],
		["poor", not poor.is_empty(), "A household has run out of coin. Lower the price of a meal at the top of the page. The purse fills more slowly, but people eat.", poor.is_empty()],
		["ripe", ripe and s.season() == 2, "The barley is ripe. Frost takes whatever is still standing in %d days. Farmers reap on their own; order others to help by right-clicking the field." % ceili(s.days_to_frost()), not ripe],
		["select", s.time > 1.0, "Click a villager to meet them. Drag a box round several.", not selection.is_empty()],
		["order", worker and s.time > 3.0, "Now right-click something: a field, a tree, a building site. The label by the pointer says what %s will do." % (sel.name if sel else "they"), s.flags.has("ordered")],
		["clear", ordered != null, "%s will do that before anything else, then go back to routine. The red pennant marks an order; C clears it early." % (ordered.name if ordered else ""), hint_age > 12 or ordered == null],
		["camera", s.time > 22, "W A S D or a middle-button drag moves the page; the wheel zooms.", moved_cam],
		["field", s.season() == 0 and s.time > 30 and fields < 2, "One field will not see everyone through winter. Mark out another from the bar at the bottom right. Dark river soil yields more, and lies nearer the marsh.", fields >= 2 or s.season() > 0],
		["pause", s.time > 55, "Space stops the clock. You can still look, order and build. 1, 2 and 3 set the pace.", s.flags.has("paused") or hint_age > 14],
		["fish", s.time > 80 and s.first("fishery", false) == null, "The stores hold about %d days of food, and the barley is months off. A fishing stage by the river feeds people all year." % int(s.food_days()), s.first("fishery", false) != null],
		["choice", s.time > 130 and not bridge.approved and s.first("watchpost", false) == null and s.season() < 3, "Something will come up from the marsh before long. Send someone to wade the crossing and look at the far bank, or raise a watch post near the barn. Either will do. Neither will not.", bridge.approved or s.first("watchpost", false) != null or s.first("bell", false).known],
		["bell", s.first("bell", false).known and not s.first("bell", false).approved, "That bell can be hung again. Timber must reach it first, so right-click the broken crossing to mend it, then the bell.", s.first("bell", false).approved],
		["train", post and not guards, "The watch post is empty. Select someone you can spare and press Train as a guard. They stop doing their old job until you stand them down.", guards],
		["price", s.day() >= 2 and s.coin < 10, "The purse is nearly empty. Raising the price of a meal fills it, and squeezes the poorest house first. Click the market to see who has what.", s.coin >= 14 or s.flags.has("price_hint")],
		["wood", s.season() == 2 and s.stored("timber") < s.hearths_needed() * 4, "Winter fires burn %d timber a night. Four nights is %d. You have %d." % [s.hearths_needed(), s.hearths_needed() * 4, s.stored("timber")], s.stored("timber") >= s.hearths_needed() * 4 or s.season() == 3],
	]
	if touch:
		var say := {"select": "Tap someone to meet them. Hold to add another. Drag to look around, pinch to zoom.",
			"order": "Now tap a field, tree or site. %s will see to it." % (sel.name if sel and selection.size() == 1 else "They"),
			"clear": "%s will do that first, then go back to routine. The red pennant marks an order; Clear ends it early." % (ordered.name if ordered else ""),
			"camera": "Drag to look around. Pinch to zoom.",
			"field": "One field will not see everyone through winter. Press Build and mark out another. Dark river soil yields more, and lies nearer the marsh.",
			"pause": "|| stops the clock. You can still look, order and build."}
		for h in list: if say.has(h[0]): h[2] = say[h[0]]
	return list

func dismiss_hint() -> void:
	if hint_id != "": sim.flags["h_" + hint_id] = true
	hint_id = ""
	hud.show_hint("")

func _hints(dt: float) -> void:
	if not opts.hints or modal_open:
		if modal_open == false: hud.show_hint("")
		return
	var list := _hint_list()
	hint_age += dt
	if hint_id != "":
		for h in list:
			if h[0] == hint_id:
				if h[0] == "order" and not h[1]:   # nobody suitable selected any more; ask again later
					hint_id = ""
					hud.show_hint("")
				elif h[3] or hint_age > 40: dismiss_hint()
				else:
					if hud.hint_text.text != hud.words(h[2]) or not hud.hint_card.visible: hud.show_hint(h[2])
					return
		return
	if hint_age < 1.0: return
	for h in list:
		if h[1] and not h[3] and not sim.flags.has("h_" + h[0]):
			hint_id = h[0]
			hint_age = 0.0
			hud.show_hint(h[2])
			audio.play("page", 0.5)
			return
