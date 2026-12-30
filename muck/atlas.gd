class_name Atlas
extends Control
## The map of the whole campaign: six lands, one after another, with ten places in each and a road through all of them.
## Drag it about. Left to right on a wide screen, bottom to top on a tall one.
const LAND := [Color(0.86, 0.79, 0.57), Color(0.86, 0.76, 0.50), Color(0.74, 0.68, 0.58), Color(0.84, 0.64, 0.50), Color(0.80, 0.83, 0.86), Color(0.80, 0.68, 0.78)]
const WAY := [Vector2(0.09, 0.66), Vector2(0.20, 0.40), Vector2(0.29, 0.72), Vector2(0.385, 0.44), Vector2(0.475, 0.74), Vector2(0.56, 0.40), Vector2(0.655, 0.68), Vector2(0.735, 0.36), Vector2(0.83, 0.70), Vector2(0.925, 0.46)]
static var at := -1.0             # where it was left
var hud: Hud
var land := Control.new()
var size_ := Vector2.ZERO         # of one chapter
var pts: Array = []
var bits: Array = []              # trees, hills and so on: [where, what, how big, chapter]
var tabs: Array = []
var pull := false
var from := Vector2.ZERO
var was := 0.0
var moved := false
var fling := 0.0
var last := 0.0
var goal := -1.0                  # gliding to a chapter
var t := 0.0
var here := 0
func along(p: Vector2) -> float: return p.y if hud.tall else p.x
func span() -> float: return size_.y if hud.tall else size_.x
## A phone on its side, with no room above for a heading
func low() -> bool: return not hud.tall and hud.H < 520.0
func heading(c: int) -> Vector2:
	if hud.tall: return Vector2(size_.x * 0.5, size_.y * (5 - c) + size_.y * 0.985 - 34.0)
	return Vector2(size_.x * (c + 0.5), size_.y - 30.0 if low() else 146.0)
func reach() -> float: return span() * 6.0 - (hud.H if hud.tall else hud.W)
## Where in the whole map a mission is
func spot(i: int) -> Vector2:
	var c := i / 10; var a: Vector2 = WAY[i % 10]; if c % 2: a.y = 1.10 - a.y
	if hud.tall: return Vector2(lerpf(0.10, 0.90, clampf((a.y - 0.30) / 0.50, 0.0, 1.0)) * size_.x, size_.y * (6.0 - c - 0.085 - a.x * 0.89))
	return Vector2(size_.x * (c + a.x), lerpf(size_.y * (0.34 if low() else 0.36), size_.y * (0.60 if low() else 0.78), clampf((a.y - 0.30) / 0.50, 0.0, 1.0)))
func build() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT); clip_contents = true
	size_ = Vector2(hud.W, maxf(hud.H * 1.25, 1080.0)) if hud.tall else Vector2(maxf(hud.W * 1.15, 1250.0), hud.H)
	here = Ledger.next() - Quest.FIRST
	for i in Quest.ALL: pts.append(spot(i))
	var r := RandomNumberGenerator.new(); r.seed = 7
	for c in 6: for i in 62:
		var p := Vector2(r.randf(), r.randf()) * size_ + (Vector2(0, size_.y * (5 - c)) if hud.tall else Vector2(size_.x * c, 0))
		if pts.any(func(q): return Rect2(q - Vector2(80, 62), Vector2(160, 150)).has_point(p)) or not hud.tall and p.y < 118 or Rect2(heading(c) - Vector2(260, 52), Vector2(520, 96)).has_point(p): continue
		bits.append([p, r.randi() % 7, r.randf_range(1.0, 1.75), c])
	bits.sort_custom(func(a, b): return a[0].y < b[0].y)
	add_child(land); land.size = Vector2(size_.x, size_.y * 6.0) if hud.tall else Vector2(size_.x * 6.0, size_.y); land.mouse_filter = Control.MOUSE_FILTER_IGNORE; land.draw.connect(_land)
	for i in Quest.ALL: _place(i)
	_top()
	if at < 0.0: at = clampf(along(pts[here]) - (hud.H if hud.tall else hud.W) * 0.5, 0.0, reach())
	at = clampf(at, 0.0, reach()); _move()
