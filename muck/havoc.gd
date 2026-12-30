class_name Havoc
## Everything there is to press in Havoc Mode: the way in, the neighbours, and what is to be done about them.
## It draws on the same boards as the rest of the buttons, and asks for things by the same names.
const MODES := [["conquest", "Conquest", "Beat them, or befriend them. The last one with nobody left to answer to wins."], ["wealth", "Riches", "Be worth 7,500 gold and hang on to it for three minutes while everybody tries to stop you."], ["sandbox", "No end", "Nobody wins. It just goes on."]]
const SKILL := ["Easy", "Normal", "Hard"]
const FOOD := {"gold": ["gold", "icoin"], "wood": ["wood", "iwood"], "stone": ["stone", "istone"], "meals": ["food", "iegg"], "any": ["Anything", "ijobs"]}
const FACE := {"raid": "iwood", "rustle": "pasture", "sabotage": "iflame", "spy": "ieye", "attack": "isword", "guard": "tower", "hold": "istar", "scout": "ieye", "camp": "isword", "trade": "icoin"}
static var want := {"mode": "conquest", "seats": 4, "skill": 1, "fill": true, "open": false}
static var page := "door"        # door, solo, make, join, and once there is a lobby, that
static var tab := 0
static var told := ""
static var going := {}           # the party being put together

# ------------------------------------------------------------------ the way in

static func door(h: Hud) -> void:
	var net: Net = h.main.net
	h.clear(); h.size_up(); h.cloud_mark(); var shade := ColorRect.new(); shade.color = Color(0.03, 0.02, 0.02, 0.45); shade.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT); shade.mouse_filter = Control.MOUSE_FILTER_IGNORE; h.root.add_child(shade)
	if net.lobby.size() and net.mirror != null and not (net.how == "here"): _lobby(h, net); return
	if net.how != "": _wait(h, net); return
	match page:
		"solo", "make": _setup(h, net)
		_: _door(h, net)
static func _door(h: Hud, net: Net) -> void:
	var v := h._modal(480, [h.button("Back", Hud.PAPER, func(): h.main.ui("title"), "", 18)]); v.add_child(h.text("Havoc Mode", 32, Hud.INK, h.head_font))
	v.add_child(h.fold(h.text("Build your village. Protect your people. Plunder your neighbours.", 17, Hud.SOFT)))
	var r := h.box(false, 8); v.add_child(r)
	for q in [["name_", "Your name", 16], ["place_", "Your village", 18]]:
		var b := h.button("", Hud.PAPER, func(): h.main.ask(q[1], net.get(q[0]), q[2], func(t: String): net.set(q[0], Room.clean(t, q[2], "")); net.keep(); door(h)), "", 17, Vector2(10, 8)); h.grow(b); b.custom_minimum_size.y = 58; r.add_child(b)
		var c := h.box(true, -3); c.set_anchors_preset(Control.PRESET_FULL_RECT); c.alignment = BoxContainer.ALIGNMENT_CENTER; b.add_child(c)
		var a := h.text(q[1], 13, Hud.SOFT); var t := h.text(net.get(q[0]) if net.get(q[0]) != "" else "Tap to choose" if h.main.touch else "Click to choose", 17, Hud.INK, h.head_font)
		for l in [a, t]: l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER; l.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS; c.add_child(l)
	if told != "": v.add_child(h.fold(h.text(told, 16, Hud.ALARM, h.bold_font)))
	if net.resumable(): v.add_child(h.button("Back to your last game", Hud.GREEN, func(): told = ""; net.resume(); door(h), "", 20))
	for q in [["Play the computers", "Just you and up to seven of them.", Hud.GREEN, func(): page = "solo"; door(h)], ["Play with friends", "Make a game and send them the code.", Hud.BLUE, func(): page = "make"; want.open = false; door(h)], ["I have a code", "Somebody has made one already.", Hud.PAPER, func(): h.main.ask("The code", "", 5, func(t: String): _join(h, t))], ["Find me a game", "With whoever is about. If nobody is, you start one.", Hud.PLUM, func(): told = ""; net.look(); door(h)]]:
		var b := h.button("", q[2], q[3], "", 18, Vector2(12, 8)); b.custom_minimum_size.y = 58; v.add_child(b); var c := h.box(true, -3); c.set_anchors_preset(Control.PRESET_FULL_RECT); c.alignment = BoxContainer.ALIGNMENT_CENTER; b.add_child(c)
		for l in [h.text(q[0], 20, Hud.INK, h.head_font), h.text(q[1], 14, Color(Hud.INK, 0.8))]: l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER; c.add_child(l)
static func _join(h: Hud, t: String) -> void:
	var c := ""; for x in t.to_upper(): if x in Room.ABC: c += x
	if c.length() != 5: told = "A code has five letters and numbers." if t != "" else ""; door(h); return
	told = ""; h.main.net.join(c); door(h)
static func _wait(h: Hud, net: Net) -> void:
	var v := h._modal(400, [h.button("Give up", Hud.PAPER, func(): net.leave(); door(h), "", 18)])
	v.add_child(h.text("One moment", 28, Hud.INK, h.head_font)); v.add_child(h.fold(h.text({"look": "Looking for somebody to annoy."}.get(net.want.get("c", ""), "Knocking at %s." % net.code if net.code != "" and net.room == null else "Putting the fences up."), 17, Hud.INK)))
	if told != "": v.add_child(h.fold(h.text(told, 16, Hud.ALARM, h.bold_font)))
