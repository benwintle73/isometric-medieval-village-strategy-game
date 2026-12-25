class_name Hud
extends Control
## All the paper on the desk: calendar, stores, objectives, people, panels, menus.

const D = preload("res://sim/defs.gd")
var main
var pics: Portraits
var res := {}
var speed_btns: Array = []
var goals_box: VBoxContainer
var goals_sig := ""
var alert_box: VBoxContainer
var alert_sig := ""
var toast_box: VBoxContainer
var toasts: Array = []
var roster: HBoxContainer
var roster_cards := {}
var roster_sig := ""
var panel: Style.Paper
var panel_sig := ""
var live := {}
var build_bar: HBoxContainer
var build_btns := {}
var hint_card: Style.Paper
var hint_text: Label
var cal: Calendar
var modal: Control
var price_lbl: Label
var shelter_btn: Button
var game_ui: Array = []
var banner: Label
var banner_t := 0.0
# phones get their own arrangement of the same paper
var phone := false
var land := false
var shy: Array = []            # pieces that only appear when wanted
var goals_card: Style.Paper
var goals_scroll: ScrollContainer
var foot: VBoxContainer
var sheet: Style.Paper         # the build menu
var action: Style.Paper        # "tap where..." and "build here"
var action_text: Label
var action_ok: Button
var more := false
var reopen := Callable()

class Calendar extends Control:
	var main
	func _init() -> void:
		custom_minimum_size = Vector2(440, 56)
		mouse_filter = Control.MOUSE_FILTER_PASS
	func _process(_d: float) -> void: queue_redraw()
	func _get_tooltip(p: Vector2) -> String:
		var d := int(p.x / (size.x / 16.0))
		return "Day %d: %s. Barley is sown in spring, grows in summer, is reaped in autumn. Anything still standing at the first frost is lost." % [d + 1, Defs.SEASONS[clampi(d / 4, 0, 3)].to_lower()]
	func _draw() -> void:
		if main == null or main.sim == null: return
		var s: Sim = main.sim
		var w := size.x
		var cols := [Color(0.62, 0.74, 0.40), Color(0.90, 0.78, 0.36), Color(0.84, 0.50, 0.22), Color(0.74, 0.82, 0.88)]
		var y := 22.0
		var h := 15.0
		for i in 4:
			draw_rect(Rect2(w * i / 4.0, y, w / 4.0, h), cols[i])
			draw_string(Style.head, Vector2(w * i / 4.0 + 5, y - 5), Defs.SEASONS[i] if w > 260 else Defs.SEASONS[i].left(3), HORIZONTAL_ALIGNMENT_LEFT, -1, 13 if w < 200 else 16 if w < 400 else 17, Style.INK if s.season() == i else Color(Style.FADED, 0.7))
		for i in 17: draw_line(Vector2(w * i / 16.0, y + (0.0 if i % 4 == 0 else 8.0)), Vector2(w * i / 16.0, y + h), Style.INK, 2.0 if i % 4 == 0 else 1.0)
		draw_rect(Rect2(0, y, w, h), Style.INK, false, 2.0)
		# the frost, and the final night
		var fx := w * 0.75
		for a in 3: draw_line(Vector2(fx, y - 3) + Vector2(6, 0).rotated(a * PI / 3), Vector2(fx, y - 3) - Vector2(6, 0).rotated(a * PI / 3), Style.BLUE, 2.0, true)
		# raids we know about
		var known: Array = []
		if s.raid_known >= s.day(): known.append(s.raid_known)
		if not s.raid.is_empty() and (s.raid.warned or s.raid.seen): known.append(s.raid.day)
		for k in known:
			if k / 16 != s.year(): continue
			var p := Vector2(w * (k % 16 + 0.66) / 16.0, y + h * 0.5)
			draw_circle(p, 7.5, Style.INK, true, -1, true)
			for e in [-2.8, 2.8]: draw_circle(p + Vector2(e, -1), 2.0, Color(1, 0.86, 0.25), true, -1, true)
		var x := w * (s.yday() + s.frac()) / 16.0
		draw_colored_polygon(PackedVector2Array([Vector2(x, y + h - 2), Vector2(x - 7, y + h + 10), Vector2(x + 7, y + h + 10)]), Style.RED)
		draw_line(Vector2(x, y), Vector2(x, y + h), Style.RED, 2.0)
		# sun and moon
		if w < 200: return
		var f := s.frac()
		var o := Vector2(w - 16, 9)
		draw_circle(o, 9, Color(0.98, 0.80, 0.30) if f < 0.62 else Color(0.36, 0.42, 0.62), true, -1, true)
		draw_arc(o, 9, -PI / 2, -PI / 2 + TAU * f, 24, Style.INK, 2.5, true)

func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	theme = Style.build()
	pics = Portraits.new()
	add_child(pics)
	_build()

func _build() -> void:
	shy = []
	if phone: _build_phone()
	else:
		_build_top()
		_build_sides()
		_build_bottom()
	shy.append_array([panel, hint_card])

## Lay everything out afresh, after a turn of the phone or a resized window.
func relayout(p: bool, l: bool) -> void:
	phone = p; land = l
	var on: bool = main.playing
	var had := modal != null
	close_modal()
	toasts.clear(); game_ui.clear(); speed_btns.clear(); build_btns.clear(); roster_cards.clear(); res = {}; live = {}
	for c in get_children():
		if c != pics:
			remove_child(c)
			c.queue_free()
	goals_sig = ""; alert_sig = ""; roster_sig = ""; panel_sig = ""
	_build()
	cal.main = main
	show_game(on)
	if on: refresh(main.sim)
	if had and reopen.is_valid(): reopen.call()

func content_w(w: float) -> float: return minf(w, (get_viewport_rect().size.x if not land else 470.0) - 56.0) if phone else w

## Words for fingers instead of mice.
func words(t: String) -> String:
	if not main.touch: return t
	for q in [["Press H to call", "Press Everyone in to call"], [" The label by the pointer", " The hint"], ["right-clicking", "tapping"], ["Right-click", "Tap"], ["right-click", "tap"], ["Click", "Tap"], ["click", "tap"]]: t = t.replace(q[0], q[1])
	return t

func _big(b: Button, h := 42) -> Button:
	if phone: b.custom_minimum_size.y = maxf(b.custom_minimum_size.y, h)
	return b

func _pin(c: Control, l: float, t: float, r: float, b: float, ol: float, ot: float, or_: float, ob: float, gh := Control.GROW_DIRECTION_END, gv := Control.GROW_DIRECTION_END) -> void:
	c.anchor_left = l; c.anchor_top = t; c.anchor_right = r; c.anchor_bottom = b
	c.offset_left = ol; c.offset_top = ot; c.offset_right = or_; c.offset_bottom = ob
	c.grow_horizontal = gh; c.grow_vertical = gv
	add_child(c)

func _icon(tex: Texture2D, sz := 34) -> TextureRect:
	var t := TextureRect.new()
	t.texture = tex
	t.custom_minimum_size = Vector2(sz, sz)
	t.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	t.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	t.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return t

class CoinIcon extends Control:
	func _init(s := 26.0) -> void: custom_minimum_size = Vector2(s, s); mouse_filter = Control.MOUSE_FILTER_IGNORE
	func _draw() -> void:
		var c := size * 0.5
		var r := minf(size.x, size.y) * 0.40
		draw_circle(c + Vector2(1, 2), r, Style.INK, true, -1, true)
		draw_circle(c, r, Color(0.90, 0.70, 0.25), true, -1, true)
		draw_arc(c, r, 0, TAU, 28, Style.INK, 2.0, true)
		draw_arc(c, r * 0.62, 0, TAU, 20, Color(0.62, 0.42, 0.12), 1.5, true)
		draw_line(c + Vector2(0, -r * 0.4), c + Vector2(0, r * 0.4), Color(0.62, 0.42, 0.12), 2.0)

func _stat(key: String, ic: Control, tip: String, w := 112) -> Control:
	var h := HBoxContainer.new()
	h.custom_minimum_size.x = w
	h.tooltip_text = tip
	h.mouse_filter = Control.MOUSE_FILTER_PASS
	h.add_theme_constant_override("separation", 5)
	h.add_child(ic)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", -6)
	v.mouse_filter = Control.MOUSE_FILTER_IGNORE
	v.alignment = BoxContainer.ALIGNMENT_CENTER
	var a := Style.label("", 20, Style.INK, Style.bold)
	var b := Style.label("", 14, Style.FADED)
	v.add_child(a); v.add_child(b)
	if phone and land: b.visible = false; a.clip_text = false
	h.add_child(v)
	res[key] = [a, b]
	return h