func _place(i: int) -> void:
	var n := Quest.FIRST + i; if not Quest.has(n): return
	var d := Quest.of(n); var open := Ledger.open(n); var done := Ledger.won(n); var big := 84.0 if i % 10 == 9 else 68.0
	var b := hud.button("", (Color(0.45, 0.11, 0.08) if not done else Color(0.24, 0.27, 0.14)) if open else Color(0.42, 0.37, 0.30), func(): if not moved: hud.main.ui("mission", n), "", 16, Vector2(2, 2)); b.disabled = not open; b.name = "N%d" % n
	b.mouse_filter = Control.MOUSE_FILTER_PASS; b.custom_minimum_size = Vector2(big, big); b.size = Vector2(big, big); b.position = pts[i] - Vector2(big, big) * 0.5
	for st in ["normal", "hover", "pressed", "disabled", "hover_pressed"]: var x: StyleBoxFlat = b.get_theme_stylebox(st); x.set_corner_radius_all(int(big * 0.5)); x.set_border_width_all(4 if i % 10 == 9 else 3); x.border_color = Hud.BRASS if open else Color(0.5, 0.42, 0.32)
	var p := hud.pic(d.icon, big - 16); p.position = Vector2(8, 5); p.size = Vector2(big - 16, big - 16); p.modulate = Color.WHITE if open else Color(0.45, 0.42, 0.38, 0.5); b.add_child(p); land.add_child(b)
	var l := hud.text("%d. %s" % [i + 1, d.name], 18, Hud.QUILL if open else Color(Hud.QUILL, 0.62), hud.head_font); land.add_child(l); var w := l.get_combined_minimum_size().x
	if w > 158: l.autowrap_mode = TextServer.AUTOWRAP_WORD; l.custom_minimum_size.x = 150; l.size.x = 150; w = 150
	l.add_theme_color_override("font_outline_color", Color(LAND[i / 10], 0.92)); l.add_theme_constant_override("outline_size", 9)
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER; l.add_theme_constant_override("line_spacing", -6)
	l.position = Vector2(pts[i].x - w * 0.5 if not hud.tall else clampf(pts[i].x - w * 0.5, 6.0, size_.x - w - 6.0), pts[i].y + big * 0.5 + 15)
## The strip along the top: how far, how many stars, and a button for each chapter
func _top() -> void:
	var v := hud.box(true, 6); v.position = Vector2(10, 10 + hud.inset); v.custom_minimum_size.x = hud.W - 20; add_child(v)
	var h := hud.box(false, 8); v.add_child(h); h.add_child(hud.button("Back", Hud.PAPER, func(): hud.main.ui("title"), "", 17))
	var p := PanelContainer.new(); p.mouse_filter = Control.MOUSE_FILTER_IGNORE; p.add_theme_stylebox_override("panel", Hud.round_(Hud.CREAM, 12, 2, Vector2(10, 3))); hud.grow(p); h.add_child(p); var c := hud.box(false, 6); c.alignment = BoxContainer.ALIGNMENT_CENTER; p.add_child(c)
	c.add_child(hud.pic("istar", 20)); c.add_child(hud.text("%d / 180" % Ledger.total(), 17, Hud.INK, hud.head_font)); if hud.W > 520: c.add_child(hud.text("  " + Ledger.title(), 16, Hud.SOFT, hud.bold_font))
	h.add_child(hud.button("Medals", Hud.GOLD, func(): medals(), "", 17)); h.add_child(hud.button("Old letters" if hud.W > 520 else "Old", Hud.BLUE, func(): hud.main.ui("old_letters"), "", 17))
	var g := hud.box(false, 4); v.add_child(g)
	for i in 6:
		var b := hud.button(Quest.ROMAN[i], Hud.PAPER, func(): goal = clampf(span() * (5 - i if hud.tall else i), 0.0, reach()) if not hud.tall else clampf(span() * (6 - i) - hud.H, 0.0, reach()), "", 16, Vector2(4, 5)); hud.grow(b); g.add_child(b); tabs.append(b)
