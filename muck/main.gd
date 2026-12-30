extends Node
## Ties the rules, the picture, the buttons and the sound together. Mouse, touch and keys are all read here.
const SAVE := "user://muck.save"
const SAVE2 := "user://endless.save"
const PREFS := "user://muck.cfg"
var sim: Sim
var view := View.new()
var audio := Audio.new()
var icons := Icons.new()
var hud: Hud
var cloud: Cloud
var net := Net.new()             # Havoc Mode, and everybody in it
var land_n := 0
var line: Array = []             # the wall being drawn
var line_bad := {}
var speed := 3               # 0 stopped, then a place in PACE
var last_speed := 3
var pace := 3                # the one they chose, kept for next time
const PACE := [0.0, 0.3, 0.45, 0.6, 1.2, 3.0]
const PACES := ["Stopped", "Slowest", "Slow", "Normal", "Fast", "Fastest"]
var picked: Array = []
var site_id := -1
var facing := 0      # which way round the next one goes
var last_put := ""
var placing := ""
var ghost := Vector2i.ZERO
var ghost_float := Vector2.ZERO
var spell := ""
var screen := "title"
var her := ""                     # what was done about Maureen: "keep" or "give"
var unlocked := 0
var grade := 1                    # how hard the campaign is, last time it was asked
var old_map := false              # looking at the sixteen old letters
var prize := {}                   # what the last win earned
var touch := false
var acc := 0.0
var save_t := 30.0
var ended := false
var fingers := {}
var downs := 0                    # how many touches there have been
var down_n := {}                  # which of them each finger is
var press_at := Vector2.ZERO
var press_t := 0.0
var pressed := false
var moved := false
var held := false
var dragging_ghost := false
var boxing := false
var panning := false
var pinch := 0.0
var fling := Vector2.ZERO
var slow_t := 0.0
var lag := 0.016                 # how long a picture takes, evened out
var before := 0.0
var was_scale := 1.0
var eased := 0                   # it was struggling, so it draws a little less
var easy_t := 0.0
var given := 0
var gathering := false
var river := ""      # dig, bridge or fill, while drawing one
var bridge := Vector2i(-1, -1)      # a tile of the bridge that is being changed
var moving := false                 # the next tap says where it goes
var lifted := false                 # it is being dragged
var lift := {}                      # and this is where it would go
var stroke := Vector2(-1, -1)
var noise_t := 2.0
var last_noise := {}
var poked := 0
var pad_cb                       # must outlive the call that made it
var tip_t := 0.0
var poked_id := -1
var poked_t := 0.0

func _ready() -> void:
	get_tree().auto_accept_quit = false
	touch = DisplayServer.is_touchscreen_available() or OS.has_environment("MUCK_PHONE")
	var c := ConfigFile.new()
	if c.load(PREFS) == OK: unlocked = c.get_value("me", "unlocked", 0); grade = clampi(c.get_value("me", "grade", 1), 0, 3); her = c.get_value("me", "maureen", ""); audio.music = c.get_value("me", "music", 0.5); audio.sound = c.get_value("me", "sound", 0.8); Doom.off = c.get_value("me", "calm", false); pace = clampi(c.get_value("me", "pace2", [3, 1, 3, 3, 4, 5][clampi(c.get_value("me", "pace", 3), 0, 5)]), 1, 5); last_speed = pace      # what was slow is now normal
	if unlocked == D.PART - 1 and not c.has_section_key("me", "parts"): unlocked = D.PART      # there was no telling who had finished the first part, so let them on
	if OS.has_environment("MUCK_ALL"): unlocked = int(OS.get_environment("MUCK_ALL")) if OS.get_environment("MUCK_ALL") != "1" else D.M.size() - 1
	add_child(icons); add_child(view); add_child(audio)
	cloud = Cloud.new(self); add_child(cloud)
	hud = Hud.new(self); add_child(hud); add_child(net)
	net.lobby_changed.connect(func(): if screen == "havoc": Havoc.door(hud)); net.began.connect(func(): start(0, net.mirror)); net.trouble.connect(_trouble)
	get_window().size_changed.connect(resize)
	resize(); audio.fetch(hud.phone); title()
	if OS.has_feature("web") and JavaScriptBridge.eval("navigator.standalone === true", true): hud.inset = 24.0
	if OS.has_feature("web"):
		var code = JavaScriptBridge.eval("window.muckCode ? window.muckCode() : ''", true); if code: ui("havoc"); Havoc._join.call_deferred(hud, str(code))
		share_cb = JavaScriptBridge.create_callback(func(_a: Array): hud.say("Copied. Paste it to them.", "good"); if screen == "havoc": Havoc.told = "Copied. Paste it to them."; Havoc.door(hud)); JavaScriptBridge.get_interface("window").muckShared = share_cb
	if OS.has_feature("web"): pad_cb = JavaScriptBridge.create_callback(func(a: Array): pad(str(a[0]), float(a[1]), float(a[2]))); JavaScriptBridge.get_interface("window").muckPad(pad_cb)

func resize() -> void:
	var w := get_window(); var css := Vector2(w.size)
	if OS.has_feature("web"): css /= maxf(DisplayServer.screen_get_scale(), 1.0)
	hud.phone = OS.has_environment("MUCK_PHONE") or minf(css.x, css.y) < 560
	if eased == 0: RenderingServer.directional_shadow_atlas_set_size(2048 if hud.phone else 4096, true); RenderingServer.directional_soft_shadow_filter_set_quality(RenderingServer.SHADOW_QUALITY_SOFT_LOW if hud.phone else RenderingServer.SHADOW_QUALITY_SOFT_HIGH)
	_sharp()
	if hud.phone: w.content_scale_size = Vector2i(int(400.0 * css.x / css.y), 400) if css.x > css.y else Vector2i(400, int(400.0 * css.y / css.x))
	else: var k := 760.0 / css.y; w.content_scale_size = Vector2i(int(css.x * k), 760) if css.x > css.y else Vector2i(760, int(760.0 * css.y / css.x))
	if hud.root.is_inside_tree(): _redo.call_deferred()
func _redo() -> void:
	match screen:
		"title": hud.title(_has_save()); _title_cam()
		"campaign":
			if old_map: hud.campaign(unlocked)
			else: hud.atlas()
		"havoc": Havoc.door(hud); _title_cam()
		"play":
			var was: String = hud.tab
			hud.play_frame(sim); _reopen(); _zoom_fit()
			if hud.tab == "" and was in ["build", "money", "map", "army", "grow", "larder", "gather", "river"]: hud.call("open_" + was)      # turning the phone round should not shut what they were reading
	if screen == "play" and (speed == 0 or ended): (hud.ending if ended and not sim.free else hud.menu).call()

func _has_save() -> bool: return whole(SAVE).size() > 0 or whole(SAVE + ".old").size() > 0
## What is in that file, or nothing if it was cut short
static func whole(p: String) -> PackedByteArray:
	var b := FileAccess.get_file_as_bytes(p) if FileAccess.file_exists(p) else PackedByteArray()
	return b if b.size() >= 8 and b.decode_u32(0) > 0 and b.decode_u32(0) <= b.size() - 4 else PackedByteArray()
func prefs() -> void:
	var c := ConfigFile.new(); c.set_value("me", "unlocked", unlocked); c.set_value("me", "grade", grade); c.set_value("me", "parts", 2); c.set_value("me", "maureen", her); c.set_value("me", "pace2", pace); c.set_value("me", "calm", Doom.off); c.set_value("me", "music", audio.music); c.set_value("me", "sound", audio.sound); c.save(PREFS)
func save() -> void:
	if sim is Mirror: net.rest(); return
	if screen != "play" or sim == null or (sim.result != "" and not sim.free): return
	var k := SAVE if not sim.long else SAVE2; var f := FileAccess.open(k + ".new", FileAccess.WRITE)
	if f == null: return
	f.store_var(sim.save()); var fine := f.get_error() == OK; f.close()      # written beside the old one, then put in its place, so that being cut off costs nothing
	if fine and whole(k).size(): DirAccess.copy_absolute(k, k + ".old")
	if fine: DirAccess.rename_absolute(k + ".new", k)
## The village in that file, or in the one before it if that is torn
func _read(k: String) -> Sim:
	for n in [k, k + ".old"]:
		var b := whole(n); if b.is_empty(): continue
		var d = bytes_to_var(b.slice(4)); var s := Sim.new()
		if d is Dictionary and s.restore(d): return s
	return null
func _notification(what: int) -> void:
	if what == NOTIFICATION_WM_CLOSE_REQUEST: save(); get_tree().quit()
	elif what in [NOTIFICATION_APPLICATION_FOCUS_OUT, NOTIFICATION_APPLICATION_PAUSED]: save(); if cloud: cloud.sync()
	elif what == NOTIFICATION_APPLICATION_FOCUS_IN and cloud: cloud.sync()

# ------------------------------------------------------------------ screens

func title() -> void:
	screen = "title"; reset_ui()
	if net.how != "": net.leave()
	var s := Sim.new(); s.new_game(4, 59); s.gold = 9999
	for k in ["wizard", "church", "tower", "bakery", "hut", "field", "pasture"]:
		for i in 300:
			var o := Vector2.from_angle(i * 2.4) * (3.0 + i * 0.035)
			var b := s._put(k, Vector2i(s.start + o), true)
			if b == null: continue
			if k == "field": for j in 16: b.crop[j] = 0.9
			if k == "pasture": for c in s.cows().slice(0, 4): c.home = b.id; c.pos = b.mid() + Vector2(randf_range(-1.5, 1.5), randf_range(-1, 1))
			break
	for q in [["wizard", "wizard"], ["soldier", "tower"]]: s.grown().filter(func(u): return u.job == "")[0].job = q[0]
	for u in s.folk(): u.mood = 90; u.food = 100; u.water = 100
	s.time = 12.0; s._reveal(s.start, 26)
	if sim: sim.bodies.s = null
	sim = s; view.show_sim(s); hud.title(_has_save()); _title_cam(); speed = 3; cloud.sync()
