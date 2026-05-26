extends Node
## Motherclass for all tools. Directly gets data from Painter with virtual functions for programming the logic for the tool
class_name Tool

signal put_pixel_on_pos(pos: Vector2i)
signal remove_pixel_on_pos(pos: Vector2i)
signal change_pixel_alpha_on_pos(pos: Vector2i, alpha: float)
signal add_to_camera_position(value: Vector2)
signal update_canvas_texture

enum ToolGroups {
	NOT_SPECIFIED = 0,
	BRUSH = 1,
	SELECTION = 2,
}

var using_tool: bool = false
var tool_group: ToolGroups = ToolGroups.NOT_SPECIFIED

#func _ready() -> void:
#	_init_tool()

## First function tool runs when it gets created
func _init_tool() -> void:
	pass

func _on_tool_activated() -> void:
	pass

func _on_tool_deactivated() -> void:
	pass

func _on_mouse_button_pressed(_button: MouseButton) -> void:
	pass

func _on_mouse_button_released(_button: MouseButton) -> void:
	pass

func _on_mouse_moved(_mouse_speed: Vector2, _mouse_position_on_canvas: Vector2i) -> void:
	pass

func _on_key_pressed(_button: Key) -> void:
	pass

func _on_key_released(_button: Key) -> void:
	pass

func _get_image_size() -> Vector2i:
	return get_tree().get_first_node_in_group("Painter").get_image_size()

func _put_pixel_on_canvas(pixel_pos: Vector2i) -> void:
	put_pixel_on_pos.emit(pixel_pos)

func _remove_pixel_on_canvas(pixel_pos: Vector2i) -> void:
	remove_pixel_on_pos.emit(pixel_pos)

func _change_pixel_alpha_on_canvas(pixel_pos: Vector2i, alpha: float) -> void:
	change_pixel_alpha_on_pos.emit(pixel_pos, alpha)

func _add_to_camera_position(value: Vector2) -> void:
	add_to_camera_position.emit(value)

func _update_canvas_texture() -> void:
	update_canvas_texture.emit()

func _get_current_layer() -> TextureRect:
	return get_tree().get_first_node_in_group("Painter").get_current_layer()

func _add_tool_option(option: Control) -> void:
	%ToolButtonsContainer.add_child(option)

func _remove_tool_options() -> void:
	for i in %ToolButtonsContainer.get_children():
		i.queue_free()