func medals() -> void:
	var v := hud._modal(560, [hud.button("Back to the map", Hud.GREEN, func(): hud.shut(), "", 20)]); v.add_child(hud.text(Ledger.title(), 28, Hud.INK, hud.head_font)); var next_ := Ledger.TITLES.filter(func(q): return q[0] > Ledger.total())
	v.add_child(hud.fold(hud.text("%d of 180 stars.%s" % [Ledger.total(), " At %d you will be called %s." % [next_[0][0], next_[0][1]] if next_.size() else ""], 17, Hud.SOFT)))
	for c in 6: if Quest.has(Quest.FIRST + c * 10): var q := Ledger.chapter(c); v.add_child(hud.fold(hud.text("%s. %s   %d of 10 won, %d of 30 stars" % [Quest.ROMAN[c], Quest.CHAPTERS[c], q[0], q[1]], 16, Hud.INK, hud.bold_font)))
	for k in Ledger.MEDALS:
		var q: Array = Ledger.MEDALS[k]; var got: bool = Ledger.book.a.has(k); var h := hud.box(false, 10); v.add_child(h); var p := hud.pic(q[1], 46); p.modulate = Color.WHITE if got else Color(0.3, 0.3, 0.3, 0.6); h.add_child(p)
		var t_ := hud.box(true, -3); h.add_child(hud.grow(t_)); t_.add_child(hud.text(q[0], 18, Hud.INK if got else Hud.SOFT, hud.head_font)); t_.add_child(hud.fold(hud.text(q[2], 15, Hud.SOFT)))
## What a mission is about, and how hard you want it
static func brief(h: Hud, n: int) -> void:
	var g: int = h.main.grade; var d := Quest.of(n, g); var was_ := Ledger.of(n)
	var v := h._modal(600, [h.button("Not yet", Hud.PAPER, func(): back(h), "", 18), h.button("Begin", Hud.GREEN, func(): h.main.ui("quest", n), "", 22)])
	var small := h.tall or h.H < 520.0; head(h, v, n, d)      # on a telephone what is wanted comes first, or it is never seen
	if small: wants(h, v, d, int(was_.get("s", 0)))
	else: v.add_child(h.fold(h.text(d.letter, 17, Hud.INK)))
	v.add_child(h.text("How hard?", 19, Hud.INK, h.head_font))
	v.add_child(h.seg(Quest.GRADES.map(func(q): return q.name), g, func(i): h.main.grade = i; h.main.prefs(); brief(h, n), [Hud.GREEN, Hud.BLUE, Hud.GOLD, Hud.RED][g]))
	v.add_child(h.fold(h.text(Quest.GRADES[g].say, 15, Hud.SOFT)))
	if small: v.add_child(h.fold(h.text(d.letter, 17, Hud.INK)))
	else: wants(h, v, d, int(was_.get("s", 0)))
	if was_.size(): v.add_child(h.fold(h.text("Won %s, hardest on %s, quickest in %d days." % ["once" if was_.n == 1 else "%d times" % was_.n, Quest.GRADES[was_.g].name, was_.d], 15, Hud.SOFT)))
## Back to wherever it was asked from
static func back(h: Hud) -> void:
	if h.main.screen != "play": h.shut()
	elif h.main.ended: h.ending()
	else: h.menu()
static func head(h: Hud, v: VBoxContainer, n: int, d: Dictionary) -> void:
	var b := h.box(false, 12); v.add_child(b); var c := h.box(true, -2); h.grow(c); b.add_child(c); c.add_child(h.fold(h.text("Mission %d. %s" % [Quest.number(n), Quest.CHAPTERS[Quest.chapter(n)]], 15, Hud.SOFT, h.bold_font))); c.add_child(h.fold(h.text(d.name, 29, Hud.INK, h.head_font))); b.add_child(h.pic("king", 76))
## The three stars and what each is for
static func wants(h: Hud, v: VBoxContainer, d: Dictionary, have: int) -> void:
	var g := h.box(true, 5); v.add_child(g); var first := ". ".join(d.goal.map(func(q): return Quest.words(q))); if d.has("by"): first += ". In %d days" % d.by
	for q in [[first, 1], [". ".join(d.bonus.map(func(x): return Quest.words(x))), 2], [". ".join(d.star.map(func(x): return Quest.words(x))), 4]]:
		var r := h.box(false, 8); g.add_child(r); var s := h.pic("istar", 22); s.modulate = Color.WHITE if have & q[1] else Color(0.35, 0.33, 0.30, 0.85); s.size_flags_vertical = Control.SIZE_SHRINK_BEGIN; r.add_child(s); r.add_child(h.grow(h.fold(h.text(q[0] + ".", 17, Hud.INK, h.bold_font))))
	if d.has("rule"): g.add_child(h.fold(h.text(d.rule, 16, Hud.ALARM)))

