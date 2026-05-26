extends Tool
class_name EraserTool

var last_erase_pos: Vector2 = Vector2(-1, -1)
var brush_size: int = 10
var hardness: float = 1.0

func _init_tool() -> void:
	name = "Eraser"
	tool_group = ToolGroups.BRUSH

func _on_tool_activated() -> void:
	using_tool = false
	last_erase_pos = Vector2(-1, -1)
	
	var brush_size_label := Label.new()
	brush_size_label.text = "Brush Size"
	var brush_size_box := SpinBox.new()
	brush_size_box.value = brush_size
	brush_size_box.max_value = INF
	brush_size_box.value_changed.connect(_on_brush_size_spinbox_changed)
	_add_tool_option(brush_size_label)
	_add_tool_option(brush_size_box)
	var hardness_label := Label.new()
	hardness_label.text = "Hardness Size"
	var hardness_box := SpinBox.new()
	hardness_box.value = 100 / hardness
	hardness_box.max_value = 100
	hardness_box.value_changed.connect(_on_hardness_spinbox_changed)
	_add_tool_option(hardness_label)
	_add_tool_option(hardness_box)

func _on_tool_deactivated() -> void:
	using_tool = false
	last_erase_pos = Vector2(-1, -1)
	_remove_tool_options()

func _on_mouse_button_pressed(button: MouseButton) -> void:
	match button:
		MOUSE_BUTTON_LEFT:
			using_tool = true

func _on_mouse_button_released(button: MouseButton) -> void:
	match button:
		MOUSE_BUTTON_LEFT:
			using_tool = false
			last_erase_pos = Vector2(-1, -1)

func _on_mouse_moved(_mouse_speed: Vector2, mouse_position_on_canvas: Vector2i) -> void:
	if using_tool:
		paint_at(mouse_position_on_canvas)

func paint_at(pos: Vector2) -> void:
	if last_erase_pos == Vector2(-1, -1): last_erase_pos = pos

	var d: float = last_erase_pos.distance_to(pos)

	if d > 1:
		var step: float = maxf(0.5, brush_size * 0.25)
		var i: float = 0.0
		while i < d:
			var lerp_fraction: float = i / d
			var intermediate_pos: Vector2 = last_erase_pos.lerp(pos, lerp_fraction)
			_erase_circle(intermediate_pos)
			i += step

	_erase_circle(pos)
	last_erase_pos = pos

	_update_canvas_texture()

func _erase_circle(center: Vector2) -> void:
	var r := brush_size
	for y in range(int(center.y) - r, int(center.y) + r + 1):
		for x in range(int(center.x) - r, int(center.x) + r + 1):
			var dist: float = Vector2(x, y).distance_to(center)
			if dist <= r:
				var alpha := _get_erase_alpha(dist)
				_change_pixel_alpha_on_canvas(Vector2(x, y), 1.0 - alpha)

func _get_erase_alpha(dist: float) -> float:
	if brush_size == 0:
		return 1.0
	if hardness >= 1.0:
		return 1.0 if dist <= brush_size else 0.0
	var hard_radius := hardness * brush_size
	if dist <= hard_radius:
		return 1.0
	var sigma := (brush_size - hard_radius) / 3.0
	var d := dist - hard_radius
	return exp(-(d * d) / (2.0 * sigma * sigma))

func _on_hardness_spinbox_changed(value: float) -> void:
	hardness = value / 100

func _on_brush_size_spinbox_changed(value: float) -> void:
	brush_size = value as int
