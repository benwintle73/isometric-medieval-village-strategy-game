extends Node
## How long one frame of a played village takes, and how much it draws. FILE a save
func _ready() -> void:
	var m = load("res://main.tscn").instantiate(); add_child(m); await get_tree().process_frame
	var f := FileAccess.open(OS.get_environment("FILE"), FileAccess.READ); var q := Sim.new(); q.restore(f.get_var())
	var a := Time.get_ticks_msec(); m.start(q.mission, q); print("load ms ", Time.get_ticks_msec() - a); m.view.focus = q.start
	for i in 4: await get_tree().process_frame
	a = Time.get_ticks_msec(); var cpu := 0.0; var n := 0
	while n < 12 and Time.get_ticks_msec() - a < 30000: await get_tree().process_frame; n += 1; cpu += Performance.get_monitor(Performance.TIME_PROCESS) * 1000
	print("%s frame ms %.0f script ms %.1f draws %d prims %d objects %d nodes %d" % [OS.get_environment("FILE").get_file(), (Time.get_ticks_msec() - a) / float(n), cpu / n, Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME), Performance.get_monitor(Performance.RENDER_TOTAL_PRIMITIVES_IN_FRAME), Performance.get_monitor(Performance.RENDER_TOTAL_OBJECTS_IN_FRAME), Performance.get_monitor(Performance.OBJECT_NODE_COUNT)])
	get_tree().quit()
