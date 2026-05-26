extends Node
class_name Painter

@export var selection_overlay: SelectionOverlay 

var layers: Array[TextureRect]
var current_layer: int = 0

@export var camera: Camera2D

@export var checkerboard_material: ShaderMaterial

@export var image_size: Vector2i

var brush_color: Color = Color.BLACK

var tools: Array[Tool]
var current_tool: int = -1

var panning: bool = false
var updated_image: Image = null

func _ready() -> void:
	camera.position = Vector2(get_window().size) / 2
	
	add_layer.call_deferred()
	
	get_window().gui_release_focus()
	
	for i in get_children():
		if i is Tool:
			tools.push_back(i)
			i._init_tool()
			
			i.put_pixel_on_pos.connect(put_pixel)
			i.remove_pixel_on_pos.connect(remove_pixel)
			i.change_pixel_alpha_on_pos.connect(change_pixel_alpha)
			i.update_canvas_texture.connect(update_canvas_texture)
			i.add_to_camera_position.connect(add_to_camera_position)
			
			add_tool_button(i)
	switch_tool(tools.size() - 1)
	
	await get_tree().process_frame # TODO: fix this shit
	$"../Tools".size = %ToolButtonContainer.size
	
	var window_size: Vector2i = DisplayServer.window_get_size()
	%Tools.position = Vector2i(50,50)
	%Layers.position = window_size - Vector2i(50,50) - %Layers.size
	%Colors.position = Vector2i(50, window_size.y - 10 - %Colors.size.y)

func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventMouseButton:
		match event.button_index:
			MOUSE_BUTTON_WHEEL_UP:
				if event.ctrl_pressed:
					camera.zoom += Vector2.ONE / 4
					add_to_camera_position(Vector2.ZERO)
				else:
					var dy := -100 / camera.zoom.x
					add_to_camera_position(Vector2(dy if event.shift_pressed else 0.0, 0.0 if event.shift_pressed else dy))
			MOUSE_BUTTON_WHEEL_DOWN:
				if event.ctrl_pressed:
					camera.zoom = (camera.zoom - Vector2.ONE / 4).clamp(Vector2.ONE / 4, Vector2.INF)
					add_to_camera_position(Vector2.ZERO)
				else:
					var dy := 100 / camera.zoom.x
					add_to_camera_position(Vector2(dy if event.shift_pressed else 0.0, 0.0 if event.shift_pressed else dy))
			MOUSE_BUTTON_MIDDLE:
				panning = event.pressed
		if event.pressed:
			get_current_tool()._on_mouse_button_pressed(event.button_index)
		else:
			get_current_tool()._on_mouse_button_released(event.button_index)
	if event is InputEventMouseMotion:
		get_current_tool()._on_mouse_moved(event.relative / camera.zoom, get_world_to_canvas(event.position))
		if panning: add_to_camera_position(-event.relative / camera.zoom)
	
	if event is InputEventKey:
		if event.pressed:
			get_current_tool()._on_key_pressed(event.keycode)
		else:
			get_current_tool()._on_key_released(event.keycode)

func get_image_size() -> Vector2i:
	return image_size

func add_tool_button(tool: Tool) -> void:
	var button := Button.new()
	button.text = tool.name
	%ToolButtonContainer.add_child(button)
	button.pressed.connect(switch_tool.bind(%ToolButtonContainer.get_child_count() - 1))

func get_current_tool() -> Tool:
	return tools[current_tool]

func get_current_layer() -> TextureRect:
	return layers[current_layer]

func add_layer() -> void:
	var new_layer := TextureRect.new()
	get_tree().current_scene.add_child(new_layer)
	new_layer.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	current_layer = layers.size()
	
	var canvas_image := Image.create_empty(image_size.x, image_size.y, false, Image.FORMAT_RGBA8)
	canvas_image.fill(Color.WHITE if current_layer == 0 else Color.TRANSPARENT)
	new_layer.texture = ImageTexture.create_from_image(canvas_image)
	
	new_layer.size = image_size
	new_layer.set_anchors_preset(Control.PRESET_CENTER)
	new_layer.position = Vector2(get_window().size - image_size) / 2
	
	if current_layer == 0:
		new_layer.material = checkerboard_material
	
	var layer_button := Button.new()
	layer_button.text = "New Layer " + str(current_layer)
	layer_button.icon = new_layer.texture 
	layer_button.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	layer_button.expand_icon = true
	layer_button.custom_minimum_size = Vector2(200, 100) 
	%LayerButtonsContainer.add_child(layer_button)
	%LayerButtonsContainer.move_child(layer_button, 0)
	layer_button.pressed.connect(switch_layer.bind(current_layer))
	
	layers.push_back(new_layer)