func _input(e: InputEvent) -> void:
	if hud.modal and is_instance_valid(hud.modal): pull = false; return
	if e is InputEventMouseButton:
		if e.button_index == MOUSE_BUTTON_LEFT:
			if e.pressed: pull = true; moved = false; from = e.position; was = at; fling = 0.0; last = along(from)
			else: pull = false
		elif e.pressed and e.button_index in [MOUSE_BUTTON_WHEEL_DOWN, MOUSE_BUTTON_WHEEL_RIGHT]: goal = clampf((at if goal < 0 else goal) + 90.0, 0.0, reach())
		elif e.pressed and e.button_index in [MOUSE_BUTTON_WHEEL_UP, MOUSE_BUTTON_WHEEL_LEFT]: goal = clampf((at if goal < 0 else goal) - 90.0, 0.0, reach())
	elif e is InputEventMouseMotion and pull:
		if e.position.distance_to(from) > 9.0: moved = true
		if moved: goal = -1.0; at = clampf(was - along(e.position - from), 0.0, reach()); fling = lerpf(fling, last - along(e.position), 0.5); last = along(e.position); _move()
	elif e is InputEventPanGesture: goal = -1.0; at = clampf(at + (e.delta.x + e.delta.y) * 14.0, 0.0, reach()); _move()
func _move() -> void:
	land.position = Vector2(0, -at) if hud.tall else Vector2(-at, 0); land.queue_redraw(); queue_redraw()
	var c := clampi(int((at + (hud.H if hud.tall else hud.W) * 0.5) / span()), 0, 5); if hud.tall: c = 5 - c
	for i in tabs.size(): tabs[i].modulate = Color(1.5, 1.35, 1.0) if i == c else Color.WHITE
func _process(d: float) -> void:
	t += d; land.queue_redraw()
	if goal >= 0.0: at = lerpf(at, goal, minf(1.0, d * 7.0)); _move(); if absf(at - goal) < 0.6: goal = -1.0
	elif not pull and absf(fling) > 0.3: at = clampf(at + fling, 0.0, reach()); fling *= pow(0.04, d); _move()
func _draw() -> void: draw_rect(Rect2(Vector2.ZERO, size), Color(0.60, 0.51, 0.37))
func _land() -> void:
	var k := land; var lo := at - 160.0; var hi := at + (hud.H if hud.tall else hud.W) + 160.0; var ink := Hud.QUILL
	for c in 6:
		var o := Vector2(0, size_.y * (5 - c)) if hud.tall else Vector2(size_.x * c, 0); if along(o) > hi or along(o) + span() < lo: continue
		k.draw_rect(Rect2(o, size_), LAND[c]); k.draw_texture_rect(Hud.Chart.paper(), Rect2(o, size_), false, Color(1, 1, 1, 0.55))
		var e := PackedVector2Array(); for i in 41: var f := i / 40.0; var w := sin(f * 17.0 + c * 2.0) * 9.0 + sin(f * 41.0 + c) * 4.0; e.append(o + (Vector2(f * size_.x, w) if hud.tall else Vector2(w, f * size_.y)))
		if c < 5 and hud.tall or c > 0 and not hud.tall: k.draw_polyline(e, Color(ink, 0.7), 2.0, true); k.draw_dashed_line(e[0], e[40], Color(0.5, 0.12, 0.08, 0.5), 2.0, 9.0)
		var q := Ledger.chapter(c); var there := Quest.has(Quest.FIRST + c * 10); var head_ := "%s.  %s" % [Quest.ROMAN[c], Quest.CHAPTERS[c]]; var z := 26 if low() else (34 if hud.W > 520 else 27); var w_ := hud.head_font.get_string_size(head_, HORIZONTAL_ALIGNMENT_LEFT, -1, z).x
		var y := heading(c)
		k.draw_string(hud.head_font, y - Vector2(w_ * 0.5, 0), head_, HORIZONTAL_ALIGNMENT_LEFT, -1, z, Color(ink, 0.92))
		var s := "%d of 10 won     %d of 30 stars" % q if there else "The mapmaker is still drawing this one"; if there and q[0] == 10: s = "Finished     %d of 30 stars" % q[1]
		var sw := hud.bold_font.get_string_size(s, HORIZONTAL_ALIGNMENT_LEFT, -1, 16).x; k.draw_string(hud.bold_font, y + Vector2(-sw * 0.5, 22), s, HORIZONTAL_ALIGNMENT_LEFT, -1, 16, Color(ink, 0.75))
	for i in pts.size() - 1:
		if maxf(along(pts[i]), along(pts[i + 1])) < lo or minf(along(pts[i]), along(pts[i + 1])) > hi: continue
		var on := Ledger.open(Quest.FIRST + i + 1); var a: Vector2 = pts[i]
		for j in range(1, 17):
			var b: Vector2 = pts[i].cubic_interpolate(pts[i + 1], pts[maxi(i - 1, 0)], pts[mini(i + 2, pts.size() - 1)], j / 16.0)
			if j % 2: k.draw_line(a, b, Color(0.48, 0.12, 0.08) if on else Color(ink, 0.35), 3.0, true)
			a = b
	for b in bits: if along(b[0]) > lo and along(b[0]) < hi: _bit(k, b[0], b[1], b[2] * 11.0, b[3], ink)
	for i in Quest.ALL:
		var p: Vector2 = pts[i]; if along(p) < lo or along(p) > hi: continue
		var n := Quest.FIRST + i; var big := 42.0 if i % 10 == 9 else 34.0
		if not Quest.has(n): k.draw_circle(p, big * 0.55, Color(ink, 0.10), true, -1, true); k.draw_arc(p, big * 0.55, 0, TAU, 28, Color(ink, 0.35), 1.5, true); continue
		if i == here: k.draw_arc(p, big + 8 + 3 * sin(t * 2.4), 0, TAU, 40, Color(0.48, 0.12, 0.08, 0.7), 2.5, true)
		var s: int = Ledger.of(n).get("s", 0)
		if Ledger.open(n): for j in 3: _star(k, p + Vector2((j - 1) * 19.0, big + 8.0 + (0.0 if j != 1 else 3.0)), 8.5, s & [1, 2, 4][j] != 0, ink)
