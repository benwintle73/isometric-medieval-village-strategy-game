class_name Hud
extends CanvasLayer
## Every button and panel. Asks main for things through signals-by-name: main.ui("what", value)
const INK := Color(0.93, 0.87, 0.75)        # lettering
const SOFT := Color(0.70, 0.63, 0.51)
const CREAM := Color(0.115, 0.092, 0.075, 0.95)     # the panels, old oak
const PAPER := Color(0.225, 0.180, 0.140)
const GREEN := Color(0.255, 0.315, 0.145)
const BLUE := Color(0.190, 0.265, 0.310)
const RED := Color(0.430, 0.135, 0.095)
const PLUM := Color(0.285, 0.205, 0.330)
const GOLD := Color(0.500, 0.350, 0.130)
const BRASS := Color(0.66, 0.51, 0.28)
const ALARM := Color(0.93, 0.42, 0.30)
const QUILL := Color(0.20, 0.13, 0.08)       # ink on parchment
var main: Node
var sim: Sim
var root := Control.new()
var over: Over
var ver: Label
var W := 1280.0
var H := 720.0
var phone := false
var tall := false
var top: HBoxContainer
var stores: Control
var right: HBoxContainer
var goals: VBoxContainer
var news: VBoxContainer
var when: PanelContainer            # the date, in the endless village
var news_w := 300.0
var dock: HBoxContainer
var sheet: PanelContainer
var hint: Button
var mid: Button
var modal: Control
var wetter: ColorRect          # the rain
var chips := {}
var queue: Array = []           # notices still to come, on a phone they take turns
var unfolded := false          # the list of goals, folded away until it is pressed
var inset := 0.0               # an iPhone blurs the top of a home screen game, so nothing goes there
var tab := ""
var hint_do := ""
var aim: U = null             # who the arrow is over
var head_font: Font = null
var logo_font: FontVariation
var body_font: FontVariation
var bold_font: FontVariation
var live := {}                 # labels and bars on the open sheet, refreshed four times a second
var t := 0.0
var sig := ""
var map_tex: ImageTexture
var flash := {}

func _init(m: Node) -> void:
	main = m; layer = 5
	var nu: FontFile = load("res://assets/fonts/Alegreya.ttf"); var tag := TextServerManager.get_primary_interface().name_to_tag("wght")
	head_font = FontVariation.new(); head_font.base_font = nu; head_font.variation_opentype = {tag: 800}; logo_font = FontVariation.new(); logo_font.base_font = load("res://assets/fonts/GrenzeGotisch.ttf"); logo_font.variation_opentype = {tag: 700}
	body_font = FontVariation.new(); body_font.base_font = nu; body_font.variation_opentype = {TextServerManager.get_primary_interface().name_to_tag("wght"): 500}
	bold_font = FontVariation.new(); bold_font.base_font = nu; bold_font.variation_opentype = {TextServerManager.get_primary_interface().name_to_tag("wght"): 700}
	for f in [head_font, body_font, bold_font]: f.opentype_features = {TextServerManager.get_primary_interface().name_to_tag("lnum"): 1}
	var th := Theme.new(); th.default_font = body_font; th.default_font_size = 17
	root.theme = th; root.set_anchors_preset(Control.PRESET_FULL_RECT); root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(root)
	ver = text("v" + Ver.N, 13, Color(1, 1, 1, 0.9)); ver.theme = th; ver.add_theme_color_override("font_outline_color", Color(0.05, 0.05, 0.06, 0.85)); ver.add_theme_constant_override("outline_size", 5); ver.name = "Version"; add_child(ver); move_child(ver, 0)

# ------------------------------------------------------------------ pieces

## a dark board with a brass edge; edge = 0 for plain
static func round_(c: Color, r := 14, edge := 0, pad := Vector2(12, 8), shadow := 0) -> StyleBoxFlat:
	var s := StyleBoxFlat.new(); s.bg_color = c; s.set_corner_radius_all(mini(r, 5) if r < 30 else r); s.corner_detail = 6; s.anti_aliasing_size = 0.7
	if edge: s.set_border_width_all(1 if edge < 5 else 2); s.border_color = Color(BRASS, 0.75) if shadow else Color(BRASS, 0.45)
	s.content_margin_left = pad.x; s.content_margin_right = pad.x; s.content_margin_top = pad.y; s.content_margin_bottom = pad.y
	if shadow: s.shadow_size = shadow; s.shadow_color = Color(0, 0, 0, 0.45); s.shadow_offset = Vector2(0, shadow * 0.3)
	return s
func text(s: String, size := 16, c := INK, f: Font = null) -> Label:
	var l := Label.new(); l.text = s; l.add_theme_font_size_override("font_size", size); l.add_theme_color_override("font_color", c)
	if f: l.add_theme_font_override("font", f)
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE; return l
func pic(k, s: float) -> TextureRect:
	var i := TextureRect.new(); i.texture = Icons.tex(k) if k is String else k; i.expand_mode = TextureRect.EXPAND_IGNORE_SIZE; i.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED; i.custom_minimum_size = Vector2(s, s); i.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return i
func button(s: String, c: Color, f: Callable, icon := "", size := 18, pad := Vector2(16, 9)) -> Button:
	var b := Button.new(); b.focus_mode = Control.FOCUS_NONE
	for st in ["normal", "hover", "pressed", "disabled", "hover_pressed"]:
		var x := round_(c if st != "hover" else c.lightened(0.10), 14, 4, pad)
		if st.ends_with("pressed"): x.bg_color = c.darkened(0.30); x.border_color = BRASS
		if st == "hover": x.border_color = BRASS
		if st == "disabled": x.bg_color = Color(0.16, 0.145, 0.13); x.border_color = Color(0.3, 0.27, 0.23)
		b.add_theme_stylebox_override(st, x)
	var tc := INK
	for k in ["font_color", "font_hover_color", "font_pressed_color", "font_hover_pressed_color", "font_focus_color"]: b.add_theme_color_override(k, tc)
	b.add_theme_color_override("font_disabled_color", Color(0.52, 0.48, 0.42))
	b.add_theme_font_override("font", head_font); b.add_theme_font_size_override("font_size", size)
	b.text = s
	if icon != "": b.icon = Icons.tex(icon); b.expand_icon = false; b.add_theme_constant_override("icon_max_width", int(size * 1.55)); b.add_theme_constant_override("h_separation", 7)
	b.pressed.connect(func(): main.audio.play("click"); f.call())
	return b
func box(v: bool, gap := 8) -> BoxContainer:
	var b: BoxContainer = VBoxContainer.new() if v else HBoxContainer.new(); b.add_theme_constant_override("separation", gap); b.mouse_filter = Control.MOUSE_FILTER_IGNORE; return b
func grow(c: Control) -> Control: c.size_flags_horizontal = Control.SIZE_EXPAND_FILL; return c
func fold(l: Label) -> Label: l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART; return l
func bar(c: Color, w := 90.0, h := 11.0) -> ProgressBar:
	var b := ProgressBar.new(); b.show_percentage = false; b.max_value = 100; b.custom_minimum_size = Vector2(w, h); b.add_theme_stylebox_override("background", round_(Color(0, 0, 0, 0.45), 2, 0, Vector2.ZERO)); b.add_theme_stylebox_override("fill", round_(c.lightened(0.18), 2, 0, Vector2.ZERO)); b.mouse_filter = Control.MOUSE_FILTER_IGNORE; b.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	return b
func chip(k: String, icon: String) -> PanelContainer:
	var p := PanelContainer.new(); p.add_theme_stylebox_override("panel", round_(CREAM, 18, 3, Vector2(6, 2), 5)); p.mouse_filter = Control.MOUSE_FILTER_STOP
	var b := box(false, 4); p.add_child(b); b.add_child(pic(icon, 28)); var l := text("0", 19, INK, head_font); b.add_child(l); b.add_child(Control.new()); chips[k] = l; chips[k + "_p"] = p
	return p

# ------------------------------------------------------------------ the frame

func clear() -> void:
	for c in root.get_children(): root.remove_child(c); c.queue_free()
	queue = []; unfolded = false; chips = {}; live = {}; modal = null; tab = ""; sheet = null; hint = null; over = null; sig = ""

func size_up() -> void:
	W = root.get_viewport_rect().size.x; H = root.get_viewport_rect().size.y; tall = H > W
	ver.size = Vector2.ZERO; ver.position = Vector2(8, H - 17 - (92 if tall and phone else 0))      # on a phone the corners are round and the buttons are down there

func play_frame(s: Sim) -> void:
	clear(); size_up(); sim = s
	wetter = ColorRect.new(); wetter.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT); wetter.mouse_filter = Control.MOUSE_FILTER_IGNORE; wetter.visible = false; wetter.material = ShaderMaterial.new(); wetter.material.shader = load("res://shaders/rain.gdshader"); root.add_child(wetter)
	over = Over.new(); over.hud = self; root.add_child(over)
	top = box(false, 6); root.add_child(top); top.position = Vector2(10, 10)
	top.add_child(chip("gold", "icoin")); top.add_child(chip("people", "ifolk"))
	stores = box(false, 6) if tall else top; if tall: root.add_child(stores)
	(stores if s.long else top).add_child(chip("food", "iegg"))
	stores.add_child(chip("wood", "iwood")); stores.add_child(chip("stone", "istone"))
	chips.food_p.gui_input.connect(func(e): if e is InputEventMouseButton and e.pressed and e.button_index == MOUSE_BUTTON_LEFT: main.audio.play("click"); main.ui("larder"))
	when = null
	if s.long:
		when = PanelContainer.new(); when.add_theme_stylebox_override("panel", round_(CREAM, 14, 2, Vector2(9, 1), 4)); when.mouse_filter = Control.MOUSE_FILTER_IGNORE; var wl := text("", 15 if tall else 17, INK, head_font); wl.name = "Date"; wl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER; when.add_child(wl); chips["date"] = wl
		root.add_child(when)
	right = box(false, 6); root.add_child(right)
	var dial := Dial.new(); dial.hud = self; right.add_child(dial)
	for q in ([["menu", 48]] if s is Mirror else [["speed", 48], ["menu", 48]]):
		var b := Glyph.new(); b.kind = q[0]; b.hud = self; b.custom_minimum_size = Vector2(q[1], 44); right.add_child(b); chips[q[0]] = b
		_glyph_style(b); b.pressed.connect(func(): main.audio.play("click"); main.ui(q[0]))
	goals = box(true, 4); root.add_child(goals)
	news = box(true, 5); root.add_child(news)
	hint = button("", GOLD, func(): main.ui("hint", hint_do), "", 15 if phone else 16, Vector2(12, 6)); hint.visible = false; root.add_child(hint)
	dock = box(false, 10); root.add_child(dock)
	if s is Mirror: dock.add_theme_constant_override("separation", 6)
	for d in [["build", "Build", "ihammer", GREEN], ["money", "Money", "icoin", GOLD], ["map", "Map", "imap", BLUE], ["army", "Army", "isword", RED]] + ([["them", "Rivals", "tower", PLUM]] if s is Mirror else []):
		var b := button("", d[3], func(): main.ui("tab", d[0]), "", 16, Vector2(4, 4)); b.custom_minimum_size = Vector2(70 if s is Mirror else 76, 70) if phone else Vector2(84, 78)
		var v := box(true, 0); v.set_anchors_preset(Control.PRESET_FULL_RECT); v.alignment = BoxContainer.ALIGNMENT_CENTER; b.add_child(v); v.add_child(pic(d[2], 34 if phone else 40))
		var l := text(d[1], 16, INK, head_font); l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER; v.add_child(l); dock.add_child(b); chips["d_" + d[0]] = b
	mid = Glyph.new(); mid.kind = "mid"; mid.hud = self; mid.name = "Middle"; mid.custom_minimum_size = Vector2(52, 50); mid.tooltip_text = "Back to the middle of the village"; _glyph_style(mid); mid.pressed.connect(func(): main.ui("middle")); root.add_child(mid)
	sheet = PanelContainer.new(); sheet.add_theme_stylebox_override("panel", round_(CREAM, 20, 4, Vector2(12, 10), 12)); sheet.visible = false; sheet.mouse_filter = Control.MOUSE_FILTER_STOP; root.add_child(sheet)
	place_all()

func _glyph_style(b: Button) -> void:
	b.focus_mode = Control.FOCUS_NONE
	for st in ["normal", "hover", "pressed", "hover_pressed"]: b.add_theme_stylebox_override(st, round_(CREAM if st == "normal" else PAPER, 16, 3, Vector2(6, 4), 5))

func place_all() -> void:
	if top == null or not is_instance_valid(top) or sheet == null: return
	size_up()
	var m := 8.0 if phone else 14.0
	var y := m + inset
	top.position = Vector2(m, y); right.size = Vector2.ZERO; right.position = Vector2(W - m - right.get_combined_minimum_size().x, y)
	if stores != top: stores.position = Vector2(m, y + 46)
	if when:      # after the stone if there is room, or a row down
		when.size = Vector2.ZERO; var ww := when.get_combined_minimum_size(); var end := top.position.x + top.get_combined_minimum_size().x + 6
		when.position = Vector2(m, y + 90) if tall else (Vector2(end, y + 2) if end + ww.x < right.position.x - 6 else Vector2(W - m - ww.x, y + 50))
	dock.size = Vector2.ZERO; var ds := dock.get_combined_minimum_size(); dock.position = Vector2((W - ds.x) * 0.5, H - ds.y - (14.0 if tall else m))
	_place_sheet()

func _place_sheet() -> void:
	if sheet == null: return
	var m := 8.0 if phone else 14.0
	var w: float = minf(W - m * 2, live.get("w", 620.0))
	sheet.custom_minimum_size.x = w; sheet.size = Vector2(w, 0); sheet.reset_size()
	var hh := sheet.get_combined_minimum_size().y
	sheet.position = Vector2((W - w) * 0.5, H - hh - (14.0 if tall else m))
	dock.visible = not sheet.visible and modal == null
	var bottom := (sheet.position.y if sheet.visible else dock.position.y) - 8
	# the hint goes along the bottom, beside the way back to the middle
	var nw := minf(W - m * 2 - (60 if tall else 0), 400.0); var left := m if tall else (W - nw) * 0.5
	goals.size = Vector2.ZERO; var gs := goals.get_combined_minimum_size(); goals.position = Vector2(W - m - gs.x, m + inset + 51) if tall else Vector2(m, m + inset + 46)
	if hint.visible:
		hint.custom_minimum_size.x = 0; hint.size = Vector2.ZERO; var hs := hint.get_combined_minimum_size(); hint.position = Vector2(clampf((W - hs.x) * 0.5, m, maxf(m, left + nw - hs.x)) if tall else (W - hs.x) * 0.5, bottom - hs.y)
	mid.visible = modal == null; mid.position = Vector2(W - m - 52, bottom - 50 - (hint.size.y + 8 if hint.visible and hint.position.x + hint.size.x > W - m - 60 else 0.0))
	if phone:      # just under the bread, wood and stone. Under the jobs as well, unless they are unfolded, and then beside them
		var under: Control = when if when and tall else stores; var low: float = under.position.y + under.get_combined_minimum_size().y; var jobs: float = goals.position.y + gs.y if goals.visible else 0.0; var beside := not tall or jobs > low + 24.0
		news_w = minf(W - m * 2 - (gs.x + 8 if beside and goals.visible else 0.0), 400.0)
		var aside := when != null and not tall and when.position.y > low; var nx := m if tall else (W - news_w) * 0.5
		if aside: nx = m + gs.x + 8; news_w = minf(400.0, when.position.x - 8 - nx)
		news.size = Vector2(news_w, 0); news.position = Vector2(nx, (low if beside else maxf(low, jobs)) + 8)
		for c in news.get_children(): if c is Button: c.custom_minimum_size.x = news_w
	else: news.size = Vector2(nw, 0); news.position = Vector2(W - nw - m, 70)
	# keep the middle of the action above whatever is covering the bottom
	main.view_shift(Vector2(0, clampf((H - bottom) / H * 0.42, 0, 0.26)) if sheet.visible else Vector2(0, 0.04))

# ------------------------------------------------------------------ sheets

func close() -> void:
	if sheet: sheet.visible = false; tab = ""; live = {}; sig = ""; _place_sheet()

func _open(w: float, name_: String) -> VBoxContainer:
	for c in sheet.get_children(): sheet.remove_child(c); c.queue_free()
	live = {"w": w}; tab = name_; sheet.visible = true; sheet.modulate.a = 0.0      # folded text only knows its height a frame later
	_settle(sheet)
	var v := box(true, 8); sheet.add_child(v); return v
func _settle(me: Control) -> void:
	for i in 3:
		await get_tree().process_frame
		if sheet != me or not is_instance_valid(me): return
		_place_sheet()
	me.modulate.a = 1.0
func _x() -> Button:
	var b := Glyph.new(); b.kind = "x"; b.hud = self; b.custom_minimum_size = Vector2(44, 40); b.focus_mode = Control.FOCUS_NONE; b.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
	for st in ["normal", "hover", "pressed", "hover_pressed"]: b.add_theme_stylebox_override(st, round_(PAPER, 13, 3, Vector2(4, 4)))
	b.pressed.connect(func(): main.audio.play("click"); main.ui("close")); return b
func _head(v: Control, s: String, sub := "") -> void:
	var h := box(false, 8); v.add_child(h); var c := box(true, -3); grow(c); h.add_child(c); c.add_child(fold(text(s, 22, INK, head_font)))
	if sub != "": c.add_child(fold(text(sub, 15, SOFT)))
	h.add_child(_x())

## Four to a page or so, and no sliding about. Anything not named here turns up under Homes
const SHELF := [["Homes", ["hut", "well", "church", "hospital", "cemetery"]], ["Food", ["field", "bakery", "mill", "granary", "smoke", "coop", "pasture", "sty", "fold", "dairy", "fishing"]], ["Trade", ["market", "inn", "pub", "gym", "beauty", "barber", "playground"]], ["Guard", ["tower", "wall", "gate", "watch", "post", "jail", "wizard", "kennel", "stable", "cot"]], ["Land", ["gather", "river", "path", "plant", "flowers", "garden", "green", "folly"]]]
const ONCE := ["folly", "green"]
var shelf := "Homes"
var told := ""
func shelf_of(k: String) -> String:
	for g in SHELF: if k in g[1]: return g[0]
	return "Homes"