func _price_ctl() -> Control:
	# the price of a meal, always to hand
	var pr := HBoxContainer.new()
	pr.add_theme_constant_override("separation", 4)
	pr.tooltip_text = "What a household pays for one meal. Dearer meals fill the purse for guards and buildings, and empty the poorest households first."
	var pv := VBoxContainer.new()
	pv.add_theme_constant_override("separation", -3)
	pv.alignment = BoxContainer.ALIGNMENT_CENTER
	if not phone: pv.add_child(Style.label("Price of a meal", 14, Style.FADED))
	else: pr.add_child(Style.label("Meal", 16, Style.FADED))
	var row := HBoxContainer.new()
	var mi := Style.button("–", "Cheaper", 15); var pl := Style.button("+", "Dearer", 15)
	for q in [mi, pl]:
		q.custom_minimum_size = Vector2(40, 40) if phone else Vector2(28, 24)
		for st in ["normal", "hover", "pressed"]: q.add_theme_stylebox_override(st, Style.box(Style.PAPER2 if st == "normal" else Color(0.99, 0.93, 0.74), Style.INK, 2, 4, 3))
	price_lbl = Style.label("2 coin", 18, Style.INK, Style.bold)
	price_lbl.custom_minimum_size.x = 52
	price_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	mi.pressed.connect(func(): main.set_price(-1)); pl.pressed.connect(func(): main.set_price(1))
	row.add_child(mi); row.add_child(price_lbl); row.add_child(pl)
	pv.add_child(row)
	pr.add_child(pv)
	return pr

func _speed_ctl() -> Control:
	var sb := HBoxContainer.new()
	sb.add_theme_constant_override("separation", 3)
	for i in 4:
		var b := Style.button(["||", ">", ">>", ">>>"][i], ["Pause. You can still give orders. [Space]", "Normal pace [1]", "Double pace [2]", "Quadruple pace [3]"][i], 16)
		b.custom_minimum_size = Vector2(40, 42) if phone else Vector2(42, 34)
		b.toggle_mode = true
		b.pressed.connect(func(): main.set_speed([0, 1, 2, 4][i]))
		speed_btns.append(b)
		sb.add_child(b)
	return sb

func _build_top() -> void:
	var bar := Style.Paper.new(16)
	_pin(bar, 0, 0, 1, 0, -6, -12, 6, 70)
	game_ui.append(bar)
	var h := HBoxContainer.new()
	h.add_theme_constant_override("separation", 18)
	bar.add_child(h)
	cal = Calendar.new()
	h.add_child(cal)
	h.add_child(_stat("food", _icon(pics.thing("goods_grain"), 40), "Meals in the stores, on the market shelf and in people's arms, and how long they will last.", 128))
	h.add_child(_stat("wood", _icon(pics.thing("goods_timber"), 40), "Timber in the stores. In winter every occupied hearth burns one a night.", 118))
	h.add_child(_stat("coin", CoinIcon.new(30), "The village purse. Meals bought at market fill it. Wages at dusk empty it: 2 coin a worker, 4 a guard.", 92))
	h.add_child(_price_ctl())
	var sp := Control.new(); sp.size_flags_horizontal = Control.SIZE_EXPAND_FILL; sp.mouse_filter = Control.MOUSE_FILTER_IGNORE
	h.add_child(sp)
	shelter_btn = Style.button("Everyone in!", "Call everybody indoors until dawn or until the danger has gone. Guards, and anyone under your orders, stay put. [H]")
	shelter_btn.pressed.connect(func(): main.toggle_shelter())
	h.add_child(shelter_btn)
	h.add_child(_speed_ctl())
	var m := Style.button("Menu", "Save, load, settings [Esc]")
	m.pressed.connect(func(): main.open_menu())
	h.add_child(m)
	for c in h.get_children(): c.size_flags_vertical = Control.SIZE_SHRINK_CENTER

func _build_sides() -> void:
	var g := Style.Paper.new(14)
	_pin(g, 0, 0, 0, 0, 12, 80, 316, 80)
	game_ui.append(g)
	goals_box = VBoxContainer.new()
	goals_box.add_theme_constant_override("separation", 2)
	g.add_child(goals_box)
	alert_box = VBoxContainer.new()
	alert_box.add_theme_constant_override("separation", 8)
	alert_box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_pin(alert_box, 1, 0, 1, 0, -322, 80, -12, 80, Control.GROW_DIRECTION_BEGIN)
	game_ui.append(alert_box)
	toast_box = VBoxContainer.new()
	toast_box.alignment = BoxContainer.ALIGNMENT_BEGIN
	toast_box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	toast_box.add_theme_constant_override("separation", 4)
	_pin(toast_box, 0.5, 0, 0.5, 0, -290, 78, 290, 78, Control.GROW_DIRECTION_BOTH)
	game_ui.append(toast_box)
	banner = Style.label("", 46, Style.INK, Style.head)
	banner.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	banner.add_theme_color_override("font_outline_color", Style.PAPER)
	banner.add_theme_constant_override("outline_size", 14)
	_pin(banner, 0, 0.40, 1, 0.40, 0, 0, 0, 60)
	banner.modulate.a = 0
	game_ui.append(banner)

func _build_bottom() -> void:
	var rp := Style.Paper.new(10)
	_pin(rp, 0, 1, 0, 1, 12, -84, 60, -10, Control.GROW_DIRECTION_END, Control.GROW_DIRECTION_BEGIN)
	game_ui.append(rp)
	roster = HBoxContainer.new()
	roster.add_theme_constant_override("separation", 4)
	rp.add_child(roster)
	panel = Style.Paper.new(14)
	_pin(panel, 0, 1, 0, 1, 12, -100, 420, -100, Control.GROW_DIRECTION_END, Control.GROW_DIRECTION_BEGIN)
	panel.visible = false
	game_ui.append(panel)
	var bp := Style.Paper.new(10)
	_pin(bp, 1, 1, 1, 1, -60, -106, -12, -10, Control.GROW_DIRECTION_BEGIN, Control.GROW_DIRECTION_BEGIN)
	game_ui.append(bp)
	build_bar = HBoxContainer.new()
	build_bar.add_theme_constant_override("separation", 4)
	bp.add_child(build_bar)
	_fill_build(build_bar)
	_make_hint()
	_pin(hint_card, 0.5, 1, 0.5, 1, -40, -190, 250, -124, Control.GROW_DIRECTION_BOTH, Control.GROW_DIRECTION_BEGIN)
	game_ui.append(hint_card)

func _fill_build(into: Container) -> void:
	for k in D.BUILD_ORDER:
		var d: Dictionary = D.BUILDINGS[k]
		var b := Style.button("", "")
		b.custom_minimum_size = Vector2(content_w(376) / 4.0 - 4, 88) if phone else Vector2(70, 82)
		b.toggle_mode = true
		var v := VBoxContainer.new()
		v.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		v.mouse_filter = Control.MOUSE_FILTER_IGNORE
		v.alignment = BoxContainer.ALIGNMENT_CENTER
		v.add_theme_constant_override("separation", -4)
		var ic := _icon(pics.thing(k), 46)
		ic.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
		v.add_child(ic)
		var short: String = {"field": "Field", "fishery": "Fishing", "watchpost": "Watch"}.get(k, d.name)
		var nm := Style.label(short, 16 if phone else 14, Style.INK, Style.bold)
		nm.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		v.add_child(nm)
		var cst := Style.label(("%dt  " % d.timber if d.timber else "") + "%dc" % d.coin, 15 if phone else 13, Style.FADED)
		cst.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		v.add_child(cst)
		b.add_child(v)
		b.pressed.connect(func(): main.begin_place(k); if sheet and phone: sheet.visible = false)
		b.tooltip_text = "%s: %s%d coin\n%s" % [d.name, "%d timber, " % d.timber if d.timber else "", d.coin, _wrap(d.blurb, 46)]
		if phone: b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		into.add_child(b)
		build_btns[k] = {"b": b, "c": cst}

func _make_hint() -> void:
	hint_card = Style.Paper.new(14)
	hint_card.tint = Color(0.99, 0.95, 0.78)
	var hh := HBoxContainer.new()
	hh.add_theme_constant_override("separation", 10)
	hint_text = Style.label("", 17, Style.INK, null, true)
	hint_text.custom_minimum_size.x = content_w(464) - 84 if phone else 380.0
	hh.add_child(hint_text)
	var ok := Style.button("Got it", "", 15)
	ok.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	_big(ok)
	ok.pressed.connect(func(): main.dismiss_hint())
	hh.add_child(ok)
	hint_card.add_child(hh)
	hint_card.visible = false

