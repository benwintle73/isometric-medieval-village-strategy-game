extends SceneTree
## Soldiers are sent at the camp and knock it down; and a village saved in the middle of a raid, or a night of the dead, carries on. 
func _init() -> void:
	seed(4); var s := Sim.new(); s.new_game(3, 7 + int(OS.get_environment("SEED")), true, true); s.gold = 3000
	for i in 6: s.step(0.1)
	var men: Array = []; for i in 7: var u := s._folk(false, s._free_near(s.start)); u.age = 22.0; u.job = "soldier"; u.hp = u.top(); men.append(u)
	for i in 6: s._folk(i % 2 == 0, s._free_near(s.start)).age = 24.0
	War.step(s, 0.1); s.war.n = 2; s.war.on = true; War._over(s); var c := War.camp(s)
	if c == null: print("FAIL no camp"); quit(); return
	print("rally sends ", s.rally(c.id), " from ", int(c.pos.distance_to(s.start)))
	for u in men: s._task(u, {"k": "fight", "u": c.id, "all": true}, true)
	var t := 0
	while War.camp(s) and t < 1500: s.step(0.1); s.events.clear(); t += 1; for u in s.folk(): u.food = 80; u.water = 80
	print("%s camp down after %.0f s, soldiers left %d of 7, gold %d" % ["ok  " if War.camp(s) == null else "FAIL", t * 0.1, men.filter(func(u): return u.alive).size(), s.gold])
	# save in the middle
	s.war.next = s.time; s.war.told = true; s.war.on = false
	while War.men(s).is_empty() and t < 9000: s.step(0.1); t += 1; if s.time < s.war.next - 60: s.war.next = s.time; s.war.told = true
	var a := War.men(s).size(); var txt := var_to_bytes(s.save()); var r := Sim.new(); r.restore(bytes_to_var(txt)); var b := War.men(r).size()
	for i in 1800: r.step(0.1); r.events.clear(); for u in r.folk(): u.food = 80; u.water = 80
	print("%s saved mid raid: %d raiders, then %d, gone later %d, war %s" % ["ok  " if a > 0 and a == b and War.men(r).is_empty() and not r.war.on else "FAIL", a, b, War.men(r).size(), r.war])
	Dead.up(s); a = s.units.filter(func(u): return Dead.risen(u)).size(); r = Sim.new(); r.restore(bytes_to_var(var_to_bytes(s.save()))); b = r.units.filter(func(u): return u.kind == "zombie").size()
	for i in 1500: r.step(0.1); r.events.clear()
	print("%s saved with the dead up: %d, then %d, later %d" % ["ok  " if a == b and r.units.filter(func(u): return u.alive and u.kind == "zombie").is_empty() else "FAIL", a, b, r.units.filter(func(u): return u.kind == "zombie").size()]); quit()