static func _rules(h: Hud, v: Control, now: Dictionary, mine: bool, put: Callable, solo: bool) -> void:
	var at := 0; for i in MODES.size(): if MODES[i][0] == now.mode: at = i
	if mine: v.add_child(h.seg(MODES.map(func(m): return m[1]), at, func(i): put.call({"mode": MODES[i][0]}), Hud.GREEN))
	v.add_child(h.fold(h.text(("" if mine else MODES[at][1] + ". ") + MODES[at][2], 15, Hud.SOFT)))
	if not mine: v.add_child(h.text("%d villages%s" % [now.seats, ", computers in the empty ones" if now.fill else ""], 16, Hud.INK)); return
	v.add_child(_step(h, "Villages", now.seats, 2, 8, func(n): put.call({"seats": n})))
	if not solo: v.add_child(_tick(h, "Computers take empty villages", now.fill, func(on): put.call({"fill": on}))); v.add_child(_tick(h, "Strangers can join", now.open, func(on): put.call({"open": on})))
	if solo or now.fill: v.add_child(h.text("Computers", 16, Hud.SOFT)); v.add_child(h.seg(SKILL, now.skill, func(i): put.call({"skill": i}), Hud.GOLD))
static func _step(h: Hud, s: String, n: int, lo: int, hi: int, f: Callable) -> Control:
	var r := h.box(false, 8); r.add_child(h.grow(h.text(s, 18, Hud.INK, h.bold_font)))
	var a := h.button("−", Hud.PAPER, func(): f.call(n - 1), "", 22, Vector2(18, 4)); var b := h.button("+", Hud.PAPER, func(): f.call(n + 1), "", 22, Vector2(18, 4)); a.disabled = n <= lo; b.disabled = n >= hi
	var l := h.text(str(n), 24, Hud.INK, h.head_font); l.custom_minimum_size.x = 40; l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	for c in [a, l, b]: r.add_child(c)
	return r
static func _tick(h: Hud, s: String, on: bool, f: Callable) -> Control: var r := h.box(false, 8); r.add_child(h.grow(h.fold(h.text(s, 17, Hud.INK)))); var b := h.button("Yes" if on else "No", Hud.GREEN if on else Hud.PAPER, func(): f.call(not on), "", 17, Vector2(16, 6)); b.custom_minimum_size.x = 70; r.add_child(b); return r
static func _setup(h: Hud, net: Net) -> void:
	var solo := page == "solo"
	var v := h._modal(480, [h.button("Back", Hud.PAPER, func(): page = "door"; door(h), "", 18), h.button("Start" if solo else "Make it", Hud.GREEN, func(): told = ""; (net.solo if solo else net.make).call(want.duplicate()); door(h), "", 21)])
	v.add_child(h.text("Against the computers" if solo else "Play with friends", 28, Hud.INK, h.head_font))
	_rules(h, v, want, true, func(d): want.merge(d, true); door(h), solo)
	if not solo: v.add_child(h.fold(h.text("The game runs on this device, so keep it open and awake. If it goes to sleep everybody waits until it is back.", 15, Hud.SOFT)))
static func _lobby(h: Hud, net: Net) -> void:
	var l: Dictionary = net.lobby; var mine: bool = l.get("me", 1) == 0; var foot := [h.button("Leave", Hud.PAPER, func(): net.leave(true); page = "door"; door(h), "", 18)]
	if mine: var b := h.button("Start", Hud.GREEN, func(): net.start(), "", 21); b.disabled = l.folk.size() < 2 and not l.fill; foot.append(b)
	var v := h._modal(500, foot); var r := h.box(false, 10); v.add_child(r); var c := h.box(true, -4); r.add_child(h.grow(c)); c.add_child(h.text("The code", 15, Hud.SOFT)); c.add_child(h.text(l.code, 40, Color(0.95, 0.80, 0.42), h.head_font))
	var sh := h.button("Send it", Hud.BLUE, func(): h.main.share(l.code), "", 18); sh.size_flags_vertical = Control.SIZE_SHRINK_CENTER; r.add_child(sh)
	for i in l.folk.size():
		var p: Dictionary = l.folk[i]; var q := h.box(false, 8); v.add_child(q); q.add_child(_swatch(i, 22)); var t := h.text(p.name + (" (you)" if i == l.get("me", -1) else ""), 19, Hud.INK, h.head_font); q.add_child(t); q.add_child(h.grow(h.text(("of " + p.place if p.place != "" else "") + ("" if p.get("here", true) else ", gone for a moment"), 15, Hud.SOFT)))
	if l.folk.size() < l.seats: v.add_child(h.text("Room for %d more" % (l.seats - l.folk.size()) + (", or computers" if l.fill else ""), 15, Hud.SOFT))
	if l.on: v.add_child(h.fold(h.text("It has started. Going in.", 17, Hud.INK))); return
	_rules(h, v, l, mine, func(d): net.opts(d), false)
	if told != "": v.add_child(h.fold(h.text(told, 16, Hud.ALARM, h.bold_font)))
	if not mine: v.add_child(h.fold(h.text("%s starts it when everybody is in." % l.folk[0].name, 17, Hud.INK, h.bold_font)))
	elif net.how == "relay": v.add_child(h.fold(h.text("The game runs on this device, so keep it open and awake.", 15, Hud.SOFT)))
static func _swatch(i: int, s := 18.0) -> Control: var p := Panel.new(); p.custom_minimum_size = Vector2(s, s); p.size_flags_vertical = Control.SIZE_SHRINK_CENTER; p.mouse_filter = Control.MOUSE_FILTER_IGNORE; p.add_theme_stylebox_override("panel", Hud.round_(Realm.COLS[posmod(i, 8)], 5, 2, Vector2.ZERO)); return p

# ------------------------------------------------------------------ what the buttons ask for, turned into questions

static func does(m: Node, what: String, v) -> bool:
	var s: Mirror = m.sim
	match what:
		"price", "tax": s.set(what, v); s._ask({"c": what, "n": v}); m.hud.open_money()
		"sort": s._ask({"c": "sort", "s": v}); m.audio.play("scythe", 0.4)
		"fell", "spare": s._ask({"c": "fell", "s": v, "on": what == "fell"}); m.audio.play("pick"); m.ui("close")
		"bell": s._ask({"c": "ring"}); var l := Doom.hot(s); if l.size(): m.go(l[0].mid())
		"rebuild": s._ask({"c": "rebuild"})
		"river_off": s._ask({"c": "dig_off", "k": River.sort(m.river)}); River.off(s, River.sort(m.river)); m.hud.open_river()
		"speed", "pace", "jobs", "begin", "forever_new", "dooms": return true
		"leave", "title": m.net.leave(); m.title()
		"scout":
			var p := s.unknown(); m.ui("close")
			if p.x < 0: m.hud.say("There is nowhere left to look.")
			else: s._ask({"c": "send", "k": "scout", "p": p, "n": 1})
		"tab":
			if v != "them": return false
			m.reset_ui(); them(m.hud)
		"river":
			if not v in ["wall", "gate"]: return false
			m.reset_ui(); m.river = v; walls(m.hud)
		"hint":
			if v != "offers": return false
			tab = 0; m.reset_ui(); them(m.hud)
		_: return false
	return true
