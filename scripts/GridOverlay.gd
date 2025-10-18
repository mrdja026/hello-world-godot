extends Node2D
class_name GridOverlay

@export var grid_size: Vector2i = Vector2i(64, 64)
@export var cell_size: int = 64
@export var line_color: Color = Color(0.15, 0.2, 0.23, 0.6)
@export var border_color: Color = Color(0.8, 0.9, 1.0, 0.9)
@export var line_width: float = 1.0
@export var border_width: float = 2.0

func _ready() -> void:
	queue_redraw()

func configure(new_grid_size: Vector2i, new_cell_size: int) -> void:
	grid_size = new_grid_size
	cell_size = new_cell_size
	queue_redraw()

func _draw() -> void:
	var width := float(grid_size.x * cell_size)
	var height := float(grid_size.y * cell_size)
	# Draw outer border
	var top_left := Vector2.ZERO
	var top_right := Vector2(width, 0.0)
	var bottom_left := Vector2(0.0, height)
	var bottom_right := Vector2(width, height)
	_draw_border(top_left, top_right, bottom_left, bottom_right)
	# Draw interior grid lines
	for x in range(1, grid_size.x):
		var x_pos := float(x * cell_size)
		draw_line(Vector2(x_pos, 0.0), Vector2(x_pos, height), line_color, line_width, true)
	for y in range(1, grid_size.y):
		var y_pos := float(y * cell_size)
		draw_line(Vector2(0.0, y_pos), Vector2(width, y_pos), line_color, line_width, true)

func _draw_border(top_left: Vector2, top_right: Vector2, bottom_left: Vector2, bottom_right: Vector2) -> void:
	draw_line(top_left, top_right, border_color, border_width, true)
	draw_line(top_right, bottom_right, border_color, border_width, true)
	draw_line(bottom_right, bottom_left, border_color, border_width, true)
	draw_line(bottom_left, top_left, border_color, border_width, true)