func can_build(k: String) -> bool:
	if k in ["gather", "river", "path", "plant"]: return k != "river" or not sim is Mirror
	if k in sim.m().get("ban", []) and not sim.free: return false
	if k in ["folly", "green", "inn", "jail", "mill", "granary", "smoke"]: return sim.long or k in sim.m().build
	if Dream.NEED.has(k): return Dream.is_(sim, Dream.NEED[k]) or not sim.long and k in sim.m().build
	if sim is Mirror: return Realm.allowed(k)
	if k in D.HAVOC: return false
	return k in sim.m().build or k in D.ALWAYS or k in D.EXTRA or sim.free
func open_build(on := "") -> void:
	var again := tab == "build" and sheet.visible; var want_: String = advice(sim, main.touch)[1]
	if on != "": shelf = on
	elif not again and want_ != told and want_.begins_with("place:"): told = want_; shelf = shelf_of(want_.trim_prefix("place:"))      # open where the hint is pointing, once
	var fine: Array = (["gather", "river", "path", "plant"] + D.BUILD + D.HAVOC).filter(can_build); var most := 0; var full: Array = []
	for g in SHELF:
		var n := fine.filter(func(k): return shelf_of(k) == g[0]).size(); most = maxi(most, n)
		if n > 0: full.append(g[0])
	if not shelf in full: shelf = full[0]
	var cols := 2 if W < 600 else 4; var v := _open(minf(W - 16, 780), "build"); _head(v, "Build"); live["cards"] = []; live["kinds"] = []; live["sums"] = 0; if again: sheet.modulate.a = 1.0
	var tabs := box(false, 5); v.add_child(tabs)
	for g in full: var b := button(g, GOLD if g == shelf else PAPER, func(): open_build(g), "", 16 if W < 600 else 18, Vector2(2, 8)); b.custom_minimum_size.y = 44; b.clip_text = false; grow(b); b.size_flags_stretch_ratio = 1.0; tabs.add_child(b)
	var grid := GridContainer.new(); grid.columns = cols; grow(grid); grid.add_theme_constant_override("h_separation", 6); grid.add_theme_constant_override("v_separation", 6); v.add_child(grid)
	grid.custom_minimum_size.y = ceili(most / float(cols)) * 66 - 6      # as tall as the fullest one, so the tabs stay under the thumb
	var wide := (minf(W - 16, 780) - 24 - (cols - 1) * 6) / cols - 1.0
	for k in fine.filter(func(q): return shelf_of(q) == shelf): grid.add_child(_card(k, wide))
	_place_sheet()
func _carded(k: String, there: Site) -> void:
	if there: main.go(there.mid()); main.pick_site(there)
	elif k in ["path", "plant"]: main.ui("river", k)
	elif k in ["gather", "river"]: main.ui(k)
	elif k in D.WALLS: main.ui("river", k)
	else: main.ui("place", k)
func _card(k: String, wide: float) -> Button:
	var tool_ := k in ["gather", "river", "path", "plant"]; var got: Array = [] if tool_ else sim.of(k, false); var up := got.filter(func(s): return s.done).size(); var once: bool = k in ONCE and got.size() > 0
	var b := button("", GREEN if tool_ else PAPER, _carded.bind(k, got[0] if once else null), "", 16, Vector2(4, 4)); b.custom_minimum_size = Vector2(wide, 60); b.name = "River" if k == "river" else k
	var h := box(false, 5); h.set_anchors_preset(Control.PRESET_FULL_RECT); h.offset_left = 6; h.offset_right = -6 if got.is_empty() else -34; b.add_child(h); grow(b)
	var face := pic({"gather": "iaxe", "river": "iriver", "path": "ipath", "plant": "itree"}[k] if tool_ else Long.model(k, sim.era), 46); face.size_flags_vertical = Control.SIZE_SHRINK_CENTER; h.add_child(face)
	var c := box(true, -3); c.alignment = BoxContainer.ALIGNMENT_CENTER; grow(c); h.add_child(c)
	var says: String = {"gather": "Chop and dig", "river": "River and bridge", "path": "Paths", "plant": "Plant trees"}[k] if tool_ else Long.title(k, sim.era); var room := wide - 66 - (0 if got.is_empty() else 30); var z := 16
	while z > 13 and head_font.get_string_size(says, HORIZONTAL_ALIGNMENT_LEFT, -1, z).x > room: z -= 1
	var nm := text(says, z, INK, head_font); nm.autowrap_mode = TextServer.AUTOWRAP_WORD; nm.add_theme_constant_override("line_spacing", -6); c.add_child(nm)
	if tool_: return b
	var pr := box(false, 1); c.add_child(pr); var ls: Array = []
	if once: pr.add_child(text("Go and look" if up else "Going up", 14, SOFT))
	elif k == sim.gift: pr.add_child(text("Free", 15, Color(0.66, 0.80, 0.45), head_font))
	else:
		for q in [["icoin", sim.price_of(k), "gold"], ["iwood", sim.wood_of(k), "wood"], ["istone", sim.stone_of(k), "stone"]]:
			if q[1] > 0: pr.add_child(pic(q[0], 14)); var l := text(str(q[1]) + " ", 14, INK, head_font); pr.add_child(l); ls.append([l, q[2], q[1]])
	if got.size():      # how many there are, and how many are still going up
		var tag := PanelContainer.new(); tag.name = "Tag"; tag.mouse_filter = Control.MOUSE_FILTER_IGNORE; tag.add_theme_stylebox_override("panel", round_(GOLD if up else PLUM, 9, 0, Vector2(6, 0))); b.add_child(tag); tag.set_anchors_and_offsets_preset(Control.PRESET_TOP_RIGHT); tag.offset_right = -4; tag.offset_left = -30; tag.offset_top = 4
		var n := text(str(got.size()), 15, INK, head_font); n.name = "N"; n.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER; tag.add_child(n); tag.custom_minimum_size.x = 26
	live.cards.append([ls, "" if once else k, h]); live.sums += got.size() * 1000 + up; live.kinds.append(k); return b

func open_place(type: String) -> void:
	var d: Dictionary = D.B[type]
	var v := _open(520, "place"); var h := box(false, 10); v.add_child(h); h.add_child(pic(Long.model(type, sim.era), 60)); var c := box(true, -2); grow(c); h.add_child(c)
	c.add_child(text(Long.title(type, sim.era), 21, INK, head_font)); c.add_child(fold(text(Long.words(type, sim.era), 15, SOFT)))
	var bill := box(false, 5); v.add_child(bill); bill.add_child(text("Costs", 15, SOFT)); live["bill"] = []
	for q in [["icoin", sim.price_of(type), "gold"], ["iwood", sim.wood_of(type), "wood"], ["istone", sim.stone_of(type), "stone"]]:
		if q[1] <= 0: continue
		bill.add_child(pic(q[0], 20)); var l := text(str(q[1]), 17, INK, head_font); bill.add_child(l); var o := text("of %d  " % sim.get(q[2]), 14, SOFT); bill.add_child(o); live.bill.append([l, o, q[1], q[2]])
	if live.bill.is_empty(): bill.add_child(text("nothing", 17, INK, head_font))
	live["err"] = fold(text("", 16, ALARM, bold_font)); v.add_child(live.err)
	var r := box(false, 8); v.add_child(r); r.add_child(grow(button("Cancel", PAPER, func(): main.ui("cancel")))); if not type in Site.FIXED: r.add_child(grow(button("Turn", BLUE, func(): main.ui("facing"))))
	live["ok"] = button("Build here" if type != sim.gift else "Build it, free", GREEN, func(): main.ui("confirm"), "ihammer", 20); grow(live.ok); r.add_child(live.ok)
	_place_sheet()

func open_gather() -> void:
	var v := _open(520, "gather"); _head(v, "Chop and Dig", "Whoever is free will see to it. Trees give wood, rocks give stone.")
	live["n"] = text("Tap trees and rocks to mark them.", 16, INK, bold_font); v.add_child(live.n)
	var r := box(false, 8); v.add_child(r)
	r.add_child(grow(button("5 trees", GREEN, func(): main.ui("gather_near", "wood"), "iwood", 20))); r.add_child(grow(button("5 rocks", PAPER, func(): main.ui("gather_near", "stone"), "istone", 20)))
	v.add_child(button("Plant trees instead", PAPER, func(): main.ui("river", "plant"), "itree", 17))
	_place_sheet()

func open_river() -> void:
	var ks := ["dig", "bridge", "fill"]; var v := _open(520, "river"); _head(v, {"path": "Path", "plant": "Trees", "river": "River"}[River.sort(main.river)], {"path": ("Draw with one finger" if main.touch else "Hold the button and draw") + ". People walk faster on a path, and go out of their way to use one.", "unpath": "Draw over a path you laid to take it up.", "plant": ("Draw with one finger" if main.touch else "Hold the button and draw") + ", or %s one spot at a time. A tree takes %d days to grow." % ["tap" if main.touch else "click", int(River.GROWN)], "dig": ("Draw with one finger" if main.touch else "Hold the button and draw") + " from water and it fills by itself. Brown has to wait for rain.", "bridge": "Now tap where it should go." if main.moving else "Drag it to move it, or use the buttons." if main.bridge.x >= 0 else "Tap a river to put a bridge across it. Tap a bridge to change it.", "fill": "Draw over any water and they will fill it in."}[main.river])
	var road: bool = main.river in ["path", "unpath"]; if road: ks = ["path", "unpath"]
	if main.river != "plant": v.add_child(seg(["Lay", "Take up"] if road else ["Dig", "Bridge", "Fill in"], ks.find(main.river), func(i): main.ui("river", ks[i]), GREEN))
	if main.river == "bridge" and main.bridge.x >= 0:
		var going: bool = sim.digs.get(main.bridge, "") == "down"
		for q in ([[["Keep it", "keep", GREEN]]] if going else [[["Turn", "turn", BLUE], ["Move", "move", GOLD if main.moving else BLUE], ["Remove", "down", RED]], [["Wider", "wide", PAPER], ["Narrower", "thin", PAPER]]]):
			var g := box(false, 5); v.add_child(g)
			for k in q: var b := button(k[0], k[2], func(): main.ui("bridge", k[1]), "", 16, Vector2(6, 9)); grow(b); g.add_child(b); b.disabled = k[1] == "thin" and Span.width(Span.whole(sim, main.bridge), sim.turns.get(main.bridge, 0)) < 2
	var r := box(false, 8); v.add_child(r); live["n"] = text("", 16, INK, bold_font); grow(live.n); r.add_child(live.n); live["off"] = button("Clear", PAPER, func(): main.ui("river_off"), "", 16); r.add_child(live.off)
	_place_sheet()
func seg(names: Array, now: int, f: Callable, c: Color) -> HBoxContainer:
	var r := box(false, 5)
	for i in names.size():
		var b := button(names[i], c if i == now else PAPER, func(): f.call(i), "", 15, Vector2(4, 8)); grow(b); b.custom_minimum_size.y = 46; r.add_child(b)
	return r
func open_money() -> void:
	var v := _open(560, "money"); _head(v, "Money")
	v.add_child(text("A meal costs %d gold" % D.MEAL[sim.price], 16, SOFT)); v.add_child(seg(D.PRICES, sim.price, func(i): main.ui("price", i), GREEN))
	v.add_child(text("Tax each season: %d gold a head" % D.TAX[sim.tax], 16, SOFT)); v.add_child(seg(D.TAXES, sim.tax, func(i): main.ui("tax", i), GOLD))
	if sim.upkeep() > 0: v.add_child(text("Repairs and wages each season: %d gold" % sim.upkeep(), 16, SOFT))
	var r := box(false, 8); v.add_child(r); r.add_child(text("Mood", 16, INK, head_font)); live["moodbar"] = bar(PLUM, 60, 14); grow(live.moodbar); r.add_child(live.moodbar); live["moodword"] = text("", 15, SOFT, bold_font); r.add_child(live.moodword)
	live["sums"] = text("", 15, SOFT); v.add_child(live.sums)
	_place_sheet()
func open_map() -> void:
	var wide := phone and not tall; var s := minf(minf(W - 44, H - (260 if not wide else 110)), 600.0)
	var v := _open(s + 24 + (150 if wide else 0), "map"); _head(v, "Map"); var m := Mini.new(); m.hud = self; m.custom_minimum_size = Vector2(s, s)
	var key: Container = box(true, 3) if wide else HFlowContainer.new(); if not wide: key.add_theme_constant_override("h_separation", 14); key.add_theme_constant_override("v_separation", 2)
	for q in [["Villagers", Mini.MAN], ["Army", Mini.ARMY], ["Cows", Mini.COW], ["Pets", Mini.PET], ["Beasts", Mini.BEAST], ["Finds", Mini.FIND]]:
		var r := box(false, 5); var d := Dot.new(); d.c = q[1]; d.custom_minimum_size = Vector2(12, 12); d.size_flags_vertical = Control.SIZE_SHRINK_CENTER; r.add_child(d); r.add_child(text(q[0], 14, SOFT, bold_font)); key.add_child(r)
	if wide: var h := box(false, 12); h.add_child(m); h.add_child(key); v.add_child(h)
	else: m.size_flags_horizontal = Control.SIZE_SHRINK_CENTER; v.add_child(m); v.add_child(key)
	_place_sheet()

func _need(v: Control, k: String, icon: String, c: Color) -> void:
	var r := box(false, 4); grow(r); r.add_child(pic(icon, 24)); live[k] = bar(c, 40, 12); grow(live[k]); r.add_child(live[k]); v.add_child(r)

func open_who(ids: Array) -> void:
	var us := ids.map(func(i): return sim.unit(i)).filter(func(u): return u != null)
	if us.is_empty(): close(); return
	if us.size() > 1:
		var v := _open(520, "who"); var n := {}
		for u in us: var j: String = u.job if u.job != "" else "villager"; n[j] = n.get(j, 0) + 1
		var words := []; for j in n: words.append("%d %s%s" % [n[j], j, "s" if n[j] > 1 else ""])
		_head(v, ", ".join(words).capitalize() if words.size() == 1 else ", ".join(words), "%s where they should go, or what they should do." % ("Tap" if main.touch else "Click"))
		_spells(v, us); _tell(v, us); _place_sheet(); return
	var u: U = us[0]
	var v := _open(540, "who"); var h := box(false, 10); v.add_child(h)
	var fr := PanelContainer.new(); fr.add_theme_stylebox_override("panel", round_(Color(0.27, 0.25, 0.21), 16, 2, Vector2(2, 2))); fr.size_flags_vertical = Control.SIZE_SHRINK_BEGIN; h.add_child(fr); Icons.portrait(u); var pt := pic(Icons.me.face.get_texture(), 84); fr.add_child(pt)
	var c := box(true, 1); grow(c); h.add_child(c)
	if u.kind == "folk":
		c.add_child(text(u.name, 23, INK, head_font)); live["about"] = text("", 15, SOFT); c.add_child(live.about); live["doing"] = text("", 16, INK, bold_font); c.add_child(live.doing); h.add_child(_x())
		if u.age >= 7 and phone:      # no room for the whole story: press it to be told
			var tn := box(false, 12); c.add_child(tn)
			for k in Bent.of(u).split(","):
				var tb := Button.new(); tb.flat = true; tb.focus_mode = Control.FOCUS_NONE; tb.text = Bent.ALL[k][0]; tb.add_theme_font_override("font", bold_font); tb.add_theme_font_size_override("font_size", 15)
				for st in ["normal", "hover", "pressed"]: tb.add_theme_stylebox_override(st, StyleBoxEmpty.new())
				for fc in ["font_color", "font_hover_color", "font_pressed_color"]: tb.add_theme_color_override(fc, Color(0.95, 0.80, 0.42))
				tb.pressed.connect(func(): if live.has("tip"): live.tip.text = Bent.ALL[k][1]; _place_sheet()); tn.add_child(tb)
		elif u.age >= 7:
			for k in Bent.of(u).split(","):
				var br := box(false, 8); v.add_child(br); var bn := text(Bent.ALL[k][0], 15, Color(0.95, 0.80, 0.42), bold_font); bn.size_flags_vertical = Control.SIZE_SHRINK_BEGIN; br.add_child(bn); br.add_child(grow(fold(text(Bent.ALL[k][1], 14, SOFT))))
		var g := box(false, 10); v.add_child(g); _need(g, "food", "iegg", GOLD); _need(g, "water", "idrop", BLUE); _need(g, "hp", "iheart", RED)
		if u.job in ["wizard", "priest"]: _need(g, "mana", "istar", PLUM)
		_spells(v, us)
		_tell(v, us)
		live["tip"] = fold(text(("Tap" if main.touch else "Click") + " a place, a cow, a beast or a building to give an order." if u.grown() else "Too small to work. Wait until 14.", 14, SOFT)); v.add_child(live.tip)
	else:
		c.add_child(text(u.name if u.name != "" else D.UNIT[u.kind].name, 23, INK, head_font)); live["about"] = fold(text("", 15, SOFT)); c.add_child(live.about); h.add_child(_x())
		if Maureen.is_her(sim, u) and u.home < 0: _maureen(v)
		if u.kind == "witch" and Hag.waiting(sim) and sim.hag.get("id", -1) == u.id: _hag(v, u)
		if u.kind in D.PETS: v.add_child(fold(text("Choose somebody, then %s %s. It cheers them up." % ["tap" if main.touch else "click", u.name], 14, SOFT)))
	_place_sheet()

## Orders that need no aiming
func _tell(v: Control, us: Array) -> void:
	if not us.any(func(u): return u.grown()): return
	var r := HFlowContainer.new(); r.add_theme_constant_override("h_separation", 7); r.add_theme_constant_override("v_separation", 6); v.add_child(r)
	var all: Array = [["One more", "more", null, "ifolk", GOLD]]
	if us.all(func(u): return u.job != ""): all += [["War", "tab", "army", "isword", RED], ["Come home", "home", null, "", PAPER]]
	else: all += [["Chop", "do", "wood", "iaxe", GREEN], ["Dig", "do", "stone", "ipick", GREEN], ["Rest", "do", "rest", "iheart", PAPER]]
	var u: U = us[0]; var can: Array = D.TRAIN.keys().filter(func(k): return u.job != D.TRAIN[k][0] and sim.of(k).size() > 0)
	if us.size() == 1 and u.job == "" and can.size(): r.add_child(button("Train", BLUE, func():
		for c in r.get_children(): c.queue_free()
		for k in can: r.add_child(button("%s  %d" % [D.TRAIN[k][0].capitalize(), D.TRAIN[k][1]], GREEN, func(): main.ui("train_who", [sim.of(k)[0].id, u.id]); open_who([u.id]), "icoin", 16, Vector2(10, 8)))
		r.add_child(button("Back", PAPER, func(): open_who([u.id]), "", 16, Vector2(10, 8))); _place_sheet(), "", 16, Vector2(10, 8)))
	for q in all: r.add_child(button(q[0], q[4], func(): main.ui(q[1], q[2]), q[3] if not phone else "", 16, Vector2(10, 8)))      # one row on a phone

