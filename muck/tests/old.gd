extends SceneTree
## Endless villages saved before there were caves still open and carry on. SAVES=folder
func _init() -> void:
	for i in 4:
		var f := FileAccess.open("%s/age%d.sav" % [OS.get_environment("SAVES"), i], FileAccess.READ); if f == null: print("FAIL no save ", i); continue
		var d: Dictionary = f.get_var(); var s := Sim.new(); var ok := s.restore(d); var e := s.era; var n := s.folk().size(); var st := {}; var low := 9
		for t in 1500: s.step(0.1); s.events.clear()
		for b in s.sites: st[b.style] = st.get(b.style, 0) + 1; low = mini(low, b.style)
		print("%s age %d: opened %s, era %d->%d, year %d, people %d->%d, styles %s" % ["ok  " if ok and s.era >= e and e == int(d.get("era", 0)) and low >= 0 and s.folk().size() > n * 0.7 else "FAIL", i, ok, e, s.era, s.year(), n, s.folk().size(), st])
	quit()
