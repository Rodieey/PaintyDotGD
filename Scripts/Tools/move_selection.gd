extends Tool
class_name MoveSelection

var selection_overlay: SelectionOverlay

func _init_tool() -> void:
	name = "MoveSel"
	tool_group = ToolGroups.NOT_SPECIFIED
	selection_overlay = get_tree().get_first_node_in_group("SelectionOverlay")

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
		selection_overlay.offset_selection(mouse_speed)