## What the hedge witch wants to do, and what it will cost
func _hag(v: Control, u: U) -> void:
	var q: Array = Hag.DEALS[sim.hag.ask]; v.add_child(text(q[0], 21, INK, head_font))
	for w in [["For", q[1], Color(0.66, 0.80, 0.45)], ["Against", q[2], ALARM]]:
		var r := box(false, 8); v.add_child(r); var l := text(w[0], 15, w[2], bold_font); l.custom_minimum_size.x = 62; l.size_flags_vertical = Control.SIZE_SHRINK_BEGIN; r.add_child(l); r.add_child(grow(fold(text(w[1], 15, INK))))
	var b := box(false, 8); v.add_child(b); b.add_child(grow(button("No, thank you", PAPER, func(): main.ui("hag", false), "", 17))); b.add_child(grow(button("Go on, then", GREEN, func(): main.ui("hag", true), "", 18)))

## Two ways to shift her, and what each will cost
func _maureen(v: Control) -> void:
	v.add_child(fold(text("Ropes do not work on Maureen. Eggs do, but she wants one every few steps. So does %s, but not gently." % Maureen.dog(sim).name if sim.star.tries > 0 else "She used to be the King's. Click a villager and send them over, and see what she thinks." if not main.touch else "She used to be the King's. Tap a villager and send them over, and see what she thinks.", 15, INK)))
	if sim.star.tries == 0: return
	if sim.of("pasture", false).is_empty() and "pasture" in sim.m().build: v.add_child(fold(text("Either way, she needs a fence to be put behind.", 15, SOFT))); v.add_child(button("Build a pasture", GREEN, func(): main.ui("place", "pasture"), "ihammer", 19)); return
	for q in [["eggs", "Lay a trail of eggs", GREEN, "iegg"], ["dog", "Send %s" % Maureen.dog(sim).name, GOLD, "ifolk"]]:
		var r := box(false, 10); v.add_child(r); var b := button(q[1], q[2], func(): main.ui("try", q[0]), q[3] if q[0] == "eggs" else "", 17, Vector2(12, 9)); b.custom_minimum_size.x = 190; r.add_child(b); live[q[0]] = b
		var l := fold(text("", 14, SOFT)); grow(l); l.size_flags_vertical = Control.SIZE_SHRINK_CENTER; r.add_child(l); live[q[0] + "_say"] = l
func _maureen_live() -> void:
	if not live.has("eggs"): return
	var n := Maureen.price(sim); var have := sim.meals(); var e: String = Maureen.cannot(sim, "eggs"); var k: String = Maureen.cannot(sim, "dog")
	live.eggs.disabled = e != ""; live.dog.disabled = k != ""
	live.eggs_say.text = e if e != "" else "From here, about %d meals. You have %d%s. She will love you for it." % [n, have, "" if have >= n else ", so wait until she is nearer"]
	live.dog_say.text = k if k != "" else ("Free and quick. She goes %sand sulks after: no milk for a while." % ("straight through the hen house, " if sim.of("coop").size() else ""))
func maureen_letter() -> void:
	var v := _modal(540, [button("Send her back  +90", GOLD, func(): main.ui("answer", "give"), "icoin", 18), button("Keep Maureen", GREEN, func(): main.ui("answer", "keep"), "", 20)])
	var h := box(false, 12); v.add_child(h); var c := box(true, -2); grow(c); h.add_child(c); c.add_child(text("By royal messenger", 15, SOFT, bold_font)); c.add_child(text("About my cow", 28, INK, head_font)); h.add_child(pic("king", 76))
	v.add_child(fold(text(Maureen.letter(sim), 17, INK)))
	for q in [["Keep her", "One of your four cows%s. She will follow you to every village after this." % (", with twice the milk" if sim.star.how == "eggs" else ""), Color(0.66, 0.80, 0.45)], ["Send her back", "90 gold now, and 60 at the start of every village after this. You will need another cow.", Color(0.90, 0.76, 0.45)]]:
		var r := box(false, 8); v.add_child(r); var l := text(q[0], 15, q[2], bold_font); l.custom_minimum_size.x = 112; l.size_flags_vertical = Control.SIZE_SHRINK_BEGIN; r.add_child(l); r.add_child(grow(fold(text(q[1], 15, INK))))
## Why there are not more people yet
func open_grow() -> void:
	var v := _open(520, "grow"); _head(v, "Who is having a baby?", "Babies come at dawn, to couples with a hut, food and a good mood.")
	live["dawn"] = text("", 16, INK, bold_font); v.add_child(live.dawn); var all := sim.growth(); var hut := false
	for q in all.slice(0, 5): v.add_child(fold(text("%s %s." % [q[0], q[1]], 16, Color(0.66, 0.80, 0.45) if q[2] else INK))); hut = hut or "hut" in q[1] and not "children" in q[1]
	if all.is_empty(): v.add_child(fold(text("There is nobody to pair up. That is a problem.", 16, INK)))
	if hut and "hut" in sim.m().build: v.add_child(button("Build a hut", GREEN, func(): main.ui("place", "hut"), "ihammer", 18, Vector2(12, 8)))
	_place_sheet()

## Who eats what, and what to do about it
func open_larder() -> void:
	var v := _open(520, "larder"); var need := sim.need(); var have := sim.meals(); var made: int = sim.larder[0] if sim.larder.size() else -1
	_head(v, "Food", "%d people eat about %d meals a day" % [sim.folk().size(), need]); live["larder"] = [need, have, made]
	var days := float(have) / maxf(need, 1); var bad := made >= 0 and made < need
	v.add_child(fold(text("%d in store, enough for %s." % [have, "less than a day" if days < 1 else ("about a day" if days < 1.6 else "%d days" % roundi(days))], 17, ALARM if days < 0.5 else INK, bold_font)))
	if made >= 0: v.add_child(fold(text("%d made yesterday, %d eaten." % [made, sim.larder[1]], 17, INK)))
	var each := Larder.each(sim); var lack: int = need - made if made >= 0 else 0
	if bad and days < 4.0: v.add_child(fold(text("You need about %d more a day. Any one of these will help:" % lack, 17, ALARM, bold_font)))
	else: v.add_child(fold(text("Plenty for now. To feed more:", 17, INK)))
	for k in each:
		if not (k in sim.m().build or k in D.EXTRA or sim.free): continue
		if k == "fishing" and not sim.near_water(): continue
		var n := maxi(1, ceili(lack / float(each[k]))) if bad else 1; var r := box(false, 8); v.add_child(r); var c := box(true, -3); grow(c); r.add_child(c); var nm: String = Long.title(k, sim.era)
		c.add_child(text(nm if n == 1 else "%d x %s" % [n, nm], 18, INK, head_font)); c.add_child(fold(text("About %d meals a day each%s" % [each[k], {"pasture": ", with five cows", "field": ", with a %s" % Long.title("bakery", sim.era).to_lower(), "fishing": ", by the water"}.get(k, "")], 14, SOFT)))
		r.add_child(button("Build", GREEN, func(): main.ui("place", k), "ihammer", 17, Vector2(12, 8)))
	var away := sim.folk().filter(func(u): return u.food < 20).size()
	if have > need / 2 and away > sim.folk().size() / 8: v.add_child(fold(text("%d people are hungry with food in store. It is too far for them to walk. Put the next one near their huts." % away, 15, SOFT)))
	_place_sheet()

func open_army() -> void:
	var a := sim.army(); var v := _open(520, "army"); var n := {}
	for u in a: n[u.job] = n.get(u.job, 0) + 1
	var words := []; for j in n: words.append("%d %s%s" % [n[j], j, "s" if n[j] > 1 else ""])
	_head(v, "Army", ", ".join(words) if words.size() else "Nobody who can fight yet.")
	if a.size():
		var th := sim.threats()
		for q in th.slice(0, 3 if phone else 4):
			var b: U = q[0]; var r := box(false, 8); v.add_child(r)
			var c := box(true, -3); grow(c); r.add_child(c); var nm: String = D.UNIT[b.kind].name
			c.add_child(text(nm if q[1] == 1 else "%d %s" % [q[1], {"wolf": "Wolves"}.get(b.kind, nm + "s")], 18, INK, head_font)); c.add_child(text("On the doorstep" if q[2] < 9 else ("Close by" if q[2] < 18 else "A good walk away"), 14, SOFT))
			r.add_child(button("Attack", RED, func(): main.ui("war", b.id), "isword", 18, Vector2(14, 9)))
		if th.is_empty(): v.add_child(fold(text("Nothing to fight that anybody knows of. Send them to look.", 16, INK)))
	var f := HFlowContainer.new(); f.add_theme_constant_override("h_separation", 7); f.add_theme_constant_override("v_separation", 6); v.add_child(f); var all: Array = []
	if a.size(): all += [["Send them somewhere", "point", null, "", GOLD], ["Explore", "scout", null, "ieye", BLUE], ["Come home", "home", null, "", PAPER]]
	for q in all: f.add_child(button(q[0], q[4], func(): main.ui(q[1], q[2]), q[3], 16, Vector2(12, 8)))
	_school(v); _place_sheet()
## Soldiers, priests and wizards: how many, who is learning, and a button each. Or where they would come from
func _school(v: Control) -> void:
	live["school"] = []
	for k in ["tower", "church", "wizard"]:
		var at: Array = sim.of(k); if at.is_empty() and not can_build(k): continue
		var job: String = D.TRAIN[k][0]; var r := box(false, 8); r.name = "Train_" + job; v.add_child(r); r.add_child(pic(Long.model(k, sim.era), 38 if phone else 46))
		var c := box(true, -3); c.alignment = BoxContainer.ALIGNMENT_CENTER; grow(c); r.add_child(c); c.add_child(text({"soldier": "Soldiers", "priest": "Priests", "wizard": "Wizards"}[job], 17, INK, head_font)); var l := text("", 14, SOFT); c.add_child(l)
		var b := button("Train  %d" % D.TRAIN[k][1], GREEN, func(): main.ui("train", at[0].id), "icoin", 17, Vector2(12, 8)) if at.size() else button("Build a %s" % Long.title(k, sim.era).to_lower(), PAPER, func(): main.ui("place", k), "ihammer", 15, Vector2(10, 8))
		b.size_flags_vertical = Control.SIZE_SHRINK_CENTER; r.add_child(b); live.school.append([l, b, job, at.size() > 0, {"soldier": "Swords, shields, opinions", "priest": "They heal and bless", "wizard": "Fire, and seeing far off"}[job], D.TRAIN[k][1]])

func _spells(v: Control, us: Array) -> void:
	var r := HFlowContainer.new(); r.add_theme_constant_override("h_separation", 7); r.add_theme_constant_override("v_separation", 6); live["spells"] = []
	for job in ["wizard", "priest"]:
		if us.any(func(u): return u.job == job):
			for k in D.SPELL:
				if D.SPELL[k].by != job: continue
				var b := button(D.SPELL[k].name, PLUM, func(): main.ui("spell", k), {"fire": "iflame", "see": "ieye", "heal": "iheart", "smite": "istar", "bless": "istar", "cow": "istar"}[k], 16, Vector2(10, 8)); r.add_child(b); live.spells.append([b, D.SPELL[k].mana, job])
	if r.get_child_count(): v.add_child(r)

func open_aim(k: String) -> void:
	var v := _open(460, "aim"); _head(v, D.SPELL[k].name, D.SPELL[k].say + (" Tap where." if main.touch else " Click where.")); _place_sheet()

func open_site(s: Site) -> void:
	var d: Dictionary = D.B[s.type]
	var v := _open(540, "site"); var h := box(false, 10); v.add_child(h); h.add_child(pic(Home.model(s), 74)); var c := box(true, 0); grow(c); h.add_child(c)
	c.add_child(text(Long.title(s.type, s.style), 22, INK, head_font)); live["about"] = fold(text("", 15, SOFT)); live.about.custom_minimum_size.y = 42; c.add_child(live.about); h.add_child(_x())
	var r := box(false, 8); v.add_child(r)
	if D.TRAIN.has(s.type) and s.done: live["train"] = button("Train a %s  %d" % D.TRAIN[s.type], GREEN, func(): main.ui("train", s.id), "icoin", 18, Vector2(12, 9)); grow(live.train); r.add_child(live.train)
	if s.type == "field": live["sow"] = button("Sow the wheat", GREEN, func(): main.ui("sow", s.id)); grow(live.sow); r.add_child(live.sow)
	if s.type in D.PRETTY and s.done: live["sort"] = button("Plant something else" if s.type == "flowers" else "Change the flowers", GREEN, func(): main.ui("sort", s.id)); grow(live.sort); r.add_child(live.sort)
	if s.type == "hut" and s.done and sim.long and s.size < 2 and Home.pair(sim, s).size() and not sim.can_upgrade(s): live["chip"] = button("Chip in  %d" % Home.chip(s), GREEN, func(): main.ui("chip", s.id), "icoin", 18, Vector2(12, 9)); grow(live.chip); r.add_child(live.chip)
	if s.type == "folly" and s.done and not Folly.full(s): live["storey"] = button("Next storey  %d" % Folly.cost(s), GREEN, func(): main.ui("storey", s.id), "icoin", 18, Vector2(12, 9)); grow(live.storey); r.add_child(live.storey)
	if s.type == "folly" and s.done and Folly.full(s) and not s.sow:
		for k in Folly.TOPS: if k != s.top: r.add_child(grow(button(Folly.TOPS[k], GREEN, func(): main.ui("crown", [s.id, k]), "", 17, Vector2(8, 9))))
	if sim.can_upgrade(s): live["up"] = button("Upgrade now  %d" % sim.upgrade_price(s), GREEN, func(): main.ui("upgrade", s.id), "icoin", 18, Vector2(12, 9)); grow(live.up); r.add_child(live.up)
	if s.done and s.fell == 0 and not s.type in Site.FIXED: r.add_child(button("Turn", BLUE, func(): main.ui("turn", s.id), "", 17, Vector2(12, 9)))
	if s.fire > 0 and not sim.doom.get("bell", false): r.add_child(button("Fire brigade  %d" % Doom.FEE if Doom.brigade(sim) else "Ring the bell", RED, func(): main.ui("bell"), "iflame", 17, Vector2(12, 9)))
	if not s.done: r.add_child(button("Call it off  %d" % Long.price(s.type, s.style), PAPER, func(): main.ui("sell", s.id), "icoin", 17, Vector2(12, 9)))
	elif s.fell == 0: r.add_child(button("Pull down  %d" % Wreck.pay(s), RED, func(): main.ui("fell", s.id), "icoin", 17, Vector2(12, 9)))
	elif s.fuse <= 0: r.add_child(button("Leave it up", GREEN, func(): main.ui("spare", s.id), "", 17, Vector2(12, 9)))
	_place_sheet()

