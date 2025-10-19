extends Node2D
class_name FightBackground

@export var tiles_wide: int = 16
@export var tiles_high: int = 10
@export var cell_size: int = 64
@export var forest_count_range: Vector2i = Vector2i(7, 11)
@export var hill_color_far: Color = Color(0.2, 0.32, 0.18, 0.85)
@export var hill_color_mid: Color = Color(0.27, 0.4, 0.22, 0.9)
@export var sky_top_color: Color = Color(0.18, 0.41, 0.66, 1.0)
@export var sky_bottom_color: Color = Color(0.63, 0.8, 0.95, 1.0)
@export var ground_near_color: Color = Color(0.33, 0.54, 0.31, 1.0)
@export var ground_far_color: Color = Color(0.22, 0.4, 0.24, 1.0)
@export var foreground_base_color: Color = Color(0.19, 0.5, 0.3, 0.95)
@export var foreground_top_color: Color = Color(0.22, 0.62, 0.38, 0.0)
@export_range(0.2, 0.8, 0.05) var grass_cover_ratio: float = 0.45
@export var parallax_amplitudes: Vector4 = Vector4(8.0, 16.0, 12.0, 6.0)
@export var parallax_speeds: Vector4 = Vector4(0.02, 0.05, 0.08, 0.12)

var environment_sample: Dictionary = {}

@onready var sky_root: Node2D = $Sky
@onready var far_hills_root: Node2D = $FarHills
@onready var ground_root: Node2D = $Ground
@onready var mid_forest_root: Node2D = $MidForest
@onready var foreground_grass_root: Node2D = $ForegroundGrass

var _rng := RandomNumberGenerator.new()
var _parallax_layers: Array = []
var _parallax_time: float = 0.0
var _viewport_size: Vector2 = Vector2.ZERO
var _horizon_y: float = 0.0

func _ready() -> void:
	_rng.randomize()
	_viewport_size = get_viewport().get_visible_rect().size
	if _viewport_size == Vector2.ZERO:
		_viewport_size = Vector2(1024, 576)
	_horizon_y = _viewport_size.y * 0.58
	_build_sky()
	_build_ground_plane()
	_build_far_hills()
	_populate_mid_forest()
	_build_foreground_grass()
	set_process(_parallax_layers.size() > 0)

func _process(delta: float) -> void:
	if _parallax_layers.is_empty():
		return
	_parallax_time += delta
	for layer in _parallax_layers:
		var node: Node2D = layer["node"]
		if not is_instance_valid(node):
			continue
		var base: Vector2 = layer["base"]
		var amplitude: float = layer["amplitude"]
		var speed: float = layer["speed"]
		node.position.x = base.x + sin(_parallax_time * speed) * amplitude

func set_environment_sample(sample: Dictionary) -> void:
	environment_sample = sample.duplicate()
	_populate_mid_forest()
	_build_foreground_grass()

func _build_sky() -> void:
	_clear_children(sky_root)
	var width: float = _viewport_size.x
	var height: float = max(_viewport_size.y * 0.6, 1.0)
	var polygon: Polygon2D = Polygon2D.new()
	polygon.polygon = PackedVector2Array([
		Vector2(0.0, 0.0),
		Vector2(width, 0.0),
		Vector2(width, height),
		Vector2(0.0, height)
	])
	polygon.vertex_colors = PackedColorArray([sky_top_color, sky_top_color, sky_bottom_color, sky_bottom_color])
	polygon.z_index = -3
	sky_root.position = Vector2(0.0, 0.0)
	sky_root.add_child(polygon)
	_register_parallax_layer(sky_root, parallax_amplitudes.x, parallax_speeds.x)

func _build_ground_plane() -> void:
	_clear_children(ground_root)
	var width: float = _viewport_size.x * 1.05
	var depth: float = max(_viewport_size.y - _horizon_y, 1.0)
	var polygon: Polygon2D = Polygon2D.new()
	polygon.polygon = PackedVector2Array([
		Vector2((_viewport_size.x - width) * 0.5, _horizon_y),
		Vector2((_viewport_size.x + width) * 0.5, _horizon_y),
		Vector2((_viewport_size.x + width * 0.4) * 0.5, _horizon_y + depth),
		Vector2((_viewport_size.x - width * 0.4) * 0.5, _horizon_y + depth)
	])
	polygon.vertex_colors = PackedColorArray([ground_near_color, ground_near_color, ground_far_color, ground_far_color])
	polygon.z_index = -1
	ground_root.position = Vector2(0.0, 0.0)
	ground_root.add_child(polygon)
	_register_parallax_layer(ground_root, parallax_amplitudes.y, parallax_speeds.y * 0.5)