static func _wrap(s: String, n: int) -> String:
	var out := ""; var line := ""
	for w in s.split(" "):
		if line.length() + w.length() > n: out += line.strip_edges() + "\n"; line = ""
		line += w + " "
	return out + line.strip_edges()

func show_game(on: bool) -> void:
	for c in game_ui:
		if not c in shy: c.visible = on
	if not on: for c in shy: c.visible = false

func _build_phone() -> void:
	var bar := Style.Paper.new(10)
	_pin(bar, 0, 0, 1, 0, -4, -8, 4, 0)
	game_ui.append(bar)
	var rows: BoxContainer = HBoxContainer.new() if land else VBoxContainer.new()
	rows.add_theme_constant_override("separation", 12 if land else 4)
	bar.add_child(rows)
	cal = Calendar.new()
	cal.custom_minimum_size = Vector2(150 if land else 0, 52)
	cal.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	rows.add_child(cal)
	var st := HBoxContainer.new()
	st.add_theme_constant_override("separation", 10)
	st.add_child(_stat("food", _icon(pics.thing("goods_grain"), 28), "", 0))
	st.add_child(_stat("wood", _icon(pics.thing("goods_timber"), 28), "", 0))
	st.add_child(_stat("coin", CoinIcon.new(24), "", 0))
	for c in st.get_children(): c.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	rows.add_child(st)
	var ctl := HBoxContainer.new()
	ctl.add_theme_constant_override("separation", 8)
	ctl.add_child(_price_ctl())
	shelter_btn = _big(Style.button("Everyone in!", "", 17))
	shelter_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	shelter_btn.pressed.connect(func(): main.toggle_shelter())
	ctl.add_child(shelter_btn)
	var m := _big(Style.button("Menu", "", 17))
	m.pressed.connect(func(): main.open_menu())
	ctl.add_child(m)
	rows.add_child(ctl)
	# news, under the bar
	var news := VBoxContainer.new()
	news.mouse_filter = Control.MOUSE_FILTER_IGNORE
	news.add_theme_constant_override("separation", 6)
	_pin(news, 0, 0, 0 if land else 1, 0, 8, 76 if land else 162, 400 if land else -8, 0)
	goals_card = Style.Paper.new(12)
	goals_box = VBoxContainer.new()
	goals_box.add_theme_constant_override("separation", 3)
	goals_box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	goals_scroll = ScrollContainer.new()
	goals_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	var gm := MarginContainer.new()
	gm.add_theme_constant_override("margin_right", 14)
	gm.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	gm.add_child(goals_box)
	goals_scroll.add_child(gm)
	goals_card.add_child(goals_scroll)
	alert_box = VBoxContainer.new()
	toast_box = VBoxContainer.new()
	for c in [alert_box, toast_box]:
		c.mouse_filter = Control.MOUSE_FILTER_IGNORE
		c.add_theme_constant_override("separation", 4)
	for c in [goals_card, alert_box, toast_box]:
		news.add_child(c)
		game_ui.append(c)
	goals_card.visible = false
	shy.append(goals_card)
	banner = Style.label("", 42, Style.INK, Style.head)
	banner.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	banner.add_theme_color_override("font_outline_color", Style.PAPER)
	banner.add_theme_constant_override("outline_size", 14)
	_pin(banner, 0, 0.42, 1, 0.42, 0, 0, 0, 60)
	banner.modulate.a = 0
	game_ui.append(banner)
	# everything the thumb needs, from the bottom up
	foot = VBoxContainer.new()
	foot.mouse_filter = Control.MOUSE_FILTER_IGNORE
	foot.add_theme_constant_override("separation", 6)
	var low := -72 if land else -8
	_pin(foot, 1 if land else 0, 1, 1, 1, -430 if land else 8, low, -8, low, Control.GROW_DIRECTION_BEGIN if land else Control.GROW_DIRECTION_END, Control.GROW_DIRECTION_BEGIN)
	_make_hint()
	foot.add_child(hint_card)
	panel = Style.Paper.new(12)
	panel.visible = false
	foot.add_child(panel)
	action = Style.Paper.new(12)
	action.tint = Color(0.99, 0.95, 0.78)
	var av := HBoxContainer.new()
	av.add_theme_constant_override("separation", 8)
	action_text = Style.label("", 18, Style.INK, Style.bold, true)
	action_text.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	action_text.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	av.add_child(action_text)
	action_ok = _big(Style.button("Build here", "", 18), 46)
	action_ok.pressed.connect(func(): main.confirm_place())
	av.add_child(action_ok)
	var no := _big(Style.button("Cancel", "", 18), 46)
	no.pressed.connect(func(): main.cancel_aim())
	av.add_child(no)
	action.add_child(av)
	foot.add_child(action)
	sheet = Style.Paper.new(10)
	var grid := GridContainer.new()
	grid.columns = 4
	grid.add_theme_constant_override("h_separation", 4)
	grid.add_theme_constant_override("v_separation", 4)
	sheet.add_child(grid)
	_fill_build(grid)
	foot.add_child(sheet)
	for c in [action, sheet]:
		c.visible = false
		shy.append(c)
		game_ui.append(c)
	var dock := Style.Paper.new(8)
	var dr: BoxContainer = HBoxContainer.new() if land else VBoxContainer.new()
	dr.add_theme_constant_override("separation", 6)
	dock.add_child(dr)
	var sc := ScrollContainer.new()
	sc.vertical_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	sc.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_SHOW_NEVER
	sc.custom_minimum_size.y = 64
	sc.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	roster = HBoxContainer.new()
	roster.add_theme_constant_override("separation", 5)
	sc.add_child(roster)
	dr.add_child(sc)
	var tools := HBoxContainer.new()
	tools.add_theme_constant_override("separation", 6)
	tools.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	tools.add_child(_speed_ctl())
	for q in [["Goals", goals_card], ["Build", sheet]]:
		var b := _big(Style.button(q[0], "", 18))
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		b.pressed.connect(func():
			var on: bool = not q[1].visible
			goals_card.visible = false; sheet.visible = false
			q[1].visible = on
			main.cancel_aim()
			if on: main.selection = []; main.sel_building = -1
			main.audio.play("page", 0.5))
		tools.add_child(b)
	dr.add_child(tools)
	if land: _pin(dock, 0, 1, 1, 1, 4, -4, -4, -4, Control.GROW_DIRECTION_END, Control.GROW_DIRECTION_BEGIN)
	else: foot.add_child(dock)
	game_ui.append_array([panel, hint_card, dock])

## The part of the page no paper is covering, so the camera can centre on it.
func clear_view() -> Rect2:
	var a := Rect2(Vector2.ZERO, size)
	if not phone or not main.playing: return a
	if land:
		a.position.y = 60; a.size.y -= 60 + 72
		if panel.visible or sheet.visible: a.size.x -= 430
		return a
	a.position.y = 160
	a.size.y = maxf(foot.get_global_rect().position.y - 160, 120)
	return a

## Small screens hold one conversation at a time.
func tidy() -> void:
	if land and main.selection.size() > 1 or more and panel.visible or goals_card.visible or sheet.visible or action.visible: hint_card.visible = false
	toast_box.visible = not (goals_card.visible or panel.visible and hint_card.visible)
	alert_box.visible = not goals_card.visible and not (panel.visible and toast_box.visible and toasts.size() > 0)

func _action(sim: Sim) -> void:
	goals_scroll.custom_minimum_size.y = minf(goals_box.get_combined_minimum_size().y, size.y - (166 if land else 340))
	var on: bool = main.touch and (main.placing != "" or main.aim != "")
	action.visible = on
	if not on: return
	panel.visible = false
	hint_card.visible = false
	action_ok.visible = main.placing != ""
	if main.placing != "":
		action_text.text = main.ghost_note
		action_ok.disabled = main.ghost_bad
	else:
		var who: String = sim.villager(main.selection[0]).name if main.selection.size() == 1 else "them"
		action_text.text = {"move": "Tap where to send %s.", "scout": "Tap somewhere for %s to scout.", "harvest": "Tap a field for %s to work.", "build": "Tap what %s should build or mend.", "guard": "Tap ground, a building or a person for %s to guard."}.get(main.aim, "%s") % who

# ------------------------------------------------------------------ refresh