func _title_cam() -> void:
	view.shift = Vector2(0, -0.02) if hud.tall or not hud.phone else Vector2(-0.26, 0); view.want_zoom = 40.0 if hud.tall else 30.0; view.zoom = view.want_zoom

func start(n: int, s: Sim = null, forever := false) -> void:
	frisky.clear(); busy = 0.0
	reset_ui(); screen = "play"; ended = false
	if sim: sim.bodies.s = null      # the two hold on to each other, and neither would ever go
	land_n = s.land_n if s is Mirror else 0
	if s: sim = s
	else: sim = Sim.new(); sim.hard = grade; sim.new_game(n, randi() % 100000 if forever else -1, false, forever); Maureen.after(sim, her)
	view.show_sim(sim); hud.play_frame(sim); _zoom_fit(); view.zoom = view.want_zoom * 1.5; speed = pace; save_t = 30
func _zoom_fit() -> void: view.want_zoom = 44.0 if hud.tall else (28.0 if hud.phone else 32.0)
func reset_ui() -> void: line = []; line_bad = {}; gathering = false; river = ""; bridge = Vector2i(-1, -1); moving = false; _let_go(); stroke = Vector2(-1, -1); picked = []; site_id = -1; placing = ""; spell = ""; pressed = false; fingers = {}; view.picked = []; view.show_ghost("", Vector2i.ZERO, true)

# ------------------------------------------------------------------ every frame

## A struggling phone gets a softer picture rather than a jerky one. The lettering stays sharp.
func _ease(dt: float) -> void:
	var v := get_viewport(); lag = lerpf(lag, dt, 0.04)
	if before > 0.0:      # did the last cut help? If not it is something else, such as a phone saving its battery, so put it back
		slow_t += dt
		if slow_t < 2.5: return
		if lag > before * 0.93: v.scaling_3d_scale = was_scale; eased = 9; easy_t = 0.0
		before = 0.0; slow_t = 0.0; return
	easy_t = easy_t + dt if lag < 1.0 / 55.0 and eased > 0 and eased < 9 else 0.0      # half a minute with no trouble: give a step back, twice at most
	if easy_t > 30.0 and given < 2: easy_t = 0.0; given += 1; eased -= 1; v.scaling_3d_scale = minf(v.scaling_3d_scale / 0.85, 1.0)
	slow_t = slow_t + dt if lag > 1.0 / 42.0 else maxf(0.0, slow_t - dt * 2.0)
	if slow_t < 1.5 or eased >= 4: return
	slow_t = 0.0; eased += 1; before = lag; was_scale = v.scaling_3d_scale
	if eased == 1: RenderingServer.directional_shadow_atlas_set_size(2048, true); RenderingServer.directional_soft_shadow_filter_set_quality(RenderingServer.SHADOW_QUALITY_SOFT_LOW)
	v.scaling_3d_scale = maxf(v.scaling_3d_scale * 0.85, 0.45)
## Nobody can see three dots to the point under a thumb. Two and a bit will do, and it is half the work. The lettering stays as it was
func _sharp() -> void:
	if not hud.phone or eased > 0 or not OS.has_feature("web"): return
	get_viewport().scaling_3d_scale = clampf(2.1 / maxf(DisplayServer.screen_get_scale(), 1.0), 0.6, 1.0)

func _process(dt: float) -> void:
	_ease(minf(dt, 0.25))
	dt = minf(dt, 0.1)
	if sim == null: return
	var many := sim is Mirror      # nobody can stop it, because it is not only theirs
	if screen in ["havoc", "title"]: D.S = 56      # the village behind the lobby
	if many and sim.land_n != land_n: land_n = sim.land_n; view.show_sim(sim)
	var stop: bool = not many and screen == "play" and (speed == 0 or hud.modal != null)
	var gs: float = 0.0 if stop else (1.0 if many else PACE[speed])
	if screen == "campaign": gs = 0.0
	acc += dt * gs
	var n := 0
	while acc >= Sim.TICK and n < 5: acc -= Sim.TICK; n += 1; view.mark(); sim.step(Sim.TICK); view.settle()
	if n == 5: acc = 0
	for e in sim.events: _event(e)
	sim.events.clear()
	if screen == "title" or screen == "havoc": view.want_focus = sim.start + Vector2(cos(view.clock * 0.05), sin(view.clock * 0.05)) * 2.0; if sim.frac() > 0.55: sim.time = 6.0
	view.visible = screen != "campaign"
	if screen == "play":
		_keys(dt)
		if pressed and not moved and not held and Time.get_ticks_msec() / 1000.0 - press_t > 0.42 and fingers.size() == 1 and placing == "" and spell == "" and river == "": held = true; _hold(press_at)
		if fling.length() > 0.02 and not pressed: view.want_focus += fling * dt; fling = fling.lerp(Vector2.ZERO, minf(1, dt * 6))
		if picked.any(func(i): return sim.unit(i) == null or not sim.unit(i).alive):
			picked = picked.filter(func(i): return sim.unit(i) != null and sim.unit(i).alive); _reopen()
		if site_id >= 0 and sim.site(site_id) == null: ui("close")
		view.picked = picked
		_ghost(); _tip(dt)
		save_t -= dt; if save_t <= 0: save_t = 30; save(); cloud.nudge()
		if sim.result != "" and not ended and not sim.free:
			ended = true; ui("close"); audio.play(sim.result if sim.result == "win" else "lose")
			if sim.result == "win" and Quest.is_(sim.mission): prize = Ledger.win(sim)
			elif sim.result == "win": unlocked = maxi(unlocked, mini(D.M.size() - 1, sim.mission + 1)); prefs()
			for k in [SAVE, SAVE + ".old"]: if FileAccess.file_exists(k): DirAccess.remove_absolute(k)
			cloud.sync()
			hud.ending()
	view.between = acc / Sim.TICK; view.refresh(dt, gs)
	if screen == "play": hud.refresh(dt); _noises(dt); _nookie(dt)
	audio.mood(dt, view.night_k(), sim.season() == 3, sim.era if sim.long else 0); audio.rain(dt, River.rain(sim) if screen == "play" and speed > 0 else 0.0); var live_ := screen == "play" and speed > 0; var hot_ := Doom.hot(sim) if live_ else []
	audio.weather(dt, maxf(Doom.gloom(sim) * (1.0 if Doom.on(sim) == "twister" else 0.35), 0.0) if live_ else 0.0, clampf(hot_.reduce(func(n, b): return n + b.fire / maxf(1.0, view.focus.distance_to(b.mid()) / 7.0), 0.0), 0.0, 1.0))
	audio.wheel(dt, sim.of("mill").reduce(func(n, b): return maxf(n, clampf(1.2 - view.focus.distance_to(b.mid()) / 9.0, 0.0, 1.0) if Stores.turns(sim, b) else 0.0), 0.0) if live_ else 0.0)

func _keys(dt: float) -> void:
	if hud.modal: return
	var d := Vector2(Input.get_axis("ui_left", "ui_right"), Input.get_axis("ui_up", "ui_down"))
	if Input.is_physical_key_pressed(KEY_A): d.x -= 1
	if Input.is_physical_key_pressed(KEY_D): d.x += 1
	if Input.is_physical_key_pressed(KEY_W): d.y -= 1
	if Input.is_physical_key_pressed(KEY_S): d.y += 1
	if d != Vector2.ZERO: view.want_focus += (Vector2(d.x, -d.x) + Vector2(d.y, d.y)).normalized() * dt * view.zoom * 0.62

## Village life, for the ears: whoever is on screen eats, drinks, snores and forgets their manners
func _noises(dt: float) -> void:
	noise_t -= dt
	if noise_t > 0 or speed == 0 or hud.modal: return
	noise_t = randf_range(0.5, 1.1)
	var now := Time.get_ticks_msec() / 1000.0; var all: Array = sim.units.filter(func(u): return u.alive and (u.kind == "folk" or u.kind in D.STOCK or u.kind in D.PETS) and u.pos.distance_to(view.focus) < 13.0 and sim.seen(Vector2i(u.pos)))
	if all.is_empty(): return
	var busy := all.filter(func(u): return u.kind == "folk" and (u.anim == "eat" or (u.anim == "sleep" and u.inside >= 0) or u.doing == "Milking" and u.anim == "pick"))
	var u: U = (busy if busy.size() and randf() < 0.7 else all).pick_random(); var k := ""
	if u.kind == "cow": k = ["cowfart", "moo", "munch"].pick_random() if randf() < 0.22 else ""
	elif u.kind == "pig": k = ["oink", "oink", "fart"].pick_random() if randf() < 0.18 else ""
	elif u.kind == "sheep": k = "baa" if randf() < 0.16 else ""
	elif u.kind in D.PETS: k = {"dog": "bark", "cat": "meow", "horse": "snort"}[u.kind] if randf() < 0.18 and not sim.night() else ""
	elif u.anim == "eat": k = "glug" if u.task.get("k", "") == "drink" else ["munch", "slurp", "burp"].pick_random()
	elif u.anim == "sleep": k = "snore" if randf() < 0.8 else "fart"
	elif u.doing == "Milking" and u.anim == "pick": k = "squirt"
	elif u.inside < 0 and u.anim in ["idle", "walk"] and randf() < 0.16: k = ["fart", "fart", "burp", "hic", "sneeze", "sneeze", "laugh"].pick_random()
	if k == "laugh" and not u.grown(): k = "hic"
	if k != "": noise(k, u)
