extends Node2D
class_name Rock

var cell_size := 64

func set_grid_position(cell: Vector2i, new_cell_size: int) -> void:
    cell_size = new_cell_size
    global_position = _cell_to_world(cell, cell_size)
    queue_redraw()

func _ready() -> void:
    queue_redraw()

func _draw() -> void:
    var base_width := cell_size * 0.9
    var height := cell_size * 0.5
    var left_point := Vector2(-base_width * 0.5, 0.0)
    var right_point := Vector2(base_width * 0.5, 0.0)
    var peak := Vector2(0.0, -height)
    var mid_left := Vector2(-base_width * 0.25, -height * 0.6)
    var mid_right := Vector2(base_width * 0.28, -height * 0.5)
    var hill_points := PackedVector2Array([left_point, mid_left, peak, mid_right, right_point])
    var base_color := Color(0.32, 0.46, 0.2)
    var highlight := Color(0.45, 0.62, 0.28)
    var shadow := Color(0.26, 0.36, 0.18)
    var colors := PackedColorArray([shadow, highlight, highlight, shadow, shadow])
    draw_polygon(hill_points, colors)

    var ridge_start := peak + Vector2(-base_width * 0.2, height * 0.25)
    var ridge_end := peak + Vector2(base_width * 0.22, height * 0.3)
    draw_line(ridge_start, ridge_end, Color(0.55, 0.72, 0.35), 2.0)

func _cell_to_world(cell: Vector2i, size: int) -> Vector2:
    return Vector2(cell.x, cell.y) * float(size) + Vector2(size * 0.5, size * 0.5)