func refresh(sim: Sim) -> void:
	var fd := sim.food_days()
	res.food[0].text = "%d meals" % sim.total_meals()
	res.food[1].text = "about %.1f days" % fd if fd < 30 else "plenty"
	res.food[0].add_theme_color_override("font_color", Style.RED if fd < 2.0 else Style.INK)
	var t := sim.stored("timber")
	var hn := sim.hearths_needed()
	res.wood[0].text = "%d timber" % t
	res.wood[1].text = "%d nights' fires" % int(t / maxf(hn, 1)) if sim.season() >= 2 else "fires need %d a night" % hn
	res.wood[0].add_theme_color_override("font_color", Style.RED if (sim.season() == 3 and t < hn) or t == 0 else Style.INK)
	res.coin[0].text = "%d coin" % sim.coin
	res.coin[1].text = "village purse"
	price_lbl.text = "free" if sim.price == 0 else "%d coin" % sim.price
	var hard := sim.hardship()
	price_lbl.add_theme_color_override("font_color", Style.RED if hard.any(func(x): return x.why == "poor") else Style.INK)
	for i in 4: speed_btns[i].set_pressed_no_signal([0, 1, 2, 4][i] == main.speed)
	shelter_btn.text = "Let them out" if sim.shelter else "Everyone in!"
	for k in build_btns:
		var d: Dictionary = D.BUILDINGS[k]
		build_btns[k].b.set_pressed_no_signal(main.placing == k)
		build_btns[k].c.add_theme_color_override("font_color", Style.RED if sim.coin < d.coin else (Style.GOLD.darkened(0.3) if t < d.timber else Style.FADED))
	_goals(sim)
	_alerts(sim, hard)
	_roster(sim)
	_panel(sim)
	if phone: _action(sim)

func _goals(sim: Sim) -> void:
	var obs := sim.objectives()
	var compact: bool = not phone and (main.sel_building >= 0 or not main.selection.is_empty())
	var sig := str(compact) + str(obs) + str(sim.day()) + str(int(sim.days_to_frost() * 2)) + sim.result
	if sig == goals_sig: return
	goals_sig = sig
	for c in goals_box.get_children():
		goals_box.remove_child(c)
		c.queue_free()
	goals_box.add_child(Style.label("The Bell Before Winter" if not sim.free_play else "Little Dampling, Year %d" % (sim.year() + 1), 23, Style.INK, Style.head))
	var left := 16 - sim.yday()
	var tl := "Day %d of 16. " % (sim.yday() + 1)
	if sim.season() < 3: tl += "First frost in %s." % ("less than a day" if sim.days_to_frost() < 1 else "%.0f days" % ceilf(sim.days_to_frost()))
	elif left > 1: tl += "%d nights of winter left." % left
	else: tl += "The final night. Hold until dawn."
	goals_box.add_child(Style.label(tl, 16, Style.RED if left <= 1 or (sim.season() == 2 and sim.days_to_frost() < 1.5) else Style.FADED, Style.bold))
	for o in obs:
		if sim.free_play and o.get("main", false): continue
		if compact and not o.get("main", false): continue
		if o.has("head"):
			goals_box.add_child(Style.label(o.head, 18, Style.INK, Style.ital))
			continue
		var h := HBoxContainer.new()
		h.add_theme_constant_override("separation", 6)
		h.add_child(Tick.new(o.ok, o.get("bad", false)))
		var l := Style.label(o.t, 16, Style.GREEN if o.ok else Style.INK, Style.bold if o.get("main", false) else null, true)
		l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		h.add_child(l)
		if o.get("n", "") != "":
			var n := Style.label(o.n, 15, Style.RED if o.get("bad", false) else Style.FADED, Style.bold)
			h.add_child(n)
		goals_box.add_child(h)
	if phone: return
	var card: Control = goals_box.get_parent()
	card.size.y = 0
	(func(): card.size.y = 0).call_deferred()

class Tick extends Control:
	var ok := false
	var bad := false
	func _init(o: bool, b: bool) -> void: ok = o; bad = b; custom_minimum_size = Vector2(16, 18); mouse_filter = Control.MOUSE_FILTER_IGNORE
	func _draw() -> void:
		draw_rect(Rect2(1, 5, 12, 12), Style.RED if bad and not ok else Style.INK, false, 1.8)
		if ok: draw_polyline(PackedVector2Array([Vector2(2, 10), Vector2(6, 15), Vector2(15, 1)]), Style.GREEN, 3.0, true)

func _card(title: String, text: String, tint: Color, col := Style.INK, act: Callable = Callable()) -> void:
	var p := Style.Paper.new(12)
	p.tint = tint
	p.edge = col
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 0)
	if title != "": v.add_child(Style.label(title, 20, col, Style.head))
	var l := Style.label(words(text), 16, Style.INK, null, true)
	l.custom_minimum_size.x = content_w(280) if not phone else 200.0
	v.add_child(l)
	p.add_child(v)
	if act.is_valid():
		p.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
		p.gui_input.connect(func(e): if e is InputEventMouseButton and e.pressed and e.button_index == MOUSE_BUTTON_LEFT: act.call())
	alert_box.add_child(p)

func _alerts(sim: Sim, hard: Array) -> void:
	var th := threat(sim)
	var idle := sim.living().filter(func(v): return sim.can_work(v) and v.status == "Nothing to do")
	var stalled := sim.buildings.filter(func(b): return not b.done and b.approved and sim.site_status(b).begins_with("Stalled"))
	var shorts: Array = hard.slice(0, 2)
	var sig := str(th) + str(shorts) + str(idle.size()) + str(stalled.size())
	if sig == alert_sig: return
	alert_sig = sig
	for c in alert_box.get_children(): c.queue_free()
	var danger: bool = th[2]
	if phone:   # room for one thing at a time, the worst first
		if danger or sim.raid_known >= sim.day(): idle = []; stalled = []; shorts = shorts.slice(0, 0 if danger else 1)
		elif shorts.size(): shorts = shorts.slice(0, 1); idle = []; stalled = []
		elif stalled.size(): idle = []
		if not danger and sim.raid_known < sim.day(): th = []
	if not th.is_empty():
		_card(th[0], th[1], Color(0.97, 0.80, 0.70) if danger else Style.PAPER, Style.RED if danger else Style.INK,
			func(): if not sim.creatures.is_empty(): main.look_at_p(sim.creatures[0].pos))
	for h in shorts:
		_card("", h.text, Color(0.98, 0.86, 0.70), Style.RED, func():
			var m := sim.members(h.h)
			if not m.is_empty(): main.select([m[0].id], true))
	if not stalled.is_empty():
		_card("", sim.site_status(stalled[0]), Color(0.98, 0.90, 0.72), Style.INK, func(): main.pick_site(stalled[0].id))
	if idle.size() >= 2:
		_card("", "%s %s nothing to do. Mark out something to build, or give an order." % [", ".join(idle.map(func(v): return v.name)), "have"], Style.PAPER, Style.FADED, func(): main.select(idle.map(func(v): return v.id), false))

func threat(sim: Sim) -> Array:
	if not sim.creatures.is_empty():
		var seen := sim.creatures.filter(func(c): return c.state != "flee")
		if sim.raid.get("seen", false) or sim.raid.get("warned", false):
			if seen.is_empty(): return ["They are leaving", "Give them a moment. Nobody goes out in front of them.", true]
			var ns := seen.filter(func(c): return c.type == "slub").size()
			var ng := seen.size() - ns
			return ["Marsh folk about!", "%s%s%s in the hamlet. Click to look." % ["%d slub%s" % [ns, "" if ns == 1 else "s"] if ns else "", " and " if ns and ng else "", "%d grubbock" % ng if ng else ""], true]
	if not sim.raid.is_empty() and sim.raid.warned and not sim.raid.out:
		return ["The bell is ringing", "%s will leave the marsh at dusk. Everyone goes in then, except those under your orders. Who stays out?" % sim.raid_text(), true]
	if sim.raid_known >= sim.day():
		var n := sim.raid_known - sim.day()
		if n > 0 or sim.frac() < D.T_DUSK:
			return ["Tracks at the marsh", "%s expected %s." % [sim._raid_size_on(sim.raid_known).capitalize().replace(" Slub", " slub"), "tonight at dusk" if n == 0 else ("tomorrow at dusk" if n == 1 else "at dusk in %d days" % n)], n == 0]
	if sim.bell_ok(): return ["All quiet", "The bell will ring by midday if anything is coming that night.", false]
	return ["All quiet, perhaps", "With no bell, the first you will know of a raid is seeing it. Scouts can read tracks at the marsh, to the south.", false]

