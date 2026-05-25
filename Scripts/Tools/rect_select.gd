extends Tool
class_name RectSelect

var selection_start: Vector2i
var selection_end: Vector2i
var selection_overlay: SelectionOverlay
var subtract_mode: bool = false
var add_mode: bool = false

func _init_tool() -> void:
	name = "RectSelect"
	tool_group = ToolGroups.SELECTION
	selection_overlay = get_tree().get_first_node_in_group("SelectionOverlay")

func _on_tool_activated() -> void:
	using_tool = false

func _on_tool_deactivated() -> void:
	using_tool = false

func _on_mouse_button_pressed(button: MouseButton) -> void:
	match button:
		MOUSE_BUTTON_LEFT:
			using_tool = true
			if !add_mode and !subtract_mode:
				selection_overlay.clear_selection()

func _on_mouse_button_released(button: MouseButton) -> void:
	match button:
		MOUSE_BUTTON_LEFT:
			using_tool = false
			_finalize_selection()

func _on_mouse_moved(_mouse_speed: Vector2, mouse_position_on_canvas: Vector2i) -> void:
	if using_tool:
		selection_end = mouse_position_on_canvas
		_update_selection_overlay()
	else:
		selection_start = mouse_position_on_canvas
		selection_end = selection_start

func _on_key_pressed(button: Key) -> void:
	match button:
		KEY_ALT:
			subtract_mode = true
			add_mode = false
		KEY_CTRL:
			add_mode = true
			subtract_mode = false

func _on_key_released(button: Key) -> void:
	match button:
		KEY_ALT:
			subtract_mode = false
		KEY_CTRL:
			add_mode = false

func _update_selection_overlay() -> void:
	var mn := Vector2i(mini(selection_start.x, selection_end.x), mini(selection_start.y, selection_end.y))
	var size := (selection_end - selection_start).abs()
	selection_overlay.add_rect_to_ghost_selection(Rect2i(mn, size))

func _finalize_selection() -> void:
	selection_overlay.clear_ghost_selection()
	var mn := Vector2i(mini(selection_start.x, selection_end.x), mini(selection_start.y, selection_end.y))
	var size := (selection_end - selection_start).abs()
	if size == Vector2i.ZERO: return
	if subtract_mode:
		selection_overlay.remove_rect_from_selection(Rect2i(mn, size))
	else:
		selection_overlay.add_rect_to_selection(Rect2i(mn, size))