func _live() -> void:
	if sim is Mirror: Havoc.live(self)
	match tab:
		"place":
			for q in live.get("bill", []): var have: int = sim.get(q[3]); q[0].add_theme_color_override("font_color", INK if have >= q[2] else ALARM); q[1].text = "of %d  " % have
		"build": 
			for c in live.cards:
				for q in c[0]: q[0].add_theme_color_override("font_color", INK if sim.get(q[1]) >= q[2] else ALARM)
				c[2].modulate.a = 1.0 if c[1] == "" or sim.short(c[1]) == "" else 0.6
			if live.sums != live.kinds.reduce(func(n, k): return n + sim.of(k, false).size() * 1000 + sim.of(k).size(), 0): open_build()      # one has just gone up
		"grow": live.dawn.text = "Dawn in %d seconds." % ceili(sim.to_dawn() / maxf(main.PACE[main.speed], 0.35))
		"river" when main.river == "plant":
			var todo: int = River.todo(sim, "plant"); live.off.visible = todo > 0; live.n.text = "%d to plant." % todo if todo else "%d growing." % sim.saps.size() if sim.saps.size() else "The seeds are free. There is a squirrel who owes them."
		"river" when main.river in ["path", "unpath"]:
			var todo: int = River.todo(sim, "path"); live.off.visible = todo > 0
			live.n.text = "%d to do." % todo if todo else ("%d laid so far." % sim.laid.size() if sim.laid.size() else "It costs nothing but their knees.")
		"river":
			var todo: int = River.todo(sim, "river"); live.off.visible = todo > 0; var idle: bool = sim.digs.values().has("bridge") and sim.wood < River.PLANK
			live.n.text = ("Not enough wood for the bridge." if idle else "%d to do." % todo) + ("  Brown is not joined to water." if sim.digs.values().has("dig") and sim.digs.keys().any(func(q): return sim.digs[q] == "dig" and not over.fed.has(q)) else "") if todo else "%d dry. Join it to water, or wait for rain." % sim.beds.size() if sim.beds.size() else "%d dug so far." % sim.dug.size() if sim.dug.size() else "4 wood for every square of it." if main.river == "bridge" else "Two fingers move the view." if main.touch else "There are no bridges unless you put them in."
		"gather": live.n.text = "%d marked. Tap one again to leave it be." % sim.marks.size() if sim.marks.size() else "Tap trees and rocks to mark them."
		"army":
			for q in live.get("school", []):
				var n := sim.folk().filter(func(u): return u.job == q[2]).size(); var on := sim.folk().filter(func(u): return u.task.get("k", "") == "train" and D.TRAIN[sim.site(u.task.b).type][0] == q[2] if sim.site(u.task.get("b", -1)) else false).size()
				q[0].text = (str(n) if n else "None yet") + (", %d learning" % on if on else "") if n or on else q[4]
				if q[3]: q[1].disabled = sim.gold < q[5]
		"money":
			var f := sim.folk(); var mm: float = f.reduce(func(a, u): return a + u.mood, 0.0) / maxf(1, f.size())
			live.moodbar.value = mm; live.moodword.text = "Mutinous" if mm < 20 else ("Grumbling" if mm < 45 else ("Fair" if mm < 65 else ("Cheerful" if mm < 82 else "Suspiciously happy")))
			live.sums.text = "Earned %d   Born %d   Buried %d" % [sim.earned, sim.born, sim.died]
		"who":
			for q in live.get("spells", []): q[0].disabled = not main.picked_units().any(func(u): return u.job == q[2] and u.mana >= q[1])
			if main.picked.size() != 1: return
			var u: U = sim.unit(main.picked[0])
			if u == null: return
			if u.kind == "folk":
				var mate: U = sim.unit(u.mate)
				live.about.text = "%s, %d%s" % ["Girl" if u.girl and not u.grown() else ("Boy" if not u.grown() else (u.job.capitalize() if u.job != "" else ("Woman" if u.girl else "Man"))), int(u.age), (", with " + mate.name) if mate else ("" if not u.grown() else (", engaged to " + sim.unit(u.vow).name if sim.unit(u.vow) else ", single"))] + (". Has " + Ward.NAME[u.ill] if u.ill != "" else "")
				live.doing.text = u.doing; live.food.value = u.food; live.water.value = u.water; live.hp.value = 100.0 * u.hp / u.top()
				if live.has("mana"): live.mana.value = u.mana
			elif Maureen.is_her(sim, u) and u.home < 0: live.about.text = u.doing + "."; _maureen_live()
			elif u.kind == "cow": live.about.text = "Sulking. No milk until she has got over the dog." if Maureen.is_her(sim, u) and sim.star.sulk > 0 else "Loose. Send somebody to lead her to a pasture." if u.home < 0 else ("Still a calf." if u.calf > 0 else ("Ready to milk." if u.ready >= 1 else "Making milk. Do not rush her."))
			elif u.kind == "pig": live.about.text = "Pig. " + ("Still a piglet." if u.calf > 0 else ("As fat as it gets." if u.ready >= 1 else "Eating. Always eating."))
			elif u.kind == "sheep": live.about.text = "Sheep. " + ("Still a lamb." if u.calf > 0 else ("Needs a haircut." if u.ready >= 1 else ("Growing its coat back." if u.ready > 0.45 else "Freshly clipped, and furious.")))
			elif u.kind == "undertaker": live.about.text = "Undertaker. %s" % (u.doing if not u.task.is_empty() else D.UNDER[u.look][1])
			elif D.CREW.has(u.kind): live.about.text = "%s. %s" % [u.doing if u.doing != "" else D.UNIT[u.kind].name, D.CREW[u.kind][1][u.look][1]]
			elif u.kind in D.PETS:
				var o := sim.unit(u.lure)
				live.about.text = {"dog": D.BREED[u.look % D.BREED.size()] + ("" if u.calf <= 0 else " puppy"), "cat": "Cat" if u.calf <= 0 else "Kitten", "horse": "Horse" if u.calf <= 0 else "Foal"}[u.kind] + ". " + ({"dog": "%s goes where %s goes, and bites wolves." % ["She" if u.girl else "He", o.name if o else "the food"], "cat": "%s does as %s likes." % (["She", "she"] if u.girl else ["He", "he"]), "horse": "%s eats grass and thinks about running." % ("She" if u.girl else "He")}[u.kind])
			else: live.about.text = "%d of %d health" % [ceili(u.hp), int(u.top())]
		"site":
			var s: Site = main.site_open()
			if s == null: return
			var a := ""
			if not s.begun: a = "Moving everybody on first." if s.shoo > 0.0 else "Pegged out. Somebody is on the way to build it." if sim.folk().any(func(u): return u.task.get("k", "") == "build" and u.task.get("b", -1) == s.id) else "Pegged out. It will start when somebody is free to come."
			elif not s.done: a = "Being built. %d%% done." % int(100 * s.work / D.B[s.type].work)
			else:
				match s.type:
					"coop": a = "%d eggs ready, %d still in the straw." % [s.stock, int(s.raw)] if s.stock + int(s.raw) > 0 else "First egg in about %d seconds." % maxi(1, ceili((1.0 - s.raw) / 0.105 / maxf(main.PACE[main.speed], 0.1)))
					"bakery": a = "%d loaves ready, %d wheat%s to bake." % [s.stock, int(s.raw), " and %d flour" % s.wheat if s.wheat else ""]
					"pasture": a = "%d of 5 cows, %d pails of milk." % [sim.herd(s).size(), s.stock]
					"hut": var ns := sim.folk().filter(func(u): return u.home == s.id).map(func(u): return u.name); a = ("Home to " + ", ".join(ns) + "." + Home.about(sim, s)) if ns.size() else "Empty. A couple will move in."
					"field": a = _field_word(s)
					"folly": a = Folly.about(s)
					"sty", "fold", "stable", "kennel": a = Farm.about(sim, s)
					"inn": a = Inn.about(sim, s)
					"mill", "granary", "smoke": a = Stores.about(sim, s)
					"jail": a = Law.about(sim, s)
					"green": a = Fair.about(sim)
					"playground": a = Playground.about(sim, s)
					"fishing": a = "%d fish ready to eat." % s.stock
					"hospital":
						var q := Ward.queue(sim, s.id); var doc := Ward.doctor(sim, s.id); var bed: Array = q.filter(func(v): return v.inside == s.id).map(func(v): return v.name)
						a = "%s is in. " % doc.name if doc else ""; a += "Nobody is ill. Give it time." if q.is_empty() and Ward.ill(sim).is_empty() else ("%d ill in the village. " % Ward.ill(sim).size() + ("%s in bed. " % " and ".join(bed) if bed.size() else "") + ("%d waiting." % (q.size() - bed.size()) if q.size() > bed.size() else ""))
					"gym", "beauty", "barber", "pub": var here := sim.folk().filter(func(v): return v.task.get("k", "") == "outing" and v.task.b == s.id).map(func(v): return v.name); a = ("%s in there now." % " and ".join(here)) if here.size() else "Nobody in just now."; a += (" Last heard: " + sim.word) if s.type == "barber" and sim.word != "" else ""
					"cemetery":
						var lie: Array = sim.graves.filter(func(g): return g.get("s", -1) == s.id); lie.reverse()
						a = "Nobody yet. Give it time." if lie.is_empty() else "Here %s %s%s." % ["lies" if lie.size() == 1 else "lie", ", ".join(lie.slice(0, 5).map(func(g): return "%s, %d" % [g.name, g.age] if g.has("age") else g.name)), " and %d more" % (lie.size() - 5) if lie.size() > 5 else ""]
						if lie.size() >= D.PLOTS: a += " It is full, so the oldest stone makes way for the next."
					"flowers", "garden": a = (Flora.NAMES[s.sort] + ". " + Flora.SAYS[s.sort]) if s.type == "flowers" else "%s, %s and two more." % [Flora.NAMES[s.sort], Flora.NAMES[(s.sort + 1) % 7].to_lower()]; a += " Back in spring." if sim.season() == 3 else (" Just planted." if s.raw < 0.5 else " In flower." if sim.season() < 2 else "")
					_: a = Long.words(s.type, s.style)
				if s.hp < D.B[s.type].hp * 0.95 and not s.type in ["field", "folly"]: a += " Damaged."
			if s.fell: a = "Somebody has lit something. Stand back!" if s.fuse > 0 else ("Coming down. %d%% of it so far." % int(s.down * 100) if s.fell == 1 else "Coming down. Somebody has gone to fetch a barrel.")
			live.about.text = a
			if live.has("chip"): live.chip.disabled = sim.gold < Home.chip(s) or Home.chip(s) <= 0; live.chip.visible = s.size < 2
			if live.has("storey"): live.storey.disabled = Folly.short(sim, s) != ""
			if live.has("up"): live.up.disabled = sim.gold < sim.upgrade_price(s)
			if live.has("train"): live.train.disabled = sim.gold < D.TRAIN[s.type][1]
			if live.has("sow"): live.sow.disabled = not sim.needs_sowing(s)
		"place": pass

func _field_word(s: Site) -> String:
	if s.crop.any(func(c): return c >= 1.0): return "Ripe. They will bring it in."
	if s.crop.any(func(c): return c >= 0.0): return "Growing. %d%% there." % int(100 * s.crop.max())
	if s.sow and sim.season() < 2: return "Told to sow. On their way."
	if s.wheat > 0: return "%d wheat waiting for the %s." % [s.wheat, "mill" if sim.of("mill").any(func(b): return Stores.turns(sim, b)) else "bakery"]
	return "Bare earth. Sow it now." if sim.season() < 2 else "Too late in the year. Sow in spring."

# ------------------------------------------------------------------ news, goals, hints

func say(tx: String, kind := "", at := Vector2(-1, -1)) -> void:
	if news == null or not is_instance_valid(news): return
	if phone and news.get_child_count():      # one at a time, trouble first
		if queue.any(func(q): return q[0] == tx) or news.get_child(0).text == tx: return
		if kind == "bad": queue.push_front([tx, kind, at])
		else: queue.append([tx, kind, at])
		if queue.size() > 3:
			var k := 0
			while k < queue.size() - 1 and queue[k][1] == "bad": k += 1
			queue.remove_at(k)
		news.get_child(0).set_meta("t", minf(news.get_child(0).get_meta("t"), 2.5)); return
	var b := Button.new(); b.focus_mode = Control.FOCUS_NONE
	var st := round_({"bad": Color(0.36, 0.10, 0.07, 0.94), "good": Color(0.19, 0.24, 0.11, 0.94), "coin": Color(0.36, 0.25, 0.08, 0.94)}.get(kind, Color(0.10, 0.08, 0.065, 0.90)), 12, 2, Vector2(10, 5))
	for q in ["normal", "hover", "pressed"]: b.add_theme_stylebox_override(q, st)
	b.text = tx; b.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART; b.alignment = HORIZONTAL_ALIGNMENT_LEFT; b.add_theme_font_override("font", body_font); b.add_theme_font_size_override("font_size", 14 if phone else 15); b.add_theme_color_override("font_color", Color.WHITE); b.add_theme_color_override("font_hover_color", Color.WHITE); b.add_theme_color_override("font_pressed_color", Color.WHITE)
	b.custom_minimum_size.x = news_w if phone else minf(W - 20, 400.0); b.set_meta("t", 3.0 + tx.length() * 0.05)
	if at.x >= 0: b.pressed.connect(func(): main.go(at))
	news.add_child(b); _place_sheet()
	while news.get_child_count() > (1 if phone else 2): var o := news.get_child(0); news.remove_child(o); o.queue_free()

## The endless village: what year it is, and the jobs, which open when pressed
func _jobs() -> void:
	var s := "%d %s %d" % [0, sim.rank, sim.jobs_done]
	for j in sim.jobs: s += "%d:%d:%d " % [j.id, Long.count(sim, j), sim.day()]
	s += str(Dream.ready_(sim), sim.dream.get("k", ""), Dream.goals(sim))
	if s == sig: return
	sig = s
	for c in goals.get_children(): goals.remove_child(c); c.queue_free()
	var late := sim.jobs.any(func(j): return j.by > 0 and j.by - sim.day() <= 2); var pick := Dream.ready_(sim)
	goals.add_child(_folded("Jobs" + ("  %d" % (sim.jobs.size() + int(pick or sim.dream.size() > 0)) if sim.jobs.size() or pick or sim.dream.size() else ""), RED if late else GOLD if pick else CREAM, func(): main.ui("jobs")))
	_place_sheet()

## The one small button that everything there is to do lives behind
func _folded(tx: String, c: Color, f: Callable) -> Button:
	var b := button(tx, c, f, "ijobs", 16, Vector2(9, 5)); b.name = "Todo"; b.custom_minimum_size.y = 40; b.size_flags_horizontal = Control.SIZE_SHRINK_END if tall else Control.SIZE_SHRINK_BEGIN; return b
func jobs(all := false) -> void:
	var v := _modal(540, [button("Back to it", GREEN, func(): main.ui("resume"), "", 21)])
	v.add_child(text("Jobs", 28, INK, head_font)); v.add_child(fold(text("%s. A %s of %d people. %d jobs done." % [Almanac.when(sim.time), sim.rank, sim.folk().size(), sim.jobs_done], 16, SOFT)))
	if all or sim.dream.size(): _ambition(v)
	elif Dream.ready_(sim): v.add_child(button("Choose an ambition", GOLD, func(): jobs(true), "istar", 18))
	for j in ([] if all else sim.jobs):
		var p := PanelContainer.new(); p.add_theme_stylebox_override("panel", round_(Color(0, 0, 0, 0.28), 12, 2, Vector2(12, 9))); v.add_child(p); var c := box(true, 3); p.add_child(c)
		c.add_child(fold(text(Long.label(j) + ("   %d / %d" % [Long.count(sim, j), j.n] if j.n > 1 else ""), 19, INK, head_font))); c.add_child(fold(text("\"%s\"" % j.say, 16, INK))); c.add_child(fold(text(j.who, 14, SOFT)))
		var r := box(false, 8); c.add_child(r); var g := text("Pays %d" % j.gold + ("   %d days left" % maxi(1, j.by - sim.day()) if j.by > 0 else ""), 16, Color(0.95, 0.80, 0.42), bold_font); r.add_child(grow(g))
		if j.has("at") and j.k != "item": r.add_child(button("Show me", BLUE, func(): main.ui("resume"); main.go(j.at), "", 15, Vector2(10, 5)))
		r.add_child(button("No thanks", PAPER, func(): main.ui("drop", j.id), "", 15, Vector2(10, 5)))
	if sim.jobs.is_empty() and not all: v.add_child(fold(text("Nobody wants anything. Enjoy it. It will not last.", 17, INK)))
	if sim.era < Long.AGES.size() - 1: v.add_child(fold(text("The next way of building turns up around %s." % Almanac.when(Long.age(sim.era + 1).from / D.AGE), 15, SOFT)))

func invent(n: int) -> void:
	for c in root.get_children(): if c is Invent: c.queue_free()
	var i := Invent.new(); i.hud = self; i.n = n; root.add_child(i)

func age(n: int) -> void:
	var v := _modal(520, [button("Marvellous", GREEN, func(): main.ui("resume"), "", 21)])
	var a := text(Almanac.when(sim.time), 16, SOFT, bold_font); var b := text(Long.age(n).name, 32, Color(0.90, 0.76, 0.45), head_font)
	for q in [a, b]: q.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER; v.add_child(q)
	var r := box(false, 2); r.alignment = BoxContainer.ALIGNMENT_CENTER; v.add_child(r)
	for k in ["hut", "church", "bakery"]: r.add_child(pic(Long.model(k, n), minf(130, W * 0.27)))
	v.add_child(fold(text(Long.age(n).say, 17, INK)))

func welcome() -> void:
	var v := _modal(540, [button("Begin", GREEN, func(): main.ui("begin_now"), "", 22)])
	var h := box(false, 12); v.add_child(h); var c := box(true, -2); grow(c); h.add_child(c); c.add_child(text("Endless", 15, SOFT, bold_font)); c.add_child(fold(text("Forever and a Day", 29, INK, head_font))); h.add_child(pic("king", 76))
	v.add_child(fold(text("To whoever is left,\n\nIt is the days of fur and clubs. Here are two tents and six people. Keep going.\n\nThere are no missions and there is no end. People will turn up wanting things. Do the jobs and they pay you. Turn them down and they sulk. The village grows for as long as you can feed it.\n\nThe years go by as well. Tents turn to pyramids, pyramids to mud, mud to brick, brick to steam, and one day somebody will invent the car and block the road with it.\n\nKing Osbert the Loud", 17, INK)))

func _goals() -> void:
	if sim is Mirror: Havoc.todo(self); return
	if sim.long: _jobs(); return
	var s := ""; var list: Array = sim.m().goal if not sim.free else []; var extra: Array = sim.m().bonus + sim.m().star if sim.quest.size() and not sim.free else []
	if sim.star.is_empty(): list = list.filter(func(g): return g[0] != "maureen")      # a village from before she came
	for g in list + extra: s += str(sim.goal_text(g))
	s += str(sim.days_left(), sim.owed, unfolded)
	if s == sig: return
	sig = s
	for c in goals.get_children(): goals.remove_child(c); c.queue_free()
	if list.size() or sim.days_left() >= 0:
		var met := list.filter(func(g): var q := sim.goal_text(g); return q[1] >= q[2]).size()
		goals.add_child(_folded(_near(list, met) + ("   %d days" % sim.days_left() if sim.days_left() >= 0 else ""), RED if sim.owed > 0 or sim.days_left() in [0, 1, 2] else CREAM, func(): unfolded = not unfolded; _goals()))
	if not unfolded: _place_sheet(); return
	var rows: Array = list + extra; var room := maxi(3, int((H - 165.0) / 29.0)); var hid := 0      # on a low screen they stop short of the buttons: what is still to do comes first
	if not tall and rows.size() > room:
		var done_ := func(g) -> bool: var q := sim.goal_text(g); return q[1] >= q[2]
		var first := rows.filter(func(g): return not done_.call(g)) + rows.filter(func(g): return done_.call(g)); hid = rows.size() - room + 1; var keep := first.slice(0, room - 1); rows = rows.filter(func(g): return g in keep)
	for g in rows:
		var q := sim.goal_text(g); var ok: bool = q[1] >= q[2]; var lim: bool = g[0] in Quest.LIMITS; if lim: q[0] += "" if ok else ": lost"
		var p := PanelContainer.new(); p.mouse_filter = Control.MOUSE_FILTER_IGNORE; p.size_flags_horizontal = Control.SIZE_SHRINK_END if tall else Control.SIZE_SHRINK_BEGIN; p.add_theme_stylebox_override("panel", round_(GREEN if ok else Color(0.10, 0.08, 0.065, 0.82), 11, 0, Vector2(10, 3)))
		if g[0] == "people": p.mouse_filter = Control.MOUSE_FILTER_STOP; p.gui_input.connect(func(e): if e is InputEventMouseButton and e.pressed and e.button_index == MOUSE_BUTTON_LEFT: main.audio.play("click"); main.ui("grow"))
		var tx: String = ("%s  %d / %d" % q) if q[2] > 1 else (q[0] + (": done" if ok and not lim else "")); var row := box(false, 5); row.mouse_filter = Control.MOUSE_FILTER_IGNORE; if g in extra and not g in list: row.add_child(pic("istar", 17))
		row.add_child(text(tx, 15, Color.WHITE, bold_font)); p.add_child(row); goals.add_child(p)
	for g in list + extra: if g[0] == "send" and sim.goal_text(g)[1] < g[2] and (sim.meals() - 2 if g[1] == "meals" else sim.get(g[1])) > 0: var b := button("Send the %s" % g[1], GOLD, func(): main.ui("send", g[1]), "", 15, Vector2(10, 4)); b.size_flags_horizontal = Control.SIZE_SHRINK_END if tall else Control.SIZE_SHRINK_BEGIN; goals.add_child(b)
	var more: Array = []
	if hid: more.append(["and %d more" % hid, false])
	elif sim.days_left() >= 0 and (tall or rows.size() < room): more.append(["Days left  %d" % sim.days_left(), sim.days_left() <= 2])
	if sim.owed > 0 and not sim.free: more.append(["One payment missed", true])
	for q in more:
		var p := PanelContainer.new(); p.mouse_filter = Control.MOUSE_FILTER_IGNORE; p.size_flags_horizontal = Control.SIZE_SHRINK_END if tall else Control.SIZE_SHRINK_BEGIN; p.add_theme_stylebox_override("panel", round_(RED if q[1] else Color(0.10, 0.08, 0.065, 0.82), 11, 0, Vector2(10, 3)))
		p.add_child(text(q[0], 15, Color.WHITE, bold_font)); goals.add_child(p)
	_place_sheet()