func _roster(sim: Sim) -> void:
	var vs := sim.villagers.filter(func(v): return v.alive or v.starter)
	var sig := ""
	for v in vs: sig += "%d%s%d%s," % [v.id, v.occ, v.age, v.alive]
	if sig != roster_sig:
		roster_sig = sig
		for c in roster.get_children(): c.queue_free()
		roster_cards.clear()
		for v in vs:
			var c := Mug.new(main, v, pics.person(v) if v.alive and v.age >= D.INFANT_AGE else (null if v.alive else pics.person(v)))
			if phone: c.mouse_filter = Control.MOUSE_FILTER_PASS
			roster.add_child(c)
			roster_cards[v.id] = c
	for id in roster_cards: roster_cards[id].queue_redraw()

class Mug extends Control:
	var main
	var v
	var tex: Texture2D
	var down := Vector2.ZERO
	var down_t := 0
	func _init(m, vv, t: Texture2D) -> void:
		main = m; v = vv; tex = t
		custom_minimum_size = Vector2(54, 62)
		mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	func _get_tooltip(_p: Vector2) -> String:
		if not v.alive: return "%s %s\n%s." % [v.name, v.surname, v.cause.capitalize().substr(0, 1) + v.cause.substr(1)]
		return "%s, %d, %s\n%s%s" % [v.name, v.age, main.job_name(v).to_lower(), v.status, "\n" + v.stall if v.stall != "" else ""]
	func _gui_input(e: InputEvent) -> void:
		if e is InputEventMouseButton and e.button_index == MOUSE_BUTTON_LEFT and e.device == InputEvent.DEVICE_ID_EMULATION:
			if e.pressed: down = e.global_position; down_t = Time.get_ticks_msec()
			elif v.alive and e.global_position.distance_to(down) < 14:   # a tap finds them; a long press adds them
				var hold := Time.get_ticks_msec() - down_t > 420
				main.select([v.id], not hold, hold)
		elif e is InputEventMouseButton and e.pressed and e.button_index == MOUSE_BUTTON_LEFT and v.alive:
			main.select([v.id], e.double_click, e.shift_pressed)
			accept_event()
	func _draw() -> void:
		var r := Rect2(1, 1, 52, 46)
		var sel: bool = v.id in main.selection
		draw_rect(r, Color(0.99, 0.94, 0.76) if sel else (Color(0.86, 0.80, 0.66) if v.alive else Color(0.72, 0.68, 0.62)))
		if tex: draw_texture_rect(tex, Rect2(3, 0, 48, 48), false, Color.WHITE if v.alive else Color(0.35, 0.32, 0.32, 0.55))
		else:
			draw_circle(Vector2(27, 27), 11, Color(0.95, 0.80, 0.68), true, -1, true)
			draw_arc(Vector2(27, 27), 15, 0.2, PI - 0.2, 14, Color(0.9, 0.9, 0.95), 7, true)
		if v.alive:
			var k: float = v.health / 100.0
			draw_rect(Rect2(2, 43, 50 * k, 4), Style.GREEN if k > 0.5 else Style.RED)
			if v.hit_t > 0: draw_rect(r, Color(Style.RED, 0.45))
			if v.hunger_why != "" or v.food < 15:
				draw_circle(Vector2(45, 9), 7, Style.PAPER, true, -1, true)
				draw_arc(Vector2(45, 8), 4, 0, PI, 10, Style.RED, 2.5, true)
			if not v.order.is_empty(): draw_colored_polygon(PackedVector2Array([Vector2(4, 3), Vector2(16, 8), Vector2(4, 13)]), Style.RED)
			if v.occ == "guard": draw_line(Vector2(8, 40), Vector2(8, 18), Style.INK, 2)
		else:
			draw_line(Vector2(6, 6), Vector2(48, 42), Color(Style.INK, 0.6), 2.0, true)
		draw_rect(r, Style.RED if sel else Style.INK, false, 2.5 if sel else 1.5)
		var f := Style.bold
		var w := f.get_string_size(v.name, HORIZONTAL_ALIGNMENT_LEFT, -1, 13).x
		draw_string(f, Vector2(27 - w * 0.5, 60), v.name, HORIZONTAL_ALIGNMENT_LEFT, -1, 13, Style.INK if v.alive else Style.FADED)

# ------------------------------------------------------------------ the selection panel

func _panel(sim: Sim) -> void:
	var sel: Array = main.selection
	var sig := ""
	if main.sel_building >= 0:
		var b := sim.building(main.sel_building)
		if b == null: main.sel_building = -1; return
		sig = "b%d%s%s" % [b.id, b.done, b.approved]
	elif sel.size() == 1:
		var v := sim.villager(sel[0])
		sig = "v%d%s%d%s%s" % [v.id, v.occ, v.age, sim.first("watchpost") != null, more]
	elif sel.size() > 1: sig = "g" + str(sel)
	if sig == "":
		panel.visible = false
		panel_sig = ""
		return
	if sig != panel_sig:
		panel_sig = sig
		for c in panel.get_children(): c.queue_free()
		live = {}
		panel.reset_size()
		if sig[0] == "v": _panel_villager(sim, sim.villager(sel[0]))
		elif sig[0] == "g": _panel_group(sim)
		else: _panel_building(sim, sim.building(main.sel_building))
	panel.visible = true
	_panel_live(sim)
	if phone:
		sheet.visible = false; goals_card.visible = false
		return
	# paper shrinks with its text
	panel.offset_top = panel.offset_bottom
	panel.size.y = 0

func _orders_row(box: VBoxContainer, can: bool, guard_like := false) -> void:
	var g := GridContainer.new()
	g.columns = 4
	g.add_theme_constant_override("h_separation", 4)
	g.add_theme_constant_override("v_separation", 4)
	var defs := [["move", "Move [M]", "Go somewhere, wait a moment, then carry on as normal."], ["harvest", "Field [V]", "Work one field until it is done: sow, weed, reap and gather, whatever the season asks. They will stay out after dark."],
		["build", "Build [B]", "Work on one site until it is finished, or mend something broken."], ["haul", "Haul [L]", "Carry: food to market, sheaves to the barn, timber to sites, until nothing is left to carry."],
		["scout", "Scout [T]", "Go and look at somewhere unknown. At the marsh edge, scouts can read tracks and tell you when the next raid is due."], ["guard", "Guard [G]", "Click ground to hold it, a building to protect it, or a person to escort them. Lasts until cleared. Untrained folk fight at half strength."],
		["retreat", "Retreat [R]", "Get indoors now, and stay there until the danger has gone."], ["clear", "Clear [C]", "Forget the order and go back to routine."]]
	for d in defs:
		if not can and not d[0] in ["move", "retreat", "clear"]: continue
		var b := Style.button(d[1].get_slice(" [", 0) if phone else d[1], _wrap(d[2], 46), 17 if phone else 15)
		if phone: b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		b.custom_minimum_size = Vector2(0, 42) if phone else Vector2(90, 28)
		b.pressed.connect(func(): main.press_order(d[0]))
		g.add_child(b)
		live["o_" + d[0]] = b
	box.add_child(g)