static func tell(h: Hud, e: Dictionary) -> void:
	var s: Mirror = h.sim
	match e.e:
		"nope": h.say(e.text + ".", "bad"); h.main.audio.play("bad", 0.6)
		"quip": if e.from != s.slot: h.say("%s: \"%s\"" % [s.who(e.from).get("name", "Somebody"), Realm.QUIPS[e.n]], "coin"); h.main.audio.play("laugh%d" % (e.n % 2), 0.6)
		"offer": h.main.audio.play("page", 0.8); if h.tab == "them": them(h)
		"arrow": h.main.audio.play("swing", 0.4 * clampf(1.25 - e.at.distance_to(h.main.view.focus) / 24.0, 0.0, 1.0), 0.1, 0.1)
		"rout": h.main.audio.play("boing", 0.6 * clampf(1.25 - e.at.distance_to(h.main.view.focus) / 24.0, 0.0, 1.0), 0.1, 0.5)
		"won": h.main.audio.play("win" if e.who == s.slot or s.slot in s.state.get("over", {}).get("pals", []) else "lose"); over(h, e.who)

# ------------------------------------------------------------------ the sheet

static func word(q: Dictionary, me: int) -> Array:
	if q.is_empty(): return ["", Hud.SOFT]
	if q.lord == me: return ["Pays you", Color(0.66, 0.80, 0.45)]
	if q.war: return ["War", Hud.ALARM]
	return {"ally": ["Friends", Color(0.66, 0.80, 0.45)], "truce": ["Truce", Color(0.60, 0.74, 0.86)], "war": ["War soon", Hud.ALARM]}.get(q.terms, ["Owes you one", Color(0.95, 0.80, 0.42)] if q.revenge else ["Neighbours", Hud.SOFT])
static func _scroll(h: Hud, v: Control, most: float) -> VBoxContainer:
	var sc := ScrollContainer.new(); sc.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED; sc.name = "Scroll"; v.add_child(sc); var c := h.box(true, 6); h.grow(c); sc.add_child(c)
	var fit := func(): if is_instance_valid(sc) and is_instance_valid(c) and sc.is_inside_tree(): sc.custom_minimum_size.y = minf(c.get_combined_minimum_size().y, most); h._place_sheet()
	c.minimum_size_changed.connect(func(): fit.call_deferred()); fit.call_deferred(); return c
static func _again(h: Hud, name_: String) -> void: if h.tab == name_: h.sheet.modulate.a = 1.0
static func them(h: Hud) -> void:
	var s: Mirror = h.sim; var again := h.tab == "them"; var v := h._open(560, "them"); if again: h.sheet.modulate.a = 1.0
	h._head(v, ["Neighbours", "Out and about", "Up for grabs", "The Pedlar"][tab]); h.live["was"] = _print(s)
	v.add_child(h.seg(["Rivals", "Parties", "Land", "Pedlar"], tab, func(i): tab = i; them(h), Hud.BLUE)); var c := _scroll(h, v, h.H * (0.50 if h.tall else 0.46))
	match tab:
		0: _rivals(h, c, s)
		1: _parties(h, c, s)
		2: _land(h, c, s)
		3: _pedlar(h, c, s)
	h._place_sheet()
static func _print(s: Mirror) -> int: return hash([s.state.get("offers"), s.state.get("parties"), s.state.get("spots", []).map(func(q): return [q.own, q.by]), s.state.get("market") if tab == 3 else 0, s.state.get("camp", {}).is_empty(), s.state.get("bounties"), s.state.get("who", []).map(func(q): return [q.lord, q.terms, q.war, q.on, q.title, q.safe > 0])])
static func _rivals(h: Hud, v: Control, s: Mirror) -> void:
	for o in s.state.get("offers", []): _offer(h, v, s, o)
	var me := s.who(s.slot); if me.is_empty(): return
	if me.lord >= 0:
		var r := h.box(false, 8); v.add_child(r); r.add_child(h.grow(h.fold(h.text("You answer to %s, and pay them a tenth." % s.place_name(me.lord), 16, Hud.ALARM, h.bold_font)))); r.add_child(h.button("Rebel", Hud.RED, func(): s._ask({"c": "rebel"}), "", 17, Vector2(12, 8)))
	for i in s.state.who.size():
		var q := s.who(i); var mine: bool = i == s.slot; var b := h.button("", Hud.PAPER, func(): _look(h, i, mine), "", 16, Vector2(8, 4)); b.custom_minimum_size.y = 50; b.name = "Rival%d" % i; v.add_child(b)
		var r := h.box(false, 8); r.set_anchors_preset(Control.PRESET_FULL_RECT); r.offset_left = 10; r.offset_right = -10; b.add_child(r); r.add_child(_swatch(i))
		var c := h.box(true, -4); c.alignment = BoxContainer.ALIGNMENT_CENTER; r.add_child(h.grow(c)); c.add_child(h.text(q.place, 18, Hud.INK, h.head_font)); var sub := h.text("%s%s, %s" % [q.name, "" if q.ai == "" and q.on else " (computer)" if q.ai != "" else " (away)", q.title.to_lower()], 14, Hud.SOFT); sub.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS; c.add_child(sub)
		var w := word(q, s.slot) if not mine else ["You", Hud.INK]; var e := h.box(true, -4); e.alignment = BoxContainer.ALIGNMENT_CENTER; r.add_child(e); var l := h.text(w[0], 15, w[1], h.bold_font); l.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT; e.add_child(l)
		var worth := ("worth %d" % q.worth if q.worth >= 0 else "") if q.rich < 0 else "winning, %d s" % maxi(0, int(Realm.RICH_FOR) - q.rich); if worth == "" and q.safe > 0 and not mine: worth = "safe %d s" % q.safe
		if worth != "": var l2 := h.text(worth, 13, Hud.ALARM if q.rich >= 0 else Hud.SOFT); l2.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT; e.add_child(l2)
