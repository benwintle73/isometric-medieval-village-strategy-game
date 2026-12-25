class_name Overlay
extends Control
## Ink drawn over the world: rings, flags, speech, wounds, cursors.

var main
var bubbles: Array = []
var floats: Array = []
var drag_from := Vector2.ZERO
var dragging := false
var hover_label := ""
var hover_bad := false
var clock := 0.0

func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE

func say(id: int, text: String, key: String) -> void:
	for b in bubbles:
		if b.id == id: bubbles.erase(b); break
	if bubbles.size() > 5: bubbles.pop_front()
	bubbles.append({"id": id, "text": text, "t": 2.6 + text.length() * 0.045, "age": 0.0, "hot": key in ["flee", "hurt", "bell", "brave", "poor", "bare"]})

func float_text(p: Vector2, text: String, col: Color) -> void:
	floats.append({"p": p, "t": 0.0, "text": text, "c": col})

func _process(dt: float) -> void:
	clock += dt
	for b in bubbles: b.t -= dt; b.age += dt
	bubbles = bubbles.filter(func(b): return b.t > 0)
	for f in floats: f.t += dt
	floats = floats.filter(func(f): return f.t < 1.4)
	queue_redraw()

func _ring(c: Vector3, r: float, col: Color, w := 2.0, dash := false) -> void:
	var W: World = main.world
	var pts := PackedVector2Array()
	for i in 29:
		var a := TAU * i / 28.0 + (clock * 0.4 if dash else 0.0)
		pts.append(W.screen_of(c + Vector3(cos(a) * r, 0.03, sin(a) * r)))
	if dash:
		for i in range(0, 28, 2): draw_line(pts[i], pts[i + 1], col, w, true)
	else:
		draw_polyline(pts, col, w, true)

func _rect3(b, col: Color, w := 2.5) -> void:
	var W: World = main.world
	var p := [Vector3(b.tile.x, 0.05, b.tile.y), Vector3(b.tile.x + b.w, 0.05, b.tile.y), Vector3(b.tile.x + b.w, 0.05, b.tile.y + b.h), Vector3(b.tile.x, 0.05, b.tile.y + b.h)]
	var pts := PackedVector2Array()
	for q in p: pts.append(W.screen_of(q))
	pts.append(pts[0])
	draw_polyline(pts, col, w, true)

func _text(p: Vector2, s: String, size: int, col: Color, center := true, font: Font = null) -> void:
	var f: Font = font if font else Style.bold
	var w := f.get_string_size(s, HORIZONTAL_ALIGNMENT_LEFT, -1, size).x
	var o := p - Vector2(w * 0.5 if center else 0.0, 0)
	draw_string_outline(f, o, s, HORIZONTAL_ALIGNMENT_LEFT, -1, size, 6, Color(Style.PAPER, 0.92))
	draw_string(f, o, s, HORIZONTAL_ALIGNMENT_LEFT, -1, size, col)