const GAP := {"bark": 24.0, "meow": 26.0, "snort": 18.0, "fart": 14.0, "cowfart": 22.0, "burp": 9.0, "snore": 2.6, "sneeze": 18.0, "laugh": 25.0, "hic": 10.0, "moo": 9.0, "munch": 1.5, "slurp": 4.0, "glug": 1.5, "squirt": 1.2}
func noise(k: String, u: U) -> void:
	var now := Time.get_ticks_msec() / 1000.0
	if now - last_noise.get(k, -99.0) < GAP.get(k, 1.0): return
	last_noise[k] = now
	var v := clampf(1.15 - u.pos.distance_to(view.focus) / 16.0, 0.15, 1.0); var n: int = {"fart": 4, "burp": 3, "snore": 2, "bark": 2, "meow": 2}.get(k, 1); if k in ["sneeze", "laugh"]: k += "1" if u.girl else "0"
	var kid := u.kind == "folk" and not u.grown()
	audio.play(k + (str(randi() % n) if n > 1 else ""), v * 0.8, 0.08, 0.1, 1.35 if kid else (1.12 if u.girl and n > 1 else 1.0))
	if k in ["fart", "cowfart"]:
		view.burst(Vector3(u.pos.x - u.face.x * 0.3, 0.55, u.pos.y - u.face.y * 0.3), Color(0.46, 0.52, 0.20), 7, 0.5, 1.6, "dust", 0.0)
		if k == "fart" and not kid and u.inside < 0 and randf() < 0.6: get_tree().create_timer(0.9).timeout.connect(func(): if screen == "play" and u.alive: sim.say(u, "pardon"))
## Who gets to speak unasked. One at a time with a breath between, somebody you can see, and not the same
## person, voice or subject again so soon. The rest keep it to themselves. Anyone you chose always answers.
const LOUD := ["flirt", "coy", "salon", "glow", "trim", "flex", "baby", "love", "fight", "scared", "soldier", "wizard", "priest"]      # news: worth a shorter wait
var scene_t := 0.0      # the last line of a proposal or a wedding is still being said
var hold_ := 4.0
var talkers: Array = []
var topics: Array = []
func _spoke(u: U, e: Dictionary, long: float) -> void:
	hold_ = maxf(long, 1.5) + randf_range(6.0, 11.0)
	talkers.append([u.id, audio.who(u.id, e.girl, e.kid)]); topics.append(e.key)
	if talkers.size() > 4: talkers.pop_front()
	if topics.size() > 2: topics.pop_front()
func _turn(u: U, e: Dictionary) -> bool:
	if audio.mouth.playing or busy > 2.0 or (hold_ > (5.5 if e.key in LOUD else 0.0) and not (e.key == "coy" and topics.size() and topics.back() == "flirt")) or (u.inside >= 0 and not e.key in ["salon", "barber", "ward", "pub"]): return false
	if not get_viewport().get_visible_rect().grow(-20).has_point(view.on_screen(Vector3(u.pos.x, 1.0, u.pos.y))): return false
	if e.key in LOUD and e.key in topics and topics.back() == e.key: return false
	if e.key in topics or talkers.any(func(t): return t[0] == u.id): return false
	return talkers.is_empty() or talkers.back()[1] != audio.who(u.id, e.girl, e.kid)
## One hut at a time, so each is heard. The bed starts, one of them calls out, the other answers, and then you find out how it went.
## 0 is a let-down, 1 pleasant, 2 good, 3 very good, 4 wakes the dog. The same two do not get the same night twice running.
var frisky: Array = []
var busy := 0.0
var went := -1
var used: Array = []      # lines heard lately
func _nookie(dt: float) -> void:
	busy -= dt; hold_ -= dt; scene_t -= dt
	if busy > 0 or frisky.is_empty(): return
	var e: Dictionary = frisky.pop_front(); var how: int = [0, 0, 1, 1, 2, 2, 2, 3, 3, 3, 4, 4].filter(func(x): return x != went).pick_random(); went = how
	_play_out(e, how)
func _play_out(e: Dictionary, how: int) -> void:
	var loud := clampf(1.25 - e.at.distance_to(view.focus) / 24.0, 0.6, 1.0)      # loud enough to hear wherever you are looking
	var acts: Array = [["nookie", 0]]; var a := randi() % 2; var b := 1 - a      # who starts is a toss-up
	match how:
		0: acts += [["n3", a], ["n0", b]] if randf() < 0.6 else [["n0", a], ["n0", b]]      # one of them thought it was marvellous
		1: acts += [["n1", b], ["n1", a]]
		2: acts += [["n2", b], ["n2", a]]
		3: acts += [["n2", b], ["n3", a], ["n3", b]]
		4: acts += [["n3", b], ["n4", a], ["n4", b]]
	busy = 60.0; view.event({"e": "rock", "b": e.b}); audio.play("bed", loud, 0.05); hold_ = maxf(hold_, 3.0)
	await get_tree().create_timer(1.1).timeout
	for i in acts.size():
		var u := sim.unit(e.dad if acts[i][1] == 0 else e.mum) if sim and screen == "play" else null
		if u == null or not u.alive: break
		var last := i == acts.size() - 1; var hot := 0 if last and how < 2 else how
		var tx := _line(acts[i][0], u.girl); var t := audio.voice(u.id if acts[i][0] != "nookie" or u.girl else 4, u.girl, false, tx, loud, true)      # 4: the man who says it clearest
		hud.over.rise(Vector3(e.at.x, 2.4 + 0.45 * (i % 2), e.at.y), tx, Color(1, 0.62, 0.55) if hot < 3 else Color(1, 0.45, 0.35), 4.5); hold_ = maxf(hold_, t + 1.0)
		if hot > 0:
			view.event({"e": "rock", "b": e.b}); audio.play("bed", loud, 0.05, 0.2, 1.0 + 0.09 * hot)      # the better it is going, the faster the bed
			if hot >= 3: view.event({"e": "hearts", "at": e.at})
		await get_tree().create_timer(maxf(t, 1.4) + (0.9 if last or how == 0 else 0.35)).timeout
	if how == 4 and sim and screen == "play": audio.play("bark0", 0.45 * loud)
	busy = 3.0
func _line(k: String, girl: bool) -> String:
	var all: Array = D.TALK[k] if D.TALK.has(k) else D.TALK[k + ("_f" if girl else "_m")]; var fresh := all.filter(func(x): return not x in used)
	var tx: String = (fresh if fresh.size() else all).pick_random(); used.append(tx)
	if used.size() > 24: used.pop_front()
	return tx
## The right noise for the day, twice over
func _party(e: Dictionary) -> void:
	var n: String = {"paddy": "jig", "summer": "jig2", "harvest": "jig2", "xmas": "carol", "spook": "spook", "valentine": "love", "easter": "bells", "newyear": "cheer", "cheese": "jig"}[e.k]
	for i in 2:
		if sim == null or screen != "play": return
		audio.play(n, 0.75 * maxf(0.35, clampf(1.25 - e.at.distance_to(view.focus) / 24.0, 0.0, 1.0)), 0.0, 3.0); await get_tree().create_timer(9.5).timeout