func delete_current_layer() -> void:
	if layers.size() <= 0:
		return
	
	get_current_layer().queue_free()
	layers.remove_at(current_layer)
	
	var button := %LayerButtonsContainer.get_child(layers.size() - current_layer)
	button.queue_free()
	
	current_layer = clampi(current_layer, 0, layers.size() - 1)
	
	for i in %LayerButtonsContainer.get_child_count():
		var btn := %LayerButtonsContainer.get_child(i) as Button
		btn.pressed.disconnect(switch_layer)
		btn.pressed.connect(switch_layer.bind(i))
	if layers.size() <= 0:
		selection_overlay.clear_selection()
		selection_overlay.clear_ghost_selection()

func delete_all_layers() -> void:
	if layers.size() <= 0:
		return
	
	current_layer = 0
	
	for i in %LayerButtonsContainer.get_children():
		i.queue_free()
	for i in layers:
		i.queue_free()
	layers.clear()
	selection_overlay.clear_selection()
	selection_overlay.clear_ghost_selection()

func switch_layer(next_layer: int) -> void:
	update_canvas_texture()
	current_layer = clampi(next_layer, 0, layers.size() - 1)

func switch_tool(next_tool: int) -> void:
	if next_tool == current_tool: return
	tools[current_tool]._on_tool_deactivated()
	current_tool = next_tool
	tools[current_tool]._on_tool_activated()
	%ToolButtonContainer.get_child(current_tool).grab_focus()

func add_to_camera_position(value: Vector2) -> void:
	var half_image := Vector2(image_size) / 2.0
	var half_viewport := Vector2(get_window().size) / 2.0 / camera.zoom
	var image_center := Vector2(get_window().size) / 2.0
	
	var x_range := half_image.x + maxf(0.0, half_image.x - half_viewport.x)
	var y_range := half_image.y + maxf(0.0, half_image.y - half_viewport.y)
	
	camera.position.x = clamp(camera.position.x + value.x, image_center.x - x_range, image_center.x + x_range)
	camera.position.y = clamp(camera.position.y + value.y, image_center.y - y_range, image_center.y + y_range)

func get_world_to_canvas(pos: Vector2) -> Vector2:
	var window_center := Vector2(get_window().size) / 2.0
	var world_pos := camera.position + (pos - window_center) / camera.zoom
	return world_pos - Vector2(get_window().size - image_size) / 2

func put_pixel(pos: Vector2) -> void:
	if updated_image == null:
		updated_image = get_current_layer().texture.get_image()
	
	if pos.x < 0 or pos.x >= image_size.x or \
		pos.y < 0 or pos.y >= image_size.y:
		return
	if selection_overlay.has_selection and !selection_overlay.is_selected(pos):
		return
	
	updated_image.set_pixelv(pos, brush_color)

func remove_pixel(pos: Vector2) -> void:
	if updated_image == null:
		updated_image = get_current_layer().texture.get_image()
	
	if pos.x < 0 or pos.x >= image_size.x or \
		pos.y < 0 or pos.y >= image_size.y:
		return
	if selection_overlay.has_selection and !selection_overlay.is_selected(pos):
		return
	
	updated_image.set_pixelv(pos, Color.TRANSPARENT)

func change_pixel_alpha(pos: Vector2, alpha: float) -> void:
	if updated_image == null:
		updated_image = get_current_layer().texture.get_image()
	
	if pos.x < 0 or pos.x >= image_size.x or \
		pos.y < 0 or pos.y >= image_size.y:
		return
	if selection_overlay.has_selection and !selection_overlay.is_selected(pos):
		return
	var cur_color := updated_image.get_pixelv(pos)
	if cur_color.a <= 0: return
	updated_image.set_pixelv(pos, Color(cur_color.r, cur_color.g, cur_color.b, minf(cur_color.a, alpha)))

func update_canvas_texture() -> void:
	if updated_image == null: return
	get_current_layer().texture.update(updated_image)
	updated_image = null

func change_brush_color(new_color: Color) -> void:
	brush_color = new_color

func save_image(path: String = "user://masterpiece.png") -> void:
	get_current_layer().texture.get_image().save_png(path)
	print("Saved to: ", OS.get_user_data_dir())

func _create_new_image(new_image_size: Vector2i) -> void:
	delete_all_layers()
	image_size = new_image_size
	add_layer()
	selection_overlay.selection_mask.create(new_image_size.x, new_image_size.y)

func _on_file_index_pressed(index: int) -> void:
	match index:
		0:
			%NewFileConfirmationDialog.visible = true
		1:
			%SaveFileDialog.popup()
