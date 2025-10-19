extends Node
class_name SpawnDirector

const WorldEventsClass = preload("res://scripts/events/WorldEvents.gd")

@export var main_node: NodePath
@export var spawn_step_interval: int = 3
@export var spawn_chance: float = 0.4
@export var min_spawn_distance: float = 5.0
@export var max_attempts: int = 200
@export var debug_boost_steps: int = 5
@export var debug_boost_chance: float = 1.0

var _event_bus: Node = null
var _main: Node = null
var _move_counter := 0
var _boost_attempts := 0
var _rng := RandomNumberGenerator.new()
var _bus_connected := false
var _bus_retry_scheduled := false

func _ready() -> void:
	_main = get_node_or_null(main_node)
	if not _main:
		push_error("SpawnDirector: main_node is not set or invalid.")
		return
	_resolve_event_bus()
	_rng.randomize()

func _resolve_event_bus() -> void:
	var bus := get_node_or_null(^"/root/WorldEvents")
	if bus and bus is WorldEventsClass:
		_event_bus = bus
		if not _event_bus.is_connected("movement_completed", Callable(self, "_on_movement_completed")):
			_event_bus.connect("movement_completed", Callable(self, "_on_movement_completed"))
		_bus_connected = true
	else:
		_event_bus = null
		if not _bus_retry_scheduled:
			_bus_retry_scheduled = true
			call_deferred("_retry_resolve_event_bus")

func _retry_resolve_event_bus() -> void:
	_bus_retry_scheduled = false
	if not _bus_connected:
		_resolve_event_bus()

func reset_state() -> void:
	_move_counter = 0
	_boost_attempts = 0

func request_debug_boost() -> void:
	_boost_attempts = debug_boost_steps

func _on_movement_completed(agent: Node, from_cell: Vector2i, to_cell: Vector2i, travel_mode: String) -> void:
	if not _main:
		return
	if not (_main.has_method("get_player_instance") and _main.has_method("spawn_turtle_at") and _main.has_method("get_turtle_instances")):
		return
	var player_variant = _main.call("get_player_instance")
	if not (player_variant is Node):
		return
	var player: Node = player_variant
	if agent != player:
		return
	if travel_mode == "teleport":
		return
	_move_counter += 1
	if _move_counter % spawn_step_interval != 0:
		return
	var roll_chance: float = spawn_chance
	var using_boost := false
	if _boost_attempts > 0:
		roll_chance = debug_boost_chance
		using_boost = true
	var should_spawn := _rng.randf() <= roll_chance
	var spawn_cell := Vector2i(-1, -1)
	var success := false
	if should_spawn:
		spawn_cell = _find_valid_spawn_cell()
		if spawn_cell != Vector2i(-1, -1):
			success = _main.call("spawn_turtle_at", spawn_cell, false)
	if using_boost:
		_boost_attempts = max(_boost_attempts - 1, 0)
	if _event_bus:
		_event_bus.publish_spawn_attempted("turtle", "player_move", success, spawn_cell)

func _find_valid_spawn_cell() -> Vector2i:
	if not _main:
		return Vector2i(-1, -1)
	if not _main.has_method("is_cell_available"):
		return Vector2i(-1, -1)
	var attempts := 0
	while attempts < max_attempts:
		attempts += 1
		var cell_variant = _main.call("random_empty_cell")
		if cell_variant == null:
			continue
		if not (cell_variant is Vector2i):
			continue
		var cell: Vector2i = cell_variant
		if _is_cell_valid(cell):
			return cell
	return Vector2i(-1, -1)

func _is_cell_valid(cell: Vector2i) -> bool:
	if not _main:
		return false
	if not _main.has_method("get_player_cell"):
		return false
	var player_cell_variant = _main.call("get_player_cell")
	if not (player_cell_variant is Vector2i):
		return false
	var player_cell: Vector2i = player_cell_variant
	if player_cell.distance_to(cell) < min_spawn_distance:
		return false
	var turtles_variant = _main.call("get_turtle_instances")
	if not (turtles_variant is Array):
		return false
	var turtles: Array = turtles_variant
	for turtle in turtles:
		if not is_instance_valid(turtle):
			continue
		if turtle.has_method("get_grid_position"):
			var turtle_cell_variant = turtle.call("get_grid_position")
			if not (turtle_cell_variant is Vector2i):
				continue
			var turtle_cell: Vector2i = turtle_cell_variant
			if turtle_cell.distance_to(cell) < min_spawn_distance:
				return false
	return true
