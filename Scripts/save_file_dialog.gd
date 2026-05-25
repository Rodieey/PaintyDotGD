extends FileDialog

func _ready() -> void:
	var pictures_dir := OS.get_system_dir(OS.SYSTEM_DIR_PICTURES)
	var home_dir := OS.get_environment("USERPROFILE") if OS.has_feature("windows") else OS.get_environment("HOME")
	if pictures_dir != "" and DirAccess.dir_exists_absolute(pictures_dir):
		current_dir = pictures_dir
	elif home_dir != "" and DirAccess.dir_exists_absolute(home_dir):
		current_dir = home_dir
	else:
		current_dir = "/"

func _on_confirmed() -> void:
	get_tree().get_first_node_in_group("Painter").save_image(current_path)

func _on_canceled() -> void:
	hide()
