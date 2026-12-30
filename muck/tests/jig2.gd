extends SceneTree
# nobody jigs on the spot in Havoc Mode either, neither for real nor on the screen. R=seed RATE=seconds between messages LATE=1 for a bad line
class Eye:
	var hist := {}; var tally := {}; var steps := 0
	func look(l: Array, now: float) -> void:
		for u in l:
			if not u.alive or u.inside >= 0: hist.erase(u.id); continue
			var h: Dictionary = hist.get(u.id, {"p": u.pos, "d": Vector2.ZERO, "rev": []}); hist[u.id] = h
			var d: Vector2 = u.pos - h.p; h.p = u.pos
			if d.length() < 0.002 or d.length() > 1.5: continue
			if h.d.normalized().dot(d.normalized()) < -0.5: h.rev.append([now, u.pos])
			h.d = d
			while h.rev.size() and h.rev[0][0] < now - 6.0: h.rev.pop_front()
			if h.rev.size() >= 5 and h.rev[0][1].distance_to(h.rev[-1][1]) < 1.2: var k := "%s | %s | %s | %s" % [u.kind, u.job, u.task.get("k", "-"), u.anim]; tally[k] = tally.get(k, 0) + 1; h.rev.clear()
	func tell(n: String) -> int:
		var ks := tally.keys(); ks.sort_custom(func(a, b): return tally[a] > tally[b]); var sum := 0; for k in ks: sum += tally[k]
		print("%s: %d times. %s" % [n, sum, ", ".join(ks.slice(0, 9).map(func(k): return "%s x%d" % [k, tally[k]]))]); return sum
func _initialize() -> void: go()
func go() -> void:
	await process_frame; var rate := float(OS.get_environment("RATE")) if OS.has_environment("RATE") else 0.2; var late := OS.has_environment("LATE")
	var x := Net.new(); root.add_child(x); x.set_process(false); x.key = "jig-0123456789abcdef-1"; x.name_ = "Ann"; x.solo({"seats": 4, "mode": "conquest", "seed": int(OS.get_environment("R")), "fill": true}); x.room.rate = rate
	var line: Array = []; var now := 0.0; var real := Eye.new(); var seen_ := Eye.new(); var strangers := Eye.new(); var t0 := Time.get_ticks_msec(); var f := 0; var hop := 0
	var hear := x._heard; if late: x.room.join(x.me(), func(d): line.append([now + randf_range(0.02, 0.35), d]))
	while Time.get_ticks_msec() - t0 < 80000 and now < 900.0:
		now += 1.0 / 30.0; f += 1; x.room.tick(1.0 / 30.0)
		while line.size() and line[0][0] <= now: hear.call(line.pop_front()[1])
		if x.mirror == null or x.room.realm == null: continue
		var was := {}; for u in x.mirror.units: was[u.id] = u.pos
		x.mirror.step(1.0 / 30.0); x.mirror.events.clear(); seen_.look(x.mirror.units, now); strangers.look(x.mirror.others, now)
		for u in x.mirror.units: if was.has(u.id) and was[u.id].distance_to(u.pos) > 0.5: hop += 1
		if f % 3 == 0: real.look(x.room.realm.sims[0].units, now)
	print("== R%s rate %.1f late %s: %d s, folk %d" % [OS.get_environment("R"), rate, late, now, x.mirror.folk().size()]); var a := real.tell("really"); var b := seen_.tell("on the screen"); var c := strangers.tell("strangers"); print("hops ", hop)
	print("ok   nobody jigs in Havoc" if a + b + c < 40 else "FAIL they jig in Havoc"); x.leave(); quit()