func _event(e: Dictionary) -> void:
	view.event(e)
	if screen != "play": return
	if sim is Mirror: Havoc.tell(hud, e)
	var near := func(p: Vector2) -> float: return clampf(1.25 - p.distance_to(view.focus) / 24.0, 0.0, 1.0)
	match e.e:
		"say":
			var u := sim.unit(e.id); var mine: bool = e.id in picked
			var must: bool = e.get("must", false) and u != null and get_viewport().get_visible_rect().has_point(view.on_screen(Vector3(u.pos.x, 1.0, u.pos.y)))      # a proposal, a wedding or the doctor, if you are looking
			if must and not mine and (busy > 2.0 or audio.mouth.playing and scene_t > 0): hud.over.say(e.id, e.text); sim.heard(e.text)      # somebody else's big moment: read this one
			elif u and (mine or must or _turn(u, e)):
				var long: float = audio.voice(u.id, e.girl, e.kid, e.text, 1.0 if mine else (0.95 if must else 0.85) * maxf(0.5, near.call(u.pos)), mine or must)
				hud.over.say(e.id, e.text, long); sim.heard(e.text); _spoke(u, e, long); if must: scene_t = long
		"note": hud.say(e.text, e.kind, e.at); if e.kind == "bad": audio.play("bad", 0.6, 0.02, 1.0)
		"giggle":
			if randf() < 0.7 and get_viewport().get_visible_rect().grow(60).has_point(view.on_screen(Vector3(e.at.x, 0.6, e.at.y))): audio.play("giggle%d" % (randi() % 3 + (3 if e.girl else 0)), (0.30 if audio.mouth.playing else 0.55) * near.call(e.at), 0.07, 1.6)
		"pay": audio.play("coin", 0.4 * near.call(e.at), 0.1, 0.12); hud.over.rise(Vector3(e.at.x, 1.3, e.at.y), "+%d" % e.n)
		"float": hud.over.rise(Vector3(e.at.x, 1.4, e.at.y), e.text)
		"coin": audio.play("coin")
		"season": hud.say(D.SEASONS[e.s] + ".", ""); audio.play("page", 0.8)
		"placed": audio.play("place")
		"chop": audio.play("chop" if e.kind == "wood" else "chip", 0.55 * near.call(e.at), 0.1, 0.09)
		"spade": audio.play("dig" if not e.k in ["bridge", "down"] else "hammer", 0.5 * near.call(e.at), 0.12)
		"dug": if not e.has("run") or e.first: audio.play("glug" if River.full(sim, e.t) else "stomp", 0.6 * near.call(e.at), 0.1)
		"felled": audio.play("timber" if e.kind == "wood" else "stomp", 0.75 * near.call(e.at), 0.08)
		"built": audio.play("built", 0.8)
		"rebuilt": view.remake(e); audio.play("built", 0.45 * near.call(e.at), 0.1, 0.5)
		"age": if screen == "play": hud.invent(e.n); audio.play(Long.INVENT[e.n][2], 1.0, 0.0); if placing == "" and not pressed: go(sim.start); view.want_zoom = maxf(view.want_zoom, 38.0)
		"jobdone": audio.play("coin"); audio.play("built", 0.7)
		"newjob": audio.play("page", 0.8)
		"rank": audio.play("win", 0.7)
		"hag": audio.play("magic", 0.6)
		"caller": if hud.modal == null and not hud.root.get_children().any(func(c): return c is Hud.Invent) and picked.is_empty() and placing == "" and site_open() == null and speed > 0 and not gathering and river == "" and hud.tab == "": audio.play("page", 0.8); hud.caller()
		"dreamt": audio.play("win"); hud.dreamt(e.k)
		"hearts": audio.play("love"); audio.play("kiss")
		"dawn": audio.play("rooster", 0.6)
		"born": audio.play("cry", 0.85 * maxf(0.35, near.call(e.at)), 0.08, 2.0)
		"nookie":
			if frisky.size() < 3 and not frisky.any(func(f): return f.b == e.b): frisky.append(e)
		"buried": audio.play("scythe", 0.6 * near.call(e.at)); view.burst(Vector3(e.at.x, 0.2, e.at.y), Color(0.42, 0.33, 0.24), 12, 1.0, 0.8, "dust")
		"trained": audio.play("magic", 0.8)
		"bolt": audio.play("boing", 0.6); ui("maureen")
		"smash": audio.play("boing", 0.7); view.burst(Vector3(e.at.x, 0.6, e.at.y), Color(1, 0.86, 0.45), 26, 3.0, 1.4)
		"maureen": if hud.modal == null: _osbert(not e.has("again"))
		"moo", "fenced": audio.play("moo", 0.7, 0.12, 0.6)
		"bark": audio.play("bark%d" % (randi() % 2), 0.6 * near.call(e.at), 0.08, 0.7)
		"splash": audio.play("glug", 0.4 * near.call(e.at), 0.2)
		"bells": audio.play("bells", 0.75 * maxf(0.25, near.call(e.at)), 0.0, 3.0)
		"rice": audio.play("cheer", 0.7 * near.call(e.at), 0.04, 1.0)
		"kneel": audio.play("love", 0.5 * near.call(e.at))
		"oink": audio.play("oink%d" % (randi() % 2), 0.55 * near.call(e.at), 0.08)
		"baa": audio.play("baa%d" % (randi() % 2), 0.5 * near.call(e.at), 0.08)
		"snip": audio.play("snip", 0.5 * near.call(e.at), 0.05)
		"glam": audio.play("magic", 0.35 * near.call(e.at), 0.05, 0.0, 1.5); view.burst(Vector3(e.at.x, 1.0, e.at.y), Color(1.0, 0.86, 0.55), 18, 1.0, 1.0)
		"petted": audio.play({"dog": "bark1", "cat": "purr", "horse": "snort"}[e.k], 0.6 * near.call(e.at))
		"horn": audio.play("horn", 0.85, 0.02, 3.0)
		"race": audio.play("horn", 0.6 * near.call(e.at), 0.0, 3.0); audio.play("cheer", 0.7 * near.call(e.at), 0.0, 4.0)
		"trip": audio.play(["boing", "stomp"].pick_random(), 0.6 * near.call(e.at), 0.12, 0.8); audio.play("laugh%d" % (randi() % 2), 0.4 * near.call(e.at), 0.08, 3.0)
		"champ": audio.play("cheer", 0.8 * near.call(e.at), 0.0, 1.0); audio.play("bells", 0.5 * near.call(e.at), 0.0, 6.0)
		"hic": audio.play("hic", 0.6 * near.call(e.at), 0.10, 1.0)
		"merry": audio.play("cheer", 0.45 * near.call(e.at), 0.05, 6.0)
		"party": _party(e)
		"theft": audio.play("bad", 0.6)
		"whistle": audio.play("whistle", 0.6 * maxf(0.3, near.call(e.at)), 0.04)
		"beep": audio.play("beep%d" % (randi() % 3), 0.30 * near.call(e.at), 0.10, 0.5)
		"nab": audio.play("stomp", 0.7 * near.call(e.at), 0.1)
		"clang": audio.play("clang", 0.6 * near.call(e.at), 0.05)
		"splat": audio.play("squirt", 0.45 * near.call(e.at), 0.15); if e.n % 2: audio.play("giggle%d" % (e.n % 6), 0.4 * near.call(e.at), 0.1)
		"omen": audio.play("howl" if e.k == "quake" else "thunder1", 0.8)
		"rats": audio.play("squeak", maxf(0.35, near.call(e.at)), 0.1)
		"zeus": audio.play("thunder0", 1.0, 0.08)
		"rumble": audio.play("thunder1", 0.8, 0.12)
		"quake": if e.first: audio.play("quake", 1.0)
		"split": audio.play("dig", 0.7, 0.15); audio.play("chip", 0.6, 0.2)
		"bell": audio.play("firebell", 0.9)
		"alight": audio.play("fire", 0.9)
		"dip": audio.play("glug", 0.35 * near.call(e.at), 0.2)
		"douse": audio.play("splash", 0.7 * near.call(e.at), 0.12)
		"jet": audio.play("splash", 0.35 * near.call(e.at), 0.2, 0.3)
		"hiss": audio.play("splash", 0.7, 0.0)
		"lift": audio.play("timber", 0.9, 0.1); audio.play("boom", 0.3, 0.1)
		"whisk": noise("moo" if e.kind == "cow" else "baa0" if e.kind == "sheep" else "oink0" if e.kind == "pig" else "boing", sim.unit(e.id))
		"bump": audio.play("stomp", 0.9 * maxf(0.3, near.call(e.at)), 0.1); audio.play("boing", 0.5, 0.1)
		"fuse": audio.play("fire", 0.6 * near.call(e.at), 0.0, 2.0)
		"boom": audio.play("boom", 1.0 * maxf(0.35, near.call(e.at)), 0.05); audio.play("timber", 0.7 * near.call(e.at), 0.1)
		"rocket": audio.play("rocket%d" % (randi() % 2), 0.75 * maxf(0.2, near.call(e.at)), 0.10, 0.12)
		"cluck": audio.play("cluck", 0.5 * near.call(e.at), 0.12, 1.0)
		"howl": audio.play("howl", 0.7, 0.08, 4.0)
		"groan": audio.play("groan")
		"stomp", "thump": audio.play("stomp" if e.e == "stomp" else "hit", 0.9)
		"sting": audio.play("groan", 0.8)
		"ruin", "trap": audio.play("fire", 0.8)
		"spell": audio.play("fire" if e.s in ["fire", "smite"] else "magic")
		"strike": var u := sim.unit(e.id); if u and not u.kind in D.PETS: audio.play("magic" if e.zap else ("clang" if u.job == "soldier" else "swing"), 0.45 * near.call(u.pos), 0.15, 0.09)
		"die": if e.kind != "wasp": audio.play("huh" if e.kind == "folk" else ({"cow": "moo", "pig": "oink0", "sheep": "baa0"}.get(e.kind, "groan")), 0.7 * near.call(e.at))

# ------------------------------------------------------------------ what the buttons ask for

