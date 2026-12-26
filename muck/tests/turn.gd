extends "res://tests/hands.gd"
## Turn the phone round with each window open. It should still be open
func _ready() -> void:
	m = load("res://main.tscn").instantiate(); add_child(m); await rest(); await press("Endless"); await rest(20)
	while m.hud.modal: m.hud.modal.queue_free(); m.hud.modal = null
	m.speed = 1; var bad := 0
	for k in ["build", "money", "map", "army", "grow", "larder", "gather", "river"]:
		m.ui("tab" if k in ["build", "money", "map", "army"] else k, k if k != "river" else "dig"); await rest(6); var a: String = m.hud.tab
		m._redo(); await rest(6); var ok: bool = a != "" and m.hud.tab == a and m.hud.sheet.visible
		print("ok   " if ok else "FAIL ", k, " ", a, " ", m.hud.tab); bad += int(not ok)
	print("all good" if bad == 0 else "FAILED"); get_tree().quit()
