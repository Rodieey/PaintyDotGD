extends Tool
class_name Pan

func _init_tool() -> void:
	name = "Pan"
	tool_group = ToolGroups.NOT_SPECIFIED

func _on_tool_activated() -> void:
	using_tool = false

func _on_tool_deactivated() -> void:
	using_tool = false

func _on_mouse_button_pressed(button: MouseButton) -> void:
	match button:
		MOUSE_BUTTON_LEFT:
			using_tool = true

func _on_mouse_button_released(button: MouseButton) -> void:
	match button:
		MOUSE_BUTTON_LEFT:
			using_tool = false

func _on_mouse_moved(mouse_speed: Vector2, _mouse_position_on_canvas: Vector2i) -> void:
	if using_tool:
		_add_to_camera_position(-mouse_speed)