func ui(what: String, v = null) -> void:
	if sim is Mirror and screen == "play" and Havoc.does(self, what, v): return
	match what:
		"havoc": screen = "havoc"; reset_ui(); Havoc.page = "door"; Havoc.told = ""; Havoc.door(hud); _title_cam()
		"campaign":
			save(); screen = "campaign"; old_map = v != null; reset_ui(); Ledger.welcome(unlocked)
			if old_map: hud.campaign(unlocked)
			else: hud.atlas()
		"old_letters": ui("campaign", true)
		"title": title()
		"continue":
			if cloud.busy: hud.fetching(); await cloud.done; if screen != "title" or hud.modal: return
			var s := _read(SAVE)
			if s: start(s.mission, s)
			else: hud.title(false)
		"mission":
			if Quest.is_(v): Atlas.brief(hud, v); return
			if _has_save() and screen == "campaign": hud.swap(v); return
			start(v); hud.letter(v, "begin_now")
		"begin":
			if Quest.is_(v): start(v); ui("begin_now")
			else: start(v); hud.letter(v, "begin_now")
		"quest":
			if _has_save() and screen != "play": hud.swap(v)
			else: ui("begin", v)
		"send": var n := Quest.send(sim, v, 100000); audio.play("coin" if n else "bad"); hud.sig = "-"
		"again":
			if Quest.is_(v): grade = sim.hard; Atlas.brief(hud, v)
			else: ui("begin", v)
		"forever":
			if cloud.busy: hud.fetching(); await cloud.done; if screen != "title" or hud.modal: return
			var s := _read(SAVE2)
			if s: start(s.mission, s)
			else: ui("forever_new")
		"forever_new": start(3, null, true); hud.welcome()
		"jobs": if screen == "play": hud.jobs()
		"drop": Long.drop(sim, v); hud.sig = "-"; hud.jobs()
		"begin_now":
			hud.shut(); speed = pace
			if sim.long and sim.time < 30.0 and sim.era == Long.FIRST: hud.invent(sim.era); audio.play("inv_fire", 1.0, 0.0)
		"middle": go(middle()); audio.play("click")
		"resume": hud.shut(); if speed == 0: speed = last_speed
		"menu": hud.menu()
		"cloud": hud.cloud_box() if cloud.on() else cloud.form()
		"leave": save(); title()
		"quit": ui("campaign", null if Quest.is_(sim.mission) else true)
		"free": sim.free = true; ended = false; hud.shut(); hud.sig = "-"
		"next":
			if Quest.is_(sim.mission): Atlas.at = -1.0
			ui("campaign", null if Quest.is_(sim.mission) else true)
		"speed": hud.speeds()
		"pace": pace = v; speed = v; last_speed = v; prefs(); hud.shut()
		"dooms": Doom.off = not Doom.off; prefs()
		"bell":
			var e := Doom.ring(sim); var l := Doom.hot(sim); if l.size(): go(l[0].mid())
			if e != "": hud.say(e + ".", "bad")
		"rebuild": audio.play("pick" if Doom.rebuild(sim) else "bad", 0.7)
		"music": audio.music = 0.0 if audio.music > 0 else 0.5; prefs()
		"sound": audio.sound = 0.0 if audio.sound > 0 else 0.8; prefs()
		"close": reset_ui(); hud.close()
		"tab":
			reset_ui()
			match v:
				"build": hud.open_build()
				"money": hud.open_money()
				"map": hud.open_map()
				"army": hud.open_army()
		"grow": reset_ui(); hud.open_grow()
		"larder": reset_ui(); hud.open_larder()
		"maureen":
			var cow := Maureen.cow(sim); if cow: pick([cow.id]); go(cow.pos)
		"try":
			var e := Maureen.attempt(sim, v)
			if e != "": hud.say(e, "bad")
			else: ui("close"); go(Maureen.cow(sim).pos); hud.say("%s, fetch!" % Maureen.dog(sim).name if v == "dog" else "One egg at a time. Do not run out.", "")
		"chip":
			var h: Site = sim.site(v)
			if h: Home.give(sim, h); hud.open_site(h)
		"storey":
			var b: Site = sim.site(v)
			if b: var e := Folly.add(sim, b); if e != "": hud.say(e, "bad")
			if b: hud.open_site(b)
		"crown":
			var b: Site = sim.site(v[0])
			if b: Folly.crown(sim, b, v[1]); reset_ui(); hud.close(); go(b.mid()); save()
		"upgrade":
			var e := sim.upgrade(v)
			if e != "": hud.say(e, "bad")
			elif site_open(): hud.open_site(site_open())
		"wedding": if sim.wed.size(): go(sim.wed.at + Vector2(0, 2))
		"hag": Hag.answer(sim, v); ui("close"); save()
		"dream": Dream.choose(sim, v); hud.sig = "-"; hud.shut(); save()
		"caller":
			var plumb: bool = sim.caller.get("k", "") == "plumb"; Dream.answer(sim, v); hud.shut(); hud.sig = "-"; save()
			if plumb: ui("place", v)
			elif Fair.on(sim) and sim.feast.on: go(sim.feast.at)
		"answer": Maureen.answer(sim, v); her = v; prefs(); hud.shut(); save()
		"war": _war(int(v))
		"scout":
			var p := sim.unknown()
			if p.x < 0: hud.say("There is nowhere left to look."); return
			_troops(p, -1); hud.say("Off they go, into the unknown.", "")
		"home":
			var t: Array = sim.of("tower"); _troops(Vector2(t[0].door()) + Vector2(0.5, 1.5) if t.size() else sim.start, -1)
		"point": pick(sim.army().map(func(u): return u.id)); if picked.size() and not hud.phone: go(picked_units()[0].pos)
		"more":
			var one := picked_units().filter(func(u): return u.kind == "folk"); if one.is_empty(): return
			var spare := sim.grown().filter(func(u): return not u.id in picked and u.job == one[0].job and u.inside < 0)
			spare.sort_custom(func(a, b): return a.pos.distance_to(one[0].pos) + (20 if a.order else 0) < b.pos.distance_to(one[0].pos) + (20 if b.order else 0))
			if spare.is_empty(): hud.say("There is nobody else.")
			else: picked.append(spare[0].id); view.picked = picked; sim.say(spare[0], "select" if spare[0].job == "" else spare[0].job); _reopen()
		"do":
			var hands := picked_units().filter(func(u): return u.grown()); if hands.is_empty(): return
			if v == "rest":
				for u in hands:
					var s: Site = sim.site(u.home); if s: sim.order([u.id], s.mid(), -1, s.id)
				return
			var t := sim._next_res(hands[0], hands[0].pos, v, 40)
			if t.x < 0: hud.say("None in sight. Go and look further off.", "bad")
			else: sim.order(hands.map(func(u): return u.id), Vector2(t) + Vector2(0.5, 0.5))
		"price": sim.price = v; hud.open_money()
		"tax": sim.tax = v; hud.open_money()
		"place":
			reset_ui(); if v != last_put: facing = 0
			last_put = v; placing = v; ghost_float = _spot_for(v); hud.open_place(v)
			if v in ["mill", "fishing"] and ghost_float.distance_to(view.want_focus) > 4.0: go(ghost_float)
		"cancel": placing = ""; view.show_ghost("", Vector2i.ZERO, true); hud.open_build()
		"confirm":
			if sim.in_way(placing, ghost, facing).size(): sim.plan(placing, ghost, facing); audio.play("place"); placing = ""; view.show_ghost("", Vector2i.ZERO, true); hud.close(); return
			var e := sim.place(placing, ghost, facing)
			if e == "": placing = ""; view.show_ghost("", Vector2i.ZERO, true); hud.close()
			else: audio.play("bad", 0.6)
		"train":
			var e := sim.train(v)
			if e != "": hud.say(e, "bad"); audio.play("bad", 0.6)
			else: hud.say("Somebody is on their way to train.", "")
		"train_who":
			var e := sim.train(v[0], v[1]); audio.play("bad" if e != "" else "pick", 0.6)
			if e != "": hud.say(e, "bad")
			else: hud.say("Off to learn to be a %s." % D.TRAIN[sim.site(v[0]).type][0], "")
		"sow": sim.set_sow(v)
		"sort":
			var fb := sim.site(v)
			if fb: fb.sort = (fb.sort + 1) % Flora.NAMES.size(); audio.play("scythe", 0.4); view.burst(Vector3(fb.mid().x, 0.4, fb.mid().y), Color(0.45, 0.34, 0.24), 10, 1.4, 0.7, "dust")
		"sell": sim.sell(v); ui("close")
		"fell": var fs := sim.site(v); if fs: Wreck.order(sim, fs); audio.play("pick"); ui("close")
		"spare": var fs := sim.site(v); if fs: Wreck.leave(sim, fs); audio.play("click"); _reopen()
		"facing": if placing != "" and not placing in Site.FIXED: facing = (facing + 1) % 4; audio.play("pick"); _ghost()
		"turn":
			var ts := sim.site(v)
			if ts: var te := sim.turn_site(ts); if te != "": audio.play("bad"); hud.say(te + ".", "bad")
		"spell":
			if v in ["bless", "cow"]:
				var c := _caster(v)
				if c: sim.cast(c.id, v, c.pos + (Vector2(1.5, 1.5) if v == "cow" else Vector2.ZERO))
			else: spell = v; hud.open_aim(v)
		"gather": reset_ui(); gathering = true; hud.open_gather()
		"river": reset_ui(); river = v if v is String and v in River.TIME else "dig"; hud.open_river()
		"river_off": River.off(sim, River.sort(river)); bridge = Vector2i(-1, -1); moving = false; hud.open_river(); audio.play("click")
		"bridge": _bridge(v)
		"gather_near":
			var n := sim.mark_near(sim.start, v, 5); audio.play("pick" if n else "bad")
			if n == 0: hud.say("None in sight. Go and look further off.", "bad")
		"hint":
			if v.begins_with("chase:"):
				var b := sim.unit(int(v.substr(6)))
				if b: go(b.pos); _chase(b)
				return
			if v.begins_with("gather:"): ui("gather"); return
			if v == "wedding": ui("wedding"); return
			if v.begins_with("send:"): ui("send", v.substr(5)); return
			if v == "first": var f := first(); if f: go(f.pos)
			if v == "first": return
			if v == "larder": ui("larder"); return
			if v == "bell" or v == "rebuild": ui(v); return
			if v == "fire": var l := Doom.hot(sim); if l.size(): go(l[0].mid())
			if v == "fire": return
			if v == "herd":
				var loose := sim.cows().filter(func(c): return c.home < 0 and c.lure < 0 and sim.seen(Vector2i(c.pos)))
				loose.sort_custom(func(a, b): return a.pos.distance_to(sim.start) < b.pos.distance_to(sim.start))
				if loose.size(): go(loose[0].pos); hud.say(("Tap a villager, then tap the cow." if touch else "Click a villager, then click the cow."), "")
			elif v.begins_with("place:"): ui("place", v.substr(6))
			elif v.begins_with("site:"): var s := sim.site(int(v.substr(5))); if s: go(s.mid()); pick_site(s)

func view_shift(v: Vector2) -> void: if screen == "play": view.shift = Vector2(0, v.y)
## The middle of the village, wherever it has grown to
func middle() -> Vector2:
	var b: Array = sim.sites.filter(func(s): return s.type != "field"); if b.is_empty(): return sim.start
	return b.reduce(func(a, s): return a + s.mid(), Vector2.ZERO) / b.size()
