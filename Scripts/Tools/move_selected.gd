extends Tool
class_name Move

var selection_overlay: SelectionOverlay
var floating_canvas: TextureRect

func _init_tool() -> void:
	name = "Move"
	tool_group = ToolGroups.NOT_SPECIFIED
	selection_overlay = get_tree().get_first_node_in_group("SelectionOverlay")
	floating_canvas = get_tree().get_first_node_in_group("FloatingTexture")

func _on_tool_activated() -> void:
	using_tool = false

func _on_tool_deactivated() -> void:
	using_tool = false
	_stamp_floating_canvas()

func _on_mouse_button_pressed(button: MouseButton) -> void:
	match button:
		MOUSE_BUTTON_LEFT:
			using_tool = true
			_lift_selection()

func _on_mouse_button_released(button: MouseButton) -> void:
	match button:
		MOUSE_BUTTON_LEFT:
			using_tool = false

func _on_mouse_moved(mouse_speed: Vector2, _mouse_position_on_canvas: Vector2i) -> void:
	if using_tool:
		_move_floating_canvas(mouse_speed)

func _lift_selection() -> void:
	if floating_canvas.texture != null: return
	var image_size := _get_image_size()
	if !selection_overlay.has_selection:
		selection_overlay.add_rect_to_selection(Rect2i(Vector2i.ZERO, image_size))
	var w := image_size.x
	var h := image_size.y
	
	var current_layer := _get_current_layer()
	var floating_image := Image.create_empty(w, h, false, Image.FORMAT_RGBA8)
	var current_image := current_layer.texture.get_image()
	
	selection_overlay.selection_mask.lift_to_floating(current_image, floating_image)
	
	floating_canvas.texture = ImageTexture.create_from_image(floating_image)
	current_layer.texture.update(current_image)
	selection_overlay.hide_selection()
	floating_canvas.set_anchors_preset(Control.PRESET_CENTER)
	floating_canvas.position = current_layer.position

func _move_floating_canvas(mouse_movement: Vector2) -> void:
	if floating_canvas.texture == null:
		return
	floating_canvas.position += mouse_movement

func _stamp_floating_canvas() -> void:
	if floating_canvas.texture == null:
		return
	var current_layer := _get_current_layer()
	var selection_offset := floating_canvas.position - current_layer.position
	var new_image := current_layer.texture.get_image()
	var image_size := _get_image_size()
	new_image.blend_rect(floating_canvas.texture.get_image(), Rect2i(Vector2i.ZERO, Vector2i(image_size.x, image_size.y)), selection_offset)
	current_layer.texture.update(new_image)
	floating_canvas.texture = null
	selection_overlay.offset_selection(selection_offset)
	selection_overlay.show_selection()