func _panel_villager(sim: Sim, v) -> void:
	var box := VBoxContainer.new()
	box.custom_minimum_size.x = content_w(376)
	box.add_theme_constant_override("separation", 5)
	panel.add_child(box)
	var h := HBoxContainer.new()
	h.add_theme_constant_override("separation", 10)
	box.add_child(h)
	h.add_child(_icon(pics.person(v), 56 if phone else 86))
	var n := VBoxContainer.new()
	n.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	n.add_theme_constant_override("separation", -3)
	h.add_child(n)
	n.add_child(Style.label("%s %s" % [v.name, v.surname], 25, Style.INK, Style.head))
	n.add_child(Style.label("%s, aged %d%s" % [main.job_name(v), v.age, " (guards earn 4 coin a day)" if v.occ == "guard" else ""], 16, Style.INK))
	live["house"] = Style.label("", 15, Style.FADED, null, true)
	live.house.custom_minimum_size.x = 180 if phone else 270
	n.add_child(live.house)
	if phone:
		live.house.visible = more
		h.add_child(_more_btn())
		h.add_child(_shut_btn())
	var g := GridContainer.new()
	g.columns = 4
	g.add_theme_constant_override("h_separation", 8)
	for k in [["health", "Health", Style.GREEN], ["food", "Fed", Style.GOLD], ["water", "Watered", Style.BLUE], ["rest", "Rested", Color(0.45, 0.36, 0.55)]]:
		var l := Style.label(k[1], 15, Style.FADED); l.custom_minimum_size.x = 56
		g.add_child(l)
		var b := Style.Bar.new(k[2], 10)
		g.add_child(b)
		live[k[0]] = b
	box.add_child(g)
	if phone: g.visible = more   # details and orders take turns
	live["now"] = Style.label("", 18, Style.INK, Style.bold, true)
	box.add_child(live.now)
	live["why"] = Style.label("", 16, Style.FADED, Style.ital, true)
	box.add_child(live.why)
	live["order"] = Style.label("", 16, Style.RED, Style.bold, true)
	box.add_child(live.order)
	if not (phone and more): _orders_row(box, v.age >= D.WORK_AGE)
	if sim.can_work(v) and (more or not phone):
		if v.occ == "guard":
			var sd := Style.button("Stand down: back to being a %s" % D.OCCUPATIONS[v.prev_occ].name.to_lower(), "Return to civilian work at once.")
			sd.pressed.connect(func(): main.act(sim.cmd_stand_down(v.id)))
			box.add_child(_big(sd))
		else:
			var tr := HFlowContainer.new()
			tr.add_theme_constant_override("h_separation", 3)
			tr.add_theme_constant_override("v_separation", 4)
			tr.add_child(Style.label("Train as", 15, Style.FADED))
			for o in D.OCC_ORDER:
				if o == v.occ or (o == "baker" and sim.first("bakery") == null): continue
				var b := Style.button(D.OCCUPATIONS[o].name, "%s: %s. A few moments' instruction, free." % [D.OCCUPATIONS[o].name, D.OCCUPATIONS[o].does], 16 if phone else 13)
				_big(b, 40)
				b.add_theme_stylebox_override("normal", Style.box(Style.PAPER2, Style.FADED, 1, 4, 5))
				b.pressed.connect(func(): main.act(sim.cmd_train(v.id, o)))
				tr.add_child(b)
			box.add_child(tr)
			var gb := Style.button("Train as a guard  (%d coin)" % D.TRAIN_COST, "They leave their work for as long as they serve, and are paid double. Needs a watch post.")
			gb.pressed.connect(func(): main.act(sim.cmd_train(v.id, "guard")))
			live["guardbtn"] = _big(gb)
			box.add_child(gb)

func _more_btn() -> Button:
	var b := _big(Style.button("Less" if more else "More", "", 16))
	b.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	b.pressed.connect(func(): more = not more; refresh(main.sim))
	return b

func _shut_btn() -> Button:
	var b := _big(Style.button("X", "", 16))
	b.custom_minimum_size.x = 42
	b.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	b.pressed.connect(func(): main.selection = []; main.sel_building = -1; refresh(main.sim))
	return b

func _panel_group(sim: Sim) -> void:
	var box := VBoxContainer.new()
	box.custom_minimum_size.x = content_w(376)
	box.add_theme_constant_override("separation", 3)
	panel.add_child(box)
	var top := HBoxContainer.new()
	var tl := Style.label("%d people" % main.selection.size(), 24, Style.INK, Style.head)
	tl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	top.add_child(tl)
	if phone: top.add_child(_shut_btn())
	box.add_child(top)
	live["rows"] = []
	for id in main.selection.slice(0, 4 if phone else 9):
		var v := sim.villager(id)
		var h := HBoxContainer.new()
		h.add_theme_constant_override("separation", 8)
		h.add_child(_icon(pics.person(v), 32))
		var l := Style.label("", 15, Style.INK, null, true)
		l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		l.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		h.add_child(l)
		box.add_child(h)
		live.rows.append([id, l])
	_orders_row(box, true)

func _panel_building(sim: Sim, b) -> void:
	var box := VBoxContainer.new()
	box.custom_minimum_size.x = content_w(376)
	box.add_theme_constant_override("separation", 5)
	panel.add_child(box)
	var d: Dictionary = D.BUILDINGS[b.type]
	var h := HBoxContainer.new()
	h.add_theme_constant_override("separation", 10)
	box.add_child(h)
	h.add_child(_icon(pics.thing({"bell": "bell_frame"}.get(b.type, b.type)), 56 if phone else 78))
	var n := VBoxContainer.new()
	n.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	n.add_theme_constant_override("separation", -2)
	h.add_child(n)
	n.add_child(Style.label(d.name, 25, Style.INK, Style.head))
	var bl := Style.label(d.blurb, 15, Style.FADED, null, true)
	bl.custom_minimum_size.x = 200 if phone else 280
	n.add_child(bl)
	if phone: h.add_child(_shut_btn())
	live["now"] = Style.label("", 17, Style.INK, null, true)
	box.add_child(live.now)
	if b.type != "field" and b.done:
		var hp := Style.Bar.new(Style.GREEN, 10)
		box.add_child(hp)
		live["hp"] = hp
	if not b.done and not b.approved:
		var a := Style.button("Set people to work on it")
		a.pressed.connect(func(): main.act(sim.cmd_approve(b.id)))
		box.add_child(_big(a))
	if b.type == "bell" and b.done:
		var c := CheckButton.new()
		c.text = "Ring everyone indoors before a raid"
		c.button_pressed = sim.bell_calls
		c.focus_mode = Control.FOCUS_NONE
		c.toggled.connect(func(on): sim.bell_calls = on)
		box.add_child(c)
	if not b.type in ["barn", "market", "bridge", "bell"]:
		var x := Style.button("Give up on it" if not b.done else "Pull it down", "Half the timber comes back." if b.done else "Everything already carried here goes back to the barn.", 14)
		x.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
		x.pressed.connect(func(): main.sel_building = -1; main.act(sim.cmd_demolish(b.id)))
		box.add_child(_big(x))

func _goods(b) -> String:
	var parts := []
	for k in ["grain", "bread", "fish", "forage", "timber"]:
		if int(b.store.get(k, 0)) > 0: parts.append("%d %s" % [b.store[k], {"grain": "barley", "forage": "wild food", "bread": "bread"}.get(k, k)])
	return ", ".join(parts) if parts.size() else "nothing"