func go(p: Vector2) -> void: view.want_focus = p; fling = Vector2.ZERO
func site_open() -> Site: return sim.site(site_id)
func picked_units() -> Array: return picked.map(func(i): return sim.unit(i)).filter(func(u): return u != null)
func _caster(k: String) -> U:
	var a := sim.folk().filter(func(u): return u.job == D.SPELL[k].by and u.mana >= D.SPELL[k].mana and u.id in picked)
	return a[0] if a.size() else null
func _reopen() -> void:
	if picked.size(): hud.open_who(picked)
	elif site_id >= 0 and site_open(): hud.open_site(site_open())
	elif placing != "": hud.open_place(placing)
	else: hud.close()
## The very first thing anybody does here: somebody goes to see about Maureen. Whoever should be tapped next
func first() -> U:
	if sim == null or Hud.advice(sim, touch)[1] != "first": return null
	if picked.any(func(i): var u := sim.unit(i); return u != null and u.kind == "folk" and u.grown()): return Maureen.cow(sim)
	for u in sim.grown(): if u.inside < 0 and u.job == "": return u
	return null
func pick(ids: Array) -> void: reset_ui(); picked = ids; view.picked = ids; _reopen()
func pick_site(s: Site) -> void: reset_ui(); site_id = s.id; hud.open_site(s)

## A free patch near the middle of the screen, or near the village
func _spot_for(k: String) -> Vector2:
	var c := view.want_focus
	if k == "fishing": return sim.by_water(c)
	if k == "mill":
		var w := Stores.by_water(sim, c, facing); if w.x < 0: w = Stores.by_water(sim, sim.start, facing, 40)
		if w.x >= 0: return w
	for i in 500:
		var q := c + Vector2.from_angle(i * 2.4) * (0.45 if i < 200 else 0.9) * sqrt(i); var t := Vector2i((q - Vector2(Site.span(k, facing)) * 0.5).round())
		var e := sim.can_place(k, t, false, false, facing)
		if e == "" or e.begins_with("That "): return q
	return c
func _ghost(clicked := false) -> void:
	if placing == "": return
	if not clicked and not touch and not hud.phone and _mouse_free(): ghost_float = view.ground_at(get_viewport().get_mouse_position())
	ghost = Vector2i((ghost_float - Vector2(Site.span(placing, facing)) * 0.5).round())
	var e := sim.can_place(placing, ghost, false, false, facing); var clear := e != "" and sim.in_way(placing, ghost, facing).size() > 0; view.show_ghost(placing, ghost, e == "" or clear, facing)
	if hud.live.has("err"): hud.live.err.text = e + ". They will clear it first." if clear else e if e != "" else ("Tap or drag to move it, then press Build." if touch else "Click the ground to build it there. Esc to stop."); hud.live.err.add_theme_color_override("font_color", Hud.ALARM if e != "" and not clear else Hud.SOFT); hud.live.ok.disabled = e != "" and not clear
func _mouse_free() -> bool: return get_viewport().gui_get_hovered_control() == null

# ------------------------------------------------------------------ mouse and touch

func under(p: Vector2, not_us := false) -> Dictionary:
	var best := {}; var bd := (30.0 if touch else 24.0)
	for u in sim.all_units():
		if not u.alive or not view.puppets.has(u.id) or not view.puppets[u.id].visible or not sim.seen(Vector2i(u.pos)): continue
		var h: float = {"giant": 1.6, "nest": 0.8, "crypt": 0.9, "camp": 0.9, "wasp": 1.1}.get(u.kind, 0.5)
		var big: float = {"giant": 1.9, "nest": 1.8, "crypt": 2.2, "camp": 2.4, "cow": 1.2, "wolf": 1.5, "wasp": 1.5, "zombie": 1.4}.get(u.kind, 1.0)
		var d := view.on_screen(view.puppets[u.id].position + Vector3(0, h, 0)).distance_to(p) / big
		if u.kind in D.STOCK or u.kind in D.PETS: d += 3
		if u == hud.aim: d -= 14      # the arrow is over this one, so that is who is meant
		if u.id in picked: d += 999 if not_us else 14      # you are pointing at something for them, not at them
		if d < bd: bd = d; best = {"u": u}
	if best.is_empty():
		for i in sim.items:
			if view.things.has(i.id) and i.t != "trap" and view.on_screen(view.things[i.id].position + Vector3(0, 0.3, 0)).distance_to(p) < 32: return {"i": i}
		for h in [0.9, 0.4, 0.0]:
			var o: Vector3 = view.cam.project_ray_origin(p); var r: Vector3 = view.cam.project_ray_normal(p); var g: Vector3 = o + r * ((h - o.y) / r.y)
			var s := sim.at(Vector2i(Vector2(g.x, g.z).floor()))
			if s and (h == 0.0 or not s.type in D.FLAT): return {"s": s}
			if s == null and sim.homes.size(): s = sim.neighbour(Vector2i(Vector2(g.x, g.z).floor())); if s: return {"n": s}
		for h in [0.0, 0.7, 1.3]:
			var o: Vector3 = view.cam.project_ray_origin(p); var r: Vector3 = view.cam.project_ray_normal(p); var g: Vector3 = o + r * ((h - o.y) / r.y)
			var t := Vector2i(Vector2(g.x, g.z).floor()); var kind := sim.res_at(t)
			if kind != "" and sim.seen(t) and (h < 1.0 or kind == "wood"): return {"t": t}
	return best

func _tap(p: Vector2) -> void:
	if placing != "":
		ghost_float = view.ground_at(p)
		if not touch: _ghost(true); ui("confirm")
	elif spell != "": _aim(p)
	elif gathering: _mark(p)
	elif river == "bridge": _tap_bridge(p)
	elif river in D.WALLS: line = []; _draw_wall(p); _wall_up()
	elif river != "":
		var t := Vector2i(view.ground_at(p).floor())
		if sim.digs.has(t): _dig(t, false); audio.play("click")
		else:
			var e := _dig(t); audio.play("pick" if e == "" else "bad")
			if e != "": hud.say(e + ".", "bad")
	else:
		var h := under(p)
		if h.has("n") and picked.is_empty(): audio.play("click"); reset_ui(); Havoc.who(hud, h.n.team); return
		if h.has("u") and h.u.team >= 0 and h.u.kind != "raider" and picked.is_empty(): audio.play("click"); Havoc.stranger(hud, h.u); return
		if picked.size() and picked_units().all(func(u): return u.kind == "folk"):      # somebody is chosen, so this is where they go
			if h.has("u") and h.u.kind == "folk" and h.u.team < 0 and not (picked.size() == 1 and sim.courts(sim.unit(picked[0]), h.u)): _choose(h.u); return
			_order(p); return
		if h.has("u") and h.u.kind in D.BEASTS: _chase(h.u)
		elif h.has("u"): _choose(h.u)
		elif h.has("s"): audio.play("click"); pick_site(h.s)
		elif h.has("t"): ui("gather"); _mark(p)
		elif Span.here(sim, _bank(p)): var t := _bank(p); ui("river", "bridge"); bridge = t; hud.open_river(); audio.play("click")
		else: ui("close")
func _chase(b: U) -> void:
	if picked.size() and picked_units().any(func(u): return u.kind == "folk"): sim.order(picked, b.pos, b.id); return
	var n := sim.rally(b.id)
	if n: hud.over.rise(Vector3(b.pos.x, 1.2, b.pos.y), "Get it!", Color(1, 0.55, 0.4)); audio.play("clang", 0.5)
	else: hud.say("That is a job for soldiers. Build a guard tower." if not b.kind in D.SMALL else "Nobody is near enough to help.", "bad")
# ------------------------------------------------------------------ bridges

## The bit of river or bridge nearest to there: fingers are fat
func _bank(p: Vector2, r := 0.45) -> Vector2i:
	var g := view.ground_at(p); var o := Vector2i(g.floor())
	if Span.river(sim, o) or Span.here(sim, o): return o
	var bd := r
	for d in River.ROUND:
		var q: Vector2i = Vector2i(g.floor()) + d; var far := g.distance_to(g.clamp(Vector2(q), Vector2(q) + Vector2.ONE))
		if far < bd and Span.river(sim, q): bd = far; o = q
	return o
func _tap_bridge(p: Vector2) -> void:
	var t := _bank(p)
	if moving and bridge.x >= 0: _shift(t); return
	if Span.here(sim, t): bridge = t; moving = false; audio.play("click"); hud.open_river(); return
	if bridge.x >= 0 and not Span.river(sim, t): bridge = Vector2i(-1, -1); hud.open_river(); return
	var o := Span.best(sim, t)
	if o.has("e"): audio.play("bad"); hud.say(o.e + ".", "bad"); return
	Span.put(sim, o); bridge = t; audio.play("pick"); hud.open_river()
func _shift(t: Vector2i) -> void:
	var was := Span.whole(sim, bridge); if was.is_empty(): moving = false; bridge = Vector2i(-1, -1); hud.open_river(); return
	var d: int = sim.turns.get(bridge, 0); var o := Span.best(sim, t, Span.width(was, d), was, d)
	if o.has("e"): audio.play("bad"); hud.say(o.e + ".", "bad"); return
	Span.put(sim, o, was); bridge = t; moving = false; audio.play("pick"); hud.open_river()