static func _star(k: CanvasItem, p: Vector2, r: float, on: bool, ink: Color) -> void:
	var a := PackedVector2Array(); for i in 11: a.append(p + Vector2.from_angle(-PI * 0.5 + i * PI / 5.0) * (r if i % 2 == 0 else r * 0.45))
	var body := a.slice(0, 10); k.draw_colored_polygon(body, Color(0.85, 0.60, 0.13) if on else Color(0.93, 0.87, 0.72, 0.8)); k.draw_polyline(a, Color(ink, 0.85), 1.3, true)
## What grows there: woods, then farms, then dead trees, then castles, then snow, then flags
func _bit(k: CanvasItem, p: Vector2, w: int, z: float, c: int, ink: Color) -> void:
	var ic := Color(ink, 0.55); var line := func(a: Array, f := 1.4) -> void: k.draw_polyline(PackedVector2Array(a.map(func(q): return p + q * z)), Color(ink, 0.55), f, true)
	if w == 0:
		line.call([Vector2(-1.5, 0.6), Vector2(-0.4, -0.8), Vector2(0.1, 0), Vector2(0.6, -0.5), Vector2(1.6, 0.6)], 1.6); if c == 4: line.call([Vector2(-0.8, -0.3), Vector2(-0.5, -0.1), Vector2(-0.3, -0.4), Vector2(-0.05, -0.2)])
		return
	if c == 2 or c == 4 and w < 4: line.call([Vector2(0, 0.8), Vector2(0, -0.2), Vector2(-0.6, -0.9)]); line.call([Vector2(0, -0.2), Vector2(0.5, -1.0)]); line.call([Vector2(0, 0.1), Vector2(0.6, -0.2)]); return
	if w < 3: line.call([Vector2(-0.5, 0.5), Vector2(0, -1), Vector2(0.5, 0.5), Vector2(-0.5, 0.5)]); return
	if c == 1 and w < 6: for j in 4: line.call([Vector2(-1.2 + j * 0.7, 0.5), Vector2(-0.8 + j * 0.7, -0.5)]); return
	if c in [3, 5] and w < 6:
		line.call([Vector2(-0.8, 0.8), Vector2(-0.8, -0.6), Vector2(-0.4, -0.6), Vector2(-0.4, -0.3), Vector2(0, -0.3), Vector2(0, -0.6), Vector2(0.4, -0.6), Vector2(0.4, 0.8), Vector2(-0.8, 0.8)])
		if c == 5: line.call([Vector2(0.4, -0.6), Vector2(0.4, -1.8), Vector2(1.2, -1.5), Vector2(0.4, -1.2)])
		return
	k.draw_line(p, p + Vector2(0, z * 0.7), ic, 1.6, true); k.draw_arc(p + Vector2(0, -z * 0.35), z * 0.62, 0, TAU, 14, ic, 1.3, true)