static func _look(h: Hud, i: int, mine: bool) -> void:
	if mine: h.main.ui("middle")
	else: who(h, i)
static func _offer(h: Hud, v: Control, s: Mirror, o: Dictionary) -> void:
	var p := PanelContainer.new(); p.add_theme_stylebox_override("panel", Hud.round_(Color(0.34, 0.23, 0.07, 0.8), 12, 2, Vector2(10, 7))); v.add_child(p); var mine: bool = o.by == s.slot; var c := h.box(true, 5); p.add_child(c)
	var t: String = {"ally": "%s want to be friends.", "truce": "%s want to stop fighting."}.get(o.k, "%s offer") % s.place_name(o.by) if not mine else {"ally": "You asked %s to be friends.", "truce": "You asked %s for a truce."}.get(o.k, "You offered %s") % s.place_name(o.to)
	if o.k == "trade": t += " %d %s for %d %s." % [o.gn, FOOD[o.give][0], o.wn, FOOD[o.want][0]]
	c.add_child(h.fold(h.text(t, 16, Hud.INK, h.bold_font))); if mine: c.add_child(h.text("They are thinking about it.", 14, Hud.SOFT)); return
	var r := h.box(false, 8); c.add_child(r); r.add_child(h.grow(h.button("No", Hud.PAPER, func(): _answer(h, s, o, false), "", 17, Vector2(10, 6)))); r.add_child(h.grow(h.button("Yes", Hud.GREEN, func(): _answer(h, s, o, true), "", 18, Vector2(10, 6))))
static func _answer(h: Hud, s: Mirror, o: Dictionary, yes: bool) -> void: s._ask({"c": "answer", "o": o.id, "yes": yes}); s.state.offers.erase(o); them(h)
static func ago(s: Mirror, t: float) -> String: var n := int((s.clock_g - t) / Realm.PACE); return "just now" if n < 20 else "%d seconds ago" % n if n < 100 else "%d minutes ago" % roundi(n / 60.0)
## One neighbour, and what can be done to or with them
static func who(h: Hud, i: int) -> void:
	var s: Mirror = h.sim; var q := s.who(i); if q.is_empty() or i == s.slot: return
	var again := h.tab == "who_%d" % i; var v := h._open(540, "who_%d" % i); if again: h.sheet.modulate.a = 1.0
	var r := h.box(false, 10); v.add_child(r); r.add_child(_swatch(i, 40)); var c := h.box(true, -3); r.add_child(h.grow(c)); c.add_child(h.text(q.place, 22, Hud.INK, h.head_font)); c.add_child(h.fold(h.text("%s%s. %s." % [q.name, ", a computer" if q.ai != "" else "", q.title], 15, Hud.SOFT))); r.add_child(h._x())
	var w := word(q, s.slot); var line: String = w[0] + "."
	if q.lord >= 0 and q.lord != s.slot: line += " They answer to %s." % s.place_name(q.lord)
	if q.revenge: line += " They robbed you, so robbing them back pays half as much again."
	if q.safe > 0: line += " Nobody can touch them for %d seconds." % q.safe
	for b in s.state.get("bounties", []): if b.on == i: line += " There is %d gold on their head." % b.gold
	h.live["say"] = h.fold(h.text(line, 16, w[1] if w[1] != Hud.SOFT else Hud.INK)); v.add_child(h.live.say)
	var k: Dictionary = s.state.get("know", {}).get(i, {}); v.add_child(h.fold(h.text("Your spy says, %s: %d people, %d fighters, %d animals, %d gold, %d wood, %d stone, %d food." % [ago(s, k.t), k.folk, k.army, k.stock, k.gold, k.wood, k.stone, k.meals] if k.size() else "Send a spy to find out what they have.", 15, Hud.SOFT)))
	var f := HFlowContainer.new(); f.add_theme_constant_override("h_separation", 7); f.add_theme_constant_override("v_separation", 6); v.add_child(f); var all: Array = []; var pal: bool = q.terms == "ally"; var ours: bool = q.lord == s.slot
	if not pal and not ours:
		for p in ["raid", "rustle", "sabotage", "spy"]: all.append([Party.KINDS[p][0], func(): party(h, p, {"to": i}), Hud.RED if p != "spy" else Hud.PLUM])
		if q.war or q.terms == "war": all += [["Attack", func(): party(h, "attack", {"to": i}), Hud.RED], ["Ask for a truce", func(): s._ask({"c": "offer", "to": i, "k": "truce"}), Hud.BLUE]]
		else: all.append(["Declare war", func(): sure(h, "Declare war on %s?" % q.place, "They get a minute to put their boots on. After that anybody can attack anybody.", "War", func(): s._ask({"c": "war", "to": i})), Hud.GOLD]); if q.terms == "": all.append(["Be friends", func(): s._ask({"c": "offer", "to": i, "k": "ally"}), Hud.GREEN])
	if pal: all += [["Send guards", func(): party(h, "guard", {"to": i}), Hud.GREEN], ["Betray them", func(): sure(h, "Betray %s?" % q.place, "Everybody will hear about it, and nobody will trust you for a good while.", "Betray", func(): s._ask({"c": "betray", "to": i})), Hud.RED]]
	if not q.war: all.append(["Trade", func(): trade(h, i), Hud.GREEN])
	if not pal and not ours: all.append(["Bounty 50", func(): s._ask({"c": "bounty", "to": i, "n": 50}), Hud.PAPER])
	all += [["Say something", func(): quips(h), Hud.PAPER], ["Look", func(): h.main.go(s.homes[i]), Hud.PAPER], ["Back", func(): h.main.reset_ui(); tab = 0; them(h), Hud.PAPER]]
	for b in all: var x := h.button(b[0], b[2], b[1], "", 16, Vector2(11, 8)); x.name = b[0].replace(" ", ""); f.add_child(x)
	h._place_sheet()