func _draw() -> void:
	if main == null or main.sim == null or not main.playing: return
	var W: World = main.world
	var sim: Sim = main.sim
	var u := 17.0 / W.zoom
	# fields that need reading: a small tally over each
	for b in sim.buildings:
		if not b.known: continue
		var c := W.center3(b)
		if b.type == "field":
			var ripe := 0; var sown := 0; var g := 0.0; var sheaf := 0
			for p in b.plots:
				if p.s == "ripe": ripe += 1
				elif p.s == "sheaf": sheaf += 1
				elif p.s == "sown": sown += 1; g += p.g
			if ripe + sheaf > 0 or main.sel_building == b.id or main.hover_building == b.id:
				var s := ""
				if ripe: s = "%d ripe" % ripe
				if sheaf: s += (", " if s else "") + "%d cut" % sheaf
				if sown: s += (", " if s else "") + "%d growing, %d%%" % [sown, int(100 * g / sown)]
				if s == "": s = "bare"
				_text(W.screen_of(c + Vector3(-b.w * 0.5, 0.5, -b.h * 0.5)), s, 16, Style.GOLD.darkened(0.35) if ripe else Style.FADED)
		elif not b.done and b.approved:
			var pr: float = b.work / maxf(Defs.BUILDINGS[b.type].work, 1)
			var p := W.screen_of(c + Vector3(0, 0.2, 0)) + Vector2(-30, 10)
			draw_rect(Rect2(p, Vector2(60, 8)), Style.PAPER2)
			draw_rect(Rect2(p, Vector2(60 * pr, 8)), Style.GOLD)
			draw_rect(Rect2(p, Vector2(60, 8)), Style.INK, false, 1.5)
			if b.timber < Defs.BUILDINGS[b.type].timber:
				_text(p + Vector2(30, 24), "%d/%d timber" % [b.timber, Defs.BUILDINGS[b.type].timber], 14, Style.FADED)
		elif b.done and b.hp < Defs.BUILDINGS[b.type].hp - 1:
			var p := W.screen_of(c + Vector3(0, 2.4 if b.type == "barn" else 1.8, 0)) + Vector2(-32, 0)
			var k: float = b.hp / Defs.BUILDINGS[b.type].hp
			draw_rect(Rect2(p, Vector2(64, 8)), Color(0.4, 0.2, 0.15))
			draw_rect(Rect2(p, Vector2(64 * k, 8)), Style.RED if k < 0.5 else Style.GOLD)
			draw_rect(Rect2(p, Vector2(64, 8)), Style.INK, false, 1.5)
		if main.sel_building == b.id: _rect3(b, Style.PAPER, 4.0); _rect3(b, Style.GOLD, 2.0)
		elif main.hover_building == b.id: _rect3(b, Color(Style.PAPER, 0.8), 2.0)
	# people
	for v in sim.villagers:
		if not v.alive: continue
		var sel: bool = v.id in main.selection
		var foot := W.to3(v.pos)
		var a: Actor = W.actors.get(v.id)
		if a: foot = a.position
		if v.inside >= 0:
			if sel:
				var b := sim.building(v.inside)
				if b: _ring(W.center3(b), 1.4, Style.GOLD, 2.0, true)
			continue
		if a == null: continue
		var top := W.screen_of(foot + Vector3(0, 1.28 * a.sc, 0))
		if sel:
			_ring(foot, 0.42, Style.PAPER, 4.5)
			_ring(foot, 0.42, Style.GOLD, 2.2)
			_flag(v, foot)
		elif main.hover_villager == v.id: _ring(foot, 0.42, Style.PAPER, 2.5)
		if not v.order.is_empty():
			# a pennant marks anyone under orders
			var q := top + Vector2(0, -14)
			draw_line(q + Vector2(0, 12), q + Vector2(0, -8), Style.INK, 2.5, true)
			var wv := sin(clock * 5.0) * 1.5
			var tri := PackedVector2Array([q + Vector2(1, -8), q + Vector2(15, -4 + wv), q + Vector2(1, 1)])
			draw_colored_polygon(tri, Style.RED)
			tri.append(tri[0])
			draw_polyline(tri, Style.INK, 1.5, true)
		if v.health < 99 and (sel or v.health < 80 or v.hit_t > 0):
			var p := top + Vector2(-19, 0)
			draw_rect(Rect2(p, Vector2(38, 6)), Color(0.4, 0.2, 0.15))
			draw_rect(Rect2(p, Vector2(38 * v.health / 100.0, 6)), Style.RED if v.health < 45 else Style.GREEN)
			draw_rect(Rect2(p, Vector2(38, 6)), Style.INK, false, 1.2)
		elif v.hunger_why != "" and fmod(clock, 1.6) < 1.1:
			_bowl(top + Vector2(0, 0), v.hunger_why)
		if sel or main.hover_villager == v.id:
			_text(W.screen_of(foot) + Vector2(0, 22), v.name, 16, Style.INK)
	for c in sim.creatures:
		var a: Actor = W.beasts.get(c.id)
		if a == null or not a.visible: continue
		var k: float = c.hp / Defs.CREATURES[c.type].hp
		if k < 0.99:
			var p := W.screen_of(a.position + Vector3(0, 2.4 if c.type == "grubbock" else 1.1, 0)) + Vector2(-20, 0)
			draw_rect(Rect2(p, Vector2(40, 6)), Color(0.2, 0.15, 0.15))
			draw_rect(Rect2(p, Vector2(40 * k, 6)), Color(0.55, 0.62, 0.25))
			draw_rect(Rect2(p, Vector2(40, 6)), Style.INK, false, 1.2)
		_ring(a.position, 0.95 if c.type == "grubbock" else 0.5, Color(Style.RED, 0.85), 2.0, true)
	_edge_warnings()
	for f in floats:
		var p := W.screen_of(Vector3(f.p.x, 1.1 + f.t * 0.9, f.p.y))
		_text(p, f.text, 16, Color(f.c, clampf(2.4 - f.t * 1.8, 0, 1)))
	for b in bubbles: _bubble(b)
	if dragging:
		var r := Rect2(drag_from, get_global_mouse_position() - drag_from).abs()
		draw_rect(r, Color(Style.GOLD, 0.12))
		draw_rect(r, Style.INK, false, 3.0)
		draw_rect(r, Style.PAPER, false, 1.5)
	if hover_label != "":
		var m := get_global_mouse_position() + Vector2(20, 26)
		var w := Style.bold.get_string_size(hover_label, HORIZONTAL_ALIGNMENT_LEFT, -1, 16).x
		m.x = minf(m.x, size.x - w - 20)
		m.y = minf(m.y, size.y - 24)
		var sb := Style.box(Style.PAPER if not hover_bad else Color(0.97, 0.82, 0.74), Style.INK, 2, 4, 8)
		draw_style_box(sb, Rect2(m - Vector2(8, 17), Vector2(w + 16, 24)))
		draw_string(Style.bold, m, hover_label, HORIZONTAL_ALIGNMENT_LEFT, -1, 16, Style.RED if hover_bad else Style.INK)

