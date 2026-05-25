extends ConfirmationDialog
class_name NewFileConfirmation

func _on_confirmed() -> void:
	var new_size := Vector2i(%WidthSpinBox.value, %HeightSpinBox.value)
	get_tree().get_first_node_in_group("Painter")._create_new_image(new_size)

func _on_canceled() -> void:
	visible = false
