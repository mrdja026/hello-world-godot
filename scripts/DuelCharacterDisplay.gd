extends Control
class_name DuelCharacterDisplay

@export var shape: String = "circle" # "circle" or "square"
@export var shape_color: Color = Color(0.9, 0.2, 0.6)
@export var shape_size: Vector2 = Vector2(160, 160)

func _ready() -> void:
	custom_minimum_size = shape_size
	queue_redraw()

func set_shape_color(color: Color) -> void:
	shape_color = color
	queue_redraw()

func set_shape(shape_name: String) -> void:
	shape = shape_name
	queue_redraw()

func set_shape_size(new_size: Vector2) -> void:
	shape_size = new_size
	custom_minimum_size = shape_size
	queue_redraw()

func _draw() -> void:
	var rect := Rect2(Vector2.ZERO, shape_size)
	match shape:
		"square":
			draw_rect(rect, shape_color)
		_:
			var radius: float = min(shape_size.x, shape_size.y) * 0.5
			var center := Vector2(shape_size.x * 0.5, shape_size.y * 0.5)
			draw_circle(center, radius, shape_color)