static func sure(h: Hud, a: String, b: String, yes: String, f: Callable) -> void: var v := h._modal(420, [h.button("No", Hud.PAPER, func(): h.shut(), "", 18), h.button(yes, Hud.RED, func(): h.shut(); f.call(), "", 20)]); v.add_child(h.fold(h.text(a, 25, Hud.INK, h.head_font))); v.add_child(h.fold(h.text(b, 17, Hud.INK)))
static func quips(h: Hud) -> void:
	var v := h._modal(480, [h.button("Say nothing", Hud.PAPER, func(): h.shut(), "", 18)]); v.add_child(h.text("Everybody will hear", 24, Hud.INK, h.head_font))
	for i in Realm.QUIPS.size():
		var b := h.button(Realm.QUIPS[i], Hud.PAPER, func(): h.shut(); h.sim._ask({"c": "quip", "n": i}), "", 16, Vector2(10, 7)); b.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART; b.custom_minimum_size.x = 200; v.add_child(b)
## Who goes, how many of them, and what for
static func party(h: Hud, k: String, d: Dictionary) -> void:
	var s: Mirror = h.sim; var q: Array = Party.KINDS[k]; var spare := mini(Party.pick(s, k, 40).size(), q[3]); if going.get("k", "") != k: going = {"k": k, "n": clampi(maxi(q[2], mini(q[3], 4)), 1, maxi(spare, 1)), "what": "any"}
	d = d.duplicate(); d.merge(going, true); d["n"] = clampi(d.n, mini(q[2], maxi(1, spare)), maxi(1, spare)); going.n = d.n
	var again := h.tab == "party"; var v := h._open(500, "party"); if again: h.sheet.modulate.a = 1.0
	var at: String = s.place_name(d.to) if d.has("to") else Realm.SPOTS[_spot(s, d.spot).get("k", "gold")][0] if d.has("spot") else ""
	h._head(v, "%s%s" % [q[0], ("" if at == "" else ": " + at)], q[1])
	if spare < q[2]: v.add_child(h.fold(h.text("You need %d fighters. Train some at a guard tower." % q[2] if k in ["attack", "camp", "guard"] else "There is nobody to spare.", 16, Hud.ALARM, h.bold_font)))
	elif q[3] > 1: v.add_child(_step(h, "How many of your %d" % spare if spare > 1 else "How many", d.n, q[2], spare, func(n): going.n = n; party(h, k, d)))
	if k == "raid": var l := ["any", "gold", "wood", "stone", "meals"]; v.add_child(h.text("Bring back", 16, Hud.SOFT)); v.add_child(h.seg(l.map(func(x): return FOOD[x][0].capitalize()), l.find(going.what), func(i): going.what = l[i]; party(h, k, d), Hud.GOLD))
	var r := h.box(false, 8); v.add_child(r); r.add_child(h.grow(h.button("Back", Hud.PAPER, func(): _back(h, d)))); var b := h.button("Send them", Hud.RED if k in Realm.HOSTILE else Hud.GREEN, func(): _go(h, s, d), "isword" if k in ["attack", "camp"] else "", 20); b.name = "Send"; b.disabled = spare < q[2]; r.add_child(h.grow(b)); h._place_sheet()
static func _back(h: Hud, d: Dictionary) -> void:
	if d.has("to"): who(h, d.to)
	else: them(h)
static func _go(h: Hud, s: Mirror, d: Dictionary) -> void: d["c"] = "send"; s._ask(d); h.main.ui("close")
static func _spot(s: Mirror, id: int) -> Dictionary:
	for q in s.state.get("spots", []): if q.id == id: return q
	return {}
static func _parties(h: Hud, v: Control, s: Mirror) -> void:
	var l: Array = s.state.get("parties", []); if l.is_empty(): v.add_child(h.fold(h.text("Everybody is at home. Choose a neighbour to go and see them, or something worth having under Land.", 16, Hud.INK)))
	for p in l:
		var b := PanelContainer.new(); b.add_theme_stylebox_override("panel", Hud.round_(Color(0, 0, 0, 0.28), 12, 2, Vector2(10, 7))); v.add_child(b); var c := h.box(true, 4); b.add_child(c); var r := h.box(false, 8); c.add_child(r)
		var on: String = s.place_name(p.to) if p.to >= 0 else Realm.SPOTS[_spot(s, p.spot).get("k", "gold")][0] if p.spot >= 0 else ""; var a := h.box(true, -3); r.add_child(h.grow(a)); a.add_child(h.text("%s%s" % ["Cart to " if p.kind == "trade" else Party.KINDS[p.kind][0] + (": " if on != "" else ""), on], 17, Hud.INK, h.head_font))
		var first: U = s.unit(p.men[0]) if p.men.size() else null
		var doing: String = {"go": "On the way", "do": "There", "back": "Coming home"}[p.st]; if p.kind == "attack" and p.hold > 0: doing = "On the green, %d of %d seconds" % [p.hold, int(Realm.HOLD)]
		if p.job != "": doing = {"burn": "Setting fire to something", "steal": "Up to the elbow in the cash box", "gate": "Leaving the gate open"}.get(p.job, doing)
		a.add_child(h.fold(h.text("%s. %d %s." % [doing, p.men.size(), "of them" if p.men.size() > 1 else "of them, " + first.name if first else "of them"], 14, Hud.SOFT)))
		if first: r.add_child(h.button("See", Hud.BLUE, func(): h.main.go(first.pos), "", 15, Vector2(10, 6)))
		if p.st != "back" and p.kind != "trade": r.add_child(h.button("Home", Hud.PAPER, func(): s._ask({"c": "recall", "p": p.id}), "", 15, Vector2(10, 6)))
		if p.kind == "spy" and p.st == "do" and p.job == "": var t := h.box(false, 6); c.add_child(t); for x in [["Burn something", "burn"], ["Pick a pocket", "steal"], ["Open the gate", "gate"]]: t.add_child(h.grow(h.button(x[0], Hud.PLUM, func(): s._ask({"c": "trick", "p": p.id, "k": x[1]}), "", 14, Vector2(4, 7))))