func _bridge(what: String) -> void:
	var was := Span.whole(sim, bridge); if was.is_empty(): return
	var d: int = sim.turns.get(bridge, 0); var w := Span.width(was, d); var o := {}; var no := ""
	match what:
		"move": moving = not moving; audio.play("click"); hud.open_river(); return
		"down": Span.put(sim, {}, was); bridge = Vector2i(-1, -1); moving = false; audio.play("click"); hud.open_river(); return
		"keep": Span.put(sim, {"t": was, "d": d}, was); audio.play("click"); hud.open_river(); return
		"turn": o = Span.plan(sim, bridge, 1 - d, w, was); no = "It only fits one way here"
		"wide": o = Span.plan(sim, bridge, d, w + 1, was); no = "There is no room to make it wider"
		"thin": o = Span.plan(sim, bridge, d, w - 1, was); no = "It cannot be changed there"
	if o.has("e") or what == "wide" and o.w <= w: audio.play("bad"); hud.say(no + ".", "bad"); return
	Span.put(sim, o, was); moving = false; audio.play("pick"); hud.open_river()
func _let_go() -> void: lifted = false; lift = {}
## Dragging a bridge moves it, and dragging anywhere else moves the view
func _drag_bridge(was: Vector2, p: Vector2) -> void:
	if stroke.x < 0:
		stroke = view.ground_at(press_at); var t := _bank(press_at)
		if Span.here(sim, t) and sim.digs.get(t, "") != "down": lifted = true; bridge = t; moving = false; hud.open_river()
	if not lifted: _pan(was, p); return
	var old := Span.whole(sim, bridge); var d: int = sim.turns.get(bridge, 0); var t := _bank(p, 0.9)
	lift = Span.best(sim, t, Span.width(old, d), old, d); lift["at"] = t
func _drop() -> void:
	var o := lift; _let_go()
	if o.has("at") and not Span.whole(sim, bridge).has(o.at): _shift(o.at)
func _dig(t: Vector2i, on := true) -> String:
	var e := River.mark(sim, t, river, on); if e == "" and sim is Mirror: sim._ask({"c": "dig", "k": river, "t": t, "on": on})
	return e
## A wall goes up where it was drawn, once the finger lifts
func _draw_wall(p: Vector2) -> void:
	var g := view.ground_at(p); var from := stroke if stroke.x >= 0 and line.size() else g; stroke = g; var n := 0; var last := line.back() as Vector2i if line.size() else Vector2i(g.floor())
	for i in range(0, int(from.distance_to(g) * 4.0) + 1):
		var a := Vector2i(from.lerp(g, i / maxf(1.0, floorf(from.distance_to(g) * 4.0))).floor()); if line.has(a) or line.size() >= 60: continue
		if last.x != a.x and last.y != a.y and river == "wall": var c := Vector2i(a.x, last.y); if not line.has(c): line.append(c)      # no cutting corners: raiders are thin
		if river == "gate" and line.size(): line.clear(); line_bad.clear()
		line.append(a); last = a; n += 1
	for a in line: if not line_bad.has(a) and sim.can_place(river, a, true) != "" and not (river == "gate" and sim.at(a) and sim.at(a).type == "wall"): line_bad[a] = true
	if n: audio.play("pick", 0.3); Havoc.live(hud)
func _wall_up() -> void:
	var ts := line.filter(func(a): return not line_bad.has(a)); if ts.size(): sim._ask({"c": "walls", "k": river, "ts": ts}); audio.play("place")
	elif line.size(): audio.play("bad", 0.6); hud.say(sim.can_place(river, line[0]) + ".", "bad")
	line = []; line_bad = {}; stroke = Vector2(-1, -1)
## Drawn with a finger, or with the button held down
func _draw_river(p: Vector2) -> void:
	if river in D.WALLS: _draw_wall(p if line.size() else press_at); return
	var g := view.ground_at(p); var from := stroke if stroke.x >= 0 else view.ground_at(press_at); stroke = g; var n := 0
	for i in range(0, int(from.distance_to(g) * 3.0) + 1):
		var a := Vector2i(from.lerp(g, i / maxf(1.0, floorf(from.distance_to(g) * 3.0))).floor())
		if not sim.digs.has(a) and _dig(a) == "": n += 1
	if n: audio.play("pick", 0.35)
func _mark(p: Vector2) -> void:
	var h := under(p)
	if h.has("t"): var on: bool = not sim.marks.has(h.t); sim.mark(h.t, on); audio.play("pick" if on else "click")
	elif h.has("u") and h.u.kind == "folk": gathering = false; _choose(h.u)
func _choose(u: U) -> void:
	pick([u.id])
	var now := Time.get_ticks_msec() / 1000.0
	poked = poked + 1 if poked_id == u.id and now - poked_t < 6.0 else 0; poked_id = u.id; poked_t = now
	if u.kind == "folk" and u.grown() and poked >= 3:
		sim.say(u, "pester"); audio.play("boing", 0.7)
		if randf() < 0.35: last_noise.erase("fart"); noise("fart", u)
	elif u.kind == "folk": sim.say(u, "select" if u.job == "" and u.grown() else (u.job if u.job != "" else "kid"))
	elif u.kind == "cow": audio.play("moo", 0.6, 0.12)
	elif u.kind == "pig": audio.play("oink0", 0.6, 0.12)
	elif u.kind == "sheep": audio.play("baa0", 0.6, 0.12)
	elif u.kind == "police" or u.kind == "thief": sim.say(u, u.kind, 1.0, true)
	elif u.kind == "vicar" or u.kind == "doctor": sim.say(u, "guest" if u.kind == "vicar" else "doc_flu")
	elif u.kind == "robot": Robo.say(sim, u, Robo.SAYS)
	elif u.kind == "undertaker": audio.play("huh", 0.5, 0.05)
	elif u.kind in D.PETS: audio.play({"dog": "bark0", "cat": "meow0", "horse": "snort"}[u.kind], 0.6, 0.08)
func _hold(p: Vector2) -> void:
	var h := under(p)
	if h.has("u") and h.u.kind == "folk":
		if h.u.id in picked: picked.erase(h.u.id)
		else:
			picked.append(h.u.id); sim.say(h.u, "select" if h.u.job == "" and h.u.grown() else (h.u.job if h.u.job != "" else "kid"))
		audio.play("pick"); if OS.has_feature("web") or OS.has_feature("mobile"): Input.vibrate_handheld(20)
		site_id = -1; _reopen()
## Everybody who can fight goes, and does not stop at the first one
func _war(id: int) -> void:
	var b := sim.unit(id)
	if b == null: hud.open_army(); return
	_troops(b.pos, id); go(b.pos); audio.play("clang", 0.5); hud.over.rise(Vector3(b.pos.x, 1.2, b.pos.y), "Charge!", Color(1, 0.55, 0.4))
func _troops(p: Vector2, id: int) -> void:
	var a := sim.army().filter(func(u): return id < 0 or u.job != "priest" or sim.unit(id).kind in ["zombie", "crypt"]).map(func(u): return u.id)
	if a.is_empty(): hud.say("No fighters to send."); return
	sim.order(a, p, id)
	for i in a: if sim.unit(i).task.get("k", "") == "fight": sim.unit(i).task["all"] = true
	ui("close")
## Let her be seen going in, then the post comes
func _osbert(first := true) -> void:
	var s := sim
	if not first: hud.maureen_letter(); return
	view.burst(Vector3(Maureen.cow(s).pos.x, 1.2, Maureen.cow(s).pos.y), Color(1, 0.8, 0.3), 40, 3.6, 2.0); audio.play("win", 0.5); go(Maureen.cow(s).pos)
	await get_tree().create_timer(3.0).timeout
	if sim == s and screen == "play" and s.star.answer == "" and s.result == "": ui("close"); hud.maureen_letter()
func _aim(p: Vector2) -> void:
	var c := _caster(spell); var e := "Not enough magic yet" if c == null else sim.cast(c.id, spell, view.ground_at(p))
	if e != "": hud.say(e, "bad")
	else: spell = ""; _reopen()
func _order(p: Vector2) -> void:
	var mine := picked.filter(func(i): return sim.unit(i) and sim.unit(i).kind == "folk")
	if mine.is_empty(): return
	var h := under(p, true); var g := view.ground_at(p)
	if h.has("t"): g = Vector2(h.t) + Vector2(0.5, 0.5)
	var r := sim.order(mine, g, h.u.id if h.has("u") else -1, h.s.id if h.has("s") else -1, h.i.id if h.has("i") else -1)
	if r.has("err"): hud.say(r.err, "bad")
	elif not r.is_empty():
		view.burst(Vector3(g.x, 0.1, g.y), Color(1, 0.4, 0.3) if r.k == "fight" else Color(1, 0.95, 0.5), 8, 1.4, 0.8)
		if r.k != "move": hud.over.rise(Vector3(g.x, 1.0, g.y), r.say, Color.WHITE)

## Two fingers on a trackpad. Over a list they scroll the list
func pad(k: String, x: float, y: float) -> void:
	if screen == "play" and hud.modal == null and _mouse_free():
		if k == "zoom": view.want_zoom = clampf(view.want_zoom * x, 13, 74)
		else: var c := get_viewport().get_visible_rect().size * 0.5; _pan(c + Vector2(x, y) / get_viewport().get_final_transform().get_scale(), c); fling = Vector2.ZERO
		return
	var on: Node = get_viewport().gui_get_hovered_control()
	while on and not on is ScrollContainer: on = on.get_parent()
	if on and k == "pan":
		var d := Vector2(x, y) / get_viewport().get_final_transform().get_scale()
		if on.vertical_scroll_mode == ScrollContainer.SCROLL_MODE_DISABLED: on.scroll_horizontal += int(d.x if absf(d.x) > absf(d.y) else d.y)
		else: on.scroll_vertical += int(d.y)
