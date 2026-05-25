extends Node2D
class_name SelectionOverlay

var selection_mask: SelectionMap
var has_selection: bool = false
var selection_texture: ImageTexture
var ghost_texture: ImageTexture

@export var painter: Painter

@export var dash_width: float = 1.0
@export var dash_length: float = 5.0
@export var dash_gap_length: float = 4.0
@export var dash_animation_speed: float = 10.0

func _ready() -> void:
	selection_mask = SelectionMap.new()
	selection_mask.create(painter.image_size.x, painter.image_size.y)

	material.set_shader_parameter("dash_length", dash_length)
	material.set_shader_parameter("dash_gap", dash_gap_length)
	material.set_shader_parameter("dash_speed", dash_animation_speed)
	material.set_shader_parameter("line_width", dash_width)

func _process(_delta: float) -> void:
	var zoom := painter.camera.zoom.x # update these here because we need that material resource for other stuff
	material.set_shader_parameter("dash_length", dash_length / zoom)
	material.set_shader_parameter("dash_gap", dash_gap_length / zoom)
	material.set_shader_parameter("line_width", dash_width / zoom)
	material.set_shader_parameter("dash_speed", dash_animation_speed / zoom)
	if has_selection:
		queue_redraw()

func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventKey:
		match event.keycode:
			KEY_ENTER, KEY_ESCAPE:
				if event.pressed and !ghost_texture:
					clear_selection()

func _draw() -> void:
	if ghost_texture:
		var is_subtract_mode := false
		if painter.get_current_tool().tool_group == Tool.ToolGroups.SELECTION:
			is_subtract_mode = painter.get_current_tool().subtract_mode
		draw_texture(ghost_texture, painter.get_current_layer().position, Color(0, 0, 0, 0) if is_subtract_mode else Color(1, 1, 1, 1))
	if selection_texture:
		draw_texture(selection_texture, painter.get_current_layer().position, Color(1.0, 1.0, 1.0, 1.0) if painter.get_current_tool().tool_group == Tool.ToolGroups.SELECTION else Color(0.0, 0.0, 0.0, 0.0))

func add_rect_to_ghost_selection(rect: Rect2i) -> void:
	has_selection = true
	ghost_texture = _update_texture_with_bytes(
		PaintyUtils.get_bytemap_from_rect(rect, painter.image_size.x, painter.image_size.y),
		ghost_texture
	)
	queue_redraw()

func add_bytemap_to_ghost_selection(bytemap: PackedByteArray) -> void:
	has_selection = true
	ghost_texture = _update_texture_with_bytes(bytemap, ghost_texture)
	queue_redraw()

func clear_ghost_selection() -> void:
	has_selection = false
	ghost_texture = null
	queue_redraw()

func add_rect_to_selection(rect: Rect2i) -> void:
	selection_mask.set_rect(rect, true)
	has_selection = true
	selection_texture = _update_texture_from_mask(selection_texture)
	queue_redraw()

func remove_rect_from_selection(rect: Rect2i) -> void:
	selection_mask.set_rect(rect, false)
	has_selection = selection_mask.has_any()
	selection_texture = _update_texture_from_mask(selection_texture) if has_selection else null
	queue_redraw()

func add_bytemap_to_selection(byte_array: PackedByteArray) -> void:
	selection_mask.merge_bytemap(byte_array)
	has_selection = true
	selection_texture = _update_texture_from_mask(selection_texture)
	queue_redraw()

func remove_bytemap_from_selection(byte_array: PackedByteArray) -> void:
	selection_mask.subtract_bytemap(byte_array)
	has_selection = selection_mask.has_any()
	selection_texture = _update_texture_from_mask(selection_texture) if has_selection else null
	queue_redraw()

func offset_selection(move_offset: Vector2i) -> void:
	selection_mask.offset_map(move_offset)
	selection_texture = _update_texture_from_mask(selection_texture)

func clear_selection() -> void:
	has_selection = false
	selection_mask.clear()
	selection_texture = null
	queue_redraw()

func hide_selection() -> void:
	visible = false

func show_selection() -> void:
	visible = true

func is_selected(pos: Vector2i) -> bool:
	return selection_mask.get_bit(pos.x, pos.y)

func _update_texture_from_mask(existing_texture: ImageTexture) -> ImageTexture:
	return _update_texture_with_bytes(selection_mask.to_texture_bytes(), existing_texture)

func _update_texture_with_bytes(bytemap: PackedByteArray, existing_texture: ImageTexture) -> ImageTexture:
	var rgba := bytemap if bytemap.size() == painter.image_size.x * painter.image_size.y * 4 else PaintyUtils.bytemap_to_rgba(bytemap)
	var img := Image.create_from_data(painter.image_size.x, painter.image_size.y, false, Image.FORMAT_RGBA8, rgba)
	if existing_texture:
		existing_texture.update(img)
		return existing_texture
	return ImageTexture.create_from_image(img)
