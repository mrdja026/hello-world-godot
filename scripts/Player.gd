extends Node2D
class_name Player

signal request_move(direction: Vector2i, jump: bool)

const TRAVEL_TELEPORT := "teleport"
const TRAVEL_STEP := "step"
const TRAVEL_JUMP := "jump"

var grid_position: Vector2i = Vector2i.ZERO
var cell_size := 64
var last_direction := Vector2i.RIGHT
@export var move_duration := 0.15
@export var jump_scale := 1.3
@export var avatar_frames_dir := "res://assets/sprites"
var move_tween: Tween
@onready var sprite: AnimatedSprite2D = $AnimatedSprite2D
@onready var vision_light: Light2D = $VisionLight
var base_sprite_scale := Vector2.ONE
var avatar_frame_size := Vector2.ZERO

func _ready() -> void:
    set_process(true)
    _setup_avatar_animation()
    _ensure_vision_light()
    scale = Vector2.ONE
    modulate = Color.WHITE

func set_grid_position(cell: Vector2i, new_cell_size: int, travel_type: String = TRAVEL_STEP) -> void:
    grid_position = cell
    cell_size = new_cell_size
    _update_sprite_scale()
    var target_position := _cell_to_world(cell, cell_size)
    if move_tween:
        move_tween.kill()
        move_tween = null
    if not is_inside_tree():
        travel_type = TRAVEL_TELEPORT
    match travel_type:
        TRAVEL_STEP:
            _animate_phase_step(target_position)
        TRAVEL_JUMP:
            _animate_jump(target_position)
        _:
            modulate = Color.WHITE
            scale = Vector2.ONE
            global_position = target_position
    if sprite:
        sprite.scale = base_sprite_scale
    _update_light_radius()
    queue_redraw()

func _process(_delta: float) -> void:
    var direction := _get_just_pressed_direction()
    if direction != Vector2i.ZERO:
        last_direction = direction
        request_move.emit(direction, false)
    if Input.is_action_just_pressed("jump"):
        var jump_dir := direction
        if jump_dir == Vector2i.ZERO:
            jump_dir = _get_pressed_direction()
        if jump_dir == Vector2i.ZERO:
            jump_dir = last_direction
        if jump_dir != Vector2i.ZERO:
            last_direction = jump_dir
            request_move.emit(jump_dir, true)

func _get_just_pressed_direction() -> Vector2i:
    if Input.is_action_just_pressed("move_up"):
        return Vector2i.UP
    if Input.is_action_just_pressed("move_down"):
        return Vector2i.DOWN
    if Input.is_action_just_pressed("move_left"):
        return Vector2i.LEFT
    if Input.is_action_just_pressed("move_right"):
        return Vector2i.RIGHT
    return Vector2i.ZERO

func _get_pressed_direction() -> Vector2i:
    if Input.is_action_pressed("move_up"):
        return Vector2i.UP
    if Input.is_action_pressed("move_down"):
        return Vector2i.DOWN
    if Input.is_action_pressed("move_left"):
        return Vector2i.LEFT
    if Input.is_action_pressed("move_right"):
        return Vector2i.RIGHT
    return Vector2i.ZERO

func _cell_to_world(cell: Vector2i, size: int) -> Vector2:
    return Vector2(cell.x, cell.y) * float(size) + Vector2(size * 0.5, size * 0.5)

func _animate_phase_step(target_position: Vector2) -> void:
    modulate = Color(1.0, 1.0, 1.0, 0.2)
    scale = Vector2.ONE
    move_tween = create_tween()
    move_tween.tween_property(self, "global_position", target_position, move_duration).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
    move_tween.parallel().tween_property(self, "modulate", Color.WHITE, move_duration * 0.9).set_trans(Tween.TRANS_LINEAR)

func _animate_jump(target_position: Vector2) -> void:
    modulate = Color.WHITE
    scale = Vector2.ONE
    move_tween = create_tween()
    move_tween.tween_property(self, "global_position", target_position, move_duration).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
    move_tween.parallel().tween_property(self, "scale", Vector2.ONE * jump_scale, move_duration * 0.5).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
    move_tween.parallel().tween_property(self, "scale", Vector2.ONE, move_duration * 0.5).set_delay(move_duration * 0.5).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN)

func _setup_avatar_animation() -> void:
    if not sprite:
        return
    var frames := SpriteFrames.new()
    frames.add_animation("idle")
    frames.set_animation_loop("idle", true)
    frames.set_animation_speed("idle", 10.0)
    avatar_frame_size = Vector2.ZERO
    var dir := DirAccess.open(avatar_frames_dir)
    if dir:
        var files := dir.get_files()
        files.sort()
        for file_name in files:
            var ext := file_name.get_extension().to_lower()
            if ext in ["png", "webp", "jpg", "jpeg"]:
                var path := "%s/%s" % [avatar_frames_dir, file_name]
                var texture := ResourceLoader.load(path)
                if texture is Texture2D:
                    frames.add_frame("idle", texture)
                    if avatar_frame_size == Vector2.ZERO:
                        avatar_frame_size = texture.get_size()
    else:
        push_warning("Avatar frames directory '%s' not found." % avatar_frames_dir)
    sprite.sprite_frames = frames
    sprite.animation = "idle"
    sprite.centered = true
    if frames.get_frame_count("idle") > 0:
        sprite.play("idle")
    else:
        push_warning("No avatar frames loaded for animation.")
    _update_sprite_scale()

func _update_sprite_scale() -> void:
    if not sprite or sprite.sprite_frames == null:
        base_sprite_scale = Vector2.ONE
        if sprite:
            sprite.scale = base_sprite_scale
        return
    if sprite.sprite_frames.get_frame_count(sprite.animation) == 0:
        base_sprite_scale = Vector2.ONE
        sprite.scale = base_sprite_scale
        return
    var texture_size: Vector2 = avatar_frame_size
    if texture_size == Vector2.ZERO:
        var frame_texture := sprite.sprite_frames.get_frame_texture(sprite.animation, 0)
        if frame_texture:
            texture_size = frame_texture.get_size()
    if texture_size.x <= 0 or texture_size.y <= 0:
        base_sprite_scale = Vector2.ONE
        sprite.scale = base_sprite_scale
        return
    var max_dimension: float = max(texture_size.x, texture_size.y)
    if max_dimension <= 0.0:
        base_sprite_scale = Vector2.ONE
        sprite.scale = base_sprite_scale
        return
    var scale_factor: float = float(cell_size) / max_dimension
    base_sprite_scale = Vector2.ONE * scale_factor
    sprite.scale = base_sprite_scale

func _ensure_vision_light() -> void:
    if not vision_light:
        return
    if vision_light.texture == null:
        var gradient := Gradient.new()
        gradient.colors = PackedColorArray([Color.WHITE, Color(0, 0, 0, 0)])
        gradient.offsets = PackedFloat32Array([0.0, 1.0])
        var gradient_texture := GradientTexture2D.new()
        gradient_texture.gradient = gradient
        gradient_texture.width = 512
        gradient_texture.height = 512
        gradient_texture.fill = GradientTexture2D.FILL_RADIAL
        vision_light.texture = gradient_texture
    vision_light.blend_mode = Light2D.BLEND_MODE_ADD
    vision_light.energy = 4.0
    _update_light_radius()

func _update_light_radius() -> void:
    if not vision_light:
        return
    var light_scale: float = max(float(cell_size) / 64.0 * 3.0, 0.5)
    vision_light.texture_scale = light_scale