func _flag(v, foot: Vector3) -> void:
	# where this person is headed
	if v.path.is_empty(): return
	var W: World = main.world
	var last := W.screen_of(foot)
	var col := Color(Style.RED if not v.order.is_empty() else Style.INK, 0.55)
	var n := 0
	for p in v.path:
		var q := W.screen_of(W.to3(p))
		if n % 2 == 0: draw_line(last, q, col, 2.0, true)
		last = q
		n += 1
	draw_circle(last, 5, Style.PAPER, true, -1, true)
	draw_circle(last, 3.5, col, true, -1, true)

func _bowl(p: Vector2, why: String) -> void:
	var c := p + Vector2(0, -12)
	draw_circle(c, 13, Style.PAPER, true, -1, true)
	draw_arc(c, 13, 0, TAU, 24, Style.RED, 2.0, true)
	draw_arc(c + Vector2(0, -1), 7, 0, PI, 12, Style.INK, 2.5, true)
	draw_line(c + Vector2(-8, -1), c + Vector2(8, -1), Style.INK, 2.0)
	if why == "poor":
		draw_circle(c + Vector2(9, -9), 6, Style.GOLD, true, -1, true)
		draw_line(c + Vector2(4, -4), c + Vector2(14, -14), Style.RED, 2.0, true)

func _bubble(b: Dictionary) -> void:
	var v = main.sim.villager(b.id)
	if v == null or not v.alive or v.inside >= 0: return
	var a: Actor = main.world.actors.get(b.id)
	if a == null: return
	var p: Vector2 = main.world.screen_of(a.position + Vector3(0, 1.45 * a.sc, 0))
	if not Rect2(Vector2.ZERO, size).grow(30).has_point(p): return
	var fs := 17
	var f := Style.ital
	var w := minf(210.0, f.get_string_size(b.text, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x)
	var sz := f.get_multiline_string_size(b.text, HORIZONTAL_ALIGNMENT_CENTER, w + 4, fs)
	var k := clampf(b.age * 7.0, 0.0, 1.0) * clampf(b.t * 4.0, 0, 1)
	var r := Rect2(p + Vector2(-sz.x * 0.5 - 11, -sz.y - 26), sz + Vector2(22, 11))
	r.position.x = clampf(r.position.x, 6, size.x - r.size.x - 6)
	r.position.y = maxf(r.position.y, 70)
	var paper := Color(0.99, 0.97, 0.90, k)
	var ink := Color(Style.RED if b.hot else Style.INK, k)
	var tail := PackedVector2Array([Vector2(p.x - 7, r.end.y - 2), Vector2(p.x + 6, r.end.y - 2), Vector2(p.x, r.end.y + 11)])
	var sb := Style.box(paper, ink, 2, 10, 6)
	draw_style_box(sb, r)
	draw_colored_polygon(tail, paper)
	draw_line(tail[0] + Vector2(0, 1), tail[2], ink, 2.0, true)
	draw_line(tail[1] + Vector2(0, 1), tail[2], ink, 2.0, true)
	draw_multiline_string(f, r.position + Vector2(9, 5 + f.get_ascent(fs)), b.text, HORIZONTAL_ALIGNMENT_CENTER, sz.x + 4, fs, -1, Color(Style.INK, k))

func _edge_warnings() -> void:
	# arrows at the edge of the page for creatures nobody is looking at
	var W: World = main.world
	var inner := Rect2(Vector2(60, 100), size - Vector2(120, 270))
	var done: Array = []
	for c in main.sim.creatures:
		var a: Actor = W.beasts.get(c.id)
		if a == null or not a.visible: continue
		var p := W.screen_of(a.position)
		if inner.grow(40).has_point(p): continue
		var mid := inner.get_center()
		var d := p - mid
		var s := minf(inner.size.x * 0.5 / maxf(absf(d.x), 1), inner.size.y * 0.5 / maxf(absf(d.y), 1))
		var q := mid + d * s
		if done.any(func(o): return o.distance_to(q) < 40): continue
		done.append(q)
		var n := d.normalized()
		var tri := PackedVector2Array([q + n * 20, q + n.orthogonal() * 12, q - n.orthogonal() * 12])
		draw_colored_polygon(tri, Style.RED)
		tri.append(tri[0])
		draw_polyline(tri, Style.PAPER, 2.0, true)