func _build_far_hills() -> void:
	_clear_children(far_hills_root)
	var width: float = _viewport_size.x * 1.1
	var height: float = max(_viewport_size.y * 0.25, 1.0)
	var segments: int = 12
	var points: PackedVector2Array = PackedVector2Array()
	var colors: PackedColorArray = PackedColorArray()
	for i in range(segments + 1):
		var t: float = float(i) / float(segments)
		var x: float = lerp((_viewport_size.x - width) * 0.5, (_viewport_size.x + width) * 0.5, t)
		var wave: float = sin(t * PI * 1.15) * 0.25 + cos(t * TAU) * 0.08
		var y: float = _horizon_y - height * (0.35 + wave * 0.25)
		points.append(Vector2(x, y))
		colors.append(hill_color_far)
	points.append(Vector2((_viewport_size.x + width) * 0.5, _horizon_y + height * 0.4))
	points.append(Vector2((_viewport_size.x - width) * 0.5, _horizon_y + height * 0.4))
	colors.append(hill_color_mid)
	colors.append(hill_color_mid)
	var hills: Polygon2D = Polygon2D.new()
	hills.polygon = points
	hills.vertex_colors = colors
	hills.z_index = -2
	far_hills_root.position = Vector2(0.0, 0.0)
	far_hills_root.add_child(hills)
	_register_parallax_layer(far_hills_root, parallax_amplitudes.y, parallax_speeds.y)

func _populate_mid_forest() -> void:
	_clear_children(mid_forest_root)
	var width: float = _viewport_size.x * 1.05
	var depth: float = max(_viewport_size.y * 0.25, 1.0)
	var count: int = _rng.randi_range(forest_count_range.x, forest_count_range.y)
	for i in range(count):
		var tree: Node2D = _create_tree_shape()
		var x: float = lerp((_viewport_size.x - width) * 0.5, (_viewport_size.x + width) * 0.5, _rng.randf())
		var y: float = _horizon_y - _rng.randf_range(depth * 0.4, depth)
		tree.position = Vector2(x, y)
		tree.z_index = 0
		mid_forest_root.add_child(tree)
	_register_parallax_layer(mid_forest_root, parallax_amplitudes.z, parallax_speeds.z)

func _create_tree_shape() -> Node2D:
	var canopy_height: float = cell_size * _rng.randf_range(0.9, 1.4)
	var canopy_width: float = canopy_height * _rng.randf_range(0.6, 0.9)
	var canopy: Polygon2D = Polygon2D.new()
	canopy.polygon = PackedVector2Array([
		Vector2(0.0, -canopy_height),
		Vector2(canopy_width * 0.5, -canopy_height * 0.35),
		Vector2(canopy_width * 0.35, 0.0),
		Vector2(-canopy_width * 0.35, 0.0),
		Vector2(-canopy_width * 0.5, -canopy_height * 0.35)
	])
	var hue: float = _rng.randf_range(-0.05, 0.05)
	var base: Color = hill_color_mid.lightened(0.45 + hue)
	var highlight: Color = base.lightened(0.25)
	canopy.vertex_colors = PackedColorArray([highlight, base, base, base, highlight])
	var trunk: Polygon2D = Polygon2D.new()
	trunk.polygon = PackedVector2Array([
		Vector2(-canopy_width * 0.12, 0.0),
		Vector2(canopy_width * 0.12, 0.0),
		Vector2(canopy_width * 0.08, canopy_height * 0.35),
		Vector2(-canopy_width * 0.08, canopy_height * 0.35)
	])
	trunk.vertex_colors = PackedColorArray([
		Color(0.32, 0.2, 0.12, 1.0),
		Color(0.32, 0.2, 0.12, 1.0),
		Color(0.26, 0.16, 0.09, 1.0),
		Color(0.26, 0.16, 0.09, 1.0)
	])
	var container: Node2D = Node2D.new()
	container.add_child(canopy)
	container.add_child(trunk)
	return container

func _build_foreground_grass() -> void:
	_clear_children(foreground_grass_root)
	var width: float = _viewport_size.x * 1.1
	var cover: float = clampf(grass_cover_ratio, 0.2, 0.8)
	var height: float = cover * _viewport_size.y * 0.6
	var blades: Polygon2D = Polygon2D.new()
	blades.polygon = PackedVector2Array([
		Vector2((_viewport_size.x - width) * 0.5, _horizon_y),
		Vector2((_viewport_size.x + width) * 0.5, _horizon_y),
		Vector2((_viewport_size.x + width * 0.6) * 0.5, _horizon_y - height),
		Vector2((_viewport_size.x + width * 0.3) * 0.5, _horizon_y - height * 0.7),
		Vector2((_viewport_size.x - width * 0.3) * 0.5, _horizon_y - height * 0.7),
		Vector2((_viewport_size.x - width * 0.6) * 0.5, _horizon_y - height)
	])
	blades.vertex_colors = PackedColorArray([
		foreground_base_color,
		foreground_base_color,
		foreground_top_color,
		foreground_top_color,
		foreground_top_color,
		foreground_top_color
	])
	blades.z_index = 5
	foreground_grass_root.position = Vector2(0.0, 0.0)
	foreground_grass_root.add_child(blades)
	_register_parallax_layer(foreground_grass_root, parallax_amplitudes.w, parallax_speeds.w)

func _register_parallax_layer(node: Node2D, amplitude: float, speed: float) -> void:
	var entry: Dictionary = {
		"node": node,
		"base": node.position,
		"amplitude": amplitude,
		"speed": speed
	}
	_parallax_layers.append(entry)

func _clear_children(parent: Node) -> void:
	for child in parent.get_children():
		child.queue_free()
