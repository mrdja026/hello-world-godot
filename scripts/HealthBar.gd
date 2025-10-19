extends Control
class_name HealthBar

@export var max_value: int = 100
@export var bar_color: Color = Color(0.8, 0.2, 0.2)
@export var background_color: Color = Color(0.1, 0.1, 0.1)

@onready var background: ColorRect = $Background
@onready var fill: ColorRect = $Fill

var current_value: int = max_value:
	set(value):
		current_value = clampi(value, 0, max_value)
		_update_fill()

func _ready() -> void:
	background.color = background_color
	fill.color = bar_color
	fill.pivot_offset = Vector2.ZERO
	fill.scale = Vector2.ONE
	_update_fill()

func set_max_value(value: int) -> void:
	max_value = max(1, value)
	if current_value > max_value:
		current_value = max_value
	_update_fill()

func set_value(value: int) -> void:
	current_value = clampi(value, 0, max_value)
	_update_fill()

func _update_fill() -> void:
	if not fill:
		return
	var ratio := clampf(float(current_value) / float(max_value), 0.0, 1.0)
	fill.scale = Vector2(ratio, 1.0)
	if ratio <= 0.0:
		fill.visible = false
	else:
		fill.visible = true