static func _land(h: Hud, v: Control, s: Mirror) -> void:
	var c: Dictionary = s.state.get("camp", {})
	if c.size(): var r := _row(h, v, "camp", "The bandits", "They raid everybody. There is gold in it."); r.add_child(h.button("See", Hud.BLUE, func(): h.main.go(c.pos), "", 15, Vector2(10, 6))); r.add_child(h.button("Clear out", Hud.RED, func(): party(h, "camp", {}), "", 15, Vector2(10, 6)))
	for q in s.state.get("spots", []):
		var known: bool = s.seen(Vector2i(q.pos)); var k: Array = Realm.SPOTS[q.k]; var r := _row(h, v, Abroad.MODEL[q.k] if q.k != "oak" else "itree", k[0], ("Yours" if q.own == s.slot else "Held by %s" % s.place_name(q.own) if q.own >= 0 else "Nobody's") + ". Gives %s." % FOOD[k[1]][0] + ("" if known else " Not found yet, but people talk."))
		r.add_child(h.button("See", Hud.BLUE, func(): h.main.go(q.pos), "", 15, Vector2(10, 6))); r.add_child(h.button("Hold it", Hud.GREEN, func(): party(h, "hold", {"spot": q.id}), "", 15, Vector2(10, 6)))
	v.add_child(h.button("Send somebody exploring", Hud.PAPER, func(): h.main.ui("scout"), "ieye", 17))
static func _row(h: Hud, v: Control, icon: String, a: String, b: String) -> HBoxContainer: var r := h.box(false, 8); v.add_child(r); r.add_child(h.pic(icon, 44)); var c := h.box(true, -3); c.alignment = BoxContainer.ALIGNMENT_CENTER; r.add_child(h.grow(c)); c.add_child(h.text(a, 17, Hud.INK, h.head_font)); c.add_child(h.fold(h.text(b, 14, Hud.SOFT))); return r
static func _pedlar(h: Hud, v: Control, s: Mirror) -> void:
	v.add_child(h.fold(h.text("He buys low, sells high, and has nine children to feed. He likes honest villages better.", 15, Hud.SOFT))); var m: Dictionary = s.state.get("market", {})
	for k in m:
		var r := _row(h, v, FOOD[k][1], FOOD[k][0].capitalize(), "%.1f gold each" % m[k]); r.add_child(h.button("Buy 20  -%d" % ceili(m[k] * 20), Hud.GREEN, func(): s._ask({"c": "deal", "r": k, "n": 20}), "icoin", 15, Vector2(9, 7)))
		r.add_child(h.button("Sell 20", Hud.GOLD, func(): s._ask({"c": "deal", "r": k, "n": -20}), "", 15, Vector2(9, 7)))
## This many of ours for that many of theirs
static var swap := {"give": "wood", "gn": 30, "want": "stone", "wn": 20}
static func trade(h: Hud, i: int) -> void:
	var s: Mirror = h.sim; var again := h.tab == "trade"; var v := h._open(500, "trade"); if again: h.sheet.modulate.a = 1.0
	h._head(v, "Trade with %s" % s.place_name(i), "Yours goes over on a cart. Theirs comes back on it."); var l := Realm.RES
	for q in [["You give", "give", "gn"], ["You get", "want", "wn"]]:
		v.add_child(_tens(h, q, i)); v.add_child(h.seg(l.map(func(x): return FOOD[x][0].capitalize()), l.find(swap[q[1]]), func(n): swap[q[1]] = l[n]; trade(h, i), Hud.GOLD))
	var r := h.box(false, 8); v.add_child(r); r.add_child(h.grow(h.button("Back", Hud.PAPER, func(): who(h, i)))); var b := h.button("Offer it", Hud.GREEN, func(): var d := swap.duplicate(); d.merge({"c": "offer", "to": i, "k": "trade"}); s._ask(d); h.main.ui("close"), "", 20); b.disabled = swap.give == swap.want; r.add_child(h.grow(b)); h._place_sheet()
static func _tens(h: Hud, q: Array, i: int) -> Control:
	var r := h.box(false, 8); r.add_child(h.grow(h.text(q[0], 18, Hud.INK, h.bold_font))); var n: int = swap[q[2]]
	var a := h.button("−", Hud.PAPER, func(): swap[q[2]] = maxi(10, n - 10); trade(h, i), "", 22, Vector2(18, 4)); var l := h.text(str(n), 24, Hud.INK, h.head_font); l.custom_minimum_size.x = 56; l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER; var b := h.button("+", Hud.PAPER, func(): swap[q[2]] = mini(500, n + 10); trade(h, i), "", 22, Vector2(18, 4))
	for c in [a, l, b]: r.add_child(c)
	return r

# ------------------------------------------------------------------ walls, strangers, and how it all ends

static func walls(h: Hud) -> void:
	var v := h._open(500, "walls"); var gate: bool = h.main.river == "gate"; h._head(v, "Gate" if gate else "Wall", D.B[h.main.river].say if gate else ("Draw with one finger" if h.main.touch else "Hold the button and draw") + ". Leave a gap for a gate, or put one over the wall.")
	v.add_child(h.seg(["Wall", "Gate"], int(gate), func(i): h.main.ui("river", ["wall", "gate"][i]), Hud.GREEN)); h.live["n"] = h.text("", 16, Hud.INK, h.bold_font); v.add_child(h.live.n); h._place_sheet()
