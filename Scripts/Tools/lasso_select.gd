extends Tool
class_name LassoSelect

var lasso_points: Array[Vector2i]
var selection_overlay: SelectionOverlay
var subtract_mode: bool = false
var add_mode: bool = false

func _init_tool() -> void:
	name = "LassoSelect"
	tool_group = ToolGroups.SELECTION
	selection_overlay = get_tree().get_first_node_in_group("SelectionOverlay")

func _on_tool_activated() -> void:
	using_tool = false
	lasso_points.clear()

func _on_tool_deactivated() -> void:
	using_tool = false
	lasso_points.clear()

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
			lasso_points.clear()

func _on_mouse_moved(_mouse_speed: Vector2, mouse_position_on_canvas: Vector2i) -> void:
	if using_tool:
		#lasso_points.append(mouse_position_on_canvas)
		_update_selection(mouse_position_on_canvas)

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

func _update_selection(pos: Vector2i) -> void:
	var image_size := _get_image_size()
	pos.x = clampi(pos.x, 0, image_size.x)
	pos.y = clampi(pos.y, 0, image_size.y)
	
	if lasso_points.is_empty() or lasso_points.back() != pos:
		lasso_points.append(pos)
		selection_overlay.add_bytemap_to_ghost_selection(PaintyUtils.get_bytemap_from_points(lasso_points, image_size.x, image_size.y))

func _finalize_selection() -> void:
	if lasso_points.size() < 3:
		selection_overlay.clear_ghost_selection()
		lasso_points.clear()
		return
	var image_size := _get_image_size()
	var bytemap := PaintyUtils.get_bytemap_from_points(lasso_points, image_size.x, image_size.y)
	selection_overlay.clear_ghost_selection()
	if subtract_mode:
		selection_overlay.remove_bytemap_from_selection(bytemap)
	else:
		selection_overlay.add_bytemap_to_selection(bytemap)