## The goals in a few words, for when they are folded away: how far along the ones with numbers are
func _near(list: Array, met: int) -> String:
	var left := list.map(func(g): return sim.goal_text(g)).filter(func(q): return q[1] < q[2] and q[2] > 1)
	if left.is_empty() or sim.days_left() >= 0: return "Goals  %d / %d" % [met, list.size()]
	return "   ".join(left.slice(0, 2).map(func(q): return "%s %d/%d" % [q[0].split(" ")[0], q[1], q[2]]))
## The one most useful thing to do next, in the early missions.
func _hint() -> void:
	var r := advice(sim, main.touch) if sheet and modal == null else ["", ""]
	if sim is Mirror and r[0] == "" and modal == null and not sheet.visible and sim.state.get("offers", []).any(func(o): return o.to == sim.slot): r = ["Somebody wants an answer", "offers"]
	if sheet and sheet.visible and not (r[1] == "first" and tab == "who"): r = ["", ""]
	hint_do = r[1]
	aim = main.first() if r[1] == "first" else null
	if aim: var f := aim; r[0] = ("Now tap %s" if f.kind == "cow" else "Tap %s") % f.name if main.touch else ("Now click %s" if f.kind == "cow" else "Click %s") % f.name
	if hint.text != r[0]: hint.text = r[0]
	hint.visible = r[0] != ""

static func advice(s: Sim, touch: bool) -> Array:
	if s.result != "": return ["", ""]
	if (s.long or s.quest.size()) and Doom.hot(s).size(): return ["Fire! " + ("Call the fire brigade  %d" % Doom.FEE if Doom.brigade(s) else "Ring the bell"), "bell"] if not s.doom.bell else ["See the fire", "fire"]
	if (s.long or s.quest.size()) and not Doom.busy(s) and s.doom.get("lost", []).size(): var bl := Doom.bill(s); return ["Rebuild what was lost  %d" % bl[0], "rebuild"]
	if s.long and s.larder.size() and s.meals() < s.need() * 0.5 and s.larder[0] < s.need(): return ["Not enough food. See what to build", "larder"]
	if s.wed.size() and not s.wed.has("kiss"): return ["See the wedding", "wedding"]
	if s.free: return ["", ""]
	for g in s.m().goal: if g[0] == "send" and s.quest.size(): var left: int = g[2] - s.quest.sent.get(g[1], 0); if left > 0 and g[1] in ["wood", "stone"] and s.get(g[1]) >= mini(left, 40) + 15: return ["Send the King some %s" % g[1], "send:" + g[1]]
	var bride := Maureen.cow(s) if s.m().get("maureen", false) and not s.long and s.star.size() else null      # Maureen comes first. She would say so herself
	if bride and s.star.answer == "" and Maureen.unmet(s, bride) and s.time < 90.0:
		return ["", ""] if s.folk().any(func(u): return u.task.get("k", "") == "herd" and u.task.u == bride.id) else ["Send somebody to Maureen", "first"]
	var tap := "Tap" if touch else "Click"
	var can := func(k: String) -> bool: return k in s.m().build and s.short(k) == "" and s.of(k, false).size() == s.of(k).size()
	for f in s.of("field"): if s.needs_sowing(f): return ["Sow the wheat field", "site:%d" % f.id]
	for b in s.units:
		if b.alive and b.kind in D.SMALL and s.seen(Vector2i(b.pos)) and b.pos.distance_to(s.start) < 15 and not s.folk().any(func(u): return u.task.get("k", "") == "fight" and u.task.u == b.id):
			return ["%s! Send them after it" % D.UNIT[b.kind].name, "chase:%d" % b.id]
	if s.marks.is_empty() and not s.folk().any(func(u): return u.task.get("k", "") == "chop"):
		if s.wood < 15: return ["Chop some trees for wood", "gather:wood"]
		if s.stone < 15 and s.m().build.any(func(k): return D.B[k].stone > 8 and s.of(k, false).is_empty()): return ["Break some rocks for stone", "gather:stone"]
	if bride and s.star.tries > 0 and s.star.answer == "" and s.of("pasture", false).is_empty() and can.call("pasture"): return ["Build a pasture to keep her in", "place:pasture"]
	if s.meals() < 4 and can.call("coop") and s.of("coop").size() * 6 < s.folk().size() + 3: return ["Build a hen house for eggs", "place:coop"]
	if s.of("pasture", false).is_empty() and can.call("pasture"): return ["Build a pasture for the cows", "place:pasture"]
	if s.of("pasture").size() and s.pasture_room():
		var loose := s.cows().filter(func(c): return c.home < 0 and c.lure < 0 and s.seen(Vector2i(c.pos)))
		loose = loose.filter(func(c): return not Maureen.is_her(s, c))
		if s.tame() > 0 and Maureen.loose(s) and s.star.state == "loose": return ["Now for Maureen" if s.star.tries == 0 else "Maureen is still out" if s.meals() >= Maureen.price(s) else "Eggs for Maureen: %d of %d" % [s.meals(), Maureen.price(s)], "maureen"]
		if loose.size() and s.tame() < 2: return ["Send a villager to fetch a cow", "herd"]
	if s.empty_hut() == null and s.of("hut").size() == s.of("hut", false).size() and can.call("hut") and s.grown().any(func(u): return u.mate < 0): return ["Build a hut so the single ones can pair up", "place:hut"]
	if s.of("hut").size() < 2 and can.call("hut"): return ["Build a second hut", "place:hut"]
	var d := s.m(); var raid: String = d.raid[0] if d.has("raid") else ""
	if (s.long or s.mission in [1, 6]) and s.of("field", false).is_empty() and s.season() < 2 and s.gold >= 105: return ["Plant wheat: a field, then a bakery", "place:field"]
	if s.of("field").size() and s.of("bakery", false).is_empty() and can.call("bakery"): return ["Build a bakery to turn wheat into bread", "place:bakery"]
	if raid in ["wolf", "mix"] and s.of("tower", false).is_empty() and can.call("tower"): return ["Build a guard tower before the wolves come", "place:tower"]
	if raid == "zombie" and s.of("church", false).is_empty() and can.call("church"): return ["Build a church to keep the dead down", "place:church"]
	if d.has("traps") and s.of("wizard", false).is_empty() and can.call("wizard"): return ["Build a wizard's house to see the traps", "place:wizard"]
	for g in d.goal:
		if g[0] == "cows" and g[1] > 5 and s.pasture_room() == null and s.of("pasture", false).size() == s.of("pasture").size() and s.tame() < g[1] and can.call("pasture"): return ["Pastures are full. Build another", "place:pasture"]
		if g[0] == "meals" and s.meals() < g[1] and s.of("coop").size() * 3 < s.folk().size() and can.call("coop"): return ["More hen houses, more meals", "place:coop"]
	for k in ["tower", "church", "wizard"]:
		var j: String = D.TRAIN[k][0]
		if s.of(k).size() and s.gold >= D.TRAIN[k][1] + 20 and not s.folk().any(func(u): return u.job == j or u.task.get("k", "") == "train"): return ["Train a %s" % j, "site:%d" % s.of(k)[0].id]
	if Ward.ill(s).size() > 1 and s.of("hospital", false).is_empty() and s.short("hospital") == "": return ["People are ill. Build a hospital", "place:hospital"]
	for g in d.goal: if g[0] == "people" and s.folk().size() < g[1]: return ["Who is having a baby?", "grow"]
	if s.long:
		if s.law.get("n", 0) > 0 and s.of("jail", false).is_empty() and s.short("jail") == "": return ["Thieves about. Build a jail", "place:jail"]
		if s.time < s.rot and s.of("granary", false).is_empty() and s.short("granary") == "": return ["Food is going off. Build a granary", "place:granary"]
		if s.of("bakery").size() and s.of("field").size() > 1 and s.of("mill", false).is_empty() and s.short("mill") == "" and s.near_water(): return ["A watermill means more bread", "place:mill"]
		if s.of("smoke", false).is_empty() and s.folk().size() > 30 and s.of("fishing").size() + s.of("sty").size() > 1 and s.short("smoke") == "": return ["Smoke the fish, so it keeps", "place:smoke"]
		var f := s.of("folly", false)
		if f.is_empty() and s.folk().size() > 24 and s.gold > 900 and s.short("folly") == "": return ["Gold to burn? Build a Folly", "place:folly"]
		for b in f: if b.done and not b.sow and (Folly.full(b) and b.top == "" or Folly.short(s, b) == "" and s.gold > Folly.cost(b) * 1.6): return ["Who goes on top of the Folly?" if Folly.full(b) else "Put another storey on the Folly", "site:%d" % b.id]
	return ["", ""]

func refresh(dt: float) -> void:
	if sim == null or over == null: return
	for c in news.get_children():
		var x: float = c.get_meta("t") - dt; c.set_meta("t", x); c.modulate.a = clampf(x, 0, 1)
		if x <= 0: news.remove_child(c); c.queue_free()
	if queue.size() and news.get_child_count() == 0: var q: Array = queue.pop_front(); say(q[0], q[1], q[2])
	for k in flash.keys(): flash[k] = flash[k] - dt * 3.0; if chips.has(k): chips[k + "_p"].pivot_offset = chips[k + "_p"].size * 0.5; chips[k + "_p"].scale = Vector2.ONE * (1.0 + 0.10 * maxf(flash[k], 0)); if flash[k] <= 0: flash.erase(k)
	over.queue_redraw()
	var wk := River.rain(sim); wetter.visible = wk > 0.01; if wetter.visible: wetter.material.set_shader_parameter("amount", wk); wetter.material.set_shader_parameter("px", Vector2(W, H))
	t -= dt
	if t > 0: return
	t = 0.2
	for q in [["gold", str(sim.gold)], ["people", str(sim.folk().size())], ["food", str(sim.meals())], ["wood", str(sim.wood)], ["stone", str(sim.stone)]]:
		if chips[q[0]].text != q[1]: chips[q[0]].text = q[1]; flash[q[0]] = 1.0
	chips.food.add_theme_color_override("font_color", ALARM if sim.meals() < sim.need() / 2 else INK)
	if chips.has("date"): chips.date.text = "%s, %s" % [Almanac.short(sim.time), Almanac.when(sim.time)]
	_goals(); _hint(); _live(); place_all()

# ------------------------------------------------------------------ letters, menus, endings

func _modal(w: float, footer: Array, paint := CREAM) -> VBoxContainer:
	if modal and is_instance_valid(modal): root.remove_child(modal); modal.queue_free()
	size_up()
	modal = Control.new(); modal.set_anchors_preset(Control.PRESET_FULL_RECT); modal.mouse_filter = Control.MOUSE_FILTER_STOP; root.add_child(modal)
	var dim := ColorRect.new(); dim.color = Color(0.03, 0.02, 0.02, 0.62); dim.set_anchors_preset(Control.PRESET_FULL_RECT); dim.mouse_filter = Control.MOUSE_FILTER_IGNORE; modal.add_child(dim)
	var p := PanelContainer.new(); p.add_theme_stylebox_override("panel", round_(paint, 24, 6, Vector2(20, 16), 20)); modal.add_child(p)
	var v := box(true, 10); p.add_child(v)
	var sc := ScrollContainer.new(); sc.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED; v.add_child(sc)
	var inner := box(true, 9); grow(inner); sc.add_child(inner)
	var f := box(false, 8); v.add_child(f)
	for b in footer: f.add_child(grow(b))
	w = minf(w, W - 20); p.custom_minimum_size.x = w
	var fit := func():
		if not is_instance_valid(p) or not p.is_inside_tree(): return
		var need := inner.get_combined_minimum_size().y; sc.custom_minimum_size.y = minf(need, H - 24 - 44 - f.get_combined_minimum_size().y)
		p.reset_size(); p.position = ((Vector2(W, H) - p.size) * 0.5).round()
	fit.call(); inner.minimum_size_changed.connect(func(): fit.call_deferred()); fit.call_deferred()
	if dock and is_instance_valid(dock): dock.visible = false
	return inner
func shut() -> void:
	if modal and is_instance_valid(modal): root.remove_child(modal); modal.queue_free()
	modal = null
	if sheet: _place_sheet()

func letter(n: int, go: String) -> void:
	if Quest.is_(n):
		var e := Quest.of(n, sim.hard); var w := _modal(580, [button("Back to it", GREEN, func(): main.ui(go, n), "", 22)]); Atlas.head(self, w, n, e); w.add_child(fold(text(e.letter, 17, INK))); Atlas.wants(self, w, e, Quest.now(sim)); w.add_child(text("Playing on %s." % Quest.GRADES[sim.hard].name, 15, SOFT)); return
	var d: Dictionary = D.M[n]
	var v := _modal(560, [button("Begin" if go == "begin_now" else "Back to it", GREEN, func(): main.ui(go, n), "", 22)])
	var h := box(false, 12); v.add_child(h); var c := box(true, -2); grow(c); h.add_child(c); c.add_child(text("Mission %d" % (n + 1), 15, SOFT, bold_font)); c.add_child(fold(text(d.name, 29, INK, head_font)))
	h.add_child(pic("king", 76))
	v.add_child(fold(text(d.letter, 17, INK)))
	var g := box(true, 4); v.add_child(g); g.add_child(text("To win", 19, INK, head_font))
	for q in d.goal:
		var say_: String = {"people": "Have %s people", "cows": "Fence in %s cows", "gold": "Hold %s gold", "item": "Find the %s", "kill": "Destroy the %s", "meals": "Have %s meals put by", "born": "%s babies born", "maureen": "Settle the matter of Maureen%s"}[q[0]] % (str(q[1]) if q[0] != "maureen" else "")
		if q[0] == "kill" and q[2] > 1: say_ = "Kill %d %s" % [q[2], {"wolf": "wolves", "giant": "giants"}[q[1]]]
		g.add_child(text("•  " + say_, 17, INK, bold_font))
	if d.has("by"): g.add_child(text("•  In %d days" % d.by, 17, INK, bold_font))

func menu() -> void:
	if sim is Mirror: Havoc.menu(self); return
	var v := _modal(380, [button("Carry on", GREEN, func(): main.ui("resume"), "", 21)]); v.add_child(text("Paused", 28, INK, head_font))
	v.add_child(button("Read the letter again", PAPER, func(): letter(sim.mission, "resume")))
	for q in [["Music", "music"], ["Sound", "sound"]]:
		var on: bool = main.audio.get(q[1]) > 0; v.add_child(button("%s: %s" % [q[0], "on" if on else "off"], PAPER, func(): main.ui(q[1]); menu()))
	v.add_child(button("Speed: %s" % main.PACES[main.pace].to_lower(), PAPER, func(): speeds()))
	if sim.long: v.add_child(button("Disasters: %s" % ("off" if Doom.off else "on"), PAPER, func(): main.ui("dooms"); menu()))
	v.add_child(button("How to play", PAPER, func(): help()))
	if sim.long: v.add_child(button("Jobs", PAPER, func(): jobs()))
	v.add_child(button("Start this mission again" if not sim.long else "Start a new village", PAPER, func(): main.ui("again", sim.mission) if not sim.long else sure())); v.add_child(button("Save and leave", PAPER, func(): main.ui("leave")))
func speeds() -> void:
	var v := _modal(300, [button("Back", GREEN, func(): main.ui("resume"), "", 20)]); v.add_child(text("How fast?", 28, INK, head_font))
	for i in range(1, 6): v.add_child(button(main.PACES[i], GOLD if i == main.pace else PAPER, func(): main.ui("pace", i), "", 20))
func sure() -> void:
	var v := _modal(440, [button("Keep it", GREEN, func(): menu(), "", 20), button("Start again", RED, func(): main.ui("forever_new"), "", 20)])
	v.add_child(text("Start a new village?", 25, INK, head_font)); v.add_child(fold(text("This one, all %d people and %d years of it, will be gone for good." % [sim.folk().size(), sim.year()], 17, INK)))
func swap(n: int) -> void:
	var s: Sim = main._read(main.SAVE); if s == null: main.ui("begin", n); return
	var v := _modal(440, [button("Carry on", GREEN, func(): main.title(); main.ui("continue"), "", 20), button("Begin", RED, func(): main.ui("begin", n), "", 20)])
	v.add_child(text("Leave the other one?", 25, INK, head_font)); v.add_child(fold(text("You are part way through %s. Begin %s and it is gone." % [s.m().name, Quest.of(n).name], 17, INK)))
	v.add_child(button("Back to the map", PAPER, func(): shut(), "", 18))
func help() -> void:
	var v := _modal(560, [button("Got it", GREEN, func(): menu(), "", 21)]); v.add_child(text("How to play", 28, INK, head_font))
	var a := ["Tap a villager, then tap where to go or what to do. Hold on a second villager to add them.", "Drag to look around. Pinch to zoom."] if main.touch else ["Click a villager, then click where to go or what to do. Hold Shift and click, or drag a box, to choose more. Esc lets them go.", "On a trackpad, slide two fingers to look around and pinch to zoom. With a mouse, drag with the right button and use the wheel. W A S D and + and - work too. Space pauses."]
	for s in a + ["Building takes wood and stone. Under Build, choose Chop and dig, then %s trees and rocks. Put a building on top of trees and they clear the ground first." % ("tap" if main.touch else "click"), "%s a wolf and the nearest people go for it." % ("Tap" if main.touch else "Click"), "People feed themselves, if there is food to buy and they can reach it. Every meal and every drink pays you.", "A couple with a hut to themselves has babies, at dawn. Children work from 7 and marry from 18.", "Fields must be sown every spring, and only when you say so. Winter kills what is left standing.", "Two cows in a pasture make a calf. Not in winter.", "Soldiers fight anything that comes close. Under Army, press Attack to send them after the rest."]:
		var r := box(false, 8); v.add_child(r); r.add_child(text("•", 17, BRASS, head_font)); r.add_child(grow(fold(text(s, 16, INK))))