static func live(h: Hud) -> void:
	var s: Mirror = h.sim
	match h.tab:
		"walls": var n: int = maxi(1, h.main.line.size()); var d: Dictionary = D.B[h.main.river]; h.live.n.text = "%s  %d gold, %d wood%s. You have %d and %d." % ["%d long:" % n if h.main.line.size() > 1 else "Each:", d.cost * n, d.wood * n, ", %d stone" % (d.stone * n) if d.stone else "", s.gold, s.wood]; h.live.n.add_theme_color_override("font_color", Hud.INK if s.gold >= d.cost * n and s.wood >= d.wood * n else Hud.ALARM)
		"them": if h.live.get("was", 0) != _print(s): them(h)
		_:
			if not h.tab.begins_with("who_"): return
			var i := int(h.tab.substr(4)); var p := hash([s.who(i).get("terms"), s.who(i).get("war"), s.who(i).get("lord"), s.state.get("know", {}).get(i, {}).size()])
			if h.live.get("was", p) != p: who(h, i)
			else: h.live["was"] = p
## The button that shows what needs an answer
static func todo(h: Hud) -> void:
	var s: Mirror = h.sim; var n: int = s.state.get("offers", []).filter(func(o): return o.to == s.slot).size(); var me := s.who(s.slot); var tx := ""; var c := Hud.CREAM
	if n: tx = "Offers  %d" % n; c = Hud.GOLD
	elif s.clock_g < Realm.GRACE: tx = "Peace for %d s" % (int((Realm.GRACE - s.clock_g) / Realm.PACE / 10.0) * 10 + 10)
	elif me.get("lord", -1) >= 0: tx = "Paying %s" % s.place_name(me.lord); c = Hud.RED
	else:
		var top_ := -1; for i in s.state.get("who", []).size(): if s.who(i).rich >= 0 and (top_ < 0 or s.who(i).rich > s.who(top_).rich): top_ = i
		if top_ >= 0: tx = "%s win in %d s" % ["You" if top_ == s.slot else s.place_name(top_), maxi(0, int(Realm.RICH_FOR) - s.who(top_).rich)]; c = Hud.GREEN if top_ == s.slot else Hud.RED
		else: var w: int = s.state.get("who", []).filter(func(q): return q.war).size(); tx = "War with %d" % w if w else "%d out" % s.state.get("parties", []).size() if s.state.get("parties", []).size() else ""; c = Hud.RED if w else Hud.CREAM
	if tx == h.sig: return
	h.sig = tx; for q in h.goals.get_children(): h.goals.remove_child(q); q.queue_free()
	if tx != "": h.goals.add_child(h._folded(tx, c, func(): tab = 1 if tx.ends_with(" out") else 0; h.main.reset_ui(); them(h)))
	h._place_sheet()
static func stranger(h: Hud, u: U) -> void:
	var s: Mirror = h.sim; h.main.reset_ui(); var v := h._open(420, "stranger"); var t := u.team; h._head(v, u.name if u.name != "" else D.UNIT[u.kind].name, "Lives here, by all accounts. Nobody can remember them moving in." if t == s.slot else "From %s" % s.place_name(t) if t >= 0 and t < 8 else "Belongs to nobody")
	if t == s.slot and u.kind == "folk": v.add_child(h.button("You are not from round here", Hud.RED, func(): s._ask({"c": "accuse", "u": u.id}); h.main.ui("close"), "", 18))
	if t >= 0 and t < 8 and t != s.slot: v.add_child(h.button("About %s" % s.place_name(t), Hud.BLUE, func(): who(h, t), "", 17)); h._place_sheet()
static func menu(h: Hud) -> void:
	var net: Net = h.main.net; var v := h._modal(400, [h.button("Carry on", Hud.GREEN, func(): h.main.ui("resume"), "", 21)]); v.add_child(h.text("Havoc", 28, Hud.INK, h.head_font)); v.add_child(h.fold(h.text("It does not stop while you are in here." if net.how != "here" else "The others carry on while you are in here.", 15, Hud.SOFT)))
	if net.how != "here": var r := h.box(false, 8); v.add_child(r); r.add_child(h.grow(h.text("Code  " + net.code, 22, Color(0.95, 0.80, 0.42), h.head_font))); r.add_child(h.button("Send it", Hud.BLUE, func(): h.main.share(net.code), "", 17))
	for q in [["Music", "music"], ["Sound", "sound"]]: var on: bool = h.main.audio.get(q[1]) > 0; v.add_child(h.button("%s: %s" % [q[0], "on" if on else "off"], Hud.PAPER, func(): h.main.ui(q[1]); menu(h)))
	v.add_child(h.button("How to play", Hud.PAPER, func(): help(h))); v.add_child(h.button("Leave, and come back later", Hud.PAPER, func(): h.main.ui("leave"))); v.add_child(h.button("Leave for good", Hud.RED, func(): sure(h, "Leave for good?", "A computer takes over your village. You cannot have it back." if net.how != "here" else "The whole game goes.", "Leave", func(): net.leave(true); h.main.title())))
static func help(h: Hud) -> void:
	var v := h._modal(560, [h.button("Got it", Hud.GREEN, func(): h.main.ui("resume"), "", 21)]); v.add_child(h.text("Havoc Mode", 28, Hud.INK, h.head_font))
	for t in ["For the first six minutes nobody can touch anybody. Get food, huts and a guard tower up.", "Press Rivals to see your neighbours. You can rob them, spy on them, trade, make friends or go to war.", "A raid can never take more than a third of anything, and after being robbed you are left alone for a while.", "Rob somebody who robbed you and you get half as much again.", "Walls and gates are under Build, Guard. Your own people and your friends can use the gates. Raiders have to chop through.", "Win a war by getting three fighters on to their green and keeping them there for %d seconds. They keep their village, but pay you a tenth, and may rebel." % int(Realm.HOLD), "Whoever holds the gold seam, quarry, oakwood or spring gets what comes out of it. Everybody else will want it."]:
		var r := h.box(false, 8); v.add_child(r); r.add_child(h.text("•", 17, Hud.BRASS, h.head_font)); r.add_child(h.grow(h.fold(h.text(t, 16, Hud.INK))))
