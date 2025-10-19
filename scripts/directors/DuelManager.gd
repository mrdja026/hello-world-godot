extends Node
class_name DuelManager

const WorldEventsClass = preload("res://scripts/events/WorldEvents.gd")

@export var main_node: NodePath
@export var encounter_distance: float = 2.0

var _event_bus: Node = null
var _main: Node = null
var _bus_connected := false
var _bus_retry_scheduled := false

func _ready() -> void:
	_main = get_node_or_null(main_node)
	if not _main:
		push_error("DuelManager: main_node is not set or invalid.")
		return
	_resolve_event_bus()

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

func _on_movement_completed(agent: Node, from_cell: Vector2i, to_cell: Vector2i, travel_mode: String) -> void:
	if not _main:
		return
	if not _main.has_method("is_duel_active"):
		return
	if _main.call("is_duel_active"):
		return
	if not _main.has_method("get_player_instance"):
		return
	var player_variant = _main.call("get_player_instance")
	if not (player_variant is Node):
		return
	var player: Node = player_variant
	if agent == player:
		_check_player_proximity(player)
	else:
		var turtles_variant = _main.call("get_turtle_instances")
		if not (turtles_variant is Array):
			return
		var turtles: Array = turtles_variant
		if agent in turtles:
			_check_turtle_proximity(agent, player)

func _check_player_proximity(player: Node) -> void:
	if not _main.has_method("get_turtle_instances") or not _main.has_method("get_player_cell"):
		return
	var player_cell_variant = _main.call("get_player_cell")
	if not (player_cell_variant is Vector2i):
		return
	var player_cell: Vector2i = player_cell_variant
	var turtles_variant = _main.call("get_turtle_instances")
	if not (turtles_variant is Array):
		return
	var turtles: Array = turtles_variant
	for turtle in turtles:
		if not is_instance_valid(turtle):
			continue
		_check_and_trigger_duel(player, turtle, player_cell)

func _check_turtle_proximity(turtle: Node, player: Node) -> void:
	if not is_instance_valid(turtle):
		return
	if not _main.has_method("get_player_cell"):
		return
	var player_cell_variant = _main.call("get_player_cell")
	if not (player_cell_variant is Vector2i):
		return
	var player_cell: Vector2i = player_cell_variant
	_check_and_trigger_duel(player, turtle, player_cell)

func _check_and_trigger_duel(player: Node, turtle: Node, player_cell: Vector2i) -> void:
	if not turtle.has_method("get_grid_position"):
		return
	var turtle_cell_variant = turtle.call("get_grid_position")
	if not (turtle_cell_variant is Vector2i):
		return
	var turtle_cell: Vector2i = turtle_cell_variant
	var distance := player_cell.distance_to(turtle_cell)
	if distance <= encounter_distance:
		if _event_bus:
			_event_bus.publish_encounter_requested(player, turtle, distance)
		if _main.has_method("request_duel_with_turtle"):
			_main.call("request_duel_with_turtle", turtle)
