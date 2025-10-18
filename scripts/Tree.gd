extends Node2D
class_name TreeObstacle

var cell_size := 64

func set_grid_position(cell: Vector2i, new_cell_size: int) -> void:
    cell_size = new_cell_size
    global_position = _cell_to_world(cell, cell_size)
    queue_redraw()

func _ready() -> void:
    queue_redraw()

func _draw() -> void:
    var trunk_width := cell_size * 0.18
    var trunk_height := cell_size * 0.45
    var trunk_rect := Rect2(Vector2(-trunk_width * 0.5, cell_size * 0.15), Vector2(trunk_width, trunk_height))
    draw_rect(trunk_rect, Color(0.36, 0.23, 0.12))

    var canopy_center := Vector2(0.0, -cell_size * 0.15)
    var canopy_radius := cell_size * 0.42
    var canopy_color := Color(0.07, 0.53, 0.18)
    var highlight_color := Color(0.2, 0.7, 0.25)
    var shadow_color := Color(0.05, 0.35, 0.13)

    draw_circle(canopy_center, canopy_radius, canopy_color)
    draw_circle(canopy_center + Vector2(-canopy_radius * 0.35, -canopy_radius * 0.25), canopy_radius * 0.75, highlight_color)
    draw_circle(canopy_center + Vector2(canopy_radius * 0.4, canopy_radius * 0.15), canopy_radius * 0.6, shadow_color)

    var branch_points := PackedVector2Array([
        Vector2(-trunk_width * 1.1, canopy_center.y + canopy_radius * 0.2),
        Vector2(-trunk_width * 0.3, canopy_center.y - canopy_radius * 0.3),
        Vector2(trunk_width * 0.3, canopy_center.y - canopy_radius * 0.3),
        Vector2(trunk_width * 1.1, canopy_center.y + canopy_radius * 0.2)
    ])
    var branch_colors := PackedColorArray([
        Color(0.13, 0.42, 0.15),
        Color(0.13, 0.42, 0.15),
        Color(0.13, 0.42, 0.15),
        Color(0.13, 0.42, 0.15)
    ])
    draw_polygon(branch_points, branch_colors)

func _cell_to_world(cell: Vector2i, size: int) -> Vector2:
    return Vector2(cell.x, cell.y) * float(size) + Vector2(size * 0.5, size * 0.5)