static func over(h: Hud, w: int) -> void:
	var s: Mirror = h.sim; var o: Dictionary = s.state.get("over", {}); var mine: bool = w == s.slot; var pal: bool = s.slot in o.get("pals", []); var v := h._modal(460, [h.button("Leave", Hud.PAPER, func(): h.main.net.leave(true); h.main.title(), "", 18), h.button("Play on", Hud.GREEN, func(): h.main.ui("resume"), "", 20)])
	v.add_child(h.pic("king" if mine or pal else "grave", 100)); for l in [h.text("You win" if mine else "Your friends win" if pal else "%s win" % s.place_name(w), 32, Color(0.90, 0.76, 0.45) if mine or pal else Hud.ALARM, h.head_font), h.fold(h.text(o.get("why", ""), 17, Hud.INK))]: l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER; v.add_child(l)

# ------------------------------------------------------------------ drawn over the world, and on the map

static func signs(o: Control, h: Hud, v: View, s: Mirror, taken: Array) -> void:
	var f := h.bold_font; var put := func(p: Vector2, t: String, c: Color, z: int) -> void:
		var w := f.get_string_size(t, HORIZONTAL_ALIGNMENT_LEFT, -1, z).x; var r := Rect2(p.x - w * 0.5 - 7, p.y - z, w + 14, z + 7); if not Rect2(Vector2.ZERO, o.size).encloses(r) or taken.any(func(q): return q.intersects(r)): return
		taken.append(r); o.draw_style_box(Hud.round_(c.darkened(0.55), 6), r); o.draw_rect(Rect2(r.position.x, r.end.y - 3, r.size.x, 3), c); o.draw_string(f, Vector2(r.position.x + 7, r.end.y - 7), t, HORIZONTAL_ALIGNMENT_LEFT, -1, z, Hud.INK)
	for i in s.homes.size(): if i != s.slot and s.seen(Vector2i(s.homes[i])): put.call(v.on_screen(Vector3(s.homes[i].x + 0.4, 3.7, s.homes[i].y - 0.4)), s.place_name(i), Realm.COLS[i], 15)
	for q in s.state.get("spots", []): if s.seen(Vector2i(q.pos)): put.call(v.on_screen(Vector3(q.pos.x, 2.6 if q.k != "oak" else 4.4, q.pos.y)), Realm.SPOTS[q.k][0] + ("  %d%%" % int(q.cap * 100) if q.cap > 0 else ""), Realm.COLS[q.own] if q.own >= 0 else Color(0.5, 0.45, 0.38), 14)
	if h.main.line.size(): var bad: Dictionary = h.main.line_bad; for t in h.main.line: o._tiles(v, [t], Color(0.9, 0.2, 0.12, 0.5) if bad.has(t) else Color(0.98, 0.86, 0.5, 0.5), 0)
	if h.main.net.quiet > 4.0 and h.main.net.how != "here":
		var t := "Waiting for %s" % (h.main.net.lobby.folk[0].name if h.main.net.lobby.size() and h.main.net.how == "relay" else "the server"); var w := f.get_string_size(t, HORIZONTAL_ALIGNMENT_LEFT, -1, 18).x; var c := Vector2(o.size.x * 0.5, o.size.y * 0.42); o.draw_style_box(Hud.round_(Color(0.36, 0.10, 0.07, 0.94), 10), Rect2(c.x - w * 0.5 - 14, c.y - 22, w + 28, 34)); o.draw_string(f, c - Vector2(w * 0.5, 0), t, HORIZONTAL_ALIGNMENT_LEFT, -1, 18, Hud.INK)
static func chart(m: Hud.Mini, s: Mirror) -> void:
	var k: float = m.size.x / m.span; var f := m.hud.bold_font
	for b in s.abroad:
		var c: Color = Realm.COLS[posmod(b.team, 8)]; var r := Rect2(m.at(Vector2(b.tile)), Vector2(b.w, b.h) * k).grow(0.5); m.top.draw_rect(r, Color(c.darkened(0.25), 0.55 if b.type in D.FLAT else 1.0)); m.top.draw_rect(r, Color(0.05, 0.04, 0.03, 0.7), false, 1.0)
	for q in s.state.get("spots", []): var p := m.at(q.pos); m._dot(p, 6.5, Realm.COLS[q.own] if q.own >= 0 else Color(0.62, 0.56, 0.46)); m.top.draw_texture_rect(Icons.tex({"gold": "icoin", "rock": "istone", "salt": "iegg", "oak": "iwood"}[q.k]), Rect2(p - Vector2(8, 8), Vector2(16, 16)), false)
	if s.state.get("camp", {}).size(): var p := m.at(s.state.camp.pos); m._dot(p, 6.0, Color(0.25, 0.05, 0.05)); m.top.draw_texture_rect(Icons.tex("isword"), Rect2(p - Vector2(7, 7), Vector2(14, 14)), false)
	for i in s.homes.size():
		var p := m.at(s.homes[i]); var c: Color = Realm.COLS[i]; m.top.draw_line(p, p - Vector2(0, 15), Color(0.1, 0.07, 0.05), 3.0); m.top.draw_colored_polygon(PackedVector2Array([p - Vector2(0, 16), p + Vector2(13, -11.5), p - Vector2(0, 7)]), c); if i == s.slot: continue
		var t := s.place_name(i); var w := f.get_string_size(t, HORIZONTAL_ALIGNMENT_LEFT, -1, 13).x; var a := Vector2(clampf(p.x - w * 0.5, 3, m.size.x - w - 3), clampf(p.y + 13, 14, m.size.y - 4)); m.top.draw_string_outline(f, a, t, HORIZONTAL_ALIGNMENT_LEFT, -1, 13, 5, Color(0.05, 0.04, 0.03, 0.85)); m.top.draw_string(f, a, t, HORIZONTAL_ALIGNMENT_LEFT, -1, 13, c.lightened(0.5))
	for u in s.others: if s.seen(Vector2i(u.pos)): m._dot(m.at(u.pos), 2.2, Hud.Mini.MAN if u.team == s.slot else Realm.COLS[u.team] if u.team >= 0 and u.team < 8 else Hud.Mini.BEAST)