func _panel_live(sim: Sim) -> void:
	if main.sel_building >= 0:
		var b := sim.building(main.sel_building)
		var t := ""
		if not b.done: t = sim.site_status(b)
		else:
			match b.type:
				"barn", "granary":
					t = "Holds " + _goods(b) + "."
					if b.type == "barn" and sim.households.any(func(h): return h.home < 0): t += " The %s sleeps in the loft until there is a cottage free." % ", ".join(sim.households.filter(func(h): return h.home < 0).map(func(h): return h.surname + " household"))
				"market":
					t = "On the shelf: %s. Water butt: %d drinks. A meal costs %s." % [_goods(b), int(b.water), "nothing" if sim.price == 0 else "%d coin" % sim.price]
					for h in sim.households: t += "\n%s house: %d coin, %d to feed." % [h.surname, h.coin, sim.members(h.id).size()]
				"cottage":
					var who := []
					for h in sim.households:
						if h.home == b.id: for v in sim.members(h.id): who.append(v.name)
					t = "Home to %s. %d of 4 beds taken." % [", ".join(who), who.size()] if who.size() else "Empty. A couple could marry and move in."
					if b.cold: t += " The hearth is out: no timber."
				"field":
					var c := {}; var y := 0; var rich := false
					for p in b.plots:
						c[p.s] = c.get(p.s, 0) + 1
						rich = rich or p.rich
						if p.s in ["ripe", "sown"]: y += sim._yield(p)
						if p.s == "sheaf": y += int(p.amt)
					var say := {"bare": "bare", "sown": "growing", "ripe": "ripe", "sheaf": "cut and waiting to be carried", "cut": "reaped", "dead": "killed by frost", "eaten": "eaten by slubs"}
					t = ", ".join(c.keys().map(func(k): return "%d %s" % [c[k], say[k]])) + "."
					if y > 0: t += " Worth %d meals." % y
					if c.get("sown", 0) > 0: t += " %d of 12 weeded (each weeded strip yields one more)." % b.plots.filter(func(p): return p.tend).size()
					if rich: t += " Rich soil."
				"watchpost":
					var g := sim.living().filter(func(v): return v.occ == "guard")
					t = "On watch: %s." % ", ".join(g.map(func(v): return v.name)) if g.size() else "Nobody on watch. Select a villager and train them as a guard."
				"brazier": t = "Burning." if b.lit else "Will be lit at dusk, for one timber."
				"fishery": t = "%s fishing now." % (sim.living().filter(func(v): return v.anim == "fish").map(func(v): return v.name).front()) if sim.living().any(func(v): return v.anim == "fish") else "Nobody is fishing. Foragers come here when the bushes are bare; or right-click it with someone selected."
				"bakery": t = "Oven holds %s. %s" % [_goods(b), "" if sim.living().any(func(v): return v.occ == "baker") else "There is no baker. Train one."]
				"bell": t = "Rings by midday when a raid is coming, and unsettles anything from the marsh."
				"bridge": t = "Sound underfoot."
				"well": t = "Good water."
		live.now.text = words(t)
		if live.has("hp"): live.hp.put(b.hp / D.BUILDINGS[b.type].hp)
		return
	if live.has("rows"):
		for r in live.rows:
			var v := sim.villager(r[0])
			if v: r[1].text = "%s: %s%s" % [v.name, v.status.to_lower() if not v.status.contains(" the ") else v.status.substr(0, 1).to_lower() + v.status.substr(1), " (ordered)" if not v.order.is_empty() else ""]
		return
	var v := sim.villager(main.selection[0])
	if v == null: return
	var hh := sim.household(v.household)
	var others := sim.members(v.household).filter(func(o): return o != v).map(func(o): return o.name)
	live.house.text = "%s household, %d coin. %s" % [v.surname, hh.coin, ("Lives with %s." % ", ".join(others)) if others.size() else ("Lives alone." if hh.home >= 0 else "Lodges in the barn loft.")]
	live.health.put(v.health / 100.0); live.food.put(v.food / 100.0); live.water.put(v.water / 100.0); live.rest.put(v.rest / 100.0)
	live.now.text = v.status + ("." if not v.status.ends_with(".") else "")
	var why: String = v.stall
	if v.hunger_why == "poor": why = "Hungry: a meal costs %d coin and the household has %d." % [sim.price, hh.coin]
	elif v.hunger_why == "undelivered": why = "Hungry: the market shelf is bare, though there is food in the stores. Somebody needs to carry it."
	elif v.hunger_why == "none": why = "Hungry: there is no food left anywhere."
	elif v.rest < 15 and why == "": why = "Exhausted, and working at half pace."
	elif v.health < 40 and why == "": why = "Hurt. Rest indoors mends people fastest."
	live.why.text = words(why)
	live.why.visible = why != ""
	live.why.add_theme_color_override("font_color", Style.RED if v.hunger_why != "" else Style.FADED)
	live.order.text = "Your order: %s." % sim.order_text(v) if not v.order.is_empty() else ""
	live.order.visible = not v.order.is_empty()
	if live.has("o_clear"): live.o_clear.disabled = v.order.is_empty()
	if live.has("guardbtn"):
		var post := sim.first("watchpost") != null
		live.guardbtn.disabled = not post
		live.guardbtn.text = "Train as a guard  (%d coin)" % D.TRAIN_COST if post else "Train as a guard  (needs a watch post)"

# ------------------------------------------------------------------ messages

func toast(text: String, kind: String, pos: Vector2) -> void:
	if toasts.size() and toasts[-1].text.left(17) == text.left(17):   # a fiddled price is one piece of news, not five
		toasts[-1].n.queue_free()
		toasts.pop_back()
	var p := Style.Paper.new(10)
	p.tint = {"threat": Color(0.97, 0.80, 0.70), "death": Color(0.80, 0.77, 0.75), "good": Color(0.90, 0.94, 0.76), "warn": Color(0.99, 0.90, 0.70), "season": Color(0.99, 0.95, 0.78)}.get(kind, Style.PAPER)
	var l := Style.label(words(text), 16, Style.RED if kind in ["threat", "death"] else Style.INK, null, true)
	l.custom_minimum_size.x = content_w(440)
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	p.add_child(l)
	p.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	if pos.x >= 0:
		p.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
		p.tooltip_text = "Click to look"
		p.gui_input.connect(func(e): if e is InputEventMouseButton and e.pressed and e.button_index == MOUSE_BUTTON_LEFT: main.look_at_p(pos))
	toast_box.add_child(p)
	toasts.append({"n": p, "text": text, "t": {"threat": 9.0, "death": 12.0, "season": 9.0}.get(kind, 6.0) + text.length() * 0.02})
	while toasts.size() > (1 if phone else 3):
		toasts[0].n.queue_free()
		toasts.pop_front()

func big(text: String) -> void:
	banner.text = text
	banner_t = 3.2

func _process(dt: float) -> void:
	for t in toasts:
		t.t -= dt
		t.n.modulate.a = clampf(t.t, 0, 1)
	for t in toasts.filter(func(x): return x.t <= 0): t.n.queue_free()
	toasts = toasts.filter(func(x): return x.t > 0)
	banner_t = maxf(0, banner_t - dt)
	banner.modulate.a = clampf(banner_t, 0, 1)

func clear_toasts() -> void:
	for t in toasts: t.n.queue_free()
	toasts.clear()

func show_hint(text: String) -> void:
	hint_text.text = words(text)
	hint_card.visible = text != ""
	if text != "" and not phone:
		hint_card.offset_top = hint_card.offset_bottom
		hint_card.size.y = 0

# ------------------------------------------------------------------ menus

func close_modal() -> void:
	if modal: modal.queue_free()
	modal = null

func _modal(w := 460, dim := 0.35) -> VBoxContainer:
	close_modal()
	modal = Control.new()
	modal.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	modal.mouse_filter = Control.MOUSE_FILTER_STOP
	add_child(modal)
	var d := ColorRect.new()
	d.color = Color(0.15, 0.08, 0.04, dim)
	d.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	d.mouse_filter = Control.MOUSE_FILTER_IGNORE
	modal.add_child(d)
	var c := CenterContainer.new()
	c.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	c.mouse_filter = Control.MOUSE_FILTER_IGNORE
	modal.add_child(c)
	var p := Style.Paper.new(16 if phone else 30)
	c.add_child(p)
	var v := VBoxContainer.new()
	v.custom_minimum_size.x = content_w(w)
	v.add_theme_constant_override("separation", 9)
	if phone:   # long pages scroll
		var sc := ScrollContainer.new()
		sc.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
		sc.custom_minimum_size.x = content_w(w)
		sc.add_child(v)
		sc.scroll_deadzone = 10
		var col := VBoxContainer.new()   # what is under the scroll stays put
		col.add_child(sc)
		p.add_child(col)
		v.set_meta("foot", col)
		var tall := func(h: float): sc.custom_minimum_size.y = minf(h, size.y - 40 - (56 if col.get_child_count() > 1 else 0))
		col.child_entered_tree.connect(func(_c): tall.call(v.get_combined_minimum_size().y))
		v.resized.connect(func(): tall.call(v.size.y))
		v.minimum_size_changed.connect(func(): tall.call(v.get_combined_minimum_size().y))
	else: p.add_child(v)
	return v

func _big_btn(v: Container, text: String, f: Callable, on := true) -> Button:
	var b := Style.button(text, "", 21)
	b.add_theme_font_override("font", Style.head)
	b.custom_minimum_size = Vector2(280, 48 if phone else 42)
	if phone: b.mouse_filter = Control.MOUSE_FILTER_PASS   # so a swipe that starts on a button still scrolls
	b.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	b.disabled = not on
	b.pressed.connect(func(): main.audio.play("page"); f.call())
	v.add_child(b)
	return b

func _center(v: Container, text: String, size: int, col := Style.INK, font: Font = null) -> Label:
	var l := Style.label(text, size, col, font, true)
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	v.add_child(l)
	return l

func title(can_continue: bool) -> void:
	reopen = func(): title(main.has_save())
	var v := _modal(430, 0.12)
	_center(v, "Wattle & Woe", 50 if phone else 66, Style.INK, Style.head)
	_center(v, "a small hamlet, six people, and everybody's opinion", 20, Style.FADED, Style.ital)
	v.add_child(_rule())
	if can_continue: _big_btn(v, "Continue", func(): main.load_latest())
	_big_btn(v, "The Bell Before Winter", func(): main.start_new())
	_big_btn(v, "Controls", func(): controls(func(): main.go_title()))
	_big_btn(v, "Settings", func(): settings(func(): main.go_title()))
	if not OS.has_feature("web"): _big_btn(v, "Quit", func(): main.quit())

