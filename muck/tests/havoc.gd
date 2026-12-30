extends SceneTree
## Lets the computers fight it out. -- players mode minutes seed
func _init() -> void:
	var a := OS.get_cmdline_user_args(); var n := int(a[0]); var mode: String = a[1]; var mins := float(a[2]); var sd := int(a[3])
	var r := Realm.new(); var l: Array = []; for i in n: l.append(Rival.recruit(i, sd))
	var t0 := Time.get_ticks_msec(); r.begin(l, mode, sd); print("begin ", Time.get_ticks_msec() - t0, " ms size ", r.size)
	var kinds := {}; var worst := 0; var seen := {}; var steps := int(mins * 60.0 * 10.0); var tot := Time.get_ticks_msec(); var ended := 0.0; var why := {}; var bad := 0
	for k in steps:
		var q := Time.get_ticks_usec(); r.advance(0.1); q = Time.get_ticks_usec() - q; worst = maxi(worst, q)
		for p in r.parties: if not seen.has(p.id): seen[p.id] = 1; kinds[p.kind + ("*" if p.by < 0 else "")] = kinds.get(p.kind + ("*" if p.by < 0 else ""), 0) + 1
		for i in n:
			for e in r.sims[i].events: if e.e == "note" and e.text.contains(", aged "): var m: String = e.text.get_slice(", aged", 0); m = m.substr(m.find(" ") + 1); why[m] = why.get(m, 0) + 1
			for e in r.sims[i].events: if e.e == "note" and a.size() > 4 and i == 0: print("%5d  %s" % [r.time, e.text])
			r.sims[i].events.clear()
		if r.over.size() and ended == 0: ended = r.time; print("OVER at %d s game: %s" % [r.time, r.over.why]); break
		if k % 600 == 0:
			for s in r.sims:
				var ids := {}; for u in s.units: if ids.has(u.id): bad += 1
				else: ids[u.id] = 1
				for u in s.units: if u.away and u.kind == "folk" and not r.parties.any(func(p): return u in p.men): bad += 1; print("LOST ", u.name, u.task)
				for u in s.units: if u.kind == "raider" and u.alive and not r.stand.values().any(func(q): return q.p == u): bad += 1; print("GHOST ")
	print("%d ms for %.0f min, worst tick %.1f ms, bad %d, parties %s" % [Time.get_ticks_msec() - tot, mins, worst / 1000.0, bad, kinds])
	for i in n: var s: Sim = r.sims[i]; var w: Dictionary = r.who[i]; print("%-14s %-8s folk %d army %d gold %d wood %d stone %d meals %d stock %d sites %d worth %d stole %d lost %d terror %d trade %d lord %d %s" % [w.place, w.ai, s.folk().size(), s.army().size(), s.gold, s.wood, s.stone, s.meals(), s.units.filter(func(u): return u.kind in D.STOCK).size(), s.sites.size(), w.worth, w.stole, w.lost, w.terror, w.trade, w.lord, r.title(i)])
	print("DEAD ", why); r.close(); quit()
