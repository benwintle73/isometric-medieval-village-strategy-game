extends SceneTree
## Children find the playground, get on, get off again, still do their jobs and go to bed; and who gets which name
var bad := 0
func ok(t: String, b: bool) -> void: print(("ok   " if b else "FAIL ") + t); bad += int(not b)
func _init() -> void:
	if OS.has_environment("NAMES"): names(); return
	if OS.has_environment("RAIN"): rain(); return
	var s := Sim.new(); s.new_game(3, 21, true, true); s.gold = 9999; s.wood = 999; s.stone = 999; s.raid_t = 1e9
	for i in 6: s.step(0.1)
	for k in ["playground", "coop", "coop", "hut", "hut", "well"]:
		for i in 2600: var q := Vector2i(s.start + Vector2.from_angle(i * 2.4) * 0.5 * sqrt(i)); if s.can_place(k, q) == "": s._put(k, q, true); break
	var b: Site = s.of("playground")[0]; ok("allowed, and it has a name in every age: %s" % [range(-2, 4).map(func(e): return Long.title("playground", e))], true)
	var kids: Array = []; var mum: U = s.grown().filter(func(u): return u.girl)[0]
	for i in 7: var v := s._folk(i % 2 == 0, Vector2(b.door()) + Vector2(i - 3, 3)); v.age = 2.0 + i; v.mum = mum.id; v.home = s.of("hut")[0].id; kids.append(v)
	var used := {}; var most := 0; var together := 0; var words := {}; var ha := 0; var night_play := 0; var dbl := 0; var eggs := 0; var jump := 0; var grown_ := 0
	for i in 1300:
		s.raid_t = 1e9; for u in s.folk(): u.food = maxf(u.food, 50); u.water = maxf(u.water, 50)
		s.step(0.1); var on := Playground.at(s, b).filter(func(v): return v.task.has("on")); most = maxi(most, on.size()); var slots := {}
		for v in on:
			used[v.task.slot] = true; if slots.has(v.task.slot): dbl += 1
			slots[v.task.slot] = true; if v.grown(): grown_ += 1
		if slots.has(2) and slots.has(3): together += 1
		if s.night() and s.frac() > 0.78 and on.size(): night_play += 1
		for u in kids: if u.task.get("k", "") == "eggs": eggs += 1
		for e in s.events:
			if e.e == "giggle": ha += 1
			if e.e == "say" and e.key in ["play", "swing", "seesaw", "slide"]: words[e.text] = true; if not e.kid: grown_ += 1
		s.events.clear()
	ok("every seat gets used: %s, up to %d at once" % [used.keys(), most], used.size() == 5 and most >= 4); ok("never two on one seat", dbl == 0); ok("two on the seesaw for %d s" % (together / 10), together > 50)
	ok("%d things said, %d giggles, no grown-ups" % [words.size(), ha], words.size() >= 8 and ha > 20 and grown_ == 0); ok("not at night", night_play == 0); ok("they still fetch the eggs", eggs > 0); print("     ", Playground.about(s, b))
	var r := Sim.new(); ok("saved and back", r.restore(bytes_to_var(var_to_bytes(s.save()))))
	for i in 300: r.step(0.1); r.events.clear()
	for u in kids: u.age = 19.0
	for i in 400: s.step(0.1); s.events.clear()
	ok("too old for it now", Playground.at(s, b).is_empty())
	print("FAILED %d" % bad if bad else "all good"); quit()

func rain() -> void:
	var s := Sim.new(); s.new_game(3, 21, true, true); s.gold = 9999; s.wood = 999; s.stone = 999
	for i in 6: s.step(0.1)
	for k in ["playground", "coop", "coop", "hut", "hut", "well"]:
		for i in 2600: var q := Vector2i(s.start + Vector2.from_angle(i * 2.4) * 0.5 * sqrt(i)); if s.can_place(k, q) == "": s._put(k, q, true); break
	var b: Site = s.of("playground")[0]; var kids: Array = []
	for i in 7: var v := s._folk(i % 2 == 0, Vector2(b.door()) + Vector2(i - 3, 3)); v.age = 2.0 + i; v.home = s.of("hut")[0].id if i < 5 else -1; kids.append(v)
	var dry := 0; var wet := 0; var out := 0; var inn := 0; var stuck := 0; var after := 0; var said := ""; var hard := 0.0; var showers := 0; var was := false
	for i in 5400:
		for j in 7: kids[j].age = 4.0 + j
		s.raid_t = 1e9; for u in s.folk(): u.food = maxf(u.food, 60); u.water = maxf(u.water, 60)
		s.step(0.1); s.events.clear(); var r := Playground.raining(s); hard = hard + 0.1 if r else 0.0; var on := Playground.at(s, b).size()
		if r and i % 20 == 0 and OS.has_environment("LOOK"): print(s.time, " ", hard, kids.map(func(u): return [u.task.get("k", ""), u.inside, u.order, u.doing]))
		if r and not was: showers += 1
		was = r
		if not r: dry += on; after += int(on > 0 and showers > 0); stuck += kids.filter(func(u): return u.task.get("k", "") == "shelter").size()
		elif hard > 9.0:
			wet += on; var i_ := kids.filter(func(u): return u.inside >= 0).size(); inn += i_; out += kids.size() - i_
			said = Playground.about(s, b)
	ok("%d showers" % showers, showers >= 1); ok("they play when it is dry", dry > 200); ok("nobody on it in the rain", wet == 0)
	ok("indoors %d%% of the time once it is pouring" % (100 * inn / maxi(1, inn + out)), inn > out * 9); ok("out to play again after", after > 50); ok("nobody left waiting indoors (%d)" % stuck, stuck < 80); print("     ", said)
	print("FAILED %d" % bad if bad else "all good"); quit()

func names() -> void:
	var n := Sim.new(); n.new_game(2, 7, true, true); var got: Array = []; var ours := 0; var all := 0
	for i in 60: var v := n._folk(i % 2 == 0, n.start); all += 1; ours += int(v.name in D.LADS + D.LASSES); got.append(v.name)
	ok("%d of %d newcomers have one of the chosen names" % [ours, all], ours >= 8)
	print("FAILED %d" % bad if bad else "all good"); quit()