func ending() -> void:
	if Quest.is_(sim.mission): _done(); return
	var win := sim.result == "win"; var last := sim.mission == D.M.size() - 1
	var foot := [button("Play on", PAPER, func(): main.ui("free"), "", 18), button("Next" if not last else "The end", GREEN, func(): main.ui("next"), "", 21)] if win else [button("Leave", PAPER, func(): main.ui("quit"), "", 18), button("Try again", GREEN, func(): main.ui("begin", sim.mission), "", 21)]
	var v := _modal(480, foot); var c := pic("king" if win else "grave", 104); v.add_child(c)
	for q in [text("Well done" if win else "Oh dear", 36, Color(0.90, 0.76, 0.45) if win else ALARM, head_font), fold(text(" ".join([sim.why, Maureen.ending(sim) if win and sim.mission == 0 else ""]), 18, INK))]: q.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER; v.add_child(q)
	var l := text("%d people   %d born   %d buried   %d gold" % [sim.folk().size(), sim.born, sim.died, sim.gold], 15, SOFT, bold_font); l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER; v.add_child(l)

## The end of one of the sixty: which stars, and what they bring
func _done() -> void:
	var win := sim.result == "win"; var d := sim.m(); var p: Dictionary = main.prize if win else {}
	var foot := [button("Play on", PAPER, func(): main.ui("free"), "", 18), button("The map", GREEN, func(): main.ui("next"), "", 21)] if win else [button("Leave", PAPER, func(): main.ui("quit"), "", 18), button("Try again", GREEN, func(): main.ui("again", sim.mission), "", 21)]
	var v := _modal(520, foot); var mid_ := func(l: Label) -> void: l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER; v.add_child(l)
	if win:
		var r := box(false, 6); r.alignment = BoxContainer.ALIGNMENT_CENTER; v.add_child(r)
		for b in [2, 1, 4]: var s := pic("istar", 74 if b == 1 else 54); s.size_flags_vertical = Control.SIZE_SHRINK_END if b != 1 else Control.SIZE_FILL; s.modulate = Color.WHITE if p.get("stars", 1) & b else Color(0.28, 0.26, 0.24, 0.8); r.add_child(s)
	else: v.add_child(pic("grave", 104))
	mid_.call(text("Well done" if win else "Oh dear", 36, Color(0.90, 0.76, 0.45) if win else ALARM, head_font)); mid_.call(fold(text(" ".join([sim.why, Maureen.ending(sim) if win and d.get("maureen", false) else ""]), 18, INK)))
	if win: Atlas.wants(self, v, d, p.get("stars", 1))
	for k in p.get("medals", []): var h := box(false, 10); h.alignment = BoxContainer.ALIGNMENT_CENTER; v.add_child(h); h.add_child(pic(Ledger.MEDALS[k][1], 40)); h.add_child(text("Medal: " + Ledger.MEDALS[k][0], 18, Color(0.90, 0.76, 0.45), head_font))
	if p.get("title", "") != "": mid_.call(fold(text("You are now called %s." % p.title, 18, Color(0.90, 0.76, 0.45), head_font)))
	mid_.call(text("%s.   %d people   %d born   %d buried   %d gold" % [Quest.GRADES[sim.hard].name, sim.folk().size(), sim.born, sim.died, sim.gold], 15, SOFT, bold_font))
func atlas() -> void: clear(); size_up(); Quest.load_(); var a := Atlas.new(); a.hud = self; root.add_child(a); a.build()
func title(cont: bool) -> void:
	clear(); size_up()
	var v := box(true, 2); root.add_child(v); v.alignment = BoxContainer.ALIGNMENT_CENTER
	var logo := Logo.new(); logo.hud = self; var lw := minf(W - 24, 620.0 if tall or not phone else W * 0.52); logo.custom_minimum_size = Vector2(lw, lw * 0.44); root.add_child(logo); logo.size = logo.custom_minimum_size
	var bs := box(true, 9); root.add_child(bs)
	var fs := 25 if tall or not phone else 20; var pad := Vector2(34, 12 if fs == 25 else 7)
	if cont: bs.add_child(button("Continue", GREEN, func(): main.ui("continue"), "", fs, pad))
	bs.add_child(button("Campaign" if cont else "Play", BLUE if cont else GREEN, func(): main.ui("campaign"), "", fs, pad))
	bs.add_child(button("Endless", GOLD, func(): main.ui("forever"), "", fs, pad))
	bs.add_child(button("Havoc Mode", RED, func(): main.ui("havoc"), "", fs, pad))
	var bw := bs.get_combined_minimum_size(); bw.x = maxf(bw.x, 230); bs.custom_minimum_size.x = bw.x
	if tall or not phone: logo.position = Vector2((W - lw) * 0.5, H * 0.10); bs.position = Vector2((W - bw.x) * 0.5, minf(H * (0.70 if tall else 0.72), H - bw.y - 24))
	else: bs.position = Vector2(18 + (lw - bw.x) * 0.5, H - bw.y - 18); logo.position = Vector2(18, maxf(4, (bs.position.y - lw * 0.44) * 0.5))

	cloud_mark()

## Said while it looks online for a newer village, or the button seems dead
func fetching() -> void:
	if root.has_node("fetching"): return
	var r := PanelContainer.new(); r.name = "fetching"; r.add_theme_stylebox_override("panel", round_(Color(0.10, 0.08, 0.065, 0.94), 12, 2, Vector2(18, 10))); r.add_child(text("Fetching your village...", 20, INK, bold_font)); root.add_child(r)
	r.reset_size(); r.position = Vector2((W - r.size.x) * 0.5, H * (0.70 if tall else 0.72) - r.size.y - 14) if tall or not phone else Vector2(W - r.size.x - 18, H - r.size.y - 18)
	main.cloud.done.connect(func(): if is_instance_valid(r): r.queue_free(), CONNECT_ONE_SHOT)
## Who is logged in, top right of the title
var mark: Button
func cloud_mark() -> void:
	if mark and is_instance_valid(mark): mark.queue_free(); mark = null
	if main.screen != "title" or not main.cloud.able(): return
	mark = button(main.cloud.name_ if main.cloud.on() else "Log in", PAPER, func(): main.ui("cloud"), "", 18); root.add_child(mark); if modal: root.move_child(mark, modal.get_index())
	mark.position = Vector2(W - mark.get_combined_minimum_size().x - 12, 12)
func cloud_box() -> void:
	var v := _modal(400, [button("Back", GREEN, func(): shut(), "", 20)]); v.add_child(text(main.cloud.name_, 28, INK, head_font))
	v.add_child(fold(text("Your villages are kept online. Log in with the same name on your phone, tablet or computer and carry on where you left off.", 17, INK)))
	v.add_child(button("Log out", PAPER, func(): main.cloud.leave(); shut()))
## Two different villages under one name: which goes on?
func which(c: Dictionary) -> void:
	var ago: int = c.ago; var when := "just now" if ago < 120 else ("%d minutes ago" % (ago / 60) if ago < 7200 else ("%d hours ago" % (ago / 3600) if ago < 172800 else "%d days ago" % (ago / 86400)))
	var v := _modal(440, []); v.add_child(text("Which village?", 28, INK, head_font))
	v.add_child(fold(text("You have played on two devices. Pick the one to carry on with. It replaces the other." if c.there != "" else "This village was finished on another device.", 17, INK)))
	for q in [["This device", c.here, "", true], ["The other device", c.there, ", " + when, false]]:
		v.add_child(text(q[0], 16, SOFT, bold_font)); v.add_child(button((q[1] if q[1] != "" else "Finished") + q[2], GREEN if q[3] else BLUE, func(): shut(); main.cloud.choose(q[3]), "", 18))
func campaign(unlocked: int, part := -1) -> void:
	clear(); size_up()
	if part < 0: part = 1 if unlocked >= D.PART else 0
	var m := Chart.new(); m.hud = self; m.first = part * D.PART; m.count = D.PART if part == 0 else D.M.size() - D.PART; m.unlocked = unlocked; m.set_anchors_preset(Control.PRESET_FULL_RECT); root.add_child(m)
	var b := button("Back", PAPER, func(): main.ui("title"), "", 18); b.position = Vector2(12, 12); root.add_child(b)
	var o := button("Part Two" if part == 0 else "Part One", BLUE, func(): campaign(unlocked, 1 - part), "", 18); root.add_child(o); o.position = Vector2(W - o.get_combined_minimum_size().x - 12, 12)
	m.build()

# ------------------------------------------------------------------ drawn things

class Glyph extends Button:
	var kind := ""
	var hud: Hud
	func _process(_d: float) -> void: if kind == "speed": queue_redraw()
	func _draw() -> void:
		var c := size * 0.5; var k := Hud.INK
		match kind:
			"mid":      # a house, with the way home pointing at it from all sides
				draw_colored_polygon(PackedVector2Array([c + Vector2(-9, -1), c + Vector2(0, -9), c + Vector2(9, -1)]), k); draw_rect(Rect2(c + Vector2(-6, -1), Vector2(12, 9)), k); draw_rect(Rect2(c + Vector2(-2, 3), Vector2(4, 5)), Hud.CREAM)
				for q in [Vector2(-1, -1), Vector2(1, -1), Vector2(1, 1), Vector2(-1, 1)]: var e: Vector2 = c + q * Vector2(17, 16); draw_polyline(PackedVector2Array([e - Vector2(q.x * 7, 0), e, e - Vector2(0, q.y * 7)]), Hud.BRASS, 2.5, true)
			"menu": for y in [-7, 0, 7]: draw_line(c + Vector2(-10, y), c + Vector2(10, y), k, 3.5, true)
			"x": draw_line(c + Vector2(-7, -7), c + Vector2(7, 7), k, 4, true); draw_line(c + Vector2(7, -7), c + Vector2(-7, 7), k, 4, true)
			"speed":
				var s: int = hud.main.speed
				if s == 0: for x in [-6, 3]: draw_rect(Rect2(c + Vector2(x, -9), Vector2(5, 18)), Hud.ALARM)
				var n: int = [0, 1, 1, 1, 2, 3][s]; var held: int = [0, 2, 1, 0, 0, 0][s]      # bars in front of the arrow for slow
				for i in held: draw_rect(Rect2(c + Vector2(-13.0 + i * 5.0 + (2 - held) * 4.0, -8), Vector2(3, 16)), Hud.INK)
				if s > 0: for i in n: var x := (i - n * 0.5) * 11.0 + held * 3.0; draw_colored_polygon(PackedVector2Array([c + Vector2(x, -8), c + Vector2(x + 11, 0), c + Vector2(x, 8)]), Hud.INK)

class Dial extends Control:
	## The year, going round: green, gold, orange, white, with the sun or the moon in the middle
	var hud: Hud
	func _ready() -> void: custom_minimum_size = Vector2(46, 46)
	func _process(_d: float) -> void: queue_redraw()
	func _draw() -> void:
		var c := Vector2(23, 23); var s := hud.sim; if s == null: return
		draw_circle(c + Vector2(0, 2), 23, Color(0, 0, 0, 0.3), true, -1, true); draw_circle(c, 23, Hud.CREAM, true, -1, true); draw_arc(c, 22.4, 0, TAU, 40, Color(Hud.BRASS, 0.75), 1.2, true)
		var cols := [Color(0.38, 0.47, 0.20), Color(0.74, 0.58, 0.24), Color(0.62, 0.31, 0.13), Color(0.62, 0.68, 0.72)]
		for i in 4: draw_arc(c, 18, -PI / 2 + i * PI / 2 + 0.06, -PI / 2 + (i + 1) * PI / 2 - 0.06, 14, cols[i], 4.5, true)
		var a := -PI / 2 + s.year_part() * TAU; draw_circle(c + Vector2.from_angle(a) * 18, 5, Color(0.08, 0.06, 0.05), true, -1, true); draw_circle(c + Vector2.from_angle(a) * 18, 3.4, Hud.INK, true, -1, true)
		if s.night(): draw_circle(c, 8.5, Color(0.78, 0.80, 0.80), true, -1, true); draw_circle(c + Vector2(4, -3), 7, Color(Hud.CREAM, 1), true, -1, true)
		else:
			for i in 8: var d := Vector2.from_angle(i * TAU / 8 + s.time * 0.2); draw_line(c + d * 7, c + d * 11, Hud.BRASS, 1.8, true)
			draw_circle(c, 5.6, Color(0.88, 0.70, 0.36), true, -1, true)

class Invent extends Control:
	## Somebody has had an idea, and nothing will be the same again
	var hud: Hud
	var n := 0
	var t := 0.0
	const LONG := 6.5
	func _ready() -> void: set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT); mouse_filter = Control.MOUSE_FILTER_IGNORE; Icons.tex(Long.INVENT[n][1])
	func _process(d: float) -> void:
		visible = hud.modal == null
		if not visible: return
		t += d; queue_redraw()
		_clear_stage(minf(1.0, maxf(1.0 - t * 4.0, (t - LONG + 0.4) * 2.5)))
		if t < LONG: return
		if n > Long.FIRST: hud.age(n)
		queue_free()
	func _exit_tree() -> void: _clear_stage(1.0)
	func _clear_stage(a: float) -> void:
		for c in [hud.over, hud.when, hud.news, hud.top, hud.stores, hud.right, hud.goals, hud.hint, hud.mid, hud.dock]: if c != null and is_instance_valid(c): c.modulate.a = maxf(a, 0.0)
	func _line(f: Font, s: String, y: float, z: int, c: Color, a: float) -> void:
		while z > 12 and f.get_string_size(s, HORIZONTAL_ALIGNMENT_LEFT, -1, z).x > size.x - 30: z -= 2
		var w := f.get_string_size(s, HORIZONTAL_ALIGNMENT_LEFT, -1, z).x; var p := Vector2((size.x - w) * 0.5, y)
		draw_string_outline(f, p, s, HORIZONTAL_ALIGNMENT_LEFT, -1, z, maxi(6, z / 6), Color(0.03, 0.02, 0.015, 0.75 * a)); draw_string(f, p, s, HORIZONTAL_ALIGNMENT_LEFT, -1, z, Color(c, a))
	func _draw() -> void:
		var q: Array = Long.INVENT[n]; var a := clampf(t / 0.4, 0, 1) * clampf((LONG - t) / 0.7, 0, 1); var tint: Color = q[3]
		var flick := 1.0 if n != 3 else (0.35 if t > 0.25 and t < 0.40 or t > 0.55 and t < 0.62 else 1.0)      # the first bulb never comes on cleanly
		draw_rect(Rect2(Vector2.ZERO, size), Color(0.02, 0.018, 0.02, 0.50 * a)); draw_rect(Rect2(Vector2.ZERO, size), Color(tint, clampf(1.0 - t / 0.55, 0, 1) * 0.85))
		var bh := size.y * 0.09 * ease(clampf(t / 0.6, 0, 1), 0.3) * clampf((LONG - t) / 0.7, 0, 1); draw_rect(Rect2(0, 0, size.x, bh), Color(0.02, 0.016, 0.014)); draw_rect(Rect2(0, size.y - bh, size.x, bh), Color(0.02, 0.016, 0.014))
		var short := size.y < 460; var s := minf(size.x * 0.62, size.y * (0.40 if short else 0.36)); var pop := 1.0 + 0.35 * exp(-t * 5.0) * cos(t * 14.0); var c := Vector2(size.x * 0.5, size.y * (0.33 if short else 0.36))
		for i in 14:
			var g := i * TAU / 14 + t * 0.16; var l := s * (0.80 + 0.12 * sin(i * 2.4 + t * 2.0)) * minf(1, t * 2.5); draw_polygon(PackedVector2Array([c, c + Vector2.from_angle(g - 0.10) * l, c + Vector2.from_angle(g + 0.10) * l]), PackedColorArray([Color(tint, 0.42 * a * flick), Color(tint, 0), Color(tint, 0)]))
		var sz := Vector2(s, s) * pop; draw_texture_rect(Icons.tex(q[1]), Rect2(c - sz * 0.5, sz), false, Color(flick, flick, flick, a))
		var b := clampf((t - 0.5) / 0.5, 0, 1) * a; var y := c.y + s * 0.5 + (26 if short else 44); var big := int(clampf(size.x * 0.13, 44, 96) * (0.7 if short else 1.0))
		_line(hud.bold_font, "Somebody has invented", y, 17 if short else 21, Hud.INK, b)
		_line(hud.logo_font, q[0], y + big * 0.98, big, tint.lerp(Color.WHITE, 0.25), clampf((t - 0.9) / 0.35, 0, 1) * a)
		var f := hud.body_font; var z := 17 if short else 20; var w := minf(size.x - 40, 560); var bb := clampf((t - 1.8) / 0.5, 0, 1) * a
		draw_multiline_string_outline(f, Vector2((size.x - w) * 0.5, y + big * 0.98 + z * 1.9), q[4], HORIZONTAL_ALIGNMENT_CENTER, w, z, -1, 7, Color(0.03, 0.02, 0.015, 0.75 * bb)); draw_multiline_string(f, Vector2((size.x - w) * 0.5, y + big * 0.98 + z * 1.9), q[4], HORIZONTAL_ALIGNMENT_CENTER, w, z, -1, Color(Hud.INK, bb))

class Dot extends Control:
	var c := Color.WHITE
	func _draw() -> void: draw_circle(size * 0.5, 5.5, Color(0, 0, 0, 0.6), true, -1, true); draw_circle(size * 0.5, 4.2, c, true, -1, true)

