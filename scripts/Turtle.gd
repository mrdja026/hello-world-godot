extends Node2D
class_name TurtleCompanion

@export var animation_speed_fps: float = 8.0
@export var move_duration: float = 0.2
@export var sprite_frames_dir: String = "res://assets/sprites/turtle"

var grid_position: Vector2i = Vector2i.ZERO
var cell_size: int = 64
var base_sprite_scale := Vector2.ONE
var move_tween: Tween

@onready var sprite: AnimatedSprite2D = $AnimatedSprite2D

func _ready() -> void:
	_setup_animation()
	_update_sprite_scale()

func set_grid_position(cell: Vector2i, new_cell_size: int, instant: bool = false) -> void:
	grid_position = cell
	cell_size = new_cell_size
	var target := _cell_to_world(cell, cell_size)
	if move_tween:
		move_tween.kill()
		move_tween = null
	if instant or not is_inside_tree():
		global_position = target
	else:
		move_tween = create_tween()
		move_tween.tween_property(self, "global_position", target, move_duration).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
	_update_sprite_scale()

func _cell_to_world(cell: Vector2i, size: int) -> Vector2:
	return Vector2(cell) * float(size) + Vector2(size * 0.5, size * 0.5)

func _setup_animation() -> void:
	if not sprite:
		return
	var frames := SpriteFrames.new()
	frames.add_animation("idle")
	frames.set_animation_loop("idle", true)
	frames.set_animation_speed("idle", animation_speed_fps)
	var dir := DirAccess.open(sprite_frames_dir)
	if dir:
		var files := dir.get_files()
		files.sort()
		for file_name in files:
			var ext := file_name.get_extension().to_lower()
			if ext in ["png", "webp", "jpg", "jpeg"]:
				var path := "%s/%s" % [sprite_frames_dir, file_name]
				var texture := ResourceLoader.load(path)
				if texture is Texture2D:
					frames.add_frame("idle", texture)
				else:
					push_warning("Failed to load turtle frame: %s" % path)
	else:
		push_warning("Turtle frames directory '%s' not found." % sprite_frames_dir)
	sprite.sprite_frames = frames
	sprite.animation = "idle"
	sprite.play("idle")

func _update_sprite_scale() -> void:
	if not sprite or sprite.sprite_frames == null or sprite.sprite_frames.get_frame_count("idle") == 0:
		return
	var texture := sprite.sprite_frames.get_frame_texture("idle", 0)
	if not texture:
		return
	var longest: float = float(max(texture.get_width(), texture.get_height()))
	if longest <= 0:
		return
	var scale_factor: float = float(cell_size) / longest
	base_sprite_scale = Vector2.ONE * scale_factor
	sprite.scale = base_sprite_scale

