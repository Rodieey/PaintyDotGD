extends Tool
class_name PencilTool

var last_draw_pos: Vector2 = Vector2(-1, -1)

func _init_tool() -> void:
	name = "Pencil"
	tool_group = ToolGroups.BRUSH

func _on_tool_activated() -> void:
	using_tool = false
	last_draw_pos = Vector2i(-1, -1)

func _on_tool_deactivated() -> void:
	using_tool = false
	last_draw_pos = Vector2i(-1, -1)

func _on_mouse_button_pressed(button: MouseButton) -> void:
	match button:
		MOUSE_BUTTON_LEFT:
			using_tool = true

func _on_mouse_button_released(button: MouseButton) -> void:
	match button:
		MOUSE_BUTTON_LEFT:
			using_tool = false
			last_draw_pos = Vector2i(-1, -1)

func _on_mouse_moved(_mouse_speed: Vector2, mouse_position_on_canvas: Vector2i) -> void:
	if using_tool:
		paint_at(mouse_position_on_canvas)

func paint_at(pos: Vector2) -> void:
	if last_draw_pos == Vector2(-1, -1): last_draw_pos = pos
	
	var d: float = last_draw_pos.distance_to(pos)
	
	if d > 1:
		var step: float = 0.5 
		var i : float = 0.0
		while i < d:
			var lerp_fraction: float = i / d
			var intermediate_pos: Vector2 = last_draw_pos.lerp(pos, lerp_fraction)
			_put_pixel_on_canvas(intermediate_pos)
			i += step
	
	_put_pixel_on_canvas(pos)
	last_draw_pos = pos
	
	_update_canvas_texture()
