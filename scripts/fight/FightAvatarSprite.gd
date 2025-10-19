extends AnimatedSprite2D
class_name FightAvatarSprite

@export var frames_dir: String = "res://assets/sprites"
@export var animation_name: StringName = "idle"
@export var playback_speed: float = 8.0
@export_range(16, 256, 1) var match_cell_size: int = 64
@export var scale_multiplier: float = 1.0

func _ready() -> void:
	_load_frames()
	_adjust_scale()
	if sprite_frames and sprite_frames.get_frame_count(animation_name) > 0:
		animation = animation_name
		speed_scale = 1.0
		play(animation_name)
	else:
		stop()

func _load_frames() -> void:
	var frames := SpriteFrames.new()
	frames.add_animation(animation_name)
	frames.set_animation_loop(animation_name, true)
	frames.set_animation_speed(animation_name, playback_speed)
	var dir := DirAccess.open(frames_dir)
	if dir:
		var files := dir.get_files()
		files.sort()
		for file_name in files:
			var ext := file_name.get_extension().to_lower()
			if ext in ["png", "webp", "jpg", "jpeg"]:
				var path := "%s/%s" % [frames_dir, file_name]
				var texture := ResourceLoader.load(path)
				if texture is Texture2D:
					frames.add_frame(animation_name, texture)
	else:
		push_warning("Frames directory '%s' not found for FightAvatarSprite." % frames_dir)
	sprite_frames = frames

func _adjust_scale() -> void:
	if match_cell_size <= 0:
		return
	if not sprite_frames or sprite_frames.get_frame_count(animation_name) == 0:
		return
	var texture := sprite_frames.get_frame_texture(animation_name, 0)
	if texture == null:
		return
	var max_dimension := float(max(texture.get_width(), texture.get_height()))
	if max_dimension <= 0.0:
		return
	var factor := float(match_cell_size) / max_dimension
	scale = Vector2.ONE * factor * scale_multiplier