## What a click would do, next to the pointer, while somebody is chosen
func _tip(dt: float) -> void:
	tip_t -= dt
	if tip_t > 0: return
	tip_t = 0.1; hud.over.tip = ""
	if touch or hud.modal or placing != "" or not _mouse_free() or boxing and moved: return
	var p := get_viewport().get_mouse_position()
	if spell != "": hud.over.tip = D.SPELL[spell].name; return
	var us := picked_units().filter(func(u): return u.kind == "folk")
	if us.is_empty() or gathering or river != "": return
	var h := under(p, true)
	if h.has("u") and h.u.kind == "folk" and not (us.size() == 1 and sim.courts(us[0], h.u)): hud.over.tip = "Choose %s" % h.u.name; return
	var g := view.ground_at(p) if not h.has("t") else Vector2(h.t) + Vector2(0.5, 0.5)
	var c := sim.meaning(us[0], g, h.u.id if h.has("u") else -1, h.s.id if h.has("s") else -1, h.i.id if h.has("i") else -1)
	hud.over.tip = str(c.get("err", c.get("say", "")))

func _pan(from: Vector2, to: Vector2) -> void: view.want_focus += view.ground_at(from) - view.ground_at(to); view.focus = view.want_focus

## A finger that lifts over a letter or a button is never told to the map below, which would then take the next one for a pinch
func _input(e: InputEvent) -> void:
	if e is InputEventMouseButton and not e.pressed and hud.modal: pressed = false; panning = false; if hud.over: hud.over.frame = Rect2()      # let go over a letter
	if e is InputEventScreenTouch and not e.pressed and fingers.has(e.index): _lifted.call_deferred(e.index, down_n.get(e.index, 0))
func _lifted(i: int, n: int) -> void:
	if not fingers.has(i) or down_n.get(i, 0) != n: return
	fingers.erase(i)
	if fingers.is_empty(): pressed = false; dragging_ghost = false; _let_go()
## And a phone sometimes forgets to say that one has lifted at all. The page knows how many there are
func _count_fingers(i: int) -> void:
	if fingers.size() < 2 or not OS.has_feature("web"): return
	var n: Variant = JavaScriptBridge.eval("window.muckFingers || 0", true)
	if n != null and int(n) == 1: _only(i)
func _only(i: int) -> void:
	for k in fingers.keys(): if k != i: fingers.erase(k)
	pressed = true; pinch = 0.0

func _unhandled_input(e: InputEvent) -> void:
	if screen != "play" or sim == null: return
	if hud.modal: return
	if e is InputEventScreenTouch:
		touch = true
		if e.pressed:
			fingers[e.index] = e.position; downs += 1; down_n[e.index] = downs; fling = Vector2.ZERO; _count_fingers(e.index)
			if fingers.size() == 1:
				pressed = true; moved = false; held = false; stroke = Vector2(-1, -1); press_at = e.position; press_t = Time.get_ticks_msec() / 1000.0
				dragging_ghost = placing != "" and view.on_screen(Vector3(ghost_float.x, 0.5, ghost_float.y)).distance_to(e.position) < 75
			else: _let_go(); line = []; line_bad = {}; moved = true; dragging_ghost = false; var f := fingers.values(); pinch = f[0].distance_to(f[1])
		else:
			fingers.erase(e.index)
			if fingers.is_empty():
				if lifted: _drop()
				elif line.size(): _wall_up()
				elif pressed and not moved and not held: _tap(e.position)
				pressed = false; dragging_ghost = false
	elif e is InputEventScreenDrag and fingers.has(e.index):
		var was: Vector2 = fingers[e.index]; _count_fingers(e.index)
		if fingers.size() == 1:
			if not moved and e.position.distance_to(press_at) > 11: moved = true; was = e.position
			if moved and river == "bridge": _drag_bridge(was, e.position)
			elif moved and river != "": _draw_river(e.position)
			elif moved and dragging_ghost: ghost_float += view.ground_at(e.position) - view.ground_at(was)
			elif moved: var f0 := view.want_focus; _pan(was, e.position); fling = fling.lerp((view.want_focus - f0) / maxf(get_process_delta_time(), 0.008), 0.35)
			fingers[e.index] = e.position
		else:
			var a := fingers.values(); var mid0: Vector2 = (a[0] + a[1]) * 0.5
			fingers[e.index] = e.position; a = fingers.values(); var d: float = a[0].distance_to(a[1])
			_pan(mid0, (a[0] + a[1]) * 0.5)
			if pinch > 10 and d > 10: view.want_zoom = clampf(view.want_zoom * pinch / d, 13, 74); view.zoom = view.want_zoom
			pinch = d; fling = Vector2.ZERO
	elif e is InputEventMouse and e.device == InputEvent.DEVICE_ID_EMULATION: return
	elif e is InputEventMouseButton:
		touch = false
		match e.button_index:
			MOUSE_BUTTON_WHEEL_UP, MOUSE_BUTTON_WHEEL_DOWN:
				if e.pressed: view.want_zoom = clampf(view.want_zoom * (0.9 if e.button_index == MOUSE_BUTTON_WHEEL_UP else 1.11), 13, 74)
			MOUSE_BUTTON_LEFT:
				if e.pressed: pressed = true; moved = false; stroke = Vector2(-1, -1); press_at = e.position; boxing = placing == "" and spell == "" and not gathering and river == ""
				elif pressed and moved and river != "":
					if lifted: _drop()
					if line.size(): _wall_up()
					pressed = false; stroke = Vector2(-1, -1)
				elif pressed:
					pressed = false; hud.over.frame = Rect2()
					if not moved or not boxing:
						var h := under(e.position)
						if e.shift_pressed and h.has("u") and h.u.kind == "folk": _hold(e.position)
						else: _tap(e.position)
					else:
						var r := Rect2(press_at, e.position - press_at).abs()
						var ids := sim.folk().filter(func(u): return u.grown() and u.inside < 0 and view.puppets.has(u.id) and r.has_point(view.on_screen(view.puppets[u.id].position + Vector3(0, 0.5, 0)))).map(func(u): return u.id)
						if ids.size(): pick(ids); sim.say(sim.unit(ids[0]), "select")
						else: ui("close")
			MOUSE_BUTTON_RIGHT, MOUSE_BUTTON_MIDDLE:
				if e.pressed: panning = true; moved = false; press_at = e.position
				else:
					panning = false
					if not moved and e.button_index == MOUSE_BUTTON_RIGHT:
						if placing != "" or spell != "": ui("cancel" if placing != "" else "close")
						elif picked.size(): _order(e.position)
						else: ui("close")
	elif e is InputEventMouseMotion:
		if (pressed or panning) and not moved and e.position.distance_to(press_at) > 7: moved = true
		if panning and moved: _pan(e.position - e.relative, e.position)
		elif pressed and moved and river == "bridge": _drag_bridge(e.position - e.relative, e.position)
		elif pressed and moved and river != "": _draw_river(e.position)
		elif pressed and moved and boxing: hud.over.frame = Rect2(press_at, e.position - press_at)
	elif e is InputEventPanGesture: pad("pan", e.delta.x * 12, e.delta.y * 12)
	elif e is InputEventMagnifyGesture: view.want_zoom = clampf(view.want_zoom / e.factor, 13, 74)
	elif e is InputEventKey and e.pressed and not e.echo:
		match e.keycode:
			KEY_SPACE when not sim is Mirror:
				if speed > 0: last_speed = speed; speed = 0
				else: speed = last_speed
			KEY_1, KEY_2, KEY_3, KEY_4, KEY_5 when not sim is Mirror: pace = e.keycode - KEY_0; speed = pace; last_speed = pace; prefs()
			KEY_EQUAL, KEY_KP_ADD: view.want_zoom = clampf(view.want_zoom * 0.8, 13, 74)
			KEY_MINUS, KEY_KP_SUBTRACT: view.want_zoom = clampf(view.want_zoom * 1.25, 13, 74)
			KEY_ESCAPE:
				if placing != "" or spell != "" or gathering or river != "" or picked.size() or site_id >= 0 or hud.tab != "": ui("close"); view.show_ghost("", Vector2i.ZERO, true)
				else: ui("menu")
			KEY_B: ui("tab", "build")
			KEY_R:
				if placing != "": ui("facing")
				elif site_open() and site_open().done: ui("turn", site_id)
			KEY_H, KEY_HOME: ui("middle")
			KEY_M: ui("tab", "map")
			KEY_E: ui("tab", "army")
			KEY_G: ui("tab", "money")

# ------------------------------------------------------------------ Havoc Mode

func _trouble(t: String, fatal: bool) -> void:
	if screen == "play" and sim is Mirror:
		if not fatal: hud.say(t, "bad"); return
		title(); ui("havoc")
	elif screen != "havoc": return
	if fatal: net.leave()
	Havoc.told = t if t.ends_with(".") or t.ends_with("?") else t + "."; Havoc.door(hud)
## A line of typing. On the web it is the page that asks, because a telephone will not bring its keyboard out for anything else
var ask_cb
var share_cb
func ask(what: String, now: String, most: int, f: Callable) -> void:
	if OS.has_feature("web"):
		ask_cb = JavaScriptBridge.create_callback(func(a: Array): f.call(str(a[0]))); JavaScriptBridge.get_interface("window").muckAsk(what, now, most, ask_cb); return
	var e := LineEdit.new(); var done := func(): var t := e.text; hud.shut(); f.call(t)
	var v := hud._modal(380, [hud.button("Done", Hud.GREEN, done, "", 20)]); v.add_child(hud.text(what, 25, Hud.INK, hud.head_font)); e.text = now; e.max_length = most; v.add_child(e); e.text_submitted.connect(func(_t): done.call()); e.grab_focus.call_deferred()
func share(code: String) -> void:
	if OS.has_feature("web"): JavaScriptBridge.get_interface("window").muckShare(code)
	else: DisplayServer.clipboard_set(code)
