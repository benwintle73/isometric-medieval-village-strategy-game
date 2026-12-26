extends "res://tests/hands.gd"
## A picture of the title while it looks online for a village. OUT=folder SIZE=430x932
func _ready() -> void:
	RenderingServer.render_loop_enabled = false
	var z := OS.get_environment("SIZE").split("x"); get_window().size = Vector2i(int(z[0]), int(z[1]))
	m = load("res://main.tscn").instantiate(); add_child(m); await rest(40); m.hud.fetching()
	RenderingServer.render_loop_enabled = true; await rest(6); await RenderingServer.frame_post_draw; get_viewport().get_texture().get_image().save_png("%s/fetch%s.png" % [OS.get_environment("OUT"), OS.get_environment("SIZE")])
	m.cloud.done.emit(); await rest(4); print("gone ", not m.hud.root.has_node("fetching")); get_tree().quit()
