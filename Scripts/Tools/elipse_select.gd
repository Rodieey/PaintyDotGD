extends Tool
class_name ElipseSelect

var selection_start: Vector2i
var selection_end: Vector2i
var selection_overlay: SelectionOverlay
var subtract_mode: bool = false
var add_mode: bool = false

func _init_tool() -> void:
	name = "ElpiseSelect"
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

func _get_ellipse_bytemap() -> PackedByteArray:
	var image_size := _get_image_size()
	var w := image_size.x
	var h := image_size.y
 
	var mn := Vector2i(mini(selection_start.x, selection_end.x), mini(selection_start.y, selection_end.y))
	var mx := Vector2i(maxi(selection_start.x, selection_end.x), maxi(selection_start.y, selection_end.y))
 
	var cx: float = (mn.x + mx.x) / 2.0
	var cy: float = (mn.y + mx.y) / 2.0
	var rx: float = (mx.x - mn.x) / 2.0
	var ry: float = (mx.y - mn.y) / 2.0
 
	var bytemap := PackedByteArray()
	bytemap.resize(w * h)
	bytemap.fill(0)
 
	if rx == 0 or ry == 0:
		return bytemap
 
	var y_start := clampi(mn.y, 0, h - 1)
	var y_end := clampi(mx.y, 0, h - 1)
 
	for y in range(y_start, y_end + 1):
		var dy: float = (y - cy) / ry
		var dx: float = sqrt(maxf(0.0, 1.0 - dy * dy)) * rx
		var x_start := clampi(int(ceil(cx - dx)), 0, w - 1)
		var x_end := clampi(int(floor(cx + dx)), 0, w - 1)
		for x in range(x_start, x_end + 1):
			bytemap[y * w + x] = 1
 
	return bytemap
 
func _update_selection_overlay() -> void:
	var bytemap := _get_ellipse_bytemap()
	selection_overlay.add_bytemap_to_ghost_selection(bytemap)
 
func _finalize_selection() -> void:
	selection_overlay.clear_ghost_selection()
	var bytemap := _get_ellipse_bytemap()
	if subtract_mode:
		selection_overlay.remove_bytemap_from_selection(bytemap)
	else:
		selection_overlay.add_bytemap_to_selection(bytemap)