## The map: land drawn by a shader, then every building, person and animal. It closes in on whatever has been explored.
class Mini extends Control:
	const MAN := Color(1, 0.97, 0.90); const ARMY := Color(0.36, 0.62, 1.0); const COW := Color(0.62, 0.36, 0.20); const PET := Color(1.0, 0.62, 0.22); const BEAST := Color(1.0, 0.18, 0.12); const FIND := Color(1.0, 0.86, 0.20)
	var hud: Hud
	var land := ColorRect.new()
	var top := Control.new()
	var tex: ImageTexture
	var t := 0.0
	var slow := 0.0
	var from := Vector2.ZERO
	var span := 56.0
	func _ready() -> void:
		clip_contents = true; mouse_filter = Control.MOUSE_FILTER_STOP
		for c in [land, top]: add_child(c); c.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT); c.mouse_filter = Control.MOUSE_FILTER_IGNORE
		var m := ShaderMaterial.new(); m.shader = preload("res://shaders/map.gdshader"); land.material = m; top.draw.connect(_paint)
	func _process(d: float) -> void:
		slow -= d; t += d
		if slow <= 0: slow = 0.6; _make()
		top.queue_redraw()
	func _make() -> void:
		var s := hud.sim; var n: int = D.S; var b := PackedByteArray(); b.resize(n * n * 2); var lo := Vector2(n, n); var hi := Vector2.ZERO
		for i in n * n:
			b[i * 2] = s.terrain[i] * 20
			if s.fog[i]: b[i * 2 + 1] = 255; lo = lo.min(Vector2(i % n, i / n)); hi = hi.max(Vector2(i % n, i / n))
		tex = ImageTexture.create_from_image(Image.create_from_data(n, n, false, Image.FORMAT_RG8, b))
		span = clampf(maxf(hi.x - lo.x, hi.y - lo.y) + 3.0, 26.0, n); from = ((lo + hi + Vector2.ONE) * 0.5 - Vector2(span, span) * 0.5).clamp(Vector2.ZERO, Vector2(n - span, n - span))
		var m: ShaderMaterial = land.material; var v: View = hud.main.view
		for q in [["data", tex], ["soft", tex], ["splat", v.splat_tex], ["origin", from], ["span", span], ["n", float(n)], ["snow", 1.0 if s.season() == 3 else 0.0], ["paved", v.paved]]: m.set_shader_parameter(q[0], q[1])
	func at(p: Vector2) -> Vector2: return (p - from) / span * size.x
	func _dot(p: Vector2, r: float, c: Color) -> void: top.draw_circle(p, r + 1.3, Color(0, 0, 0, 0.65), true, -1, true); top.draw_circle(p, r, c, true, -1, true)
	func _paint() -> void:
		var s := hud.sim; var k := size.x / span
		if tex == null: return
		var all := s.sites.duplicate(); all.sort_custom(func(a, b): return a.mid().y < b.mid().y)
		for b in all:
			var r := Rect2(at(Vector2(b.tile)), Vector2(b.w, b.h) * k)
			if b.type == "field":
				var ripe: float = clampf(b.crop.reduce(func(a, x): return a + maxf(x, 0.0), 0.0) / 16.0, 0, 1); top.draw_rect(r, Color(0.40, 0.27, 0.16).lerp(Color(0.88, 0.70, 0.28), ripe))
				for i in 6: var y := r.position.y + r.size.y * (i + 0.5) / 6.0; top.draw_line(Vector2(r.position.x, y), Vector2(r.end.x, y), Color(0.24, 0.16, 0.09, 0.55), maxf(1.0, k * 0.12))
				top.draw_rect(r, Color(0.20, 0.13, 0.07), false, 1.5)
			elif b.type == "cemetery": top.draw_rect(r, Color(0.30, 0.38, 0.22)); top.draw_rect(r, Color(0.05, 0.04, 0.03, 0.6), false, 4.0); top.draw_rect(r, Color(0.66, 0.65, 0.62), false, 2.0)
			elif b.type in D.PRETTY:
				top.draw_rect(r, Color(0.20, 0.34, 0.13)); var fc: Color = [Color(0.85, 0.15, 0.2), Color(0.55, 0.38, 0.85), Color(0.95, 0.7, 0.15), Color(0.95, 0.95, 0.9), Color(1, 0.75, 0.1), Color(0.95, 0.2, 0.1), Color(0.85, 0.4, 0.65)][b.sort]
				for i in (4 if b.type == "flowers" else 9): var n := (3.0 if b.type != "flowers" else 2.0); top.draw_circle(r.position + r.size * Vector2((i % int(n) + 0.5) / n, (i / int(n) + 0.5) / n), maxf(1.4, k * 0.17), fc if s.season() < 3 else Color(0.8, 0.82, 0.85), true, -1, true)
			elif b.type in D.PENS: top.draw_rect(r, Color(0.42, 0.52, 0.22)); top.draw_rect(r, Color(0.05, 0.04, 0.03, 0.6), false, 4.0); top.draw_rect(r, Color(0.86, 0.78, 0.60), false, 2.0)
			else:
				var w := maxf(b.w * k * 1.35, 19.0 if b.type != "well" else 13.0); var c: Vector2 = at(b.mid()); top.draw_circle(c + Vector2(0, w * 0.12), w * 0.40, Color(0.05, 0.04, 0.03, 0.40), true, -1, true)
				top.draw_texture_rect(Icons.tex(Home.model(b)), Rect2(c - Vector2(w, w) * 0.5, Vector2(w, w)), false, Color(1.25, 1.25, 1.2) if b.done else Color(1, 1, 1, 0.45))
		if s is Mirror: Havoc.chart(self, s)
		for q in s.graves: var g := at(q.pos); top.draw_line(g + Vector2(0, -4), g + Vector2(0, 3), Color(0.92, 0.92, 0.88), 1.6); top.draw_line(g + Vector2(-2.5, -1.8), g + Vector2(2.5, -1.8), Color(0.92, 0.92, 0.88), 1.6)
		for q in s.marks: var g := at(Vector2(q) + Vector2(0.5, 0.5)); top.draw_texture_rect(Icons.tex("iaxe" if s.res_at(q) == "wood" else "ipick"), Rect2(g - Vector2(6, 6), Vector2(12, 12)), false)
		for i in s.items:
			if not i.seen or not s.seen(Vector2i(i.pos)): continue
			var g := at(i.pos); var r := 5.0; top.draw_colored_polygon(PackedVector2Array([g + Vector2(0, -r - 1.5), g + Vector2(r + 1.5, 0), g + Vector2(0, r + 1.5), g + Vector2(-r - 1.5, 0)]), Color(0, 0, 0, 0.7)); top.draw_colored_polygon(PackedVector2Array([g + Vector2(0, -r), g + Vector2(r, 0), g + Vector2(0, r), g + Vector2(-r, 0)]), FIND if i.t != "trap" else BEAST)
		for pass_ in 2:      # beasts on top of everybody
			for u in s.units:
				if u.inside >= 0 or not s.seen(Vector2i(u.pos)) or (u.kind in D.BEASTS) != (pass_ == 1): continue
				var g := at(u.pos)
				if u.kind in D.BEASTS: var big: bool = not u.kind in D.SMALL; top.draw_circle(g, (7.0 if not big else 11.0) + 4.0 * fposmod(t, 1.0), Color(1, 0.2, 0.1, 0.55 * (1.0 - fposmod(t, 1.0))), false, 2.0, true); _dot(g, 3.6 if not big else 6.0, BEAST)
				elif u.kind == "folk": _dot(g, 3.2 if u.job != "" else (2.7 if u.grown() else 2.0), ARMY if u.job != "" else MAN)
				else: _dot(g, {"cow": 2.7, "horse": 3.0, "dog": 2.5, "cat": 2.0, "undertaker": 3.0, "vicar": 3.0, "doctor": 3.0, "pig": 2.4, "sheep": 2.4}.get(u.kind, 3.0), Color(0.12, 0.11, 0.13) if D.CREW.has(u.kind) else COW if u.kind in ["cow", "pig", "sheep"] else PET)
		for id in hud.main.picked: var u := s.unit(id); if u: top.draw_circle(at(u.pos), 7.5, Color(1, 0.95, 0.6), false, 2.0, true)
		var v: View = hud.main.view; var o := PackedVector2Array(); var sc := v.get_viewport().get_visible_rect().size
		for c in [Vector2.ZERO, Vector2(sc.x, 0), sc, Vector2(0, sc.y), Vector2.ZERO]: o.append(at(v.ground_at(c)))
		top.draw_polyline(o, Color(0, 0, 0, 0.5), 4.0, true); top.draw_polyline(o, Color(1, 0.96, 0.85), 1.8, true); top.draw_rect(Rect2(Vector2.ZERO, size), Color(0.55, 0.42, 0.24), false, 3.0)
	func _gui_input(e: InputEvent) -> void:
		if (e is InputEventMouseButton and e.pressed) or (e is InputEventMouseMotion and e.button_mask): hud.main.go((e.position / size.x * span + from).clamp(Vector2.ONE, Vector2(D.S - 1, D.S - 1))); accept_event()

class Swipe extends ScrollContainer:
	## a row you can drag with a finger or a mouse without pressing what is under it
	var moved := false
	var from := 0.0
	var down := false
	func _input(e: InputEvent) -> void:
		if e is InputEventMouseButton and e.button_index == 1:
			down = e.pressed and get_global_rect().has_point(e.position)
			if e.pressed: moved = false; from = e.position.x
		elif e is InputEventMouseMotion and down:
			if absf(e.position.x - from) > 9: moved = true
			if moved: scroll_horizontal -= int(e.relative.x)

class Logo extends Control:
	var hud: Hud
	var t := 0.0
	func _process(d: float) -> void: t += d; queue_redraw()
	func word(s: String, at: Vector2, sz: int, c: Color) -> void:
		var f := hud.logo_font; var w := f.get_string_size(s, HORIZONTAL_ALIGNMENT_LEFT, -1, sz); var o := at + Vector2(-w.x * 0.5, sz * 0.32)
		for i in 3: draw_string_outline(f, o + Vector2(0, 2 + i * 2), s, HORIZONTAL_ALIGNMENT_LEFT, -1, sz, 10 + i * 9, Color(0.03, 0.02, 0.015, 0.34 - i * 0.09))
		draw_string(f, o + Vector2(0, sz * 0.022), s, HORIZONTAL_ALIGNMENT_LEFT, -1, sz, c.darkened(0.62)); draw_string(f, o, s, HORIZONTAL_ALIGNMENT_LEFT, -1, sz, c)
	func _draw() -> void:
		var k := size.x / 620.0; var c := Color(0.92, 0.80, 0.56)
		var fit := 560.0 / hud.logo_font.get_string_size("Village Havoc", HORIZONTAL_ALIGNMENT_LEFT, -1, 100).x
		word("Village Havoc", Vector2(310, 100) * k, int(100 * fit * k), c)
		draw_line(Vector2(110, 168) * k, Vector2(510, 168) * k, Color(c, 0.55), 1.5, true); draw_colored_polygon(PackedVector2Array([Vector2(302, 168) * k, Vector2(310, 161) * k, Vector2(318, 168) * k, Vector2(310, 175) * k]), c)
		var s := "Build. Thrive. Cause Havoc."; var z := maxi(17, int(23 * k)); var w := hud.body_font.get_string_size(s, HORIZONTAL_ALIGNMENT_LEFT, -1, z).x
		draw_string_outline(hud.body_font, Vector2(310 * k - w * 0.5, 206 * k), s, HORIZONTAL_ALIGNMENT_LEFT, -1, z, 8, Color(0.03, 0.02, 0.015, 0.5)); draw_string(hud.body_font, Vector2(310 * k - w * 0.5, 206 * k), s, HORIZONTAL_ALIGNMENT_LEFT, -1, z, Hud.INK)

class Chart extends Control:
	## The campaign map
	var hud: Hud
	var unlocked := 0
	var first := 0                # the missions on this map
	var count := 6
	var t := 0.0
	var pts: Array = []
	var land := PackedVector2Array()
	var trees: Array = []
	func spot(a: Vector2) -> Vector2:
		if hud.tall: return Vector2((0.20 + 0.60 * clampf((a.y - 0.30) / 0.46, 0, 1)) * hud.W, lerpf(hud.H * 0.90, hud.H * 0.20, (a.x - 0.13) / 0.76))
		return Vector2(lerpf(0.10, 0.90, (a.x - 0.13) / 0.76) * hud.W, lerpf(0.30, 0.74, (a.y - 0.30) / 0.46) * hud.H)
	func build() -> void:
		var W := hud.W; var H := hud.H; var c := Vector2(W, H) * 0.5
		var n := FastNoiseLite.new(); n.seed = 4 + first; n.frequency = 1.1
		for i in 90: var a := i * TAU / 90; var d := Vector2.from_angle(a); land.append(c + d * Vector2(W * 0.52, H * 0.50) * (0.93 + 0.20 * n.get_noise_2d(d.x, d.y)) / pow(pow(absf(d.x), 3.4) + pow(absf(d.y), 3.4), 1.0 / 3.4))
		for m in D.M.slice(first, first + count): pts.append(spot(m.at))
		var r := RandomNumberGenerator.new(); r.seed = 9 + first
		for i in 60:
			var p := Vector2(r.randf_range(0.06, 0.94) * W, r.randf_range(0.13, 0.95) * H)
			if pts.any(func(q): return Rect2(q - Vector2(78, 70), Vector2(156, 150)).has_point(p)) or p.y < 74: continue
			trees.append([p, r.randi() % 5, r.randf_range(0.8, 1.25)])
		trees.sort_custom(func(a, b): return a[0].y < b[0].y)
		for i in count:
			var id := first + i; var open := id <= unlocked; var b := hud.button("", (Color(0.45, 0.11, 0.08) if id == unlocked else Color(0.26, 0.20, 0.15)) if open else Color(0.40, 0.34, 0.26), func(): hud.main.ui("mission", id), "", 16, Vector2(2, 2)); b.disabled = not open; b.custom_minimum_size = Vector2(74, 74); b.size = Vector2(74, 74); b.position = pts[i] - Vector2(37, 40)
			for st in ["normal", "hover", "pressed", "disabled", "hover_pressed"]: b.get_theme_stylebox(st).set_corner_radius_all(37); b.get_theme_stylebox(st).set_border_width_all(3); b.get_theme_stylebox(st).border_color = Hud.BRASS if open else Color(0.5, 0.42, 0.32)
			var p := hud.pic(D.M[id].icon, 58); p.position = Vector2(8, 4); p.size = Vector2(58, 58); p.modulate = Color.WHITE if open else Color(0.5, 0.45, 0.4, 0.55); b.add_child(p); add_child(b)
			var l := PanelContainer.new(); l.mouse_filter = Control.MOUSE_FILTER_IGNORE; l.add_theme_stylebox_override("panel", Hud.round_(Color(0, 0, 0, 0), 10, 0, Vector2(9, 1))); l.add_child(hud.text(D.M[id].name, 15, Hud.QUILL if open else Color(Hud.QUILL, 0.55), hud.head_font)); l.get_child(0).add_theme_font_size_override("font_size", 19); add_child(l)
			var w := l.get_combined_minimum_size().x; l.position = Vector2(clampf(pts[i].x - w * 0.5, 6, W - w - 6), pts[i].y + 38)
	func _process(d: float) -> void: t += d; queue_redraw()
	func _draw() -> void:
		draw_rect(Rect2(Vector2.ZERO, size), Color(0.60, 0.51, 0.37)); draw_texture_rect(paper(), Rect2(Vector2.ZERO, size), false)
		var c := size * 0.5; var ink := Hud.QUILL
		for k in [[1.09, 0.10], [1.06, 0.16], [1.03, 0.25]]:      # the engraver's lines along the shore
			var e := PackedVector2Array(); for p in land: e.append(c + (p - c) * k[0])
			e.append(e[0]); draw_polyline(e, Color(ink, k[1]), 1.2, true)
		draw_colored_polygon(land, Color(0.86, 0.77, 0.58, 0.55)); var sh := land.duplicate(); sh.append(sh[0]); draw_polyline(sh, Color(ink, 0.85), 2.2, true)
		var path: Array = []
		for i in pts.size() - 1:
			for j in 14: var f := j / 14.0; path.append([pts[i].cubic_interpolate(pts[i + 1], pts[maxi(i - 1, 0)], pts[mini(i + 2, pts.size() - 1)], f), i])
		for i in range(0, path.size() - 1, 2): draw_line(path[i][0], path[i + 1][0], Color(0.48, 0.12, 0.08) if path[i][1] + first < unlocked else Color(ink, 0.4), 3.0, true)
		for q in trees:
			var p: Vector2 = q[0]; var z: float = q[2] * 11.0; var ic := Color(ink, 0.62)
			if q[1] < 2: # an oak
				draw_line(p, p + Vector2(0, z * 0.7), ic, 1.6, true); draw_arc(p + Vector2(0, -z * 0.35), z * 0.62, 0, TAU, 14, ic, 1.3, true); draw_arc(p + Vector2(z * 0.12, -z * 0.30), z * 0.36, -0.4, 1.9, 8, Color(ink, 0.4), 1.2, true)
			elif q[1] < 4: draw_polyline(PackedVector2Array([p + Vector2(-z * 0.45, z * 0.5), p + Vector2(0, -z), p + Vector2(z * 0.45, z * 0.5), p + Vector2(-z * 0.45, z * 0.5)]), ic, 1.3, true); draw_line(p + Vector2(z * 0.06, -z * 0.5), p + Vector2(z * 0.18, z * 0.4), Color(ink, 0.35), 1.2, true)
			else: draw_polyline(PackedVector2Array([p + Vector2(-z * 1.4, z * 0.6), p + Vector2(-z * 0.4, -z * 0.7), p + Vector2(z * 0.1, 0), p + Vector2(z * 0.6, -z * 0.5), p + Vector2(z * 1.5, z * 0.6)]), ic, 1.5, true); for j in 4: draw_line(p + Vector2(-z * 0.35 + j * z * 0.12, -z * 0.55 + j * z * 0.22), p + Vector2(-z * 0.1 + j * z * 0.16, z * 0.4), Color(ink, 0.3), 1.0, true)
		if unlocked >= first and unlocked < first + count: draw_arc(pts[unlocked - first] - Vector2(0, 3), 45 + 3 * sin(t * 2.4), 0, TAU, 40, Color(0.48, 0.12, 0.08, 0.7), 2.0, true)
	static var sheet_tex: Texture2D
	static func paper() -> Texture2D:
		if sheet_tex == null:
			var n := FastNoiseLite.new(); n.seed = 3; n.frequency = 0.012; n.fractal_octaves = 5; var im := Image.create(320, 320, false, Image.FORMAT_RGBA8)
			for y in 320: for x in 320: var v := n.get_noise_2d(x, y); var e := 1.0 - minf(minf(x, 319 - x), minf(y, 319 - y)) / 70.0; im.set_pixel(x, y, Color(0.22, 0.13, 0.06, clampf(0.10 + v * 0.35 + maxf(0, e) * 0.35, 0, 0.6)))
			sheet_tex = ImageTexture.create_from_image(im)
		return sheet_tex

