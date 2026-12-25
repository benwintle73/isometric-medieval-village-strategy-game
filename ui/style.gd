class_name Style
## Paper, ink and three typefaces.

const PAPER := Color(0.965, 0.915, 0.795)
const PAPER2 := Color(0.925, 0.855, 0.705)
const INK := Color(0.23, 0.15, 0.11)
const FADED := Color(0.42, 0.32, 0.24)
const RED := Color(0.70, 0.18, 0.13)
const GREEN := Color(0.27, 0.44, 0.17)
const GOLD := Color(0.78, 0.55, 0.14)
const BLUE := Color(0.20, 0.38, 0.50)
static var body: FontVariation
static var bold: FontVariation
static var head: Font
static var ital: Font
static var theme: Theme

static func box(bg: Color, border := INK, bw := 2, rad := 6, pad := 8) -> StyleBoxFlat:
	var s := StyleBoxFlat.new()
	s.bg_color = bg
	s.border_color = border
	s.set_border_width_all(bw)
	s.set_corner_radius_all(rad)
	s.content_margin_left = pad; s.content_margin_right = pad
	s.content_margin_top = pad * 0.45; s.content_margin_bottom = pad * 0.45
	s.anti_aliasing = true
	return s

static func build() -> Theme:
	if theme: return theme
	body = FontVariation.new()
	body.base_font = load("res://assets/fonts/Alegreya.ttf")
	body.variation_opentype = {"wght": 520}
	body.opentype_features = {"lnum": 1}
	bold = FontVariation.new()
	bold.base_font = body.base_font
	bold.variation_opentype = {"wght": 760}
	bold.opentype_features = {"lnum": 1}
	head = load("res://assets/fonts/IMFeENsc28P.ttf")
	ital = load("res://assets/fonts/IMFeENit28P.ttf")
	var t := Theme.new()
	t.default_font = body
	t.default_font_size = 17
	t.set_color("font_color", "Label", INK)
	t.set_constant("line_spacing", "Label", -2)
	t.set_stylebox("normal", "Button", box(PAPER2, INK, 2, 5, 10))
	t.set_stylebox("hover", "Button", box(Color(0.99, 0.93, 0.74), INK, 2, 5, 10))
	t.set_stylebox("pressed", "Button", box(Color(0.80, 0.66, 0.42), INK, 2, 5, 10))
	t.set_stylebox("disabled", "Button", box(Color(0.88, 0.83, 0.72), Color(0.6, 0.52, 0.42), 1, 5, 10))
	var foc := box(Color(0, 0, 0, 0), GOLD, 2, 6, 10)
	t.set_stylebox("focus", "Button", foc)
	for c in ["font_color", "font_hover_color", "font_pressed_color", "font_focus_color", "font_hover_pressed_color"]: t.set_color(c, "Button", INK)
	t.set_color("font_disabled_color", "Button", Color(0.55, 0.47, 0.38))
	t.set_stylebox("panel", "TooltipPanel", box(Color(0.99, 0.96, 0.86), INK, 2, 4, 10))
	t.set_color("font_color", "TooltipLabel", INK)
	t.set_font_size("font_size", "TooltipLabel", 16)
	for k in ["HSlider"]:
		t.set_stylebox("slider", k, box(Color(0.78, 0.68, 0.50), INK, 1, 4, 4))
		t.set_stylebox("grabber_area", k, box(GOLD, INK, 1, 4, 4))
		t.set_stylebox("grabber_area_highlight", k, box(GOLD, INK, 1, 4, 4))
	t.set_color("font_color", "CheckButton", INK)
	for c in ["font_hover_color", "font_pressed_color", "font_focus_color", "font_hover_pressed_color"]: t.set_color(c, "CheckButton", INK)
	for st in ["normal", "hover", "pressed", "hover_pressed", "focus"]: t.set_stylebox(st, "CheckButton", StyleBoxEmpty.new())
	theme = t
	return t

static func label(text: String, size := 17, col := INK, font: Font = null, wrap := false) -> Label:
	var l := Label.new()
	l.text = text
	l.add_theme_font_size_override("font_size", size)
	l.add_theme_color_override("font_color", col)
	if font: l.add_theme_font_override("font", font)
	if wrap: l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return l

static func button(text: String, tip := "", size := 16) -> Button:
	var b := Button.new()
	b.text = text
	b.tooltip_text = tip
	b.focus_mode = Control.FOCUS_NONE
	b.add_theme_font_size_override("font_size", size)
	return b

## A torn-edged sheet with a pen-drawn border.
class Paper extends PanelContainer:
	var tint := PAPER
	var edge := INK
	var pad := 14
	func _init(p := 14) -> void:
		pad = p
		var e := StyleBoxEmpty.new()
		e.content_margin_left = p; e.content_margin_right = p
		e.content_margin_top = p * 0.75; e.content_margin_bottom = p * 0.75
		add_theme_stylebox_override("panel", e)
		mouse_filter = Control.MOUSE_FILTER_STOP
	func _notification(w: int) -> void:
		if w == NOTIFICATION_RESIZED: queue_redraw()
	func _draw() -> void:
		var pts := _edge(0.0, 1.6)
		var sh := PackedVector2Array()
		for q in pts: sh.append(q + Vector2(3, 5))
		draw_colored_polygon(sh, Color(0.10, 0.05, 0.02, 0.28))
		draw_colored_polygon(pts, tint)
		var a := pts.duplicate(); a.append(a[0])
		draw_polyline(a, edge, 2.2, true)
		var b := _edge(5.0, 0.7); b.append(b[0])
		draw_polyline(b, Color(edge, 0.35), 1.0, true)
	func _edge(inset: float, amp: float) -> PackedVector2Array:
		var o := PackedVector2Array()
		var r := Rect2(Vector2.ZERO, size).grow(-inset - 1.0)
		var c := [r.position, Vector2(r.end.x, r.position.y), r.end, Vector2(r.position.x, r.end.y)]
		for i in 4:
			var p: Vector2 = c[i]
			var q: Vector2 = c[(i + 1) % 4]
			var n := maxi(2, int(p.distance_to(q) / 34.0))
			var nr := (q - p).normalized().orthogonal()
			for j in n:
				var w := sin((i * 31.7 + j * 12.9 + size.x * 0.01) * 4.37) * amp
				o.append(p.lerp(q, float(j) / n) + nr * (w if j > 0 else 0.0))
		return o

class Bar extends Control:
	var value := 1.0
	var col := GREEN
	func _init(c: Color, h := 9.0) -> void:
		col = c
		custom_minimum_size = Vector2(60, h)
		size_flags_horizontal = Control.SIZE_EXPAND_FILL
		size_flags_vertical = Control.SIZE_SHRINK_CENTER
		mouse_filter = Control.MOUSE_FILTER_PASS
	func put(v: float) -> void:
		if absf(v - value) > 0.004:
			value = v
			queue_redraw()
	func _draw() -> void:
		draw_rect(Rect2(Vector2.ZERO, size), Color(0.80, 0.71, 0.55))
		draw_rect(Rect2(Vector2.ZERO, Vector2(size.x * clampf(value, 0, 1), size.y)), col if value > 0.28 else RED)
		draw_rect(Rect2(Vector2.ZERO, size), INK, false, 1.2)
