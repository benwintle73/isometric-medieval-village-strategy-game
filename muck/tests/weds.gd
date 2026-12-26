extends SceneTree
## What becomes of every wedding: SAVE=, DAYS=
func _init() -> void:
	seed(4); var s := Sim.new(); s.restore(FileAccess.open(OS.get_environment("SAVE"), FileAccess.READ).get_var()); var o := []; var now := {}; var n := {"church": 0, "hurry": 0, "off": 0}; var clock := Time.get_ticks_msec(); var d0 := s.time; var asked := {}; var wait := []; var both := 0
	while s.time < d0 + float(OS.get_environment("DAYS")) * 60 and Time.get_ticks_msec() - clock < 70000:
		if int(s.time * 10) % 20 == 0: Bot.act(s)
		s.step(0.1); var hur := false
		for e in s.events:
			if e.e != "note": continue
			if "are married as well" in e.text: n["too"] = n.get("too", 0) + 1
			elif "are married" in e.text: n.church += 1; now = {}
			if "in a hurry" in e.text: n.hurry += 1; hur = true
			if "said yes" in e.text: asked[e.text.get_slice(" ", 0)] = s.time
		if hur and s.events.any(func(e): return e.e == "note" and "set up home" in e.text): both += 1
		s.events.clear()
		if s.wed.size() and now.is_empty(): var a := s.unit(s.wed.a); var b := s.unit(s.wed.b); now = {"a": a, "b": b, "t": s.time, "w": [int(a.water), int(b.water), int(a.food), int(b.food)]}
		elif s.wed.is_empty() and now.size():
			n.off += 1; o.append("after %d s: %s %s w%d f%d, %s %s w%d f%d (began %s)" % [s.time - now.t, now.a.name, now.a.task.get("k", "-"), now.a.water, now.a.food, now.b.name, now.b.task.get("k", "-"), now.b.water, now.b.food, now.w]); now = {}
	print("days %.0f people %d  %s, both notes at once %d" % [(s.time - d0) / 60, s.folk().size(), n, both]); print("\n".join(o)); quit()