class Over extends Control:
	## Speech, rising numbers, health bars: things pinned to the world
	var hud: Hud
	var says := {}
	var floats: Array = []
	var frame := Rect2()
	var tip := ""
	var wait: Array = []          # who has something to say but no room to say it yet
	var laid: Array = []          # every space taken in the last picture, for the tests
	var fed := {}                 # what will fill without waiting for rain
	var fed_t := 0.0
	var spots := {}               # where each bubble settled, so that it stays there
	func _init() -> void: set_anchors_preset(Control.PRESET_FULL_RECT); mouse_filter = Control.MOUSE_FILTER_IGNORE
	## What the buttons and notices already take up
	func _covered() -> Array:
		var a: Array = []
		for c in [hud.top, hud.stores, hud.right, hud.goals, hud.news, hud.hint, hud.mid, hud.dock, hud.sheet] + ([hud.when] if hud.when else []):
			if c == null or not is_instance_valid(c) or not c.visible: continue
			for q in (c.get_children() if c == hud.goals or c == hud.news else [c]): if q is Control and q.visible: a.append(q.get_global_rect().grow(3))
		return a
	## Every bubble gets a clear space of its own: over the speaker if it can, else as near as there is room, with a line back to them. If there is none they wait their turn
	func _speech(v: View, s: Sim, taken: Array) -> void:
		var f := hud.bold_font; var fz := 13 if hud.phone else 15; var most := minf(size.x - 24, 190.0 if hud.phone else 260.0); wait.clear(); var got := 0; var boxes: Array = []
		for id in spots.keys(): if not says.has(id): spots.erase(id)
		var ids := says.keys(); ids.sort_custom(func(a, b): return spots.has(a) and not spots.has(b))
		for id in ids:
			var u := s.unit(id)
			if u == null or not v.puppets.has(id) or not v.puppets[id].visible or not s.seen(Vector2i(u.pos)): continue
			var tall: float = {"cow": 1.2, "witch": 1.12}.get(u.kind, 1.12 if u.age >= D.ADULT or u.kind != "folk" else 0.85)
			var p := v.on_screen(v.puppets[id].position + Vector3(0, tall, 0))
			if p.x < -20 or p.y < -10 or p.x > size.x + 20 or p.y > size.y + 40: continue
			if got >= (2 if hud.phone else 4) and not spots.has(id): wait.append(id); continue
			var tx: String = says[id][0]; var a: float = clampf(says[id][1] * 3.0, 0, 1); var ts := f.get_multiline_string_size(tx, HORIZONTAL_ALIGNMENT_LEFT, -1, fz); var w := minf(ts.x, most); if ts.x > most: ts = f.get_multiline_string_size(tx, HORIZONTAL_ALIGNMENT_LEFT, most, fz)
			var sz := Vector2(w + 16, ts.y + 7); var best := Rect2(); var try: Array = [spots[id]] if spots.has(id) else []
			for dy in ([0, -1, 1.6] if hud.phone else [0, -1, -2, 1.6]): for dx in [0, -0.55, 0.55]: try.append(Vector2(dx * sz.x, dy * (sz.y + 6)))
			for o in try:
				var r := Rect2(p + Vector2(-sz.x * 0.5, -sz.y - 16) + o, sz); r.position.x = clampf(r.position.x, 4, maxf(4, size.x - sz.x - 4))
				if absf(r.get_center().x - p.x) > sz.x * 0.5 + 70: continue      # too far off to be anybody's
				if r.position.y < 4 or r.end.y > size.y - 4 or taken.any(func(q): return q.grow(3).intersects(r)): continue
				best = r; spots[id] = o; break
			if best.size == Vector2.ZERO: spots.erase(id); wait.append(id); continue
			got += 1; taken.append(best); var c := Color(0.10, 0.08, 0.065, 0.92 * a)
			if best.end.y < p.y + 2 and p.x > best.position.x + 8 and p.x < best.end.x - 8 and p.y - best.end.y < 24: draw_colored_polygon(PackedVector2Array([Vector2(p.x - 6, best.end.y - 0.5), Vector2(p.x + 6, best.end.y - 0.5), Vector2(p.x, best.end.y + 8)]), c)
			else: var near := Vector2(clampf(p.x, best.position.x + 12, best.end.x - 12), best.end.y if best.end.y < p.y else best.position.y); draw_line(near, p, c, 3.0, true); draw_circle(p, 3.5, c, true, -1, true)
			boxes.append([best, c, tx, w, a])
		for b in boxes: draw_style_box(Hud.round_(Color(b[1], 0.97 * b[4]), 12), b[0]); draw_multiline_string(f, b[0].position + Vector2(8, 3.5 + f.get_ascent(fz)), b[2], HORIZONTAL_ALIGNMENT_LEFT, b[3] + 1, fz, -1, Color(Hud.INK, b[4]))
	## A bridge laid out flat: filled in, with a line down each side of it
	func _tiles(v: View, ts: Array, c: Color, d: int) -> void:
		for q in ts:
			var ps := PackedVector2Array(); for a in [Vector2(0, 0), Vector2(1, 0), Vector2(1, 1), Vector2(0, 1)]: ps.append(v.on_screen(Vector3(q.x + a.x, 0.06, q.y + a.y)))
			draw_colored_polygon(ps, c)
			for a in [[0, 1], [3, 2]] if d == 0 else [[0, 3], [1, 2]]:
				var n: Vector2i = q + (Vector2i(0, -1 if a[0] == 0 else 1) if d == 0 else Vector2i(-1 if a[0] == 0 else 1, 0))
				if not ts.has(n): draw_line(ps[a[0]], ps[a[1]], Color(c.lightened(0.4), 1.0), 3.0, true)
	func say(id: int, s: String, long := 0.0) -> void: spots.erase(id); says[id] = [s, maxf(3.0 + s.length() * 0.09, long + 2.0)]      # time to read it, and then some
	func rise(p: Vector3, s: String, c := Color(1, 0.90, 0.45), life := 1.8) -> void:
		for f in floats: if f[0].distance_to(p) < 0.8 and f[2] > 1.1: p.y += 0.45
		floats.append([p, s, life, c, 1.5 / life])
	func _process(d: float) -> void:
		fed_t -= d; if fed_t <= 0 and hud.sim: fed_t = 0.2; fed = River.joined(hud.sim) if hud.sim.digs.size() else {}
		for k in says.keys(): says[k][1] -= d * (0.35 if k in wait else 1.0); if says[k][1] <= 0: says.erase(k)
		for f in floats.duplicate(): f[2] -= d; f[0].y += d * 0.7 * f[4]; if f[2] <= 0: floats.erase(f)
	func _draw() -> void:
		var v: View = hud.main.view; var s := hud.sim; if s == null or v.sim != s: return
		var fo := hud.head_font; var taken: Array = _covered(); var own := taken.size(); if s is Mirror: Havoc.signs(self, hud, v, s, taken)
		_speech(v, s, taken)
		if hud.aim and hud.aim.alive and v.puppets.has(hud.aim.id) and hud.modal == null:      # this one, next
			var p := v.on_screen(v.puppets[hud.aim.id].position + Vector3(0, 1.25, 0)) + Vector2(0, -30.0 - 7.0 * absf(sin(Time.get_ticks_msec() * 0.004)))
			var room := Rect2(26, 110, size.x - 52, maxf(60, (hud.sheet.position.y if hud.sheet.visible else hud.dock.position.y) - 190)); var turn := 0.0
			if not room.grow(20).has_point(p): turn = (p - room.get_center()).angle() - PI / 2; p = Vector2(clampf(p.x, room.position.x, room.end.x), clampf(p.y, room.position.y, room.end.y))      # off that way
			for q in [[1.32, Color(0.10, 0.07, 0.05, 0.9)], [1.0, Color(1.0, 0.80, 0.32)]]:
				var ar := PackedVector2Array(); for c in [Vector2(-6, -22), Vector2(6, -22), Vector2(6, -6), Vector2(14, -6), Vector2(0, 12), Vector2(-14, -6), Vector2(-6, -6)]: ar.append(p + ((c + Vector2(0, 5)) * q[0] + Vector2(0, -5)).rotated(turn))
				draw_colored_polygon(ar, q[1])
		for q in s.plans:
			var d := Site.span(q.type, q.get("turn", 0)); var ps := PackedVector2Array()
			for c in [Vector2(0, 0), Vector2(d.x, 0), Vector2(d.x, d.y), Vector2(0, d.y), Vector2(0, 0)]: ps.append(v.on_screen(Vector3(q.tile.x + c.x, 0.05, q.tile.y + c.y)))
			draw_polyline(ps, Color(0.98, 0.86, 0.5, 0.8), 2.0, true)
		for q in s.digs:
			var ps := PackedVector2Array(); for c in [Vector2(0.06, 0.06), Vector2(0.94, 0.06), Vector2(0.94, 0.94), Vector2(0.06, 0.94)]: ps.append(v.on_screen(Vector3(q.x + c.x, 0.04, q.y + c.y)))
			if not Rect2(Vector2.ZERO, size).grow(40).has_point(ps[0]): continue
			var dc: Color = {"dig": Color(0.30, 0.68, 0.90) if fed.has(q) else Color(0.62, 0.38, 0.16), "bridge": Color(0.95, 0.75, 0.35), "down": Color(0.80, 0.25, 0.18), "fill": Color(0.62, 0.42, 0.25), "path": Color(0.85, 0.70, 0.45), "unpath": Color(0.80, 0.25, 0.18), "plant": Color(0.42, 0.78, 0.30)}[s.digs[q]]
			draw_colored_polygon(ps, Color(dc, 0.5)); ps.append(ps[0]); draw_polyline(ps, Color(dc.lightened(0.25), 0.9), 1.5, true)
		if hud.main.river == "bridge":
			var lift: Dictionary = hud.main.lift; var sel := Span.whole(s, hud.main.bridge)
			_tiles(v, sel, Color(1, 0.96, 0.82, 0.10 if lift.size() else 0.28), s.turns.get(hud.main.bridge, 0))
			if lift.has("t"): _tiles(v, lift.t, Color(0.45, 0.85, 0.35, 0.55), lift.d)
			elif lift.has("at"): _tiles(v, [lift.at], Color(0.9, 0.2, 0.12, 0.55), 0)
		for q in s.marks:
			var p := v.on_screen(Vector3(q.x + 0.5, 0.9, q.y + 0.5))
			if Rect2(Vector2.ZERO, size).has_point(p): draw_circle(p, 13, Color(0.10, 0.08, 0.065, 0.80)); draw_texture_rect(Icons.tex("iaxe" if s.res_at(q) == "wood" else "ipick"), Rect2(p - Vector2(10, 10), Vector2(20, 20)), false)
		for u in s.units:
			if not v.puppets.has(u.id) or not v.puppets[u.id].visible or not s.seen(Vector2i(u.pos)): continue
			var sel: bool = u.id in hud.main.picked
			var tall: float = {"giant": 3.4, "nest": 2.0, "crypt": 2.4, "camp": 2.6, "cow": 1.2, "pig": 0.75, "sheep": 0.85, "wolf": 1.0, "wasp": 1.6, "horse": 1.35, "dog": 0.62, "cat": 0.34}.get(u.kind, 1.12 if u.age >= D.ADULT or u.kind != "folk" else 0.85)
			var p := v.on_screen(v.puppets[u.id].position + Vector3(0, tall, 0))
			if p.x < -40 or p.y < -40 or p.x > size.x + 40 or p.y > size.y + 40: continue
			if (sel or u.hp < u.top() * 0.95) and u.hp > 0 and not taken.any(func(q): return q.grow(4).has_point(p)):
				var w := 30.0 if u.kind != "giant" else 70.0; draw_rect(Rect2(p + Vector2(-w * 0.5 - 1.5, -7.5), Vector2(w + 3, 7)), Color(0.05, 0.04, 0.03, 0.85)); draw_rect(Rect2(p + Vector2(-w * 0.5, -6), Vector2(w * clampf(u.hp / u.top(), 0, 1), 4)), Color(0.48, 0.60, 0.24) if not u.kind in D.BEASTS else Color(0.72, 0.18, 0.12))
			if u.name != "" and u.kind != "folk" and (sel or u.kind == "zombie" or u.look >= 100 or (u.kind in D.PETS and v.zoom < 27.0)):
				if taken.any(func(q): return q.intersects(Rect2(p - Vector2(30, 30), Vector2(60, 24)))): continue
				var nw := hud.bold_font.get_string_size(u.name, HORIZONTAL_ALIGNMENT_LEFT, -1, 13).x; var np := p + Vector2(-nw * 0.5, -10 if u.hp >= u.top() * 0.95 and not sel else -14); draw_string_outline(hud.bold_font, np, u.name, HORIZONTAL_ALIGNMENT_LEFT, -1, 13, 5, Color(0.05, 0.04, 0.03, 0.8)); draw_string(hud.bold_font, np, u.name, HORIZONTAL_ALIGNMENT_LEFT, -1, 13, Color(1.0, 0.93, 0.76)); taken.append(Rect2(np - Vector2(2, 13), Vector2(nw + 4, 17)))
			if u.kind == "folk" and not says.has(u.id) and (u.food < 12 or u.water < 12) and not taken.any(func(q): return q.has_point(p - Vector2(0, 22))): draw_texture_rect(Icons.tex("iegg" if u.food < u.water else "idrop"), Rect2(p + Vector2(-13, -36 + sin(u.age * 60.0) * 2.0), Vector2(26, 26)), false)
		if tip != "" and hud.modal == null:
			var tw := hud.bold_font.get_string_size(tip, HORIZONTAL_ALIGNMENT_LEFT, -1, 14).x; var tp := get_local_mouse_position() + Vector2(16, 14); tp.x = minf(tp.x, size.x - tw - 20)
			draw_style_box(Hud.round_(Color(0.10, 0.08, 0.065, 0.92), 9), Rect2(tp, Vector2(tw + 16, 24))); draw_string(hud.bold_font, tp + Vector2(8, 17), tip, HORIZONTAL_ALIGNMENT_LEFT, -1, 14, Hud.INK)
		for f in floats:
			var p := v.on_screen(f[0]); var sz := 24 if f[4] < 0.5 else 18; var w := fo.get_string_size(f[1], HORIZONTAL_ALIGNMENT_LEFT, -1, sz).x; var a := clampf(f[2] * 2.0, 0, 1)
			var fr := Rect2(p + Vector2(-w * 0.5 - 3, -sz), Vector2(w + 6, sz + 6)); var up := 0.0
			for go in 8:
				var hit := taken.filter(func(q): return q.intersects(fr)); if hit.is_empty(): break
				var to: float = hit[0].position.y - fr.size.y - 2; up += fr.position.y - to; fr.position.y = to
			if fr.position.y < 0 or up > 150: continue      # no room to be read, so better not said
			taken.append(fr); p.y -= up
			draw_string_outline(fo, p - Vector2(w * 0.5, 0), f[1], HORIZONTAL_ALIGNMENT_LEFT, -1, sz, 5, Color(0.06, 0.04, 0.03, a)); draw_string(fo, p - Vector2(w * 0.5, 0), f[1], HORIZONTAL_ALIGNMENT_LEFT, -1, sz, Color(f[3], a))
		laid = taken.slice(own)
		if frame.size != Vector2.ZERO: draw_rect(frame.abs(), Color(1, 1, 1, 0.15)); draw_rect(frame.abs(), Color(1, 1, 1, 0.9), false, 2)

# ------------------------------------------------------------------ what the village is trying to be, and whoever is at the door

func _ambition(v: Control) -> void:
	if sim.dream.size():
		var q: Array = Dream.ALL[sim.dream.k]; var p := PanelContainer.new(); p.add_theme_stylebox_override("panel", round_(Color(0.34, 0.23, 0.07, 0.8), 12, 2, Vector2(12, 9))); v.add_child(p); var h := box(false, 10); p.add_child(h); h.add_child(pic(q[1], 70)); var c := box(true, 2); h.add_child(grow(c))
		c.add_child(fold(text("%s, step %d of 3" % [q[0], sim.dream.n + 1], 19, INK, head_font)))
		for g in Dream.goals(sim): c.add_child(text("%s   %d / %d" % [Dream.SAY[g[0]], g[1], g[2]], 16, Color(0.66, 0.80, 0.45) if g[1] >= g[2] else INK))
	elif Dream.ready_(sim):
		v.add_child(fold(text("What should this village be known for? Choose one. It changes what you can build, who turns up and what the place looks like.", 16, INK)))
		for k in Dream.ALL:
			if k in sim.dreamt: continue
			var q: Array = Dream.ALL[k]; var p := PanelContainer.new(); p.add_theme_stylebox_override("panel", round_(Color(0.34, 0.23, 0.07, 0.8), 12, 2, Vector2(12, 9))); v.add_child(p); var c := box(true, 3); p.add_child(c); var h := box(false, 10); c.add_child(h); h.add_child(pic(q[1], 78)); var t := box(true, 2); h.add_child(grow(t))
			t.add_child(fold(text(q[0], 19, INK, head_font))); t.add_child(fold(text(q[2], 15, INK))); t.add_child(fold(text(q[3], 14, ALARM)))
			c.add_child(button("Choose this", GREEN, func(): main.ui("dream", k), "", 17, Vector2(10, 6)))
func caller() -> void:
	var d := Dream.words(sim); if d.is_empty(): return
	var v := _modal(560, []); v.add_child(text(d.who, 15, SOFT, bold_font)); v.add_child(fold(text(d.title, 28, INK, head_font))); v.add_child(fold(text(Long.tongue(sim, d.text), 17, INK)))
	for i in d.opts.size():
		var o: Array = d.opts[i]; var p := PanelContainer.new(); p.add_theme_stylebox_override("panel", round_(Color(0, 0, 0, 0.28), 12, 2, Vector2(12, 9))); v.add_child(p); var h := box(false, 10); p.add_child(h)
		if d.has("pics"): h.add_child(pic(Long.model(d.pics[i], sim.era), 84))
		var c := box(true, 5); h.add_child(grow(c)); var b := button(o[0], GREEN if i == 0 else (GOLD if d.opts.size() > 2 or d.has("pics") else PAPER), func(): main.ui("caller", o[1]), "", 18, Vector2(12, 8)); b.disabled = not o[2]; c.add_child(b); c.add_child(fold(text(Long.tongue(sim, o[3]), 15, SOFT)))
func dreamt(k: String) -> void:
	var q: Array = Dream.ALL[k]; var v := _modal(520, [button("Look at it", GREEN, func(): main.ui("resume"), "", 21)])
	var r := box(false, 2); r.alignment = BoxContainer.ALIGNMENT_CENTER
	for w in [text(Almanac.when(sim.time), 16, SOFT, bold_font), text(q[0], 32, Color(0.90, 0.76, 0.45), head_font)]: w.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER; v.add_child(w)
	v.add_child(r); r.add_child(pic(q[1], minf(200, W * 0.45))); v.add_child(fold(text(Long.tongue(sim, Dream.DONE[k]) + "\n\nPaid 600 gold. You can want something else now, and keep all of this.", 17, INK)))
