extends Window

var painter: Painter

func _ready() -> void:
	painter = get_tree().get_first_node_in_group("Painter")

func _on_switch_to_second_color_button_pressed() -> void:
	var second_color: Color = %SecondColorRect.color
	%SecondColorRect.color = %CurrentColorRect.color
	%CurrentColorRect.color = second_color
	painter.change_brush_color(second_color)

func _on_color_picker_color_changed(color: Color) -> void:
	painter.change_brush_color(color)
	%CurrentColorRect.color = color