func _rule() -> Control:
	var c := ColorRect.new()
	c.color = Color(Style.INK, 0.4)
	c.custom_minimum_size = Vector2(0, 1.5)
	return c

func intro() -> void:
	reopen = intro
	var v := _modal(600, 0.30)
	_center(v, "The Bell Before Winter", (34 if phone else 40), Style.INK, Style.head)
	var l := _center(v, "Little Dampling has a barn, a well, a river, one field and six people, all of whom have been meaning to speak to you.", 20, Style.INK, Style.ital)
	l.custom_minimum_size.x = content_w(580)
	v.add_child(_rule())
	for t in ["You have one growing season. Sow in spring, reap in autumn, and get it indoors before the frost, because there is nothing to eat in a snowdrift.",
		"Things live in the marsh to the south. They come up at dusk, and there are more of them every time. They want the barley. They are not fussy.",
		"Across the broken crossing is an old bell that used to give warning. Mend the crossing and hang it, or spend that labour on a watch of your own. There are not enough hands to do both in comfort."]:
		var q := Style.label(t, 18, Style.INK, null, true)
		q.custom_minimum_size.x = content_w(580)
		v.add_child(q)
	_center(v, "Bring at least four of the six through winter, and keep the Long Barn standing until the last dawn.", 19, Style.RED, Style.bold)
	_big_btn(v.get_meta("foot", v), "Begin", func(): close_modal(); main.resume())

func menu() -> void:
	reopen = menu
	var v := _modal(360)
	_center(v, "Paused", 40, Style.INK, Style.head)
	_big_btn(v, "Carry on", func(): close_modal(); main.resume())
	_big_btn(v, "Save", func(): main.save_game(); close_modal(); main.resume())
	_big_btn(v, "Load last save", func(): main.load_latest(), main.has_save())
	_big_btn(v, "Controls", func(): controls(func(): menu()))
	_big_btn(v, "Settings", func(): settings(func(): menu()))
	_big_btn(v, "Start the mission again", func(): main.start_new())
	_big_btn(v, "Leave for the title page", func(): main.save_game(); main.go_title())

func controls(back: Callable) -> void:
	reopen = func(): controls(back)
	var v := _modal(620)
	_center(v, "Controls", 38, Style.INK, Style.head)
	var g := GridContainer.new()
	g.columns = 2
	g.add_theme_constant_override("h_separation", 24)
	var touch_help := [["Tap", "Select a person or building."], ["Then tap a target", "Give the order: a field, tree, site, creature. Buttons do the rest."], ["Hold a person", "Add them to the selection."], ["Drag", "Look around."], ["Pinch", "Zoom."], ["||", "Pause. Orders and building still work."], ["X", "Let go of whoever is selected."], ["Saving", "Every dawn, or from the menu."]]
	for r in touch_help if main.touch else [["Left click", "Select a person or building. Drag a box for several; Shift adds."], ["Right click", "Give the order the cursor describes: sow, reap, build, carry, scout, escort, attack or move."],
		["W A S D, arrows, middle drag", "Look around. The wheel zooms."], ["Space", "Pause. Orders and building still work."], ["1  2  3", "Pace"],
		["M V B L T G R", "Move, field, build, haul, scout, guard, retreat"], ["C", "Clear the order"], ["H", "Everyone indoors, or out again"], ["Tab, F", "Next person; find the selected person"], ["F5, F9", "Save, load. The game also saves itself every dawn."], ["Esc", "Cancel, or open the menu"]]:
		var a := Style.label(r[0], 17, Style.INK, Style.bold); a.custom_minimum_size.x = 110 if phone else 200; a.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		g.add_child(a)
		var b := Style.label(r[1], 17, Style.INK, null, true); b.custom_minimum_size.x = content_w(376) - 134 if phone else 390.0
		g.add_child(b)
	v.add_child(g)
	_big_btn(v, "Back", back)

func settings(back: Callable) -> void:
	reopen = func(): settings(back)
	var v := _modal(440)
	_center(v, "Settings", 38, Style.INK, Style.head)
	for r in [["Music", "music"], ["Sounds", "sound"]]:
		var h := HBoxContainer.new()
		var l := Style.label(r[0], 18); l.custom_minimum_size.x = 120
		h.add_child(l)
		var s := HSlider.new()
		s.max_value = 1.0; s.step = 0.05; s.value = main.audio.vol[r[1]]
		s.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		s.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		s.value_changed.connect(func(x): main.audio.vol[r[1]] = x; main.save_settings())
		h.add_child(s)
		v.add_child(h)
	for r in [["Full screen", "fullscreen"], ["Scroll when the pointer touches the edge", "edge"], ["Slow to normal pace when danger appears", "slow"], ["Show hints", "hints"]]:
		if r[1] == "fullscreen" and OS.has_feature("web") or r[1] == "edge" and main.touch: continue
		var c := CheckButton.new()
		c.text = r[0]
		if phone: c.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART; c.custom_minimum_size.y = 44
		c.focus_mode = Control.FOCUS_NONE
		c.button_pressed = main.opts[r[1]]
		c.toggled.connect(func(on): main.opts[r[1]] = on; main.apply_settings(); main.save_settings())
		v.add_child(c)
	_big_btn(v, "Back", back)

const FATES := {
	"osric": "has begun complaining about next year's soil.", "hesper": "counted the empty sacks, twice, and smiled once.", "wren": "is taller, and insufferable about it.",
	"maud": "says she has seen worse winters, and lists them.", "col": "went fishing on the first clear morning, and took two rods.", "tamsin": "has started on the barn roof. It leans."}

func ending(sim: Sim) -> void:
	reopen = func(): ending(sim)
	var win := sim.result == "win"
	var v := _modal(660, 0.45)
	_center(v, "The Thaw" if win else "The Hamlet Is Lost", 46, Style.GREEN if win else Style.RED, Style.head)
	_center(v, sim.result_why, 19, Style.INK, Style.bold).custom_minimum_size.x = content_w(640)
	v.add_child(_rule())
	for p in sim.villagers:
		if not p.starter: continue
		var h := HBoxContainer.new()
		h.add_theme_constant_override("separation", 10)
		var ic := _icon(pics.person(p), 34 if phone else 42)
		if not p.alive: ic.modulate = Color(0.4, 0.38, 0.38, 0.7)
		h.add_child(ic)
		var tx := "%s %s" % [p.name, FATES.get(p.trait_, "came through.") if win else "is still here, for now."] if p.alive else "%s %s." % [p.name, p.cause]
		var l := Style.label(tx, 18, Style.INK if p.alive else Style.FADED, Style.ital, true)
		l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		l.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		h.add_child(l)
		v.add_child(h)
	v.add_child(_rule())
	var st: Dictionary = sim.stats
	_center(v, "%d reaped, %d lost to frost, %d eaten or stolen by the marsh. %d meals served, %d fish caught. %d born, %d wed." % [st.reaped, st.lost_frost, st.eaten + maxi(0, st.stolen), st.meals, st.caught, st.born, st.wed], 16, Style.FADED).custom_minimum_size.x = content_w(640)
	if not win: _center(v, advice(sim), 18, Style.INK, Style.bold).custom_minimum_size.x = content_w(640)
	else: _center(v, _verdict(sim), 18, Style.INK, Style.ital).custom_minimum_size.x = content_w(640)
	if win: _big_btn(v, "Stay on for another year", func(): main.keep_playing())
	if not win and main.has_save(): _big_btn(v, "Back to the last dawn", func(): main.load_latest())
	_big_btn(v, "Play the mission again", func(): main.start_new())
	_big_btn(v, "Title page", func(): main.go_title())

func _verdict(sim: Sim) -> String:
	var g := sim.first("watchpost") != null
	if sim.bell_ok() and not g: return "You trusted the bell. It is still humming."
	if g and not sim.bell_ok(): return "You trusted your own. The bell is still on its side, with a wren in it."
	if g: return "The bell and the watch both. Nobody slept, but everybody woke up."
	return "No bell and no watch. People will tell this story and not be believed."

func advice(sim: Sim) -> String:
	if sim.result_why.contains("Barn"): return "Next time: two guards at a watch post near the barn, a brazier beside it, and mend it between raids. Or hang the bell, which cuts every raid short."
	var starved := sim.villagers.filter(func(x): return x.starter and x.cause.contains("starved")).size()
	if starved >= 2: return "Next time: a fishing stage in the first days, a second field in spring, and an eye on what the poorest house can pay."
	return "Next time: watch who is outdoors after dusk. An order keeps people working in danger; clear it, or press Everyone in."
