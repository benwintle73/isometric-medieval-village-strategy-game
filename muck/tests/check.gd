extends SceneTree
func _init() -> void:
	for f in DirAccess.get_files_at("res://"): if f.ends_with(".gd"): load("res://" + f)
	quit()
