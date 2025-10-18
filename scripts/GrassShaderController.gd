extends ColorRect
class_name GrassShaderController

@export var grid_size: Vector2i = Vector2i(64, 64)
@export var cell_size: int = 64
@export var noise_scale: float = 4.0
@export var noise_seed: int = 12345
@export var blade_length: float = 32.0
@export var wind_speed: float = 1.2
@export var wind_direction: Vector2 = Vector2(0.6, 0.2)
@export var base_color: Color = Color(0.12, 0.4, 0.18, 1.0)
@export var tip_color: Color = Color(0.35, 0.75, 0.35, 1.0)

var _height_texture: Texture2D
var _height_map_size := Vector2(512, 512)

func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_update_rect_size()
	_generate_height_map()
	_apply_shader_params()

func configure(new_grid_size: Vector2i, new_cell_size: int) -> void:
	grid_size = new_grid_size
	cell_size = new_cell_size
	_update_rect_size()
	_generate_height_map()
	_apply_shader_params()

func _update_rect_size() -> void:
	var world_size := Vector2(grid_size) * float(cell_size)
	size = world_size
	custom_minimum_size = world_size
	position = Vector2.ZERO

func _generate_height_map() -> void:
	var noise := FastNoiseLite.new()
	noise.seed = noise_seed
	noise.frequency = noise_scale / max(_height_map_size.x, _height_map_size.y)
	noise.fractal_octaves = 4
	noise.fractal_lacunarity = 2.0
	noise.fractal_gain = 0.4

	var image := Image.create(int(_height_map_size.x), int(_height_map_size.y), false, Image.FORMAT_R8)
	for y in range(image.get_height()):
		for x in range(image.get_width()):
			var nx := float(x) / _height_map_size.x
			var ny := float(y) / _height_map_size.y
			var value := noise.get_noise_2d(nx, ny)
			value = clamp((value + 1.0) * 0.5, 0.1, 1.0)
			image.set_pixel(x, y, Color(value, value, value, 1.0))
	_height_texture = ImageTexture.create_from_image(image)

func _apply_shader_params() -> void:
	if not material or not material is ShaderMaterial:
		return
	if _height_texture:
		material.set_shader_parameter("height_map", _height_texture)
		material.set_shader_parameter("height_map_size", _height_map_size)
	material.set_shader_parameter("world_size", Vector2(grid_size) * float(cell_size))
	material.set_shader_parameter("grid_size", Vector2(grid_size))
	material.set_shader_parameter("max_blade_length", blade_length)
	material.set_shader_parameter("wind_speed", wind_speed)
	var normalized_wind := wind_direction
	if normalized_wind.length() == 0.0:
		normalized_wind = Vector2.RIGHT
	else:
		normalized_wind = normalized_wind.normalized()
	material.set_shader_parameter("wind_direction", normalized_wind)
	material.set_shader_parameter("base_color", base_color)
	material.set_shader_parameter("tip_color", tip_color)
