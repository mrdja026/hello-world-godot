extends Node2D
class_name FightSceneSetup

signal duel_finished(result: String)

@export var controller_path: NodePath
@export var background_path: NodePath
@export var fight_camera_path: NodePath = NodePath("FightCamera")

var controller
var background
var fight_camera: Camera2D
var previous_camera: Camera2D

func _ready() -> void:
	controller = get_node_or_null(controller_path)
	background = get_node_or_null(background_path)
	fight_camera = get_node_or_null(fight_camera_path)
	if controller:
		controller.duel_finished.connect(_on_duel_finished)

func start_duel() -> String:
	_activate_fight_camera()
	if controller == null:
		push_error("FightSceneSetup: FightSceneController not assigned.")
		_restore_previous_camera()
		return "victory"
	var result: String = await controller.start_duel()
	_restore_previous_camera()
	return result

func configure_environment(sample: Dictionary) -> void:
	if background:
		background.set_environment_sample(sample)

func configure_presentation(skew: float, tilt: float, offset: float) -> void:
	pass

func _on_duel_finished(result: String) -> void:
	duel_finished.emit(result)

func _activate_fight_camera() -> void:
	if fight_camera == null:
		return
	var viewport := get_viewport()
	previous_camera = viewport.get_camera_2d()
	var size := viewport.get_visible_rect().size
	if size == Vector2.ZERO:
		size = Vector2(1024, 576)
	fight_camera.position = size * 0.5
	fight_camera.make_current()

func _restore_previous_camera() -> void:
	var viewport := get_viewport()
	if fight_camera and viewport.get_camera_2d() == fight_camera:
		fight_camera.clear_current()
	if previous_camera and is_instance_valid(previous_camera):
		previous_camera.make_current()
	previous_camera = null
