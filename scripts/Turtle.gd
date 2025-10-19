extends Node2D
class_name Turtle

signal wander_requested

@export var sprite_frames_dir: String = "res://assets/sprites/turtle"
@export var animation_name: StringName = "idle"
@export var animation_speed: float = 6.0
@export var fallback_color: Color = Color(0.2, 0.6, 0.35, 1.0)
@export var fallback_size_ratio: float = 0.7
@export var wander_interval: float = 3.0

var grid_position: Vector2i = Vector2i.ZERO
var cell_size: int = 64
var base_sprite_scale: Vector2 = Vector2.ONE
var wander_timer: Timer

@onready var sprite: AnimatedSprite2D = $AnimatedSprite2D

func _ready() -> void:
	_setup_sprite_animation()
	_update_sprite_scale()
	_ensure_wander_timer()
	queue_redraw()

func set_grid_position(cell: Vector2i, new_cell_size: int, instant: bool = true) -> void:
	grid_position = cell
	cell_size = new_cell_size
	var target := _cell_to_world(cell, cell_size)
	if instant or not is_inside_tree():
		global_position = target
	else:
		var tween := create_tween()
		tween.tween_property(self, "global_position", target, 0.2).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
	_update_sprite_scale()
	queue_redraw()

func start_wandering(delay: float = -1.0) -> void:
	_ensure_wander_timer()
	if not wander_timer:
		return
	var next_interval := wander_interval if delay < 0.0 else delay
	if next_interval < 0.0:
		next_interval = wander_interval
	wander_timer.start(max(next_interval, 0.01))

func _ensure_wander_timer() -> void:
	if wander_timer:
		return
	wander_timer = Timer.new()
	wander_timer.one_shot = true
	wander_timer.autostart = false
	wander_timer.wait_time = wander_interval
	wander_timer.process_callback = Timer.TIMER_PROCESS_IDLE
	add_child(wander_timer)
	wander_timer.timeout.connect(_on_wander_timeout)

func _on_wander_timeout() -> void:
	wander_requested.emit()
	start_wandering()

func _cell_to_world(cell: Vector2i, size: int) -> Vector2:
	return Vector2(cell) * float(size) + Vector2(size * 0.5, size * 0.5)

func _setup_sprite_animation() -> void:
	if not sprite:
		return
	var frames := SpriteFrames.new()
	frames.add_animation(animation_name)
	frames.set_animation_loop(animation_name, true)
	frames.set_animation_speed(animation_name, animation_speed)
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
					frames.add_frame(animation_name, texture)
	else:
		push_warning("Turtle sprite directory '%s' not found." % sprite_frames_dir)
	sprite.sprite_frames = frames
	sprite.animation = animation_name
	sprite.centered = true
	if frames.get_frame_count(animation_name) > 0:
		sprite.play(animation_name)
	else:
		push_warning("No turtle frames loaded; falling back to debug rectangle.")

func _update_sprite_scale() -> void:
	if not sprite:
		return
	var texture_size: Vector2 = Vector2.ZERO
	if sprite.sprite_frames and sprite.sprite_frames.get_frame_count(sprite.animation) > 0:
		var frame_texture := sprite.sprite_frames.get_frame_texture(sprite.animation, 0)
		if frame_texture:
			texture_size = frame_texture.get_size()
	if texture_size == Vector2.ZERO:
		base_sprite_scale = Vector2.ONE
	else:
		var max_dimension: float = max(texture_size.x, texture_size.y)
		if max_dimension > 0.0:
			var scale_factor: float = float(cell_size) / max_dimension
			base_sprite_scale = Vector2.ONE * scale_factor
		else:
			base_sprite_scale = Vector2.ONE
	sprite.scale = base_sprite_scale

func _draw() -> void:
	if sprite and sprite.sprite_frames and sprite.sprite_frames.get_frame_count(sprite.animation) > 0:
		return
	var draw_size := float(cell_size) * fallback_size_ratio
	var rect := Rect2(Vector2(-draw_size * 0.5, -draw_size * 0.5), Vector2(draw_size, draw_size))
	draw_rect(rect, fallback_color)

func get_grid_position() -> Vector2i:
	return grid_position

